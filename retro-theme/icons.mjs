// Original artwork for the "Brasswork" theme: everyday objects from the era of
// tactile, glossy interfaces. Every icon is drawn on a 120 x 120 canvas.

import { more } from './icons-more.mjs';

const PALETTE = {
  gold: ['#ffeeb5', '#dba948', '#8d5d16'],
  steel: ['#ffffff', '#c4cad1', '#7b858f'],
  cream: ['#fffbf2', '#f1e5cb', '#d8c39d'],
  kraft: ['#efcf9f', '#d9ad72', '#b98445'],
  wood: ['#c98a4b', '#96592a', '#5f3415'],
  leather: ['#a4603a', '#77401f', '#4b2410'],
  red: ['#f4705c', '#cc3527', '#861a12'],
  orange: ['#ffbd6b', '#f08a24', '#b6560b'],
  mustard: ['#f7d774', '#dcaa2c', '#a1740f'],
  moss: ['#9dbb6a', '#62873a', '#37541c'],
  mint: ['#c5eee0', '#79c9b2', '#3f8d79'],
  teal: ['#4fb3b0', '#1d7a7c', '#0b4348'],
  sky: ['#c9ecff', '#7cc0e6', '#3c83b3'],
  storm: ['#8ea4bb', '#566d87', '#2c3d52'],
  navy: ['#4d6d9e', '#263f6d', '#111f3e'],
  plum: ['#a778b5', '#6c3f7d', '#3a1c48'],
  rose: ['#f9c0c4', '#e07f8c', '#a5475a'],
  slate: ['#7d8c98', '#4b5964', '#272f37'],
  black: ['#5a5e63', '#26282b', '#0c0d0e'],
  dusk: ['#3b3a6e', '#b3577a', '#f7b267'],
};

