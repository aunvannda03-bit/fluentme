-- FluentMe — Phase 1 core schema
-- Users, preferences, language programmes, goals, daily plans, completions, streaks.
--
-- Design rules enforced at the database level:
--   * English and Chinese records never mix: every per-language row carries
--     `language`, and child rows reference their parent via composite foreign
--     keys that include (user_id, language), so a row cannot point at another
--     user's or another language's parent.
--   * Every stored score records its provenance (`score_source`), so objective
--     quiz results, AI estimates and learner-entered official results are
--     always distinguishable.

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.language_code as enum ('en', 'zh');

create type public.score_source as enum (
  'objective',               -- auto-marked objective questions
  'ai_estimate',             -- AI-generated estimate; never official
  'official_self_reported'   -- official result entered by the learner
);

create type public.skill_area as enum (
  'speaking', 'listening', 'reading', 'writing',
  'grammar', 'vocabulary',
  'pinyin', 'characters', 'translation'   -- Chinese-only skills
);

create type public.plan_item_status as enum ('pending', 'completed', 'skipped', 'rescheduled');

-- Chinese-only skills must never be attached to English rows.
create function public.skill_valid_for_language(s public.skill_area, l public.language_code)
returns boolean
language sql immutable
set search_path = ''
as $$
  select case
    when s in ('pinyin', 'characters', 'translation') then l = 'zh'
    else true
  end;
$$;

