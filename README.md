# Curse of the Pharaoh

A 3D action platformer made with **Godot 4.7**. Six levels, a full story, and a final scene at the Great Pyramid.

![The road to the Great Pyramid](docs/pyramid.jpg)

> Cairo, 1924. Nadia's father disappeared looking for the tomb of Pharaoh Khafra-Set. He left one sentence: *"The heart must be weighed."* Ten years later, she goes in to find the truth.

| | |
|---|---|
| ![The Buried Nile](docs/buried-nile.jpg) | ![The Tomb of Anubis](docs/tomb.jpg) |

## Play

1. Install [Godot 4.7](https://godotengine.org/download) or newer.
2. Download this repository and open `project.godot` in Godot.
3. Press **F5**.

| Action | Key |
|---|---|
| Move | W A S D |
| Jump, double jump | Space |
| Dash | Shift |
| Sword (third hit is a spin) | Left click or F |
| Speak with Anubis | E |
| Turn camera | Arrow keys, or hold right mouse |
| Pause | Esc |

## How it is built

- **Levels are text.** Each level in `scripts/levels.gd` is a drawing made of letters. `scripts/level.gd` reads it and builds the 3D world.
- **Enemy AI is a state machine.** Mummies patrol, chase, warn, lunge, fall and get up again (`scripts/mummy.gd`).
- **Egyptian models are made in code** from boxes, cylinders and spheres (`scripts/art.gd`).
- **The story is one file**, `scripts/story.gd`, so it can be changed without touching the game code.

Every function has a short comment in simple English: what it does, when it runs, and how.

## Credits

- Built on [Kenney's Starter Kit 3D Platformer](https://github.com/KenneyNL/Starter-Kit-3D-Platformer): the character, basic movement and camera, basic sounds. Code is MIT (`LICENSE.md`), assets are CC0.
- Font: Lilita One by Juan Montoreano, SIL Open Font License (`fonts/license.txt`).
- The code and story were written with AI help (Claude).

See `CREDITS.md` for the full list.
