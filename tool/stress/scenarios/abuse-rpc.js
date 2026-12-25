// Part 3a: every RPC with no login, a stranger, a member of another room,
// players who left, the wrong phase, nulls, huge/invisible strings and
// numbers out of range.
import { readyRoom, startRound, leave, joinRoom, teardown, must, chat } from '../lib/room.js';
import { makeBots, makeAnonBot } from '../lib/users.js';

const isEmpty = (d) =>
  d === null || d === undefined || d === '' || (Array.isArray(d) && d.length === 0) ||
  (typeof d === 'object' && !Array.isArray(d) && Object.values(d).every((v) => v === null || v === false || v === 0 || (Array.isArray(v) && !v.length)));

/** kind: secret | room | host | member | global */
function catalog(fx) {
  const room = fx.room.id;
  const round = fx.roundId;
  return [
    ['get_round_for_player_v2', 'secret', { p_round_id: round }],
    ['get_round_for_player', 'secret', { p_round_id: round }],
    ['get_vote_state', 'secret', { p_round_id: round }],
    ['get_local_role_reveal_bundle', 'secret', { p_round_id: round }],
    ['get_current_round_id', 'room', { p_room_id: room }],
    ['list_chat_messages', 'room', { p_room_id: room, p_round_id: round, p_before_created_at: null, p_before_id: null, p_limit: 30 }],
    ['get_room_cup', 'room', { p_room_id: room }],
    ['get_room_friend_relations', 'room', { p_room_id: room }],
    ['start_game', 'host', { p_room_id: room }],
    ['advance_to_voting', 'host', { p_round_id: round }],
    ['finalize_voting', 'host', { p_round_id: round, p_reason: 'host_skip' }],
    ['create_next_round', 'host', { p_room_id: room, p_expected_round_number: 2 }],
    ['finish_game', 'host', { p_room_id: room }],
    ['extend_local_role_reveal', 'host', { p_round_id: round, p_seconds: 30 }],
    ['set_room_cup', 'host', { p_room_id: room, p_cup_id: null }],
    ['reconcile_room_after_presence_change', 'host', { p_room_id: room }],
    ['send_chat_message', 'member', { p_room_id: room, p_round_id: round, p_content: 'hello' }],
    ['set_player_muted', 'member', { p_room_id: room, p_muted_player_id: fx.host.playerId, p_muted: true }],
    ['report_chat_message', 'member', { p_message_id: fx.messageId, p_reason: 'spam' }],
    ['invite_friend_to_room', 'member', { p_room_id: room, p_friend_id: fx.host.userId }],
    ['mark_stale_players_offline', 'member', { p_room_id: room, p_stale_seconds: 15 }],
    ['send_friend_request_to_player', 'member', { p_player_id: fx.host.playerId }],
    ['create_rematch', 'host', { p_previous_room_id: room, p_request_id: fx.rng.uuid(), p_category: fx.room.category, p_max_rounds: 1, p_max_players: 4, p_round_duration: 60, p_host_username: 'xx', p_local_names: [], p_avatar_id: null, p_local_avatar_ids: [] }],
    ['get_friend_history', 'member', { p_friend_id: fx.host.userId }],
    ['get_cup', 'room', { p_cup_id: fx.cupId }],
    ['get_my_stats', 'global', {}],
    ['get_my_cups', 'global', {}],
    ['get_friends_overview', 'global', {}],
    ['get_my_room_invites', 'global', {}],
    ['sync_my_weekly_challenges', 'global', {}],
    ['get_server_time', 'global', {}],
  ];
}

const BAD_TEXT = { huge: 'x'.repeat(200_000), zw: '​​​', rtl: '‮evil‬', nul: 'a\u0000b', sql: "'); drop table players;--" };
const BAD_NUM = [-1, 0, 2147483648, 1e12, 'NaN'];

function mutations(params) {
  const out = [{ label: 'all nulls', p: Object.fromEntries(Object.keys(params).map((k) => [k, null])) }];
  for (const [k, v] of Object.entries(params)) {
    if (typeof v === 'string' && !/^[0-9a-f-]{36}$/.test(v)) for (const [name, bad] of Object.entries(BAD_TEXT)) out.push({ label: `${k}=${name}`, p: { ...params, [k]: bad } });
    if (typeof v === 'string' && /^[0-9a-f-]{36}$/.test(v)) out.push({ label: `${k}=not-a-uuid`, p: { ...params, [k]: 'not-a-uuid' } });
    if (typeof v === 'number') for (const bad of BAD_NUM) out.push({ label: `${k}=${bad}`, p: { ...params, [k]: bad } });
  }
  return out;
}

