// Brickverse — procedural SVG art: game thumbnails, avatars, logo.
'use strict';

(function () {
  const { mulberry32 } = window.BV;

  // Hats: drawn relative to a head whose top-center is (cx, top), width w.
  function hatSVG(hat, cx, top, w) {
    const h = w;
    switch (hat) {
      case 0: return `<path d="M${cx - w * .55} ${top + h * .12} q${w * .55} ${-h * .55} ${w * 1.1} 0z" fill="#c0392b"/><rect x="${cx - w * .1}" y="${top + h * .05}" width="${w * .85}" height="${h * .1}" rx="${h * .05}" fill="#a93226"/>`;
      case 1: return `<path d="M${cx} ${top - h * .7} L${cx + w * .35} ${top + h * .08} L${cx - w * .35} ${top + h * .08}z" fill="#f39c12"/><rect x="${cx - w * .2}" y="${top - h * .3}" width="${w * .4}" height="${h * .1}" fill="#fff"/>`;
      case 2: return `<rect x="${cx - w * .32}" y="${top - h * .55}" width="${w * .64}" height="${h * .6}" fill="#222"/><rect x="${cx - w * .55}" y="${top}" width="${w * 1.1}" height="${h * .1}" fill="#222"/><rect x="${cx - w * .32}" y="${top - h * .12}" width="${w * .64}" height="${h * .08}" fill="#8e44ad"/>`;
      case 3: return `<path d="M${cx - w * .45} ${top + h * .08} l0 ${-h * .4} l${w * .22} ${h * .2} l${w * .23} ${-h * .3} l${w * .23} ${h * .3} l${w * .22} ${-h * .2} l0 ${h * .4}z" fill="#f1c40f" stroke="#b7950b" stroke-width="1"/><circle cx="${cx}" cy="${top - h * .08}" r="${w * .06}" fill="#e74c3c"/>`;
      case 4: return `<path d="M${cx} ${top - h * .65} L${cx + w * .3} ${top + h * .05} L${cx - w * .3} ${top + h * .05}z" fill="#1abc9c"/><circle cx="${cx}" cy="${top - h * .66}" r="${w * .08}" fill="#f1c40f"/><circle cx="${cx - w * .05}" cy="${top - h * .25}" r="${w * .04}" fill="#fff"/><circle cx="${cx + w * .1}" cy="${top - h * .1}" r="${w * .04}" fill="#fff"/>`;
      case 5: return `<path d="M${cx - w * .55} ${top + h * .45} q0 ${-h * .75} ${w * .55} ${-h * .75} q${w * .55} 0 ${w * .55} ${h * .75}" fill="none" stroke="#333" stroke-width="${w * .1}"/><rect x="${cx - w * .65}" y="${top + h * .3}" width="${w * .2}" height="${h * .35}" rx="${w * .06}" fill="#e74c3c"/><rect x="${cx + w * .45}" y="${top + h * .3}" width="${w * .2}" height="${h * .35}" rx="${w * .06}" fill="#e74c3c"/>`;
      default: return '';
    }
  }

  // A friendly blocky figure. look = {colors:{head,torso,legs}, hat}
  function avatar(look, opts = {}) {
    const c = look.colors;
    const bust = opts.bust;
    const vb = bust ? '10 4 80 62' : '0 0 100 120';
    const bg = opts.bg ? `<rect x="-50" y="-50" width="200" height="220" fill="${opts.bg}"/>` : '';
    return `<svg class="av" viewBox="${vb}" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">${bg}
      <rect x="22" y="44" width="13" height="34" rx="5" fill="${c.head}"/>
      <rect x="65" y="44" width="13" height="34" rx="5" fill="${c.head}"/>
      <rect x="35" y="42" width="30" height="38" rx="4" fill="${c.torso}"/>
      <rect x="35" y="80" width="14" height="34" rx="3" fill="${c.legs}"/>
      <rect x="51" y="80" width="14" height="34" rx="3" fill="${c.legs}"/>
      <rect x="36" y="14" width="28" height="27" rx="9" fill="${c.head}"/>
      <circle cx="44" cy="25" r="2.6" fill="#222"/><circle cx="56" cy="25" r="2.6" fill="#222"/>
      <path d="M43 32 q7 6 14 0" stroke="#222" stroke-width="2" fill="none" stroke-linecap="round"/>
      ${hatSVG(look.hat, 50, 14, 28)}
    </svg>`;
  }

  // Thumbnail: a little scene built from the game's palette + seed.
  function thumb(g, opts = {}) {
    const r = mulberry32(g.seed);
    const [h1, h2] = g.palette;
    const night = ['Horror'].includes(g.genre);
    const sky = night ? `hsl(${h1},40%,14%)` : `hsl(${(h1 + 180) % 360},70%,72%)`;
    const sky2 = night ? `hsl(${h1},50%,28%)` : `hsl(${(h1 + 200) % 360},70%,86%)`;
    const ground = `hsl(${h2},45%,${night ? 22 : 45}%)`;
    let blocks = '';
    for (let i = 0; i < 9; i++) {
      const w = 10 + r() * 30, h = 10 + r() * 55, x = r() * 150, y = 78 - h;
      const hue = r() < 0.5 ? h1 : h2;
      blocks += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${w.toFixed(1)}" height="${h.toFixed(1)}" rx="2" fill="hsl(${hue},${55 + r() * 30}%,${(night ? 25 : 45) + r() * 25}%)" stroke="rgba(0,0,0,.25)" stroke-width=".6"/>`;
      if (r() < 0.5) blocks += `<rect x="${(x + w * .2).toFixed(1)}" y="${(y + h * .2).toFixed(1)}" width="${(w * .25).toFixed(1)}" height="${(w * .25).toFixed(1)}" fill="${night ? '#ffd56b' : 'rgba(255,255,255,.7)'}"/>`;
    }
    const sun = night ? `<circle cx="140" cy="16" r="8" fill="#eef"/>` : `<circle cx="${20 + r() * 120}" cy="16" r="9" fill="#ffe680"/>`;
    const clouds = night ? '' : `<ellipse cx="${30 + r() * 100}" cy="22" rx="16" ry="5" fill="#fff" opacity=".85"/>`;
    const fig = `<g transform="translate(${60 + r() * 50},48) scale(.3)">${avatar({ colors: { head: `hsl(${20 + Math.floor(r() * 25)},50%,${55 + Math.floor(r() * 25)}%)`, torso: `hsl(${h2},70%,50%)`, legs: `hsl(${h1},35%,28%)` }, hat: Math.floor(r() * 6) }).replace(/<\/?svg[^>]*>/g, '')}</g>`;
    return `<svg class="thumb" viewBox="0 0 160 90" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="${g.name}">
      <defs><linearGradient id="s${g.id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${sky}"/><stop offset="1" stop-color="${sky2}"/></linearGradient></defs>
      <rect width="160" height="90" fill="url(#s${g.id})"/>${sun}${clouds}
      <rect y="76" width="160" height="14" fill="${ground}"/>${blocks}${fig}
      ${opts.title ? `<text x="8" y="84" font-family="Arial Black,Arial" font-weight="900" font-size="11" fill="#fff" stroke="#000" stroke-width="2.5" paint-order="stroke">${g.name.toUpperCase().slice(0, 22)}</text>` : ''}
    </svg>`;
  }

  window.Art = { avatar, thumb, hatSVG };
})();
