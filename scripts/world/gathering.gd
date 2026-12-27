class_name Gathering
extends RefCounted
## Places out in the biomes that somebody once came to: only their stones are left. She puts one up again in three
## goes, with what they ask for, and from then on people come there to work and to sit down (drawn by GatheringView).
## All of it is StoryState flags: "place:tea:1" (the frame stands), ":2" (walls and roof), ":3" (open).

const DONE := 3
const ALL := {
	"tea": {"name": "Tea House", "biome": "fields", "sites": [[Vector2(320, 90), -1.66], [Vector2(330, 116), -1.75]], "half": Vector2(5.4, 5.2), "around": 14.0,
		"was": "There was a tea house here once. The stones are still good",
		"goes": [
			{"do": "Put up the frame", "cost": {"plank": 16, "clay_brick": 8}, "done": "The frame stands. Next: the walls and the roof"},
			{"do": "Build the walls and the roof", "cost": {"plank": 20, "moon_glass": 6}, "done": "There's a roof on it. Next: tables, a stove, and something to pick"},
			{"do": "Furnish it, and plant the rows", "cost": {"blossom": 20, "glass_jar": 6, "moon_potion": 2}, "done": "The Tea House is open. People will come here now, to pick petals and to sit down"}],
		"open": "The Tea House. Open while there's light"},
}


static func step(id: String) -> int:
	for k in range(DONE, 0, -1):
		if StoryState.has_flag("place:%s:%d" % [id, k]):
			return k
	return 0


static func opened(id: String) -> bool:
	return step(id) == DONE


## Where it is: the first of its sites that nothing of hers stands on. Once it's begun, it stays where it is.
static func site(id: String) -> int:
	if step(id) > 0:
		return 1 if StoryState.has_flag("place:%s:other" % id) else 0
	for k in ALL[id].sites.size():
		if not taken(id, k):
			return k
	return -1


static func at(id: String, k: int) -> Transform3D:
	var where: Array = ALL[id].sites[k]
	var turn := Basis(Vector3.UP, where[1])
	var half: Vector2 = ALL[id].half
	var top := -INF
	for i in 7:
		for j in 7:
			var p := turn * Vector3((i / 3.0 - 1.0) * half.x, 0, (j / 3.0 - 1.0) * half.y)
			top = maxf(top, Island.height(where[0].x + p.x, where[0].y + p.z))
	return Transform3D(turn, Vector3(where[0].x, top + 0.28, where[0].y))


## Whether she has built something there herself.
static func taken(id: String, k: int) -> bool:
	var mid: Vector2 = ALL[id].sites[k][0]
	var far: float = ALL[id].around - 2.0
	var on := func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_to(mid) < far
	for cell: Vector2i in Factory.machines:
		if on.call(Factory.cell_to_world(cell)):
			return true
	for thing: Dictionary in Decor.items.values():
		if on.call(thing.pos):
			return true
	for key: String in Structures.pieces:
		if on.call(Structures.piece_transform(key, 0).origin):
			return true
	return false


## Nothing big grows where one may stand some day.
static func keeps(p: Vector2, margin := 0.0) -> bool:
	for place: Dictionary in ALL.values():
		for where: Array in place.sites:
			if p.distance_to(where[0]) < place.around + margin:
				return true
	return false


static func hint(what: String) -> String:
	var id := what.get_slice(".", 0)
	if what.ends_with(".cup"):
		return "E  Have a cup of petal tea"
	var k := step(id)
	if k == DONE:
		return ALL[id].open
	var go: Dictionary = ALL[id].goes[k]
	var short := Factory.missing(go.cost)
	return "%sE  %s:  %s%s" % [ALL[id].was + "\n" if k == 0 else "", go.do, listed(go.cost), "" if short.is_empty() else "\nYou still need %s" % listed(short)]


static func listed(cost: Dictionary) -> String:
	return ", ".join(cost.keys().map(func(item: String) -> String: return "%d %s" % [cost[item], Factory.ITEMS[item].name]))
