# Terra Dominium Einfach-Modus Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Terra Dominium bekommt eine einfache Standardansicht (ein Angriffsknopf mit Ampel, 3 Angriffsstufen, schlanke Leisten mit unterer Navigation, kürzeres Länderfenster, Einkaufspakete mit Auto-Nachrüsten, geführte erste Runde) und behält die heutige Ansicht vollständig als Profi-Modus.

**Architecture:** Alles bleibt in der einen HTML-Datei des Artifacts. `CFG.ui` steuert über `data-ui` am `<html>`-Element (CSS) und über Render-Zweige (`renderPanel`, `showForces`, `afterStart`), welche Darstellung erscheint; Spiellogik (`battle`, `launch`, `startTactical`, `endTurn`, Spielstand) wird nur wiederverwendet. Neue reine Funktionen hängen für Tests an `window.__td.ui`.

**Tech Stack:** HTML/CSS/JS ohne Build; d3 7.8.5 und topojson-client 3.1.0 per CDN; Tests mit Node 22 `node:test` + `assert` und dem vorinstallierten Playwright/Chromium (`require('playwright')`).

**Spec:** `docs/superpowers/specs/2026-12-03-terra-dominium-einfach-modus-design.md`

## Global Constraints

- Spieldatei: `games/terra-dominium/terra-dominium.html`; eine Datei; beginnt mit `<title>Terra Dominium</title>` wie veröffentlicht; keine neuen Bibliotheken.
- Alle sichtbaren Texte auf Deutsch.
- Spielstand-Schlüssel `terra-dominium-v2` und `S.v === 2` bleiben. Neue, optionale Felder: `S.tut` (`1|2|3|4|'done'`), `S.tutTarget` (Länderindex oder `null`), `S.autoBuy` (Boolean). Fehlt ein Feld, gilt `'done'` / `null` / `false`.
- Einstellungen: `CFG.ui` `'simple'|'pro'`, Standard `'simple'`; `CFG.battle` `'ask'|'watch'|'quick'`, Standard `'ask'`; `CFG.v` bleibt `4`.
- Profi-Modus = heutige Oberfläche. Einzige Änderung in beiden Modi: „⚔ 3D-Schlacht“ heißt „⚔ Schlacht ansehen“.
- Stufen (Heer/Luftwaffe/Marine in %): Vorsichtig 35/40/40, Normal 60/70/70, Alles rein 100/100/100.
- Ampel aus `oddsLabel(ratio, kind)[1]`: 4 oder 3 → `'g'` „gute Chancen“; 2 → `'y'` „knapp“; 1 oder Seeschlacht verloren (`rep.repulsed`) → `'r'` „riskant“. Farben: g `#4cc38a`, y `#f2d14b`, r `#ef5a4c`.
- Paketwert: `Number(Math.max(0.3, income() * 0.25).toPrecision(2))` Mrd $; mindestens 1 Haupteinheit; Bomber, Flugzeugträger und Zerstörer nur im Profi-Einkauf.
- Auto-Nachrüsten: am Rundenende direkt nach `S.money += inc` 50 % des Geldes; 30 % Infanterie, 35 % Panzer, 25 % Luftwaffe, 10 % Marine; ohne Küstenland geht der Marine-Anteil an Panzer.
- Handy: Länderfenster höchstens 45 % der Bildschirmhöhe; Nachrichtenstreifen im Einfach-Modus höchstens 2 Meldungen.
- Muss bei 390×844 und 1280×800 funktionieren, ohne waagerechtes Scrollen.
- Testlauf: `node --test games/terra-dominium/tests/*.test.js` aus dem Repo-Wurzelverzeichnis.

## Review Focus

1. Riesiges Budget (USA, ~83 Mrd $/Monat): Paketkarten zeigen sechsstellige Stückzahlen, am Handy ohne Überlauf → Test in Task 6.
2. Winziges Budget (Costa Rica, 0,05 Mrd $ Kasse): Pakete zu teuer → alle Kaufknöpfe deaktiviert, kein Fehler → Test in Task 6.
3. Kein schlagbarer Gegner (Costa Rica nur rot; Island nur Seeweg mit verlorener Seeschlacht): Führung beginnt bei Schritt 4 mit „zu schwach“-Hinweis → Test in Task 7.
4. Keine Luftwaffe (Costa Rica): „Nur Luftschlag“ zeigt die bestehende Meldung „Keine einsatzbereiten Einheiten…“ statt eines Fehlers → Test in Task 4.
5. Moduswechsel bei offenem Länderfenster und Angriff während der KI-Runde: Fenster rendert sofort im neuen Modus; Angriffsknopf ist während `busy` deaktiviert → Tests in Task 4 und Task 5.

---

### Task 1: Spiel ins Repo, Test-Gerüst, „Schlacht ansehen“

**Files:**
- Create: `games/terra-dominium/terra-dominium.html` (Kopie der veröffentlichten Version 7: Scratchpad `td/terra.html`)
- Create: `games/terra-dominium/tests/vendor/d3.min.js`, `games/terra-dominium/tests/vendor/topojson-client.min.js`
- Create: `games/terra-dominium/tests/helpers.js`
- Create: `games/terra-dominium/tests/baseline.test.js`
- Modify: `terra-dominium.html` – Knopftexte in `renderPanel` (`data-act="tac"`) und `openAttack` (`#atkTac`); Debug-Hook `window.__td` am Dateiende

**Interfaces:**
- Produces (`helpers.js`, CommonJS):
  - `openGame({ width = 1280, height = 800, cfg = null, save = null } = {}) -> Promise<{ browser, page, errors: string[], close: () => Promise<void> }>`
  - `startAs(page, countryName) -> Promise<void>`
  - `waitFor(page, fn, timeout = 8000) -> Promise<any>` – wertet `fn` im Browser alle 100 ms aus, bis das Ergebnis truthy ist; wirft nach `timeout`.
- Produces (`window.__td`, zusätzlich zu den heutigen Feldern): `startGame`, `select`, `showForces`, `showLog`, `showSettings`, `startTactical`, `launch`, `get CFG()`.

- [ ] **Step 1: Dateien anlegen**

