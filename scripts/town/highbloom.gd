class_name Highbloom
extends Node3D
## The second town, behind Frostpeak's shoulder: six terraces round a small theatre, held up by a great brass
## flower that opens with the sun, and by everybody below remembering to look up. It isn't there until the
## night that the whole town lifts it (skyworks.gd). From Moonwell there's only its star to be seen, over the
## mountain. What's small on it is only drawn from near by.

const MIDDLE := Vector3(8.0, 150.0, -470.0)
const HEART := 15.0
## name -> [angle, how far out, how high, how wide]
const TERRACES := {
	"dock": [0.348, 47.0, 0.0, 13.5],
	"glass": [1.396, 42.0, 2.0, 11.5],
	"work": [2.443, 42.0, 3.2, 11.0],
	"market": [3.491, 42.0, 2.6, 11.5],
	"garden": [4.538, 43.0, 4.0, 12.5],
	"homes": [5.585, 42.0, 1.8, 12.0],
}
const MAST := 54.0                 # how high the lily stands over the middle of it
const STAR := 112.0                # and the star over that, on nothing
const NEAR := 250.0
const STONE := Color("fbf1ea")
const PAVE := [Color("f3dfd6"), Color("ead0d4"), Color("e2d4ea")]
const PETALS := 9

var main: Node
var lift := 1.0                    # how far up it has come, on the night
var coming := false                # and whether this is the night
var _paint: ShaderMaterial
var _shell := Node3D.new()
var _small := Node3D.new()
var _star: Node3D
var _bodies: Array[StaticBody3D] = []
var _petals: Array[Node3D] = []
var _open := -1.0
var _made := false
var _look := 0.0
var _rng := RandomNumberGenerator.new()
var _glass: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	position = MIDDLE
	_paint = TownGrowth._material(TownKit.PAINT)
	add_child(_shell)
	_shell.add_child(_small)
	_star = Node3D.new()
	_star.position.y = STAR
	add_child(_star)
	visible = false


static func up() -> bool:
	return StoryState.has_flag("town:high")


static func at(name: String, x := 0.0, z := 0.0) -> Vector3:
	var t: Array = TERRACES[name]
	var out := Vector3(cos(t[0]), 0, sin(t[0]))
	return out * (float(t[1]) + z) + out.cross(Vector3.UP) * x + Vector3(0, t[2], 0)


## For the maps: where each floor is, how wide, and what colour to give it. The middle one is first.
static func plan() -> Array:
	var tints := {"dock": Color("bcd8ec"), "glass": Color("c4e6dc"), "work": Color("e6cfa2"), "market": Color("f4c0a8"), "garden": Color("b4d698"), "homes": Color("e6b8d6")}
	var out := [[Vector2(MIDDLE.x, MIDDLE.z), HEART, Color("f3dfd6")]]
	for name: String in TERRACES:
		var p := MIDDLE + at(name)
		out.append([Vector2(p.x, p.z), TERRACES[name][3], tints[name]])
	return out


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_see()
	if not visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	_star.rotation.y = t * 0.25
	position = MIDDLE + Vector3(0, (lift - 1.0) * 190.0, 0)
	if _shell.visible:
		var sun := 1.0 - TownWonders.night()
		if _open < 0.0:
			_open = sun
		_open = move_toward(_open, sun, delta * 0.06)
		for i in _petals.size():
			_petals[i].rotation.x = lerpf(0.42, 1.36, smoothstep(0.0, 1.0, _open)) + sin(t * 0.35 + i * 0.7) * 0.025


## What there is to be drawn, from where she is.
func _see() -> void:
	var on := up() or coming
	visible = on
	if on and not _made:
		_make()
	if not _made:
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var far := eye.distance_to(global_position)
	_shell.visible = far < 900.0 and not (eye.z > -215.0 and eye.y < 58.0 and far > 200.0)      # the mountain's in the way
	_small.visible = far < NEAR
	var solid: bool = up() and lift >= 1.0
	for body in _bodies:
		body.process_mode = Node.PROCESS_MODE_INHERIT if solid else Node.PROCESS_MODE_DISABLED
	var dark := TownWonders.night()
	_paint.set_shader_parameter("night", dark)
	for lamp in _lamps:
		lamp.light_energy = 2.4 * dark
		lamp.visible = dark > 0.02
	if lift >= 1.0 and not StoryState.has_flag("high:in") and main.player.global_position.distance_to(MIDDLE) < 72.0 and not main._scene.playing():
		StoryState.set_flag("high:in")
		main.build.say("Highbloom. Somebody's left the door open")


# ---- what she can do ----

func hint(what: String) -> String:
	return {"door": "E  Read what's on the door", "bed": "E  Sleep up here till morning", "sheet": "E  Read it"}.get(what, "")


func use(what: String) -> void:
	match what:
		"door":
			main._page_panel.open(["(on the door, in brass)", "There isn't a wall.\n\nPeople like to be let in.\n\n\n(under it, in chalk)\nWe measured. You can see the gate lamp from here.  R.T."])
		"sheet":
			main._page_panel.open(["How it stays up", "1. It doesn't take anything.\n\n2. There are petals underneath. They open when the sun's on them. They'd do that anyway.\n\n3. Somebody waters the edge.\n\n4. Somebody asks how it is.\n\n5. When we've all forgotten about it, it'll come down, very slowly, and sit on the sea, and wait to be asked again. I've done the sums for that. It'd make rather a nice island.\n\nA.Q."])
		"bed":
			main._sleep()


# ---- how it's made ----

