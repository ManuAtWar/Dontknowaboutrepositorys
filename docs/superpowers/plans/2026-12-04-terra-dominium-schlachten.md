# Terra Dominium Schlachten-Umbau – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Terra Dominium verliert die Weltkarte und wird ein Schlachtenspiel zum Zuschauen: Der Spieler wählt Fronten, Taktik und Einsatz, sieht realistische, harte 2D-Schlachten in passendem Gelände und baut von jedem Land aus ein Imperium bis zur Weltherrschaft.

**Architecture:**
- Es bleibt eine HTML-Datei mit einer großen IIFE.
- Die Schlachtsimulation wird von DOM und Grafik getrennt und deterministisch, mit eigenem Zufallsgenerator pro Schlacht. Angesehene Schlacht, „Ergebnis sofort“ und simulierte Kampagnen laufen über dieselben Funktionen `makeBattle`/`stepBattle`/`runBattle`.
- Die Kampagnenlogik (Fronten, Monatsende, KI-Kriege) ist reine Logik auf `S` und ohne Oberfläche testbar.
- Die Oberfläche besteht aus Bildschirmen statt Karte: Start, Imperium mit Fronten, Vorbereitung, Schlacht, Ergebnis.

**Tech Stack:** Vanilla JS, Canvas 2D, keine CDN-Bibliotheken mehr; Tests mit Node 22 `node:test` und vorinstalliertem Playwright-Chromium.

**Spec:** `docs/superpowers/specs/2026-12-04-terra-dominium-schlachten-design.md`

## Global Constraints

- Datei: `games/terra-dominium/terra-dominium.html`. Sie wird unter `https://claude.ai/artifact/PUET5gHKz3yznZrpt8WKo1` veröffentlicht.
- Alle sichtbaren Texte sind auf Deutsch.
- Muss bei 390×844 und 1280×800 ohne waagerechtes Scrollen funktionieren.
- Spielstand-Schlüssel `terra-dominium-v3` mit `S.v === 3`. Liegt nur ein Spielstand unter `terra-dominium-v2` vor, zeigt der Startbildschirm einmal: „Neue Version: Bitte starte ein neues Spiel.“
- Weg: d3, topojson, `TD_TOPO`, alles zur Karte, das Länderfenster, der Profi-Modus (`CFG.ui`), das Bauen von Befestigungen durch den Spieler, die Einführungstour, Atomwaffen-Regeln.
- Bleibt: `C`, `NB`, `COAST`, `DIST`, `route`, `deployShare`, `U`, `KEYS`, Einkaufspakete samt `autoRestock`, `R3`-Renderer, `TU`, `lookFor` (Tarnfarben/Armeenamen), `battle()` nur für KI-gegen-KI, `ticker`, `log`, Ton.
- Eine Spielerschlacht pro Monat. Verteidigungsschlachten kommen zusätzlich, danach.
- Schlachtdauer bei 1×: im Mittel 90–120 s. `TIME_LIMIT = 180`.
- Gelände-Wirkung (gilt für beide Seiten):

| Gelände | Wirkung |
|---|---|
| Gebirge | Panzer Tempo ×0,7 · Infanterie Schaden ×1,2 · Artillerie Reichweite ×1,15 |
| Wüste | Panzer Tempo ×1,2 · Luftwaffe (heli, jet) Schaden ×1,15 |
| Dschungel | alle Reichweite ×0,7 · Infanterie Schaden ×1,15 · Panzer Tempo ×0,8 |
| Schnee | alle Tempo ×0,8 · Artillerie Schaden ×1,1 |
| Steppe | Panzer Schaden ×1,15 |
| Felder | keine Wirkung |
| Stadt | Verteidiger Lebenspunkte ×1,3 · Panzer Schaden ×0,8 |
| Strand | Angreifer startet bei x ≤ 40 · Verteidiger Schaden ×1,15 in den ersten 30 s |

- Taktiken: `keil` „Panzerkeil“, `luft` „Luftschlag zuerst“, `welle` „Infanteriewelle“, `halten` „Halten“. Wirkung siehe Spec; bei `halten` haben die eigenen Bodentruppen Lebenspunkte ×1,2.
- Kampagnenwerte:
  - Beute: 25 % der überlebenden Verteidiger.
  - Aufholbonus: Einnahmen ×1,25 und Beute +10 %, solange der Spieler weniger Länder hat als der größte Rivale.
  - KI-Reich höchstens 20 % aller Länder.
  - Gegenangriff derselben Macht höchstens alle 3 Monate, mit Warnung einen Monat vorher.
  - Freiwilliger Anschluss: 15 % pro Monat, höchstens 1 Land, nur Länder mit weniger als 25 % der Stärke des Spielers.
  - Bosse: die 5 stärksten Mächte. Die Grenzschlacht nimmt dem Boss 30 % seiner Armee, danach muss die Hauptstadt binnen 3 Monaten fallen.
  - Hauptstadt eines Reichs: verteidigt sich mit der ganzen Armee des Reichs ×1,5. Wer sie gewinnt, bekommt alle Länder des Reichs.
  - Kernland des Spielers: verteidigt sich mit allem ×1,5.
  - Niederlage nur, wenn das letzte Land verloren ist.
  - 60 % der Länder ergeben den Zwischensieg „Supermacht“, 100 % die Weltherrschaft.
