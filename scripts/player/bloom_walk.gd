class_name BloomWalk
extends Node3D
## Flowers that come up where the witch steps, for as long as the spell lasts. They look about, and go
## again; but in the few places where the island is still tired they stay (WEARY).

signal woke(text: String)

const LASTS := 45.0
const STAYS := 14.0          # seconds a flower stands before it goes back
const STEP := 0.55
const MOST := 420
## Tired ground, that hasn't had a flower on it for years: [where, how far across].
const WEARY := {"old kiln": [Vector2(46, 40), 7.0], "cart track": [Vector2(-52, 62), 7.0], "burnt oak": [Vector2(-196, -214), 9.0], "dry well": [Vector2(-262, 44), 8.0],
	"quarry lip": [Vector2(150, -30), 8.0], "lost garden": [Vector2(112, 128), 8.0], "salt flat": [Vector2(-212, 152), 8.0], "windy hill": [Vector2(96, -196), 8.0]}
const TINTS := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ffffff"), Color("ffb37a"), Color("8fd3ff"), Color("ff7f9f")]

static var _mesh: ArrayMesh

var player: CharacterBody3D
var _left := LASTS
var _was := Vector3.INF
var _flowers: MultiMeshInstance3D
var _born := PackedFloat32Array()
var _next := 0
var _time := 0.0
var _mat: ShaderMaterial


static func plant() -> ArrayMesh:
	if _mesh == null:
		var kit := Foliage.new()
		kit._blobs.frequency = 1.6
		_mesh = kit._flower_mesh()
		kit.free()
	return _mesh


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = Shade.of(Foliage.SHADER.code.replace("void vertex() {", """uniform float now = 0.0;
void vertex() {
	float age = now - INSTANCE_CUSTOM.a * 1000.0;
	float grown = smoothstep(0.0, 0.7, age) * (1.0 + 0.45 * exp(-age * 2.5) * sin(age * 9.0)) * smoothstep(%f, %f, age);
	VERTEX *= max(grown, 0.0);""" % [STAYS, STAYS - 2.5]))
	_mat.set_shader_parameter("sway", 0.2)
	_mat.set_shader_parameter("tint_leaves", false)
	_mat.set_shader_parameter("flat_normals", true)
	_mat.set_shader_parameter("on_land", true)
	_mat.set_shader_parameter("glow", 0.22)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = plant()
	mm.instance_count = MOST
	for i in MOST:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(1, 1, 1, 0))
	_flowers = MultiMeshInstance3D.new()
	_flowers.multimesh = mm
	_flowers.material_override = _mat
	_flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flowers.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 2000, 8000))
	add_child(_flowers)
	_time = 1.0


func stop() -> void:
	_left = 0.0


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	_mat.set_shader_parameter("now", _time)
	if _left < -STAYS:
		queue_free()
		return
	if _left < 0.0 or player.flying or player.swimming or not player.is_on_floor():
		return
	var p := player.global_position
	if p.distance_to(_was) < STEP:
		return
	_was = p
	for i in 4:
		_sprout(p + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
	_waken(p)


func _sprout(at: Vector3) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 1.2, 0), 1, [player.get_rid()]))
	if hit.is_empty() or hit.normal.y < 0.7:
		return
	var mm := _flowers.multimesh
	mm.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.2)), hit.position))
	var c: Color = TINTS.pick_random()
	mm.set_instance_custom_data(_next, Color(c.r, c.g, c.b, _time / 1000.0))
	_next = (_next + 1) % MOST


## Ground that has been waiting for it.
func _waken(p: Vector3) -> void:
	for id: String in WEARY:
		if not StoryState.has_flag("weary:" + id) and Vector2(p.x, p.z).distance_to(WEARY[id][0]) < WEARY[id][1] and p.y < 200.0:
			StoryState.set_flag("weary:" + id)
			var done := WEARY.keys().filter(func(w: String) -> bool: return StoryState.has_flag("weary:" + w)).size()
			Sound.play("swell", -10.0)
			get_tree().call_group("weary", "bloom", id)
			woke.emit("The ground here had given up on flowers. It's changed its mind  ·  Tired places woken: %d of %d" % [done, WEARY.size()])
			if done == WEARY.size():
				Factory.add_items("moonbloom", 10)
