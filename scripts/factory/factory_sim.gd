extends Node
## Factory simulation — pure data, no visuals.
## Grid cells are Vector2i, each CELL meters wide. Direction 0..3 = N, E, S, W (north = -Z).
##
## Machines run on magic: no power grid, ever.
## Recipes live in RECIPES (id -> {machine, in, out, time, tier, tags, byproduct?}).
## Processing machines have a multi-item input buffer (`in_items`) and resolve a recipe once the
## buffer exactly matches a recipe that machine can run (default recipes first, alternates after).

signal machine_added(cell: Vector2i)
signal machine_removed(cell: Vector2i)
signal storage_changed(totals: Dictionary)
signal machine_painted(cell: Vector2i)
signal given(cell: Vector2i, count: int)   # potions poured away into a Giving Bowl

const CELL := 2.0
## Machines sit at any height (ground, foundations, floors). Neighbours hand items across a
## step of up to STEP metres; a lift reaches up or down one storey more.
const STEP := 0.75
const LIFT_REACH := 3.8
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

const ITEMS := {
	# raw resources (all renewable from source nodes)
	"moonpetal": {"name": "Moonpetal", "color": Color("c9b6ff"), "kind": "solid"},
	"sugar_crystal": {"name": "Sugar Crystal", "color": Color("ffd1e6"), "kind": "solid"},
	"wood": {"name": "Timber", "color": Color("c98b5a"), "kind": "solid"},
	"stone": {"name": "Stone", "color": Color("b9b4c9"), "kind": "solid"},
	"quartz": {"name": "Quartz", "color": Color("dff6ff"), "kind": "solid"},
	"glowcap": {"name": "Glowcap", "color": Color("9dffd0"), "kind": "solid"},
	"spring_water": {"name": "Spring Water", "color": Color("8fd3ff"), "kind": "liquid"},
	"clay": {"name": "Clay", "color": Color("d9a07a"), "kind": "solid"},
	"honey": {"name": "Honey", "color": Color("ffc24d"), "kind": "liquid"},
	"cloudcotton": {"name": "Cloudcotton", "color": Color("f4f0ff"), "kind": "solid"},
	"aether_mote": {"name": "Aether Mote", "color": Color("d6b3ff"), "kind": "solid"},
	# biome resources: each grows in one biome, so factories need couriers between them
	"frost_crystal": {"name": "Frost Crystal", "color": Color("c8ecff"), "kind": "solid", "biome": "frost"},
	"ember_coal": {"name": "Ember Coal", "color": Color("ff7a4a"), "kind": "solid", "biome": "ember"},
	"sunstone": {"name": "Sunstone", "color": Color("ffcf6b"), "kind": "solid", "biome": "desert"},
	"moonbloom": {"name": "Moonbloom", "color": Color("a77bff"), "kind": "solid", "biome": "grove"},
	"bamboo": {"name": "Bamboo", "color": Color("8fc45a"), "kind": "solid", "biome": "bamboo"},
	"blossom": {"name": "Sakura Blossom", "color": Color("ffb3d1"), "kind": "solid", "biome": "fields"},
	"bog_peat": {"name": "Bog Peat", "color": Color("6b5a3e"), "kind": "solid", "biome": "marsh"},
	"sea_salt": {"name": "Sea Salt", "color": Color("f4f7ff"), "kind": "solid", "biome": "coast"},
	"elder_sap": {"name": "Elder Sap", "color": Color("d99a4a"), "kind": "liquid", "biome": "elder"},
	"star_ore": {"name": "Star Ore", "color": Color("b9c4ff"), "kind": "solid"},
	# potions & liquids
	"moon_potion": {"name": "Moon Potion", "color": Color("7b5cff"), "kind": "potion"},
	"sweet_elixir": {"name": "Sweet Elixir", "color": Color("ff4f97"), "kind": "potion"},
	"starlight_tonic": {"name": "Starlight Tonic", "color": Color("8ef4e8"), "kind": "potion"},
	"faerie_cordial": {"name": "Faerie Cordial", "color": Color("ffc8ef"), "kind": "potion"},
	"glowcap_salve": {"name": "Glowcap Salve", "color": Color("7ff0b0"), "kind": "potion"},
	"moon_dew": {"name": "Moon Dew", "color": Color("8fd3ff"), "kind": "liquid"},
	"dew_tonic": {"name": "Dew Tonic", "color": Color("a6e6ff"), "kind": "potion"},
	"dew_jar": {"name": "Jarred Dew", "color": Color("b8ecff"), "kind": "potion"},
	"aether_foam": {"name": "Aether Foam", "color": Color("bfe9ff"), "kind": "potion"},
	"astral_elixir": {"name": "Astral Elixir", "color": Color("c6a6ff"), "kind": "potion"},
	# materials & goods
	"moon_glass": {"name": "Moon Glass", "color": Color("bfe7ff"), "kind": "material"},
	"glass_lens": {"name": "Glass Lens", "color": Color("e8fbff"), "kind": "material"},
	"glass_jar": {"name": "Glass Jar", "color": Color("d8f3ff"), "kind": "material"},
	"plank": {"name": "Plank", "color": Color("e0b487"), "kind": "material"},
	"timber_frame": {"name": "Timber Frame", "color": Color("a9744f"), "kind": "material"},
	"clay_brick": {"name": "Clay Brick", "color": Color("c97b5a"), "kind": "material"},
	"glowing_lantern": {"name": "Glowing Lantern", "color": Color("ffe9a8"), "kind": "material"},
	"cloud_thread": {"name": "Cloud Thread", "color": Color("f6f2ff"), "kind": "material"},
	"cloud_cloth": {"name": "Cloud Cloth", "color": Color("e6dfff"), "kind": "material"},
	"moon_silk": {"name": "Moon Silk", "color": Color("b7a6ff"), "kind": "material"},
	"moon_dye": {"name": "Moon Dye", "color": Color("6f8dff"), "kind": "material"},
	"wind_charm": {"name": "Wind Charm", "color": Color("b8f5e0"), "kind": "material"},
	"petal_residue": {"name": "Petal Residue", "color": Color("b68ad9"), "kind": "solid"},
	"starmetal_ingot": {"name": "Starmetal Ingot", "color": Color("cfd6ff"), "kind": "material"},
	"aether_dust": {"name": "Aether Dust", "color": Color("f0d5ff"), "kind": "material"},
	# from the shops: for giving, not for machines
	"moonberry_bun": {"name": "Moonberry Bun", "color": Color("d99a5b"), "kind": "treat"},
	"honey_cake": {"name": "Honey Cake", "color": Color("f0b64f"), "kind": "treat"},
	"star_biscuit": {"name": "Star Biscuit", "color": Color("e8c48a"), "kind": "treat"},
	"petal_tea": {"name": "Petal Tea", "color": Color("d9a0c0"), "kind": "treat"},
	"moon_gate_key": {"name": "Moon Gate Key", "color": Color("ffe08a"), "kind": "key"},
	"moon_ribbon": {"name": "Moon Ribbon", "color": Color("8f7bff"), "kind": "keepsake"},
	"promise_lantern": {"name": "Lantern Promise", "color": Color("ffc4dc"), "kind": "keepsake"},
}

