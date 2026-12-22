class_name SpellLight
extends Node3D
## What a spell looks like: motes off the wand's tip while she moves it, a spark that flies to where it
## is meant, and what it does there: a ring of light under something new, a puff where something was,
## motes that come to her hand when she gathers, a splash of colour where she paints.

const GLOWS := {"place": Color("12c98a"), "remove": Color("ff8420"), "gather": Color("ffc21c"), "paint": Color("ffffff"), "trace": Color("3f7dff"), "attack": Color("ff33bd"), "offer": Color("ffb81c")}
const FLY := 26.0
const MOTES := 5

static var _star: ArrayMesh
static var _looks: Dictionary = {}    # colour -> material


static func star() -> ArrayMesh:
	if _star == null:   # a little four-pointed glint, seen from any side
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 4:
			var a := k * TAU / 4.0
			var tip := Vector3(cos(a), sin(a), 0)
			var l := Vector3(cos(a + PI / 4.0), sin(a + PI / 4.0), 0) * 0.24
			var r := Vector3(cos(a - PI / 4.0), sin(a - PI / 4.0), 0) * 0.24
			for v: Vector3 in [Vector3.ZERO, r, tip, Vector3.ZERO, tip, l]:
				st.set_color(Color(1.7, 1.7, 1.7) if v == Vector3.ZERO else Color.WHITE)   # palest in the middle
				st.add_vertex(v)
		_star = st.commit()
	return _star


static func paint(color: Color) -> StandardMaterial3D:
	if not _looks.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = color
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_looks[color] = mat
	return _looks[color]


## A trail of motes, to hang on the wand.
static func trail() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 36
	p.lifetime = 0.55
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var way := _motes(0.05, 0.35, Vector3(0, -0.5, 0))
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.015
	p.process_material = way
	p.draw_pass_1 = _star_of(0.045)
	return p


static func _star_of(size: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(star(), 0, Transform3D(Basis().scaled(Vector3.ONE * size), Vector3.ZERO))
	return st.commit()


static func _motes(slow: float, quick: float, fall: Vector3) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = slow
	m.initial_velocity_max = quick
	m.gravity = fall
	m.angle_min = 0.0
	m.angle_max = 90.0
	m.angular_velocity_min = -160.0
	m.angular_velocity_max = 160.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	var size := Curve.new()
	size.add_point(Vector2(0, 0.3))
	size.add_point(Vector2(0.2, 1.0))
	size.add_point(Vector2(1, 0.0))
	var curve := CurveTexture.new()
	curve.curve = size
	m.scale_curve = curve
	return m


## Sends what she cast on its way from `hand` (asked again when it leaves) to `at`.
func send(how: String, hand: Node3D, at: Vector3, color: Color) -> void:
	if how == "gather":
		_call_over(hand, at, color)
		return
	if how == "paint":
		_burst(at, color, 26, 0.6, 1.9, Vector3(0, -3.5, 0), 0.10)
		return
	var from := hand.global_position
	var spark := _mote(from, color, 0.13 if how == "attack" else 0.10)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 3.0
	light.light_energy = 0.9
	spark.add_child(light)
	var side := (at - from).cross(Vector3.UP).normalized() * randf_range(-0.12, 0.12) + Vector3(0, 0.0 if how == "attack" else 0.22, 0)
	var long := from.distance_to(at)
	var tw := spark.create_tween()
	tw.tween_method(func(k: float): spark.global_position = from.lerp(at, k) + side * long * sin(PI * k) * 0.5, 0.0, 1.0, clampf(long / FLY, 0.06, 0.6))
	tw.tween_callback(_land.bind(how, at, color))
	tw.tween_property(light, "light_energy", 0.0, 0.18)
	tw.parallel().tween_property(spark, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(spark.queue_free)


func _land(how: String, at: Vector3, color: Color) -> void:
	match how:
		"place":
			_ring(at, color, 1.5)
			_burst(at, color, 16, 0.3, 1.1, Vector3(0, 1.4, 0), 0.08)
		"remove":
			_burst(at, color, 30, 0.8, 2.2, Vector3(0, 0.9, 0), 0.11)
		"trace":
			_ring(at, color, 2.2)
		_:
			_burst(at, color, 20, 0.8, 2.4, Vector3(0, -2.0, 0), 0.10)


func _mote(at: Vector3, color: Color, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _star_of(size)
	mi.material_override = paint(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	return mi


## Motes that rise from a thing and come to her hand.
func _call_over(hand: Node3D, at: Vector3, color: Color) -> void:
	for i in MOTES:
		var off := Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.3), randf_range(-0.35, 0.35))
		var mote := _mote(at + off, color, randf_range(0.05, 0.09))
		var start := at + off
		var lift := Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 0.9), randf_range(-0.4, 0.4))
		mote.scale = Vector3.ZERO
		var tw := mote.create_tween()
		tw.tween_property(mote, "scale", Vector3.ONE, 0.08).set_delay(i * 0.03)
		tw.tween_method(func(k: float):
			if is_instance_valid(hand):
				mote.global_position = start.lerp(hand.global_position, k * k) + lift * sin(PI * k), 0.0, 1.0, 0.34)
		tw.tween_property(mote, "scale", Vector3.ZERO, 0.08)
		tw.tween_callback(mote.queue_free)


func _burst(at: Vector3, color: Color, amount: int, slow: float, quick: float, fall: Vector3, size: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.92
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = _motes(slow, quick, fall)
	p.draw_pass_1 = _star_of(size)
	p.material_override = paint(color)
	add_child(p)
	p.global_position = at + Vector3(0, 0.1, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A ring of light that opens over the ground and goes.
func _ring(at: Vector3, color: Color, reach: float) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	mi.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, 0.85)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(0.2, 0.25, 0.2)
	add_child(mi)
	mi.global_position = at + Vector3(0, 0.08, 0)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(reach, 0.25, reach), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.42)
	tw.tween_callback(mi.queue_free)
