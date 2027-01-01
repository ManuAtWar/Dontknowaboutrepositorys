# Das Tal

Ernstes 3D-Survival-Spiel in Godot 4.4 (GDScript). Eine Blutlinie, ein Tal. Bisher: Epoche 1, „Die ersten Menschen“, mit fünf Kapiteln: Allein, Der Jäger, Das Lager, Der Rauch, Die Blutnacht.

Man fängt bei allem als Dummbolzen an und wird nur durch Tun besser: Dummbolzen, Tollpatsch, Lehrling, Könner, Meister. Rezepte entdeckt man durch Ausprobieren. Am Ende der Epoche gehen drei Fähigkeiten in die DNA über.

**Starten:** Godot 4.4 oder neuer öffnen, `project.godot` importieren, F5 drücken.

| Taste | Wirkung |
|---|---|
| W A S D, Maus | gehen, umsehen |
| Umschalt, Mausrad | rennen, Kameraabstand |
| Linke Maustaste | zuschlagen: Bäume fällen, Felsen und Büsche zerbrechen. Fallendes verletzt dich und Tiere |
| Rechte Maustaste | decken; mit Speer oder Bogen zielen, dann links halten (ausholen, spannen) und loslassen |
| 1 bis 5 | Hand, Axt, Speer, Fackel, Bogen |
| Strg, Leertaste | schleichen, ausweichen |
| E | nehmen (sofort, auch im Laufen), trinken, zerlegen, braten, Holz nachlegen, besondere Funde aufheben |
| C, G, V | essen, Wasserschlauch, Wunde verbinden |
| X | Aufgabe für den Bruder |
| Q | Steine schlagen (2 Steine) |
| F halten | Feuer reiben (4 Äste, 2 Trockengras) |
| R | rasten, schlafen |
| Tab, Esc | Sachen, Ausprobieren und Können; Pause |

**Kapitel 6, der Berg:** Im Osten führt ein Loch in eine große Höhle (nur mit Fackel). Dort wohnt ein Bär, dort liegt rote Erde, und mit E malt man an die hinterste Wand, was man erlebt hat. Tiere leben ihr eigenes Leben: Hyänen jagen Gazellen, Geier zeigen den Riss.

**Epoche 2, die Eiszeit:** Nach Kapitel 6 springt man im Fenster (Tab) 40.000 Jahre weiter, oder man wählt im Hauptmenü „In der Eiszeit beginnen“. Bis zu drei Gaben, die Ruine der Hütte und die Höhlenbilder bleiben. Das alte Leben wird in `tal_vorher.json` aufgehoben und ist über „Zurück ins vorige Leben“ erreichbar. Kapitel: Das weiße Tal, Die Kälte, Der Wolf der blieb, Die Hand im Berg, Der Berg der geht (Mammutjagd mit Fallgrube und Fackel), Die Sippe (Ina, Bero und Lu, Mammuthütte, Geschichten am Feuer; X nimmt Bero mit). Neu sind Schnee essen (G), Eis aufschlagen und fischen (E, Speer in der Hand), Nadel, Fellkleidung, Schneeschuhe und ein junger Wolf als Gefährte.

**Epoche 3, die ersten Bauern (8000 v. Chr.):** Nach dem Ende der Eiszeit springt man im Fenster (Tab) weiter, oder man wählt im Hauptmenü „Bei den ersten Bauern beginnen“. Kapitel: Das grüne Tal, Die Saat, Was nachts kommt (Wildschweine rammen den Zaun), Der erste Hund (und zwei Schafe), Brot (ernten, mahlen, backen, teilen), Der Sturm, Das Dorf gehört euch. Zaun, Tor und Haus bestehen aus einzelnen Teilen: Jedes bricht für sich, auch durch eigene Schläge, und wird mit E genau dort geflickt (Ast oder Trockengras). Durch ein Loch im Zaun laufen Schafe davon und kommen Wildschweine herein.

**Aufbau**
- `scripts/bauern.gd` Epoche 3: Korn, Felder, Hund, Schafe, Wildschweine, Sturm, Dorf, Kapitel
- `scripts/stueck.gd` Epoche 3: Zaun, Tor und Haus aus einzelnen Teilen, die brechen und geflickt werden
- `scripts/eiszeit.gd` Epoche 2: Kälte, Eis, Spuren, Wolf, Kapitel
- `scripts/mammut.gd`, `sippe.gd` Mammutherde und Mitbewohner der Eiszeit
- `scripts/hoehle.gd`, `wild.gd` Höhle mit Bildern; Jagd der Tiere untereinander
- `scripts/main.gd` Ablauf, Körper, Handlungen, Leopard, Geschichte, Speichern
- `scripts/world.gd` Gelände, Fluss, Pflanzen, Himmel, Tageslauf, Grafikstufen
- `scripts/human.gd`, `beast.gd`, `campfire.gd`, `hud.gd` Figur, Tiere, Feuer, Anzeige
- `scripts/breaker.gd` Zerstörung: Würfelgitter, Bruchstücke, Physik
- `scripts/survival.gd` Epoche 1: Lernen, Rezepte, Kampf, Bauen, Rudel, Fremde, Bruder, Wetter, Kapitel
- `scripts/werk.gd` Fenster für Sachen, Ausprobieren, Können und DNA
- `scripts/funde.gd` besondere Fundstücke: Obsidianklinge, Grasmantel, Kette
- `scripts/geschoss.gd`, `bogen.gd` Flug, Einschlag und Blutspur von Speer und Pfeil
- `scripts/bauten.gd` Formen für Werkzeuge und Bauwerke
- `scripts/mood.gd` Vögel, Staub, Nebel, Glühwürmchen
- `shaders/` Boden, Gras, Blätter, Wasser, Himmel
- `tools/make_assets.py` erzeugt alle Klänge und Texturen (numpy, scipy, Pillow)

**Weitere Tests:** `tests/hoehle.tscn`, `tests/tiere.tscn`, `tests/epoche2.tscn` (Zeitsprung und Eiszeit), `tests/epoche3.tscn` (die ersten Bauern), `tests/fisch.tscn` (Fische fangen).

**Testen:** `godot --headless res://tests/play.tscn` spielt das Kapitel durch und prüft die Regeln. `tests/epoche1.tscn` spielt Kapitel 2 bis 5 durch. `tests/break.tscn` prüft die Zerstörung (der Test mit dem fallenden Stamm schwankt manchmal).

Figur: Körper, Haut, Augen und Skelett aus MakeHuman/MPFB (CC0). Fellkleid, Haare und Bart baut `tools/figur_bauen.py` in Blender. Fellkleidung, Ina und Lu baut `tools/pelz_bauen.py`; das Haar zeichnet `shaders/pelz.gdshader` in Schichten.

Tiere: Gazelle, Leopard und Hyäne sind selbst gemacht, `tools/tiere_bauen.py` baut Form, Skelett und Fell in Blender.

Schriften: Cormorant Garamond und Alegreya Sans (SIL Open Font License, siehe `assets/fonts`).
