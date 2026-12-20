-- FluentMe — AI usage quotas and logging.
-- The ai-tutor Edge Function calls consume_ai_quota() (as service role) before
-- every AI request. Learners can read their own usage but never change it.

create table public.ai_usage (
  user_id     uuid not null references public.profiles (id) on delete cascade,
  day         date not null,
  requests    integer not null default 0 check (requests >= 0),
  last_at     timestamptz,
  primary key (user_id, day)
);

create table public.ai_usage_events (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references public.profiles (id) on delete cascade,
  task        text not null check (char_length(task) between 1 and 40),
  ok          boolean not null,
  latency_ms  integer check (latency_ms >= 0),
  created_at  timestamptz not null default now()
);

create index ai_usage_events_user_time_idx on public.ai_usage_events (user_id, created_at desc);

alter table public.ai_usage        enable row level security;
alter table public.ai_usage_events enable row level security;

revoke all on public.ai_usage, public.ai_usage_events from anon;
revoke insert, update, delete on public.ai_usage, public.ai_usage_events from authenticated;

create policy ai_usage_select_own on public.ai_usage
  for select to authenticated using (user_id = (select auth.uid()));
create policy ai_usage_events_select_own on public.ai_usage_events
  for select to authenticated using (user_id = (select auth.uid()));

-- Atomically counts one request against today's quota (UTC day).
-- Returns false when the daily limit is reached or requests come faster than
-- one every `min_interval_ms`.
create function public.consume_ai_quota(p_user uuid, p_limit integer, p_min_interval_ms integer default 1500)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  today date := (now() at time zone 'UTC')::date;
  row_ public.ai_usage%rowtype;
begin
  insert into public.ai_usage (user_id, day, requests, last_at)
  values (p_user, today, 0, null)
  on conflict (user_id, day) do nothing;

  select * into row_ from public.ai_usage where user_id = p_user and day = today for update;

  if row_.requests >= p_limit then
    return false;
  end if;
  if row_.last_at is not null and now() - row_.last_at < make_interval(secs => p_min_interval_ms / 1000.0) then
    return false;
  end if;

  update public.ai_usage set requests = requests + 1, last_at = now()
   where user_id = p_user and day = today;
  return true;
end;
$$;

revoke all on function public.consume_ai_quota(uuid, integer, integer) from public, anon, authenticated;
grant execute on function public.consume_ai_quota(uuid, integer, integer) to service_role;
