# Bunker Zero: Die letzten 30 Tage

Zombie-Survival-Aufbauspiel fürs Handy. `index.html` im Browser öffnen, fertig: eine Datei, keine Abhängigkeiten, offline spielbar.

- `src/1-config.js`: alle Balancing-Werte, Räume, Forschung, Gegner
- `src/2-core.js`: Welt, Graben, Strom, Bewohner, Stundentakt
- `src/3-action.js`: Sound, Ausbruch, Angriffe, Expeditionen, Ereignisse
- `src/4-render.js`: Grafik (Canvas)
- `src/5-ui.js`: Menüs, Touch, Spielschleife
- `src/6-guide.js`: Tutorial, Ziele, Tipps, automatische Aufgaben
- `./build.sh` baut daraus `index.html` (benötigt Node)

## Godot-Fassung (`godot/`)

Neubau in Godot 4.5 mit Nahkampf-Ansicht, vier Waffen, frühen Nächten, Karten, Relikten und Musik. `godot/project.godot` im Editor öffnen und starten.

- `scripts/data.gd`, `data.json`: Werte, Waffen, Karten, Relikte
- `scripts/game.gd`: Spielregeln und Speichern
- `scripts/battle.gd`: Kampf, `scripts/world.gd`: Bunker, `scripts/ui.gd`: Menüs, `scripts/guide.gd`: Tutorial und Ziele
- `tools/export.sh [godot]`: baut Browser-Fassung und APK nach `godot/build` (Exportvorlagen, Android-SDK und die Variablen `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD` nötig)
- `godot --headless --path godot res://tests/bot.tscn -- --runs=1 --skill=0.5`: spielt automatisch ganze Durchläufe
- `godot --headless --path godot res://tests/save.tscn`: prüft das Speichern
- `res://tests/shots.tscn -- --out=ORDNER` mit `--fixed-fps 60`: spielt Tutorial und Kampf durch und macht Bilder