## Recipes are checked in insertion order; default recipes come before alternates.
## `out` is the primary output (pushed to the facing cell, count may be > 1);
## `byproduct` goes straight to the stash when the recipe finishes (MVP choice).
const RECIPES := {
	# --- Cauldron: 1 -> 1 potions & recycling ---
	"moon_potion": {"machine": "cauldron", "in": {"moonpetal": 1}, "out": {"moon_potion": 1}, "time": 3.0, "tier": 0, "tags": ["potion"]},
	"sweet_elixir": {"machine": "cauldron", "in": {"sugar_crystal": 1}, "out": {"sweet_elixir": 1}, "time": 3.0, "tier": 0, "tags": ["potion"]},
	"glowcap_salve": {"machine": "cauldron", "in": {"glowcap": 2}, "out": {"glowcap_salve": 1}, "time": 4.0, "tier": 1, "tags": ["potion"]},
	"dew_tonic": {"machine": "cauldron", "in": {"moon_dew": 1, "glowcap": 1}, "out": {"dew_tonic": 1}, "time": 3.0, "tier": 4, "tags": ["potion"]},
	"petal_recycle": {"machine": "cauldron", "in": {"petal_residue": 1, "spring_water": 1}, "out": {"moonpetal": 2}, "time": 4.0, "tier": 4, "tags": ["potion", "byproduct_loop"]},
	# --- biome resources ---
	"frost_glass": {"machine": "kiln", "in": {"frost_crystal": 2}, "out": {"moon_glass": 2}, "time": 3.0, "tier": 2, "tags": ["glass", "alternate"]},
	"coal_starmetal": {"machine": "ember_hearth", "in": {"ember_coal": 2, "stone": 2, "quartz": 1}, "out": {"starmetal_ingot": 1}, "time": 6.0, "tier": 3, "tags": ["metal", "alternate"]},
	"sunstone_lens": {"machine": "kiln", "in": {"sunstone": 1, "moon_glass": 1}, "out": {"glass_lens": 2}, "time": 4.0, "tier": 2, "tags": ["glass", "alternate"]},
	"moonbloom_dye": {"machine": "dye_vat", "in": {"moonbloom": 2}, "out": {"moon_dye": 2}, "time": 3.0, "tier": 2, "tags": ["dye", "alternate"]},
	"bamboo_planks": {"machine": "carpenter_bench", "in": {"bamboo": 2}, "out": {"plank": 4}, "time": 3.0, "tier": 2, "tags": ["wood", "alternate"]},
	"blossom_cordial": {"machine": "cauldron", "in": {"blossom": 2, "spring_water": 1}, "out": {"faerie_cordial": 1}, "time": 4.0, "tier": 2, "tags": ["potion", "alternate"]},
	"peat_brick": {"machine": "kiln", "in": {"bog_peat": 1, "clay": 1}, "out": {"clay_brick": 2}, "time": 4.0, "tier": 2, "tags": ["brick", "alternate"]},
	"salted_jar": {"machine": "jarring_table", "in": {"sea_salt": 1, "honey": 1, "glass_jar": 1}, "out": {"dew_jar": 2}, "time": 4.0, "tier": 3, "tags": ["potion", "alternate"]},
	"star_smelt": {"machine": "ember_hearth", "in": {"star_ore": 3}, "out": {"starmetal_ingot": 1}, "time": 5.0, "tier": 3, "tags": ["metal", "alternate"]},
	"elder_tonic": {"machine": "alchemy_table", "in": {"elder_sap": 1, "moonpetal": 2}, "out": {"starlight_tonic": 1}, "time": 4.0, "tier": 2, "tags": ["potion", "alternate"]},
	# --- Kiln: glass, bricks, jars (1 -> many) ---
	"moon_glass": {"machine": "kiln", "in": {"quartz": 2}, "out": {"moon_glass": 1}, "time": 4.0, "tier": 1, "tags": ["glass"]},
	"glass_jar": {"machine": "kiln", "in": {"moon_glass": 1}, "out": {"glass_jar": 2}, "time": 3.0, "tier": 1, "tags": ["glass"]},
	"clay_brick": {"machine": "kiln", "in": {"clay": 2}, "out": {"clay_brick": 1}, "time": 4.0, "tier": 1, "tags": ["brick"]},
	"glass_lens": {"machine": "kiln", "in": {"moon_glass": 2}, "out": {"glass_lens": 1}, "time": 5.0, "tier": 1, "tags": ["glass"]},
	# --- Spinning Wheel ---
	"cloud_thread": {"machine": "spinning_wheel", "in": {"cloudcotton": 2}, "out": {"cloud_thread": 2}, "time": 3.0, "tier": 2, "tags": ["cloth"]},
	# --- Carpenter's Bench ---
	"plank": {"machine": "carpenter_bench", "in": {"wood": 2}, "out": {"plank": 3}, "time": 3.0, "tier": 2, "tags": ["wood"]},
	"timber_frame": {"machine": "carpenter_bench", "in": {"plank": 2, "wood": 1}, "out": {"timber_frame": 1}, "time": 4.0, "tier": 2, "tags": ["wood"]},
	# --- Alchemy Table: 2 -> 1 potions, charms, alternates ---
	"starlight_tonic": {"machine": "alchemy_table", "in": {"moon_potion": 1, "moon_glass": 1}, "out": {"starlight_tonic": 1}, "time": 4.0, "tier": 2, "tags": ["potion"]},
	"faerie_cordial": {"machine": "alchemy_table", "in": {"sweet_elixir": 1, "glowcap": 1}, "out": {"faerie_cordial": 1}, "time": 4.0, "tier": 2, "tags": ["potion"]},
	"glowing_lantern": {"machine": "alchemy_table", "in": {"glass_lens": 1, "moon_potion": 1}, "out": {"glowing_lantern": 1}, "time": 4.0, "tier": 2, "tags": ["decor"]},
	"wind_charm": {"machine": "alchemy_table", "in": {"cloud_cloth": 1, "aether_mote": 1}, "out": {"wind_charm": 1}, "time": 5.0, "tier": 4, "tags": ["charm"]},
	"candied_elixir": {"machine": "alchemy_table", "in": {"sugar_crystal": 1, "honey": 1}, "out": {"sweet_elixir": 2}, "time": 6.0, "tier": 2, "tags": ["potion", "alternate"]},
	"honeyed_tonic": {"machine": "alchemy_table", "in": {"moon_potion": 2, "honey": 1}, "out": {"starlight_tonic": 2}, "time": 6.0, "tier": 2, "tags": ["potion", "alternate"]},
	# --- Ember Hearth: 2 -> 1 foundry & lens alternate ---
	"ember_glass": {"machine": "ember_hearth", "in": {"quartz": 2, "stone": 1}, "out": {"moon_glass": 2}, "time": 4.0, "tier": 3, "tags": ["glass"]},
	"sun_baked_lens": {"machine": "ember_hearth", "in": {"quartz": 3}, "out": {"glass_lens": 1}, "time": 6.0, "tier": 3, "tags": ["glass", "alternate"]},
	# --- Loom: 2 -> 1 cloth & alternate ---
	"cloud_cloth": {"machine": "loom", "in": {"cloud_thread": 2}, "out": {"cloud_cloth": 1}, "time": 4.0, "tier": 3, "tags": ["cloth"]},
	"moon_silk": {"machine": "loom", "in": {"cloud_cloth": 1, "moon_potion": 1}, "out": {"moon_silk": 1}, "time": 5.0, "tier": 3, "tags": ["cloth"]},
	"rough_weave_cloth": {"machine": "loom", "in": {"cloudcotton": 4}, "out": {"cloud_cloth": 1}, "time": 5.0, "tier": 3, "tags": ["cloth", "alternate"]},
	# --- Dye Vat ---
	"moon_dye": {"machine": "dye_vat", "in": {"moon_dew": 1, "moonpetal": 2}, "out": {"moon_dye": 2}, "time": 4.0, "tier": 3, "tags": ["dye"]},
	# --- Grand Alembic: liquid + solid -> primary + by-product ---
	"moon_dew": {"machine": "grand_alembic", "in": {"moon_potion": 1, "spring_water": 2}, "out": {"moon_dew": 2}, "byproduct": {"petal_residue": 1}, "time": 6.0, "tier": 4, "tags": ["liquid", "byproduct"]},
	# --- Jarring Table ---
	"dew_jar": {"machine": "jarring_table", "in": {"moon_dew": 2, "glass_jar": 1}, "out": {"dew_jar": 2}, "time": 4.0, "tier": 4, "tags": ["ration"]},
	# --- Whisking Basin: liquid + solids ---
	"aether_foam": {"machine": "whisking_basin", "in": {"starlight_tonic": 1, "moon_dew": 2, "cloud_thread": 1}, "out": {"aether_foam": 1}, "time": 6.0, "tier": 5, "tags": ["potion"]},
	# --- Comet Carousel, Aether Sieve, Transmutation Mirror ---
	"starmetal_ingot": {"machine": "comet_carousel", "in": {"quartz": 2, "sugar_crystal": 2, "moon_glass": 1}, "out": {"starmetal_ingot": 1}, "time": 8.0, "tier": 6, "tags": ["metal"]},
	"aether_dust": {"machine": "aether_sieve", "in": {"starmetal_ingot": 1, "moon_dew": 2, "glowcap": 2, "quartz": 1}, "out": {"aether_dust": 1}, "byproduct": {"petal_residue": 1}, "time": 8.0, "tier": 6, "tags": ["astral", "byproduct"]},
	"transmute_glass": {"machine": "transmutation_mirror", "in": {"stone": 2, "moon_dew": 1}, "out": {"moon_glass": 1}, "time": 6.0, "tier": 6, "tags": ["astral", "alternate"]},
	# --- Enchanting Altar: 4 -> 1 finishers ---
	"astral_elixir": {"machine": "enchanting_altar", "in": {"starlight_tonic": 1, "faerie_cordial": 1, "moon_dew": 1}, "out": {"astral_elixir": 1}, "time": 8.0, "tier": 5, "tags": ["potion"]},
	"moon_gate_key": {"machine": "enchanting_altar", "in": {"wind_charm": 1, "moon_silk": 1, "glass_lens": 1, "moon_dew": 2}, "out": {"moon_gate_key": 1}, "time": 8.0, "tier": 5, "tags": ["key"]},
	# --- Keepsakes: only made when chosen by hand, so an automatic line never turns into one ---
	"moon_ribbon": {"machine": "loom", "in": {"moon_silk": 1, "moon_dye": 1}, "out": {"moon_ribbon": 1}, "time": 10.0, "tier": 4, "tags": ["keepsake"]},
	"promise_lantern": {"machine": "enchanting_altar", "in": {"glowing_lantern": 1, "moon_silk": 1, "astral_elixir": 1}, "out": {"promise_lantern": 1}, "time": 12.0, "tier": 6, "tags": ["keepsake"]},
}

