// Brickverse — static world data (all original, procedurally generated)
'use strict';

const ERAS = [2006, 2008, 2010, 2012, 2013, 2014, 2016, 2018, 2021, 2024];

// Per-era presentation config. Visual styling lives in css/eras.css.
// desktop: true  -> a fixed-width desktop website, scaled to fit the phone (pinch to zoom).
// otherwise      -> a phone app layout (app bar + drawer, or app bar + bottom tabs).
const ERA_CONFIG = {
  2006: { desktop: true, home: 'classic', currency: ['Tokens', 'Tickets'], games: 'Games', people: 'People', catalog: 'Catalog', avatar: 'Character', tagline: 'Build. Play. Share.' },
  2008: { desktop: true, home: 'classic', currency: ['Tokens', 'Tickets'], games: 'Games', people: 'People', catalog: 'Catalog', avatar: 'Character', tagline: 'The online building universe' },
  2010: { desktop: true, home: 'portal',  currency: ['Tokens', 'Tickets'], games: 'Games', people: 'People', catalog: 'Catalog', avatar: 'Character', tagline: 'Imagine it. Build it. Play it.' },
  2012: { desktop: true, home: 'portal',  currency: ['Tokens', 'Tickets'], games: 'Games', people: 'People', catalog: 'Catalog', avatar: 'Character', tagline: 'Where builders hang out' },
  2013: { nav: 'drawer', home: 'dashboard', currency: ['Tokens', 'Tickets'], games: 'Games', people: 'Friends', catalog: 'Catalog', avatar: 'Character', tagline: 'Now on your phone' },
  2014: { nav: 'drawer', home: 'dashboard', currency: ['Tokens'], games: 'Games',    people: 'Friends', catalog: 'Catalog', avatar: 'Avatar', tagline: 'Your world, your rules' },
  2016: { nav: 'drawer', home: 'dashboard', currency: ['Tokens'], games: 'Games',    people: 'Friends', catalog: 'Catalog', avatar: 'Avatar', tagline: 'Millions of worlds to explore' },
  2018: { nav: 'bottom', home: 'dashboard', currency: ['Tokens'], games: 'Games',    people: 'Friends', catalog: 'Catalog', avatar: 'Avatar', tagline: 'Millions of worlds to explore' },
  2021: { nav: 'bottom', home: 'modern',    currency: ['Tokens'], games: 'Discover', people: 'Friends', catalog: 'Avatar Shop', avatar: 'Avatar', tagline: 'Play together, anywhere' },
  2024: { nav: 'bottom', home: 'modern',    currency: ['Tokens'], games: 'Charts',   people: 'Friends', catalog: 'Marketplace', avatar: 'Avatar', tagline: 'Play together, anywhere' },
};

