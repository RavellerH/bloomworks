class_name DarkForest
extends Node3D
## The third of Pearlhaven's gardens, in the lagoon to the north: a wood of kelp so thick that the day
## doesn't reach the floor. Three small lights got lost in it. Each has a nature of its own (one goes after
## sparks, one is shy, one wants a light that stays lit), and each belongs over a crystal of its own colour.
## Every one that comes home takes a third of the dark away.

signal said(text: String)
signal bloomed

const PLACE := Biomes.FOREST
const REACH := 17.0
const HOMES := [Vector2(-6.5, 3.0), Vector2(6.0, 4.5), Vector2(0.5, -8.0)]
## Who they are: [colour, where it starts, its name for the hints].
const GLIMS := [[Color("ffc93f"), Vector2(7.5, -5.0), "gold"], [Color("ff6fa0"), Vector2(-9.0, -5.5), "rose"], [Color("4fb0ff"), Vector2(-1.0, 10.5), "blue"]]
const DIM := Color("5f7488")
const KELP := 150

var player: CharacterBody3D
var _fish: Array[Node3D] = []
var _at: Array[Vector3] = []
var _go: Array[Vector3] = []
var _keen: Array[float] = [0.0, 0.0, 0.0]
var _yaw: Array[float] = [0.0, 0.0, 0.0]
var _lights: Array[OmniLight3D] = []
var _crystals: Array[Node3D] = []
var _shine: Array[float] = [0.0, 0.0, 0.0]
var _kelp: MultiMeshInstance3D
var _glow := 0.0
var _lantern: Node3D
var _t := 0.0


func _ready() -> void:
	var skin := Deep._shader(WhiteGarden.SKIN)
	for i in GLIMS.size():
		var home := Reef.on_ground(PLACE + HOMES[i])
		var crystal := ShopInteriors.furnish((load("res://assets/sites/sea_lamp.glb") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, i * 2.0), home + Vector3(0, -0.05, 0)), 1, true)
		add_child(crystal)
		for mi: MeshInstance3D in crystal.find_children("Paint", "MeshInstance3D", true, false):
			mi.material_override = skin
		_touch(crystal, "glimhome:%d" % i, Vector3(1.4, 2.4, 1.4), Vector3(0, 1.2, 0), 3)
		_crystals.append(crystal)
		var fish: Node3D = (load("res://assets/sites/fish_round.glb") as PackedScene).instantiate()
		fish.scale = Vector3.ONE * 1.7
		add_child(fish)
		for mi: MeshInstance3D in fish.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = skin
			mi.set_instance_shader_parameter("tint", GLIMS[i][0])
			mi.set_instance_shader_parameter("shine", 1.1)
		_touch(fish, "glim:%d" % i, Vector3(0.7, 0.7, 0.7), Vector3.ZERO, 2)
		var light := OmniLight3D.new()
		light.light_color = GLIMS[i][0]
		light.omni_range = 7.5
		light.light_energy = 5.0
		light.shadow_enabled = false
		fish.add_child(light)
		_lights.append(light)
		_fish.append(fish)
		_at.append(_start(i))
		_go.append(Vector3.INF)
	_plant()
	_lantern = Node3D.new()
	var bulb := MeshInstance3D.new()
	bulb.mesh = SphereMesh.new()
	bulb.mesh.radius = 0.10
	bulb.mesh.height = 0.22
	bulb.material_override = Palette.toon(Color("ffe3a0"), 1.0, true)
	_lantern.add_child(bulb)
	var beam := OmniLight3D.new()
	beam.light_color = Color("ffd99a")
	beam.omni_range = 13.0
	beam.light_energy = 6.0
	_lantern.add_child(beam)
	_lantern.visible = false
	add_child(_lantern)