## Build menu order. Every machine names one of these as its category.
const CATEGORIES := ["gathering", "logistics", "processing", "storage"]

const MACHINES := {
	# --- gathering ---
	"gatherer": {"name": "Sprout Gatherer", "category": "gathering", "cost": {"moonpetal": 5}, "interval": 2.0, "gathers": [], "color": Color("b9e4a0"), "collider": 2.1, "label_y": 2.4},
	"gatherer_mk2": {"name": "Bountiful Gatherer Mk2", "category": "gathering", "cost": {"moonpetal": 8, "wood": 10, "moon_glass": 1}, "interval": 1.35, "gathers": [], "color": Color("c6f0a8"), "collider": 2.1, "label_y": 2.4},
	"gatherer_mk3": {"name": "Abundant Gatherer Mk3", "category": "gathering", "cost": {"moonpetal": 10, "plank": 4, "starmetal_ingot": 1}, "interval": 1.0, "gathers": [], "color": Color("d8ffb8"), "collider": 2.1, "label_y": 2.4},
	"crystal_chipper": {"name": "Crystal Chipper", "category": "gathering", "cost": {"moonpetal": 4, "wood": 4, "stone": 4}, "interval": 1.5, "gathers": ["sugar_crystal", "quartz"], "color": Color("ffc7e8"), "collider": 1.7, "label_y": 2.1},
	"dew_collector": {"name": "Dew Collector", "category": "gathering", "cost": {"moonpetal": 4, "wood": 6, "stone": 6}, "interval": 2.0, "gathers": ["spring_water"], "color": Color("8fd3ff"), "collider": 1.5, "label_y": 1.9},
	"cloud_spinner": {"name": "Cloud Spinner", "category": "gathering", "cost": {"wood": 8, "moonpetal": 6, "stone": 4}, "interval": 2.0, "gathers": ["cloudcotton"], "color": Color("f4f0ff"), "collider": 1.7, "label_y": 2.1},
	"beehive": {"name": "Beehive", "category": "gathering", "cost": {"wood": 10, "moonpetal": 6}, "interval": 2.0, "gathers": ["honey"], "color": Color("ffc24d"), "collider": 1.6, "label_y": 2.0},
	"mushroom_ring": {"name": "Mushroom Ring", "category": "gathering", "cost": {"stone": 6, "moonpetal": 6, "wood": 4}, "interval": 2.0, "gathers": ["glowcap"], "color": Color("9dffd0"), "collider": 1.2, "label_y": 1.7},
	# --- logistics ---
	"ribbon": {"name": "Floating Ribbon", "category": "logistics", "cost": {"moonpetal": 1}, "speed": 1.5, "color": Color("fff0f6"), "collider": 0.5},
	"ribbon_mk2": {"name": "Humming Ribbon Mk2", "category": "logistics", "cost": {"moonpetal": 2, "wood": 2}, "speed": 2.6, "color": Color("d9fff6"), "collider": 0.5},
	"ribbon_mk3": {"name": "Glimmer Ribbon Mk3", "category": "logistics", "cost": {"moonpetal": 3, "plank": 2, "moon_glass": 1}, "speed": 4.0, "color": Color("fff5cf"), "collider": 0.5},
	"ribbon_mk4": {"name": "Zephyr Ribbon Mk4", "category": "logistics", "cost": {"moon_glass": 2, "plank": 2, "moon_dew": 1}, "speed": 5.5, "color": Color("d5fff0"), "collider": 0.5},
	"ribbon_mk5": {"name": "Gale Ribbon Mk5", "category": "logistics", "cost": {"moon_glass": 2, "cloud_cloth": 1, "starmetal_ingot": 1}, "speed": 7.0, "color": Color("e6e0ff"), "collider": 0.5},
	"ribbon_mk6": {"name": "Tempest Ribbon Mk6", "category": "logistics", "cost": {"aether_dust": 1, "plank": 2, "moon_glass": 2}, "speed": 9.0, "color": Color("ffe8f4"), "collider": 0.5},
	"ribbon_arc": {"name": "Soaring Ribbon", "category": "logistics", "cost": {"moonpetal": 8, "wood": 4}, "span": 3.0, "color": Color("d9c6ff"), "collider": 0.5},
	"ribbon_arc_end": {"name": "Soaring Ribbon", "category": "none", "cost": {}, "speed": 1.5, "color": Color("d9c6ff"), "collider": 0.5},
	"ribbon_splitter": {"name": "Ribbon Splitter", "category": "logistics", "cost": {"moonpetal": 4, "wood": 2}, "speed": 1.5, "color": Color("9fffea"), "collider": 0.55, "label_y": 1.0},
	"ribbon_sorter": {"name": "Smart Splitter", "category": "logistics", "cost": {"moonpetal": 6, "wood": 4, "quartz": 2}, "speed": 1.5, "sorts": true, "color": Color("c9b6ff"), "collider": 0.55, "label_y": 1.1},
	"waystone": {"name": "Waystone", "category": "logistics", "cost": {"stone": 12, "aether_mote": 2}, "teleport": true, "color": Color("9fe7ff"), "collider": 2.6, "label_y": 3.0},
	"broom_post": {"name": "Broom Post", "category": "logistics", "cost": {"wood": 12, "moonpetal": 8, "stone": 6}, "capacity": 60, "courier": true, "color": Color("e8c9a0"), "collider": 2.4, "label_y": 2.9},
	"ribbon_lift": {"name": "Ribbon Lift", "category": "logistics", "cost": {"moonpetal": 4, "wood": 4}, "speed": 1.2, "lift": true, "color": Color("ffe0f0"), "collider": 3.2},
	"ribbon_merger": {"name": "Ribbon Merger", "category": "logistics", "cost": {"moonpetal": 4, "stone": 2}, "speed": 1.5, "color": Color("ffd9a8"), "collider": 0.55, "label_y": 1.0},
	"giving_bowl": {"name": "Giving Bowl", "category": "logistics", "cost": {"stone": 8, "moon_glass": 1}, "gives": "potion", "color": Color("bfe9ff"), "collider": 1.0, "label_y": 1.5},
	# --- processing ---
	"cauldron": {"name": "Bubbling Cauldron", "category": "processing", "role": "processor", "cost": {"moonpetal": 10, "sugar_crystal": 4}, "color": Color("5b4b8a"), "collider": 1.5, "label_y": 1.7},
	"kiln": {"name": "Kiln", "category": "processing", "role": "processor", "cost": {"stone": 10, "wood": 6}, "color": Color("e8a87c"), "collider": 1.5, "label_y": 1.75},
	"spinning_wheel": {"name": "Spinning Wheel", "category": "processing", "role": "processor", "cost": {"wood": 10, "moonpetal": 6}, "color": Color("cfe8ff"), "collider": 1.5, "label_y": 1.75},
	"carpenter_bench": {"name": "Carpenter's Bench", "category": "processing", "role": "processor", "cost": {"wood": 12, "stone": 4}, "color": Color("c98b5a"), "collider": 1.3, "label_y": 1.55},
	"alchemy_table": {"name": "Alchemy Table", "category": "processing", "role": "processor", "cost": {"moonpetal": 8, "wood": 6, "stone": 4}, "color": Color("ffc8ef"), "collider": 1.45, "label_y": 1.75},
	"ember_hearth": {"name": "Ember Hearth", "category": "processing", "role": "processor", "cost": {"stone": 14, "wood": 8}, "color": Color("ff9c6b"), "collider": 1.5, "label_y": 1.8},
	"loom": {"name": "Loom", "category": "processing", "role": "processor", "cost": {"wood": 12, "moonpetal": 8, "stone": 6}, "color": Color("e6dfff"), "collider": 1.6, "label_y": 1.9},
	"dye_vat": {"name": "Dye Vat", "category": "processing", "role": "processor", "cost": {"wood": 8, "stone": 8, "moonpetal": 4}, "color": Color("6f8dff"), "collider": 1.4, "label_y": 1.65},
	"grand_alembic": {"name": "Grand Alembic", "category": "processing", "role": "processor", "cost": {"moon_glass": 3, "plank": 2, "clay_brick": 2}, "color": Color("8fd3ff"), "collider": 1.7, "label_y": 2.0},
	"jarring_table": {"name": "Jarring Table", "category": "processing", "role": "processor", "cost": {"plank": 3, "clay_brick": 2}, "color": Color("d8f3ff"), "collider": 1.3, "label_y": 1.55},
	"whisking_basin": {"name": "Whisking Basin", "category": "processing", "role": "processor", "cost": {"moon_glass": 3, "plank": 2, "moon_dew": 2}, "color": Color("bfe9ff"), "collider": 1.4, "label_y": 1.65},
	"comet_carousel": {"name": "Comet Carousel", "category": "processing", "role": "processor", "cost": {"moon_glass": 4, "glass_lens": 2, "plank": 3, "moon_dew": 2}, "color": Color("ffe08a"), "collider": 1.8, "label_y": 2.1},
	"aether_sieve": {"name": "Aether Sieve", "category": "processing", "role": "processor", "cost": {"moon_glass": 4, "cloud_cloth": 2, "starmetal_ingot": 1, "moon_dew": 2}, "color": Color("f0d5ff"), "collider": 1.6, "label_y": 1.9},
	"transmutation_mirror": {"name": "Transmutation Mirror", "category": "processing", "role": "processor", "cost": {"glass_lens": 2, "moon_glass": 4, "moon_dew": 3}, "color": Color("cfd6ff"), "collider": 1.7, "label_y": 2.0},
	"enchanting_altar": {"name": "Enchanting Altar", "category": "processing", "role": "processor", "cost": {"starlight_tonic": 2, "moon_glass": 3, "plank": 4, "moon_dew": 1}, "color": Color("d6b3ff"), "collider": 1.7, "label_y": 2.0},
	# --- storage ---
	"chest": {"name": "Witch's Chest", "category": "storage", "cost": {"moonpetal": 8}, "color": Color("c98b5a"), "capacity": 100, "collider": 1.25},
	"big_trunk": {"name": "Big Trunk", "category": "storage", "cost": {"wood": 12, "moonpetal": 8}, "color": Color("b07a50"), "capacity": 300, "collider": 1.4},
	"rain_barrel": {"name": "Rain Barrel", "category": "storage", "cost": {"wood": 8, "stone": 4, "moonpetal": 4}, "accepts_kind": "liquid", "color": Color("8fd3ff"), "capacity": 100, "collider": 1.25, "label_y": 1.6},
	"cistern": {"name": "Cistern", "category": "storage", "cost": {"stone": 12, "clay_brick": 4, "moon_glass": 1}, "accepts_kind": "liquid", "color": Color("bfe9ff"), "capacity": 300, "collider": 1.55, "label_y": 1.95},
}

