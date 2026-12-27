class_name AirDock
extends Node3D
## A jetty with no water under it, by the old cable car, and two swan boats moored to it that go wherever the
## witch looks. They'll let her out anywhere that's near the ground, and find their own way home. A boat can't
## be broken, or lost, or late back.

const FROM := Vector3(95.2, 10.95, -171.9)
const LONG := 13.0
const WAY := Vector3(0.86, 0.0, -0.51)
const CEILING := 262.0
const EDGE := 900.0

var main: Node
var swans: Array[Mount] = []
var riding := -1
var _paint: ShaderMaterial
var _jetty: Node3D
var _home: Array[Transform3D] = []
var _away := [false, false]
var _look := 0.0
var _told := false
var _was_zoom := 7.0


func _ready() -> void:
	_paint = TownGrowth._material(TownKit.PAINT)
	_jetty = _build()
	add_child(_jetty)
	for i in 2:
		var side := WAY.cross(Vector3.UP) * (1.0 if i == 0 else -1.0)
		var at := FROM + WAY * (7.4 + 2.2 * i) + side * 2.95 + Vector3(0, 0.45, 0)
		_home.append(Transform3D(Basis(Vector3.UP, atan2(-WAY.x, -WAY.z)), at))
		swans.append(_swan(i))
		_moor(i)
	_show_what_is()


static func open() -> bool:
	return StoryState.has_flag("town:dock")


func _show_what_is() -> void:
	var on := open()
	if _jetty.visible != on:
		_jetty.visible = on
		for body: StaticBody3D in _jetty.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 1 if on else 0
		main.foliage._clear(Rect2(FROM.x - 1.5, FROM.z - 9.5, 15.0, 11.0), on)
	for i in 2:
		swans[i].visible = on
		swans[i].get_node("Touch").collision_layer = 2 if on and riding != i else 0
	var h := Town.hour()
	_paint.set_shader_parameter("night", smoothstep(17.6, 19.6, h) if h > 12.0 else 1.0 - smoothstep(5.0, 6.6, h))


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_show_what_is()
	if not open():
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in 2:
		var figure: Node3D = swans[i].figure
		var body: Node3D = figure.get_node("Body")
		body.position.y = sin(t * 0.9 + i * 2.0) * 0.07
		body.rotation.z = sin(t * 0.7 + i) * 0.02
		var beat: float = sin(t * (3.4 if riding == i and swans[i].climb > 0.08 else 1.5) + i) * (0.34 if riding == i else 0.06)
		for s: String in ["Left", "Right"]:
			body.get_node(s).rotation.z = (beat + (0.26 if riding == i else -0.10)) * (1.0 if s == "Right" else -1.0)
		if _away[i] and riding != i and main.player.global_position.distance_to(swans[i].global_position) > 55.0:
			_moor(i)
	if riding >= 0 and main.player.resting != "sit":       # off on her broom
		_off()


# ---- in and out ----

func hint(what: String) -> String:
	return "" if riding >= 0 or what == "" else "E  Get into the swan"


func use(what: String) -> void:
	var i := what.to_int()
	if riding >= 0 or not open():
		return
	riding = i
	_away[i] = true
	swans[i].get_node("Touch").collision_layer = 0
	swans[i].speed = 0.0
	swans[i].climb = 0.12
	swans[i].get_on()
	_was_zoom = main.player._zoom
	main.player._zoom = maxf(_was_zoom, 9.5)
	Sound.play("mount", -10.0)
	if not _told:
		_told = true
		main.build.say("It goes where you look. S is slower, Space is up, and E, low down, lets you out")


func _off() -> void:
	riding = -1
	main.player._zoom = _was_zoom
	for swan in swans:
		if swan.ridden:
			swan.ridden = false
			swan.speed = 0.0
			swan.velocity = Vector3.ZERO
			main.player.hold(null)


func _input(event: InputEvent) -> void:
	if riding < 0 or main.player.controls_locked or not event.is_action_pressed("interact") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var why := ashore()
	if why != "":
		main.build.say(why)


