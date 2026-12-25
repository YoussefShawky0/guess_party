begin;
select plan(7);

select col_not_null('public', 'categories', 'icon', 'every category names a drawing');
select col_default_is('public', 'categories', 'icon', 'other', 'a new category gets the general drawing');
select is(
  (select count(*) from public.categories where is_active and icon = 'other'),
  0::bigint,
  'no active category is left with the general drawing'
);
select is(
  (select count(*) from public.categories where icon <> 'other'),
  12::bigint,
  'the twelve categories have their drawings'
);
select throws_ok(
  $$update public.categories set icon = '../secret.png' where key = 'foods'$$,
  '23514',
  null,
  'an icon is a plain name, never a path'
);

set local role authenticated;
select lives_ok(
  $$select key, name, icon from public.categories where is_active$$,
  'players can read the icon'
);
select throws_ok(
  $$update public.categories set icon = 'foods'$$,
  '42501',
  null,
  'players cannot change the icon'
);

select * from finish();
rollback;
