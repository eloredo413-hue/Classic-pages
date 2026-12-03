// Brickverse — pages for Live mode (real Roblox games, servers, players, catalog).
// Demo mode keeps the simulated pages in app.js.
'use strict';

(function () {
  const A = App;
  const { esc, fmt, ago, me, save, cfg, toast, views } = A;
  const $ = s => document.querySelector(s);
  const L = { status: 'idle', err: '', presence: {}, feed: [] };
  const timers = [];

  // ---------- helpers ----------
  const img = (src, cls = '') => src ? `<img class="${cls}" src="${esc(src)}" alt="" loading="lazy" referrerpolicy="no-referrer">` : `<span class="${cls} ph"></span>`;
  const headshot = (u, cls = 'sm') => `<span class="avatar ${cls}">${img(u && u.headshot)}</span>`;
  const ext = (href, label, cls = 'btn') => `<a class="${cls}" href="${esc(href)}" target="_blank" rel="noopener">${label}</a>`;
  const follows = () => me().follows || (me().follows = []);
  const finfo = () => me().followInfo || (me().followInfo = {});
  const S = () => A.S();
  const era = () => S().era;

  // Fill a placeholder once an async loader finishes, unless the page changed meanwhile.
  function later(id, fn) {
    const tok = A.token();
    Promise.resolve().then(fn).then(html => { if (tok === A.token() && $('#' + id)) $('#' + id).innerHTML = html; })
      .catch(e => { console.warn(e); if (tok === A.token() && $('#' + id)) $('#' + id).innerHTML = errBox(e); });
    return `<div id="${id}"><div class="spinner dark"></div></div>`;
  }
  const errBox = e => `<div class="box"><b>Couldn't reach Roblox.</b><p class="muted">${esc(e && e.message || e)}. Check your connection and try again.</p>
    <button class="btn" data-act="reload">Retry</button></div>`;

  function presenceText(p) {
    if (!p) return '';
    if (p.status === 'ingame') return p.location ? `Playing ${esc(p.location)}` : 'In a game';
    if (p.status === 'studio') return 'Creating in Studio';
    if (p.status === 'online') return 'Online';
    return 'Offline';
  }
  function joinBtn(p, cls = 'btn sm') {
    return p && p.status === 'ingame' && p.placeId ? ext(Live.joinUrl(p.placeId, p.serverId), 'Join', cls) : '';
  }
  function followTile(id) {
    const u = finfo()[id] || { name: '…' }, p = L.presence[id];
    return `<a class="ftile" href="#/user/${id}">${headshot(u, 'md')}<i class="dot ${p ? p.status : 'offline'}"></i>
      <span class="fname">${esc(u.displayName || u.name)}</span><span class="fsub">${p && p.status === 'ingame' ? esc(p.location || '') : ''}</span></a>`;
  }
  const followRow = () => follows().length
    ? follows().map(followTile).join('')
    : `<p class="muted">Follow real players from <a href="#/people">${cfg().people}</a> to see when they come online and what they're playing.</p>`;
  function feedHTML() {
    if (!L.feed.length) return `<ul class="feed" id="live-feed"><li class="muted">${follows().length ? 'Watching the players you follow…' : 'Follow players to see their activity here.'}</li></ul>`;
    return `<ul class="feed" id="live-feed">${L.feed.slice(0, 12).map(feedItem).join('')}</ul>`;
  }
  function feedItem(ev) {
    const u = finfo()[ev.id] || { name: ev.id };
    return `<li class="feed-${ev.type}">${headshot(u, 'xs')}<span><a href="#/user/${ev.id}">${esc(u.displayName || u.name)}</a> ${ev.text}</span>
      ${ev.join ? ext(ev.join, 'Join', 'btn sm') : ''}<time>${ago(ev.t)}</time></li>`;
  }
  const myLook = () => me().roblox
    ? `<span class="avatar lg">${img(me().roblox.avatar)}</span>`
    : A.avatarImg({ id: ME_ID, colors: me().colors, hat: me().hat }, 'lg');
  const myName = () => me().roblox ? me().roblox.displayName : me().name;
  const sort = id => Live.sort(id, era());
  const row = (title, list, link = '#/games', variant) => list.length
    ? `<section><div class="sec-h"><h3>${title}</h3><a href="${link}">See All ›</a></div><div class="hscroll">${list.slice(0, 12).map(g => A.gameCard(g, variant)).join('')}</div></section>` : '';
  const linkHint = () => me().roblox ? '' : `<div class="bonus"><span>Show your real avatar here: add your Roblox username in Settings (no password needed).</span> <a class="btn sm" href="#/more">Add</a></div>`;
  const emptyEra = () => A.eraList().length ? '' : `<div class="box"><b>None of today's top games existed yet in ${era()}.</b><p class="muted">Try a later year with the ⏱ button.</p></div>`;

  // ---------- loading gate ----------
  function gate() {
    if (L.status === 'ready') return null;
    if (L.status === 'error') return `<div class="box"><h2>Couldn't load live Roblox data</h2><p class="muted">${esc(L.err)}</p>
      <button class="btn" data-act="reload">Retry</button> <button class="btn ghost" data-act="source" data-v="demo">Use offline demo</button></div>`;
    return `<div class="center"><div class="spinner dark"></div><p class="muted">Loading live games from Roblox…</p></div>`;
  }

  // ---------- views ----------
  const live = {};

  live.home = () => {
    const c = cfg();
    const top = A.sortedGames('popular');
    const trending = sort('top-trending'), up = sort('up-and-coming'), friendsFun = sort('fun-with-friends');
    if (c.home === 'classic') {
      return `<div class="d-cols"><div class="d-side">
        <section class="box welcome"><h3>Welcome, ${esc(myName())}!</h3><div class="center">${myLook()}</div>
          <p><a href="#/avatar">My Character</a> · <a href="#/more">Settings</a></p></section>${linkHint()}
        <section class="box"><h3>Players I Follow (${follows().length})</h3><div class="frow">${followRow()}</div><a href="#/people">Find players »</a></section>
      </div><div class="d-main">
        <section class="box intro"><h2>${esc(c.tagline)}</h2><p>Real Roblox games and players, shown in the style of ${era()}. Games that hadn't been made yet are hidden.</p><a class="btn big" href="#/games">Play Now</a></section>${emptyEra()}
        <section class="box"><h3>Cool Places</h3><ol class="glist">${top.slice(0, 8).map(g => `<li><a href="#/game/${g.id}">${A.thumbHTML(g)}</a>
          <div><a href="#/game/${g.id}"><b>${esc(g.name)}</b></a><br><small>by ${esc(g.creatorName || '')}</small><br><small><b data-playing="${g.id}">${fmt(g.playing)}</b> players online</small><br><small>Created ${g.year}</small></div></li>`).join('')}</ol>
          <a href="#/games">See all games »</a></section>
        <section class="box"><h3>What they're up to</h3>${feedHTML()}</section>
      </div></div>`;
    }
    if (c.home === 'portal') {
      return `<div class="d-cols"><div class="d-side">
        <section class="box me-card"><h3>${esc(myName())}</h3><div class="center">${myLook()}</div><a class="btn" href="#/avatar">My ${c.avatar}</a></section>${linkHint()}
        <section class="box"><h3>Players I Follow</h3><div class="frow">${followRow()}</div><a href="#/people">Find players »</a></section>
      </div><div class="d-main">${emptyEra()}
        <section class="box"><h3>Popular Games</h3><div class="grid2">${top.slice(0, 8).map(g => A.gameCard(g)).join('')}</div><a href="#/games">See all »</a></section>
        ${trending.length ? `<section class="box"><h3>Top Trending</h3><div class="grid2">${trending.slice(0, 8).map(g => A.gameCard(g)).join('')}</div></section>` : ''}
        <section class="box"><h3>My Feed</h3>${feedHTML()}</section>
      </div></div>`;
    }
    const hello = c.home === 'dashboard'
      ? `<div class="hello">${me().roblox ? headshot(me().roblox, 'md') : A.avatarImg({ colors: me().colors, hat: me().hat }, 'md bust')}<h1>Hello, ${esc(myName())}!</h1></div>`
      : `<div class="hello">${me().roblox ? headshot(me().roblox, 'lg bust') : A.avatarImg({ colors: me().colors, hat: me().hat }, 'lg bust')}<div><h1>${esc(myName())}</h1>${me().roblox ? `<p class="muted">@${esc(me().roblox.name)}</p>` : ''}</div></div>`;
    return `<div class="${c.home === 'dashboard' ? 'dash' : 'modern'}">${hello}${linkHint()}${emptyEra()}
      <section><div class="sec-h"><h3>${c.home === 'dashboard' ? 'Following' : 'Friends & Following'} (${follows().length})</h3><a href="#/people">See All ›</a></div><div class="hscroll friends">${followRow()}</div></section>
      ${era() >= 2024 ? row("Today's Picks", trending.slice(0, 6), '#/games', 'big') : ''}
      ${row('Top Playing Now', top)}
      ${row(c.home === 'modern' ? 'Trending Now' : 'Top Trending', trending)}
      ${row('Fun with Friends', friendsFun)}
      ${row('Up-and-Coming', up)}
      <section><div class="sec-h"><h3>Live Activity</h3></div>${feedHTML()}</section></div>`;
  };

  live.game = ([, id], q) => {
    const uid = +id, tab = q.get('tab') || 'about';
    const g = Live.games.get(uid);
    if (!g || !g.year || !g.placeId) {
      return later('game-load', async () => { await Live.game(uid); A.render(); return ''; });
    }
    if (g.year > era()) return `<div class="box"><h2>${esc(g.name)} wasn't made until ${g.year}.</h2><p>Switch to ${g.year} or later with ⏱ to view it.</p><a href="#/games">Back to games</a></div>`;
    const fav = (me().liveFavs || []).includes(uid);
    let body;
    if (tab === 'about') {
      body = `<p class="desc">${esc(g.desc || '').replace(/\n/g, '<br>')}</p>
        <dl class="stats"><div><dt>Playing</dt><dd data-playing="${g.id}">${fmt(g.playing)}</dd></div><div><dt>Visits</dt><dd>${fmt(g.visits || 0)}</dd></div>
        <div><dt>Favorites</dt><dd>${fmt(g.favs || 0)}</dd></div><div><dt>Server Size</dt><dd>${g.maxPlayers || '?'}</dd></div>
        <div><dt>Created</dt><dd>${new Date(g.created).toLocaleDateString()}</dd></div><div><dt>Genre</dt><dd>${esc(g.genre || '')}</dd></div></dl>
        ${ext(Live.gameUrl(g.placeId), 'View on roblox.com', 'btn ghost')}`;
    } else {
      body = `<p class="muted">Real public servers, refreshed every 15 seconds. <b>Join</b> opens that exact server in the Roblox app.</p>
        <div id="server-list">${later('srv', () => serversHTML(g))}</div>`;
      const tok = A.token();
      const t = setInterval(async () => {
        if (tok !== A.token()) return clearInterval(t);
        const el = $('#srv'); if (el) el.innerHTML = await serversHTML(g).catch(errBox);
      }, 15000);
    }
    return `<div class="game-page"><div class="gp-top"><div class="gp-thumb">${A.thumbHTML(g)}</div><div class="gp-info">
      <h1>${esc(g.name)}</h1><p class="by">By ${esc(g.creatorName || '?')}${g.creatorType === 'Group' ? ' (group)' : ''}</p>
      ${ext(Live.joinUrl(g.placeId), `${Icon('play')} Play`, 'btn play')}
      <div class="gp-actions"><button class="btn ghost" data-act="livefav" data-g="${g.id}">${fav ? '★ Favorited' : '☆ Favorite'}</button>
        <div class="vote"><span>👍 ${g.likes}%</span><div class="bar"><i style="width:${g.likes}%"></i></div></div></div>
      </div></div>
      <div class="tabs"><a class="${tab === 'about' ? 'on' : ''}" href="#/game/${g.id}?tab=about">About</a><a class="${tab === 'servers' ? 'on' : ''}" href="#/game/${g.id}?tab=servers">Servers</a></div>
      ${body}</div>`;
  };

  async function serversHTML(g) {
    let list;
    try { list = await Live.servers(g.placeId); }
    catch (e) {
      if (!Live.native && /403/.test(e.message)) return `<div class="box"><b>Server lists load in the Android app.</b><p class="muted small">In a web browser, requests have to go through a mirror that blocks Roblox's server list. The installed app talks to Roblox directly.</p>${ext(Live.gameUrl(g.placeId), 'See servers on roblox.com', 'btn ghost')}</div>`;
      throw e;
    }
    if (!list.length) return '<p class="muted">No public servers are running right now.</p>';
    const total = list.reduce((a, s) => a + s.playing, 0);
    return `<p><b>${list.length}${list.length >= 100 ? '+' : ''}</b> servers · <b>${fmt(total)}</b> players in these</p>` + list.slice(0, 40).map(s => `
      <div class="server"><div class="srv-info"><b>${s.playing} of ${s.max} people</b><small>Ping ${s.ping}ms · ${s.fps} FPS · ${s.id.slice(0, 8)}</small>
        <div class="bar"><i style="width:${(s.playing / s.max) * 100}%"></i></div>
        <div class="srv-players">${'<span class="pip"></span>'.repeat(Math.min(s.playing, 30))}</div></div>
        ${s.playing >= s.max ? '<button class="btn" disabled>Full</button>' : ext(Live.joinUrl(g.placeId, s.id), 'Join')}</div>`).join('');
  }

  live.people = (_, q) => {
    const tab = q.get('tab') || 'following', term = q.get('q') || '';
    const head = `<h1 class="page-h">${cfg().people}</h1>
      <form class="search" data-form="livepeople"><input name="q" placeholder="Search Roblox usernames" value="${esc(term)}"><button class="btn">Search</button></form>
      <div class="tabs"><a class="${tab === 'following' ? 'on' : ''}" href="#/people?tab=following">Following (${follows().length})</a>
      <a class="${tab === 'search' ? 'on' : ''}" href="#/people?tab=search${term ? '&q=' + encodeURIComponent(term) : ''}">Search</a></div>`;
    if (tab === 'search') {
      if (!term) return head + '<p class="muted">Search for any Roblox player by username.</p>';
      return head + later('ppl', async () => {
        const list = await Live.searchUsers(term);
        if (!list.length) return '<p class="muted">No players found.</p>';
        return `<ul class="plist">${list.map(u => `<li><a href="#/user/${u.id}">${headshot(u)}</a>
          <div><a href="#/user/${u.id}"><b>${esc(u.displayName)}</b>${u.verified ? ' ✔' : ''}</a><small>@${esc(u.name)}</small></div>
          <button class="btn sm" data-act="follow-live" data-u="${u.id}">${follows().includes(u.id) ? 'Following' : 'Follow'}</button></li>`).join('')}</ul>`;
      });
    }
    if (!follows().length) return head + '<p class="muted">You aren\'t following anyone yet. Search for players above.</p>';
    return head + `<ul class="plist" id="follow-list">${follows().map(id => {
      const u = finfo()[id] || { name: id }, p = L.presence[id];
      return `<li><a href="#/user/${id}">${headshot(u)}<i class="dot ${p ? p.status : 'offline'}"></i></a>
        <div><a href="#/user/${id}"><b>${esc(u.displayName || u.name)}</b></a><small>${p ? presenceText(p) : 'Checking…'}</small></div>${joinBtn(p)}</li>`;
    }).join('')}</ul><p class="muted small">Roblox only shares which game someone is in if their privacy settings allow it.</p>`;
  };

  live.user = ([, id]) => {
    const uid = +id;
    return later('user', async () => {
      const [u, pres] = await Promise.all([Live.user(uid), Live.presence([uid]).catch(() => ({}))]);
      const p = pres[uid]; L.presence[uid] = p;
      const isMe = me().roblox && me().roblox.id === uid, f = follows().includes(uid);
      if (f) { finfo()[uid] = { name: u.name, displayName: u.displayName, headshot: u.headshot }; save(); }
      const thumbs = u.wearing.length ? await Live.assetThumbs(u.wearing.slice(0, 24)) : {};
      return `<div class="profile"><span class="avatar xl">${img(u.avatar)}</span>
        <h1>${esc(u.displayName)}${u.verified ? ' ✔' : ''} <i class="dot ${p ? p.status : 'offline'}"></i></h1><p class="muted">@${esc(u.name)}</p>
        <p>${presenceText(p) || ''}</p>
        <div class="row">${joinBtn(p, 'btn play')}
          ${isMe ? '' : `<button class="btn ghost" data-act="follow-live" data-u="${uid}">${f ? 'Unfollow' : 'Follow'}</button>`}
          ${ext(Live.profileUrl(uid), 'Open on Roblox', 'btn ghost')}</div>
        ${u.about ? `<p class="about">${esc(u.about).replace(/\n/g, '<br>')}</p>` : ''}
        <dl class="stats"><div><dt>Joined</dt><dd>${new Date(u.created).getFullYear()}</dd></div><div><dt>Followers</dt><dd>${u.followers == null ? '—' : fmt(u.followers)}</dd></div>
          <div><dt>Wearing</dt><dd>${u.wearing.length} items</dd></div></dl>
        ${u.wearing.length ? `<h3>Currently Wearing</h3><div class="grid3">${u.wearing.slice(0, 24).map(a => `<a class="item" href="${Live.catalogUrl(a)}" target="_blank" rel="noopener">${img(thumbs[a], 'ithumb')}</a>`).join('')}</div>` : ''}</div>`;
    });
  };

  const CATS = [[11, 'Accessories'], [3, 'Clothing'], [4, 'Body Parts']];
  live.catalog = (_, q) => {
    const cat = +(q.get('cat') || 11), term = q.get('q') || '';
    return `<h1 class="page-h">${cfg().catalog}</h1>
      <form class="search" data-form="livecat"><input type="hidden" name="cat" value="${cat}"><input name="q" placeholder="Search items" value="${esc(term)}"><button class="btn">Search</button></form>
      <div class="chips">${CATS.map(([id, n]) => `<a class="${id === cat ? 'on' : ''}" href="#/catalog?cat=${id}">${n}</a>`).join('')}</div>
      <p class="muted small">Real Roblox items, showing only ones released by ${era()}. Buying happens on Roblox.</p>
      ${later('cat', async () => {
        const items = (await Live.catalog(cat, term)).filter(i => !i.year || i.year <= era());
        if (!items.length) return `<p class="muted">No items here were released by ${era()}.</p>`;
        return `<div class="grid3">${items.map(i => `<a class="item" href="${Live.catalogUrl(i.id)}" target="_blank" rel="noopener">${img(i.thumb, 'ithumb')}
          <b>${esc(i.name)}</b><small>${esc(i.creator || '')}${i.year ? ' · ' + i.year : ''}</small>
          <span class="price">${i.offsale ? 'Off sale' : i.price ? fmt(i.price) + ' Robux' : 'Free'}</span></a>`).join('')}</div>`;
      })}`;
  };

  live.avatar = () => {
    if (!me().roblox) return `<h1 class="page-h">${cfg().avatar}</h1><div class="box"><p>Add your Roblox username to see your real avatar and what you're wearing. No password is needed: it only reads your public profile.</p>
      ${linkForm()}</div>`;
    return `<h1 class="page-h">${cfg().avatar}</h1>` + later('av', async () => {
      const u = await Live.user(me().roblox.id);
      Object.assign(me().roblox, { avatar: u.avatar, headshot: u.headshot, displayName: u.displayName }); save();
      const th = u.wearing.length ? await Live.assetThumbs(u.wearing) : {};
      return `<div class="av-edit"><div class="av-stage"><span class="avatar xl">${img(u.avatar)}</span></div>
        <p class="center"><b>${esc(u.displayName)}</b> <span class="muted">@${esc(u.name)}</span></p>
        <h3>Currently Wearing (${u.wearing.length})</h3><div class="grid3">${u.wearing.map(a => `<a class="item" href="${Live.catalogUrl(a)}" target="_blank" rel="noopener">${img(th[a], 'ithumb')}</a>`).join('')}</div>
        <p>${ext('https://www.roblox.com/my/avatar', 'Edit avatar on Roblox', 'btn ghost')}</p></div>`;
    });
  };

  const linkForm = () => `<form data-form="link"><label>Roblox username<input name="u" placeholder="e.g. builderman" value="${esc(me().roblox ? me().roblox.name : '')}" autocapitalize="off"></label>
    <button class="btn">Show my avatar</button>${me().roblox ? ' <button class="btn ghost" data-act="unlink">Remove</button>' : ''}</form>`;

  // Settings: add data-source + Roblox username to the shared settings page.
  const demoMore = views.more;
  const moreView = (...a) => {
    const live = A.isLive();
    const src = `<section class="box"><h3>Data source</h3>
      <div class="era-grid two"><button class="${live ? 'on' : ''}" data-act="source" data-v="live">Live Roblox</button><button class="${!live ? 'on' : ''}" data-act="source" data-v="demo">Offline demo</button></div>
      <p class="muted small">${live ? `Real games, servers, players and items from Roblox's public APIs${Live.native ? '' : ' (through the roproxy.com mirror, because browsers block direct requests)'}. Join opens the Roblox app.`
        : 'A simulated world that works offline, including a playable in-app demo place.'}</p></section>`;
    const link = live ? `<section class="box"><h3>My Roblox account</h3>${linkForm()}</section>` : '';
    return demoMore(...a).replace('<section class="box"><h3>Time Machine</h3>', src + link + '<section class="box"><h3>Time Machine</h3>');
  };

  // Route each page to the live or demo version.
  ['home', 'game', 'people', 'user', 'catalog', 'avatar'].forEach(name => {
    const demo = views[name];
    views[name] = (...a) => A.isLive() ? (gate() || live[name](...a)) : demo(...a);
  });
  const demoGames = views.games;
  views.games = (...a) => A.isLive() ? (gate() || demoGames(...a)) : demoGames(...a);
  views.more = moreView;

  // ---------- actions ----------
  Object.assign(A.actions, {
    reload: () => { if (L.status !== 'ready') start(); else A.render(); },
    source: el => {
      S().source = el.dataset.v; save();
      if (A.isLive()) { Sim.stop && Sim.stop(); start(); } else { stop(); Sim.start(era()); }
      A.render();
    },
    livefav: el => { const id = +el.dataset.g, f = me().liveFavs || (me().liveFavs = []); f.includes(id) ? f.splice(f.indexOf(id), 1) : f.push(id); save(); A.render(); },
    'follow-live': async el => {
      const id = +el.dataset.u, f = follows();
      if (f.includes(id)) { f.splice(f.indexOf(id), 1); delete finfo()[id]; save(); toast('Unfollowed.'); A.render(); return; }
      f.push(id); save(); el.textContent = 'Following';
      try {
        const u = await Live.user(id);
        finfo()[id] = { name: u.name, displayName: u.displayName, headshot: u.headshot }; save();
        toast(`Following <b>${esc(u.displayName)}</b>. You'll see when they join a game.`);
        pollPresence();
      } catch (e) { toast("Followed, but couldn't load their profile right now."); }
      if (!location.hash.startsWith('#/people?tab=search')) A.render();
    },
    unlink: () => { delete me().roblox; save(); A.render(); },
  });
  document.addEventListener('submit', async e => {
    const f = e.target, d = new FormData(f);
    if (f.dataset.form === 'livepeople') { e.stopImmediatePropagation(); e.preventDefault(); location.hash = `#/people?tab=search&q=${encodeURIComponent(d.get('q'))}`; }
    if (f.dataset.form === 'livecat') { e.stopImmediatePropagation(); e.preventDefault(); location.hash = `#/catalog?cat=${d.get('cat')}&q=${encodeURIComponent(d.get('q'))}`; }
    if (f.dataset.form === 'link') {
      e.stopImmediatePropagation(); e.preventDefault();
      const name = String(d.get('u')).trim();
      if (!name) return;
      try {
        const r = await Live.userByName(name);
        if (!r) return toast('No Roblox user with that name.');
        const u = await Live.user(r.id);
        me().roblox = { id: u.id, name: u.name, displayName: u.displayName, avatar: u.avatar, headshot: u.headshot }; save();
        toast(`Linked to <b>${esc(u.displayName)}</b>.`); A.render();
      } catch (err) { toast("Couldn't reach Roblox. Try again."); }
    }
  }, true);

  // ---------- polling: live player counts + followed players' presence ----------
  async function pollCounts() {
    if (L.status !== 'ready') return;
    await Live.refreshCounts().catch(() => {});
    document.querySelectorAll('[data-playing]').forEach(el => { const g = Live.games.get(+el.dataset.playing); if (g) el.textContent = fmt(g.playing); });
    const tot = $('[data-live="total"]'); if (tot) tot.textContent = fmt(A.totalPlaying());
  }
  async function pollPresence() {
    const ids = follows(); if (!ids.length) return;
    let pres;
    try { pres = await Live.presence(ids); } catch { return; }
    let changed = false;
    ids.forEach(id => {
      const now = pres[id], was = L.presence[id];
      L.presence[id] = now;
      if (!now || !was) return;
      const key = p => p.status + '|' + (p.location || '') + '|' + (p.serverId || '');
      if (key(now) === key(was)) return;
      changed = true;
      const u = finfo()[id] || { name: id };
      let ev = null;
      if (now.status === 'ingame') ev = { type: 'join', text: `joined ${esc(now.location || 'a game')}`, join: now.placeId ? Live.joinUrl(now.placeId, now.serverId) : '' };
      else if (was.status === 'ingame') ev = { type: 'leave', text: `left ${esc(was.location || 'their game')}` };
      else if (now.status === 'online') ev = { type: 'online', text: 'came online' };
      else if (now.status === 'offline') ev = { type: 'offline', text: 'went offline' };
      if (!ev) return;
      Object.assign(ev, { id, t: Date.now() });
      L.feed.unshift(ev); L.feed.length = Math.min(L.feed.length, 50);
      if (ev.type === 'join') toast(`<b>${esc(u.displayName || u.name)}</b> ${ev.text}`, ev.join ? { label: 'Join', fn: () => window.open(ev.join, '_blank') } : null);
    });
    // refresh presence-dependent pages without losing scroll position
    if (changed || !L.presenceLoaded) {
      L.presenceLoaded = true;
      if (/^#\/(home|people\?tab=following|people$)/.test(location.hash) || location.hash === '#/people') { const y = scrollY; A.render(); scrollTo(0, y); }
    }
  }

  function stop() { timers.splice(0).forEach(clearInterval); }
  async function start() {
    stop();
    L.status = 'loading'; A.render();
    try {
      await Live.init();
      L.status = 'ready';
    } catch (e) {
      L.status = 'error'; L.err = e.message || String(e);
    }
    if (A.isLive()) {
      const y = scrollY; A.render(); scrollTo(0, y);
      timers.push(setInterval(pollCounts, 30000), setInterval(pollPresence, 20000));
      pollPresence();
    }
  }

  const demoBoot = A.boot;
  A.boot = () => { demoBoot(); if (A.isLive()) start(); };
})();
