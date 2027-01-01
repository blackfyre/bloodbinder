// Checks the local links of a finished site served below a base path. Usage: check.js SITE BASE_PATH
// SITE is the folder of the finished site. BASE_PATH is the path below which it is served, such as /docs/.
// Every address to another host is counted and not followed. The browser parses each HTML file with all requests blocked.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright-core');

const [site, base] = process.argv.slice(2);
if (!site || !base || !base.startsWith('/') || !base.endsWith('/')) {
  console.log('error: usage: check.js SITE BASE_PATH, with BASE_PATH such as /docs/');
  process.exit(2);
}

const host = 'site.invalid';
const origin = `http://${host}`;
const root = path.resolve(site);
const basePath = decodeURIComponent(base);
const encodedBase = encodeSegments(basePath);
let faults = 0;
let checked = 0;
let external = 0;

function encodeSegments(value) {
  return value.split('/').map((part) => encodeURIComponent(part)).join('/');
}

function pageAddress(file) {
  const suffix = file === 'index.html' ? '' : file.endsWith('/index.html') ? file.slice(0, -'index.html'.length) : file;
  return basePath + suffix;
}

function pageUrl(file) {
  const suffix = file === 'index.html' ? '' : file.endsWith('/index.html') ? file.slice(0, -'index.html'.length) : file;
  return origin + encodedBase + encodeSegments(suffix);
}

function decode(value) {
  try {
    return decodeURIComponent(value);
  } catch {
    return value;
  }
}

function displayAddress(url) {
  return decode(url.pathname) + url.search + decode(url.hash);
}

// Maps a decoded pathname below the base path to the file that serves it.
function targetFile(decodedPath) {
  if (!decodedPath.startsWith(basePath)) {
    if (basePath !== '/' && decodedPath + '/' === basePath) decodedPath = basePath;
    else return { outside: true };
  }
  const relative = decodedPath.slice(basePath.length);
  if (relative.split('/').some((part) => part === '..' || part === '.' || part.includes('\0'))) return { outside: true };
  const candidate = path.resolve(root, relative);
  if (candidate !== root && !candidate.startsWith(root + path.sep)) return { outside: true };
  const stat = (file) => fs.statSync(file, { throwIfNoEntry: false });
  if (relative === '' || relative.endsWith('/')) {
    const file = path.join(candidate, 'index.html');
    return stat(file)?.isFile() ? { file } : { missing: true };
  }
  const found = stat(candidate);
  if (found?.isFile()) return { file: candidate };
  if (found?.isDirectory()) {
    const file = path.join(candidate, 'index.html');
    return stat(file)?.isFile() ? { file } : { missing: true };
  }
  return { missing: true };
}

// Splits a srcset attribute into its URLs, ignoring the descriptors.
function srcsetUrls(value) {
  const space = (c) => c === ' ' || c === '\t' || c === '\n' || c === '\r' || c === '\f';
  const urls = [];
  let i = 0;
  while (i < value.length) {
    while (i < value.length && (space(value[i]) || value[i] === ',')) i++;
    if (i >= value.length) break;
    const start = i;
    while (i < value.length && !space(value[i])) i++;
    let url = value.slice(start, i);
    if (url.endsWith(',')) {
      url = url.replace(/,+$/, '');
    } else {
      while (i < value.length && space(value[i])) i++;
      let depth = 0;
      while (i < value.length) {
        const c = value[i];
        if (c === '(') depth++;
        else if (c === ')' && depth > 0) depth--;
        else if (c === ',' && depth === 0) break;
        i++;
      }
      if (i < value.length && value[i] === ',') i++;
    }
    if (url) urls.push(url);
  }
  return urls;
}

function report(message) {
  faults++;
  console.log(`error: ${message}`);
}

