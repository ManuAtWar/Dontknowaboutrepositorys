# Terra Dominium – Schlachten statt Weltkarte

## Absicht und Warum

Die Weltkarte fliegt komplett raus. Terra Dominium wird ein 2D-Schlachtenspiel: Die echten Armeen der Welt kämpfen gegeneinander, und zwar in einer Landschaft, die zur Gegend passt, zum Beispiel Indien gegen China im Gebirge. Der Spieler baut von einem beliebigen Land aus ein Imperium auf, das irgendwann jeden besiegen kann. Mit einem kleinen Land wie Österreich dauert es länger, aber es geht.

Gespielt wird vor allem am Handy, geteilt wird über Teams. Der Spieler **schaut den Schlachten zu** und steuert sie nicht. Seine Entscheidungen fallen davor: wen er angreift, mit welcher Armee, mit welcher Taktik, und was er zwischen den Schlachten aufbaut.

Eine Schlacht dauert **mittel lang, etwa 1,5 bis 2 Minuten** bei 1×. Mit „Ergebnis sofort“ kann man sie überspringen.

## Ziele

- Jede Schlacht sieht je nach Gegend anders aus, und das Gelände wirkt sich spürbar auf den Kampf aus.
- Jedes Land kann die Welt erobern. Kleine Länder brauchen länger, bleiben aber nie chancenlos.
- Vor jeder Schlacht gibt es eine echte Entscheidung: Taktik und Einsatz, passend zum Gelände.
- Jeder Sieg macht spürbar stärker: Geld, Beute, Forschung, neue Fähigkeiten.

## Nicht-Ziele

- Keine Weltkarte, auch nicht als Übersicht.
- Kein Steuern in der Schlacht. Man kann nur das Tempo ändern, „Ergebnis sofort“ wählen und sich zurückziehen.
- Kein Mehrspieler-Modus (Paket „Mit Freunden“ kommt später gesondert).

## Anti-Ziele (wäre ein Fehlschlag, auch wenn es technisch läuft)

- Ein kleines Land kommt irgendwann nicht mehr weiter.
- Alle Schlachten sehen gleich aus oder fühlen sich gleich an.
- Die Schlacht wirkt wie ein Strichmännchen-Spiel statt wie ein Krieg.
- Das Handy ruckelt in großen Schlachten.
- Zu viel Warten oder Klicken zwischen den Schlachten.
- Man verliert, ohne zu verstehen warum.

## Rahmen

- Eine einzige HTML-Datei, veröffentlicht unter **demselben Artifact-Link**: https://claude.ai/artifact/PUET5gHKz3yznZrpt8WKo1. Die Kartenversion bleibt im Git-Verlauf.
- Alles auf Deutsch. Muss bei 390×844 (Handy) und 1280×800 ohne waagerechtes Scrollen funktionieren.
- Neuer Spielstand-Schlüssel `terra-dominium-v3`. Alte Spielstände werden nicht übernommen. Liegt ein alter Spielstand vor, zeigt der Startbildschirm einmal den Hinweis: „Neue Version: Bitte starte ein neues Spiel.“
- Weiterverwendet aus dem heutigen Spiel (Weg A, vom Nutzer gewählt):
  - die Länderdaten (Armee, Bevölkerung, Wirtschaft, Technologie, Gelände-Faktor `ter`, Küste)
  - die Information, wer an wen grenzt (`DIST`, `COAST`, `route`)
  - die 2D-Schlacht: Renderer `R3`, Simulation `TB`, Einheitentypen `TU`, Tarnfarben und Armeenamen der Länder
  - Einkaufspakete und automatisches Nachrüsten, das Kampfmodell (`battle`) für „Ergebnis sofort“ und die KI-Kriege im Hintergrund
- Weg damit:
  - die Kartendarstellung (d3/topojson, Länderpolygone, Zoom, Ampel-Umrandung)
  - das Länderfenster
  - der Profi-Modus samt Umschalter
  - Befestigungen bauen (als eigene Spielmechanik; die Bunker des Gegners bleiben als Geländeteil)

## Ansätze (besprochen)

