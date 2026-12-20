-- FluentMe — administrator, learner summaries and password-reset requests.
--
-- Security model for the administrator:
--   * Admin emails are listed in app_admins.
--   * A user is admin only if they signed in with a *Google* identity whose
--     verified email is in app_admins. Owning the Gmail account is the proof.
--   * Nobody can create an email/password account with an admin email, so the
--     address cannot be claimed by someone else while email confirmation is off.

create table public.app_admins (
  email text primary key check (email = lower(email) and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);
alter table public.app_admins enable row level security;
revoke all on public.app_admins from anon, authenticated;
insert into public.app_admins (email) values ('aunvannda06@gmail.com');

create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from auth.identities i
      join public.app_admins a on a.email = lower(i.identity_data ->> 'email')
     where i.user_id = auth.uid()
       and i.provider = 'google'
       and coalesce((i.identity_data ->> 'email_verified')::boolean, false)
  );
$$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- Admin emails may only be used through Google sign-in.
create function public.guard_admin_email()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is not null
     and exists (select 1 from public.app_admins a where a.email = lower(new.email))
     and coalesce(new.raw_app_meta_data ->> 'provider', 'email') <> 'google' then
    raise exception 'This email address can only sign in with Google.' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger guard_admin_email_insert before insert on auth.users
  for each row execute function public.guard_admin_email();
create trigger guard_admin_email_update before update of email on auth.users
  for each row when (new.email is distinct from old.email)
  execute function public.guard_admin_email();

-- Use the name from Google (full_name / name) when no display name was given.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, nullif(left(coalesce(
    new.raw_user_meta_data ->> 'display_name',
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name', ''), 60), ''));

  insert into public.learner_preferences (user_id) values (new.id);
  insert into public.learning_streaks (user_id) values (new.id);
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Learner summaries: a compact progress snapshot the app uploads, so the
-- administrator can follow learners. Learners can read and write only their
-- own row; the administrator can read all rows.
-- ---------------------------------------------------------------------------
create table public.learner_summaries (
  user_id           uuid primary key references public.profiles (id) on delete cascade,
  display_name      text check (display_name is null or char_length(display_name) <= 60),
  en_level          text check (en_level is null or char_length(en_level) <= 20),
  ielts_target      numeric(3, 1) check (ielts_target is null or ielts_target between 1 and 9),
  hsk_target        smallint check (hsk_target is null or hsk_target between 1 and 9),
  daily_goal        smallint check (daily_goal is null or daily_goal between 0 and 240),
  en_minutes_total  integer not null default 0 check (en_minutes_total >= 0),
  zh_minutes_total  integer not null default 0 check (zh_minutes_total >= 0),
  en_activities     integer not null default 0 check (en_activities >= 0),
  zh_activities     integer not null default 0 check (zh_activities >= 0),
  streak            integer not null default 0 check (streak >= 0),
  words_known_en    integer not null default 0 check (words_known_en >= 0),
  words_known_zh    integer not null default 0 check (words_known_zh >= 0),
  writing_band      numeric(3, 1) check (writing_band is null or writing_band between 0 and 9),
  speaking_band     numeric(3, 1) check (speaking_band is null or speaking_band between 0 and 9),
  last_active       timestamptz,
  app_version       text check (app_version is null or char_length(app_version) <= 20),
  updated_at        timestamptz not null default now()
);

create trigger learner_summaries_updated_at before update on public.learner_summaries
  for each row execute function public.set_updated_at();

alter table public.learner_summaries enable row level security;
revoke all on public.learner_summaries from anon;
revoke delete on public.learner_summaries from authenticated;

create policy summaries_select on public.learner_summaries
  for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy summaries_insert_own on public.learner_summaries
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy summaries_update_own on public.learner_summaries
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Password-reset requests, handled by the administrator.
-- Created only by the account-help Edge Function (service role).
-- ---------------------------------------------------------------------------
create table public.password_reset_requests (
  id            bigint generated always as identity primary key,
  email         text not null check (char_length(email) between 3 and 254),
  user_id       uuid references auth.users (id) on delete cascade,
  status        text not null default 'pending' check (status in ('pending', 'done', 'dismissed')),
  requested_at  timestamptz not null default now(),
  handled_at    timestamptz,
  constraint handled_when_closed check ((status = 'pending') = (handled_at is null))
);
create index password_reset_requests_status_idx on public.password_reset_requests (status, requested_at desc);

alter table public.password_reset_requests enable row level security;
revoke all on public.password_reset_requests from anon;
revoke insert, delete on public.password_reset_requests from authenticated;
revoke update on public.password_reset_requests from authenticated;
grant update (status, handled_at) on public.password_reset_requests to authenticated;

create policy reset_requests_admin_select on public.password_reset_requests
  for select to authenticated using ((select public.is_admin()));
create policy reset_requests_admin_update on public.password_reset_requests
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

-- Records a request if the email belongs to an account. Never reveals whether
-- it does. At most one pending request per email per 15 minutes, and a global
-- cap of 100 requests per hour.
create function public.request_password_reset(p_email text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  e   text := lower(trim(p_email));
  uid uuid;
begin
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or char_length(e) > 254 then
    return;
  end if;
  if (select count(*) from public.password_reset_requests where requested_at > now() - interval '1 hour') >= 100 then
    return;
  end if;
  if exists (select 1 from public.password_reset_requests
              where email = e and status = 'pending' and requested_at > now() - interval '15 minutes') then
    return;
  end if;
  select u.id into uid from auth.users u where lower(u.email) = e limit 1;
  if uid is null then
    return;
  end if;
  insert into public.password_reset_requests (email, user_id) values (e, uid);
end;
$$;
revoke all on function public.request_password_reset(text) from public, anon, authenticated;
grant execute on function public.request_password_reset(text) to service_role;

-- Administrator's view of all learners (no passwords or tokens).
create function public.admin_list_learners()
returns table (
  user_id uuid, email text, provider text, created_at timestamptz, last_sign_in_at timestamptz,
  display_name text, en_level text, ielts_target numeric, hsk_target smallint, daily_goal smallint,
  en_minutes_total integer, zh_minutes_total integer, en_activities integer, zh_activities integer,
  streak integer, words_known_en integer, words_known_zh integer, writing_band numeric, speaking_band numeric,
  last_active timestamptz, app_version text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Not authorised' using errcode = '42501';
  end if;
  return query
    select u.id, u.email::text, coalesce(u.raw_app_meta_data ->> 'provider', 'email'), u.created_at, u.last_sign_in_at,
           coalesce(s.display_name, p.display_name), s.en_level, s.ielts_target, s.hsk_target, s.daily_goal,
           coalesce(s.en_minutes_total, 0), coalesce(s.zh_minutes_total, 0), coalesce(s.en_activities, 0), coalesce(s.zh_activities, 0),
           coalesce(s.streak, 0), coalesce(s.words_known_en, 0), coalesce(s.words_known_zh, 0), s.writing_band, s.speaking_band,
           s.last_active, s.app_version
      from auth.users u
      left join public.profiles p on p.id = u.id
      left join public.learner_summaries s on s.user_id = u.id
     order by u.created_at desc;
end;
$$;
revoke all on function public.admin_list_learners() from public, anon;
grant execute on function public.admin_list_learners() to authenticated;
