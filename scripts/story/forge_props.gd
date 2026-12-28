class_name ForgeProps
extends Node3D
## The old forge on the east lip of the Ember Crater (Chapter Two): four vents that breathe in an
## order, each with a bell to answer it, the forge that opens when they are answered, and the basin
## where something is finally given back.

const BRICK := Color("5a4650")
const IRON := Color("3b3444")
const BRASS := Color("d9a441")
const HOT := Color("ff8a3c")
const CALM := Color("8fe0ff")
const TINTS := [Color("ff8fb0"), Color("ffd24a"), Color("6fe0c8"), Color("a98bff")]
const VENTS := [Vector3(1.4, 0, 5.2), Vector3(-0.9, 0, 1.9), Vector3(-0.9, 0, -1.9), Vector3(1.4, 0, -5.2)]
const QUIET := 3.2          # after an answer the vents hold their breath this long

var _bells: Array[Node3D] = []
var _throats: Array[MeshInstance3D] = []
var _flares: Array[OmniLight3D] = []
var _puffs: Array[CPUParticles3D] = []
var _swing: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _pips: Array[MeshInstance3D] = []
var _doors: Array[Node3D] = []
var _mouth: MeshInstance3D
var _mouth_light: OmniLight3D
var _page: Node3D
var _basin_body: StaticBody3D   # first the page floats over it, then it takes the potions
var _pool: MeshInstance3D
var _pool_light: OmniLight3D
var _flowers: Node3D
var _hold := 0.0
var _beat := -1
var _open := 0.0


func _ready() -> void:
	var s: Array = Island.PEAK_SITES.forge
	position = Vector3(s[0].x, s[2], s[0].y)
	_ground()
	_forge(_group(Vector3(-6.4, 0, 0)))
	for i in 4:
		_vent(i, _group(VENTS[i]))
	_basin(_group(Vector3(-3.4, 0, 0)))
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var size := mi.get_aabb().size
		mi.visibility_range_end = clampf(maxf(size.x, maxf(size.y, size.z)) * 160.0, 60.0, 400.0)
	Chapter.changed.connect(_refresh)
	Chapter.rang.connect(_on_rang)
	_refresh()
	_open = 1.0 if StoryState.has_flag("forge_answered") else 0.0


func _refresh() -> void:
	var answered := StoryState.has_flag("forge_answered")
	for i in _pips.size():
		var lit := answered or i < Chapter.answered.size()
		_pips[i].material_override = Palette.toon(BRASS.lightened(0.2) if lit else IRON, 1.0, lit)
	_page.visible = answered and not StoryState.has_flag("page_2")
	_basin_body.set_meta("story", "basin" if StoryState.has_flag("page_2") else "page2")
	calm(StoryState.has_flag("chapter_2"), 0.0)


## The forge after it has been given something: a cool flame, a full basin, flowers of light.
func calm(on: bool, seconds: float) -> void:
	_mouth.material_override = Palette.toon(CALM if on else HOT, 1.0, true)
	_mouth_light.light_color = CALM if on else HOT
	_pool.visible = on
	_pool_light.visible = on
	_flowers.visible = on
	if on and seconds > 0.0:
		for part: Node3D in [_pool, _flowers]:
			part.scale = Vector3(0.01, 0.01, 0.01)
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(part, "scale", Vector3.ONE, seconds)


## What was poured in runs off through the cracks in the floor, and down.
func run_down() -> void:
	var from := global_position + Vector3(-3.4, 0.16, 0)
	for i in 4:
		var to: Vector3 = global_position + VENTS[i] + Vector3(0, 0.16, 0)
		LightThread.run(self, from, to, CALM, 1.6, 0.04, 0.12, i * 0.12)
		LightThread.run(self, to, to - Vector3(0, 5, 0), CALM, 1.0, 0.0, 0.12, 1.5 + i * 0.12)