- **A – das heutige Spiel umbauen (gewählt).** Das Schlachtgeschehen, die Länderdaten und die Grenz-Information bleiben, die Karte fliegt raus, das Neue kommt dazu. Das ist am schnellsten, und die Schlachten sehen von Anfang an gut aus. Nachteil: Die Datei bleibt groß, und beim Umbau muss sauber aufgeräumt werden.
- B – komplett neu: Alles wäre aus einem Guss, aber Grafik und Daten müssten neu gebaut werden, und am Anfang sähe es schlechter aus.
- C – Karte behalten und die Schlachten als zweiten Modus anbieten: verworfen, weil die Karte ausdrücklich weg soll.

## Spielablauf

Eine Runde ist ein Monat, und pro Monat gibt es **eine** Schlacht des Spielers.

1. **Imperium-Bildschirm** mit
   - oben: Kasse (+Einnahmen), Länderzahl, Monat
   - unten: Navigation mit Fronten · Armee · Forschung · Bericht · Menü
2. **Fronten**: Die Nachbarländer erscheinen als Karten (siehe unten). Ein Tipp auf eine Karte öffnet die Vorbereitung.
3. **Vorbereitung**:
   - Taktik wählen (4 Stück)
   - Einsatz je Waffengattung einstellen (Infanterie, Panzer, Artillerie, Luftwaffe; die bisherigen 3 Stufen „Vorsichtig“, „Normal“, „Alles rein“ als Schnellwahl)
   - Gelände und seine Wirkung sehen, Chancen-Ampel sehen
   - Knopf „⚔ Angreifen“
4. **Schlacht**:
   - läuft automatisch
   - Tempo-Knöpfe 1×, 2×, 4× und „Ergebnis sofort“
   - „Rückzug“ bleibt
5. **Ergebnis**: Sieg oder Niederlage, Verluste, Beute, Sterne (1–3). Bei einem Sieg gehört das Land sofort dir. Es gibt also keinen Eroberungsfortschritt in Prozent mehr, eine gewonnene Schlacht reicht.
6. **Monatsende** (automatisch nach dem Ergebnis):
   - Einnahmen, Lieferung der Bestellungen, automatisches Nachrüsten
   - Die KI-Mächte führen Kriege untereinander. Sie werden als Nachrichten gezeigt, ohne Karte.
   - Gelegentlich greift ein Nachbar den Spieler an. Dann folgt eine **Verteidigungsschlacht** zum Zuschauen. Vorher wählt man nur die Taktik; die Armee verteidigt mit allem, was sie hat.

### Fronten-Karte (Text-Skizze)

```
┌──────────────────────────────┐
│ 🇭🇺 Ungarn        ⛰ Steppe   │
│ Du ████████░░░░ Ungarn       │
│ Beute: +3,1 Mrd $/Monat      │
│ ● gute Chancen               │
└──────────────────────────────┘
```

- Sortierung: zuerst die besten Chancen.
- Seewege (Inseln, Übersee) erscheinen nur, wenn genug Marine und Landungsschiffe da sind. Solche Schlachten finden am Strand statt.
- Bosse sind markiert (siehe unten).

## Gelände

Welches Gelände eine Schlacht bekommt, hängt vom **angegriffenen Land** ab, bei Seewegen ist es immer der Strand. Die Zuordnung steht in einer Tabelle im Code und kann bei Bedarf von Hand ergänzt werden. Die Wirkung gilt für beide Seiten gleich.

| Gelände | Länder (Beispiele / Regel) | Wirkung |
|---|---|---|
| Gebirge | `ter ≥ 1.25` oder Liste: Schweiz, Österreich, Nepal, Bhutan, Afghanistan, Tadschikistan, Kirgisistan, Bolivien, Peru, Georgien, Armenien, Lesotho, Andorra, Liechtenstein … | Panzer −30 % Tempo, Infanterie +20 % Schaden, Artillerie +15 % Reichweite |
| Wüste | heutige `ARID`-Liste | Panzer +20 % Tempo, Luftwaffe +15 % Schaden |
| Dschungel | heutige `TROPIC`-Liste | Sicht und Reichweite −30 %, Infanterie +15 % Schaden, Panzer −20 % Tempo |
| Schnee/Taiga | Russland, Finnland, Schweden, Norwegen, Island, Kanada, Mongolei, Kasachstan (Nord) … | alle −20 % Tempo, Artillerie +10 % |
| Steppe | Ukraine, Kasachstan, Usbekistan, Turkmenistan, Argentinien … | Panzer +15 % Schaden |
| Felder | alle übrigen | keine |
| Stadt | Hauptstadt-Schlacht der Bosse | Verteidiger +30 % Lebenspunkte, Panzer −20 % Schaden |
| Strand | jeder Seeweg | Angreifer startet weiter hinten, Verteidiger +15 % Schaden in den ersten 30 s |

