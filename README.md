# TOTENWACHT

Ein Wellen-Survival-Shooter gegen Untote im Browser (Three.js) – inspiriert vom Spielprinzip klassischer Koop-Zombie-Modi:
Runden überleben, Punkte sammeln, die Karte freischalten, aufrüsten und zwischen den Wellen beim Händler einkaufen.

## Starten

Einfach `index.html` im Browser öffnen (Chrome/Edge/Firefox, Internetverbindung nötig, weil Three.js vom CDN geladen wird).

Alternativ über einen lokalen Server:

```bash
python3 -m http.server 8000
```

und dann `http://localhost:8000` öffnen.

## Steuerung

| Taste | Aktion |
|---|---|
| W A S D | Bewegen |
| Shift | Sprinten |
| Leertaste | Springen |
| Linke Maus | Schießen |
| Rechte Maus | Zielen (ADS) |
| R | Nachladen |
| E | Kaufen / Benutzen – **halten** an Fenstern zum Reparieren der Barrikade |
| V | Messer |
| G | Granate |
| 1 / 2 / Q / Mausrad | Waffe wechseln |
| N | In der Pause zwischen den Wellen sofort die nächste Welle starten |
| Esc | Pause |

## Spielprinzip

**Runden & Punkte**
- Unendliche Wellen, die immer größer und zäher werden. Treffer geben +10, Kills +60, Kopfschuss-Kills +100, Messer-Kills +130.
- Untote steigen vor den Fenstern aus dem Boden, reißen die Bretter ab und klettern hinein. Halte **E**, um Bretter wieder anzubringen (gibt Punkte).
- Jede 5. Welle erscheint **Der Schlächter** – ein Boss mit Sturmangriff und Bodenstampfer.

**Karte** – vier Bereiche, die per Tür freigekauft werden:
Bunker (Start) · Innenhof · Lagerhalle · Kapelle

**Kaufbare Dinge**
- **Wandwaffen** (Kreidezeichnungen): MP-K, Schrot 12, STG-R Sturmgewehr, Falke DMR. Nochmal kaufen = Munition zum halben Preis.
- **Zufallskiste** (950): zufällige Waffe, darunter Säge LMG, Donner-Werfer (Raketenwerfer) und die Wunderwaffe **Funkenstrahler** (Kettenblitz).
- **Perk-Automaten** (max. 4): Eisenhaut (doppelte LP), Schnellhand (schnelles Nachladen), Doppelfeuer (Feuerrate), Zweite Chance (Selbst-Wiederbelebung), Leichtfuß (endlos sprinten).
- **Verstärker** (5000): verbessert die aktuelle Waffe (mehr Schaden, größeres Magazin, neuer Name).

**Händler & Klassen**
- Nach jeder Welle gibt es 30 Sekunden Pause. Der **Händler** im Bunker verkauft dann Munition, Panzerweste, Granaten, Erste Hilfe und Waffen.
- Vor dem Spiel wählst du eine **Klasse** mit eigenen Boni und Händlerrabatt: Kommando, Scharfschütze, Unterstützer, Sanitäter, Sprengmeister, Berserker.
- Die **Panzerung** fängt 70 % des Schadens ab.
- **Zeitlupe**: Kopfschuss-Kills und Kill-Serien können eine kurze Zeitlupe auslösen.

**Die Geschichte von Totenwacht**
- Auf der Karte liegen **5 Tonbänder** auf kleinen Kisten (rote Lampe blinkt). Mit **E** abspielen – mit Stimme (Sprachausgabe des Browsers), Bandrauschen und Untertiteln.
- Sie erzählen, was in der Festung passiert ist: Dr. Ilse Brandt, Feldwebel Hartmann, Lagerist Oskar Lenz und Kaplan Weiß – und die **Nachtglocke**, die die Toten weckt.
- Jedes Band gibt 250 Punkte, alle fünf zusammen +2500 und eine Munitionskiste.

**Gegnertypen**
| Gegner | Ab Welle | Besonderheit |
|---|---|---|
| Schlurfer | 1 | Wird mit der Zeit schneller (schlurfen → joggen → rennen) |
| Sprinter | 3 | Sehr schnell, wenig Leben |
| Spucker | 4 | Wirft Säure aus der Distanz, hinterlässt Pfützen |
| Bomber | 5 | Explodiert neben dir – oder wenn er stirbt (trifft auch andere Untote) |
| Koloss | 6 | Riesig und zäh; wird bei halber Lebensenergie **wütend** und rennt |
| Der Schlächter | 5, 10, 15 … | Boss |

**Power-ups** (zufällig von Untoten fallen gelassen)
Munitionskiste · Todesstoß (One-Hit-Kills) · Doppelte Punkte · Feuersturm (tötet alle) · Zimmermann (repariert alle Barrikaden)

## Technik

