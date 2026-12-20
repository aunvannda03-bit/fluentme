-- Saving a processed lesson no longer needs the service-role key: the
-- library-process function calls this as the signed-in administrator.
create or replace function public.library_save_lesson(p_id uuid, p_pages int, p_text text, p_lesson jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  if jsonb_typeof(p_lesson) <> 'object' then
    raise exception 'lesson must be an object' using errcode = '22023';
  end if;
  update public.library_items
     set status = 'ready',
         error = null,
         pages = greatest(coalesce(p_pages, 0), 0),
         content_text = left(coalesce(p_text, ''), 60000),
         lesson = p_lesson,
         processed_at = now()
   where id = p_id;
  if not found then
    raise exception 'library item not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.library_save_lesson(uuid, int, text, jsonb) from public, anon;
grant execute on function public.library_save_lesson(uuid, int, text, jsonb) to authenticated;
