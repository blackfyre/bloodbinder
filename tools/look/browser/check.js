// Opens every page of a built site in Chromium and checks what the specification `default-look` asks for. Usage: check.js SITE BASE_PATH LONG [PICTURES]
// SITE is the folder of the finished site. LONG is the page with wide code, wide tables and an empty marked line, seen from BASE_PATH, or - when the site
// has none. With PICTURES, it also writes pictures into that folder.
'use strict';
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright-core');

const [site, base, longPage, pictures] = process.argv.slice(2);
const RULES = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22a', 'wcag22aa'];
const WIDTHS = [320, 1280];
const SCHEMES = ['light', 'dark'];
const TYPES = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.svg': 'image/svg+xml' };

let faults = 0;
let passed = 0;
const expect = (ok, what) => { if (ok) passed++; else { faults++; console.log(`error: ${what}`); } };

const pages = fs.readdirSync(site, { recursive: true }).filter((f) => f.endsWith('.html')).sort()
  .map((f) => base + f.replace(/(^|\/)index\.html$/, '$1'));

const server = http.createServer((request, response) => {
  const address = decodeURIComponent(new URL(request.url, 'http://x').pathname);
  const file = path.join(site, address.slice(base.length), address.endsWith('/') ? 'index.html' : '');
  if (!address.startsWith(base) || !fs.existsSync(file)) { response.writeHead(404).end(); return; }
  response.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' }).end(fs.readFileSync(file));
});

// Everything in the page that a reader sees and that is wider than its place without a way to scroll it.
const tooWide = () => document.scrollingElement.scrollWidth > innerWidth;
const colours = () => ['body', '.navigation a', '.code', '.tok-keyword'].map((s) => {
  const e = document.querySelector(s);
  return e ? getComputedStyle(e).color + getComputedStyle(e).backgroundColor : '';
});