- Eine einzige Datei: `index.html` (HTML, CSS und JavaScript-Modul).
- 3D mit [Three.js](https://threejs.org) 0.170, alle Texturen und Sounds werden prozedural erzeugt – keine externen Assets.
- Realistische Materialien: Farbe, Relief (Normal-Map) und Rauheit/Metall werden beim Start per Code erzeugt (Ziegel, Beton mit nassen Pfützen, Kopfsteinpflaster, Holz, rostiges Metall, Haut, zerrissener Stoff).
- Grafikstufen im Menü (**Niedrig / Mittel / Hoch / Ultra**):
  - Mittel: Bloom (Leuchten), Farbkorrektur, Vignette, Filmkorn, chromatische Aberration
  - Hoch: zusätzlich weiche Schatten (Taschenlampe, Mond) und Umgebungsverschattung (GTAO)
  - Ultra: höhere Auflösung, schärfere Schatten, Schatten auch von Deckenlampen
- Atmosphäre: Hängelampen mit Lichtkegeln, schwebender Staub, Bodennebel, Sternenhimmel mit Mond, Spiegelungen auf Metall und Pfützen.
- Zombies in verschiedenen Outfits (Arbeiter, Soldat, Arzt, Anzug, Zivilist) mit Zähnen, Kiefer, Haaren und freiliegenden Rippen; jeder Typ hat eigene Merkmale (Bomber mit Gasflasche, Koloss mit Eisenmaske, Schlächter mit Sack-Kapuze und Fleischerbeil).
- Lebendige Animationen: Hinken, Kopfzucken, Ausholen vor dem Schlag, Taumeln bei harten Treffern, echtes Umkippen beim Tod. Kopfschüsse köpfen, Explosionen reißen Arme ab, schleudern Körper weg oder machen Zombies zu Kriechern.
- Zombie-KI: Wegfindung mit Diagonalen und abgekürzten Ecken, Flankieren, Vorhalten auf laufende Spieler, Ausfallschritte. Sprinter schreien beim ersten Sichtkontakt und schlagen Haken, wenn man auf sie zielt; Spucker halten Abstand; festhängende Zombies weichen aus.
- Realistische Optik: gescannte Fototexturen (Ziegel, Beton, Pflaster, Holz, Rost), echtes HDRI-Umgebungslicht, Requisiten-Modelle (Kistenstapel, Fässer, Generator, Kanister, Hängelampen, Neonröhren), flackerndes Licht mit Aussetzern und Einschusslöcher. Alle Assets sind CC0 von Poly Haven, siehe [`assets/CREDITS.md`](assets/CREDITS.md). Nach Änderungen in `assets/props/` einmal `python3 tools/pack-assets.py` ausführen.
- Blut und Rauch: Treffer spritzen Blut an Wände (mit Laufspuren) und auf den Boden, in den Lichtkegeln der Lampen hängen Rauchschwaden und glitzernder Staub.
- Klang: Raumhall (im Bunker stark, draußen schwach), Schüsse mit Knall und tiefem Druck.
- Nachladeanimationen: Magazin raus und rein, bei leerem Magazin fällt es zu Boden und der Verschluss wird gezogen, die Pistole bleibt offen, das LMG öffnet den Deckel, die Schrotflinte lädt Patrone für Patrone (mit Schuss unterbrechbar) und pumpt nach jedem Schuss. Hülsen fliegen, jeder Handgriff hat ein Geräusch, ein Balken zeigt den Fortschritt.
- **Zombie-Modell aus Blender:** Der Zombie wird per Skript in Blender gebaut (`tools/blender/mh_zombie.py`) – auf Basis des realistischen MakeHuman-Grundmodells (CC0): echte Anatomie und Gesicht, abgemagerter alter Körper, eingefallene Wangen, Augenringe, gefletschter Mund mit Zähnen, trübe Augen, Rippen unter der Haut, aufgerissene Flanke mit Rippenknochen, Bisswunde am Hals, zerrissenes Hemd und Hose, Stiefel, schütteres Haar. Gebackene 2K-Texturen (Haut mit Leichenflecken, Adern, Blutergüssen und Blut; Normal-Map; Rauheit; Umgebungsverdeckung), professionelles Skelett mit 52 Knochen inkl. Finger und 7 Animationen (Stehen, Schlurfen, Rennen, Angriff, Schrei, Tod, Aufstehen).
- **Echte animierte Zombie-Modelle (optional):** Figuren und Animationen (z. B. von Mixamo) in `models/zombie/` ablegen und mit `python3 tools/embed-models.py` verpacken – Anleitung in [`models/zombie/README.md`](models/zombie/README.md). Animationen für Gehen, Rennen, Angriff, Sterben, Schreien, Aufstehen werden automatisch erkannt; Kopfschüsse treffen den echten Kopf-Knochen. Ohne Modelle werden die eingebauten Zombies benutzt.
- Pfadfindung der Untoten über ein Flussfeld auf dem Kartenraster.
- Einstellungen und Rekord werden im `localStorage` des Browsers gespeichert.