async function main() {
  const files = fs.readdirSync(root, { recursive: true }).map(String)
    .filter((f) => f.endsWith('.html') && fs.statSync(path.join(root, f)).isFile()).sort();
  if (!files.length) {
    console.log(`error: ${site}: expected at least one HTML file`);
    process.exit(1);
  }

  const browser = await chromium.launch({ executablePath: '/usr/bin/chromium-headless-shell' });
  const context = await browser.newContext({ javaScriptEnabled: false, viewport: { width: 1280, height: 800 } });
  await context.route('**/*', (route) => route.abort());
  const page = await context.newPage();
  const idsByFile = new Map();
  const visited = [];
  try {
    for (const file of files) {
      const full = path.resolve(root, file);
      const address = pageAddress(file);
      const url = pageUrl(file);
      await page.setContent(fs.readFileSync(full, 'utf8'), { waitUntil: 'domcontentloaded' });
      const found = await page.evaluate(() => {
        const urls = [];
        const ids = [];
        for (const element of document.querySelectorAll('*')) {
          const tag = element.localName;
          for (const attribute of element.attributes) {
            const name = attribute.name.toLowerCase();
            if (name === 'id') ids.push(attribute.value);
            else if (name === 'xlink:href' || ((name === 'href' || name === 'src') && !(name === 'href' && tag === 'base'))) {
              urls.push({ value: attribute.value, srcset: false });
            } else if ((name === 'poster' && tag === 'video') || (name === 'data' && tag === 'object')) {
              urls.push({ value: attribute.value, srcset: false });
            } else if (name === 'srcset' || name === 'imagesrcset') {
              urls.push({ value: attribute.value, srcset: true });
            }
          }
        }
        const base = document.querySelector('base[href]');
        return { urls, ids, base: base ? base.getAttribute('href') : null };
      });
      idsByFile.set(full, new Set(found.ids));
      let baseUrl = url;
      if (found.base !== null) {
        try {
          baseUrl = new URL(found.base, url).href;
        } catch {
          baseUrl = url;
        }
      }
      visited.push({ address, baseUrl, urls: found.urls });
    }
  } finally {
    await browser.close();
  }

  const seen = new Set();
  const note = (address, message) => {
    const text = `${address}: ${message}`;
    if (!seen.has(text)) {
      seen.add(text);
      report(text);
    }
  };
  for (const page of visited) {
    for (const item of page.urls) {
      for (const value of item.srcset ? srcsetUrls(item.value) : [item.value]) {
        let url;
        try {
          url = new URL(value, page.baseUrl);
        } catch {
          note(page.address, `the link to ${JSON.stringify(value)} leads nowhere: expected a valid address`);
          continue;
        }
        if (url.protocol !== 'http:' && url.protocol !== 'https:') continue;
        if (url.host !== host) {
          external++;
          continue;
        }
        checked++;
        const shown = displayAddress(url);
        let decodedPath;
        try {
          decodedPath = decodeURIComponent(url.pathname);
        } catch {
          note(page.address, `the link to ${shown} leads nowhere: expected valid percent-encoding`);
          continue;
        }
        let fragment = '';
        if (url.hash.length > 1) {
          try {
            fragment = decodeURIComponent(url.hash.slice(1));
          } catch {
            note(page.address, `the link to ${shown} leads nowhere: expected valid percent-encoding in the fragment`);
            continue;
          }
        }
        const target = targetFile(decodedPath);
        if (target.outside) {
          note(page.address, `the link to ${shown} leads nowhere: the address is outside ${basePath}`);
        } else if (target.missing) {
          note(page.address, `the link to ${shown} leads nowhere`);
        } else if (fragment) {
          const ids = idsByFile.get(target.file);
          if (ids && !ids.has(fragment)) {
            note(page.address, `the link to ${shown} leads nowhere: no element has the identifier ${JSON.stringify(fragment)}`);
          }
        }
      }
    }
  }
  console.log(`${files.length} pages below ${basePath}, ${checked} local addresses, ${external} to other hosts, ${faults} broken`);
  process.exitCode = faults ? 1 : 0;
}

main().catch((e) => { console.log(`error: ${e.stack}`); process.exit(1); });
