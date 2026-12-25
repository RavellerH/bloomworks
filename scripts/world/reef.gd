class_name Reef
extends Node3D
## Pearlhaven: the hut, the pier and the palms on the island in the south-west, and the town that went under
## beside it. The ground is Biomes.reef_height; its coral and fish are Deep's. Models from tools/blender/make_sites.py.

signal said(text: String)

const MODELS := "res://assets/sites/%s.glb"
const SEEN := 420.0
const SEA := Island.SEA_LEVEL
const HUT := 0.18            # which way from the middle of the island, as an angle, the hut and the pier lie
const TOWN := Biomes.DROWNED
## The houses of the drowned town: [model, way round the square, how far out].
const HOUSES := [["a", 0.2, 14.5], ["b", 1.0, 15.0], ["a", 1.75, 15.5], ["b", 3.05, 14.5], ["a", 3.8, 15.0], ["b", 4.55, 14.0], ["a", 5.45, 15.5]]
const HALL := 2.4            # the Pearl Hall stands at the head of the square, against the reef

var player: CharacterBody3D
var gate: SaltGate
var _lamps: Array[OmniLight3D] = []
var _timer := 0.0


func _ready() -> void:
	_beach()
	_palms()
	_town()


static func on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, Island.height(p.x, p.y), p.y)


## The way out from the middle of the island until the ground is only `y` high.
static func shore(angle: float, y: float) -> Vector2:
	var d := 20.0
	while d < 60.0 and Island.height(Biomes.REEF.x + cos(angle) * d, Biomes.REEF.y + sin(angle) * d) > y:
		d += 0.25
	return Biomes.REEF + Vector2.from_angle(angle) * d


func _stand(model: String, at: Transform3D) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), at, 1, true)
	add_child(node)
	return node


func _solid(on: Node3D, size: Vector3, at: Vector3, tilt := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	body.rotation.x = tilt
	on.add_child(body)
	return body


func _drum(on: Node3D, radius: float, tall: float, y: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = radius
	shape.shape.height = tall
	body.add_child(shape)
	body.position.y = y + tall / 2.0
	on.add_child(body)
	return body


## Models face +Z; this turns one so that it looks along `way`.
static func _facing(way: Vector2) -> Basis:
	return Basis(Vector3.UP, atan2(way.x, way.y))


func _beach() -> void:
	var out := Vector2.from_angle(HUT)
	var foot := shore(HUT, 0.25)
	var pier := _stand("pier", Transform3D(_facing(out), Vector3(foot.x, 0.35, foot.y)))
	_solid(pier, Vector3(1.9, 0.12, 13.2), Vector3(0, -0.07, 6.5))
	_solid(pier, Vector3(1.9, 0.12, 2.4), Vector3(0, -0.32, -1.1), 0.24)
	var home := shore(HUT + 0.24, 1.7) - out * 2.5
	var hut := _stand("beach_hut", Transform3D(_facing(out), on_ground(home) + Vector3(0, -0.15, 0)))
	_solid(hut, Vector3(4.5, 0.2, 4.7), Vector3(0, 0.80, 0.52))
	_solid(hut, Vector3(1.3, 0.1, 2.8), Vector3(0, 0.42, 4.22), 0.34)
	_solid(hut, Vector3(4.2, 2.4, 0.25), Vector3(0, 2.1, -1.70))
	for s: float in [-1.0, 1.0]:
		_solid(hut, Vector3(0.25, 2.4, 2.7), Vector3(s * 2.0, 2.1, -0.45))
		_solid(hut, Vector3(1.4, 2.4, 0.25), Vector3(s * 1.4, 2.1, 0.90))
	for k in 4:
		_stand("shell_lamp", Transform3D(_facing(out), on_ground(foot.lerp(Biomes.REEF, 0.10 + 0.16 * k) + out.orthogonal() * (1.7 if k % 2 else -1.7))))


func _palms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var stands: Array[Transform3D] = []
	var pier := shore(HUT, 0.25)
	for i in 900:
		if stands.size() >= 34:
			break
		var p := Biomes.REEF + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(9.0, 44.0)
		var y := Island.height(p.x, p.y)
		if y < 0.5 or y > 6.5 or p.distance_to(pier) < 9.0 or p.distance_to(pier.lerp(Biomes.REEF, 0.3)) < 9.0:
			continue
		if stands.any(func(t: Transform3D) -> bool: return Vector2(t.origin.x, t.origin.z).distance_to(p) < 3.6):
			continue
		var lean := (p - Biomes.REEF).angle() + rng.randf_range(-0.7, 0.7)   # out over the water, as they do
		stands.append(Transform3D(Basis(Vector3.UP, -lean) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.02)).scaled(Vector3.ONE * rng.randf_range(0.85, 1.35)), Vector3(p.x, y - 0.15, p.y)))
	var scene: Node = (load(MODELS % "palm") as PackedScene).instantiate()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = (scene.find_child("Paint") as MeshInstance3D).mesh
	scene.free()
	mm.instance_count = stands.size()
	for i in stands.size():
		mm.set_instance_transform(i, stands[i])
		mm.set_instance_color(i, Color.WHITE.darkened(rng.randf() * 0.12))
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = 0.22
		shape.shape.height = 4.0
		shape.position.y = 2.0
		body.add_child(shape)
		body.position = stands[i].origin
		add_child(body)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Deep._shader(Deep.PLANT_SKIN)
	node.material_override.set_shader_parameter("bend", 0.0022)
	node.layers = 1
	add_child(node)