func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _mesh(st: SurfaceTool, on: Node3D, mat: Material = null, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat if mat else _paint
	if mat == null:
		mi.set_instance_shader_parameter("tall", 900.0)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	return mi


func _solid(shape: Shape3D, where: Transform3D, tag := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = where
	if tag != "":
		body.set_meta("story", "high:" + tag)
		body.collision_layer = 3
	var it := CollisionShape3D.new()
	it.shape = shape
	body.add_child(it)
	_shell.add_child(body)
	_bodies.append(body)
	return body


func _box(size: Vector3, where: Vector3, yaw := 0.0, tag := "") -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return _solid(shape, Transform3D(Basis(Vector3.UP, yaw), where), tag)


func _make() -> void:
	_made = true
	_rng.seed = 505
	_glass = StandardMaterial3D.new()
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color = Color(0.82, 0.94, 1.0, 0.24)
	_glass.roughness = 0.06
	_glass.metallic_specular = 0.7
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := _begin()
	_terrace(st, Vector3.ZERO, HEART, TERRACES.values().map(func(t: Array) -> float: return t[0]), 11.0)
	for name: String in TERRACES:
		var t: Array = TERRACES[name]
		var gaps := [float(t[0]) + PI]
		if name == "dock":
			gaps.append_array([0.348 - 0.9, 0.348, 0.348 + 0.9, 0.348 + 0.45, 0.348 - 0.45])      # where things come alongside
		_terrace(st, at(name), t[3], gaps, 7.5)
		_bridge(st, t)
	_theatre(st)
	_mesh(st, _shell)
	_flower()
	_make_star()
	var small := _begin()
	var soft := _begin()             # and what gives way when she walks through it
	_lavender(soft)
	_furnish(small)
	_plant(soft)
	_string_lights(soft)
	var stands := Node3D.new()
	_small.add_child(stands)
	_mesh(small, stands, null, false)
	_mesh(soft, _small, null, false)
	Solid.each(stands, _floor)
	_dome()
	for p: Vector3 in [Vector3(0, 6.5, 0), at("dock", 0, -2) + Vector3(0, 5, 0), at("glass") + Vector3(0, 4, 0), at("work", 0, 2) + Vector3(0, 4, 0), at("market") + Vector3(0, 5, 0), at("garden") + Vector3(0, 5, 0), at("homes") + Vector3(0, 5, 0)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color("ffd0a0")
		lamp.omni_range = 17.0
		lamp.omni_attenuation = 0.8
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 150.0
		lamp.distance_fade_length = 40.0
		_small.add_child(lamp)
		_lamps.append(lamp)
	for body in _bodies:
		body.process_mode = Node.PROCESS_MODE_DISABLED


## A round floor with a root of white stone under it, a rail, and lavender along the edge, so that one can
## hear where the edge is. `gaps`: angles that the rail leaves open.
func _terrace(st: SurfaceTool, c: Vector3, r: float, gaps: Array, deep: float) -> void:
	TownKit.kind(st, TownKit.PEARL)
	Masonry.lathe(st, c, [[-deep, 0.2], [-deep * 0.86, r * 0.10], [-deep * 0.62, r * 0.24], [-deep * 0.40, r * 0.50], [-deep * 0.24, r * 0.78], [-1.3, r * 0.97], [-0.55, r + 0.25], [-0.02, r + 0.30], [0.0, r + 0.22]], STONE, 48)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, c, [[0.0, r + 0.22], [0.001, 0.0]], PAVE[0], 48)
	for k in 12:
		var a := TAU * k / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		TownKit.leaf(st, c + out * r * 0.16 + Vector3(0, 0.015, 0), out, Vector3.UP, r * 0.66, PAVE[1 + k % 2])
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, c + Vector3(0, -0.30, 0), r + 0.30, 0.09, Vector3.UP, TownKit.GOLD, 56)
	for k in 8:                                       # ribs, like the back of a petal
		var a := TAU * k / 8.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		TownKit.tube(st, c + out * r * 0.98 + Vector3(0, -1.3, 0), c + out * r * 0.52 + Vector3(0, -deep * 0.40, 0), 0.10, 0.08, TownKit.GOLD, 6)
		TownKit.tube(st, c + out * r * 0.52 + Vector3(0, -deep * 0.40, 0), c + out * r * 0.12 + Vector3(0, -deep * 0.86, 0), 0.08, 0.05, TownKit.GOLD, 6)
	TownKit.finial(st, c + Vector3(0, -deep - 1.1, 0), 1.6)
	var floor_ := CylinderShape3D.new()
	floor_.radius = r + 0.25
	floor_.height = 1.0
	_solid(floor_, Transform3D(Basis(), c + Vector3(0, -0.5, 0)))
	var parts := 40
	for k in parts:
		var a := TAU * (k + 0.5) / parts
		if gaps.any(func(g: float) -> bool: return absf(angle_difference(a, g)) < 2.6 / r):
			continue
		var p := c + Vector3(cos(TAU * k / parts), 0, sin(TAU * k / parts)) * (r - 0.25)
		var q := c + Vector3(cos(TAU * (k + 1) / parts), 0, sin(TAU * (k + 1) / parts)) * (r - 0.25)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.tube(st, p, p + Vector3(0, 1.0, 0), 0.04, 0.03, TownKit.GOLD, 6)
		TownKit.tube(st, p + Vector3(0, 1.0, 0), q + Vector3(0, 1.0, 0), 0.045, 0.045, TownKit.GOLD, 6)
		TownKit.tube(st, p + Vector3(0, 0.55, 0), q + Vector3(0, 0.55, 0), 0.022, 0.022, TownKit.ROSE_GOLD, 5)
		if k % 5 == 0:
			TownKit.kind(st, TownKit.GLOW)
			TownKit.ball(st, p + Vector3(0, 1.16, 0), Vector3.ONE * 0.12, Color("ffe2b0") if k % 2 else Color("ffd0e4"), 8)
		_box(Vector3(p.distance_to(q) + 0.1, 1.1, 0.12), (p + q) / 2.0 + Vector3(0, 0.55, 0), PI / 2.0 - a)


## From the middle to a terrace: a flat arch of planks with ribbon along it.
func _bridge(st: SurfaceTool, t: Array) -> void:
	var out := Vector3(cos(t[0]), 0, sin(t[0]))
	var a := out * (HEART - 0.4)
	var b := out * (float(t[1]) - float(t[3]) + 0.4) + Vector3(0, t[2], 0)
	var side := out.cross(Vector3.UP)
	var many := int(a.distance_to(b) / 0.55)
	var arch := func(k: float) -> Vector3: return a.lerp(b, k) + Vector3(0, sin(k * PI) * 0.55 - 0.05, 0)
	for i in many:
		var p: Vector3 = arch.call(i / float(many))
		var q: Vector3 = arch.call((i + 1.0) / many)
		var along := (q - p).normalized()
		TownKit.kind(st, TownKit.MATTE)
		Masonry.box(st, Transform3D(Basis(side, along.cross(side) * -1.0, -along).orthonormalized(), (p + q) / 2.0 - Vector3(0, 0.03, 0)), Vector3(3.0, 0.10, p.distance_to(q) * 0.92), [Color("ecc9b4"), Color("f4d6c4"), Color("e4bba6")][i % 3])
		TownKit.kind(st, TownKit.BRASS)
		for s: float in [-1.0, 1.0]:
			TownKit.tube(st, p + side * 1.48 * s + Vector3(0, 0.95, 0), q + side * 1.48 * s + Vector3(0, 0.95, 0), 0.04, 0.04, TownKit.GOLD, 6)
			TownKit.tube(st, p + side * 1.48 * s - Vector3(0, 0.12, 0), q + side * 1.48 * s - Vector3(0, 0.12, 0), 0.07, 0.07, TownKit.GOLD, 6)
			if i % 4 == 0:
				TownKit.tube(st, p + side * 1.48 * s, p + side * 1.48 * s + Vector3(0, 0.95, 0), 0.035, 0.03, TownKit.GOLD, 6)
	for part in 4:
		var p: Vector3 = arch.call(part / 4.0)
		var q: Vector3 = arch.call((part + 1.0) / 4.0)
		var along := (q - p).normalized()
		var basis_ := Basis(side, along.cross(side) * -1.0, -along).orthonormalized()
		for piece: Array in [[Vector3(3.0, 0.3, p.distance_to(q) + 0.3), Vector3(0, -0.13, 0)], [Vector3(0.1, 1.1, p.distance_to(q) + 0.1), Vector3(1.5, 0.5, 0)], [Vector3(0.1, 1.1, p.distance_to(q) + 0.1), Vector3(-1.5, 0.5, 0)]]:
			var shape := BoxShape3D.new()
			shape.size = piece[0]
			_solid(shape, Transform3D(basis_, (p + q) / 2.0) * Transform3D(Basis(), piece[1]))


## In the middle: three broad steps down to a floor of stars, and a mast like a lily.
func _theatre(st: SurfaceTool) -> void:
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(0, 0.02, 0), [[0.0, 7.4], [0.002, 0.0]], Color("3b3568"), 48)
	TownKit.kind(st, TownKit.GLOW)
	for k in 70:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf_range(0.02, 1.0)) * 7.0
		var size := 0.05 + 0.10 * pow(_rng.randf(), 3.0)
		var c := Vector3(cos(a) * r, 0.032, sin(a) * r)
		for q in 4:
			var b := TAU * q / 4.0
			TownKit.tri(st, c + Vector3(cos(b), 0, sin(b)) * size * 1.8, c + Vector3(cos(b + PI / 4.0), 0, sin(b + PI / 4.0)) * size * 0.4, c + Vector3(cos(b - PI / 4.0), 0, sin(b - PI / 4.0)) * size * 0.4, Vector3.UP, Color("fff2c8"))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, Vector3(0, 0.03, 0), 7.5, 0.07, Vector3.UP, TownKit.GOLD, 60)
	for bench in 9:                                   # seats in a ring, and a way through between them
		var a := TAU * (bench + 0.5) / 9.0
		for q in 5:
			var b := a + (q - 2) * 0.095
			var out := Vector3(cos(b), 0, sin(b))
			TownKit.kind(st, TownKit.MATTE)
			Masonry.box(st, Transform3D(Basis(Vector3.UP, -b + PI / 2.0), out * 9.4 + Vector3(0, 0.40, 0)), Vector3(0.94, 0.14, 0.62), [Color("ff9cc0"), Color("b8a2f2"), Color("ffd9a0")][bench % 3])
			Masonry.box(st, Transform3D(Basis(Vector3.UP, -b + PI / 2.0), out * 9.4 + Vector3(0, 0.16, 0)), Vector3(0.90, 0.34, 0.44), Color("e8c8b8"))
		_box(Vector3(4.6, 0.48, 0.7), Vector3(cos(a), 0, sin(a)) * 9.35 + Vector3(0, 0.24, 0), PI / 2.0 - a)
	var last := Vector3(0, 0.0, 0)
	for k in range(1, 15):
		var y := MAST * 0.90 * k / 14.0
		TownKit.kind(st, TownKit.PEARL)
		TownKit.tube(st, last, Vector3(0, y, 0), lerpf(0.95, 0.22, (k - 1) / 14.0), lerpf(0.95, 0.22, k / 14.0), STONE, 14)
		if k % 3 == 0:
			TownKit.kind(st, TownKit.BRASS)
			TownKit.ring(st, Vector3(0, y, 0), lerpf(1.1, 0.35, k / 14.0), 0.08, Vector3.UP, TownKit.GOLD, 24)
			TownKit.kind(st, TownKit.MATTE)
			for q in 4:
				var a := TAU * q / 4.0 + k
				TownKit.leaf(st, Vector3(0, y, 0), Vector3(cos(a), 0.9, sin(a)).normalized(), Vector3(cos(a), 0.4, sin(a)).normalized(), 4.2 - 0.2 * k, TownKit.LEAF[q])
		last = Vector3(0, y, 0)
	var mast := CylinderShape3D.new()
	mast.radius = 1.0
	mast.height = 12.0
	_solid(mast, Transform3D(Basis(), Vector3(0, 6, 0)))
	for k in 12:                                      # the lily that the star stands in
		var a := TAU * k / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		TownKit.kind(st, TownKit.PEARL)
		var rows := []
		for r in 7:
			var t := r / 6.0
			var w := 1.5 * sin(PI * pow(t * 0.88 + 0.10, 0.75))
			var p := out * (0.3 + 4.6 * t * t + 0.8 * t) + Vector3(0, MAST * 0.88 + 5.4 * t - 1.6 * t * t * t, 0)
			rows.append([p - side * w + out * 0.25, p, p + side * w + out * 0.25])
		for r in 6:
			for s in 2:
				Masonry.quad(st, rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s + 1], [Color("ffd3e2"), Color("fff0f4")][k % 2])
	TownKit.kind(st, TownKit.GLOW)
	for k in 9:                                       # and a string of small ones, from the lily up to it
		TownKit.ball(st, Vector3(sin(k * 1.3) * 0.7, MAST + 5.0 + k * 5.4, cos(k * 1.3) * 0.7), Vector3.ONE * lerpf(0.42, 0.16, k / 8.0), Color("ffe6b8") if k % 2 else Color("ffd0e4"), 8)


