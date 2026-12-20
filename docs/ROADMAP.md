# Bloomworks Roadmap: cozy Satisfactory

**Goal:** Satisfactory's sense of scale (dozens of buildables, production chains that sprawl across an
island, structures you build on and around) with Bloomworks' rules from the [GDD](GDD.md): magic
instead of power, no combat, no fall damage. On top of the factory, the witch builds her **own house**
and **furnishes it** with things her factory makes.

The loop: **gather → automate → craft decor and outfits → build and decorate → unlock bigger chains.**

---

## 1. Where we are (prototype, done)

- [x] Grid factory sim (pure data): ribbons (belts), gatherer, cauldron, chest
- [x] Build tool: aim from the screen center, ghost preview, rotate, place, remove
- [x] VRoid witch as the player: animations (idle, jog, sprint, jump, broom sit), skirt fix, Blender hat
- [x] First and third person, broom flight, outfit tinting
- [x] Build menu, hotbar, costs, dismantle refunds, hand-gathering, save/load (M1)

---

## 2. Build catalog (the "so much to build" list)

Tiers are when each piece unlocks (see section 4). Names follow the GDD's alchemy theme.
**Katalog lengkap semua building Satisfactory → versi Bloomworks (termasuk Special, Power→dekor,
Transportation, Organization):** `docs/KATALOG_MESIN_SATISFACTORY.md`. Tabel di bawah ringkasan milestone.

### 2.1 Gathering (Satisfactory: miners, water extractors)
| Buildable | Takes from | Tier |
|---|---|---|
| Sprout Gatherer | Herb patches (Moonpetal, Starmoss) | 0 ✅ |
| Crystal Chipper | Crystal beds (Sugar Crystal, Moonstone) | 1 |
| Dew Collector | Ponds → Moonwater (liquid) | 3 |
| Cloud Spinner | Cloud banks → Cloudcotton | 2 |
| Beehive | Flower meadows → Honey | 2 |
| Mushroom Ring | Shady forest → Glowcap | 3 |
| Sap Tapper | Amber/resin trees → Tree Sap (liquid) | 4 |
| Wellspring Waker + Spring Syphon | Awakens a spring ring → Spring Water (Satisfactory resource well) | 4 |
| Gatherer Mk2 / Mk3 | Faster versions of each (Bountiful / Abundant) | 4 / 6 |

### 2.2 Logistics (Satisfactory: belts, splitters, lifts, pipes, storage, trains, drones)
| Buildable | Does | Tier |
|---|---|---|
| Floating Ribbon Mk1 | Carries items | 0 ✅ |
| Humming Ribbon Mk2 / Glimmer Mk3 / Zephyr Mk4 / Gale Mk5 / Tempest Mk6 | Faster ribbons (Tier 6 = Mk4, Mk5 after Moon Gate phase 2, Mk6 after completion) | 2 / 4 / 6 / 6 / 6 |
| Ribbon Lift | Carries items up and down between floors | 1 |
| Splitter / Merger | 1→3 and 3→1 | 1 ✅ / 1 |
| Courteous Merger | Priority merger (prefers one input) | 3 |
| Counting Chime | Throughput monitor (rings per item) | 2 |
| Charmed Sorter / Enchanted Sorter | Filter by item type / multi-rule sorter | 3 / 5 |
| Witch's Chest / Big Trunk | Storage, 24 / 48 slots | 0 ✅ / 2 |
| Satchel Locker / Hazard Chest / Open Shelf | 8-slot personal box / sturdy box / display shelf | 0 / 1 / 0 |
| Brook Channel + Water Wheel | Carries liquids (pipes and pumps); Rushing Channel + Twin Water Wheel at T5 | 3 |
| Sluice Gate | Valve for channels | 4 |
| Barrel / Cistern | Liquid storage (small / industrial) | 3 / 4 |
| Springy Toadstool / Pillow Moss | Jump pad / landing cushion | 2 / 2 |
| Pulley Basket | Personnel elevator | 3 |
| Breeze Chute (Mouth/Stand/Fork) | Fast-travel wind tube (Satisfactory hypertube) | 5 |
| Star Broom | Faster broom upgrade with lantern | 3 |
| Wagon Stop / Watering Stop | Truck stops for land routes | 3 / 4 |
| Familiar Perch + Familiar Courier | Owl/cat familiars fly items between perches (drones) | 5 |
| Cloud Ferry system (Tug, Gondola, Cargo/Nectar Landing, Skyway, Beacons) | Long-range bulk transport across islands (trains) | 6 |
| Bottomless Basket | Dimensional depot: uploads surplus to stash | 5 |

