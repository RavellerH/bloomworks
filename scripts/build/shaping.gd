class_name Shaping
extends RefCounted
## The lie of the land, where she has changed it: points a metre apart, and how high each is now. The ground
## in the town, on the roads, by the water and at every place a story needs stays as it is, and so does
## whatever something stands on.

const WAYS := ["level", "raise", "lower", "soften"]
const SIZES := [2.5, 4.0, 6.5]
const MOST := 8.0          # metres up or down from how it was
const EDGE := 0.7          # how far past its size a patch slopes off, for every metre of size
const STEP := 0.22
const SHORE := 0.9         # metres above the sea that stay as they are

static var heights := {}   # Vector2i -> how high it is now
static var _first := {}    # Vector2i -> how high it was
static var _kept: Array[Vector2] = []


## Why the land at `p` can't be shaped, or "".
static func why_not(p: Vector2) -> String:
	if Fields.at(Factory.world_to_cell(Vector3(p.x, 0, p.y))) >= 0:
		return "One of your fields is here"
	if Island.tier_distance(0, p.x, p.y) < 9.0:
		return "This ground belongs to the town"
	if Island.flat_distance(p.x, p.y) < 3.0:
		return "This is good level ground already"
	if Biomes.river_distance(p.x, p.y) < Biomes.RIVER_WIDTH + 5.0 or p.distance_to(Island.LAKE[0]) < Island.LAKE[1] + 4.0 or first(Vector2i(p.round())) < Island.SEA_LEVEL + SHORE:
		return "The water likes its banks the way they are"
	if Countryside.taken(p, 3.0) or p.length() > 415.0:
		return "Somebody looks after this ground"
	for spot in _spots():
		if p.distance_squared_to(spot) < 9.0:
			return "Something lives here. Best leave it be"
	var middle := Factory.world_to_cell(Vector3(p.x, 0, p.y))
	for x in range(-2, 3):
		for y in range(-2, 3):
			var w := Factory.cell_to_world(middle + Vector2i(x, y))
			if Factory.source_nodes.has(middle + Vector2i(x, y)) and p.distance_squared_to(Vector2(w.x, w.z)) < 9.0:
				return "Something lives here. Best leave it be"
	return ""


static func first(at: Vector2i) -> float:
	return _first[at] if _first.has(at) else Island.height(at.x, at.y)


## Everything that lies about on the ground. It has to be asked for while the ground is still as it was,
## since most of it looks for a level bit.
static func _spots() -> Array[Vector2]:
	if _kept.is_empty():
		for all: Dictionary in [Flowers.spots(), Finds.spots()]:
			for at: Vector3 in all.values():
				_kept.append(Vector2(at.x, at.z))
		for pair: Array in Gloomlings.spots().values():
			for at: Vector3 in pair:
				if at != Vector3.INF:
					_kept.append(Vector2(at.x, at.z))
		for echo: Dictionary in EchoSpots.ALL.values():
			_kept.append(Vector2(echo.at.x, echo.at.z))
	return _kept


## Whether something stands on the ground at `at`: a machine, a wall, a mill.
static func _stood_on(space: PhysicsDirectSpaceState3D, at: Vector2i, near := 1.3) -> bool:
	for off: Vector2 in [Vector2.ZERO, Vector2(near, 0), Vector2(-near, 0), Vector2(0, near), Vector2(0, -near)]:
		var y := Island.height(at.x + off.x, at.y + off.y)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x + off.x, y + 9.0, at.y + off.y), Vector3(at.x + off.x, y + 0.06, at.y + off.y), 3)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and not hit.collider is CharacterBody3D and not hit.collider is Terrain3D:
			return true
	return false


## The points a patch takes in: Vector2i -> how much of the change each gets (0..1), without those that stay.
static func patch(space: PhysicsDirectSpaceState3D, middle: Vector2, size: float, known: Dictionary) -> Dictionary:
	var out := {}
	var far := size * (1.0 + EDGE)
	for x in range(ceili(middle.x - far), floori(middle.x + far) + 1):
		for z in range(ceili(middle.y - far), floori(middle.y + far) + 1):
			var at := Vector2i(x, z)
			var share := 1.0 - smoothstep(size, far, middle.distance_to(at))
			if share <= 0.0:
				continue
			if not known.has(at):
				known[at] = why_not(at) == "" and not _stood_on(space, at)
			if known[at]:
				out[at] = share
	return out


## What `way` makes of a patch: Vector2i -> new height. `began` is how each point was when the stroke began,
## and `most` the largest share it has had since.
static func shaped(way: String, part: Dictionary, to: float, began: Dictionary, most: Dictionary) -> Dictionary:
	var out := {}
	for at: Vector2i in part:
		var now := Island.height(at.x, at.y)
		began.get_or_add(at, now)
		most[at] = maxf(most.get(at, 0.0), part[at])
		var h := now
		match way:
			"level": h = lerpf(began[at], to, most[at])
			"back": h = lerpf(began[at], first(at), most[at])
			"raise": h = now + STEP * part[at]
			"lower": h = now - STEP * part[at]
			"soften":
				var round_it := 0.0
				for off: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					round_it += Island.height(at.x + off.x, at.y + off.y) / 4.0
				h = lerpf(now, round_it, part[at] * 0.45)
		var was := first(at)
		h = clampf(h, maxf(was - MOST, Island.SEA_LEVEL + SHORE), was + MOST)
		if absf(h - now) > 0.004:
			out[at] = snappedf(h, 0.01)
	return out


