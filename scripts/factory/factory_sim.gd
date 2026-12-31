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
signal rails_changed
signal road_added
signal gate_turned(cell: Vector2i)
signal charmed(cell: Vector2i)
signal titled(cell: Vector2i)
signal hand_made(items: Dictionary)   # a batch made out of the bag, and gone back into it
signal helper_left(id: String)     # its machine was taken down
signal thrown(item: String)        # something dropped down a Wishing Well
signal given(cell: Vector2i, count: int)   # things poured away into a Giving Bowl
signal poured(cell: Vector2i, item: String, count: int)
signal lift_turned(cell: Vector2i)
signal faced(cell: Vector2i)         # a machine turned round where it stands
signal housed(item: String)        # something the town asked for went in at the Storehouse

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
	# what she grows herself (see Fields)
	"wheat": {"name": "Wheat", "color": Color("e2bd62"), "kind": "solid", "grown": true},
	"cabbage": {"name": "Cabbage", "color": Color("8fbf74"), "kind": "solid", "grown": true},
	"moonroot": {"name": "Moonroot", "color": Color("b9a4dc"), "kind": "solid", "grown": true},
	"pumpkin": {"name": "Pumpkin", "color": Color("e0883e"), "kind": "solid", "grown": true},
	"egg": {"name": "Egg", "color": Color("f1e2c8"), "kind": "solid", "grown": true},
	"milk": {"name": "Milk", "color": Color("f6f0e4"), "kind": "solid", "grown": true},
	"goat_milk": {"name": "Goat Milk", "color": Color("c98a5e"), "kind": "solid", "grown": true},
	"wool": {"name": "Cloud Wool", "color": Color("efeaf6"), "kind": "solid", "grown": true},
	"flour": {"name": "Flour", "color": Color("f3ead6"), "kind": "solid"},
	"butter": {"name": "Butter", "color": Color("f6d873"), "kind": "solid"},
	"cheese": {"name": "Cheese", "color": Color("eeb548"), "kind": "solid"},
	"bread": {"name": "Bread", "color": Color("cf8f4e"), "kind": "solid"},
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
	"tideglass": {"name": "Tideglass", "color": Color("86e4d6"), "kind": "solid", "biome": "reef"},
	"star_ore": {"name": "Star Ore", "color": Color("b9c4ff"), "kind": "solid"},
	# potions & liquids
	"moon_potion": {"name": "Moon Potion", "color": Color("7b5cff"), "kind": "potion"},
	"sweet_elixir": {"name": "Sweet Elixir", "color": Color("ff4f97"), "kind": "potion"},
	"starlight_tonic": {"name": "Starlight Tonic", "color": Color("8ef4e8"), "kind": "potion"},
	"faerie_cordial": {"name": "Faerie Cordial", "color": Color("ffc8ef"), "kind": "potion"},
	"glowcap_salve": {"name": "Glowcap Salve", "color": Color("7ff0b0"), "kind": "potion"},
	"moon_dew": {"name": "Moon Dew", "color": Color("d6d0ff"), "kind": "liquid"},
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
	"rose_dye": {"name": "Rose Dye", "color": Color("ff5c92"), "kind": "material"},
	"gold_dye": {"name": "Gold Dye", "color": Color("ffc53a"), "kind": "material"},
	"tide_dye": {"name": "Tide Dye", "color": Color("2fa4ea"), "kind": "material"},
	"wind_charm": {"name": "Wind Charm", "color": Color("b8f5e0"), "kind": "material"},
	"stormglass": {"name": "Stormglass", "color": Color("bfe0ff"), "kind": "material"},
	"storm_lamp": {"name": "Storm Lamp", "color": Color("9fd0ff"), "kind": "material"},
	# from under the mountain: the carts bring the first two up to the old mine
	"copperbloom": {"name": "Copperbloom", "color": Color("e08a5a"), "kind": "solid"},
	"moonsilver": {"name": "Moonsilver", "color": Color("d6dcf4"), "kind": "solid"},
	"echo_crystal": {"name": "Echo Crystal", "color": Color("7fe6e0"), "kind": "material"},
	"copper_leaf": {"name": "Copper Leaf", "color": Color("d8764a"), "kind": "material"},
	"moonsilver_bar": {"name": "Moonsilver Bar", "color": Color("e4e9fa"), "kind": "material"},
	"singing_lens": {"name": "Singing Lens", "color": Color("a6f2ec"), "kind": "material"},
	"hearthgem": {"name": "Hearthgem", "color": Color("ff9a5a"), "kind": "keepsake"},
	"petal_residue": {"name": "Petal Residue", "color": Color("b68ad9"), "kind": "solid"},
	"starmetal_ingot": {"name": "Starmetal Ingot", "color": Color("cfd6ff"), "kind": "material"},
	"aether_dust": {"name": "Aether Dust", "color": Color("f0d5ff"), "kind": "material"},
	# picked by hand: for bouquets, not for machines (see flowers.gd)
	"lavender": {"name": "Lavender", "color": Color("9b84d8"), "kind": "flower"},
	"sunflower": {"name": "Sunflower", "color": Color("ffc83c"), "kind": "flower"},
	"rose": {"name": "Wild Rose", "color": Color("d8405c"), "kind": "flower"},
	"snowdrop": {"name": "Snowdrop", "color": Color("f6faff"), "kind": "flower"},
	"sea_thrift": {"name": "Sea Thrift", "color": Color("f08ab8"), "kind": "flower"},
	"forget_me_not": {"name": "Forget-me-not", "color": Color("6fa8f0"), "kind": "flower"},
	"poppy": {"name": "Poppy", "color": Color("f0562e"), "kind": "flower"},
	# from the shops: for giving, not for machines
	"moonberry_bun": {"name": "Moonberry Bun", "color": Color("d99a5b"), "kind": "treat"},
	"honey_cake": {"name": "Honey Cake", "color": Color("f0b64f"), "kind": "treat"},
	"star_biscuit": {"name": "Star Biscuit", "color": Color("e8c48a"), "kind": "treat"},
	"roast_pumpkin": {"name": "Roast Pumpkin", "color": Color("d9782f"), "kind": "treat"},
	"moonroot_soup": {"name": "Moonroot Soup", "color": Color("a994d6"), "kind": "treat"},
	"cheese_omelette": {"name": "Cheese Omelette", "color": Color("f2c14c"), "kind": "treat"},
	"honey_toast": {"name": "Honey Toast", "color": Color("d9973f"), "kind": "treat"},
	"cabbage_rolls": {"name": "Cabbage Rolls", "color": Color("9cc177"), "kind": "treat"},
	"petal_tea": {"name": "Petal Tea", "color": Color("d9a0c0"), "kind": "treat"},
	# found about the island (Finds), and put to machines
	"starshard": {"name": "Starshard", "color": Color("9fc4ff"), "kind": "keepsake"},
	"golden_sprout": {"name": "Golden Sprout", "color": Color("ffd34d"), "kind": "keepsake"},
	"moon_pearl": {"name": "Moon Pearl", "color": Color("ecdcff"), "kind": "material"},
	"lost_goods": {"name": "Lost Crate", "color": Color("c98b5a"), "kind": "keepsake"},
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
	"storm_lamp": {"machine": "alchemy_table", "in": {"stormglass": 2, "glass_jar": 1}, "out": {"storm_lamp": 1}, "time": 6.0, "tier": 3, "tags": ["decor"]},
	"copper_leaf": {"machine": "ember_hearth", "in": {"copperbloom": 2}, "out": {"copper_leaf": 1}, "time": 4.0, "tier": 3, "tags": ["metal"]},
	"moonsilver_bar": {"machine": "ember_hearth", "in": {"moonsilver": 3}, "out": {"moonsilver_bar": 1}, "time": 6.0, "tier": 4, "tags": ["metal"]},
	"singing_lens": {"machine": "alchemy_table", "in": {"echo_crystal": 2, "glass_lens": 1}, "out": {"singing_lens": 1}, "time": 6.0, "tier": 4, "tags": ["glass"]},
	"glowing_lantern": {"machine": "alchemy_table", "in": {"glass_lens": 1, "moon_potion": 1}, "out": {"glowing_lantern": 1}, "time": 4.0, "tier": 2, "tags": ["decor"]},
	"wind_charm": {"machine": "alchemy_table", "in": {"cloud_cloth": 1, "aether_mote": 1}, "out": {"wind_charm": 1}, "time": 5.0, "tier": 4, "tags": ["charm"]},
	"candied_elixir": {"machine": "alchemy_table", "in": {"sugar_crystal": 1, "honey": 1}, "out": {"sweet_elixir": 2}, "time": 6.0, "tier": 2, "tags": ["potion", "alternate"]},
	"honeyed_tonic": {"machine": "alchemy_table", "in": {"moon_potion": 2, "honey": 1}, "out": {"starlight_tonic": 2}, "time": 6.0, "tier": 2, "tags": ["potion", "alternate"]},
	# --- Ember Hearth: 2 -> 1 foundry & lens alternate ---
	"ember_glass": {"machine": "ember_hearth", "in": {"quartz": 2, "stone": 1}, "out": {"moon_glass": 2}, "time": 4.0, "tier": 3, "tags": ["glass"]},
	"sun_baked_lens": {"machine": "ember_hearth", "in": {"quartz": 3}, "out": {"glass_lens": 1}, "time": 6.0, "tier": 3, "tags": ["glass", "alternate"]},
	# --- Loom: 2 -> 1 cloth & alternate ---
	"wool_thread": {"machine": "spinning_wheel", "in": {"wool": 2}, "out": {"cloud_thread": 2}, "time": 3.0, "tier": 2, "tags": ["cloth"]},
	"cloud_cloth": {"machine": "loom", "in": {"cloud_thread": 2}, "out": {"cloud_cloth": 1}, "time": 4.0, "tier": 3, "tags": ["cloth"]},
	"moon_silk": {"machine": "loom", "in": {"cloud_cloth": 1, "moon_potion": 1}, "out": {"moon_silk": 1}, "time": 5.0, "tier": 3, "tags": ["cloth"]},
	"rough_weave_cloth": {"machine": "loom", "in": {"cloudcotton": 4}, "out": {"cloud_cloth": 1}, "time": 5.0, "tier": 3, "tags": ["cloth", "alternate"]},
	# --- Dye Vat ---
	"moon_dye": {"machine": "dye_vat", "in": {"moon_dew": 1, "moonpetal": 2}, "out": {"moon_dye": 2}, "time": 4.0, "tier": 3, "tags": ["dye"]},
	"rose_dye": {"machine": "dye_vat", "in": {"blossom": 2, "spring_water": 1}, "out": {"rose_dye": 2}, "time": 4.0, "tier": 2, "tags": ["dye"]},
	"gold_dye": {"machine": "dye_vat", "in": {"sunstone": 1, "honey": 1}, "out": {"gold_dye": 2}, "time": 4.0, "tier": 2, "tags": ["dye"]},
	"tide_dye": {"machine": "dye_vat", "in": {"tideglass": 2, "spring_water": 1}, "out": {"tide_dye": 2}, "time": 4.0, "tier": 2, "tags": ["dye"]},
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
	# --- from her own fields; those tagged keepsake are only made when chosen by hand ---
	"flour": {"machine": "moon_mill", "in": {"wheat": 2}, "out": {"flour": 2}, "time": 3.0, "tier": 1, "tags": ["food"]},
	"butter": {"machine": "moon_churn", "in": {"milk": 2}, "out": {"butter": 1}, "time": 4.0, "tier": 1, "tags": ["food"]},
	"cheese": {"machine": "moon_churn", "in": {"goat_milk": 2}, "out": {"cheese": 1}, "time": 6.0, "tier": 1, "tags": ["food"]},
	"cow_cheese": {"machine": "moon_churn", "in": {"milk": 3}, "out": {"cheese": 1}, "time": 6.0, "tier": 1, "tags": ["food", "alternate", "keepsake"]},
	"bread": {"machine": "hearth_oven", "in": {"flour": 2, "egg": 1}, "out": {"bread": 1}, "time": 5.0, "tier": 1, "tags": ["food"]},
	"plain_bread": {"machine": "hearth_oven", "in": {"flour": 3}, "out": {"bread": 1}, "time": 5.0, "tier": 1, "tags": ["food", "alternate", "keepsake"]},
	# --- Keepsakes: only made when chosen by hand, so an automatic line never turns into one ---
	"moon_ribbon": {"machine": "loom", "in": {"moon_silk": 1, "moon_dye": 1}, "out": {"moon_ribbon": 1}, "time": 10.0, "tier": 4, "tags": ["keepsake"]},
	"promise_lantern": {"machine": "enchanting_altar", "in": {"glowing_lantern": 1, "moon_silk": 1, "astral_elixir": 1}, "out": {"promise_lantern": 1}, "time": 12.0, "tier": 6, "tags": ["keepsake"]},
}

