class_name FestivalView
extends Node3D
## The festivals on the plaza. The Lantern Festival is made here: rings of lanterns hovering round the
## fountain, the wishes climbing into the dark. The other three are dressed from models
## (tools/blender/make_festivals.py), with what moves added here: drifting petals, the great cauldron's
## brew, falling stars. Each has its three stands and its game (see festivals.gd).

signal told(text: String)

const RINGS := [[4.4, 4.6, 14], [7.6, 5.6, 20], [11.2, 6.8, 26]]   # radius, height, lanterns
const TINTS := [Color("ffd27a"), Color("ffb27a"), Color("ff9fb8"), Color("c9b6ff"), Color("9fe0ff")]
const SKY := 170                 # wish lanterns in the air once the night is full
const CLIMB := 46.0              # how high they go before they are out of sight
const STANDS := {"hang": 158.0, "wish": 22.0, "wisps": 270.0}   # degrees round the plaza; 90 is south
const STAND_RING := 8.6
const WISPS := 14
const REACH := 1.35
const MODELS := "res://assets/festival/%s.glb"
const GAME := {"fall": "catch_petal", "flee": "catch_toadlet", "land": "catch_star"}   # what each kind of game sends out
const BREW := [Color("6f8a5a"), Color("ff8fc0"), Color("c9a8ff"), Color("8fd0ff"), Color("9dffc8"), Color("ffd27a")]
const FALL := 2.3                # seconds a star takes to come down
## Orin's constellation, the one that looks like a teapot, and which of its stars are joined.
const TEAPOT := [Vector2(-3, -2), Vector2(3, -2), Vector2(3.6, 0.6), Vector2(2, 2.2), Vector2(-2, 2.2), Vector2(-3.6, 0.6), Vector2(0, 3.3), Vector2(6, 2.2), Vector2(5.2, 0.2), Vector2(-5.6, 1.7), Vector2(-5.9, -0.7), Vector2(0, 2.5)]
const JOINED := [[0, 1], [1, 2], [2, 3], [3, 11], [11, 4], [4, 5], [5, 0], [11, 6], [2, 8], [8, 7], [5, 9], [9, 10], [10, 0]]
const WOOD := Color("8a5a3c")

var player: CharacterBody3D
var _hung: Node3D
var _rings: Array[MultiMesh] = []
var _own: MultiMesh              # the ones the witch has given, close over the fountain
var _sky: MultiMesh
var _sky_node: MultiMeshInstance3D
var _lights: Array[OmniLight3D] = []
var _wisps: Array[Node3D] = []
var _left := 0.0                 # of a round with the wisps
var _count := 0
var _sets := {}                  # festival -> its dressed plaza, once it has been needed
var _asked := ""                 # the one being read in
var _brew: MeshInstance3D
var _steam: GPUParticles3D
var _teapot: Array[MeshInstance3D] = []
var _threads: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _loose := {}                 # kind of game -> [what it sends out]
var _toward := Vector3(0.05, 1.0, -0.12)   # the way the wishes drift


func _ready() -> void:
	position = Town.PLAZA
	_hung = Node3D.new()
	add_child(_hung)
	for i in RINGS.size():
		_rings.append(_lanterns(RINGS[i][2], 1.0 + i * 0.12, _hung).multimesh)
	_own = _lanterns(30, 1.25, _hung).multimesh
	_sky_node = _lanterns(SKY, 0.95, self)
	_sky_node.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 90, 120))
	_sky = _sky_node.multimesh
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		var l := OmniLight3D.new()
		l.light_color = TINTS[i % 3]
		l.omni_range = 15.0
		l.position = Vector3(cos(a) * 6.5, 4.8, sin(a) * 6.5)
		_hung.add_child(l)
		_lights.append(l)
	for kind: String in STANDS:
		_stand(kind)
	for i in WISPS:
		_wisps.append(_wisp(i))
	Festival.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var which := Festival.kind()
	if Festival.hanging() and which != "lantern" and not _sets.has(which) and _asked == "":
		_asked = which
		ResourceLoader.load_threaded_request(MODELS % which)
	for kind: String in _sets:
		var on := Festival.hanging() and kind == which
		_sets[kind].visible = on
		for body: StaticBody3D in _sets[kind].find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 1 if on else 0
	_hung.visible = Festival.hanging() and which == "lantern"
	_hung.process_mode = Node.PROCESS_MODE_INHERIT if _hung.visible else Node.PROCESS_MODE_DISABLED
	for body: StaticBody3D in _hung.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 1 if _hung.visible else 0
	_sky_node.visible = Festival.lanterns_lit()
	if not Festival.is_open() and _left > 0.0:
		_finish()


