// Makes the pictures for the real Lock Screen from the same page: one plain, and one for each battery level.
//   node retro-theme/app/pictures.mjs <folder with index.html and art> <output folder> [Helvetica-like font file]
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const [page, out, font] = process.argv.slice(2).map(p => resolve(p));
mkdirSync(out, { recursive: true });
const browser = await chromium.launch();
try {
  const tab = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3 });
  await tab.goto(pathToFileURL(join(page, 'index.html')).href);
  // iOS draws its own clock and status bar, and a picture cannot open the camera.
  await tab.addStyleTag({ content: `.top,#camera{display:none}.well{width:341.2px}
    #say{animation:none;background-size:100% 100%;background-image:linear-gradient(90deg,#6a6a6a 8%,#8a8a8a 28%,#fff 46%,#fff 54%,#8a8a8a 72%,#6a6a6a 92%)}` });
  if (font) await tab.addStyleTag({ content: `@font-face{font-family:"Helvetica Neue";src:url(data:font/otf;base64,${readFileSync(font).toString('base64')})}` });
  await tab.evaluate(() => document.fonts.ready);
  const shoot = async name => { await tab.waitForTimeout(120); await tab.screenshot({ path: join(out, name), type: 'jpeg', quality: 95 }); };
  await shoot('0.jpg');
  for (let n = 1; n <= 17; n++) {
    await tab.evaluate(level => window.ios6.state({ level, charging: true }), (n - 1) / 16);
    await shoot(`${n}.jpg`);
  }
} finally {
  await browser.close();
}