```bash
SP=/tmp/claude-0/-home-user-Dontknowaboutrepositorys/148a6500-bf24-5bac-a475-bcdd3aa910d5/scratchpad/td
mkdir -p games/terra-dominium/tests/vendor
cp $SP/terra.html games/terra-dominium/terra-dominium.html
cp $SP/vend/d3-7.8.5/dist/d3.min.js games/terra-dominium/tests/vendor/d3.min.js
cp $SP/vend/topojson-client-3.1.0/dist/topojson-client.min.js games/terra-dominium/tests/vendor/topojson-client.min.js
```

- [ ] **Step 2: `helpers.js` schreiben**

`openGame` startet Chromium, leitet `**/d3.min.js` und `**/topojson-client.min.js` auf die Vendor-Dateien um, bricht `**/fonts.googleapis.com/**` und `**/fonts.gstatic.com/**` ab und lädt `file://…/terra-dominium.html`. `cfg`/`save` werden per `page.addInitScript` als `td-cfg` bzw. `terra-dominium-v2` (JSON) in `localStorage` geschrieben, nur beim ersten Laden (Merker in `sessionStorage`), damit ein späteres Neuladen den Spielstand behält. `errors` sammelt `pageerror`-Meldungen und `console`-Fehler außer `/Failed to load resource/`. Danach wird auf `window.__td` gewartet. `startAs` ruft `__td.startGame(__td.idx(name))`, wartet 1200 ms und blendet ein offenes Einführungsfenster aus (`#modal` → `hidden = true`); ein späteres Coach-Overlay `#coach` bleibt unberührt.

- [ ] **Step 3: Failing test schreiben (`baseline.test.js`)**

```js
const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

test('Spiel startet ohne Fehler', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await startAs(g.page, 'Deutschland');
  const [p, de] = await g.page.evaluate(() => [__td.S.P, __td.idx('Deutschland')]);
  assert.equal(p, de);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Schlacht-Knopf heißt „Schlacht ansehen“', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  const panel = await g.page.locator('#panel').innerText();
  assert.match(panel, /Schlacht ansehen/);
  assert.doesNotMatch(panel, /3D/);
  await g.page.click('#panel [data-act="invade"]');
  const modal = await g.page.locator('#modal').innerText();
  assert.match(modal, /Schlacht ansehen/);
  assert.doesNotMatch(modal, /3D/);
  await g.close();
});
```

- [ ] **Step 4: Test laufen lassen, er muss scheitern**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: „Spiel startet ohne Fehler“ PASS; „Schlacht-Knopf…“ FAIL (`__td.select` fehlt bzw. Text „3D-Schlacht“).

- [ ] **Step 5: Umbenennen und Hook erweitern**

Beide Vorkommen von `⚔ 3D-Schlacht` → `⚔ Schlacht ansehen`; `window.__td` um die oben genannten Felder ergänzen.

- [ ] **Step 6: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: 2 Tests PASS.

- [ ] **Step 7: Commit**

```bash
git add games/terra-dominium
git commit -m "Add Terra Dominium source and browser test harness; rename battle button"
```

---

### Task 2: Schalter Einfach/Profi, Schlacht-Einstellung, Ton im Menü

**Files:**
- Modify: `terra-dominium.html` – `CFG_DEF`, Laden der Einstellungen, `applyCfg`, `showSettings`, Initialisierung am Dateiende (neben `--me`)
- Test: `games/terra-dominium/tests/settings.test.js`

**Interfaces:**
- Consumes: Task 1 `openGame`, `startAs`.
- Produces: `CFG.ui`, `CFG.battle`; `document.documentElement.dataset.ui` (`'simple'|'pro'`) jederzeit aktuell; Einstellungsknöpfe `[data-cfg="ui"][data-v="simple|pro"]`, `[data-cfg="battle"][data-v="ask|watch|quick"]`; Ton-Knopf `#cfgSnd` mit `aria-pressed`.

- [ ] **Step 1: Failing test schreiben**

```js
test('Standard ist Einfach', async () => {
  const g = await openGame();
  assert.equal(await g.page.evaluate(() => document.documentElement.dataset.ui), 'simple');
  assert.equal(await g.page.evaluate(() => __td.CFG.battle), 'ask');
  await g.close();
});
test('alte Einstellungen bleiben, neue Felder ergänzt', async () => {
  const g = await openGame({ cfg: { v: 4, tempo: 'fast' } });
  assert.deepEqual(await g.page.evaluate(() => [__td.CFG.ui, __td.CFG.tempo]), ['simple', 'fast']);
  await g.close();
});
test('ungültige Werte fallen auf Standard zurück', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'quatsch', battle: 'x' } });
  assert.deepEqual(await g.page.evaluate(() => [__td.CFG.ui, __td.CFG.battle]), ['simple', 'ask']);
  await g.close();
});
test('Umschalten auf Profi und Schlacht-Einstellung werden gespeichert', async () => {
  const g = await openGame();
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.showSettings());
  await g.page.click('[data-cfg="ui"][data-v="pro"]');
  await g.page.click('[data-cfg="battle"][data-v="quick"]');
  const cfg = await g.page.evaluate(() => JSON.parse(localStorage.getItem('td-cfg')));
  assert.equal(cfg.ui, 'pro'); assert.equal(cfg.battle, 'quick');
  assert.equal(await g.page.evaluate(() => document.documentElement.dataset.ui), 'pro');
  await g.close();
});
test('Ton lässt sich im Menü ausschalten', async () => {
  const g = await openGame();
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.showSettings());
  await g.page.click('#cfgSnd');
  assert.equal(await g.page.getAttribute('#cfgSnd', 'aria-pressed'), 'false');
  assert.equal(await g.page.evaluate(() => localStorage.getItem('td-sound')), 'off');
  await g.close();
});
```

- [ ] **Step 2: Test laufen lassen, er muss scheitern**

Run: `node --test games/terra-dominium/tests/settings.test.js`
Expected: FAIL (`dataset.ui` undefined, Knöpfe fehlen).

- [ ] **Step 3: Implementieren**