## A new game starts with enough for a gatherer, a few ribbons and a first little room.
## A Smart Splitter's filter per branch (forward, left, right): an item id, or one of these.
const FILTER_ANY := "any"
const FILTER_NONE := "none"
const FILTER_OVERFLOW := "overflow"

## A chest hands one item to the machine it faces this often (seconds).
const UNLOAD_TIME := 0.5
## Broom couriers: items per flight, flying speed (m/s) and the shortest flight (s).
const BROOM_LOAD := 20
const ARC_GAP := 0.85   # metres between things on a Soaring Ribbon
const BROOM_SPEED := 14.0
const BROOM_MIN_TIME := 3.0

const STARTING_ITEMS := {"moonpetal": 12, "wood": 24, "stone": 16}
const SAVE_VERSION := 3

var machines: Dictionary = {}   # Vector2i -> Dictionary
var source_nodes: Dictionary = {}  # Vector2i -> item id (herb patches, crystal beds, springs...)
var totals: Dictionary = {}     # item id -> count in the witch's bag (hand-gathered, taken from chests)
## Creative (the default): building is free and dismantling refunds nothing.
var creative := true
var _arc: Dictionary = {}         # the far end of the Soaring Ribbon being placed
var _automatic: Dictionary = {}   # machine type -> the recipes it may pick by itself
var _machine_recipes: Dictionary = {}  # machine type -> Array[String] of recipe ids


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