- Forschung: die Zweige `inf`, `armor` und `air`, je 5 Stufen, jede Stufe gibt +8 % Kampfkraft der Gattung.
- Generäle: höchstens 2 aktiv. Länderfähigkeiten: Israel, Russland, USA, China, Deutschland und Türkei, wie in der Spec.
- Effekte: `CFG.fx` ist `'brutal'` (Standard) oder `'clean'` („Ohne Blut“).
- Abnahme: Österreich erreicht 60 % der Länder nach 40–60 eigenen Schlachten, Indien und USA nach 25–40. Kein Lauf bleibt länger als 20 Monate ohne Eroberung.
- Testlauf aus dem Repo-Wurzelverzeichnis: `node --test games/terra-dominium/tests/*.test.js`.

## Review Focus

1. **„Ergebnis sofort“ mitten in einer angesehenen Schlacht:** liefert dasselbe Ergebnis, wie wenn man zu Ende schaut (gleicher Seed, gleicher Zustand). Test in Task 1.
2. **Startland ohne Landnachbarn (39 Länder, z. B. Grenada, Island):** hat mindestens eine Front. Test in Task 3.
3. **Reich, dessen Kernland schon gefallen ist:** Die Hauptstadt ist das Land mit dem größten `budEff`, und es gibt keinen Absturz. Test in Task 3.
4. **Handy 390×844 mit 30 Fronten (USA im späten Spiel):** Liste scrollt senkrecht, kein Überlauf, Vorbereitungsfenster passt. Test in Task 4.
5. **Riesenschlacht (USA gegen China):** höchstens etwa 120 Einheiten gleichzeitig im Feld, Bildzeit am Desktop im Mittel unter 33 ms. Test in Task 7.

---

### Task 1: Deterministische Schlachtsimulation mit Taktik-KI für beide Seiten

**Files:**
- Modify: `games/terra-dominium/terra-dominium.html`. Betroffen sind der Abschnitt `TB`, `startTactical`, `spawn`, `btStep`, `fire`, `explode`, `powerLeft`, `endTactical` und `autoFinish`. Simulation und Darstellung werden getrennt: Die Simulation ruft `R3` nur noch über `B.hooks` auf.
- Test: `games/terra-dominium/tests/sim.test.js`

**Interfaces:**
- Produces:
  - `makeBattle(spec) -> B`. Darin ist `spec`:
    ```
    {
      att: { m, t, tactic, mods },
      def: { m, t, tactic, mods },
      terrain, sea: boolean, fort: { w, a }, capital: boolean, seed: number
    }
    ```
    - `m` ist eine Einheitentabelle mit den Schlüsseln aus `KEYS`.
    - `t` ist die Technologie, 0..1.
    - `tactic` ist ein Schlüssel aus `TACTICS`.
    - `mods` sind Zusatzwirkungen (Task 5), Standard `{}`.
  - `stepBattle(B, dt) -> void`
  - `runBattle(spec) -> R`, wobei
    ```
    R = {
      winner: 0 | 1, time, timeout: boolean, survA, survD,
      res: { A: { inf: { init, alive }, … }, D: { … } },
      lossA: { [KEYS]: n }, lossD: { [KEYS]: n }
    }
    ```
  - `finishBattle(B) -> R`: rechnet eine laufende Schlacht ohne Grafik zu Ende.
  - `const TACTICS = { keil, luft, welle, halten }`, jeweils mit `{ n, desc, strong: [terrainKeys] }`.
  - `defTactic(terrain) -> tacticKey`: `mountain`, `jungle` und `city` ergeben `welle`, `desert` ergibt `luft`, alles andere `halten`.
  - Jeder Zufall in der Simulation läuft über `B.rnd()` (mulberry32 mit `spec.seed`). In `makeBattle`, `stepBattle` und den von ihnen aufgerufenen Funktionen darf kein `Math.random` vorkommen.
  - `B.hooks = { add(u), kill(u), boom(x, y, s), shot(…) }`. Ohne Grafik sind die Hooks No-ops; die angesehene Schlacht setzt sie auf `R3`.
- Eine Einheit `u` behält ihre heutigen Felder.
- Die Einheitengröße wird so gewählt, dass die Schlacht im Mittel 90–120 s dauert und höchstens etwa 120 Einheiten gleichzeitig im Feld stehen.
- Beide Seiten werden automatisch aufgestellt:
  - `keil`: Panzer sofort, Infanterie ab 6 s.
  - `luft`: Luft sofort, Boden ab 15 s, Luftschlag bei 2 s.
  - `welle`: Infanterie in Wellen alle 8 s, Panzer ab 20 s, Sperrfeuer bei 5 s.
  - `halten`: Bodentruppen halten bis 60 s in der Stellung, Lebenspunkte ×1,2, Fähigkeiten zünden, sobald Gegner in Reichweite sind.

