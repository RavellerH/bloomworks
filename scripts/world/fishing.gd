extends Node
## Fishing, as data: which fish there are, which of them comes just now, who she has met, and who lives with her.
## Nothing can be lost at it: a fish that swims off comes back. The magical ones are never eaten. Angling is the doing of it.

signal changed

## Where there's a rod: name as in "in …", and the way there. at, yaw: the landing (Landings); the lake's is the Boathouse's.
const WATERS := {
	"lake": {"name": "Starfall Lake", "where": "There's a rod at the end of the jetty, by the Boathouse"},
	"river": {"name": "the river by Moonwell", "where": "There's an old landing with a rod on the west bank, north of the wooden bridge", "at": Vector2(-103, -81), "yaw": 22.5},
	"grove": {"name": "the river by Moonlight Grove", "where": "There's an old landing with a rod further up the river from Moonwell, on the west bank", "at": Vector2(-90.8, -151.2), "yaw": 135.0},
	"marsh": {"name": "the Misty Marsh", "where": "There's an old landing with a rod up the river from the Reed House", "at": Vector2(-22, 180), "yaw": -45.0},
	"fields": {"name": "the river by the Blooming Fields", "where": "There's an old landing with a rod where the river comes to the sea, north-east of the Tea House", "at": Vector2(409, 27), "yaw": 90.0},
	"elder": {"name": "the river in Mossveil", "where": "There's an old landing with a rod down the river from the Moss Bridge", "at": Vector2(273, -87), "yaw": 22.5},
	"frost": {"name": "the river below Frostpeak", "where": "There's an old landing with a rod at the foot of the mountain, on the east side", "at": Vector2(112, -221), "yaw": -157.5},
	"coast": {"name": "the sea off the Azure Coast", "where": "There's an old landing with a rod on the beach south of the Salt Hut", "at": Vector2(-383, 172), "yaw": -22.5},
	"ember": {"name": "the warm sea below Ember Crater", "where": "There's an old landing with a rod on the shore west of the crater", "at": Vector2(-370, -211), "yaw": -157.5},
	"bamboo": {"name": "the sea by the Verdant Bamboo", "where": "There's an old landing with a rod on the shore south of the Weaving Hall", "at": Vector2(307, 301), "yaw": 112.5},
}

