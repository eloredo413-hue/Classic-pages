// Packs src/ into a place file you can open in Roblox Studio or upload with Open Cloud:
//   ClassicHub.rbxl   binary place file (what Open Cloud accepts)
//   ClassicHub.rbxlx  XML place file (same content, readable)
// Usage: node tools/build-place.js          (Classic Hub)
//        node tools/build-place.js look     (ClassicLook.rbxl: the 2013-2014 look scripts on a test map)
const fs = require('fs');
const path = require('path');

const SRC = path.join(__dirname, '../src');
const read = f => fs.readFileSync(path.join(SRC, f), 'utf8');

// ---------- the tree: { class, name, service, props: { name: [type, value] }, children } ----------
const str = v => ['string', v];
const bool = v => ['bool', v];
const node = (cls, name, props = {}, children = [], service = false) => ({ cls, name, props, children, service });
const code = (cls, name, file, children = []) => node(cls, name, { Source: ['source', read(file)] }, children);
const part = (cls, name, pos, size, rgb) => node(cls, name, {
  Anchored: bool(true), Locked: bool(true), CFrame: ['cframe', pos], size: ['vector3', size], Color3uint8: ['color3uint8', rgb],
});

const pages = fs.readdirSync(path.join(SRC, 'client/Pages')).filter(f => f.endsWith('.lua')).sort()
  .map(f => code('ModuleScript', f.replace(/\.lua$/, ''), 'client/Pages/' + f));

let tree = [
  node('Workspace', 'Workspace', {}, [
    part('Part', 'Baseplate', [0, -10, 0], [512, 20, 512], [91, 93, 105]),
    part('SpawnLocation', 'SpawnLocation', [0, 0.5, 0], [12, 1, 12], [163, 162, 165]),
  ], true),
  node('Lighting', 'Lighting', {}, [], true),
  node('ReplicatedStorage', 'ReplicatedStorage', {}, [
    node('Folder', 'ClassicShared', {}, [
      code('ModuleScript', 'Config', 'shared/Config.lua'),
      code('ModuleScript', 'Theme', 'shared/Theme.lua'),
      code('ModuleScript', 'Icons', 'shared/Icons.lua'),
      code('ModuleScript', 'IconShapes', 'shared/IconShapes.lua'),
    ]),
  ], true),
  node('ServerScriptService', 'ServerScriptService', {}, [code('Script', 'ClassicServer', 'server/Server.server.lua')], true),
  node('StarterPlayer', 'StarterPlayer', {}, [
    node('StarterPlayerScripts', 'StarterPlayerScripts', {}, [
      code('LocalScript', 'ClassicClient', 'client/init.client.lua', [
        code('ModuleScript', 'UI', 'client/UI.lua'),
        node('Folder', 'Pages', {}, pages),
      ]),
    ]),
  ], true),
  node('HttpService', 'HttpService', { HttpEnabled: bool(true) }, [], true),
];

let outName = 'ClassicHub';
if (process.argv[2] === 'look') {
  outName = 'ClassicLook';
  const brick = (name, pos, size, rgb) => part('Part', name, pos, size, rgb);
  tree = [
    node('Workspace', 'Workspace', {}, [
      brick('Baseplate', [0, -10, 0], [512, 20, 512], [75, 151, 75]),
      part('SpawnLocation', 'SpawnLocation', [0, 0.5, 0], [6, 1, 6], [163, 162, 165]),
      brick('RedBrick', [12, 2, -10], [4, 4, 4], [196, 40, 28]),
      brick('BlueBrick', [-12, 2, -10], [8, 4, 4], [13, 105, 172]),
      brick('YellowTower', [0, 8, -24], [4, 16, 4], [245, 205, 48]),
      brick('Ramp', [20, 1, 10], [10, 2, 10], [163, 162, 165]),
    ], true),
    node('Lighting', 'Lighting', {}, [], true),
    node('ServerScriptService', 'ServerScriptService', {}, [code('Script', 'ClassicLook', '../classic-look/ClassicLook.server.lua')], true),
    node('StarterPlayer', 'StarterPlayer', {}, [
      node('StarterPlayerScripts', 'StarterPlayerScripts', {}, [code('LocalScript', 'ClassicLookClient', '../classic-look/ClassicLook.client.lua')]),
    ], true),
  ];
}

// ---------- XML ----------
function xml() {
  let ref = 0;
  const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  const prop = (k, [t, v]) => {
    if (t === 'string') return `<string name="${k}">${esc(v)}</string>`;
    if (t === 'bool') return `<bool name="${k}">${v}</bool>`;
    if (t === 'source') { if (v.includes(']]>')) throw new Error('source contains ]]>'); return `<ProtectedString name="${k}"><![CDATA[${v}]]></ProtectedString>`; }
    if (t === 'vector3') return `<Vector3 name="${k}"><X>${v[0]}</X><Y>${v[1]}</Y><Z>${v[2]}</Z></Vector3>`;
    if (t === 'cframe') return `<CoordinateFrame name="${k}"><X>${v[0]}</X><Y>${v[1]}</Y><Z>${v[2]}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>`;
    if (t === 'color3uint8') return `<Color3uint8 name="${k}">${(0xff << 24 | v[0] << 16 | v[1] << 8 | v[2]) >>> 0}</Color3uint8>`;
    throw new Error(t);
  };
  const item = n => `<Item class="${n.cls}" referent="RBX${++ref}"><Properties><string name="Name">${esc(n.name)}</string>${Object.entries(n.props).map(([k, v]) => prop(k, v)).join('')}</Properties>${n.children.map(item).join('')}</Item>`;
  return `<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n${tree.map(item).join('\n')}\n</roblox>\n`;
}

