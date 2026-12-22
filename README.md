# Monster Slaughter 3D — Монстробойня 3D

A 3D digital adaptation of the board game **Monster Slaughter**, built in **Godot 4.8** with GDScript. Everything in the cabin, its furniture and the characters is assembled procedurally from code and primitives — no external 3D scene files are required for gameplay.

![Gameplay](screenshot_game.png)

## Game

A cabin in the woods, five teenagers and a family of three monsters (Father, Mother, Child). Players secretly choose the order in which the victims should die, then move their monsters from room to room while hunting, searching for items, scaring and attacking teenagers.

- **3 floors, 7 rooms** — basement, ground-floor cabin (hallway, living room, kitchen, bedroom, bathroom) and attic.
- **Procedural 3D world** — cabin walls, wallpaper, floors, doors, windows, furniture (stove, fridge, table, bed, wardrobe, sofa, fireplace, bathtub, stairs, shelves, barrels), a forest board with fir trees, a deck of cards and dice.
- **Monster family** — vampire Father, Mother and Son built in code (`CharacterBuilder.gd`); a werewolf family remains as an alternate option (`WolfBuilder.gd`).
- **Modes** — 2-player hot-seat and 1-player vs AI.
- **Rules** — 2 actions per monster per turn (move, search, attack, scare), attacks roll 2d6 (success on 6+), secret victim order, +1 point per kill, +3 if the victim is next in your order, +5 for completing the full order. The game ends when all five victims are dead.
- **Intro movie** — a dice-roll intro rendered to video (`assets/intro.ogv`).

![Intro](screenshot_intro.png)

## Controls

- **Left mouse button + drag** — orbit the camera.
- **Mouse wheel** — zoom in / out.
- **Click a room** — move the selected monster (if the room is adjacent).
- **Buttons at the bottom** — Move, Search, Attack, Scare, Done.
- **Right panel** — switch floors: basement / house / attic.

## Run

1. Install **Godot 4.8** (Forward+ renderer).
2. Open `project.godot` in the Godot project manager, or from a terminal:

```bash
godot --path . 
```

3. Press **F5** / Play.

## Project structure

All files live in the repository root so the project can be opened directly in Godot:

```
project.godot              — project settings (1280×720, Forward+)
Intro.tscn / Intro.gd      — intro scene with the dice-roll video
Main.tscn / Main.gd        — main game scene, rules, AI, camera, input, UI
World.gd                   — cabin, rooms, furniture, lighting, board
CharacterBuilder.gd        — procedural vampire family
WolfBuilder.gd             — procedural werewolves (alternate family)
CharacterLab.tscn/.gd      — character viewer / lab
WolfLab.tscn/.gd           — wolf lab (preview and GLB export)
intro.ogv                  — intro video
wolves_sculta.glb          — spare GLB model
wolves_godot.glb           — exported procedural wolves
screenshot_*.png           — screenshots used in this README
```

## Status

Playable prototype. Event cards and item cards from the board game are not fully wired yet, and monster models are static (no animation rigs).

## License

MIT — see [LICENSE](LICENSE).
