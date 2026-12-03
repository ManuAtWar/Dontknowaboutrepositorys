# Terra Dominium – Paket 1: Einfacher bedienen (Einfach-Modus)

Stand: 3. Dezember 2026 · Spiel: Artifact „Terra Dominium“ (https://claude.ai/artifact/PUET5gHKz3yznZrpt8WKo1), eine einzelne HTML-Datei (~1 MB).

## Warum

Der Spieler findet die Oberfläche zu voll. Beim Durchklicken fiel auf:

- Oben stehen 5 Kennzahlen und 4 Knöpfe; am Handy wird der Reichsname abgeschnitten.
- Das Länderfenster hat 4 Angriffsknöpfe („Angreifen!“, „3D-Schlacht“, „Planen…“, „Luftschlag“) und darunter lange Tabellen.
- Der Einkauf hat 14 Zeilen mit je drei Plus-Knöpfen.
- Die Anleitung sagt „Tippe ein rot umrandetes Land an und drücke Angreifen!“, aber als Deutschland steht gegen Polen in Runde 1 „Sehr riskant“. Der erste Rat führt in eine Niederlage.
- „3D-Schlacht“ heißt noch so, obwohl die Schlacht seit dem letzten Update 2D ist.

Er hat alle sieben Vereinfachungs-Ideen gewählt (1–7) und mir die Details überlassen. Dieses Paket ist die Grundlage für die späteren Pakete (Belohnungen, Selbst kämpfen, neue Einheiten, Strategie, Mit Freunden), damit neue Funktionen nicht in einer ohnehin vollen Oberfläche landen.

## Ziele

1. Der Kernablauf „Land antippen → angreifen → Runde beenden“ braucht so wenig Tipps wie möglich und ist ohne Lesen von Tabellen verständlich.
2. Auf einen Blick sieht man, wo man gewinnen kann (Ampel).
3. Einkaufen geht mit wenigen großen Knöpfen, wahlweise automatisch.
4. Neue Spieler gewinnen ihre erste Schlacht.
5. Am Handy (Hochformat, ~390 px) bleibt die Karte sichtbar und alles ist mit dem Daumen erreichbar.

## Nicht-Ziele

- Keine Änderung an Spielmechanik, Balance, KI, Kartenzeichnung oder 2D-Schlachtansicht (außer Beschriftungen).
- Keine neuen Spielfunktionen aus den späteren Paketen.
- Kein neues Design-System; Farben, Schriften und dunkles Thema bleiben.

## Anti-Ziele (wäre ein Fehlschlag, auch wenn es technisch läuft)

- Der Profi-Modus verliert irgendetwas, das es heute gibt.
- Im Einfach-Modus ist etwas, das man zum Gewinnen braucht, nicht mehr erreichbar (z. B. Marine für Inseln, Befestigungen, Luftschläge).
- Der Grundablauf braucht mehr Tipps als heute.
- Bestehende Spielstände laden nicht mehr.

## Rahmen

- Eine HTML-Datei, kein Build-Schritt; Bibliotheken nur von den erlaubten CDNs (d3, topojson wie bisher).
- Spielstand in `localStorage` (`terra-dominium-v2`), Einstellungen in `td-cfg`. Neue Felder bekommen Standardwerte, alte Spielstände laden weiter.
- Deutsch, dunkles Thema, Handy-Hochformat und Desktop.

## Ansätze

| Ansatz | Vorteil | Nachteil |
|---|---|---|
| **A. Einfach-Modus als zusätzliche Ansicht über dem bestehenden Code, umschaltbar auf Profi (gewählt)** | Profi bleibt 1:1 erhalten; nutzt die vorhandenen Funktionen (`battle`, `quickCommit`, `launch`, `startTactical`, `showForces`, Spielstand) | Zwei Darstellungen pflegen |
| B. Oberfläche komplett ersetzen | Nur eine Darstellung | Widerspricht Idee 7 (Profi-Schalter), Details gehen verloren |
| C. Eigene „Lite“-Version als neues Artifact | Kein Risiko für das Original | Zwei Spiele laufen auseinander, Spielstände getrennt, doppelte Pflege |

Gewählt: **A**. Der Spieler hat mir die Umsetzung überlassen; A ist die einzige Variante, die Idee 7 erfüllt und nichts wegnimmt.

## Design

### 0. Schalter und Grundregeln (Idee 7)

- Neue Einstellung `CFG.ui = 'simple' | 'pro'`, Standard `'simple'` (auch für bestehende Spieler). In den Einstellungen ganz oben: „Ansicht: Einfach · Profi“.
- `document.documentElement.dataset.ui` spiegelt den Modus; Einfach-Elemente werden über CSS und eigene Render-Zweige ein- und ausgeblendet. Profi = heutiger Zustand.
- Neue Einstellung `CFG.battle = 'ask' | 'watch' | 'quick'`, Standard `'ask'` („Schlacht ansehen oder sofort auswerten?“).
- In beiden Modi heißt „⚔ 3D-Schlacht“ künftig „⚔ Schlacht ansehen“.

### 1. Ein Angriffsknopf mit Ampel (Ideen 1 und 5)

Länderfenster eines angreifbaren Landes im Einfach-Modus:

```
Polen                                   ×
[Rang #22] [Bunkerlinie I]
Du  ██████░░░░░░░░  Polen
( Vorsichtig | Normal | Alles rein )
[ ● ANGREIFEN · riskant            ]   ← Farbe = Ampel
Fortschritt +0 %
Mehr ▾   (Nur Luftschlag · Genau planen · Details)
```

- **Drei Stufen** statt Schieberegler: Vorsichtig = Heer 35 %, Luftwaffe 40 %, Marine 40 %; Normal = 60/70/70 (heutiger Standard); Alles rein = 100/100/100. Die gewählte Stufe wird wie heute in `S.prefs` gespeichert, ist also auch im Profi-Modus wirksam. Liegen die gespeicherten Werte auf keiner Stufe, wird keine Stufe markiert, bis man eine wählt.
- **Ampel** aus dem vorhandenen Probelauf `battle(..., dry = true)` mit dem aktuellen Einsatz: grün ab Verhältnis 1,4 („Überlegen“/„Erdrückend“), gelb 0,9–1,4 („Ausgeglichen“), rot unter 0,9 oder bei verlorener Seeschlacht („Sehr riskant“). Text auf dem Knopf: „Angreifen · gute Chancen / knapp / riskant“.
- **Balken „Du gegen Polen“**: Anteil Angriffs- zu Verteidigungsstärke aus demselben Probelauf (Landphase `a` / (`a` + `d`)).
- **Nach dem Tippen** (bei `CFG.battle = 'ask'`): kleines Auswahlfenster „Schlacht ansehen“ (→ `startTactical`) oder „Sofort auswerten“ (→ `launch`), mit Häkchen „Nicht mehr fragen“ (setzt `CFG.battle`). Bei Seewegen ohne Bodentruppen an Land bleibt das heutige Verhalten.
- **„Mehr ▾“** klappt auf: „Nur Luftschlag“ (heutiger Luftschlag mit Standardeinsatz und eigener Ampel, ein Tipp), „Genau planen“ (heutiges Planungsfenster mit Reglern) und „Details“.
- Profi-Modus: heutiges Länderfenster mit umbenanntem Schlacht-Knopf.

### 2. Ampel auf der Karte (zu Ideen 1 und 6)

- Im Einfach-Modus werden angreifbare Länder nicht mehr einheitlich rot gestrichelt umrandet, sondern grün, gelb oder rot nach derselben Ampel (aktuelle Stufe). Die Schätzungen werden in `computeAttackable()` mitberechnet und bei Stufenwechsel, Einkauf, Lieferung und Rundenende neu berechnet.
- Die Legende unten links entfällt im Einfach-Modus; stattdessen erklärt die erste Runde die Farben.

### 3. Schlanke Leisten (Idee 2)

```
■ Reich Deutschland                        
22,1 Mrd $ (+7,4)   1 / 118    [Runde beenden]
─────────────── Karte ───────────────
[ Karte ] [ Armee ] [ Bericht ] [ Menü ]   ← unten, groß
```

- Oben nur: Name, Geld (Einnahmen klein daneben), Länder x / Ziel, „Runde beenden“. Weltbevölkerung und „Stärkster Rivale“ entfallen oben (stehen im Bericht).
- Unten auf allen Bildschirmgrößen eine Leiste mit 4 großen Knöpfen: **Karte** (Länderfenster schließen, auf eigenes Reich zoomen), **Armee** (Einkauf), **Bericht** (heutiger Lagebericht, oben ergänzt um die Rangliste), **Menü** (Einstellungen inkl. Ton). Am Desktop als schmale, mittig schwebende Leiste.
- Rangliste oben rechts und Zoom-Knöpfe werden im Einfach-Modus ausgeblendet (Zoomen per Finger/Mausrad bleibt; „Karte“ ersetzt den Heim-Knopf). Der Nachrichtenstreifen zeigt höchstens 2 Meldungen.
- Am Handy wird das Länderfenster auf höchstens ~45 % der Höhe begrenzt, damit die Karte sichtbar bleibt.

### 4. Kürzeres Länderfenster (Idee 3)

- Feindliches Land: siehe Skizze in Abschnitt 1. Alles andere (Bevölkerung, BIP, Militärbudget, Gelände, Streitkräfte-Tabellen, Technologie, Waffensysteme, Angriffsweg) liegt unter „Details“.
- Eigenes Land: Name, die drei Stärke-Kästchen (Boden/Luft/See), Knopf „Armee verstärken“ (öffnet Einkauf) und die drei Befestigungen wie heute; der Rest unter „Details“.

### 5. Einkauf in Paketen (Idee 4)

```
Armee · Kasse 22,1 Mrd $
[ Automatisch nachrüsten   ○ aus ]
┌ Infanterie ───────┐ ┌ Panzer ───────────┐
│ +31.000 Soldaten  │ │ +120 Panzer, …    │
│ 1,8 Mrd $ [Kaufen]│ │ 1,8 Mrd $ [Kaufen]│
└───────────────────┘ └───────────────────┘
┌ Luftwaffe ────────┐ ┌ Marine ───────────┐
…
Technik verbessern (+2) · 5,3 Mrd $
Mehr ▾ (Rüstungsetat · Profi-Einkauf)
```

- **Paketwert** passt sich dem Haushalt an: 25 % der Monatseinnahmen, mindestens 0,3 Mrd $, auf zwei gültige Stellen gerundet. Jeder Knopf kauft 1 Paket; ein zweiter Knopf „5×“ kauft fünf.
- **Inhalt nach Wertanteil**: Infanterie = 100 % Soldaten; Panzer = 45 % Kampfpanzer, 35 % Schützenpanzer, 10 % Rohrartillerie, 10 % Raketenartillerie; Luftwaffe = 70 % Kampfflugzeuge, 30 % Kampfhubschrauber; Marine = 35 % amphibische Schiffe, 35 % Fregatten, 15 % Korvetten, 15 % U-Boote. Stückzahlen werden abgerundet; mindestens 1 Stück der Haupteinheit. Bomber, Flugzeugträger und Zerstörer gibt es nur im Profi-Einkauf.
- Gekauft wird wie heute über `S.queue` (Lieferung nächste Runde).
- **Automatisch nachrüsten** (`S.autoBuy`, Standard aus): Am Rundenende werden 50 % des Geldes ausgegeben, verteilt 30 % Infanterie, 35 % Panzer, 25 % Luftwaffe, 10 % Marine (Marine nur, wenn man ein Küstenland besitzt; sonst geht der Anteil an Panzer). Eine Meldung nennt, was bestellt wurde.
- „Technik verbessern“ bleibt sichtbar; Rüstungsetat und der heutige Einzel-Einkauf liegen unter „Mehr“.

### 6. Geführte erste Runde und fairer Start (Idee 6)

- Nur bei neuen Spielen im Einfach-Modus ersetzt eine geführte Runde das Textfenster mit 5 Punkten. Ein dunkler Schleier mit Aussparung hebt jeweils ein Element hervor; eine Sprechblase sagt, was zu tun ist; „Überspringen“ ist immer sichtbar.
  1. „Tippe auf **Tschechien**“: Pfeil und Puls auf dem empfohlenen Ziel.
  2. „Drück auf **Angreifen**“ (Knopf im Länderfenster).
  3. Nach der Schlacht: „Jetzt sind die anderen dran: **Runde beenden**.“
  4. Nach der KI-Runde: „Unter **Armee** kaufst du Nachschub.“ Danach ist die Führung vorbei.
- **Empfohlenes Ziel** (verfeinert beim Planen, meine Entscheidung): Unter den erreichbaren Ländern, die bei Stufe „Normal“ grün sind, gewinnt eines mit Landgrenze oder Meerenge vor einem über See, danach das bevölkerungsreichste (für Deutschland: Niederlande statt Monaco über See oder Luxemburg). Ist keines grün, dasselbe mit „Alles rein“ (dann wird diese Stufe eingestellt). Ist auch dann keines grün, das gelbe Land mit dem besten Verhältnis. Ist alles rot oder nichts erreichbar (z. B. Costa Rica, Island), beginnt die Führung bei Schritt 4 mit dem Hinweis, dass die Armee noch zu schwach ist.
- Fortschritt in `S.tut` (Zahl oder `'done'`), damit ein Neuladen mitten in der Führung weitermacht.
- Im Profi-Modus bleibt das heutige Textfenster.

## Was ich (als Umsetzer) noch entscheide

- Die untere Leiste ist während Startbildschirm, Schlachtansicht und offenen Fenstern ausgeblendet bzw. verdeckt (Schlacht liegt mit z-index 18 darüber).
- Länder, die nur über See erreichbar sind, behalten ihre gepunktete Umrandung, aber in Ampelfarbe.
- Neue Einstellungsfelder werden beim Laden mit `CFG_DEF` zusammengeführt, damit gespeicherte Einstellungen gültig bleiben.
- Genaue Texte, Abstände, Farbtöne der Ampel innerhalb des bestehenden Themas.
- Optik der Hervorhebung in der geführten Runde und genaue Position der Sprechblasen.
- Wo genau im Rundenablauf das automatische Nachrüsten greift (nach Einnahmen, vor den KI-Zügen), sobald ich `endTurn()` im Detail gelesen habe.

## Prüfung vor der Veröffentlichung

- Neues Spiel (Deutschland) im Einfach-Modus: geführte Runde komplett durchspielen, empfohlenes Ziel muss grün oder gelb sein, erste Schlacht gewinnbar.
- Angreifen mit allen drei Stufen, beiden Schlachtarten und „Nicht mehr fragen“; Luftschlag über „Mehr“.
- Pakete kaufen, automatisch nachrüsten über 3 Runden; Lieferung kommt an.
- Umschalten auf Profi: alles wie vorher (Regler, Einzel-Einkauf, Legende, Rangliste, Zoom-Knöpfe, Textanleitung).
- Alten Spielstand laden.
- Am Handy (390 × 844) und am Desktop (1280 × 800) per Screenshot; keine Fehler in der Konsole.
