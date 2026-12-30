extends Node
## The witch town: day clock, layout, townsfolk and friendship. Pure data, no nodes or meshes
## (the town is drawn by town_view.gd, townsfolk by npc.gd).
##
## Moonwell Town is tiered (Sandrock-inspired): Tier 0 plaza/market, Tier 1 main street,
## Tier 2 uptown. Buildings sit on the house-building grid (Structures.TILE). Places are strings:
##   "front:<building>"  just outside its door      "inside:<building>"  middle of its ground floor
##   "counter:<shop>"    behind its counter (COUNTERS)
##   "stall:<n>"         behind a market stall      "seat:<n>"           a cafe terrace chair
##   "plaza:<n>"         around the fountain        "garden:<n>"         at a flower bed
##   "bench:<n>"         on a bench by the fountain  "table:inn:<n>"     at the long table (Supper)
##   "spot:<name>"       a named viewpoint (SPOTS)

signal friendship_changed(id: String)

const SECONDS_PER_HOUR := 50.0  # a 20-minute day
const DAYS := [1.0, 1.5, 2.0]     # how much longer it lasts (Settings: day_span)
const START_HOUR := 9.0
const PLAZA := Vector3(0, 0, -88)
const PLAZA_SIZE := 30.0
const FOUNTAIN_RADIUS := 2.8
## Sakura trees standing in grassy bays bitten out of the plaza edge (relative to PLAZA).
const PLAZA_TREES: Array[Vector3] = [Vector3(-14.5, 0, 4.5), Vector3(14.5, 0, 3.5), Vector3(6.5, 0, -12.5)]
const MAX_FRIENDSHIP := 10
const TILE := 4.0
const TIER_Y := [0.0, 3.0, 6.0]

## tile = north-west corner tile; size in tiles; door = side the door faces (S = +Z).
## tier selects the authored plateau elevation (see TIER_Y / Island town plateaus).
## Optional: roof (piece type, default roof_auto), chimney, porch (a balcony over the door on posts).
const BUILDINGS := {
	"guild": {"name": "Guild Hall", "tile": Vector2i(-1, -41), "size": Vector2i(2, 3), "door": "S", "material": "stone", "storeys": 3, "tier": 2, "roof": "roof_hip", "porch": true},
	"cafe": {"name": "Moonbean Cafe", "tile": Vector2i(-5, -30), "size": Vector2i(2, 2), "door": "N", "material": "timber", "storeys": 2, "tier": 1, "chimney": true, "porch": true},
	"tailor": {"name": "Thimble & Thread", "tile": Vector2i(2, -34), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 3, "tier": 1, "roof": "roof_hip"},
	"hats": {"name": "Pepperpot Hats", "tile": Vector2i(3, -30), "size": Vector2i(2, 2), "door": "N", "material": "brick", "storeys": 1, "tier": 1, "chimney": true},
	"house1": {"name": "", "tile": Vector2i(7, -38), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 2, "tier": 1, "chimney": true},
	"house2": {"name": "", "tile": Vector2i(-10, -27), "size": Vector2i(2, 2), "door": "E", "material": "stone", "storeys": 1, "tier": 0, "chimney": true},
	"house3": {"name": "", "tile": Vector2i(-9, -37), "size": Vector2i(2, 2), "door": "E", "material": "timber", "storeys": 1, "tier": 1},
	"house4": {"name": "", "tile": Vector2i(4, -20), "size": Vector2i(2, 2), "door": "W", "material": "stone", "storeys": 2, "tier": 0, "roof": "roof_hip", "chimney": true},
	"house5": {"name": "", "tile": Vector2i(5, -35), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 2, "tier": 1, "porch": true},
	"house6": {"name": "", "tile": Vector2i(2, -38), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 2, "tier": 2, "chimney": true},
	"bakery": {"name": "Bramble Bakery", "tile": Vector2i(5, -26), "size": Vector2i(2, 2), "door": "W", "material": "timber", "storeys": 2, "tier": 0, "chimney": true, "porch": true},
	"apothecary": {"name": "Starlight Apothecary", "tile": Vector2i(6, -22), "size": Vector2i(2, 2), "door": "W", "material": "brick", "storeys": 3, "tier": 0, "roof": "roof_hip"},
	"inn": {"name": "Crescent Inn", "tile": Vector2i(-8, -25), "size": Vector2i(3, 2), "door": "E", "material": "timber", "storeys": 2, "tier": 0, "chimney": true, "porch": true},
	"store": {"name": "Odds & Ends", "tile": Vector2i(-6, -20), "size": Vector2i(2, 2), "door": "E", "material": "stone", "storeys": 1, "tier": 0, "roof": "roof_hip", "porch": true},
	"gate_w": {"name": "", "tile": Vector2i(-3, -17), "size": Vector2i(2, 2), "door": "N", "round": true, "material": "stone", "storeys": 3, "tier": 0, "roof": "roof_cone"},
	"gate_e": {"name": "", "tile": Vector2i(1, -17), "size": Vector2i(2, 2), "door": "N", "round": true, "material": "stone", "storeys": 3, "tier": 0, "roof": "roof_cone"},
	"books": {"name": "Quill & Candle", "tile": Vector2i(-9, -35), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 3, "tier": 1, "roof": "roof_auto"},
	"lab": {"name": "Copper Kettle Lab", "tile": Vector2i(-4, -34), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 2, "tier": 1, "chimney": true},
	"observatory": {"name": "", "tile": Vector2i(-5, -41), "size": Vector2i(2, 2), "door": "S", "round": true, "material": "stone", "storeys": 3, "tier": 2, "roof": "roof_cone"},
	"tower_e": {"name": "", "tile": Vector2i(2, -41), "size": Vector2i(2, 2), "door": "E", "material": "stone", "storeys": 3, "tier": 2, "roof": "roof_hip"},
}

## Where a shopkeeper stands: metres to the side (away from the door) and back from the middle of the
## shop. They get there down the lane behind the door (see tools/blender/make_interiors.py).
const COUNTERS := {
	"cafe": Vector2(1.4, 2.15), "bakery": Vector2(1.3, 2.05), "tailor": Vector2(1.5, 2.1), "hats": Vector2(1.7, 2.1), "apothecary": Vector2(1.6, 2.1),
	"inn": Vector2(2.3, 1.3), "store": Vector2(1.7, 2.15), "books": Vector2(1.5, 2.1), "lab": Vector2(1.3, 2.1), "guild": Vector2(1.4, 4.4), "tower_e": Vector2(1.95, -2.02),
}
const LANE := -2.0

const BREAKFAST_TILL := 8.5   # a married man doesn't leave the house before this
const HIPS := 0.60           # how high somebody's hips are when they sit on a chair, a bench or a log


## Where the hips go of somebody sitting at a place.
func seat(p: String) -> Vector3:
	if p.begins_with("visit:"):
		return Visits.seat(p)
	var at: Array = place(p)
	return Vector3(at[0]) + Vector3(0, HIPS, 0) + Vector3(at[1]).normalized() * (0.03 if p.begins_with("seat:") else 0.0)


