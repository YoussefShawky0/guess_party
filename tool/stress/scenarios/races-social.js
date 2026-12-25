// Part 2c: rematch, friends, cups and chat races.
import { readyRoom, startRound, toVoting, vote, pickTarget, together, okCount, codes, teardown, joinRoom, chat, must, roomParams } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import * as shape from '../lib/shapes.js';

async function finishedRoom(ctx, rng, n) {
  const s = await readyRoom(ctx, rng, n, { maxRounds: 1, prefix: 'rm' });
  const { roundId, truth } = await startRound(ctx, s);
  await toVoting(s, roundId);
  await Promise.all(s.bots.map((b) => vote(b, roundId, pickTarget(rng, truth.participants, b.playerId))));
  must(await s.host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'all_votes' }), 'finalize');
  must(await s.host.rpc('finish_game', { p_room_id: s.room.id }), 'finish_game');
  return s;
}

async function befriend(a, b) {
  const code = shape.friendCode(must(await b.rpc('get_friends_overview'), 'get_friends_overview'));
  must(await a.rpc('send_friend_request_by_code', { p_code: code }), 'send_friend_request_by_code');
  must(await b.rpc('respond_friend_request', { p_user_id: a.userId, p_accept: true }), 'respond_friend_request');
}

export const socialRaces = [
  {
    name: 'race: rematch twice',
    async run(ctx, rng) {
      const s = await finishedRoom(ctx, rng, 4);
      try {
        const base = roomParams(rng, ctx, s.host, { maxRounds: 1 });
        const params = { ...base, p_previous_room_id: s.room.id };
        delete params.p_game_mode;
        const other = { ...params, p_request_id: rng.uuid() };
        const res = await together([
          () => s.host.rpc('create_rematch', params),
          () => s.host.rpc('create_rematch', params),
          () => s.host.rpc('create_rematch', other),
        ]);
        ctx.findings.expect(!res[0].error && res[0].data?.room?.id === res[1].data?.room?.id, 'create_rematch retried gave two rooms', codes(res));
        if (!res[2].error && res[2].data.room.id !== res[0].data.room.id) {
          ctx.findings.info('Two rematch taps with different request ids make two rematch rooms (invites to both)', { rooms: [res[0].data.room.id, res[2].data.room.id] });
        }
        for (const r of res) if (!r.error) ctx.findings.ownRoom(r.data.room.id);
        const roomId = res[0].data.room.id;
        const guest = s.guests[0];
        const acc = await together([
          () => guest.rpc('respond_rematch_invite', { p_room_id: roomId, p_accept: true }),
          () => guest.rpc('respond_rematch_invite', { p_room_id: roomId, p_accept: true }),
        ]);
        ctx.findings.expect(okCount(acc) === 2 && acc[0].data.player.id === acc[1].data.player.id, 'Accepting a rematch twice made two players', codes(acc));
        const rows = await ctx.db.one('select count(*)::int as n from public.players where room_id = $1 and user_id = $2', [roomId, guest.userId]);
        ctx.findings.expect(rows.n === 1, 'Duplicate player rows after a double rematch accept', rows);
        // Leave the rematch rooms the way the app does (own presence row).
        for (const r of res.filter((x) => !x.error)) {
          for (const b of [guest, s.host]) {
            await b.from('players').update({ is_online: false, last_seen_at: new Date().toISOString() }).eq('room_id', r.data.room.id).eq('user_id', b.userId);
          }
        }
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: two invites accepted at once',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 3, { maxPlayers: 4, prefix: 'iv' });
      const friends = await makeBots(ctx, 2, { prefix: 'fr' });
      try {
        for (const f of friends) await befriend(s.host, f);
        for (const f of friends) must(await s.host.rpc('invite_friend_to_room', { p_room_id: s.room.id, p_friend_id: f.userId }), 'invite');
        const invites = await Promise.all(friends.map(async (f) => shape.roomInvites(must(await f.rpc('get_my_room_invites'), 'get_my_room_invites')).find((i) => i.room_id === s.room.id)));
        ctx.findings.expect(invites.every(Boolean), 'Invite not listed for the invitee', invites);
        const res = await together([
          ...friends.map((f, i) => () => f.rpc('respond_friend_room_invite', { p_invite_id: invites[i].id, p_accept: true })),
          () => friends[0].rpc('respond_friend_room_invite', { p_invite_id: invites[0].id, p_accept: true }),
        ]);
        const joined = await ctx.db.q('select user_id from public.players where room_id = $1 and user_id = any($2::uuid[])', [s.room.id, friends.map((f) => f.userId)]);
        ctx.findings.expect(joined.length === 1, 'Last seat via invites: not exactly one friend joined', { joined, codes: codes(res) });
        ctx.findings.expect(res.every((r) => !r.error || ['ROOM_FULL', 'INVITE_NOT_FOUND'].includes(r.code)), 'Invite race: unexpected error', codes(res));
        for (const f of friends) if (joined.some((j) => j.user_id === f.userId)) f.enterRoom(s.room.id, null);
      } finally {
        await teardown([...s.bots, ...friends]);
      }
    },
  },
  {
    name: 'race: join_cup for the last place',
    async run(ctx, rng) {
      const members = await makeBots(ctx, 15, { prefix: 'cup' });
      const [owner, ...rest] = members;
      const cup = shape.cupId(must(await owner.rpc('create_cup', { p_name: `Race ${rng.token('c')}`.slice(0, 24) }), 'create_cup'));
      const code = shape.cupDetail(must(await owner.rpc('get_cup', { p_cup_id: cup }), 'get_cup')).code;
      for (const m of rest.slice(0, 10)) must(await m.rpc('join_cup', { p_code: code }), 'join_cup');
      const last = rest.slice(10);
      const res = await together([...last.map((m) => () => m.rpc('join_cup', { p_code: code })), () => last[0].rpc('join_cup', { p_code: code })]);
      const active = await ctx.db.one('select count(*)::int as n from public.cup_members where cup_id = $1 and user_id is not null and left_at is null', [cup]);
      ctx.findings.expect(active.n === 12, 'Cup last place: wrong member count', { active: active.n, codes: codes(res) });
      ctx.findings.expect(res.every((r) => !r.error || r.code === 'CUP_FULL'), 'Cup last place: unexpected error', codes(res));
      await Promise.allSettled(members.map((m) => m.close()));
    },
  },
  {
    name: 'race: double chat over the rate limit',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { prefix: 'ch' });
      try {
        const { roundId } = await startRound(ctx, s);
        const [a, b] = s.bots;
        const res = await together(Array.from({ length: 12 }, () => () => chat(a, s.room.id, roundId, rng.token('spam'))));
        const ok = okCount(res);
        ctx.findings.expect(ok <= 5 && ok >= 1, 'Chat rate limit: wrong number accepted', { ok, codes: codes(res) });
        ctx.findings.expect(res.every((r) => !r.error || r.code === 'CHAT_RATE_LIMITED'), 'Chat rate limit: unexpected error', codes(res));
        const asks = await together([0, 1, 2].map(() => () => chat(b, s.room.id, roundId, 'q?', { p_asked_player_id: a.playerId })));
        ctx.findings.expect(okCount(asks) === 1, 'Ask rate limit: not exactly one question accepted', codes(asks));
        // HTTP retry of the same send: no request id, so a retry posts twice.
        const c = s.bots[2];
        const text = rng.token('retry');
        await chat(c, s.room.id, roundId, text);
        await chat(c, s.room.id, roundId, text);
        const dup = await ctx.db.one('select count(*)::int as n from public.messages where round_id = $1 and content = $2', [roundId, text]);
        if (dup.n > 1) ctx.findings.warn('Retry not safe: send_chat_message has no request id (a retried send posts twice)', { round: roundId, copies: dup.n });
        const n1 = `Dup ${rng.token('d')}`.slice(0, 20);
        await c.rpc('create_cup', { p_name: n1 });
        await c.rpc('create_cup', { p_name: n1 });
        const cups = await ctx.db.one('select count(*)::int as n from public.cups where created_by = $1 and name = $2', [c.userId, n1]);
        if (cups.n > 1) ctx.findings.warn('Retry not safe: create_cup has no request id (a retried create makes two cups)', { copies: cups.n });
      } finally {
        await teardown(s.bots);
      }
    },
  },
];