## The brass flower underneath. By day it lies open; at night it hangs like a bud.
func _flower() -> void:
	var long := 33.0
	var st := _begin()
	var rows := []
	for r in 13:
		var t := r / 12.0
		var w := 7.4 * sin(PI * pow(t * 0.90 + 0.07, 0.70))
		var cup := sin(t * PI * 0.8) * 3.0
		rows.append([Vector3(-w, -long * t, cup - 1.6), Vector3(-w * 0.5, -long * t, cup * 0.6 - 0.6), Vector3(0, -long * t, cup * 0.45 - 0.5), Vector3(w * 0.5, -long * t, cup * 0.6 - 0.6), Vector3(w, -long * t, cup - 1.6)])
	TownKit.kind(st, TownKit.BRASS)
	for r in 12:
		for s in 4:
			Masonry.quad(st, rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s + 1], Color("f0c07c").lerp(Color("f0a08c"), r / 12.0))
	for r in 12:
		TownKit.tube(st, rows[r][2] + Vector3(0, 0, 0.1), rows[r + 1][2] + Vector3(0, 0, 0.1), 0.32 - 0.018 * r, 0.30 - 0.018 * r, TownKit.GOLD, 7)
		for s: int in [0, 4]:
			TownKit.tube(st, rows[r][s], rows[r + 1][s], 0.12, 0.12, TownKit.ROSE_GOLD, 5)
	TownKit.kind(st, TownKit.GLOW)
	for r in range(2, 11, 2):
		TownKit.ball(st, rows[r][2] + Vector3(0, 0, 0.5), Vector3.ONE * 0.34, Color("ffe0b0"), 8)
	var mesh := st.commit()
	for i in PETALS:
		var a := TAU * i / PETALS
		var arm := Node3D.new()
		arm.position = Vector3(cos(a), 0, sin(a)) * 5.5 + Vector3(0, -9.0, 0)
		arm.rotation.y = -a - PI / 2.0
		_shell.add_child(arm)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _paint
		mi.set_instance_shader_parameter("tall", 900.0)
		arm.add_child(mi)
		_petals.append(mi)


