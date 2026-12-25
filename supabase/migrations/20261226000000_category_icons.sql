-- The picture of each category, as a short name. The app holds the drawings and
-- shows its "other" picture for a name it does not know, so a new category can
-- reuse any drawing without an app update. Idempotent.

alter table public.categories
  add column if not exists icon text not null default 'other';

alter table public.categories
  drop constraint if exists categories_icon_check;
alter table public.categories
  add constraint categories_icon_check check (icon ~ '^[a-z][a-z0-9_]{0,39}$');

comment on column public.categories.icon is
  'Name of the category drawing in the app (assets/icons/category).';

-- Every category so far has a drawing named after its key.
update public.categories
set icon = key
where icon = 'other'
  and key in (
    'football_players', 'islamic_figures', 'daily_products', 'places',
    'foods', 'animals', 'professions', 'sports', 'transport',
    'fruits_vegetables', 'countries', 'clothes'
  );
