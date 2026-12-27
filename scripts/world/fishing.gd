extends Node
## Fishing, as data: which fish there are, which of them comes just now, who she has met, and who lives with her.
## Nothing can be lost at it: a fish that swims off comes back. The magical ones are never eaten. Angling is the doing of it.

signal changed

## hours: when it's about (over midnight if the second is smaller). plain: an ordinary fish, that may go to the kitchen.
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
		if fish.water == water and (about_now(kind, hour) or (raining and fish.has("rain"))):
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


## The ponds, in the order that she made them.
func ponds() -> Array:
	return Decor.items.keys().filter(func(id: int) -> bool: return Decor.items[id].type == "fish_pond")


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