## hours: when it's about (over midnight if the second is smaller). plain: an ordinary fish, that may go to the kitchen.
## also: other waters that it lives in. group: how many of them come together.
## long: in metres. shape: see FishKit. says: what somebody in town has to say about it, for the fish book.
const KINDS := {
	"starscale": {"name": "Starscale", "water": "lake", "hours": [19.5, 5.0], "often": 1.0, "long": 0.46,
		"when": "At night", "about": "Its scales twinkle like the sky at night. When it keeps still, you can't tell which stars are in the water.",
		"says": ["orin", "I counted the stars in the lake once, and got four too many. Two of them were looking at me."],
		"shape": {"long": 1.15, "tall": 0.36, "fat": 0.52, "hump": 0.36, "bend": 0.0, "skin": {"back": Color("16204a"), "side": Color("3a4c8e"), "belly": Color("c4cdf0"), "mark": Color("fff0c0"), "pattern": 1}, "fin": {"dye": Color("33458c"), "tip": Color("b9c6ff"), "glow": 0.25}, "dorsal": [0.32, 0.62, 0.17, 0.5], "anal": [0.62, 0.80, 0.11, 0.6], "tail": ["fork", 0.36, 0.72], "pec": 0.19, "pel": 0.12}},
	"lantern_carp": {"name": "Lantern Carp", "water": "lake", "hours": [16.0, 22.0], "often": 1.0, "long": 0.52,
		"when": "Late afternoon and evening", "about": "Its belly gives a warm light. It likes to follow the lamp of a boat, as if that were a big friend.",
		"says": ["barnaby", "One of them saw me home along the shore, one foggy night. I raised my hat to it."],
		"shape": {"long": 1.05, "tall": 0.46, "fat": 0.60, "hump": 0.34, "bend": 0.0, "deep": 1.12, "skin": {"back": Color("6b4a30"), "side": Color("c98d4a"), "belly": Color("ffdca0"), "mark": Color("ff9a3c"), "pattern": 2, "fine": 26.0}, "fin": {"dye": Color("a8683a"), "tip": Color("ffc070"), "glow": 0.2}, "dorsal": [0.28, 0.72, 0.14, 0.35], "anal": [0.68, 0.82, 0.10, 0.5], "tail": ["fork", 0.30, 0.75], "pec": 0.17, "pel": 0.13}},
	"lake_perch": {"name": "Lake Perch", "water": "lake", "hours": [7.0, 19.0], "often": 1.6, "long": 0.32, "plain": true,
		"when": "All day", "about": "An ordinary fish with a stripy coat. There are always plenty of them round the jetty.",
		"says": ["bramble", "Butter, a hot pan, and leave it ALONE. People will keep poking at it."],
		"shape": {"long": 1.0, "tall": 0.38, "fat": 0.50, "hump": 0.34, "bend": 0.0, "skin": {"back": Color("4d6238"), "side": Color("a8a65a"), "belly": Color("f1ead0"), "mark": Color("3f4f2e"), "pattern": 6}, "fin": {"dye": Color("c06a3a"), "tip": Color("f0a860")}, "dorsal": [0.26, 0.52, 0.17, 0.35], "dorsal2": [0.56, 0.74, 0.11, 0.5], "anal": [0.66, 0.80, 0.10, 0.5], "tail": ["fork", 0.27, 0.70], "pec": 0.15, "pel": 0.13}},
	"speckled_trout": {"name": "Speckled Trout", "water": "lake", "hours": [5.0, 10.5], "often": 1.6, "rain": true, "long": 0.42, "plain": true,
		"when": "Early morning, and whenever it rains", "about": "An ordinary fish with freckles. It comes up when there's rain on the water, to see who's knocking.",
		"says": ["marlow", "I've had trout in nine towns. Only here does it look at you first, as if it were choosing."],
		"shape": {"long": 1.12, "tall": 0.29, "fat": 0.60, "hump": 0.36, "bend": 0.0, "skin": {"back": Color("5a6a58"), "side": Color("b9a98a"), "belly": Color("f8efe2"), "mark": Color("4a2f2a"), "pattern": 7}, "fin": {"dye": Color("8a7a5c"), "tip": Color("d9c49c")}, "dorsal": [0.38, 0.56, 0.14, 0.5], "dorsal2": [0.80, 0.85, 0.05, 0.6], "anal": [0.68, 0.79, 0.10, 0.5], "tail": ["fork", 0.27, 0.72], "pec": 0.15, "pel": 0.11}},
	"river_chub": {"name": "River Chub", "water": "river", "also": ["grove", "elder", "frost", "marsh", "fields"], "hours": [0.0, 24.0], "often": 1.1, "long": 0.34, "plain": true,
		"when": "All day and all night", "about": "An ordinary river fish, round and good-natured. It eats anything that falls in the water, and hopes for more.",
		"says": ["garrick", "Good fish. Never made any trouble."],
		"shape": {"long": 1.05, "tall": 0.31, "fat": 0.70, "hump": 0.34, "bend": 0.0, "skin": {"back": Color("4a5346"), "side": Color("a9ab92"), "belly": Color("f4efe0"), "mark": Color("6a7358"), "pattern": 0, "fine": 28.0}, "fin": {"dye": Color("9a5f48"), "tip": Color("dba888")}, "dorsal": [0.42, 0.58, 0.13, 0.5], "anal": [0.68, 0.80, 0.09, 0.5], "tail": ["fork", 0.25, 0.70], "pec": 0.15, "pel": 0.11}},
	"silver_mackerel": {"name": "Silver Mackerel", "water": "coast", "also": ["ember", "bamboo"], "hours": [0.0, 24.0], "often": 1.1, "long": 0.36, "plain": true, "group": 3,
		"when": "All day and all night", "about": "An ordinary sea fish. They go about in threes, and never seem to agree who's in front.",
		"says": ["bramble", "Salt, lemon, hot coals. Four minutes. Not five."],
		"shape": {"long": 1.18, "tall": 0.24, "fat": 0.66, "hump": 0.36, "bend": 0.0, "stem": 0.09, "skin": {"back": Color("2d5f78"), "side": Color("b9cfd8"), "belly": Color("ffffff"), "mark": Color("1c3a4c"), "pattern": 6, "fine": 46.0}, "fin": {"dye": Color("6f8f9c"), "tip": Color("cfe0e6")}, "dorsal": [0.32, 0.46, 0.10, 0.5], "dorsal2": [0.62, 0.72, 0.06, 0.6], "anal": [0.64, 0.74, 0.06, 0.5], "tail": ["fork", 0.27, 0.80], "pec": 0.12, "pel": 0.08}},
	"button_goldfish": {"name": "Button Goldfish", "water": "river", "hours": [8.0, 18.0], "often": 1.0, "long": 0.22,
		"when": "In the daytime", "about": "Quite round, with spots like buttons. It always looks as if you'd just told it something surprising.",
		"says": ["nettie", "I sewed a coat once with buttons just like that, pet. I do wonder which came first."],
		"shape": {"long": 0.80, "tall": 0.54, "fat": 0.80, "hump": 0.38, "bend": 0.0, "skin": {"back": Color("f08a3c"), "side": Color("ffb25c"), "belly": Color("fff1d8"), "mark": Color("fff6e6"), "pattern": 3, "fine": 24.0}, "fin": {"dye": Color("ff9a48"), "tip": Color("fff0dc"), "glow": 0.05}, "dorsal": [0.28, 0.66, 0.20, 0.6], "anal": [0.66, 0.80, 0.12, 0.7], "tail": ["veil", 0.34, 0.85], "pec": 0.15, "pel": 0.13, "eye": 0.04, "flow": 0.9}},
	"petalfin": {"name": "Petalfin", "water": "fields", "hours": [6.0, 19.0], "often": 1.0, "long": 0.30,
		"when": "From morning until evening", "about": "Its fins look like petals, and change colour with the seasons. When petals fall on the water, you can't find it.",
		"says": ["juniper", "I tried to pick one once. We were both very embarrassed."],
		"shape": {"long": 0.95, "tall": 0.32, "fat": 0.52, "hump": 0.35, "bend": 0.0, "skin": {"back": Color("d8789c"), "side": Color("f6b4cc"), "belly": Color("fff4f4"), "mark": Color("ffffff"), "pattern": 5}, "fin": {"dye": Color("ff9cc0"), "tip": Color("fff0f6"), "glow": 0.08, "rays": 9.0}, "dorsal": [0.26, 0.66, 0.27, 0.45], "anal": [0.56, 0.82, 0.20, 0.6], "tail": ["veil", 0.36, 0.95], "pec": 0.23, "pel": 0.19, "flow": 1.0},
		"seasons": {"harvest": [Color("b8622e"), Color("eda55e"), Color("f08a3c"), Color("ffe6bc")], "stars": [Color("6f93c0"), Color("bcd4ee"), Color("9cc0ea"), Color("f4faff")]}},
	"mossback": {"name": "Mossback", "water": "elder", "hours": [10.0, 20.0], "often": 1.0, "long": 0.48,
		"when": "From late morning until evening", "about": "Moss grows on its back, and one small flower. It swims slowly, so that nothing falls off.",
		"says": ["thessaly", "One of them is in a drawing that's two hundred years old. The flower's the same one, I think."],
		"shape": {"long": 1.05, "tall": 0.42, "fat": 0.72, "hump": 0.36, "bend": 0.0, "skin": {"back": Color("4c6a3a"), "side": Color("8a8458"), "belly": Color("e0d6ae"), "mark": Color("6f9a4e"), "pattern": 5, "fine": 24.0}, "fin": {"dye": Color("6d7a48"), "tip": Color("b9c27a")}, "dorsal": [0.60, 0.78, 0.11, 0.5], "anal": [0.68, 0.82, 0.09, 0.5], "tail": ["round", 0.24, 0.72], "pec": 0.18, "pel": 0.11}},
	"moonveil_betta": {"name": "Moonveil Betta", "water": "grove", "hours": [18.5, 5.0], "often": 1.0, "long": 0.28,
		"when": "In the evening and at night", "about": "Long fins like curtains, and a pale light in them. It comes down the river from the side of the Moonlight Grove.",
		"says": ["odile", "I've tried to cut a skirt like that. Silk won't do it. Only water does."],
		"shape": {"long": 0.80, "tall": 0.27, "fat": 0.58, "hump": 0.32, "bend": 0.0, "skin": {"back": Color("6a58c0"), "side": Color("a99cf0"), "belly": Color("eee8ff"), "mark": Color("bfe8ff"), "pattern": 4}, "fin": {"dye": Color("8f7cf0"), "tip": Color("e4f2ff"), "glow": 0.5, "rays": 11.0}, "dorsal": [0.34, 0.86, 0.38, 0.55], "anal": [0.42, 0.90, 0.34, 0.6], "tail": ["veil", 0.56, 1.15], "pec": 0.16, "pel": 0.24, "flow": 1.2}},
	"sleepy_loach": {"name": "Sleepy Loach", "water": "marsh", "hours": [17.0, 9.0], "often": 1.0, "rain": true, "long": 0.40,
		"when": "From evening until morning, and whenever it rains", "about": "It lies on the bottom most of the day, with its whiskers in the mud. When it comes up, it yawns.",
		"says": ["sorrel", "I keep something on the shelf for people who can't sleep. I'd sooner just show them that fish."],
		"shape": {"long": 1.25, "tall": 0.17, "fat": 0.85, "hump": 0.22, "bend": 0.0, "stem": 0.34, "wave": 0.02, "skin": {"back": Color("6a5638"), "side": Color("b59a68"), "belly": Color("f0e4c4"), "mark": Color("54402a"), "pattern": 5, "fine": 50.0}, "fin": {"dye": Color("9a7f52"), "tip": Color("dcc898")}, "dorsal": [0.46, 0.60, 0.10, 0.5], "anal": [0.70, 0.80, 0.07, 0.5], "tail": ["round", 0.17, 0.62], "pec": 0.12, "pel": 0.08, "eye": 0.015, "whiskers": 0.10}},
	"ribbon_eel": {"name": "Ribbon Eel", "water": "coast", "hours": [16.5, 8.0], "often": 1.0, "long": 0.62,
		"when": "From late afternoon until morning", "about": "Blue on one side of the line and yellow on the other, like a ribbon somebody lost. It's shy, and comes a little at a time.",
		"says": ["lumi", "I nearly tied my HAIR with one!"],
		"shape": {"long": 1.55, "tall": 0.095, "fat": 0.62, "hump": 0.10, "bend": 0.0, "stem": 0.45, "wave": 0.055, "skin": {"back": Color("f2c83a"), "side": Color("2f6fd0"), "belly": Color("2a55ac"), "mark": Color("ffe88a"), "pattern": 0, "fine": 70.0}, "fin": {"dye": Color("f4d24a"), "tip": Color("fff6c4"), "glow": 0.12, "rays": 40.0}, "dorsal": [0.10, 0.985, 0.085, 0.2], "anal": [0.40, 0.985, 0.045, 0.2], "tail": ["round", 0.07, 0.60], "pec": 0.05, "eye": 0.012, "eye_at": 0.045}},
	"pearl_puffer": {"name": "Pearl Puffer", "water": "coast", "hours": [8.0, 17.0], "often": 1.0, "long": 0.24, "puffs": true,
		"when": "In the daytime", "about": "It shines like the inside of a shell. When it's pleased, it blows itself up like a ball, and then it can't steer.",
		"says": ["marlow", "I was offered a very good price for one. I said that it was a friend of mine."],
		"shape": {"long": 0.78, "tall": 0.56, "fat": 0.96, "hump": 0.42, "bend": 0.0, "stem": 0.17, "skin": {"back": Color("e0b8c4"), "side": Color("f8e8ea"), "belly": Color("ffffff"), "mark": Color("b98aa4"), "pattern": 7, "fine": 22.0}, "fin": {"dye": Color("f2c4cc"), "tip": Color("fffaf6"), "glow": 0.10}, "dorsal": [0.62, 0.76, 0.12, 0.6], "anal": [0.66, 0.78, 0.09, 0.6], "tail": ["round", 0.20, 0.55], "pec": 0.17, "eye": 0.05, "flow": 0.6}},
	"glass_char": {"name": "Glass Char", "water": "frost", "hours": [4.0, 12.0], "often": 1.0, "long": 0.42,
		"when": "Early, until noon", "about": "Almost as clear as the water it comes from, and that was snow last week. Look for its shadow.",
		"says": ["fennick", "I made one out of glass. The real one is BETTER. I'm not even cross!"],
		"shape": {"long": 1.15, "tall": 0.27, "fat": 0.55, "hump": 0.36, "bend": 0.0, "skin": {"back": Color("7fb4d8"), "side": Color("d4ecfa"), "belly": Color("ffffff"), "mark": Color("e8fbff"), "pattern": 4}, "fin": {"dye": Color("bfe4f8"), "tip": Color("ffffff"), "glow": 0.15}, "dorsal": [0.40, 0.56, 0.13, 0.5], "dorsal2": [0.78, 0.84, 0.05, 0.6], "anal": [0.66, 0.78, 0.09, 0.5], "tail": ["fork", 0.28, 0.68], "pec": 0.14, "pel": 0.10}},
	"ember_koi": {"name": "Ember Koi", "water": "ember", "hours": [15.0, 2.0], "often": 1.0, "long": 0.50,
		"when": "From the afternoon until late at night", "about": "It lives where the water is warm from the crater. The marks on its back glow like coals.",
		"says": ["garrick", "Looks like a horseshoe just out of the fire. Didn't touch it. Wanted to."],
		"shape": {"long": 1.12, "tall": 0.38, "fat": 0.62, "hump": 0.34, "bend": 0.0, "skin": {"back": Color("2e2224"), "side": Color("5a3a36"), "belly": Color("d8a888"), "mark": Color("ff5a22"), "pattern": 3, "glow": 0.75}, "fin": {"dye": Color("7a2c1c"), "tip": Color("ff9a3a"), "glow": 0.65}, "dorsal": [0.28, 0.66, 0.16, 0.4], "anal": [0.68, 0.82, 0.10, 0.5], "tail": ["fork", 0.34, 0.72], "pec": 0.20, "pel": 0.13, "flow": 0.7}},
	"bamboo_koi": {"name": "Bamboo Koi", "water": "bamboo", "hours": [6.0, 19.0], "often": 1.0, "long": 0.40, "group": 3,
		"when": "In the daytime", "about": "Green stripes, like light between bamboo. They swim in a little crowd. If one of them comes to look at you, the others wait for it.",
		"says": ["rowan", "I count them when I pass. Always three. I've never found out what they do about a fourth."],
		"shape": {"long": 1.10, "tall": 0.34, "fat": 0.60, "hump": 0.34, "bend": 0.0, "skin": {"back": Color("5f8a3e"), "side": Color("cfe0a0"), "belly": Color("fffbe8"), "mark": Color("3f7238"), "pattern": 6, "fine": 30.0}, "fin": {"dye": Color("8fb85a"), "tip": Color("f0f6c8"), "glow": 0.06}, "dorsal": [0.28, 0.64, 0.15, 0.4], "anal": [0.68, 0.82, 0.10, 0.5], "tail": ["fork", 0.32, 0.72], "pec": 0.19, "pel": 0.13, "flow": 0.7}},
}
const NAMES := ["Button", "Plum", "Admiral Junior", "Pebble", "Dot", "Marmalade", "Thimble", "Sir Swims", "Bubble", "Clover", "Noodle", "Twinkle"]
const IN_A_POND := 8           # as many as one sees in it

