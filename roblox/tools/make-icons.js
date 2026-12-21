// Builds assets/icons-sheet.png: one white 960x960 image of Material Design icons
// (Apache License 2.0, https://github.com/google/material-design-icons), 10 x 10 cells of 96 px.
// The order must match LIST in src/shared/Icons.lua.
//
// Usage: npm pack @material-design-icons/svg && tar xzf material-design-icons-svg-*.tgz
//        node tools/make-icons.js <path to extracted package/filled>
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const MAP = [
  ['home', 'home'], ['games', 'sports_esports'], ['avatar', 'accessibility_new'], ['friends', 'people'], ['more', 'more_horiz'],
  ['search', 'search'], ['refresh', 'refresh'], ['back', 'arrow_back_ios_new'], ['menu', 'menu'], ['settings', 'settings'],
  ['catalog', 'shopping_cart'], ['inventory', 'inventory_2'], ['groups', 'groups'], ['rules', 'gavel'], ['promo', 'campaign'],
  ['club', 'construction'], ['star', 'star'], ['star_outline', 'star_outline'], ['thumb_up', 'thumb_up'], ['thumb_down', 'thumb_down'],
  ['play', 'play_arrow'], ['left', 'chevron_left'], ['right', 'chevron_right'], ['expand', 'expand_more'], ['coin', 'monetization_on'],
  ['history', 'history'], ['clothing', 'checkroom'], ['body', 'accessibility'], ['face', 'face'], ['hat', 'school'],
  ['fullscreen', 'fullscreen'], ['bell', 'notifications'], ['chat', 'chat'], ['logout', 'logout'], ['leaderboard', 'leaderboard'],
  ['mail', 'mail'], ['palette', 'palette'], ['close', 'close'], ['check', 'check'], ['profile', 'person'],
  ['gamepad', 'videogame_asset'], ['brush', 'brush'], ['people_add', 'person_add'], ['badge', 'military_tech'], ['music', 'music_note'],
  ['lock', 'lock'], ['info', 'info'], ['shirt', 'checkroom'], ['pants', 'dry_cleaning'], ['hair', 'face_3'],
];
const CELL = 96, COLS = 10;

(async () => {
  const dir = process.argv[2];
  if (!dir) throw new Error('Give the path to the Material icons "filled" folder.');
  // Check the Lua list has the same order.
  const lua = fs.readFileSync(path.join(__dirname, '../src/shared/Icons.lua'), 'utf8');
  const luaNames = [...lua.matchAll(/\{ "([a-z_]+)", "/g)].map(m => m[1]);
  const names = MAP.map(m => m[0]);
  if (luaNames.join() !== names.join()) throw new Error('Icons.lua LIST order differs from MAP');

  const cells = MAP.map(([, file], i) => {
    const svg = fs.readFileSync(path.join(dir, file + '.svg'), 'utf8').replace('<svg', '<svg fill="#ffffff" width="80" height="80"');
    const x = (i % COLS) * CELL, y = Math.floor(i / COLS) * CELL;
    return `<div style="position:absolute;left:${x + 8}px;top:${y + 8}px;width:80px;height:80px">${svg}</div>`;
  }).join('');
  const html = `<html><body style="margin:0;background:transparent"><div style="position:relative;width:${CELL * COLS}px;height:${CELL * COLS}px">${cells}</div></body></html>`;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: CELL * COLS, height: CELL * COLS }, deviceScaleFactor: 1 });
  await page.setContent(html);
  const out = path.join(__dirname, '../assets/icons-sheet.png');
  await page.screenshot({ path: out, omitBackground: true });
  await browser.close();
  console.log('wrote', out);
})().catch(e => { console.error(e); process.exit(1); });