func recipes_for(machine: String) -> Array:
	if not _machine_recipes.has(machine):
		var list := []
		for rid in RECIPES:
			if RECIPES[rid]["machine"] == machine:
				list.append(rid)
		_machine_recipes[machine] = list
	return _machine_recipes[machine]


## Empty selection preserves automatic recipe matching. A running batch completes as usual.
func select_recipe(cell: Vector2i, recipe_id: String) -> bool:
	if not machines.has(cell):
		return false
	var m: Dictionary = machines[cell]
	var available := recipes_for(m.type)
	if available.is_empty() or (recipe_id != "" and recipe_id not in available):
		return false
	if m.selected_recipe == recipe_id:
		return true
	m.selected_recipe = recipe_id
	if not m.in_items.is_empty():
		var returned: Dictionary = m.in_items
		m.in_items = {}
		refund(returned)
	return true


func height_of(cell: Vector2i) -> float:
	return float(machines[cell].get("h", 0.0)) if machines.has(cell) else 0.0


## Can an item cross from `from` to `to`, given their heights?
func reaches(from: Vector2i, to: Vector2i) -> bool:
	var dh := absf(height_of(to) - height_of(from))
	if dh <= STEP:
		return true
	var lift: bool = MACHINES[machines[from].type].has("lift") or MACHINES[machines[to].type].has("lift")
	return lift and dh <= LIFT_REACH


func can_place(type: String, cell: Vector2i, on_ground := true) -> bool:
	if machines.has(cell) or not MACHINES.has(type):
		return false
	if not on_ground:
		return not MACHINES[type].has("gathers")
	if MACHINES[type].has("gathers"):
		if not source_nodes.has(cell):
			return false
		var wanted: Array = MACHINES[type]["gathers"]
		return wanted.is_empty() or source_nodes[cell] in wanted
	return not source_nodes.has(cell)


func place(type: String, cell: Vector2i, dir: int, h := 0.0, on_ground := true) -> bool:
	if not MACHINES.has(type) or not can_place(type, cell, on_ground):
		return false
	machines[cell] = {
		"type": type, "dir": dir % 4, "h": h,
		"item": "", "progress": 0.0,   # ribbons / splitters / mergers
		"in_items": {}, "recipe": "",  # processors: multi-input buffer + active recipe
		"selected_recipe": "",        # empty means automatic
		"output": "", "output_n": 0,   # completed output waiting for a ribbon
		"timer": 0.0,
		"route": 0,                    # splitter's next forward/left/right branch
		"side": {},                    # by-products waiting to leave through the left side
	}
	if MACHINES[type].has("span"):
		machines[cell].merge(_arc)
	if MACHINES[type].has("sorts"):
		machines[cell]["filters"] = [FILTER_ANY, FILTER_ANY, FILTER_ANY]
	if MACHINES[type].has("capacity"):
		machines[cell]["contents"] = {}
		machines[cell]["out_filter"] = FILTER_ANY
	if MACHINES[type].has("courier"):
		machines[cell]["link"] = []
		machines[cell]["trip"] = -1.0
		machines[cell]["cargo"] = {}
		machines[cell]["carries"] = FILTER_ANY
		machines[cell]["out_filter"] = FILTER_NONE
	machine_added.emit(cell)
	return true


## A Soaring Ribbon from one cell to another: {"cell", "dir", "h", "ground"} for each end, and how high
## it arches. It fills both cells and carries what comes in at the first out of the second.
func place_arc(from: Dictionary, to: Dictionary, arch: float) -> bool:
	if from.cell == to.cell or not can_place("ribbon_arc", from.cell, from.ground) or not can_place("ribbon_arc_end", to.cell, to.ground):
		return false
	var long := ArcPath.length(arc_points(from.cell, from.dir, from.h, to.cell, to.dir, to.h, arch))
	if long > ArcPath.LONGEST or long < ArcPath.SHORTEST:
		return false
	place("ribbon_arc_end", to.cell, to.dir, to.h, to.ground)
	machines[to.cell]["from"] = [from.cell.x, from.cell.y]
	_arc = {"to": [to.cell.x, to.cell.y], "to_dir": to.dir % 4, "to_h": to.h, "arch": arch, "length": long, "load": []}
	place("ribbon_arc", from.cell, from.dir, from.h, from.ground)
	return true


static func arc_points(a: Vector2i, a_dir: int, a_h: float, b: Vector2i, b_dir: int, b_h: float, arch: float) -> PackedVector3Array:
	return ArcPath.points(Vector3((a.x + 0.5) * CELL, a_h, (a.y + 0.5) * CELL), DIRS[a_dir % 4], Vector3((b.x + 0.5) * CELL, b_h, (b.y + 0.5) * CELL), DIRS[b_dir % 4], arch)


## The cells a machine fills: both ends of a Soaring Ribbon, else just its own.
func cells_of(cell: Vector2i) -> Array:
	var m: Dictionary = machines.get(cell, {})
	if m.has("to"):
		return [cell, Vector2i(m.to[0], m.to[1])]
	if m.has("from"):
		return [Vector2i(m.from[0], m.from[1]), cell]
	return [cell]


## Sets a Smart Splitter branch (0 forward, 1 left, 2 right) to an item id or a FILTER_*.
func set_filter(cell: Vector2i, branch: int, value: String) -> bool:
	if not machines.has(cell) or not machines[cell].has("filters") or branch < 0 or branch > 2:
		return false
	if value not in [FILTER_ANY, FILTER_NONE, FILTER_OVERFLOW] and not ITEMS.has(value):
		return false
	machines[cell].filters[branch] = value
	return true


## How many of `id` the bag and every chest hold together.
func stored(id: String) -> int:
	var n := int(totals.get(id, 0))
	for cell in machines:
		n += int(machines[cell].get("contents", {}).get(id, 0))
	return n


func held(cell: Vector2i) -> int:
	var n := 0
	var contents: Dictionary = machines[cell].get("contents", {})
	for id in contents:
		n += int(contents[id])
	return n