async function main() {
  await new Promise((done) => { server.listen(0, '127.0.0.1', done); });
  const origin = `http://127.0.0.1:${server.address().port}`;
  const browser = await chromium.launch({ executablePath: '/usr/bin/chromium-headless-shell' });
  // `run` gets an open page. A new one for each case, so that no focus or scrolling is left from another.
  const open = async (address, options, run) => {
    const context = await browser.newContext({ javaScriptEnabled: false, ...options });
    const page = await context.newPage();
    const requests = [];
    page.on('request', (r) => requests.push(r));
    await page.goto(address === 'about:blank' ? address : origin + address);
    await run(page, requests);
    await context.close();
  };
  const checkRequests = async (name, requests) => {
    for (const r of requests) {
      expect(r.url().startsWith(origin + base), `${name}: a request to ${r.url()}; expected only addresses below ${base}`);
      expect(r.resourceType() !== 'script', `${name}: a request for the script ${r.url()}; expected none`);
      const answer = await r.response();
      expect(answer && answer.ok(), `${name}: ${r.url()} was not found`);
    }
  };
  const at = (width, scheme, more) => ({ viewport: { width, height: 800 }, colorScheme: scheme, ...more });

  const axe = fs.readFileSync(require.resolve('axe-core/axe.min.js'), 'utf8');
  const seen = {};
  const links = [];
  const ids = {};
  const cases = [];
  for (const address of pages) for (const width of WIDTHS) for (const scheme of SCHEMES) cases.push([address, width, scheme]);
  await Promise.all([0, 1, 2, 3].map(async () => {
    for (let c = cases.shift(); c; c = cases.shift()) {
      const [address, width, scheme] = c;
      const name = `${address} at ${width} pixels, ${scheme}`;
      await open(address, at(width, scheme), async (page, requests) => {
        await checkRequests(name, requests);
        const scripts = await page.evaluate(() => [...document.querySelectorAll('*')].filter((e) => e.matches('script') || /^\s*javascript:/i.test(e.getAttribute('href') || '') || [...e.attributes].some((a) => a.name.startsWith('on'))).length);
        expect(scripts === 0, `${name}: the page holds a script; expected none`);
        expect(requests.some((r) => r.resourceType() === 'stylesheet'), `${name}: expected a style sheet`);
        const found = await page.evaluate(() => ({ links: [...document.links].map((a) => a.href), ids: [...document.querySelectorAll('[id]')].map((e) => e.id) }));
        ids[address] = found.ids;
        for (const link of found.links) links.push([address, link]);
        expect(!await page.evaluate(tooWide), `${name}: the page scrolls sideways; expected that only code and tables do`);
        seen[`${address} ${width} ${scheme}`] = await page.evaluate(colours);
      });
      // The checker is a script itself, so it gets a page of its own in which scripts may run. Only here would the browser ask for one of the page.
      // The closed parts are opened: it skips what is hidden.
      await open(address, at(width, scheme, { javaScriptEnabled: true }), async (page, requests) => {
        await checkRequests(name, requests);
        await page.evaluate(() => { for (const d of document.querySelectorAll('details')) d.open = true; });
        await page.evaluate(axe);
        const found = await page.evaluate((values) => globalThis.axe.run({ runOnly: { type: 'tag', values } }), RULES);
        expect(found.passes.length > 5, `${name}: the accessibility checker found nothing to check`);
        for (const v of found.violations) for (const n of v.nodes) expect(false, `${name}: ${v.id}: ${v.help}: ${n.html.slice(0, 160)}`);
        for (const v of found.incomplete) undecided[v.id] = (undecided[v.id] || 0) + v.nodes.length;
      });
    }
  }));
  const lost = new Set();
  for (const [address, link] of links) {
    const to = new URL(link);
    if (to.origin !== origin) continue;
    const goal = decodeURIComponent(to.pathname);
    const id = decodeURIComponent(to.hash.slice(1));
    const there = pages.includes(goal) ? !id || ids[goal].includes(id) : !id && goal.startsWith(base) && fs.statSync(path.join(site, goal.slice(base.length)), { throwIfNoEntry: false })?.isFile();
    if (!there) lost.add(`${address}: the link to ${goal}${to.hash} leads nowhere`);
  }
  for (const what of lost) expect(false, what);
  expect(links.length > pages.length, 'expected links in the pages');
  for (const address of pages) for (const width of WIDTHS) {
    const [light, dark] = SCHEMES.map((s) => seen[`${address} ${width} ${s}`]);
    light.forEach((c, i) => expect(!c || c !== dark[i], `${address} at ${width} pixels: part ${i} has the same colours in both schemes`));
  }

  // A style sheet of the site itself, as docs/site/look.md describes it, gives new values to the colours by their names.
  if (fs.existsSync(path.join(site, 'own.css'))) {
    const parts = fs.readFileSync(path.join(site, 'own.css'), 'utf8').split('@media');
    for (const [i, scheme] of SCHEMES.entries()) {
      const own = [...parts[i].matchAll(/(--[a-z]+): (#[0-9a-f]{6})/g)];
      expect(own.length > 0, `own.css: expected colours for the scheme ${scheme}`);
      await open(base, at(1280, scheme), async (page) => {
        for (const [, name, value] of own) {
          const used = await page.evaluate((n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim(), name);
          expect(used === value, `own.css: ${name} is ${used} in the scheme ${scheme}; expected ${value}`);
        }
      });
    }
  }

  const long = base + longPage;
  if (longPage !== '-') await wide(open, at, origin, long);

  if (pictures) {
    const wanted = longPage === '-' ? { home: base, page: `${base}look/` } : { home: base, section: `${base}guide/joints/`, long };
    for (const [name, address] of Object.entries(wanted)) for (const width of WIDTHS) for (const scheme of SCHEMES) {
      await open(address, at(width, scheme), (page) => page.screenshot({ path: `${pictures}/${name}-${width}-${scheme}.png`, fullPage: true }));
    }
  }
  await browser.close();
  server.close();
  for (const [rule, count] of Object.entries(undecided)) console.log(`the accessibility checker could not decide ${rule} for ${count} elements, counted once for each page, width and scheme`);
  console.log(`${pages.length} pages, ${passed} checks passed, ${faults} failed`);
  process.exitCode = faults || !pages.length ? 1 : 0;
}

// The page with every element that needs a look of its own.
async function wide(open, at, origin, long) {
  await open(long, at(320, 'light'), async (page) => {
    const top = await page.evaluate(() => document.querySelector('h1').getBoundingClientRect().bottom);
    expect(top < 400, `${long} at 320 pixels: the title ends ${top} pixels below the top; expected the text on the first screen`);
    // With the keyboard alone: Tab until each wide part has the focus, then the arrow key.
    const scrolled = {};
    for (let i = 0; i < 80; i++) {
      await page.keyboard.press('Tab');
      const kind = await page.evaluate(() => { const e = document.activeElement; return e.scrollWidth > e.clientWidth + 20 ? (e.matches('.table') ? 'table' : e.matches('pre') ? 'code' : '') : ''; });
      if (!kind || scrolled[kind]) continue;
      await page.keyboard.press('ArrowRight');
      await page.waitForTimeout(300);
      scrolled[kind] = await page.evaluate(() => document.activeElement.scrollLeft);
    }
    for (const kind of ['code', 'table']) expect(scrolled[kind] > 0, `${long}: wide ${kind} does not scroll with the keyboard`);
  });
  await open(long, at(1280, 'light'), async (page) => {
    for (const part of ['.navigation li a', '.contents li a', 'main h1']) {
      expect(await page.locator(part).first().isVisible(), `${long} at 1280 pixels: ${part} is not visible`);
    }
  });
  for (const forcedColors of ['none', 'active']) await open(long, at(1280, 'light', { forcedColors }), async (page) => {
    const lines = await page.evaluate(() => [...document.querySelectorAll('.line')].map((e) => {
      const s = getComputedStyle(e);
      return { marked: e.matches('.marked'), empty: !e.textContent.trim(), height: e.getBoundingClientRect().height, bar: parseFloat(s.borderLeftWidth), colour: s.borderLeftColor, back: getComputedStyle(e.closest('.code')).backgroundColor };
    }));
    const marked = lines.filter((l) => l.marked);
    expect(marked.some((l) => l.empty), `${long}: expected an empty line that is marked`);
    for (const l of lines) expect(l.marked === (l.bar >= 3 && l.height >= 15 && l.colour !== l.back), `${long}, forced colours ${forcedColors}: expected a bar beside each marked line and no other: ${JSON.stringify(l)}`);
  });

  for (const [width, size] of [[320, 32], [1280, 40]]) await open(`${long}#tables`, at(width, 'light'), async (page) => {
    const found = await page.evaluate(() => ({ size: parseFloat(getComputedStyle(document.querySelector('h1')).fontSize), line: parseFloat(getComputedStyle(document.querySelector('h1')).lineHeight), wrap: getComputedStyle(document.querySelector('main p')).textWrapStyle, under: getComputedStyle(document.querySelector('main p a')).textUnderlineOffset, top: document.querySelector(':target')?.getBoundingClientRect().top }));
    expect(Math.abs(found.size - size) < 0.1, `${long} at ${width} pixels: the title has ${found.size} pixels; expected ${size}`);
    expect(Math.abs(found.line / found.size - 1.15) < 0.01, `${long} at ${width} pixels: the title has lines of ${found.line} pixels; expected 1.15 times its size`);
    expect(found.wrap === 'pretty', `${long} at ${width} pixels: paragraphs wrap as '${found.wrap}'; expected 'pretty'`);
    expect(['0.2em', '3.2px'].includes(found.under), `${long} at ${width} pixels: links are underlined at '${found.under}'; expected 0.2em below the text`);
    expect(found.top >= 8 && found.top < 40, `${long} at ${width} pixels: a heading that a link leads to is ${found.top} pixels below the edge; expected a small distance`);
  });
  // The place of a picture has its shape before the picture is there.
  for (const width of WIDTHS) await open('about:blank', at(width, 'light'), async (page) => {
    let answer;
    const held = new Promise((done) => { answer = done; });
    await page.route('**/*.svg', async (route) => { await held; await route.continue(); });
    await page.goto(origin + long, { waitUntil: 'commit' });
    await page.waitForSelector('.footer');
    const place = () => page.evaluate(() => { const r = document.querySelector('main img').getBoundingClientRect(); return `${r.width} x ${r.height}`; });
    const before = await place();
    answer();
    await page.waitForLoadState('load', { timeout: 10000 });
    const after = await place();
    expect(before === after && !after.endsWith(' x 0'), `${long} at ${width} pixels: the place of the picture is ${before} before it is there and ${after} afterwards; expected the same`);
  });
}
const undecided = {};
main().catch((e) => { console.log(`error: ${e.stack}`); process.exit(1); });
