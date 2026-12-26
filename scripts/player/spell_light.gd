class_name SpellLight
extends Node3D
## What a spell looks like: motes off the wand's tip while she moves it, a spark that flies to where it
## is meant, and what it does there: a ring of light under something new, a puff where something was,
## motes that come to her hand when she gathers, a splash of colour where she paints.

const GLOWS := {"place": Color("12c98a"), "remove": Color("ff8420"), "gather": Color("ffc21c"), "paint": Color("ffffff"), "trace": Color("3f7dff"), "attack": Color("ff33bd"), "offer": Color("ffb81c")}
const CARGO := preload("res://scripts/factory/cargo_mesh.gd")
const FLY := 26.0
const MOTES := 10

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
func send(how: String, hand: Node3D, at: Vector3, color: Color, item := "") -> void:
	if how == "gather":
		_call_over(hand, at, color, item)
		return
	if how == "attack":
		_bolt(hand.global_position, at, color)
		return
	if how == "paint":
		_burst(at, color, 26, 0.6, 1.9, Vector3(0, -3.5, 0), 0.10)
		return
	var from := hand.global_position
	var spark := _mote(from, color, 0.10)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 3.0
	light.light_energy = 0.9
	spark.add_child(light)
	var side := (at - from).cross(Vector3.UP).normalized() * randf_range(-0.12, 0.12) + Vector3(0, 0.22, 0)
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


## While she winds up: a small circle at the tip of the wand for a bolt, or one round whatever she is calling.
func gather_up(how: String, tip: Node3D, at: Vector3, color: Color) -> void:
	if not how in ["attack", "gather"]:
		return
	var bolt := how == "attack"
	var disc := Arcane.seal(color if bolt else Arcane.GOLD)
	add_child(disc)
	var goes := (at - tip.global_position).normalized()
	var lie := Basis(Quaternion(Vector3.UP, goes)) if bolt and goes.y > -0.99 else Basis()
	var wide := 0.27 if bolt else 0.38
	var long := 0.62 if bolt else 0.95
	var tw := disc.create_tween()
	tw.tween_method(func(k: float):
		var t := k * long
		var gone := smoothstep(0.42 if bolt else 0.60, 1.0, k)
		if is_instance_valid(tip) and bolt and t < SpellPose.RELEASE.attack:
			disc.global_position = tip.global_position + goes * 0.16
		elif not bolt:
			disc.global_position = at + Vector3(0, 0.05 + 0.45 * smoothstep(0.2, 0.8, k), 0)
		disc.global_basis = lie.scaled_local(Vector3.ONE * wide * (0.55 + 0.45 * smoothstep(0.0, 0.3, k) + gone * (1.1 if bolt else -0.5)))
		Arcane._say(disc, smoothstep(0.10 if bolt else 0.0, 0.24, t), (1.0 - gone) * 0.9 * smoothstep(0.09 if bolt else -0.01, 0.17 if bolt else 0.0, t), maxf(1.0 - absf(t - SpellPose.RELEASE[how]) / 0.12, 0.0), t * (9.0 if bolt else 4.0)), 0.0, 1.0, long)
	tw.tween_callback(disc.queue_free)


## Straight at it: a bright heart with a tail of motes, and two sparks that wind round it on the way.
func _bolt(from: Vector3, at: Vector3, color: Color) -> void:
	var heart := _mote(from, color.lightened(0.25), 0.25)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 4.0
	light.light_energy = 1.4
	heart.add_child(light)
	var tail := trail()
	tail.amount = 44
	tail.lifetime = 0.45
	tail.material_override = paint(color)
	tail.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	heart.add_child(tail)
	tail.emitting = true
	var twins := [_mote(from, color, 0.09), _mote(from, color.lightened(0.5), 0.07)]
	var goes := (at - from).normalized()
	var side := goes.cross(Vector3.UP).normalized() if absf(goes.y) < 0.98 else Vector3.RIGHT
	var up := side.cross(goes)
	var far := from.distance_to(at)
	var tw := heart.create_tween()
	tw.tween_method(func(k: float):
		var here := from.lerp(at, k)
		heart.global_position = here
		for i in 2:
			var a := k * far * 1.9 + PI * i
			twins[i].global_position = here + (side * cos(a) + up * sin(a)) * 0.24 * sin(PI * clampf(k, 0.04, 0.96)), 0.0, 1.0, clampf(far / FLY, 0.09, 0.7))
	tw.tween_callback(func():
		tail.emitting = false
		heart.mesh = null
		for one: Node3D in twins:
			one.queue_free()
		_struck(at, goes, color))
	tw.tween_property(light, "light_energy", 0.0, 0.3).from(3.2)
	tw.tween_interval(0.3)
	tw.tween_callback(heart.queue_free)


