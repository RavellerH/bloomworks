class_name Aquarium
extends RefCounted
## A glass tank on a low cupboard, for the fish that live with her (Fishing.kept). DecorView puts it down.

const WIDE := 1.24
const DEEP := 0.50
const FOOT := 0.62                    # where the tank stands
const TALL := 0.62
const BRASS := Color("c99a4a")
const GLASS := """shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_schlick_ggx;
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	float streak = smoothstep(0.035, 0.0, abs(fract(UV.x * 1.4 + UV.y * 0.55) - 0.3)) + 0.5 * smoothstep(0.02, 0.0, abs(fract(UV.x * 1.4 + UV.y * 0.55) - 0.39));
	ALBEDO = vec3(0.86, 0.96, 1.0);
	ROUGHNESS = 0.04; SPECULAR = 0.7;
	ALPHA = 0.05 + 0.25 * rim + 0.09 * streak;
}"""
const BEHIND := """shader_type spatial;
render_mode shadows_disabled;
varying float up;
void vertex() { up = VERTEX.y; }
void fragment() {
	float k = smoothstep(-0.28, 0.28, up);
	vec3 c = mix(vec3(0.10, 0.27, 0.33), vec3(0.32, 0.60, 0.66), k);
	float ray = 0.5 + 0.5 * sin(UV.x * 26.0 + UV.y * 5.0 + sin(TIME * 0.4 + UV.x * 9.0));
	ALBEDO = c; ROUGHNESS = 0.9;
	EMISSION = c * (0.22 + 0.16 * ray * k);
}"""


## The cupboard, in a paint of hers or as it is, and the brass round the glass.
static func rim(paint := "") -> MeshInstance3D:
	var out := []
	var wood := TeaHouse.OAK if paint == "" else Color(paint)
	var put := func(size: Vector3, dye: Color, at: Vector3) -> void: TeaHouse._put(out, size, dye, at)
	put.call(Vector3(WIDE + 0.06, 0.045, DEEP + 0.06), wood.lightened(0.08), Vector3(0, FOOT - 0.022, 0))
	put.call(Vector3(WIDE - 0.04, 0.47, DEEP - 0.05), wood.darkened(0.12), Vector3(0, 0.36, 0))
	put.call(Vector3(WIDE, 0.05, DEEP), wood, Vector3(0, 0.12, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			put.call(Vector3(0.06, 0.12, 0.06), wood.darkened(0.2), Vector3(x * (WIDE * 0.5 - 0.05), 0.06, z * (DEEP * 0.5 - 0.05)))
		put.call(Vector3(0.52, 0.38, 0.018), wood, Vector3(x * 0.285, 0.365, DEEP * 0.5 - 0.018))
		put.call(Vector3(0.40, 0.26, 0.012), wood.lightened(0.06), Vector3(x * 0.285, 0.365, DEEP * 0.5 - 0.006))
		put.call(Vector3(0.018, 0.07, 0.022), BRASS, Vector3(x * 0.06, 0.38, DEEP * 0.5 + 0.002))
	for y: float in [FOOT + 0.012, FOOT + TALL]:
		for z: float in [-1.0, 1.0]:
			put.call(Vector3(WIDE, 0.024, 0.024), BRASS, Vector3(0, y, z * (DEEP * 0.5 - 0.012)))
		for x: float in [-1.0, 1.0]:
			put.call(Vector3(0.024, 0.024, DEEP - 0.05), BRASS, Vector3(x * (WIDE * 0.5 - 0.012), y, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			put.call(Vector3(0.022, TALL - 0.03, 0.022), BRASS, Vector3(x * (WIDE * 0.5 - 0.012), FOOT + TALL * 0.5 + 0.005, z * (DEEP * 0.5 - 0.012)))
	return GatheringView._joined(out)


static func _made_of(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shade.of(code)
	return m


static func _sheet(root: Node3D, size: Vector3, at: Vector3, paint: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = size
	mi.position = at
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func build(id: int) -> Node3D:
	var root := Node3D.new()
	var cupboard := rim()
	cupboard.name = "Rim"
	root.add_child(cupboard)
	var mid := FOOT + TALL * 0.5
	_sheet(root, Vector3(WIDE - 0.05, TALL - 0.03, 0.010), Vector3(0, mid, -DEEP * 0.5 + 0.022), _made_of(BEHIND))
	var glass := _made_of(GLASS)
	_sheet(root, Vector3(WIDE - 0.05, TALL - 0.03, 0.006), Vector3(0, mid, DEEP * 0.5 - 0.012), glass)
	for x: float in [-1.0, 1.0]:
		_sheet(root, Vector3(0.006, TALL - 0.03, DEEP - 0.05), Vector3(x * (WIDE * 0.5 - 0.012), mid, 0), glass)
	var water := MeshInstance3D.new()
	water.mesh = PlaneMesh.new()
	water.mesh.size = Vector2(WIDE - 0.05, DEEP - 0.05)
	water.position.y = FOOT + TALL - 0.07
	water.material_override = _made_of(FishPond.WATER)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	var st := Happenings._begun()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 330:                                                        # gravel
		TownKit.ball(st, Vector3(rng.randf_range(-0.57, 0.57), FOOT + 0.035 + 0.012 * rng.randf(), rng.randf_range(-0.20, 0.20)), Vector3(1.3, 0.8, 1.1) * rng.randf_range(0.013, 0.021), [Color("cdb992"), Color("bda98c"), Color("d9c9a8"), Color("a39a8a")][k % 4], 5)
	for k in 9:                                                          # an arch of stones that they swim round
		var a := PI * k / 8.0
		TownKit.ball(st, Vector3(-0.28 + cos(a) * 0.13, FOOT + 0.05 + sin(a) * 0.15, -0.13), Vector3(0.032, 0.026, 0.034), Color("8f8a84").lightened(0.05 * (k % 3)), 9)
	for tuft: Array in [[Vector3(0.40, 0, -0.14), 22, 0.40], [Vector3(-0.50, 0, -0.12), 13, 0.32], [Vector3(0.14, 0, -0.16), 9, 0.20]]:
		for k in int(tuft[1]):
			var foot: Vector3 = tuft[0] + Vector3(rng.randf_range(-0.07, 0.07), FOOT + 0.04, rng.randf_range(-0.03, 0.05))
			var tall: float = tuft[2] * rng.randf_range(0.75, 1.25)
			var lean := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.03, 0.03))
			var dye: Color = [Color("4f8a54"), Color("7ba455"), Color("a8607c")][k % 3 if tuft[1] > 14 else k % 2]
			for j in 4:                                                  # a long thin blade, with a wave in it
				var a := foot + Vector3(0.016 * sin(j * 1.6 + k), tall * j / 4.0, 0) + lean * (j * j / 16.0)
				var b := foot + Vector3(0.016 * sin((j + 1) * 1.6 + k), tall * (j + 1) / 4.0, 0) + lean * ((j + 1) * (j + 1) / 16.0)
				TownKit.tube(st, a, b, 0.0085 - 0.0017 * j, 0.0068 - 0.0017 * j, dye.lightened(0.06 * j), 5)
	Happenings._paint(root, st, 40.0)
	if id >= 0:
		var school := FishSchool.new()
		school.pond = id
		school.round_ = 0.42
		school.tiers = 0.13
		school.longest = 0.32
		school.flat = 0.16
		school.deep = 0.025
		school.size = 0.60
		school.position = Vector3(0, FOOT + 0.31, 0.03)
		root.add_child(school)
	return root
