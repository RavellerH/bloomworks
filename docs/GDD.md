# Game Design Doc — Bloomworks

## 1. One-liner
An apprentice witch flies her broom around a floating island, restoring her grandmother's
alchemy workshop with gentle, self-running potion lines — and a wardrobe as big as her imagination.

### Theme mapping (automation → alchemy)
| Automation genre | Bloomworks |
|---|---|
| Ore node | Herb patch / crystal bed |
| Miner | Sprout Gatherer (mushroom hut) |
| Conveyor belt | Floating Ribbon (items drift along it) |
| Smelter | Bubbling Cauldron |
| Constructor | Alchemy Table |
| Storage | Witch's Chest |
| Power grid | None — it's magic |
| Drone | Familiar (cat/owl) carrying items |

## 2. What we keep from the automation genre
- Resource nodes → drills → belts → processors → storage.
- Grid snapping, rotation, ghost previews, remove/undo.
- Splitters/mergers, multi-input recipes, vertical belts (lifts) later.
- The satisfaction of watching items flow.

## 3. What we deliberately remove
| Removed | Replacement |
|---|---|
| Power grid / fuel | Machines just run. (Optional cosmetic "sparkle" generators.) |
| Hard tier progression | Story mode offers *suggested* goals; Creative has everything. |
| Combat / hostile fauna | Friendly critters that follow you around. |
| Fall damage, hunger | None. Broom flight for traversal (done in prototype). |
| Long grind | Generous rates; shortcuts in Creative. |

## 4. The loop
Explore → find a pretty resource biome → build a little production line →
products unlock **cosmetics** (fabric dyes, outfit pieces, decor, belt skins) →
wear/decorate → explore further.

The reward is self-expression, not power.

## 5. Resources & recipes (v1)
| Source (gatherer) | Cauldron | Alchemy table |
|---|---|---|
| Moonpetal | Moon Potion | Glow lanterns, night-sky dye |
| Sugar Crystal | Sweet Elixir | Candy decor, pink dye |
| Starmoss | Star Essence | Wands, charms |
| Cloudcotton | Woven Silk | Outfit pieces (with dyes) |

## 6. Character & fashion
- One witch heroine built in **VRoid Studio**, exported as VRM.
- Hair and skirt/cape motion: Godot's built-in `SpringBoneSimulator3D` (VRM spring bones map onto it).
- Outfit slots: hat, hair, top, bottom/robe, cape, shoes, accessory, broom skin, familiar. Each slot = separate mesh, swapped at runtime.
- Dye system: recolor via shader parameters (no extra textures needed).
- Photo mode (free camera + poses) — huge for sharing on social media.

## 7. Camera
- First person for precise building, **dengan tangan dan tubuh player tetap terlihat** (ala Satisfactory) — bukan arms-only/floating hands; outfit yang dipakai terlihat saat FP.
- Third person (spring-arm) for exploring and admiring outfits.
- Toggle with **V**; the build system aims from the screen center in both.
- FP view perlu penyesuaian: offset kamera, clipping/head-hide bila perlu, FOV, dan animasi tangan/alat (cast/build/interact) yang terasa natural.

## 8. Tech architecture
```
FactorySim (autoload, pure data)   <- tick logic, grid Dictionary, no nodes
   ^ place/remove        | signals
BuildSystem (raycast, ghost)   FactoryView (meshes + MultiMesh items)
Player (CharacterBody3D, FP/TP camera, Outfit)
```
Keeping simulation and visuals separate means saving/loading is just serializing a
Dictionary, and thousands of belt items render in a handful of draw calls.

## 9. Four-week plan (solo + Claude Code)

**Be honest with scope:** one month gets a polished *vertical slice* (one island,
~8 machines, ~15 outfit pieces, story intro), not a full release. That's the right
thing to show on itch.io / Steam "Coming Soon" and get feedback.

| Week | Goal | Done when |
|---|---|---|
| **1 — Core loop** | Grid build, belts, drill, smelter, storage, FP/TP camera, save/load | You can build a line that runs while you walk away *(prototype already here)* |
| **2 — Character & world** | VRoid heroine imported, animations (idle/walk/run/jump/broom ride), hair & skirt spring bones, toon shader, one island blockout in Blender | It looks like *your* game in screenshots |
| **3 — Content** | Crafter, splitter/merger, lifts, 4 resource types, wardrobe UI, dye system, Creative mode | 30 min of fun with no bugs |
| **4 — Story & polish** | Intro + 5 story goals, music/SFX, menus, settings, export Windows build, size check | A stranger can play it start to finish |

## 10. Risks
| Risk | Mitigation |
|---|---|
| Character art eats the month | VRoid only; no custom sculpting in v1 |
| Belt performance | Data sim + MultiMesh (already the architecture) |
| Scope creep (multiplayer, huge map) | Not in v1. Write ideas in `docs/ideas.md` and move on |
| VRM licensing | Use your own VRoid model; check each outfit asset's license |