## Room for `count` more of `item` in a chest (fewer when it's nearly full); 0 when it can't take it.
func room_for(cell: Vector2i, item: String, count := 1) -> int:
	if not machines.has(cell) or not machines[cell].has("contents"):
		return 0
	var def: Dictionary = MACHINES[machines[cell].type]
	if def.has("accepts_kind") and (not ITEMS.has(item) or ITEMS[item].get("kind", "") != def.accepts_kind):
		return 0
	return mini(count, int(def.capacity) - held(cell))


## Moves up to `count` of `id` from a chest into the bag. Returns how many moved.
func take(cell: Vector2i, id: String, count: int) -> int:
	if not machines.has(cell):
		return 0
	var contents: Dictionary = machines[cell].get("contents", {})
	var n := mini(count, int(contents.get(id, 0)))
	if n <= 0:
		return 0
	_store(cell, id, -n)
	add_items(id, n)
	return n


## Moves up to `count` of `id` from the bag into a chest. Returns how many moved.
func put(cell: Vector2i, id: String, count: int) -> int:
	var n := mini(room_for(cell, id, count), int(totals.get(id, 0)))
	if n <= 0:
		return 0
	_store(cell, id, n)
	add_items(id, -n)
	return n


## Pours up to `count` of a potion from the bag into a Giving Bowl. Returns how many went.
func give(cell: Vector2i, id: String, count: int) -> int:
	var n := mini(count, int(totals.get(id, 0)))
	if n <= 0 or ITEMS[id].kind != MACHINES[machines[cell].type].gives:
		return 0
	add_items(id, -n)
	_pour(cell, n)
	return n


func _pour(cell: Vector2i, n: int) -> void:
	machines[cell].given = int(machines[cell].get("given", 0)) + n
	given.emit(cell, n)


## What a chest sends out the side it faces: everything (any), nothing (none) or one item id.
func set_out_filter(cell: Vector2i, value: String) -> bool:
	if not machines.has(cell) or not machines[cell].has("out_filter"):
		return false
	if value not in [FILTER_ANY, FILTER_NONE] and not ITEMS.has(value):
		return false
	machines[cell].out_filter = value
	return true


## Sends a Broom Post's flights to another post; Vector2i(-9999, -9999) (or itself) unlinks it.
func set_link(cell: Vector2i, target: Vector2i) -> bool:
	if not machines.has(cell) or not machines[cell].has("link"):
		return false
	if target == cell or not machines.has(target):
		machines[cell].link = []
		return true
	if not machines[target].has("link"):
		return false
	machines[cell].link = [target.x, target.y]
	return true


## What a Broom Post loads: FILTER_ANY or one item id.
func set_carries(cell: Vector2i, value: String) -> bool:
	if not machines.has(cell) or not machines[cell].has("carries") or not (value == FILTER_ANY or ITEMS.has(value)):
		return false
	machines[cell].carries = value
	return true


func link_of(cell: Vector2i) -> Vector2i:
	var l: Array = machines[cell].get("link", [])
	return Vector2i(int(l[0]), int(l[1])) if l.size() == 2 else cell


func flight_time(from: Vector2i, to: Vector2i) -> float:
	return maxf(cell_to_world(from).distance_to(cell_to_world(to)) / BROOM_SPEED, BROOM_MIN_TIME)


func _fly(cell: Vector2i, m: Dictionary, delta: float) -> void:
	var dest := link_of(cell)
	if dest == cell or not machines.has(dest):
		if not m.cargo.is_empty():
			for id in m.cargo:
				_store(cell, id, int(m.cargo[id]))
			m.cargo = {}
		m.trip = -1.0
		return
	if m.trip < 0.0:
		var n := mini(BROOM_LOAD, int(MACHINES[machines[dest].type].capacity) - held(dest))
		for id in m.contents.keys():
			if n <= 0:
				break
			if m.carries != FILTER_ANY and id != m.carries:
				continue
			var k := mini(n, int(m.contents[id]))
			m.cargo[id] = int(m.cargo.get(id, 0)) + k
			_store(cell, id, -k)
			n -= k
		if not m.cargo.is_empty():
			m.trip = 0.0
		return
	m.trip = float(m.trip) + delta / flight_time(cell, dest)
	if m.trip < 1.0:
		return
	for id in m.cargo.keys():
		var k := mini(int(m.cargo[id]), int(MACHINES[machines[dest].type].capacity) - held(dest))
		if k > 0:
			_store(dest, id, k)
			m.cargo[id] = int(m.cargo[id]) - k
		if int(m.cargo[id]) <= 0:
			m.cargo.erase(id)
	m.trip = -1.0 if m.cargo.is_empty() else 1.0


func _store(cell: Vector2i, id: String, n: int) -> void:
	var contents: Dictionary = machines[cell].contents
	var left := int(contents.get(id, 0)) + n
	if left > 0:
		contents[id] = left
	else:
		contents.erase(id)
	storage_changed.emit(totals)


func _unload(cell: Vector2i, m: Dictionary, delta: float) -> void:
	if m.out_filter == FILTER_NONE or m.contents.is_empty():
		return
	m.timer = float(m.timer) + delta
	if m.timer < UNLOAD_TIME:
		return
	m.timer = 0.0
	var ids: Array = m.contents.keys() if m.out_filter == FILTER_ANY else ([m.out_filter] if m.contents.has(m.out_filter) else [])
	for id in ids:
		if _push(cell, id):
			_store(cell, id, -1)
			return


func remove(cell: Vector2i) -> bool:
	if not machines.erase(cell):
		return false
	machine_removed.emit(cell)
	return true


## Item id -> how many more the stash needs to cover `cost`.
## Build costs: nothing is ever missing in Creative.
func missing(cost: Dictionary) -> Dictionary:
	return {} if creative else bag_missing(cost)


## What the bag lacks for `cost`, in any mode (quests always take real items).
func bag_missing(cost: Dictionary) -> Dictionary:
	var short := {}
	for id in cost:
		var n: int = int(cost[id]) - int(totals.get(id, 0))
		if n > 0:
			short[id] = n
	return short


func can_pay(cost: Dictionary) -> bool:
	return missing(cost).is_empty()


func pay(cost: Dictionary) -> void:
	if not creative:
		spend(cost)


## Takes `cost` from the bag in any mode.
func spend(cost: Dictionary) -> void:
	for id in cost:
		totals[id] = int(totals.get(id, 0)) - int(cost[id])
	storage_changed.emit(totals)


func refund(cost: Dictionary) -> void:
	for id in cost:
		totals[id] = int(totals.get(id, 0)) + int(cost[id])
	storage_changed.emit(totals)


func can_afford(type: String) -> bool:
	return can_pay(MACHINES[type].cost)


func missing_for(type: String) -> Dictionary:
	return missing(MACHINES[type].cost)


## Places a machine and takes its cost from the stash.
func build(type: String, cell: Vector2i, dir: int, h := 0.0, on_ground := true) -> bool:
	if not MACHINES.has(type) or not can_afford(type) or not can_place(type, cell, on_ground):
		return false
	if not place(type, cell, dir, h, on_ground):
		return false
	pay(MACHINES[type].cost)
	return true


