class_name Travellers
extends Node3D
## What's made out in the biomes gets to Moonwell on foot: somebody walks, and a cart that pulls itself comes along
## behind. Where they are follows from the clock, so nothing is worked out for whoever is out of sight. She can sit down
## on the back of the cart and ride along. The ways are in RoadLines (made by tools/bake_roads.gd).

const PACE := 1.35
const LEAVES := 7.6
const LAST := 20.4             # nobody sets out for home who can't be there by then
const STAYS := 1.2             # hours at the gate
const SEEN := 120.0
const BEHIND := 2.05           # metres from whoever walks to the middle of the cart
const ASIDE := 1.0             # everybody keeps to the right
const TO_TOWN := ["“%s for Moonwell! The cart pulls itself. I only come along for the walk”", "“You can sit on the back, if you're going our way. It doesn't mind”", "“It's a long way, but it's a nice long way”"]
const TO_HOME := ["“Everything's sold. Now for the quiet half of the day”", "“Going home. The cart knows the way better than I do”", "“There's room on the back, now that it's empty”"]

var main: Node
var trips := {}                # id -> Trip
var _look := 0.0
var _day := -1
var _built := -1
var _bridge: RiverBridge
var _shut := {}                # what of hers stands where, by cells of four metres


static func pace_of_day() -> float:
	return Town.SECONDS_PER_HOUR * Town.DAYS[Settings.values.day_span] * PACE


## Where somebody from there is at that time: [metres from their own gate, 1 to town, -1 going home, 0 at the south gate],
## or [] when nobody's on the road. A long way takes them one day there and the next one back.
static func due(id: String, long: float, day: int, hour: float) -> Array:
	var turn := Gathering.ALL.keys().find(id)
	var from := LEAVES + 0.23 * turn
	var takes := long / pace_of_day()
	var there := from + takes
	var same := there + STAYS + takes < LAST
	if (day + turn) % 2 == 0:
		if hour < from:
			return []
		if hour < there:
			return [(hour - from) / takes * long, 1.0]
		if hour < there + STAYS:
			return [long, 0.0]
		if same and hour < there + STAYS + takes:
			return [long - (hour - there - STAYS) / takes * long, -1.0]
	elif not same and hour >= from and hour < there:
		return [long - (hour - from) / takes * long, -1.0]
	return []


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.6
		_look_round()
	for trip: Trip in trips.values():
		trip.go(delta)


func _look_round() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _day != Town.day() or _built != _many():
		_day = Town.day()
		_survey()
	var stay: bool = Festival.today() or Festival.is_open()
	for id: String in Gathering.ALL:
		var key := "%s:%d" % [id, Gathering.site(id)]
		var way: Curve2D = line(key) if Gathering.opened(id) and not stay else null
		var now := due(id, way.get_baked_length(), _day, Town.hour()) if way else []
		var near := false
		if not now.is_empty():
			var p := way.sample_baked(now[0])
			near = cam.global_position.distance_to(Vector3(p.x, RiverBridge.height(p), p.y)) < SEEN and _clear(key, way)
		if near and not trips.has(id):
			var trip := Trip.new()
			trip.main = main
			trip.id = id
			trip.way = way
			trip.along = now[0]
			trip.bound = now[1]
			trip.others = trips
			add_child(trip)
			trips[id] = trip
		elif trips.has(id) and not trips[id].aboard and (now.is_empty() or trips[id].cart.global_position.distance_to(cam.global_position) > SEEN + 25.0):
			trips[id].queue_free()
			trips.erase(id)


static var _lines := {}


static func line(key: String) -> Curve2D:
	if _lines.has(key) or not RoadLines.ALL.has(key):
		return _lines.get(key)
	var points: Array = RoadLines.ALL[key]
	var way := Curve2D.new()
	way.bake_interval = 0.5
	for i in points.size():
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var bend := (after - before).normalized() * minf(minf(points[i].distance_to(before), points[i].distance_to(after)) * 0.33, 3.0)
		way.add_point(points[i], -bend, bend)
	_lines[key] = way
	return way


