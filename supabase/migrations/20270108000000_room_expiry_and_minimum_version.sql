create table private.app_minimum_versions (
  platform text primary key check (platform in ('android', 'ios')),
  version text not null check (version ~ '^(0|[1-9][0-9]{0,3})(\.(0|[1-9][0-9]{0,3})){2}$')
);

alter table private.app_minimum_versions enable row level security;
revoke all on private.app_minimum_versions from public, anon, authenticated, service_role;

insert into private.app_minimum_versions (platform, version)
values ('android', '0.0.0'), ('ios', '0.0.0');

create function public.get_minimum_app_version(p_platform text)
returns text
language sql stable security definer
set search_path to ''
as $$
  select coalesce((
    select v.version
    from private.app_minimum_versions v
    where v.platform = p_platform
  ), '0.0.0');
$$;

revoke all on function public.get_minimum_app_version(text) from public, anon, authenticated, service_role;
grant execute on function public.get_minimum_app_version(text) to anon, authenticated;

create function private.expire_abandoned_rooms()
returns integer
language plpgsql volatile security definer
set search_path to ''
as $$
declare
  v_now timestamptz := statement_timestamp();
  v_room_id uuid;
  v_finished integer := 0;
begin
  -- With no online heartbeat, use the latest room or seat creation time.
  -- Offline heartbeats do not extend the room's lifetime.
  for v_room_id in
    select candidate.id
    from (
      select batch.id
      from (
        select r.id,
          coalesce(
            max(greatest(p.last_seen_at, pp.last_seen_at)) filter (where p.is_online is true),
            greatest(r.created_at, max(p.created_at))
          ) as last_activity,
          v_now - case r.status
            when 'waiting' then interval '60 minutes' else interval '120 minutes' end as cutoff
        from public.rooms r
        left join public.players p on p.room_id = r.id
        left join private.player_presence pp on pp.player_id = p.id and p.is_online is true
        where r.game_mode = 'online' and r.status in ('waiting', 'active')
        group by r.id
      ) batch
      where batch.last_activity < batch.cutoff
      order by batch.last_activity, batch.id
      limit 5
    ) candidate
    order by candidate.id
  loop
    begin
      -- Match private.lock_room's advisory key and row lock order.
      if not pg_try_advisory_xact_lock(hashtextextended(v_room_id::text, 0)) then
        continue;
      end if;

      perform 1 from public.rooms r where r.id = v_room_id for update skip locked;
      if not found then
        continue;
      end if;

      -- A separate statement sees heartbeats committed before the lock.
      perform 1
      from public.rooms r
      left join public.players p on p.room_id = r.id
      left join private.player_presence pp on pp.player_id = p.id and p.is_online is true
      where r.id = v_room_id and r.game_mode = 'online' and r.status in ('waiting', 'active')
      group by r.id
      having coalesce(
        max(greatest(p.last_seen_at, pp.last_seen_at)) filter (where p.is_online is true),
        greatest(r.created_at, max(p.created_at))
      ) < v_now - case r.status
        when 'waiting' then interval '60 minutes' else interval '120 minutes' end;
      if not found then
        continue;
      end if;

      update public.players p
      set is_online = false
      where p.room_id = v_room_id and p.is_online is true;
      if not found then
        perform public.reconcile_room_after_presence_change(v_room_id);
      end if;

      if exists (select 1 from public.rooms r where r.id = v_room_id and r.status = 'finished') then
        v_finished := v_finished + 1;
      end if;
    exception when others then
      raise warning 'Room expiry failed (%)', sqlstate;
    end;
  end loop;

  return v_finished;
end;
$$;

revoke all on function private.expire_abandoned_rooms() from public, anon, authenticated, service_role;

create extension if not exists pg_cron with schema pg_catalog;
revoke all on schema cron from public, anon, authenticated, service_role;
grant usage on schema cron to postgres;
grant all privileges on all tables in schema cron to postgres;

select cron.schedule(
  'expire-abandoned-rooms', '*/10 * * * *',
  'select private.expire_abandoned_rooms()'
);

select cron.schedule(
  'job-run-details-cleanup', '0 0 * * *',
  $$delete from cron.job_run_details where end_time < now() - interval '7 days'$$
);

notify pgrst, 'reload schema';
