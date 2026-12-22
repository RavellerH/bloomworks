class_name FestivalView
extends Node3D
## The Lantern Festival on the plaza: rings of lanterns hovering round the fountain, the three
## stands, the wishes climbing into the dark, and the wisps the witch chases.

signal told(text: String)

const RINGS := [[4.4, 4.6, 14], [7.6, 5.6, 20], [11.2, 6.8, 26]]   # radius, height, lanterns
const TINTS := [Color("ffd27a"), Color("ffb27a"), Color("ff9fb8"), Color("c9b6ff"), Color("9fe0ff")]
const SKY := 170                 # wish lanterns in the air once the night is full
const CLIMB := 46.0              # how high they go before they are out of sight
const STANDS := {"hang": 158.0, "wish": 22.0, "wisps": 270.0}   # degrees round the plaza; 90 is south
const STAND_RING := 8.6
const WISPS := 14
const REACH := 1.35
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
	_hung.visible = Festival.hanging()
	_hung.process_mode = Node.PROCESS_MODE_INHERIT if _hung.visible else Node.PROCESS_MODE_DISABLED
	for body: StaticBody3D in _hung.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 1 if _hung.visible else 0
	_sky_node.visible = Festival.is_open()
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
	if not Festival.hanging():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 420.0:
		return
	var t := Time.get_ticks_msec() * 0.001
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
	if _left > 0.0:
		_chase(delta, t)


## Wishes let go one after another, more of them as the night goes on.
func _drift(t: float) -> void:
	var share := clampf((Town.hour() - Festival.OPENS - 0.6) / 2.2, 0.0, 1.0)
	var up := int(SKY * share) + mini(Festival.hung * 4, 30)
	for i in SKY:
		var phase := fposmod(t / 44.0 + i * 0.618034, 1.0)
		var a := i * 2.39996
		var d := 2.5 + fposmod(i * 0.381966, 1.0) * 13.0
		var at := Vector3(cos(a) * d, 1.5, sin(a) * d) + _toward * phase * CLIMB
		at += Vector3(sin(t * 0.4 + i), 0, cos(t * 0.33 + i * 1.7)) * (0.6 + phase * 2.0)
		var size := 0.95 * smoothstep(0.0, 0.04, phase) * (1.0 - smoothstep(0.86, 1.0, phase)) * (1.0 if i < up else 0.0)
		_sky.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at))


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
	var body := StaticBody3D.new()
	body.set_meta("festival", kind)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.7, 1.0)
	shape.shape = box
	body.position = Vector3(0, 0.85, 0)
	body.add_child(shape)
	s.add_child(body)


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
	_left = Festival.WISP_TIME
	_count = 0
	for w in _wisps:
		_scatter(w)
		w.visible = true
	told.emit("Catch the wisps! Walk or run into them")


func _scatter(w: Node3D) -> void:
	var a := randf() * TAU
	w.set_meta("home", Vector3(cos(a), 0, sin(a)) * randf_range(4.2, 13.0) + Vector3(0, randf_range(0.8, 1.9), 0))
	w.set_meta("phase", randf() * TAU)


func _chase(delta: float, t: float) -> void:
	_left -= delta
	var hands := player.global_position + Vector3(0, 1.0, 0) - global_position
	for w in _wisps:
		var phase: float = w.get_meta("phase")
		w.position = w.get_meta("home") + Vector3(sin(t * 0.9 + phase) * 1.1, sin(t * 1.7 + phase) * 0.3, cos(t * 0.7 + phase * 2.0) * 1.1)
		if w.position.distance_to(hands) < REACH:
			_count += 1
			_scatter(w)
	told.emit("Wisps  %d   ·   %d s left" % [_count, ceili(_left)])
	if _left <= 0.0:
		_finish()


func _finish() -> void:
	_left = 0.0
	for w in _wisps:
		w.visible = false
	var got := Festival.caught(_count)
	var words := "%d wisps!" % _count
	if not got.is_empty():
		var parts := []
		for item in got:
			parts.append("%d %s" % [got[item], Factory.ITEMS[item].name])
		words += " You win %s" % " and ".join(parts)
	told.emit(words)