-- ---------------------------------------------------------------------------
-- updated_at helper
-- ---------------------------------------------------------------------------
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------------
create table public.profiles (
  id                      uuid primary key references auth.users (id) on delete cascade,
  display_name            text check (display_name is null or char_length(display_name) between 1 and 60),
  timezone                text not null default 'UTC' check (char_length(timezone) between 1 and 64),
  interface_locale        text not null default 'en' check (interface_locale ~ '^[a-z]{2}(-[A-Z]{2})?$'),
  onboarding_completed_at timestamptz,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- learner_preferences (one row per user)
-- ---------------------------------------------------------------------------
create table public.learner_preferences (
  user_id               uuid primary key references public.profiles (id) on delete cascade,
  theme_mode            text not null default 'system' check (theme_mode in ('system', 'light', 'dark')),
  daily_goal_minutes    smallint not null default 60 check (daily_goal_minutes between 10 and 240),
  english_minutes       smallint not null default 30 check (english_minutes >= 0),
  chinese_minutes       smallint not null default 30 check (chinese_minutes >= 0),
  reminders_enabled     boolean not null default false,
  reminder_time         time,
  english_voice_accent  text not null default 'en-GB' check (english_voice_accent in ('en-GB', 'en-US', 'en-AU')),
  chinese_display_mode  text not null default 'hanzi_pinyin_english'
                        check (chinese_display_mode in ('hanzi', 'hanzi_pinyin', 'hanzi_pinyin_english')),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint minutes_add_up check (english_minutes + chinese_minutes = daily_goal_minutes),
  constraint reminder_time_when_enabled check (not reminders_enabled or reminder_time is not null)
);

create trigger learner_preferences_updated_at before update on public.learner_preferences
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- language_programmes (one per user per language)
-- ---------------------------------------------------------------------------
create table public.language_programmes (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references public.profiles (id) on delete cascade,
  language       public.language_code not null,
  current_level  text not null,
  started_at     timestamptz not null default now(),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  constraint one_programme_per_language unique (user_id, language),
  -- Target for composite FKs: lets children pin (user_id, language).
  constraint programme_identity unique (id, user_id, language),
  constraint level_matches_language check (
    (language = 'en' and current_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2'))
    or
    (language = 'zh' and current_level in ('beginner', 'hsk1', 'hsk2', 'hsk3', 'hsk4',
                                           'hsk5', 'hsk6', 'hsk7', 'hsk8', 'hsk9'))
  )
);

create trigger language_programmes_updated_at before update on public.language_programmes
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- learning_goals
-- ---------------------------------------------------------------------------
create table public.learning_goals (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null,
  programme_id  uuid not null,
  language      public.language_code not null,
  goal_type     text not null check (goal_type in ('ielts_overall', 'hsk_level', 'custom')),
  target_value  numeric(3, 1),
  description   text check (description is null or char_length(description) <= 280),
  target_date   date,
  status        text not null default 'active' check (status in ('active', 'achieved', 'archived')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  foreign key (programme_id, user_id, language)
    references public.language_programmes (id, user_id, language) on delete cascade,
  constraint goal_matches_language check (
    case goal_type
      -- IELTS bands are 1.0–9.0 in half-band steps.
      when 'ielts_overall' then language = 'en' and target_value between 1 and 9
                                and target_value * 2 = trunc(target_value * 2)
      when 'hsk_level'     then language = 'zh' and target_value between 1 and 9
                                and target_value = trunc(target_value)
      else description is not null
    end
  )
);

-- Only one active goal of each type per programme.
create unique index learning_goals_one_active
  on public.learning_goals (programme_id, goal_type) where status = 'active' and goal_type <> 'custom';
create index learning_goals_user_idx on public.learning_goals (user_id);

create trigger learning_goals_updated_at before update on public.learning_goals
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- daily_plans + daily_plan_items
-- ---------------------------------------------------------------------------
create table public.daily_plans (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references public.profiles (id) on delete cascade,
  plan_date      date not null,
  total_minutes  smallint not null check (total_minutes between 1 and 240),
  generated_by   text not null default 'rules' check (generated_by in ('rules', 'ai', 'user')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  constraint one_plan_per_day unique (user_id, plan_date),
  constraint plan_identity unique (id, user_id)
);

create trigger daily_plans_updated_at before update on public.daily_plans
  for each row execute function public.set_updated_at();

create table public.daily_plan_items (
  id               uuid primary key default gen_random_uuid(),
  plan_id          uuid not null,
  user_id          uuid not null,
  language         public.language_code not null,
  skill            public.skill_area not null,
  planned_minutes  smallint not null check (planned_minutes between 1 and 120),
  position         smallint not null check (position >= 0),
  status           public.plan_item_status not null default 'pending',
  lesson_ref       text,                       -- content id; FK added when lesson tables land
  completed_at     timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  foreign key (plan_id, user_id) references public.daily_plans (id, user_id) on delete cascade,
  constraint plan_item_identity unique (id, user_id, language),
  constraint item_position_unique unique (plan_id, position),
  constraint item_skill_matches_language check (public.skill_valid_for_language(skill, language)),
  constraint completed_at_consistent check ((status = 'completed') = (completed_at is not null))
);

create index daily_plan_items_user_idx on public.daily_plan_items (user_id);

create trigger daily_plan_items_updated_at before update on public.daily_plan_items
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- lesson_completions
-- ---------------------------------------------------------------------------
create table public.lesson_completions (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references public.profiles (id) on delete cascade,
  language          public.language_code not null,
  skill             public.skill_area not null,
  lesson_ref        text not null check (char_length(lesson_ref) between 1 and 120),
  plan_item_id      uuid,
  duration_seconds  integer not null check (duration_seconds between 0 and 14400),
  score             numeric(6, 2),
  max_score         numeric(6, 2),
  score_source      public.score_source,
  completed_at      timestamptz not null default now(),
  created_at        timestamptz not null default now(),
  -- A completion can only link to a plan item of the same user AND language.
  foreign key (plan_item_id, user_id, language)
    references public.daily_plan_items (id, user_id, language) on delete set null (plan_item_id),
  constraint completion_skill_matches_language check (public.skill_valid_for_language(skill, language)),
  constraint score_has_source check ((score is null) = (score_source is null)),
  constraint score_within_max check (score is null or max_score is null or (score >= 0 and score <= max_score))
);

create index lesson_completions_user_lang_time_idx
  on public.lesson_completions (user_id, language, completed_at desc);

-- ---------------------------------------------------------------------------
-- learning_streaks (maintained by trigger; read-only for clients)
-- ---------------------------------------------------------------------------
create table public.learning_streaks (
  user_id           uuid primary key references public.profiles (id) on delete cascade,
  current_streak    integer not null default 0 check (current_streak >= 0),
  longest_streak    integer not null default 0 check (longest_streak >= current_streak),
  last_active_date  date,
  updated_at        timestamptz not null default now()
);

-- Recompute the streak when a completion is recorded. "Day" is the learner's
-- local day according to profiles.timezone.
create function public.update_streak_on_completion()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  tz        text;
  local_day date;
  s         public.learning_streaks%rowtype;
begin
  select coalesce(p.timezone, 'UTC') into tz from public.profiles p where p.id = new.user_id;
  begin
    local_day := (new.completed_at at time zone tz)::date;
  exception when others then
    local_day := (new.completed_at at time zone 'UTC')::date;   -- invalid tz name
  end;

  select * into s from public.learning_streaks where user_id = new.user_id for update;
  if not found then
    insert into public.learning_streaks (user_id, current_streak, longest_streak, last_active_date)
    values (new.user_id, 1, 1, local_day);
    return new;
  end if;

  if s.last_active_date is null or local_day > s.last_active_date then
    if s.last_active_date = local_day - 1 then
      s.current_streak := s.current_streak + 1;
    else
      s.current_streak := 1;
    end if;
    update public.learning_streaks
       set current_streak   = s.current_streak,
           longest_streak   = greatest(s.longest_streak, s.current_streak),
           last_active_date = local_day,
           updated_at       = now()
     where user_id = new.user_id;
  end if;
  -- Same day or a back-dated completion: streak unchanged.
  return new;
end;
$$;

create trigger lesson_completions_streak after insert on public.lesson_completions
  for each row execute function public.update_streak_on_completion();

-- ---------------------------------------------------------------------------
-- Bootstrap rows for every new auth user
-- ---------------------------------------------------------------------------
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, nullif(left(coalesce(new.raw_user_meta_data ->> 'display_name', ''), 60), ''));

  insert into public.learner_preferences (user_id) values (new.id);
  insert into public.learning_streaks (user_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