## The ground gives one beat; the vents let go of their steam; and then it's only warm.
func answer() -> void:
	for i in 4:
		_flares[i].light_energy = 9.0
		var ring := MeshInstance3D.new()
		var round_it := TorusMesh.new()
		round_it.inner_radius = 0.93
		round_it.outer_radius = 1.0
		round_it.rings = 48
		ring.mesh = round_it
		ring.material_override = Palette.toon(HOT.lerp(Color.WHITE, 0.4), 1.0, true)
		ring.position = VENTS[i] + Vector3(0, 0.18, 0)
		ring.transparency = 0.3
		add_child(ring)
		var tw := create_tween().set_parallel()
		tw.tween_property(ring, "scale", Vector3(3.4, 0.4, 3.4), 1.1)
		tw.tween_property(ring, "transparency", 1.0, 1.1)
		tw.chain().tween_callback(ring.queue_free)
	await get_tree().create_timer(0.9).timeout
	for i in 4:
		_breathe(i)
	await get_tree().create_timer(1.9).timeout
	calm(true, 2.6)


func _on_rang(vent: int, right: bool) -> void:
	_hold = QUIET
	_swing[vent] = 0.0
	_breathe(vent)
	if right:
		LightThread.run(self, _throats[vent].global_position + Vector3(0, 0.4, 0), _mouth_light.global_position, Color("ff9a5a"), 0.7, 1.2, 0.07)
	else:
		for i in 4:
			_puffs[i].restart()


func _breathe(i: int) -> void:
	_puffs[i].restart()
	_flares[i].light_energy = 5.0


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 140.0:
		return
	_hold = maxf(_hold - delta, 0.0)
	var answered := StoryState.has_flag("forge_answered")
	var beat := Chapter.breath(t) if not answered and _hold == 0.0 else -1
	if beat != _beat:
		_beat = beat
		if beat >= 0:
			_breathe(beat)
			_swing[beat] = maxf(_swing[beat], 1.6)
	for i in 4:
		_flares[i].light_energy = move_toward(_flares[i].light_energy, 0.25, delta * 6.5)
		var glow := clampf(_flares[i].light_energy / 5.0, 0.0, 1.0)
		_throats[i].scale = Vector3.ONE * (0.72 + glow * 0.42)
		_swing[i] += delta
		_bells[i].rotation.z = sin(_swing[i] * 9.0) * 0.55 * exp(-_swing[i] * 1.5)
	_open = move_toward(_open, 1.0 if answered else 0.0, delta * 0.5)
	for k in 2:
		_doors[k].rotation.y = (-1.0 if k == 0 else 1.0) * smoothstep(0.0, 1.0, _open) * 2.0
	_mouth_light.light_energy = (1.2 + 2.6 * _open) * (0.8 + 0.2 * sin(t * 2.1))
	_page.position.y = 1.55 + sin(t * 1.6) * 0.08
	_page.rotation.y = t * 0.7
	_pool_light.light_energy = 1.5 + 0.4 * sin(t * 1.7)