func _make_star() -> void:
	var st := _begin()
	TownKit.kind(st, TownKit.GLOW)
	for i in 8:
		var a := TAU * i / 8.0
		var long := 4.2 if i % 2 == 0 else 2.2
		var out := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-sin(a), cos(a), 0) * 0.62
		for z: float in [0.7, -0.7]:
			TownKit.tri(st, Vector3(0, 0, z), out * 1.0 + side, out * long, Vector3(out.x * 0.4, out.y * 0.4, signf(z)).normalized(), Color("fff0c0"))
			TownKit.tri(st, Vector3(0, 0, z), out * long, out * 1.0 - side, Vector3(out.x * 0.4, out.y * 0.4, signf(z)).normalized(), Color("ffdca0"))
	_mesh(st, _star, null, false)
	var halo := MeshInstance3D.new()
	halo.mesh = QuadMesh.new()
	halo.mesh.size = Vector2.ONE * 36.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.gradient = Gradient.new()
	round_.gradient.set_color(0, Color(1.0, 0.92, 0.75, 0.75))
	round_.gradient.set_color(1, Color(1.0, 0.75, 0.8, 0.0))
	round_.gradient.add_point(0.18, Color(1.0, 0.85, 0.7, 0.28))
	mat.albedo_texture = round_
	halo.material_override = mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.add_child(halo)


# ---- what's on it ----

## How high one stands there.
func _floor(x: float, z: float) -> float:
	var p := Vector2(x, z)
	for name: String in TERRACES:
		var c := at(name)
		if p.distance_to(Vector2(c.x, c.z)) < float(TERRACES[name][3]) + 0.5:
			return c.y
	return 0.0


func _lavender(st: SurfaceTool) -> void:
	for name: String in TERRACES:                       # lavender, all the way round
		var t: Array = TERRACES[name]
		var c := at(name)
		for k in 46:
			var a := TAU * k / 46.0
			if absf(angle_difference(a, float(t[0]) + PI)) < 0.26 or (name == "dock" and absf(angle_difference(a, t[0])) < 1.2):
				continue
			var p := c + Vector3(cos(a), 0, sin(a)) * (float(t[3]) - 0.75)
			_sprig(st, p, Color("a98ae0") if k % 3 else Color("c8b0f4"), 6)


func _furnish(st: SurfaceTool) -> void:
	_door(st)
	_glasshouse(st)
	_workshop(st)
	_market(st)
	_garden(st)
	_homes(st)
	for k in 6:                                         # lamps on the bridges' ends
		var t: Array = TERRACES.values()[k]
		var out := Vector3(cos(t[0]), 0, sin(t[0]))
		for s: float in [-1.0, 1.0]:
			_lamp(st, out * (HEART - 0.9) + out.cross(Vector3.UP) * 2.2 * s)


## Trees in stone tubs, and pots of whatever each terrace likes.
func _plant(st: SurfaceTool) -> void:
	var paint := TreeKit.material("blossom", 0.003, false)
	var soft := func(dye: String) -> Color:
		return Color(dye).srgb_to_linear()
	var trees := [TreeKit.tree(31, Color("6b4a3a"), 3.7, 7, 1.65, 1.12, soft.call("ee86b2"), soft.call("ffcfe2"), 20), TreeKit.tree(38, Color("6b4a3a"), 3.3, 8, 1.65, 1.05, soft.call("a58ae0"), soft.call("e2d6ff"), 20)]
	var spots := []
	for k in 6:                                         # round the theatre, between the ways out
		var a: float = float(TERRACES.values()[k][0]) + 0.52
		spots.append(Vector3(cos(a), 0, sin(a)) * 12.3)
	for one: Array in [["dock", 1.35, 9.6], ["dock", -1.35, 9.6], ["dock", 2.35, 9.2], ["dock", -2.35, 9.2], ["work", 1.5, 7.6], ["work", -1.5, 7.6], ["work", 2.5, 8.0], ["market", 2.0, 8.0], ["market", -2.0, 8.0], ["garden", 1.05, 9.6], ["garden", -1.05, 9.6], ["garden", 2.3, 9.4], ["homes", 1.95, 8.6], ["homes", 2.75, 8.0]]:
		var a: float = float(TERRACES[one[0]][0]) + one[1]
		spots.append(at(one[0]) + Vector3(cos(a), 0, sin(a)) * float(one[2]))
	for i in spots.size():
		var p: Vector3 = spots[i]
		TownKit.kind(st, TownKit.PEARL)
		Masonry.lathe(st, p, [[0.0, 0.85], [0.10, 0.95], [0.42, 1.05], [0.50, 1.02], [0.51, 0.88], [0.40, 0.0]], STONE, 20)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.ring(st, p + Vector3(0, 0.44, 0), 1.06, 0.035, Vector3.UP, TownKit.GOLD, 24)
		TownKit.kind(st, TownKit.MATTE)
		for k in 16:
			var a := TAU * k / 16.0
			var out := Vector3(cos(a), 0, sin(a))
			TownKit.leaf(st, p + out * 0.72 + Vector3(0, 0.44, 0), (out + Vector3(0, 0.8, 0)).normalized(), (Vector3.UP + out).normalized(), 0.42, TownKit.LEAF[k % 4])
			if k % 2 == 0:
				TownKit.flower(st, p + out * 0.86 + Vector3(0, 0.62, 0), (out + Vector3.UP).normalized(), 0.15, [Color("ff9cc6"), Color("fff0b0"), Color("ffffff"), Color("b8a2f2")][int(k / 2.0 + i) % 4])
		var tree := MeshInstance3D.new()
		tree.mesh = trees[i % 2]
		tree.material_override = paint
		tree.position = p + Vector3(0, 0.38, 0)
		tree.rotation.y = i * 1.7
		tree.scale = Vector3.ONE * (0.82 + 0.10 * (i % 3))
		_small.add_child(tree)
		_solid_box(p + Vector3(0, 0.8, 0), Vector3(1.5, 1.6, 1.5), Basis())
	for name: String in TERRACES:                       # pots, in threes, by the way in
		var t: Array = TERRACES[name]
		var dyes: Array = TownGrowth.DYES[{"dock": "gate", "glass": "store", "work": "lab", "market": "bakery", "garden": "hats", "homes": "houses"}[name]]
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var p := at(name, (2.6 + 0.85 * k) * s, -float(t[3]) + 1.2 + 0.35 * k * k)
				TownKit.kind(st, TownKit.MATTE)
				Masonry.lathe(st, p, [[0.0, 0.18], [0.30, 0.27], [0.34, 0.30], [0.38, 0.28], [0.37, 0.0]], [Color("e8a088"), Color("8fb8d8"), Color("e8c888")][k], 14)
				for q in 14:
					var a := _rng.randf() * TAU
					var out := Vector3(cos(a), 0, sin(a))
					TownKit.leaf(st, p + Vector3(0, 0.34, 0) + out * 0.12, (out * 0.7 + Vector3(0, 1, 0)).normalized(), out, 0.42, TownKit.LEAF[q % 4])
					if q % 2 == 0:
						TownKit.flower(st, p + Vector3(0, 0.62 + _rng.randf() * 0.18, 0) + out * 0.20, (out * 0.6 + Vector3.UP).normalized(), 0.14, dyes[q % dyes.size()])


