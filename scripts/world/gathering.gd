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
	"boat": {"name": "Boathouse", "biome": "lake", "sites": [[Vector2(-58.0, -21.8), -0.838], [Vector2(-152.2, 81.1), 2.496]], "half": Vector2(3.7, 3.2), "around": 12.0,
		"was": "There was a boathouse here once, and a jetty. The stones are still good",
		"goes": [
			{"do": "Put up the frame, and lay the jetty", "cost": {"plank": 24, "clay_brick": 6}, "done": "One can walk out over the water again. Next: the walls and the roof"},
			{"do": "Build the walls and the roof", "cost": {"plank": 20, "moon_glass": 4}, "done": "There's a roof on it. Next: boats, nets and lamps"},
			{"do": "Bring in the boats and the lamps", "cost": {"plank": 12, "cloud_thread": 8, "moon_potion": 2}, "done": "The Boathouse is open. People will come here now, and at the end of the jetty there's a boat for you, and a fishing rod"}],
		"open": "The Boathouse. The boat at the end of the jetty is for anyone"},
	"hut": {"name": "Fire Hut", "biome": "frost", "sites": [[Vector2(50.5, -236.0), -0.35]], "half": Vector2(3.2, 2.8), "around": 13.0,
		"was": "There was a hut here once, with a fire in front of it. The stones are still good",
		"goes": [
			{"do": "Lay the floor and the log walls", "cost": {"wood": 30, "clay_brick": 8}, "done": "The walls stand. Next: the roof, the door and the chimney"},
			{"do": "Put on the roof, the door and the chimney", "cost": {"plank": 20, "clay_brick": 10}, "done": "There's a roof on it. Next: a stove, places to sit, and the fire"},
			{"do": "Bring in the stove, and light the fire", "cost": {"wood": 16, "plank": 8, "moon_potion": 2}, "done": "The Fire Hut is open. People will come up here now, to work and to get warm"}],
		"open": "The Fire Hut. The fire's always lit"},
	"cap": {"name": "Mushroom House", "biome": "grove", "sites": [[Vector2(-174, -158), 0.95], [Vector2(-202, -91), 0.6]], "half": Vector2(3.3, 3.3), "around": 13.0,
		"was": "There was a round house here once, for the people who pick mushrooms at night. The stones are still good",
		"goes": [
			{"do": "Lay the floor and put up the posts", "cost": {"wood": 26, "stone": 10}, "done": "The frame is up. Next: the walls, and a roof like a mushroom's cap"},
			{"do": "Put up the walls and the roof", "cost": {"plank": 22, "moonpetal": 16}, "done": "There's a roof on it. Next: a stove, and logs for mushrooms to grow on"},
			{"do": "Bring in the stove and the mushroom logs", "cost": {"wood": 14, "glowcap": 12, "clay_brick": 6}, "done": "The Mushroom House is open. The pickers come out when it gets dark"}],
		"open": "The Mushroom House. The pickers come out when it gets dark"},
	"bridge": {"name": "Moss Bridge", "biome": "elder", "sites": [[Vector2(211, -139), -0.785], [Vector2(183, -166), -0.75]], "half": Vector2(1.6, 14.0), "around": 17.0,
		"was": "There was a bridge here once. Both ends of it are still standing",
		"goes": [
			{"do": "Put the stones of the arch back", "cost": {"stone": 36, "wood": 10}, "done": "The arch holds. Next: the sides, and the way over it"},
			{"do": "Build up the sides and pave the way over", "cost": {"stone": 30, "clay_brick": 10}, "done": "One can walk across. Next: lanterns, a bench and some ferns"},
			{"do": "Hang the lanterns and plant the ferns", "cost": {"wood": 12, "elder_sap": 2, "moonpetal": 10}, "done": "The Moss Bridge is open. It's the short way to the Elder Tree"}],
		"open": "The Moss Bridge. It's the short way to the Elder Tree"},
	"salt": {"name": "Salt Hut", "biome": "coast", "sites": [[Vector2(-375.5, 151), -PI / 2.0], [Vector2(-352, 168), -PI / 2.0]], "half": Vector2(2.7, 2.7), "around": 16.0,
		"was": "They made salt here once, out of the sea and the sun. The stones are still good",
		"goes": [
			{"do": "Lay the floor and put up the frame", "cost": {"plank": 20, "stone": 12}, "done": "The frame stands. Next: the walls and the roof"},
			{"do": "Build the walls and the roof", "cost": {"plank": 24, "moon_glass": 4}, "done": "There's a roof on it. Next: the windmill, and pans for the sea to dry in"},
			{"do": "Set up the windmill and fill the pans", "cost": {"wood": 20, "sea_salt": 12, "cloud_thread": 6}, "done": "The Salt Hut is open. People will come here now, to rake salt and to look at the sea"}],
		"open": "The Salt Hut. The sea goes in at one end, and comes out as salt at the other"},
	"glass": {"name": "Glass Workshop", "biome": "desert", "sites": [[Vector2(-355, 82), -0.785], [Vector2(-392, -14), -1.03]], "half": Vector2(3.2, 3.3), "around": 16.0,
		"was": "They made glass here once, out of the sand and a hot fire. The stones are still good",
		"goes": [
			{"do": "Lay the floor and put up the mud walls", "cost": {"clay_brick": 24, "wood": 14}, "done": "The walls stand. Next: the roof, and a dome with coloured glass in it"},
			{"do": "Put on the roof and the dome", "cost": {"clay_brick": 14, "plank": 14, "moon_glass": 6}, "done": "There's a roof on it. Next: the oven, the awning, and glass to hang in the sun"},
			{"do": "Light the oven and hang up the glass", "cost": {"quartz": 24, "moon_glass": 8, "cloud_thread": 6}, "done": "The Glass Workshop is open. People will come here now, to blow glass. There's a pipe on the porch for you"}],
		"open": "The Glass Workshop. Stand behind the screen when the sun's out"},
	"reed": {"name": "Reed House", "biome": "marsh", "sites": [[Vector2(-21.3, 200.0), -1.309], [Vector2(-52.7, 151.6), 1.904]], "half": Vector2(4.6, 5.4), "around": 15.0, "level": Island.SEA_LEVEL + ReedHouse.OVER,
		"was": "The people who cut the reeds lived here once, out over the water. Some of the posts are still good",
		"goes": [
			{"do": "Set new posts, and lay the floor and the way to it", "cost": {"wood": 26, "plank": 20}, "done": "One can walk out to it again. Next: walls of reed, and a thatched roof"},
			{"do": "Put up the reed walls and thatch the roof", "cost": {"wood": 16, "plank": 10, "moon_glass": 4}, "done": "There's a roof on it. Next: a stove, lamps, and a raft"},
			{"do": "Bring in the stove, and build the raft", "cost": {"wood": 18, "bog_peat": 10, "cloud_thread": 6}, "done": "The Reed House is open. People will come here now, to cut reeds. The raft goes over to the other bank by itself"}],
		"open": "The Reed House. The raft goes over to the other bank by itself"},
	"weave": {"name": "Weaving Hall", "biome": "bamboo", "sites": [[Vector2(297, 265), 0.39], [Vector2(273, 286), 0.79]], "half": Vector2(4.6, 2.9), "around": 16.0,
		"was": "They wove baskets and lanterns here once, out of bamboo. The stones are still good",
		"goes": [
			{"do": "Lay the floor and put up the canes", "cost": {"bamboo": 24, "stone": 12}, "done": "The frame stands. Next: mats for walls, and a roof of split canes"},
			{"do": "Hang the mats and put on the roof", "cost": {"bamboo": 30, "plank": 10}, "done": "There's a roof on it. Next: shelves, chimes, and a line for lanterns"},
			{"do": "Furnish it, and hang up the chimes", "cost": {"bamboo": 16, "cloud_thread": 8, "moon_potion": 2}, "done": "The Weaving Hall is open. People will come here now, to weave. There's a stand in it for you, and a line for your lanterns"}],
		"open": "The Weaving Hall. Walk through under the chimes"},
	"kiln": {"name": "Charcoal Kiln", "biome": "ember", "sites": [[Vector2(-172.2, -206.3), 0.78]], "half": Vector2(4.6, 3.7), "around": 14.0,
		"was": "Somebody made charcoal here once, in a kiln of bricks. The lowest ones are still standing",
		"goes": [
			{"do": "Lay the floor and the first bricks of the dome", "cost": {"clay_brick": 24, "stone": 16}, "done": "Half a dome, and posts for a roof. Next: the top of it, the chimney and the slates"},
			{"do": "Close the dome and put on the roof", "cost": {"clay_brick": 20, "plank": 14}, "done": "The kiln's closed. Next: an iron door, firewood, and the first fire"},
			{"do": "Hang the iron door, and light it", "cost": {"wood": 20, "starmetal_ingot": 1, "moon_potion": 2}, "done": "The Charcoal Kiln is burning. One or two people will come here now, to look after it"}],
		"open": "The Charcoal Kiln. The bricks are warm to lean on"},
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
	if ALL[id].has("level"):
		return Transform3D(turn, Vector3(where[0].x, ALL[id].level, where[0].y))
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
	if what.ends_with(".rod"):
		return "E  Take a rod, and fish from here"
	if what.ends_with(".cup"):
		return "E  Have a cup of petal tea"
	if what.ends_with(".cocoa"):
		return "E  Have some hot cocoa"
	if what.ends_with(".soup"):
		return "E  Have a bowl of mushroom soup"
	if what.ends_with(".stick"):
		return "E  Drop a stick in the river. Whose comes out first, on the other side?"
	if what.ends_with(".rake"):
		return "E  Lift the rake, and draw it through the salt"
	if what.ends_with(".blow"):
		return "E  Blow a piece of glass, and hang it in the tree"
	if what.ends_with(".mint"):
		return "E  Have a glass of cold mint tea"
	if what.ends_with(".raft"):
		return "E  Sit down on the raft   ·   it goes across by itself"
	if what.ends_with(".cut"):
		return "E  Lift the sickle, and let it cut a bundle of reeds"
	if what.ends_with(".door"):
		return "E  Look into the kiln"
	if what.ends_with(".draw"):
		return "E  Let the charcoal draw something"
	if what.ends_with(".potato"):
		return "E  Take a potato out of the ashes"
	if what.ends_with(".lantern"):
		return "E  Weave a lantern, and hang it on the line outside"
	if what.ends_with(".rice"):
		return "E  Have a rice cake in a bamboo leaf"
	if what.ends_with(".cake"):
		return "E  Have a honey cake"
	if what.ends_with(".bun"):
		return "E  Have a warm bun with butter and sea salt"
	var k := step(id)
	if k == DONE:
		return ALL[id].open
	var go: Dictionary = ALL[id].goes[k]
	var short := Factory.missing(go.cost)
	return "%sE  %s:  %s%s" % [ALL[id].was + "\n" if k == 0 else "", go.do, listed(go.cost), "" if short.is_empty() else "\nYou still need %s" % listed(short)]