## Build menu order. Every machine names one of these as its category.
const CATEGORIES := ["gathering", "logistics", "processing", "storage"]

const MACHINES := {
	# --- gathering ---
	"gatherer": {"name": "Sprout Gatherer", "category": "gathering", "cost": {"moonpetal": 5}, "interval": 2.0, "gathers": [], "color": Color("b9e4a0"), "collider": 2.1, "label_y": 2.4},
	"gatherer_mk2": {"name": "Bountiful Gatherer Mk2", "category": "gathering", "cost": {"moonpetal": 8, "wood": 10, "moon_glass": 1}, "interval": 1.35, "gathers": [], "color": Color("c6f0a8"), "collider": 2.2, "label_y": 2.55},
	"gatherer_mk3": {"name": "Abundant Gatherer Mk3", "category": "gathering", "cost": {"moonpetal": 10, "plank": 4, "starmetal_ingot": 1}, "interval": 1.0, "gathers": [], "color": Color("d8ffb8"), "collider": 2.3, "label_y": 2.65},
	"crystal_chipper": {"name": "Crystal Chipper", "category": "gathering", "cost": {"moonpetal": 4, "wood": 4, "stone": 4}, "interval": 1.5, "gathers": ["sugar_crystal", "quartz", "copperbloom", "moonsilver"], "color": Color("ffc7e8"), "collider": 2.2, "label_y": 2.55},
	"dew_collector": {"name": "Dew Collector", "category": "gathering", "cost": {"moonpetal": 4, "wood": 6, "stone": 6}, "interval": 2.0, "gathers": ["spring_water"], "color": Color("8fd3ff"), "collider": 1.9, "label_y": 2.35},
	"cloud_spinner": {"name": "Cloud Spinner", "category": "gathering", "cost": {"wood": 8, "moonpetal": 6, "stone": 4}, "interval": 2.0, "gathers": ["cloudcotton"], "color": Color("f4f0ff"), "collider": 2.1, "label_y": 2.45},
	"beehive": {"name": "Beehive", "category": "gathering", "cost": {"wood": 10, "moonpetal": 6}, "interval": 2.0, "gathers": ["honey"], "color": Color("ffc24d"), "collider": 2.0, "label_y": 2.35},
	"mushroom_ring": {"name": "Mushroom Ring", "category": "gathering", "cost": {"stone": 6, "moonpetal": 6, "wood": 4}, "interval": 2.0, "gathers": ["glowcap"], "color": Color("9dffd0"), "collider": 1.9, "label_y": 2.35},
	# --- logistics ---
	"ribbon": {"name": "Floating Ribbon", "category": "logistics", "cost": {"moonpetal": 1}, "speed": 1.5, "color": Color("fff0f6"), "collider": 0.5},
	"ribbon_mk2": {"name": "Humming Ribbon Mk2", "category": "logistics", "cost": {"moonpetal": 2, "wood": 2}, "speed": 2.6, "color": Color("d9fff6"), "collider": 0.5},
	"ribbon_mk3": {"name": "Glimmer Ribbon Mk3", "category": "logistics", "cost": {"moonpetal": 3, "plank": 2, "moon_glass": 1}, "speed": 4.0, "color": Color("fff5cf"), "collider": 0.5},
	"ribbon_mk4": {"name": "Zephyr Ribbon Mk4", "category": "logistics", "cost": {"moon_glass": 2, "plank": 2, "moon_dew": 1}, "speed": 5.5, "color": Color("d5fff0"), "collider": 0.5},
	"ribbon_mk5": {"name": "Gale Ribbon Mk5", "category": "logistics", "cost": {"moon_glass": 2, "cloud_cloth": 1, "starmetal_ingot": 1}, "speed": 7.0, "color": Color("e6e0ff"), "collider": 0.5},
	"ribbon_mk6": {"name": "Tempest Ribbon Mk6", "category": "logistics", "cost": {"aether_dust": 1, "plank": 2, "moon_glass": 2}, "speed": 9.0, "color": Color("ffe8f4"), "collider": 0.5},
	"ribbon_arc": {"name": "Soaring Ribbon", "category": "logistics", "cost": {"moonpetal": 8, "wood": 4}, "span": 3.0, "color": Color("d9c6ff"), "collider": 0.5},
	"ribbon_arc_end": {"name": "Soaring Ribbon", "category": "none", "cost": {}, "speed": 1.5, "color": Color("d9c6ff"), "collider": 0.5},
	"ribbon_splitter": {"name": "Ribbon Splitter", "category": "logistics", "cost": {"moonpetal": 4, "wood": 2}, "speed": 1.5, "color": Color("9fffea"), "collider": 0.55, "label_y": 1.55},
	"ribbon_sorter": {"name": "Smart Splitter", "category": "logistics", "cost": {"moonpetal": 6, "wood": 4, "quartz": 2}, "speed": 1.5, "sorts": true, "color": Color("c9b6ff"), "collider": 0.55, "label_y": 1.5},
	"waystone": {"name": "Waystone", "category": "logistics", "cost": {"stone": 12, "aether_mote": 2}, "teleport": true, "color": Color("9fe7ff"), "collider": 2.6, "label_y": 3.0},
	"broom_post": {"name": "Broom Post", "category": "logistics", "cost": {"wood": 12, "moonpetal": 8, "stone": 6}, "slots": 6, "capacity": 600, "courier": "broom", "load": 20, "pace": 14.0, "color": Color("e8c9a0"), "collider": 2.4, "label_y": 2.9},
	"carriage_stop": {"name": "Carriage Stop", "category": "logistics", "cost": {"wood": 16, "moonpetal": 12, "stone": 10}, "slots": 24, "capacity": 2400, "courier": "carriage", "load": 120, "pace": 10.0, "anywhere": true, "color": Color("f08a3c"), "collider": 1.5, "label_y": 3.0},
	"raft_dock": {"name": "Lily Dock", "category": "logistics", "cost": {"wood": 14, "moonpetal": 10, "glowcap": 4}, "slots": 24, "capacity": 2400, "courier": "raft", "load": 160, "pace": 8.0, "anywhere": true, "color": Color("7fc48a"), "collider": 1.3, "label_y": 2.7},
	"moonrail_station": {"name": "Moonrail Station", "category": "logistics", "cost": {"plank": 10, "moon_glass": 4, "starmetal_ingot": 2}, "slots": 32, "capacity": 3200, "courier": "rail", "load": 300, "pace": 22.0, "rails": 4, "anywhere": true, "color": Color("8fa4ff"), "collider": 2.68, "label_y": 6.9},
	"moonrail_post": {"name": "Moonrail Post", "category": "logistics", "cost": {"plank": 2, "moon_glass": 1}, "rails": 2, "anywhere": true, "color": Color("b9c4ff"), "collider": 2.2},
	"ribbon_lift": {"name": "Ribbon Lift", "category": "logistics", "cost": {"moonpetal": 4, "wood": 4}, "speed": 1.2, "lift": true, "color": Color("ffe0f0"), "collider": 3.2},
	"ribbon_merger": {"name": "Ribbon Merger", "category": "logistics", "cost": {"moonpetal": 4, "stone": 2}, "speed": 1.5, "color": Color("ffd9a8"), "collider": 0.55, "label_y": 1.45},
	"brook_pipe": {"name": "Brook Pipe", "category": "logistics", "cost": {"moonpetal": 1, "quartz": 1}, "brook": 5, "color": Color("bfe9ff"), "collider": 0.7},
	"brook_burrow": {"name": "Brook Burrow", "category": "logistics", "cost": {"stone": 4, "quartz": 2}, "brook": 5, "burrow": 10, "color": Color("b9b4c9"), "collider": 0.8},
	"brook_gate": {"name": "Sluice Gate", "category": "logistics", "cost": {"wood": 4, "quartz": 1}, "brook": 5, "gate": true, "color": Color("e8bd62"), "collider": 1.0},
	"wishing_well": {"name": "Wishing Well", "category": "storage", "cost": {"stone": 20, "moonpetal": 10, "moon_glass": 2}, "well": true, "color": Color("8fb4ff"), "collider": 1.0, "label_y": 2.9},
	"giving_bowl": {"name": "Giving Bowl", "category": "logistics", "cost": {"stone": 8, "moon_glass": 1}, "gives": true, "color": Color("bfe9ff"), "collider": 1.0, "label_y": 1.5},
	"storehouse_hatch": {"name": "Storehouse Hatch", "category": "none", "cost": {}, "fixed": true, "color": Color("6f86c9"), "collider": 0.9, "label_y": 1.5},   # stands before the Storehouse; nobody builds one
	# --- processing ---
	"cauldron": {"name": "Bubbling Cauldron", "category": "processing", "role": "processor", "cost": {"moonpetal": 10, "sugar_crystal": 4}, "color": Color("5b4b8a"), "collider": 1.5, "label_y": 1.9},
	"kiln": {"name": "Kiln", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"stone": 10, "wood": 6}, "color": Color("e8a87c"), "collider": 1.5, "label_y": 1.75, "tall": 2.6},
	"spinning_wheel": {"name": "Spinning Wheel", "category": "processing", "role": "processor", "cost": {"wood": 10, "moonpetal": 6}, "color": Color("cfe8ff"), "collider": 2.1, "label_y": 2.5},
	"carpenter_bench": {"name": "Carpenter's Bench", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"wood": 12, "stone": 4}, "color": Color("c98b5a"), "collider": 1.3, "label_y": 1.55, "tall": 2.4},
	"alchemy_table": {"name": "Alchemy Table", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"moonpetal": 8, "wood": 6, "stone": 4}, "color": Color("ffc8ef"), "collider": 1.45, "label_y": 1.75, "tall": 2.4},
	"ember_hearth": {"name": "Ember Hearth", "size": [3, 2], "front": 1, "category": "processing", "role": "processor", "cost": {"stone": 14, "wood": 8}, "color": Color("ff9c6b"), "collider": 1.5, "label_y": 1.8, "tall": 2.5},
	"loom": {"name": "Loom", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"wood": 12, "moonpetal": 8, "stone": 6}, "color": Color("e6dfff"), "collider": 1.6, "label_y": 1.9, "tall": 2.6},
	"dye_vat": {"name": "Dye Vat", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"wood": 8, "stone": 8, "moonpetal": 4}, "color": Color("6f8dff"), "collider": 1.4, "label_y": 1.65, "tall": 2.5},
	"grand_alembic": {"name": "Grand Alembic", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"moon_glass": 3, "plank": 2, "clay_brick": 2}, "color": Color("8fd3ff"), "collider": 1.7, "label_y": 2.0, "tall": 2.5},
	"jarring_table": {"name": "Jarring Table", "size": [3, 2], "front": 1, "category": "processing", "role": "processor", "cost": {"plank": 3, "clay_brick": 2}, "color": Color("d8f3ff"), "collider": 1.3, "label_y": 1.55, "tall": 2.4},
	"whisking_basin": {"name": "Whisking Basin", "size": [3, 2], "front": 1, "category": "processing", "role": "processor", "cost": {"moon_glass": 3, "plank": 2, "moon_dew": 2}, "color": Color("bfe9ff"), "collider": 1.4, "label_y": 1.65, "tall": 2.5},
	"comet_carousel": {"name": "Comet Carousel", "size": [3, 2], "front": 1, "category": "processing", "role": "processor", "cost": {"moon_glass": 4, "glass_lens": 2, "plank": 3, "moon_dew": 2}, "color": Color("ffe08a"), "collider": 1.8, "label_y": 2.1, "tall": 2.5},
	"aether_sieve": {"name": "Aether Sieve", "size": [4, 2], "front": 1, "spare": 2, "category": "processing", "role": "processor", "cost": {"moon_glass": 4, "cloud_cloth": 2, "starmetal_ingot": 1, "moon_dew": 2}, "color": Color("f0d5ff"), "collider": 1.6, "label_y": 1.9, "tall": 2.5},
	"transmutation_mirror": {"name": "Transmutation Mirror", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"glass_lens": 2, "moon_glass": 4, "moon_dew": 3}, "color": Color("cfd6ff"), "collider": 1.7, "label_y": 2.0, "tall": 2.6},
	"enchanting_altar": {"name": "Enchanting Altar", "size": [4, 2], "front": 1, "category": "processing", "role": "processor", "cost": {"starlight_tonic": 2, "moon_glass": 3, "plank": 4, "moon_dew": 1}, "color": Color("d6b3ff"), "collider": 1.7, "label_y": 2.0, "tall": 2.5},
	"moon_mill": {"name": "Moon Mill", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"stone": 12, "wood": 8}, "color": Color("d8a955"), "collider": 1.5, "label_y": 1.8, "tall": 2.5},
	"moon_churn": {"name": "Butter Churn", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"wood": 14, "stone": 4}, "color": Color("4f86d8"), "collider": 1.5, "label_y": 1.8, "tall": 2.5},
	"hearth_oven": {"name": "Baker's Oven", "size": [2, 2], "category": "processing", "role": "processor", "cost": {"stone": 14, "clay": 8}, "color": Color("b5573f"), "collider": 1.5, "label_y": 1.8, "tall": 2.6},
	# --- storage ---
	"chest": {"name": "Witch's Chest", "category": "storage", "cost": {"moonpetal": 8}, "color": Color("c98b5a"), "slots": 24, "capacity": 2400, "collider": 1.17, "stack": 1.17},
	"big_trunk": {"name": "Big Trunk", "category": "storage", "cost": {"wood": 12, "moonpetal": 8}, "color": Color("b07a50"), "slots": 48, "capacity": 4800, "collider": 1.38, "stack": 1.38},
	"rain_barrel": {"name": "Rain Barrel", "category": "storage", "cost": {"wood": 8, "stone": 4, "moonpetal": 4}, "accepts_kind": "liquid", "color": Color("8fd3ff"), "slots": 8, "capacity": 800, "collider": 1.17, "stack": 1.17, "label_y": 1.55},
	"cistern": {"name": "Cistern", "category": "storage", "cost": {"stone": 12, "clay_brick": 4, "moon_glass": 1}, "accepts_kind": "liquid", "color": Color("bfe9ff"), "slots": 24, "capacity": 2400, "collider": 1.38, "stack": 1.38, "label_y": 1.75},
}

