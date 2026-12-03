// Brickverse — live data from Roblox's public web APIs (read-only, no login).
// In the Android app, requests go straight to roblox.com through Capacitor's native HTTP
// (no CORS). In a normal browser they go through roproxy.com, a community mirror that
// adds CORS headers.
'use strict';

(function () {
  const native = !!(window.Capacitor && window.Capacitor.isNativePlatform && window.Capacitor.isNativePlatform());
  const base = host => native ? `https://${host}.roblox.com` : `https://${host}.roproxy.com`;
  const cache = new Map();
  const sessionId = Math.random().toString(36).slice(2);

  async function req(host, path, { body, ttl = 0 } = {}) {
    const url = base(host) + path;
    const key = url + (body ? JSON.stringify(body) : '');
    const hit = cache.get(key);
    if (ttl && hit && Date.now() - hit.t < ttl) return hit.v;
    // In the browser, POSTs use text/plain: that avoids a CORS preflight the mirror rejects.
    const ctl = new AbortController();
    const to = setTimeout(() => ctl.abort(), 15000);
    try {
      const r = await fetch(url, body
        ? { method: 'POST', headers: { 'Content-Type': native ? 'application/json' : 'text/plain' }, body: JSON.stringify(body), signal: ctl.signal }
        : { signal: ctl.signal });
      if (!r.ok) throw new Error(`${host} ${r.status}`);
      const v = await r.json();
      if (ttl) cache.set(key, { t: Date.now(), v });
      return v;
    } finally { clearTimeout(to); }
  }
  const chunks = (arr, n) => { const out = []; for (let i = 0; i < arr.length; i += n) out.push(arr.slice(i, i + n)); return out; };

  const games = new Map();   // universeId -> game
  const sorts = {};          // sortId -> [universeId]
  const SORTS = { 'top-playing-now': 'Top Playing Now', 'top-trending': 'Top Trending', 'up-and-coming': 'Up-and-Coming', 'fun-with-friends': 'Fun with Friends', 'top-revisited': 'Top Revisited' };

  async function loadSorts() {
    await Promise.all(Object.keys(SORTS).map(async id => {
      try {
        const d = await req('apis', `/explore-api/v1/get-sort-content?sessionId=${sessionId}&sortId=${id}&device=phone&country=all`);
        sorts[id] = (d.games || []).map(x => {
          const g = games.get(x.universeId) || { id: x.universeId, live: true };
          const up = x.totalUpVotes || 0, down = x.totalDownVotes || 0;
          Object.assign(g, { placeId: x.rootPlaceId, name: x.name, playing: x.playerCount || 0, likes: up + down ? Math.round(up * 100 / (up + down)) : 0 });
          games.set(g.id, g);
          return g.id;
        });
      } catch (e) { sorts[id] = sorts[id] || []; console.warn('sort', id, e); }
    }));
  }

  async function loadDetails(ids) {
    ids = ids.filter(id => !games.get(id).year);
    await Promise.all(chunks(ids, 50).map(async part => {
      const [d, t, ic] = await Promise.all([
        req('games', `/v1/games?universeIds=${part.join(',')}`).catch(() => ({ data: [] })),
        req('thumbnails', `/v1/games/multiget/thumbnails?universeIds=${part.join(',')}&countPerUniverse=1&size=768x432&format=Png`).catch(() => ({ data: [] })),
        req('thumbnails', `/v1/games/icons?universeIds=${part.join(',')}&size=256x256&format=Png`).catch(() => ({ data: [] })),
      ]);
      ic.data.forEach(x => { const g = games.get(x.targetId); if (g && x.imageUrl) g.iconUrl = x.imageUrl; });
      d.data.forEach(x => {
        const g = games.get(x.id); if (!g) return;
        Object.assign(g, {
          year: new Date(x.created).getFullYear(), created: x.created, desc: x.description || '', visits: x.visits || 0,
          favs: x.favoritedCount || 0, maxPlayers: x.maxPlayers || 0, genre: x.genre_l1 || x.genre || 'Experience',
          creatorName: x.creator && x.creator.name, creatorType: x.creator && x.creator.type, creatorId: x.creator && x.creator.id,
          playing: x.playing ?? g.playing, name: x.name || g.name,
        });
      });
      t.data.forEach(x => { const g = games.get(x.universeId); const th = x.thumbnails && x.thumbnails[0]; if (g && th) g.thumbUrl = th.imageUrl; });
    }));
  }

  // Refresh player counts for games we know about.
  async function refreshCounts() {
    const ids = [...games.keys()];
    await Promise.all(chunks(ids, 50).map(async part => {
      const d = await req('games', `/v1/games?universeIds=${part.join(',')}`).catch(() => ({ data: [] }));
      d.data.forEach(x => { const g = games.get(x.id); if (g) g.playing = x.playing || 0; });
    }));
  }

  async function headshots(ids, size = '150x150') {
    const out = {};
    await Promise.all(chunks([...new Set(ids)], 100).map(async part => {
      const d = await req('thumbnails', `/v1/users/avatar-headshot?userIds=${part.join(',')}&size=${size}&format=Png`, { ttl: 3600e3 }).catch(() => ({ data: [] }));
      d.data.forEach(x => { out[x.targetId] = x.imageUrl; });
    }));
    return out;
  }

  const PRESENCE = ['offline', 'online', 'ingame', 'studio', 'invisible'];
  const Live = {
    native,
    games,
    SORTS,
    ready: false,
    async init() {
      await loadSorts();
      const ids = [...games.keys()];
      if (!ids.length) throw new Error('No games returned');
      await loadDetails(ids);
      Live.ready = true;
    },
    refreshCounts,
    eraGames(era) { return [...games.values()].filter(g => g.year && g.year <= era); },
    sort(id, era) { return (sorts[id] || []).map(i => games.get(i)).filter(g => g.year && g.year <= era); },
    async game(universeId) {
      if (!games.has(universeId)) { games.set(universeId, { id: universeId, live: true, name: '…', playing: 0, likes: 0 }); }
      const g = games.get(universeId);
      if (!g.year) {
        await loadDetails([universeId]);
        const d = await req('games', `/v1/games?universeIds=${universeId}`).catch(() => null);
        if (d && d.data[0]) g.placeId = d.data[0].rootPlaceId;
        const v = await req('games', `/v1/games/votes?universeIds=${universeId}`).catch(() => null);
        if (v && v.data[0]) { const { upVotes: u, downVotes: dn } = v.data[0]; g.likes = u + dn ? Math.round(u * 100 / (u + dn)) : 0; }
      }
      return g;
    },
    async servers(placeId) {
      const d = await req('games', `/v1/games/${placeId}/servers/Public?limit=100&sortOrder=Desc&excludeFullGames=false`);
      return d.data.map(s => ({ id: s.id, playing: s.playing || 0, max: s.maxPlayers, ping: Math.round(s.ping || 0), fps: Math.round(s.fps || 0) }));
    },
    joinUrl(placeId, serverId) {
      return `https://www.roblox.com/games/start?placeId=${placeId}${serverId ? '&gameInstanceId=' + serverId : ''}`;
    },
    gameUrl: placeId => `https://www.roblox.com/games/${placeId}`,
    headshots,
    async searchUsers(term) {
      const d = await req('users', `/v1/users/search?keyword=${encodeURIComponent(term)}&limit=25`);
      const list = d.data.map(u => ({ id: u.id, name: u.name, displayName: u.displayName, verified: u.hasVerifiedBadge }));
      const hs = await headshots(list.map(u => u.id));
      list.forEach(u => { u.headshot = hs[u.id]; });
      return list;
    },
    async userByName(name) {
      const d = await req('users', '/v1/usernames/users', { body: { usernames: [name], excludeBannedUsers: true } });
      return d.data[0] || null;
    },
    async user(id) {
      const [u, hs, av, followers, wearing] = await Promise.all([
        req('users', `/v1/users/${id}`, { ttl: 600e3 }),
        headshots([id]),
        req('thumbnails', `/v1/users/avatar?userIds=${id}&size=420x420&format=Png`, { ttl: 600e3 }).catch(() => ({ data: [] })),
        req('friends', `/v1/users/${id}/followers/count`, { ttl: 600e3 }).catch(() => ({ count: null })),
        req('avatar', `/v1/users/${id}/currently-wearing`, { ttl: 600e3 }).catch(() => ({ assetIds: [] })),
      ]);
      return {
        id: u.id, name: u.name, displayName: u.displayName, about: u.description, created: u.created, verified: u.hasVerifiedBadge,
        headshot: hs[id], avatar: av.data[0] && av.data[0].imageUrl, followers: followers.count, wearing: wearing.assetIds || [],
      };
    },
    async presence(ids) {
      if (!ids.length) return {};
      const d = await req('presence', '/v1/presence/users', { body: { userIds: ids } });
      const out = {};
      d.userPresences.forEach(p => {
        out[p.userId] = { status: PRESENCE[p.userPresenceType] || 'offline', location: p.lastLocation, placeId: p.placeId || p.rootPlaceId, universeId: p.universeId, serverId: p.gameId };
      });
      return out;
    },
    async assetThumbs(ids) {
      const out = {};
      await Promise.all(chunks(ids, 100).map(async part => {
        const d = await req('thumbnails', `/v1/assets?assetIds=${part.join(',')}&size=150x150&format=Png`, { ttl: 3600e3 }).catch(() => ({ data: [] }));
        d.data.forEach(x => { out[x.targetId] = x.imageUrl; });
      }));
      return out;
    },
    async catalog(category = 11, keyword = '') {
      // The API serves 30 items per page; take up to 3 pages.
      const all = [];
      let cursor = '';
      for (let page = 0; page < 3; page++) {
        let d;
        try { d = await req('catalog', `/v1/search/items/details?Category=${category}&Limit=30${keyword ? '&Keyword=' + encodeURIComponent(keyword) : ''}${cursor ? '&Cursor=' + encodeURIComponent(cursor) : ''}`, { ttl: 600e3 }); }
        catch (e) { if (page === 0) throw e; break; } // rate-limited later pages: keep what we have
        all.push(...d.data);
        cursor = d.nextPageCursor;
        if (!cursor) break;
      }
      const items = all.filter(i => i.itemType === 'Asset').map(i => ({
        id: i.id, name: i.name, price: i.price ?? i.lowestPrice ?? null, creator: i.creatorName,
        year: i.itemCreatedUtc ? new Date(i.itemCreatedUtc).getFullYear() : null, type: i.taxonomy && i.taxonomy[0] ? i.taxonomy[0].taxonomyName : '',
        offsale: i.priceStatus === 'Off Sale',
      }));
      const th = await Live.assetThumbs(items.map(i => i.id));
      items.forEach(i => { i.thumb = th[i.id]; });
      return items;
    },
    catalogUrl: id => `https://www.roblox.com/catalog/${id}`,
    profileUrl: id => `https://www.roblox.com/users/${id}/profile`,
  };
  window.Live = Live;
})();