static func listed(cost: Dictionary) -> String:
	return ", ".join(cost.keys().map(func(item: String) -> String: return "%d %s" % [cost[item], Factory.ITEMS[item].name]))


static var _legs := {}               # house -> how far it is from each of its corners to each other one, all told


## The next point on the shortest way from p to t round the `things` that stand there, by the corners `turns`.
static func around(id: String, p: Vector2, t: Vector2, things: Array, turns: Array) -> Vector2:
	if _open(p, t, things):
		return t
	if not _legs.has(id):
		_legs[id] = _lay(things, turns)
	var legs: Array = _legs[id]
	var best := t
	var least := INF
	var ends := turns.map(func(c: Vector2) -> float: return c.distance_to(t) if _open(c, t, things) else INF)
	for i in turns.size():
		var from := p.distance_to(turns[i])
		if from < 0.06 or not _open(p, turns[i], things):
			continue
		for j in turns.size():
			var long: float = from + legs[i][j] + ends[j]
			if long < least:
				least = long
				best = turns[i]
	return best


static func _lay(things: Array, turns: Array) -> Array:
	var legs := turns.map(func(a: Vector2) -> Array: return turns.map(func(b: Vector2) -> float: return a.distance_to(b) if _open(a, b, things) else INF))
	for k in turns.size():
		for i in turns.size():
			for j in turns.size():
				legs[i][j] = minf(legs[i][j], legs[i][k] + legs[k][j])
	return legs


static func _open(a: Vector2, b: Vector2, things: Array) -> bool:
	for r: Rect2 in things:
		var from := 0.0
		var to := 1.0
		for axis in 2:
			var d := b[axis] - a[axis]
			var lo := r.position[axis] - a[axis]
			var hi := r.end[axis] - a[axis]
			if absf(d) < 0.0001:
				if lo > 0.0 or hi < 0.0:
					to = -1.0
				continue
			from = maxf(from, minf(lo / d, hi / d))
			to = minf(to, maxf(lo / d, hi / d))
		if from < to:
			return false
	return true