- [ ] **Step 1: Failing tests**

```js
// Österreich gegen Ungarn: beide Pools direkt aus __td.C, Seeds 1..20
test('gleicher Seed → gleiches Ergebnis', …  assert.deepEqual(runBattle(spec), runBattle(spec)));
test('Ergebnis sofort mitten in der Schlacht = zu Ende schauen', … // B1 und B2 aus demselben spec, B1 1500× stepBattle(B1, 0.04) bis Ende; B2 600× step, dann finishBattle(B2); winner, time, lossA gleich
test('Dauer im Mittel 90–120 s', … mean(time über 20 Seeds) zwischen 90 und 120; kein Lauf über 180);
test('doppelt so stark gewinnt meist', … Angreifer m×2 gewinnt ≥ 16 von 20);
test('höchstens 120 Einheiten im Feld', … USA- gegen China-Pool, max(B.units.length) ≤ 130);
test('keine Math.random-Aufrufe in der Simulation', … Math.random durch eine werfende Funktion ersetzen, runBattle läuft durch);
```

- [ ] **Step 2: Run, expect FAIL** (`runBattle` ist undefiniert). Run: `node --test games/terra-dominium/tests/sim.test.js`
- [ ] **Step 3: Implement.** `window.__td.sim = { makeBattle, stepBattle, runBattle, finishBattle, TACTICS, defTactic }`.
- [ ] **Step 4: Run, expect PASS.**
- [ ] **Step 5: Commit** „Make the battle simulation deterministic and tactic-driven“

---

### Task 2: Gelände mit Wirkung

**Files:**
- Modify: `terra-dominium.html` – neue Tabelle `TERRAIN` und `terrainOf` nach `ROUTE_TXT`; Wirkung in `stepBattle`, `fire` und `spawn`
- Test: `games/terra-dominium/tests/terrain.test.js`

**Interfaces:**
- Consumes: Task 1 `makeBattle`, `runBattle`.
- Produces:
  - `TERRAIN[key] = { n, line, fx }`. Die Schlüssel sind `mountain`, `desert`, `jungle`, `snow`, `steppe`, `fields`, `city` und `beach`; die Namen sind Gebirge, Wüste, Dschungel, Schnee, Steppe, Felder, Stadt und Strand.
    - `line` sind die Kurzzeilen, z. B. „Gebirge: Panzer langsam, Infanterie stark“.
    - `fx` ist `{ [ty]: { speed, dmg, range, hp } }` mit den Werten aus den Global Constraints.
  - `terrainOf(t, kind) -> key`. Dabei ist `kind` gleich `'land'`, `'strait'`, `'sea'` oder `'capital'`. `sea` ergibt `beach`, `capital` ergibt `city`. Sonst gilt die erste passende Regel dieser Reihenfolge:
    1. `SNOW`: Russland, Finnland, Schweden, Norwegen, Island, Kanada, Mongolei, Estland, Lettland
    2. `STEPPE`: Ukraine, Kasachstan, Usbekistan, Turkmenistan, Argentinien, Moldau
    3. `MOUNTAIN`: Schweiz, Österreich, Nepal, Bhutan, Afghanistan, Tadschikistan, Kirgisistan, Bolivien, Peru, Georgien, Armenien, Lesotho, Andorra, Liechtenstein, China
    4. das heutige `ARID` ergibt `desert`
    5. das heutige `TROPIC` ergibt `jungle`
    6. `C[t].ter >= 1.25` ergibt `mountain`
    7. sonst `fields`
  - `ARID` und `TROPIC` werden dafür aus `R3` auf die oberste Ebene gehoben.

- [ ] **Step 1: Failing tests**

