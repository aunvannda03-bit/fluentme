-- General Knowledge documents get sub-topics used by Learn & Play (Quiz:
-- General Language). IELTS documents keep their skill sub-categories.
alter table public.library_items drop constraint subcategory_only_for_ielts;
alter table public.library_items drop constraint library_items_subcategory_check;
alter table public.library_items add constraint library_subcategory_valid check (
  subcategory is null
  or (category = 'ielts' and subcategory in ('reading', 'writing', 'speaking', 'listening'))
  or (category = 'general' and subcategory in ('world_geography', 'world_history', 'economy_trade', 'asean', 'cambodia_culture', 'sport', 'logic'))
);