## A ring of stalls round the fountain, as angles on the plaza (degrees; 90 = south toward the gate).
const STALL_ANGLES := [-28.0, 35.0, 65.0, 115.0, 145.0, 232.0]
const STALL_RING := 11.5
var STALLS: Array[Vector3] = _stalls()
const CAFE_TABLES: Array[Vector3] = [Vector3(-7.5, 3, -123), Vector3(-12.0, 3, -122.6)]
const FLOWER_BEDS: Array[Vector3] = [Vector3(-40, 0, -113), Vector3(-44, 0, -119)]
## Named standing places: [position, facing, tier].
const SPOTS := {
	"overlook": [Vector3(-5.6, 6, -146.5), Vector3(0, 0, 1), 2],
	"overlook_b": [Vector3(-2.4, 6, -146.5), Vector3(0, 0, 1), 2],
	"overlook_c": [Vector3(-8.6, 6, -146.5), Vector3(0, 0, 1), 2],
	"pools_far": [Vector3(35.2, 0, -115.6), Vector3(1, 0, 0), 0],
	"roses": [Vector3(-44, 0, -120.6), Vector3(0, 0, 1), 0],
	"citadel_b": [Vector3(7.7, 6, -153.8), Vector3(-0.3, 0, 1), 2],
	"citadel": [Vector3(6.2, 6, -154), Vector3(0, 0, 1), 2],
	"stargazing": [Vector3(-20.8, 6, -156.6), Vector3(-1, 0, 0.3), 2],
	"boats": [Vector3(4.75, 0, -87.45), Vector3(-1, 0, -0.1), 0],
	"terrace": [Vector3(8.5, 3, -111), Vector3(0, 0, 1), 1],
	"pools": [Vector3(34.6, 0, -109.4), Vector3(1, 0, 0), 0],
	"gate": [Vector3(-2.6, 0, -70), Vector3(0, 0, 1), 0],
	"camp_counter": [Vector3(17.35, 0, -52.7), Vector3(-0.48, 0, 0.88), 0],
	"camp_fire": [Vector3(19.1, 0, -46.4), Vector3(0.75, 0, -0.65), 0],
	"camp_bench": [Vector3(23.1, 0, -46.4), Vector3(-0.75, 0, -0.65), 0],
	"camp_maps": [Vector3(27.2, 0, -48.8), Vector3(-1, 0, 0.1), 0],
	"camp_stage": [Vector3(21.0, 0, -44.8), Vector3(-0.3, 0, -1), 0],
	"gate_post": [Vector3(2.6, 0, -70), Vector3(0, 0, 1), 0],
	"gate_walk": [Vector3(3.4, 0, -76.5), Vector3(-0.4, 0, -1), 0],
	"pools_edge": [Vector3(34.4, 0, -106.4), Vector3(0.8, 0, -0.5), 0],
	"mine_door": [Vector3(47.0, 8, -189.0), Vector3(0.1, 0, 1), 0],
	"mine_anvil": [Vector3(55.35, 8, -189.25), Vector3(0, 0, 1), 0],
	"drafting": [Vector3(9.9, 3, -114.4), Vector3(0.1, 0, 1), 1],
	"abbey": [Vector3(25.5, 76.4, -211.6), Vector3(0, 0, 1), 0],
	"abbey_wall": [Vector3(31.0, 76.4, -211.0), Vector3(0.25, 0, 1), 0],
	"camp_snail": [Vector3(16.6, 0, -41.8), Vector3(1, 0, 0.5), 0],
	"high_work": [Vector3(-23.09, 153.20, -446.37), Vector3(-0.77, 0, 0.64), 0],
	"high_work_b": [Vector3(-21.41, 153.20, -442.82), Vector3(-0.77, 0, 0.64), 0],
	"high_oven": [Vector3(-33.70, 152.60, -485.83), Vector3(0.94, 0, 0.34), 0],
	"high_stage": [Vector3(11.60, 150.00, -466.00), Vector3(0.6, 0, 0.8), 0],
	"high_door": [Vector3(49.79, 150.00, -452.07), Vector3(0.94, 0, 0.34), 0],
	"high_garden": [Vector3(3.42, 154.00, -509.81), Vector3(0.17, 0, 0.98), 0],
}
## Spots too far from town to walk to: nobody is seen on the way.
const AWAY := ["mine_door", "mine_anvil", "abbey", "abbey_wall", "high_work", "high_work_b", "high_oven", "high_stage", "high_door", "high_garden"]
## Once there's a town over the town: who's up there, from when till when.
const UP := {
	"amabel": [[15, 19, "spot:high_work", "idle"]],
	"fennick": [[18, 21, "spot:high_work_b", "talk"]],
	"bramble": [[11, 14, "spot:high_oven", "talk"]],
	"orin": [[19, 23.5, "spot:high_stage", "idle"]],
	"isolde": [[15, 18, "spot:high_door", "idle"]],
	"juniper": [[12, 14, "spot:high_garden", "kneel"]],
}
## Once the fountain runs, people sit by it of an evening: from when till when, on which bench.
const BY_WATER := {
	"barnaby": [17, 19, 0], "sorrel": [17, 18, 1], "thessaly": [18, 20, 2], "juniper": [17, 18, 2], "pim": [19, 21, 0], "odile": [18, 21, 1], "wren": [18, 21, 3], "nettie": [17, 18, 3],
}
const BENCH_RING := 6.6
## The grand stairs (Island.STAIRS) NPCs climb between tiers.
const GRAND_STAIRS := [0, 3]
const GATE := Vector3(0, 0, -68)