## Where it lands it opens like a flower: a seal turned toward her, petals of light, and motes that drift up after.
func _struck(at: Vector3, goes: Vector3, color: Color) -> void:
	var disc := Arcane.seal(color)
	add_child(disc)
	disc.global_position = at - goes * 0.12
	var lie := Basis(Quaternion(Vector3.UP, -goes)) if goes.y < 0.99 else Basis()
	var tw := disc.create_tween()
	tw.tween_method(func(k: float):
		disc.global_basis = lie.scaled_local(Vector3.ONE * (0.25 + 0.75 * (1.0 - pow(1.0 - k, 3.0))))
		Arcane._say(disc, 1.0, 1.0 - k * k, 1.0 - k, k * 2.4), 0.0, 1.0, 0.5)
	tw.tween_callback(disc.queue_free)
	var side := lie.x
	var over := lie.z
	for i in 8:
		var way := side * cos(i * TAU / 8.0) + over * sin(i * TAU / 8.0)
		var petal := _mote(at, color.lightened(0.3 * (i % 2)), 0.15)
		var fall := petal.create_tween()
		fall.tween_property(petal, "global_position", at + way * 0.85 - goes * 0.25, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		fall.tween_property(petal, "global_position", at + way * 1.0 - goes * 0.25 + Vector3(0, -0.25, 0), 0.36)
		fall.parallel().tween_property(petal, "scale", Vector3.ZERO, 0.36)
		fall.tween_callback(petal.queue_free)
	_burst(at, color, 26, 0.8, 2.6, Vector3(0, -2.0, 0), 0.09)
	_burst(at, color.lightened(0.4), 12, 0.2, 0.6, Vector3(0, 1.0, 0), 0.06)


## The thing itself comes up out of the ground, turns once in the light and flies to her hand, with motes winding after it.
func _call_over(hand: Node3D, at: Vector3, color: Color, item: String) -> void:
	if item != "":
		var thing := MeshInstance3D.new()
		thing.mesh = CARGO.for_item(item, Factory.ITEMS[item].color)
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(thing)
		thing.global_position = at
		thing.scale = Vector3.ONE * 0.01
		var up := at + Vector3(0, 0.45, 0)
		var come := thing.create_tween()
		come.tween_property(thing, "global_position", up, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		come.parallel().tween_property(thing, "scale", Vector3.ONE * 0.9, 0.2)
		come.parallel().tween_property(thing, "rotation:y", TAU * 0.6, 0.24)
		come.tween_method(func(k: float):
			if is_instance_valid(hand):
				thing.global_position = up.lerp(hand.global_position + Vector3(0, 0.08, 0), k * k * (3.0 - 2.0 * k)) + Vector3(0, 0.10 * sin(PI * k), 0)
				thing.rotation.y = TAU * (0.6 + k)
				thing.scale = Vector3.ONE * lerpf(0.9, 0.32, k), 0.0, 1.0, 0.34)
		come.tween_callback(func():
			if is_instance_valid(hand):
				_burst(hand.global_position, color, 14, 0.2, 0.9, Vector3(0, 0.8, 0), 0.05))
		come.tween_property(thing, "scale", Vector3.ONE * 0.01, 0.16)
		come.tween_callback(thing.queue_free)
	for i in MOTES:
		var by := i * TAU / MOTES
		var mote := _mote(at, color if i % 2 else color.lightened(0.4), randf_range(0.05, 0.09))
		mote.scale = Vector3.ONE * 0.01
		var tw := mote.create_tween()
		tw.tween_property(mote, "scale", Vector3.ONE, 0.08).set_delay(i * 0.02)
		tw.tween_method(func(k: float):
			if is_instance_valid(hand):
				var a := by + k * TAU * 1.4
				mote.global_position = (at + Vector3(0, 0.75 * minf(k * 2.2, 1.0), 0)).lerp(hand.global_position, smoothstep(0.42, 1.0, k)) + Vector3(cos(a), 0, sin(a)) * 0.42 * (1.0 - k), 0.0, 1.0, 0.56)
		tw.tween_property(mote, "scale", Vector3.ONE * 0.01, 0.08)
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
