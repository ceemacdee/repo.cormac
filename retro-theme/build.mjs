// Renders the artwork and packs it into installable iPhone profiles.
//   node retro-theme/build.mjs
// With your own square PNGs in my-icons/<id>.png it builds only those icons, into my-dist/.
// Otherwise it builds every icon from the built-in art, into dist/.
import { createRequire } from 'node:module';
import { createHash } from 'node:crypto';
import { copyFileSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { homeWallpaper, iconIds, iconSvg, lockWallpaper } from './icons.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const here = dirname(fileURLToPath(import.meta.url));
const mine = join(here, 'my-icons');
const ICON = 256; // drawn at about 192 px on this phone; Apple recommends at most 400
const { pages: allPages, test, myTest } = JSON.parse(readFileSync(join(here, 'apps.json'), 'utf8'));
const everything = allPages.flatMap((s) => s.apps);

const ids = new Set();
for (const a of everything) {
  if (!iconIds.includes(a.id)) throw new Error(`apps.json lists "${a.id}" but it has no artwork`);
  if (ids.has(a.id)) throw new Error(`apps.json lists "${a.id}" twice`);
  if (!['listed', 'try', 'shortcut'].includes(a.link)) throw new Error(`"${a.id}" has an unknown link type`);
  if ((a.link === 'shortcut') === Boolean(a.url)) throw new Error(`"${a.id}" needs a url, or link "shortcut", not both`);
  ids.add(a.id);
}
const isMine = (a) => existsSync(join(mine, `${a.id}.png`));
const own = everything.some(isMine);
const dist = join(here, own ? 'my-dist' : 'dist');
const pages = allPages.map((s) => ({ ...s, apps: s.apps.filter((a) => !own || isMine(a)) })).filter((s) => s.apps.length);
const all = pages.flatMap((s) => s.apps);
const linkFor = (a) => a.url ?? `shortcuts://run-shortcut?name=${encodeURIComponent(`Open ${a.now}`)}`;

rmSync(dist, { recursive: true, force: true });
mkdirSync(join(dist, 'icons'), { recursive: true });

// Stable IDs: installing a rebuilt profile replaces the old one instead of duplicating icons.
const uuid = (name) => {
  const h = createHash('sha256').update(`brasswork:${name}`).digest('hex').toUpperCase();
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-5${h.slice(13, 16)}-A${h.slice(17, 20)}-${h.slice(20, 32)}`;
};
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const str = (k, v) => `<key>${k}</key><string>${esc(v)}</string>`;
const flag = (k, v) => `<key>${k}</key><${v}/>`;

const clip = (a, png, set) => `<dict>
${str('PayloadType', 'com.apple.webClip.managed')}
${str('PayloadIdentifier', `local.brasswork.${set}.${a.id}`)}
${str('PayloadUUID', uuid(`${set}.${a.id}`))}
<key>PayloadVersion</key><integer>1</integer>
${str('PayloadDisplayName', a.label)}
${str('Label', a.label)}
${str('URL', linkFor(a))}
${flag('FullScreen', true)}${flag('IgnoreManifestScope', true)}${flag('IsRemovable', true)}${flag('Precomposed', true)}
<key>Icon</key><data>${png.toString('base64')}</data>
</dict>`;

const profile = (set, title, about, list, pngs) => `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
${str('PayloadType', 'Configuration')}
<key>PayloadVersion</key><integer>1</integer>
${str('PayloadIdentifier', `local.brasswork.${set}`)}
${str('PayloadUUID', uuid(set))}
${str('PayloadDisplayName', title)}
${str('PayloadOrganization', 'Brasswork (personal, home-made theme)')}
${str('PayloadDescription', about)}
${flag('PayloadRemovalDisallowed', false)}
<key>PayloadContent</key><array>
${list.map((a) => clip(a, pngs[a.id], set)).join('\n')}
</array></dict></plist>
`;

const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  const show = async (html, width, height) => {
    await page.setViewportSize({ width, height });
    await page.setContent(`<!doctype html><style>*{margin:0;box-sizing:border-box}body{background:#000}svg,img{display:block}</style>${html}`);
    await page.evaluate(() => Promise.all([...document.images].map((i) => i.decode())));
  };
  const shoot = async (html, width, height, path) => {
    await show(html, width, height);
    return page.screenshot({ path });
  };

  const pngs = {};
  for (const a of all) {
    const art = own
      ? `<img width="${ICON}" height="${ICON}" style="object-fit:cover" src="data:image/png;base64,${readFileSync(join(mine, `${a.id}.png`)).toString('base64')}">`
      : iconSvg(a.id).replace('<svg ', `<svg width="${ICON}" height="${ICON}" `);
    pngs[a.id] = await shoot(art, ICON, ICON, join(dist, 'icons', `${a.id}.png`));
  }

  for (const [name, draw] of [['wallpaper-home.png', homeWallpaper], ['wallpaper-lock.png', lockWallpaper]]) {
    if (existsSync(join(mine, name))) copyFileSync(join(mine, name), join(dist, name));
    else await shoot(draw(), 1170, 2532, join(dist, name));
  }

  const kind = (k) => all.filter((a) => a.link === k);
  const sets = [
    ['test', '1-test', 'Brasswork 1: test', 'Three test icons. Remove this profile to remove them.', (own ? myTest : test).map((id) => all.find((a) => a.id === id)).filter(Boolean)],
    ['listed', '2-ready', 'Brasswork 2: ready', 'Icons whose app links are published. Remove this profile to remove them.', kind('listed')],
    ['try', '3-try', 'Brasswork 3: try', 'Icons whose app links are unproven. Remove this profile to remove them.', kind('try')],
    ['shortcut', '4-needs-shortcuts', 'Brasswork 4: shortcuts', 'Icons that each run a one-step shortcut. Remove this profile to remove them.', kind('shortcut')],
  ];
  for (const [set, file, title, about, list] of sets) if (list.length) writeFileSync(join(dist, `${file}.mobileconfig`), profile(set, title, about, list, pngs));

  // One picture of every page, in the order the apps sit on the phone.
  const mark = { listed: '', try: '<i>?</i>', shortcut: '<i>S</i>' };
  const cell = (a) => `<figure><img src="data:image/png;base64,${pngs[a.id].toString('base64')}">${mark[a.link]}<figcaption>${esc(a.label)}</figcaption></figure>`;
  await show(`<style>body{background:linear-gradient(#16204a,#6d3c66);padding:28px 28px 8px;font-family:"Liberation Sans";color:#fff;columns:5;column-gap:22px}
    section{background:#0005;border-radius:26px;padding:16px 10px 18px;margin-bottom:20px;break-inside:avoid}h2{font-size:17px;text-align:center;margin-bottom:14px}section div{display:grid;grid-template-columns:repeat(4,1fr);gap:15px 4px}
    figure{text-align:center;position:relative}figure img{width:78px;height:78px;border-radius:18px;margin:0 auto 6px;box-shadow:0 2px 6px #0009}figcaption{font-size:11.5px;font-weight:700;white-space:nowrap;text-shadow:0 1px 2px #000;letter-spacing:-.2px}
    i{position:absolute;right:6px;top:-6px;font:700 12px/20px "Liberation Sans";width:20px;border-radius:10px;background:#fff8e7;color:#3b2a1a}</style>
    ${pages.map((s) => `<section><h2>${esc(s.name)}</h2><div>${s.apps.map(cell).join('')}</div></section>`).join('')}`, 2110, 700);
  await page.screenshot({ path: join(dist, 'preview-icons.png'), fullPage: true });

  console.log(`${all.length} icons; ${sets.map(([, f, , , x]) => `${f}: ${x.length}`).join(', ')}; in ${own ? 'my-dist' : 'dist'}/`);
} finally {
  await browser.close();
}
