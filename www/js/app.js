// Brickverse — app shell, router and views.
'use strict';

(function () {
  const { ERAS, ERA_CONFIG, GAMES, USERS, CATALOG, HAT_NAMES } = window.BV;
  const $ = (s, el = document) => el.querySelector(s);
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const fmt = n => n >= 1e9 ? (n / 1e9).toFixed(1) + 'B' : n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e4 ? (n / 1e3).toFixed(1) + 'K' : n.toLocaleString();
  const ago = t => { const s = (Date.now() - t) / 1000; return s < 60 ? 'just now' : s < 3600 ? Math.floor(s / 60) + 'm ago' : s < 86400 ? Math.floor(s / 3600) + 'h ago' : Math.floor(s / 86400) + 'd ago'; };

  // ---------- persistent state ----------
  const ME_ID = 1;
  window.ME_ID = ME_ID;
  const KEY = 'brickverse.v1';
  const defaults = () => ({
    era: 2024,
    me: {
      id: ME_ID, name: 'Player' + Math.floor(1000 + Math.random() * 8999), tokens: 100, tickets: 50,
      colors: { head: 'hsl(30,55%,72%)', torso: 'hsl(25,90%,55%)', legs: 'hsl(240,50%,35%)' }, hat: -1,
      owned: [], friends: USERS.filter((_, i) => i % 23 === 0).map(u => u.id), pending: [],
      favorites: [], recent: [], lastBonus: 0, status: 'new here, say hi!',
    },
  });
  let S;
  try { S = Object.assign(defaults(), JSON.parse(localStorage.getItem(KEY) || '{}')); } catch { S = defaults(); }
  const save = () => localStorage.setItem(KEY, JSON.stringify(S));
  const me = () => S.me;
  const meAsUser = () => ({ id: ME_ID, name: S.me.name, colors: S.me.colors, hat: S.me.hat, status: S.me.status, joined: S.era });
  const user = id => id === ME_ID ? meAsUser() : USERS.find(u => u.id === id);
  const game = id => GAMES.find(g => g.id === id);
  const cfg = () => ERA_CONFIG[S.era];
  const isLive = () => S.source !== 'demo';
  window.App = { user, game, me, save, esc, fmt, cfg, ago, isLive, S: () => S, toast, go: h => { location.hash = h; } };

  // ---------- small components ----------
  const avatarImg = (u, cls = '') => `<span class="avatar ${cls}">${Art.avatar(u, { bust: cls.includes('bust') })}</span>`;
  const presenceDot = uid => { const st = Sim.state(uid).status; return `<i class="dot ${st}" data-live-dot="${uid}"></i>`; };
  function presenceText(uid) {
    const st = Sim.state(uid);
    if (st.status === 'ingame') return `Playing <a href="#/game/${st.gameId}">${esc(game(st.gameId).name)}</a>`;
    if (st.status === 'online') return 'Online';
    return 'Offline';
  }
  function thumbHTML(g, opts = {}) {
    if (g.live) {
      const src = opts.icon ? (g.iconUrl || g.thumbUrl) : g.thumbUrl;
      return src ? `<img class="thumb" src="${esc(src)}" alt="" loading="lazy" referrerpolicy="no-referrer">` : '<div class="thumb ph"></div>';
    }
    return Art.thumb(g, opts);
  }
  function gameCard(g, variant = '') {
    // Phone-app eras show square game icons; desktop eras and "big" tiles use wide thumbnails.
    const icon = !cfg().desktop && variant !== 'big';
    return `<a class="gcard ${variant} ${icon ? 'sq' : ''}" href="#/game/${g.id}">
      <div class="gthumb">${thumbHTML(g, { title: variant === 'big', icon })}</div>
      <div class="gname">${esc(g.name)}</div>
      <div class="gmeta"><span class="likes">${Icon('like')} ${g.likes}%</span> <span class="playing">${Icon('users')} <b data-playing="${g.id}">${fmt(playingOf(g))}</b></span></div>
    </a>`;
  }
  const currencyHTML = () => {
    if (isLive()) return '';
    const c = cfg().currency;
    return `<span class="cur tokens" title="${c[0]}">◆ <b data-live="tokens">${fmt(me().tokens)}</b></span>` +
      (c[1] ? `<span class="cur tickets" title="${c[1]}">✦ <b data-live="tickets">${fmt(me().tickets)}</b></span>` : '');
  };
  function feedItem(ev) {
    const u = user(ev.userId); if (!u) return '';
    const g = ev.gameId && game(ev.gameId);
    const verb = ev.type === 'join' ? `joined <a href="#/game/${g.id}">${esc(g.name)}</a>`
      : ev.type === 'leave' ? `left ${esc(g.name)}`
      : ev.type === 'online' ? 'came online' : 'went offline';
    return `<li class="feed-${ev.type}">${avatarImg(u, 'xs bust')}<span><a href="#/user/${u.id}">${esc(u.name)}</a> ${verb}</span><time>${ago(ev.t)}</time></li>`;
  }
  const playingOf = g => g.live ? (g.playing || 0) : Sim.playing(g.id);
  const eraList = () => isLive() ? Live.eraGames(S.era) : Sim.eraGames();
  const totalPlaying = () => eraList().reduce((a, g) => a + playingOf(g), 0);
  const sortedGames = (by = 'popular') => {
    const list = eraList().slice();
    if (by === 'popular') list.sort((a, b) => playingOf(b) - playingOf(a));
    if (by === 'rated') list.sort((a, b) => b.likes - a.likes);
    if (by === 'new') list.sort((a, b) => b.year - a.year || b.id - a.id);
    if (by === 'visits') list.sort((a, b) => b.visits - a.visits);
    return list;
  };
  const friendsSorted = () => me().friends.map(user).filter(u => u && u.joined <= S.era).sort((a, b) => {
    const o = { ingame: 0, online: 1, offline: 2 };
    return o[Sim.state(a.id).status] - o[Sim.state(b.id).status];
  });
  function friendTile(u) {
    const st = Sim.state(u.id);
    return `<a class="ftile" href="#/user/${u.id}">${avatarImg(u, 'md bust')}${presenceDot(u.id)}
      <span class="fname">${esc(u.name)}</span>
      <span class="fsub" data-live-presence="${u.id}">${st.status === 'ingame' ? esc(game(st.gameId).name) : ''}</span></a>`;
  }

  // ---------- header / nav ----------
  function navLinks() {
    const c = cfg();
    return [
      ['home', 'Home', 'home'], ['games', c.games, S.era >= 2024 ? 'charts' : 'games'], ['catalog', c.catalog, 'shop'],
      ['avatar', c.avatar, 'avatar'], ['people', c.people, 'friends'], ['more', S.era >= 2018 ? 'More' : 'Settings', S.era >= 2018 ? 'more' : 'gear'],
    ];
  }
  const TITLES = { game: 'Game', user: 'Profile' };
  function myBadge(cls) {
    if (isLive() && me().roblox && me().roblox.headshot) return `<span class="avatar ${cls}"><img src="${esc(me().roblox.headshot)}" alt="" referrerpolicy="no-referrer"></span>`;
    return avatarImg(meAsUser(), cls + ' bust');
  }
  const myName = () => isLive() && me().roblox ? me().roblox.displayName : me().name;
  function renderChrome() {
    const c = cfg();
    const html_ = document.documentElement;
    html_.dataset.era = S.era;
    html_.dataset.nav = c.desktop ? 'desktop' : c.nav;
    html_.toggleAttribute('data-desktop', !!c.desktop);
    const route = currentRoute()[0] || 'home';
    const links = navLinks();
    const live = isLive() ? '<span class="live-badge">LIVE</span>' : '';
    const logo = `<a class="logo" href="#/home" aria-label="Brickverse home"><span class="logo-mark"></span><span class="logo-text">Brickverse</span>${live}</a>`;
    let html = '';
    if (c.desktop) {
      const online = isLive() ? '' : `<span><b data-live="online">${fmt(Sim.onlineCount())}</b> users online</span>`;
      html = `<header class="d-head"><div class="d-wrap d-head-row">${logo}
          <div class="d-login">${currencyHTML()}<span>Logged in as <a href="#/user/${isLive() && me().roblox ? me().roblox.id : ME_ID}"><b>${esc(myName())}</b></a></span><a href="#/more">Settings</a></div></div></header>
        <nav class="d-nav"><div class="d-wrap">${links.map(([r, l]) => `<a href="#/${r}" class="${route === r ? 'on' : ''}">${l}</a>`).join('')}</div></nav>
        <div class="d-sub"><div class="d-wrap">${online}<span class="d-tag">${esc(c.tagline)}</span>
          ${S.era >= 2010 ? `<form class="d-search" data-form="games"><input name="q" placeholder="Search games"><button>Search</button></form>` : ''}</div></div>`;
    } else {
      const root = !TITLES[route];
      const title = route === 'home' ? logo : `<span class="ab-title-text">${esc(TITLES[route] || (links.find(l => l[0] === route) || ['', ''])[1])}</span>`;
      const lead = !root ? `<button class="ab-btn" data-act="back" aria-label="Back">${Icon('back')}</button>`
        : c.nav === 'drawer' ? `<button class="ab-btn" data-act="drawer" aria-label="Menu">${Icon('menu')}</button>` : '';
      html = `<header class="appbar"><div class="ab-row">${lead}<div class="ab-title">${title}</div>
          <a class="ab-btn" href="#/games" aria-label="Search">${Icon('search')}</a>
          ${currencyHTML() ? `<span class="ab-cur">${currencyHTML()}</span>` : ''}
          ${c.nav === 'bottom' ? `<a class="ab-btn" href="#/user/${isLive() && me().roblox ? me().roblox.id : ME_ID}" aria-label="Profile">${myBadge('xs')}</a>` : ''}</div></header>`;
      if (c.nav === 'drawer') {
        html += `<aside class="drawer" id="drawer"><div class="drawer-me">${myBadge('md')}<div><b>${esc(myName())}</b><div>${currencyHTML()}</div></div></div>
          ${links.map(([r, l, i]) => `<a href="#/${r}" class="${route === r ? 'on' : ''}">${Icon(i)}<span>${l}</span></a>`).join('')}</aside><div class="scrim" data-act="drawer"></div>`;
      } else {
        html += `<nav class="tabbar">${links.filter(l => l[0] !== 'catalog').map(([r, l, i]) => `<a href="#/${r}" class="${route === r ? 'on' : ''}">${Icon(i)}<small>${l}</small></a>`).join('')}</nav>`;
      }
    }
    $('#chrome').innerHTML = html;
    $('#era-chip').textContent = '⏱ ' + S.era;
    fitDesktop();
  }

  // Desktop eras: lay the page out at 1000px wide and scale it to the phone, like an old site in a mobile browser.
  const DESK_W = 900;
  function fitDesktop() {
    const desk = !!cfg().desktop;
    // Measure the physical screen: innerWidth grows to fit the wide page and can't be trusted here.
    const screenW = Math.min(window.screen.width || window.innerWidth, window.outerWidth || Infinity);
    const z = desk ? Math.min(1, screenW / DESK_W) : '';
    ['#chrome', '#view'].forEach(sel => { $(sel).style.zoom = z; });
    const vp = document.querySelector('meta[name=viewport]');
    vp.content = 'width=device-width, initial-scale=1, viewport-fit=cover, maximum-scale=' + (desk ? 5 : 1);
  }
  window.addEventListener('resize', () => cfg().desktop && fitDesktop());

  function footer() {
    if (!cfg().desktop) return '';
    return `<footer class="d-foot"><div class="d-wrap"><nav><a href="#/home">Home</a> | <a href="#/games">Games</a> | <a href="#/catalog">Catalog</a> | <a href="#/people">People</a> | <a href="#/more">Settings</a></nav>
      <p>Brickverse is an unofficial fan project. Game, avatar and item images in Live mode are loaded from Roblox and belong to their owners.</p>
      <p>&copy; ${S.era} Brickverse fan recreation</p></div></footer>`;
  }

  // ---------- views ----------
  const views = {};

  views.home = () => {
    const c = cfg();
    const top = sortedGames('popular');
    const friends = friendsSorted();
    const recent = me().recent.map(game).filter(g => g && g.year <= S.era);
    const bonusReady = Date.now() - me().lastBonus > 20 * 3600e3;
    const bonus = bonusReady ? `<div class="bonus"><b>Daily bonus ready!</b> <button class="btn" data-act="bonus">Collect 25 ${c.currency[0]}</button></div>` : '';
    const feed = `<ul class="feed" id="live-feed">${Sim.feed().slice(0, 12).map(feedItem).join('') || '<li class="muted">Waiting for activity…</li>'}</ul>`;

    if (c.home === 'classic') {
      return `<div class="d-cols"><div class="d-side">
        <section class="box welcome"><h3>Welcome, ${esc(me().name)}!</h3><div class="center">${avatarImg(meAsUser(), 'lg')}</div>
          <p>${currencyHTML()}</p><p><a href="#/avatar">Change Character</a> · <a href="#/more">Settings</a></p></section>${bonus}
        <section class="box"><h3>My Friends (${friends.length})</h3><div class="frow">${friends.slice(0, 9).map(friendTile).join('') || '<p class="muted">No friends yet.</p>'}</div><a href="#/people">All Friends »</a></section>
        <section class="box news"><h3>Brickverse News</h3><ul><li><b>${S.era}:</b> ${eraNews()}</li><li>Never give your password to anyone!</li></ul></section>
      </div><div class="d-main">
        <section class="box intro"><h2>${esc(c.tagline)}</h2><p>Brickverse is a free online universe where you can build places, make friends and play games made by other members.</p><a class="btn big" href="#/games">Play Now</a></section>
        <section class="box"><h3>Cool Places</h3><ol class="glist">${top.slice(0, 8).map(g => `<li><a href="#/game/${g.id}">${Art.thumb(g)}</a>
          <div><a href="#/game/${g.id}"><b>${esc(g.name)}</b></a><br><small>by ${esc(user(g.creatorId).name)}</small><br><small><b data-playing="${g.id}">${fmt(Sim.playing(g.id))}</b> players online</small><br><small>${esc(g.desc)}</small></div></li>`).join('')}</ol>
          <a href="#/games">See all games »</a></section>
        <section class="box"><h3>Who's playing right now</h3>${feed}</section>
      </div></div>`;
    }
    if (c.home === 'portal') {
      return `<div class="d-cols"><div class="d-side">
        <section class="box me-card"><h3>${esc(me().name)}</h3><div class="center">${avatarImg(meAsUser(), 'lg')}</div><p class="muted center">"${esc(me().status)}"</p>
          <p class="center">${currencyHTML()}</p><a class="btn" href="#/avatar">Change Character</a></section>${bonus}
        <section class="box"><h3>Best Friends</h3><div class="frow">${friends.slice(0, 9).map(friendTile).join('')}</div><a href="#/people">See all</a></section>
        <section class="box news"><h3>News</h3><p><b>${S.era}:</b> ${eraNews()}</p></section>
      </div><div class="d-main">
        ${recent.length ? `<section class="box"><h3>Recently Played</h3><div class="grid2">${recent.slice(0, 4).map(g => gameCard(g)).join('')}</div></section>` : ''}
        <section class="box"><h3>Popular Games</h3><div class="grid2">${top.slice(0, 8).map(g => gameCard(g)).join('')}</div><a href="#/games">See all »</a></section>
        <section class="box"><h3>My Feed</h3>${feed}</section>
      </div></div>`;
    }
    if (c.home === 'dashboard') {
      return `<div class="dash"><div class="hello">${avatarImg(meAsUser(), 'md bust')}<h1>Hello, ${esc(me().name)}!</h1></div>${bonus}
        <section><div class="sec-h"><h3>Friends (${friends.length})</h3><a href="#/people">See All</a></div><div class="hscroll friends">${friends.map(friendTile).join('')}</div></section>
        ${recent.length ? `<section><div class="sec-h"><h3>Continue Playing</h3></div><div class="hscroll">${recent.map(g => gameCard(g)).join('')}</div></section>` : ''}
        <section><div class="sec-h"><h3>Popular</h3><a href="#/games">See All</a></div><div class="hscroll">${top.slice(0, 10).map(g => gameCard(g)).join('')}</div></section>
        <section><div class="sec-h"><h3>Top Rated</h3><a href="#/games?sort=rated">See All</a></div><div class="hscroll">${sortedGames('rated').slice(0, 10).map(g => gameCard(g)).join('')}</div></section>
        <section><div class="sec-h"><h3>Friend Activity</h3></div>${feed}</section></div>`;
    }
    // modern
    return `<div class="modern"><div class="hello">${avatarImg(meAsUser(), 'lg bust')}<div><h1>${esc(me().name)}</h1><p class="muted">${currencyHTML()}</p></div></div>${bonus}
      <section><div class="sec-h"><h3>Friends (${friends.length})</h3><a href="#/people">See All ›</a></div><div class="hscroll friends">${friends.map(friendTile).join('')}</div></section>
      ${recent.length ? `<section><div class="sec-h"><h3>Continue</h3></div><div class="hscroll">${recent.map(g => gameCard(g)).join('')}</div></section>` : ''}
      ${S.era >= 2024 ? `<section><div class="sec-h"><h3>Today's Picks</h3></div><div class="hscroll">${top.slice(0, 5).map(g => gameCard(g, 'big')).join('')}</div></section>` : ''}
      <section><div class="sec-h"><h3>Recommended For You</h3></div><div class="grid2">${sortedGames('rated').slice(0, 6).map(g => gameCard(g)).join('')}</div></section>
      <section><div class="sec-h"><h3>Trending Now</h3><a href="#/games">See All ›</a></div><div class="hscroll">${top.slice(0, 10).map(g => gameCard(g)).join('')}</div></section>
      <section><div class="sec-h"><h3>Live Activity</h3></div>${feed}</section></div>`;
  };

  function eraNews() {
    return {
      2006: 'Brickverse opens its doors! Build your first place today.', 2008: 'Tickets are here: earn them every day you log in.',
      2010: 'New: game passes and bigger servers.', 2012: 'Brickverse is now on tablets!', 2013: 'The Brickverse phone app is here!', 2014: 'Brickverse comes to phones everywhere.',
      2016: 'Brickverse VR is in testing.', 2018: 'Over 1 million creators and counting.', 2021: 'Spatial voice chat is rolling out.', 2024: 'Daily Picks are live.',
    }[S.era];
  }

  views.games = (_, q) => {
    const sort = q.get('sort') || 'popular', term = (q.get('q') || '').toLowerCase(), genre = q.get('genre') || '';
    let list = sortedGames(sort);
    if (term) list = list.filter(g => g.name.toLowerCase().includes(term) || g.genre.toLowerCase().includes(term));
    if (genre) list = list.filter(g => g.genre === genre);
    const genres = [...new Set(eraList().map(g => g.genre))].sort();
    const tabs = [['popular', 'Popular'], ['rated', 'Top Rated'], ['new', 'Newest'], ['visits', 'Most Visited']];
    return `<h1 class="page-h">${cfg().games}</h1>
      <form class="search" data-form="games"><input name="q" placeholder="Search games" value="${esc(term)}"><button class="btn">Search</button></form>
      <div class="tabs">${tabs.map(([k, l]) => `<a class="${k === sort ? 'on' : ''}" href="#/games?sort=${k}${genre ? '&genre=' + genre : ''}">${l}</a>`).join('')}</div>
      <div class="chips"><a class="${!genre ? 'on' : ''}" href="#/games?sort=${sort}">All</a>${genres.map(x => `<a class="${x === genre ? 'on' : ''}" href="#/games?sort=${sort}&genre=${encodeURIComponent(x)}">${x}</a>`).join('')}</div>
      <p class="muted"><b data-live="total">${fmt(totalPlaying())}</b> people playing right now${isLive() ? ' (live from Roblox)' : ''}</p>
      <div class="grid2">${list.map(g => gameCard(g)).join('') || `<p>No games found${isLive() ? ` that already existed in ${S.era}` : ''}.</p>`}</div>`;
  };

  function serversHTML(g) {
    const list = Sim.servers(g.id);
    return list.map(s => {
      const ids = [...s.players];
      const friendsIn = ids.filter(id => me().friends.includes(id)).length;
      return `<div class="server"><div class="srv-info"><b>${s.players.size} of ${s.max} people</b>
        ${friendsIn ? `<span class="tag">${friendsIn} friend${friendsIn > 1 ? 's' : ''}</span>` : ''}
        <small>Ping ${s.ping}ms · Server #${s.id}</small>
        <div class="bar"><i style="width:${(s.players.size / s.max) * 100}%"></i></div>
        <div class="srv-players">${ids.slice(0, 10).map(id => { const u = user(id); return u ? `<a href="#/user/${id}" title="${esc(u.name)}">${avatarImg(u, 'xs bust')}</a>` : ''; }).join('')}</div></div>
        <button class="btn" data-act="join" data-g="${g.id}" data-s="${s.id}" ${s.players.size >= s.max ? 'disabled' : ''}>${s.players.size >= s.max ? 'Full' : 'Join'}</button></div>`;
    }).join('');
  }

  views.game = ([, id], q) => {
    const g = game(+id);
    if (!g || g.year > S.era) return `<div class="box"><h2>This game doesn't exist yet in ${S.era}.</h2><a href="#/games">Back to games</a></div>`;
    const tab = q.get('tab') || 'about';
    const fav = me().favorites.includes(g.id);
    const creator = user(g.creatorId);
    const recentJoins = Sim.feed().filter(e => e.gameId === g.id && e.type === 'join').slice(0, 6);
    return `<div class="game-page"><div class="gp-top"><div class="gp-thumb">${Art.thumb(g, { title: true })}</div><div class="gp-info">
      <h1>${esc(g.name)}</h1><p class="by">By <a href="#/user/${creator.id}">${esc(creator.name)}</a></p>
      <button class="btn play" data-act="join" data-g="${g.id}">${Icon('play')} Play</button>
      <div class="gp-actions"><button class="btn ghost" data-act="fav" data-g="${g.id}">${fav ? '★ Favorited' : '☆ Favorite'}</button>
        <div class="vote"><span>👍 ${g.likes}%</span><div class="bar"><i style="width:${g.likes}%"></i></div></div></div>
      </div></div>
      <div class="tabs"><a class="${tab === 'about' ? 'on' : ''}" href="#/game/${g.id}?tab=about">About</a><a class="${tab === 'servers' ? 'on' : ''}" href="#/game/${g.id}?tab=servers">Servers</a></div>
      ${tab === 'about' ? `<p>${esc(g.desc)}</p>
        <dl class="stats"><div><dt>Playing</dt><dd data-playing="${g.id}">${fmt(Sim.playing(g.id))}</dd></div><div><dt>Visits</dt><dd>${fmt(g.visits)}</dd></div>
        <div><dt>Favorites</dt><dd>${fmt(g.favs + (fav ? 1 : 0))}</dd></div><div><dt>Server Size</dt><dd>${g.maxPlayers}</dd></div>
        <div><dt>Created</dt><dd>${g.year}</dd></div><div><dt>Genre</dt><dd>${g.genre}</dd></div></dl>
        <h3>Just joined</h3><ul class="feed" id="game-joins">${recentJoins.map(feedItem).join('') || '<li class="muted">Watching for new players…</li>'}</ul>`
      : `<p class="muted">Servers update live as people join and leave.</p><div id="server-list" data-g="${g.id}">${serversHTML(g)}</div>`}
    </div>`;
  };

  views.people = (_, q) => {
    const tab = q.get('tab') || 'friends', term = (q.get('q') || '').toLowerCase();
    let list;
    if (tab === 'friends') list = friendsSorted();
    else {
      list = USERS.filter(u => u.joined <= S.era);
      if (tab === 'online') list = list.filter(u => Sim.state(u.id).status !== 'offline');
      if (term) list = list.filter(u => u.name.toLowerCase().includes(term));
      list = list.slice(0, 60);
    }
    const reqs = me().pending.length;
    return `<h1 class="page-h">${cfg().people}</h1>
      <form class="search" data-form="people"><input name="q" placeholder="Search people" value="${esc(term)}"><button class="btn">Search</button></form>
      <div class="tabs"><a class="${tab === 'friends' ? 'on' : ''}" href="#/people?tab=friends">Friends (${me().friends.length})</a>
      <a class="${tab === 'online' ? 'on' : ''}" href="#/people?tab=online">Online Now</a><a class="${tab === 'all' ? 'on' : ''}" href="#/people?tab=all">Everyone</a></div>
      ${reqs ? `<p class="muted">${reqs} friend request${reqs > 1 ? 's' : ''} sent, waiting for a reply…</p>` : ''}
      <ul class="plist">${list.map(u => `<li><a href="#/user/${u.id}">${avatarImg(u, 'sm bust')}${presenceDot(u.id)}</a>
        <div><a href="#/user/${u.id}"><b>${esc(u.name)}</b></a><small data-live-presence-full="${u.id}">${presenceText(u.id)}</small></div>
        ${Sim.state(u.id).status === 'ingame' ? `<button class="btn sm" data-act="follow" data-u="${u.id}">Join</button>` : ''}</li>`).join('') || '<li class="muted">Nobody here yet.</li>'}</ul>`;
  };

  views.user = ([, id]) => {
    const uid = +id, u = user(uid);
    if (!u) return '<p>User not found.</p>';
    const isMe = uid === ME_ID, isFriend = me().friends.includes(uid), pending = me().pending.includes(uid);
    const st = Sim.state(uid);
    const made = GAMES.filter(g => g.creatorId === uid && g.year <= S.era);
    return `<div class="profile">${avatarImg(u, 'xl')}<h1>${esc(u.name)} ${isMe ? '' : presenceDot(uid)}</h1>
      <p class="muted">"${esc(u.status)}"</p>
      <p data-live-presence-full="${uid}">${isMe ? 'This is you!' : presenceText(uid)}</p>
      <div class="row">${isMe ? `<a class="btn" href="#/avatar">Edit ${cfg().avatar}</a><a class="btn ghost" href="#/more">Settings</a>`
        : `${st.status === 'ingame' ? `<button class="btn play" data-act="follow" data-u="${uid}">Join Game</button>` : ''}
        <button class="btn ghost" data-act="friend" data-u="${uid}">${isFriend ? 'Unfriend' : pending ? 'Request Sent' : 'Add Friend'}</button>`}</div>
      <dl class="stats"><div><dt>Joined</dt><dd>${u.joined}</dd></div><div><dt>Friends</dt><dd>${isMe ? me().friends.length : 20 + (uid % 180)}</dd></div>
      <div><dt>Hat</dt><dd>${u.hat >= 0 ? HAT_NAMES[u.hat] : '—'}</dd></div></dl>
      ${made.length ? `<h3>Creations</h3><div class="grid2">${made.map(g => gameCard(g)).join('')}</div>` : ''}</div>`;
  };

  views.catalog = (_, q) => {
    const type = q.get('type') || '';
    const items = CATALOG.filter(i => i.year <= S.era && (!type || i.type === type));
    return `<h1 class="page-h">${cfg().catalog}</h1><p>${currencyHTML()}</p>
      <div class="chips">${['', 'Hat', 'Shirt', 'Pants'].map(t => `<a class="${t === type ? 'on' : ''}" href="#/catalog${t ? '?type=' + t : ''}">${t || 'All'}</a>`).join('')}</div>
      <div class="grid3">${items.map(i => {
        const look = { colors: { ...me().colors, ...(i.torso ? { torso: i.torso } : {}), ...(i.legs ? { legs: i.legs } : {}) }, hat: i.hat ?? me().hat };
        const owned = me().owned.includes(i.id);
        return `<div class="item">${avatarImg(look, 'md')}<b>${esc(i.name)}</b><small>${i.type}</small>
          <button class="btn sm" data-act="buy" data-i="${i.id}" ${owned ? 'disabled' : ''}>${owned ? 'Owned' : '◆ ' + i.price}</button></div>`;
      }).join('')}</div>`;
  };

  const SWATCHES = ['hsl(45,85%,65%)', 'hsl(30,55%,55%)', 'hsl(25,45%,35%)', 'hsl(0,0%,95%)', 'hsl(0,0%,20%)', 'hsl(0,70%,50%)', 'hsl(25,90%,55%)',
    'hsl(55,90%,55%)', 'hsl(120,45%,40%)', 'hsl(170,60%,45%)', 'hsl(210,70%,50%)', 'hsl(240,50%,35%)', 'hsl(275,50%,50%)', 'hsl(320,65%,60%)'];
  views.avatar = (_, q) => {
    const part = q.get('part') || 'head';
    const owned = CATALOG.filter(i => me().owned.includes(i.id));
    return `<h1 class="page-h">${cfg().avatar}</h1><div class="av-edit"><div class="av-stage">${avatarImg(meAsUser(), 'xl')}</div>
      <div class="tabs">${['head', 'torso', 'legs'].map(p => `<a class="${p === part ? 'on' : ''}" href="#/avatar?part=${p}">${p[0].toUpperCase() + p.slice(1)}</a>`).join('')}</div>
      <div class="swatches">${SWATCHES.map(c => `<button style="background:${c}" class="${me().colors[part] === c ? 'on' : ''}" data-act="color" data-part="${part}" data-c="${c}" aria-label="color"></button>`).join('')}</div>
      <h3>My Items</h3>${owned.length ? `<div class="grid3">${owned.map(i => {
        const on = (i.hat !== undefined && me().hat === i.hat) || (i.torso && me().colors.torso === i.torso) || (i.legs && me().colors.legs === i.legs);
        return `<button class="item ${on ? 'on' : ''}" data-act="wear" data-i="${i.id}"><b>${esc(i.name)}</b><small>${on ? 'Wearing' : 'Tap to wear'}</small></button>`;
      }).join('')}</div>` : `<p class="muted">You don't own anything yet. Visit the <a href="#/catalog">${cfg().catalog}</a>.</p>`}
      ${me().hat >= 0 ? '<button class="btn ghost" data-act="nohat">Remove hat</button>' : ''}</div>`;
  };

  views.more = () => `<h1 class="page-h">Settings</h1>
    <section class="box"><h3>Time Machine</h3><p class="muted">Switch the whole site to how it looked in another year. Games and members that didn't exist yet disappear.</p>
      <div class="era-grid">${ERAS.map(y => `<button class="${y === S.era ? 'on' : ''}" data-act="era" data-y="${y}">${y}</button>`).join('')}</div></section>
    <section class="box"><h3>Account</h3><form data-form="profile"><label>Username<input name="name" maxlength="20" value="${esc(me().name)}"></label>
      <label>Status<input name="status" maxlength="40" value="${esc(me().status)}"></label><button class="btn">Save</button></form></section>
    <section class="box"><h3>Install as an app</h3><p class="muted">On Android Chrome: menu ⋮ → <b>Install app</b> / <b>Add to Home screen</b>. It works offline once installed.</p>
      <button class="btn" data-act="install" id="install-btn" hidden>Install Brickverse</button></section>
    <section class="box"><h3>Data</h3><button class="btn ghost" data-act="reset">Reset all progress</button></section>`;

  // ---------- router ----------
  function currentRoute() {
    const [path, qs] = location.hash.replace(/^#\/?/, '').split('?');
    return [...path.split('/'), new URLSearchParams(qs || '')];
  }
  let routeToken = 0;
  function render() {
    const parts = currentRoute();
    const q = parts.pop();
    const name = parts[0] || 'home';
    if (name !== 'play') window.Play && Play.stop();
    document.body.classList.toggle('playing', name === 'play');
    closeDrawer();
    if (name === 'play' && isLive()) { location.hash = '#/home'; return; }
    renderChrome();
    if (name === 'play') { $('#view').innerHTML = ''; Play.start(+parts[1], +parts[2] || null); return; }
    routeToken++;
    const v = views[name] || views.home;
    $('#view').innerHTML = `<div class="page page-${name}">${v(parts, q)}</div>${footer()}`;
    window.scrollTo(0, 0);
    installBtn();
  }
  window.addEventListener('hashchange', render);

  // ---------- actions ----------
  function closeDrawer() { document.body.classList.remove('drawer-open'); }
  function joinGame(gid, sid) {
    const r = me().recent.filter(x => x !== gid); r.unshift(gid); me().recent = r.slice(0, 8); save();
    location.hash = `#/play/${gid}${sid ? '/' + sid : ''}`;
  }
  const actions = {
    drawer: () => document.body.classList.toggle('drawer-open'),
    back: () => { if (history.length > 1) history.back(); else location.hash = '#/home'; },
    join: el => joinGame(+el.dataset.g, +el.dataset.s || null),
    follow: el => {
      const st = Sim.state(+el.dataset.u);
      if (st.status !== 'ingame') return toast(`${user(+el.dataset.u).name} isn't in a game anymore.`);
      const s = Sim.serverById(st.gameId, st.serverId);
      if (s && s.players.size >= s.max) return toast('That server is full!');
      joinGame(st.gameId, st.serverId);
    },
    fav: el => { const id = +el.dataset.g, f = me().favorites; f.includes(id) ? f.splice(f.indexOf(id), 1) : f.push(id); save(); render(); },
    friend: el => {
      const id = +el.dataset.u, f = me().friends;
      if (f.includes(id)) { f.splice(f.indexOf(id), 1); toast(`Removed ${user(id).name} from friends.`); }
      else if (!me().pending.includes(id)) {
        me().pending.push(id); toast(`Friend request sent to ${user(id).name}.`);
        setTimeout(() => {
          me().pending = me().pending.filter(x => x !== id);
          if (Math.random() < 0.8) { me().friends.push(id); toast(`${user(id).name} accepted your friend request!`); }
          else toast(`${user(id).name} didn't accept your request.`);
          save(); if (/^#\/(user|people|home)/.test(location.hash)) render();
        }, 3000 + Math.random() * 5000);
      }
      save(); render();
    },
    buy: el => {
      const i = CATALOG.find(x => x.id === +el.dataset.i);
      if (me().tokens < i.price) return toast(`Not enough ${cfg().currency[0]}! Play games or collect your daily bonus.`);
      me().tokens -= i.price; me().owned.push(i.id); save(); toast(`You bought ${i.name}! Wear it from ${cfg().avatar}.`); render();
    },
    wear: el => {
      const i = CATALOG.find(x => x.id === +el.dataset.i);
      if (i.hat !== undefined) me().hat = i.hat;
      if (i.torso) me().colors.torso = i.torso;
      if (i.legs) me().colors.legs = i.legs;
      save(); render();
    },
    nohat: () => { me().hat = -1; save(); render(); },
    color: el => { me().colors[el.dataset.part] = el.dataset.c; save(); render(); },
    bonus: () => { me().tokens += 25; me().lastBonus = Date.now(); save(); toast(`+25 ${cfg().currency[0]}!`); render(); },
    era: el => setEra(+el.dataset.y),
    eras: () => $('#era-sheet').classList.toggle('open'),
    install: async () => { if (deferredPrompt) { deferredPrompt.prompt(); await deferredPrompt.userChoice; deferredPrompt = null; installBtn(); } },
    reset: () => { if (confirm('Reset all Brickverse progress?')) { localStorage.removeItem(KEY); location.hash = '#/home'; location.reload(); } },
  };
  document.addEventListener('click', e => {
    const el = e.target.closest('[data-act]');
    if (!el) { if (e.target.closest('.drawer a')) closeDrawer(); return; }
    e.preventDefault();
    actions[el.dataset.act] && actions[el.dataset.act](el);
  });
  document.addEventListener('submit', e => {
    const f = e.target; e.preventDefault();
    const d = new FormData(f);
    if (f.dataset.form === 'games') location.hash = `#/games?q=${encodeURIComponent(d.get('q'))}`;
    if (f.dataset.form === 'people') location.hash = `#/people?tab=all&q=${encodeURIComponent(d.get('q'))}`;
    if (f.dataset.form === 'profile') {
      const n = String(d.get('name')).trim().replace(/[^\w]/g, '').slice(0, 20);
      if (n.length < 3) return toast('Usernames need at least 3 letters or numbers.');
      me().name = n; me().status = String(d.get('status')).slice(0, 40); save(); toast('Saved!'); render();
    }
  });

  function setEra(y) {
    S.era = y; save();
    $('#era-sheet').classList.remove('open');
    if (!isLive()) Sim.start(y);
    toast(`Welcome to ${y}!`);
    if (/^#\/(game|user)\//.test(location.hash) || location.hash.startsWith('#/play')) location.hash = '#/home'; else render();
  }

  // ---------- toasts ----------
  function toast(html, action) {
    const t = document.createElement('div');
    t.className = 'toast';
    t.innerHTML = `<span>${html}</span>`;
    if (action) { const b = document.createElement('button'); b.className = 'btn sm'; b.textContent = action.label; b.onclick = () => { action.fn(); t.remove(); }; t.appendChild(b); }
    $('#toasts').appendChild(t);
    setTimeout(() => t.classList.add('out'), 4200);
    setTimeout(() => t.remove(), 4700);
  }

  // ---------- live updates from the simulation ----------
  Sim.on(ev => {
    if (ev.type === 'tick') {
      document.querySelectorAll('[data-playing]').forEach(el => { el.textContent = fmt(Sim.playing(+el.dataset.playing)); });
      const tot = $('[data-live="total"]'); if (tot) tot.textContent = fmt(Sim.totalPlaying());
      const on = $('[data-live="online"]'); if (on) on.textContent = fmt(Sim.onlineCount());
      return;
    }
    // presence indicators
    document.querySelectorAll(`[data-live-dot="${ev.userId}"]`).forEach(el => { el.className = 'dot ' + Sim.state(ev.userId).status; });
    document.querySelectorAll(`[data-live-presence="${ev.userId}"]`).forEach(el => { const st = Sim.state(ev.userId); el.textContent = st.status === 'ingame' ? game(st.gameId).name : ''; });
    document.querySelectorAll(`[data-live-presence-full="${ev.userId}"]`).forEach(el => { el.innerHTML = presenceText(ev.userId); });
    // feeds
    const feed = $('#live-feed');
    if (feed && ev.type !== 'offline') { feed.querySelector('.muted')?.remove(); feed.insertAdjacentHTML('afterbegin', feedItem(ev)); while (feed.children.length > 12) feed.lastChild.remove(); }
    const gj = $('#game-joins');
    if (gj && ev.type === 'join' && location.hash.startsWith(`#/game/${ev.gameId}`)) { gj.querySelector('.muted')?.remove(); gj.insertAdjacentHTML('afterbegin', feedItem(ev)); while (gj.children.length > 6) gj.lastChild.remove(); }
    const sl = $('#server-list');
    if (sl && (ev.type === 'join' || ev.type === 'leave') && +sl.dataset.g === ev.gameId) sl.innerHTML = serversHTML(game(ev.gameId));
    // friend notifications
    if (ev.type === 'join' && me().friends.includes(ev.userId) && !document.body.classList.contains('playing')) {
      const u = user(ev.userId);
      toast(`<b>${esc(u.name)}</b> joined ${esc(game(ev.gameId).name)}`, { label: 'Join', fn: () => actions.follow({ dataset: { u: ev.userId } }) });
    }
  });

  // ---------- install prompt (Android Chrome) ----------
  let deferredPrompt = null;
  window.addEventListener('beforeinstallprompt', e => { e.preventDefault(); deferredPrompt = e; installBtn(); });
  function installBtn() { const b = $('#install-btn'); if (b) b.hidden = !deferredPrompt; }
  if ('serviceWorker' in navigator && location.protocol !== 'file:') navigator.serviceWorker.register('sw.js').catch(() => {});

  // ---------- boot ----------
  $('#era-sheet').innerHTML = `<h3>Time Machine</h3><div class="era-grid">${ERAS.map(y => `<button data-act="era" data-y="${y}">${y}<small>${ERA_CONFIG[y].desktop ? 'Website' : 'Phone app'}</small></button>`).join('')}</div>`;
  Object.assign(App, { views, actions, render, renderChrome, gameCard, thumbHTML, feedItem, sortedGames, currencyHTML, avatarImg, closeDrawer, setEra,
    token: () => routeToken, playingOf, totalPlaying, eraList, presenceDot, friendTile });
  App.boot = () => {
    if (!isLive()) Sim.start(S.era);
    if (!location.hash) location.hash = '#/home';
    render();
    // Launch splash: shown for phone-app eras, skipped for the desktop websites.
    const sp = $('#splash');
    if (cfg().desktop) sp.remove();
    else setTimeout(() => { sp.classList.add('out'); setTimeout(() => sp.remove(), 400); }, 900);
  };
})();