## A new game starts with enough for a gatherer, a few ribbons and a first little room.
## A Smart Splitter's filter per branch (forward, left, right): an item id, or one of these.
const FILTER_ANY := "any"
const FILTER_NONE := "none"
const FILTER_OVERFLOW := "overflow"

## A chest hands one item to the machine it faces this often (seconds).
const UNLOAD_TIME := 0.1
const STACK := 100          # how many of one thing go in a slot of a chest
## Couriers (MACHINES: courier, load, pace) take at least this long. A broom comes straight back by
## itself; anything with wheels, a hull or rails has to go there and return.
const ARC_GAP := 0.85   # metres between things on a Soaring Ribbon
const SHORTEST_TRIP := 3.0
const MOST_SHARDS := 3
const HELPER_SPEED := 0.25
const SHARD_SPEED := 0.5   # how much quicker each Starshard makes a machine
const FLOW_TIME := 0.1     # a pipe hands each thing beside it one measure this often
const RAIL_SPAN := 36.0    # metres between two Moonrail posts
const RAIL_RIDE := 2.62    # how high over a post's foot the rails run

const STARTING_ITEMS := {"moonpetal": 12, "wood": 24, "stone": 16}
const SAVE_VERSION := 3

var machines: Dictionary = {}   # Vector2i -> Dictionary
var asked := {}                    # item -> how many more of it the Town Storehouse takes (Milestones)
var sown: Dictionary = {}          # Vector2i -> true: squares of her own fields, where nothing else goes
var source_nodes: Dictionary = {}  # Vector2i -> item id (herb patches, crystal beds, springs...)
var totals: Dictionary = {}     # item id -> count in the witch's bag (hand-gathered, taken from chests)
## Creative (the default): building is free and dismantling refunds nothing.
var creative := true
## Ways driven once, for carriages and rafts to follow: {"by", "a", "b", "path", "length"}.
var roads: Array[Dictionary] = []
var _ways: Dictionary = {}        # [from, to] -> that way as [path, length], worked out once
var _last_rail := Vector2i.MAX
## Pipes that hang together: each {"cells", "liquid", "amount", "room", "outlets": [[pipe, machine], ...], "timer"}.
var brooks: Array[Dictionary] = []
var _brook_of: Dictionary = {}    # pipe -> its brook
var _brooks_stale := false
var _arc: Dictionary = {}         # the far end of the Soaring Ribbon being placed
var _automatic: Dictionary = {}   # machine type -> the recipes it may pick by itself
var _machine_recipes: Dictionary = {}  # machine type -> Array[String] of recipe ids


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (flat(c).y + 0.5) * CELL)


# ---- Machines over one another: a square of ground holds as many as there are storeys. The first in it
# has the square's own name; the others the same, some PILE further on. ----

const PILE := 65536
const HEADROOM := 2.4        # how much higher the next one up must stand

var _column := {}            # square -> the cells of the machines in it
var _sides := {}             # cell -> what is beside it on each side, worked out once


static func flat(cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x, posmod(cell.y + PILE / 2, PILE) - PILE / 2)


func column(cell: Vector2i) -> Array:
	return _column.get(flat(cell), [])


# ---- Large machines: a door behind for each thing that goes in. One is named after the square at its front that
# things leave by; "size" is [squares across, squares deep], "front" how many squares lie left of that one, and
# "spare" the square across that leftovers leave by. Only those with "wide" are large: others of the kind were
# built before there were any, and keep to their one square. ----

static func ground_of(type: String, cell: Vector2i, dir: int, wide := true) -> Array[Vector2i]:
	var out: Array[Vector2i] = [flat(cell)]
	var size: Array = MACHINES.get(type, {}).get("size", [1, 1])
	if not wide or size == [1, 1]:
		return out
	out.clear()
	for deep in int(size[1]):
		for across in int(size[0]):
			out.append(flat(cell) + DIRS[(dir + 1) % 4] * (across - int(MACHINES[type].get("front", 0))) - DIRS[dir] * deep)
	return out


## The squares a machine stands on.
func squares_of(cell: Vector2i) -> Array[Vector2i]:
	var m: Dictionary = machines[cell]
	return ground_of(m.type, cell, m.dir, m.get("wide", false))


func _covers(cell: Vector2i, square: Vector2i) -> bool:
	return flat(cell) == square or (machines.has(cell) and machines[cell].get("wide", false) and square in squares_of(cell))


