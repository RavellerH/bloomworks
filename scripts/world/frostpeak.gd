class_name Frostpeak
extends Node3D
## Things to find on Frostpeak Summit, mostly from the air: a shrine on the peak with a beacon
## crystal and prayer flags, a hermitage on a ledge facing Moonwell with a cable car down to town,
## the bones of a great dragon on the east slope, steaming hot springs, an old crystal mine and
## a ruined watchtower on the second peak.

const STONE := Color("cfc6d8")
const SAND := Color("d9b48f")
const CREAM := Color("ece0c8")
const ROOF := Color("4f6aa8")
const WOOD := Color("8a5a3c")
const DARK := Color("3a3440")
const BONE := Color("efe6d2")
const FLAGS := [Color("ff9cc6"), Color("8dd8ff"), Color("ffd56b"), Color("9fd88a"), Color("c9b6ff")]
const CABLE_SECONDS := 70.0

## Where the old dragon's head and heart are, for the story.
static var dragon_head := Transform3D()
static var dragon_chest := Vector3.ZERO
static var dragon_body: DragonBody
var _beacon: Node3D
var _cabin: Node3D
var _cable: Array[Vector3] = []


func _ready() -> void:
	_shrine(_site("shrine"))
	var ledge := _site("hermitage") + Vector3(0, 0, 5)
	_hermitage(ledge)
	_cable_car(_site("station"), ledge + Vector3(8, 0.4, 5))
	_dragon(_site("dragon"))
	_springs(_site("springs"))
	_mine(_site("mine"))
	_watchtower(_site("watchtower"))


func _site(id: String) -> Vector3:
	var s: Array = Island.PEAK_SITES[id]
	return Vector3(s[0].x, s[2], s[0].y)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _beacon:
		_beacon.rotation.y = t * 0.5
		_beacon.position.y = _beacon.get_meta("y") + sin(t * 1.1) * 0.4
	if _cabin and _cable.size() > 1:
		var u := pingpong(t / CABLE_SECONDS, 1.0)
		var f := smoothstep(0.0, 1.0, u) * (_cable.size() - 1)
		var i := mini(int(f), _cable.size() - 2)
		_cabin.position = _cable[i].lerp(_cable[i + 1], f - i) - Vector3(0, 2.6, 0)


func _h(x: float, z: float) -> float:
	return Island.height(x, z)


func _lowest(p: Vector3, size: float) -> float:
	var lo := INF
	for k in 12:
		var q := Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / 12.0) * size
		lo = minf(lo, _h(q.x, q.y))
	return minf(lo, _h(p.x, p.z))


func _add(mi: MeshInstance3D, solid := false) -> MeshInstance3D:
	add_child(mi)
	if solid:
		mi.create_convex_collision()
	return mi


func _skin(mi: MeshInstance3D, motif: String, base: Color) -> MeshInstance3D:
	mi.material_override = Motifs.material(motif, base, Color("f4e6dc"))
	return mi


func _ball(r: float, color: Color, at: Vector3, squash := Vector3.ONE, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = Palette.toon(color, 1.0, glow)
	mi.position = at
	mi.scale = squash
	add_child(mi)
	return mi


## A stone plinth reaching from below the ground up to `top`, so a building sits level on a slope.
func _plinth(at: Vector3, size: Vector2, top: float) -> void:
	var bottom := _lowest(at, maxf(size.x, size.y) * 0.6) - 2.0
	_add(_skin(Palette.box(Vector3(size.x, top - bottom, size.y), STONE, Vector3(at.x, (top + bottom) / 2.0, at.z)), "brick", STONE), true)
	_add(Palette.box(Vector3(size.x + 0.3, 0.25, size.y + 0.3), Color("b8aec8"), Vector3(at.x, top + 0.05, at.z)))


func _string(a: Vector3, b: Vector3, sag: float, count: int) -> void:
	var dir := b - a
	for i in count:
		var t := (i + 0.5) / count
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
		var flag := Palette.box(Vector3(0.55, 0.7, 0.03), FLAGS[i % FLAGS.size()], p - Vector3(0, 0.35, 0))
		flag.rotation.y = atan2(dir.x, dir.z) + PI / 2.0
		add_child(flag)
	var steps := 10
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var p0 := a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * sag, 0)
		var p1 := a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * sag, 0)
		_line(p0, p1, 0.03, DARK)