static var _worn := {}


## Whether a road goes by within `near` metres: nothing small grows there.
static func trodden(p: Vector2, near: float) -> bool:
	if _worn.is_empty():
		for key: String in RoadLines.ALL:
			for q: Vector2 in line(key).get_baked_points():
				_worn.get_or_add(Vector2i((q / 4.0).round()), []).append(q)
	var at := Vector2i((p / 4.0).round())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for q: Vector2 in _worn.get(at + Vector2i(x, y), []):
				if q.distance_to(p) < near:
					return true
	return false


## What she has built, so that nobody walks through it: on those days they stay at home.
func _survey() -> void:
	_built = _many()
	_shut.clear()
	_open.clear()
	for cell: Vector2i in Factory.machines:
		_mark(Factory.cell_to_world(cell))
	for thing: Dictionary in Decor.items.values():
		_mark(thing.pos)
	for piece: String in Structures.pieces:
		_mark(Structures.piece_transform(piece, 0).origin)


	var free := true
	for cell: Vector2i in _shut:                   # whoever built by the river before there was a bridge keeps what's theirs
		free = free and not RiverBridge.keeps(Vector2(cell) * 4.0)
	if free and _bridge == null:
		_bridge = RiverBridge.new()
		add_child(_bridge)
	elif not free and _bridge != null:
		_bridge.queue_free()
		_bridge = null


func _many() -> int:
	return Factory.machines.size() + Decor.items.size() + Structures.pieces.size()


func _mark(p: Vector3) -> void:
	_shut[Vector2i(roundi(p.x / 4.0), roundi(p.z / 4.0))] = true


var _open := {}


func _clear(key: String, way: Curve2D) -> bool:
	if not _open.has(key):
		var free := true
		var s := 0.0
		while s < way.get_baked_length() and free:
			var p := way.sample_baked(s)
			free = not _shut.has(Vector2i(roundi(p.x / 4.0), roundi(p.y / 4.0)))
			s += 1.5
		_open[key] = free
	return _open[key]


func hint(id: String) -> String:
	return trips[id].hint() if trips.has(id) else ""


func use(id: String) -> void:
	if trips.has(id):
		trips[id].use()


## A cart of oak with a seat across the back, and wheels that have been told to turn. Its front is -Z.
static func cart_body() -> MeshInstance3D:
	var out := []
	for k in 6:                                                                      # the floor
		TeaHouse._put(out, Vector3(0.155, 0.045, 1.84), TeaHouse.PINE.darkened(0.06 * (k % 3)), Vector3(-0.40 + k * 0.16, 0.56, 0.05))
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.07, 0.10, 1.90), TeaHouse.OAK, Vector3(s * 0.36, 0.49, 0.05))
		for k in 2:                                                                  # side boards, leaning out a little
			TeaHouse._block(out, Vector3(0.035, 0.125, 1.32), TeaHouse.PINE.darkened(0.05 + 0.07 * k), Transform3D(Basis(Vector3.BACK, -s * 0.10), Vector3(s * (0.485 + 0.014 * k), 0.655 + 0.14 * k, -0.20)))
		for z: float in [-0.82, -0.20, 0.42]:
			TeaHouse._block(out, Vector3(0.05, 0.36, 0.055), TeaHouse.OAK, Transform3D(Basis(Vector3.BACK, -s * 0.10), Vector3(s * 0.525, 0.70, z)))
	for k in 2:
		TeaHouse._put(out, Vector3(0.98, 0.125, 0.035), TeaHouse.PINE.darkened(0.1 * k), Vector3(0, 0.655 + 0.14 * k, -0.86))
	TeaHouse._put(out, Vector3(1.04, 0.05, 0.36), TeaHouse.OAK, Vector3(0, 0.73, 0.82))      # the seat
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.06, 0.14, 0.30), TeaHouse.OAK, Vector3(s * 0.42, 0.64, 0.82))
	for z: float in [-0.60, 0.52]:                                                   # axles
		TeaHouse._put(out, Vector3(1.10, 0.07, 0.07), TeaHouse.OAK.darkened(0.2), Vector3(0, 0.36, z))
		for s: float in [-1.0, 1.0]:
			TeaHouse._put(out, Vector3(0.06, 0.12, 0.09), TeaHouse.OAK, Vector3(s * 0.36, 0.42, z))
	TeaHouse._beam(out, Vector3(-0.47, 0.60, -0.90), Vector3(-0.47, 1.62, -0.90), 0.045, 0.045, TeaHouse.OAK)
	TeaHouse._beam(out, Vector3(-0.47, 1.60, -0.92), Vector3(-0.47, 1.60, -0.62), 0.035, 0.035, TeaHouse.OAK)
	return GatheringView._joined(out)


