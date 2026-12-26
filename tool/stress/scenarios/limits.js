// Part 2d: the wrong-code limit over real HTTP (20270101000000). Each check
// uses fresh accounts, so no count carries over between checks or reps.
import { readyRoom, together, codes, teardown, joinRoom, must } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { CODE_LIMIT } from '../lib/capacity.js';
import * as shape from '../lib/shapes.js';
import { befriend } from './races-social.js';

// Below 100000: create_room never makes these codes.
const wrongCode = (i) => String(i).padStart(6, '0');
const miss = (bot, i) => bot.rpc('join_room', { p_room_code: wrongCode(i), p_username: bot.name, p_avatar_id: null });
const misses = async (bot, n) => {
  const out = [];
  for (let i = 0; i < n; i++) out.push(await miss(bot, i));
  return out;
};
const isMiss = (r) =>
  r.status === 500 && r.error?.code === 'P0002' && r.error?.message === 'ROOM_NOT_FOUND' &&
  r.error?.details === null && r.error?.hint === null;
const isLimited = (r) => r.status === 429 && r.error?.code === 'PT429' && r.code === 'TOO_MANY_ATTEMPTS';
const answer = (r) => ({ status: r.status, error: r.error ?? null });
const countedMisses = async (ctx, bot) =>
  (await ctx.db.one('select coalesce((select misses from private.code_attempts where user_id = $1), 0)::int as n', [bot.userId])).n;

export const limitChecks = [
  {
    name: 'limits: a wrong code answers as before, the 11th is 429',
    async run(ctx, rng) {
      const f = ctx.findings;
      const [bot] = await makeBots(ctx, 1, { prefix: 'lm' });
      try {
        // A raised P0002 from another RPC is what every app version expects.
        const ref = await bot.rpc('get_vote_state', { p_round_id: rng.uuid() });
        const first = await misses(bot, CODE_LIMIT.misses);
        f.expect(ref.status === 500 && ref.error?.code === 'P0002' && first[0].status === ref.status,
          'A wrong code does not answer with the status of a raised P0002', { reference: answer(ref), miss: answer(first[0]) });
        f.expect(first.every(isMiss), 'A counted wrong code changed its code, message or status', first.map(answer));
        const eleventh = await miss(bot, CODE_LIMIT.misses);
        f.expect(isLimited(eleventh), 'The 11th wrong code was not refused with 429 TOO_MANY_ATTEMPTS', answer(eleventh));
        const n = await countedMisses(ctx, bot);
        f.expect(n === CODE_LIMIT.misses, 'Counted misses do not match the answers (a miss answered with 500 must still be stored)', { counted: n });
        return '10 misses answered as P0002/500, then 429';
      } finally {
        await teardown([bot]);
      }
    },
  },
  {
    name: 'limits: 30 parallel wrong codes',
    async run(ctx) {
      const f = ctx.findings;
      const [bot] = await makeBots(ctx, 1, { prefix: 'lp' });
      try {
        const res = await together(Array.from({ length: 30 }, (_, i) => () => miss(bot, i)));
        const answered = res.filter(isMiss).length;
        f.expect(answered <= CODE_LIMIT.misses, 'Parallel wrong codes got past the limit', { answered, codes: codes(res) });
        f.expect(res.every((r) => isMiss(r) || isLimited(r)), 'Parallel wrong codes: unexpected answer', codes(res));
        const n = await countedMisses(ctx, bot);
        f.expect(n === answered, 'Parallel wrong codes: stored count differs from the answers', { counted: n, answered });
        return `${answered} of 30 answered`;
      } finally {
        await teardown([bot]);
      }
    },
  },
  {
    name: 'limits: right code after 9 misses, other accounts unaffected',
    async run(ctx, rng) {
      const f = ctx.findings;
      const s = await readyRoom(ctx, rng, 1, { prefix: 'lr' });
      const [guesser, other] = await makeBots(ctx, 2, { prefix: 'lu' });
      try {
        await misses(guesser, CODE_LIMIT.misses - 1);
        const joined = await joinRoom(guesser, s.room.room_code);
        f.expect(!joined.error, 'The right code failed after nine wrong ones', answer(joined));
        await miss(guesser, CODE_LIMIT.misses);
        const limited = await guesser.rpc('find_joinable_room', { p_room_code: s.room.room_code });
        f.expect(isLimited(limited), 'A limited account could still look up a room', answer(limited));
        const otherMiss = await miss(other, 0);
        f.expect(isMiss(otherMiss), 'Another account was limited too', answer(otherMiss));
        const otherJoin = await joinRoom(other, s.room.room_code);
        f.expect(!otherJoin.error, 'Another account could not join', answer(otherJoin));
        return 'right code accepted, limit per account';
      } finally {
        await teardown([...s.bots, guesser, other]);
      }
    },
  },
  {
    name: 'limits: accepting an invite while limited',
    async run(ctx, rng) {
      const f = ctx.findings;
      const s = await readyRoom(ctx, rng, 1, { prefix: 'li' });
      const [friend] = await makeBots(ctx, 1, { prefix: 'lf' });
      try {
        await befriend(s.host, friend);
        await misses(friend, CODE_LIMIT.misses);
        const blocked = await joinRoom(friend, s.room.room_code);
        f.expect(isLimited(blocked), 'Ten wrong codes did not limit the account', answer(blocked));
        must(await s.host.rpc('invite_friend_to_room', { p_room_id: s.room.id, p_friend_id: friend.userId }), 'invite_friend_to_room');
        const invite = shape.roomInvites(must(await friend.rpc('get_my_room_invites'), 'get_my_room_invites'))
          .find((i) => i.room_id === s.room.id);
        f.expect(!!invite, 'Invite not listed for the limited invitee', { room: s.room.id });
        if (!invite) return 'no invite';
        const accepted = await friend.rpc('respond_friend_room_invite', { p_invite_id: invite.id, p_accept: true });
        f.expect(!accepted.error, 'A limited account could not accept a friend invite', answer(accepted));
        if (!accepted.error) friend.enterRoom(shape.friendInviteAccepted(accepted.data).room_id, null);
        const n = await countedMisses(ctx, friend);
        f.expect(n === CODE_LIMIT.misses, 'Accepting an invite changed the wrong-code count', { counted: n });
        return 'invite accepted while limited';
      } finally {
        await teardown([...s.bots, friend]);
      }
    },
  },
];
