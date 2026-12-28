class_name ElderTree
extends Node3D
## The Elder Tree of Mossveil, tall enough to see from town: a ridged, mossy trunk on spreading
## roots, a crown of real leaves hung with seed lanterns, and a hollow facing west behind a weave
## of roots. open() parts the weave; bloom() brings the whole crown into flower.

const BARK := Color("7a5a44")
const HEIGHT := 27.0
const HOLLOW := Vector3(-4.75, 0, 0)     # the doorway, before the trunk
const CROWN := Vector3(0, 36.0, 0)
const REACH := Vector3(17.0, 9.0, 17.0)
const BARK_SHADER := """shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 facing;
void vertex() {
	at = VERTEX;
	facing = NORMAL;
}
void fragment() {
	vec2 w = pow(abs(facing.xz), vec2(3.0)) + 0.001;
	w /= w.x + w.y;
	float g = texture(grain, vec2(at.z, at.y * 0.13) * 0.16).r * w.x + texture(grain, vec2(at.x, at.y * 0.13) * 0.16).r * w.y;
	float fine = texture(grain, vec2(at.x + at.z, at.y * 0.3) * 0.5).r;
	float ridge = smoothstep(0.36, 0.62, g * 0.75 + fine * 0.25);
	vec3 wood = mix(COLOR.rgb * 0.42, COLOR.rgb * 1.12, ridge);
	float low = (1.0 - smoothstep(0.0, 10.0, at.y)) * 0.42;
	float moss = smoothstep(0.42, 0.72, facing.y * 0.8 + low + (fine - 0.5) * 0.9);
	ALBEDO = mix(wood, mix(vec3(0.13, 0.27, 0.10), vec3(0.36, 0.55, 0.20), fine), moss);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
"""

var _weave: Node3D
var _glow: OmniLight3D
var _flowers: MeshInstance3D
var _halo: OmniLight3D
var _motes: CPUParticles3D
var _crown_leaves: MeshInstance3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_trunk(rng)
	_crown(rng)
	_seeds(rng)
	_shelves(rng)
	_hollow()
	_make_motes()
	bloom(false, 0.0)


func _process(_delta: float) -> void:
	_glow.light_energy = 1.6 + 0.5 * sin(Time.get_ticks_msec() * 0.0012)


static func bark() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 6
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var picture := NoiseTexture2D.new()
	picture.noise = noise
	picture.seamless = true
	picture.width = 256
	picture.height = 256
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(BARK_SHADER)
	mat.set_shader_parameter("grain", picture)
	return mat


## A smooth, unbroken limb through `points`, thinning from r0 to r1.
static func _tube(st: SurfaceTool, points: Array, r0: float, r1: float, low: Color, high: Color, sides: int) -> void:
	var line: Array[Vector3] = []
	var last := points.size() - 1
	for k in last:
		for step in 4:
			line.append(points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, last)], step / 4.0))
	line.append(points[last])
	var across := (line[1] - line[0]).cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var before := []
	for k in line.size():
		var ahead := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
		across = (across - ahead * across.dot(ahead)).normalized()
		var up := ahead.cross(across)
		var t := float(k) / (line.size() - 1)
		var ring := []
		for i in sides + 1:
			var out := across * cos(TAU * i / sides) + up * sin(TAU * i / sides)
			ring.append([line[k] + out * lerpf(r0, r1, t), out, low.lerp(high, t)])
		if k > 0:
			for i in sides:
				for v: Array in [before[i], ring[i + 1], before[i + 1], before[i], ring[i], ring[i + 1]]:
					st.set_normal(v[1])
					st.set_color(v[2])
					st.add_vertex(v[0])
		before = ring


