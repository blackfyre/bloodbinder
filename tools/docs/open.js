// Opens the finished site of the quick start in a browser, as a reader does. Usage: open.js ADDRESS, with the server of the page already started.
'use strict';
const { chromium } = require('playwright-core');

const expect = (ok, what) => { if (!ok) throw new Error(what); };
async function main(address) {
  const browser = await chromium.launch({ executablePath: '/usr/bin/chromium-headless-shell' });
  const context = await browser.newContext({ javaScriptEnabled: false });
  const page = await context.newPage();
  // The server needs a moment to start.
  let answer;
  for (let i = 0; i < 100 && !answer; i++) answer = await page.goto(address).catch(() => new Promise((done) => { setTimeout(done, 100); }));
  expect(answer && answer.ok(), `${address} does not answer`);
  const failed = [];
  page.on('response', (r) => { if (!r.ok() && r.status() !== 304 && !r.url().endsWith('/favicon.ico')) failed.push(`${r.status()} ${r.url()}`); });
  expect(await page.locator('h1').innerText() === 'Notes', `${address}: expected the title Notes`);
  await page.locator('main p a').first().click();
  await page.waitForURL('**/workshop/saw/');
  expect(await page.locator('h1').innerText() === 'Sharpen a saw', 'the link leads to another page than the one about the saw');
  const [word, text] = await page.evaluate(() => ['.tok-keyword', '.code pre'].map((s) => getComputedStyle(document.querySelector(s)).color));
  expect(word !== text, 'the code has no colours');
  expect(!failed.length, failed.join(', '));
  await browser.close();
}
main(process.argv[2]).catch((e) => { console.log(`error: ${e.message}`); process.exit(1); });