var met := {}                  # kind -> how often she has had it up to look at
var kept: Array = []           # [kind, name]
var larder := {}               # kind -> how many, for the kitchen
var by_itself := false         # she sits and watches; they come of their own accord


static func about_now(kind: String, hour: float) -> bool:
	var from: float = KINDS[kind].hours[0]
	var till: float = KINDS[kind].hours[1]
	return hour >= from and hour < till if from < till else hour >= from or hour < till


## Who comes to look: anybody who's about at this hour, and somewhat sooner one that she hasn't met.
func who_comes(water: String, hour: float, raining: bool, luck: float) -> String:
	var chance := {}
	var all := 0.0
	for kind: String in KINDS:
		var fish: Dictionary = KINDS[kind]
		if (fish.water == water or water in fish.get("also", [])) and (about_now(kind, hour) or (raining and fish.has("rain"))):
			chance[kind] = fish.often * (1.0 if met.has(kind) else 2.0)
			all += chance[kind]
	var left := luck * all
	for kind: String in chance:
		left -= chance[kind]
		if left < 0.0:
			return kind
	return chance.keys()[-1]


func meet(kind: String) -> void:
	met[kind] = int(met.get(kind, 0)) + 1
	StoryState.set_flag("fished")
	changed.emit()


func keep(kind: String, called: String) -> void:
	kept.append([kind, called.strip_edges() if called.strip_edges() != "" else String(KINDS[kind].name)])
	changed.emit()