## From the mast to the lamps, and once round the homes.
func _string_lights(st: SurfaceTool) -> void:
	for k in 12:
		var t: Array = TERRACES.values()[int(k / 2.0)]
		var out := Vector3(cos(t[0]), 0, sin(t[0]))
		var a := Vector3(0, 9.5, 0) + out * 0.9
		var b := out * (HEART - 0.9) + out.cross(Vector3.UP) * 2.2 * (1.0 if k % 2 else -1.0) + Vector3(0, 2.5, 0)
		var last := a
		for q in range(1, 15):
			var u := q / 14.0
			var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * 1.6, 0)
			TownKit.kind(st, TownKit.MATTE)
			TownKit.tube(st, last, p, 0.012, 0.012, Color("6a4a5c"), 4)
			TownKit.kind(st, TownKit.GLOW)
			TownKit.ball(st, p - Vector3(0, 0.10, 0), Vector3.ONE * 0.085, [Color("ffe2b0"), Color("ffc8dc"), Color("d4ccff")][q % 3], 6)
			last = p


func _sprig(st: SurfaceTool, p: Vector3, dye: Color, many: int) -> void:
	TownKit.kind(st, TownKit.MATTE)
	for i in many:
		var way := Vector3(_rng.randf_range(-0.5, 0.5), 1.0, _rng.randf_range(-0.5, 0.5)).normalized()
		var foot := p + Vector3(_rng.randf_range(-0.35, 0.35), 0, _rng.randf_range(-0.35, 0.35))
		var tall := _rng.randf_range(0.35, 0.60)
		TownKit.leaf(st, foot, way, Vector3(way.z, 0.3, -way.x).normalized(), tall * 0.8, TownKit.LEAF[i % 4])
		TownKit.leaf(st, foot + way * tall * 0.55, way, Vector3(way.z, 0.6, way.x).normalized(), tall * 0.75, dye)


func _lamp(st: SurfaceTool, p: Vector3) -> void:
	TownKit.kind(st, TownKit.BRASS)
	Masonry.lathe(st, p, [[0.0, 0.18], [0.10, 0.16], [0.18, 0.06], [2.2, 0.04], [2.28, 0.10]], TownKit.GOLD, 10)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, p + Vector3(0, 2.46, 0), Vector3(0.16, 0.20, 0.16), Color("ffe2b0"), 10)
	TownKit.kind(st, TownKit.PEARL)
	for k in 5:
		var a := TAU * k / 5.0
		TownKit.leaf(st, p + Vector3(0, 2.24, 0), Vector3(cos(a) * 0.55, 0.9, sin(a) * 0.55).normalized(), Vector3(cos(a), -0.3, sin(a)).normalized(), 0.46, Color("ffc4da"))


## A door by itself, with a lamp over it. People like to be let in.
func _door(st: SurfaceTool) -> void:
	var c := at("dock", 0.0, -3.0)
	var out := Vector3(cos(0.348), 0, sin(0.348))
	var xf := Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), c)
	TownKit.kind(st, TownKit.PEARL)
	for s: float in [-1.0, 1.0]:
		Masonry.box(st, xf * Transform3D(Basis(), Vector3(0.95 * s, 1.35, 0)), Vector3(0.26, 2.7, 0.34), STONE)
		TownKit.kind(st, TownKit.MATTE)
		TownKit.climber(st, xf * Vector3(1.15 * s, 0, 0.18), 2.6, xf.basis.x, xf.basis.z, [Color("ff9cc6"), Color("ffffff")], _rng, 0.4)
		TownKit.kind(st, TownKit.PEARL)
	var line := []
	for k in 11:
		var a := PI * k / 10.0
		line.append(xf * Vector3(-cos(a) * 0.95, 2.70 + sin(a) * 0.75, 0))
	for k in 10:
		TownKit.tube(st, line[k], line[k + 1], 0.17, 0.17, STONE, 8)
	TownKit.kind(st, TownKit.MATTE)                     # and it's open
	var leaf := xf * Transform3D(Basis(Vector3.UP, 1.95), Vector3(-0.82, 0, 0)) * Transform3D(Basis(), Vector3(0.80, 1.35, 0))
	Masonry.box(st, leaf, Vector3(1.60, 2.6, 0.09), Color("6fb0b8"))
	for y: float in [-0.6, 0.6]:
		Masonry.box(st, leaf * Transform3D(Basis(), Vector3(0, y, 0)), Vector3(1.10, 0.9, 0.12), Color("8fc8cc"))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ball(st, leaf * Vector3(0.62, -0.10, 0.10), Vector3.ONE * 0.07, TownKit.GOLD, 10)
	Masonry.box(st, leaf * Transform3D(Basis(), Vector3(0, 0.62, 0.07)), Vector3(0.60, 0.34, 0.02), TownKit.GOLD)
	TownKit.tube(st, xf * Vector3(0, 3.5, 0), xf * Vector3(0, 3.9, 0), 0.03, 0.03, TownKit.GOLD, 6)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, xf * Vector3(0, 4.1, 0), Vector3(0.20, 0.26, 0.20), Color("ffd890"), 12)
	for s: float in [-1.0, 1.0]:
		_solid_box(xf * Vector3(0.95 * s, 1.4, 0), Vector3(0.3, 2.8, 0.4), xf.basis)
	var touch := _solid_box(leaf.origin, Vector3(1.6, 2.6, 0.2), leaf.basis)
	touch.set_meta("story", "high:door")
	touch.collision_layer = 3
	for s: float in [-1.0, 1.0]:
		_bench(st, at("dock", 6.5 * s, -4.0), 0.348)


func _solid_box(where: Vector3, size: Vector3, turn: Basis) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return _solid(shape, Transform3D(turn, where))


func _bench(st: SurfaceTool, p: Vector3, facing: float) -> void:
	var out := Vector3(cos(facing), 0, sin(facing))
	var xf := Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), p)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 0.44, 0)), Vector3(1.8, 0.07, 0.45), Color("e8b0c4"))
	Masonry.box(st, xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.82, 0.26)), Vector3(1.8, 0.42, 0.05), Color("f2c4d4"))
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-0.75, 0.75]:
		TownKit.tube(st, xf * Vector3(s, 0, -0.15), xf * Vector3(s, 0.42, -0.10), 0.04, 0.03, TownKit.GOLD, 7)
		TownKit.tube(st, xf * Vector3(s, 0, 0.20), xf * Vector3(s, 1.0, 0.30), 0.04, 0.03, TownKit.GOLD, 7)
	_solid_box(xf * Vector3(0, 0.5, 0.1), Vector3(1.8, 1.0, 0.6), xf.basis)


