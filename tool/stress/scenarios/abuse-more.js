// Part 3b: the season, rewards, social, cup, terms and presence RPCs that the
// first abuse pass never sent bad input to. Every expected refusal below was
// read from the LAST definition of that function (see the migration named next
// to it). Phases:
//   A  hostile callers (no login, stranger, member of another room): each call
//      must be refused with the named message and nothing may change (table
//      hashes before and after).
//   B  a legitimate caller sends nulls, huge, invisible, direction-control and
//      SQL-looking text, bad uuids, out-of-range numbers and bad booleans. A
//      success is a failure unless the function accepts it by design.
//   C  behaviour that needs state: terms, minimum version, reports, blocks,
//      friend requests, invites, cups and the stale-player cleanup.
import { readyRoom, teardown, must, together } from '../lib/room.js';
import { makeBots, makeAnonBot } from '../lib/users.js';
import * as shape from '../lib/shapes.js';
import { befriend, finishedRoom } from './races-social.js';

const BAD_TEXT = { huge: 'x'.repeat(200_000), zw: '​​​', rtl: '‮evil‬', nul: 'a\u0000b', sql: "'); drop table players;--" };
const BAD_NUM = [-1, 0, 2147483648, 1e12, 'NaN'];
const BAD_BOOL = ['maybe', 'nope-2', '‮true'];
const UUID = /^[0-9a-f-]{36}$/;

// Tables whose content must not change while hostile callers are refused.
const WATCHED = [
  'public.friendships', 'public.user_blocks', 'public.cups', 'public.cup_members', 'public.friend_room_invites',
  'public.room_invites', 'private.season_accounts', 'private.season_owned_items', 'private.season_roads',
  'private.season_openings', 'private.player_reports', 'private.player_looks', 'private.player_rewards',
  'private.terms_acceptances',
];

export async function stateHash(db) {
  const out = {};
  for (const t of WATCHED) {
    const row = await db.one(`select count(*)::int as n, md5(coalesce(string_agg(x::text, '|' order by x::text), '')) as h from ${t} x`);
    out[t] = `${row.n}:${row.h}`;
  }
  return out;
}

export function changedTables(before, after) {
  return Object.keys(before).filter((t) => before[t] !== after[t]);
}

/** One-field-at-a-time bad inputs for a call whose valid parameters are [params]. */
export function mutate(params, { extraNums = {} } = {}) {
  const out = [{ label: 'all nulls', p: Object.fromEntries(Object.keys(params).map((k) => [k, null])) }];
  for (const [k, v] of Object.entries(params)) {
    if (typeof v === 'string' && UUID.test(v)) out.push({ label: `${k}=not-a-uuid`, p: { ...params, [k]: 'not-a-uuid' } });
    else if (typeof v === 'string') for (const [name, bad] of Object.entries(BAD_TEXT)) out.push({ label: `${k}=${name}`, p: { ...params, [k]: bad } });
    if (typeof v === 'number') for (const bad of [...BAD_NUM, ...(extraNums[k] ?? [])]) out.push({ label: `${k}=${bad}`, p: { ...params, [k]: bad } });
    if (typeof v === 'boolean') for (const bad of BAD_BOOL) out.push({ label: `${k}=${bad}`, p: { ...params, [k]: bad } });
  }
  return out;
}

/** True when [r] is a refusal; [msg] true = any, a string = exact message, a RegExp = test. */
export function isRefusal(r, msg = true) {
  if (!r?.error) return false;
  if (msg === true) return true;
  const m = String(r.error.message ?? '');
  return msg instanceof RegExp ? msg.test(m) : m === msg;
}

const evidence = (r) => () => ({ status: r.status, error: r.error ? { code: r.error.code, message: r.error.message } : null, data: r.data });

function refuse(f, who, name, r, msg) {
  f.expect(isRefusal(r, msg), `${name} by ${who} was not refused${msg === true ? '' : ` with ${msg}`}`, evidence(r), { key: `more-${who}-${name}-${String(msg)}` });
}

function ok(f, what, r) {
  return f.expect(!r.error, `${what} failed`, evidence(r), { key: `more-ok-${what}` });
}

