class_name TideBells
extends Node3D
## The second of Pearlhaven's gardens, in the lagoon to the west. A shell breathes out a thread of light,
## and the current carries it in a straight line until it meets a bell; a bell sends it on the way its fin
## points. The witch strikes the bells round with her sparks. When the thread has been through all three
## lamps and reaches the anemone, that side of the lagoon wakes. Nothing runs out and nothing resets.

signal said(text: String)
signal bloomed

const MODELS := "res://assets/sites/%s.glb"
const PLACE := Biomes.BELLS
const STEP := 4.0
const WIDE := Vector2i(7, 5)
const WAYS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]   # N, E, S, W
const SOURCE := Vector2i(0, 0)          # the light leaves it going east
const GOAL := Vector2i(6, 4)
const LAMPS: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 3), Vector2i(5, 1)]
## Where the bells hang, and which way each points before anybody has touched it.
const BELLS := [[Vector2i(2, 0), 3], [Vector2i(2, 3), 0], [Vector2i(4, 3), 2], [Vector2i(4, 1), 3], [Vector2i(6, 1), 0], [Vector2i(0, 3), 1], [Vector2i(6, 3), 3]]
const HIGH := 1.75                      # how far off the floor the light goes
const PACE := 3.4
const MOTES := 150
const WAITING := Color("6f8fa6")
const LIT := Color("ffc93f")

var player: CharacterBody3D
var _heads: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _shine: Array[float] = [0.0, 0.0, 0.0]
var _flower: Node3D
var _petals: Array[Node3D] = []
var _open := 0.0
var _motes: MultiMeshInstance3D
var _path: Array[Vector3] = []
var _reached: Array[int] = []           # the lamps the light goes through as the bells hang now
var _home := false                      # whether it ends at the anemone
var _head := 0.0                        # how far along its way the light has got
var _t := 0.0


func _ready() -> void:
	var skin := Deep._shader(WhiteGarden.SKIN)
	var source := _stand("source_shell", SOURCE)
	source.rotation.y = PI / 2.0
	for i in LAMPS.size():
		var lamp := _stand("sea_lamp", LAMPS[i])
		for mi: MeshInstance3D in lamp.find_children("Paint", "MeshInstance3D", true, false):
			mi.material_override = skin
		_lamps.append(lamp)
	for i in BELLS.size():
		var post := _stand("tide_post", BELLS[i][0])
		var bell := ShopInteriors.furnish((load(MODELS % "tide_bell") as PackedScene).instantiate(), Transform3D(Basis(), Vector3(0, HIGH, 0)), 1, true)
		post.add_child(bell)
		_heads.append(bell)
		var body := StaticBody3D.new()
		body.collision_layer = 3
		body.set_meta("deep", "tide:%d" % i)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.3, 3.0, 1.3)
		shape.position.y = 1.5
		body.add_child(shape)
		post.add_child(body)
	_flower = _stand("anemone_foot", GOAL)
	for k in 9:
		var hinge := Node3D.new()
		hinge.rotation.y = k * TAU / 9.0
		hinge.position.y = 0.55
		_flower.add_child(hinge)
		var petal: Node3D = (load(MODELS % "anemone_petal") as PackedScene).instantiate()
		petal.position.z = 0.32
		hinge.add_child(petal)
		for mi: MeshInstance3D in petal.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = skin
			mi.set_instance_shader_parameter("tint", WhiteGarden.BONE)
		_petals.append(petal)
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = MultiMesh.new()
	_motes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var bead := SphereMesh.new()
	bead.radius = 0.13
	bead.height = 0.26
	bead.radial_segments = 8
	bead.rings = 4
	_motes.multimesh.mesh = bead
	_motes.multimesh.instance_count = MOTES
	var gleam := StandardMaterial3D.new()
	gleam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gleam.albedo_color = Color("ffd75e")
	gleam.emission_enabled = true
	gleam.emission = Color("ffb52e")
	gleam.emission_energy_multiplier = 0.9
	_motes.material_override = gleam
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	StoryState.changed.connect(_trace)
	_trace()


static func at(cell: Vector2i) -> Vector3:
	var p := PLACE + (Vector2(cell) - Vector2(WIDE - Vector2i.ONE) * 0.5) * STEP
	return Reef.on_ground(p)


func _stand(model: String, cell: Vector2i) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(), at(cell) + Vector3(0, -0.05, 0)), 1, true)
	add_child(node)
	return node


static func done() -> bool:
	return StoryState.has_flag("tide_bells")


## Which way a bell points now: 0..3 as WAYS. Its turns are kept as two flags.
static func facing(bell: int) -> int:
	return (int(BELLS[bell][1]) + (1 if StoryState.has_flag("tide_%d_a" % bell) else 0) + (2 if StoryState.has_flag("tide_%d_b" % bell) else 0)) % 4


static func turn(bell: int) -> void:
	var a := StoryState.has_flag("tide_%d_a" % bell)
	if a:
		StoryState.set_flag("tide_%d_b" % bell, not StoryState.has_flag("tide_%d_b" % bell))
	StoryState.set_flag("tide_%d_a" % bell, not a)


## The cells the light goes through as the bells hang now, first to last.
static func way() -> Array[Vector2i]:
	var out: Array[Vector2i] = [SOURCE]
	var going := 1
	var seen := {}
	var cell := SOURCE
	while true:
		cell += WAYS[going]
		if not Rect2i(Vector2i.ZERO, WIDE).has_point(cell) or seen.has([cell, going]):
			return out
		seen[[cell, going]] = true
		out.append(cell)
		if cell == GOAL:
			return out
		for i in BELLS.size():
			if BELLS[i][0] == cell:
				going = facing(i)
	return out