func _glasshouse(st: SurfaceTool) -> void:
	var c := at("glass")
	for bed in 6:
		var a := TAU * bed / 6.0 + 0.5
		var p := c + Vector3(cos(a), 0, sin(a)) * 3.6
		TownKit.kind(st, TownKit.PEARL)
		Masonry.lathe(st, p, [[0.0, 1.15], [0.35, 1.25], [0.42, 1.28], [0.43, 1.10], [0.36, 0.0]], STONE, 20)
		var dyes: Array = TownGrowth.DYES.values()[bed]
		TownKit.kind(st, TownKit.MATTE)
		for k in 34:
			var b := _rng.randf() * TAU
			var r := sqrt(_rng.randf()) * 1.05
			var q := p + Vector3(cos(b) * r, 0.36, sin(b) * r)
			var tall := _rng.randf_range(0.3, 0.8) * (1.25 - r * 0.5)
			TownKit.tube(st, q, q + Vector3(0, tall, 0), 0.012, 0.010, TownKit.LEAF[k % 4], 4)
			TownKit.leaf(st, q + Vector3(0, tall * 0.4, 0), Vector3(cos(b), 0.6, sin(b)).normalized(), Vector3.UP, 0.32, TownKit.LEAF[k % 4])
			TownKit.flower(st, q + Vector3(0, tall, 0), Vector3(cos(b) * 0.4, 1, sin(b) * 0.4).normalized(), _rng.randf_range(0.10, 0.19), dyes[k % dyes.size()], 6)
		_solid_box(p + Vector3(0, 0.3, 0), Vector3(1.9, 0.7, 1.9), Basis())
	TownKit.kind(st, TownKit.PEARL)                     # a little tree in the middle, with lights in it
	TownKit.kind(st, TownKit.MATTE)
	TownKit.tube(st, c, c + Vector3(0.1, 2.0, 0), 0.20, 0.12, Color("8a6050"), 9)
	for k in 150:
		var way := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 1), _rng.randf_range(-1, 1)).normalized()
		TownKit.leaf(st, c + Vector3(0.1, 2.9, 0) + way * _rng.randf_range(0.6, 1.3), way, (way + Vector3.UP).normalized(), 0.42, [Color("ffc4da"), Color("ffb0cc"), Color("ffe0ec")][k % 3])
	TownKit.kind(st, TownKit.GLOW)
	for k in 14:
		var way := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.4, 1), _rng.randf_range(-1, 1)).normalized()
		TownKit.ball(st, c + Vector3(0.1, 2.9, 0) + way * 1.5, Vector3.ONE * 0.07, Color("ffe8b8"), 6)
	_solid_box(c + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5), Basis())


## The glass over it, on its brass.
func _dome() -> void:
	var c := at("glass")
	var r := 7.6
	var st := _begin()
	var ribs := _begin()
	TownKit.kind(ribs, TownKit.BRASS)
	var way_in: float = float(TERRACES.glass[0]) + PI
	for k in 16:
		var a := TAU * k / 16.0 + way_in + PI / 16.0
		for row in 7:
			var p0 := row / 7.0 * PI * 0.5
			var p1 := (row + 1) / 7.0 * PI * 0.5
			var f := func(b: float, h: float) -> Vector3: return c + Vector3(cos(b) * cos(h) * r, sin(h) * r * 0.86, sin(b) * cos(h) * r)
			TownKit.tube(ribs, f.call(a, p0), f.call(a, p1), 0.06, 0.05, TownKit.GOLD, 5)
			if k == 15 and row < 2:                      # the door
				continue
			Masonry.quad(st, f.call(a, p0), f.call(a, p1), f.call(a + TAU / 16.0, p1), f.call(a + TAU / 16.0, p0), Color.WHITE)
			if row in [2, 4]:
				TownKit.tube(ribs, f.call(a, p0), f.call(a + TAU / 16.0, p0), 0.04, 0.04, TownKit.GOLD, 5)
		if k != 15:
			var mid := a + TAU / 32.0
			_box(Vector3(TAU * r / 16.0, 3.0, 0.15), c + Vector3(cos(mid), 0, sin(mid)) * (r - 0.1) + Vector3(0, 1.5, 0), PI / 2.0 - mid)
	TownKit.finial(ribs, c + Vector3(0, r * 0.86 - 0.1, 0), 1.6)
	_mesh(st, _shell, _glass, false)
	_mesh(ribs, _shell, null, false)


func _workshop(st: SurfaceTool) -> void:
	var c := at("work")
	var out := Vector3(cos(TERRACES.work[0]), 0, sin(TERRACES.work[0]))
	var xf := Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), c)
	for s: float in [-1.0, 1.0]:                        # two benches, facing the same way, with one lamp between them
		var on := xf * Transform3D(Basis(), Vector3(1.9 * s, 0, -4.2))
		TownKit.kind(st, TownKit.MATTE)
		Masonry.box(st, on * Transform3D(Basis(), Vector3(0, 0.92, 0)), Vector3(3.0, 0.10, 1.2), Color("b07c60"))
		for q: float in [-1.35, 1.35]:
			Masonry.box(st, on * Transform3D(Basis(), Vector3(q, 0.45, 0)), Vector3(0.14, 0.9, 1.0), Color("8f5f4c"))
		Masonry.lathe(st, on * Vector3(0, 0, 1.3), [[0.0, 0.24], [0.52, 0.18], [0.54, 0.30], [0.62, 0.30], [0.64, 0.0]], Color("ff9cc0") if s < 0.0 else Color("8fc4f0"), 16)
		_solid_box(on * Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 1.2), on.basis)
		TownKit.kind(st, TownKit.BRASS)
		for k in 5:
			TownKit.ring(st, on * Vector3(-1.1 + 0.5 * k, 1.02 + 0.02 * (k % 2), 0.2 * sin(k * 2.0)), 0.14 + 0.03 * (k % 3), 0.03, Vector3.UP, [TownKit.GOLD, TownKit.ROSE_GOLD][k % 2], 14)
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, xf * Vector3(0, 0, -4.2), xf * Vector3(0, 2.6, -4.2), 0.05, 0.04, TownKit.GOLD, 8)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, xf * Vector3(0, 2.75, -4.2), Vector3(0.22, 0.28, 0.22), Color("ffe2b0"), 12)
	var bird := Skyworks.bird_mesh()                    # and one that isn't going anywhere
	var arrays := bird.surface_get_arrays(0)
	TownKit.kind(st, TownKit.MATTE)
	for i in range(0, arrays[Mesh.ARRAY_VERTEX].size(), 3):
		TownKit.tri(st, xf * (arrays[Mesh.ARRAY_VERTEX][i] * 0.6 + Vector3(-1.6, 1.12, -4.4)), xf * (arrays[Mesh.ARRAY_VERTEX][i + 1] * 0.6 + Vector3(-1.6, 1.12, -4.4)), xf * (arrays[Mesh.ARRAY_VERTEX][i + 2] * 0.6 + Vector3(-1.6, 1.12, -4.4)), (xf.basis * arrays[Mesh.ARRAY_NORMAL][i]).normalized(), Color("8fc8f0"))
	var stand := xf * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-4.6, 0, 1.6))      # how it stays up, on an easel
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		TownKit.tube(st, stand * Vector3(0.5 * s, 0, 0), stand * Vector3(0.15 * s, 2.1, 0.1), 0.035, 0.03, TownKit.GOLD, 7)
	TownKit.tube(st, stand * Vector3(0, 0, 0.8), stand * Vector3(0, 2.0, 0.12), 0.035, 0.03, TownKit.GOLD, 7)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, stand * Transform3D(Basis(), Vector3(0, 1.35, -0.02)), Vector3(1.15, 1.35, 0.04), Color("fffaf0"))
	for k in 5:
		Masonry.box(st, stand * Transform3D(Basis(), Vector3(-0.04, 1.80 - 0.2 * k, -0.045)), Vector3(0.80 - 0.1 * (k % 3), 0.03, 0.01), Color("7a6ab0"))
	TownKit.flower(st, stand * Vector3(0.42, 0.84, -0.05), stand.basis * Vector3(0, 0, -1), 0.10, Color("ff9cc6"))
	var touch := _solid_box(stand * Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.5), stand.basis)
	touch.set_meta("story", "high:sheet")
	touch.collision_layer = 3