## Lets her out, if there's somewhere to stand. Otherwise says why not.
func ashore() -> String:
	var swan := swans[riding]
	var from := swan.global_position
	for r: float in [1.9, 2.8]:
		for k in 8:
			var a := swan.yaw + PI / 2.0 + k * TAU / 8.0
			var at := from + Vector3(sin(a) * r, 1.0, cos(a) * r)
			var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 6.5, 0), 1, [main.player.get_rid(), swan.get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or hit.normal.y < 0.7 or (hit.position.y < Island.SEA_LEVEL + 0.2 and hit.position.y > -30.0):
				continue
			var to: Vector3 = hit.position + Vector3(0, 0.12, 0)
			riding = -1
			main.player._zoom = _was_zoom
			swan.get_off(to)
			main.player.global_position = to
			swan.climb = 0.0
			swan.bank = 0.0
			swan.figure.global_rotation = Vector3(0, swan.yaw, 0)
			return ""
	return "Lower, and over something that isn't water"


func _moor(i: int) -> void:
	_away[i] = false
	swans[i].global_transform = Transform3D(Basis(), _home[i].origin)
	swans[i].figure.global_transform = _home[i]
	swans[i].yaw = _home[i].basis.get_euler().y


func _limit(p: Vector3) -> Vector3:
	p.x = clampf(p.x, -EDGE, EDGE)
	p.z = clampf(p.z, -EDGE, EDGE)
	p.y = clampf(p.y, maxf(SkyIslands.ground(p.x, p.z) if p.y > 60.0 else Island.height(p.x, p.z), Island.SEA_LEVEL) + 1.1, CEILING)
	return p


# ---- what it looks like ----

func _mesh(st: SurfaceTool, on: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", 400.0)
	on.add_child(mi)
	return mi


## A boat like a swan, looking toward -Z, with a cushion in it.
func _swan(i: int) -> Mount:
	var swan := Mount.new()
	swan.player = main.player
	swan.wings = true
	swan.top = 13.0
	swan.girth = 1.05
	swan.seat = Vector3(0, 0.50, 0.15)
	swan.limit = _limit
	var figure := Node3D.new()
	swan.figure = figure
	var body := Node3D.new()
	body.name = "Body"
	figure.add_child(body)
	add_child(swan)
	var white := Color("fff6f2")
	var blush: Color = [Color("ffd0dc"), Color("d8d0ff")][i]
	var hull := []                              # from the breast to the tail: [middle, half as wide, half as deep, two colours]
	for k in 13:
		var t := k / 12.0
		var fat := 0.06 + 0.72 * pow(sin(PI * (0.06 + t * 0.88)), 0.7)
		hull.append([Vector3(0, -0.12 + 0.34 * pow(absf(t - 0.42) * 1.7, 2.4), lerpf(-1.55, 1.75, t)), fat, fat * 0.62, blush, white])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.PEARL)
	Loft.skin(st, hull, 18)
	TownKit.kind(st, TownKit.MATTE)
	var down := white.lerp(blush, 0.45)
	for k in range(1, 15):                      # feathers all along her, each row over the next
		var t := 0.04 + k / 16.0
		var mid := Vector3(0, -0.12 + 0.34 * pow(absf(t - 0.42) * 1.7, 2.4), lerpf(-1.55, 1.75, t))
		var fat := 0.06 + 0.72 * pow(sin(PI * (0.06 + minf(t, 1.0) * 0.88)), 0.7)
		for q in 17:
			var a := lerpf(-0.42, PI + 0.42, (q + 0.5 * (k % 2)) / 16.5)
			if t > 0.22 and t < 0.82 and sin(a) < -0.10:
				continue
			var n := Vector3(cos(a), -sin(a) * 1.5, 0).normalized()
			var at := mid + Vector3(cos(a) * fat, -sin(a) * fat * 0.62, 0) + n * 0.006
			_plume(st, at, (Vector3(0, 0, 1) + n * 0.10).normalized(), n, 0.27, 0.085, down.lerp(white, 0.3), white)
	var throat := []
	for k in 25:
		var t := k / 24.0
		throat.append(Vector3(0, 0.05 + 1.75 * t - 0.36 * smoothstep(0.75, 1.0, t), -1.30 - 0.42 * sin(lerpf(0.15, 3.5, t))))
	for k in 25:
		var t := k / 24.0
		var r := lerpf(0.27, 0.105, smoothstep(0.0, 0.75, t))
		var along: Vector3 = (throat[mini(k + 1, 24)] - throat[maxi(k - 1, 0)]).normalized()
		var out := Vector3.RIGHT.cross(along)
		if k > 0 and k < 23:
			for q in 9:
				var a := TAU * (q + 0.5 * (k % 2)) / 9.0
				var n := Vector3.RIGHT * cos(a) + out * sin(a)
				_plume(st, throat[k] + n * (r + 0.004), (-along + n * 0.09).normalized(), n, 0.10 + r * 0.45, 0.02 + r * 0.30, down.lerp(white, 0.4 + 0.4 * t), white)
	TownKit.kind(st, TownKit.PEARL)
	for k in 24:
		var r0 := lerpf(0.27, 0.105, smoothstep(0.0, 0.75, k / 24.0))
		var r1 := lerpf(0.27, 0.105, smoothstep(0.0, 0.75, (k + 1) / 24.0))
		TownKit.tube(st, throat[k], throat[k + 1] + (throat[k + 1] - throat[k]) * 0.15, r0, r1, white, 12)
	var head := Vector3(0, 1.50, -1.26)
	TownKit.ball(st, head, Vector3(0.155, 0.165, 0.23), white, 14)
	TownKit.kind(st, TownKit.MATTE)
	for row in 2:                               # a tail
		for k in 7:
			var a := (k - 3) * 0.20
			_plume(st, Vector3(sin(a) * 0.12, 0.10 + 0.06 * row, 1.42), Vector3(sin(a), 0.50 + 0.12 * row, cos(a)).normalized(), Vector3(0, 0.9, -0.45).normalized(), 0.85 - 0.22 * row, 0.11, down, white)
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, head + Vector3(0, -0.02, -0.16), head + Vector3(0, -0.12, -0.52), 0.085, 0.02, TownKit.GOLD, 10)
	Masonry.lathe(st, head + Vector3(0, 0.13, 0.03), [[0.0, 0.13], [0.05, 0.14], [0.06, 0.10]], TownKit.GOLD, 14)
	for k in 5:
		var a := TAU * k / 5.0
		TownKit.tube(st, head + Vector3(cos(a) * 0.12, 0.17, 0.03 + sin(a) * 0.12), head + Vector3(cos(a) * 0.15, 0.30, 0.03 + sin(a) * 0.15), 0.022, 0.004, TownKit.GOLD, 5)
	TownKit.ring(st, Vector3(0, 0.42, -1.50), 0.215, 0.028, Vector3(0, 0.9, 0.35).normalized(), TownKit.GOLD, 20)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, Vector3(0, 0.30, -1.76), Vector3.ONE * 0.075, Color("ffe2a8"), 9)
	TownKit.kind(st, TownKit.MATTE)
	for s: float in [-1.0, 1.0]:
		TownKit.ball(st, head + Vector3(0.125 * s, 0.03, -0.08), Vector3.ONE * 0.032, Color("3a2a4a"), 8)
		TownKit.tri(st, Vector3(0, 0.44, -1.70), Vector3(0.26 * s, 0.58, -1.70), Vector3(0.25 * s, 0.34, -1.70), Vector3(0, 0.1, -1).normalized(), [Color("d8688f"), Color("8a6cd0")][i])
	Masonry.lathe(st, Vector3(0, 0.22, 0.15), [[0.0, 0.55], [0.08, 0.60], [0.15, 0.52], [0.18, 0.0]], [Color("ff9cc0"), Color("b8a2f2")][i], 20)
	_mesh(st, body)
	for s: float in [-1.0, 1.0]:                # the wings
		var wing := Node3D.new()
		wing.name = "Right" if s > 0.0 else "Left"
		wing.position = Vector3(0.52 * s, 0.22, -0.25)
		body.add_child(wing)
		var w := SurfaceTool.new()
		w.begin(Mesh.PRIMITIVE_TRIANGLES)
		TownKit.kind(w, TownKit.MATTE)
		TownKit.tube(w, Vector3(-0.08 * s, -0.02, 0), Vector3(0.62 * s, 0.24, -0.02), 0.085, 0.05, white, 8)
		TownKit.tube(w, Vector3(0.62 * s, 0.24, -0.02), Vector3(1.10 * s, 0.38, 0.10), 0.05, 0.02, white, 8)
		for row in 4:                           # long ones at the back, short ones over them
			var many: int = [13, 12, 11, 10][row]
			for k in many:
				var u := float(k) / (many - 1)
				var a := lerpf(1.42, 0.16, pow(u, 1.25))
				var root := Vector3(0.05 * s, 0.01, 0).lerp(Vector3(1.06 * s, 0.37, 0.09), pow(u, 0.8)) + Vector3(0, 0.022 * row, 0)
				var way := Vector3(cos(a) * s, 0.26 + 0.05 * row, sin(a)).normalized()
				var long: float = [1.02, 0.72, 0.46, 0.26][row] * (0.72 + 0.34 * sin(u * 2.4))
				_plume(w, root, way, Vector3(-0.3 * s, 1.0, 0).normalized(), long, [0.105, 0.10, 0.09, 0.075][row], [blush, down, white, white][row], [down, white, white, white][row])
		_mesh(w, wing)
	var touch := StaticBody3D.new()
	touch.name = "Touch"
	touch.set_meta("story", "swan:%d" % i)
	touch.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.9, 1.7, 3.4)
	shape.position = Vector3(0, 0.45, 0)
	touch.add_child(shape)
	swan.add_child(touch)
	return swan