- **Aussehen:** Jedes Gelände bekommt einen eigenen Hintergrund: Himmel, Berge oder Hügel, Boden, Pflanzen (Tannen, Palmen, Dünen, Schnee, Gras, Häuserzeilen, Wasser mit Strand). Darauf aufbauen kann man den heutigen `bg`-Generator in `R3.setup`.
- **Vorbereitung:** Die Vorbereitung zeigt die Wirkung in einer Zeile, zum Beispiel „Gebirge: Panzer langsam, Infanterie stark“.

## Grafik: realistischer und brutaler (Wunsch des Nutzers)

Die Schlacht soll besser und realistischer aussehen und härter wirken. Es bleibt 2D in der Seitenansicht, aber deutlich detaillierter als heute.

- **Einheiten:**
  - Soldaten mit realistischeren Proportionen, Helm, Ausrüstung und Waffe
  - Panzer, Schützenpanzer, Artillerie, Hubschrauber und Jets mit erkennbarer Silhouette, Schattierung und Details: Ketten mit Laufrollen, Turm mit Rohr, Rotor
  - Bewegungen: Gehen, Laufen, Knien beim Schießen, Rückstoß beim Panzer
- **Licht und Tiefe:**
  - mehrere Ebenen, die sich beim Schwenk der Kamera unterschiedlich schnell bewegen
  - Dunst in der Ferne, Schatten unter Einheiten
  - Tageszeit (Morgen, Mittag, Abend, Nacht mit Leuchtspur und Mündungsfeuer)
- **Wetter je Gelände:** Schneefall, Staub in der Wüste, Regen im Dschungel, Nebel im Gebirge
- **Härte:**
  - Bluttreffer und Blutlachen
  - Explosionen schleudern Soldaten durch die Luft
  - Gefallene bleiben liegen
  - Panzer brennen aus und hinterlassen Rauchsäulen
  - Abgeschossene Flugzeuge stürzen brennend ab
  - Explosionen reißen Krater und Trümmerteile
  - Bei schweren Treffern wackelt die Kamera
  - Keine Verstümmelungsdetails: Die Härte entsteht durch Wucht, Blut und Zerstörung, nicht durch Nahaufnahmen.
- **Einstellung „Effekte“:** Im Menü stehen „Brutal“ (Standard) und „Ohne Blut“ zur Auswahl. Das ist für das Teilen über Teams gedacht; der Rest der Zerstörung bleibt in beiden Stufen.
- **Ton:** dichteres Gefechtsrauschen, Einschläge mit Nachhall, Rotoren und Jets im Vorbeiflug. Die Ton-Einstellung bleibt.
- **Leistung:**
  - Am Handy sollen es flüssige 30 Bilder pro Sekunde oder mehr bei etwa 120 Einheiten sein.
  - Blutlachen, Krater und Gefallene werden auf eine Höchstzahl begrenzt (die ältesten verblassen).

## Taktiken

| Taktik | Verhalten in der Schlacht | Stark in |
|---|---|---|
| Panzerkeil | Panzer zuerst und geballt, Infanterie folgt | Steppe, Wüste, Felder |
| Luftschlag zuerst | Jets und Hubschrauber greifen zuerst an, der Bodenvorstoß startet 15 s später, die Fähigkeit „Luftschlag“ zündet sofort | Wüste, gegen schwache Luftabwehr |
| Infanteriewelle | große Infanteriewellen, Panzer als Rückendeckung, die Fähigkeit „Sperrfeuer“ zündet früh | Gebirge, Dschungel, Stadt |
| Halten | eigene Truppen bleiben in der Stellung und lassen den Gegner kommen, Bonus +20 % Lebenspunkte | Verteidigung, gegen Stärkere |

- **Steuerung:** Die eigene Seite steuert eine KI nach der gewählten Taktik. Heute gibt es schon den Modus „Automatisch zu Ende“; der wird zur Steuerung nach Taktik.
- **Gegner:** Der Gegner wählt seine Taktik nach dem Gelände.
- **Chancen-Ampel:** Sie bezieht Taktik und Gelände mit ein.