## body: assets/characters/npcs/<body>.vrm (see LICENSE.txt there and tools/blender/make_shopkeepers.py).
## caravan: only here with the Lantern Caravan. schedule: [from hour, place, activity]; activity is idle, talk, sit or kneel.
const NPCS := {
	"pim": {
		"name": "Pim Bramblecake", "role": "Baker", "home": "house1", "hat": "toque", "body": "Pim",
		"schedule": [[0, "inside:house1", "idle"], [6, "front:cafe", "talk"], [12, "seat:0", "sit"], [13, "counter:cafe", "idle"], [16, "front:cafe", "talk"], [19, "plaza:0", "idle"], [21, "inside:house1", "idle"]],
		"likes": "sweet_elixir",
		"lines": ["Moonberry buns come out of the oven at dawn. Come early!", "If you ever brew Sweet Elixir, my cafe could use a few bottles.", "The fountain hums after dark. Have you heard it?"],
	},
	"odile": {
		"name": "Odile Thimbleworth", "role": "Tailor", "home": "house2", "body": "Odile", "fashion": true,
		"schedule": [[0, "inside:house2", "idle"], [8, "front:tailor", "talk"], [12, "seat:1", "sit"], [13, "counter:tailor", "idle"], [18, "plaza:2", "idle"], [21, "inside:house2", "idle"]],
		"likes": "moon_potion",
		"hello": "There you are. Let me look at you. No, I'm looking at the hem, dear, not at you. I'm Odile, I'm the tailor. Whatever you put on this morning, you were right.",
		"lines": ["Bring me cloth spun from cloud cotton and I'll make you something wonderful.", "A good hem is like a good spell. Nobody notices until it fails.", "I'm planning a whole collection in moonlit blue."],
	},
	"marlow": {
		"name": "Marlow Finch", "role": "Merchant", "home": "house3", "hat": "straw_hat", "body": "Marlow",
		"schedule": [[0, "inside:house3", "idle"], [7, "stall:0", "talk"], [12, "stall:1", "talk"], [15, "stall:0", "talk"], [19, "seat:2", "sit"], [22, "inside:house3", "idle"]],
		"likes": "sugar_crystal",
		"hello": "The new witch! Marlow Finch, merchant. I had a speech, and I've sold it. Welcome. Take your time, look at everything, and don't let anybody sell you a boat.",
		"lines": ["Potions sell well on market day. Bring me a crate sometime!", "I trade with three islands, and this one has the best sunsets.", "A Sugar Crystal that size? You've been busy."],
	},
	"vesper": {
		"name": "Vesper Vale", "role": "Guildmaster", "home": "house4", "hat": "top_hat", "body": "Vesper",
		"schedule": [[0, "inside:house4", "idle"], [9, "front:guild", "idle"], [12, "seat:3", "sit"], [14, "plaza:4", "idle"], [16, "counter:guild", "idle"], [20, "inside:house4", "idle"]],
		"likes": "moon_potion",
		"hello": "You found us, then. Vesper Vale, Guildmaster. I wrote to you. I wrote it four times. And before I'd found a stamp you were on your way, with a letter that wasn't mine, and a key that I know nothing about. ...I am very glad that you read it, little witch, whoever's it was.",
		"lines": ["The guild posts requests on the board. Your workshop could take a few.", "One day we'll light the old clock tower again.", "A town grows when its makers do."],
	},
	"wren": {
		"name": "Wren Pepperpot", "role": "Milliner", "home": "house5", "hat": "beret", "body": "Wren", "fashion": true,
		"schedule": [[0, "inside:house5", "idle"], [8, "front:hats", "talk"], [12, "plaza:6", "idle"], [13, "counter:hats", "idle"], [18, "plaza:5", "idle"], [21, "inside:house5", "idle"]],
		"likes": "sweet_elixir",
		"hello": "Oh, it's you! It's really you! I'm Wren. I make hats. I've been guessing at yours all week, and I was wrong every time, and yours is better.",
		"lines": ["A hat is a promise of what kind of day you'll have.", "Ribbons, feathers, little moons. I could trim a hat for you!", "My berets sell out every spring."],
	},
	"juniper": {
		"name": "Juniper Moss", "role": "Gardener", "home": "house6", "hat": "flower_crown", "body": "Juniper",
		"schedule": [[0, "inside:house6", "idle"], [6, "garden:0", "kneel"], [10, "garden:1", "kneel"], [12, "plaza:7", "idle"], [14, "garden:0", "kneel"], [18, "seat:3", "sit"], [20, "inside:house6", "idle"]],
		"likes": "moonpetal",
		"hello": "Hello! Don't mind my hands, it's only earth. I'm Juniper. I put the lavender by your door. It's shy at first. It's worth the wait.",
		"lines": ["Moonpetals open wider when someone hums to them.", "These beds need more colour. Maybe crystals as edging?", "Every seed is a tiny bit of hope."],
	},
	"isolde": {
		"name": "Isolde Quillfeather", "role": "Mayor", "home": "tower_e", "body": "Isolde",
		"schedule": [[0, "inside:tower_e", "idle"], [7, "spot:overlook", "idle"], [10, "plaza:1", "talk"], [12, "front:guild", "talk"], [15, "spot:terrace", "idle"], [18, "plaza:3", "idle"], [20, "counter:tower_e", "sit"], [22, "inside:tower_e", "idle"]],
		"likes": "moon_potion",
		"lines": ["Forty years I've climbed these stairs. They were shorter once, I'm certain of it.", "You have Moira's way of looking at a broken thing. As if it were only resting.", "There were more of us when I was young, and more lamps to be proud of. It's the winters, dear. People like to be warm.", "The Moon Gate? Old stone, dear. Old stone sleeps.", "If you hear a hum under the plaza at night, it is only the pipes. Good evening."],
	},
	"barnaby": {
		"name": "Barnaby Hollowell", "role": "Innkeeper", "home": "inn", "body": "Barnaby",
		"schedule": [[0, "inside:inn", "idle"], [6, "front:inn", "talk"], [11, "stall:2", "talk"], [13, "front:inn", "talk"], [17, "plaza:3", "idle"], [19, "counter:inn", "idle"], [23, "inside:inn", "idle"]],
		"likes": "sweet_elixir",
		"hello": "Is the bed all right? I turned the mattress twice. Barnaby, I keep the inn. If the house is too quiet the first night, there's a light on here, and nobody will ask why you came.",
		"lines": ["Welcome to the Crescent! Soup's hot, beds are soft, and the third stair squeaks.", "I've kept one room locked eleven years. Paid in advance. By your grandmother, as it happens.", "Travellers say there's a caravan with lanterns on the southern road. I'd better air the blankets.", "A full inn sounds like a purring cat. Lately she's been a quiet cat.", "Leave your boots by the door and your worries in them."],
	},
	"sorrel": {
		"name": "Sorrel Nightbloom", "role": "Apothecary", "home": "apothecary", "body": "Sorrel",
		"schedule": [[0, "inside:apothecary", "idle"], [6, "garden:1", "idle"], [9, "front:apothecary", "talk"], [13, "plaza:1", "idle"], [14, "counter:apothecary", "idle"], [18, "spot:pools", "idle"], [20, "inside:apothecary", "idle"]],
		"likes": "glowcap",
		"lines": ["A pinch cures, a handful teaches you not to use a handful.", "My remedies fade faster than they used to. Same herbs, same water. I've had a good look at my hands.", "Glowcaps sulk if you pick them at noon. Go at dusk and be polite.", "You look well. That is my professional opinion and it's free.", "Moira swore by hot springs up on Frostpeak. For the knees, she said. She had perfect knees."],
	},
	"fennick": {
		"name": "Fennick Brasswhistle", "role": "Inventor", "home": "lab", "body": "Fennick",
		"schedule": [[0, "inside:lab", "idle"], [8, "front:lab", "kneel"], [11, "front:lab", "talk"], [13, "spot:terrace", "idle"], [14, "counter:lab", "idle"], [18, "plaza:5", "talk"], [21, "inside:lab", "idle"]],
		"likes": "quartz",
		"lines": ["Stand back! Actually, stand forward, I want a witness.", "It didn't explode. It arrived early in several directions.", "I took apart one of your gran's cauldrons once. No firebox. So what was keeping it warm?", "Your ribbons never jam. Mine write rude words on the floor. Teach me?", "The cable car up Frostpeak and I have an understanding. I understand it. It hasn't said."],
	},
	"thessaly": {
		"name": "Thessaly Wick", "role": "Archivist", "home": "books", "body": "Thessaly",
		"schedule": [[0, "inside:books", "idle"], [8, "front:books", "idle"], [12, "spot:overlook", "idle"], [14, "counter:books", "idle"], [18, "plaza:7", "idle"], [20, "inside:books", "idle"]],
		"likes": "moonpetal",
		"lines": ["Please don't lean on the poetry. It leans back.", "Five pages are missing from the town ledger. Cut with a very sharp, very sorry knife.", "Every founding story says the island 'breathed'. I used to think that was a metaphor.", "Your grandmother returned her books on time. Except the last one.", "I have a map of Frostpeak that shows a creature where the ridge should be. Cartographers do get bored."],
	},
	"orin": {
		"name": "Orin Starling", "role": "Astronomer", "home": "observatory", "body": "Orin",
		"schedule": [[0, "spot:stargazing", "idle"], [4, "inside:observatory", "idle"], [12, "front:observatory", "idle"], [15, "front:books", "talk"], [17, "spot:overlook", "idle"], [19, "spot:stargazing", "idle"]],
		"likes": "star_ore",
		"lines": ["Good morning. Or whichever one this is.", "The sky islands drift one hand's width a year. All of them toward the same empty spot.", "A star went out the night Moira left. I've checked my lens eleven times.", "Clouds again. The universe is allowed its privacy, I suppose.", "Come up after dark some time. I'll show you the constellation that looks like a teapot."],
	},
	"nettie": {
		"name": "Nettie Oddson", "role": "Shopkeeper", "home": "store", "body": "Nettie",
		"schedule": [[0, "inside:store", "idle"], [7, "front:store", "talk"], [12, "stall:3", "talk"], [15, "counter:store", "idle"], [18, "spot:gate", "idle"], [20, "inside:store", "idle"]],
		"likes": "sugar_crystal",
		"lines": ["Everything here is one of a kind! Except the spoons. I have so many spoons.", "I buy odd things from odd people. This lamp came with a warning. I've lost the warning.", "Somebody sold me a box marked 'M.' It's locked, it's warm, and it's not for sale. Yet.", "If you ever find a left glove with stars on it, I have the right one.", "Marlow counts coins. I count stories. Mine don't fit in a purse."],
	},
	"zahra": {
		"name": "Zahra Emberlane", "role": "Caravan Leader", "home": "", "caravan": true, "body": "Zahra",
		"schedule": [[0, "spot:camp_fire", "idle"], [7, "spot:camp_counter", "talk"], [12, "spot:camp_snail", "idle"], [13, "spot:camp_counter", "talk"], [20, "spot:camp_fire", "idle"]],
		"likes": "wind_charm",
		"lines": ["Welcome to every road at once. Look, touch, haggle. In that order.", "Coin is heavy and tells no stories. We barter.", "If you have a workshop that never sleeps, I have an order that would suit it.", "We have circled this island thirteen years. Only here do the lanterns lean toward the mountain.", "A woman with your eyes once rode with us for a season. She paid in potions and never said where she was going."],
	},
	"kito": {
		"name": "Kito Farrow", "role": "Mapmaker", "home": "", "caravan": true, "body": "Kito", "hat": "straw_hat",
		"schedule": [[0, "spot:camp_bench", "sit"], [8, "spot:camp_maps", "talk"], [15, "spot:gate", "idle"], [17, "spot:camp_maps", "talk"], [21, "spot:camp_bench", "sit"]],
		"likes": "moon_dye",
		"lines": ["I draw the places people forget to be amazed by.", "There's a ridge on Frostpeak that isn't a ridge. I'd sell you the map, but you'd sleep worse.", "North is a suggestion. The snails mostly ignore it.", "Old mapmakers wrote 'here be dragons'. I write 'here was one'. Much more accurate.", "Six potions for a secret. That's less than most secrets cost."],
	},
	"lumi": {
		"name": "Lumi Songreed", "role": "Lantern Bard", "home": "", "caravan": true, "body": "Lumi",
		"schedule": [[0, "spot:camp_stage", "idle"], [9, "spot:camp_snail", "talk"], [12, "plaza:3", "talk"], [16, "spot:camp_stage", "talk"]],
		"likes": "sweet_elixir",
		"lines": ["This snail is Biscuit. That one is Also Biscuit. It saves time.", "I only know half of the old mountain song. Each town knows one verse and swears it's the whole thing.", "'Sleep, long breath beneath the stone, we lit our lamps from you alone.' Pretty, isn't it? Bit sad.", "Come back after dark. The lanterns do the harmony.", "I tried to teach the snails rhythm. They taught me patience."],
	},
	"moira": {
		"name": "Moira", "role": "Your grandmother", "home": "inn", "later": true, "body": "Moira",
		"schedule": [[0, "inside:inn", "idle"], [7, "spot:citadel_b", "talk"], [10, "seat:2", "sit"], [14, "plaza:0", "talk"], [17, "spot:citadel_b", "idle"], [21, "inside:inn", "idle"]],
		"likes": "moon_potion",
		"lines": ["I walked past the workshop this morning. I didn't go in. I only listened. It's a lovely noise.", "Barnaby kept my room. He'd even wound the clock. I had to go and stand in the corridor for a bit.", "You put things back where they came from. I only ever worked out how to stop taking them. That's the harder half, and you did it with ribbons.", "Isolde and I have tea at four. She brings the town and I bring the biscuits. We've eleven years to get through, and we're up to the first spring.", "I'm not coming back to run it, dear. It's yours. I should only move all the spoons."],
	},
	"amabel": {
		"name": "Amabel Quince", "role": "Engineer", "home": "inn", "later": true, "since": "town:amabel", "body": "Amabel",
		"schedule": [[0, "inside:inn", "idle"], [7, "spot:drafting", "kneel"], [9, "spot:drafting", "talk"], [12, "seat:0", "sit"], [13, "front:lab", "talk"], [15, "spot:drafting", "idle"], [19, "plaza:5", "idle"], [21, "inside:inn", "idle"]],
		"likes": "copper_leaf",
		"hello": "Oh! You're the, sorry, I had this ready. Amabel Quince. I make machines. They're quite good. They're also, um, pretty. On purpose. Is that going to be all right?",
		"lines": ["At home they'd look at a thing for a long time and then ask, 'But what is it for?' Nobody's asked me that here. I keep flinching anyway.", "A cog with ten petals runs as true as a cog with ten teeth. I've measured. I've measured it a great many times, because nobody would believe me.", "I've drawn you a hinge. It's not for anything. I only thought that you'd like the way it closes.", "Fennick lent me his good hammer. I think that it's a proposal of friendship. I've polished it and given it back with a ribbon on.", "It's all white, where I come from. Very clean, very tall. I used to paint the insides of things, where nobody'd look."],
	},
	"bramble": {
		"name": "Oma Bramble", "role": "Baker, retired, supposedly", "home": "bakery", "body": "Bramble",
		"schedule": [[0, "inside:bakery", "idle"], [5, "counter:bakery", "idle"], [11, "front:bakery", "talk"], [14, "counter:bakery", "idle"], [18, "plaza:6", "talk"], [20, "inside:bakery", "idle"]],
		"likes": "honey",
		"hello": "So you're the one. Closer. Hm. Yes. You've got her chin. I'm Oma Bramble. You're too thin. Sit.",
		"lines": ["Wipe your feet. Not because of the floor. It's so that I know you're staying.", "Pim runs the cafe. I run the oven. The oven runs me. That's how it goes.", "Everybody's the same height in a bread queue.", "I've been retired nine years. Somebody's got to do it.", "If it's still warm, it's breakfast. I don't care what the clock says."],
	},
	"garrick": {
		"name": "Garrick Slate", "role": "Miner", "home": "", "body": "Garrick",
		"schedule": [[0, "spot:mine_door", "idle"], [8, "spot:mine_anvil", "kneel"], [12, "spot:mine_door", "idle"], [14, "spot:mine_anvil", "kneel"], [19, "spot:mine_door", "idle"]],
		"likes": "ember_coal",
		"hello": "Garrick. Mine's shut. ...That's all, really. You can stop, if you like.",
		"lines": ["Mine's shut.", "Good ground, this. Holds you up. Can't say that for everything.", "Hear that? No. You wouldn't yet. Stand a while.", "Iron tells you when it's ready. So do people, mostly. You've got to shut up, is all.", "Come up from town, did you? Long way. There's water in the bucket."],
	},
	"rowan": {
		"name": "Rowan Thorne", "role": "Captain of the Gate", "home": "gate_e", "body": "Rowan",
		"schedule": [[0, "inside:gate_e", "idle"], [6, "spot:gate_post", "idle"], [11, "spot:gate_walk", "idle"], [12, "plaza:2", "talk"], [13, "spot:gate_post", "idle"], [19, "spot:gate_walk", "idle"], [22, "inside:gate_e", "idle"]],
		"likes": "glowing_lantern",
		"hello": "Halt, and... oh, I'm so sorry, that's just habit. Rowan Thorne, Captain of the Gate. Go anywhere you like. Everyone does.",
		"lines": ["Good morning. Nothing to report. That's how I like it.", "Bamboo's to the south-east. Crater's north-west, and it's hotter than you'd think. The marsh is due south, and it's wetter than it looks.", "The gate's never been shut. Not once. I still check that it opens.", "Seen lights up by the abbey again. Somebody's home, then.", "If you're going far, tell someone. If there's nobody else, tell me."],
	},
	"elowen": {
		"name": "Elowen", "role": "Keeper of the Abbey", "home": "", "body": "Elowen",
		"schedule": [[0, "spot:abbey", "idle"], [7, "spot:abbey_wall", "idle"], [12, "spot:abbey", "idle"], [16, "spot:abbey_wall", "idle"], [20, "spot:abbey", "idle"]],
		"likes": "frost_crystal",
		"hello": "You walked up? All of it? Then you'll want to sit. I'm Elowen. I look after the abbey, and it does the same for me.",
		"lines": ["You came. There's a fire. It's a small one, but it means it.", "The mountain's sleeping lightly today. We'll keep our voices kind.", "People say that it's lonely up here. It's only quiet. I've had to learn which one I was hearing.", "The snow keeps everything exactly where you put it down. It's a good place to think.", "On a clear evening I can count your chimneys. I say good night to each of them."],
	},
	"pippa": {
		"name": "Pippa", "role": "Fastest in Moonwell", "home": "store", "body": "Pippa", "size": 0.86,
		"schedule": [[0, "inside:store", "idle"], [8, "plaza:0", "dance"], [10, "spot:pools", "idle"], [12, "plaza:3", "talk"], [15, "garden:0", "idle"], [17, "plaza:7", "dance"], [20, "inside:store", "idle"]],
		"likes": "honey",
		"hello": "I'm Pippa! I'm the fastest! That's Tobin, he's not there, he's HIDING! Are you the witch? Do a spell! Do you do BIG ones?",
		"lines": ["RACE YOU! To the fountain! GO! ...You didn't go!", "In Moonlight Grove there's mushrooms that remember! Tobin says if you stand on them wrong they SULK!", "Aunt Nettie says there's a sundial in the desert with no sun on it. That's just a dial!", "I'm not allowed on the broom. I've ASKED. I've asked FOUR different ways.", "There's stones in the lake that go all the way across, but only if you say please! With your FEET!"],
	},
	"tobin": {
		"name": "Tobin", "role": "Best at hiding", "home": "store", "body": "Tobin", "size": 0.86,
		"schedule": [[0, "inside:store", "idle"], [8, "plaza:1", "idle"], [10, "spot:pools_edge", "kneel"], [12, "plaza:4", "idle"], [15, "garden:1", "kneel"], [17, "plaza:6", "idle"], [20, "inside:store", "idle"]],
		"likes": "aether_mote",
		"hello": "...You found me. Hello. I'm Tobin. Please don't say it loudly.",
		"lines": ["You can't see me. ...You can? Oh.", "There's a ring of flowers in the meadow that closes when you're loud. I sat there until it opened. It took all of Tuesday.", "The frogs in the marsh sing it in order. If you listen, it's the same order every time.", "I counted the fountain. It's got the right number.", "Don't tell Pippa where I am. She's looking in the wrong place, and she's having such a good time."],
	},
}

