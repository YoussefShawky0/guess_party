begin;
set local search_path = public, extensions;
select plan(17);

select ok((select relrowsecurity from pg_class where oid = 'private.app_minimum_versions'::regclass),
  'minimum versions use RLS');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) role_name
  where has_table_privilege(role_name, 'private.app_minimum_versions',
    'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
), 'clients and service_role have no table privileges');
select ok(not exists (
  select 1 from pg_class c
  cross join lateral aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) acl
  where c.oid = 'private.app_minimum_versions'::regclass and acl.grantee = 0
), 'PUBLIC has no table grants');
select ok((
  select p.prosecdef and p.provolatile = 's' and p.prorettype = 'text'::regtype
    and p.proargnames = array['p_platform'] and 'search_path=""' = any(p.proconfig)
  from pg_proc p where p.oid = 'public.get_minimum_app_version(text)'::regprocedure
), 'reader has the app signature, stable definer security and an empty search path');
select ok(not has_function_privilege('service_role', 'public.get_minimum_app_version(text)', 'EXECUTE')
  and not exists (
    select 1 from pg_proc p
    cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
    where p.oid = 'public.get_minimum_app_version(text)'::regprocedure and acl.grantee = 0
  ), 'PUBLIC and service_role cannot execute the reader');
select results_eq(
  $$select platform, version from private.app_minimum_versions order by platform$$,
  $$values ('android'::text, '0.0.0'::text), ('ios', '0.0.0')$$,
  'exactly two platforms are seeded at 0.0.0');

select throws_ok($$insert into private.app_minimum_versions values ('web', '0.0.0')$$,
  '23514', null, 'unsupported platform is refused');
select throws_ok($$update private.app_minimum_versions set version = null where platform = 'ios'$$,
  '23502', null, 'null version is refused');
select throws_ok($$update private.app_minimum_versions set version = '01.2.3' where platform = 'ios'$$,
  '23514', null, 'leading zeros are refused');
select throws_ok($$update private.app_minimum_versions set version = '1.2' where platform = 'ios'$$,
  '23514', null, 'missing version component is refused');
select throws_ok($$update private.app_minimum_versions set version = '1x2x3' where platform = 'ios'$$,
  '23514', null, 'version components must be separated by periods');
select throws_ok($$update private.app_minimum_versions set version = '1.2.10000' where platform = 'ios'$$,
  '23514', null, 'five-digit component is refused');

update private.app_minimum_versions set version = '12.0.9999' where platform = 'android';
update private.app_minimum_versions set version = '2.3.4' where platform = 'ios';
set local role anon;
select is(public.get_minimum_app_version(p_platform => 'android'), '12.0.9999', 'anon reads the configured version');
select is(public.get_minimum_app_version('web'), '0.0.0', 'unknown platform falls back to 0.0.0');
select throws_ok($$delete from private.app_minimum_versions$$, '42501', null, 'anon cannot delete version rows');
reset role;

set local role authenticated;
select is(
  array[public.get_minimum_app_version('ios'), public.get_minimum_app_version(null)],
  array['2.3.4', '0.0.0'], 'authenticated reads the iOS version and the null fallback'
);
select throws_ok($$update private.app_minimum_versions set version = '1.0.0'$$,
  '42501', null, 'authenticated cannot change version rows');
reset role;

select * from finish();
rollback;