```js
test('Gelände-Zuordnung', … Schweiz→mountain, China→mountain, Ägypten→desert, Brasilien→jungle, Russland→snow, Ukraine→steppe, Frankreich→fields, terrainOf(Japan,'sea')→beach, terrainOf(China,'capital')→city);
test('Gebirge bremst Panzer', … reiner Panzer-Pool gegen schwache Infanterie: mittlere time auf mountain > auf steppe (10 Seeds));
test('Infanterie gewinnt im Gebirge öfter als auf Feldern', … gleich starke Infanterie- gegen Panzerarmee: Siege der Infanterie mountain > fields);
test('Stadt stärkt den Verteidiger', … gleiche Pools: Siegquote des Verteidigers city > fields);
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit „Add terrain types with combat effects“

---

### Task 3: Kampagne ohne Karte (Logik)

**Files:**
- Modify: `terra-dominium.html`:
  - `newGame`, `save`/`loadSave` auf v3
  - neuer Abschnitt `CAMPAIGN` nach `route`
  - `aiTurn` mit 20-%-Deckel
  - `conquer`
  - `endTurn` wird zu `endMonth`
  - `checkEnd`
  - `income` mit Aufholbonus
  - entfernt: Atom-Rückschlag in `applyBattle`, `S.prog`, Spieler-Befestigungsbau
- Test: `games/terra-dominium/tests/campaign.test.js`

**Interfaces:**
- Consumes: Task 1 `runBattle`; Task 2 `terrainOf`.
- Produces:
  - `S` hat diese Form:
    ```
    {
      v: 3, turn, P, owner, pools, money, econ, queue, autoBuy: true, log,
      stats: { battles, wins, losses, biggest: null | { t, units } },
      research: { inf: 0, armor: 0, air: 0 },
      generals: [], abilities: [],
      boss: { [o]: { until } }, counter: { [o]: turn }, warn: null | { o, t },
      superpower: false, over: false, won: false, fort: { … } // Befestigungen nur noch als Bestand
    }
    ```
  - `realmCapital(o) -> t`: `o`, solange `S.owner[o] === o`; sonst das Land von `o` mit dem größten `budEff`.
  - `isBoss(o) -> boolean`: `o` gehört zu den 5 stärksten Mächten (`strength` des Pools) und hat mehr als 1 Land.
  - `fronts() -> Front[]`. Ein `Front` ist:
    ```
    {
      t, kind: 'country' | 'capital', owner, terrain, rtype,
      est: { cls, word, share },
      reward: number, // Mrd $/Monat
      boss: boolean, locked: boolean, lockText: string
    }
    ```
    - **Länder:** Jedes Nachbarland mit `route` ungleich `none` ergibt einen Eintrag vom Typ `country`.
    - **Hauptstädte:** Grenzt ein Land eines Mehrländer-Reichs an, kommt zusätzlich `capital` für `realmCapital(owner)` dazu. Bei Bossen ist die Hauptstadt gesperrt (`locked`, `lockText` „Erst die Grenzschlacht gewinnen“), solange `S.boss[o]` fehlt oder abgelaufen ist.
    - **Inselstart:** Ein Startland ohne Front bekommt `S.pools[P].m.amph` so weit aufgefüllt, dass `seaRange` den nächsten Küstenstaat erreicht.
    - **Sortierung:** absteigend nach `est.share`.
  - `estimateFront(front, tactic, stage) -> { cls, word, share }`. Dafür laufen 3 `runBattle` mit den Seeds 1–3; `share` ist der Anteil der Siege, gewichtet mit `survA`. `cls` ist `g` ab 0,67, `y` ab 0,34, sonst `r`. Die Wörter wie heute: „gute Chancen“, „knapp“, „riskant“.
  - `frontSpec(front, tactic, stage, seed) -> spec`. Der Einsatz kommt über `STAGES[stage]` aus `quickCommit`. Der Verteidiger stellt `deployShare`; bei `capital` und beim Spieler-Kernland die ganze Armee ×1,5 über `mods.hp`.
  - `resolveAttack(front, R) -> { conquered: t[], loot, stars }`
    - Bei einem Sieg: `country` erobert 1 Land; `capital` erobert alle Länder des Reichs. Eine Boss-Grenzschlacht setzt `S.boss[o] = { until: S.turn + 3 }` und zieht dem Boss-Pool 30 % ab.
    - Beute: 25 % (+10 % mit Aufholbonus) von `R.res.D`, umgerechnet in Pool-Einheiten.
    - Sterne: 1 + (Verluste < 30 %) + (`R.time` < 60).
    - Zieht immer `R.lossA`/`R.lossD` ab und führt `S.stats` nach.
  - `endMonth() -> { events, defense: null | { o, t } }`. Ablauf:
    1. Lieferung der Bestellungen, Einnahmen, `autoRestock`
    2. `aiTurn`, wobei kein Reich über 20 % hinaus angreift
    3. freiwilliger Anschluss
    4. Bosse erholen sich (läuft `until` ab, wird `S.boss[o]` gelöscht)
    5. Gegenangriff: Ist `S.warn` vom Vormonat gesetzt, wird es zur `defense`. Sonst wird mit 25 % eine neue Warnung gesetzt, und zwar für eine angrenzende Macht, deren `S.counter[o]` mindestens 3 Monate zurückliegt. Der Text: „⚠ ${C[o].n} zieht Truppen an deiner Grenze zu ${C[t].n} zusammen.“
    6. `turn++`, `save()`
  - `defenseSpec(defense, tactic, seed) -> spec` und `resolveDefense(defense, R) -> { lost: boolean }`.
  - `checkEnd()`: Bei 60 % der Länder wird einmal `superpower` gesetzt (Ereignis „Supermacht“); bei 100 % ist `won` gesetzt; verliert der Spieler sein letztes Land, ist `over` gesetzt. Fällt das Kernland, wird `S.P` nicht geändert, aber der Heimvorteil gilt nicht mehr.
  - `simCampaign(name, { seed, maxMonths }) -> { battles, months, reached60, maxStall }`: ohne Oberfläche, wählt jeden Monat die Front mit dem höchsten `share`, und zwar mit Taktik `TACTICS`-stark für das Gelände sonst `keil`, Stufe `all`; Verteidigung mit `halten`.
  - `window.__td.camp = { fronts, estimateFront, frontSpec, resolveAttack, endMonth, defenseSpec, resolveDefense, realmCapital, isBoss, simCampaign, terrainOf }`

- [ ] **Step 1: Failing tests**

```js
test('Österreich: Fronten mit Gelände, sortiert', … fronts() nicht leer, jede hat terrain aus TERRAIN, share absteigend);
test('Inselstart Grenada hat eine Front', …);
test('Hauptstadt erobert ganzes Reich', … Ungarn per S.owner um 2 Länder erweitern, capital-Front bauen, resolveAttack mit R.winner=0 → alle 3 Länder gehören dem Spieler);
test('Reich ohne Kernland: Hauptstadt = größtes Land', …);
test('Boss-Hauptstadt erst nach Grenzschlacht', … USA neben Kanada startend: capital der USA locked; nach gewonnener Grenzschlacht offen; nach 4 Monaten wieder locked);
test('KI-Reich wächst nicht über 20 %', … 60 Monate endMonth ohne Spielerschlacht, kein Besitzer > 0.2·N);
test('Warnung einen Monat vor Gegenangriff', … wenn endMonth().defense, dann gab es im Vormonat ein warn-Ereignis mit demselben o);
test('Österreich erreicht 60 %', { timeout: 600000 }, … simCampaign('Österreich', {seed:1, maxMonths:200}).reached60 === true, maxStall ≤ 20);
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit „Replace the map campaign with fronts, realms, bosses and monthly turns“

