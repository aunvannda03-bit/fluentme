-- Private cloud backup of each learner's app data (progress, flashcards,
-- AI friend conversation and memory, settings), so it survives reinstalling
-- the app or changing phones. Only the owner can read or write it; the
-- administrator cannot see it. Deleted automatically with the account.
create table public.user_backups (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  constraint backup_size check (octet_length(data::text) < 5000000)
);

alter table public.user_backups enable row level security;
revoke all on public.user_backups from anon, authenticated;
grant select, insert, update, delete on public.user_backups to authenticated;

create policy backups_own_select on public.user_backups for select to authenticated using (user_id = (select auth.uid()));
create policy backups_own_insert on public.user_backups for insert to authenticated with check (user_id = (select auth.uid()));
create policy backups_own_update on public.user_backups for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy backups_own_delete on public.user_backups for delete to authenticated using (user_id = (select auth.uid()));