func _line(a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var mi := Palette.cyl(r, r, a.distance_to(b), color, (a + b) / 2.0)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	add_child(mi)


## The summit shrine: an octagonal plinth, a ring of pillars under a blue cap, a floating beacon
## crystal, a cairn and prayer flags strung to the peak.
func _shrine(peak: Vector3) -> void:
	var top := peak.y + 0.6
	var base := Palette.cyl(7.0, 7.6, 4.0, STONE, Vector3(peak.x, top - 2.0, peak.z))
	(base.mesh as CylinderMesh).radial_segments = 8
	_add(_skin(base, "brick", STONE), true)
	for i in 6:
		var a := TAU * i / 6.0
		var at := Vector3(peak.x + cos(a) * 4.6, top, peak.z + sin(a) * 4.6)
		_add(_skin(Palette.cyl(0.45, 0.55, 6.0, CREAM, at + Vector3(0, 3.0, 0)), "brick", CREAM), true)
		_add(Palette.box(Vector3(1.2, 0.3, 1.2), Color("b8aec8"), at + Vector3(0, 0.15, 0)))
	_add(Palette.cyl(5.6, 5.6, 0.6, Color("cbbfd9"), Vector3(peak.x, top + 6.3, peak.z)))
	var cap := Palette.cyl(0.0, 6.0, 4.5, ROOF, Vector3(peak.x, top + 8.85, peak.z))
	(cap.mesh as CylinderMesh).radial_segments = 6
	_add(cap)
	_add(Palette.cyl(0.05, 0.05, 1.6, Color("f0c24a"), Vector3(peak.x, top + 11.8, peak.z)))
	_beacon = Node3D.new()
	_beacon.position = Vector3(peak.x, top + 3.2, peak.z)
	_beacon.set_meta("y", _beacon.position.y)
	add_child(_beacon)
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.4, 2.0, 1.4)
	gem.mesh = prism
	gem.material_override = Palette.toon(Color("9fe7ff"), 1.0, true)
	_beacon.add_child(gem)
	var low := MeshInstance3D.new()
	low.mesh = prism
	low.material_override = gem.material_override
	low.rotation.z = PI
	low.position.y = -1.6
	low.scale = Vector3(1, 0.6, 1)
	_beacon.add_child(low)
	var light := OmniLight3D.new()
	light.light_color = Color("9fe7ff")
	light.light_energy = 3.0
	light.omni_range = 22.0
	_beacon.add_child(light)
	# A cairn of stacked stones beside the shrine.
	var cairn := Vector3(peak.x + 9.8, 0, peak.z + 3.0)
	cairn.y = _h(cairn.x, cairn.z)
	var y := cairn.y
	for k in 6:
		var r := 1.0 - k * 0.13
		_ball(r, Color("a8a0b8").lightened(k * 0.04), Vector3(cairn.x, y + r * 0.5, cairn.z), Vector3(1.2, 0.55, 1.0))
		y += r * 0.95
	# Prayer flags from the cap out to poles round the peak.
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var pole := Vector3(peak.x + cos(a) * 12.5, 0, peak.z + sin(a) * 12.5)
		pole.y = _h(pole.x, pole.z)
		_add(Palette.cyl(0.1, 0.14, 5.0, WOOD, pole + Vector3(0, 2.5, 0)))
		_string(Vector3(peak.x, top + 6.4, peak.z) + Vector3(cos(a), 0, sin(a)) * 5.6, pole + Vector3(0, 4.9, 0), 1.6, 14)