## A batch of paper lanterns: a glowing body between two dark rims.
func _lanterns(count: int, size: float, parent: Node3D) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[-0.25, 0.0, 0.5], [-0.25, 0.13, 0.5], [-0.2, 0.17, 1.0], [-0.08, 0.235, 1.0], [0.08, 0.235, 1.0], [0.2, 0.17, 1.0], [0.25, 0.13, 0.5], [0.25, 0.0, 0.5]]
	for r in rows.size() - 1:
		for i in 8:
			var quad := []
			for corner: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				var a: float = TAU * corner[1] / 8.0
				quad.append([Vector3(cos(a) * rows[corner[0]][1], rows[corner[0]][0], sin(a) * rows[corner[0]][1]), rows[corner[0]][2]])
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(Color.WHITE * quad[k][1])
				st.set_normal(Vector3(quad[k][0].x, 0, quad[k][0].z).normalized())
				st.add_vertex(quad[k][0])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(paint)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, TINTS[(i * 7) % TINTS.size()])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("size", size)
	parent.add_child(node)
	return node


func _process(delta: float) -> void:
	if _asked != "" and ResourceLoader.load_threaded_get_status(MODELS % _asked) == ResourceLoader.THREAD_LOAD_LOADED:
		_dress(_asked)
		_asked = ""
		_refresh()
	if not Festival.hanging():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 420.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	if _left > 0.0:
		_play(delta, t)
	match Festival.kind():
		"harvest":
			_simmer(delta)
		"stars":
			_shine(t)
	if Festival.kind() != "lantern":
		return
	for r in _rings.size():
		var ring: Array = RINGS[r]
		var turn := t * (0.05 if r % 2 == 0 else -0.04)
		for i in ring[2]:
			var a: float = TAU * i / float(ring[2]) + turn
			var y: float = ring[1] + sin(t * 0.8 + i * 1.9) * 0.22 + 0.5 * sin(i * 2.4)
			_rings[r].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + r * 0.12)), Vector3(cos(a) * ring[0], y, sin(a) * ring[0])))
	for i in _own.instance_count:   # one not hung yet is there at no size: hiding part of a batch loses its colours
		var a := i * 2.39996 - t * 0.12
		var size := 1.25 if i < Festival.hung else 0.0001
		var d := 1.4 + 0.32 * sqrt(i)
		_own.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(cos(a) * d, 7.6 + 0.12 * i + sin(t + i) * 0.15, sin(a) * d)))
	var glow := clampf((Town.hour() - 16.8) / 1.2, 0.25, 1.0)
	for l in _lights:
		l.light_energy = 1.9 * glow
	if _sky_node.visible:
		_drift(t)


## Wishes let go one after another, more of them as the night goes on.
func _drift(t: float) -> void:
	var share := clampf((Town.hour() - Festivals.ALL.lantern.opens - 0.6) / 2.2, 0.0, 1.0)
	var up := int(SKY * share) + mini(Festival.hung * 4, 30)
	for i in SKY:
		var phase := fposmod(t / 44.0 + i * 0.618034, 1.0)
		var a := i * 2.39996
		var d := 2.5 + fposmod(i * 0.381966, 1.0) * 13.0
		var at := Vector3(cos(a) * d, 1.5, sin(a) * d) + _toward * phase * CLIMB
		at += Vector3(sin(t * 0.4 + i), 0, cos(t * 0.33 + i * 1.7)) * (0.6 + phase * 2.0)
		var size := 0.95 * smoothstep(0.0, 0.04, phase) * (1.0 - smoothstep(0.86, 1.0, phase)) * (1.0 if i < up else 0.0)
		_sky.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at))


## Everything that shines at this one goes out, or comes back.
func dim(on: bool) -> void:
	for kind: String in _sets:
		for node in _sets[kind].find_children("*", "", true, false):
			if node is OmniLight3D or (node is MeshInstance3D and node.name == "Glow"):
				node.visible = not on or kind != "stars"