`CFG_DEF` um `ui: 'simple', battle: 'ask'` ergänzen; nach dem Laden ungültige Werte auf den Standard setzen. `applyCfg()` (ruft bei laufendem Spiel schon `renderAll()`, also auch das Länderfenster) und die Initialisierung setzen `document.documentElement.dataset.ui = CFG.ui`; „Zurücksetzen“ (`#cfgReset`) setzt damit auch `ui` und `battle` zurück. `showSettings()` bekommt ganz oben die Abschnitte „Ansicht“ (`opt('ui','simple','Einfach')`, `opt('ui','pro','Profi')`), „Schlachten“ (`opt('battle','ask','Jedes Mal fragen')`, `opt('battle','watch','Immer ansehen')`, `opt('battle','quick','Sofort auswerten')`) und „Ton“ mit `#cfgSnd` („Ton an“/„Ton aus“), der dasselbe tut wie `#sndBtn` (Umschalten von `soundOn`, `localStorage 'td-sound'`, `syncSnd()`).

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS.

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add simple/pro view switch, battle preference and sound toggle to settings"
```

---

### Task 3: Stufen, Ampel und Ampel-Umrandung auf der Karte

**Files:**
- Modify: `terra-dominium.html` – `quickCommit` (neuer Parameter), neuer Block direkt nach `oddsLabel`, `computeAttackable`, Zielumrandung in `drawBase` (Abschnitt `// targets` und `// tiny states`), `window.__td.ui`
- Test: `games/terra-dominium/tests/odds.test.js`

**Interfaces:**
- Consumes: Task 2 `CFG.ui`.
- Produces:
  - `const STAGES = { careful: { land: 35, air: 40, sea: 40, label: 'Vorsichtig' }, normal: { land: 60, air: 70, sea: 70, label: 'Normal' }, all: { land: 100, air: 100, sea: 100, label: 'Alles rein' } }`
  - `stageOf(prefs) -> 'careful'|'normal'|'all'|null` (alle drei Werte müssen passen)
  - `setStage(key) -> void` – setzt `S.prefs` auf land/air/sea der Stufe, `save()`, `renderAll()`
  - `ampel(rep, kind) -> { cls: 'g'|'y'|'r', word: 'gute Chancen'|'knapp'|'riskant' }`
  - `estimate(t, stageKey = null) -> null | { rep, rtype, cls, word, share, gain }` – `null` für eigenes oder unerreichbares Land; Einsatz über `quickCommit('invade', rtype, stageKey ? STAGES[stageKey] : S.prefs)`; `share` = Landphase `a / (a + d)` (0 bei `repulsed`); `gain` = `rep.gain`
  - `quickCommit(kind, rtype, prefs = S.prefs)` (bisheriges Verhalten unverändert, wenn `prefs` fehlt)
  - `AMPEL_COL = { g: '#4cc38a', y: '#f2d14b', r: '#ef5a4c' }`
  - `oddsCache: Map<number, 'g'|'y'|'r'>` – in `computeAttackable()` für alle Länder in `attackable ∪ seaOnly` mit `estimate(t)` befüllt
  - `window.__td.ui = { STAGES, stageOf, setStage, ampel, estimate, mapOdds: () => Object.fromEntries(oddsCache) }` (spätere Tasks ergänzen Felder)

- [ ] **Step 1: Failing test schreiben**

```js
test('stageOf erkennt die drei Stufen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => [
    { land: 60, air: 70, sea: 70 }, { land: 35, air: 40, sea: 40 }, { land: 100, air: 100, sea: 100 }, { land: 50, air: 70, sea: 70 },
  ].map(p => __td.ui.stageOf(p)));
  assert.deepEqual(r, ['normal', 'careful', 'all', null]);
  await g.close();
});
test('Ampel für Deutschland in Runde 1', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => {
    const e = n => __td.ui.estimate(__td.idx(n), 'normal');
    return { pl: e('Polen'), lu: e('Luxemburg'), ch: e('Schweiz'), de: e('Deutschland'), au: e('Australien') };
  });
  assert.equal(r.pl.cls, 'r'); assert.equal(r.pl.word, 'riskant');
  assert.ok(r.pl.share > 0 && r.pl.share < 0.5);
  assert.equal(r.lu.cls, 'g'); assert.ok(r.lu.share > 0.9);
  assert.equal(r.ch.cls, 'y');
  assert.equal(r.de, null); assert.equal(r.au, null);
  await g.close();
});
test('setStage speichert die Stufe', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.ui.setStage('all'));
  const saved = await g.page.evaluate(() => JSON.parse(localStorage.getItem('terra-dominium-v2')).prefs);
  assert.deepEqual(saved, { land: 100, air: 100, sea: 100 });
  await g.close();
});
test('Kartenampel für alle Ziele', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const m = await g.page.evaluate(() => {
    const o = __td.ui.mapOdds(), reach = __td.C.map((_, t) => t).filter(t => __td.ui.estimate(t));
    return { o, reach, pl: __td.idx('Polen'), no: __td.idx('Norwegen'), cz: __td.idx('Tschechien') };
  });
  assert.equal(m.o[m.pl], 'r'); assert.equal(m.o[m.no], 'r'); assert.equal(m.o[m.cz], 'g');
  assert.deepEqual(Object.keys(m.o).map(Number).sort((a, b) => a - b), m.reach);
  await g.close();
});
```

- [ ] **Step 2: Test laufen lassen, er muss scheitern**

Run: `node --test games/terra-dominium/tests/odds.test.js`
Expected: FAIL (`__td.ui` undefined).

- [ ] **Step 3: Implementieren**

Block nach `oddsLabel` mit den Funktionen aus „Produces“. In `drawBase` im Abschnitt `// targets`: bei `CFG.ui === 'simple'` jede Zielumrandung in `AMPEL_COL[oddsCache.get(f.id)]` zeichnen (Strichmuster wie bisher: Seeweg gepunktet, Land gestrichelt); dasselbe für die Umrandung der Kleinstaaten in `// tiny states`. Profi-Modus unverändert.

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS.

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add attack stages, traffic-light odds and colored target outlines"
```

---

### Task 4: Einfaches Länderfenster und Angriffsablauf

**Files:**
- Modify: `terra-dominium.html` – `renderPanel` (gemeinsame Teile auslagern, Einfach-Zweig), Klick-Handler von `#panel`, neue Funktionen nach `launch`, CSS für `.sp-*` und `.amp-*`
- Test: `games/terra-dominium/tests/panel.test.js`

