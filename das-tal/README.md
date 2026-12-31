# Das Tal

Ernstes 3D-Survival-Spiel in Godot 4.4 (GDScript). Eine Blutlinie, ein Tal. Bisher: Kapitel 1, „Allein“.

**Starten:** Godot 4.4 oder neuer öffnen, `project.godot` importieren, F5 drücken.

| Taste | Wirkung |
|---|---|
| W A S D, Maus | gehen, umsehen |
| Umschalt, Mausrad | rennen, Kameraabstand |
| Linke Maustaste | zuschlagen: Bäume fällen, Felsen und Büsche zerbrechen. Fallendes verletzt dich und Tiere |
| E | nehmen, trinken, Holz nachlegen |
| C | Beeren essen |
| Q | Steine schlagen (2 Steine) |
| F halten | Feuer reiben (4 Äste, 2 Trockengras) |
| R | rasten, schlafen |
| Tab, Esc | Körper spüren, Pause |

**Aufbau**
- `scripts/main.gd` Ablauf, Körper, Handlungen, Leopard, Geschichte, Speichern
- `scripts/world.gd` Gelände, Fluss, Pflanzen, Himmel, Tageslauf, Grafikstufen
- `scripts/human.gd`, `beast.gd`, `campfire.gd`, `hud.gd` Figur, Tiere, Feuer, Anzeige
- `scripts/breaker.gd` Zerstörung: Würfelgitter, Bruchstücke, Physik
- `scripts/mood.gd` Vögel, Staub, Nebel, Glühwürmchen
- `shaders/` Boden, Gras, Blätter, Wasser, Himmel
- `tools/make_assets.py` erzeugt alle Klänge und Texturen (numpy, scipy, Pillow)

**Testen:** `godot --headless res://tests/play.tscn` spielt das Kapitel durch und prüft die Regeln. `tests/break.tscn` prüft die Zerstörung.

Figur: Körper, Haut, Augen und Skelett aus MakeHuman/MPFB (CC0). Fellkleid, Haare und Bart baut `tools/figur_bauen.py` in Blender.

Schriften: Cormorant Garamond und Alegreya Sans (SIL Open Font License, siehe `assets/fonts`).