func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var stands: Array[Transform3D] = []
	for i in 2000:
		if stands.size() == KELP:
			break
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (REACH + 2.0)
		if HOMES.any(func(h: Vector2) -> bool: return p.distance_to(h) < 2.4) or p.length() < 2.0:
			continue
		var at := Reef.on_ground(PLACE + p)
		var size := minf(rng.randf_range(1.15, 1.6), (Island.SEA_LEVEL - at.y - 0.6) / 4.3)
		stands.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.5, 1.0, 1.5) * size), at))
	var scene: Node = (load("res://assets/sites/kelp.glb") as PackedScene).instantiate()
	_kelp = MultiMeshInstance3D.new()
	_kelp.multimesh = MultiMesh.new()
	_kelp.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_kelp.multimesh.use_colors = true
	_kelp.multimesh.mesh = (scene.find_child("Paint") as MeshInstance3D).mesh
	scene.free()
	_kelp.multimesh.instance_count = stands.size()
	for i in stands.size():
		_kelp.multimesh.set_instance_transform(i, stands[i])
		_kelp.multimesh.set_instance_color(i, Color.WHITE.darkened(rng.randf() * 0.3))
	_kelp.material_override = Deep._shader(Deep.PLANT_SKIN)
	_kelp.material_override.set_shader_parameter("bend", 0.030)
	add_child(_kelp)