**Interfaces:**
- Consumes: Task 3 `STAGES`, `stageOf`, `setStage`, `estimate`, `ampel`, `AMPEL_COL`, `quickCommit`; bestehende `launch`, `startTactical`, `airStrike`, `route`, `airRange`, `nearestOwn`, `fortCost`.
- Produces:
  - `panelDossierHtml(i) -> string` – heutige Kennzahlen, Streitkräfte, Technologie, Tabelle, Waffensysteme (Markup unverändert; Profi-Fenster nutzt sie in gleicher Reihenfolge)
  - `panelFortsHtml(i) -> string` – heutiger Abschnitt „Verteidigung“
  - `renderPanelSimple(i) -> void`
  - `attackNow(t) -> void` – Einsatz `quickCommit('invade', r.type)`; `CFG.battle` `'watch'` → `startTactical`, `'quick'` → `launch`, `'ask'` → Auswahlfenster
  - DOM (Einfach): Kopf wie heute (Schließen-Knopf, Name, Plaketten mit Rang und Befestigungen); `#panel .sp-vs > i` (Breite in %), `#panel .sp-stages button[data-stage]` mit `aria-pressed`, `#panel button.sp-attack[data-act="attack"]` mit Klasse `amp-g|amp-y|amp-r`, `#panel details.sp-more` mit `[data-act="airquick"]`, `[data-act="invade"]` und Dossier; eigenes Land: Kopf, die drei Stärke-Kästchen `powerBox(pool.m, pool.t)`, `[data-act="army"]`, die Befestigungsknöpfe `[data-act="fort"]`, Rest in `details.sp-more`; Auswahlfenster: `#chWatch`, `#chQuick`, `#chRemember`
- Texte: Angriffsknopf `Angreifen · ${word}`; darunter `+${pct(gain)} Fortschritt`; Balken beschriftet `Du` und Ländername; Stufenknöpfe `STAGES[k].label`; Aufklapper `Mehr`; `Nur Luftschlag · ${luftWort}`; `Genau planen`; eigenes Land `Armee verstärken`; Auswahlfenster: Überschrift `Angriff auf ${name}`, Knöpfe `⚔ Schlacht ansehen` und `Sofort auswerten`, Häkchen `Nicht mehr fragen`. Unerreichbare Länder: heutige Hinweise („Binnenland…“, „Außer Reichweite…“).
- Verhalten: Angriffs- und Luftschlag-Knöpfe deaktiviert bei `busy || S.over`; „Nur Luftschlag“ zusätzlich deaktiviert außerhalb der Luftreichweite (heutige Regel `md > ar`) mit heutigem Hinweis; Luftschlag startet sofort mit `launch(t, 'air', r.type, quickCommit('air'))`.

- [ ] **Step 1: Failing tests schreiben**

```js
// Helper im Test: const panelOf = (page, name) => page.evaluate(n => __td.select(__td.idx(n)), name);
test('Polen: rote Ampel, Stufe Normal, Details zu', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  assert.ok(await g.page.locator('#panel .sp-attack.amp-r').isVisible());
  assert.match(await g.page.locator('#panel .sp-attack').innerText(), /riskant/);
  assert.equal(await g.page.getAttribute('#panel [data-stage="normal"]', 'aria-pressed'), 'true');
  const w = await g.page.evaluate(() => parseFloat(document.querySelector('#panel .sp-vs > i').style.width));
  assert.ok(w > 0 && w < 50);
  const d = await g.page.evaluate(() => { const el = document.querySelector('#panel details.sp-more'); return [el.open, el.textContent.includes('Kampfpanzer')]; });
  assert.deepEqual(d, [false, true]);
  await g.close();
});
test('Stufe Alles rein', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel [data-stage="all"]');
  assert.equal(await g.page.evaluate(() => __td.S.prefs.land), 100);
  assert.equal(await g.page.getAttribute('#panel [data-stage="all"]', 'aria-pressed'), 'true');
  await g.close();
});
test('Eigene Werte: keine Stufe markiert', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.S.prefs = { land: 50, air: 70, sea: 70 }; __td.select(__td.idx('Polen')); });
  assert.equal(await g.page.locator('#panel .sp-stages [aria-pressed="true"]').count(), 0);
  await g.close();
});
test('Angriff sofort auswerten', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'quick' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  await waitFor(g.page, () => __td.S.log[0].text.includes('Polen'));
  assert.equal(await g.page.evaluate(() => document.querySelector('#battle').hidden), true);
  await g.close();
});
test('Angriff ansehen', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'watch' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  assert.equal(await g.page.evaluate(() => document.querySelector('#battle').hidden), false);
  await g.close();
});
test('Nachfragen und „Nicht mehr fragen“', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  assert.ok(await g.page.locator('#chWatch').isVisible());
  await g.page.check('#chRemember'); await g.page.click('#chQuick');
  assert.equal(await g.page.evaluate(() => JSON.parse(localStorage.getItem('td-cfg')).battle), 'quick');
  await waitFor(g.page, () => __td.S.log[0].text.includes('Polen'));
  await g.close();
});
test('Nur Luftschlag', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel details.sp-more > summary'); await g.page.click('#panel [data-act="airquick"]');
  await waitFor(g.page, () => __td.S.log[0].text.startsWith('Luftschlag auf Polen'));
  await g.close();
});
test('Eigenes Land: Armee verstärken und 3 Befestigungen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Deutschland');
  assert.equal(await g.page.locator('#panel [data-act="army"]').count(), 1);
  assert.equal(await g.page.locator('#panel [data-act="fort"]').count(), 3);
  await g.close();
});
test('Profi-Fenster unverändert', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  for (const a of ['quick', 'tac', 'invade', 'air']) assert.equal(await g.page.locator(`#panel [data-act="${a}"]`).count(), 1);
  assert.equal(await g.page.locator('#panel .sp-attack').count(), 0);
  await g.close();
});
test('Ohne Luftwaffe: Luftschlag meldet fehlende Einheiten', async () => {
  const g = await openGame(); await startAs(g.page, 'Costa Rica'); await panelOf(g.page, 'Nicaragua');
  await g.page.click('#panel details.sp-more > summary'); await g.page.click('#panel [data-act="airquick"]');
  assert.match(await g.page.locator('#ticker').innerText(), /Keine einsatzbereiten Einheiten/);
  assert.deepEqual(g.errors, []);
  await g.close();
});
test('Während der KI-Runde ist Angreifen gesperrt', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.endTurn(); __td.select(__td.idx('Polen')); });
  assert.equal(await g.page.evaluate(() => __td.busy), true);
  assert.equal(await g.page.locator('#panel .sp-attack').isDisabled(), true);
  await g.close();
});
```

- [ ] **Step 2: Tests laufen lassen, sie müssen scheitern**

Run: `node --test games/terra-dominium/tests/panel.test.js`
Expected: FAIL (keine `.sp-attack`).

- [ ] **Step 3: Implementieren**

`renderPanel` direkt nach `const i = sel; if (i == null || !S) return;`: bei `CFG.ui === 'simple'` → `renderPanelSimple(i)` und zurück; den Kopf (Plaketten) teilen sich beide Zweige. Profi-Zweig nutzt die ausgelagerten `panelDossierHtml`/`panelFortsHtml`, sichtbar unverändert. Panel-Klick-Handler: `attack` → `attackNow(sel)`, `airquick` → Luftschlag, `army` → `showForces()`, `[data-stage]` → `setStage(key)`. Auswahlfenster über `openModal`; bei angehaktem `#chRemember` `CFG.battle` setzen und `saveCfg()`.

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS.

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add simple country panel with one attack button and battle choice"
```

---

### Task 5: Schlanke Leisten, untere Navigation, aufgeräumte Karte

**Files:**
- Modify: `terra-dominium.html` – Markup von `#hud`, `#powers`, `#legend`, `#zoomctl`; neues `<nav id="bnav">` vor `#start`; CSS; `renderHud`, `ticker`, `renderPowers` (Markup in `powersHtml()` auslagern), `showLog`, `showStart`/`afterStart` (Sichtbarkeit der Navigation)
- Test: `games/terra-dominium/tests/hud.test.js`

