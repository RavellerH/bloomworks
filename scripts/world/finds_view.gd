class_name FindsView
extends Node3D
## Shows the Starshards and Golden Sprouts still out there: each glints from a little way off, with a
## thread of light standing over it. Models from tools/blender/make_sites.py.

const SEEN := 170.0
const RAY := """shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color;
void fragment() {
	float up = 1.0 - UV.y;

	ALBEDO = tint.rgb;
	ALPHA = pow(max(1.0 - up, 0.0), 1.6)   /* with MSAA the edge runs a little past its ends */ * 0.34 * (0.8 + 0.2 * sin(TIME * 2.0 + up * 6.0));
}"""

const GLIMMER := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float strong = 0.3;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	mid.y += 0.10 * sin(TIME * 0.8 + mid.x * 3.0 + mid.z);
	float s = length(MODEL_MATRIX[1].xyz);
	mid += normalize(CAMERA_POSITION_WORLD - mid) * 0.7;     // before the ground, not through it
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), vec4(mid, 1.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float breath = 0.72 + 0.28 * sin(TIME * 1.1);
	float soft = pow(max(1.0 - d, 0.0), 2.2);
	ALBEDO = mix(vec3(1.0, 0.86, 0.66), vec3(0.80, 0.78, 1.0), d);
	ALPHA = soft * strong * breath + smoothstep(0.10, 0.02, d) * strong * breath;
}"""

var _home: Array[MeshInstance3D] = []
var _nodes: Dictionary = {}
var _rays: Dictionary = {}
var _timer := 0.0


func _ready() -> void:
	Finds.changed.connect(_sort_out)
	var models := {}
	for what: String in ["starshard", "golden_sprout", "moon_pearl", "lost_goods", "diary_page"]:
		models[what] = load("res://assets/sites/find_%s.glb" % what)
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = RAY
		mat.set_shader_parameter("tint", {"starshard": Color("9fc4ff"), "golden_sprout": Color("ffd777"), "moon_pearl": Color("f0d0ff"), "lost_goods": Color("ffd98a"), "diary_page": Color("8fb8ff")}[what])
		_rays[what] = mat
	var beam := CylinderMesh.new()
	beam.top_radius = 0.05
	beam.bottom_radius = 0.30
	beam.height = 9.0
	beam.radial_segments = 12
	beam.rings = 0
	beam.cap_top = false
	beam.cap_bottom = false
	var spots: Dictionary = Finds.spots()
	for id: String in spots:
		var what: String = Finds.item_of(id)
		var old := what == "old_thing"
		var model: PackedScene = load("res://assets/sites/old_%s.glb" % id.get_slice(":", 1)) if old else models[what]
		var node := ShopInteriors.furnish(model.instantiate(), Transform3D(Basis(Vector3.UP, hash(id) % 628 / 100.0).scaled(Vector3.ONE * (1.7 if old else 1.0)), spots[id]), 1, true)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.set_meta("find", id)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.1, 1.3, 1.1)
		shape.position.y = 0.65
		body.add_child(shape)
		node.add_child(body)
		if old:
			node.add_child(FindsView.glimmer(0.46, 0.30))
			add_child(node)
			_nodes[id] = node
			continue
		var ray := MeshInstance3D.new()
		ray.mesh = beam
		ray.material_override = _rays[what]
		ray.position.y = 4.9
		if what in ["moon_pearl", "lost_goods", "diary_page"]:   # not up out of the water; and a page is come upon
			ray.scale.y = 0.38
			ray.position.y = 2.0
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ray)
		add_child(node)
		_nodes[id] = node
	for k in OldThings.WHO.size():
		var a := k * TAU / OldThings.WHO.size()
		var light := FindsView.glimmer(0.42, 0.75)
		light.position = Town.PLAZA + Vector3(cos(a) * 2.6, 5.4, sin(a) * 2.6)
		add_child(light)
		_home.append(light)
	_sort_out()


## What light there is left in something old: a soft round of it, that breathes.
static func glimmer(size: float, strong: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2(size, size) * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = GLIMMER
	mat.set_shader_parameter("strong", strong)
	mi.material_override = mat
	mi.position.y = size * 0.55
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	return mi


func _sort_out() -> void:
	for k in _home.size():      # theirs, over the fountain, once it's known whose they were
		_home[k].visible = OldThings.whole(OldThings.WHO.keys()[k])
	for id: String in _nodes:
		var here: bool = not Finds.taken.has(id)
		_nodes[id].visible = here
		for body in _nodes[id].find_children("*", "StaticBody3D", true, false):
			if body.has_meta("find"):
				body.collision_layer = 2 if here else 0
	_timer = 0.0


func _process(delta: float) -> void:
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _timer > 0.0 or cam == null:
		return
	_timer = 0.4
	for id: String in _nodes:
		if not Finds.taken.has(id):
			_nodes[id].visible = cam.global_position.distance_to(_nodes[id].global_position) < (70.0 if id.begins_with("old_thing") else SEEN)