## Imperium aufbauen

- **Geld:** Jedes Land bringt Einnahmen (wie heute: Rüstungshaushalt, gedeckelt durch Wirtschaftskraft).
- **Armee:** Einkaufspakete und automatisches Nachrüsten wie heute, ohne Profi-Einkauf.
- **Beute:** Nach einem Sieg laufen 25 % der gegnerischen Frontarmee zu dir über. Wird ein Land ganz erobert, wechseln auch seine Einnahmen.
- **Forschung:**
  - drei Zweige: Infanterie, Panzer und Artillerie, Luftwaffe
  - je 5 Stufen, jede Stufe +8 % Kampfkraft der Gattung
  - die Kosten steigen pro Stufe und sind an die eigenen Einnahmen gekoppelt, damit kleine Länder genauso schnell forschen können
- **Generäle:**
  - Man kauft sie einmalig und hat höchstens 2 im Einsatz.
  - Jeder bringt eine Fähigkeit mit, die in der Schlacht automatisch zündet, zum Beispiel:
    - „Blitzkrieg“: Panzer +25 % Tempo in den ersten 30 s
    - „Eiserne Verteidigung“: +25 % Lebenspunkte bei Verteidigung
    - „Luftmarschall“: ein zusätzlicher Luftschlag
    - „Feldarzt“: −20 % Infanterieverluste
- **Länderfähigkeiten:** Wer bestimmte Länder erobert, bekommt dauerhaft eine Fähigkeit:
  - Israel: Raketenabwehr (−30 % Schaden durch Artillerie und Luftschläge)
  - Russland: Artilleriesturm (+1 Sperrfeuer)
  - USA: Trägerschlag (+1 Luftschlag)
  - China: Massenheer (+20 % Infanterie in jeder Schlacht)
  - Deutschland: Panzerbau (Panzer −15 % Preis)
  - Türkei: Drohnen (der Luftschlag trifft stärker)

## Kleine Länder können gewinnen

- **Frontarmee:** Ein Gegner verteidigt sich immer nur mit seiner Frontarmee, also dem Anteil, der in diesem Land steht (wie heute `deployShare`). Bei großen Reichen ist das nur ein Teil des Ganzen.
- **Heimvorteil:** Das Kernland des Spielers verteidigt sich mit allem und mit Bonus ×1,5. Das ist heute schon so und bleibt.
- **Aufholbonus:** Solange der Spieler weniger Länder hat als der stärkste Rivale, bekommt er +25 % Einnahmen und +10 % Beute.
- **Gegenangriffe:** Großmächte greifen den Spieler höchstens alle 3 Monate an, und vorher kommt eine Warnung („China zieht Truppen an deiner Grenze zusammen“).
- **Ganze Reiche auf einmal (Entscheidung des Nutzers: kürzere Kampagne):**
  - Gehört ein Nachbarland zu einem KI-Reich mit mehreren Ländern, zeigen die Fronten zusätzlich die Karte „Hauptstadt von ⟨Reich⟩“. Die Schlacht findet in der Stadt statt. Die Hauptstadt verteidigt sich mit der ganzen Armee des Reichs ×1,5 (wie das Kernland des Spielers).
  - Wer sie gewinnt, bekommt **alle Länder dieses Reichs** auf einmal.
- **Bosse:** Die 5 stärksten Mächte sind Bosse. Ihre Hauptstadt-Karte erscheint erst nach einer gewonnenen Grenzschlacht im Gelände des Landes. Diese Grenzschlacht nimmt ihnen 30 % der Armee. Danach muss die Hauptstadt innerhalb von 3 Monaten fallen, sonst erholt sich der Boss, und es braucht wieder eine Grenzschlacht.
- **Freiwilliger Anschluss:** Jeden Monat kann sich ein kleines unabhängiges Nachbarland dem Spieler kampflos anschließen. Das geschieht mit 15 % Wahrscheinlichkeit, höchstens eines pro Monat, und nur bei Ländern mit weniger als 25 % der Stärke des Spielers. Im Bericht steht dann zum Beispiel: „Liechtenstein schließt sich deinem Reich an.“
- **Atomwaffen:** Sie spielen keine Rolle mehr; der heutige Atom-Rückschlag entfällt.

## Ziel und Ende