### 2.3 Processing (Satisfactory: smelter, constructor, assembler, manufacturer, refinery)
| Buildable | Inputs → outputs | Tier |
|---|---|---|
| Bubbling Cauldron | 1 → 1 (potions, essences) | 0 ✅ |
| Kiln | 1 → 1 (glass, bricks, ceramics) | 1 |
| Spinning Wheel | 1 → 1 (thread from Cloudcotton) | 2 |
| Ember Hearth | 2 → 1 (Foundry: alloys, quartz + stone, starmetal) | 3 |
| Alchemy Table | 2 → 1 (lanterns, charms, wands, tonics) | 2 ✅ |
| Loom | 2 → 1 (fabric, rugs, curtains) | 3 |
| Dye Vat | liquid + 1 → dyed fabric/paint | 3 |
| Grand Alembic | liquid + solid → 2 outputs (refinery) | 4 |
| Jarring Table | 2 → 1 (fills/empties Glass Jars; Packager) | 4 |
| Carpenter's Bench | 2 → 1 (planks, furniture parts) | 2 |
| Enchanting Altar | 4 → 1 (furniture, outfit pieces, ferry parts) | 5 |
| Whisking Basin | 3–4 → 1 (Blender: liquids + solids, e.g. Aether Foam) | 5 |
| Comet Carousel | 2–3 → 1 (Particle Accelerator: starmetal, celestial ingot) | 6 |
| Aether Sieve | 4 → 1 + residue (Quantum Encoder) | 6 |
| Transmutation Mirror | 1–2 → 1 (Converter: curated resource swaps) | 6 |

### 2.4 "Power" without a power grid
- No power, no fuel: machines always run (GDD rule).
- **Starshards** (found while exploring) overclock a machine up to 250% (Satisfactory's power shards).
- **Golden Sprouts** (rare) double a machine's output (Satisfactory's Somersloops).
- Optional, cosmetic: Sparkle Fountains for decoration only.

### 2.5 Progression buildings (Satisfactory: HUB, MAM, Space Elevator)
| Buildable | Does |
|---|---|
| Hearthstone | The HUB: respawn, stash anchor, morning summary |
| Grandmother's Grimoire (lectern) | Milestone tiers: deliver items to unlock new buildables |
| Research Bench | MAM: spend found items to research alternate recipes and decor sets |
| Moon Gate | Space Elevator: huge deliveries over several phases that restore the island |
| Wishing Well | AWESOME Sink: toss surplus for Stardust; Peddler's Cart (town) spends it |
| Blueprint Table | Blueprint Designer: save and stamp layouts (T5) |
| Waystone | Respawn / fast-travel anchor (T1) |

Power buildings from Satisfactory (generators, poles, switches, power storage) are **not** imported
as a grid; they become free cosmetic decor (lantern posts, string lights, braziers, hot spring pool,
etc.) — full mapping in `docs/KATALOG_MESIN_SATISFACTORY.md`.

### 2.6 Structures: house and factory floors (Satisfactory: foundations, walls, roofs)
All of these snap to each other. Foundations stack to make factory floors and raised house platforms.

| Piece | Variants |
|---|---|
| Foundation | 4×4 m, 4×2 m, ramp, corner ramp, stone / wood / brick |
| Floor and ceiling | Plank, tile, cobblestone |
| Wall | Plain, window, door, arch, half-height; stone, timber-frame, plaster |
| Roof | Pitched, flat, corner, ridge end; thatch, shingle, slate |
| Stairs and ladders | Straight, L-turn, spiral |
| Pillars and beams | Round, square, carved |
| Railings and fences | Wooden, wrought iron, hedge |
| Walkways | Straight, corner, T-junction (Satisfactory catwalks) |
| Doors and windows | Opening doors, round windows, stained glass (made in the Kiln) |
| Lighting | Lanterns, wall sconces, string lights (glow from Moon Potions) |

### 2.7 Furniture and decor (placed freely)
Crafted from factory products, so the factory feeds the house.

| Room | Pieces |
|---|---|
| Bedroom | Bed, nightstand, **wardrobe (opens the outfit UI)**, dresser, mirror |
| Living room | Sofa, armchair, coffee table, fireplace, rug, bookshelf |
| Kitchen | Stove, counter, shelves, hanging herbs, pantry |
| Workshop | Desk, potion shelves, cauldron decor, crystal ball, star chart |
| Garden | Planters, flowerpots, benches, arch, fountain, scarecrow |
| Everywhere | Paintings, plants, candles, clocks, cat bed (the familiar sleeps here) |