**Interfaces:**
- Consumes: Task 2 `dataset.ui`; Task 4 Länderfenster.
- Produces:
  - Klassen `.pro-only` (im Einfach-Modus `display: none`) und `.simple-only` (im Profi-Modus `display: none`)
  - HUD: die fünf `.stat`-Kästen in `#hud` bekommen zusätzlich die Klassen `st-money`, `st-income`, `st-lands`, `st-pop`, `st-rival`; `#hudName` wird am Handy nicht mehr abgeschnitten; im Einfach-Modus nur `st-money` (mit `#hudMoneyInc` = `(+${money(income())})`), `st-lands` und `#btnEnd`; `#btnForces`, `#btnLog`, `#btnCfg`, `#powers`, `#zoomctl`, `#legend` sind `.pro-only`
  - `<nav id="bnav" class="simple-only" aria-label="Hauptmenü">` mit `button[data-nav="map"]` „Karte“ (`select(null); zoomTo(S.P, 4)`), `[data-nav="army"]` „Armee“ (`showForces()`), `[data-nav="log"]` „Bericht“ (`showLog()`), `[data-nav="menu"]` „Menü“ (`showSettings()`); `bnav.hidden` solange kein Spiel läuft oder der Startbildschirm offen ist; Handy: unten über die ganze Breite inkl. `env(safe-area-inset-bottom)`; ab 861 px: mittig schwebend, max. 440 px breit
  - Handy (≤ 860 px) im Einfach-Modus: `#panel` `max-height: 45%`, unterer Rand über der Navigation
  - `powersHtml() -> string`; `showLog()` zeigt im Einfach-Modus die Rangliste über dem Tagebuch
  - `ticker`: im Einfach-Modus höchstens 2 Meldungen
  - `window.__td.ui.ticker = ticker`

- [ ] **Step 1: Failing tests schreiben**

```js
const shown = (page, sel) => page.evaluate(s => { const el = document.querySelector(s); return !!el && getComputedStyle(el).display !== 'none' && !el.hidden; }, sel);
test('Einfach: schlanke Leiste und Navigation', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  for (const s of ['.st-income', '.st-pop', '.st-rival', '#btnForces', '#btnLog', '#btnCfg', '#powers', '#zoomctl', '#legend']) assert.equal(await shown(g.page, s), false, s);
  assert.equal(await shown(g.page, '#bnav'), true);
  assert.equal(await g.page.locator('#bnav [data-nav]').count(), 4);
  assert.match(await g.page.locator('#hudMoneyInc').innerText(), /^\(\+/);
  await g.close();
});
test('Navigationsknöpfe', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.click('#bnav [data-nav="army"]'); assert.equal(await g.page.evaluate(() => document.querySelector('#modal').hidden), false);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.click('#bnav [data-nav="log"]'); const t = await g.page.locator('#modal').innerText();
  assert.match(t, /Weltmächte/); assert.match(t, /Lagebericht/);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.click('#bnav [data-nav="menu"]'); assert.match(await g.page.locator('#modal').innerText(), /Spieleinstellungen/);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  await g.page.click('#bnav [data-nav="map"]');
  assert.equal(await g.page.evaluate(() => document.querySelector('#panel').classList.contains('open')), false);
  await g.close();
});
test('Handy: Name ganz sichtbar, Länderfenster lässt Karte frei', async () => {
  const g = await openGame({ width: 390, height: 844 }); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.idx('Polen'))); await g.page.waitForTimeout(400);
  const r = await g.page.evaluate(() => { const p = document.querySelector('#panel').getBoundingClientRect(), n = document.querySelector('#bnav').getBoundingClientRect(), nm = document.querySelector('#hudName'); return { h: p.height, pb: p.bottom, nt: n.top, sw: document.documentElement.scrollWidth, cut: nm.scrollWidth - nm.clientWidth }; });
  assert.ok(r.h <= 0.45 * 844 + 1); assert.ok(r.pb <= r.nt + 1); assert.ok(r.sw <= 390); assert.ok(r.cut <= 1);
  await g.close();
});
test('Nachrichtenstreifen höchstens 2', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { for (let i = 0; i < 4; i++) __td.ui.ticker('info', 'Meldung ' + i); });
  assert.ok(await g.page.locator('#ticker > .tk').count() <= 2);
  await g.close();
});
test('Profi: alte Leiste, keine Navigation', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(g.page, 'Deutschland');
  assert.equal(await shown(g.page, '#bnav'), false);
  assert.equal(await shown(g.page, '.st-rival'), true);
  assert.equal(await shown(g.page, '#powers'), true);
  await g.close();
});
test('Moduswechsel bei offenem Länderfenster', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.select(__td.idx('Polen')); __td.showSettings(); });
  await g.page.click('[data-cfg="ui"][data-v="pro"]');
  assert.equal(await g.page.locator('#panel [data-act="quick"]').count(), 1);
  assert.equal(await shown(g.page, '#bnav'), false);
  await g.close();
});
test('Startbildschirm ohne Navigation', async () => {
  const g = await openGame();
  assert.equal(await shown(g.page, '#bnav'), false);
  await g.close();
});
```