async function fixture(ctx, rng) {
  const victim = await readyRoom(ctx, rng, 5, { prefix: 'av' });
  const other = await readyRoom(ctx, rng, 4, { prefix: 'ao' });
  const [stranger, earlyLeaver] = await makeBots(ctx, 2, { prefix: 'ax' });
  must(await joinRoom(earlyLeaver, victim.room.room_code), 'join_room');
  await leave(earlyLeaver);
  const cup = must(await victim.host.rpc('create_cup', { p_name: 'Abuse cup' }), 'create_cup');
  must(await victim.host.rpc('set_room_cup', { p_room_id: victim.room.id, p_cup_id: cup.id }), 'set_room_cup');
  const { roundId } = await startRound(ctx, victim);
  const msg = must(await chat(victim.guests[0], victim.room.id, roundId, 'fixture'), 'send_chat_message');
  const lateLeaver = victim.guests[3];
  await leave(lateLeaver);
  return { ...victim, rng, roundId, messageId: msg.id, cupId: cup.id, other, stranger, earlyLeaver, lateLeaver, anon: makeAnonBot(ctx) };
}

export async function abuseRpc(ctx, rng) {
  const f = ctx.findings;
  const fx = await fixture(ctx, rng);
  try {
    const actors = [
      ['no login', fx.anon, ['secret', 'room', 'host', 'member', 'global']],
      ['stranger', fx.stranger, ['secret', 'room', 'host', 'member']],
      ['member of another room', fx.other.host, ['secret', 'room', 'host', 'member']],
      ['player who left before start', fx.earlyLeaver, ['secret', 'host', 'member']],
      ['player who left mid-round', fx.lateLeaver, ['host', 'member']],
      ['non-host member', fx.guests[0], ['host']],
    ];
    for (const [who, bot, kinds] of actors) {
      for (const [name, kind, params] of catalog(fx)) {
        if (!kinds.includes(kind)) continue;
        if (who === 'no login' && name === 'get_server_time') continue;
        // Membership (not presence) is enough by design for these: a player
        // who went offline is still a member of the room.
        if (who.startsWith('player who left') && ['set_player_muted', 'report_chat_message', 'send_friend_request_to_player', 'get_friend_history'].includes(name)) continue;
        const r = await bot.rpc(name, params);
        const reads = kind === 'secret' || kind === 'room' || kind === 'global';
        const ok = r.error ? true : reads ? isEmpty(r.data) : false;
        f.expect(ok, `RPC ${name} allowed for ${who}`, { status: r.status, data: r.data }, { key: `abuse-${who}-${name}` });
      }
    }
    // Wrong phase for the real host (round is in 'hints').
    for (const [name, params, why] of [
      ['finalize_voting', { p_round_id: fx.roundId, p_reason: 'all_votes' }, 'finalize in hints'],
      ['create_next_round', { p_room_id: fx.room.id, p_expected_round_number: 2 }, 'next round before results'],
      ['extend_local_role_reveal', { p_round_id: fx.roundId, p_seconds: 30 }, 'local-only RPC in an online room'],
      ['set_room_cup', { p_room_id: fx.room.id, p_cup_id: null }, 'cup change after start'],
    ]) {
      const r = await fx.host.rpc(name, params);
      f.expect(!!r.error, `Wrong phase accepted: ${why}`, { name, data: r.data });
    }
    // Bad inputs from a legitimate member: never a 5xx (counted globally), invisible text reported.
    let tried = 0;
    for (const [name, , params] of catalog(fx)) {
      if (['finish_game', 'create_rematch', 'reconcile_room_after_presence_change'].includes(name)) continue;
      for (const m of mutations(params)) {
        const r = await fx.guests[0].rpc(name, m.p);
        tried += 1;
        if (!r.error && name === 'send_chat_message' && /zw|rtl|nul/.test(m.label)) {
          f.warn('Invisible or direction-override text accepted in chat', { label: m.label, stored: r.data?.content });
        }
      }
    }
    for (const [label, name] of [['zw', BAD_TEXT.zw], ['rtl', BAD_TEXT.rtl]]) {
      const r = await fx.stranger.rpc('create_room', { p_request_id: rng.uuid(), p_category: fx.room.category, p_max_rounds: 1, p_max_players: 4,
        p_round_duration: 60, p_game_mode: 'online', p_host_username: name, p_local_names: [], p_avatar_id: null, p_local_avatar_ids: [] });
      if (!r.error) {
        f.warn('Invisible or direction-override host name accepted by create_room', { label });
        f.ownRoom(r.data.room.id);
        await fx.stranger.from('players').update({ is_online: false }).eq('room_id', r.data.room.id).eq('user_id', fx.stranger.userId);
      }
    }
    return `${tried} bad-input calls`;
  } finally {
    await teardown([...fx.bots, ...fx.other.bots, fx.stranger, fx.earlyLeaver]);
  }
}