func _trace() -> void:
	var cells := way()
	_path.clear()
	_reached.clear()
	for cell in cells:
		_path.append(at(cell) + Vector3(0, HIGH, 0))
		if cell in LAMPS and not LAMPS.find(cell) in _reached:
			_reached.append(LAMPS.find(cell))
	_home = cells[-1] == GOAL
	if not _home and cells.size() > 0:   # it runs on a little and is lost in the open water
		var last := cells[-1]
		var before := cells[-2] if cells.size() > 1 else last - Vector2i(1, 0)
		var on := last - before
		for i in BELLS.size():
			if BELLS[i][0] == last:
				on = WAYS[facing(i)]
		_path.append(_path[-1] + Vector3(on.x, 0.15, on.y) * STEP * 0.8)


func hint(what: String) -> String:
	if done():
		return "It rings very softly, all by itself"
	return "E  Turn the bell   ·   or strike it with a spark (LMB)"


func use(what: String) -> void:
	if not done():
		_strike(what.get_slice(":", 1).to_int())


## A spark from anywhere will do.
func struck(what: String) -> void:
	if done():
		return
	await get_tree().create_timer(0.35).timeout
	_strike(what.get_slice(":", 1).to_int())


func _strike(bell: int) -> void:
	var where: Vector3 = _heads[bell].global_position
	Sound.at("ding", where, -5.0, 0.0, 60)
	player._light._burst(where, LIT, 14, 0.4, 1.4, Vector3(0, 0.4, 0), 0.08)
	turn(bell)
	_head = minf(_head, _along(where))
	if not done() and _home and _reached.size() == LAMPS.size():
		StoryState.set_flag("tide_bells")
		_finish()
	elif _home:
		said.emit("The light reaches the anemone, and it stirs. It has seen %d lamps of %d" % [_reached.size(), LAMPS.size()])


## Metres along the light's way to a place on it, or all of it.
func _along(where: Vector3) -> float:
	var sum := 0.0
	for i in _path.size() - 1:
		if Vector2(_path[i].x - where.x, _path[i].z - where.z).length() < 1.0:
			return sum
		sum += _path[i].distance_to(_path[i + 1])
	return sum


func _finish() -> void:
	await get_tree().create_timer(maxf(_long() - _head, 0.0) / (PACE * 2.0) + 0.6).timeout
	Factory.add_items("moon_pearl", 2)
	Factory.add_items("golden_sprout", 1)
	Sound.play("reward", -7.0)
	said.emit("It opens. The current goes round the whole lagoon again  ·  two Moon Pearls and a Golden Sprout")
	bloomed.emit()


func _long() -> float:
	var sum := 0.0
	for i in _path.size() - 1:
		sum += _path[i].distance_to(_path[i + 1])
	return sum


func _point(far: float) -> Vector3:
	for i in _path.size() - 1:
		var piece := _path[i].distance_to(_path[i + 1])
		if far <= piece:
			return _path[i].lerp(_path[i + 1], far / maxf(piece, 0.01))
		far -= piece
	return _path[-1]


func _process(delta: float) -> void:
	if not is_visible_in_tree() or player.global_position.distance_to(at(Vector2i(3, 2))) > 90.0:
		return
	_t += delta
	var long := _long()
	_head = minf(_head + delta * PACE * (2.0 if done() else 1.0), long)
	for i in MOTES:   # beads of light strung along the way, moving with the water
		var far := fposmod(i * long / MOTES + _t * PACE * 0.5, long)
		var size := 0.0 if far > _head else 0.55 + 0.45 * sin(i * 2.4 + _t * 2.0)
		if not _home:
			size *= clampf((long - far) / 3.0, 0.0, 1.0)
		var p := _point(far) + Vector3(sin(far * 1.9 + _t), cos(far * 1.4 + _t * 0.8), cos(far * 1.7 - _t)) * 0.11
		_motes.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.001)), p))
	for i in _heads.size():
		var target := PI - facing(i) * PI / 2.0     # models face +Z; WAYS begins at north
		_heads[i].rotation.y = lerp_angle(_heads[i].rotation.y, target, 1.0 - exp(-7.0 * delta))
	for i in _lamps.size():
		var lit := done() or (i in _reached and _along(at(LAMPS[i])) <= _head)
		_shine[i] = lerpf(_shine[i], 1.0 if lit else 0.0, 1.0 - exp(-4.0 * delta))
		for mi: MeshInstance3D in _lamps[i].find_children("Paint", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("tint", WAITING.lerp(LIT, _shine[i]))
			mi.set_instance_shader_parameter("shine", _shine[i] * 0.9)
	var full := 1.0 if done() and _head >= long - 0.1 else 0.28 if _home and _head >= long - 0.1 else 0.0
	_open = lerpf(_open, full, 1.0 - exp(-1.6 * delta))
	for k in _petals.size():
		_petals[k].rotation.x = lerpf(-0.10, 1.05, _open) + 0.05 * sin(_t * 1.2 + k)
		for mi: MeshInstance3D in _petals[k].find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("tint", WhiteGarden.BONE.lerp(Color("ff8fc0") if k % 2 else Color("b79cff"), _open))
			mi.set_instance_shader_parameter("shine", _open * 0.35)