func _town() -> void:
	var middle := on_ground(TOWN)
	_stand("drowned_square", Transform3D(Basis(), middle + Vector3(0, 0.05, 0)))
	var tower := _stand("bell_tower", Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.045), middle + Vector3(0, -0.3, 0)))
	_drum(tower, 1.85, 13.3, 0.0)
	_drum(tower, 2.25, 0.35, 13.55)
	var bell := _drum(tower, 0.55, 0.9, 14.3)
	bell.collision_layer = 3
	bell.set_meta("deep", "bell")
	for plan: Array in HOUSES:
		var way := Vector2.from_angle(plan[1])
		var p: Vector2 = TOWN + way * float(plan[2])
		var house := _stand("drowned_house_" + plan[0], Transform3D(_facing(-way) * Basis(Vector3.BACK, 0.02 * sin(plan[1] * 7.0)), on_ground(p) + Vector3(0, -0.05, 0)))
		var w := 6.0 if plan[0] == "a" else 4.6
		var d := 5.0 if plan[0] == "a" else 4.6
		var tall := 3.4 if plan[0] == "a" else 4.9
		_solid(house, Vector3(w, tall, 0.35), Vector3(0, tall / 2.0, -d / 2.0))
		for s: float in [-1.0, 1.0]:
			_solid(house, Vector3(0.35, tall, d), Vector3(s * w / 2.0, tall / 2.0, 0))
			_solid(house, Vector3(w * 0.37, tall, 0.35), Vector3(s * w * 0.315, tall / 2.0, d / 2.0))
	var head := Vector2.from_angle(HALL)
	var hall := _stand("pearl_hall", Transform3D(_facing(-head), on_ground(TOWN + head * 17.5)))
	_drum(hall, 5.0, 0.45, 5.6)
	_drum(hall, 4.9, 0.5, 0.0)
	gate = SaltGate.new()
	gate.player = player
	gate.said.connect(func(text: String): said.emit(text))
	hall.add_child(gate)
	for k in 6:
		var p: Vector2 = TOWN + Vector2.from_angle(0.6 + k * TAU / 6.0) * 8.8
		_stand("shell_lamp", Transform3D(_facing((TOWN - p).normalized()) * Basis(Vector3.BACK, 0.12 * sin(k * 2.3)), on_ground(p)))
		var light := OmniLight3D.new()
		light.light_color = Color("ffd98a")
		light.omni_range = 9.0
		light.light_energy = 0.0
		light.position = on_ground(p) + Vector3(0, 1.7, 0)
		add_child(light)
		_lamps.append(light)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	var cam := get_viewport().get_camera_3d()
	for k in _lamps.size():   # the street lights, one after another, once the hall is warm
		_lamps[k].light_energy = move_toward(_lamps[k].light_energy, 7.0 if SeaCauldron.done() and (k == 0 or _lamps[k - 1].light_energy > 2.0) else 0.0, 2.4)
	if cam:
		visible = Vector2(cam.global_position.x, cam.global_position.z).distance_to(Biomes.REEF) < SEEN
	if not StoryState.has_flag("reef_found") and Vector2(player.global_position.x, player.global_position.z).distance_to(Biomes.REEF) < 88.0:
		StoryState.set_flag("reef_found")
		said.emit("Pearlhaven. All the coral has gone white")


func ring() -> void:
	StoryState.set_flag("bell_rung")
	Sound.at("sea_bell", on_ground(TOWN) + Vector3(0, 14.5, 0), 3.0, 0.02, 400)
	player._light._burst(on_ground(TOWN) + Vector3(0, 14.6, 0), Color("ffe3a0"), 16, 0.5, 1.6, Vector3(0, -0.6, 0), 0.08)
	if SeaCauldron.done():
		get_tree().create_timer(2.2).timeout.connect(func(): Sound.play("hand_bell", -20.0, 0.84))
		said.emit("It carries a long way over the water. And after a moment, very small, Moonwell rings back")
		return
	said.emit("It carries a long way over the water. Nobody answers yet")
