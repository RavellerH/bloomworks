extends Node
## Gloomlings: clumps of the island's warmth that came loose when it dimmed. They aren't bad, only cold
## and lost, and each kind is soothed its own way. Whoever has been soothed is a friend from then on: it
## stays in the wild, comes to live by the witch's bed, goes along with her or lends a machine a hand.
## Pure data and state; gloomling_view.gd shows them and knows how they behave.

signal changed
signal soothed_one(id: String)

const SEED := 90210
const BIG := "old_hush"
const TIDE := "long_tide"    # the big one of the sea; long_tide.gd shows it
const FRIENDS_FOR_BIG := 4
const BREATHS := 5
const HELP := 0.25          # how much quicker a machine is with one of them lending a hand

## kind -> what the book says of it, how it is soothed, what it likes, and who there are.
const KINDS := {
	"hushcap": {"name": "Hushcap", "biome": "grove", "likes": ["glowcap", "moonbloom", "moonpetal", "honey"],
		"nature": "Small, round and very shy. At the first quick step it pulls its cap down over its ears and is a mushroom, and nobody can prove otherwise.",
		"how": "Go on tiptoe (Ctrl), then stand quite still and let it come to you. Or hold out something it likes: a glowcap, a moonbloom, a moonpetal, a little honey.",
		"after": "It has come out. It would like you to know that it was never really scared.",
		"who": {"button": ["Button", "f0a3bb"], "pudding": ["Pudding", "f3c178"], "thimble": ["Thimble", "8fd0c0"], "umber": ["Umber", "c98a6a"], "nib": ["Nib", "a9b8f0"], "clover": ["Clover", "a8cf7a"]}},
	"wick": {"name": "Wick", "biome": "grove", "likes": [],
		"nature": "It lived in a lantern until the lantern went out. Now it goes after anything that shines, and never remembers the way back.",
		"how": "It follows light. Throw a spark (left click, with empty hands) a little ahead of it, and again, until it finds itself at its own dark lantern.",
		"after": "Home, and lit. You can see it from quite a long way off, which is the idea.",
		"who": {"flick": ["Flick", "ffd56b"], "tallow": ["Tallow", "fff0c0"], "spill": ["Spill", "ffb38a"], "ember": ["Little Ember", "ff9a9a"]}},
	"old_hush": {"name": "The Old Hush", "biome": "grove", "likes": [],
		"nature": "It has slept under this grove since before it was a grove. When the island dimmed it woke up cold, and it hasn't managed to drop off again since.",
		"how": "It's much too big for one witch to warm. Bring four friends to lie against it. Then breathe with it: press E when the ring of light is at its widest, five times.",
		"after": "Asleep at last. If you put your ear to the ground anywhere in the grove, you can hear it.",
		"who": {"old_hush": ["The Old Hush", "9a86d8"]}},
	"umbrel": {"name": "Umbrel", "biome": "reef", "likes": [],
		"nature": "It hangs in the lagoon at Pearlhaven, and goes wherever the water was going anyway. It lost its people in the rain, and has stayed open ever since, in case.",
		"how": "It can't be caught, and there's nothing it wants. Dive down and keep it company: drift along beside it, without hurrying, until it's sure of you.",
		"after": "They've decided that you are going the same way.",
		"who": {"brolly": ["Brolly", "ff9fc0"], "parasol": ["Parasol", "8fd6f5"], "gamp": ["Gamp", "c3a8ff"]}},
	"long_tide": {"name": "The Long Tide", "biome": "reef", "likes": [],
		"nature": "Every spring it came to Pearlhaven to hear the bell. Then the bell stopped. It lay down on the open sea floor, east of the island, to wait; and the cold settled on it like snow.",
		"how": "Make friends with all three umbrels. They'll come and hold the warmth in. Then throw sparks at the cold on its back, where it lies thickest. There are five places.",
		"after": "It goes round the whole island now, and comes up to breathe. If you hear something very large being very happy, that's who it is.",
		"who": {"long_tide": ["The Long Tide", "8fb4ea"]}},
}

var met: Dictionary = {}        # id -> true, once seen close by
var friends: Dictionary = {}    # id -> where it is: "wild", "home", "with" or "at:x,y" (helping a machine)
var _spots: Dictionary = {}     # id -> [where it is found, its lantern (a wick's)]


func _ready() -> void:
	Factory.helper_left.connect(func(id: String): if friends.has(id): send(id, "home"))


## They come out once the first chapter is over.
func awake() -> bool:
	return StoryState.has_flag("chapter_1")


func everyone() -> Array[String]:
	var out: Array[String] = []
	for kind: String in KINDS:
		out.append_array(KINDS[kind].who.keys())
	return out


func kind_of(id: String) -> String:
	for kind: String in KINDS:
		if KINDS[kind].who.has(id):
			return kind
	return ""


func name_of(id: String) -> String:
	return KINDS[kind_of(id)].who[id][0]


func colour_of(id: String) -> Color:
	return Color(KINDS[kind_of(id)].who[id][1])


func is_friend(id: String) -> bool:
	return friends.has(id)


## The small ones that are friends already.
func small_friends() -> Array[String]:
	var out: Array[String] = []
	for id: String in friends:
		if not id in [BIG, TIDE]:
			out.append(id)
	return out


func meet(id: String) -> void:
	if not met.has(id):
		met[id] = true
		changed.emit()


## Something in the bag this one would like, or "".
func treat_for(id: String) -> String:
	for item: String in KINDS[kind_of(id)].likes:
		if int(Factory.totals.get(item, 0)) > 0:
			return item
	return ""