func to_kitchen(kind: String) -> void:
	if KINDS[kind].has("plain"):
		larder[kind] = int(larder.get(kind, 0)) + 1
		changed.emit()


## Takes one out of the larder to cook, and says which; "" if there's none.
func cook() -> String:
	for kind: String in larder:
		larder[kind] -= 1
		if larder[kind] <= 0:
			larder.erase(kind)
		changed.emit()
		return kind
	return ""


## The ponds and the tanks, in the order that she made them.
func ponds() -> Array:
	return Decor.items.keys().filter(func(id: int) -> bool: return Decor.items[id].type in ["fish_pond", "aquarium"])


## Who swims in this pond; -1 is the lake by the jetty, where they wait until there's a pond.
func living_in(pond: int) -> Array:
	var all := ponds()
	if all.is_empty():
		return kept.slice(0, IN_A_POND) if pond == -1 else []
	var which := all.find(pond)
	if which < 0:
		return []
	return range(kept.size()).filter(func(i: int) -> bool: return i % all.size() == which).map(func(i: int) -> Array: return kept[i]).slice(0, IN_A_POND)


func to_save() -> Dictionary:
	return {"met": met, "kept": kept, "larder": larder, "by_itself": by_itself}


func from_save(data: Dictionary) -> void:
	met = {}
	for kind: String in data.get("met", {}):
		if KINDS.has(kind):
			met[kind] = int(data.met[kind])
	kept = (data.get("kept", []) as Array).filter(func(one: Array) -> bool: return KINDS.has(one[0]))
	larder = {}
	for kind: String in data.get("larder", {}):
		if KINDS.has(kind) and int(data.larder[kind]) > 0:
			larder[kind] = int(data.larder[kind])
	by_itself = data.get("by_itself", false)
	changed.emit()
