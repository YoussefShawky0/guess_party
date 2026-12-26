begin;

select plan(16);

select has_table('private', 'terms_acceptances', 'acceptances are stored in private');
select ok(
  (select relrowsecurity from pg_class where oid = 'private.terms_acceptances'::regclass),
  'acceptance storage uses RLS'
);
select ok(
  not exists (
    select 1 from unnest(array['anon', 'authenticated', 'service_role']) as r(role_name)
    where has_table_privilege(r.role_name, 'private.terms_acceptances',
      'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
  ),
  'API roles have no direct access to acceptances'
);
select ok(
  not exists (
    select 1 from pg_publication_tables where schemaname = 'private' and tablename = 'terms_acceptances'
  ),
  'acceptances stay out of Realtime'
);
select ok(
  (select bool_and(has_function_privilege('authenticated', rpc, 'EXECUTE')
    and not has_function_privilege('anon', rpc, 'EXECUTE')
    and not has_function_privilege('service_role', rpc, 'EXECUTE'))
   from unnest(array['public.accept_terms(integer)', 'public.get_my_terms_version()']) as f(rpc)),
  'only authenticated clients can call the terms RPCs'
);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('ac100000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'terms-one@example.test', '', now(), now()),
  ('ac100000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'terms-two@example.test', '', now(), now());

set local role authenticated;
select set_config('request.jwt.claims', '{}', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.accept_terms(1)$$, '28000', 'AUTH_REQUIRED', 'acceptance requires a user');
select throws_ok($$select public.get_my_terms_version()$$, '28000', 'AUTH_REQUIRED', 'reading requires a user');

select set_config('request.jwt.claim.sub', 'ac100000-0000-4000-8000-000000000001', true);
select is(public.get_my_terms_version(), 0, 'a new account has accepted no version');
select throws_ok($$select public.accept_terms(2)$$, '22023', 'INVALID_TERMS_VERSION', 'unknown version is refused');
select throws_ok($$select public.accept_terms(null)$$, '22023', 'INVALID_TERMS_VERSION', 'null is refused');
select lives_ok($$select public.accept_terms(1)$$, 'version 1 can be accepted');
select is(public.get_my_terms_version(), 1, 'the caller reads the accepted version');
reset role;

-- now() is fixed within this test transaction; a prior timestamp exposes any overwrite.
update private.terms_acceptances set accepted_at = '2026-01-01 00:00:00+00'
where user_id = 'ac100000-0000-4000-8000-000000000001' and version = 1;
set local role authenticated;
select public.accept_terms(1);
select set_config('request.jwt.claim.sub', 'ac100000-0000-4000-8000-000000000002', true);
select is(public.get_my_terms_version(), 0, 'another caller cannot see the first acceptance');
reset role;

insert into private.terms_acceptances (user_id, version)
values ('ac100000-0000-4000-8000-000000000001', 3);

select results_eq(
  $$select version, accepted_at from private.terms_acceptances
    where user_id = 'ac100000-0000-4000-8000-000000000001' and version = 1$$,
  $$values (1, '2026-01-01 00:00:00+00'::timestamptz)$$,
  'repeating acceptance keeps the first timestamp and one row'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', 'ac100000-0000-4000-8000-000000000001', true);
select is(public.get_my_terms_version(), 3, 'the RPC returns the highest stored acceptance');
reset role;

delete from auth.users where id = 'ac100000-0000-4000-8000-000000000001';
select is(
  (select count(*) from private.terms_acceptances where user_id = 'ac100000-0000-4000-8000-000000000001'),
  0::bigint, 'account deletion removes acceptance history'
);

select * from finish();
rollback;
