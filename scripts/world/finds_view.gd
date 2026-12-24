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
		var node := ShopInteriors.furnish((models[what] as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, hash(id) % 628 / 100.0), spots[id]), 1, true)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.set_meta("find", id)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.1, 1.3, 1.1)
		shape.position.y = 0.65
		body.add_child(shape)
		node.add_child(body)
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
	_sort_out()


func _sort_out() -> void:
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
			_nodes[id].visible = cam.global_position.distance_to(_nodes[id].global_position) < SEEN