static func cushion() -> ArrayMesh:
	var st := Happenings._begun()
	TownKit.ball(st, Vector3(0, 0.785, 0.82), Vector3(0.30, 0.045, 0.155), Color("8c6fb0"), 18)
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.60, 0.52]:
			TownKit.ring(st, Vector3(s * 0.575, 0.36, z), 0.055, 0.016, Vector3.RIGHT, Color("d9b36a"), 14)
	return st.commit()


## An iron tyre round oak, twelve spokes, and a ring of light in the hub: that's what does the pulling.
static func wheel() -> ArrayMesh:
	var st := Happenings._begun()
	TownKit.ring(st, Vector3.ZERO, 0.33, 0.026, Vector3.RIGHT, Color("8a6243"), 28)
	TownKit.ring(st, Vector3.ZERO, 0.352, 0.012, Vector3.RIGHT, Color("4d4a4f"), 28)
	for k in 12:
		var a := TAU * k / 12.0
		TownKit.tube(st, Vector3(0, cos(a), sin(a)) * 0.06, Vector3(0, cos(a), sin(a)) * 0.32, 0.017, 0.013, Color("a3764f"), 6)
	TownKit.tube(st, Vector3(-0.055, 0, 0), Vector3(0.055, 0, 0), 0.075, 0.075, Color("8a6243"), 14)
	TownKit.kind(st, TownKit.GLOW)
	for s: float in [-1.0, 1.0]:
		TownKit.ring(st, Vector3(s * 0.057, 0, 0), 0.045, 0.006, Vector3.RIGHT, Color("ffd98f"), 16)
	return st.commit()


## Whoever walks ahead. Where to is worked out by the trip.
class Walker extends "res://scripts/town/townsfolk.gd":
	var speed := 0.0

	func _physics_process(_delta: float) -> void:
		if speed > 0.25:
			_play(&"ual/Walk")
			_anim.speed_scale = _step * speed / _pace
		else:
			_play(&"ual/Idle")