## One feather: round at the end, a shaft down the middle of it, and bent over a little.
func _plume(st: SurfaceTool, at: Vector3, way: Vector3, n: Vector3, long: float, wide: float, root: Color, tip: Color) -> void:
	var side := way.cross(n).normalized()
	n = side.cross(way).normalized()
	const HALF: Array[float] = [0.35, 0.85, 1.0, 0.72, 0.0]
	const ALONG: Array[float] = [0.0, 0.35, 0.68, 0.90, 1.0]
	for s: float in [-1.0, 1.0]:
		var lean := (n + side * s * 0.34).normalized()
		for k in 4:
			var bow := [ALONG[k] * ALONG[k] * long * 0.10, ALONG[k + 1] * ALONG[k + 1] * long * 0.10]
			var a: Vector3 = at + way * long * ALONG[k] - n * bow[0]
			var b: Vector3 = at + way * long * ALONG[k + 1] - n * bow[1]
			var c := a + side * s * wide * HALF[k] - n * wide * HALF[k] * 0.22
			var d := b + side * s * wide * HALF[k + 1] - n * wide * HALF[k + 1] * 0.22
			var dye := root.lerp(tip, ALONG[k])
			TownKit.tri(st, a, b, c, lean, dye)
			if k < 3:
				TownKit.tri(st, c, b, d, lean, dye.darkened(0.05))


