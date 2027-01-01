// Renders the artwork and packs it into installable iPhone profiles.
//   node retro-theme/build.mjs
// Put your own square PNG in my-icons/<id>.png to use it instead of the built-in art.
import { createRequire } from 'node:module';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { homeWallpaper, iconIds, iconSvg, lockWallpaper } from './icons.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const here = dirname(fileURLToPath(import.meta.url));
const dist = join(here, 'dist');
const mine = join(here, 'my-icons');
const ICON = 360; // Apple recommends at most 400 x 400
const apps = JSON.parse(readFileSync(join(here, 'apps.json'), 'utf8'));
const all = [...apps.stock, ...apps.popular];

for (const a of all) if (!iconIds.includes(a.id)) throw new Error(`apps.json lists "${a.id}" but it has no artwork`);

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
${str('URL', a.url)}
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
  const shoot = async (html, width, height, path, type = 'png') => {
    await page.setViewportSize({ width, height });
    await page.setContent(`<style>*{margin:0}body{background:#000}svg,img{display:block}</style>${html}`);
    await page.evaluate(() => Promise.all([...document.images].map((i) => i.decode())));
    return page.screenshot({ path, type, ...(type === 'jpeg' ? { quality: 94 } : {}) });
  };

  const pngs = {};
  const swapped = [];
  for (const a of all) {
    const own = join(mine, `${a.id}.png`);
    let art = iconSvg(a.id).replace('<svg ', `<svg width="${ICON}" height="${ICON}" `);
    if (existsSync(own)) {
      art = `<img width="${ICON}" height="${ICON}" style="object-fit:cover" src="data:image/png;base64,${readFileSync(own).toString('base64')}">`;
      swapped.push(a.id);
    }
    pngs[a.id] = await shoot(art, ICON, ICON, join(dist, 'icons', `${a.id}.png`));
  }

  await shoot(homeWallpaper(), 1170, 2532, join(dist, 'wallpaper-home.png'));
  await shoot(lockWallpaper(), 1170, 2532, join(dist, 'wallpaper-lock.png'));

  const pick = apps.test.map((id) => all.find((a) => a.id === id));
  const sets = [
    ['test', '1-test-3-icons', 'Brasswork: 3-icon test', 'Adds three test icons. Remove this profile to remove them.', pick],
    ['stock', '2-apple-apps', 'Brasswork: Apple apps', 'Adds icons for the built-in apps. Remove this profile to remove them.', apps.stock],
    ['popular', '3-popular-apps', 'Brasswork: popular apps', 'Adds icons for popular apps. Remove this profile to remove them.', apps.popular],
  ];
  for (const [set, file, title, about, list] of sets) writeFileSync(join(dist, `${file}.mobileconfig`), profile(set, title, about, list, pngs));

  const cell = (a) => `<figure><img src="data:image/png;base64,${pngs[a.id].toString('base64')}"><figcaption>${esc(a.label)}</figcaption></figure>`;
  await page.setViewportSize({ width: 1120, height: 900 });
  await page.setContent(`<style>*{margin:0;box-sizing:border-box}body{background:linear-gradient(#1b2347,#6d3c66);padding:36px;display:grid;grid-template-columns:repeat(8,1fr);gap:24px 12px;font:600 14px "Liberation Sans"}figure{text-align:center;color:#fff;text-shadow:0 1px 2px #000}img{width:104px;height:104px;border-radius:24px;display:block;margin:0 auto 7px;box-shadow:0 3px 8px #0008}</style>${all.map(cell).join('')}`);
  await page.evaluate(() => Promise.all([...document.images].map((i) => i.decode())));
  await page.screenshot({ path: join(dist, 'preview-icons.png'), fullPage: true });

  console.log(`${all.length} icons, ${swapped.length} from my-icons${swapped.length ? `: ${swapped.join(', ')}` : ''}`);
} finally {
  await browser.close();
}