## Sends every wish toward the mountain (the story does).
func turn_north(on: bool) -> void:
	_toward = Vector3(0.75, 0.75, -1.9) if on else Vector3(0.05, 1.0, -0.12)


# ---- The stands ----

func _stand(kind: String) -> void:
	var a := deg_to_rad(STANDS[kind])
	var s := Node3D.new()
	s.position = Vector3(cos(a), 0, sin(a)) * STAND_RING
	s.rotation.y = atan2(-cos(a), -sin(a))   # its front looks at the fountain
	_hung.add_child(s)
	var cloth: Color = {"hang": Color("d0694c"), "wish": Color("7f6fd8"), "wisps": Color("3f9f8c")}[kind]
	var top := Palette.box(Vector3(1.7, 0.1, 0.9), WOOD, Vector3(0, 0.86, 0))
	s.add_child(top)
	s.add_child(Palette.box(Vector3(1.76, 0.5, 0.94), cloth, Vector3(0, 0.66, 0)))
	s.add_child(Palette.box(Vector3(1.78, 0.06, 0.96), Color("ffe3a0"), Vector3(0, 0.44, 0)))
	for x: float in [-0.78, 0.78]:
		s.add_child(Palette.box(Vector3(0.1, 0.42, 0.7), WOOD.darkened(0.2), Vector3(x, 0.21, 0)))
		s.add_child(Palette.cyl(0.035, 0.045, 2.3, WOOD, Vector3(x, 1.95, -0.36)))
	s.add_child(Palette.box(Vector3(1.8, 0.09, 0.09), WOOD, Vector3(0, 3.05, -0.36)))
	for i in 7:
		s.add_child(Palette.box(Vector3(0.24, 0.34, 0.03), cloth if i % 2 == 0 else Color("fff3dc"), Vector3(-0.75 + i * 0.25, 2.84, -0.36)))
	match kind:
		"hang":
			for i in 5:
				_paper(s, Vector3(-0.6 + i * 0.3, 1.12 + 0.06 * (i % 2), -0.05 + 0.18 * (i % 2)), 0.62, TINTS[i])
		"wish":
			_paper(s, Vector3(0, 1.28, 0), 1.15, Color("ffe6b0"))
			for i in 4:
				var slip := Palette.box(Vector3(0.2, 0.012, 0.32), Color("fff6e0"), Vector3(-0.62 + (i % 2) * 0.16 + (0.95 if i > 1 else 0.0), 0.92 + i * 0.012, 0.12))
				slip.rotation.y = 0.4 * i - 0.5
				s.add_child(slip)
		"wisps":
			s.add_child(Palette.cyl(0.24, 0.27, 0.5, Color("bfe7ff"), Vector3(0, 1.16, 0), true))
			s.add_child(Palette.cyl(0.2, 0.2, 0.08, WOOD, Vector3(0, 1.45, 0)))
			for i in 5:
				var at := Vector3(sin(i * 2.1) * 0.13, 1.0 + i * 0.075, cos(i * 2.1) * 0.13)
				s.add_child(Palette.cyl(0.045, 0.045, 0.09, Color("fff6c8"), at, true))
	s.add_child(_counter(kind))


## What the witch's hand finds at a stand.
func _counter(stand: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("festival", stand)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.7, 1.0)
	shape.shape = box
	body.position = Vector3(0, 0.85, 0)
	body.add_child(shape)
	return body


## Sets up one of the dressed plazas, and what moves in it.
func _dress(kind: String) -> void:
	var set := ShopInteriors.furnish((ResourceLoader.load_threaded_get(MODELS % kind) as PackedScene).instantiate(), Transform3D.IDENTITY, 1, true)
	for stand: String in STANDS:
		var a := deg_to_rad(STANDS[stand])
		var body := _counter(stand)
		body.position += Vector3(cos(a), 0, sin(a)) * STAND_RING
		body.rotation.y = atan2(-cos(a), -sin(a))
		set.add_child(body)
	add_child(set)
	_sets[kind] = set
	match kind:
		"bloom":
			set.add_child(_petals())
		"harvest":
			var at := Vector3(cos(deg_to_rad(196.0)), 0, sin(deg_to_rad(196.0))) * 10.4
			_brew = Palette.cyl(0.92, 0.92, 0.06, BREW[0], at + Vector3(0, 2.1, 0), true)
			_brew.material_override = StandardMaterial3D.new()
			_brew.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			set.add_child(_brew)
			_steam = _puffs()
			_steam.position = at + Vector3(0, 2.3, 0)
			set.add_child(_steam)
		"stars":
			_hang_teapot(set)
			for i in 9:
				var streak := Palette.box(Vector3(0.10, 0.10, 7.0), Color("fff6d8"), Vector3.ZERO, true)
				streak.material_override = _light_paint(Color("fff6d8"))
				streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				streak.visible = false
				set.add_child(streak)
				_streaks.append(streak)


