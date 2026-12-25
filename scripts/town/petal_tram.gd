class_name PetalTram
extends Node3D
## The Petal Tram: gondolas like open flowers that go from the plaza, over the roofs, to the old cable car,
## and on up to Highbloom once that's there. They hang from a ribbon of light which is only to be seen where a
## gondola happens to be, so that there's nothing over the town when there's nothing in it. There's no front
## and no back, and nobody pays. The witch can ride; so do the newcomers (settlers.gd), about their own affairs.

## The stops: where each is, and which way its bench of a platform looks.
const STOPS := [Vector3(-28.5, 0.0, -86.2), Vector3(92.0, 10.75, -170.0), Vector3(62.0, 150.0, -452.0)]
const NAMES := ["the plaza", "the cable car", "Highbloom"]
const LEGS := [
	[Vector3(-28.5, 0.0, -86.2), Vector3(-26.0, 20.0, -88.0), Vector3(-4.0, 37.0, -104.0), Vector3(40.0, 39.0, -134.0), Vector3(80.0, 27.0, -160.0), Vector3(92.0, 10.75, -170.0)],
	[Vector3(92.0, 10.75, -170.0), Vector3(101.0, 34.0, -186.0), Vector3(112.0, 88.0, -245.0), Vector3(108.0, 130.0, -325.0), Vector3(88.0, 150.0, -400.0), Vector3(62.0, 150.0, -452.0)],
]
const PACE := [8.5, 12.5]
const REST := 11.0
const TOP := 0.28                  # how high a platform is over what it stands on
const OUT := 4.25                  # from the middle of a platform to the middle of a gondola standing at it
const SEATS := 4
const THREAD := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float night = 0.0;
void fragment() {
	float far = abs(UV.y * 2.0 - 1.0);
	float run = 0.75 + 0.25 * sin(UV.y * 60.0 - TIME * 5.0);
	ALBEDO = mix(vec3(1.0, 0.62, 0.80), vec3(0.62, 0.86, 1.0), UV.y) * pow(1.0 - far, 1.6) * run * mix(0.55, 1.0, night);
}"""

var main: Node
var cars: Array[AnimatableBody3D] = []
var riding := -1                  # which gondola the witch is in
var _paint: ShaderMaterial
var _thread: ShaderMaterial
var _curves: Array[Curve3D] = []
var _long: Array[float] = []
var _clock := 0.0
var _rush := 1.0
var _at := [-1, -1]               # which stop each gondola is standing at, or -1
var _stands: Array[Node3D] = []
var _aboard := [{}, {}]           # seat -> who's in it
var _look := 0.0
var _told := false


func _ready() -> void:
	_paint = TownGrowth._material(TownKit.PAINT)
	_thread = TownGrowth._material(THREAD)
	for leg: Array in LEGS:
		var curve := Curve3D.new()
		for i in leg.size():
			var a: Vector3 = leg[maxi(i - 1, 0)]
			var b: Vector3 = leg[mini(i + 1, leg.size() - 1)]
			curve.add_point(leg[i], (a - b) / 5.0, (b - a) / 5.0)
		_curves.append(curve)
		_long.append(curve.get_baked_length())
	for i in STOPS.size():
		_stands.append(_platform(i))
	for i in 2:
		cars.append(_gondola(i))
	_show_what_is()


static func running() -> bool:
	return StoryState.has_flag("town:tram")


## How many stops there are, by now.
static func stops() -> int:
	return 3 if StoryState.has_flag("town:high") else 2


func _show_what_is() -> void:
	for i in _stands.size():
		var there := running() and i < stops()
		if _stands[i].visible != there or _stands[i].process_mode == PROCESS_MODE_DISABLED:
			_stands[i].visible = there
			if i < 2:
				main.foliage._clear(Rect2(STOPS[i].x - 3.4, STOPS[i].z - 3.4, 6.8, 6.8), there)
			for body: StaticBody3D in _stands[i].find_children("*", "StaticBody3D", true, false):
				body.collision_layer = 3 if there else 0
	for car in cars:
		car.visible = running()
		car.collision_layer = 3 if running() else 0
	var h := Town.hour()
	var night := smoothstep(17.6, 19.6, h) if h > 12.0 else 1.0 - smoothstep(5.0, 6.6, h)
	_paint.set_shader_parameter("night", night)
	_thread.set_shader_parameter("night", night)


# ---- where they are ----

func _round() -> float:
	var out := 0.0
	for i in stops() - 1:
		out += (_long[i] / PACE[i] + REST) * 2.0
	return out


## Where a gondola is, so far into its round: [where, the stop it's at or -1, which way it's bound].
func where(t: float) -> Array:
	var last := stops() - 1
	t = fposmod(t, _round())
	var at := 0
	var bound := 1
	while true:
		if t < REST:
			return [berth(at, bound), at, bound]
		t -= REST
		var leg := at if bound == 1 else at - 1
		var takes: float = _long[leg] / PACE[leg]
		if t < takes:
			var k := smoothstep(0.0, 1.0, t / takes)
			var along := k if bound == 1 else 1.0 - k
			var p := _curves[leg].sample_baked(along * _long[leg], true)
			var next := _curves[leg].sample_baked(minf(along * _long[leg] + 1.5, _long[leg]), true)
			var way := (next - p).slide(Vector3.UP).normalized()
			if way == Vector3.ZERO:
				way = (LEGS[leg][-1] - LEGS[leg][-2]).slide(Vector3.UP).normalized()
			var mid: Vector3 = p + way.cross(Vector3.UP) * 2.6 * bound + Vector3(0, TOP, 0)
			var from := berth(at, bound)
			var to := berth(at + bound, bound)
			var on := from.lerp(mid, smoothstep(0.035, 0.14, k)).lerp(to, smoothstep(0.86, 0.965, k))      # straight up first, and then away
			on.y = lerpf(lerpf(from.y, mid.y, smoothstep(0.0, 0.03, k)), to.y, smoothstep(0.97, 1.0, k))
			return [on, -1, bound]
		t -= takes
		at += bound
		if at == last or at == 0:
			bound = -bound
			if at == 0:
				return [berth(0, 1), 0, 1]
	return []


## Where a gondola stands at a stop. In the middle there's a side for each way it might be going.
func berth(stop: int, bound: int) -> Vector3:
	return STOPS[stop] + facing(stop) * Vector3(OUT * (float(bound) if stop == 1 and stops() == 3 else 1.0), TOP, 0)


static func facing(stop: int) -> Basis:
	return Basis(Vector3.UP, [PI / 2.0, 0.5, 0.3][stop])


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_show_what_is()
	if not running():
		return
	_clock += delta * (_rush if riding < 0 and _aboard[0].is_empty() and _aboard[1].is_empty() else 1.0)
	for i in 2:
		var now := where(_clock + _round() * 0.5 * i)
		var was := cars[i].position
		cars[i].position = now[0] + Vector3(0, sin(Time.get_ticks_msec() * 0.0011 + i * 2.0) * 0.05, 0)
		var way: Vector3 = cars[i].position - was
		var lean := Vector3.ZERO
		if way.length() > 0.01 and way.length() < 3.0:
			lean = way.slide(Vector3.UP) / maxf(delta, 0.001) * 0.010
			var th: Node3D = cars[i].get_node("Thread")
			th.visible = true
			th.look_at(th.global_position + way, Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
		cars[i].rotation.x = lerpf(cars[i].rotation.x, lean.z, 1.0 - exp(-1.5 * delta))
		cars[i].rotation.z = lerpf(cars[i].rotation.z, -lean.x, 1.0 - exp(-1.5 * delta))
		if now[1] != _at[i]:
			_at[i] = now[1]
			if now[1] >= 0:
				cars[i].get_node("Thread").visible = false
				_come_in(i, now[1])
			elif cars[i].global_position.distance_to(main.player.global_position) < 40.0:
				Sound.at("mount", cars[i].global_position, -16.0)
		for seat: int in _aboard[i]:
			var who: Node3D = _aboard[i][seat]
			who.global_position = cars[i].to_global(_seat(seat) + Vector3(0, 0.12, 0))
			who.look(cars[i].rotation.y + _turn(seat))
	if riding >= 0:
		var player: CharacterBody3D = main.player
		if player.resting == "":             # off on her broom
			riding = -1
			player.hold(null)
		else:
			player.global_position = cars[riding].to_global(_seat(0) + Vector3(0, 0.14, 0))


func _come_in(car: int, stop: int) -> void:
	var near: bool = cars[car].global_position.distance_to(main.player.global_position) < 40.0
	if near:
		Sound.at("ding", cars[car].global_position + Vector3(0, 2, 0), -9.0)
	_rush = 1.0
	if riding == car:
		main.build.say("%s. E, to get out" % NAMES[stop].capitalize() if stop != 2 else "Highbloom. E, to get out")


func _input(event: InputEvent) -> void:
	if riding < 0 or not event.is_action_pressed("interact") or event.is_echo() or main.player.controls_locked:
		return
	get_viewport().set_input_as_handled()
	if _at[riding] < 0:
		main.build.say("It'll be a minute yet. There's a good deal to look at")
		return
	var stop: int = _at[riding]
	riding = -1
	main.player.hold(null)
	main.player.leave(STOPS[stop] + Vector3(0, TOP + 0.05, 0))


# ---- what she can do ----

func hint(what: String) -> String:
	if riding >= 0:
		return ""
	if what.begins_with("bell"):
		return "It's on its way" if _rush > 1.0 else "It's here" if what.trim_prefix("bell").to_int() in _at else "E  Ring for the tram"
	var i := what.trim_prefix("car").to_int()
	if _at[i] < 0:
		return ""
	return "E  Get in   ·   to %s" % NAMES[_at[i] + int(where(_clock + _round() * 0.5 * i)[2])]


func use(what: String) -> void:
	if riding >= 0:
		return
	if what.begins_with("bell"):
		var stop := what.trim_prefix("bell").to_int()
		if not stop in _at:
			_rush = 5.0
			Sound.at("ding", STOPS[stop] + Vector3(0, 1.6, 0), 0.0)
		return
	var i := what.trim_prefix("car").to_int()
	if _at[i] < 0:
		return
	riding = i
	var car := cars[i]
	main.player.rest("sit", car.to_global(_seat(0) + Vector3(0, 0.14, 0)), car.rotation.y + PI + _turn(0), car.to_global(_seat(0) + Vector3(0, 0.66, 0)))
	main.player.hold(car)
	if not _told:
		_told = true
		main.build.say("E gets you out, at any stop. Or stay in. It only goes round")


## Which gondola is standing at a stop with room in it, bound the right way, or -1.
func waiting(stop: int, to: int) -> int:
	for i in 2:
		if _at[i] == stop and _aboard[i].size() < SEATS - 1 and signi(to - stop) == int(where(_clock + _round() * 0.5 * i)[2]):
			return i
	return -1


## Takes somebody in. False if there's no seat.
func take(who: Node3D, car: int) -> bool:
	for seat in range(1, SEATS):
		if not _aboard[car].has(seat):
			_aboard[car][seat] = who
			return true
	return false


## The stop that somebody's gondola is standing at, or -1.
func stop_of(who: Node3D) -> int:
	for i in 2:
		if who in _aboard[i].values():
			return _at[i]
	return -1


func put_out(who: Node3D) -> void:
	for i in 2:
		for seat: int in _aboard[i].keys():
			if _aboard[i][seat] == who:
				_aboard[i].erase(seat)


static func _turn(seat: int) -> float:
	return [0.0, PI, PI / 2.0, -PI / 2.0][seat]


static func _seat(seat: int) -> Vector3:
	return Basis(Vector3.UP, _turn(seat)) * Vector3(0, 0, -0.62)


# ---- what it looks like ----

## A gondola: a cup of petals with a bench round the inside, a stem over the top, and a lamp like a bud.
func _gondola(i: int) -> AnimatableBody3D:
	var car := AnimatableBody3D.new()
	car.sync_to_physics = false
	car.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	car.set_meta("story", "tram:car%d" % i)
	add_child(car)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dyes: Array = [[Color("ff9cc0"), Color("ffc4da")], [Color("b8a2f2"), Color("d8ccff")]][i]
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(0, -0.10, 0), [[0.0, 0.0], [0.0, 0.92], [0.10, 1.04], [0.101, 0.0]], Color("a8745a"), 24)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		if k == 7:
			continue                        # the way in
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var rows := []
		for r in 7:
			var t := r / 6.0
			var far := 0.98 + 0.42 * sin(t * PI * 0.55)
			var w := 0.46 * sin(PI * pow(t * 0.86 + 0.12, 0.75)) + 0.04
			var y := -0.02 + 0.92 * t - 0.10 * t * t
			rows.append([out * (far - 0.07) - side * w + Vector3(0, y, 0), out * (far + 0.05) + Vector3(0, y, 0), out * (far - 0.07) + side * w + Vector3(0, y, 0)])
		for r in 6:
			for s in 2:
				Masonry.quad(st, rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s + 1], dyes[0].lerp(dyes[1], r / 5.0).darkened(0.05 * s))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, Vector3(0, 0.02, 0), 1.05, 0.045, Vector3.UP, TownKit.GOLD, 32)
	for s: float in [-1.0, 1.0]:                # the stem, up both sides and over
		var last := Vector3(1.12 * s, 0.0, 0.0)
		for k in range(1, 13):
			var a := k / 12.0 * PI / 2.0
			var p := Vector3(cos(a) * 1.18 * s, sin(a) * 2.65, 0)
			TownKit.tube(st, last, p, 0.045, 0.045, TownKit.GOLD, 8)
			if k in [3, 6, 9]:
				TownKit.kind(st, TownKit.MATTE)
				TownKit.leaf(st, p, Vector3(0.5 * s, 0.8, 0.35).normalized(), Vector3(0, 0.3, 1).normalized(), 0.32, TownKit.LEAF[k % 4])
				TownKit.leaf(st, p, Vector3(0.5 * s, 0.8, -0.35).normalized(), Vector3(0, 0.3, -1).normalized(), 0.32, TownKit.LEAF[(k + 1) % 4])
				TownKit.kind(st, TownKit.BRASS)
			last = p
	TownKit.ball(st, Vector3(0, 2.72, 0), Vector3(0.12, 0.10, 0.12), TownKit.ROSE_GOLD, 10)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, Vector3(0, 2.30, 0), Vector3(0.13, 0.17, 0.13), Color("ffe2a8"), 12)
	TownKit.kind(st, TownKit.MATTE)
	for k in 5:                                 # what the bud sits in
		var a := TAU * k / 5.0
		TownKit.leaf(st, Vector3(0, 2.52, 0), Vector3(cos(a) * 0.5, -0.8, sin(a) * 0.5).normalized(), Vector3(cos(a), 0.4, sin(a)).normalized(), 0.26, dyes[0])
	for seat in SEATS:                          # four cushions, back to the petals
		var on := Transform3D(Basis(Vector3.UP, _turn(seat)), _seat(seat) + Vector3(0, 0.40, 0))
		Masonry.box(st, on, Vector3(0.62, 0.10, 0.42), Color("fff0f4"))
		Masonry.box(st, on * Transform3D(Basis(), Vector3(0, -0.20, 0.02)), Vector3(0.54, 0.30, 0.30), Color("c98aa8"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", 400.0)
	car.add_child(mi)
	for box: Array in [[Vector3(2.0, 0.12, 2.0), Vector3(0, -0.05, 0)], [Vector3(0.14, 0.9, 1.7), Vector3(-1.12, 0.4, 0)], [Vector3(1.7, 0.9, 0.14), Vector3(0, 0.4, -1.12)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.position = box[1]
		car.add_child(shape)
	var lamp := OmniLight3D.new()
	lamp.position.y = 2.2
	lamp.light_color = Color("ffd9a8")
	lamp.light_energy = 0.7
	lamp.omni_range = 5.0
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 40.0
	lamp.distance_fade_length = 15.0
	car.add_child(lamp)
	var thread := Node3D.new()
	thread.name = "Thread"
	thread.position.y = 2.80
	car.add_child(thread)
	for turn: float in [0.0, PI / 2.0]:
		var quad := MeshInstance3D.new()
		quad.mesh = QuadMesh.new()
		quad.mesh.size = Vector2(0.10, 34.0)
		quad.rotation = Vector3(-PI / 2.0, 0, 0)
		quad.basis = Basis(Vector3.BACK, turn) * quad.basis
		quad.material_override = _thread
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thread.add_child(quad)
	return car


## A round step with one great flower leaning over it, and a bell on the stem.
func _platform(i: int) -> Node3D:
	var on := Node3D.new()
	on.position = STOPS[i]
	on.basis = facing(i)
	add_child(on)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(0, -1.6, 0), [[0.0, 2.3], [1.45, 2.7], [1.60, 2.95], [1.72, 3.0], [1.721, 2.86], [1.601 + TOP, 2.86], [1.602 + TOP, 0.0]], Color("f0e4dc"), 32)
	Masonry.lathe(st, Vector3(0, TOP, 0), [[0.0, 2.6], [0.012, 2.6], [0.013, 0.0]], Color("e8c8d4"), 32)
	for k in 10:
		var a := TAU * k / 10.0
		var out := Vector3(cos(a), 0, sin(a))
		TownKit.leaf(st, out * 0.7 + Vector3(0, TOP + 0.02, 0), out, Vector3.UP, 1.7, Color("fff4f0") if k % 2 == 0 else Color("d8a8c0"))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, Vector3(0, TOP - 0.02, 0), 2.92, 0.05, Vector3.UP, TownKit.GOLD, 40)
	var foot := Vector3(-2.1, TOP, 0)
	var last := foot
	for k in range(1, 11):
		var t := k / 10.0
		var p := foot + Vector3(1.75 * t * t, 3.75 * sin(t * PI * 0.5), 0)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.tube(st, last, p, 0.11 - 0.05 * t, 0.105 - 0.05 * t, TownKit.GOLD, 10)
		if k % 2 == 0 and k < 9:
			TownKit.kind(st, TownKit.MATTE)
			for s: float in [-1.0, 1.0]:
				TownKit.leaf(st, p, Vector3(0.3, 0.45, s).normalized(), Vector3(0.2, 1, 0).normalized(), 0.85 - 0.45 * t, TownKit.LEAF[k % 4])
		last = p
	var seat := Transform3D(Basis(), Vector3(-0.2, TOP, 2.1))     # somewhere to wait
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, seat * Transform3D(Basis(), Vector3(0, 0.44, 0)), Vector3(1.7, 0.07, 0.42), Color("c98aa8"))
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-0.7, 0.7]:
		TownKit.tube(st, seat * Vector3(s, 0, 0), seat * Vector3(s, 0.42, 0), 0.05, 0.03, TownKit.GOLD, 8)
	Masonry.lathe(st, Vector3(-1.62, TOP + 1.30, 0.16), [[0.0, 0.15], [0.05, 0.12], [0.18, 0.08], [0.22, 0.0]], TownKit.GOLD, 14)
	TownKit.tube(st, Vector3(-2.02, TOP + 1.52, 0.02), Vector3(-1.62, TOP + 1.53, 0.16), 0.02, 0.02, TownKit.GOLD, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", 400.0)
	on.add_child(mi)
	var flower := MeshInstance3D.new()
	flower.mesh = TownKit.canopy()
	flower.material_override = _paint
	flower.set_instance_shader_parameter("tall", 400.0)
	flower.transform = Transform3D(Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.35), last)
	on.add_child(flower)
	var lamp := OmniLight3D.new()
	lamp.position = last - Vector3(0, 0.8, 0)
	lamp.light_color = Color("ffd9b8")
	lamp.light_energy = 0.8
	lamp.omni_range = 6.0
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 40.0
	lamp.distance_fade_length = 15.0
	on.add_child(lamp)
	var floor_ := StaticBody3D.new()
	var disc := CollisionShape3D.new()
	disc.shape = CylinderShape3D.new()
	disc.shape.radius = 2.9
	disc.shape.height = 1.6 + TOP
	disc.position.y = TOP - (1.6 + TOP) / 2.0
	floor_.add_child(disc)
	for q: Array in [[Vector3(0.3, 3.4, 0.3), Vector3(-2.0, TOP + 1.7, 0)], [Vector3(1.7, 0.48, 0.42), Vector3(-0.2, TOP + 0.24, 2.1)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = q[0]
		shape.position = q[1]
		floor_.add_child(shape)
	on.add_child(floor_)
	for k in 12:                                # an edge that can be walked up
		var ramp := CollisionShape3D.new()
		ramp.shape = BoxShape3D.new()
		ramp.shape.size = Vector3(1.0, 0.1, 1.7)
		ramp.transform = Transform3D(Basis(Vector3.UP, TAU * k / 12.0) * Basis(Vector3.BACK, -0.32), Basis(Vector3.UP, TAU * k / 12.0) * Vector3(3.22, TOP - 0.21, 0))
		floor_.add_child(ramp)
	var bell := StaticBody3D.new()
	bell.set_meta("story", "tram:bell%d" % i)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.7, 1.9, 0.7)
	shape.position = Vector3(-1.75, TOP + 0.95, 0.08)
	bell.add_child(shape)
	on.add_child(bell)
	return on