func _trunk(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := BARK.darkened(0.18)
	_tube(st, [Vector3(0, -1.5, 0), Vector3(0.1, 3.5, 0.0), Vector3(0.5, 9.0, 0.3), Vector3(-0.3, 15.0, -0.3), Vector3(0.3, 21.5, 0.2), Vector3(0, HEIGHT + 2.0, 0)], 5.0, 2.7, dark, BARK, 18)
	for i in 10:   # buttress roots, leaving the west side open for the hollow
		var a := PI + 0.62 + (TAU - 1.24) * i / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		var bend := out.cross(Vector3.UP) * rng.randf_range(-1.6, 1.6)
		var far := rng.randf_range(11.5, 14.5)
		_tube(st, [out * 2.6 + Vector3(0, 8.0, 0), out * 4.6 + Vector3(0, 4.0, 0), out * 6.6 + bend * 0.3 + Vector3(0, 1.7, 0), out * 9.2 + bend * 0.8 + Vector3(0, 0.6, 0), out * far + bend * 1.4 + Vector3(0, -0.7, 0)], 1.75, 0.4, dark, BARK, 9)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var up := HEIGHT + rng.randf_range(-5.0, 0.5)
		var tip := out * rng.randf_range(11.0, 14.5) + Vector3(0, rng.randf_range(31.5, 37.0), 0)
		var elbow := out * 6.0 + Vector3(0, up + 3.0, 0)
		_tube(st, [out * 0.8 + Vector3(0, up - 1.5, 0), elbow, tip], 1.65, 0.45, BARK, BARK.lightened(0.08), 9)
		for s: float in [-1.0, 1.0]:
			var twig := elbow.lerp(tip, 0.45)
			_tube(st, [twig, twig + out.rotated(Vector3.UP, s * 0.9) * 3.5 + Vector3(0, 2.6, 0), twig + out.rotated(Vector3.UP, s * 0.7) * 6.0 + Vector3(0, 5.0, 0)], 0.6, 0.2, BARK, BARK.lightened(0.08), 6)
	var wood := MeshInstance3D.new()
	wood.mesh = st.commit()
	wood.material_override = bark()
	add_child(wood)
	wood.create_trimesh_collision()


func _on_crown(rng: RandomNumberGenerator, i: int, count: int, depth: float) -> Vector3:
	var y := 1.0 - 1.42 * (i + 0.5) / count     # from the top down to a little under the middle
	var a := i * 2.39996 + rng.randf_range(-0.15, 0.15)
	var ring := sqrt(maxf(1.0 - y * y, 0.0))
	return CROWN + Vector3(cos(a) * ring, y, sin(a) * ring) * REACH * depth * rng.randf_range(0.88, 1.08)


func _crown(rng: RandomNumberGenerator) -> void:
	var st := TreeKit.begin()
	for i in 92:
		var at := _on_crown(rng, i, 92, 1.0)
		var shift := rng.randf_range(-0.05, 0.07)
		var low := Color("2b5a33").lightened(maxf(shift, 0.0)).darkened(maxf(-shift, 0.0))
		var high := Color("86bd52") if rng.randf() > 0.16 else Color("c3c255")
		TreeKit.puff(st, rng, at, rng.randf_range(3.0, 4.1), CROWN - Vector3(0, 6, 0), low, high, 15, Vector3(1, 0.78, 1))
	for i in 14:   # the inside, so no sky shows through
		var a := i * 2.39996
		TreeKit.puff(st, rng, CROWN + Vector3(cos(a) * 7.5, rng.randf_range(-1.0, 4.0), sin(a) * 7.5), 5.2, CROWN, Color("1f4528"), Color("3c7038"), 4, Vector3(1, 0.8, 1))
	var crown := MeshInstance3D.new()
	crown.mesh = TreeKit.finish(st)
	crown.material_override = TreeKit.material("leaf", 0.00012, false)
	add_child(crown)
	_crown_leaves = crown
	st = TreeKit.begin()
	for i in 120:
		var at := _on_crown(rng, i, 120, 1.18)
		TreeKit.puff(st, rng, at, rng.randf_range(0.9, 1.7), CROWN, Color("ffb347"), Color("ffe6a0"), 9, Vector3(1, 0.8, 1))
	_flowers = MeshInstance3D.new()
	_flowers.mesh = TreeKit.finish(st)
	var petals := TreeKit.material("blossom", 0.00012, false)
	petals.set_shader_parameter("lit", 0.55)
	_flowers.material_override = petals
	add_child(_flowers)
	_halo = OmniLight3D.new()
	_halo.light_color = Color("ffdf9a")
	_halo.omni_range = 34.0
	_halo.position = Vector3(-6, 25, 0)
	add_child(_halo)


## Glowing seeds on long stems under the crown.
func _seeds(rng: RandomNumberGenerator) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.025
	stem.height = 1.0
	stem.radial_segments = 4
	stem.rings = 0
	stem.material = Palette.toon(Color("4d6b34"))
	var seed_mesh := SphereMesh.new()
	seed_mesh.radius = 0.26
	seed_mesh.height = 0.72
	seed_mesh.radial_segments = 8
	seed_mesh.rings = 4
	seed_mesh.material = Palette.toon(Color("ffd978"), 1.0, true)
	var stems := MultiMesh.new()
	var lamps := MultiMesh.new()
	for mm: MultiMesh in [stems, lamps]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = stem if mm == stems else seed_mesh
		mm.instance_count = 46
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	for i in 46:
		var a := i * 2.39996
		var d := lerpf(5.5, 16.0, fposmod(i * 0.618, 1.0))
		var long := rng.randf_range(2.5, 9.0)
		var top := Vector3(cos(a) * d, 31.5, sin(a) * d)
		stems.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, long, 1)), top - Vector3(0, long / 2.0, 0)))
		lamps.set_instance_transform(i, Transform3D(Basis(), top - Vector3(0, long + 0.3, 0)))