func _light_paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.disable_fog = true
	return paint


## Petals coming down over the whole plaza, in no hurry.
func _petals() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 170
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.position.y = 8.5
	p.visibility_aabb = AABB(Vector3(-20, -11, -20), Vector3(40, 14, 40))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(15, 1.5, 15)
	how.direction = Vector3(0.3, -1, 0.1)
	how.spread = 14.0
	how.initial_velocity_min = 0.5
	how.initial_velocity_max = 0.95
	how.gravity = Vector3(0.05, -0.03, 0)
	how.angle_min = 0.0
	how.angle_max = 360.0
	how.angular_velocity_min = -70.0
	how.angular_velocity_max = 70.0
	how.turbulence_enabled = true
	how.turbulence_noise_strength = 0.35
	how.turbulence_noise_scale = 3.0
	how.scale_min = 0.6
	how.scale_max = 1.2
	p.process_material = how
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.13, 0.085)
	var paint := _light_paint(Color("ffc4dc"))
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf.material = paint
	p.draw_pass_1 = leaf
	return p


func _puffs() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 3.6
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	how.emission_sphere_radius = 0.6
	how.direction = Vector3.UP
	how.spread = 12.0
	how.initial_velocity_min = 0.7
	how.initial_velocity_max = 1.2
	how.gravity = Vector3(0.15, 0.1, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.35, 1.0))
	grow.add_point(Vector2(1, 0.0))
	var size := CurveTexture.new()
	size.curve = grow
	how.scale_curve = size
	p.process_material = how
	var ball := SphereMesh.new()
	ball.radius = 0.30
	ball.height = 0.60
	ball.radial_segments = 10
	ball.rings = 5
	var paint := _light_paint(Color(1, 1, 1, 0.34))
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = paint
	p.draw_pass_1 = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## The brew takes the colour of the last thing poured, and steams more the more there is of it.
func _simmer(delta: float) -> void:
	if _brew == null:
		return
	var want: Color = BREW[0] if Festival.hung == 0 else BREW[1 + (Festival.hung - 1) % (BREW.size() - 1)]
	var paint: StandardMaterial3D = _brew.material_override
	paint.albedo_color = paint.albedo_color.lerp(want, 1.0 - exp(-1.5 * delta))
	(_steam.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(paint.albedo_color.lerp(Color.WHITE, 0.45), 0.36)
	_steam.amount_ratio = clampf(0.35 + Festival.hung * 0.1, 0.0, 1.0)


func _hang_teapot(parent: Node3D) -> void:
	var sky := Node3D.new()
	sky.position = Vector3(0, 40, -46)
	sky.rotation.x = 0.62
	parent.add_child(sky)
	for p: Vector2 in TEAPOT:
		var s := Palette.cyl(0.0, 0.5, 0.5, Color("fff2c0"), Vector3(p.x, p.y, 0) * 2.6, true)
		s.mesh = SphereMesh.new()
		s.mesh.radius = 0.34
		s.mesh.height = 0.68
		s.material_override = _light_paint(Color("fff2c0"))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky.add_child(s)
		_teapot.append(s)
	for pair: Array in JOINED:
		var a: Vector2 = TEAPOT[pair[0]] * 2.6
		var b: Vector2 = TEAPOT[pair[1]] * 2.6
		var line := Palette.box(Vector3(a.distance_to(b), 0.05, 0.05), Color("bcd0ff"), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0), true)
		line.rotation.z = (b - a).angle()
		line.material_override = _light_paint(Color("8fa8e8"))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky.add_child(line)
		_threads.append(line)


