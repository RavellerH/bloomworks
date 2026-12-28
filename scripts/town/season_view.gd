class_name SeasonView
extends Node3D
## Dresses the town for the season: something by every door, wreaths on the plaza's lamp posts, what
## lies on the ground, and the colour of the cherry trees. It changes over at midnight, so that hardly
## anybody sees the ladders. Models from tools/blender/season_sites.py.

signal turned(kind: String)

const MODELS := "res://assets/sites/%s.glb"
const DOOR := {"lantern": "season_lantern", "bloom": "season_bloom", "harvest": "season_harvest", "stars": "season_star"}
const SCATTER := 1000

var town: TownView
var _kind := ""
var _dressing: Node3D
var _look := 0.0


func _ready() -> void:
	_dress(Season.now(), false)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 1.0
	if Season.now() != _kind:
		_dress(Season.now(), true)


func _dress(kind: String, tell: bool) -> void:
	_kind = kind
	if _dressing:
		_dressing.queue_free()
	_dressing = Node3D.new()
	add_child(_dressing)
	var tint: Color = Season.ALL[kind].crown
	town.sakura_season(tint)
	for id: String in Town.BUILDINGS:
		var b: Dictionary = Town.BUILDINGS[id]
		if b.name == "" and (b.size != Vector2i(2, 2) or b.get("round", false)):
			continue
		var d: Array = Town.door(id)
		var side: Vector3 = d[1].cross(Vector3.UP)
		var s := 1.0 if hash(id) % 2 == 0 else -1.0
		_stand(DOOR[kind], d[0] + d[1] * 0.95 + side * s * 1.55, atan2(d[1].x, d[1].z) + 0.2 * s)
	for i in Town.STALLS.size():
		var out: Vector3 = (Town.STALLS[i] - Town.PLAZA).slide(Vector3.UP).normalized()
		var by := out.cross(Vector3.UP) * 2.15
		if absf(Town.STALLS[i].x + by.x) < 3.5:                                  # not in the way in
			by = -by
		_stand(DOOR[kind], Town.STALLS[i] - out * 0.6 + by, atan2(-out.x, -out.z))
	for x: float in [-3.4, 3.4]:
		_stand(DOOR[kind], Vector3(x, 0, -65.6), 0.0)
	for pole: Vector3 in town._poles:
		var toward := (Town.PLAZA - pole).slide(Vector3.UP).normalized()
		_stand("season_wreath_" + kind, pole + toward * 0.13 + Vector3(0, 1.95, 0), atan2(toward.x, toward.z), false)
	Solid.wrap(_dressing)
	if kind != "lantern":
		_scatter(kind)
	get_tree().call_group("townsfolk", "dress_for", Season.ALL[kind])
	get_tree().call_group("npc", "dress_for", kind)
	if tell:
		turned.emit(kind)


func _stand(model: String, at: Vector3, yaw: float, grounded := true) -> void:
	if grounded:
		at.y = Island.height(at.x, at.z)
	_dressing.add_child(ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1, true))


## Petals, leaves or a dusting of snow, thickest under the trees.
func _scatter(kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var bit := QuadMesh.new()
	bit.size = Vector2(0.24, 0.17) if kind != "stars" else Vector2(1.15, 0.9)
	bit.orientation = PlaneMesh.FACE_Y
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	paint.albedo_texture = _shape(kind == "stars")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if kind == "stars" else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bit.material = paint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bit
	mm.instance_count = SCATTER
	var falls: Array = Season.ALL[kind].falls
	for i in SCATTER:
		var p: Vector3
		if i % 3 == 0:
			p = Vector3(rng.randf_range(-3.6, 3.6), 0, rng.randf_range(-76.0, -46.0))
		elif i % 3 == 1:
			p = Town.PLAZA + Town.PLAZA_TREES[i % Town.PLAZA_TREES.size()] + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 3.6 * sqrt(rng.randf())
		else:
			p = Town.PLAZA + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(4.6, 16.5)
		p.y = Town._with_surface(p).y + 0.11 + 0.0006 * (i % 40)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if kind != "stars":
			turn = turn * Basis(Vector3.RIGHT, rng.randf_range(-0.16, 0.16))
		mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), p))
		mm.set_instance_color(i, falls[0].lerp(falls[1], rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dressing.add_child(node)


static func _shape(soft: bool) -> ImageTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var q := Vector2(x - 15.5, y - 15.5) / 15.5
			var a := smoothstep(1.0, 0.1, q.length()) * 0.8 if soft else (1.0 if absf(q.y) < 0.85 * (1.0 - q.x * q.x) * (1.0 - 0.25 * q.x) else 0.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
