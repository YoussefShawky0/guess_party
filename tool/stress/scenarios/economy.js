// Part 3c: the season economy (20270107000000_seasons.sql) under bad and
// parallel use. Every call settles the account first (+3 coins and one road
// step for the first call of a Cairo day), so expectations use the delta of
// each answer, and coins are set through the throwaway database only after
// the first sync created the account.
import { teardown, must, together } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { openSeason, LATE_NOW } from '../lib/season.js';
import { befriend } from './races-social.js';

const evidence = (r) => () => ({ status: r.status, error: r.error ? { code: r.error.code, message: r.error.message } : null, data: r.data });
const itemOf = (snap, id) => (snap?.seasons ?? []).flatMap((s) => s.items ?? []).find((i) => i.id === id);

export async function economy(ctx, rng) {
  const f = ctx.findings;
  const db = ctx.db;
  const season = await openSeason(db);
  const [syncer, buyer, poor, friend, blocker, stranger, lateBuyer] = await makeBots(ctx, 7, { prefix: 'ec' });
  let calls = 0;
  const call = async (bot, name, params) => {
    calls += 1;
    return bot.rpc(name, params);
  };
  const refused = (what, r, msg) => f.expect(!!r.error && (msg === true || r.error.message === msg), `${what} was not refused${msg === true ? '' : ` with ${msg}`}`, evidence(r), { key: `eco-${what}-${msg}` });
  const coinsOf = async (u) => (await db.one('select coins from private.season_accounts where user_id = $1', [u.userId]))?.coins ?? null;
  const ownedOf = async (u, item) => (await db.one('select count(*)::int as n from private.season_owned_items where user_id = $1 and item_id = $2', [u.userId, item])).n;
  const setCoins = (u, n) => db.q('update private.season_accounts set coins = $2 where user_id = $1', [u.userId, n]);
  try {
    f.info('Season clock for the economy checks', { runnerDateBeforeSeason: season.realDateBeforeSeason, note: 'private.season_now() is fixed inside the season on the throwaway database and restored afterwards' }, { key: 'eco-clock', once: true });

    // ---- 20 parallel syncs pay once
    const sync = await together(Array.from({ length: 20 }, () => () => call(syncer, 'sync_my_season', {})));
    f.expect(sync.every((r) => !r.error), 'A parallel sync was refused', sync.map((r) => r.error?.message ?? 'ok'), { key: 'eco-sync-ok' });
    const paid = sync.reduce((a, r) => a + (r.data?.delta?.coins ?? 0), 0);
    const steps = sync.reduce((a, r) => a + (r.data?.delta?.steps ?? 0), 0);
    f.expect(paid === 3 && steps === 1, '20 parallel syncs did not pay the daily opening exactly once', { coinsPaid: paid, stepsPaid: steps }, { key: 'eco-sync-once' });
    f.expect((await coinsOf(syncer)) === 3, 'The stored coins differ from one opening', { coins: await coinsOf(syncer) }, { key: 'eco-sync-coins' });
    const openings = await db.one('select count(*)::int as n from private.season_openings where user_id = $1', [syncer.userId]);
    const roadSteps = await db.one('select coalesce(max(steps), 0)::int as n from private.season_roads where user_id = $1', [syncer.userId]);
    f.expect(openings.n === 1 && roadSteps.n === 1, 'Parallel syncs stored more than one opening or road step', { openings: openings.n, roadSteps: roadSteps.n }, { key: 'eco-sync-rows' });
    const again = await call(syncer, 'sync_my_season', {});
    f.expect(!again.error && again.data?.delta?.coins === 0 && again.data?.coins === 3, 'A later sync on the same day paid again', evidence(again), { key: 'eco-sync-again' });

    // ---- buying
    const first = await call(buyer, 'sync_my_season', {});
    must(first, 'sync_my_season');
    const mummy = itemOf(first.data, 'mummy');
    const hippo = itemOf(first.data, 'hippo');
    const croc = itemOf(first.data, 'croc');
    const pyramid = itemOf(first.data, 'pyramid');
    if (!f.expect(!!(mummy && hippo && croc && pyramid),'The season snapshot did not list the store items', { seasons: first.data?.seasons }, { key: 'eco-items' })) return 'no store items';
    const price = mummy.price;
    await setCoins(buyer, price);
    const stays = async (what) => {
      f.expect((await coinsOf(buyer)) === price && (await ownedOf(buyer, 'mummy')) === 0, `${what} changed coins or ownership`, { coins: await coinsOf(buyer) }, { key: `eco-stays-${what}` });
    };
    const wrong = [price - 1, price + 1, price * 2, 1, 0, -price, -1, null, 2147483647];
    for (const p of wrong) refused(`buy_season_item with price ${p}`, await call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: p }), 'PRICE_CHANGED');
    refused('buy_season_item with price 2147483648', await call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: 2147483648 }), true);
    refused('buy_season_item with price NaN', await call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: 'NaN' }), true);
    for (const id of ['nope', '', null, 'cat', 'royal', 'gold', 'MUMMY', ' mummy']) {
      refused(`buy_season_item of ${JSON.stringify(id)}`, await call(buyer, 'buy_season_item', { p_item_id: id, p_price: price }), 'ITEM_NOT_FOUND');
    }
    if (hippo.price > price) refused('buy_season_item without coins', await call(buyer, 'buy_season_item', { p_item_id: 'hippo', p_price: hippo.price }), 'NOT_ENOUGH_COINS');
    await stays('refused buys');

    // two parallel buys of one item, coins for one
    const pair = await together([() => call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: price }), () => call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: price })]);
    const wins = pair.filter((r) => !r.error);
    const loser = pair.find((r) => r.error);
    f.expect(wins.length === 1 && loser?.error?.message === 'ITEM_OWNED', 'Two parallel buys of one item did not give one success and ITEM_OWNED', pair.map((r) => r.error?.message ?? 'ok'), { key: 'eco-parallel-one' });
    f.expect((await ownedOf(buyer, 'mummy')) === 1 && (await coinsOf(buyer)) === 0, 'A parallel double buy charged twice or stored twice', { owned: await ownedOf(buyer, 'mummy'), coins: await coinsOf(buyer) }, { key: 'eco-parallel-state' });
    f.expect(itemOf(wins[0]?.data, 'mummy')?.owned === true, 'The buy answer did not show the item as owned', evidence(wins[0] ?? pair[0]), { key: 'eco-owned-flag' });

    // two different items, coins for the cheaper one only
    await setCoins(buyer, hippo.price);
    const mixed = await together([() => call(buyer, 'buy_season_item', { p_item_id: 'hippo', p_price: hippo.price }), () => call(buyer, 'buy_season_item', { p_item_id: 'croc', p_price: croc.price })]);
    f.expect(mixed.filter((r) => !r.error).length === 1 && (await ownedOf(buyer, 'hippo')) === 1 && (await ownedOf(buyer, 'croc')) === 0 && (await coinsOf(buyer)) === 0,
      'Parallel buys of two items with coins for one did not give exactly the cheaper one', mixed.map((r) => r.error?.message ?? 'ok'), { key: 'eco-parallel-mixed' });
    refused('buy_season_item of an owned item', await call(buyer, 'buy_season_item', { p_item_id: 'mummy', p_price: price }), 'ITEM_OWNED');

    // equipping what was bought works; the same call by someone else does not
    await setCoins(buyer, pyramid.price);
    must(await call(buyer, 'buy_season_item', { p_item_id: 'pyramid', p_price: pyramid.price }), 'buy_season_item pyramid');
    const equipped = await call(buyer, 'set_my_extras', { p_name_color: null, p_victory_id: 'pyramid' });
    f.expect(!equipped.error && equipped.data?.victory_id === 'pyramid', 'An owned victory could not be equipped', evidence(equipped), { key: 'eco-equip-own' });
    refused('set_my_extras with an item another account owns', await call(poor, 'set_my_extras', { p_name_color: null, p_victory_id: 'pyramid' }), 'ITEM_LOCKED');

    // ---- equipping what is not owned
    for (const frame of ['royal', 'crown', 'ice', 'flowers', 'laurel', 'moon']) refused(`set_my_frame ${frame}`, await call(poor, 'set_my_frame', { p_frame_id: frame }), 'FRAME_LOCKED');
    for (const frame of ['bogus', null, '', 'x'.repeat(200_000), 'PLAIN', 'a b']) refused(`set_my_frame ${String(frame).slice(0, 8)}`, await call(poor, 'set_my_frame', { p_frame_id: frame }), 'INVALID_FRAME');
    f.expect(!(await call(poor, 'set_my_frame', { p_frame_id: 'plain' })).error, 'set_my_frame plain failed', {}, { key: 'eco-frame-plain' });
    for (const [c, v] of [['gold', null], [null, 'pyramid'], ['gold', 'pyramid'], ['bogus', null], [null, 'x'.repeat(200_000)]]) {
      refused(`set_my_extras ${String(c)}/${String(v).slice(0, 8)}`, await call(poor, 'set_my_extras', { p_name_color: c, p_victory_id: v }), 'ITEM_LOCKED');
    }
    for (const args of [{ p_name_color: 'none', p_victory_id: 'none' }, { p_name_color: null, p_victory_id: null }]) {
      f.expect(!(await call(poor, 'set_my_extras', args)).error, 'Clearing the extras failed', args, { key: 'eco-extras-clear' });
    }
    refused('set_my_flame on without the reward', await call(poor, 'set_my_flame', { p_enabled: true, p_fallback_avatar_id: 'a01' }), 'FLAME_LOCKED');
    for (const avatar of ['a50', 'a53', 'a49', 'bogus', '', 'a00']) {
      refused(`set_my_flame fallback ${avatar}`, await call(poor, 'set_my_flame', { p_enabled: false, p_fallback_avatar_id: avatar }), 'INVALID_FALLBACK_AVATAR');
    }
    refused('set_my_flame fallback of a season avatar nobody bought', await call(poor, 'set_my_flame', { p_enabled: true, p_fallback_avatar_id: 'a51' }), 'INVALID_FALLBACK_AVATAR');
    for (const id of ['nope', null, '', 'x'.repeat(200_000)]) refused(`set_my_road ${String(id).slice(0, 8)}`, await call(poor, 'set_my_road', { p_season_id: id }), 'ROAD_UNAVAILABLE');
    const road = await call(poor, 'set_my_road', { p_season_id: 'pharaohs' });
    f.expect(!road.error && road.data?.road_season_id === 'pharaohs', 'The open season could not be chosen as the road', evidence(road), { key: 'eco-road' });
    f.expect((await coinsOf(poor)) === 3, 'Refused equips changed the coins', { coins: await coinsOf(poor) }, { key: 'eco-poor-coins' });

    // ---- albums
    await befriend(buyer, friend);
    const album = await call(friend, 'get_friend_album', { p_user_id: buyer.userId });
    const text = JSON.stringify(album.data ?? {});
    f.expect(!album.error && Array.isArray(album.data?.seasons) && !/coins|price/.test(text), 'A friend\'s album failed or showed coins or prices', evidence(album), { key: 'eco-album-friend' });
    f.expect(itemOf(album.data, 'mummy')?.owned === true && itemOf(album.data, 'cat')?.owned === false, 'The album did not show what the owner bought', evidence(album), { key: 'eco-album-owned' });
    refused('get_friend_album of a stranger', await call(stranger, 'get_friend_album', { p_user_id: buyer.userId }), 'ALBUM_UNAVAILABLE');
    refused('get_friend_album of nobody', await call(friend, 'get_friend_album', { p_user_id: null }), 'ALBUM_UNAVAILABLE');
    refused('get_friend_album of a random id', await call(friend, 'get_friend_album', { p_user_id: rng.uuid() }), 'ALBUM_UNAVAILABLE');
    refused('get_friend_album of myself', await call(buyer, 'get_friend_album', { p_user_id: buyer.userId }), 'ALBUM_UNAVAILABLE');
    // A block in either direction closes the album even if a friendship row survived.
    await befriend(blocker, buyer);
    must(await call(blocker, 'block_user', { p_user_id: buyer.userId }), 'block_user');
    for (const [from, to] of [[blocker, buyer], [buyer, blocker]]) {
      refused('get_friend_album after a block', await call(from, 'get_friend_album', { p_user_id: to.userId }), 'ALBUM_UNAVAILABLE');
    }
    await db.q(`insert into public.friendships (user_low, user_high, requested_by, status)
                values (least($1::uuid, $2::uuid), greatest($1::uuid, $2::uuid), $1, 'pending')`, [blocker.userId, buyer.userId]);
    await db.q(`update public.friendships set status = 'accepted', responded_at = now()
                where user_low = least($1::uuid, $2::uuid) and user_high = greatest($1::uuid, $2::uuid)`, [blocker.userId, buyer.userId]);
    for (const [from, to] of [[blocker, buyer], [buyer, blocker]]) {
      refused('get_friend_album with a friendship row but a block', await call(from, 'get_friend_album', { p_user_id: to.userId }), 'ALBUM_UNAVAILABLE');
    }

    // ---- the late price: 30 days after the season ends every price carries a 1.2x markup
    await season.set(LATE_NOW);
    const late = must(await call(lateBuyer, 'sync_my_season', {}), 'sync_my_season (late)');
    const lateMummy = itemOf(late.data, 'mummy');
    f.expect(lateMummy?.price === Math.ceil((price * 12) / 10), 'The late-season price is not the price times 1.2 rounded up', { price, late: lateMummy?.price }, { key: 'eco-late-price' });
    if (lateMummy) {
      await setCoins(lateBuyer, lateMummy.price);
      refused('buy_season_item at the old price after the markup', await call(lateBuyer, 'buy_season_item', { p_item_id: 'mummy', p_price: price }), 'PRICE_CHANGED');
      f.expect((await coinsOf(lateBuyer)) === lateMummy.price && (await ownedOf(lateBuyer, 'mummy')) === 0, 'A refused old-price buy changed coins or ownership', { coins: await coinsOf(lateBuyer) }, { key: 'eco-late-stays' });
      const paid = await call(lateBuyer, 'buy_season_item', { p_item_id: 'mummy', p_price: lateMummy.price });
      f.expect(!paid.error && (await ownedOf(lateBuyer, 'mummy')) === 1 && (await coinsOf(lateBuyer)) === 0, 'Buying at the current late price failed', evidence(paid), { key: 'eco-late-buy' });
    }
    return `${calls} calls, season clock fixed on the throwaway database${season.realDateBeforeSeason ? ' (the runner date is before the season)' : ''}`;
  } finally {
    await season.restore().catch((error) => f.fail('Could not restore private.season_now() on the throwaway database', String(error.message), { key: 'eco-restore' }));
    await teardown([syncer, buyer, poor, friend, blocker, stranger, lateBuyer]);
  }
}
