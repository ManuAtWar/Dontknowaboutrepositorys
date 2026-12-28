# Das Tal

Ernstes 3D-Survival-Spiel in Godot 4.4 (GDScript). Eine Blutlinie, ein Tal. Bisher: Kapitel 1, „Allein“.

**Starten:** Godot 4.4 oder neuer öffnen, `project.godot` importieren, F5 drücken.

| Taste | Wirkung |
|---|---|
| W A S D, Maus | gehen, umsehen |
| Umschalt, Mausrad | rennen, Kameraabstand |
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
- `shaders/` Boden, Gras, Blätter, Wasser, Himmel
- `tools/make_assets.py` erzeugt alle Klänge und Texturen (numpy, scipy, Pillow)

**Testen:** `godot --headless res://tests/play.tscn` spielt das Kapitel durch und prüft die Regeln.

Schriften: Cormorant Garamond und Alegreya Sans (SIL Open Font License, siehe `assets/fonts`).