var minutes := START_HOUR * 60.0  # game minutes since day 1, 00:00
var debug_clock_frozen := false
var witch: CharacterBody3D   # the player, for people to step round
var pace := 1.0              # how fast the clock goes: slower where she'd like to stay
var held := false            # a festival that would be over by now, but she's still at it
var _still := 0.0            # seconds she has stood and looked
var waiting := false         # the day stands still while she reads, or is away from the window
var friendship: Dictionary = {}   # npc id -> hearts
var _warmth: Dictionary = {}      # npc id -> points toward the next heart
var _last_talk_day: Dictionary = {}
var _talk_count: Dictionary = {}


func _process(delta: float) -> void:
	if debug_clock_frozen or waiting:
		return
	_still = _still + delta if witch and witch.velocity.length() < 0.3 else 0.0
	var feast := at_festival()
	pace = lerpf(pace, SLOWLY if feast or lingers() else 1.0, 1.0 - exp(-1.5 * delta))
	var next: float = minutes + delta * 60.0 / SECONDS_PER_HOUR / DAYS[Settings.values.day_span] * pace
	var over: float = floorf(minutes / 1440.0) * 1440.0 + float(Festival.about().closes) * 60.0 - 3.0
	held = feast and next > over
	minutes = maxf(minutes, over) if held else next


