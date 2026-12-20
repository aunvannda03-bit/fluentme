-- Library Resources: PDFs uploaded by the administrator, processed by AI into
-- lessons, vocabulary, quizzes and speaking practice. Learners who are signed
-- in can read published, processed items. Only the administrator can write.

create table public.library_items (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 160),
  category text not null default 'other' check (category in
    ('note_verbale', 'press_conference', 'speech', 'policy_brief', 'letter', 'report', 'treaty', 'other')),
  description text check (char_length(description) <= 600),
  file_path text not null unique check (file_path ~ '^[0-9a-f-]{36}/[A-Za-z0-9._-]{1,120}\.pdf$'),
  status text not null default 'uploaded' check (status in ('uploaded', 'processing', 'ready', 'failed')),
  error text,
  pages int check (pages >= 0),
  content_text text,
  lesson jsonb,
  published boolean not null default false,
  created_by uuid default auth.uid() references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  processed_at timestamptz,
  constraint publish_only_ready check (not published or status = 'ready')
);

create index library_items_published_idx on public.library_items (published, category, created_at desc);

alter table public.library_items enable row level security;

revoke all on public.library_items from anon, authenticated;
grant select, insert, delete on public.library_items to authenticated;
grant update (title, category, description, published, status, error) on public.library_items to authenticated;

create policy library_read on public.library_items
  for select to authenticated
  using ((published and status = 'ready') or (select public.is_admin()));

create policy library_admin_insert on public.library_items
  for insert to authenticated with check ((select public.is_admin()));

create policy library_admin_update on public.library_items
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

create policy library_admin_delete on public.library_items
  for delete to authenticated using ((select public.is_admin()));

-- Private storage bucket for the PDFs (skipped where Storage is absent, e.g. tests).
do $$
begin
  if exists (select 1 from pg_namespace where nspname = 'storage') then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('library', 'library', false, 20971520, array['application/pdf'])
    on conflict (id) do nothing;

    execute $p$create policy "library pdf admin insert" on storage.objects
      for insert to authenticated with check (bucket_id = 'library' and (select public.is_admin()))$p$;
    execute $p$create policy "library pdf admin delete" on storage.objects
      for delete to authenticated using (bucket_id = 'library' and (select public.is_admin()))$p$;
    execute $p$create policy "library pdf read" on storage.objects
      for select to authenticated using (
        bucket_id = 'library' and (
          (select public.is_admin())
          or exists (select 1 from public.library_items i where i.file_path = storage.objects.name and i.published and i.status = 'ready')
        ))$p$;
  end if;
end
$$;