### 2.8 Town and NPCs
A small witch town on a neighbouring island, reachable by broom. It's where your products go and
where fashion comes from.

| Place | Who | What they do |
|---|---|---|
| Market square | Merchants | Buy your potions and goods, sell rare seeds, dyes and fabric |
| Tailor's boutique | Tailor | Sells outfit pieces, takes custom orders (you supply the fabric) |
| Hat shop | Milliner | Hats, ribbons, hat charms |
| Café | Baker, regulars | Requests ("10 Sweet Elixirs for the festival") |
| Library | Archivist | Lore, Research Bench recipes |
| Guild hall | Guildmaster | Big town projects (restore the bridge, light the clock tower) |
| Homes | Villagers | Daily routines, friendship, gifts |

**What NPCs do:**
- Walk daily schedules (home → work → café → home), with the same animation pack as the witch
- Talk: dialogue lines, gift reactions, request quests
- **Friendship levels** that unlock recipes, outfits, furniture and house styles
- React to your outfit ("Love the hat!"), which gives fashion a purpose
- Visit your house once it's built, and sit on your furniture
- Use the town buildings you help restore (factory → town upgrades)

**Where they come from:** CC0 VRMs (Open Source Avatars' 100Avatars, VRoid CC0 samples) plus our
own VRoid exports for the main characters. 8-12 named NPCs plus a few background walkers.

### 2.9 Fashion
**Slots:** hat, hair, top, bottom, dress (covers top and bottom), cape/coat, shoes, socks/tights,
gloves, accessory ×2 (earrings, necklace, glasses, ribbon), broom skin, familiar collar.

| Source | How pieces are made |
|---|---|
| VRoid Studio | Clothing designed in VRoid on **this same witch body**, exported one VRM per outfit; we pull the clothing meshes out and attach them to her skeleton |
| Blender | Hats, capes, accessories and broom skins, scripted or modelled like the hat |
| Dye system | Every piece takes 1-3 dye colours (shader tint, like outfit tinting today) |
| Patterns | Stripes, stars, plaid, polka dots as texture overlays |

**How you get them:** craft at the Loom and Enchanting Altar, buy in town, earn from NPC friendship,
find in chests while exploring.

**Wardrobe UI:** slot list, preview on a rotating model, dye picker, save up to 10 outfit presets,
"randomize" button. Open it from the wardrobe furniture or with a hotkey.

**Photo mode:** free camera, poses (from the animation pack), filters and frames.

### 2.10 Workshop-sim mechanics (genre inspiration: My Time at Sandrock and similar)
We borrow the genre's **mechanics**, not any game's world, characters, art or look. Bloomworks keeps
its own witch island, town and cast.

| Mechanic | Bloomworks version |
|---|---|
| Commission board | **Request Board** in the guild hall: timed orders from townsfolk, pay coins, friendship and reputation |
| Workshop ranking | **Coven Rank**: completed requests raise your workshop's rank, which unlocks bigger requests and town projects |
| Assembly station | **Enchanting Altar** doubles as a big-build station: multi-part projects (a bridge, a ferry, a clock) are built part by part, then assembled |
| Hand crafting stations | Early game: a Workbench and Mortar & Pestle you operate by hand, before you automate the same recipes |
| Ruins and relics | **Old ruins** on outer islands: dig with a wand for scrap, lost recipes and relic decor to restore at the Library |
| Relationships | Friendship levels, gifts, and the town reacting to your projects and your outfits |
| Festivals | Seasonal events in the town square: lantern night, harvest fair, fashion contest |
| House and yard | Expandable cottage plus a fenced yard where workshop machines live (fits M2/M3 house building) |

**Art direction:** warm, saturated and soft. Stylized toon shading, chunky friendly props, bright
daylight with golden-hour light, readable silhouettes. Our own palette (lavender, mint, peach, cream)
from `Palette`, not a copy of any one game.

---

## 3. Systems to build (the technical work)

| System | What it needs | Why |
|---|---|---|
| **Buildable data** | One `BUILDABLES` table: category, footprint, placement mode, cost, unlock tier, scene | Adding content becomes adding data, as CLAUDE.md asks |
| **Three placement modes** | **Grid** (machines, on the factory grid), **Snap** (structures snap to each other's sockets), **Free** (furniture on any surface, rotate in 15° steps, grid snap toggle) | Machines, houses and furniture need different feel |
| **3D placement** | Aim with a physics raycast instead of the y = 0 plane; place machines on foundations at any height | Multi-floor factories and houses on platforms |
| **3D factory grid** | Sim cells go from `Vector2i` to `Vector3i` (one layer per foundation height); ribbon lifts connect layers | Satisfactory-style stacked factories |
| **Build menu** | Categories (gathering, logistics, processing, structures, furniture), search, hotbar 1-9 | Dozens of pieces won't fit on 4 number keys |
| **Inventory and costs** | Player inventory, costs per buildable, full refund on dismantle | Makes the factory matter |
| **Mass building** | Drag to place rows of foundations, walls and ribbons; copy/paste; blueprints later | Building at scale without tedium |
| **Undo** | Ctrl+Z for place and dismantle | Cozy: mistakes are free |
| **Save/load** | Serialize the sim dictionary, structures, furniture, inventory, outfit | Already planned in the GDD |
| **Performance** | MultiMesh for repeated structure pieces, chunked world, items rendered with MultiMesh | Thousands of pieces without stutter |
| **Interaction** | Use key on doors, wardrobe, chests, machines (recipe picker) | Houses that feel lived in |
| **Modular outfits** | Clothing as separate skinned meshes bound to her skeleton; VRoid exports share the same bone names, so pieces move between files | Mix-and-match fashion instead of whole-outfit swaps |
| **NPC framework** | NPC data table (name, VRM, home, job, schedule, dialogue, likes), navigation mesh pathfinding, day clock | A town that lives on its own |
| **Dialogue and quests** | Dialogue data with branches, request quests (deliver X), friendship points | Reasons to talk to NPCs |
| **Shops and money** | Coins from selling goods, shop stock tables | Where factory output goes |

---

## 4. Milestones (in order)

Each milestone ends with something playable. Check items off as they land.

### M1: Building foundations (the base everything else needs) ✅
- [x] Machine data carries category and cost; build menu and hotbar read from it
- [x] Physics raycast aiming (machines have colliders; ribbons stay walk-through)
- [x] Build menu UI (Tab) with categories, costs, hover + 1-9 to fill the hotbar
- [x] Stash-based costs (chests and hand-gathering with E feed it); full refund on dismantle
- [x] Save/load (F5/F9) to `user://bloomworks_save.json`; ore patches use a fixed seed so saves line up
- **Done when:** you can open a menu, pick a machine, build a line, quit, reload and find it still running.

### M2: House building
- [x] Snap system (4 m tile / edge / storey slots)
- [x] Foundations, floors, walls (plain/window/door), pitched roof, stairs
- [x] Opening doors
- [x] Drag-to-place rows of foundations and walls
- [x] Material sets (timber, stone, brick)
- [x] Block-by-block building: 1 m block, slab, glass block, block stairs; aim at a face to stack, drag to fill a box
- [x] Blender machine models (gatherer, ribbon, cauldron, chest) with live "input → output %" labels
- [ ] Upstairs verified in play; more block shapes (corner, arch, half-wall)
- **Done when:** you can build a two-room cottage with a door, windows, a roof and an upstairs.

### M3: Furniture and decorating
- [ ] Free placement: snap to floors, walls (paintings) and table tops; rotate; nudge
- [ ] 20 starter pieces across bedroom, living room and workshop
- [ ] Wardrobe furniture opens the outfit UI
- [ ] Lights that actually light the room
- **Done when:** you can furnish the cottage, and it looks good in a screenshot.

### M4: Factory depth I
- [ ] Splitter, merger, ribbon lift, Big Trunk, Ribbon Mk2
- [ ] Kiln, Alchemy Table (2-input recipes), Carpenter's Bench
- [ ] Recipe picker on machines
- [ ] 3D factory grid (machines on foundations, lifts between floors)
- [ ] Resources: Moonpetal, Sugar Crystal, Starmoss, Cloudcotton, wood
- **Done when:** a two-floor factory turns raw resources into furniture parts.

### M5: The world
- [x] Terrain3D 1.1 island generated from `Island.height`: flat meadow/lane/town, terraced hills,
      north-west mountains, lake, sea; slope-blended grass and rock; ~260 trees
- [ ] Machines and foundations on hills (today they need the flat zones; blocks go anywhere)
- [ ] Nature assets (Quaternius Stylized Nature MegaKit / KayKit Forest, both CC0)
- [ ] Resource biomes: meadow (herbs), crystal cliffs, cloud peaks, shady forest, ponds
- [ ] Day/night cycle (Moon Potions glow at night)
- **Done when:** flying the broom across the island to scout resources is fun on its own.

### M5b: Fashion I
- [ ] Modular outfit system: hat, top, bottom, dress, shoes, accessory as separate meshes on her skeleton
- [ ] Pipeline: design clothing in VRoid on the witch body → export → script pulls out the clothing meshes
- [ ] 15 pieces (5 VRoid outfits split into parts, 5 Blender hats and accessories)
- [ ] Dye system (1-3 colours per piece) and 10 dye colours
- [ ] Wardrobe UI with preview, dyes and saved presets
- **Done when:** you can mix any top with any skirt and hat, dye them, and save the look.

### M5c: Town and NPCs
- [x] Town blockout north of the meadow: plaza, fountain, 4 market stalls, café terrace, tailor,
      hat shop, guild hall, 6 houses (built from the house pieces)
- [x] NPC framework: day clock (20-min day), schedules, door-aware routes, walk/idle/talk/sit/kneel
- [x] 6 named NPCs with role hats (Blender), outfits, dialogue lines and once-a-day friendship
- [x] Unique bodies: 6 CC0 VRoid sample models (assets/characters/npcs/LICENSE.txt)
- [ ] Market: sell goods for coins; tailor and hat shop sell outfit pieces
- [ ] Request quests and friendship levels with rewards
- [ ] NPCs comment on your outfit
- **Done when:** you can fly to town, sell potions, buy a new dress and do a request for the baker.

### M6: Progression
- [ ] Grandmother's Grimoire with tiers 0-6
- [ ] Research Bench and alternate recipes
- [ ] Starshards (overclocking) and Golden Sprouts hidden around the island
- [ ] Creative mode: everything unlocked, no costs
- **Done when:** a new save guides you from one gatherer to a sprawling factory.

### M7: Factory depth II
- [ ] Liquids: Dew Collector, brook channels, water wheel, barrels
- [ ] Dye Vat, Loom, Grand Alembic, Enchanting Altar
- [ ] Charmed Sorter, Ribbon Mk3/Mk4, Gatherer Mk2/Mk3
- [ ] Familiar perches (drones)
- **Done when:** the late-game chains need 4+ steps and 2 islands' worth of resources.

### M8: Scale and polish
- [ ] Copy/paste and blueprints
- [ ] Undo
- [ ] Cloud Ferry for multi-island logistics; the Moon Gate project
- [ ] Fashion II: 60+ pieces, patterns, gloves/tights/capes, broom skins, familiar collars
- [ ] Town II: 12 NPCs, house visits, festivals, town restoration projects
- [ ] Photo mode, music and SFX, menus, settings
- **Done when:** a stranger can play for 3 hours and want to keep going.

---

## 5. Asset sources (to check before using)
All candidates are free. Confirm each one's license on its download page before adding it.

| Need | Candidates |
|---|---|
| Animations | Quaternius Universal Animation Library (CC0) ✅ in use |
| Nature | Quaternius Stylized Nature MegaKit (CC0), KayKit Forest Nature Pack (CC0) |
| Modular house pieces | Quaternius / KayKit medieval and village kits, or model our own in Blender like the hat |
| Furniture | Kenney Furniture Kit (CC0), KayKit furniture packs |
| NPC characters | Open Source Avatars 100Avatars (CC0 VRMs), VRoid CC0 samples |
| Terrain | Terrain3D (MIT add-on) |

Matching style matters more than any single pack. Prefer one artist per category, and keep
textures at 1K (CLAUDE.md budget).

---

## 6. Decisions to make
1. **Structure grid size.** Satisfactory uses 8 m foundations. A 4 m foundation (2×2 factory
   cells) feels better for a cozy house and still lines up with machines. *Recommended: 4 m.*
2. **Wall height.** 3 m per storey; blocks are 1 m, so 4 blocks span a tile and 3 stack to a storey.
3. **Machines indoors?** Yes. Machines snap to the factory grid on any foundation, so the
   workshop can be inside the house.
4. **NPC art style.** CC0 VRMs come from many artists and won't all match the witch. Either keep
   named NPCs VRoid-made (same style) and use CC0 ones only for background walkers, or accept the mix.
   *Recommended: named NPCs in VRoid.*
5. **Clothing pipeline.** VRoid clothing only fits VRoid bodies of the same proportions. If NPCs
   should share outfits, they need the same body base. *Recommended: clothing for the player only.*
6. **Scope.** This roadmap is far bigger than the GDD's 4-week vertical slice. M1-M3 plus a small
   M4 is a good first playable; M5 onward is the long road.
