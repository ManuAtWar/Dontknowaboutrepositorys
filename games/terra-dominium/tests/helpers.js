// Shared browser helpers for the Terra Dominium tests (Node 22 node:test + Playwright).
const path = require('node:path');
const fs = require('node:fs');
const { pathToFileURL } = require('node:url');
const { afterEach } = require('node:test');
const { chromium } = require('playwright');

// Browsers still open after a test (e.g. it failed before g.close()) are closed here,
// otherwise the test process never exits.
const open = new Set();
afterEach(async () => {
  for (const b of open) await b.close().catch(() => {});
  open.clear();
});

const GAME = pathToFileURL(path.resolve(__dirname, '..', 'terra-dominium.html')).href;
const VENDOR = path.join(__dirname, 'vendor');
const js = file => ({ body: fs.readFileSync(path.join(VENDOR, file)), contentType: 'application/javascript' });

async function openGame({ width = 1280, height = 800, cfg = null, save = null } = {}) {
  const browser = await chromium.launch();
  open.add(browser);
  const page = await browser.newPage({ viewport: { width, height } });
  await page.route('**/d3.min.js', r => r.fulfill(js('d3.min.js')));
  await page.route('**/topojson-client.min.js', r => r.fulfill(js('topojson-client.min.js')));
  await page.route('**/fonts.googleapis.com/**', r => r.abort());
  await page.route('**/fonts.gstatic.com/**', r => r.abort());
  // Seed settings and save game on the first load only, so a reload keeps the game's own state.
  await page.addInitScript(({ cfg, save }) => {
    try {
      if (sessionStorage.getItem('td-test-seeded')) return;
      sessionStorage.setItem('td-test-seeded', '1');
      if (cfg) localStorage.setItem('td-cfg', JSON.stringify(cfg));
      if (save) localStorage.setItem('terra-dominium-v2', JSON.stringify(save));
    } catch (e) { /* storage unavailable */ }
  }, { cfg, save });
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errors.push('console: ' + m.text()); });
  await page.goto(GAME);
  await page.waitForFunction(() => window.__td);
  return { browser, page, errors, close: () => { open.delete(browser); return browser.close(); } };
}

async function startAs(page, countryName) {
  await page.evaluate(n => window.__td.startGame(window.__td.idx(n)), countryName);
  await page.waitForTimeout(1200);
  await page.evaluate(() => { const m = document.querySelector('#modal'); if (m && !m.hidden) m.hidden = true; });
}

async function waitFor(page, fn, timeout = 8000) {
  const h = await page.waitForFunction(fn, null, { timeout, polling: 100 });
  return h.jsonValue();
}

module.exports = { openGame, startAs, waitFor };