func _build() -> Node3D:
	var on := Node3D.new()
	on.transform = Transform3D(Basis(WAY.cross(Vector3.UP), Vector3.UP, -WAY), FROM)       # out along -Z
	on.visible = false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for k in 26:
		Masonry.box(st, Transform3D(Basis(), Vector3(0, 0, -0.25 - k * 0.5)), Vector3(2.7, 0.10, 0.44), [Color("d8b094"), Color("e4bfa4"), Color("cfa58a")][k % 3])
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		TownKit.tube(st, Vector3(1.30 * s, -0.12, 0), Vector3(1.30 * s, -0.12, -LONG), 0.07, 0.07, TownKit.GOLD, 8)
		for k in 5:
			var z := -0.6 - k * 2.95
			TownKit.tube(st, Vector3(1.30 * s, -2.4, z), Vector3(1.30 * s, 0.86 if k in [0, 1, 4] else 0.0, z), 0.075, 0.055, TownKit.GOLD, 8)
			if k in [0, 1, 4]:
				TownKit.kind(st, TownKit.GLOW)
				TownKit.ball(st, Vector3(1.30 * s, 0.99, z), Vector3.ONE * 0.12, TownKit.LIGHT if k % 2 else Color("ffd6e8"), 9)
				TownKit.kind(st, TownKit.BRASS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for s: float in [-1.0, 1.0]:
		TownKit.garland(st, Vector3(1.33 * s, 0.80, -0.6), Vector3(1.33 * s, 0.80, -3.55), 0.24, Vector3(s, 0, 0), [Color("ff9cc6"), Color("fff0b0"), Color("c8b0ff")], rng, 0.12)
	var last := Vector3(-1.30, 0.86, -12.4)                  # an arch at the end of it, with a star
	for k in range(1, 17):
		var a := PI * k / 16.0
		var p := Vector3(-cos(a) * 1.30, 0.86 + sin(a) * 2.5, -12.4)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.tube(st, last, p, 0.055, 0.055, TownKit.GOLD, 8)
		TownKit.garland(st, last, p, 0.0, Vector3(0, 0, 1), [Color("ffffff"), Color("ffc4da"), Color("c8b0ff")], rng, 0.14)
		last = p
	TownKit.finial(st, Vector3(0, 3.36, -12.4), 1.2)
	_mesh(st, on)
	var body := StaticBody3D.new()
	body.collision_layer = 0
	for q: Array in [[Vector3(2.7, 0.2, LONG), Vector3(0, -0.05, -LONG / 2.0)], [Vector3(0.12, 1.0, 3.1), Vector3(1.32, 0.45, -2.1)], [Vector3(0.12, 1.0, 3.1), Vector3(-1.32, 0.45, -2.1)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = q[0]
		shape.position = q[1]
		body.add_child(shape)
	on.add_child(body)
	return on