---

### Task 4: Oberfläche ohne Karte

**Files:**
- Modify: `terra-dominium.html` – entfernen:
  - die beiden CDN-`<script>`, das `TD_TOPO`-`<script>`
  - alles von `const feats = topojson…` bis zum Ende des Kartenzeichnens
  - `#stage`, `#panel`, `#legend`, `#zoomctl`, `#powers`, `#coach`, Profi-Code, Tour-Code
- Neu: Imperium-Bildschirm, Vorbereitung, Schlacht ohne Einheitenkarten, Ergebnis, Verteidigung, Bericht, Menü
- Tests:
  - löschen: `baseline`, `odds`, `panel`, `hud`, `tour`, `shop`, `balance`, `settings` (`*.test.js`)
  - neu: `games/terra-dominium/tests/ui.test.js`, `games/terra-dominium/tests/shop.test.js` (Paket-Tests ohne Profi-Teil übernehmen)
  - `helpers.js`: `startAs` ruft `__td.startGame(__td.idx(name))`; das Abfangen der CDN-Skripte entfällt

**Interfaces:**
- Consumes: Task 3 `__td.camp`; Task 1 `makeBattle`/`stepBattle`/`finishBattle`.
- Produces (DOM):
  - Oben: `#hud` mit `#hudName`, `#hudMoney` (+`#hudMoneyInc`), `#hudLands` und `#hudDate`.
  - Unten: `#bnav` mit `[data-nav="fronts"|"army"|"research"|"log"|"menu"]` und den Beschriftungen Fronten, Armee, Forschung, Bericht und Menü.
  - Hauptbereich `#fronts`: Liste `.front[data-t][data-kind]`. Jede Karte zeigt Name, Gelände-Symbol und -Name, den Balken „Du/Gegner“ (`.front-vs > i`, Breite = share in %), die Ampel `.amp-g|y|r` mit Wort, „+X Mrd $/Monat“, und bei Bossen das Abzeichen „Boss“. Gesperrte Karten sind `[aria-disabled="true"]` und zeigen `lockText`.
  - Ein Tipp auf eine Front öffnet das Vorbereitungsfenster `#prep` (über `openModal`). Es enthält:
    - Titel „Angriff auf ${name}“ oder „Hauptstadt von ${Reich}“
    - `#prepTerrain` mit `TERRAIN[k].line`
    - `[data-tac]` (4 Knöpfe mit `aria-pressed`, jede Taktik mit dem Zusatz „stark hier“, wenn das Gelände in `strong` steht)
    - `[data-stage="careful"|"normal"|"all"]`
    - `#prepGo` mit der Ampelklasse und „⚔ Angreifen · ${word}“
  - Die Schlacht nutzt den bestehenden `#battle`. `#btCards` und `#btAbil` entfallen. `#btSpeed [data-sp="1"|"2"|"4"]`, `#btInstant` „Ergebnis sofort“ (ruft `finishBattle`) und `#btRetreat` „Rückzug“ bleiben.
  - Ergebnis in `#btResult`: Titel „Sieg“, „Niederlage“ oder „Rückzug“, Sterne `.stars` (★ ☆), Verluste-Tabelle, Beute-Zeile, Knopf `#btDone` „Weiter“. Nach „Weiter“ läuft `endMonth()`. Bei `defense` öffnet sich `#defense`: „${C[o].n} greift ${C[t].n} an!“, Taktikwahl `[data-tac]`, `#defGo` „Verteidigen“. Danach folgt die Verteidigungsschlacht, danach die Monatsnachrichten im Ticker.
  - Bericht: Statistik (Länder, Siege, Niederlagen, größte Schlacht), Liste der Weltmächte und das Tagebuch.
  - Menü: Neues Spiel, Ton, Effekte (Task 7), Tempo.
  - Startbildschirm wie heute (Länderliste mit Suche) und dazu der v2-Hinweis.
  - `window.__td` bleibt der Testzugang: `S`, `C`, `idx`, `startGame`, `busy`, `camp`, `sim`.

