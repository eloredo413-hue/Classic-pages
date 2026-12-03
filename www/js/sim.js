// Brickverse — live world simulation.
// Every simulated user is offline, online (on the website) or inside a specific
// game server. A tick moves people around and emits events the UI listens to.
'use strict';

(function () {
  const { GAMES, USERS } = window.BV;
  const r = Math.random;

  const listeners = new Set();
  const userState = new Map(); // userId -> {status:'offline'|'online'|'ingame', gameId, serverId, since}
  const servers = new Map();   // gameId -> [{id, players:Set, max, ping, created}]
  const crowd = new Map();     // gameId -> synthetic headcount of anonymous players
  const feed = [];             // recent events, newest first
  let era = 2024;
  let serverSeq = 1;
  let timer = null;

  function eraGames() { return GAMES.filter(g => g.year <= era); }

  // Popularity in a given era: newer games are hottest right after launch.
  function weight(g) {
    const age = era - g.year;
    const freshness = age <= 1 ? 1.6 : age <= 4 ? 1.1 : age <= 8 ? 0.7 : 0.45;
    return g.pop * g.pop * freshness;
  }
  function eraScale() { return { 2006: 0.03, 2008: 0.1, 2010: 0.3, 2012: 0.6, 2013: 0.8, 2014: 1, 2016: 1.8, 2018: 3, 2021: 6, 2024: 9 }[era] || 1; }

  function newServer(g) {
    const s = { id: serverSeq++, players: new Set(), max: g.maxPlayers, ping: 30 + Math.floor(r() * 120), created: Date.now() };
    servers.get(g.id).push(s);
    return s;
  }

  function serverWithRoom(g) {
    const list = servers.get(g.id);
    const open = list.filter(s => s.players.size < s.max);
    if (open.length && r() < 0.85) return open[Math.floor(r() * open.length)];
    return newServer(g);
  }

  function weightedGame() {
    const list = eraGames();
    const total = list.reduce((a, g) => a + weight(g), 0);
    let x = r() * total;
    for (const g of list) { x -= weight(g); if (x <= 0) return g; }
    return list[list.length - 1];
  }

  function emit(ev) {
    ev.t = Date.now();
    feed.unshift(ev);
    if (feed.length > 80) feed.pop();
    listeners.forEach(fn => { try { fn(ev); } catch (e) { console.error(e); } });
  }

  function leaveServer(uid) {
    const st = userState.get(uid);
    if (!st || st.status !== 'ingame') return;
    const list = servers.get(st.gameId) || [];
    const s = list.find(x => x.id === st.serverId);
    if (s) {
      s.players.delete(uid);
      // Empty servers shut down after a while (keep at least one).
      if (s.players.size === 0 && list.length > 1) list.splice(list.indexOf(s), 1);
    }
  }

  function joinGame(uid, g, s, quiet) {
    leaveServer(uid);
    s = s || serverWithRoom(g);
    s.players.add(uid);
    userState.set(uid, { status: 'ingame', gameId: g.id, serverId: s.id, since: Date.now() });
    if (!quiet) emit({ type: 'join', userId: uid, gameId: g.id, serverId: s.id });
    return s;
  }

  function setOnline(uid, quiet) {
    const prev = userState.get(uid);
    leaveServer(uid);
    userState.set(uid, { status: 'online', since: Date.now() });
    if (!quiet) emit(prev && prev.status === 'ingame'
      ? { type: 'leave', userId: uid, gameId: prev.gameId, serverId: prev.serverId }
      : { type: 'online', userId: uid });
  }

  function setOffline(uid) {
    const prev = userState.get(uid);
    leaveServer(uid);
    userState.set(uid, { status: 'offline', since: Date.now() });
    if (prev && prev.status === 'ingame') emit({ type: 'leave', userId: uid, gameId: prev.gameId, serverId: prev.serverId });
    emit({ type: 'offline', userId: uid });
  }

  function reset(newEra) {
    era = newEra;
    servers.clear(); crowd.clear(); feed.length = 0; userState.clear();
    eraGames().forEach(g => {
      servers.set(g.id, []);
      crowd.set(g.id, Math.round(weight(g) * eraScale() * (60 + r() * 60)));
      newServer(g);
    });
    // Only users who had joined by this era exist.
    USERS.forEach(u => {
      if (u.joined > era) return;
      const x = r();
      if (x < 0.45) userState.set(u.id, { status: 'offline', since: Date.now() - r() * 864e5 * 5 });
      else if (x < 0.6) userState.set(u.id, { status: 'online', since: Date.now() - r() * 36e5 });
      else joinGame(u.id, weightedGame(), null, true);
    });
  }

  function tick() {
    const active = USERS.filter(u => u.joined <= era && u.id !== window.ME_ID);
    const n = 1 + Math.floor(r() * 3);
    for (let i = 0; i < n; i++) {
      const u = active[Math.floor(r() * active.length)];
      const st = userState.get(u.id) || { status: 'offline' };
      const x = r();
      if (st.status === 'offline') {
        if (x < 0.5) setOnline(u.id); else joinGame(u.id, weightedGame());
      } else if (st.status === 'online') {
        if (x < 0.65) joinGame(u.id, weightedGame()); else setOffline(u.id);
      } else {
        if (x < 0.4) setOnline(u.id);
        else if (x < 0.65) setOffline(u.id);
        else joinGame(u.id, weightedGame()); // game hop
      }
    }
    // Anonymous crowd drifts toward its target.
    eraGames().forEach(g => {
      const target = weight(g) * eraScale() * 90;
      const c = crowd.get(g.id);
      crowd.set(g.id, Math.max(0, Math.round(c + (target - c) * 0.02 + (r() - 0.5) * Math.max(3, c * 0.01))));
    });
    emit({ type: 'tick' });
  }

  const Sim = {
    start(newEra) {
      reset(newEra);
      clearInterval(timer);
      timer = setInterval(tick, 1600);
    },
    stop() { clearInterval(timer); },
    on(fn) { listeners.add(fn); return () => listeners.delete(fn); },
    eraGames,
    feed: () => feed.filter(e => e.type !== 'tick'),
    state: uid => userState.get(uid) || { status: 'offline' },
    servers: gid => (servers.get(gid) || []).slice().sort((a, b) => b.players.size - a.players.size),
    playing(gid) {
      const named = (servers.get(gid) || []).reduce((a, s) => a + s.players.size, 0);
      return named + (crowd.get(gid) || 0);
    },
    totalPlaying() { return eraGames().reduce((a, g) => a + Sim.playing(g.id), 0); },
    onlineCount() {
      let n = 0;
      userState.forEach(s => { if (s.status !== 'offline') n++; });
      return n * 37 + Sim.totalPlaying();
    },
    // The local player joins: returns the server object.
    joinAsMe(uid, gid, serverId) {
      const g = GAMES.find(x => x.id === gid);
      let s = serverId ? (servers.get(gid) || []).find(x => x.id === serverId) : null;
      if (s && s.players.size >= s.max) s = null;
      return joinGame(uid, g, s);
    },
    leaveAsMe(uid) { setOnline(uid); },
    // Used by the in-game view: is this user still in this server?
    inServer(uid, gid, sid) {
      const st = userState.get(uid);
      return st && st.status === 'ingame' && st.gameId === gid && st.serverId === sid;
    },
    serverById(gid, sid) { return (servers.get(gid) || []).find(s => s.id === sid); },
    // Pull a simulated user into a specific server (used to keep your server lively).
    pullInto(gid, sid) {
      const g = GAMES.find(x => x.id === gid);
      const s = Sim.serverById(gid, sid);
      if (!s || s.players.size >= s.max) return;
      const cands = USERS.filter(u => u.joined <= era && u.id !== window.ME_ID && Sim.state(u.id).status !== 'ingame');
      if (!cands.length) return;
      joinGame(cands[Math.floor(r() * cands.length)].id, g, s);
    },
    kickRandom(gid, sid) {
      const s = Sim.serverById(gid, sid);
      if (!s) return;
      const others = [...s.players].filter(id => id !== window.ME_ID);
      if (others.length) setOnline(others[Math.floor(r() * others.length)]);
    },
  };
  window.Sim = Sim;
})();