const SLOWLY := 0.33
const LOOKS := 5.0            # seconds of standing still, to be looking at the sky
const FEAST := 34.0           # metres from the fountain that are still the festival


## She's in the square, and there's a festival in it.
func at_festival() -> bool:
	return witch != null and Festival.is_open() and Vector2(witch.global_position.x - PLAZA.x, witch.global_position.z - PLAZA.z).length() < FEAST and absf(witch.global_position.y - PLAZA.y) < 12.0


## A talk, or a sunrise or a sunset that she has stopped to look at.
func lingers() -> bool:
	if witch == null:
		return false
	var h := hour()
	return witch.controls_locked or _still > LOOKS and (h > 5.3 and h < 6.9 or h > 17.2 and h < 19.4)


func debug_set_hour(value: float) -> void:
	if OS.is_debug_build():
		minutes = floorf(minutes / 1440.0) * 1440.0 + fposmod(value, 24.0) * 60.0


func hour() -> float:
	return fmod(minutes / 60.0, 24.0)


func day() -> int:
	return int(minutes / 1440.0) + 1


func clock_text() -> String:
	var h := hour()
	return "Day %d  %02d:%02d" % [day(), int(h), int(fmod(h * 60.0, 60.0))]


## Whether somebody who comes later has come.
func here(id: String) -> bool:
	return not NPCS[id].has("since") or StoryState.has_flag(NPCS[id].since)


