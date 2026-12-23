// Translate the Stitch CSS surface colors to scalable Godot textures.
// Layout, text, input and clipping remain native Godot controls.
const fs = require('fs');
const path = require('path');
const directory = path.resolve('ui/adventure/native');
fs.mkdirSync(directory, {recursive: true});
const surfaces = {
  panel: [1000, 245, 54, 'panel'],
  card: [490, 162, 38, 'panel'],
  pill: [290, 64, 32, 'pill'],
  pill_active: [290, 64, 32, 'coral'],
  skill: [212, 124, 30, 'skill'],
  skill_active: [212, 124, 30, 'coral'],
  skill_disabled: [212, 124, 30, 'disabled'],
  nav: [1000, 147, 54, 'panel'],
  tab: [182, 115, 30, 'coral'],
};
const colors = {
  panel: ['#103240', '#0C2632', '#5AB5AE', '.22'],
  pill: ['#174454', '#103240', '#5AB5AE', '.30'],
  skill: ['#123644', '#0D2935', '#5AB5AE', '.28'],
  coral: ['#D54430', '#BE3220', '#FFA890', '.48'],
  disabled: ['#0B232D', '#0B232D', '#1E3843', '1'],
};
const pad = 24;
for (const [name, [w, h, radius, kind]] of Object.entries(surfaces)) {
  const [top, bottom, edge, opacity] = colors[kind];
  const shadow = kind === 'coral' ? '#821E12' : '#061820';
  const line = kind === 'coral' ? '#FFE0CC' : '#B6F2EB';
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w+2*pad}" height="${h+2*pad}" viewBox="0 0 ${w+2*pad} ${h+2*pad}">
  <defs><linearGradient id="fill" x1="0%" y1="0%" x2="0%" y2="100%">
    <stop offset="0%" stop-color="${top}"/><stop offset="100%" stop-color="${bottom}"/>
  </linearGradient></defs>
  <rect x="${pad}" y="${pad+3}" width="${w}" height="${h}" rx="${radius}" fill="${shadow}" opacity=".38"/>
  <rect x="${pad+1.5}" y="${pad+1.5}" width="${w-3}" height="${h-3}" rx="${radius-1.5}" fill="url(#fill)" stroke="${edge}" stroke-opacity="${opacity}" stroke-width="3"/>
  ${kind === 'coral' || kind === 'pill' ? `<path d="M ${pad+radius} ${pad+3} H ${pad+w-radius}" fill="none" stroke="${line}" stroke-opacity=".12" stroke-width="1.5" stroke-linecap="round"/>` : ''}
</svg>`;
  fs.writeFileSync(path.join(directory, name + '.svg'), svg);
}