func soothe(id: String) -> void:
	if friends.has(id):
		return
	met[id] = true
	friends[id] = "wild"
	if id == BIG:
		StoryState.set_flag("grove_soothed")
		Factory.add_items("golden_sprout", 1)
		Factory.add_items("starshard", 2)
	elif id == TIDE:
		StoryState.set_flag("tide_soothed")
		Factory.add_items("moon_pearl", 3)
		Factory.add_items("golden_sprout", 1)
		Factory.add_items("starshard", 2)
	soothed_one.emit(id)
	changed.emit()


## Sends a friend somewhere. Only one goes along with her at a time; the one before it goes home.
func send(id: String, to: String) -> void:
	if not friends.has(id) or id in [BIG, TIDE]:
		return
	if to == "with":
		for other: String in friends:
			if friends[other] == "with":
				friends[other] = "home"
	var was: String = friends[id]
	friends[id] = to
	if was.begins_with("at:") and was != to:
		var cell := cell_of(was)
		if Factory.machines.get(cell, {}).get("helper", "") == id:
			Factory.set_helper(cell, "")
	changed.emit()


static func cell_of(place: String) -> Vector2i:
	var at := place.trim_prefix("at:").split(",")
	return Vector2i(at[0].to_int(), at[1].to_int())


## Puts a friend to a machine to lend a hand, or lets the one there go ("").
func help_at(cell: Vector2i, id: String) -> void:
	var before: String = Factory.machines[cell].get("helper", "")
	if before != "":
		friends[before] = "home"
	if id != "":
		send(id, "home")     # leaves whatever it was helping with
		friends[id] = "at:%d,%d" % [cell.x, cell.y]
	Factory.set_helper(cell, id)
	changed.emit()


func idle_friends() -> Array[String]:
	return small_friends().filter(func(id: String) -> bool: return not String(friends[id]).begins_with("at:"))


# ---- Where they are found ----

## Where nothing may grow: round a wick's lantern and round the Old Hush.
func keeps_clear(p: Vector2) -> bool:
	for spot: Array in spots().values():
		if spot[1] != Vector3.INF and p.distance_to(Vector2(spot[1].x, spot[1].z)) < 2.4:
			return true
	var big: Vector3 = spots()[BIG][0]
	return p.distance_to(Vector2(big.x, big.z)) < 5.0


func spots() -> Dictionary:
	if not _spots.is_empty():
		return _spots
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var c: Vector2 = Biomes.LIST.grove.center
	_spots[BIG] = [_level_place(rng, c, 38.0, 78.0, 5.0, 0.0), Vector3.INF]
	for id: String in KINDS.hushcap.who:
		_spots[id] = [_level_place(rng, c, 20.0, 88.0, 1.2, 17.0), Vector3.INF]
	for id: String in KINDS.wick.who:
		var lamp := _level_place(rng, c, 24.0, 84.0, 1.2, 15.0)
		_spots[id] = [_level_place(rng, Vector2(lamp.x, lamp.z), 16.0, 24.0, 1.2, 7.0), lamp]
	var angles := [0.55, 1.95, 3.5]
	for id: String in KINDS.umbrel.who:
		var p: Vector2 = Biomes.REEF + Vector2.from_angle(angles.pop_front()) * 72.0
		_spots[id] = [Vector3(p.x, Island.SEA_LEVEL - 1.9, p.y), Vector3.INF]
	_spots[TIDE] = [Vector3(Biomes.TIDE_BED.x, Island.height(Biomes.TIDE_BED.x, Biomes.TIDE_BED.y), Biomes.TIDE_BED.y), Vector3.INF]
	return _spots


## Fairly level ground between `near` and `far` of a middle, `room` to every side and `apart` from the others.
func _level_place(rng: RandomNumberGenerator, middle: Vector2, near: float, far: float, room: float, apart: float) -> Vector3:
	var best := Vector3.INF
	var flattest := INF
	for i in 500:
		var p := middle + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		var y := Island.height(p.x, p.y)
		if y < Island.SEA_LEVEL + 1.0 or Biomes.weights(p.x, p.y).get("grove", 0.0) < 0.8 or Biomes.river_distance(p.x, p.y) < 9.0 or Countryside.taken(p, 4.0 + room):
			continue
		var close := false
		for spot: Array in _spots.values():
			for q: Vector3 in spot:
				if q != Vector3.INF and Vector2(q.x, q.z).distance_to(p) < maxf(apart, 6.0 + room):
					close = true
		for q: Vector3 in Finds.spots().values():
			if Vector2(q.x, q.z).distance_to(p) < 4.0 + room:
				close = true
		if close:
			continue
		var bump := 0.0
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8.0) * room
			bump = maxf(bump, absf(Island.height(q.x, q.y) - y))
		if bump < flattest:
			flattest = bump
			best = Vector3(p.x, y, p.y)
		if bump < room * 0.16:
			break
	return best


func to_save() -> Dictionary:
	return {"met": met.keys(), "friends": friends.duplicate()}


func from_save(data: Dictionary) -> void:
	met = {}
	friends = {}
	for id: String in data.get("met", []):
		if kind_of(id) != "":
			met[id] = true
	for id: String in data.get("friends", {}):
		if kind_of(id) != "":
			friends[id] = str(data.friends[id])
			if friends[id].begins_with("at:") and Factory.machines.get(cell_of(friends[id]), {}).get("helper", "") != id:
				friends[id] = "home"
	changed.emit()
