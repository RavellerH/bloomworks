class_name LongTide
extends Node3D
## The big one among the Gloomlings of the sea. It used to come to Pearlhaven every spring, for the bell;
## when the bell stopped it lay down to wait, and the cold settled on it. Sparks warm it, once three umbrels
## are there to hold the warmth in. From then on it swims round the island and comes up to breathe.
## Models from tools/blender/make_sites.py; forward is +Z.

signal said(text: String)
signal woke

const PLACE := Biomes.TIDE_BED
const YAW := 2.1
const COLD := [[0.95, 2.4], [-0.75, 0.6], [0.70, -1.4], [-1.05, 3.6], [-0.35, -3.0]]   # where the cold lies: how far round from its back, how far along
const HOLDS := 2.5               # how near a spark has to land
const ROUND := 505.0             # its way round the island, and how far that bends out past Pearlhaven
const BEND := 205.0
const PACE := 4.0
const BREATHER := 48.0           # seconds from one breath to the next
const LOW := -8.2
const HIGH := -3.0

var player: CharacterBody3D
var view: GloomlingView
var _g: Dictionary
var _frost: Array[Node3D] = []
var _left: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var _touch: StaticBody3D
var _warm := 0.0
var _joy := 0.0
var _turn := 0.0                 # how far round the island it has got
var _air := 0.0
var _off := false                # on its way
var _called := false
var _blink := 3.0
var _t := 0.0


func _ready() -> void:
	_g = GloomlingView.figure(Gloomlings.TIDE)
	add_child(_g.root)
	_touch = StaticBody3D.new()
	_touch.collision_layer = 3
	_touch.collision_mask = 0
	_touch.set_meta("deep", "longtide")
	for z: float in [4.3, 2.0, -0.4, -2.8, -5.0]:
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.95 if z < -4.0 else 1.45 if z < -2.0 or z > 4.0 else 1.9
		shape.position = Vector3(0, 1.75, z)
		_touch.add_child(shape)
	_g.root.add_child(_touch)
	for spot: Array in COLD:
		var ice := ShopInteriors.furnish((load("res://assets/sites/salt_crust.glb") as PackedScene).instantiate(), Transform3D(), 1, true)
		_g.root.add_child(ice)
		ice.position = _on_back(spot[0], spot[1])
		ice.rotation = Vector3(0, 0, -spot[0])
		_frost.append(ice)
	_lie()
	if Gloomlings.is_friend(Gloomlings.TIDE):
		_set_off(randf() * TAU)
	Gloomlings.changed.connect(_sort_out)
	_sort_out()


static func _on_back(a: float, z: float) -> Vector3:
	var r := 2.05 - 0.030 * pow(z - 1.4, 2.0)
	return Vector3(sin(a) * r * 1.08, 1.75 + cos(a) * r * 0.86, z)


func _lie() -> void:
	_off = false
	_warm = 0.0
	_left = [1.0, 1.0, 1.0, 1.0, 1.0]
	_touch.collision_layer = 3
	_g.root.global_transform = Transform3D(Basis(Vector3.UP, YAW), Vector3(PLACE.x, Island.height(PLACE.x, PLACE.y) - 0.15, PLACE.y))


func _set_off(from: float) -> void:
	_off = true
	_warm = 1.0
	_turn = from
	_air = randf_range(4.0, 20.0)
	_touch.collision_layer = 2


func _sort_out() -> void:
	var friend: bool = Gloomlings.is_friend(Gloomlings.TIDE)
	if _off and not friend:
		_lie()
	elif friend and not _off and _left.max() >= 1.0:   # from a save
		_set_off(randf() * TAU)
	visible = friend or Gloomlings.awake()
	_touch.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


static func way(a: float) -> Vector2:
	var past := angle_difference(a, Biomes.REEF.angle()) / 0.36
	return Vector2.from_angle(a) * (ROUND + BEND * exp(-past * past))


func hint() -> String:
	if _off:
		return "E  Lay a hand on the Long Tide"
	if Gloomlings.is_friend(Gloomlings.TIDE):
		return "It's waking up"
	var n := _company()
	if n < 3:
		return "It's as cold as the sea floor. Sparks help, but the warmth won't stay. Bring three umbrels to hold it in (%d of 3)" % n
	return "Throw sparks at the cold where it lies thickest (LMB)   ·   %d of %d" % [_left.count(0.0), COLD.size()]


func use() -> void:
	if _off:
		_joy = 1.6
		Sound.at("groan", _g.root.global_position, -2.0, 0.05, 60)
		player._light._burst(player.global_position + Vector3(0, 1.2, 0), Color("bfe8ff"), 16, 0.5, 1.2, Vector3(0, 0.8, 0), 0.09)
	elif not Gloomlings.is_friend(Gloomlings.TIDE):
		said.emit("You put both hands on it. Very far in, something is still going, slowly, like a tide")


static func _company() -> int:
	return Gloomlings.KINDS.umbrel.who.keys().filter(func(id: String) -> bool: return Gloomlings.is_friend(id)).size()


