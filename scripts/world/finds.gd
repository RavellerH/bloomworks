extends Node
## Starshards, Golden Sprouts and Moon Pearls: things that fell or grew here and there about the island
## and under its water, for whoever goes looking. Put to a machine, a shard makes it quicker and a sprout makes it give double (see
## Factory.set_charms). Pure data; finds_view.gd shows them.

signal changed

const SHARDS_EACH := 3      # in every biome, and one on each floating island
const SEED := 4207
## Pages of Moira's blue notebook: where they blew to. Whichever is found first is the first.
const PAGES := [Vector2(27.0, -106.4), Vector2(-10.6, -150.2), Vector2(-46.8, -121.6), Vector2(-107.4, -302.6), Vector2(-305.0, 267.4), Vector2(104.6, -164.6), Vector2(-21.4, -154.6)]
const PEARLS := {"lake": 5, "sea": 7}

var taken: Dictionary = {}          # id -> true
var _spots: Dictionary = {}         # id -> where it lies


## Everything there is to find: id -> its place. The id begins with what it is.
func spots() -> Dictionary:
	if not _spots.is_empty():
		return _spots
	var rng := RandomNumberGenerator.new()
	for biome: String in Biomes.LIST:
		for k in SHARDS_EACH + 1:
			rng.seed = hash("%s%d" % [biome, k]) + SEED
			var what := "starshard" if k < SHARDS_EACH else "golden_sprout"
			var at := _somewhere(biome, rng)
			if at != Vector3.INF:
				_spots["%s:%s:%d" % [what, biome, k]] = at
	for sky: String in SkyIslands.LIST:
		var isle: Dictionary = SkyIslands.LIST[sky]
		var p: Vector2 = isle.center + Vector2(-0.5, 0.62).normalized() * isle.radius * 0.62
		_spots["%s:%s:0" % ["golden_sprout" if isle.resource == "cloudcotton" else "starshard", sky]] = Vector3(p.x, SkyIslands.top(p.x, p.y), p.y)
	for water: String in PEARLS:
		for k: int in PEARLS[water]:
			rng.seed = hash("pearl%s%d" % [water, k]) + SEED
			var at := _underwater(water, k, rng)
			if at != Vector3.INF:
				_spots["moon_pearl:%s:%d" % [water, k]] = at
	for k in 5:   # what Marlow lost, washed into the houses of the drowned town
		var house: Array = Reef.HOUSES[[0, 2, 3, 5, 6][k]]
		var p: Vector2 = Biomes.DROWNED + Vector2.from_angle(house[1]) * (float(house[2]) + 0.5) + Vector2.from_angle(float(house[1]) + PI / 2.0) * (0.9 if k % 2 else -0.9)
		_spots["lost_goods:town:%d" % k] = Vector3(p.x, Island.height(p.x, p.y) + 0.10, p.y)
	for k in PAGES.size():
		_spots["diary_page:%d" % k] = Vector3(PAGES[k].x, Island.height(PAGES[k].x, PAGES[k].y), PAGES[k].y)
	for id: String in OldThings.ALL:      # last, so that nothing else has to move up for them
		var land: String = OldThings.ALL[id][2]
		rng.seed = hash("old" + id) + SEED
		var at := _somewhere(land, rng, true)
		if at != Vector3.INF:
			_spots[OldThings.PLACE % id] = at
	return _spots


## A level bit of the lake's bed or the sea's, well under; those in the sea lie all round the island.
func _underwater(water: String, k: int, rng: RandomNumberGenerator) -> Vector3:
	for i in 600:
		var p := Vector2.from_angle((k + rng.randf_range(0.15, 0.85)) * TAU / PEARLS.sea) * rng.randf_range(440.0, 458.0)
		if water == "lake":
			p = Vector2(Island.LAKE[0]) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 58.0
		var y := Island.height(p.x, p.y)
		if y > Island.SEA_LEVEL - 4.6 or absf(Island.height(p.x + 1.0, p.y) - y) > 0.4 or absf(Island.height(p.x, p.y + 1.0) - y) > 0.4:
			continue
		if p.distance_to(Secrets.ALL.lake.at) < 12.0 or Deep.ARCHES.any(func(a: Array) -> bool: return p.distance_to(a[0]) < 6.0) or p.distance_to(Deep.BOAT[0]) < 8.0:
			continue
		if _spots.keys().any(func(id: String) -> bool: return item_of(id) == "moon_pearl" and Vector2(_spots[id].x, _spots[id].z).distance_to(p) < 16.0):
			continue
		return Vector3(p.x, y, p.y)
	return Vector3.INF


## A quiet, level place in a biome, away from anything built and from what is already hidden near.
func _somewhere(biome: String, rng: RandomNumberGenerator, old := false) -> Vector3:
	var about: Dictionary = Biomes.LIST[biome]
	for i in 600:
		var p: Vector2 = about.center + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(about.radius) * 0.9
		var y := Island.height(p.x, p.y)
		if (p.length() > 405.0 and biome != "reef") or y < Island.SEA_LEVEL + 0.8 or Biomes.dominant(p.x, p.y) != biome or Biomes.river_distance(p.x, p.y) < 9.0:
			continue
		if Island.flat_distance(p.x, p.y) < 9.0 or Countryside.taken(p, 3.0):
			continue
		if absf(Island.height(p.x + 1.2, p.y) - y) > 0.55 or absf(Island.height(p.x, p.y + 1.2) - y) > 0.55:
			continue
		if _spots.keys().any(func(k: String) -> bool: return (old or item_of(k) != "old_thing") and Vector2(_spots[k].x, _spots[k].z).distance_to(p) < (24.0 if old else 45.0)):
			continue
		if Factory.source_nodes.keys().any(func(c: Vector2i) -> bool: return Factory.cell_to_world(c).distance_to(Vector3(p.x, 0, p.y)) < 6.0):
			continue
		return Vector3(p.x, y, p.y)
	return Vector3.INF


static func item_of(id: String) -> String:
	return id.get_slice(":", 0)


func count(item: String, only_taken := false) -> int:
	return (taken if only_taken else spots()).keys().filter(func(id: String) -> bool: return item_of(id) == item).size()


func take(id: String) -> bool:
	if taken.has(id) or not spots().has(id):
		return false
	taken[id] = true
	if item_of(id) == "diary_page":
		StoryState.set_flag("diary_%d" % count("diary_page", true))
	elif item_of(id) == "old_thing":
		for item: String in OldThings.page(id.get_slice(":", 1))[2] if not OldThings.page(id.get_slice(":", 1)).is_empty() else {}:
			Factory.add_items(item, int(OldThings.WHO[OldThings.ALL[id.get_slice(":", 1)][0]].gives[item]))
	else:
		Factory.add_items(item_of(id), 1)
	changed.emit()
	return true


func to_save() -> Dictionary:
	return {"taken": taken.keys()}


func from_save(data: Dictionary) -> void:
	taken = {}
	for id: String in data.get("taken", []):
		taken[id] = true
	changed.emit()