- [ ] **Step 1: Failing tests (`ui.test.js`)**

```js
test('Start: keine Karte, Fronten sichtbar', … document.querySelector('canvas#cvBase') === null; .front ≥ 3 für Österreich; keine d3-Anfrage im Netzwerk);
test('v2-Spielstand zeigt Hinweis', … localStorage terra-dominium-v2 setzen → Startbildschirm enthält "Neue Version: Bitte starte ein neues Spiel.");
test('Front → Vorbereitung → Schlacht → Ergebnis → Weiter', … click .front, Taktik "keil", #prepGo, #battle sichtbar, #btInstant, #btResult sichtbar, #btDone, S.turn === 1);
test('Taktik-Hinweis „stark hier“', … Front mit terrain mountain: [data-tac="welle"] enthält "stark hier");
test('Verteidigung', … S.warn künstlich setzen, Schlacht + Weiter → #defense sichtbar, #defGo → Schlacht → Ergebnis);
test('Handy: USA mit 30 Fronten ohne Überlauf', … 390×844, S.owner so setzen, dass ≥ 30 Fronten; scrollWidth ≤ 390; #prep passt in 844 px Höhe (scrollbar erlaubt));
test('Navigationsknöpfe', … army → Paketkarten .pk = 4; research → #research; log → "Lagebericht"; menu → "Neues Spiel");
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement. Alte Karten-, Panel-, Tour- und Profi-Funktionen werden gelöscht, nicht nur ausgeblendet. Prüfen mit `grep -c "topojson\|d3\.\|renderPanel\|tourShow\|CFG.ui" terra-dominium.html` = 0.
- [ ] **Step 4:** Run all tests, expect PASS.
- [ ] **Step 5:** Commit „Remove the world map and add empire, preparation, battle and result screens“

---

### Task 5: Forschung, Generäle, Länderfähigkeiten und Abstimmung der Kampagne

**Files:**
- Modify: `terra-dominium.html` – neue Konstanten `RESEARCH`, `GENERALS`, `ABILITIES`; `mods`-Aufbau in `frontSpec`/`defenseSpec`; Wirkung in `stepBattle`; Tab Forschung `#research`
- Test: `games/terra-dominium/tests/growth.test.js`

**Interfaces:**
- Consumes: Task 1 `spec.*.mods`; Task 3 `S.research`, `S.generals`, `S.abilities`, `resolveAttack`.
- Produces:
  - `RESEARCH = { inf: { n: 'Infanterie', tys: ['inf'] }, armor: { n: 'Panzer & Artillerie', tys: ['tank', 'art'] }, air: { n: 'Luftwaffe', tys: ['heli', 'jet'] } }`
    - `researchCost(branch) = Math.max(0.5, income() * 1.5 * (S.research[branch] + 1))`
    - `buyResearch(branch) -> boolean` (höchstens Stufe 5)
    - Wirkung: Schaden der Gattung ×(1 + 0,08·Stufe)
  - `GENERALS`:
    - `blitz` „Blitzkrieg“: Panzer Tempo ×1,25 in den ersten 30 s
    - `eisen` „Eiserne Verteidigung“: Lebenspunkte ×1,25, nur bei Verteidigung
    - `luft` „Luftmarschall“: +1 Luftschlag
    - `arzt` „Feldarzt“: Infanterie-Verluste ×0,8 bei den Pool-Verlusten
    - Kosten: `generalCost() = Math.max(1, income() * 3)`
    - `hireGeneral(key) -> boolean` und `toggleGeneral(key)`; höchstens 2 aktiv, gespeichert in `S.generals: [{ k, on }]`
  - `ABILITIES` (werden beim Erobern des Landes mit diesem Namen dauerhaft freigeschaltet):
    - `Israel`: Artillerie- und Luftschlag-Schaden gegen den Spieler ×0,7
    - `Russland`: +1 Sperrfeuer
    - `USA`: +1 Luftschlag
    - `China`: Infanterie-Anzahl ×1,2
    - `Deutschland`: Panzer-Paketpreis ×0,85
    - `Türkei`: eigener Luftschlag-Schaden ×1,3
    - Beim Freischalten erscheint das Ereignis „Neue Fähigkeit: …“
  - `#research`:
    - drei Zweige mit Stufenanzeige `●●○○○` und `[data-research]` „Erforschen · X Mrd $“
    - Generäle `[data-gen]` „Anwerben · X Mrd $“ bzw. Schalter „im Einsatz“
    - Fähigkeiten-Liste
  - Abstimmung: Kosten, Einheitenwerte, Beute und KI-Aggressivität werden so justiert, dass die Abnahme-Kriterien erfüllt sind. Die Zahlen aus den Global Constraints bleiben dabei unverändert.