## A little cliff monastery: a cream hall with a blue roof, a bell tower, lanterns and a terrace.
func _hermitage(p: Vector3) -> void:
	var top := p.y + 0.4
	_plinth(p, Vector2(22, 16), top)
	var hall := Vector3(p.x - 3.0, top, p.z - 1.5)
	_add(_skin(Palette.box(Vector3(11, 5.5, 8), CREAM, hall + Vector3(0, 2.75, 0)), "plaster", CREAM), true)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(12.6, 3.6, 9.4)
	roof.mesh = prism
	roof.material_override = Motifs.material("rooftile", ROOF, Color.BLACK)
	roof.position = hall + Vector3(0, 7.3, 0)
	_add(roof)
	for k in 4:
		_add(Palette.box(Vector3(1.0, 1.6, 0.1), Color("ffe08a"), hall + Vector3(-3.9 + k * 2.6, 2.6, 4.03), true))
	_add(Palette.box(Vector3(1.6, 2.6, 0.12), WOOD, hall + Vector3(0.4, 1.3, 4.05)))
	var tower := Vector3(p.x + 6.5, top, p.z - 3.5)
	_add(_skin(Palette.box(Vector3(4, 11, 4), CREAM, tower + Vector3(0, 5.5, 0)), "brick", CREAM), true)
	_add(Palette.box(Vector3(4.4, 0.3, 4.4), Color("cbbfd9"), tower + Vector3(0, 8.2, 0)))
	for face: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		_add(Palette.box(Vector3(1.2 if face.z != 0.0 else 0.12, 1.8, 0.12 if face.z != 0.0 else 1.2), Color("2e2a33"), tower + Vector3(0, 9.4, 0) + face * 2.02))
	_ball(0.7, Color("f0c24a"), tower + Vector3(0, 9.6, 0))
	var spire := Palette.cyl(0.0, 3.3, 4.2, ROOF, tower + Vector3(0, 13.1, 0))
	(spire.mesh as CylinderMesh).radial_segments = 4
	spire.rotation.y = PI / 4.0
	_add(spire)
	# Terrace railing on the town side with lanterns.
	for i in 7:
		var x := p.x - 10.0 + i * 3.33
		_add(Palette.cyl(0.08, 0.1, 1.1, WOOD, Vector3(x, top + 0.55, p.z + 7.6)))
		if i % 2 == 0:
			_add(Palette.box(Vector3(0.3, 0.4, 0.3), Color("ffd27a"), Vector3(x, top + 1.35, p.z + 7.6), true))
	_add(Palette.box(Vector3(20.2, 0.1, 0.12), WOOD, Vector3(p.x, top + 1.0, p.z + 7.6)))
	_string(hall + Vector3(-5.5, 5.4, 4.0), tower + Vector3(-2.0, 7.5, 2.0), 0.8, 10)


## A cable car from just outside Moonwell's north wall up to the hermitage terrace.
func _cable_car(low: Vector3, high: Vector3) -> void:
	low.y = _h(low.x, low.z)
	var a := low + Vector3(0, 7.5, 0)
	var b := high + Vector3(0, 7.2, 0)
	for end: Vector3 in [low, high]:
		var station := Node3D.new()
		station.position = end
		station.rotation.y = atan2(b.x - a.x, b.z - a.z)
		add_child(station)
		for c: Vector2 in [Vector2(-1.6, -1.6), Vector2(1.6, -1.6), Vector2(-1.6, 1.6), Vector2(1.6, 1.6)]:
			station.add_child(Palette.box(Vector3(0.35, 7.6, 0.35), WOOD, Vector3(c.x, 3.8, c.y)))
		station.add_child(Palette.box(Vector3(4.2, 0.4, 4.2), WOOD.darkened(0.2), Vector3(0, 7.6, 0)))
		var cap := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(4.8, 1.6, 4.8)
		cap.mesh = prism
		cap.material_override = Palette.toon(Color("b5654f"))
		cap.position = Vector3(0, 8.6, 0)
		station.add_child(cap)
		var wheel := Palette.cyl(1.0, 1.0, 0.2, DARK, Vector3(0, 6.9, 0))
		wheel.rotation.x = PI / 2.0
		station.add_child(wheel)
	var steps := 24
	var span := a.distance_to(b)
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * span * 0.008, 0)
		_cable.append(p)
	for i in steps:
		_line(_cable[i], _cable[i + 1], 0.05, DARK)
		_line(_cable[i] + Vector3(0, 0.4, 0), _cable[i + 1] + Vector3(0, 0.4, 0), 0.03, DARK)
	_cabin = Node3D.new()
	_cabin.rotation.y = atan2(b.x - a.x, b.z - a.z)
	add_child(_cabin)
	_cabin.add_child(Palette.box(Vector3(0.12, 2.0, 0.12), DARK, Vector3(0, 1.6, 0)))
	_cabin.add_child(Palette.box(Vector3(2.0, 1.7, 2.6), Color("c8504a"), Vector3(0, -0.2, 0)))
	_cabin.add_child(Palette.box(Vector3(2.08, 0.7, 2.2), Color("d8f0ff"), Vector3(0, 0.1, 0), true))
	_cabin.add_child(Palette.box(Vector3(2.3, 0.2, 2.9), Color("fff4e0"), Vector3(0, 0.75, 0)))
	_cabin.add_child(Palette.box(Vector3(2.1, 0.15, 2.7), DARK, Vector3(0, -1.1, 0)))


