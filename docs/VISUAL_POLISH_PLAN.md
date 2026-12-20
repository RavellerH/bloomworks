# Bloomworks visual audit and polish plan

Status: planning checkpoint, 20 December 2026. This note records the repository study requested
before continuing the skirt, splash, lighting, asset and mine work.

## Visual target

The design-study sheets describe a soft anime/toon world with chunky friendly silhouettes,
lavender/mint/peach/cream colours, layered clothing, warm daylight, magical glow and small handcrafted
details. The game should look like one authored world rather than a mixture of VRoid characters,
procedural primitives and unrelated asset packs.

The most important reference traits are:

- compact, layered A-line clothing rather than wide or physically realistic cloth;
- rounded silhouettes with readable gold/wood trim and restrained surface detail;
- pastel materials that retain shadow shape instead of becoming uniformly bright;
- magic communicated by glow, drifting motes and motion—not excessive bloom;
- warm days, pink/gold transitions and cool readable nights;
- one consistent scale: 2 m machine cells, 4 m structure tiles and 3 m storeys.

## Repository architecture relevant to art

| Area | Source of truth | Rendering path |
|---|---|---|
| Factory logic | `scripts/factory/factory_sim.gd` | `factory_view.gd` loads generated machine GLBs |
| Machine assets | `tools/blender/make_machines.py` | `assets/machines/*.glb` |
| Structures | `scripts/build/structures.gd` | `structure_view.gd` builds procedural meshes |
| Island | `scripts/world/island.gd` | `world_terrain.gd` builds Terrain3D, sea and forest |
| Town | `scripts/town/town.gd` | `town_view.gd` composes structure pieces and props |
| Player | `assets/characters/witch.vrm` | `player.gd`, hat GLB and skirt modifier |
| UI | code-built Controls | `scripts/ui/*.gd` |
| Time | `Town.minutes` | environment should read the clock, never own another clock |

The simulation/data files should remain node- and mesh-free. Visual work belongs in view scripts,
Blender generators or small dedicated visual nodes.

## Current asset audit

| Category | Current condition | Decision |
|---|---|---|
| Apprentice witch | Strong VRoid base, but current dress is simpler than the layered study; skirt modifier can fan the mesh horizontally | Fix bone math first; keep a compact A-line profile; later author a layered skirt on the same VRoid body |
| Witch hat | Recognizable and generated reproducibly | Keep; add star/bow charm only after silhouette testing |
| NPCs | Functional CC0 VRMs with different visual origins | Keep for prototype; unify toon response and reserve replacement for named-character pass |
| Production machines | Six generated GLBs now close to the prop sheet | Keep as hero set; optimize node count/material reuse after visual approval |
| Terrain | Functional Terrain3D heightmap and slope blend | Keep architecture; improve colour response, water and biome dressing |
| Trees | Efficient MultiMesh, but single spheres read as lollipop placeholders | Replace visible mesh with 2–3 clustered low-poly canopy forms while retaining MultiMesh |
| Resource patches | Same base/spikes for herbs, crystals, timber and stone | Give every resource a distinct silhouette and biome dressing |
| Structures/town | Good modular system and collision; walls, doors and roofs are visually flat | Add beams, frames, sills, knobs, eaves and roof variants without changing snap geometry |
| Water | Large transparent unshaded plane | Use a lightweight lit water shader with depth colour, soft fresnel and slow normal motion |
| Mine | No mine asset or gameplay landmark exists | Add a staged magical mine landmark and source area; do not fake a full interior in the first pass |
| Lighting | Original scene used one constant sun and flat ambient light | Drive sun, sky, fog and moon fill from `Town.hour()` |
| VFX | Machine emission only | Add restrained motes, cauldron steam, crystal pulse and nighttime lantern response |
| UI | Functional pastel theme; world labels can overlap the HUD and one another | Add distance fading/priority and a safe HUD area |
| Intro | No title sequence in the baseline | Add a 2–3 second skippable title card, then consider illustrated story panels separately |

## Work already started before this checkpoint

These are work-in-progress and require the validation gates below before being considered done:

- `skirt_follow.gd`: removed the double-applied rest rotation and added clamped smoothing;
- `splash_intro.gd`: new procedural lavender/mint title card, wired from `main.gd`;
- `day_night.gd`: lightweight clock-driven sky, sun, moon, AO, glow and fog, wired from `main.gd`.

The project and all three existing regression suites currently boot/pass after the Godot 4.8
property compatibility correction. Visual approval has not happened yet.

## Ordered implementation plan

### Phase 0 — lock the baseline

1. Capture comparable 1600×900 shots at the meadow, factory, town and resource area.
2. Record draw calls, frame time and VRAM in the same locations.
3. Keep the current machine preview sheet as the prop-style baseline.
4. Add a visual test launch flag that can set time of day and camera location deterministically.