func _market(st: SurfaceTool) -> void:
	var c := at("market")
	var face: float = TERRACES.market[0]
	for k in 4:
		var a: float = face + lerpf(-1.25, 1.25, k / 3.0)
		var p := c + Vector3(cos(a), 0, sin(a)) * 7.2
		var xf := Transform3D(Basis(Vector3.UP, -a - PI / 2.0), p)       # +Z looks back toward the middle
		if k == 1:                                         # Oma Bramble's oven, and a chair for whoever's waiting
			TownKit.kind(st, TownKit.MATTE)
			Masonry.lathe(st, p, [[0.0, 1.15], [0.8, 1.22], [0.9, 1.30], [1.0, 1.2], [1.5, 1.05], [1.9, 0.72], [2.1, 0.32], [3.1, 0.28], [3.2, 0.40], [3.4, 0.38], [3.401, 0.0]], Color("f0a894"), 22)
			TownKit.kind(st, TownKit.GLOW)
			TownKit.ball(st, xf * Vector3(0, 1.15, 0.98), Vector3(0.42, 0.34, 0.22), Color("ffb860"), 12)
			_solid_box(p + Vector3(0, 1.5, 0), Vector3(2.2, 3.0, 2.2), Basis())
			for s: float in [-1.0, 1.0]:
				TownKit.kind(st, TownKit.MATTE)
				var seat := xf * Transform3D(Basis(Vector3.UP, 0.5 * s), Vector3(2.0 * s, 0, 1.0))
				Masonry.box(st, seat * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.5, 0.05, 0.5), Color("e8c070"))
				Masonry.box(st, seat * Transform3D(Basis(), Vector3(0, 0.85, -0.24)), Vector3(0.5, 0.45, 0.05), Color("e8c070"))
				for q: Vector2 in [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)]:
					TownKit.tube(st, seat * Vector3(q.x, 0, q.y), seat * Vector3(q.x, 0.45, q.y), 0.022, 0.022, Color("b8904c"), 5)
			continue
		var dyes := [[Color("ff9cc0"), Color("fff0d8")], [], [Color("b8a2f2"), Color("fff4e8")], [Color("8fd0d8"), Color("fff4e8")]][k] as Array
		TownKit.kind(st, TownKit.MATTE)
		Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 0.48, 0)), Vector3(2.4, 0.96, 0.9), Color("e0b49a"))
		Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 1.0, 0.05)), Vector3(2.7, 0.08, 1.15), Color("f4d8c0"))
		for q in 9:
			TownKit.ball(st, xf * Vector3(-1.0 + 0.25 * q, 1.14, 0.12 * sin(q * 2.0)), Vector3.ONE * (0.09 + 0.03 * (q % 3)), [Color("ff9c8a"), Color("ffd27a"), Color("c8b0ff"), Color("a8e0b0")][q % 4], 8)
		TownKit.kind(st, TownKit.BRASS)
		for s: float in [-1.0, 1.0]:
			TownKit.tube(st, xf * Vector3(1.2 * s, 0, -0.3), xf * Vector3(1.2 * s, 2.5, -0.3), 0.04, 0.035, TownKit.GOLD, 7)
		TownKit.kind(st, TownKit.MATTE)
		for petal in 9:
			var b := PI * (petal + 0.5) / 9.0
			var way := Vector3(-cos(b), 0, sin(b))
			TownKit.leaf(st, xf * Vector3(0, 2.65, -0.5), xf.basis * (way * 0.95 + Vector3(0, -0.18, 0)).normalized(), Vector3.UP, 2.1, dyes[petal % 2])
		_solid_box(xf * Vector3(0, 0.5, 0), Vector3(2.5, 1.0, 1.0), xf.basis)
	TownKit.kind(st, TownKit.PEARL)                     # two frogs, who were taken
	var pond := at("market", 3.6, -3.4)
	Masonry.lathe(st, pond, [[0.0, 1.15], [0.35, 1.25], [0.45, 1.2], [0.46, 1.0], [0.34, 0.98]], STONE, 24)
	TownKit.kind(st, TownKit.GLOW)
	Masonry.lathe(st, pond, [[0.33, 1.0], [0.331, 0.0]], Color("9fdcf0"), 24)
	_solid_box(pond + Vector3(0, 0.25, 0), Vector3(2.1, 0.5, 2.1), Basis())
	TownKit.kind(st, TownKit.MATTE)
	for s: float in [-1.0, 1.0]:
		var f := pond + Vector3(0.45 * s, 0.40, 0.2 * s)
		TownKit.leaf(st, f + Vector3(-0.3, -0.04, 0), Vector3.RIGHT, Vector3.UP, 0.6, Color("5a9468"))
		TownKit.ball(st, f + Vector3(0, 0.08, 0), Vector3(0.14, 0.10, 0.17), Color("8fc850"), 10)
		for e: float in [-1.0, 1.0]:
			TownKit.ball(st, f + Vector3(0.07 * e, 0.19, 0.09), Vector3.ONE * 0.045, Color("fff6d8"), 8)
			TownKit.ball(st, f + Vector3(0.075 * e, 0.195, 0.125), Vector3.ONE * 0.022, Color("3a2a3a"), 6)