## Where an NPC should be right now: [place, activity].
func scheduled(id: String) -> Array:
	if PlazaLife.cast.has(id):
		return PlazaLife.cast[id]
	if PlazaLife.called.has(id):
		return ["pz:dance%d" % PlazaLife.called[id], "dance"]
	var now := _by_day(id)
	return [now[0], "sleep"] if Night.abed(id, now) else now


func _by_day(id: String) -> Array:
	if id == "moira" and not StoryState.has_flag("chapter_8"):
		return ["isle:0", "idle"]
	if not here(id):
		return ["inside:" + NPCS[id].home, "idle"]
	if Supper.sitting and id in Supper.WHO:
		return Supper.spot(id)
	if Festival.is_open():
		return Festival.spot(id)
	if CountDay.is_open():
		return CountDay.spot(id)
	if Together.helping(id):
		return Together.eve_spot(id)
	if id == "sorrel" and Chapter.current().get("cook", "") == "root_balm":   # waiting to make it with her
		return ["counter:apothecary", "idle"]
	var now := _timetable(id)
	if Devotion.helping(id) and not Stories.due(id):
		return ["yours:work", "kneel"]
	if Visits.guests.has(id) and not Stories.due(id):
		return Visits.spot(id)
	var company := Company.spot(id)
	if not company.is_empty():
		return company
	var odd := OddDays.spot(id) if not now[0].begins_with("table:") else []
	if not odd.is_empty():
		return odd
	if Hearts.stage(id) == "married" and ((hour() >= 5.0 and hour() < BREAKFAST_TILL) or now[0].begins_with("inside:") or (NPCS[id].home == "" and now[0] == NPCS[id].schedule[0][1] and (hour() < 8.0 or hour() >= 19.0)) or (NPCS[id].get("caravan", false) and not Caravan.here())):
		return ["yours:0", "idle"]
	return now


func _timetable(id: String) -> Array:
	if Stories.due(id):
		return [Stories.waiting(id).place, Stories.waiting(id).act]
	if Supper.at_table(id):
		return Supper.spot(id)
	var h := hour()
	if UP.has(id) and StoryState.has_flag("town:high"):
		for one: Array in UP[id]:
			if h >= one[0] and h < one[1]:
				return [one[2], one[3]]
	var out := PlazaLife.spot(id)
	if not out.is_empty():
		return out
	var current: Array = NPCS[id].schedule[0]
	for entry in NPCS[id].schedule:
		if h >= entry[0]:
			current = entry
	if id == "pippa" and current[1] == "plaza:0":
		return ["spot:boats", "kneel"]
	if StoryState.has_flag("fountain_fixed"):
		if BY_WATER.has(id) and h >= BY_WATER[id][0] and h < BY_WATER[id][1]:
			return ["bench:%d" % BY_WATER[id][2], "sit"]
		if id == "marlow" and h >= 15.0 and h < 19.0:
			return ["stall:water", "talk"]
	return [current[1], current[2]]


## Where someone is now, in words.
func whereabouts(id: String) -> String:
	return place_name(scheduled(id)[0])


## A schedule place in words.
func place_name(p: String) -> String:
	if p.begins_with("meet:") or p.begins_with("by:"):
		p = Company.base_of(p)
	var arg := p.get_slice(":", 1)
	match p.get_slice(":", 0):
		"front", "inside", "counter":
			if arg.begins_with("house"):
				return "at home"
			return {"tower_e": "in the citadel's east tower", "observatory": "at the observatory", "gate_e": "in the gatehouse"}.get(arg, "at %s" % BUILDINGS[arg].name)
		"stall":
			return "at the market stalls"
		"seat":
			return "at a table outside Moonbean Cafe"
		"plaza":
			return "by the fountain"
		"bench":
			return "on a bench by the fountain"
		"table":
			return "at supper in the Crescent Inn"
		"garden":
			return "in the flower beds"
		"yours":
			return "in your workshop, being useful" if arg == "work" else "at home, with you"
		"visit":
			return "at your place"
		"fest":
			return "at the festival on the plaza"
		"count":
			return "at the long table in the square"
		"eve":
			return "in the square, getting it ready for tomorrow"
		"pz":
			return PlazaLife.place_name(arg)
		"isle":
			return "somewhere quiet, a long way up"
	if arg.begins_with("camp_"):
		return "at the caravan camp"
	return {"high_work": "up in Highbloom", "high_work_b": "up in Highbloom", "high_oven": "up in Highbloom", "high_stage": "up in Highbloom", "high_door": "up in Highbloom", "high_garden": "up in Highbloom", "gate_post": "at the south gate", "gate_walk": "just inside the south gate", "pools_edge": "by the stream", "mine_door": "at the old mine", "boats": "by the fountain", "mine_anvil": "at the old mine", "drafting": "at her drawing table, on the middle terrace", "abbey": "at the abbey on Frostpeak", "abbey_wall": "at the abbey on Frostpeak",
		"overlook": "on the citadel overlook", "overlook_b": "on the citadel overlook", "overlook_c": "on the citadel overlook", "pools_far": "by the stream", "roses": "in the flower beds", "citadel_b": "in the citadel yard", "citadel": "in the citadel yard", "stargazing": "at the stargazing spot",
		"terrace": "on the middle terrace", "pools": "by the stream", "gate": "at the south gate"}[arg]