## Puts the ground at these heights, and with it whatever grows there.
static func put(tree: SceneTree, new: Dictionary) -> void:
	if new.is_empty() or Island.data == null:
		return
	_spots()
	var growing := _growing(tree, new)
	for at: Vector2i in new:
		_first.get_or_add(at, Island.height(at.x, at.y))
		Island.data.set_height(Vector3(at.x, 0, at.y), new[at])
		if absf(new[at] - _first[at]) < 0.006:
			heights.erase(at)
		else:
			heights[at] = new[at]
	var regions := {}                          # only what is marked as edited is sent to the screen again
	for at: Vector2i in new:
		regions[Island.data.get_region_location(Vector3(at.x, 0, at.y))] = true
	for region: Vector2i in regions:
		Island.data.get_region(region).set_edited(true)
	Island.data.update_maps(Terrain3DRegion.TYPE_HEIGHT, false)
	for region: Vector2i in regions:
		Island.data.get_region(region).set_edited(false)
	for g: Array in growing:
		var by: float = Island.height(g[2].origin.x, g[2].origin.z) - g[3]
		if absf(by) < 0.001:
			continue
		g[2].origin.y += by
		var hidden: Dictionary = g[0].get_meta("hidden", {})
		if hidden.has(g[1]):
			hidden[g[1]] = g[2]
		else:
			g[0].multimesh.set_instance_transform(g[1], g[2])
	_underfoot(tree, new)
	if is_instance_valid(Drawn.view):
		Drawn.view.ground_moved(new)


## What grows on these points: [stand, which, where it is, how high the ground is there].
static func _growing(tree: SceneTree, new: Dictionary) -> Array:
	var out := []
	var box := Rect2(Vector2(new.keys()[0]), Vector2.ZERO)
	for at: Vector2i in new:
		box = box.expand(at)
	box = box.grow(1.0)
	for stand: MultiMeshInstance3D in tree.get_nodes_in_group("growing"):
		var bounds := stand.global_transform * stand.get_aabb()
		if not box.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
			continue
		var hidden: Dictionary = stand.get_meta("hidden", {})
		for i in stand.multimesh.instance_count:
			var t: Transform3D = hidden[i] if hidden.has(i) else stand.multimesh.get_instance_transform(i)
			var corner := Vector2i(floori(t.origin.x), floori(t.origin.z))
			if not (new.has(corner) or new.has(corner + Vector2i.RIGHT) or new.has(corner + Vector2i.DOWN) or new.has(corner + Vector2i.ONE)):
				continue
			var y := Island.height(t.origin.x, t.origin.z)
			if absf(t.origin.y - y) < 1.5:   # not what grows on an island over it
				out.append([stand, i, t, y])
	return out


## The same in the ground that is walked on. Rebuilding a whole region of it takes a third of a second;
## this takes one thousandth.
static func _underfoot(tree: SceneTree, new: Dictionary) -> void:
	var land: Terrain3D = tree.get_first_node_in_group("land")
	if land == null:
		return
	var body: RID = land.collision.get_rid()
	for k in PhysicsServer3D.body_get_shape_count(body):
		var place := PhysicsServer3D.body_get_shape_transform(body, k).affine_inverse()
		var shape := PhysicsServer3D.body_get_shape(body, k)
		var data := {}
		for at: Vector2i in new:
			var p := place * Vector3(at.x, 0, at.y)
			if absf(p.x) > 128.5 or absf(p.z) > 128.5:
				continue
			if data.is_empty():
				data = PhysicsServer3D.shape_get_data(shape)
			var wide := int(data.width)
			data.heights[(roundi(p.z) + wide / 2) * wide + roundi(p.x) + wide / 2] = new[at]
		if not data.is_empty():
			data.erase("min_height")
			data.erase("max_height")
			PhysicsServer3D.shape_set_data(shape, data)


## The land as it was in the beginning.
static func wipe(tree: SceneTree) -> void:
	var back := {}
	for at: Vector2i in heights:
		back[at] = _first[at]
	put(tree, back)
	heights.clear()
	_first.clear()


static func to_save() -> Array:
	var out := []
	for at: Vector2i in heights:
		out.append_array([at.x, at.y, heights[at]])
	return out


static func from_save(tree: SceneTree, data: Array) -> void:
	wipe(tree)
	var new := {}
	for i in range(0, data.size() - 2, 3):
		new[Vector2i(int(data[i]), int(data[i + 1]))] = float(data[i + 2])
	put(tree, new)