## One more star of the teapot for each Star Ore, and others going by overhead.
func _shine(t: float) -> void:
	if _teapot.is_empty():
		return
	var dark := Festival.is_open()
	var lit := mini(2 + Festival.hung * 2, TEAPOT.size()) if dark else 0
	for i in _teapot.size():
		_teapot[i].visible = i < lit
		_teapot[i].scale = Vector3.ONE * (1.0 + 0.25 * sin(t * 2.0 + i * 1.7))
	for i in _threads.size():
		_threads[i].visible = JOINED[i][0] < lit and JOINED[i][1] < lit
	for i in _streaks.size():
		var span := 5.0 + i * 1.3
		var turn := floorf(t / span)
		var p := fposmod(t, span) / 1.1
		_streaks[i].visible = dark and p < 1.0
		if _streaks[i].visible:
			var h := float(hash(Vector2i(i, int(turn))) % 1000) / 1000.0
			var a := h * TAU
			var from := Vector3(cos(a) * 70.0, 62.0 + 30.0 * fposmod(h * 7.0, 1.0), sin(a) * 70.0)
			var way := Vector3(-0.8, -0.34, -0.5 + h).normalized()
			_streaks[i].position = from + way * p * 80.0
			_streaks[i].look_at(_streaks[i].global_position + way, Vector3.UP)
			_streaks[i].scale = Vector3(1, 1, maxf(sin(p * PI), 0.01))


func _paper(parent: Node3D, at: Vector3, size: float, tint: Color) -> void:
	parent.add_child(Palette.cyl(0.13 * size, 0.23 * size, 0.2 * size, tint, at + Vector3(0, 0.1 * size, 0), true))
	parent.add_child(Palette.cyl(0.23 * size, 0.13 * size, 0.2 * size, tint, at - Vector3(0, 0.1 * size, 0), true))
	parent.add_child(Palette.cyl(0.14 * size, 0.14 * size, 0.04 * size, WOOD, at + Vector3(0, 0.22 * size, 0)))


# ---- Wisps ----

func _wisp(i: int) -> Node3D:
	var w := Node3D.new()
	w.visible = false
	add_child(w)
	var core := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 10
	ball.rings = 5
	core.mesh = ball
	core.material_override = Palette.toon(Color("eafff4"), 1.0, true)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(core)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	halo.mesh = quad
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(TINTS[3 + i % 2], 0.75), Color(TINTS[3 + i % 2], 0.0)])
	var disc := GradientTexture2D.new()
	disc.gradient = ramp
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	disc.width = 64
	disc.height = 64
	glow.albedo_texture = disc
	halo.material_override = glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(halo)
	return w


func playing() -> bool:
	return _left > 0.0


func start_wisps() -> void:
	if playing():
		return
	_left = Festival.about().game.time
	_count = 0
	for w in _out():
		_scatter(w)
		w.visible = true
	Sound.play("hand_bell", -8.0)
	told.emit(Festival.about().game.start)


## What today's game sends out: the wisps, or petals, toadlets or stars, made the first time they are wanted.
func _out() -> Array:
	var style: String = Festival.about().game.style
	if style == "drift":
		return _wisps
	if not _loose.has(style):
		var model: PackedScene = load(MODELS % GAME[style])
		_loose[style] = []
		for i in ({"fall": 20, "flee": 9, "land": 6} as Dictionary)[style]:
			var w := Node3D.new()
			w.add_child(ShopInteriors.furnish(model.instantiate(), Transform3D.IDENTITY, 1, style == "flee"))
			if style == "land":
				var mark := MeshInstance3D.new()
				mark.name = "Mark"
				mark.top_level = true
				var hoop := TorusMesh.new()
				hoop.inner_radius = 0.86
				hoop.outer_radius = 1.0
				mark.mesh = hoop
				mark.material_override = _light_paint(Color("ffe79a"))
				mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.add_child(mark)
			w.visible = false
			add_child(w)
			_loose[style].append(w)
	return _loose[style]


func _scatter(w: Node3D) -> void:
	var a := randf() * TAU
	var home := Vector3(cos(a), 0, sin(a)) * randf_range(4.6, 12.6)
	w.set_meta("phase", randf() * TAU)
	match Festival.about().game.style:
		"drift":
			w.set_meta("home", Vector3(cos(a), 0, sin(a)) * randf_range(4.2, 13.0) + Vector3(0, randf_range(0.8, 1.9), 0))
		"fall":
			w.set_meta("home", home)
			w.position = home + Vector3(0, randf_range(5.0, 11.0), 0)
		"flee":
			w.position = home
		"land":
			w.set_meta("home", home)
			w.set_meta("wait", FALL + randf_range(0.2, 2.6))