func _garden(st: SurfaceTool) -> void:
	var c := at("garden")
	for k in 7:                                         # baskets, hung on nothing: Linnea's
		var a := TAU * k / 7.0 + 0.3
		var p := c + Vector3(cos(a), 0, sin(a)) * (4.5 + 2.6 * (k % 2)) + Vector3(0, 3.2 + 0.7 * (k % 3), 0)
		TownKit.kind(st, TownKit.MATTE)
		Masonry.lathe(st, p, [[-0.04, 0.0], [0.0, 0.18], [0.16, 0.42], [0.36, 0.52], [0.42, 0.50], [0.40, 0.0]], Color("c0906a"), 14)
		var dyes: Array = TownGrowth.DYES.values()[(k + 4) % 12]
		for q in 30:
			var b := _rng.randf() * TAU
			var out := Vector3(cos(b), 0, sin(b))
			var on := p + Vector3(0, 0.40, 0) + out * sqrt(_rng.randf()) * 0.46
			TownKit.leaf(st, on, (out + Vector3(0, _rng.randf_range(-0.4, 1.0), 0)).normalized(), (out + Vector3.UP).normalized(), 0.36, TownKit.LEAF[q % 4])
			if q % 2 == 0:
				TownKit.flower(st, on + Vector3(0, 0.12, 0) + out * 0.10, (out * 0.7 + Vector3.UP).normalized(), 0.13, dyes[q % dyes.size()])
	for k in 6:                                         # beds, like slices of a cake
		var a := TAU * k / 6.0
		var dyes := TownGrowth.DYES.values()[k] as Array
		for edge in 11:                                # a low edge of stone to each
			var b := a + lerpf(-0.36, 0.36, edge / 10.0)
			TownKit.kind(st, TownKit.PEARL)
			for r: float in [3.3, 7.7]:
				TownKit.ball(st, c + Vector3(cos(b), 0, sin(b)) * r + Vector3(0, 0.08, 0), Vector3(0.20, 0.15, 0.20) * (1.0 if r > 5.0 else 0.75), STONE, 7)
		for q in 90:
			var b := a + _rng.randf_range(-0.33, 0.33)
			var p := c + Vector3(cos(b), 0, sin(b)) * _rng.randf_range(3.6, 7.4)
			var tall := _rng.randf_range(0.30, 0.75)
			TownKit.kind(st, TownKit.MATTE)
			TownKit.tube(st, p, p + Vector3(0, tall, 0), 0.012, 0.010, TownKit.LEAF[q % 4], 4)
			for w in 3:
				var way := Vector3(_rng.randf_range(-1, 1), 0.9, _rng.randf_range(-1, 1)).normalized()
				TownKit.leaf(st, p, way, Vector3(way.x, 1.0, way.z).normalized(), tall * 0.8, TownKit.LEAF[(q + w) % 4])
			TownKit.flower(st, p + Vector3(0, tall, 0), Vector3(_rng.randf_range(-0.5, 0.5), 1, _rng.randf_range(-0.5, 0.5)).normalized(), _rng.randf_range(0.14, 0.24), dyes[q % dyes.size()], 6)
	var tree := at("garden", 0.0, 0.0)                  # and somewhere to lie down and look up
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, tree, [[0.0, 2.1], [0.14, 2.0], [0.22, 1.7], [0.26, 0.0]], Color("8fbf6a"), 28)
	for k in 5:
		var a := TAU * k / 5.0
		TownKit.ball(st, tree + Vector3(cos(a) * 1.0, 0.34, sin(a) * 1.0), Vector3(0.42, 0.14, 0.30), [Color("ff9cc0"), Color("b8a2f2"), Color("ffd9a0"), Color("a8d8f0"), Color("fff0f4")][k], 12)


func _homes(st: SurfaceTool) -> void:
	var c := at("homes")
	var face: float = TERRACES.homes[0]
	for k in 3:
		var a: float = face + (k - 1) * 1.15
		var p := c + Vector3(cos(a), 0, sin(a)) * 6.4
		var xf := Transform3D(Basis(Vector3.UP, -a - PI / 2.0), p)
		var wall: Color = [Color("fff0e0"), Color("f2e2f6"), Color("e0eef6")][k]
		TownKit.kind(st, TownKit.PEARL)
		Masonry.lathe(st, p, [[0.0, 2.3], [0.3, 2.35], [2.3, 2.15], [2.6, 2.3]], wall, 26)
		TownKit.kind(st, TownKit.MATTE)
		for q in 11:                                    # a roof like a flower put down on its face
			var b := TAU * q / 11.0
			var way := Vector3(cos(b), -0.42, sin(b)).normalized()
			TownKit.leaf(st, p + Vector3(0, 4.3, 0), way, Vector3(cos(b) * 0.5, 1, sin(b) * 0.5).normalized(), 3.6, [[Color("ff9cb4"), Color("ff8aa8")], [Color("a890e4"), Color("b8a2f0")], [Color("74b4d8"), Color("8ac4e4")]][k][q % 2])
		TownKit.finial(st, p + Vector3(0, 4.15, 0), 1.2)
		TownKit.kind(st, TownKit.MATTE)
		Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 1.0, 2.24)), Vector3(1.05, 2.0, 0.16), [Color("c0607a"), Color("6a58a8"), Color("4a7fa8")][k])
		TownKit.kind(st, TownKit.GLOW)
		for s: float in [-1.0, 1.0]:
			var b := 0.72 * s
			var n := Vector3(sin(b), 0, cos(b))
			Masonry.box(st, xf * Transform3D(Basis(Vector3.UP, b), n * 2.22 + Vector3(0, 1.45, 0)), Vector3(0.7, 0.8, 0.12), Color("ffe4a8"))
		TownKit.climber(st, xf * Vector3(1.9, 0, 1.3), 2.4, xf.basis.x, xf.basis.z, TownGrowth.DYES.houses, _rng, 0.5)
		var shape := CylinderShape3D.new()
		shape.radius = 2.35
		shape.height = 3.4
		_solid(shape, Transform3D(Basis(), p + Vector3(0, 1.7, 0)))
	var bed := at("homes", -4.2, -4.6)                  # one that hasn't any walls, for her
	var out := Vector3(cos(face), 0, sin(face))
	var xf := Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), bed)
	TownKit.kind(st, TownKit.BRASS)
	for q: Vector2 in [Vector2(-1.1, -1.5), Vector2(1.1, -1.5), Vector2(-1.1, 1.5), Vector2(1.1, 1.5)]:
		TownKit.tube(st, xf * Vector3(q.x, 0, q.y), xf * Vector3(q.x, 2.5, q.y), 0.05, 0.04, TownKit.GOLD, 8)
		TownKit.tube(st, xf * Vector3(q.x, 2.5, q.y), xf * Vector3(0, 3.3, 0), 0.04, 0.03, TownKit.GOLD, 8)
	TownKit.finial(st, xf * Vector3(0, 3.2, 0), 1.0)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(1.8, 0.30, 2.7), Color("e8b8c8"))
	Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 0.50, 0)), Vector3(1.7, 0.24, 2.6), Color("fffaf6"))
	Masonry.box(st, xf * Transform3D(Basis(), Vector3(0, 0.56, 0.45)), Vector3(1.86, 0.20, 1.75), Color("b8a2f2"))
	TownKit.ball(st, xf * Vector3(0, 0.70, -1.0), Vector3(0.58, 0.15, 0.30), Color("ffffff"), 12)
	for s: float in [-1.0, 1.0]:
		TownKit.garland(st, xf * Vector3(1.1 * s, 2.5, -1.5), xf * Vector3(1.1 * s, 2.5, 1.5), 0.25, xf.basis * Vector3(s, 0, 0), [Color("ff9cc6"), Color("ffffff"), Color("c8b0ff")], _rng, 0.2)
	var touch := _solid_box(xf * Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 2.8), xf.basis)
	touch.set_meta("story", "high:bed")
	touch.collision_layer = 3