class Trip extends Node3D:
	var main: Node
	var id := ""
	var way: Curve2D
	var along := 0.0
	var bound := 1.0               # 1 to town, -1 home, 0 waiting at the gate
	var others := {}
	var aboard := false
	var cart: StaticBody3D
	var walker: Walker
	var _late := 0.0               # metres behind the clock, from having stopped for somebody
	var _speed := 0.0
	var _aside := 1.0
	var _wheels: Array[MeshInstance3D] = []
	var _goods: Node3D
	var _firm: CollisionShape3D
	var _lamp: OmniLight3D
	var _said := false
	var _was := 0.0

	func _ready() -> void:
		walker = Walker.new()
		walker.seed_value = LaneView._seed(41000 + 700 * Gathering.ALL.keys().find(id), "a")
		walker.own_hours = true
		walker.top_level = true
		walker.spots = [[Vector3.ZERO, Vector3.BACK, "idle"]]
		add_child(walker)
		cart = StaticBody3D.new()
		cart.collision_layer = 2
		cart.collision_mask = 0
		cart.top_level = true
		cart.set_meta("story", "road:" + id)
		var touch := CollisionShape3D.new()
		touch.shape = BoxShape3D.new()
		touch.shape.size = Vector3(1.3, 1.1, 2.1)
		touch.position.y = 0.6
		cart.add_child(touch)
		add_child(cart)
		var solid := AnimatableBody3D.new()
		solid.sync_to_physics = false
		solid.collision_mask = 0
		_firm = CollisionShape3D.new()
		_firm.shape = BoxShape3D.new()
		_firm.shape.size = Vector3(1.05, 0.85, 1.95)
		_firm.position.y = 0.45
		solid.add_child(_firm)
		cart.add_child(solid)
		var body := Travellers.cart_body()
		body.visibility_range_end = 130.0
		cart.add_child(body)
		var paint: Material = TownGrowth._material(TownKit.PAINT)
		GatheringView._thing(cart, Travellers.cushion(), paint, Vector3.ZERO, 60.0)
		var round := Travellers.wheel()
		for s: float in [-1.0, 1.0]:
			for z: float in [-0.60, 0.52]:
				_wheels.append(GatheringView._thing(cart, round, paint, Vector3(s * 0.58, 0.364, z), 90.0))
		var lantern := ShopInteriors.lantern(Vector3(-0.47, 1.58, -0.64), 0.42)
		cart.add_child(lantern)
		_lamp = MushroomHouse.glim(Vector3(-0.47, 1.25, -0.64), 6.0, 0.0)
		cart.add_child(_lamp)
		_goods = Node3D.new()
		_goods.position = Vector3(0, 0.585, -0.28)
		cart.add_child(_goods)
		var gift: Array = GatheringView.HOUSES[id].gift()
		for k in 2:
			var heap := Node3D.new()
			heap.position = Vector3(0, 0, -0.27 + k * 0.52)
			heap.rotation.y = PI * k
			heap.scale = Vector3.ONE * 0.92
			_goods.add_child(heap)
			heap.add_child(GatheringView._joined(gift[0]))
			GatheringView._thing(heap, gift[1], paint, Vector3.ZERO, 60.0)
			if id == "glass":
				GatheringView._thing(heap, GlassHouse.wares(), GlassHouse.clear_glass(), Vector3.ZERO, 60.0)
			if id == "weave":
				for j in 3:
					WeaveHall.hung(heap, j, 0.10, 45.0).position = Vector3((j - 1) * 0.27, 0.29, 0)
		_place(1.0, true)

	func hint() -> String:
		if aboard:
			return ""
		if bound < 0.0:
			return "E  Sit on the cart   ·   it's going back to the %s" % Gathering.ALL[id].name
		return "E  Sit on the cart   ·   %s" % ("it's going to Moonwell" if bound > 0.0 else "it goes home in a while")

	func use() -> void:
		if aboard:
			return
		aboard = true
		_firm.disabled = true
		var player: CharacterBody3D = main.player
		player.rest("sit", _seat(), _faces(), cart.to_global(Vector3(0, 0.87, 0.80)))
		player.hold(cart)
		Sound.at("mount", cart.global_position, -12.0)
		main.build.say("Off we go. Walk away whenever you like")

	func _seat() -> Vector3:
		return cart.to_global(Vector3(0, 0.26, 0.86))

	func _faces() -> float:
		return cart.global_rotation.y + PI

	func _spot(s: float, aside: float) -> Vector3:
		var long := way.get_baked_length()
		var at := clampf(s, 0.0, long)
		var p := way.sample_baked(at)
		var ahead := (way.sample_baked(minf(at + 0.6, long)) - way.sample_baked(maxf(at - 0.6, 0.0))).normalized()
		p += ahead * (s - at) + ahead.orthogonal() * -aside
		return Vector3(p.x, RiverBridge.height(p), p.y)

	func go(delta: float) -> void:
		var now := Travellers.due(id, way.get_baked_length(), Town.day(), Town.hour())
		if now.is_empty() and not aboard:
			return
		if not now.is_empty() and now[1] != bound:
			bound = now[1]
			_late = 0.0
			_said = false
		var want: float = along if now.is_empty() else now[0] - _late * bound
		if _blocked():
			_speed = move_toward(_speed, 0.0, 4.0 * delta)
			_late += PACE * delta * Town.pace
		else:
			var off := (want - along) * bound
			if absf(off) > 7.0:
				along = want
				off = 0.0
				_place(1.0, true)
			_speed = move_toward(_speed, 0.0 if bound == 0.0 or now.is_empty() else clampf(PACE + off * 0.35, 0.0, PACE * 1.35), 2.0 * delta)
		along = clampf(along + _speed * bound * delta, 0.0, way.get_baked_length())
		_place(delta, false)
		_goods.visible = bound >= 0.0
		_lamp.light_energy = 0.9 * maxf(smoothstep(17.6, 19.0, Town.hour()), smoothstep(7.0, 6.0, Town.hour()))
		for one: MeshInstance3D in _wheels:
			one.rotate_x(-_was / 0.364)
		_talk()
		_carry()

	func _place(delta: float, at_once: bool) -> void:
		var way_on := bound if bound != 0.0 else 1.0
		_aside = way_on if at_once else move_toward(_aside, way_on, 0.6 * delta)
		var here := _spot(along, ASIDE * _aside)
		var next := _spot(along + 0.8 * way_on, ASIDE * _aside)
		walker.global_position = here
		walker.speed = _speed
		walker._face((next - here).slide(Vector3.UP))
		var mid := _spot(along - BEHIND * way_on, ASIDE * _aside)
		var front := _spot(along - (BEHIND - 0.6) * way_on, ASIDE * _aside)
		var back := _spot(along - (BEHIND + 0.55) * way_on, ASIDE * _aside)
		mid.y = (front.y + back.y) * 0.5
		var turned := Basis.looking_at((front - back).normalized())
		var old := cart.global_transform
		cart.global_transform = Transform3D(turned, mid) if at_once else Transform3D(old.basis.orthonormalized().slerp(turned, 1.0 - exp(-3.0 * delta)), old.origin.lerp(mid, 1.0 - exp(-6.0 * delta)))
		_was = 0.0 if at_once else (cart.global_position - old.origin).dot(-cart.global_basis.z)

	## Somebody is standing in the way, or another cart is just ahead.
	func _blocked() -> bool:
		if bound == 0.0:
			return false
		var ahead := -cart.global_basis.z
		var me := walker.global_position
		if not aboard:
			var to: Vector3 = main.player.global_position - me
			var beside := absf(to.dot(cart.global_basis.x))
			if absf(to.y) < 1.6 and beside < 0.9 and to.dot(ahead) > -0.2 and to.dot(ahead) < 1.7:
				return true
		for other: Trip in others.values():
			if other != self and other.bound == bound:
				var to := other.cart.global_position - me
				if to.length() < 3.4 and to.dot(ahead) > 0.0:
					return true
		return false

	func _talk() -> void:
		if _said or bound == 0.0 or main.player.global_position.distance_to(walker.global_position) > 5.0:
			return
		_said = true
		var lines: Array = TO_TOWN if bound > 0.0 else TO_HOME
		var line: String = lines[(Town.day() + Gathering.ALL.keys().find(id)) % lines.size()]
		main.build.say(line % GatheringView.HOUSES[id].TOWN.get_slice("\n", 0) if "%s" in line else line)

	func _carry() -> void:
		if not aboard:
			return
		var player: CharacterBody3D = main.player
		if player.resting == "":
			aboard = false
			player.hold(null)
			_firm.set_deferred("disabled", false)
			return
		var was: float = player._model.rotation.y
		player.global_position = _seat()
		player._model.rotation.y = _faces()
		player._yaw.rotation.y += wrapf(_faces() - was, -PI, PI)