- [ ] **Step 2: Tests laufen lassen, sie müssen scheitern**

Run: `node --test games/terra-dominium/tests/hud.test.js`
Expected: FAIL (`#bnav` fehlt).

- [ ] **Step 3: Implementieren** (siehe „Produces“)

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS.

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add slim top bar, bottom navigation and tidier map in simple mode"
```

---

### Task 6: Einkauf in Paketen und automatisch nachrüsten

**Files:**
- Modify: `terra-dominium.html` – neuer Block vor `showForces`; `showForces(pro = false)` verzweigt; `endTurn` direkt nach `const inc = income(); S.money += inc;`; CSS für `.pk`
- Test: `games/terra-dominium/tests/shop.test.js`

**Interfaces:**
- Consumes: Task 5 `#bnav [data-nav="army"]`; bestehende `U`, `S.queue`, `income`, `terrOf`, `COAST`, `fmtUnit`, `money`.
- Produces:
  - `const PKG = { inf: { n: 'Infanterie', mix: { sol: 1 }, main: 'sol' }, armor: { n: 'Panzer', mix: { tank: 0.45, afv: 0.35, art: 0.10, mlrs: 0.10 }, main: 'tank' }, air: { n: 'Luftwaffe', mix: { ftr: 0.70, heli: 0.30 }, main: 'ftr' }, navy: { n: 'Marine', mix: { amph: 0.35, ff: 0.35, cor: 0.15, ss: 0.15 }, main: 'ff' } }`
  - `pkgValue() -> number` (Mrd $, siehe Global Constraints)
  - `pkgContents(kind, value) -> { [unitKey]: number }` – je Einheit `Math.floor(value * share / U[k].cost + 1e-9)`; bei `sol` auf 0,1 (= 100 Soldaten) abrunden; Haupteinheit mindestens 1; Einheiten mit 0 weglassen
  - `pkgCost(contents) -> number` – Summe `n * U[k].cost`
  - `hasCoast() -> boolean` – `terrOf(S.P).some(t => COAST[t])`
  - `buyPkg(kind, times = 1) -> boolean` – `false` bei `navy` ohne Küste oder zu wenig Geld; sonst Geld abziehen, in `S.queue` zusammenführen, `save()`, `renderHud()`
  - `autoRestock() -> null | { cost: number, text: string }` – `null` wenn `!S.autoBuy` oder nichts bezahlbar; Text = `${fmtUnit(k, n)} ${U[k].n}` mit `, ` verbunden
  - `showForces(pro = false)`; Einfach-Einkauf: `#autoBuy[aria-pressed]` („Automatisch nachrüsten“ + Zustand „an“/„aus“, Hinweis „Gibt jede Runde die Hälfte deines Geldes ausgewogen aus.“), 4 Karten `.pk[data-pk="inf|armor|air|navy"]` mit Inhalt, Preis und `button[data-pk-buy][data-times="1"]` „Kaufen“ / `[data-times="5"]` „5×“ (deaktiviert mit `title="Zu wenig Geld"`; Marine ohne Küste deaktiviert mit Hinweis „Nur mit Küstenland“), Zeile „Bestellt: …“ bei vollem `S.queue`, `#modBtn` wie heute, `details.sp-more` mit den `[data-econ]`-Knöpfen und `#proShop` „Einzeln einkaufen (Profi)“ → `showForces(true)`
  - `endTurn`: `const ar = autoRestock(); if (ar) events.push({ type: 'good', text: \`Automatisch nachgerüstet für ${money(ar.cost)}: ${ar.text}.\` });`
  - `window.__td.ui` += `PKG, pkgValue, pkgContents, pkgCost, buyPkg, autoRestock, hasCoast, income`

- [ ] **Step 1: Failing tests schreiben**

