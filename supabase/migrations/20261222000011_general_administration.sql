-- Adds the "Administration" topic to General Knowledge documents.
alter table public.library_items drop constraint library_subcategory_valid;
alter table public.library_items add constraint library_subcategory_valid check (
  subcategory is null
  or (category = 'ielts' and subcategory in ('reading', 'writing', 'speaking', 'listening'))
  or (category = 'general' and subcategory in ('world_geography', 'world_history', 'economy_trade', 'asean', 'cambodia_culture', 'sport', 'logic', 'administration'))
);