- [ ] **Step 1: Failing tests**

```js
test('Forschung Panzer Stufe 2 erhöht Siegquote', … gleicher Matchup 20 Seeds: Siege mit research.armor=2 ≥ ohne, und mind. einmal mehr);
test('Forschung kostet und ist bei 5 gedeckelt', …);
test('Höchstens 2 Generäle im Einsatz', …);
test('Fähigkeit beim Erobern von Israel', … resolveAttack auf Israel → S.abilities enthält "Israel", Log "Neue Fähigkeit");
test('Abnahme Österreich 40–60 Schlachten', { timeout: 900000 }, … für Seeds 1..3: simCampaign('Österreich').reached60 und battles in [40, 60], maxStall ≤ 20);
test('Abnahme Indien und USA 25–40 Schlachten', { timeout: 900000 }, … Seeds 1..2);
```

`simCampaign` kauft dabei jede Runde Forschung im billigsten Zweig, sobald `money > 2 · researchCost`, und wirbt einen General an, sobald genug Geld da ist. Diese Kaufregel gehört zu `simCampaign`.

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement and tune.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit „Add research, generals and country abilities; tune campaign pace“

---

### Task 6: Gelände-Hintergründe, Wetter und Tageszeit

**Files:**
- Modify: `terra-dominium.html` – `R3.setup` (`bg`-Generator) und `R3.drawBg`; neuer Wetter-Partikel-Layer in `R3.frame`
- Test: `games/terra-dominium/tests/look.test.js`

**Interfaces:**
- Consumes: Task 2 `TERRAIN`; Task 4 Schlachtstart.
- Produces:
  - `R3.setup({ terrain, tod, weather, lookA, lookD, fort, seed })`
    - `tod` ist `'dawn'`, `'day'`, `'dusk'` oder `'night'` und wird pro Schlacht aus `seed` gewählt; `night` in höchstens 20 % der Fälle.
    - Wetter je Gelände: `snow` → Schneefall, `desert` → Staub, `jungle` → Regen, `mountain` → Nebel, sonst keines.
  - Hintergrund pro Gelände:
    - mindestens 3 Parallax-Ebenen mit unterschiedlicher Kamerageschwindigkeit
    - eigene Himmelsfarben je Tageszeit
    - Bodenfarbe und Vegetation:
      - Gebirge: schroffe Gipfel mit Schneekappen, Tannen
      - Wüste: Dünen, Felsen
      - Dschungel: Palmen, dichtes Grün
      - Schnee: weiße Ebene, verschneite Tannen
      - Steppe: flaches Gras, Strommasten
      - Felder: Felder, Bauernhaus
      - Stadt: Häuserzeilen mit Fenstern, einige zerstört
      - Strand: Meer mit Wellen links, Sand
  - In der Nacht sind Mündungsfeuer und Leuchtspur heller, und Explosionen beleuchten die Umgebung.
  - `R3.debugBg() -> { terrain, tod, weather, layers }` für Tests.

- [ ] **Step 1: Failing tests**

