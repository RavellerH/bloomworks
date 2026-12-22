# Bloomworks *(working title)*

A cozy, anime-styled 3D open-world **automation** game. You play an apprentice witch who
inherits her grandmother's sleepy alchemy workshop on a floating island. Fly your broom,
grow herbs and crystals, brew potions in magical production lines, and dress up however you like.
No combat, no power grid stress, no grind gates — just exploring, building and vibing.

> Think: the factory loop of an automation game + the cuteness and fashion of a
> dress-up adventure game, with all the pressure removed.

![Prototype: apprentice witch on her broom](docs/img/prototype-witch.png)

**[Download for Windows](https://github.com/RavellerH/bloomworks/releases)** (pre-release: the whole story is playable, no music yet)

**[Wiki](https://ravellerh.github.io/bloomworks/)** in Indonesian and English: items, recipes, machines, the map, the townsfolk

## Design pillars

1. **Relaxing alchemy automation** — floating ribbons, gatherers, cauldrons, alchemy tables. Watching things flow is the reward.
2. **Nothing gates you** — machines run on magic, so no power grid, no tier unlocks in Creative; light, optional goals in Story.
3. **Full customization** — outfits, hair, colors for the character; paint and decor for builds.
4. **Explore freely** — first-person *and* third-person, broom flight, no fall damage, no enemies.
5. **Small and efficient** — target build **< 2 GB** (realistic target: **300–800 MB**).

## Modes

| Mode | What it is |
|---|---|
| **Creative** | Everything unlocked, unlimited resources toggle, fly mode. Pure sandbox. |
| **Story** | Restore grandma's alchemy workshop and wake the island up, one potion line at a time. Goals are suggestions, not walls. |

## Tech choices

| Need | Choice | Why |
|---|---|---|
| Engine | **Godot 4.8** | Free, tiny exports (~80 MB base), text-based scenes/scripts that Claude Code can read and edit well. |
| Character | **VRoid Studio → VRM** → Godot (`godot-vrm` addon) | Anime look + outfit swapping for free; toon shader included. |
| World/props | **Blender**, low-poly + flat/toon shading | Cute style hides low poly counts; textures stay tiny. |
| Simulation | Grid-based data sim, visuals separate (`MultiMesh` for items) | Thousands of items on belts stay cheap. |

## Asset budget (keeps us far below 2 GB)

| Category | Budget |
|---|---|
| Engine + code | ~90 MB |
| Witch + 20–30 outfit pieces (hats, robes, capes) (VRM, 1–2K textures) | ~150 MB |
| Machines & props (low poly, shared palette texture) | ~50 MB |
| Terrain / world | ~100 MB |
| Music + SFX (Ogg) | ~100 MB |
| **Total** | **~500 MB** |

Rule of thumb: one shared palette/gradient texture for most props, 1K textures by default,
2K only for the character's face/hair.

## Run it

1. Install [Godot 4.8+](https://godotengine.org/download).
2. Open `project.godot`, press **F5**.
3. Optional sample factory: run with `godot --path . -- --demo`.

### Controls (prototype)

| Key | Action |
|---|---|
| WASD / Space / Shift | Move / jump / sprint |
| Mouse | Look |
| **V** | Toggle first / third person |
| **F** | Mount/dismount broom (Space up, Ctrl down, Shift boost) |
| **1–9** | Select a hotbar tool |
| **B** | Open quick build, type a name, and press Enter to equip it |
| **Tab** | Open the full build catalog |
| **M** / **N** | Toggle the minimap / world map |
| **Q** | Put tool away |
| **R** | Rotate building |
| **X** | Copying glass: drag over what you built, click to put copies down |
| **Z** / **Y** | Undo / do again |
| LMB / RMB | Place / remove |
| **E** | Talk, sit, open, ride the cable car |
| **C** | Open the wardrobe |
| Esc | Menu |

In debug builds, **F6** cycles dawn, noon, sunset, and night. **F7** freezes or resumes the clock,
and **[** / **]** step backward or forward one hour. To start at a fixed hour, use
`godot --path . -- --time=18.5 --freeze-time`.

Try it: put a **Sprout Gatherer** on the lavender Moonpetal patch, run ribbons from it into a
**Bubbling Cauldron**, then ribbons into a **Witch's Chest**. Moon Potions will start piling up.

## Roadmap

See [`docs/GDD.md`](docs/GDD.md) for the full design and the 4-week plan.
