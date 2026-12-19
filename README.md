# Bloomworks *(working title)*

A cozy, anime-styled 3D open-world **automation** game. Explore a pastel world, build
factories that hum along by themselves, and dress up your character however you like.
No combat, no power grid stress, no grind gates — just exploring, building and vibing.

> Think: the factory loop of an automation game + the cuteness and fashion of a
> dress-up adventure game, with all the pressure removed.

![Prototype, day 1](docs/img/prototype-day1.png)

## Design pillars

1. **Relaxing automation** — belts, drills, smelters, crafters. Watching things flow is the reward.
2. **Nothing gates you** — no power system, no tier unlocks in Creative; light, optional goals in Story.
3. **Full customization** — outfits, hair, colors for the character; paint and decor for builds.
4. **Explore freely** — first-person *and* third-person, glide, no fall damage, no enemies.
5. **Small and efficient** — target build **< 2 GB** (realistic target: **300–800 MB**).

## Modes

| Mode | What it is |
|---|---|
| **Creative** | Everything unlocked, unlimited resources toggle, fly mode. Pure sandbox. |
| **Story** | A light narrative: restore a sleepy island by reconnecting its workshops. Goals are suggestions, not walls. |

## Tech choices

| Need | Choice | Why |
|---|---|---|
| Engine | **Godot 4.5** | Free, tiny exports (~80 MB base), text-based scenes/scripts that Claude Code can read and edit well. |
| Character | **VRoid Studio → VRM** → Godot (`godot-vrm` addon) | Anime look + outfit swapping for free; toon shader included. |
| World/props | **Blender**, low-poly + flat/toon shading | Cute style hides low poly counts; textures stay tiny. |
| Simulation | Grid-based data sim, visuals separate (`MultiMesh` for items) | Thousands of items on belts stay cheap. |

## Asset budget (keeps us far below 2 GB)

| Category | Budget |
|---|---|
| Engine + code | ~90 MB |
| Character + 20–30 outfit pieces (VRM, 1–2K textures) | ~150 MB |
| Machines & props (low poly, shared palette texture) | ~50 MB |
| Terrain / world | ~100 MB |
| Music + SFX (Ogg) | ~100 MB |
| **Total** | **~500 MB** |

Rule of thumb: one shared palette/gradient texture for most props, 1K textures by default,
2K only for the character's face/hair.

## Run it

1. Install [Godot 4.5+](https://godotengine.org/download).
2. Open `project.godot`, press **F5**.
3. Optional sample factory: run with `godot --path . -- --demo`.

### Controls (prototype)

| Key | Action |
|---|---|
| WASD / Space / Shift | Move / jump / sprint |
| Mouse | Look |
| **V** | Toggle first / third person |
| **1–4** | Tool: Ribbon Belt, Petal Drill, Candy Smelter, Gift Box |
| **Q** | Put tool away |
| **R** | Rotate building |
| LMB / RMB | Place / remove |
| **C** | Cycle outfit (fashion system placeholder) |
| Esc | Release mouse |

Try it: put a **Petal Drill** on a pink ore patch, run belts from it into a
**Candy Smelter**, then belts into a **Gift Box**. Ingots will start piling up.

## Roadmap

See [`docs/GDD.md`](docs/GDD.md) for the full design and the 4-week plan.