```js
test('8 Gelände sehen verschieden aus', … für jedes terrain R3.setup + ein Frame ohne Einheiten, Canvas-Mittelwert in 4 Bildstreifen; jedes Paar unterscheidet sich in mind. einem Streifen um ≥ 12 (RGB-Abstand));
test('Wetter je Gelände', … debugBg().weather: snow→'snow', desert→'dust', jungle→'rain', mountain→'fog', fields→null);
test('Tageszeit aus dem Seed, Nacht ≤ 20 %', … 100 Seeds);
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run, expect PASS. Zusätzlich je Gelände ein Bildschirmfoto (Tag) mit einem Skript, außerhalb der Tests, ansehen.
- [ ] **Step 5:** Commit „Add terrain backdrops, weather and time of day to battles“

---

### Task 7: Realistischere Einheiten, Härte und Leistung

**Files:**
- Modify: `terra-dominium.html` – `R3.soldier`, `tank`, `artillery`, `heli`, `jet`, `kill`, `frame`; neue Felder `blood[]`, `craters[]`, `debris[]`; Einstellung `CFG.fx`
- Test: `games/terra-dominium/tests/fx.test.js`

**Interfaces:**
- Consumes: Task 6 Hintergründe; Task 1 `B.hooks`.
- Produces:
  - **Soldaten:** realistischere Proportionen (Kopf etwa 1/7 der Körperhöhe), Helm, Weste, Gewehr. Laufzyklus mit 4 Phasen, knien beim Schießen.
  - **Fahrzeuge:** Panzer mit Wanne, Turm, Rohr, Laufrollen und Kettenglied-Animation. Artillerie mit Lafette, Hubschrauber mit Rotorunschärfe, Jets mit Silhouette und Nachbrenner. Alle mit Schattierung (Licht von oben links) und Bodenschatten.
  - **Härte bei `CFG.fx === 'brutal'`:**
    - Treffer erzeugen Blutspritzer-Partikel. Gefallene hinterlassen Blutlachen; höchstens 120 im Feld, die ältesten verblassen.
    - Explosionen innerhalb des Radius schleudern Soldaten (Flugbahn mit Drehung) und lassen sie dann liegen.
    - Panzerwracks brennen 20 s mit Rauchsäule. Flugzeuge und Hubschrauber stürzen brennend ab und explodieren am Boden.
    - Krater (höchstens 60) und Trümmer (höchstens 200).
    - Kamerawackeln bei Explosionen mit `big`.
  - **Bei `'clean'`:** keine Blutpartikel, keine Blutlachen. Alles andere bleibt.
  - **Menü:** `[data-cfg="fx"][data-v="brutal"|"clean"]` mit den Beschriftungen „Brutal“ und „Ohne Blut“. `CFG_DEF.fx = 'brutal'`, die Konfigurationsversion `CFG.v` wird 5.
  - **Leistung:** eine Liste pro Effektart mit festen Höchstzahlen; keine neuen Objekte pro Frame für Hintergrundteile (vorgerendert in Offscreen-Canvas je Ebene).
  - **Testzugang:** `R3.debugFx() -> { blood, craters, debris, corpses }`.

- [ ] **Step 1: Failing tests**

```js
test('Brutal: Blut und Krater nach 30 s Schlacht', … debugFx().blood > 0, craters > 0);
test('Ohne Blut: kein Blut, aber Krater', …);
test('Obergrenzen', … 150 s Riesenschlacht: blood ≤ 120, craters ≤ 60, debris ≤ 200, corpses ≤ 160);
test('Bildzeit Riesenschlacht', … USA gegen China, 300 Frames gemessen über performance.now() um R3.frame: Mittel < 33 ms);
test('Einstellung Effekte', … Menü → "Ohne Blut" → localStorage td-cfg fx === 'clean');
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement. Bildschirmfotos (Handy und Desktop, Tag und Nacht, brutal und ohne Blut) ansehen und Mängel beheben.
- [ ] **Step 4:** Run all tests, expect PASS.
- [ ] **Step 5:** Commit „Render realistic units with brutal battle effects and an option without blood“

---

### Task 8: Sterne, Titel, Feier, Sichtprüfung und Veröffentlichung

**Files:**
- Modify: `terra-dominium.html` – Titel `TITLES` aus Kontinent-Tabelle `CONT` (ISO-Nummer `C[i].k` → `'eu'|'as'|'af'|'na'|'sa'|'oc'`), Feier-Fenster für „Supermacht“ und „Weltherrschaft“, Sterne-Summe im Bericht
- Create: `games/terra-dominium/tests/screens.js` (Bildschirmfotos, kein Test) und `games/terra-dominium/.gitignore` mit `tests/screens/` (falls nicht vorhanden)
- Test: `games/terra-dominium/tests/meta.test.js`

**Interfaces:**
- Consumes: alles Vorherige.
- Produces:
  - `TITLES`: Ein Titel gilt, wenn der Spieler alle Länder eines Kontinents besitzt. Die Titel heißen „Herrscher über Europa“, „… Asien“, „… Afrika“, „… Nordamerika“, „… Südamerika“ und „… Ozeanien“. Ein neuer Titel erzeugt das Ereignis „Neuer Titel: …“.
  - Der Bericht zeigt die Summe der Sterne und die Titel.
  - Bei Supermacht (60 %) erscheint ein Fenster „Supermacht!“ mit dem Knopf „Weiter erobern“. Bei 100 % erscheint „Weltherrschaft!“ mit dem Knopf „Neues Spiel“.

- [ ] **Step 1: Failing tests**

```js
test('Titel Europa', … S.owner aller eu-Länder = P, checkTitles() → Log "Neuer Titel: Herrscher über Europa");
test('Supermacht-Fenster bei 60 %', …);
test('Jedes Land hat einen Kontinent', … C.every(c => CONT[c.k]));
```

- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run all tests, expect PASS.
- [ ] **Step 5:** `node games/terra-dominium/tests/screens.js` erzeugt Bilder für Handy und Desktop: Fronten, Vorbereitung, alle 8 Gelände in der Schlacht (Tag) plus Nacht, Ergebnis, Forschung, Bericht. Ansehen, Mängel beheben.
- [ ] **Step 6:** Artifact veröffentlichen (`file_path` = `games/terra-dominium/terra-dominium.html`, `url` = Artifact-URL, `label` = „Schlachten statt Karte“).
- [ ] **Step 7:** Commit „Add titles, celebrations and visual polish“ und Push.
