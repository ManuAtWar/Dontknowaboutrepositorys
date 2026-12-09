# Wien zu Fuß – in der Unreal Engine 5

Ganz Wien im echten Maßstab mit einer KI, die bei null anfängt und alles über alles lernt.

Das Paket enthält:

| Ordner | Inhalt |
|---|---|
| `Rohdaten/Gelaende/` | Höhenkarte von Wien (2017 × 2017, 15 m pro Pixel, echte Hügel bis zum Kahlenberg) und eine Bodenkarte (8192 × 8192: Straßen, Parks, Donau) |
| `Rohdaten/Gebaeude/` | 217.892 Gebäude aus OpenStreetMap als 135 FBX-Dateien (je 2 × 2 km), schon auf der richtigen Höhe |
| `Content/WienKI/` | Wissen der KI: 178 Dinge in 16 Bereichen, 46 echte Orte, 40 Aha-Momente, 99 U-Bahn-Stationen |
| `Source/` | C++-Code: die lernende KI, der KI-Roboter, deine Spielfigur, das HUD |
| `Skripte/wien_einrichten.py` | richtet alles in Unreal automatisch ein |

Koordinaten: 1 Unreal-Einheit = 1 cm. X = Osten, Y = Süden, der Ursprung liegt am Stephansdom. Z = 0 entspricht 395 m Seehöhe.

---

## 1. Was du brauchst
- **Unreal Engine 5.4 oder neuer**, aus dem Epic Games Launcher.
- **Visual Studio 2022** mit der Arbeitslast **„Spieleentwicklung mit C++“**. Sie ist kostenlos (Community-Version). Unreal braucht sie, um den KI-Code zu übersetzen.
- Etwa 15 GB freien Speicherplatz.

## 2. Projekt öffnen
1. Lade den Ordner `wien-unreal/WienZuFuss` herunter. Auf GitHub geht das über den Branch `claude/eager-gauss-howd5k` → **Code** → **Download ZIP**.
2. Hast du eine andere Unreal-Version als 5.4? Dann rechtsklicke auf `WienZuFuss.uproject` → **Switch Unreal Engine version…** und wähle deine Version.
3. Doppelklicke auf `WienZuFuss.uproject`. Unreal fragt, ob die fehlenden Module gebaut werden sollen. Antworte mit **Ja**. Das dauert beim ersten Mal ein paar Minuten.
   *Wenn es mit einer Fehlermeldung abbricht:* Rechtsklick auf die `.uproject` → **Generate Visual Studio project files**, dann `WienZuFuss.sln` öffnen und **Build** wählen. Schick mir die Fehlermeldung, dann korrigiere ich den Code.

## 3. Leeres Level anlegen
**Datei → Neues Level → „Leeres Level“** (*Empty Level*, **nicht** „Open World“). Speichere es mit Strg+S als `Wien`.

## 4. Die Landschaft aus der Höhenkarte (einmal von Hand)
1. Öffne den Landschaftsmodus mit **Shift+2**, dann **Verwalten → Neu → „Aus Datei importieren“**.
2. Wähle als Heightmap-Datei `Rohdaten/Gelaende/wien_heightmap_2017.png`.
3. Trage diese Werte ein:
   - **Ort (Location):** X = `48400`, Y = `-131100`, Z = `0`
   - **Skalierung (Scale):** X = `1500`, Y = `1500`, Z = `100`
   - **Abschnittsgröße:** 63 × 63 Quads
   - **Abschnitte pro Komponente:** 2 × 2
   - **Anzahl Komponenten:** 16 × 16 (ergibt 2017 × 2017)
4. Klick **Importieren**. Das Material setzt gleich das Skript.

## 5. Alles andere automatisch
**Werkzeuge (Tools) → Python-Skript ausführen…** → `Skripte/wien_einrichten.py`

Das Skript macht Folgendes, und es dauert je nach PC 15 bis 40 Minuten:
- Es importiert die Bodenkarte und baut das Landschaftsmaterial.
- Es importiert alle 135 Gebäudeblöcke mit Nanite und begehbarer Kollision und stellt sie auf.
- Es setzt Sonne, Himmel, Wolken und Nebel. Die Sonne folgt der Uhrzeit der KI.
- Es setzt den Startpunkt am Stephansplatz und stellt **die KI** ins Labor der TU Wien.
- Am Ende prüft es die Höhen. Im **Ausgabelog** (Window → Output Log) steht dann zum Beispiel:
  `Wien-Kontrolle Stephansplatz: 172 m Seehöhe (erwartet etwa 172 m)`

**Wenn die Höhen nicht stimmen** oder die Häuser neben den Straßen stehen: Wähle die Landschaft aus, setze ihren Ort auf X = `-1463600`, Y = `-1643100` und starte das Skript noch einmal. Es macht nur, was noch fehlt.

## 6. Spielen
Drück **Play** oder Alt+P.

| Taste | Funktion |
|---|---|
| W A S D | gehen |
| Shift | laufen |
| Maus | umsehen |
| Mausrad | Zoom (bis hoch über die Stadt) |
| Leertaste | springen |
| **E** | mit der KI reden (wenn du nahe bei ihr bist) |
| **F** | KI mitnehmen oder wieder allein lernen lassen |
| **K** | Tagebuch und Wissen der KI |
| **T** | Zeitraffer 10× / 60× / 360× |
| **J** | zur KI springen |

Die KI lernt genauso wie im Browserspiel:
- Sie geht und fährt U-Bahn zu echten Orten, lädt ihren Akku und hat Aha-Momente.
- Sie vertieft ihr Wissen endlos.
- Sie **lernt weiter, während das Spiel zu ist**, bis zu 14 Spieltage.
- Ihr Gedächtnis liegt unter `Saved/SaveGames/WienKI.sav`. Löschst du diese Datei, fängt sie wieder bei null an.

## 7. MetaHuman einsetzen (optional)
1. Erstelle einen MetaHuman im MetaHuman Creator und füge ihn über **Quixel Bridge** (bzw. „Fab“) zum Projekt hinzu.
2. **Als KI:** Öffne den MetaHuman-Blueprint (`BP_DeinName`) und klick auf **Komponente hinzufügen → „Wien KI“**. Zieh ihn dann ins Level und lösch den Roboter „Die KI“.
   Ein MetaHuman ist kein „Character“. Die KI versetzt ihn deshalb, statt ihn laufen zu lassen. Für echte Laufanimationen sag mir Bescheid, dann baue ich eine Character-Variante mit dem MetaHuman-Mesh.
3. **Als deine Spielfigur:** Das zeige ich dir gern Schritt für Schritt, sobald der Rest läuft.

## Bekannte Grenzen
- Die Häuser sind Blöcke mit echtem Grundriss und echter Höhe, aber ohne Fassadendetails.
  Wer es fotorealistisch will, kann zusätzlich das kostenlose Plugin **Cesium for Unreal** mit Google Photorealistic 3D Tiles laden. Die KI funktioniert darin genauso.
- Weit weg vom Spieler bewegt sich die KI „gedacht“ durch die Stadt. Erst in deiner Nähe läuft sie sichtbar. Steckt sie an einer Wand fest, wird sie kurz versetzt.
- Ich konnte den C++-Code hier nicht in Unreal übersetzen. Wenn etwas nicht kompiliert, schick mir die Fehlermeldung.

Daten: © OpenStreetMap-Mitwirkende (ODbL). Höhen: Terrain Tiles (Mapzen/AWS, u. a. SRTM, EU-DEM).