## A great dragon, long dead, lying on a high ledge: spine, ribs, skull and horns, with crystals
## grown between the bones.
func _dragon(p: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var heading := Vector2(-0.8, -0.6).normalized()
	var side := Vector2(-heading.y, heading.x)
	var count := 34
	var spine: Array[Vector3] = []
	for i in count:
		var t := float(i) / (count - 1)
		var q := Vector2(p.x, p.z) + heading * (t - 0.5) * 40.0 + side * sin(t * PI * 1.7) * 5.0
		var lift := 1.0 + 5.5 * pow(sin(minf(t * 1.35, 1.0) * PI), 1.2)
		spine.append(Vector3(q.x, p.y + lift, q.y))
	for i in count:
		var t := float(i) / (count - 1)
		var r := lerpf(0.75, 0.2, t)
		_ball(r, BONE, spine[i], Vector3(1.0, 0.85, 1.0))
		_line(spine[i], spine[i] + Vector3(0, r * 2.2, 0), r * 0.25, BONE.darkened(0.06))
		if i > 0:
			_line(spine[i - 1], spine[i], r * 0.5, BONE.darkened(0.08))
		if i >= 5 and i <= 19:
			var reach := (spine[i].y - p.y + 0.4) / 1.6
			var ahead := spine[i + 1] - spine[i - 1]
			var across := Vector3(-ahead.z, 0, ahead.x).normalized()
			for s: float in [-1.0, 1.0]:
				var prev := spine[i]
				for k in 8:
					var u := 2.2 * (k + 1) / 8.0
					var next := spine[i] + across * s * sin(u) * reach - Vector3(0, (1.0 - cos(u)) * reach, 0)
					_line(prev, next, lerpf(0.3, 0.12, u / 2.2), BONE)
					prev = next
	var face := Vector3(-heading.x, 0, -heading.y)
	var skull := Node3D.new()
	skull.position = spine[0] + face * 1.6 + Vector3(0, 0.4, 0)
	skull.rotation.y = atan2(face.x, face.z)
	skull.scale = Vector3.ONE * 1.3
	add_child(skull)
	dragon_head = Transform3D(Basis(Vector3.UP, skull.rotation.y).scaled(skull.scale), skull.position)
	dragon_chest = spine[11] - Vector3(0, 2.6, 0)
	for part: Array in [
		[1.5, BONE, Vector3(0, 0.5, 0), Vector3(1.05, 0.85, 1.2)],
		[1.0, BONE, Vector3(0, 0.15, 2.2), Vector3(1.0, 0.65, 2.0)],
		[0.9, BONE.darkened(0.08), Vector3(0, -0.85, 1.7), Vector3(1.0, 0.3, 2.3)],
		[0.42, DARK, Vector3(0.95, 0.75, 0.95), Vector3.ONE], [0.42, DARK, Vector3(-0.95, 0.75, 0.95), Vector3.ONE],
		[0.12, DARK, Vector3(0.3, 0.42, 3.85), Vector3.ONE], [0.12, DARK, Vector3(-0.3, 0.42, 3.85), Vector3.ONE],
	]:
		_ball(part[0], part[1], part[2], part[3]).reparent(skull, false)
	for s: float in [-1.0, 1.0]:
		var horn_a := Vector3(s * 0.8, 1.3, -0.6)
		for k in 6:
			var horn_b := horn_a + Vector3(s * 0.25, 0.45 - k * 0.12, -0.75)
			var bit := Palette.cyl(0.32 - k * 0.05, 0.36 - k * 0.05, horn_a.distance_to(horn_b) + 0.05, BONE.darkened(0.2), (horn_a + horn_b) / 2.0)
			bit.quaternion = Quaternion(Vector3.UP, (horn_b - horn_a).normalized())
			skull.add_child(bit)
			horn_a = horn_b
		for k in 5:
			skull.add_child(Palette.cyl(0.13, 0.0, 0.6, Color("fffaf0"), Vector3(s * (0.8 - k * 0.09), -0.45, 1.4 + k * 0.55)))
	for i in 9:
		var q := Vector2(p.x, p.z) + heading * rng.randf_range(-14, 10) + side * rng.randf_range(-6, 6)
		var at := Vector3(q.x, _h(q.x, q.y), q.y)
		var gem := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.7, rng.randf_range(1.4, 2.8), 0.7)
		gem.mesh = prism
		gem.material_override = Palette.toon(Color("c9a6ff"), 1.0, true)
		gem.position = at + Vector3(0, prism.size.y * 0.4, 0)
		gem.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		add_child(gem)
	dragon_body = DragonBody.new()
	dragon_body.spine = spine
	dragon_body.ground = p.y
	dragon_body.head = dragon_head
	add_child(dragon_body)
	var glow := OmniLight3D.new()
	glow.light_color = Color("c9a6ff")
	glow.light_energy = 1.5
	glow.omni_range = 16.0
	glow.position = p + Vector3(0, 3, 0)
	add_child(glow)