## The squares behind a large machine that things are led in from, left to right.
static func doors_of(type: String, cell: Vector2i, dir: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var size: Array = MACHINES[type].size
	for across in int(size[0]):
		out.append(flat(cell) + DIRS[(dir + 1) % 4] * (across - int(MACHINES[type].get("front", 0))) - DIRS[dir] * int(size[1]))
	return out


## Everything that hands on to a machine, the way behind first.
func feeders(cell: Vector2i) -> Array[Vector2i]:
	var m: Dictionary = machines[cell]
	var out: Array[Vector2i] = []
	if m.get("wide", false):
		for square in doors_of(m.type, cell, m.dir):
			for other: Vector2i in _column.get(square, []):
				if beside(other, machines[other].dir) == cell and not other in out:
					out.append(other)
		return out
	for turn: int in [2, 3, 1]:
		var from := feeder(cell, (int(m.dir) + turn) % 4)
		if machines.has(from) and beside(from, machines[from].dir) == cell:
			out.append(from)
	return out


## Where leftovers go: out by the left side, or by a second way at the front of a large machine.
func spare_way(cell: Vector2i) -> Vector2i:
	var m: Dictionary = machines[cell]
	if not m.get("wide", false):
		return beside(cell, (int(m.dir) + 3) % 4)
	return _nearest(flat(cell) + DIRS[(int(m.dir) + 1) % 4] * (int(MACHINES[m.type].get("spare", 1)) - int(MACHINES[m.type].get("front", 0))) + DIRS[m.dir], cell)


# ---- Stores on stores: up to STACKED of them on one square, each right on top of the last ("stack" is how much
# higher). A pile is filled from the bottom up by whatever leads to any of it, and sends out by the front of the lowest. ----

const STACKED := 4


## The stores in one pile with this one, the lowest first.
func pile(cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cell]
	var here: Array = _column.get(flat(cell), [])
	if here.size() < 2 or not MACHINES[machines[cell].type].has("stack"):
		return out
	var found := true
	while found:
		found = false
		for other: Vector2i in here:
			if other in out or not MACHINES[machines[other].type].has("stack"):
				continue
			if absf(height_of(other) - _top(out[-1])) < 0.1:
				out.append(other)
				found = true
			elif absf(_top(other) - height_of(out[0])) < 0.1:
				out.push_front(other)
				found = true
	return out


func _top(cell: Vector2i) -> float:
	return height_of(cell) + float(MACHINES[machines[cell].type].stack)


## Where a store would stand on the pile that `cell` is of: {"cell", "h"}, {"full": true} when it's as high as it goes,
## or {} when it can't stand on that.
func stack_on(type: String, cell: Vector2i) -> Dictionary:
	if not machines.has(cell) or not MACHINES.get(type, {}).has("stack") or not MACHINES[machines[cell].type].has("stack"):
		return {}
	if MACHINES[type].get("accepts_kind", "") != MACHINES[machines[cell].type].get("accepts_kind", ""):
		return {}
	var those := pile(cell)
	var h := _top(those[-1])
	if those.size() >= STACKED or column(cell).any(func(other: Vector2i) -> bool: return height_of(other) > h - 0.1 and height_of(other) < h + float(MACHINES[type].stack) - 0.05):
		return {"full": true}
	var square := flat(cell)
	while machines.has(square):
		square.y += PILE
	return {"cell": square, "h": h}


## The name for something at height `h` in a square: that of what stands there already, or a free one.
func slot_for(cell: Vector2i, h: float) -> Vector2i:
	var square := flat(cell)
	for other: Vector2i in column(square):
		if absf(height_of(other) - h) < HEADROOM:
			return other
	while machines.has(square):
		square.y += PILE
	return square


## What stands in the square under a point, near its height; else a free name there.
func at_point(p: Vector3) -> Vector2i:
	var square := world_to_cell(p)
	var here := column(square)
	var best := Vector2i.MAX
	for other: Vector2i in here:
		var up := p.y - height_of(other)
		if up < HEADROOM and up > -2.3 and (best == Vector2i.MAX or absf(up) < absf(p.y - height_of(best))):
			best = other
	return best if best != Vector2i.MAX else slot_for(square, p.y)


## The cell on side `d`: of several over one another the one within reach that's nearest in height; from a
## lift, one on another storey first.
func beside(cell: Vector2i, d: int) -> Vector2i:
	var known: Array = _sides.get(cell, [])
	if known.is_empty():
		for i in 4:
			known.append(_beside(cell, i))
		_sides[cell] = known
	return known[d]


func _beside(cell: Vector2i, d: int) -> Vector2i:
	var square := flat(cell) + DIRS[d]
	if machines.has(cell) and machines[cell].get("wide", false):
		var own := squares_of(cell)
		while square in own:
			square += DIRS[d]
	return _nearest(square, cell)


func _nearest(square: Vector2i, cell: Vector2i) -> Vector2i:
	var there: Array = _column.get(square, [])
	if there.size() < 2:
		return there[0] if there.size() == 1 else square
	var h := height_of(cell)
	var lifts: bool = MACHINES[machines[cell].type].has("lift") if machines.has(cell) else false
	var best: Vector2i = there[0]
	var least := INF
	for other: Vector2i in there:
		if lifts and pile(other)[0] != other:
			continue
		var up := height_of(other) - h
		var far := absf(up)
		if lifts and far > STEP and far <= LIFT_REACH:
			far = -2.0 if up > 0.0 else -1.0
			if machines[cell].has("down") and bool(machines[cell].down) == (up > 0.0):
				far = LIFT_REACH + absf(up)
		if far < least:
			least = far
			best = other
	return best


## What on side `d` hands its things to this cell; else what is just beside it.
func feeder(cell: Vector2i, d: int) -> Vector2i:
	for other: Vector2i in _column.get(flat(cell) + DIRS[d], []):
		if machines.has(other) and beside(other, machines[other].dir) == cell:
			return other
	return beside(cell, d)


## What grows or lies in a cell's square, or "".
func source_at(cell: Vector2i) -> String:
	return source_nodes.get(flat(cell), "")


## Whether anything stands on a cell's square, at any height.
func taken_at(cell: Vector2i) -> bool:
	return _column.has(flat(cell))


func _put_in(cell: Vector2i) -> void:
	for square in squares_of(cell):
		if not _column.has(square):
			_column[square] = []
		if not cell in _column[square]:
			_column[square].append(cell)
	_sides.clear()


func _take_out(cell: Vector2i) -> void:
	for square in squares_of(cell):
		if _column.has(square):
			_column[square].erase(cell)
			if _column[square].is_empty():
				_column.erase(square)
	_sides.clear()


func recipes_for(machine: String) -> Array:
	if not _machine_recipes.has(machine):
		var list := []
		for rid in RECIPES:
			if RECIPES[rid]["machine"] == machine:
				list.append(rid)
		_machine_recipes[machine] = list
	return _machine_recipes[machine]


## Whether it grows or lies about somewhere, to be picked up.
func grows(item: String) -> bool:
	if _wild_of != source_nodes.size():
		_wild_of = source_nodes.size()
		_wild.clear()
		for id: String in source_nodes.values():
			_wild[id] = true
	return _wild.has(item)


var _wild := {}
var _wild_of := 0


## The plainest way to make an item, or "" for what is gathered.
func recipe_for(item: String) -> String:
	if grows(item):
		return ""
	for id: String in RECIPES:
		if RECIPES[id]["out"].has(item) and "alternate" not in RECIPES[id].tags:
			return id
	return ""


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


## How many times over the bag could make this, by hand, right now.
func can_feed(recipe_id: String) -> int:
	var most := 99
	for id in RECIPES[recipe_id]["in"]:
		most = mini(most, int(totals.get(id, 0)) / int(RECIPES[recipe_id]["in"][id]))
	return most


## Puts ingredients in from the bag, for `times` batches of one recipe; what comes of them goes back into the bag.
## No ribbon needed, and what ribbons bring to the same machine is left as it was.
func feed(cell: Vector2i, recipe_id: String, times: int) -> bool:
	if not machines.has(cell) or recipe_id not in recipes_for(machines[cell].type) or times < 1 or can_feed(recipe_id) < times:
		return false
	var m: Dictionary = machines[cell]
	if m.has("order") and m.order[0] != recipe_id:
		return false
	var cost := {}
	for id in RECIPES[recipe_id]["in"]:
		cost[id] = int(RECIPES[recipe_id]["in"][id]) * times
	spend(cost)
	m.order = [recipe_id, times + (int(m.order[1]) if m.has("order") else 0)]
	return true


## Batches still to be made from the bag's ingredients, with the one in hand.
func fed(cell: Vector2i) -> int:
	var m: Dictionary = machines.get(cell, {})
	return (int(m.order[1]) if m.has("order") else 0) + (1 if m.get("by_hand", false) else 0)


## Gives back what hasn't been begun.
func unfeed(cell: Vector2i) -> void:
	var back := _unbegun(machines[cell])
	machines[cell].erase("order")
	if not back.is_empty():
		refund(back)


func _unbegun(m: Dictionary) -> Dictionary:
	var back := {}
	if m.has("order"):
		for id in RECIPES[m.order[0]]["in"]:
			back[id] = int(RECIPES[m.order[0]]["in"][id]) * int(m.order[1])
	return back


## What a machine has made and nothing has carried off, into the bag.
func collect(cell: Vector2i) -> Dictionary:
	var m: Dictionary = machines[cell]
	var got: Dictionary = m.get("side", {}).duplicate()
	if m.get("output", "") != "":
		got[m.output] = int(got.get(m.output, 0)) + maxi(1, int(m.get("output_n", 1)))
		m.output = ""
		m.output_n = 0
	if m.has("side"):
		m.side = {}
	if not got.is_empty():
		refund(got)
	return got


## Whether a machine can take Starshards and a Golden Sprout: anything that gathers or makes.
func takes_charms(cell: Vector2i) -> bool:
	var def: Dictionary = MACHINES.get(machines.get(cell, {}).get("type", ""), {})
	return def.has("gathers") or def.get("role", "") == "processor"


## Puts a machine's shards and sprout to so many, out of the bag or back into it, as far as the bag goes.
func set_charms(cell: Vector2i, shards: int, sprout: bool) -> void:
	if not takes_charms(cell):
		return
	var m: Dictionary = machines[cell]
	var had := int(m.get("shards", 0))
	var now := clampi(mini(shards, had + int(totals.get("starshard", 0))), 0, MOST_SHARDS)
	if now != had:
		m.shards = now
		add_items("starshard", had - now)
	var grew: bool = m.get("sprout", false)
	if sprout != grew and (not sprout or int(totals.get("golden_sprout", 0)) > 0):
		m.sprout = sprout
		add_items("golden_sprout", 1 if grew else -1)
	charmed.emit(cell)


## How many times its own speed a machine works at, with its shards and whoever lends it a hand.
func quickness(m: Dictionary) -> float:
	return 1.0 + SHARD_SPEED * int(m.get("shards", 0)) + (HELPER_SPEED if m.get("helper", "") != "" else 0.0)


## A Gloomling lending a hand; "" for nobody.
func set_helper(cell: Vector2i, id: String) -> void:
	if takes_charms(cell):
		machines[cell].helper = id
		charmed.emit(cell)


func height_of(cell: Vector2i) -> float:
	return float(machines[cell].get("h", 0.0)) if machines.has(cell) else 0.0


## Can an item cross from `from` to `to`, given their heights?
func reaches(from: Vector2i, to: Vector2i) -> bool:
	var dh := absf(height_of(to) - height_of(from))
	if dh <= STEP:
		return true
	var lift: bool = MACHINES[machines[from].type].has("lift") or MACHINES[machines[to].type].has("lift")
	if not lift or dh > LIFT_REACH:
		return false
	for one in [from, to]:      # one that has been told which way to go goes no other
		if MACHINES[machines[one].type].has("lift") and machines[one].has("down") and machines[one].down != (height_of(to) < height_of(from)):
			return false
	return true


## The heights a lift takes things from and to.
func lift_span(cell: Vector2i) -> Array:
	var m: Dictionary = machines[cell]
	var h := height_of(cell)
	var back := feeder(cell, (int(m.dir) + 2) % 4)
	var on := beside(cell, m.dir)
	var from := height_of(back) if machines.has(back) and beside(back, machines[back].dir) == cell and reaches(back, cell) else h
	var to := height_of(on) if machines.has(on) and reaches(cell, on) else h
	if absf(to - from) <= STEP:
		return [h + 3.0, h] if m.get("down", false) else [h, h + 3.0]
	return [from, to]


## Turns a machine of one square round where it stands.
func face(cell: Vector2i, dir: int) -> void:
	if machines.has(cell) and int(machines[cell].dir) != dir and not machines[cell].get("wide", false):
		machines[cell].dir = dir
		_sides.clear()
		_brooks_stale = true
		faced.emit(cell)


## Has a lift take things down, or up.
func set_down(cell: Vector2i, down: bool) -> void:
	if machines.has(cell) and MACHINES[machines[cell].type].has("lift"):
		machines[cell]["down"] = down
		_sides.clear()
		lift_turned.emit(cell)


func can_place(type: String, cell: Vector2i, on_ground := true, h := 0.0, dir := 0, wide := false) -> bool:
	if machines.has(cell) or not MACHINES.has(type):
		return false
	for square in ground_of(type, cell, dir, wide):
		if at_home(square) and MACHINES[type].category != "storage":
			return false
		if wide and on_ground and source_at(square) != "":
			return false
		for other: Vector2i in _column.get(square, []):
			if (wide or machines.get(other, {}).get("wide", false)) and absf(height_of(other) - h) < HEADROOM:
				return false
	if not on_ground:
		return not MACHINES[type].has("gathers")
	if ground_of(type, cell, dir, wide).any(func(square: Vector2i) -> bool: return sown.has(square)):
		return false
	if MACHINES[type].has("gathers"):
		if source_at(cell) == "":
			return false
		var wanted: Array = MACHINES[type]["gathers"]
		return wanted.is_empty() or source_at(cell) in wanted
	return source_at(cell) == ""


## Whether a cell is on the plot kept for her house.
func at_home(cell: Vector2i) -> bool:
	var p := cell_to_world(cell)
	return Vector2(p.x, p.z).distance_to(Island.PEAK_SITES.home[0]) < float(Island.PEAK_SITES.home[1])


func place(type: String, cell: Vector2i, dir: int, h := 0.0, on_ground := true, wide := false) -> bool:
	wide = wide and MACHINES.get(type, {}).has("size")
	if not MACHINES.has(type) or not can_place(type, cell, on_ground, h, posmod(dir, 4), wide):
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
	if wide:
		machines[cell]["wide"] = true
	_put_in(cell)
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
		machines[cell]["title"] = _fresh_title(cell)
	if MACHINES[type].has("brook"):
		machines[cell]["liquid"] = ""
		machines[cell]["fill"] = 0
	if MACHINES[type].has("gate"):
		machines[cell]["shut"] = false
	if MACHINES[type].has("rails"):
		machines[cell]["rails"] = []
		_join_rails(cell)
	_brooks_stale = true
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
	return ArcPath.points(Vector3((a.x + 0.5) * CELL, a_h, (flat(a).y + 0.5) * CELL), DIRS[a_dir % 4], Vector3((b.x + 0.5) * CELL, b_h, (flat(b).y + 0.5) * CELL), DIRS[b_dir % 4], arch)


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


## How many slots of a store are taken: each holds a stack of one thing.
func slots_used(cell: Vector2i) -> int:
	var n := 0
	for count in machines[cell].get("contents", {}).values():
		n += ceili(int(count) / float(STACK))
	return n


## How much more of something fits: what is left of its last stack, and the empty slots.
func _space(cell: Vector2i, id: String) -> int:
	var had := int(machines[cell].contents.get(id, 0))
	return maxi(int(MACHINES[machines[cell].type].slots) - slots_used(cell), 0) * STACK + (STACK - had % STACK) % STACK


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
	return mini(count, _space(cell, item))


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


## Pours up to `count` of something from the bag into a Giving Bowl. Returns how many went.
func give(cell: Vector2i, id: String, count: int) -> int:
	var n := mini(count, int(totals.get(id, 0)))
	if n <= 0 or not gives_back(id) or not MACHINES[machines[cell].type].has("gives"):
		return 0
	add_items(id, -n)
	_pour(cell, id, n)
	return n


## What may go into a Giving Bowl: anything but keys and keepsakes.
static func gives_back(item: String) -> bool:
	return ITEMS.has(item) and not ITEMS[item].kind in ["key", "keepsake"]


func _pour(cell: Vector2i, id: String, n: int) -> void:
	machines[cell].given = int(machines[cell].get("given", 0)) + n
	given.emit(cell, n)
	poured.emit(cell, id, n)


## What a chest sends out the side it faces: everything (any), nothing (none) or one item id.
func set_out_filter(cell: Vector2i, value: String) -> bool:
	if not machines.has(cell) or not machines[cell].has("out_filter"):
		return false
	if value not in [FILTER_ANY, FILTER_NONE] and not ITEMS.has(value):
		return false
	machines[cell].out_filter = value
	return true


## Sends a courier to another stop of its own kind, if there is a way there; Vector2i(-9999, -9999) (or itself) unlinks it.
func set_link(cell: Vector2i, target: Vector2i) -> bool:
	if not machines.has(cell) or not machines[cell].has("link"):
		return false
	if target == cell or not machines.has(target):
		machines[cell].link = []
		return true
	if not machines[target].has("link") or way(cell, target).is_empty():
		return false
	machines[cell].link = [target.x, target.y]
	if machines[target].link.is_empty() and machines[target].out_filter == FILTER_NONE:   # what comes to the end of its way is wanted there
		machines[target].out_filter = FILTER_ANY
	return true


## What a machine is called: a stop's own name, or else what kind of thing it is.
func title_of(cell: Vector2i) -> String:
	var m: Dictionary = machines[cell]
	return m.title if m.get("title", "") != "" else MACHINES[m.type].name


## A name of her own choosing for a stop; an empty one gives it back a name from the land.
func set_title(cell: Vector2i, text: String) -> void:
	if not machines.has(cell) or not machines[cell].has("title"):
		return
	text = text.strip_edges().left(StopNames.LONGEST)
	var name := StopNames.apart(text, _titles(cell)) if text != "" else _fresh_title(cell)
	if name != machines[cell].title:
		machines[cell].title = name
		titled.emit(cell)


func _titles(but: Vector2i) -> Array:
	return machines.keys().filter(func(c: Vector2i) -> bool: return c != but and machines[c].has("title")).map(func(c: Vector2i) -> String: return machines[c].title)


func _fresh_title(cell: Vector2i) -> String:
	return StopNames.fresh(MACHINES[machines[cell].type].courier, cell_to_world(cell), _titles(cell))


## What a courier loads: FILTER_ANY or one item id.
func set_carries(cell: Vector2i, value: String) -> bool:
	if not machines.has(cell) or not machines[cell].has("carries") or not (value == FILTER_ANY or ITEMS.has(value)):
		return false
	machines[cell].carries = value
	return true


func link_of(cell: Vector2i) -> Vector2i:
	var l: Array = machines[cell].get("link", [])
	return Vector2i(int(l[0]), int(l[1])) if l.size() == 2 else cell


## Seconds one way from one stop to another.
func trip_time(from: Vector2i, to: Vector2i) -> float:
	var there := way(from, to)
	return maxf(float(there[1]) / float(MACHINES[machines[from].type].pace), SHORTEST_TRIP) if not there.is_empty() else INF


## How a courier gets from one stop to another: [path, length], or [] when it can't.
func way(from: Vector2i, to: Vector2i) -> Array:
	var key := [from, to]
	if not _ways.has(key):
		_ways[key] = _find_way(from, to)
	return _ways[key]


func _find_way(from: Vector2i, to: Vector2i) -> Array:
	if not machines.has(from) or not machines.has(to):
		return []
	var by: String = MACHINES[machines[from].type].get("courier", "")
	if by == "" or MACHINES[machines[to].type].get("courier", "") != by:
		return []
	if by == "broom":
		var ends := PackedVector3Array([cell_to_world(from), cell_to_world(to)])
		return [ends, ends[0].distance_to(ends[1])]
	if by == "rail":
		return _rail_way(from, to)
	for road in roads:
		if road.by == by and from in [road.a, road.b] and to in [road.a, road.b]:
			var path: PackedVector3Array = road.path.duplicate()
			if road.a != from:
				path.reverse()
			return [path, road.length]
	return []


## Remembers a way somebody has just driven between two stops, in place of any older one.
func add_road(a: Vector2i, b: Vector2i, path: PackedVector3Array) -> void:
	var by: String = MACHINES[machines[a].type].courier
	roads = roads.filter(func(r: Dictionary) -> bool: return not (r.by == by and a in [r.a, r.b] and b in [r.a, r.b]))
	roads.append({"by": by, "a": a, "b": b, "path": path, "length": ArcPath.length(path)})
	_ways.clear()
	road_added.emit()


# ---- Brooks: pipes that hang together share what is in them ----

func brook_at(cell: Vector2i) -> Dictionary:
	if _brooks_stale:
		_find_brooks()
	return _brook_of.get(cell, {})


## The pipes a pipe opens into: those beside it, up or down a storey, and the far mouth of a burrow.
func pipes_by(cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in 4:
		var other := beside(cell, d)
		if opens(cell, d) and beside(other, (d + 2) % 4) == cell and machines.has(other) and MACHINES[machines[other].type].has("brook") and opens(other, (d + 2) % 4) and absf(height_of(other) - height_of(cell)) <= LIFT_REACH:
			out.append(other)
	var far := burrow_end(cell)
	if far != cell:
		out.append(far)
	return out


## Whether a pipe has an opening on one side. A burrow goes under on the side it faces; a shut gate has none.
func opens(cell: Vector2i, d: int) -> bool:
	var m: Dictionary = machines[cell]
	return not m.get("shut", false) and not (MACHINES[m.type].has("burrow") and d == int(m.dir))


## The burrow this one comes up at: the first in the way it faces, if that one faces back. Itself for none.
func burrow_end(cell: Vector2i) -> Vector2i:
	var m: Dictionary = machines[cell]
	if not MACHINES[m.type].has("burrow"):
		return cell
	for i in range(1, int(MACHINES[m.type].burrow) + 1):
		var there := column(flat(cell) + DIRS[m.dir] * i)
		if there.is_empty():
			continue
		var other: Vector2i = there[0]
		for one: Vector2i in there:
			if absf(height_of(one) - height_of(cell)) < absf(height_of(other) - height_of(cell)):
				other = one
		if machines.has(other) and MACHINES[machines[other].type].has("burrow") and (int(machines[other].dir) + int(m.dir)) % 2 == 0:
			return other if int(machines[other].dir) != int(m.dir) else cell
	return cell


## Puts what is in each brook back into its pipes, share and share alike.
func settle_brooks() -> void:
	if _brooks_stale:
		_find_brooks()
	for brook in brooks:
		var left: int = brook.amount
		for i in brook.cells.size():
			var m: Dictionary = machines[brook.cells[i]]
			m.fill = ceili(float(left) / (brook.cells.size() - i))
			m.liquid = brook.liquid if m.fill > 0 else ""
			left -= m.fill


func _find_brooks() -> void:
	_brooks_stale = false
	for brook in brooks:   # what they held, before they are joined or cut
		var here: Array = brook.cells.filter(func(c: Vector2i) -> bool: return machines.has(c) and machines[c].has("fill"))
		var left: int = brook.amount
		for i in here.size():
			machines[here[i]].fill = mini(ceili(float(left) / (here.size() - i)), int(MACHINES[machines[here[i]].type].brook))
			machines[here[i]].liquid = brook.liquid if machines[here[i]].fill > 0 else ""
			left -= machines[here[i]].fill
	brooks.clear()
	_brook_of.clear()
	for cell: Vector2i in machines:
		if _brook_of.has(cell) or not MACHINES[machines[cell].type].has("brook"):
			continue
		var brook := {"cells": [cell], "liquid": "", "amount": 0, "room": 0, "outlets": [], "timer": 0.0}
		_brook_of[cell] = brook
		var i := 0
		while i < brook.cells.size():
			for other in pipes_by(brook.cells[i]):
				if not _brook_of.has(other):
					_brook_of[other] = brook
					brook.cells.append(other)
			i += 1
		var held := {}
		for c: Vector2i in brook.cells:
			var m: Dictionary = machines[c]
			brook.room += int(MACHINES[m.type].brook)
			if int(m.fill) > 0:
				held[m.liquid] = int(held.get(m.liquid, 0)) + int(m.fill)
			for d in 4:
				if opens(c, d) and _drinks(c, beside(c, d)):
					brook.outlets.append([c, beside(c, d)])
		for liquid: String in held:
			if brook.liquid == "" or held[liquid] > held[brook.liquid]:
				brook.liquid = liquid
		for liquid: String in held:
			if liquid == brook.liquid:
				brook.amount = held[liquid]
			else:   # two that don't mix: the lesser goes back in her bag
				add_items(liquid, held[liquid])
		brooks.append(brook)


## Whether a pipe pours into what stands beside it: not into what pours into the pipe, nor onto a
## ribbon going past.
func _drinks(pipe: Vector2i, other: Vector2i) -> bool:
	if not machines.has(other) or not reaches(pipe, other):
		return false
	var m: Dictionary = machines[other]
	var def: Dictionary = MACHINES[m.type]
	if def.has("brook") or flat(other) + DIRS[m.dir] == flat(pipe):
		return false
	if def.has("speed") or def.has("span"):
		return flat(other) - DIRS[m.dir] == flat(pipe)
	return def.get("role", "") == "processor" or def.has("capacity") or def.has("well")


func _flow(brook: Dictionary, delta: float) -> void:
	brook.timer += delta
	if brook.timer < FLOW_TIME:
		return
	brook.timer = 0.0
	for i in brook.outlets.size():
		if int(brook.amount) <= 0:
			break
		var out: Array = brook.outlets.pop_front()
		brook.outlets.append(out)
		if accept(out[1], brook.liquid, out[0]):
			brook.amount -= 1
	if int(brook.amount) <= 0:
		brook.liquid = ""


func set_gate(cell: Vector2i, shut: bool) -> void:
	if machines.get(cell, {}).has("shut") and machines[cell].shut != shut:
		machines[cell].shut = shut
		_brooks_stale = true
		gate_turned.emit(cell)


# ---- Moonrail: posts and stations joined into lines ----

func rails_of(cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Array in machines.get(cell, {}).get("rails", []):
		out.append(Vector2i(r[0], r[1]))
	return out


func rail_top(cell: Vector2i) -> Vector3:
	return cell_to_world(cell) + Vector3(0, height_of(cell) + RAIL_RIDE, 0)


## Which posts something set down in `cell` at height `h` would be joined to: the last one built if it
## is near enough, else the nearest with an end free; and a station close by, when that ends a line.
func rail_mates(type: String, cell: Vector2i, h: float) -> Array[Vector2i]:
	var at := cell_to_world(cell) + Vector3(0, h + RAIL_RIDE, 0)
	var near: Array[Vector2i] = []
	for other: Vector2i in machines:
		if other != cell and machines[other].has("rails") and machines[other].rails.size() < int(MACHINES[machines[other].type].rails) and rail_top(other).distance_to(at) <= RAIL_SPAN:
			near.append(other)
	if near.is_empty():
		return []
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return rail_top(a).distance_to(at) < rail_top(b).distance_to(at))
	var out: Array[Vector2i] = [_last_rail if _last_rail in near else near[0]]
	if type == "moonrail_post":
		for other in near:
			if machines[other].type == "moonrail_station" and other != out[0] and _rail_line(out[0], other).is_empty():
				out.append(other)
				break
	return out


func _join_rails(cell: Vector2i) -> void:
	for other in rail_mates(machines[cell].type, cell, height_of(cell)):
		_tie(cell, other)
	_last_rail = cell
	_ways.clear()


func _tie(a: Vector2i, b: Vector2i) -> void:
	if not b in rails_of(a):
		machines[a].rails.append([b.x, b.y])
	if not a in rails_of(b):
		machines[b].rails.append([a.x, a.y])


func _untie(cell: Vector2i) -> void:
	for other in rails_of(cell):
		if machines.has(other):
			machines[other].rails = machines[other].rails.filter(func(r: Array) -> bool: return Vector2i(r[0], r[1]) != cell)
	machines[cell].rails = []
	_ways.clear()


## Joins a post to exactly these others (those that stand), as when it is put back after an undo.
func set_rails(cell: Vector2i, others: Array) -> void:
	_untie(cell)
	for r: Array in others:
		var other := Vector2i(r[0], r[1])
		if machines.get(other, {}).has("rails"):
			_tie(cell, other)
	rails_changed.emit()


## The posts from one to another along the rails, both included; [] when they aren't on one line.
func _rail_line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came := {from: from}
	var ahead: Array[Vector2i] = [from]
	while not ahead.is_empty():
		var at: Vector2i = ahead.pop_front()
		if at == to:
			var out: Array[Vector2i] = [to]
			while out[0] != from:
				out.push_front(came[out[0]])
			return out
		for next in rails_of(at):
			if machines.has(next) and not came.has(next):
				came[next] = at
				ahead.append(next)
	return []


## The rail between two neighbours: it runs straight through any post it goes on from.
func rail_piece(a: Vector2i, b: Vector2i) -> PackedVector3Array:
	var from := rail_top(a)
	var to := rail_top(b)
	var long := from.distance_to(to)
	var out := PackedVector3Array()
	var lean := [(to - from).normalized() * long, (to - from).normalized() * long]
	for i in 2:
		var here := a if i == 0 else b
		var on := rails_of(here).filter(func(c: Vector2i) -> bool: return c != (b if i == 0 else a))
		if on.size() == 1 and machines.has(on[0]):
			lean[i] = ((to - rail_top(on[0])) if i == 0 else (rail_top(on[0]) - from)).normalized() * long
	var steps := maxi(ceili(long / 1.5), 2)
	for i in steps + 1:
		out.append(from.bezier_interpolate(from + lean[0] / 3.0, to - lean[1] / 3.0, to, float(i) / steps))
	return out


func _rail_way(from: Vector2i, to: Vector2i) -> Array:
	var line := _rail_line(from, to)
	if line.size() < 2:
		return []
	var path := PackedVector3Array()
	for i in line.size() - 1:
		var piece := rail_piece(line[i], line[i + 1])
		path.append_array(piece if i == 0 else piece.slice(1))
	return [path, ArcPath.length(path)]


## Sends a courier on its way. Two stops that send to each other share one carriage, raft or train,
## which then comes back with the other's goods instead of empty.
func _travel(cell: Vector2i, m: Dictionary, delta: float) -> void:
	var dest := link_of(cell)
	if dest == cell or way(cell, dest).is_empty():
		_set_down(m, cell, cell)
		m.trip = -1.0 if m.cargo.is_empty() else 2.0   # what there's no room for waits at the door
		return
	var shared := shares(cell)
	if m.trip < 0.0:
		if shared and dest < cell:
			return
		_load_up(m, cell, dest)
		if not m.cargo.is_empty() or (shared and _has_load(dest, cell)):
			m.trip = 0.0
		return
	var was: float = m.trip
	m.trip = was + delta / trip_time(cell, dest)
	if was <= 1.0:
		if m.trip < 1.0:
			return
		_set_down(m, dest, cell)
		if not m.cargo.is_empty():
			m.trip = 1.0     # no room there yet
		elif MACHINES[m.type].courier == "broom":
			m.trip = -1.0
		else:
			if shared:
				_load_up(m, dest, cell)
			m.trip = 1.0001
	elif m.trip >= 2.0:
		_set_down(m, cell, dest)
		m.trip = -1.0 if m.cargo.is_empty() else 2.0


## Whether a stop and the one it sends to work with a single carriage, raft or train between them.
func shares(cell: Vector2i) -> bool:
	var dest := link_of(cell)
	return dest != cell and machines.has(dest) and MACHINES[machines[cell].type].courier != "broom" and link_of(dest) == cell


func _has_load(from: Vector2i, to: Vector2i) -> bool:
	var s: Dictionary = machines[from]
	return s.contents.keys().any(func(id: String) -> bool: return s.carries in [FILTER_ANY, id] and _own(s, id) > 0 and _space(to, id) > 0)


## How much of something at a stop is its own to send: what its partner brought it doesn't go back.
func _own(s: Dictionary, id: String) -> int:
	return int(s.contents.get(id, 0)) - mini(int(s.get("came", {}).get(id, 0)), int(s.contents.get(id, 0)))


func _load_up(m: Dictionary, from: Vector2i, to: Vector2i) -> void:
	var s: Dictionary = machines[from]
	var n := int(MACHINES[m.type].load)
	var free: int = int(MACHINES[machines[to].type].slots) - slots_used(to)
	for id in s.contents.keys():
		if n <= 0:
			break
		if s.carries != FILTER_ANY and id != s.carries:
			continue
		var k := mini(n, _own(s, id) if link_of(to) == from else int(s.contents[id]))
		var had := int(machines[to].contents.get(id, 0))
		var topping := (STACK - had % STACK) % STACK
		k = mini(k, topping + maxi(free, 0) * STACK)
		if k <= 0:
			continue
		free -= ceili(maxi(k - topping, 0) / float(STACK))
		m.cargo[id] = int(m.cargo.get(id, 0)) + k
		var came := int(s.get("came", {}).get(id, 0))
		_store(from, id, -k)
		if came > 0:
			s.came[id] = came
		n -= k


func _set_down(m: Dictionary, at: Vector2i, from: Vector2i) -> void:
	for id in m.cargo.keys():
		var k := mini(int(m.cargo[id]), _space(at, id))
		if k > 0:
			_store(at, id, k)
			if from != at and link_of(at) == from:
				var came: Dictionary = machines[at].get_or_add("came", {})
				came[id] = int(came.get(id, 0)) + k
			m.cargo[id] = int(m.cargo[id]) - k
		if int(m.cargo[id]) <= 0:
			m.cargo.erase(id)


func _store(cell: Vector2i, id: String, n: int) -> void:
	var contents: Dictionary = machines[cell].contents
	var left := int(contents.get(id, 0)) + n
	if n < 0 and machines[cell].get("came", {}).has(id):   # what was brought is what leaves first
		machines[cell].came[id] = maxi(int(machines[cell].came[id]) + n, 0)
	if left > 0:
		contents[id] = left
	else:
		contents.erase(id)
	storage_changed.emit(totals)


func _unload(cell: Vector2i, m: Dictionary, delta: float) -> void:
	if m.out_filter == FILTER_NONE:
		return
	var those := pile(cell)
	if those[0] != cell or those.all(func(c: Vector2i) -> bool: return machines[c].contents.is_empty()):
		return
	m.timer = float(m.timer) + delta
	if m.timer < UNLOAD_TIME:
		return
	m.timer = 0.0
	those.reverse()      # the highest is emptied first
	for from in those:
		var had: Dictionary = machines[from].contents
		for id in had.keys() if m.out_filter == FILTER_ANY else ([m.out_filter] if had.has(m.out_filter) else []):
			if _push(cell, id):
				_store(from, id, -1)
				return


func remove(cell: Vector2i) -> bool:
	if machines.get(cell, {}).has("rails"):
		_untie(cell)
	var helper: String = machines.get(cell, {}).get("helper", "")
	if not machines.has(cell):
		return false
	_take_out(cell)
	machines.erase(cell)
	_ways.clear()
	_brooks_stale = true
	machine_removed.emit(cell)
	if helper != "":
		helper_left.emit(helper)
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
func build(type: String, cell: Vector2i, dir: int, h := 0.0, on_ground := true, free := false, wide := false) -> bool:
	if not MACHINES.has(type) or not (free or can_afford(type)):
		return false
	if not place(type, cell, dir, h, on_ground, wide):
		return false
	charge(cell, free)
	return true


## Pays for what now stands in a cell, unless it is free, and has it remember which: only what was paid for comes back.
func charge(cell: Vector2i, free := false) -> void:
	machines[cell]["free"] = free or creative
	if not machines[cell].free:
		spend(MACHINES[machines[cell].type].cost)


## Removes a machine, refunding its full cost plus everything it holds (incl. active inputs).
func dismantle(cell: Vector2i) -> bool:
	if not machines.has(cell) or MACHINES[machines[cell].type].has("fixed"):
		return false
	if machines[cell].has("from") and machines.has(cells_of(cell)[0]):
		return dismantle(cells_of(cell)[0])   # both ends go together
	settle_brooks()
	var m: Dictionary = machines[cell]
	if m.has("to") and machines.has(cells_of(cell)[1]):
		var end: Vector2i = cells_of(cell)[1]
		if machines[end].item != "":
			refund({machines[end].item: 1})
		remove(end)
	var back: Dictionary = {} if m.get("free", creative) else MACHINES[m.type].cost.duplicate()
	for id in m.get("contents", {}):
		back[id] = back.get(id, 0) + int(m.contents[id])
	for id in m.get("cargo", {}):
		back[id] = back.get(id, 0) + int(m.cargo[id])
	if int(m.get("fill", 0)) > 0:
		back[m.liquid] = back.get(m.liquid, 0) + int(m.fill)
		_brook_of[cell].amount -= int(m.fill)
	if int(m.get("shards", 0)) > 0:
		back["starshard"] = int(m.shards)
	if m.get("sprout", false):
		back["golden_sprout"] = 1
	for load: Array in m.get("load", []):
		back[load[0]] = back.get(load[0], 0) + 1
	for id in m.get("in_items", {}):
		back[id] = back.get(id, 0) + int(m.in_items[id])
	var unbegun := _unbegun(m)
	for id in unbegun:
		back[id] = back.get(id, 0) + int(unbegun[id])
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
	if source_at(cell) == "" or machines.has(cell):
		return ""
	var id := source_at(cell)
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
	settle_brooks()
	var list := []
	for cell in machines:
		if MACHINES[machines[cell].type].has("fixed"):
			continue
		var m: Dictionary = machines[cell].duplicate(true)
		m.x = cell.x
		m.y = cell.y
		list.append(m)
	var ways := []
	for road in roads:
		if machines.has(road.a) and machines.has(road.b):
			var flat := []
			for p: Vector3 in road.path:
				flat.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
			ways.append({"by": road.by, "a": [road.a.x, road.a.y], "b": [road.b.x, road.b.y], "path": flat})
	return {"version": SAVE_VERSION, "roads": ways, "machines": list, "totals": totals.duplicate(), "creative": creative}


## Replaces the whole factory with a saved one. JSON turns ints into floats, so cast back.
func from_save(data: Dictionary) -> void:
	for cell in machines.keys():
		remove(cell)
	brooks.clear()
	_brook_of.clear()
	roads.clear()
	_last_rail = Vector2i.MAX
	totals = {}
	creative = bool(data.get("creative", true))
	for id in data.get("totals", {}):
		totals[id] = maxi(int(data.totals[id]), 0)
	for saved in data.get("machines", []):
		var m: Dictionary = saved.duplicate(true)
		var cell := Vector2i(int(m.x), int(m.y))
		m.erase("x")
		m.erase("y")
		m.dir = int(m.dir)
		m = _normalize_machine(m)
		machines[cell] = m
		_put_in(cell)
	for saved: Dictionary in data.get("roads", []):
		var path := PackedVector3Array()
		for i in range(0, saved.path.size() - 2, 3):
			path.append(Vector3(saved.path[i], saved.path[i + 1], saved.path[i + 2]))
		roads.append({"by": saved.by, "a": Vector2i(saved.a[0], saved.a[1]), "b": Vector2i(saved.b[0], saved.b[1]), "path": path, "length": ArcPath.length(path)})
	_ways.clear()
	_brooks_stale = true
	for cell: Vector2i in machines:
		if MACHINES[machines[cell].type].has("courier") and str(machines[cell].get("title", "")) == "":
			machines[cell]["title"] = _fresh_title(cell)
	for cell: Vector2i in machines:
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
	if m.has("order"):
		if m.order is Array and m.order.size() == 2 and RECIPES.has(m.order[0]) and int(m.order[1]) > 0:
			m.order = [str(m.order[0]), int(m.order[1])]
		else:
			m.erase("order")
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
		for id in m.get("came", {}):
			m.came[id] = int(m.came[id])
		var carries := str(m.get("carries", FILTER_ANY))
		m["carries"] = carries if ITEMS.has(carries) else FILTER_ANY
	if MACHINES[m.type].has("rails"):
		m["rails"] = m.get("rails", []).map(func(r: Array) -> Array: return [int(r[0]), int(r[1])])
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
	for key in ["route", "given", "fill", "shards", "thrown"]:
		if m.has(key):
			m[key] = int(m[key])
	return m


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the simulation. Public so tests can drive it without a scene tree.
func step(delta: float) -> void:
	if _brooks_stale:
		_find_brooks()
	for brook in brooks:
		if int(brook.amount) > 0:
			_flow(brook, delta)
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
				m.timer = float(m.timer) + delta * quickness(m)
				if m.timer >= float(def.interval):
					m.timer = 0.0
					m.output = source_at(cell)
					m.output_n = (2 if m.get("sprout", false) else 1) if m.output != "" else 0
			_flush_output(cell, m)
		elif def.get("role", "") == "processor":
			_step_processor(cell, m, delta)
		elif def.has("capacity"):
			_unload(cell, m, delta)
			if def.has("courier"):
				_travel(cell, m, delta)


## What a machine that's waiting still has to be given: item -> how many. Of several recipes it could be, the
## one that's nearest.
func still_needs(cell: Vector2i) -> Dictionary:
	var m: Dictionary = machines[cell]
	var best := {}
	for rid: String in _candidate_recipes(m):
		var need: Dictionary = RECIPES[rid]["in"]
		if m.in_items.keys().any(func(id: String) -> bool: return not need.has(id)):
			continue
		var out := {}
		for id: String in need:
			if int(need[id]) > int(m.in_items.get(id, 0)):
				out[id] = int(need[id]) - int(m.in_items.get(id, 0))
		if best.is_empty() or out.size() < best.size():
			best = out
	return best


## What stands at a waiting machine's door on a ribbon and isn't wanted now, holding up all behind it:
## [item, "behind" | "left" | "right"], or [].
func in_the_way(cell: Vector2i) -> Array:
	var m: Dictionary = machines[cell]
	if m.recipe != "" or m.output != "" or not m.side.is_empty():
		return []
	for from in feeders(cell):
		var belt: Dictionary = machines[from]
		if not MACHINES[belt.type].has("speed") or MACHINES[belt.type].has("span") or belt.item == "" or float(belt.progress) < 1.0:
			continue
		if reaches(from, cell) and not _takes(m, belt.item):
			return [belt.item, "behind" if m.get("wide", false) else {2: "behind", 3: "left", 1: "right"}.get(posmod(DIRS.find(flat(from) - flat(cell)) - int(m.dir), 4), "behind")]
	return []


## What goes into a recipe and what comes out of it in a minute, at a machine that is never kept waiting:
## [{item: how many}, {item: how many}]. `m` is the machine, if it stands, for its charms.
func in_a_minute(recipe_id: String, m := {}) -> Array:
	var r: Dictionary = RECIPES[recipe_id]
	var times := 60.0 / float(r["time"]) * quickness(m)
	var takes := {}
	var makes := {}
	for id: String in r["in"]:
		takes[id] = int(r["in"][id]) * times
	for id: String in r["out"]:
		makes[id] = int(r["out"][id]) * times * (2 if m.get("sprout", false) else 1)
	return [takes, makes]


func gathered_in_a_minute(type: String, m := {}) -> float:
	return 60.0 / float(MACHINES[type].interval) * quickness(m) * (2 if m.get("sprout", false) else 1)


## What keeps a machine from working just now: "hungry" when what it is fed with doesn't come, "wrong" when
## something it can't use stands at its door, "full" when nothing takes what it made, or "".
func waits(cell: Vector2i) -> String:
	var m: Dictionary = machines[cell]
	var def: Dictionary = MACHINES[m.type]
	if def.has("gathers"):
		return "full" if m.output != "" else ""
	if def.get("role", "") != "processor" or m.recipe != "":
		return ""
	if m.output != "" or not m.side.is_empty():
		return "full"
	if not in_the_way(cell).is_empty():
		return "wrong"
	return "hungry" if feeders(cell).any(func(from: Vector2i) -> bool: return MACHINES[machines[from].type].has("speed")) else ""


## The same, but only where the trouble begins: not for a machine that waits because the next one, or the one
## before it, does.
func trouble(cell: Vector2i) -> String:
	var why := waits(cell)
	if why == "full":
		var next := _along(cell, true)
		return "" if next != cell and waits(next) in ["full", "wrong"] else why
	if why == "hungry":
		var last := _along(cell, false)
		return "" if last != cell and waits(last) in ["hungry", "wrong"] else why
	return why


## The machine at the other end of the plain ribbons out of a cell, or into it; the cell itself if there's none.
func _along(cell: Vector2i, onward: bool) -> Vector2i:
	var at := cell
	for i in 200:
		var next := at
		if onward:
			next = beside(at, machines[at].dir)
		else:
			var before := feeders(at)
			next = before[0] if not before.is_empty() else at
		if next == at or not machines.has(next):
			return cell
		if not (machines[next].type == "ribbon" or machines[next].type.begins_with("ribbon_mk") or machines[next].type == "ribbon_lift"):
			return next
		at = next
	return cell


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
		m.timer = float(m.timer) + delta * quickness(m)
		if m.timer >= float(RECIPES[m.recipe]["time"]):
			_finish_recipe(m)
	_flush_output(cell, m)
	_flush_side(cell, m)
	if m.recipe == "" and m.has("order"):
		m.recipe = m.order[0]
		m.timer = 0.0
		m.by_hand = true
		m.order[1] = int(m.order[1]) - 1
		if int(m.order[1]) <= 0:
			m.erase("order")
	if m.recipe == "" and m.output == "" and m.side.is_empty():
		_start_recipe(m)


## By-products and extra outputs leave through the machine's left side. With nothing built
## there to carry them off (a ribbon that leads in doesn't) they drop into the bag, so a simple
## line never stalls on them.
func _flush_side(cell: Vector2i, m: Dictionary) -> void:
	if m.side.is_empty():
		return
	var left := spare_way(cell)
	for id in m.side.keys():
		if not _carries_off(left, id, cell):
			add_items(id, int(m.side[id]))
			m.side.erase(id)
		elif accept(left, id, cell):
			m.side[id] = int(m.side[id]) - 1
			if m.side[id] <= 0:
				m.side.erase(id)
		return


## Whether what stands at `cell` could ever take `item` from `from`, full or busy as it may be now.
func _carries_off(cell: Vector2i, item: String, from: Vector2i) -> bool:
	if not machines.has(cell) or not reaches(from, cell):
		return false
	var m: Dictionary = machines[cell]
	var def: Dictionary = MACHINES[m.type]
	if m.type == "ribbon_splitter" or def.has("sorts"):
		return _covers(from, flat(cell) - DIRS[m.dir])
	if def.has("speed") or def.has("span"):
		return not _covers(from, flat(cell) + DIRS[m.dir])
	if def.get("role", "") == "processor":
		if m.get("wide", false) and not flat(from) in doors_of(m.type, cell, m.dir):
			return false
		return _candidate_recipes(m).any(func(rid: String) -> bool: return RECIPES[rid]["in"].has(item))
	if def.has("capacity"):
		return not def.has("accepts_kind") or ITEMS[item].kind == def.accepts_kind
	if def.has("fixed"):
		return int(asked.get(item, 0)) > 0
	return def.has("well") or (def.has("gives") and gives_back(item)) or (def.has("brook") and ITEMS[item].kind == "liquid")


func _finish_recipe(m: Dictionary) -> void:
	var r: Dictionary = RECIPES[m.recipe]
	m.recipe = ""
	m.timer = 0.0
	var first := true
	var fold := 2 if m.get("sprout", false) else 1
	if m.get("by_hand", false):
		m.erase("by_hand")
		var made := {}
		for part: Dictionary in [r["out"], r.get("byproduct", {})]:
			for id in part:
				made[id] = int(made.get(id, 0)) + int(part[id]) * fold
		refund(made)
		hand_made.emit(made)
		return
	for id in r["out"]:
		if first:
			m.output = id
			m.output_n = int(r["out"][id]) * fold
			first = false
		else:
			m.side[id] = int(m.side.get(id, 0)) + int(r["out"][id]) * fold
	if r.has("byproduct"):
		for id in r["byproduct"]:
			m.side[id] = int(m.side.get(id, 0)) + int(r["byproduct"][id]) * fold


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


## How many of an ingredient a machine keeps by it: some batches' worth, so that what comes mixed on one
## ribbon needn't come in just the right order.
static func keeps(rid: String, item: String) -> int:
	return maxi(int(RECIPES[rid]["in"][item]) * 4, 12)


## Whether a machine takes one more `item` in. With one recipe it can be, it lays in a stack of each
## thing, working or not; left to choose by itself among several it takes one batch at a time.
func _takes(m: Dictionary, item: String) -> bool:
	var candidates := _candidate_recipes(m)
	var could: Array = candidates.filter(func(rid: String) -> bool:
		var need: Dictionary = RECIPES[rid]["in"]
		return need.has(item) and m.in_items.keys().all(func(id: String) -> bool: return need.has(id)))
	if could.size() == 1:
		return int(m.in_items.get(item, 0)) < keeps(could[0], item)
	return m.recipe == "" and _can_buffer(candidates, m.in_items, item)


## The recipe there is enough for, using just the kinds of thing that are in: of several the smallest.
func _matching_recipe(candidates: Array, in_items: Dictionary) -> String:
	var best := ""
	var least := 1 << 30
	for rid in candidates:
		var need: Dictionary = RECIPES[rid]["in"]
		if need.size() != in_items.size():
			continue
		var ok := true
		for id in need:
			if int(in_items.get(id, 0)) < int(need[id]):
				ok = false
				break
		if ok and need.values().reduce(func(a: int, b: int) -> int: return a + b, 0) < least:
			least = need.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
			best = rid
	return best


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
	return accept(beside(from, machines[from].dir), item, from)


## Splitters try forward, left, then right from a rotating starting branch. Blocked branches
## are skipped, so one full chest or stalled ribbon cannot freeze the other outputs.
func _push_splitter(from: Vector2i, m: Dictionary) -> bool:
	var branches := [m.dir, (m.dir + 3) % 4, (m.dir + 1) % 4]
	for offset in 3:
		var index: int = (m.route + offset) % 3
		var target := beside(from, branches[index])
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
			if index in group and accept(beside(from, branches[index]), m.item, from):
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
		if m.item == "" and _covers(from, flat(cell) - DIRS[m.dir]):
			m.item = item
			m.progress = 0.0
			return true
	elif m.type == "ribbon_merger":
		# Accepts from behind, left or right; never from the cell it feeds.
		if m.item == "" and not _covers(from, flat(cell) + DIRS[m.dir]):
			m.item = item
			m.progress = 0.0
			return true
	elif def.has("span"):
		if not _covers(from, flat(cell) + DIRS[m.dir]) and (m.load.is_empty() or float(m.load[-1][1]) >= ARC_GAP):
			m.load.append([item, 0.0])
			return true
	elif def.has("speed"):
		# Belts (Mk1-Mk6) don't accept items from the cell they feed into (no head-on belts).
		if m.item == "" and not _covers(from, flat(cell) + DIRS[m.dir]):
			m.item = item
			m.progress = 0.0
			return true
	elif def.get("role", "") == "processor":
		if m.get("wide", false) and not flat(from) in doors_of(m.type, cell, m.dir):
			return false
		if _takes(m, item):
			m.in_items[item] = int(m.in_items.get(item, 0)) + 1
			return true
	elif def.has("capacity"):
		for one in pile(cell):
			if room_for(one, item) >= 1:
				_store(one, item, 1)
				return true
		return false
	elif def.has("gives") and gives_back(item):
		_pour(cell, item, 1)
		return true
	elif def.has("fixed"):
		if int(asked.get(item, 0)) > 0:
			asked[item] -= 1
			housed.emit(item)
			return true
	elif def.has("well") and not ITEMS[item].kind in ["key", "keepsake"]:
		m.thrown = int(m.get("thrown", 0)) + 1
		thrown.emit(item)
		return true
	elif def.has("brook") and ITEMS[item].kind == "liquid":
		if _brooks_stale:
			_find_brooks()
		var brook: Dictionary = _brook_of[cell]
		if int(brook.amount) < int(brook.room) and brook.liquid in ["", item]:
			brook.liquid = item
			brook.amount += 1
			return true
	return false
