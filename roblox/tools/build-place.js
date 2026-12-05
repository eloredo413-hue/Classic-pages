// Packs src/ into ClassicHub.rbxlx, a place file you can open in Roblox Studio.
// Usage: node tools/build-place.js
const fs = require('fs');
const path = require('path');

const SRC = path.join(__dirname, '../src');
let ref = 0;
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

function item(cls, name, props = '', children = []) {
  return `<Item class="${cls}" referent="RBX${++ref}"><Properties><string name="Name">${esc(name)}</string>${props}</Properties>${children.join('')}</Item>`;
}
function code(cls, name, file, children = []) {
  const src = fs.readFileSync(path.join(SRC, file), 'utf8');
  if (src.includes(']]>')) throw new Error(file + ' contains ]]>');
  return item(cls, name, `<ProtectedString name="Source"><![CDATA[${src}]]></ProtectedString>`, children);
}
const v3 = (n, x, y, z) => `<Vector3 name="${n}"><X>${x}</X><Y>${y}</Y><Z>${z}</Z></Vector3>`;
const cf = (x, y, z) => `<CoordinateFrame name="CFrame"><X>${x}</X><Y>${y}</Y><Z>${z}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>`;
const color = (r, g, b) => `<Color3uint8 name="Color3uint8">${(0xff << 24 | r << 16 | g << 8 | b) >>> 0}</Color3uint8>`;

const pages = fs.readdirSync(path.join(SRC, 'client/Pages')).filter(f => f.endsWith('.lua')).sort()
  .map(f => code('ModuleScript', f.replace(/\.lua$/, ''), 'client/Pages/' + f));

const xml = `<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
${item('Workspace', 'Workspace', '', [
  item('Part', 'Baseplate', `<bool name="Anchored">true</bool><bool name="Locked">true</bool>${cf(0, -10, 0)}${v3('size', 512, 20, 512)}${color(91, 93, 105)}`),
  item('SpawnLocation', 'SpawnLocation', `<bool name="Anchored">true</bool>${cf(0, 0.5, 0)}${v3('size', 12, 1, 12)}${color(163, 162, 165)}`),
])}
${item('Lighting', 'Lighting')}
${item('ReplicatedStorage', 'ReplicatedStorage', '', [
  item('Folder', 'ClassicShared', '', [
    code('ModuleScript', 'Config', 'shared/Config.lua'),
    code('ModuleScript', 'Theme', 'shared/Theme.lua'),
    code('ModuleScript', 'Icons', 'shared/Icons.lua'),
  ]),
])}
${item('ServerScriptService', 'ServerScriptService', '', [code('Script', 'ClassicServer', 'server/Server.server.lua')])}
${item('StarterPlayer', 'StarterPlayer', '', [
  item('StarterPlayerScripts', 'StarterPlayerScripts', '', [
    code('LocalScript', 'ClassicClient', 'client/init.client.lua', [
      code('ModuleScript', 'UI', 'client/UI.lua'),
      item('Folder', 'Pages', '', pages),
    ]),
  ]),
])}
${item('HttpService', 'HttpService', '<bool name="HttpEnabled">true</bool>')}
</roblox>
`;
const out = path.join(__dirname, '../ClassicHub.rbxlx');
fs.writeFileSync(out, xml);
console.log('wrote', out, (xml.length / 1024).toFixed(0) + ' KB');
