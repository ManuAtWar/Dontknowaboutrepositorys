# Zombie-Modelle

**Aktuell:** `totenwacht_zombie.glb` – unser eigener Zombie, in Blender gebaut (Skript `tools/blender/mh_zombie.py`, kein Mixamo).
Grundlage ist das realistische Menschen-Grundmodell von **MakeHuman** (Lizenz CC0, frei nutzbar):
Körperformen, Skelett mit 52 Knochen (inkl. Finger) und Gewichtung stammen daraus; daraus formt das Skript
den Zombie (abgemagert, eingefallenes Gesicht, aufgerissene Flanke, Bisswunde, zerrissene Kleidung, Stiefel),
backt die Texturen und erzeugt 7 Animationen.

Neu bauen:

```bash
pip install bpy
pip download makehuman --no-deps -d mh && cd mh && unzip -q makehuman-*.whl && cd ..
git clone --depth 1 --filter=blob:none --sparse https://github.com/makehumancommunity/mpfb2
git -C mpfb2 sparse-checkout set src/mpfb/data/3dobjs src/mpfb/data/rigs/standard
python tools/blender/mh_zombie.py -- mpfb2/src/mpfb/data mh/makehuman/data/targets.npz models/zombie/totenwacht_zombie.glb 2048
python3 tools/embed-models.py
```

Alternativ kann man unten beschriebene Mixamo-Figuren verwenden (dann die GLB-Datei entfernen).

## Eigene Modelle hochladen

Lege hier die `.fbx`- (oder `.glb`-)Dateien ab. Danach werden sie mit
`python3 tools/embed-models.py` in `models/zombie-data.js` verpackt – dann erscheinen
die echten Zombies im Spiel (auch per Doppelklick auf `index.html`).

## Mixamo (kostenlos, Adobe-Konto nötig)

1. Auf **mixamo.com** mit einem kostenlosen Adobe-Konto anmelden.
2. Reiter **Characters** → nach `zombie` suchen → eine Figur auswählen.
3. **Download** → Format `FBX Binary (.fbx)`, Pose `T-pose` → Datei speichern.
4. Reiter **Animations** (die Figur bleibt ausgewählt) → nacheinander suchen und herunterladen:
   - `Zombie Walk`, `Zombie Running`, `Zombie Attack`, `Zombie Dying`,
     `Zombie Scream`, `Zombie Idle`, `Zombie Stand Up`
   - Bei Lauf-Animationen den Haken **In Place** setzen.
   - Download: Format `FBX Binary (.fbx)`, Skin **Without Skin**, 30 FPS.
5. Die Dateinamen so lassen (z. B. `Zombie Walk.fbx`) – das Skript erkennt sie am Namen.
   Die Figur-Datei darf keines dieser Wörter enthalten (walk, run, attack, dying, scream, idle, stand up).

## Hochladen auf GitHub

Im Repository den Branch `claude/nifty-franklin-cguuu2` wählen → in diesen Ordner
`models/zombie` gehen → **Add file → Upload files** → Dateien hineinziehen → **Commit changes**.
(Maximal 25 MB pro Datei über die Webseite.)

**Hinweis:** Mixamo-Dateien darf man in eigenen Spielen verwenden, aber nicht als
Rohdateien weiterverbreiten. Halte das Repository deshalb am besten **privat**.