## Three terraced hot pools ringed with rocks, steaming.
func _springs(p: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 3:
		var at := p + Vector3(i * 4.2 - 4.2, 0, (i % 2) * 3.0 - 1.5)
		at.y = _h(at.x, at.z) + 0.2
		var r := 2.8 - i * 0.4
		_add(Palette.cyl(r + 0.4, r + 0.6, 0.5, Color("a8a0b8"), at), true)
		_add(Palette.cyl(r, r, 0.08, Color("8fe0e8"), at + Vector3(0, 0.27, 0), true))
		for k in 10:
			var a := TAU * k / 10.0 + rng.randf() * 0.3
			_ball(rng.randf_range(0.45, 0.75), Color("9a94a8").lightened(rng.randf() * 0.15), at + Vector3(cos(a) * (r + 0.5), 0.3, sin(a) * (r + 0.5)), Vector3(1.2, 0.7, 1.0))
		_steam(at + Vector3(0, 0.4, 0), r)
	var sign := Vector3(p.x + 7.5, 0, p.z + 3.0)
	sign.y = _h(sign.x, sign.z)
	_add(Palette.cyl(0.08, 0.1, 1.6, WOOD, sign + Vector3(0, 0.8, 0)))
	_add(Palette.box(Vector3(1.3, 0.5, 0.08), Color("e0b07a"), sign + Vector3(0, 1.5, 0)))
	_add(Palette.box(Vector3(1.1, 0.14, 0.02), Color("8fe0e8"), sign + Vector3(0, 1.5, 0.05)))


func _steam(at: Vector3, radius: float) -> void:
	var parts := GPUParticles3D.new()
	parts.amount = 18
	parts.lifetime = 5.0
	parts.preprocess = 5.0
	parts.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 20, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.7
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.2, 0.1, 0.1)
	pm.scale_min = 1.0
	pm.scale_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 0.5))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	parts.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(3, 3)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(soft.get_point_count() - 1, Color(1, 1, 1, 0))
	var blob := GradientTexture2D.new()
	blob.gradient = soft
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	blob.width = 32
	blob.height = 32
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = blob
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.5)
	puff.material = mat
	parts.draw_pass_1 = puff
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = at
	add_child(parts)


