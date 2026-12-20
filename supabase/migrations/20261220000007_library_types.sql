-- Library document types: IELTS (with a skill), Vocabulary, Note Verbale,
-- Grammar, Diplomatic Document, General Knowledge and Others.
alter table public.library_items drop constraint library_items_category_check;

update public.library_items
   set category = case when category in ('note_verbale', 'other') then category else 'diplomatic' end;

alter table public.library_items
  add constraint library_items_category_check
  check (category in ('ielts', 'vocabulary', 'note_verbale', 'grammar', 'diplomatic', 'general', 'other'));

alter table public.library_items
  add column subcategory text check (subcategory is null or subcategory in ('reading', 'writing', 'speaking', 'listening')),
  add constraint subcategory_only_for_ielts check (subcategory is null or category = 'ielts');

grant update (category, subcategory) on public.library_items to authenticated;