## Removes a machine, refunding its full cost plus everything it holds (incl. active inputs).
func dismantle(cell: Vector2i) -> bool:
	if not machines.has(cell):
		return false
	if machines[cell].has("from") and machines.has(cells_of(cell)[0]):
		return dismantle(cells_of(cell)[0])   # both ends go together
	var m: Dictionary = machines[cell]
	if m.has("to") and machines.has(cells_of(cell)[1]):
		var end: Vector2i = cells_of(cell)[1]
		if machines[end].item != "":
			refund({machines[end].item: 1})
		remove(end)
	var back: Dictionary = {} if creative else MACHINES[m.type].cost.duplicate()
	for id in m.get("contents", {}):
		back[id] = back.get(id, 0) + int(m.contents[id])
	for id in m.get("cargo", {}):
		back[id] = back.get(id, 0) + int(m.cargo[id])
	for load: Array in m.get("load", []):
		back[load[0]] = back.get(load[0], 0) + 1
	for id in m.get("in_items", {}):
		back[id] = back.get(id, 0) + int(m.in_items[id])
	var item_held: String = m.get("item", "")
	if item_held != "":
		back[item_held] = back.get(item_held, 0) + 1
	for id in m.get("side", {}):
		back[id] = back.get(id, 0) + int(m.side[id])
	var out_held: String = m.get("output", "")
	if out_held != "":
		back[out_held] = back.get(out_held, 0) + maxi(1, int(m.get("output_n", 1)))
	if m.get("recipe", "") != "" and RECIPES.has(m.recipe):
		for id in RECIPES[m.recipe]["in"]:
			back[id] = back.get(id, 0) + int(RECIPES[m.recipe]["in"][id])
	remove(cell)
	refund(back)
	return true


## Hand-gathering: pick one item from an unbuilt source node.
func gather(cell: Vector2i) -> String:
	if not source_nodes.has(cell) or machines.has(cell):
		return ""
	var id: String = source_nodes[cell]
	add_items(id, 1)
	return id


func add_items(id: String, count: int) -> void:
	totals[id] = int(totals.get(id, 0)) + count
	storage_changed.emit(totals)


## Paints a machine; an empty colour clears it back to its own colours.
func paint(cell: Vector2i, color: String) -> bool:
	if not machines.has(cell) or machines[cell].get("paint", "") == color:
		return false
	machines[cell].paint = color
	machine_painted.emit(cell)
	return true


func to_save() -> Dictionary:
	var list := []
	for cell in machines:
		var m: Dictionary = machines[cell].duplicate(true)
		m.x = cell.x
		m.y = cell.y
		list.append(m)
	return {"version": SAVE_VERSION, "machines": list, "totals": totals.duplicate(), "creative": creative}


## Replaces the whole factory with a saved one. JSON turns ints into floats, so cast back.
func from_save(data: Dictionary) -> void:
	for cell in machines.keys():
		remove(cell)
	totals = {}
	creative = bool(data.get("creative", true))
	for id in data.get("totals", {}):
		totals[id] = int(data.totals[id])
	for saved in data.get("machines", []):
		var m: Dictionary = saved.duplicate(true)
		var cell := Vector2i(int(m.x), int(m.y))
		m.erase("x")
		m.erase("y")
		m.dir = int(m.dir)
		m = _normalize_machine(m)
		machines[cell] = m
		machine_added.emit(cell)
	storage_changed.emit(totals)


func _normalize_machine(m: Dictionary) -> Dictionary:
	if not m.has("in_items"):
		m["in_items"] = {}
	var buf := {}
	for id in m.in_items:
		var n := int(m.in_items[id])
		if n > 0:
			buf[id] = n
	m["in_items"] = buf
	if m.has("input"):
		# Migration from v1 saves: single `input` slot becomes the buffer.
		if m.input != "":
			m.in_items[m.input] = int(m.in_items.get(m.input, 0)) + 1
		m.erase("input")
	if not m.has("recipe"):
		m["recipe"] = ""
	if not m.has("h"):
		m["h"] = 0.0
	var side := {}
	for id in m.get("side", {}):
		if int(m.side[id]) > 0:
			side[id] = int(m.side[id])
	m["side"] = side
	if MACHINES[m.type].has("capacity"):
		var contents := {}
		for id in m.get("contents", {}):
			if int(m.contents[id]) > 0:
				contents[id] = int(m.contents[id])
		m["contents"] = contents
		m["out_filter"] = str(m.get("out_filter", FILTER_ANY))
	if MACHINES[m.type].has("courier"):
		var link: Array = m.get("link", [])
		m["link"] = [int(link[0]), int(link[1])] if link.size() == 2 else []
		m["trip"] = float(m.get("trip", -1.0))
		var cargo := {}
		for id in m.get("cargo", {}):
			cargo[id] = int(m.cargo[id])
		m["cargo"] = cargo
		var carries := str(m.get("carries", FILTER_ANY))
		m["carries"] = carries if ITEMS.has(carries) else FILTER_ANY
	if MACHINES[m.type].has("sorts"):
		var filters: Array = m.get("filters", [])
		m["filters"] = [str(filters[0]), str(filters[1]), str(filters[2])] if filters.size() == 3 else [FILTER_ANY, FILTER_ANY, FILTER_ANY]
	if m.has("to"):
		m["to"] = [int(m.to[0]), int(m.to[1])]
		m["to_dir"] = int(m.to_dir)
		var load := []
		for l: Array in m.load:
			load.append([str(l[0]), float(l[1])])
		m["load"] = load
		for key in ["to_h", "arch", "length"]:
			m[key] = float(m[key])
	if m.has("from"):
		m["from"] = [int(m.from[0]), int(m.from[1])]
	var selection: String = str(m.get("selected_recipe", ""))
	m["selected_recipe"] = selection if selection in recipes_for(m.type) else ""
	if not m.has("output"):
		m["output"] = ""
	if not m.has("output_n"):
		m["output_n"] = 1 if m.output != "" else 0
	else:
		m["output_n"] = int(m.output_n)
	for key in ["timer", "progress", "h"]:
		if m.has(key):
			m[key] = float(m[key])
	for key in ["route", "given"]:
		if m.has(key):
			m[key] = int(m[key])
	return m


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the simulation. Public so tests can drive it without a scene tree.
func step(delta: float) -> void:
	for cell in machines.keys():
		var m: Dictionary = machines[cell]
		var def: Dictionary = MACHINES[m.type]
		if def.has("speed"):
			if m.item != "":
				m.progress = minf(float(m.progress) + float(def.speed) * delta, 1.0)
				if m.progress >= 1.0:
					var sent: bool
					if m.type == "ribbon_splitter":
						sent = _push_splitter(cell, m)
					elif def.has("sorts"):
						sent = _push_sorter(cell, m)
					else:
						sent = _push(cell, m.item)
					if sent:
						m.item = ""
						m.progress = 0.0
		elif def.has("span"):
			_carry(m, float(def.span) * delta)
		elif def.has("gathers"):
			if m.output == "":
				m.timer = float(m.timer) + delta
				if m.timer >= float(def.interval):
					m.timer = 0.0
					m.output = source_nodes.get(cell, "")
					m.output_n = 1 if m.output != "" else 0
			_flush_output(cell, m)
		elif def.get("role", "") == "processor":
			_step_processor(cell, m, delta)
		elif def.has("capacity"):
			_unload(cell, m, delta)
			if def.has("courier"):
				_fly(cell, m, delta)


