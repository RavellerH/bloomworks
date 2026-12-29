class_name FishPond
extends RefCounted
## A round pond with a rim of stones, for the fish that live with her (Fishing.kept). DecorView puts it down.

const RIM := 1.22
const TOP := 0.38
const STONES := [Color("a9a2a0"), Color("b8aea2"), Color("98959c"), Color("a7a88f")]
const WATER := """shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
varying vec3 here;
float dice(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float soft(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y); }
void vertex() { here = VERTEX; }
void fragment() {
	vec2 p = here.xz * 5.0;
	float n = soft(p + vec2(TIME * 0.35, TIME * 0.2)) * 0.6 + soft(p * 2.3 - vec2(TIME * 0.4, -TIME * 0.3)) * 0.4;
	float line = smoothstep(0.58, 0.64, n) - smoothstep(0.66, 0.74, n);
	float edge = smoothstep(0.98, 1.08, length(here.xz));
	ALBEDO = mix(vec3(0.30, 0.62, 0.72), vec3(0.92, 0.99, 1.0), line * 0.4 + edge * 0.4);
	ROUGHNESS = 0.08; SPECULAR = 0.6;
	ALPHA = 0.24 + 0.16 * line + 0.22 * edge;
}"""


## The stones round it, in a paint of hers or as they are, and the bottom.
static func rim(paint := "") -> MeshInstance3D:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 2:
		var many := 15 - row
		for k in many:
			var a := TAU * (k + row * 0.5) / many + rng.randf_range(-0.04, 0.04)
			var size := Vector3(0.24 - row * 0.04, 0.23 + rng.randf_range(-0.02, 0.03), TAU * RIM / many * rng.randf_range(0.93, 1.0)).snappedf(0.01)
			var at := Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), Vector3(cos(a) * RIM, 0.10 + row * 0.19, sin(a) * RIM))
			out.append([Palette.box_shape(size, (STONES[rng.randi() % STONES.size()] if paint == "" else Color(paint)).darkened(rng.randi() % 3 * 0.05)), at])
	out.append([Palette.cyl_shape(1.12, 1.12, 0.04, Color("4f7a7c")), Transform3D(Basis(), Vector3(0, 0.05, 0))])
	for k in 16:                 # pebbles on the bottom
		var a := k * 2.4
		var r := 0.035 + 0.012 * (k % 4)
		out.append([Palette.cyl_shape(r * 0.6, r, 0.03, Color("6f9290").darkened(0.06 * (k % 3))), Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0, sin(a)) * (0.18 + 0.055 * k) + Vector3(0, 0.08, 0))])
	return GatheringView._joined(out)


static func build(id: int) -> Node3D:
	var root := Node3D.new()
	var stones := rim()
	stones.name = "Rim"
	root.add_child(stones)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.13
	disc.bottom_radius = 1.13
	disc.height = 0.002
	disc.radial_segments = 32
	water.mesh = disc
	water.position.y = TOP - 0.06
	water.material_override = ShaderMaterial.new()
	water.material_override.shader = Shade.of(WATER)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	for spot: Array in [[Vector3(0.62, TOP - 0.052, 0.48), 0.30, 3], [Vector3(-0.72, TOP - 0.052, -0.30), 0.24, 2]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoatHouse.lilies(spot[1], 0.0, spot[2])
		mi.material_override = TownGrowth._material(TownKit.PAINT)
		mi.position = spot[0]
		root.add_child(mi)
	if id >= 0:
		var school := FishSchool.new()
		school.pond = id
		school.round_ = 0.86
		school.deep = 0.025
		school.size = 0.62
		school.position.y = 0.245
		root.add_child(school)
	return root


## Fried, on a plate.
static func fried() -> Node3D:
	var root := Node3D.new()
	var out := [[Palette.cyl_shape(0.075, 0.05, 0.010, Color("f6efe2")), Transform3D(Basis(), Vector3(0, 0.005, 0))]]
	out.append([Palette.box_shape(Vector3(0.022, 0.006, 0.022), Color("f4d04e")), Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.028, 0.016, 0.036))])
	for k in 3:
		out.append([Palette.box_shape(Vector3(0.022, 0.003, 0.010), Color("6f9a5c")), Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(-0.034 + 0.010 * k, 0.015, 0.038 - 0.004 * k))])
	root.add_child(GatheringView._joined(out))
	var fish := FishKit.fish("lake_perch", 0.0)
	fish.scale = Vector3.ONE * 0.105
	fish.rotation = Vector3(PI / 2.0, 0.2, 0)
	fish.position = Vector3(0, 0.022, -0.005)
	var crisp := StandardMaterial3D.new()
	crisp.albedo_color = Color("b9722e")
	crisp.roughness = 0.38
	fish.material_override = crisp
	root.add_child(fish)
	return root