static func _stalls() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a: float in STALL_ANGLES:
		out.append(PLAZA + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * STALL_RING)
	return out


func building_tier(building: String) -> int:
	return int(BUILDINGS[building].get("tier", 0))


func building_y(building: String) -> float:
	return TIER_Y[building_tier(building)]


## Plaza edge distance from its centre at angle `a` (x = cos, z = sin): a near-round disc that reaches the
## meadow lane and the ramp, stays clear of the retaining wall, with bays for the sakura trees.
static func plaza_radius(a: float) -> float:
	var r := 15.5 + 0.6 * sin(2.0 * a + 0.6) + 0.4 * sin(3.0 * a + 2.1) + 0.3 * sin(7.0 * a + 1.3)
	if absf(angle_difference(a, PI / 2.0)) < 0.3:
		r = maxf(r, 15.6)
	if absf(angle_difference(a, -PI / 2.0)) < 0.3:
		r = maxf(r, 15.0)
	if sin(a) < -0.01:
		r = minf(r, 16.2 / -sin(a))
	for t in PLAZA_TREES:
		var d := Vector2(t.x, t.z).length()
		var w := 2.8 / d
		var dt := absf(angle_difference(a, atan2(t.z, t.x)))
		if dt < w:
			r = minf(r, d - 2.8 * sqrt(1.0 - (dt / w) * (dt / w)))
	return r


static func _surface(x: float, z: float) -> float:
	var h := Island.height(x, z)
	return h if not is_inf(h) else 0.0


## Door position of a building (on its wall) and the outward direction.
func door(building: String) -> Array:
	var b: Dictionary = BUILDINGS[building]
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	var pos := Vector3.ZERO
	var out := Vector3(0, 0, 1)
	match b.door:
		"S":
			pos = Vector3((t.x + 0.5) * TILE, 0, (t.y + s.y) * TILE)
			out = Vector3(0, 0, 1)
		"N":
			pos = Vector3((t.x + 0.5) * TILE, 0, t.y * TILE)
			out = Vector3(0, 0, -1)
		"E":
			pos = Vector3((t.x + s.x) * TILE, 0, (t.y + 0.5) * TILE)
			out = Vector3(1, 0, 0)
		"W":
			pos = Vector3(t.x * TILE, 0, (t.y + 0.5) * TILE)
			out = Vector3(-1, 0, 0)
	if b.get("round", false):
		pos = center(building) + out * TILE
	pos.y = building_y(building)
	return [pos, out]


func center(building: String) -> Vector3:
	var b: Dictionary = BUILDINGS[building]
	return Vector3((b.tile.x + b.size.x * 0.5) * TILE, building_y(building), (b.tile.y + b.size.y * 0.5) * TILE)


## A point on a shop's floor, `right` metres to the side (the door is at LANE) and `back` from its middle.
func _in_shop(shop: String, right: float, back: float) -> Vector3:
	var d: Array = door(shop)
	var out: Vector3 = d[1]
	var side := (Vector3(d[0]) - center(shop)).slide(out).normalized() * -1.0
	return center(shop) + side * right - out * back


func _with_surface(p: Vector3) -> Vector3:
	var out := p
	out.y = _surface(out.x, out.z)
	return out


## World position and facing (a direction to look along) of a place.
func place(p: String) -> Array:
	var kind := p.get_slice(":", 0)
	var arg := p.get_slice(":", 1)
	match kind:
		"meet", "by":
			return Company.place(p)
		"visit":
			return Visits.place(p)
		"front":
			var d: Array = door(arg)
			var pos: Vector3 = d[0] + d[1] * 2.0
			return [_with_surface(pos), d[1]]
		"inside":
			var d: Array = door(arg)
			return [center(arg) if not COUNTERS.has(arg) else _in_shop(arg, LANE, COUNTERS[arg].y), d[1]]
		"counter":
			return [_in_shop(arg, COUNTERS[arg].x, COUNTERS[arg].y), door(arg)[1]]
		"stall":
			if arg == "water":
				return [PLAZA + Vector3(-9.7, 0, 0.9), Vector3.RIGHT]
			var s: Vector3 = STALLS[arg.to_int()]
			s.y = TIER_Y[0]
			var to_plaza := (PLAZA - s).normalized()
			to_plaza.y = 0.0
			return [s - to_plaza * 0.9, to_plaza]
		"seat":
			var i := arg.to_int()
			var table: Vector3 = CAFE_TABLES[int(i / 2.0)]
			table.y = TIER_Y[1]
			var side := -1.0 if i % 2 == 0 else 1.0
			return [table + Vector3(side * 0.95, 0, 0), Vector3(-side, 0, 0)]
		"plaza":
			var a := arg.to_int() * TAU / 8.0
			var offset := Vector3(cos(a), 0, sin(a)) * (FOUNTAIN_RADIUS + 3.0)
			return [PLAZA + offset, -offset.normalized()]
		"table":
			return Supper.place(p.get_slice(":", 2).to_int())
		"bench":
			var a := arg.to_int() * TAU / 4.0 + PI / 4.0
			var out := Vector3(cos(a), 0, sin(a))
			return [PLAZA + out * (BENCH_RING - 0.12) + out.cross(Vector3.UP) * 0.38, -out]
		"spot":
			return [SPOTS[arg][0], SPOTS[arg][1]]
		"isle":   # by the egg, on the smallest sky island
			var c: Vector2 = SkyIslands.LIST.sky_west.center + Vector2(-0.9, -2.2)
			return [Vector3(c.x, SkyIslands.top(c.x, c.y), c.y), Vector3(0.6, 0, 1)]
		"garden":
			var bed: Vector3 = FLOWER_BEDS[arg.to_int()]
			bed.y = TIER_Y[0]
			return [bed + Vector3(0, 0, 1.0), Vector3(0, 0, -1)]
		"count":
			return CountDay.stand(arg)
		"eve":
			return Together.eve_stand(arg.to_int())
		"pz":
			return PlazaLife.stand(arg)
		"fest":   # the ring round the fountain on a festival night
			var a := arg.to_int() * TAU / Festival.LINERS + 0.2
			var ring := Vector3(cos(a), 0, sin(a)) * 6.3
			return [PLAZA + ring, -ring.normalized()]
		"yours":
			if arg == "work":
				return [Vector3(-3.4, 0, 5.2), Vector3(0.8, 0, -0.6)]
			for item: Dictionary in Decor.items.values():
				if item.type == "bed":
					var side := Basis(Vector3.UP, item.yaw) * Vector3.RIGHT
					return [item.pos + side * 1.15, side]
			return [Vector3(3.0, 0, 9.0), Vector3(0, 0, 1)]
	return [PLAZA, Vector3.FORWARD]


static func away(p: String) -> bool:
	return p.begins_with("spot:") and p.trim_prefix("spot:") in AWAY