## Moves what is on a Soaring Ribbon along, one behind the other, and sets the first down at the far end.
func _carry(m: Dictionary, by: float) -> void:
	var ahead := INF
	for load: Array in m.load:
		load[1] = minf(float(load[1]) + by, minf(ahead - ARC_GAP, float(m.length)))
		ahead = load[1]
	if not m.load.is_empty() and m.load[0][1] >= m.length:
		var end: Dictionary = machines.get(Vector2i(m.to[0], m.to[1]), {})
		if end.get("type", "") == "ribbon_arc_end" and end.item == "":
			end.item = m.load.pop_front()[0]
			end.progress = 0.0


func _step_processor(cell: Vector2i, m: Dictionary, delta: float) -> void:
	if m.recipe != "":
		m.timer = float(m.timer) + delta
		if m.timer >= float(RECIPES[m.recipe]["time"]):
			_finish_recipe(m)
	_flush_output(cell, m)
	_flush_side(cell, m)
	if m.recipe == "" and m.output == "" and m.side.is_empty():
		_start_recipe(m)


## By-products and extra outputs leave through the machine's left side. With nothing built
## there they drop into the bag, so a simple line never stalls on them.
func _flush_side(cell: Vector2i, m: Dictionary) -> void:
	if m.side.is_empty():
		return
	var left: Vector2i = cell + DIRS[(int(m.dir) + 3) % 4]
	for id in m.side.keys():
		if not machines.has(left):
			add_items(id, int(m.side[id]))
			m.side.erase(id)
		elif accept(left, id, cell):
			m.side[id] = int(m.side[id]) - 1
			if m.side[id] <= 0:
				m.side.erase(id)
		return


func _finish_recipe(m: Dictionary) -> void:
	var r: Dictionary = RECIPES[m.recipe]
	m.recipe = ""
	m.timer = 0.0
	var first := true
	for id in r["out"]:
		if first:
			m.output = id
			m.output_n = int(r["out"][id])
			first = false
		else:
			m.side[id] = int(m.side.get(id, 0)) + int(r["out"][id])
	if r.has("byproduct"):
		for id in r["byproduct"]:
			m.side[id] = int(m.side.get(id, 0)) + int(r["byproduct"][id])


func _start_recipe(m: Dictionary) -> void:
	var rid := _matching_recipe(_candidate_recipes(m), m.in_items)
	if rid == "":
		return
	for id in RECIPES[rid]["in"]:
		var left: int = int(m.in_items.get(id, 0)) - int(RECIPES[rid]["in"][id])
		if left > 0:
			m.in_items[id] = left
		else:
			m.in_items.erase(id)
	m.recipe = rid
	m.timer = 0.0


func _candidate_recipes(m: Dictionary) -> Array:
	if m.selected_recipe != "":
		return [m.selected_recipe]
	if not _automatic.has(m.type):
		_automatic[m.type] = recipes_for(m.type).filter(func(rid): return not "keepsake" in RECIPES[rid].tags)
	return _automatic[m.type]


## The first recipe whose input set exactly matches the buffer.
func _matching_recipe(candidates: Array, in_items: Dictionary) -> String:
	for rid in candidates:
		var need: Dictionary = RECIPES[rid]["in"]
		if need.size() != in_items.size():
			continue
		var ok := true
		for id in need:
			if int(in_items.get(id, 0)) != int(need[id]):
				ok = false
				break
		if ok:
			return rid
	return ""


## Can this machine's buffer still become a valid recipe if one `item` is added?
func _can_buffer(candidates: Array, in_items: Dictionary, item: String) -> bool:
	for rid in candidates:
		var need: Dictionary = RECIPES[rid]["in"]
		var ok := true
		for id in in_items:
			var have: int = int(in_items[id]) + (1 if id == item else 0)
			if not need.has(id) or have > int(need[id]):
				ok = false
				break
		if not ok:
			continue
		if not need.has(item):
			continue
		if int(in_items.get(item, 0)) + 1 > int(need[item]):
			continue
		return true
	return false


func _flush_output(cell: Vector2i, m: Dictionary) -> void:
	if m.output == "":
		return
	if _push(cell, m.output):
		m.output_n = int(m.get("output_n", 1)) - 1
		if m.output_n <= 0:
			m.output = ""
			m.output_n = 0


## Tries to hand an item from `from` to the cell it faces.
func _push(from: Vector2i, item: String) -> bool:
	var target: Vector2i = from + DIRS[machines[from].dir]
	return accept(target, item, from)


## Splitters try forward, left, then right from a rotating starting branch. Blocked branches
## are skipped, so one full chest or stalled ribbon cannot freeze the other outputs.
func _push_splitter(from: Vector2i, m: Dictionary) -> bool:
	var branches := [m.dir, (m.dir + 3) % 4, (m.dir + 1) % 4]
	for offset in 3:
		var index: int = (m.route + offset) % 3
		var target: Vector2i = from + DIRS[branches[index]]
		if accept(target, m.item, from):
			m.route = (index + 1) % 3
			return true
	return false


## Branches whose filter names the item come first; with none, the "any" branches. When those are
## all blocked (or there are none), the item spills to the overflow branches.
func _push_sorter(from: Vector2i, m: Dictionary) -> bool:
	var branches := [m.dir, (m.dir + 3) % 4, (m.dir + 1) % 4]
	var named := []
	var any := []
	var overflow := []
	for i in 3:
		match m.filters[i]:
			m.item:
				named.append(i)
			FILTER_ANY:
				any.append(i)
			FILTER_OVERFLOW:
				overflow.append(i)
	for group in [named if not named.is_empty() else any, overflow]:
		for offset in 3:
			var index: int = (m.route + offset) % 3
			if index in group and accept(from + DIRS[branches[index]], m.item, from):
				m.route = (index + 1) % 3
				return true
	return false


func accept(cell: Vector2i, item: String, from: Vector2i) -> bool:
	if not machines.has(cell) or (machines.has(from) and not reaches(from, cell)):
		return false
	var m: Dictionary = machines[cell]
	var def: Dictionary = MACHINES[m.type]
	if m.type == "ribbon_splitter" or def.has("sorts"):
		# A splitter has one input behind it and never accepts items through an output arm.
		if m.item == "" and from == cell - DIRS[m.dir]:
			m.item = item
			m.progress = 0.0
			return true
	elif m.type == "ribbon_merger":
		# Accepts from behind, left or right; never from the cell it feeds.
		if m.item == "" and from != cell + DIRS[m.dir]:
			m.item = item
			m.progress = 0.0
			return true
	elif def.has("span"):
		if from != cell + DIRS[m.dir] and (m.load.is_empty() or float(m.load[-1][1]) >= ARC_GAP):
			m.load.append([item, 0.0])
			return true
	elif def.has("speed"):
		# Belts (Mk1-Mk6) don't accept items from the cell they feed into (no head-on belts).
		if m.item == "" and cell + DIRS[m.dir] != from:
			m.item = item
			m.progress = 0.0
			return true
	elif def.get("role", "") == "processor":
		if m.recipe == "" and _can_buffer(_candidate_recipes(m), m.in_items, item):
			m.in_items[item] = int(m.in_items.get(item, 0)) + 1
			return true
	elif def.has("capacity"):
		if room_for(cell, item) < 1:
			return false
		_store(cell, item, 1)
		return true
	elif def.has("gives") and ITEMS[item].kind == def.gives:
		_pour(cell, 1)
		return true
	return false
