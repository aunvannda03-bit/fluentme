-- FluentMe — Row Level Security for Phase 1 tables.
-- Every private table is owner-only. `(select auth.uid())` is used instead of
-- `auth.uid()` so Postgres evaluates it once per statement, not per row.

alter table public.profiles             enable row level security;
alter table public.learner_preferences  enable row level security;
alter table public.language_programmes  enable row level security;
alter table public.learning_goals       enable row level security;
alter table public.daily_plans          enable row level security;
alter table public.daily_plan_items     enable row level security;
alter table public.lesson_completions   enable row level security;
alter table public.learning_streaks     enable row level security;

-- Anonymous visitors get nothing from private tables.
revoke all on public.profiles, public.learner_preferences, public.language_programmes,
              public.learning_goals, public.daily_plans, public.daily_plan_items,
              public.lesson_completions, public.learning_streaks
  from anon;

-- profiles: read and update own row. Rows are created by the auth trigger and
-- removed by account deletion (cascade), so no client insert/delete.
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- learner_preferences: same pattern.
create policy prefs_select_own on public.learner_preferences
  for select to authenticated using (user_id = (select auth.uid()));
create policy prefs_update_own on public.learner_preferences
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Owner-only full access for learner-managed tables.
create policy programmes_owner on public.language_programmes
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy goals_owner on public.learning_goals
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy plans_owner on public.daily_plans
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy plan_items_owner on public.daily_plan_items
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- lesson_completions: append-only history (select + insert).
create policy completions_select_own on public.lesson_completions
  for select to authenticated using (user_id = (select auth.uid()));
create policy completions_insert_own on public.lesson_completions
  for insert to authenticated with check (user_id = (select auth.uid()));

-- AI estimates are written only by server functions (service role). Clients
-- may log unscored completions, objective quiz scores from on-device lessons
-- (which must work offline) and official results they enter themselves.
create policy completions_no_client_ai_estimate on public.lesson_completions
  as restrictive for insert to authenticated
  with check (score_source is distinct from 'ai_estimate');

-- learning_streaks: computed by trigger; read-only to the owner.
create policy streaks_select_own on public.learning_streaks
  for select to authenticated using (user_id = (select auth.uid()));

-- Column-level guard: a column-level REVOKE is ignored while a table-level
-- grant exists, so drop table-level UPDATE and grant only editable columns.
revoke update on public.profiles, public.learner_preferences from authenticated;
grant update (display_name, timezone, interface_locale, onboarding_completed_at)
  on public.profiles to authenticated;
grant update (theme_mode, daily_goal_minutes, english_minutes, chinese_minutes,
              reminders_enabled, reminder_time, english_voice_accent, chinese_display_mode)
  on public.learner_preferences to authenticated;

-- Streaks are trigger-maintained only.
revoke insert, update, delete on public.learning_streaks from authenticated;
-- Completions are append-only.
revoke update, delete on public.lesson_completions from authenticated;