// Seeded PRNG so the world is the same on every device.
function mulberry32(a) {
  return function () {
    a |= 0; a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const rng = mulberry32(20061);
const pick = (arr, r = rng) => arr[Math.floor(r() * arr.length)];

const GAMES = [
  ['Maple Square Hangout', 'Hangout', 2006, 9, 'A cozy town square under maple trees. Grab a bench and chat.'],
  ['Paintball Plaza', 'Fighting', 2006, 7, 'Splat the other team with paint. The most colorful team wins.'],
  ['Volcano Island Escape', 'Survival', 2008, 10, 'The volcano is waking up. Find the boat before the lava does!'],
  ['Taco Truck Shift', 'Roleplay', 2008, 8, 'Take orders, grill tacos, serve the line. Work your way up to manager.'],
  ['Rainbow Ladder Obby', 'Obby', 2009, 8, 'Climb a rainbow tower of jumps, spinners and moving platforms.'],
  ['Pillow Fort Wars', 'Fighting', 2009, 6, 'Build a pillow fort, defend it from the other team, then charge!'],
  ['Harborview Town Life', 'Roleplay', 2010, 10, 'Get a job, buy a house, drive a car. Live your best life in Harborview.'],
  ['Shrink Ray Hide & Seek', 'Party', 2011, 9, 'Hiders get shrunk to mouse size. The seeker gets a flashlight.'],
  ['Museum Heist Night', 'Adventure', 2012, 9, 'Guards vs thieves. Grab the gem or catch the crew before dawn.'],
  ['Lighthouse Keeper', 'Simulator', 2013, 6, 'Keep the light burning, rescue boats, and upgrade your coastal tower.'],
  ['Snow Fort Survival', 'Survival', 2013, 7, 'Build igloos, keep warm, and survive the blizzard together.'],
  ['Who Ate the Cake?', 'Party', 2014, 9, 'Someone ate the birthday cake. Find the crumbs and vote out the culprit.'],
  ['Kite Racing League', 'Adventure', 2015, 7, 'Build a kite, catch the wind, race through floating rings.'],
  ['Slime Ranch Friends', 'Roleplay', 2016, 10, 'Raise bouncy slimes, mix their colors, and trade with neighbors.'],
  ['Sandcastle Siege', 'Strategy', 2017, 8, 'Build sandcastle towers and hold back the tide, wave after wave.'],
  ['Rooftop Parkour Pro', 'Simulator', 2018, 7, 'Wall-run, slide and vault across a city of rooftops.'],
  ['Lantern Woods', 'Horror', 2019, 9, 'Walk the night forest with only a lantern. Keep it lit.'],
  ['Cloud Sailors', 'Adventure', 2019, 9, 'Sail an airship between floating islands and duel sky captains.'],
  ['Bake-Off Showdown', 'Social', 2020, 8, 'Bake a cake to the theme in five minutes, then let the judges taste.'],
  ['Moon Base Builder', 'Simulator', 2021, 9, 'Mine moon rock, build domes, and grow the first lunar colony.'],
  ['Ice Cream Empire', 'Tycoon', 2021, 6, 'Scoop, freeze and franchise your way to the top of the dessert world.'],
  ['Laser Tag Duels', 'Shooter', 2023, 8, 'Neon arenas, team laser tag, quick rounds.'],
  ['The Endless Elevator', 'Horror', 2022, 9, 'Every floor is different. Some floors are not friendly.'],
  ['Sock Puppet Theater', 'Party', 2024, 10, 'Make a sock puppet, write a skit, and perform for the server.'],
].map(([name, genre, year, pop, desc], i) => {
  const r = mulberry32(i * 977 + 13);
  return {
    id: i + 1,
    name, genre, year, desc,
    pop, // 1-10 popularity weight
    maxPlayers: pick([6, 8, 10, 12, 16, 20, 24], r),
    likes: 70 + Math.floor(r() * 28),
    visits: Math.floor((pop * pop * 1e5) * (1 + r() * 4) * (2025 - year)),
    favs: Math.floor(pop * 4e4 * (1 + r() * 3)),
    creatorId: null, // filled below
    palette: [Math.floor(r() * 360), Math.floor(r() * 360)],
    seed: i * 31 + 7,
  };
});

const NAME_A = ['Brick', 'Pixel', 'Noob', 'Builder', 'Cool', 'Epic', 'Shadow', 'Turbo', 'Lava', 'Sky', 'Ninja', 'Cookie', 'Blox', 'Cyber', 'Frost', 'Star', 'Happy', 'Toast', 'Dino', 'Neon', 'Pro', 'Mega', 'Lucky', 'Sunny', 'Captain', 'Silent', 'Golden', 'Rapid', 'Tiny', 'Wild'];
const NAME_B = ['Master', 'Kid', 'Gamer', 'Wizard', 'Fox', 'Dude', 'Queen', 'King', 'Racer', 'Cat', 'Hero', 'Panda', 'Knight', 'Bot', 'Lord', 'Wolf', 'Bunny', 'Pilot', 'Chef', 'Ace', 'Builder', 'Dragon', 'Ghost', 'Star', 'Muffin'];
const STATUSES = ['building something cool', 'add me!', 'trading pets dm me', 'no friend requests pls', 'just vibing', 'best obby player', 'yay school is out', 'join my group!!', 'brb', 'learning to script'];

const USERS = [];
const usedNames = new Set();
for (let i = 0; i < 400; i++) {
  let name;
  do {
    name = pick(NAME_A) + pick(NAME_B) + (rng() < 0.6 ? Math.floor(rng() * 9999) : '');
    if (rng() < 0.15) name = name.toLowerCase();
    if (rng() < 0.1) name = 'xX' + name + 'Xx';
  } while (usedNames.has(name));
  usedNames.add(name);
  USERS.push({
    id: 1000 + i,
    name,
    joined: 2006 + Math.floor(rng() * 19),
    colors: {
      head: `hsl(${Math.floor(rng() * 60) + 25},70%,${55 + Math.floor(rng() * 25)}%)`,
      torso: `hsl(${Math.floor(rng() * 360)},65%,50%)`,
      legs: `hsl(${Math.floor(rng() * 360)},45%,35%)`,
    },
    hat: rng() < 0.45 ? Math.floor(rng() * 6) : -1,
    status: pick(STATUSES),
    premium: rng() < 0.2,
  });
}
// The starter friends list spans every era, so even 2006 has a few friends.
USERS.forEach((u, i) => { if (i % 23 === 0) u.joined = Math.min(u.joined, 2006 + (i / 23) % 8); });
GAMES.forEach((g, i) => { g.creatorId = USERS[(i * 7) % USERS.length].id; });

const CATALOG = [
  { id: 1, name: 'Classic Cap', type: 'Hat', price: 15, year: 2006, hat: 0 },
  { id: 2, name: 'Traffic Cone', type: 'Hat', price: 10, year: 2006, hat: 1 },
  { id: 3, name: 'Top Hat', type: 'Hat', price: 45, year: 2008, hat: 2 },
  { id: 4, name: 'Crown of Builders', type: 'Hat', price: 250, year: 2010, hat: 3 },
  { id: 5, name: 'Party Hat', type: 'Hat', price: 25, year: 2012, hat: 4 },
  { id: 6, name: 'Headphones', type: 'Hat', price: 80, year: 2016, hat: 5 },
  { id: 7, name: 'Red Plaid Shirt', type: 'Shirt', price: 5, year: 2006, torso: 'hsl(0,65%,45%)' },
  { id: 8, name: 'Ocean Hoodie', type: 'Shirt', price: 12, year: 2010, torso: 'hsl(200,70%,45%)' },
  { id: 9, name: 'Golden Jacket', type: 'Shirt', price: 60, year: 2014, torso: 'hsl(45,90%,50%)' },
  { id: 10, name: 'Lime Tee', type: 'Shirt', price: 5, year: 2018, torso: 'hsl(95,65%,45%)' },
  { id: 11, name: 'Black Jeans', type: 'Pants', price: 5, year: 2006, legs: 'hsl(220,15%,18%)' },
  { id: 12, name: 'Camo Pants', type: 'Pants', price: 15, year: 2012, legs: 'hsl(90,25%,30%)' },
  { id: 13, name: 'Purple Joggers', type: 'Pants', price: 10, year: 2021, legs: 'hsl(275,50%,40%)' },
  { id: 14, name: 'Sparkle Leggings', type: 'Pants', price: 40, year: 2024, legs: 'hsl(320,70%,55%)' },
];

const HAT_NAMES = ['Classic Cap', 'Traffic Cone', 'Top Hat', 'Crown', 'Party Hat', 'Headphones'];

window.BV = { ERAS, ERA_CONFIG, GAMES, USERS, CATALOG, HAT_NAMES, mulberry32 };
