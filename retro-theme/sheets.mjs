// Icon sheets made with an image generator.
//   node retro-theme/sheets.mjs                     writes sheets/prompt-1.txt, -2, -3
//   node retro-theme/sheets.mjs cut 1 <image file>  cuts sheet 1 into my-icons/<id>.png
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const { style, layout, sheets } = JSON.parse(readFileSync(join(here, 'sheets', 'sheets.json'), 'utf8'));
const { pages } = JSON.parse(readFileSync(join(here, 'apps.json'), 'utf8'));
const known = new Set(pages.flatMap((p) => p.apps.map((a) => a.id)));
const seen = new Set();
for (const s of sheets) {
  if (s.icons.length !== s.cols * s.rows) throw new Error('a sheet does not fill its grid');
  for (const [id] of s.icons) {
    if (!known.has(id) || seen.has(id)) throw new Error(`"${id}" is unknown or listed twice`);
    seen.add(id);
  }
}

const [mode, number, file] = process.argv.slice(2);
if (mode === 'cut') await cut(sheets[number - 1], file);
else if (mode) throw new Error('use: sheets.mjs  or  sheets.mjs cut <sheet number> <image file>');
else {
  sheets.forEach((s, i) => {
    const rules = layout.replace('{cols}', s.cols).replace('{rows}', s.rows).replace('{count}', s.icons.length);
    const list = s.icons.map(([, draw], n) => `${n + 1}. ${draw}`).join('\n');
    writeFileSync(join(here, 'sheets', `prompt-${i + 1}.txt`),
      `Create one image: a sheet of ${s.icons.length} app icons.\n\n${style}\n\n${rules}\n\nIcons, left to right, top row first:\n${list}\n`);
  });
  console.log(`${sheets.length} prompts, ${seen.size} icons`);
}

async function cut(sheet, path) {
  if (!sheet || !path) throw new Error('give a sheet number (1 to 3) and an image file');
  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch();
  try {
    const page = await browser.newPage();
    const tiles = await page.evaluate(slice, { data: readFileSync(path).toString('base64'), cols: sheet.cols, rows: sheet.rows, size: 512 });
    mkdirSync(join(here, 'my-icons'), { recursive: true });
    sheet.icons.forEach(([id], i) => writeFileSync(join(here, 'my-icons', `${id}.png`), Buffer.from(tiles[i].png, 'base64')));
    console.log(sheet.icons.map(([id], i) => `${id} (${tiles[i].side}px)`).join(', '));
  } finally {
    await browser.close();
  }
}

// Runs in the page. Finds the icons by the flat gaps between them, so the grid need not be exact.
async function slice({ data, cols, rows, size }) {
  const bytes = Uint8Array.from(atob(data), (ch) => ch.charCodeAt(0));
  const bmp = await createImageBitmap(new Blob([bytes]));
  const W = bmp.width, H = bmp.height;
  const canvas = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h }).getContext('2d', { willReadFrequently: true });
  const src = canvas(W, H);
  src.drawImage(bmp, 0, 0);
  const px = src.getImageData(0, 0, W, H).data;

  const edge = [[], [], []];
  const take = (x, y) => edge.forEach((list, c) => list.push(px[(y * W + x) * 4 + c]));
  for (let x = 0; x < W; x++) { take(x, 2); take(x, H - 3); }
  for (let y = 0; y < H; y++) { take(2, y); take(W - 3, y); }
  const gap = edge.map((list) => list.sort((a, b) => a - b)[list.length >> 1]);
  const isGap = (d, i) => Math.abs(d[i] - gap[0]) + Math.abs(d[i + 1] - gap[1]) + Math.abs(d[i + 2] - gap[2]) < 150;

  // Runs of lines that are mostly icon, ignoring specks.
  const runs = (length, across, at, want, what) => {
    const out = [];
    let start = -1;
    for (let i = 0; i <= length; i++) {
      let hits = 0;
      if (i < length) for (let j = 0; j < across; j += 2) if (!isGap(px, at(i, j))) hits++;
      const on = hits > across * 0.06;
      if (on && start < 0) start = i;
      if (!on && start >= 0) { if (i - start > length * 0.05) out.push([start, i]); start = -1; }
    }
    if (out.length !== want) throw new Error(`found ${out.length} ${what}, expected ${want}: the gaps are not clear enough, make the sheet again`);
    return out;
  };
  const xs = runs(W, H, (x, y) => (y * W + x) * 4, cols, 'columns');
  const ys = runs(H, W, (y, x) => (y * W + x) * 4, rows, 'rows');

  // A row or column can hold icons that sit a few pixels apart, so trim each one by itself.
  const trim = (x0, x1, y0, y1) => {
    const column = (x) => { let n = 0; for (let y = y0; y < y1; y++) if (isGap(px, (y * W + x) * 4)) n++; return n > (y1 - y0) / 2; };
    const row = (y) => { let n = 0; for (let x = x0; x < x1; x++) if (isGap(px, (y * W + x) * 4)) n++; return n > (x1 - x0) / 2; };
    while (column(x0)) x0++;
    while (column(x1 - 1)) x1--;
    while (row(y0)) y0++;
    while (row(y1 - 1)) y1--;
    return [x0, x1, y0, y1];
  };

  return ys.flatMap((yy) => xs.map((xx) => {
    const [x0, x1, y0, y1] = trim(...xx, ...yy);
    const side = Math.min(x1 - x0, y1 - y0);
    if (Math.max(x1 - x0, y1 - y0) > side * 1.15) throw new Error('the icons are not square, make the sheet again');
    const inset = side * 0.03; // drops the blended line where icon meets gap
    const s = side - inset * 2;
    const out = canvas(size, size);
    out.imageSmoothingQuality = 'high';
    out.drawImage(bmp, (x0 + x1 - s) / 2, (y0 + y1 - s) / 2, s, s, 0, 0, size, size);

    // If the corners came out rounded, carry the icon's own colour into them.
    const img = out.getImageData(0, 0, size, size);
    const from = new Uint8ClampedArray(img.data);
    const reach = Math.round(size * 0.3), fringe = 10;
    for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
      if (Math.min(x, size - 1 - x) > reach || Math.min(y, size - 1 - y) > reach) continue;
      const dx = x < size / 2 ? 1 : -1, dy = y < size / 2 ? 1 : -1;
      const gapAt = (n) => {
        const u = x + dx * n, v = y + dy * n;
        return u >= 0 && v >= 0 && u < size && v < size && isGap(from, (v * size + u) * 4);
      };
      let n = -fringe;
      while (n <= 0 && !gapAt(n)) n++;
      if (n > 0) continue; // no gap here or just outside
      while (n < reach && gapAt(n)) n++;
      n += fringe + 2;
      const i = (y * size + x) * 4, k = ((y + dy * n) * size + x + dx * n) * 4;
      for (let c = 0; c < 3; c++) img.data[i + c] = from[k + c];
    }
    out.putImageData(img, 0, 0);
    return { side, png: out.canvas.toDataURL('image/png').split(',')[1] };
  }));
}