// ---------- binary (.rbxl), uncompressed chunks ----------
class W {
  constructor() { this.parts = []; }
  buf(b) { this.parts.push(Buffer.from(b)); return this; }
  u8(n) { return this.buf([n & 0xff]); }
  u32(n) { const b = Buffer.alloc(4); b.writeUInt32LE(n >>> 0); return this.buf(b); }
  str(s) { const b = Buffer.from(s, 'utf8'); this.u32(b.length); return this.buf(b); }
  // big-endian byte-interleaved array of 32-bit words
  interleave(words) {
    const n = words.length, out = Buffer.alloc(n * 4);
    words.forEach((w, i) => { for (let k = 0; k < 4; k++) out[k * n + i] = (w >>> (24 - 8 * k)) & 0xff; });
    return this.buf(out);
  }
  ints(arr) { return this.interleave(arr.map(v => ((v << 1) ^ (v >> 31)) >>> 0)); }
  refs(arr) { let prev = 0; return this.ints(arr.map(v => { const d = v - prev; prev = v; return d; })); }
  floats(arr) {
    return this.interleave(arr.map(f => { const b = Buffer.alloc(4); b.writeFloatBE(f); const u = b.readUInt32BE(); return ((u << 1) | (u >>> 31)) >>> 0; }));
  }
  done() { return Buffer.concat(this.parts); }
}

function rbxl() {
  // flatten
  const all = [];
  const walk = (n, parent) => { n.ref = all.length; n.parent = parent; all.push(n); n.children.forEach(c => walk(c, n.ref)); };
  tree.forEach(n => walk(n, -1));
  const classes = [...new Set(all.map(n => n.cls))].sort();
  const chunks = [];
  const chunk = (name, data) => {
    const h = new W().buf(Buffer.from(name.padEnd(4, '\0'))).u32(0).u32(data.length).u32(0).done();
    chunks.push(h, data);
  };
  classes.forEach((cls, id) => {
    const list = all.filter(n => n.cls === cls);
    const service = list.some(n => n.service);
    const w = new W().u32(id).str(cls).u8(service ? 1 : 0).u32(list.length).refs(list.map(n => n.ref));
    if (service) list.forEach(() => w.u8(1));
    chunk('INST', w.done());
  });
  classes.forEach((cls, id) => {
    const list = all.filter(n => n.cls === cls);
    const names = ['Name', ...new Set(list.flatMap(n => Object.keys(n.props)))];
    for (const pname of names) {
      const vals = list.map(n => pname === 'Name' ? ['string', n.name] : n.props[pname]);
      const t = vals.find(Boolean)[0];
      if (vals.some(v => !v || v[0] !== t)) throw new Error(`${cls}.${pname}: every instance needs the same property`);
      const w = new W().u32(id).str(pname);
      if (t === 'string' || t === 'source') { w.u8(0x01); vals.forEach(v => w.str(v[1])); }
      else if (t === 'bool') { w.u8(0x02); vals.forEach(v => w.u8(v[1] ? 1 : 0)); }
      else if (t === 'vector3') { w.u8(0x0E); for (let k = 0; k < 3; k++) w.floats(vals.map(v => v[1][k])); }
      else if (t === 'cframe') { w.u8(0x10); vals.forEach(() => w.u8(0x02)); for (let k = 0; k < 3; k++) w.floats(vals.map(v => v[1][k])); }
      else if (t === 'color3uint8') { w.u8(0x1A); for (let k = 0; k < 3; k++) w.buf(vals.map(v => v[1][k])); }
      else throw new Error(t);
      chunk('PROP', w.done());
    }
  });
  chunk('PRNT', new W().u8(0).u32(all.length).refs(all.map(n => n.ref)).refs(all.map(n => n.parent)).done());
  chunks.push(new W().buf(Buffer.from('END\0')).u32(0).u32(9).u32(0).buf(Buffer.from('</roblox>')).done());
  const head = new W().buf(Buffer.from('<roblox!')).buf([0x89, 0xff, 0x0d, 0x0a, 0x1a, 0x0a]).buf([0, 0])
    .u32(classes.length).u32(all.length).buf(Buffer.alloc(8)).done();
  return Buffer.concat([head, ...chunks]);
}

const outX = path.join(__dirname, `../${outName}.rbxlx`);
const outB = path.join(__dirname, `../${outName}.rbxl`);
fs.writeFileSync(outX, xml());
fs.writeFileSync(outB, rbxl());
console.log('wrote', outX, 'and', outB);