## Shelf mushrooms climbing the bark in a loose spiral.
func _shelves(rng: RandomNumberGenerator) -> void:
	for i in 15:
		var a := 2.2 + i * 0.52
		var y := 2.6 + i * 1.05
		var r := lerpf(4.75, 3.3, y / HEIGHT)
		var wide := rng.randf_range(0.6, 1.1)
		var cap := Palette.cyl(wide * 0.35, wide, 0.24, [Color("e9a25f"), Color("d97f5a"), Color("f0c47a")][i % 3], Vector3(cos(a) * r, y, sin(a) * r))
		add_child(cap)
		add_child(Palette.cyl(wide * 0.9, wide * 0.3, 0.14, Color("fff0d8"), Vector3(cos(a) * r, y - 0.18, sin(a) * r)))


func _hollow() -> void:
	var door := Node3D.new()
	door.position = HOLLOW
	add_child(door)
	var night := Palette.cyl(1.75, 1.75, 0.5, Color("1a1410"), Vector3(0.1, 2.05, 0))
	night.rotation.z = PI / 2.0
	night.scale = Vector3(1.32, 1, 1)
	door.add_child(night)
	var hearth := Palette.cyl(1.25, 1.25, 0.1, Color("ffcf7a"), Vector3(-0.17, 1.8, 0), true)
	hearth.rotation.z = PI / 2.0
	hearth.scale = Vector3(1.28, 1, 1)
	door.add_child(hearth)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffd08a")
	_glow.omni_range = 9.0
	_glow.position = Vector3(-1.4, 2.0, 0)
	door.add_child(_glow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[1.0, 0.62, 0.0], [1.22, 0.42, -0.35]]:
		var k: float = layer[0]
		_tube(st, [Vector3(layer[2], -0.6, -1.95 * k), Vector3(layer[2] - 0.12, 2.0, -1.9 * k), Vector3(layer[2], 3.7, -1.15 * k), Vector3(layer[2] + 0.05, 4.4 * (0.92 + 0.08 * k), 0), Vector3(layer[2], 3.7, 1.15 * k), Vector3(layer[2] - 0.12, 2.0, 1.9 * k), Vector3(layer[2], -0.6, 1.95 * k)], layer[1], layer[1], BARK.darkened(0.1), BARK, 9)
	var arch := MeshInstance3D.new()
	arch.mesh = st.commit()
	arch.material_override = bark()
	door.add_child(arch)
	_weave = Node3D.new()
	door.add_child(_weave)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var z := -1.62 + i * 0.27
		var sway := 0.16 * sin(i * 2.3)
		var top := 4.35 - 0.62 * z * z
		_tube(st, [Vector3(-0.30, -0.5, z * 1.1), Vector3(-0.40 - 0.1 * (i % 3), 0.9, z + sway), Vector3(-0.36, 2.0, z - sway), Vector3(-0.28, minf(3.1, top - 0.3), z * 0.94 + sway * 0.6), Vector3(-0.1, top, z * 0.8)], 0.19, 0.12, BARK.darkened(0.25), BARK, 6)
	for i in 3:
		var y := 0.8 + i * 1.05
		_tube(st, [Vector3(-0.2, y + 0.2, -1.7), Vector3(-0.62, y - 0.1, -0.6), Vector3(-0.6, y + 0.22, 0.5), Vector3(-0.2, y, 1.7)], 0.12, 0.09, BARK.darkened(0.15), BARK, 6)
	var bars := MeshInstance3D.new()
	bars.mesh = st.commit()
	bars.material_override = arch.material_override
	_weave.add_child(bars)


func _make_motes() -> void:
	_motes = CPUParticles3D.new()
	_motes.position = Vector3(-4, 14, 0)
	_motes.amount = 90
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(17, 13, 17)
	_motes.gravity = Vector3(0, 0.05, 0)
	_motes.direction = Vector3.UP
	_motes.spread = 180.0
	_motes.initial_velocity_min = 0.1
	_motes.initial_velocity_max = 0.5
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 0.88, 0.5, 0), Color(1, 0.9, 0.55, 1), Color(1, 0.9, 0.55, 1), Color(1, 0.88, 0.5, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	_motes.color_ramp = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.13, 0.13)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dot.material = look
	_motes.mesh = dot
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


func open(on: bool, seconds: float) -> void:
	var to := -4.9 if on else 0.0
	if seconds > 0.0:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_weave, "position:y", to, seconds)
	else:
		_weave.position.y = to


## All its leaves come round a little, as if to look, and stay so.
func look_round(seconds: float) -> void:
	_crown_leaves.rotation.y = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_crown_leaves, "rotation:y", 0.13, seconds)


func bloom(on: bool, seconds: float) -> void:
	_flowers.visible = on
	_halo.visible = on
	_motes.visible = on
	_motes.emitting = on
	_halo.light_energy = 2.2
	_flowers.scale = Vector3.ONE
	if on and seconds > 0.0:
		_flowers.position = CROWN * 0.16
		_flowers.scale = Vector3.ONE * 0.84
		_halo.light_energy = 0.0
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(_flowers, "scale", Vector3.ONE, seconds)
		tw.tween_property(_flowers, "position", Vector3.ZERO, seconds)
		tw.tween_property(_halo, "light_energy", 2.2, seconds)