## An old crystal mine where the slope steepens: a timber portal, rails and an abandoned cart.
func _mine(p: Vector3) -> void:
	var out := Vector3(0, 0, 1)
	var door := p + Vector3(0, 0, -7.0)
	for k in 7:
		var a := PI * k / 6.0
		_ball(1.7, Color("a8a0b8").darkened(0.08 * (k % 3)), door + Vector3(cos(a) * 3.6, sin(a) * 3.8 + 0.6, -0.6), Vector3(1.1, 1.0, 1.0))
	_add(Palette.box(Vector3(3.6, 3.6, 2.0), Color("16131a"), door + Vector3(0, 1.6, -0.6)))
	for s: float in [-1.0, 1.0]:
		_add(Palette.box(Vector3(0.45, 4.2, 0.45), WOOD, door + Vector3(s * 2.0, 2.0, 0.4)), true)
	_add(Palette.box(Vector3(5.2, 0.5, 0.6), WOOD.darkened(0.15), door + Vector3(0, 4.2, 0.4)), true)
	_add(Palette.box(Vector3(2.4, 0.6, 0.08), Color("e0b07a"), door + Vector3(0, 4.9, 0.7)))
	_add(Palette.box(Vector3(0.3, 0.4, 0.3), Color("ffd27a"), door + Vector3(1.4, 3.4, 0.9), true))
	var prev := door
	for k in 8:
		var q := door + out * (k + 1) * 1.6
		q.y = _h(q.x, q.z)
		_add(Palette.box(Vector3(2.0, 0.12, 0.3), WOOD.darkened(0.25), q + Vector3(0, 0.06, 0)))
		for s: float in [-0.6, 0.6]:
			_line(prev + Vector3(s, 0.16, 0), q + Vector3(s, 0.16, 0), 0.05, Color("8b86a8"))
		prev = q
	var cart := door + out * 7.0
	cart.y = _h(cart.x, cart.z)
	_add(Palette.box(Vector3(1.5, 0.9, 1.9), Color("6b5a52"), cart + Vector3(0, 0.75, 0)), true)
	for c: Vector2 in [Vector2(-0.7, -0.6), Vector2(0.7, -0.6), Vector2(-0.7, 0.6), Vector2(0.7, 0.6)]:
		var wheel := Palette.cyl(0.25, 0.25, 0.1, DARK, cart + Vector3(c.x, 0.3, c.y))
		wheel.rotation.z = PI / 2.0
		_add(wheel)
	for k in 5:
		var gem := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.35, 0.6, 0.35)
		gem.mesh = prism
		gem.material_override = Palette.toon(FLAGS[k], 1.0, true)
		gem.position = cart + Vector3(-0.45 + k * 0.22, 1.4, (k % 2) * 0.4 - 0.2)
		gem.rotation.z = (k - 2) * 0.25
		add_child(gem)


## A watchtower on the second peak, its top broken off and capped with snow.
func _watchtower(peak: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var base := peak - Vector3(0, 2.0, 0)
	_add(_skin(Palette.cyl(3.4, 3.8, 12.0, SAND, base + Vector3(0, 6.0, 0)), "brick", SAND), true)
	for i in 10:
		var a := TAU * i / 10.0
		var h := rng.randf_range(0.5, 4.5) if i % 3 != 0 else 0.3
		var block := Palette.box(Vector3(1.9, h, 0.9), SAND.darkened(0.05), base + Vector3(cos(a) * 3.1, 12.0 + h / 2.0, sin(a) * 3.1))
		block.rotation.y = -a + PI / 2.0
		_add(_skin(block, "brick", SAND))
		if h > 1.0:
			_ball(0.6, Color("f4f8ff"), base + Vector3(cos(a) * 3.1, 12.0 + h + 0.05, sin(a) * 3.1), Vector3(1.6, 0.35, 1.0))
	_add(Palette.box(Vector3(0.7, 1.4, 0.15), Color("2e2a33"), base + Vector3(0, 8.0, 3.62)))
	for i in 5:
		var a := rng.randf() * TAU
		var q := Vector2(peak.x, peak.z) + Vector2.from_angle(a) * rng.randf_range(6.0, 11.0)
		var chunk := Palette.box(Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.8, 1.4), rng.randf_range(0.8, 1.6)), SAND.darkened(0.1), Vector3(q.x, _h(q.x, q.y) + 0.3, q.y))
		chunk.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		_add(_skin(chunk, "brick", SAND))
	var flag := Vector3(peak.x + 1.0, base.y + 12.0, peak.z)
	_add(Palette.cyl(0.06, 0.06, 4.0, DARK, flag + Vector3(0, 2.0, 0)))
	var cloth := Palette.box(Vector3(1.4, 0.8, 0.03), Color("34479a"), flag + Vector3(0.75, 3.5, 0))
	cloth.rotation.z = -0.15
	_add(cloth)