const paint = (f) => (PALETTE[f] ? `url(#${f})` : f);
const c = (x, y, r, f, a = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${paint(f)}" ${a}/>`;
const e = (x, y, rx, ry, f, a = '') => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${paint(f)}" ${a}/>`;
const r = (x, y, w, h, q, f, a = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${q}" fill="${paint(f)}" ${a}/>`;
const p = (d, f, a = '') => `<path d="${d}" fill="${paint(f)}" ${a}/>`;
// A perfectly straight line has no area to spread a gradient over and would not be drawn, so it gets the middle colour.
const straight = (d) => /^M[-\d.]+ [-\d.]+ ?[HVhv] ?[-\d.]+$/.test(d.trim());
const l = (d, s, w, a = '') => `<path d="${d}" fill="none" stroke="${PALETTE[s] && straight(d) ? PALETTE[s][1] : paint(s)}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${a}/>`;
const t = (x, y, size, f, s, a = '') => `<text x="${x}" y="${y}" font-family="Liberation Sans" font-weight="700" font-size="${size}" text-anchor="middle" fill="${paint(f)}" ${a}>${s}</text>`;
const g = (body, a = '') => `<g ${a}>${body}</g>`;
const up = (body, a = '') => `<g filter="url(#lift)" ${a}>${body}</g>`;
const spin = (n, fn) => Array.from({ length: n }, (_, i) => fn(i)).join('');
const polar = (x, y, rad, deg) => [x + rad * Math.cos((deg * Math.PI) / 180), y + rad * Math.sin((deg * Math.PI) / 180)].map((v) => +v.toFixed(2));
const edge = 'stroke="#000" stroke-opacity=".35" stroke-width="1"';
const shine = (x, y, w, h, q) => r(x, y, w, h, q, '#fff', 'opacity=".28"');

const DEFS = `<defs>${Object.entries(PALETTE)
  .map(([k, [a, b, d]]) => `<linearGradient id="${k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".5" stop-color="${b}"/><stop offset="1" stop-color="${d}"/></linearGradient>`)
  .join('')}
<radialGradient id="lamp" cx=".3" cy="0" r=".95"><stop offset="0" stop-color="#fff" stop-opacity=".5"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<radialGradient id="corner" cx=".5" cy=".45" r=".78"><stop offset=".6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".38"/></radialGradient>
<filter id="lift" x="-20%" y="-20%" width="140%" height="150%"><feDropShadow dx="0" dy="2.2" stdDeviation="1.8" flood-color="#000" flood-opacity=".5"/></filter></defs>`;

const tile = (bg, body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">${DEFS}
${r(0, 0, 120, 120, 0, bg)}${r(0, 0, 120, 120, 0, 'url(#lamp)')}${r(0, 0, 120, 120, 0, 'url(#corner)')}
${body}
${r(0, 0, 120, 1.4, 0, '#fff', 'opacity=".55"')}${r(0, 118.4, 120, 1.6, 0, '#000', 'opacity=".4"')}</svg>`;

const ART = {
  phone: () => tile('slate', up(c(60, 60, 45, 'cream', edge)) + spin(10, (i) => {
    const [x, y] = polar(60, 60, 32, -75 - i * 30);
    return c(x, y, 6.8, 'black', 'stroke="#fff" stroke-opacity=".7" stroke-width="1"');
  }) + up(l('M102 82 L86 72', 'steel', 5)) + c(60, 60, 17, 'red', edge) + c(60, 60, 11, 'cream') + l('M54 58 H66 M54 62.5 H63', '#8d5d16', 1.6)),

  mail: () => tile('teal', up(r(15, 31, 90, 60, 4, 'kraft', edge)) + l('M17 89 L50 60 M103 89 L70 60', '#7d5523', 1.4, 'opacity=".6"')
    + up(p('M15 35 Q15 31 19 31 H101 Q105 31 105 35 L64 69 Q60 72 56 69Z', 'kraft', edge)) + up(c(60, 68, 13, 'red', edge)) + c(60, 68, 9, 'none', 'stroke="#861a12" stroke-width="1.5"')
    + p('M60 61 L62 66 L67 66.3 L63 69.5 L64.5 74.5 L60 71.7 L55.5 74.5 L57 69.5 L53 66.3 L58 66Z', '#861a12')),

  safari: () => tile('teal', up(spin(8, (i) => g(r(57, 11, 6, 40, 3, 'wood') + r(55.5, 9, 9, 15, 4.5, 'gold'), `transform="rotate(${i * 45} 60 60)"`))
    + c(60, 60, 30, 'none', 'stroke="#5f3415" stroke-width="12"') + c(60, 60, 30, 'none', 'stroke="#b87539" stroke-width="8"') + c(60, 60, 30, 'none', 'stroke="#ffeeb5" stroke-width="1.4"'))
    + up(c(60, 60, 12, 'gold', edge)) + c(60, 60, 5, 'wood')),

  music: () => tile('wood', up(c(54, 63, 42, 'black')) + [37, 32, 27, 22].map((q) => c(54, 63, q, 'none', 'stroke="#fff" stroke-opacity=".16" stroke-width="1"')).join('')
    + p('M54 63 L30 30 A41 41 0 0 1 48 22.5Z', '#fff', 'opacity=".16"') + p('M54 63 L78 96 A41 41 0 0 1 60 103.5Z', '#fff', 'opacity=".12"') + c(54, 63, 15, 'orange') + c(54, 63, 2.6, '#fff')
    + up(c(101, 20, 9, 'steel', edge) + l('M101 20 L100 62 L80 82', 'steel', 4.5) + r(72, 78, 13, 9, 2, 'red', 'transform="rotate(-45 78 82)"'))),

  messages: () => tile('plum', up(p('M22 18 H76 Q84 18 84 26 V50 Q84 58 76 58 H40 L24 70 L27 58 H22 Q14 58 14 50 V26 Q14 18 22 18Z', 'cream', edge)) + l('M25 31 H71 M25 40 H62', '#a98d5c', 3)
    + up(p('M46 52 H98 Q106 52 106 60 V82 Q106 90 98 90 H94 L98 103 L80 90 H46 Q38 90 38 82 V60 Q38 52 46 52Z', 'orange', edge)) + l('M50 65 H94 M50 75 H82', '#fff3dd', 3)),

  calendar: () => tile('moss', up(r(12, 84, 96, 14, 4, 'wood', edge)) + up(r(18, 37, 40, 47, 5, 'cream', edge) + r(62, 37, 40, 47, 5, 'cream', edge)) + t(38, 74, 38, '#3b2a1a', '1') + t(82, 74, 38, '#cc3527', '2')
    + up(r(18, 18, 84, 16, 4, 'red', edge)) + l('M30 26 H56 M63 26 H90', '#ffe3dc', 3)),

  photos: () => tile('mustard', spin(8, (i) => r(i * 16, 0, 7, 120, 0, '#fff', 'opacity=".13"')) + l('M36 30 L60 11 L84 30', '#5b4210', 1.8) + c(60, 11, 3, 'steel')
    + up(r(14, 28, 92, 74, 3, 'wood', edge)) + r(23, 37, 74, 56, 1, 'sky', 'stroke="#3a1d08" stroke-width="1.5"') + c(79, 51, 7, '#fff2b8')
    + p('M23 78 L44 54 L62 74 L74 62 L97 84 V93 H23Z', 'storm') + p('M23 86 Q46 72 66 84 T97 82 V93 H23Z', 'moss') + p('M23 37 H62 L36 93 H23Z', '#fff', 'opacity=".14"')),

  camera: () => tile('mint', up(r(22, 28, 17, 11, 3, 'steel', edge) + p('M42 38 L48 24 H74 L80 38Z', 'cream', edge) + r(12, 36, 96, 60, 10, 'cream', edge)) + r(12, 52, 96, 28, 0, 'red')
    + r(52, 27, 18, 8, 2, 'black') + r(88, 41, 13, 8, 2, 'sky', edge) + up(c(60, 66, 25, 'steel', edge)) + c(60, 66, 20, 'black') + c(60, 66, 13, 'navy') + c(60, 66, 6, 'black') + e(53, 57, 6, 4, '#fff', 'opacity=".6" transform="rotate(-35 53 57)"')),

  videos: () => {
    const bars = (y) => spin(6, (i) => p(`M${20 + i * 15} ${y} h8 l-7 14 h-8Z`, '#fff8e7'));
    return tile('navy', up(r(16, 48, 88, 54, 4, 'black', edge)) + `<clipPath id="k1"><rect x="16" y="48" width="88" height="14"/></clipPath>${g(bars(48), 'clip-path="url(#k1)"')}`
      + g(up(r(16, 32, 88, 14, 2, 'black', edge)) + `<clipPath id="k2"><rect x="16" y="32" width="88" height="14"/></clipPath>${g(bars(32), 'clip-path="url(#k2)"')}`, 'transform="rotate(-13 18 47)"')
      + c(22, 47, 4, 'gold', edge) + l('M26 74 H62 M26 84 H52 M26 93 H58', '#c9ced4', 2.4, 'opacity=".8"') + p('M76 74 L94 84 L76 94Z', 'orange'));
  },

  maps: () => tile('sky', up(p('M12 34 L44 22 V90 L12 102Z', 'cream') + p('M44 22 L76 34 V102 L44 90Z', 'kraft') + p('M76 34 L108 22 V90 L76 102Z', 'cream')) + p('M12 62 L44 50 V72 L12 84Z', 'moss', 'opacity=".55"') + p('M76 68 L108 46 V74 L76 90Z', 'sky')
    + l('M14 50 L44 40 L76 76 L106 60', '#cc3527', 3, 'stroke-dasharray="1 6.5"') + up(p('M76 72 C60 52 60 46 60 41 A16 16 0 0 1 92 41 C92 46 92 52 76 72Z', 'orange', edge)) + c(76, 41, 6.5, '#fff8e7')),

  weather: () => tile('storm', up(c(40, 32, 14, 'steel') + c(60, 26, 18, 'steel') + c(80, 33, 13, 'steel') + r(28, 32, 65, 14, 7, 'steel')) + [[20, 54], [101, 56], [14, 76], [107, 80], [22, 96], [99, 100]].map(([x, y]) => p(`M${x} ${y} q-4 7 0 9 q4 -2 0 -9Z`, 'sky')).join('')
    + up(l('M60 58 V98 Q60 106 68 106 Q75 106 75 99', 'wood', 4.5) + p('M20 82 A40 36 0 0 1 100 82 Q93 74 86.6 82 Q80 74 73.3 82 Q66.6 74 60 82 Q53.3 74 46.6 82 Q40 74 33.3 82 Q27 74 20 82Z', 'orange', edge))
    + l('M60 46 Q44 58 46.6 80 M60 46 Q76 58 73.3 80', '#8f4207', 1.2, 'opacity=".7"') + l('M60 46 V41', 'steel', 3)),

  notes: () => tile('orange', g(up(r(26, 16, 66, 90, 4, 'cream', edge) + r(22, 14, 66, 90, 4, 'moss', edge)) + r(34, 30, 42, 24, 2, 'cream') + l('M40 39 H70 M40 46 H62', '#8b7a55', 2)
    + spin(9, (i) => l(`M18 ${21 + i * 9.5} h10`, 'steel', 3)), 'transform="rotate(-5 60 60)"') + up(g(r(54, 74, 52, 10, 1, 'mustard') + r(98, 74, 10, 10, 3, 'rose') + r(94, 74, 5, 10, 0, 'steel') + p('M54 74 L41 79 L54 84Z', 'cream') + p('M45 77.4 L41 79 L45 80.6Z', '#222'), 'transform="rotate(-38 76 80)"'))),

  reminders: () => tile('rose', up(r(20, 18, 80, 90, 5, 'wood', edge)) + up(r(27, 27, 66, 75, 2, 'cream')) + up(r(42, 12, 36, 14, 4, 'steel', edge)) + c(60, 17, 3, 'slate')
    + [42, 61, 80].map((y, i) => r(33, y - 6, 12, 12, 2, '#fff', 'stroke="#8b7a55" stroke-width="1.5"') + l(`M52 ${y} H${[86, 80, 84][i]}`, '#a98d5c', 3) + (i < 2 ? l(`M35.5 ${y - 1} l4 5 l8 -11`, '#37803a', 3) : '')).join('')),

  clock: () => tile('sky', up(l('M36 92 L28 105 M84 92 L92 105', 'slate', 6) + e(34, 25, 15, 11, 'gold', `${edge} transform="rotate(-35 34 25)"`) + e(86, 25, 15, 11, 'gold', `${edge} transform="rotate(35 86 25)"`) + r(56, 12, 8, 14, 3, 'steel', edge) + c(60, 62, 41, 'red', edge)) + c(60, 62, 33, 'cream')
    + spin(12, (i) => { const [x, y] = polar(60, 62, 28, i * 30); return c(x, y, i % 3 ? 1.4 : 2.6, '#3b2a1a'); }) + l('M60 62 L60 41', '#26282b', 4) + l('M60 62 L76 70', '#26282b', 4) + l('M60 62 L46 76', '#cc3527', 1.8) + c(60, 62, 4, 'gold')),

  stocks: () => tile('wood', up(r(10, 16, 100, 84, 3, 'kraft', edge)) + r(17, 23, 86, 70, 1, '#23493b') + [38, 53, 68, 83].map((y) => l(`M22 ${y} H98`, '#fff', 0.7, 'opacity=".22"')).join('')
    + l('M24 80 L38 66 L50 72 L64 48 L76 56 L94 32', '#fff6d8', 3.4) + l('M84 32 H94 V42', '#fff6d8', 3.4) + up(r(30, 95, 20, 6, 1.5, '#fffdf5') + r(56, 95, 13, 6, 1.5, 'orange'))),

  calculator: () => tile('mint', up(r(24, 12, 72, 97, 8, 'leather', edge)) + r(31, 19, 58, 22, 3, '#b9c9a2', 'stroke="#2b160a" stroke-width="1.5"') + t(78, 37, 17, '#26301c', '42', '')
    + spin(16, (i) => up(r(31 + (i % 4) * 15, 47 + Math.floor(i / 4) * 14.5, 12.5, 11, 3, i === 15 ? 'red' : i % 4 === 3 ? 'orange' : 'cream')))),

  settings: () => tile('steel', up(r(13, 13, 94, 94, 7, 'slate', edge)) + [[19, 19], [101, 19], [19, 101], [101, 101]].map(([x, y]) => c(x, y, 3, 'steel') + l(`M${x - 1.6} ${y - 1.6} l3.2 3.2`, '#333', 1)).join('')
    + [[36, 42], [60, 70], [84, 52]].map(([x, y], i) => r(x - 3, 26, 6, 68, 3, '#14181c') + spin(6, (k) => l(`M${x + 8} ${32 + k * 11} h4`, '#dfe5ea', 1.2, 'opacity=".7"')) + up(r(x - 10, y, 20, 13, 3, ['red', 'mustard', 'teal'][i], edge)) + l(`M${x - 7} ${y + 6.5} h14`, '#fff', 1.6, 'opacity=".85"')).join('')),

  appstore: () => tile('navy', up(r(20, 44, 80, 58, 2, 'cream', edge)) + r(28, 62, 34, 28, 2, 'sky', 'stroke="#5f3415" stroke-width="2.5"') + r(70, 62, 22, 40, 2, 'teal', 'stroke="#5f3415" stroke-width="2.5"') + c(87, 83, 2, 'gold') + p('M30 64 H46 L36 88 H30Z', '#fff', 'opacity=".35"')
    + up(spin(6, (i) => p(`M${18 + i * 14} 22 h14 l${(i - 2) * 1.6} 28 a7.8 7.8 0 0 1 -17.2 0Z`, i % 2 ? 'cream' : 'red'))) + r(14, 17, 92, 7, 2, 'wood', edge)),

  itunes: () => tile('rose', up(r(11, 28, 98, 66, 6, 'cream', edge)) + r(18, 35, 84, 38, 3, 'teal') + r(18, 41, 84, 5, 0, 'orange') + r(33, 48, 54, 20, 10, 'black') + [45, 75].map((x) => c(x, 58, 8, 'steel') + spin(6, (i) => { const [a, b] = polar(x, 58, 5, i * 60); return c(a, b, 1.4, '#26282b'); }) + c(x, 58, 3, '#26282b')).join('')
    + r(54, 53, 12, 10, 1, 'leather') + p('M32 94 L37 79 H83 L88 94Z', 'kraft', edge) + [44, 60, 76].map((x) => c(x, 87, 2.4, '#4b2410')).join('') + [16, 104].map((x) => c(x, 89, 2, 'steel')).join('')),

  gamecenter: () => tile('plum', up(p('M14 78 L24 64 H96 L106 78 V102 Q106 106 102 106 H18 Q14 106 14 102Z', 'black', edge)) + p('M14 78 L24 64 H96 L106 78Z', 'slate') + e(46, 72, 13, 4, '#0c0d0e') + up(l('M46 72 L40 36', 'steel', 6) + c(39, 28, 15, 'red', edge)) + e(34, 22, 5, 3.5, '#fff', 'opacity=".65" transform="rotate(-30 34 22)"')
    + [[72, 73, 'mustard'], [88, 73, 'mint']].map(([x, y, f]) => e(x, y, 7, 3.6, f, edge)).join('') + l('M26 92 H94', 'orange', 4)),

  passbook: () => tile('moss', up(r(26, 18, 62, 50, 3, 'orange', edge)) + l('M72 20 V66', '#fff', 1.6, 'stroke-dasharray="2 4"') + l('M34 27 H64', '#fff3dd', 3) + up(r(20, 30, 74, 44, 3, 'sky', edge)) + l('M28 39 H62', '#fff', 3) + up(r(12, 46, 96, 58, 9, 'leather', edge)) + r(17, 51, 86, 48, 6, 'none', 'stroke="#f0c48e" stroke-width="1.4" stroke-dasharray="4 3"')
    + up(p('M108 64 H86 Q76 64 76 74.5 Q76 85 86 85 H108Z', 'leather', edge)) + c(87, 74.5, 4.5, 'gold', edge)),

  contacts: () => tile('kraft', up(['red', 'mustard', 'mint', 'sky'].map((f, i) => r(88, 24 + i * 19, 20, 15, 3, f, edge)).join('') + r(22, 13, 74, 95, 5, 'navy', edge)) + r(22, 13, 11, 95, 4, '#0b1630', 'opacity=".6"') + up(r(41, 30, 46, 52, 3, 'cream'))
    + c(64, 48, 9, 'storm') + p('M47 75 Q48 59 64 59 Q80 59 81 75Z', 'storm') + l('M45 92 H83', 'gold', 3)),

  compass: () => tile('leather', up(c(60, 14, 8, 'none', 'stroke="#dba948" stroke-width="4"') + c(60, 64, 44, 'gold', edge)) + c(60, 64, 36, 'moss') + spin(16, (i) => { const [a, b] = polar(60, 64, 33, i * 22.5), [d, f] = polar(60, 64, i % 4 ? 30 : 26, i * 22.5); return l(`M${a} ${b} L${d} ${f}`, '#fff8e7', i % 4 ? 1 : 2.4); })
    + spin(4, (i) => p('M60 64 L54 58 L60 42 L66 58Z', '#fff8e7', `opacity=".35" transform="rotate(${i * 90 + 45} 60 64)"`)) + up(g(p('M60 36 L67 64 H53Z', 'orange') + p('M60 92 L67 64 H53Z', 'steel'), 'transform="rotate(32 60 64)"')) + c(60, 64, 4, 'gold', edge) + p('M28 50 A36 36 0 0 1 74 31 Q46 40 28 50Z', '#fff', 'opacity=".35"')),

  voicememos: () => tile('teal', up(r(11, 20, 98, 82, 7, 'cream', edge)) + r(16, 72, 88, 25, 3, 'slate') + [36, 84].map((x) => up(c(x, 46, 20, 'black')) + c(x, 46, 15, 'leather') + spin(3, (i) => { const [a, b] = polar(x, 46, 10, i * 120 - 90); return c(a, b, 4.6, 'cream'); }) + c(x, 46, 4, 'steel')).join('')
    + l('M22 61 L50 74 H70 L98 61', '#4b2410', 1.8) + r(50, 69, 20, 9, 2, 'steel', edge) + c(30, 86, 5.5, 'red', edge) + [50, 62, 74].map((x) => r(x - 4, 82, 9, 8, 2, 'cream', edge)).join('') + p('M86 91 A8 8 0 0 1 102 91Z', 'mustard') + l('M94 90 L98 84', '#222', 1.4)),

  podcasts: () => tile('storm', up(l('M84 36 L100 10', 'steel', 3) + r(12, 34, 96, 64, 15, 'wood', edge)) + r(18, 40, 84, 52, 10, 'cream') + up(c(44, 66, 21, 'kraft', edge)) + `<clipPath id="sp"><circle cx="44" cy="66" r="19"/></clipPath>${g(spin(9, (i) => l(`M${26 + i * 4.5} 45 V87`, '#7d5523', 1.6)), 'clip-path="url(#sp)"')}`
    + r(71, 47, 25, 16, 2, '#fff3c4', edge) + l('M75 58 V53 M80 58 V55 M85 58 V53 M90 58 V55', '#5f3415', 1.2) + l('M83 49 V61', '#cc3527', 1.6) + up(c(77, 77, 7, 'gold', edge) + c(93, 77, 5, 'gold', edge)) + r(26, 97, 12, 5, 2, 'black') + r(82, 97, 12, 5, 2, 'black')),

  ibooks: () => tile('navy', up(r(8, 96, 104, 9, 2, 'wood', edge)) + up(r(18, 26, 19, 70, 2, 'red', edge) + r(38, 36, 15, 60, 2, 'mustard', edge) + r(54, 20, 21, 76, 2, 'moss', edge) + g(r(77, 30, 17, 67, 2, 'plum', edge) + l('M79 42 H92 M79 84 H92', 'gold', 2), 'transform="rotate(-11 86 96)"'))
    + l('M21 36 H34 M21 40 H34 M21 84 H34', 'gold', 1.8) + l('M41 48 H50 M41 82 H50', '#5f3415', 2) + r(58, 34, 13, 22, 1.5, 'cream') + l('M57 84 H72', 'gold', 2)),

  health: () => tile('sky', up(l('M44 36 V24 Q44 19 49 19 H71 Q76 19 76 24 V36', 'slate', 6) + r(13, 34, 94, 66, 9, 'cream', edge)) + r(13, 55, 94, 2, 0, '#8b7a55', 'opacity=".55"') + r(28, 50, 12, 11, 2, 'steel', edge) + r(80, 50, 12, 11, 2, 'steel', edge) + up(c(60, 69, 20, 'moss', edge)) + p('M56 57 h8 v8 h8 v8 h-8 v8 h-8 v-8 h-8 v-8 h8Z', '#fff')),

  files: () => tile('mustard', up(r(24, 10, 72, 99, 4, 'storm', edge)) + [15, 46, 77].map((y, i) => r(29, y, 62, 28, 2, 'steel', edge) + r(48, y + 5, 24, 8, 1, 'cream', edge) + r(50, y + 17, 20, 5, 2.5, i === 1 ? 'orange' : 'slate')).join('')),

  facetime: () => tile('moss', up(l('M44 22 L32 7 M70 22 L84 7', 'steel', 2.6) + r(11, 20, 98, 78, 10, 'wood', edge)) + r(18, 27, 64, 63, 13, 'black') + r(21, 30, 58, 57, 12, 'sky') + `<clipPath id="tv"><rect x="21" y="30" width="58" height="57" rx="12"/></clipPath>${g(c(50, 53, 12, 'kraft') + p('M26 90 Q28 68 50 68 Q72 68 74 90Z', 'red') + p('M37 52 Q37 38 50 38 Q63 38 63 52 Q57 45 50 46 Q42 45 37 52Z', 'leather') + p('M21 30 H56 L32 87 H21Z', '#fff', 'opacity=".2"'), 'clip-path="url(#tv)"')}`
    + c(95, 40, 6.5, 'gold', edge) + c(95, 58, 6.5, 'gold', edge) + l('M90 72 H100 M90 77 H100 M90 82 H100', '#2b160a', 1.8) + r(28, 98, 10, 7, 2, 'black') + r(82, 98, 10, 7, 2, 'black')),

  findiphone: () => tile('navy', p('M62 32 L-4 8 V50Z', '#fff3c4', 'opacity=".55"') + p('M62 32 L124 14 V46Z', '#fff3c4', 'opacity=".35"') + up(p('M52 42 H72 L79 98 H45Z', 'cream', edge)) + p('M50.6 54 H73.4 L75.2 68 H48.8Z', 'red') + p('M47.2 81 H76.8 L78.6 95 H45.4Z', 'red') + up(r(48, 38, 28, 5, 2, 'slate', edge) + r(54, 24, 16, 14, 2, 'mustard', edge) + p('M50 24 L62 12 L74 24Z', 'red', edge))
    + p('M30 104 Q44 88 62 92 Q84 88 96 104Z', 'slate') + p('M0 102 Q15 95 30 102 T60 102 T90 102 T120 102 V120 H0Z', 'teal')),

  newsstand: () => tile('leather', g([0, 1, 2].map((i) => up(r(18 - i, 30 - i * 5, 84, 72, 2, 'cream', edge))).join('') + r(23, 26, 72, 12, 1, '#2b2b2b') + l('M30 32 H88', '#fff8e7', 3) + r(23, 43, 34, 26, 1, 'storm') + p('M23 69 L36 54 L46 64 L51 58 L57 69Z', 'slate')
    + [45, 51, 57, 63, 69].map((y) => l(`M63 ${y} H93`, '#7b7468', 2)).join('') + [76, 82].map((y) => l(`M25 ${y} H93`, '#7b7468', 2)).join(''), 'transform="rotate(-4 60 60)"') + up(l('M8 64 Q60 56 112 60 M62 8 Q58 60 64 112', 'kraft', 3.4)) + up(c(61, 59, 5, 'kraft', edge))),

  twitter: () => tile('dusk', c(84, 78, 20, '#fff0c2', 'opacity=".55"') + l('M-2 92 Q60 100 122 90', '#1e1b2e', 2.6) + l('M-2 106 Q60 113 122 103', '#1e1b2e', 1.8, 'opacity=".7"')
    + up(p('M26 84 L8 94 L14 82 L30 72Z', 'leather') + e(54, 66, 31, 27, 'leather') + p('M49 93 Q84 92 87 62 Q86 44 74 42 Q58 56 49 93Z', 'orange') + c(72, 42, 19, 'leather') + p('M70 60 Q60 48 72 33 Q84 30 91 42 Q90 58 78 62Z', 'orange') + p('M90 38 L103 43 L89 48Z', 'mustard', edge))
    + p('M28 66 Q44 50 58 62 Q54 82 32 84 Q40 76 28 66Z', '#4b2410') + l('M36 72 Q46 70 53 65 M39 79 Q48 77 54 70', '#a4603a', 1.4) + c(78, 37, 3.4, '#14100c') + c(79, 36, 1.1, '#fff') + l('M52 92 V98 M62 91 V97', '#3a2a14', 2.4)),

  facebook: () => {
    const card = (x, y, rot, f, hair) => g(up(r(x, y, 46, 58, 2, 'cream', edge)) + r(x + 5, y + 5, 36, 38, 1, f) + c(x + 23, y + 20, 8, 'kraft') + p(`M${x + 9} ${y + 43} Q${x + 10} ${y + 29} ${x + 23} ${y + 29} Q${x + 36} ${y + 29} ${x + 37} ${y + 43}Z`, 'red') + p(`M${x + 14} ${y + 20} Q${x + 14} ${y + 9} ${x + 23} ${y + 9} Q${x + 32} ${y + 9} ${x + 32} ${y + 20} Q${x + 23} ${y + 13} ${x + 14} ${y + 20}Z`, hair) + l(`M${x + 9} ${y + 50.5} H${x + 37}`, '#a98d5c', 2.4), `transform="rotate(${rot} ${x + 23} ${y + 29})"`);
    return tile('storm', up(r(8, 14, 104, 92, 4, 'leather', edge)) + r(13, 19, 94, 82, 2, 'black') + l('M60 19 V101', '#000', 2) + card(13, 30, -5, 'mint', 'leather') + card(61, 32, 6, 'mustard', 'black') + [[20, 30], [103, 36]].map(([x, y]) => c(x, y, 3.4, 'gold')).join(''));
  },

  instagram: () => tile('mint', l('M-2 20 Q60 32 122 16', 'kraft', 2.6) + up(g(r(24, 28, 72, 82, 2, 'cream', edge) + r(31, 35, 58, 54, 1, 'dusk') + c(60, 71, 11, '#fff0c2') + p('M31 76 Q46 68 60 77 T89 74 V89 H31Z', 'navy') + l('M50 82 H70 M54 86 H66', '#ffe0a0', 1.6) + p('M31 35 H58 L40 89 H31Z', '#fff', 'opacity=".18"'), 'transform="rotate(4 60 26)"')) + up(r(55, 12, 11, 28, 2, 'kraft', edge)) + l('M60.5 14 V38', '#7d5523', 1.4) + r(54, 23, 13, 4, 1, 'steel', edge)),

  youtube: () => tile('red', p('M84 62 L124 38 V98 L84 74Z', '#fff3c4', 'opacity=".6"') + up(c(36, 30, 19, 'steel', edge) + c(70, 34, 15, 'steel', edge)) + [[36, 30, 11, 4], [70, 34, 8.5, 3]].map(([x, y, d, q]) => spin(5, (i) => { const [a, b] = polar(x, y, d, i * 72 - 90); return c(a, b, q, 'black'); }) + c(x, y, 2, 'black')).join('')
    + up(r(18, 50, 58, 38, 5, 'slate', edge) + r(75, 60, 14, 16, 2, 'gold', edge) + p('M36 88 L26 106 H33 L44 88Z M58 88 L66 106 H73 L66 88Z', 'black')) + c(36, 69, 10, 'black') + c(36, 69, 5, 'orange') + l('M54 62 H68 M54 69 H68 M54 76 H68', '#dfe5ea', 2.2)),

  whatsapp: () => tile('orange', up(r(74, 6, 7, 34, 3.5, 'black') + r(36, 31, 50, 78, 8, 'slate', edge) + r(44, 24, 12, 9, 2, 'steel', edge)) + r(42, 38, 38, 14, 2, '#c9dca8', edge) + l('M46 47 V45 M51 47 V43 M56 47 V41 M61 47 V43', '#33421d', 2.6) + spin(5, (i) => l(`M45 ${60 + i * 5.5} H77`, '#12161a', 2.6)) + up(c(50, 97, 5.5, 'mustard', edge) + c(71, 97, 5.5, 'red', edge)) + up(r(30, 55, 8, 24, 3, 'mustard', edge))),

  snapchat: () => tile('teal', up(r(28, 10, 64, 11, 4, 'wood', edge) + r(28, 99, 64, 11, 4, 'wood', edge) + r(32, 20, 5, 80, 2, 'gold') + r(83, 20, 5, 80, 2, 'gold')) + up(p('M42 21 H78 V34 Q78 48 64 60 Q78 72 78 86 V99 H42 V86 Q42 72 56 60 Q42 48 42 34Z', '#e9f7fb', 'opacity=".88"')) + p('M46 38 H74 Q72 48 60 58 Q48 48 46 38Z', 'mustard') + l('M60 57 V90', '#dcaa2c', 2) + p('M46 98 Q48 84 60 82 Q72 84 74 98Z', 'mustard') + l('M47 25 V38', '#fff', 3, 'opacity=".9"')),

  tiktok: () => tile('plum', up(p('M46 14 H74 L94 104 H26Z', 'wood', edge)) + p('M50 24 H70 L82 84 H38Z', 'cream') + spin(7, (i) => l(`M55 ${32 + i * 7} H65`, '#8b7a55', 1.3)) + up(g(l('M60 92 V18', 'steel', 3.2) + p('M53 36 H67 L65 48 H55Z', 'gold', edge), 'transform="rotate(20 60 92)"')) + p('M37 86 H83 L87 100 H33Z', 'leather', edge) + c(60, 93, 4, 'gold') + r(24, 103, 14, 6, 2, 'black') + r(82, 103, 14, 6, 2, 'black')),

  spotify: () => tile('rose', up(l('M26 74 V58 A34 36 0 0 1 94 58 V74', 'black', 9) + l('M29 50 A31 32 0 0 1 91 50', 'leather', 4)) + up(r(15, 60, 24, 40, 10, 'teal', edge) + r(81, 60, 24, 40, 10, 'teal', edge)) + up(r(33, 58, 12, 44, 6, 'black') + r(75, 58, 12, 44, 6, 'black')) + shine(20, 65, 5, 24, 2.5) + shine(86, 65, 4, 24, 2) + l('M27 100 Q32 116 60 110', 'slate', 2.6)),

  netflix: () => tile('teal', up([[36, 34], [50, 26], [66, 24], [80, 31], [44, 40], [60, 37], [75, 42], [88, 42], [32, 46]].map(([x, y], i) => c(x, y, 10.5, i % 3 ? 'cream' : '#ffe9ad') + c(x - 3, y - 3, 3.5, '#fff', 'opacity=".7"')).join(''))
    + up(p('M24 46 H96 L86 108 H34Z', 'cream', edge)) + [0, 2, 4].map((i) => p(`M${30.5 + i * 13.5} 46 h12 l${(i - 2) * -1.1} 62 h-9Z`, 'orange')).join('') + r(22, 44, 76, 7, 3, 'cream', edge)),

  google: () => tile('mustard', g(up(r(18, 16, 62, 84, 2, 'cream', edge)) + [28, 37, 46, 55, 64, 73, 82].map((y, i) => l(`M26 ${y} H${i % 3 === 2 ? 56 : 71}`, '#a59c88', 2.4)).join(''), 'transform="rotate(-7 50 58)"') + up(l('M80 78 L102 102', 'wood', 12) + l('M76 74 L82 80', 'gold', 9) + c(60, 55, 28, 'gold', edge)) + c(60, 55, 22, '#dff3fb', 'opacity=".93"') + l('M46 48 H74 M46 57 H70 M50 66 H66', '#5c6b75', 4) + p('M42 50 A20 20 0 0 1 66 36 Q52 42 42 50Z', '#fff')),

  googlemaps: () => tile('kraft', up(l('M62 11 A44 44 0 1 1 22 74', 'gold', 5) + l('M60 96 V104', 'gold', 6) + e(60, 106, 24, 5, 'wood', edge) + c(56, 53, 34, 'sky', edge)) + `<clipPath id="gl"><circle cx="56" cy="53" r="34"/></clipPath>${g(p('M28 30 Q42 16 54 26 Q58 36 48 42 Q52 54 40 60 Q28 52 24 44Z M62 44 Q78 34 92 46 Q92 64 76 76 Q64 68 66 58Z M36 74 Q48 68 56 80 L48 90 Z', 'moss') + [14, 27].map((q) => e(56, 53, q, 34, 'none', 'stroke="#fff" stroke-opacity=".35" stroke-width="1"')).join('') + l('M20 53 H92 M26 36 H88 M26 70 H88', '#fff', 1, 'opacity=".35"') + e(44, 34, 15, 9, '#fff', 'opacity=".4" transform="rotate(-35 44 34)"'), 'clip-path="url(#gl)"')}`),

  gmail: () => tile('sky', p('M0 92 Q40 80 120 94 V120 H0Z', 'moss') + up(r(52, 74, 12, 40, 1, 'wood', edge)) + up(p('M12 76 V50 Q12 32 30 32 H88 Q106 32 106 50 V76Z', 'steel', edge)) + p('M12 76 V50 Q12 32 30 32 Q48 32 48 50 V76Z', 'slate') + p('M18 72 V51 Q18 38 30 38 Q42 38 42 51 V72Z', 'black') + up(g(r(16, 52, 32, 19, 1, 'cream', edge) + l('M17 53 L32 64 L47 53', '#a98d5c', 1.6), 'transform="rotate(-6 32 62)"')) + up(r(78, 18, 4, 38, 1, 'red') + r(78, 16, 20, 13, 1, 'red', edge)) + c(80, 55, 3, 'gold')),

  messenger: () => tile('sky', p('M0 76 Q15 68 30 76 T60 76 T90 76 T120 76 V120 H0Z', 'teal') + up(g(r(20, 42, 62, 36, 14, '#d8f2e6', 'opacity=".9" stroke="#3f8d79" stroke-width="1.6"') + p('M78 48 Q90 52 92 54 H102 V66 H92 Q90 68 78 72Z', '#d8f2e6', 'opacity=".9" stroke="#3f8d79" stroke-width="1.6"') + r(100, 53, 11, 14, 2, 'kraft', edge) + r(32, 50, 40, 20, 3, 'cream', edge) + l('M38 57 H65 M38 63 H58', '#8b7a55', 2) + r(49, 49, 5, 22, 1, 'red') + l('M30 47 H70', '#fff', 3, 'opacity=".9"'), 'transform="rotate(-24 60 60)"')) + p('M0 92 Q15 83 30 92 T60 92 T90 92 T120 92 V120 H0Z', 'navy', 'opacity=".75"')),

  discord: () => tile('mustard', up(l('M60 38 Q60 22 76 20 T98 6', 'black', 3.4) + p('M30 36 H90 Q106 36 110 62 Q114 92 102 96 Q92 98 82 80 H38 Q28 98 18 96 Q6 92 10 62 Q14 36 30 36Z', 'plum', edge)) + up(p('M29 46 h9 v8 h8 v9 h-8 v8 h-9 v-8 h-8 v-9 h8Z', 'cream', edge)) + [[86, 48, 'red'], [96, 58, 'mint'], [76, 58, 'sky'], [86, 68, 'orange']].map(([x, y, f]) => up(c(x, y, 5.2, f, edge))).join('') + r(52, 50, 7, 4, 2, 'black') + r(62, 50, 7, 4, 2, 'black') + shine(32, 39, 56, 3, 1.5)),

  amazon: () => tile('storm', up(p('M60 16 L106 36 L60 56 L14 36Z', 'kraft', edge) + p('M14 36 L60 56 V108 L14 86Z', 'kraft', edge) + p('M106 36 L60 56 V108 L106 86Z', 'wood', edge)) + p('M34 27.5 L80 47.3 V61 L87 58 V44.3 L41 24.5Z', 'cream', 'opacity=".9"') + p('M22 64 L42 73 V88 L22 79Z', 'cream') + l('M26 71 L38 76.5 M26 76 L34 79.8', '#5f3415', 1.8) + l('M94 74 V88 M90 78 L94 73 L98 75', '#f1e5cb', 2)),

  chrome: () => tile('dusk', [[18, 20], [40, 12], [100, 18], [84, 34], [14, 46]].map(([x, y]) => c(x, y, 1.6, '#fff')).join('') + up(l('M58 70 L36 108 M58 70 L60 110 M58 70 L84 108', 'wood', 5)) + up(g(r(14, 50, 24, 18, 3, 'gold', edge) + r(36, 46, 30, 26, 3, 'leather', edge) + r(64, 41, 36, 36, 4, 'gold', edge) + r(98, 38, 8, 42, 3, 'leather', edge) + r(8, 53, 8, 12, 3, 'black') + shine(38, 50, 26, 4, 2) + shine(67, 46, 30, 5, 2.5), 'transform="rotate(-28 58 60)"')) + up(c(58, 70, 7, 'steel', edge))),

  reddit: () => tile('wood', up(r(9, 9, 102, 102, 4, 'leather', edge)) + r(16, 16, 88, 88, 1, 'kraft') + spin(26, (i) => c(20 + ((i * 37) % 80), 21 + ((i * 53) % 78), 1.1, '#7d5523', 'opacity=".55"'))
    + [[22, 24, 38, 32, -5, 'cream', 'red'], [62, 22, 34, 36, 6, 'mint', 'navy'], [24, 62, 34, 34, 4, 'rose', 'moss'], [62, 64, 36, 30, -4, 'mustard', 'red']].map(([x, y, w, h, a, f, pin]) => g(up(r(x, y, w, h, 1, f)) + l(`M${x + 6} ${y + 13} h${w - 12} M${x + 6} ${y + 19} h${w - 17} M${x + 6} ${y + 25} h${w - 14}`, '#4a3c28', 1.8, 'opacity=".6"') + up(c(x + w / 2, y + 4, 3.8, pin, edge)), `transform="rotate(${a} ${x + w / 2} ${y + h / 2})"`)).join('')),
};

Object.assign(ART, more({ c, e, r, p, l, t, g, up, spin, polar, edge, shine, tile }));

export const iconIds = Object.keys(ART);
export const iconSvg = (id) => {
  if (!ART[id]) throw new Error(`No artwork for "${id}"`);
  return ART[id]();
};

// ---------- Wallpapers: layered dunes at dusk, 1170 x 2532 (iPhone 13 Pro) ----------
const W = 1170;
const H = 2532;
const ridge = (base, amp, phase, f) => {
  let d = `M0 ${H} V${base}`;
  for (let x = 0; x <= W; x += 30) d += ` L${x} ${(base + Math.sin(x / 210 + phase) * amp + Math.sin(x / 83 + phase * 2) * amp * 0.22).toFixed(1)}`;
  return `<path d="${d} L${W} ${H}Z" fill="${f}"/>`;
};
const scene = () => {
  let seed = 20120919;
  const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
  const stars = spin(130, () => {
    const y = rnd() ** 1.4 * 1150;
    return c((rnd() * W).toFixed(1), y.toFixed(1), (0.9 + rnd() ** 3 * 2.6).toFixed(2), '#fff', `opacity="${((0.3 + rnd() * 0.6) * (1 - y / 1300)).toFixed(2)}"`);
  });
  return `<defs><linearGradient id="air" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0d1733"/><stop offset=".35" stop-color="#2f3566"/><stop offset=".55" stop-color="#a9567a"/><stop offset=".68" stop-color="#f3a765"/><stop offset="1" stop-color="#f3a765"/></linearGradient>
  <radialGradient id="sun"><stop offset="0" stop-color="#fff4cf"/><stop offset=".22" stop-color="#ffdf9a"/><stop offset="1" stop-color="#ffb765" stop-opacity="0"/></radialGradient>
  ${[['d1', '#b8607a', '#7c3f66'], ['d2', '#8b4868', '#552c55'], ['d3', '#5f3559', '#332145'], ['d4', '#3a2647', '#171129']].map(([id, a, b]) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".7" stop-color="${b}"/></linearGradient>`).join('')}</defs>
  <rect width="${W}" height="${H}" fill="url(#air)"/>${stars}<circle cx="800" cy="1560" r="430" fill="url(#sun)"/>
  ${ridge(1640, 62, 0.4, 'url(#d1)')}${ridge(1790, 74, 2.1, 'url(#d2)')}${ridge(1970, 84, 4.0, 'url(#d3)')}${ridge(2180, 66, 5.6, 'url(#d4)')}`;
};
const wrap = (body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}">${body}</svg>`;