## A spark that lands on the cold. Without the umbrels round it, the cold closes over again.
func spark(point: Vector3) -> void:
	if not visible or Gloomlings.is_friend(Gloomlings.TIDE):
		return
	var best := -1
	var near := HOLDS
	for i in _frost.size():
		var d := _frost[i].global_position.distance_to(point)
		if _left[i] > 0.0 and d < near:
			near = d
			best = i
	if best < 0:
		return
	var at := _frost[best].global_position
	player._light._burst(at, Color("ffe3a0"), 26, 0.7, 1.8, Vector3(0, 0.9, 0), 0.1)
	if _company() < 3:
		_left[best] = 0.35
		Sound.at("squeak", at, -12.0, 0.1)
		said.emit("The cold draws back, and closes over again. Something has to hold the warmth in")
		return
	_left[best] = 0.0
	_joy = 0.6
	Sound.at("groan", at, -3.0, 0.03, 60)
	var warm := _left.count(0.0)
	if warm < COLD.size():
		said.emit("Warm there now  ·  %d of %d" % [warm, COLD.size()])
		return
	Gloomlings.soothe(Gloomlings.TIDE)
	Sound.play("wake", -8.0)
	said.emit("The Long Tide opens its eyes. It leaves you three Moon Pearls, a Golden Sprout and two Starshards")
	woke.emit()
	await get_tree().create_timer(5.0).timeout
	view.gather([])
	var from: Transform3D = _g.root.global_transform
	_set_off(PLACE.angle())
	_air = 9.0
	_g.root.global_transform = from


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var root: Node3D = _g.root
	var far: float = player.global_position.distance_to(root.global_position)
	if far > 420.0 and not _off:
		return
	var friend: bool = Gloomlings.is_friend(Gloomlings.TIDE)
	if far < 24.0:
		Gloomlings.meet(Gloomlings.TIDE)
	_joy = maxf(_joy - delta, 0.0)
	var part := 1.0 if friend else _left.count(0.0) / float(COLD.size())
	_warm = move_toward(_warm, part, delta * 0.35)
	GloomlingView.dress(root, Gloomlings.colour_of(Gloomlings.TIDE), 1.0 - _warm, 0.06 + 0.25 * minf(_joy, 1.0) if friend else 0.0)
	_blink -= delta
	if _blink < -0.18:
		_blink = randf_range(2.5, 7.0)
	var shut := (not friend and _warm < 0.9) or _blink < 0.0 or _joy > 0.4
	_g.open.visible = not shut
	_g.shut.visible = shut
	for i in _frost.size():
		if not friend and _left[i] > 0.0:
			_left[i] = move_toward(_left[i], 1.0, delta * 0.16)
		var size := lerpf(_frost[i].scale.x, _left[i] * 0.8 if not friend else 0.0, 1.0 - exp(-4.0 * delta))
		_frost[i].scale = Vector3.ONE * maxf(size, 0.01)
		_frost[i].visible = size > 0.02
	var slow := 0.0
	if _off:
		slow = clampf((16.0 - far) / 9.0, 0.0, 1.0)
		_swim(delta, slow)
	else:
		_g.body.scale = Vector3.ONE * (1.0 + 0.008 * sin(_t * 0.8))
		if not friend and far < 34.0 and int(_t / 8.0) != int((_t - delta) / 8.0):
			Sound.at("groan", root.global_position, -8.0, 0.05, 50)
		var close := far < 26.0 and _company() == 3 and not friend
		if close != _called and not friend:
			_called = close
			var seats := []
			for k in 3:
				seats.append(root.to_global(Vector3([-1.9, 2.0, 0.2][k], [4.6, 4.7, 5.1][k], [2.2, 0.2, -2.6][k])))
			view.gather(seats if close else [])
			if close:
				said.emit("The umbrels come from all over the lagoon, and open themselves above it")
	var beat := _t * (1.1 - 0.4 * slow)
	var strength := 1.0 if _off else 0.12 * _warm
	_g.tail.rotation.x = sin(beat) * 0.34 * strength
	for i in 2:
		_g.fins[i].rotation.z = (1.0 if i == 0 else -1.0) * (-0.30 + 0.26 * sin(beat * 0.6 + 0.6) * strength)


func _swim(delta: float, slow: float) -> void:
	var root: Node3D = _g.root
	var at := way(_turn)
	var pace := PACE * (1.0 - 0.65 * slow)
	_turn = wrapf(_turn + pace * delta / at.length(), -PI, PI)
	var next := way(_turn + 0.02)
	_air -= delta
	if _air < -9.0:
		_air = BREATHER
	var up := smoothstep(0.0, 4.0, -_air) * (1.0 - smoothstep(5.0, 9.0, -_air)) if _air < 0.0 else 0.0
	var goal := Vector3(at.x, lerpf(LOW, HIGH, up) + 0.25 * sin(_t * 0.5), at.y)
	var before := root.global_position
	if before.distance_to(goal) > 3.0 and before.distance_to(goal) < 120.0:   # leaving where it lay
		goal = before.move_toward(goal, delta * 6.0)
	root.global_position = goal
	var ahead := Vector2(next.x - goal.x, next.y - goal.z)
	root.rotation.y = lerp_angle(root.rotation.y, atan2(ahead.x, ahead.y), 1.0 - exp(-0.8 * delta))
	root.rotation.x = lerpf(root.rotation.x, clampf((before.y - goal.y) / maxf(delta, 0.001) * 0.16, -0.22, 0.22), 1.0 - exp(-1.5 * delta))
	if _air < -4.2 and _air + delta >= -4.2:
		var blow := root.to_global(Vector3(0, 3.6, 3.6))
		for k in 3:
			player._light._burst(blow + Vector3(0, 0.6 * k, 0), Color("eafaff"), 60, 1.0 + 0.8 * k, 5.5, Vector3(0, -3.0, 0), 0.42)
		Sound.at("splash", blow, 4.0, 0.1, 160)
		Sound.at("groan", blow, 0.0, 0.05, 160)