Exit gate: reproducible screenshots and performance numbers before more art changes.

### Phase 1 — character silhouette and splash

1. Validate the skirt in idle, jog, sprint, jump, casting and broom sitting.
2. Ensure skirt roots receive pose offsets only—never their rest transform twice.
3. Tune front/side/back follow weights so legs remain covered and the hem stays below hip level.
4. Test all four outfit tints against the design-study palette.
5. Validate splash timing, resize behaviour, skip input and transition into gameplay.

Exit gate: no skirt explosion, clipping or horizontal fan in any animation; splash is readable at
16:9 and can always be skipped.

### Phase 2 — rendering and day/night

1. Tune the new environment at dawn, noon, sunset, midnight and sunrise.
2. Keep one shadowed sun; use a non-shadowed moon fill to control cost.
3. Tune SSAO, glow and fog on the GTX 1050 Ti target; disable or reduce individual effects if the
   world falls below 45 FPS at 1600×900.
4. Replace flat water with the lightweight water material.
5. Make emissive machines, crystals and town lamps visibly useful after sunset.
6. Add a debug time control for testing; game time remains owned by `Town`.

Exit gate: readable nights, no crushed characters, no blown-out pastel surfaces, stable performance.

### Phase 3 — world asset replacement

Replace placeholders in this order because it maximizes screenshot improvement per unit of work:

1. resource patches (moonpetal, sugar crystal, timber, stone);
2. clustered tree canopies and one shrub/flower family;
3. water and shoreline dressing;
4. structure trim, windows, doors and roofs;
5. town stalls, lamps, fountain and signs;
6. NPC material unification.

Every procedural asset should use shared palette materials and preserve existing collision/snap data.
Repeated nature and structure details should remain MultiMesh-compatible.

Exit gate: no generic white spikes or single-sphere trees in the hero meadow/town views.

### Phase 4 — Mooncrystal Mine

First playable scope:

- place the mine at the edge of a crystal/stone biome, outside the main build meadow;
- authored entrance silhouette: faceted rock arch, timber braces, sign, rails/cart, lanterns and
  mint/lavender crystal clusters;
- exterior darkness card plus fog/motes for depth, rather than pretending a shallow box is a cave;
- stone and Sugar Crystal source nodes around the entrance, compatible with existing gathering;
- safe collision, broom approach, landmark lighting at night and a clear path from the meadow;
- optional blocked tunnel/door reserved for a later interior scene.

Do not build a full procedural underground system in this pass. That requires navigation, loading,
camera, save and biome decisions beyond visual polish.

Exit gate: the mine is a recognizable navigation landmark from the broom and provides useful
resource gameplay without breaking the flat factory grid.

### Phase 5 — effects and final cohesion

1. Cauldron steam/bubbles, crystal pulse, ribbon sparkle and subtle harvest leaves.
2. Ambient motes limited to hero areas and culled by distance.
3. Label distance fade and overlap reduction.
4. Final palette/material audit across machines, structures, nature, UI and characters.
5. Re-render the machine sheet and capture final dawn/day/sunset/night gameplay comparisons.

Exit gate: effects clarify state and mood; they never obscure interaction targets or HUD text.

## Technical and asset constraints

- Godot 4.8, Forward+, GDScript typed where practical, tabs for indentation.
- Preserve the pure-data simulation/view separation documented in `CLAUDE.md`.
- Blender generator scripts are the editable source for generated GLBs.
- Preserve runtime node names such as `Sprout`, `Brew`, `Bubbles`, `TableCrystal*` and
  `JunctionRune`.
- Default to shared materials and 1K textures; target total export 300–800 MB, hard limit 2 GB.
- Avoid expensive real-time GI, per-tree lights and unique materials for repeated props.
- Do not import a third-party pack until its license and style consistency are documented.
- Preserve the user's unrelated working-tree changes.

## Validation matrix

| Test | Required coverage |
|---|---|
| Automated | factory, structures and town suites; headless project boot with no script errors |
| Character | idle, jog, sprint, jump, cast, broom mount/sit/dismount, all outfit tints |
| Lighting | 05:30, 09:00, 12:00, 18:30, 22:00, 02:00 |
| World | meadow, factory, town, lake/shore, forest and mine approach |
| Building | ghost preview, placement, collision, doors, windows, roofs and dismantling |
| Performance | meadow factory and town at 1600×900 on GTX 1050 Ti; target 45+ FPS |
| Save/load | time of day, factory, structures, player outfit and mine-adjacent builds |

## Recommended next action

Complete and visually validate Phase 1 only. Once the skirt and splash are approved, validate the
day/night prototype as Phase 2. Start the mine and broad asset replacement only after those two
passes establish the final shading and palette, otherwise every new asset will need to be retuned.