func _group(at: Vector3, parent: Node3D = self, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _solid(size: Vector3, at: Vector3, parent: Node3D, story := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("story" if story != "" else "piece_key", story if story != "" else "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	parent.add_child(body)
	return body


## Brickwork no moss has settled on.
func _bare(base: Color, joints: Color) -> ShaderMaterial:
	var skin: ShaderMaterial = Motifs.material("brick", base, joints).duplicate()
	skin.set_shader_parameter("mossy", 0.0)
	return skin


func _light(color: Color, energy: float, reach: float, at: Vector3, parent: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	parent.add_child(l)
	return l


## A worn round floor of slabs, with a channel running from the vents to the forge.
func _ground() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for ring in 4:
		var r := 1.5 + ring * 1.9
		var n := 6 + ring * 6
		for i in n:
			if rng.randf() < 0.13 * ring:
				continue
			var a := TAU * (i + 0.5 * (ring % 2)) / n
			var slab := Palette.box(Vector3(1.55, 0.16, 1.62 * r * TAU / n / 1.75), BRICK.lerp(Color("8a7480"), rng.randf() * 0.6), Vector3(cos(a) * r, rng.randf_range(0.0, 0.05), sin(a) * r))
			slab.rotation.y = -a
			add_child(slab)
	for v: Vector3 in VENTS:
		var to := Vector3(-3.4, 0, 0) - v
		var run := Palette.box(Vector3(to.length() - 1.6, 0.03, 0.12), HOT.darkened(0.2), v + to * 0.5 + Vector3(0, 0.125, 0), true)
		run.rotation.y = atan2(-to.z, to.x)
		add_child(run)


## A squat brick dome with an iron-doored mouth, a crooked chimney and five studs over the arch.
func _forge(f: Node3D) -> void:
	var skin := _bare(BRICK, Color("7d6470"))
	for part: Array in [[2.5, 2.9, 1.3, 0.65], [2.2, 2.5, 0.9, 1.75], [1.5, 2.2, 0.8, 2.6], [0.8, 1.5, 0.5, 3.25]]:
		var course := Palette.cyl(part[0], part[1], part[2], BRICK, Vector3(-0.6, part[3], 0))
		course.material_override = skin
		f.add_child(course)
	for part: Array in [[0.62, 0.72, 2.2, Vector3(-1.5, 3.9, 0.3), 0.08], [0.8, 0.8, 0.3, Vector3(-1.6, 5.05, 0.3), 0.08]]:
		var flue := Palette.cyl(part[0], part[1], part[2], BRICK, part[3])
		flue.material_override = skin
		flue.rotation.z = part[4]
		f.add_child(flue)
	# The mouth: a deep dark arch, the fire behind, and two iron leaves over it.
	f.add_child(Palette.box(Vector3(1.6, 2.1, 2.5), IRON, Vector3(1.55, 1.05, 0)))
	var crown := Palette.cyl(1.25, 1.25, 1.6, IRON, Vector3(1.55, 2.05, 0))
	crown.rotation.z = PI / 2.0
	f.add_child(crown)
	f.add_child(Palette.box(Vector3(0.1, 1.85, 1.8), Color("1d1420"), Vector3(2.34, 1.0, 0)))
	_mouth = Palette.box(Vector3(0.1, 1.5, 1.5), HOT, Vector3(2.38, 0.95, 0), true)
	f.add_child(_mouth)
	for k in 5:
		var a := lerpf(0.25, PI - 0.25, k / 4.0)
		var pip := Palette.cyl(0.11, 0.11, 0.1, IRON, Vector3(2.4, 2.05 + sin(a) * 1.02, cos(a) * 1.02))
		pip.rotation.z = PI / 2.0
		f.add_child(pip)
		_pips.append(pip)
	for side: float in [-1.0, 1.0]:
		var hinge := _group(Vector3(2.46, 0.98, side * 0.92), f)
		hinge.add_child(Palette.box(Vector3(0.1, 1.86, 0.91), IRON.lightened(0.1), Vector3(0, 0, -side * 0.46)))
		for y: float in [-0.6, 0.6]:
			hinge.add_child(Palette.box(Vector3(0.13, 0.12, 0.88), BRASS.darkened(0.15), Vector3(0.01, y, -side * 0.46)))
		var ring := Palette.cyl(0.1, 0.1, 0.05, BRASS, Vector3(0.09, 0, -side * 0.78))
		ring.rotation.z = PI / 2.0
		hinge.add_child(ring)
		_doors.append(hinge)
	_mouth_light = _light(HOT, 1.2, 11.0, Vector3(3.4, 1.4, 0), f)
	_solid(Vector3(5.0, 4.0, 5.0), Vector3(-0.8, 2.0, 0), f)
	_page = _group(Vector3(3.0, 1.55, 0), f)
	_page.add_child(Palette.box(Vector3(0.42, 0.56, 0.02), Color("fff0c8"), Vector3.ZERO, true))
	for k in 5:
		_page.add_child(Palette.box(Vector3(0.3 - (k % 2) * 0.06, 0.025, 0.03), Color("6b4a3a"), Vector3(0, 0.18 - k * 0.085, 0)))
	_light(Color("ffe0a0"), 1.4, 5.0, Vector3.ZERO, _page)


## A ring of blackened stones round a glowing throat, and a bell on an iron crook beside it.
func _vent(i: int, v: Node3D) -> void:
	for k in 9:
		var a := TAU * k / 9.0
		var stone := Palette.box(Vector3(0.4, 0.3 + 0.1 * (k % 3), 0.34), BRICK.darkened(0.15 + 0.1 * (k % 2)), Vector3(cos(a) * 0.72, 0.18, sin(a) * 0.72))
		stone.rotation = Vector3(0.1 * (k % 2), -a, 0.12)
		v.add_child(stone)
	v.add_child(Palette.cyl(0.62, 0.62, 0.1, Color("1d1420"), Vector3(0, 0.12, 0)))
	var throat := Palette.cyl(0.46, 0.5, 0.06, HOT, Vector3(0, 0.2, 0), true)
	v.add_child(throat)
	_throats.append(throat)
	_flares.append(_light(TINTS[i].lerp(HOT, 0.35), 0.25, 5.5, Vector3(0, 0.9, 0), v))
	_puffs.append(_puff(v, TINTS[i]))
	# The crook stands on the far side, so the bell hangs over the vent.
	v.add_child(Palette.cyl(0.06, 0.09, 2.7, IRON, Vector3(-0.95, 1.35, 0)))
	v.add_child(Palette.box(Vector3(1.05, 0.09, 0.09), IRON, Vector3(-0.47, 2.68, 0)))
	var brace := Palette.box(Vector3(0.6, 0.07, 0.07), IRON, Vector3(-0.72, 2.45, 0))
	brace.rotation.z = 0.8
	v.add_child(brace)
	var bell := _group(Vector3(0, 2.62, 0), v)
	bell.add_child(Palette.cyl(0.02, 0.02, 0.26, IRON, Vector3(0, -0.13, 0)))
	bell.add_child(Palette.cyl(0.12, 0.24, 0.2, BRASS, Vector3(0, -0.34, 0)))
	bell.add_child(Palette.cyl(0.24, 0.31, 0.28, BRASS, Vector3(0, -0.57, 0)))
	bell.add_child(Palette.cyl(0.36, 0.36, 0.07, TINTS[i], Vector3(0, -0.74, 0), true))
	bell.add_child(Palette.cyl(0.07, 0.07, 0.12, IRON, Vector3(0, -0.83, 0)))
	_bells.append(bell)
	_solid(Vector3(1.5, 2.9, 1.5), Vector3(-0.1, 1.45, 0), v, "vent:%d" % i)


func _puff(parent: Node3D, tint: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 0.35, 0)
	p.emitting = false
	p.one_shot = true
	p.amount = 14
	p.lifetime = 1.5
	p.explosiveness = 0.75
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(tint, 0.75))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	var soft := Gradient.new()
	soft.set_color(0, Color.WHITE)
	soft.set_color(1, Color(1, 1, 1, 0))
	var blob := GradientTexture2D.new()
	blob.gradient = soft
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = blob
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


func _basin(b: Node3D) -> void:
	var skin := _bare(Color("7d6470"), BRICK)
	var foot := Palette.cyl(0.55, 0.75, 0.55, BRICK, Vector3(0, 0.3, 0))
	foot.material_override = skin
	b.add_child(foot)
	b.add_child(Palette.cyl(0.95, 0.6, 0.35, Color("7d6470"), Vector3(0, 0.74, 0)))
	b.add_child(Palette.cyl(1.0, 1.0, 0.08, BRASS, Vector3(0, 0.93, 0)))
	b.add_child(Palette.cyl(0.84, 0.84, 0.02, Color("1d1420"), Vector3(0, 0.975, 0)))
	_pool = Palette.cyl(0.82, 0.82, 0.03, CALM, Vector3(0, 0.99, 0), true)
	b.add_child(_pool)
	_pool_light = _light(CALM, 1.5, 7.0, Vector3(0, 1.5, 0), b)
	_basin_body = _solid(Vector3(1.9, 2.0, 1.9), Vector3(0, 1.0, 0), b, "basin")
	_flowers = _group(Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(4.0, 8.4)
		var at := Vector3(cos(a) * r, 0.1, sin(a) * r)
		if at.x < -4.5:
			continue
		var tall := rng.randf_range(0.35, 0.75)
		_flowers.add_child(Palette.cyl(0.015, 0.02, tall, Color("4f8f8a"), at + Vector3(0, tall / 2.0, 0)))
		for k in 5:
			var petal := Palette.box(Vector3(0.16, 0.03, 0.08), CALM.lerp(Color("ffe08a"), rng.randf() * 0.5), at + Vector3(cos(TAU * k / 5.0) * 0.1, tall, sin(TAU * k / 5.0) * 0.1), true)
			petal.rotation = Vector3(0, -TAU * k / 5.0, 0.45)
			_flowers.add_child(petal)
