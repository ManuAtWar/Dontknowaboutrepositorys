# Cooking Fever: Divya's Adventures

A 3D cooking game played in the browser. You stand at the stove as Divya and cook Indian food by hand.

- `game/logic.js`: recipes, levels, upgrades and rules
- `game/scene.js`: the 3D kitchen (three.js, in `game/vendor`)
- `game/game.js`: menus, touch controls, saved progress and the three letters (`NOTES`)
- `game/prep.js`: the close-up prep table (cutting, washing, kneading, rolling, pounding)
- `game/sound.js`: music and cooking sounds

To run it locally: `cd game && python3 -m http.server`, then open http://localhost:8000.