func _touch(on: Node3D, what: String, size: Vector3, at: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.set_meta("deep", what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)


static func _start(i: int) -> Vector3:
	return Reef.on_ground(PLACE + GLIMS[i][1]) + Vector3(0, 1.8, 0)


static func home(i: int) -> bool:
	return StoryState.has_flag("glim_%d" % i)


static func done() -> bool:
	return home(0) and home(1) and home(2)


## How dark it is at a place, 0..1: thick in the middle, and less with everyone who is home.
static func dark(eye: Vector3) -> float:
	var left := 3 - int(home(0)) - int(home(1)) - int(home(2))
	return smoothstep(REACH + 7.0, REACH - 2.0, Vector2(eye.x, eye.z).distance_to(PLACE)) * left / 3.0


static func has_lantern() -> bool:
	return int(Factory.totals.get("glowing_lantern", 0)) > 0


func hint(what: String) -> String:
	var i := what.get_slice(":", 1).to_int()
	if what.begins_with("glimhome"):
		return "Lit again, and humming" if home(i) else "A crystal gone out. There's a trace of %s left in it" % GLIMS[i][2]
	if home(i):
		return "Home"
	match i:
		0:
			return "It turns after every spark you throw (LMB)"
		1:
			return "It bolts when anybody comes close. It might mind a spark less, from further off"
	return "It has seen your lantern, and comes along" if has_lantern() else "It looks past your sparks, for a light that stays lit"


## A spark somewhere: gold comes to it, and so does rose if the witch keeps her distance.
func spark(point: Vector3) -> void:
	for i in 2:
		if home(i) or _at[i].distance_to(point) > 18.0:
			continue
		if i == 1 and player.global_position.distance_to(_at[i]) < 5.5:
			continue
		_go[i] = Vector3(point.x, clampf(point.y, _floor(point) + 0.8, Island.SEA_LEVEL - 1.2), point.z)
		_keen[i] = 5.5


func _floor(p: Vector3) -> float:
	return Island.height(p.x, p.z)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var middle := Vector3(PLACE.x, player.global_position.y, PLACE.y)
	var near := player.global_position.distance_to(middle) < 70.0
	var gloom := dark(player.global_position)
	_lantern.visible = near and has_lantern() and dark(player.global_position) > 0.08
	if not near:
		return
	_t += delta
	if _lantern.visible:
		var hand: Vector3 = player.global_position + player._model.global_basis * Vector3(0.55, 1.25, -0.35) + Vector3(0, sin(_t * 1.6) * 0.06, 0)
		_lantern.global_position = _lantern.global_position.lerp(hand, 1.0 - exp(-7.0 * delta))
	(_lantern.get_child(1) as OmniLight3D).light_energy = 6.0 + 12.0 * gloom
	for i in _fish.size():
		_move(i, delta)
		_lights[i].light_energy = 2.5 + 20.0 * gloom
		for mi: MeshInstance3D in _fish[i].find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("shine", 0.9 + 6.0 * gloom)
		_shine[i] = lerpf(_shine[i], 1.0 if home(i) else 0.0, 1.0 - exp(-2.0 * delta))
		for mi: MeshInstance3D in _crystals[i].find_children("Paint", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("tint", DIM.lerp(GLIMS[i][0], 0.22 + 0.78 * _shine[i]))
			mi.set_instance_shader_parameter("shine", _shine[i] * 0.9 + gloom * (0.5 + 3.0 * _shine[i]))
	_glow = lerpf(_glow, 1.0 if done() else 0.0, 1.0 - exp(-0.6 * delta))


func _move(i: int, delta: float) -> void:
	var nest: Vector3 = _crystals[i].global_position + Vector3(0, 2.7, 0)
	var speed := 0.0
	var to := _at[i]
	if home(i):
		to = nest + Vector3(cos(_t * 0.7 + i) * 0.9, sin(_t * 1.1) * 0.15, sin(_t * 0.7 + i) * 0.9)
		speed = 2.4
	else:
		var gap := _at[i].distance_to(player.global_position + Vector3(0, 1.0, 0))
		_keen[i] = maxf(_keen[i] - delta, 0.0)
		if i == 1 and gap < 4.0:   # shy: away from her, and round by the edge of the wood
			var off := _at[i] - player.global_position
			off.y = 0.0
			_go[i] = _at[i] + off.normalized() * 6.0
			_keen[i] = 1.2
		elif i == 2 and has_lantern() and gap < 9.0:
			var toward := (player.global_position + Vector3(0, 1.3, 0) - _at[i])
			_go[i] = _at[i] + toward.normalized() * maxf(toward.length() - 1.9, 0.0)
			_keen[i] = 0.3
		if _keen[i] > 0.0 and _go[i] != Vector3.INF:
			to = _go[i]
			speed = 5.2 if i == 1 and gap < 5.0 else 3.4
		else:
			to = _at[i] + Vector3(cos(_t * 0.8 + i * 2.0), sin(_t * 0.9 + i) * 0.35, sin(_t * 0.8 + i * 2.0)) * 0.8
			speed = 0.8
		var from := Vector2(to.x, to.z) - PLACE     # never out of the wood
		from = from.limit_length(REACH - 2.0)
		to = Vector3(PLACE.x + from.x, clampf(to.y, _floor(to) + 0.8, Island.SEA_LEVEL - 1.2), PLACE.y + from.y)
	var step := (to - _at[i]).limit_length(speed * delta)
	_at[i] += step
	if step.length() > 0.001:
		_yaw[i] = lerp_angle(_yaw[i], atan2(step.x, step.z), 1.0 - exp(-6.0 * delta))
	_fish[i].global_position = _at[i]
	_fish[i].rotation = Vector3(0, _yaw[i] + sin(_t * 9.0) * 0.12, 0)
	if not home(i) and Vector2(_at[i].x - nest.x, _at[i].z - nest.z).length() < 2.5:
		_settle(i)


func _settle(i: int) -> void:
	StoryState.set_flag("glim_%d" % i)
	Sound.play("found", -9.0, 0.9 + 0.1 * i)
	player._light._burst(_crystals[i].global_position + Vector3(0, 2.0, 0), GLIMS[i][0], 28, 0.5, 1.8, Vector3(0, 0.6, 0), 0.10)
	if not done():
		said.emit("Home, and the crystal takes up its colour. The wood lets a little more of the day in")
		return
	Factory.add_items("moon_pearl", 2)
	Factory.add_items("aether_dust", 2)
	Sound.play("reward", -7.0)
	said.emit("All three are home, and you can see the way out from anywhere  ·  two Moon Pearls and two Aether Dust")
	bloomed.emit()