```js
test('Paketwert und Inhalt für Deutschland', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => { const u = __td.ui, v = u.pkgValue(); return { v, inf: u.pkgContents('inf', v), armor: u.pkgContents('armor', v), air: u.pkgContents('air', v), navy: u.pkgContents('navy', v) }; });
  assert.equal(r.v, 1.8);
  assert.deepEqual(r.inf, { sol: 30 });
  assert.deepEqual(r.armor, { tank: 90, afv: 157, art: 36, mlrs: 25 });
  assert.deepEqual(r.air, { ftr: 14, heli: 13 });
  assert.deepEqual(r.navy, { ff: 1 });
  await g.close();
});
test('Paket kaufen und zu wenig Geld', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => {
    const u = __td.ui, m0 = __td.S.money, ok = u.buyPkg('inf'), m1 = __td.S.money, q = JSON.stringify(__td.S.queue);
    __td.S.money = 0; const no = u.buyPkg('armor');
    return { spent: m0 - m1, ok, q, no, q2: JSON.stringify(__td.S.queue) };
  });
  assert.ok(r.ok); assert.ok(Math.abs(r.spent - 1.8) < 1e-9);
  assert.equal(r.q, '[{"k":"sol","n":30}]'); assert.equal(r.no, false); assert.equal(r.q2, r.q);
  await g.close();
});
test('Ohne Küste keine Marine', async () => {
  const g = await openGame(); await startAs(g.page, 'Österreich');
  const r = await g.page.evaluate(() => { const u = __td.ui; __td.S.money = 10; __td.S.autoBuy = true; const nav = u.buyPkg('navy'); const ar = u.autoRestock(); return { coast: u.hasCoast(), nav, ar, keys: __td.S.queue.map(o => o.k) }; });
  assert.equal(r.coast, false); assert.equal(r.nav, false); assert.ok(r.ar);
  assert.ok(!r.keys.some(k => ['amph', 'ff', 'cor', 'ss'].includes(k)));
  await g.close();
});
test('Automatisch nachrüsten: Bestellung am Rundenende, Lieferung in der nächsten Runde', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.S.autoBuy = true; __td.S.money = 10; __td.endTurn(); });
  await waitFor(g.page, () => !__td.busy, 30000);
  const r = await g.page.evaluate(() => ({ log: __td.S.log.some(e => e.text.startsWith('Automatisch nachgerüstet')), tank: __td.S.queue.some(o => o.k === 'tank') }));
  assert.ok(r.log); assert.ok(r.tank);
  await g.page.evaluate(() => __td.endTurn());
  await waitFor(g.page, () => !__td.busy, 30000);
  assert.ok(await g.page.evaluate(() => __td.S.log.some(e => e.text.startsWith('Lieferung:') && e.text.includes('Kampfpanzer'))));
  await g.close();
});
test('Einfach-Einkauf: 4 Karten, Kaufen legt Panzer in die Bestellung', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.click('#bnav [data-nav="army"]');
  assert.equal(await g.page.locator('#modal .pk').count(), 4);
  await g.page.click('#modal .pk[data-pk="armor"] [data-pk-buy][data-times="1"]');
  assert.ok(await g.page.evaluate(() => __td.S.queue.some(o => o.k === 'tank')));
  await g.close();
});
test('USA am Handy: kein Überlauf', async () => {
  const g = await openGame({ width: 390, height: 844 }); await startAs(g.page, 'USA');
  await g.page.click('#bnav [data-nav="army"]');
  assert.ok(await g.page.evaluate(() => { const s = document.querySelector('#modal .sheet'); return s.scrollWidth <= s.clientWidth + 1 && document.documentElement.scrollWidth <= 390; }));
  await g.close();
});
test('Costa Rica: Pakete zu teuer, Knöpfe aus', async () => {
  const g = await openGame(); await startAs(g.page, 'Costa Rica');
  await g.page.click('#bnav [data-nav="army"]');
  assert.equal(await g.page.locator('#modal [data-pk-buy]:disabled').count(), 8);
  assert.deepEqual(g.errors, []);
  await g.close();
});
test('Profi-Einkauf unverändert', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.showForces());
  assert.equal(await g.page.locator('#modal .srow [data-buy]').count(), 42);
  await g.close();
});
```

- [ ] **Step 2: Tests laufen lassen, sie müssen scheitern**

Run: `node --test games/terra-dominium/tests/shop.test.js`
Expected: FAIL (`pkgValue` undefined).

- [ ] **Step 3: Implementieren** (siehe „Produces“)

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS.

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add purchase packages and optional auto-restock"
```

---

### Task 7: Geführte erste Runde und fairer Startgegner

**Files:**
- Modify: `terra-dominium.html` – `startGame`, `afterStart`, `select`, `attackNow` (Task 4), Rückruf in `afterPlayerBattle` (`playInvasion(..., () => {…})`), Abschluss in `endTurn` (`afterFx(tEnd + 100, () => {…})`), neues Overlay `#coach` vor `#battle`, CSS
- Test: `games/terra-dominium/tests/tour.test.js`

**Interfaces:**
- Consumes: Task 3 `estimate`, `setStage`; Task 4 `.sp-attack`, `attackNow`; Task 5 `#bnav [data-nav="army"]`.
- Produces:
  - `recommendTarget() -> null | { t: number, stage: 'normal'|'all' }` – Kandidaten `attackable ∪ seaOnly`; Durchgang 1: Stufe `normal`, nur `cls === 'g'`, Land/Meerenge vor Seeweg, dann größte `C[t].pop`; Durchgang 2: dasselbe mit `all`; Durchgang 3: `cls === 'y'` mit bestem `rep.ratio` (erst `normal`, dann `all`; Land/Meerenge bevorzugt); sonst `null`
  - `tourStart() -> void` (nur neue Spiele im Einfach-Modus): setzt `S.tutTarget`, bei Stufe `all` `setStage('all')`, `S.tut = rec ? 1 : 4`, `save()`, `tourShow()`
  - `tourShow() -> void`: Schleier mit Aussparung und Sprechblase `.coach-bubble`; Anker: Schritt 1 Kartenpunkt `T.apply(MAIN[S.tutTarget].c)` plus Canvas-Versatz, Schritt 2 `#panel .sp-attack`, Schritt 3 `#btnEnd`, Schritt 4 `#bnav [data-nav="army"]`; Knöpfe `#coachSkip` „Überspringen“ (Schritte 1–3) und `#coachDone` „Verstanden“ (Schritt 4); `pointer-events: none` außer der Sprechblase; neu positionieren bei Zoom und Größenänderung
  - `tourOnEvent(ev: 'select'|'attack'|'battleDone'|'turnEnd', arg) -> void`: `select` mit `arg === S.tutTarget` bei Schritt 1 → 2; `attack` bei Schritt 2 → 3 und Overlay versteckt bis `battleDone`; `battleDone` bei Schritt 3 → zeigen; `turnEnd` bei Schritt 3 → 4; Fertig/Überspringen → `'done'`; nach jeder Änderung `save()`
  - `afterStart(fresh)`: im Einfach-Modus bei `fresh` kein Einführungsfenster und kein `select(S.P)` (Karte bleibt frei), stattdessen `tourStart()`; Schritt 1 richtet die Karte mit `zoomTo(S.tutTarget, 4, 900)` aus; beim Fortsetzen (`#resume`, `fresh` leer) mit einer Zahl in `S.tut` → `tourShow()`
  - Profi-Modus und alte Spielstände: `S.tut` nicht gesetzt oder `'done'` → kein Overlay; Profi-Neustart zeigt das heutige Einführungsfenster
- Texte: Schritt 1 `Tippe auf <b>${C[t].n}</b>. Grün umrandete Länder kannst du gut erobern, rot umrandete sind gefährlich.`; Schritt 2 `Drück auf <b>Angreifen</b>.` plus bei Stufe `all` ` Wir greifen mit voller Kraft an.`; Schritt 3 `Stark! Jetzt sind die anderen Mächte dran: <b>Runde beenden</b>.`; Schritt 4 mit Ziel `Unter <b>Armee</b> kaufst du Nachschub. Viel Erfolg!`, ohne Ziel `Deine Armee ist noch zu schwach für einen sicheren Angriff. Unter <b>Armee</b> kaufst du Nachschub.`
- `window.__td.ui` += `recommendTarget`

