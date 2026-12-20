-- FluentMe — versioned examination syllabus metadata.
-- Syllabus content is data, not code: it can be corrected or extended without
-- shipping a new app build. HSK 3.0 and historical HSK 2.0 are always kept as
-- separate, labelled versions.
--
-- IMPORTANT: this migration seeds STRUCTURE only. Official figures (vocabulary
-- counts, character counts, test formats, timings) are intentionally left
-- empty and `verified = false` until they are entered from the official
-- published standard and reviewed. The app must not display unverified
-- metadata as official requirements.

create table public.hsk_syllabus_versions (
  id              uuid primary key default gen_random_uuid(),
  code            text not null unique check (code ~ '^HSK[0-9]\.[0-9]$'),
  display_name    text not null,
  is_current      boolean not null default false,
  is_historical   boolean not null default false,
  source_title    text,
  source_url      text check (source_url is null or source_url ~ '^https://'),
  verified        boolean not null default false,
  verified_at     timestamptz,
  notes           text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  constraint not_current_and_historical check (not (is_current and is_historical)),
  constraint verified_has_source check (not verified or (source_url is not null and verified_at is not null))
);

-- At most one current syllabus.
create unique index hsk_syllabus_one_current on public.hsk_syllabus_versions ((true)) where is_current;

create trigger hsk_syllabus_versions_updated_at before update on public.hsk_syllabus_versions
  for each row execute function public.set_updated_at();

create table public.hsk_levels (
  id                    uuid primary key default gen_random_uuid(),
  syllabus_version_id   uuid not null references public.hsk_syllabus_versions (id) on delete cascade,
  level                 smallint not null check (level between 1 and 9),
  band                  text check (band in ('elementary', 'intermediate', 'advanced')),
  display_name          text not null,
  -- Official requirements for the level (e.g. cumulative vocabulary/character
  -- targets, sections, timings). Filled from the official standard only.
  official_metadata     jsonb not null default '{}'::jsonb,
  verified              boolean not null default false,
  sort_order            smallint not null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint one_level_per_version unique (syllabus_version_id, level),
  constraint metadata_is_object check (jsonb_typeof(official_metadata) = 'object')
);

create index hsk_levels_version_idx on public.hsk_levels (syllabus_version_id, sort_order);

create trigger hsk_levels_updated_at before update on public.hsk_levels
  for each row execute function public.set_updated_at();

-- Reference content: readable by signed-in learners, writable only by the
-- service role (no client write policies exist).
alter table public.hsk_syllabus_versions enable row level security;
alter table public.hsk_levels            enable row level security;

revoke all on public.hsk_syllabus_versions, public.hsk_levels from anon;
revoke insert, update, delete on public.hsk_syllabus_versions, public.hsk_levels from authenticated;

create policy hsk_versions_read on public.hsk_syllabus_versions
  for select to authenticated using (true);
create policy hsk_levels_read on public.hsk_levels
  for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- Seed: version labels and level structure only (no official figures).
-- HSK 3.0 groups nine levels into three bands; HSK 2.0 had six levels.
-- ---------------------------------------------------------------------------
insert into public.hsk_syllabus_versions (code, display_name, is_current, is_historical, notes)
values
  ('HSK3.0', 'HSK 3.0', true,  false, 'Primary syllabus. Official metadata pending verification.'),
  ('HSK2.0', 'HSK 2.0 (historical)', false, true, 'Historical syllabus, kept for labelled legacy material only.');

insert into public.hsk_levels (syllabus_version_id, level, band, display_name, sort_order)
select v.id, l.level,
       case when l.level <= 3 then 'elementary' when l.level <= 6 then 'intermediate' else 'advanced' end,
       'HSK 3.0 Level ' || l.level, l.level
from public.hsk_syllabus_versions v, generate_series(1, 9) as l(level)
where v.code = 'HSK3.0';

insert into public.hsk_levels (syllabus_version_id, level, band, display_name, sort_order)
select v.id, l.level, null, 'HSK 2.0 Level ' || l.level, l.level
from public.hsk_syllabus_versions v, generate_series(1, 6) as l(level)
where v.code = 'HSK2.0';
