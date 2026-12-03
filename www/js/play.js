// Brickverse — in-game client: a small top-down place synced with the live server.
'use strict';

(function () {
  const $ = (s, el = document) => el.querySelector(s);
  const W = 1400, H = 1000; // world size
  const CHAT = ['hi', 'hey!!', 'lol', 'anyone wanna team?', 'follow me', 'this game is so fun', 'brb', 'gg', 'how do u get there', 'nice hat',
    'wait for me', 'im lagging', 'who wants to be friends', 'race me!', 'over here', ':)', 'xD', 'first time playing', 'omg', 'ok'];
  const REPLIES = { hi: ['hi!', 'hello', 'heyy'], hello: ['hi!', 'hey'], hey: ['hey!', 'yo'], friend: ['sure!', 'sent u one'], race: ['ok go!', 'ur on'], gg: ['gg!', 'ggs'] };

  let st = null;
  const sprites = new Map();

  function sprite(u) {
    const key = u.id + JSON.stringify(u.colors) + u.hat;
    if (sprites.has(key)) return sprites.get(key);
    const img = new Image();
    img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(Art.avatar(u));
    sprites.set(key, img);
    return img;
  }

  function world(g) {
    const r = BV.mulberry32(g.seed * 3 + 1);
    const blocks = [];
    for (let i = 0; i < 26; i++) {
      blocks.push({ x: 60 + r() * (W - 180), y: 60 + r() * (H - 180), w: 40 + r() * 90, h: 30 + r() * 60, z: 14 + r() * 50, hue: r() < .5 ? g.palette[0] : g.palette[1] });
    }
    // keep spawn clear
    return blocks.filter(b => Math.hypot(b.x + b.w / 2 - W / 2, b.y + b.h / 2 - H / 2) > 140);
  }

  function hit(blocks, x, y) { return blocks.some(b => x > b.x - 8 && x < b.x + b.w + 8 && y > b.y - 4 && y < b.y + b.h + 6); }

  function addEnt(id, announce) {
    if (st.ents.has(id)) return;
    const u = App.user(id); if (!u) return;
    let x, y, n = 0;
    do { x = W / 2 + (Math.random() - .5) * 160; y = H / 2 + (Math.random() - .5) * 120; } while (hit(st.blocks, x, y) && n++ < 20);
    st.ents.set(id, { id, u, x, y, tx: x, ty: y, chat: '', chatT: 0, hop: 0, wait: Math.random() * 3 });
    if (announce) sys(`${u.name} joined the game.`);
  }

  function sys(text) { log(`<i>${App.esc(text)}</i>`, 'sys'); }
  function log(html, cls = '') {
    const el = $('#chatlog'); if (!el) return;
    el.insertAdjacentHTML('beforeend', `<div class="${cls}">${html}</div>`);
    while (el.children.length > 40) el.firstChild.remove();
    el.scrollTop = el.scrollHeight;
  }
  function say(ent, text) {
    ent.chat = text; ent.chatT = 5;
    log(`<b style="color:${ent.u.colors.torso}">${App.esc(ent.u.name)}:</b> ${App.esc(text)}`);
  }

  function sync() {
    const s = Sim.serverById(st.g.id, st.sid);
    if (!s) return;
    const ids = new Set(s.players);
    ids.forEach(id => addEnt(id, true));
    st.ents.forEach((e, id) => { if (!ids.has(id) && id !== ME_ID) { st.ents.delete(id); sys(`${e.u.name} left the game.`); } });
    $('#pcount').textContent = `${ids.size}/${s.max}`;
    if ($('#plist').classList.contains('open')) renderList();
  }

  function renderList() {
    const s = Sim.serverById(st.g.id, st.sid); if (!s) return;
    $('#plist').innerHTML = `<h4>Players (${s.players.size}/${s.max})</h4>` + [...s.players].map(id => {
      const u = App.user(id); if (!u) return '';
      const fr = App.me().friends.includes(id);
      return `<div class="pl-row"><span class="avatar xs">${Art.avatar(u, { bust: true })}</span><span>${App.esc(u.name)}${id === ME_ID ? ' (you)' : ''}</span>
        ${id !== ME_ID ? `<button class="btn sm" data-pfriend="${id}" ${fr ? 'disabled' : ''}>${fr ? 'Friends' : '+ Friend'}</button>` : ''}</div>`;
    }).join('');
  }

  function draw() {
    const { ctx, cv, me } = st;
    const dpr = window.devicePixelRatio || 1;
    const vw = cv.clientWidth, vh = cv.clientHeight;
    if (cv.width !== vw * dpr) { cv.width = vw * dpr; cv.height = vh * dpr; }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const cx = Math.max(0, Math.min(W - vw, me.x - vw / 2)), cy = Math.max(0, Math.min(H - vh, me.y - vh / 2));
    ctx.fillStyle = '#111'; ctx.fillRect(0, 0, vw, vh);
    ctx.save(); ctx.translate(-Math.round(cx), -Math.round(cy));
    // ground tiles
    const [h1, h2] = st.g.palette, night = st.g.genre === 'Horror';
    for (let x = 0; x < W; x += 50) for (let y = 0; y < H; y += 50) {
      ctx.fillStyle = `hsl(${h2},40%,${(night ? 18 : 48) + (((x + y) / 50) % 2 ? 3 : 0)}%)`;
      ctx.fillRect(x, y, 50, 50);
    }
    ctx.fillStyle = `hsl(${h1},30%,${night ? 30 : 70}%)`; ctx.fillRect(W / 2 - 50, H / 2 - 40, 100, 80); // spawn pad
    ctx.strokeStyle = 'rgba(255,255,255,.5)'; ctx.lineWidth = 3; ctx.strokeRect(W / 2 - 50, H / 2 - 40, 100, 80);
    // depth-sorted blocks + avatars
    const things = st.blocks.map(b => ({ y: b.y + b.h, b })).concat([...st.ents.values()].map(e => ({ y: e.y, e })));
    things.sort((a, b) => a.y - b.y);
    for (const t of things) {
      if (t.b) {
        const b = t.b;
        ctx.fillStyle = `hsl(${b.hue},50%,${night ? 22 : 38}%)`; ctx.fillRect(b.x, b.y - b.z + b.h, b.w, b.z);
        ctx.fillStyle = `hsl(${b.hue},55%,${night ? 32 : 55}%)`; ctx.fillRect(b.x, b.y - b.z, b.w, b.h);
        ctx.strokeStyle = 'rgba(0,0,0,.3)'; ctx.lineWidth = 1; ctx.strokeRect(b.x + .5, b.y - b.z + .5, b.w - 1, b.h + b.z - 1);
      } else {
        const e = t.e, hop = Math.sin(Math.min(1, e.hop) * Math.PI) * 18;
        ctx.fillStyle = 'rgba(0,0,0,.25)'; ctx.beginPath(); ctx.ellipse(e.x, e.y, 12, 5, 0, 0, 7); ctx.fill();
        const img = sprite(e.u);
        if (img.complete) ctx.drawImage(img, e.x - 20, e.y - 48 - hop, 40, 48);
        ctx.font = 'bold 11px system-ui,sans-serif'; ctx.textAlign = 'center';
        ctx.lineWidth = 3; ctx.strokeStyle = 'rgba(0,0,0,.7)'; ctx.strokeText(e.u.name, e.x, e.y - 54 - hop);
        ctx.fillStyle = e.id === ME_ID ? '#ffe066' : '#fff'; ctx.fillText(e.u.name, e.x, e.y - 54 - hop);
        if (e.chatT > 0) {
          const text = e.chat.length > 28 ? e.chat.slice(0, 27) + '…' : e.chat;
          const tw = ctx.measureText(text).width + 14;
          ctx.globalAlpha = Math.min(1, e.chatT);
          ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.roundRect(e.x - tw / 2, e.y - 86 - hop, tw, 22, 8); ctx.fill();
          ctx.fillStyle = '#222'; ctx.fillText(text, e.x, e.y - 71 - hop);
          ctx.globalAlpha = 1;
        }
      }
    }
    ctx.restore();
  }

  function step(dt) {
    const { me, keys, joy } = st;
    let dx = (keys.ArrowRight || keys.d ? 1 : 0) - (keys.ArrowLeft || keys.a ? 1 : 0) + joy.x;
    let dy = (keys.ArrowDown || keys.s ? 1 : 0) - (keys.ArrowUp || keys.w ? 1 : 0) + joy.y;
    const m = Math.hypot(dx, dy);
    if (m > 1) { dx /= m; dy /= m; }
    const sp = 170 * dt;
    const nx = Math.max(15, Math.min(W - 15, me.x + dx * sp)), ny = Math.max(50, Math.min(H - 5, me.y + dy * sp));
    if (!hit(st.blocks, nx, me.y)) me.x = nx;
    if (!hit(st.blocks, me.x, ny)) me.y = ny;
    st.ents.forEach(e => {
      if (e.hop > 0) e.hop = e.hop >= 1 ? 0 : e.hop + dt * 2.2;
      if (e.chatT > 0) e.chatT -= dt;
      if (e === me) return;
      e.wait -= dt;
      const ddx = e.tx - e.x, ddy = e.ty - e.y, d = Math.hypot(ddx, ddy);
      if (d > 3) {
        const v = 90 * dt / d, ox = e.x, oy = e.y;
        e.x += ddx * v; e.y += ddy * v;
        if (hit(st.blocks, e.x, e.y)) { e.x = ox; e.y = oy; e.tx = e.x; e.ty = e.y; }
      } else if (e.wait <= 0) {
        // wander, sometimes toward the player
        const near = Math.random() < 0.25;
        e.tx = Math.max(20, Math.min(W - 20, (near ? me.x : e.x) + (Math.random() - .5) * 300));
        e.ty = Math.max(60, Math.min(H - 10, (near ? me.y : e.y) + (Math.random() - .5) * 240));
        e.wait = 1 + Math.random() * 4;
        if (Math.random() < 0.15) e.hop = 0.01;
      }
      if (Math.random() < dt * 0.025) say(e, CHAT[Math.floor(Math.random() * CHAT.length)]);
    });
  }

  function loop(t) {
    if (!st) return;
    const dt = Math.min(0.05, (t - (st.last || t)) / 1000); st.last = t;
    step(dt); draw();
    st.raf = requestAnimationFrame(loop);
  }

  function chatSend(text) {
    text = text.trim().slice(0, 100); if (!text) return;
    say(st.me, text);
    const low = text.toLowerCase();
    const key = Object.keys(REPLIES).find(k => low.includes(k));
    const others = [...st.ents.values()].filter(e => e !== st.me);
    if (others.length && (key || Math.random() < 0.3)) {
      const e = others[Math.floor(Math.random() * others.length)];
      setTimeout(() => st && st.ents.has(e.id) && say(e, key ? REPLIES[key][Math.floor(Math.random() * REPLIES[key].length)] : CHAT[Math.floor(Math.random() * CHAT.length)]), 800 + Math.random() * 2000);
    }
  }

  function bindControls() {
    const keys = st.keys;
    st.onKey = e => {
      if (document.activeElement && document.activeElement.id === 'chatin') return;
      if (e.type === 'keydown' && e.key === ' ') st.me.hop = st.me.hop || 0.01;
      if (e.type === 'keydown' && e.key === '/') { e.preventDefault(); $('#chatin').focus(); }
      keys[e.key.length === 1 ? e.key.toLowerCase() : e.key] = e.type === 'keydown';
    };
    addEventListener('keydown', st.onKey); addEventListener('keyup', st.onKey);
    // virtual joystick
    const pad = $('#joy'), knob = $('#joy i');
    const move = e => {
      const r = pad.getBoundingClientRect(), t = e.touches ? e.touches[0] : e;
      let x = (t.clientX - r.left - r.width / 2) / (r.width / 2), y = (t.clientY - r.top - r.height / 2) / (r.height / 2);
      const m = Math.hypot(x, y); if (m > 1) { x /= m; y /= m; }
      st.joy.x = x; st.joy.y = y; knob.style.transform = `translate(${x * 30}px,${y * 30}px)`;
    };
    const end = () => { st.joy.x = st.joy.y = 0; knob.style.transform = ''; };
    pad.addEventListener('pointerdown', e => { pad.setPointerCapture(e.pointerId); move(e); });
    pad.addEventListener('pointermove', e => { if (pad.hasPointerCapture(e.pointerId)) move(e); });
    pad.addEventListener('pointerup', end); pad.addEventListener('pointercancel', end);
    $('#jump').addEventListener('pointerdown', e => { e.preventDefault(); st.me.hop = st.me.hop || 0.01; });
    $('#chatform').addEventListener('submit', e => { e.preventDefault(); chatSend($('#chatin').value); $('#chatin').value = ''; $('#chatin').blur(); });
    $('#btn-leave').addEventListener('click', () => history.length > 1 ? history.back() : App.go(`#/game/${st.g.id}`));
    $('#btn-players').addEventListener('click', () => { $('#plist').classList.toggle('open'); renderList(); });
    $('#btn-chat').addEventListener('click', () => $('.chat').classList.toggle('hidden'));
    $('#plist').addEventListener('click', e => {
      const b = e.target.closest('[data-pfriend]'); if (!b) return;
      const id = +b.dataset.pfriend;
      App.me().friends.push(id); App.save(); App.toast(`You are now friends with ${App.user(id).name}!`); renderList();
    });
  }

  const Play = {
    start(gid, sid) {
      Play.stop();
      const g = App.game(gid);
      if (!g || g.year > App.S().era) { App.go('#/games'); return; }
      const view = $('#view');
      view.innerHTML = `<div class="loading"><div class="ld-thumb">${Art.thumb(g, { title: true })}</div><h2>${App.esc(g.name)}</h2>
        <p id="ld-step">Requesting server…</p><div class="spinner"></div></div>`;
      const steps = ['Requesting server…', 'Joining server…', 'Loading place…', 'Spawning character…'];
      let i = 0;
      const ldTimer = setInterval(() => { const el = $('#ld-step'); if (el) el.textContent = steps[Math.min(++i, steps.length - 1)]; }, 450);
      const token = {};
      st = { token };
      setTimeout(() => {
        clearInterval(ldTimer);
        if (!st || st.token !== token) return;
        const server = Sim.joinAsMe(ME_ID, g.id, sid);
        if (sid && server.id !== sid) App.toast('That server filled up, so you joined another one.');
        view.innerHTML = `<div class="game-ui"><canvas id="cv"></canvas>
          <div class="gtop"><button class="gbtn" id="btn-leave">✕ Leave</button><b>${App.esc(g.name)}</b>
            <button class="gbtn" id="btn-chat">💬</button><button class="gbtn" id="btn-players">👥 <span id="pcount"></span></button></div>
          <div class="plist" id="plist"></div>
          <div class="chat"><div id="chatlog"></div><form id="chatform"><input id="chatin" placeholder="Tap here to chat (or press /)" maxlength="100" autocomplete="off"></form></div>
          <div class="joy" id="joy"><i></i></div><button class="jump" id="jump">⤒</button></div>`;
        Object.assign(st, { g, sid: server.id, ents: new Map(), blocks: world(g), keys: {}, joy: { x: 0, y: 0 }, cv: $('#cv') });
        st.ctx = st.cv.getContext('2d');
        addEnt(ME_ID, false);
        st.me = st.ents.get(ME_ID);
        server.players.forEach(id => addEnt(id, false));
        sys(`Welcome to ${g.name}! Server #${server.id}. Use the joystick to move.`);
        bindControls();
        sync();
        st.syncT = setInterval(sync, 500);
        // keep the server lively: people trickle in and out
        st.lifeT = setInterval(() => {
          const s = Sim.serverById(g.id, st.sid); if (!s) return;
          const fill = s.players.size / s.max;
          if (Math.random() < 0.6 - fill * 0.5) Sim.pullInto(g.id, st.sid);
          else if (Math.random() < fill * 0.35) Sim.kickRandom(g.id, st.sid);
        }, 4000);
        // earn currency for playing
        st.earnT = setInterval(() => { App.me().tokens += 2; App.save(); App.toast(`+2 ${App.cfg().currency[0]} for playing!`); }, 60000);
        st.raf = requestAnimationFrame(loop);
      }, 1800);
    },
    stop() {
      if (!st) return;
      cancelAnimationFrame(st.raf);
      clearInterval(st.syncT); clearInterval(st.lifeT); clearInterval(st.earnT);
      if (st.onKey) { removeEventListener('keydown', st.onKey); removeEventListener('keyup', st.onKey); }
      if (st.g) Sim.leaveAsMe(ME_ID);
      st = null;
    },
  };
  window.Play = Play;
})();