- [ ] **Step 1: Failing tests schreiben**

```js
const coachText = page => page.evaluate(() => { const c = document.querySelector('#coach'); return c && !c.hidden ? c.textContent : null; });
test('Deutschland: Niederlande empfohlen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => ({ tut: __td.S.tut, t: __td.S.tutTarget, nl: __td.idx('Niederlande') }));
  assert.equal(r.tut, 1); assert.equal(r.t, r.nl);
  assert.match(await coachText(g.page), /Niederlande/);
  await g.close();
});
test('Ganze Führung', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'quick' } }); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.S.tutTarget));
  assert.match(await coachText(g.page), /Angreifen/);
  await g.page.click('#panel .sp-attack');
  await waitFor(g.page, () => __td.S.tut === 3 && !document.querySelector('#coach').hidden, 15000);
  assert.match(await coachText(g.page), /Runde beenden/);
  await g.page.click('#btnEnd');
  await waitFor(g.page, () => __td.S.tut === 4 && !__td.busy, 30000);
  assert.match(await coachText(g.page), /Armee/);
  await g.page.click('#coachDone');
  assert.equal(await g.page.evaluate(() => __td.S.tut), 'done');
  assert.equal(await coachText(g.page), null);
  await g.close();
});
test('Österreich: Slowenien empfohlen', async () => {
  const g = await openGame(); await startAs(g.page, 'Österreich');
  assert.ok(await g.page.evaluate(() => __td.S.tutTarget === __td.idx('Slowenien')));
  await g.close();
});
test('Zu schwach: Costa Rica und Island starten bei Schritt 4', async () => {
  for (const n of ['Costa Rica', 'Island']) {
    const g = await openGame(); await startAs(g.page, n);
    assert.equal(await g.page.evaluate(() => __td.S.tut), 4);
    assert.match(await coachText(g.page), /zu schwach/);
    assert.deepEqual(g.errors, []);
    await g.close();
  }
});
test('Überspringen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.click('#coachSkip');
  assert.equal(await g.page.evaluate(() => __td.S.tut), 'done');
  await g.close();
});
test('Neu laden setzt die Führung fort', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume'); await g.page.waitForTimeout(800);
  assert.match(await coachText(g.page), /Niederlande/);
  await g.close();
});
test('Profi: altes Einführungsfenster, keine Führung', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await g.page.evaluate(() => __td.startGame(__td.idx('Deutschland'))); await g.page.waitForTimeout(1200);
  assert.equal(await coachText(g.page), null);
  assert.match(await g.page.locator('#modal').innerText(), /Einsatzbefehl/);
  await g.close();
});
test('Alter Spielstand ohne neue Felder', async () => {
  const g0 = await openGame(); await startAs(g0.page, 'Deutschland');
  const save = await g0.page.evaluate(() => { const s = JSON.parse(localStorage.getItem('terra-dominium-v2')); delete s.tut; delete s.tutTarget; delete s.autoBuy; return s; });
  await g0.close();
  const g = await openGame({ save });
  await g.page.click('#resume'); await g.page.waitForTimeout(800);
  assert.equal(await coachText(g.page), null);
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  assert.equal(await g.page.locator('#panel .sp-attack').count(), 1);
  assert.deepEqual(g.errors, []);
  await g.close();
});
```

- [ ] **Step 2: Tests laufen lassen, sie müssen scheitern**

Run: `node --test games/terra-dominium/tests/tour.test.js`
Expected: FAIL (`S.tut` undefined).

- [ ] **Step 3: Implementieren** (siehe „Produces“). `startAs` aus Task 1 blendet nur `#modal` aus; das Overlay `#coach` bleibt in den Tests sichtbar.

- [ ] **Step 4: Tests laufen lassen**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS. Laufen frühere Tests in den Coach (z. B. Klicks auf `#btnEnd` blockiert), dort `S.tut` vor dem Test per `__td.S.tut = 'done'` setzen; das Overlay darf keine Klicks schlucken (`pointer-events: none` außer Sprechblase).

- [ ] **Step 5: Commit**

```bash
git add games/terra-dominium
git commit -m "Add guided first round with a beatable recommended target"
```

---

### Task 8: Sichtprüfung, Veröffentlichung, Abschluss

**Files:**
- Create: `games/terra-dominium/tests/screens.js` (kein Test; erzeugt Screenshots unter `games/terra-dominium/tests/screens/`, nicht eingecheckt)
- Create: `games/terra-dominium/.gitignore` mit `tests/screens/`

**Interfaces:**
- Consumes: alles Vorherige.

- [ ] **Step 1: Screenshot-Skript schreiben**

Je für 390×844 und 1280×800, Einfach und Profi: Karte mit Länderfenster Polen, Auswahlfenster „Schlacht ansehen / Sofort auswerten“, Einkauf, Führung Schritt 1, laufende Schlacht nach 5 s.

- [ ] **Step 2: Skript laufen lassen und Bilder ansehen**

Run: `node games/terra-dominium/tests/screens.js`
Expected: 20 PNG-Dateien; beim Ansehen keine überlappenden Texte, keine abgeschnittenen Knöpfe, Ampelfarben auf der Karte erkennbar, Navigation verdeckt nichts Wichtiges. Gefundene Mängel beheben, betroffene Tests erneut laufen lassen.

- [ ] **Step 3: Alle Tests**

Run: `node --test games/terra-dominium/tests/*.test.js`
Expected: alle PASS, keine Fehler in `errors`.

- [ ] **Step 4: Veröffentlichen**

Artifact-Tool: `file_path` = `games/terra-dominium/terra-dominium.html`, `url` = `https://claude.ai/artifact/PUET5gHKz3yznZrpt8WKo1`, `label` = „Einfach-Modus“.

- [ ] **Step 5: Commit und Push**

```bash
git add games/terra-dominium
git commit -m "Polish simple mode after visual review"
git push -u origin claude/trusting-mayer-hwdoya
```