- **Sieg:** Weltherrschaft heißt alle Länder. Bei 60 % gibt es einen Zwischensieg „Supermacht“ mit Feier, danach geht es weiter.
- **Niederlage:** nur, wenn man das letzte Land verliert. Fällt das Kernland, verliert man den Heimvorteil, und das Imperium zieht in das größte verbliebene Land um.
- **KI-Rivalen:** Sie können nicht „die Welt gewinnen“. Sie wachsen, damit die Welt lebendig bleibt, beenden das Spiel aber nicht.

## Motivation

- **Sterne:** 1 Stern für einen Sieg, +1 für weniger als 30 % Verluste, +1 für einen Sieg unter 60 s Spielzeit (bei 1×).
- **Titel:** etwa „Herrscher über Europa“ und „Herrscher über Asien“. Die Kontinente kommen aus den Länderdaten; liegen sie dort nicht vor, ergänzt der Builder eine Kontinent-Tabelle.
- **Bericht:** Statistik des Imperiums: Länder, Siege, Niederlagen, größte Schlacht.

## Festlegungen nach der Builder-Prüfung (Entscheidungen von Claude, korrigierbar)

- **Ein Kampfmodell:** Angesehene Schlacht und „Ergebnis sofort“ nutzen dieselbe 2D-Simulation (`TB`). „Ergebnis sofort“ rechnet sie ohne Grafik in Sekundenbruchteilen zu Ende, auch mitten in einer laufenden Schlacht. Das abstrakte `battle()` bleibt nur für KI-gegen-KI-Kriege. Die Chancen-Ampel schätzt aus einigen schnellen Probeläufen der Simulation oder aus einer daraus abgeleiteten Formel. Die Abnahme-Kampagnen nutzen dieselbe Simulation ohne Grafik.
- **Verteidigungsschlachten:** Sie kommen zusätzlich zur eigenen Schlacht des Monats, nach ihr. Angegriffen wird ein Grenzland des Spielers. Es verteidigt sich mit seiner Frontarmee (`deployShare`); nur das Kernland verteidigt sich mit allem und ×1,5. Wer verliert, verliert dieses eine Land.
- **KI-Reiche:** Sie wachsen durch KI-Kriege. Ein KI-Reich kann höchstens 20 % aller Länder besitzen, dann hört es auf anzugreifen. Gewinnt ein KI-Reich ein Nachbarland des Spielers, zeigt die Fronten-Karte den neuen Besitzer und dessen Frontarmee.
- **Inselstaaten ohne Nachbarn** (z. B. Grenada, Kiribati): Sie bekommen zum Start genug Landungskapazität für den nächsten Seeweg. So hat jedes Startland mindestens eine Front.
- **Nach der Schlacht:**
  - Die 25 % Überläufer kommen von den **überlebenden** Verteidigern.
  - Läuft die Zeit ab, ohne dass der Angreifer durchbricht, hält der Verteidiger. Das zählt als Niederlage des Angreifers, beide Seiten behalten aber ihre Verluste nur anteilig, wie heute bei Zeitablauf.
  - Ein Unentschieden gibt es nicht.

## Was dem Builder überlassen bleibt

- die genauen Zahlen für Kosten, Kampfkraft und Wahrscheinlichkeiten; sie werden mit simulierten Kampagnen abgestimmt (siehe Abnahme)
- die Grafik der Gelände-Hintergründe im heutigen Stil
- die Gestaltung der Bildschirme im heutigen Stil: dunkel, gold als Akzentfarbe, die heutigen Schriften
- wie das Imperium in einer Liste statt auf der Karte dargestellt wird (Fronten-Karten, Bericht)

## Abnahme

- Mit simulierten Kampagnen mit festen Zufallszahlen und einem einfachen Spieler (greift jede Runde die Front mit den besten Chancen an, Nachrüsten an):
  - Österreich erreicht 60 % der Länder nach 40 bis 60 eigenen Schlachten (Entscheidung des Nutzers).
  - Indien und die USA schaffen es mit weniger Schlachten, etwa 25 bis 40.
  - Kein Lauf bleibt länger als 20 Monate ohne Eroberung stecken.
- Eine Schlacht dauert bei 1× im Mittel 90 bis 120 Sekunden.
- Jedes Gelände ist auf einem Bildschirmfoto klar erkennbar.
- Handy und Desktop haben kein waagerechtes Scrollen.
