// Draws every room of a level file as a PDF storyboard, in Spanish.
// npm install && npm run build -- [levels.json] [storyboard.pdf]
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const here = dirname(fileURLToPath(import.meta.url));
const levels = resolve(process.argv[2] ?? join(here, '../../AvioncitoCore/Sources/AvioncitoCore/Resources/levels.json'));
const pdf = resolve(process.argv[3] ?? 'storyboard.pdf');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.css': 'text/css', '.ttf': 'font/ttf' };

const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage();
let failure;
page.on('pageerror', e => { failure = e; });
await page.route('http://storyboard.test/**', route => {
  const name = new URL(route.request().url()).pathname.slice(1);
  const path = name === 'levels.json' ? levels
    : name === 'font.ttf' ? join(here, '../../Avioncito/Fonts/PixelifySans.ttf')
    : name.startsWith('three') ? join(dirname(require.resolve('three')), name) : join(here, name);
  try { route.fulfill({ body: readFileSync(path), contentType: types[extname(name)] }); } catch { route.fulfill({ status: 404 }); }
});
await page.goto('http://storyboard.test/index.html');
await page.waitForFunction(() => window.isReady, null, { timeout: 300_000 }).catch(e => { throw failure ?? e; });
if (failure) throw failure;
await page.pdf({ path: pdf, preferCSSPageSize: true, printBackground: true });
await browser.close();
console.log(pdf);
