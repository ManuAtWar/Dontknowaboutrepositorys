// Shared browser helpers for the Terra Dominium tests (Node 22 node:test + Playwright).
const path = require('node:path');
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

// seed: Math.random in the page is replaced by a seeded generator (mulberry32), so world history and battles repeat
// dpr: device pixel ratio of the page (phones are 2-3)
async function openGame({ width = 1280, height = 800, cfg = null, save = null, seed = 1, dpr = 1 } = {}) {
  const browser = await chromium.launch();
  open.add(browser);
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: dpr });
  await page.route('**/fonts.googleapis.com/**', r => r.abort());
  await page.route('**/fonts.gstatic.com/**', r => r.abort());
  // Seed settings and save game on the first load only, so a reload keeps the game's own state.
  await page.addInitScript(s => {
    let a = s | 0;
    Math.random = () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  }, seed);
  await page.addInitScript(({ cfg, save }) => {
    try {
      if (sessionStorage.getItem('td-test-seeded')) return;
      sessionStorage.setItem('td-test-seeded', '1');
      if (cfg) localStorage.setItem('td-cfg', JSON.stringify(cfg));
      if (save) localStorage.setItem('terra-dominium-v3', JSON.stringify(save));
    } catch (e) { /* storage unavailable */ }
  }, { cfg, save });
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errors.push('console: ' + m.text()); });
  await page.goto(GAME);
  await page.waitForFunction(() => window.__td);
  return { browser, page, errors, close: () => { open.delete(browser); return browser.close(); } };
}

// history: false starts in a pristine world (no warm-up wars), for tests that rely on the original borders
async function startAs(page, countryName, { history = true } = {}) {
  await page.evaluate(([n, h]) => window.__td.startGame(window.__td.idx(n), h), [countryName, history]);
  await page.waitForTimeout(1200);
  await page.evaluate(() => { const m = document.querySelector('#modal'); if (m && !m.hidden) m.hidden = true; });
}

async function waitFor(page, fn, timeout = 8000) {
  const h = await page.waitForFunction(fn, null, { timeout, polling: 100 });
  return h.jsonValue();
}

module.exports = { openGame, startAs, waitFor };