static func indoors(p: String) -> bool:
	return p.begins_with("inside:") or p.begins_with("counter:") or p.begins_with("table:")


## Whether the rain can't get at somebody standing there.
static func covered(p: String) -> bool:
	return indoors(p) or p.begins_with("stall:") or p.begins_with("seat:") or p.begins_with("pz:tea")


func _tier_of_place(p: String) -> int:
	if p.begins_with("meet:") or p.begins_with("by:"):
		p = Company.base_of(p)
	if p.begins_with("front:") or indoors(p):
		return building_tier(p.get_slice(":", 1))
	if p.begins_with("seat:"):
		return 1
	if p.begins_with("spot:"):
		return SPOTS[p.get_slice(":", 1)][2]
	return 0


func _append_ramp_path(out: Array[Vector3], from_tier: int, to_tier: int) -> void:
	if from_tier == to_tier:
		return
	var step := 1 if to_tier > from_tier else -1
	var t := from_tier
	while t != to_tier:
		var next := t + step
		var flight := Island.stair(GRAND_STAIRS[mini(t, next)])
		var lower: Vector3 = flight[0]
		var upper: Vector3 = flight[1]
		var a := lower if step > 0 else upper
		var b := upper if step > 0 else lower
		# Walk the stairs in small steps so the ground follow never has to guess.
		for i in 7:
			out.append(_with_surface(a.lerp(b, float(i) / 6.0)))
		t = next


## The waypoints between two places: out through the door when leaving a building, in through it
## when entering one, and up or down the grand stairs when changing tiers.
func route(from: String, to: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from_tier := _tier_of_place(from)
	var to_tier := _tier_of_place(to)
	if indoors(from) and indoors(to) and from.get_slice(":", 1) == to.get_slice(":", 1):
		return [_in_shop(from.get_slice(":", 1), LANE, COUNTERS[from.get_slice(":", 1)].y), place(to)[0]]
	if indoors(from):
		var d: Array = door(from.get_slice(":", 1))
		if from.begins_with("counter:"):
			out.append(place("inside:" + from.get_slice(":", 1))[0])
		out.append(_with_surface(d[0] - d[1] * 0.8))
		out.append(_with_surface(d[0] + d[1] * 2.0))
	if from.begins_with("visit:"):
		out.append_array(Visits.route(from, to))
		if to.begins_with("visit:"):
			return out
	if from.begins_with("yours:") or from.begins_with("visit:"):
		out.append_array([Vector3(0, 0, -30), GATE])
	_append_ramp_path(out, from_tier, to_tier)
	if to.begins_with("yours:") or to.begins_with("visit:"):
		out.append_array([GATE, Vector3(0, 0, -30)])
	if to.begins_with("visit:"):
		out.append_array(Visits.route(from, to))
		return out
	if indoors(to):
		var d: Array = door(to.get_slice(":", 1))
		out.append(_with_surface(d[0] + d[1] * 2.0))
		out.append(_with_surface(d[0] - d[1] * 0.8))
		if to.begins_with("counter:"):
			out.append(place("inside:" + to.get_slice(":", 1))[0])
	out.append(place(to)[0])
	return out


func befriend(id: String) -> void:
	friendship[id] = mini(friendship.get(id, 0) + 1, Hearts.cap(id))
	friendship_changed.emit(id)


func heart_cost(hearts: int) -> int:
	return 1 + hearts / 2


## Adds points of affection; enough of them make a heart.
func warm(id: String, points: int) -> void:
	_warmth[id] = int(_warmth.get(id, 0)) + points
	var hearts := int(friendship.get(id, 0))
	while hearts < Hearts.cap(id) and _warmth[id] >= heart_cost(hearts):
		_warmth[id] -= heart_cost(hearts)
		hearts += 1
	if hearts >= Hearts.cap(id):
		_warmth[id] = 0
	friendship[id] = hearts
	friendship_changed.emit(id)


## How far along the next heart is, 0..1.
func warmth(id: String) -> float:
	return float(_warmth.get(id, 0)) / heart_cost(int(friendship.get(id, 0)))


func met(id: String) -> bool:
	return _talk_count.get(id, 0) > 0


## They have talked, whatever about: friendship grows once per day. Returns how often they had before.
func spoke(id: String) -> int:
	if NPCS[id].has("later") and not NPCS[id].has("hello") and _talk_count.get(id, 0) == 0:
		_talk_count[id] = 1   # no need to introduce her
	if _last_talk_day.get(id, 0) != day():
		_last_talk_day[id] = day()
		warm(id, 1)
	var before: int = _talk_count.get(id, 0)
	_talk_count[id] = before + 1
	return before


## Talking: a greeting, then whatever they have to say on a day like this (chatter.gd).
func talk(id: String, outfit_name: String) -> String:
	var npc: Dictionary = NPCS[id]
	var n := spoke(id)
	var h := hour()
	var hello := "Good morning" if h < 12.0 else ("Good afternoon" if h < 18.0 else "Good evening")
	if n == 0 and npc.has("hello"):
		return npc.hello
	if n == 0:
		var welcome := "Welcome to our fire" if npc.get("caravan", false) else "Welcome to town"
		return "%s! I'm %s, the %s. %s, little witch." % [hello, npc.name.get_slice(" ", 0), npc.role.to_lower(), welcome]
	var look := "%s|look:%s" % [id, outfit_name]
	if npc.get("fashion", false) and not Remarks.heard.has(look):
		Remarks.heard[look] = day()
		return "Is that the %s look? The colours really suit you." % outfit_name
	var odd := OddDays.says(id)
	return odd if odd != "" else Chatter.next(id)


func to_save() -> Dictionary:
	return {"minutes": minutes, "friendship": friendship.duplicate(), "warmth": _warmth.duplicate(), "last_talk_day": _last_talk_day.duplicate(), "talk_count": _talk_count.duplicate(), "heard": Remarks.heard.duplicate(), "kind": Kindness.to_save(), "said": Chatter.heard.duplicate(true)}


func from_save(data: Dictionary) -> void:
	minutes = float(data.get("minutes", START_HOUR * 60.0))
	Kindness.from_save(data.get("kind", {}))
	Chatter.heard = {}
	for id: String in data.get("said", {}):
		Chatter.heard[id] = {}
		for key: String in data.said[id]:
			Chatter.heard[id][key] = int(data.said[id][key])
	Visits.forget()
	Remarks.heard = {}
	for key in data.get("heard", {}):
		Remarks.heard[key] = int(data.heard[key])
	friendship = {}
	_last_talk_day = {}
	_talk_count = {}
	for id in data.get("friendship", {}):
		friendship[id] = int(data.friendship[id])
	_warmth = {}
	for id in data.get("warmth", {}):
		_warmth[id] = int(data.warmth[id])
	for id in data.get("last_talk_day", {}):
		_last_talk_day[id] = int(data.last_talk_day[id])
	for id in data.get("talk_count", {}):
		_talk_count[id] = int(data.talk_count[id])