export const homeWallpaper = () => wrap(scene());

// The brass handle is a picture; its wording matches the swipe up iOS really uses.
export const lockWallpaper = () => wrap(`${scene()}
<defs><linearGradient id="bar" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1a1426" stop-opacity=".82"/><stop offset="1" stop-color="#06040c" stop-opacity=".9"/></linearGradient>
<linearGradient id="brass" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffeeb5"/><stop offset=".5" stop-color="#dba948"/><stop offset="1" stop-color="#8d5d16"/></linearGradient>
<linearGradient id="word" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#b9a98c"/><stop offset=".45" stop-color="#fff8e7"/><stop offset="1" stop-color="#b9a98c"/></linearGradient>
<filter id="drop" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="0" dy="6" stdDeviation="6" flood-opacity=".6"/></filter></defs>
<rect x="105" y="2200" width="960" height="176" rx="88" fill="url(#bar)" stroke="url(#brass)" stroke-width="5"/>
<g filter="url(#drop)"><circle cx="193" cy="2288" r="74" fill="url(#brass)"/><circle cx="193" cy="2288" r="58" fill="#7a3a24"/><circle cx="193" cy="2288" r="58" fill="none" stroke="#3c180c" stroke-width="3"/></g>
<path d="M163 2290 l30 -30 l30 30 M163 2316 l30 -30 l30 30" fill="none" stroke="#fff3d6" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
<text x="650" y="2309" font-family="Liberation Sans" font-size="62" text-anchor="middle" fill="url(#word)">swipe up to unlock</text>`);