func _play(delta: float, t: float) -> void:
	_left -= delta
	var her := player.global_position - global_position
	var hands := her + Vector3(0, 1.0, 0)
	for w: Node3D in _out():
		var phase: float = w.get_meta("phase")
		var got := false
		match Festival.about().game.style:
			"drift":
				w.position = w.get_meta("home") + Vector3(sin(t * 0.9 + phase) * 1.1, sin(t * 1.7 + phase) * 0.3, cos(t * 0.7 + phase * 2.0) * 1.1)
				got = w.position.distance_to(hands) < REACH
			"fall":
				w.position.y -= delta * 1.9
				var home: Vector3 = w.get_meta("home")
				w.position.x = home.x + sin(t * 1.4 + phase) * 0.7
				w.position.z = home.z + cos(t * 1.1 + phase) * 0.5
				w.rotation = Vector3(sin(t * 2.0 + phase) * 0.6, t + phase, cos(t * 1.6 + phase) * 0.6)
				got = w.position.y < 2.4 and Vector2(w.position.x - her.x, w.position.z - her.z).length() < 1.2
				if w.position.y < 0.05 and not got:
					_scatter(w)
			"flee":
				var away := Vector3(w.position.x - her.x, 0, w.position.z - her.z)
				got = away.length() < 1.05 and her.y < 1.5
				var go := Vector3(sin(t * 0.5 + phase), 0, cos(t * 0.4 + phase * 1.7)) * 0.9
				if away.length() < 4.2:
					go = away.normalized().rotated(Vector3.UP, sin(t * 2.2 + phase) * 0.7) * 5.6
				var next := w.position + go * delta
				var out := Vector2(next.x, next.z).length()
				if out < 4.0 or out > 13.4:   # round the fountain or along the edge, never through
					var side := Vector3(-w.position.z, 0, w.position.x).normalized()
					next = w.position + side * signf(side.dot(go) + 0.001) * go.length() * delta
					next = next.normalized() * clampf(next.length(), 4.0, 13.4)
				if next.distance_to(w.position) > 0.001:
					w.rotation.y = lerp_angle(w.rotation.y, atan2(next.x - w.position.x, next.z - w.position.z), 1.0 - exp(-10.0 * delta))
				w.position = Vector3(next.x, absf(sin(t * (9.0 if away.length() < 4.2 else 4.0) + phase)) * (0.34 if away.length() < 4.2 else 0.12), next.z)
			"land":
				var left: float = w.get_meta("wait") - delta
				w.set_meta("wait", left)
				var home: Vector3 = w.get_meta("home")
				var p := clampf(1.0 - left / FALL, 0.0, 1.0)
				w.visible = left < FALL
				w.position = home + Vector3(5.0, 22.0, -7.0) * (1.0 - p) + Vector3(0, 0.5, 0)
				w.rotation.z = t * 5.0
				var mark: MeshInstance3D = w.get_node("Mark")
				mark.visible = w.visible
				mark.global_position = global_position + home + Vector3(0, 0.07, 0)
				mark.scale = Vector3(1, 0.35, 1) * lerpf(2.3, 1.15, p)
				if left <= 0.0:
					got = Vector2(home.x - her.x, home.z - her.z).length() < 1.6
					if not got:
						_scatter(w)
		if got:
			_count += 1
			Sound.play("done", -5.0, 0.9 + mini(_count, 20) * 0.03)
			_scatter(w)
	told.emit("%s  %d   ·   %d s left" % [Festival.about().game.word, _count, ceili(_left)])
	if _left <= 0.0:
		_finish()


func _finish() -> void:
	_left = 0.0
	for w in _wisps:
		w.visible = false
	for kind in _loose:
		for w: Node3D in _loose[kind]:
			w.visible = false
			if w.has_node("Mark"):
				w.get_node("Mark").visible = false
	var got := Festival.caught(_count)
	Sound.play("cheer", -9.0)
	var words: String = Festival.about().game.end % _count
	if not got.is_empty():
		var parts := []
		for item in got:
			parts.append("%d %s" % [got[item], Factory.ITEMS[item].name])
		words += " You win %s" % " and ".join(parts)
	told.emit(words)