export async function abuseMore(ctx, rng) {
  const f = ctx.findings;
  const victim = await readyRoom(ctx, rng, 4, { prefix: 'bm' });
  const other = await readyRoom(ctx, rng, 1, { prefix: 'bo' });
  const [stranger, friendA, friendB, pa, pb, cupper] = await makeBots(ctx, 6, { prefix: 'bx' });
  const anon = makeAnonBot(ctx);
  const prev = await finishedRoom(ctx, rng, 4);
  const reporters = await readyRoom(ctx, rng, 7, { prefix: 'bq' });
  const all = [...victim.bots, ...other.bots, stranger, friendA, friendB, pa, pb, cupper, ...prev.bots, ...reporters.bots];
  let calls = 0;
  const call = async (bot, name, params) => {
    calls += 1;
    return bot.rpc(name, params);
  };
  try {
    const { host, guests, room } = victim;
    const [g0, g1, g2] = guests;

    // ---- fixtures: friends and invites, a cup, a rematch with three invites
    for (const fr of [friendA, friendB]) {
      await befriend(host, fr);
      must(await host.rpc('invite_friend_to_room', { p_room_id: room.id, p_friend_id: fr.userId }), 'invite_friend_to_room');
    }
    const inviteOf = async (bot) => shape.roomInvites(must(await bot.rpc('get_my_room_invites'), 'get_my_room_invites')).find((i) => i.room_id === room.id);
    const inviteA = await inviteOf(friendA);
    const inviteB = await inviteOf(friendB);
    f.expect(!!inviteA && !!inviteB, 'Friend invites were not listed for the invitees', { a: !!inviteA, b: !!inviteB });
    if (!inviteA || !inviteB) return 'no invites';
    await ctx.db.q("update public.friend_room_invites set created_at = now() - interval '31 minutes' where id = $1", [inviteB.id]);
    const cupId = shape.cupId(must(await host.rpc('create_cup', { p_name: 'More abuse cup' }), 'create_cup'));
    const cupCode = shape.cupDetail(must(await host.rpc('get_cup', { p_cup_id: cupId }), 'get_cup')).code;
    must(await g0.rpc('join_cup', { p_code: cupCode }), 'join_cup');
    const rematch = shape.createdRoom(must(await prev.host.rpc('create_rematch', {
      p_previous_room_id: prev.room.id, p_request_id: rng.uuid(), p_category: prev.room.category, p_max_rounds: 1, p_max_players: 4,
      p_round_duration: 60, p_host_username: prev.host.name, p_local_names: [], p_avatar_id: null, p_local_avatar_ids: [],
    }), 'create_rematch'));
    prev.host.enterRoom(rematch.room.id, rematch.hostPlayer.id);
    ctx.findings.ownRoom(rematch.room.id);
    const [r0, r1, r2] = prev.guests;

    const valid = {
      sync_my_season: {},
      buy_season_item: { p_item_id: 'mummy', p_price: 75 },
      set_my_road: { p_season_id: 'pharaohs' },
      set_my_extras: { p_name_color: 'none', p_victory_id: 'none' },
      get_friend_album: { p_user_id: host.userId },
      get_my_rewards: {},
      set_my_frame: { p_frame_id: 'plain' },
      set_my_flame: { p_enabled: false, p_fallback_avatar_id: 'a01' },
      report_player: { p_player_id: host.playerId, p_category: 'abuse', p_message_id: rng.uuid() },
      block_room_player: { p_player_id: g2.playerId },
      block_user: { p_user_id: host.userId },
      unblock_user: { p_user_id: host.userId },
      remove_friend: { p_user_id: host.userId },
      accept_terms: { p_version: 1 },
      get_my_terms_version: {},
      get_minimum_app_version: { p_platform: 'android' },
      leave_cup: { p_cup_id: cupId },
      mark_stale_players_offline: { p_room_id: room.id, p_stale_seconds: 60 },
      respond_friend_request: { p_user_id: host.userId, p_accept: true },
      send_friend_request_by_code: { p_code: 'ABCDEFGH' },
      join_cup: { p_code: cupCode },
      respond_friend_room_invite: { p_invite_id: inviteA.id, p_accept: true },
      respond_rematch_invite: { p_room_id: rematch.room.id, p_accept: true },
      create_cup: { p_name: 'Abuse cup' },
    };

    // ---- A: hostile callers
    const before = await stateHash(ctx.db);
    for (const [name, params] of Object.entries(valid)) {
      if (name === 'get_minimum_app_version') continue; // granted to anon on purpose, see phase C
      refuse(f, 'no login', name, await call(anon, name, params), true);
    }
    const hostile = (bot, who, rows) => rows.reduce(async (prevRun, [name, params, msg]) => {
      await prevRun;
      refuse(f, who, name, await call(bot, name, params), msg);
    }, Promise.resolve());
    await hostile(stranger, 'stranger', [
      ['mark_stale_players_offline', valid.mark_stale_players_offline, 'ROOM_MEMBER_REQUIRED'],
      ['report_player', { p_player_id: g0.playerId, p_category: 'abuse', p_message_id: null }, 'REPORT_TARGET_UNAVAILABLE'],
      ['block_room_player', { p_player_id: g0.playerId }, 'REPORT_TARGET_UNAVAILABLE'],
      ['respond_friend_room_invite', { p_invite_id: inviteA.id, p_accept: true }, 'INVITE_NOT_FOUND'],
      ['respond_friend_room_invite', { p_invite_id: inviteA.id, p_accept: false }, 'INVITE_NOT_FOUND'],
      ['respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true }, 'INVITE_NOT_FOUND'],
      ['respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: false }, 'INVITE_NOT_FOUND'],
      ['leave_cup', { p_cup_id: cupId }, 'CUP_NOT_FOUND'],
      ['join_cup', { p_code: 'ZZZZZZZZ' }, 'CUP_NOT_FOUND'],
      ['get_friend_album', { p_user_id: host.userId }, 'ALBUM_UNAVAILABLE'],
      ['respond_friend_request', { p_user_id: host.userId, p_accept: true }, 'FRIEND_REQUEST_NOT_FOUND'],
      ['send_friend_request_by_code', { p_code: 'ABCDEFGH' }, 'FRIEND_CODE_NOT_FOUND'],
      ['mark_stale_players_offline', { p_room_id: rng.uuid(), p_stale_seconds: 60 }, 'ROOM_NOT_FOUND'],
    ]);
    await hostile(other.host, 'member of another room', [
      ['mark_stale_players_offline', valid.mark_stale_players_offline, 'ROOM_MEMBER_REQUIRED'],
      ['report_player', { p_player_id: g0.playerId, p_category: 'abuse', p_message_id: null }, 'REPORT_TARGET_UNAVAILABLE'],
      ['block_room_player', { p_player_id: g0.playerId }, 'REPORT_TARGET_UNAVAILABLE'],
      ['respond_friend_room_invite', { p_invite_id: inviteA.id, p_accept: true }, 'INVITE_NOT_FOUND'],
      ['respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true }, 'INVITE_NOT_FOUND'],
      ['leave_cup', { p_cup_id: cupId }, 'CUP_NOT_FOUND'],
    ]);
    // A real invitee cannot answer somebody else's invite id for the same room.
    refuse(f, 'the other invitee', 'respond_friend_room_invite', await call(friendB, 'respond_friend_room_invite', { p_invite_id: inviteA.id, p_accept: true }), 'INVITE_NOT_FOUND');
    const changed = changedTables(before, await stateHash(ctx.db));
    f.expect(changed.length === 0, 'Refused hostile calls changed stored data', { changed }, { key: 'more-hostile-changed' });

    // ---- B: bad input from a legitimate member
    const me = g1;
    const specs = [
      ['buy_season_item', {}], ['set_my_road', {}], ['set_my_extras', { nullsOk: true }], ['get_friend_album', {}],
      ['set_my_frame', {}], ['set_my_flame', { nullsOk: true }], ['report_player', {}], ['block_room_player', {}],
      ['block_user', {}], ['unblock_user', { anyOk: true }], ['remove_friend', { anyOk: true }], ['accept_terms', {}],
      ['get_minimum_app_version', { anyOk: true }], ['leave_cup', {}], ['respond_friend_request', {}], ['send_friend_request_by_code', {}],
      ['join_cup', {}], ['respond_friend_room_invite', {}], ['respond_rematch_invite', {}], ['create_cup', { invisibleWarn: true }],
      ['mark_stale_players_offline', { extra: { p_stale_seconds: [14, 3601] } }],
    ];
    let tried = 0;
    for (const [name, spec] of specs) {
      for (const m of mutate(valid[name], { extraNums: spec.extra ?? {} })) {
        const r = await call(me, name, m.p);
        tried += 1;
        const accepted = !r.error;
        if (!accepted) continue;
        if (spec.anyOk || (spec.nullsOk && m.label === 'all nulls')) continue;
        if (spec.invisibleWarn && /zw|rtl/.test(m.label)) {
          f.warn('Invisible or direction-override text accepted in a cup name', { label: m.label, stored: r.data }, { key: 'more-cup-invisible' });
          continue;
        }
        f.fail(`${name} accepted bad input (${m.label})`, { status: r.status, data: r.data }, { key: `more-bad-${name}-${m.label}` });
      }
    }
    // The cup the loop may have made by accident of invisible names must not block the rest.
    const afterBad = await ctx.db.one('select count(*)::int as n from public.cup_members where user_id = $1 and left_at is null', [me.userId]);
    f.expect(afterBad.n <= 2, 'Bad cup names left too many memberships', afterBad, { key: 'more-cup-members' });

    // ---- C1: terms and minimum version
    refuse(f, 'a member', 'accept_terms', await call(me, 'accept_terms', { p_version: 0 }), 'INVALID_TERMS_VERSION');
    refuse(f, 'a member', 'accept_terms', await call(me, 'accept_terms', { p_version: 2 }), 'INVALID_TERMS_VERSION');
    refuse(f, 'a member', 'accept_terms', await call(me, 'accept_terms', { p_version: null }), 'INVALID_TERMS_VERSION');
    const t0 = await call(me, 'get_my_terms_version', {});
    f.expect(t0.data === 0, 'A new account had a terms version', evidence(t0), { key: 'more-terms-0' });
    ok(f, 'accept_terms 1', await call(me, 'accept_terms', { p_version: 1 }));
    ok(f, 'accept_terms 1 again', await call(me, 'accept_terms', { p_version: 1 }));
    const t1 = await call(me, 'get_my_terms_version', {});
    f.expect(t1.data === 1, 'accept_terms did not store version 1', evidence(t1), { key: 'more-terms-1' });
    for (const [who, bot] of [['no login', anon], ['member', me]]) {
      for (const platform of ['android', 'ios', 'windows', null, BAD_TEXT.zw, BAD_TEXT.rtl, BAD_TEXT.huge]) {
        const r = await call(bot, 'get_minimum_app_version', { p_platform: platform });
        f.expect(!r.error && /^\d{1,4}\.\d{1,4}\.\d{1,4}$/.test(String(r.data)), `get_minimum_app_version gave no version for ${who}`, evidence(r), { key: `more-minver-${who}` });
      }
    }

    // ---- C2: stale cleanup never treats a fresh player as stale
    // Heartbeat first: the fixtures above may have taken longer than a minute.
    await Promise.all(victim.bots.map((b) => b.setPresence(true)));
    const online = async () => (await ctx.db.one('select count(*) filter (where is_online)::int as n from public.players where room_id = $1', [room.id])).n;
    const online0 = await online();
    for (const secs of [15, 59, 60]) {
      const r = await call(host, 'mark_stale_players_offline', { p_room_id: room.id, p_stale_seconds: secs });
      f.expect(!r.error && r.data === 0, `mark_stale_players_offline(${secs}) removed fresh players`, evidence(r), { key: `more-stale-${secs}` });
    }
    f.expect((await online()) === online0, 'Fresh players went offline after mark_stale_players_offline', { before: online0 }, { key: 'more-stale-online' });
    for (const secs of [null, 14, 0, -1, 3601]) {
      refuse(f, 'a member', `mark_stale_players_offline(${secs})`, await call(host, 'mark_stale_players_offline', { p_room_id: room.id, p_stale_seconds: secs }), 'INVALID_STALE_SECONDS');
    }
    for (const secs of [2147483648, 1e12]) {
      refuse(f, 'a member', `mark_stale_players_offline(${secs})`, await call(host, 'mark_stale_players_offline', { p_room_id: room.id, p_stale_seconds: secs }), true);
    }

    // ---- C3: reports and blocks
    const rep = reporters.host;
    const targets = reporters.guests;
    const first = [];
    for (const t of targets.slice(0, 5)) first.push(await call(rep, 'report_player', { p_player_id: t.playerId, p_category: 'spam', p_message_id: null }));
    f.expect(first.every((r) => !r.error), 'The first five reports were refused', first.map((r) => r.error?.message), { key: 'more-report-five' });
    refuse(f, 'a reporter over 5 an hour', 'report_player', await call(rep, 'report_player', { p_player_id: targets[5].playerId, p_category: 'spam', p_message_id: null }), 'REPORT_RATE_LIMITED');
    const again = await call(rep, 'report_player', { p_player_id: targets[0].playerId, p_category: 'abuse', p_message_id: null });
    f.expect(!again.error && again.data === first[0].data, 'Repeating a report was not answered with the same report', evidence(again), { key: 'more-report-repeat' });
    refuse(f, 'a member', 'report_player (self)', await call(rep, 'report_player', { p_player_id: rep.playerId, p_category: 'spam', p_message_id: null }), 'REPORT_TARGET_UNAVAILABLE');
    refuse(f, 'a member', 'report_player (other room)', await call(rep, 'report_player', { p_player_id: other.host.playerId, p_category: 'spam', p_message_id: null }), 'REPORT_TARGET_UNAVAILABLE');
    refuse(f, 'a member', 'report_player (unknown message)', await call(rep, 'report_player', { p_player_id: targets[5].playerId, p_category: 'spam', p_message_id: rng.uuid() }), 'REPORT_TARGET_UNAVAILABLE');
    for (const category of ['bogus', null, '']) {
      refuse(f, 'a member', `report_player (category ${category})`, await call(rep, 'report_player', { p_player_id: targets[5].playerId, p_category: category, p_message_id: null }), 'INVALID_REPORT_CATEGORY');
    }
    refuse(f, 'a member', 'block_room_player (self)', await call(rep, 'block_room_player', { p_player_id: rep.playerId }), 'REPORT_TARGET_UNAVAILABLE');
    ok(f, 'block_room_player', await call(rep, 'block_room_player', { p_player_id: targets[5].playerId }));
    ok(f, 'block_room_player again', await call(rep, 'block_room_player', { p_player_id: targets[5].playerId }));
    const blockedRows = await ctx.db.one('select count(*)::int as n from public.user_blocks where blocker_id = $1 and blocked_id = $2', [rep.userId, targets[5].userId]);
    f.expect(blockedRows.n === 1, 'block_room_player did not store exactly one block', blockedRows, { key: 'more-block-row' });

    // ---- C4: friends and blocks between two fresh accounts
    const overview = async (bot) => shape.friendCode(must(await bot.rpc('get_friends_overview'), 'get_friends_overview'));
    const codeA = await overview(pa);
    const codeB = await overview(pb);
    const friendRow = () => ctx.db.one('select status from public.friendships where user_low = least($1::uuid, $2::uuid) and user_high = greatest($1::uuid, $2::uuid)', [pa.userId, pb.userId]);
    refuse(f, 'a member', 'send_friend_request_by_code (own code)', await call(pa, 'send_friend_request_by_code', { p_code: codeA }), 'CANNOT_ADD_SELF');
    refuse(f, 'a member', 'block_user (self)', await call(pa, 'block_user', { p_user_id: pa.userId }), 'CANNOT_ADD_SELF');
    refuse(f, 'a member', 'block_user (unknown)', await call(pa, 'block_user', { p_user_id: rng.uuid() }), 'PLAYER_NOT_FOUND');
    refuse(f, 'a member', 'respond_friend_request (nobody asked)', await call(pa, 'respond_friend_request', { p_user_id: pb.userId, p_accept: true }), 'FRIEND_REQUEST_NOT_FOUND');
    refuse(f, 'a member', 'respond_friend_request (self)', await call(pa, 'respond_friend_request', { p_user_id: pa.userId, p_accept: true }), 'FRIEND_REQUEST_NOT_FOUND');
    ok(f, 'block_user', await call(pb, 'block_user', { p_user_id: pa.userId }));
    const sentToBlocker = await call(pa, 'send_friend_request_by_code', { p_code: codeB });
    f.expect(!sentToBlocker.error && sentToBlocker.data?.status === 'sent' && !(await friendRow()), 'A request to someone who blocked me left a row or told me so', evidence(sentToBlocker), { key: 'more-blocked-request' });
    refuse(f, 'the blocker', 'send_friend_request_by_code (I blocked them)', await call(pb, 'send_friend_request_by_code', { p_code: codeA }), 'UNBLOCK_FIRST');
    ok(f, 'unblock_user', await call(pb, 'unblock_user', { p_user_id: pa.userId }));
    ok(f, 'unblock_user again', await call(pb, 'unblock_user', { p_user_id: pa.userId }));
    const sent = await call(pa, 'send_friend_request_by_code', { p_code: codeB });
    f.expect(!sent.error && sent.data?.status === 'sent' && (await friendRow())?.status === 'pending', 'A friend request was not stored as pending', evidence(sent), { key: 'more-request-pending' });
    refuse(f, 'the requester', 'respond_friend_request (own request)', await call(pa, 'respond_friend_request', { p_user_id: pb.userId, p_accept: true }), 'FRIEND_REQUEST_NOT_FOUND');
    ok(f, 'remove_friend by a stranger', await call(stranger, 'remove_friend', { p_user_id: pa.userId }));
    f.expect((await friendRow())?.status === 'pending', 'A stranger removed a pending request', await friendRow(), { key: 'more-stranger-remove' });
    ok(f, 'respond_friend_request accept', await call(pb, 'respond_friend_request', { p_user_id: pa.userId, p_accept: true }));
    ok(f, 'respond_friend_request accept again', await call(pb, 'respond_friend_request', { p_user_id: pa.userId, p_accept: true }));
    ok(f, 'remove_friend', await call(pa, 'remove_friend', { p_user_id: pb.userId }));
    f.expect(!(await friendRow()), 'remove_friend left the friendship', await friendRow(), { key: 'more-remove-row' });
    ok(f, 'remove_friend with null', await call(pa, 'remove_friend', { p_user_id: null }));
    ok(f, 'unblock_user with self', await call(pa, 'unblock_user', { p_user_id: pa.userId }));

    // ---- C5: invites
    refuse(f, 'a friend', 'respond_friend_room_invite (older than 30 minutes)', await call(friendB, 'respond_friend_room_invite', { p_invite_id: inviteB.id, p_accept: true }), 'INVITE_EXPIRED');
    ok(f, 'decline an expired invite', await call(friendB, 'respond_friend_room_invite', { p_invite_id: inviteB.id, p_accept: false }));
    const declined = await ctx.db.one('select status from public.friend_room_invites where id = $1', [inviteB.id]);
    f.expect(declined?.status === 'declined', 'Declining an expired invite did not store declined', declined, { key: 'more-decline-expired' });
    refuse(f, 'a friend', 'respond_friend_room_invite (declined)', await call(friendB, 'respond_friend_room_invite', { p_invite_id: inviteB.id, p_accept: true }), 'INVITE_NOT_FOUND');
    ok(f, 'block_user (invite sender)', await call(r2, 'block_user', { p_user_id: prev.host.userId }));
    refuse(f, 'a blocked invitee', 'respond_rematch_invite', await call(r2, 'respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true }), 'INVITE_NOT_FOUND');
    const nullAccept = await call(r1, 'respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: null });
    f.expect(!nullAccept.error && nullAccept.data === null, 'A null answer to a rematch invite was not a decline', evidence(nullAccept), { key: 'more-null-accept' });
    const decl = await ctx.db.one('select status from public.room_invites where room_id = $1 and user_id = $2', [rematch.room.id, r1.userId]);
    f.expect(decl?.status === 'declined', 'A null answer did not store declined', decl, { key: 'more-null-accept-row' });
    const acc = await call(r0, 'respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true });
    if (ok(f, 'respond_rematch_invite accept', acc)) r0.enterRoom(rematch.room.id, acc.data?.player?.id ?? null);
    const doubleAcc = await together([() => call(r0, 'respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true }), () => call(r0, 'respond_rematch_invite', { p_room_id: rematch.room.id, p_accept: true })]);
    f.expect(doubleAcc.every((r) => !r.error && r.data?.player?.id === acc.data?.player?.id), 'Accepting a rematch twice gave another seat', doubleAcc.map((r) => r.error?.message ?? r.data?.player?.id), { key: 'more-rematch-twice' });
    const nullInvite = await call(friendA, 'respond_friend_room_invite', { p_invite_id: inviteA.id, p_accept: null });
    f.expect(!nullInvite.error && nullInvite.data === null, 'A null answer to a friend invite was not a decline', evidence(nullInvite), { key: 'more-null-invite' });

    // ---- C6: cups
    ok(f, 'leave_cup', await call(g0, 'leave_cup', { p_cup_id: cupId }));
    ok(f, 'leave_cup again', await call(g0, 'leave_cup', { p_cup_id: cupId }));
    const left = await ctx.db.one('select count(*)::int as n from public.cup_members where cup_id = $1 and user_id = $2 and left_at is not null', [cupId, g0.userId]);
    f.expect(left.n === 1, 'leave_cup did not mark the member as left once', left, { key: 'more-leave-cup' });
    ok(f, 'join_cup after leaving', await call(g0, 'join_cup', { p_code: cupCode.toLowerCase() }));
    ok(f, 'join_cup twice', await call(g0, 'join_cup', { p_code: ` ${cupCode.slice(0, 4)}-${cupCode.slice(4)} ` }));
    for (const name of ['', ' ', 'a', 'x'.repeat(25), 'tab\there', 'line\nbreak']) {
      refuse(f, 'a member', `create_cup(${JSON.stringify(name).slice(0, 12)})`, await call(cupper, 'create_cup', { p_name: name }), 'INVALID_CUP_NAME');
    }
    const made = [];
    for (let i = 1; i <= 5; i++) made.push(await call(cupper, 'create_cup', { p_name: `Limit cup ${i}` }));
    f.expect(made.every((r) => !r.error), 'Five cups were not allowed', made.map((r) => r.error?.message), { key: 'more-cups-five' });
    refuse(f, 'a member with 5 cups', 'create_cup', await call(cupper, 'create_cup', { p_name: 'Limit cup 6' }), 'CUP_LIMIT_REACHED');
    refuse(f, 'a member with 5 cups', 'join_cup', await call(cupper, 'join_cup', { p_code: cupCode }), 'CUP_LIMIT_REACHED');
    const sameName = await call(cupper, 'create_cup', { p_name: 'Limit cup 5' });
    f.expect(!sameName.error && sameName.data?.id === made[4].data?.id, 'create_cup retried within 10 seconds made another cup', evidence(sameName), { key: 'more-cup-retry' });

    // ---- C7: own rewards answers keep their shape
    const rewards = await call(me, 'get_my_rewards', {});
    f.expect(!rewards.error && Array.isArray(rewards.data?.items), 'get_my_rewards had no items', evidence(rewards), { key: 'more-rewards' });
    ok(f, 'set_my_frame plain', await call(me, 'set_my_frame', { p_frame_id: 'plain' }));
    return `${calls} calls (${tried} bad-input calls)`;
  } finally {
    await teardown(all);
  }
}
