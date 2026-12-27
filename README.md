# Bunker Zero: Die letzten 30 Tage

Zombie-Survival-Aufbauspiel fürs Handy. `index.html` im Browser öffnen, fertig: eine Datei, keine Abhängigkeiten, offline spielbar.

- `src/1-config.js`: alle Balancing-Werte, Räume, Forschung, Gegner
- `src/2-core.js`: Welt, Graben, Strom, Bewohner, Stundentakt
- `src/3-action.js`: Sound, Ausbruch, Angriffe, Expeditionen, Ereignisse
- `src/4-render.js`: Grafik (Canvas)
- `src/5-ui.js`: Menüs, Touch, Spielschleife
- `src/6-guide.js`: Tutorial, Ziele, Tipps, automatische Aufgaben
- `./build.sh` baut daraus `index.html` (benötigt Node)
