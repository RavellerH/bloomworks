class_name FirstStar
extends StarLand
## Where the stars came down, and what became of it. The old dragon under the town knows the way, if she's
## asked nicely; she remembers three things on the road, from the inside; the nest is empty, as she knew that
## it would be. Eleven women had got there first. Then there's a lamp to be lit, and a long way to jump.
## The country itself is in StarLand, the words are in StarWords, the flying is in DragonRide.

const ORDER := ["song", "down", "under"]
const GATE := Vector3(0, 52, 690)
const OUT := 1010.0               # past this, it's home
const NEAR := 58.0                # how near to one of the lights she has to be
const RIDER_LOOK := 24
const NOTES := [0.794, 0.944, 1.060, 1.260]
const ROUNDS := [[1, 3, 2], [0, 2, 3, 1], [2, 3, 1, 0, 2]]

var ride: DragonRide
var _ask: StaticBody3D
var _then_at := ""                # which memory she's in
var _eye: Camera3D
var _stars: Array = []            # the four that are awake: [node, label]
var _round := 0
var _given := 0
var _listening := false
var _heave := 0.0
var _third := 0
var _flash := 4.0
var _leapt := false
var _choir: Array = []


static func open() -> bool:
	return Quests.is_active("moira_star") or Quests.is_completed("moira_star")


func _ready() -> void:
	ride = DragonRide.new()
	ride.main = main
	ride.player = player
	ride.place = self
	ride.said.connect(func(text: String): said.emit(text))
	build.dragon = ride
	get_parent().add_child.call_deferred(ride)
	_ask = StaticBody3D.new()
	_ask.collision_layer = 0
	_ask.collision_mask = 0
	_ask.set_meta("far", "star|ask")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(6.0, 6.0, 9.6)
	_ask.add_child(shape)
	var head := Frostpeak.dragon_head
	_ask.transform = Transform3D(head.basis.orthonormalized(), head * Vector3(0, 0.6, 1.4))
	get_parent().add_child.call_deferred(_ask)
	_eye = Camera3D.new()
	_eye.far = sight
	add_child(_eye)


func _process(_delta: float) -> void:
	_ask.collision_layer = 2 if open() and ride.state == "home" else 0


func doorstep() -> Array:
	return [on_nest(BED + Vector3(6.5, 0.2, 2.0)), 0.0]


func song() -> String:
	return "first_star"


func underfoot(p: Vector3) -> String:
	return "glass" if p.y - middle.y > NEST.y + 50.0 else "grass"


# ---- there and back ----

## On the mountain: she's asked, and she thinks about it, and she gets up.
func _ask_her() -> void:
	if has("asked"):
		_up_and_away()
		return
	mark("asked")
	said.emit("You ask her nicely")
	Music.moment("mystery", 30.0)
	var face := Frostpeak.dragon_head
	var ahead := face.basis.z.normalized()
	var yaw := atan2(-ahead.x, -ahead.z)
	var at := Frostpeak.dragon_chest + Vector3(0, 4.6, 0) + ahead * 5.0
	var turn := Basis(Vector3.UP, yaw)
	var shots := []
	for i in StarWords.OFF.size():
		var s: Array = StarWords.OFF[i]
		shots.append({"from": at + turn * s[0], "to": at + turn * s[1], "look": at + turn * s[2], "look_to": at + turn * s[3], "time": s[4], "fov": s[5], "text": StoryState.address(s[6])})
	shots[1].at = 0.0
	shots[1].act = func():
		ride.wait_at(at, yaw)
		ride.figure.low = 1.0
		ride.create_tween().tween_property(ride.figure, "low", 0.0, 3.5).set_trans(Tween.TRANS_SINE)
		Sound.play("dragon", -9.0)
		_snow(at)
	scene.environment = null
	scene.kept = "She got up"
	scene.play(shots)
	scene.ended.connect(_up_and_away, CONNECT_ONE_SHOT)


func _snow(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 200
	p.lifetime = 3.0
	p.one_shot = true
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5, 1, 9)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	var flake := SphereMesh.new()
	flake.radius = 0.11
	flake.height = 0.2
	flake.radial_segments = 6
	flake.rings = 3
	flake.material = Palette.toon(Color("f4f7ff"), 1.0, true)
	p.mesh = flake
	main.add_child(p)
	p.global_position = at + Vector3(0, 1.5, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _up_and_away() -> void:
	var face := Frostpeak.dragon_head
	var ahead := face.basis.z.normalized()
	ride.move(Frostpeak.dragon_chest + Vector3(0, 15.0, 0) + ahead * 16.0, atan2(-ahead.x, -ahead.z))
	ride.board()
	Sound.play("dragon", -12.0)
	said.emit("She goes where you look.  W quicker, S slower, Space up, E to land." + ("  And up is a good deal further than you'd think" if not has("in") else ""))


func _go_in() -> void:
	veil(func():
		raise()
		ride.move(middle + GATE, 0.0)
		wear(true)
		came()
		_air(GATE, 0.0)
		if not has("in"):
			mark("in")
			_along([GATE, GATE + Vector3(0, 6, -90), GATE + Vector3(0, 2, -190)], StarWords.FIRST, {}, "There's a top to the sky"), Color(1.0, 0.90, 0.82))


func _go_out() -> void:
	veil(func():
		wear(false)
		left()
		ride.move(Vector3(40, 215, -250), PI)
		ride.mount.climb = -0.2, Color(1.0, 0.90, 0.82))


func veil(then_: Callable, colour := Color(0.97, 0.95, 0.98)) -> void:
	Sound.play("whoosh", -9.0)
	super(then_, colour)


## She flies along a line (from the middle), and the camera with her.
func _along(points: Array, shots: Array, acts := {}, words := "", then_ := Callable()) -> void:
	var total := 0.0
	for s: Array in shots:
		total += s[2]
	var curve := Curve3D.new()
	for i in points.size():
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (a - b) / 6.0, (b - a) / 6.0)
	var long := curve.get_baked_length()
	var out := []
	var t := 0.0
	for s: Array in shots:
		var a := curve.sample_baked(t / total * long, true)
		var b := curve.sample_baked((t + s[2]) / total * long, true)
		out.append([a + s[0], b + s[1], a, b, s[2], s[3], s[4]])
		t += s[2]
	ride.follow(points.map(func(p: Vector3) -> Vector3: return middle + p), total)
	play(out, Vector3.ZERO, acts, words, func():
		ride.move(ride.where(), ride.mount.yaw)
		ride.mount.speed = 20.0
		if then_.is_valid():
			then_.call())


## Where she may fly to.
func keep(p: Vector3) -> Vector3:
	var q := p - middle
	if _then_at == "down":
		var off := Vector2(q.x - FIRE.x, q.z - FIRE.z).limit_length(330.0)
		return middle + Vector3(FIRE.x + off.x, clampf(q.y, FIRE.y + 6.0, FIRE.y + 470.0), FIRE.z + off.y)
	q.y = clampf(q.y, FLOOR + 30.0, 330.0)
	var from_nest := Vector2(q.x, q.z).length()
	if from_nest < NEST_WIDE + 4.0:
		q.y = maxf(q.y, ground(q.x, q.z) + 3.6) if q.y > NEST.y - 14.0 else q.y
	return middle + q


# ---- things to touch ----

func all_three() -> bool:
	return ORDER.all(func(m: String) -> bool: return has(m))


func next_light() -> String:
	for which: String in ORDER:
		if not has(which):
			return which
	return "nest" if not has("empty") else ""


func a_light() -> String:
	if busy or going or _then_at != "" or not has("in"):
		return ""
	var which := next_light()
	if which == "":
		return ""
	var q: Vector3 = ride.where() - middle - (on_nest(BED) if which == "nest" else LIGHTS[which])
	return which if Vector2(q.x, q.z).length() < NEAR and q.y > -25.0 and q.y < 95.0 else ""


func arrive(which: String) -> void:
	busy = true
	player.controls_locked = true
	var c: Vector3 = on_nest(BED) if which == "nest" else LIGHTS[which]
	_eye.position = c + (Vector3(-30, 11, 26) if which == "nest" else Vector3(-26, 15, 34))
	_eye.look_at(middle + c + Vector3(0, 5, 0))
	_eye.fov = 52.0
	_eye.environment = world
	_eye.make_current()
	if which == "nest":
		ride.settle(middle + on_nest(BED) + Vector3(0, DragonRide.LOW, 0), 0.0, func():
			ride._down_you_get()
			busy = false
			_empty(), 3.4)
		return
	ride.settle(middle + LIGHTS[which] + Vector3(0, 1.4 + DragonRide.LOW, 0), ride.mount.yaw, func():
		busy = false
		_remember(which), 2.8)


func hint(tag: String) -> String:
	if busy or asking():
		return ""
	match tag:
		"ask":
			return "E  Go flying" if has("asked") else "E  Ask her, nicely"
		"dragon":
			return "E  Up you get" if ride.state == "down" and _then_at == "" else ""
		"nest":
			return "E  Look" if has("empty") else ""
		"shoes":
			return "E  Eleven pairs of shoes"
		"saucer":
			return "E  There's something under the saucer" if has("shoes") else "A saucer"
		"seats":
			return "E  Ask the air" if has("letter") and not has("sung") else "Eleven stones, in a ring. There's room between them"
		"lamp":
			return "E  Light it" if has("sung") and not has("lit") else "Somebody's in" if has("lit") else ""
	return ""


func use(tag: String) -> void:
	if busy or asking() or going or scene.playing():
		return
	match tag:
		"ask":
			if open() and ride.state == "home":
				_ask_her()
		"dragon":
			if ride.state == "down":
				ride.board()
		"nest":
			if has("empty"):
				said.emit(StarWords.AGAIN[0 if has("home") else 1])
		"shoes":
			mark("shoes")
			pages.open(StarWords.SHOES)
		"saucer":
			if has("shoes"):
				if not has("letter"):
					Sound.play("page_found", -5.0)
				mark("letter")
				pages.open(StarWords.LETTER)
		"seats":
			if has("letter") and not has("sung"):
				_eleven()
		"lamp":
			if has("sung") and not has("lit"):
				_light_it()


# ---- what she remembers ----

func _remember(which: String) -> void:
	Sound.play("breath", -4.0, 0.7)
	Sound.play("swell", -7.0)
	veil(func():
		_then_at = which
		now.visible = false
		then[which].visible = true
		player._model.visible = false
		_air(Vector3.ZERO, 0.0)
		call("_begin_" + which), TINTS[which].lightened(0.55))


func _wake_up(which: String) -> void:
	veil(func():
		_then_at = ""
		then[which].visible = false
		now.visible = true
		player._model.visible = true
		player.camera.make_current()
		player.controls_locked = false
		player.performing = &""
		ride.figure.shine(0.0)
		ride.figure.scale = Vector3.ONE * DragonRide.BIG
		ride.mount.top = 21.0
		mark(which)
		_show_marks()
		ride.move(middle + LIGHTS[which] + Vector3(0, 9, 0), ride.mount.yaw)
		ride._let_go(player.global_position)
		ride.state = "down"
		ride.board()
		player._model.visible = true
		_air(LIGHTS[which], 0.0)
		if all_three():
			said.emit("The middle of it, now. She goes slower"), TINTS[which].lightened(0.55))


## A star, among four others, and a noise from a long way down.
func _begin_song() -> void:
	var spot := FIRE + Vector3(0, 235, 110)
	if _stars.is_empty():
		for i in 4:
			var it := Node3D.new()
			it.position = spot + Vector3([-13.0, -4.4, 4.4, 13.0][i], [1.6, -0.8, -0.8, 1.6][i], -24.0)
			var glint := MeshInstance3D.new()
			glint.mesh = SpellLight._star_of(1.15)
			glint.material_override = SpellLight.paint([Color("9cc8ff"), Color("ffc4e0"), Color("c8ffe0"), Color("ffe2a8")][i])
			it.add_child(glint)
			var number := Label3D.new()
			number.text = str(i + 1)
			number.font = UiKit.heading_font()
			number.font_size = 96
			number.pixel_size = 0.011
			number.outline_size = 20
			number.outline_modulate = Color("1a2050")
			number.position = Vector3(0, -2.3, 0)
			number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			number.visible = false
			it.add_child(number)
			then.song.add_child(it)
			_stars.append([it, number])
	for one: Array in _stars:
		one[0].visible = true
	_round = 0
	play(StarWords.MEMORIES.song.open, spot, {1: [4.0, func(): Sound.play("ding", -15.0, 0.8)]}, StarWords.MEMORIES.song.title, func():
		player.controls_locked = true
		_eye.position = spot + Vector3(0, 1.0, 9.0)
		_eye.rotation = Vector3(-0.10, 0, 0)
		_eye.fov = 52.0
		_eye.environment = world
		_eye.make_current()
		for one: Array in _stars:
			one[1].visible = true
		said.emit("Listen. Then give it back to them")
		get_tree().create_timer(1.4).timeout.connect(_sing_round))


func _sing_round() -> void:
	_listening = false
	_given = 0
	var line: Array = ROUNDS[_round]
	for i in line.size():
		get_tree().create_timer(i * 0.72).timeout.connect(_twinkle.bind(line[i]))
	get_tree().create_timer(line.size() * 0.72 + 0.1).timeout.connect(func(): _listening = true)


func _twinkle(i: int) -> void:
	Sound.play("ding", -7.0, NOTES[i])
	var it: Node3D = _stars[i][0].get_child(0)
	var tw := it.create_tween()
	tw.tween_property(it, "scale", Vector3.ONE * 2.1, 0.12)
	tw.tween_property(it, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func answer(i: int) -> void:
	if not _listening:
		return
	_twinkle(i)
	if ROUNDS[_round][_given] != i:
		_listening = false
		said.emit("Not quite. It didn't seem to mind. It began again")
		get_tree().create_timer(1.2).timeout.connect(_sing_round)
		return
	_given += 1
	if _given < ROUNDS[_round].size():
		return
	_listening = false
	said.emit(StarWords.MEMORIES.song.lines[_round])
	_round += 1
	if _round < ROUNDS.size():
		get_tree().create_timer(3.2).timeout.connect(_sing_round)
		return
	get_tree().create_timer(3.6).timeout.connect(func():
		for one: Array in _stars:
			one[1].visible = false
		play(StarWords.MEMORIES.song.shut, FIRE + Vector3(0, 235, 110), {}, "", _wake_up.bind("song")))


func _input(event: InputEvent) -> void:
	super(event)
	if _then_at == "song" and _listening and not scene.playing() and event is InputEventKey and event.pressed and not event.is_echo():
		for i in 4:
			if event.is_action_pressed("hotbar_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				answer(i)
				return


## Letting go, and falling, on purpose.
func _begin_down() -> void:
	var from := FIRE + Vector3(40, 440, 250)
	for one: Array in _stars:
		one[0].visible = false
	ride.figure.shine(1.0)
	then.down.get_node("Mark").visible = true
	ride.figure.rest = 0.0
	ride.move(middle + from, 0.2)
	ride.state = "ridden"
	ride.mount.led = true
	ride.mount.top = 34.0
	Music.moment("first_star", 90.0)
	play(StarWords.MEMORIES.down.open, from, {}, "", func():
		ride.mount.led = false
		ride.mount.climb = -0.5
		player._pitch.rotation.x = -0.75
		player._yaw.rotation.y = 0.16
		said.emit("There's a light, all by itself. Go down to it"))


func _landed() -> void:
	busy = true
	ride.mount.led = true
	then.down.get_node("Mark").visible = false
	Sound.play("swell", -5.0)
	burst(ride.where() - middle, [Color("fff0c8"), Color("ffd79a"), Color("cfe4ff")], 160, 0.3, 2.0)
	var c := FIRE + Vector3(0, 1.7, 0)
	ride.settle(middle + c + Vector3(-11, DragonRide.LOW, 14), -0.7, func():
		ride.create_tween().tween_method(ride.figure.shine, 1.0, 0.25, 3.0)
		var girl := EchoFigure.of("Linnet", "ual/Sitting_Idle", Color("fff0d0"))
		add_child(girl)
		girl.position = c + Vector3(0.4, 0.1, 3.6)
		girl.rotation.y = PI + 0.3
		girl.come(1.0)
		play(StarWords.MEMORIES.down.shut, c, {1: [3.2, func(): Sound.play("voice_gasp", -14.0, 1.35)]}, StarWords.MEMORIES.down.title, func():
			girl.go(1.0)
			_wake_up("down")), 2.4)


## It's heavy. She does it.
func _begin_under() -> void:
	_heave = 0.0
	_third = 0
	ride.mount.led = true
	ride.state = "busy"
	ride.figure.rest = 0.0
	ride.figure.scale = Vector3.ONE * 1.9
	_heft(0.0)
	if then.under.get_node("Land").find_children("*", "EchoFigure", true, false).is_empty():
		var folk := ["Bramble", "Barnaby", "Sorrel", "Pippa", "Garrick", "Odile", "Tobin", "Marlow"]
		for i in folk.size():
			var one := EchoFigure.of(folk[i], ["ual/Idle_Talking", "ual/Idle"][i % 2], Color("ffe6c0"))
			then.under.get_node("Land").add_child(one)
			var a := i * TAU / 8.0 + 0.7
			one.position = Vector3(cos(a) * 4.0, 1.75, sin(a) * 4.0)
			one.rotation.y = -a - PI / 2.0
			one._show(1.0)
			one._paint.set_shader_parameter("foot", -9999.0)
			one._shape.set_shader_parameter("foot", -9999.0)
			one._paint.set_shader_parameter("here", 9999.0)
			one._shape.set_shader_parameter("here", 9999.0)
	play(StarWords.MEMORIES.under.open, SINKING + Vector3(0, 2, 0), {0: [2.0, func(): Sound.play("groan", -10.0, 0.7)]}, StarWords.MEMORIES.under.title, func():
		player.controls_locked = true
		busy = true
		_eye.fov = 50.0
		_eye.environment = world
		_eye.make_current()
		said.emit("Get your back under it.   Hold Space"))


## How far up she has got it, 0 to 1.
func _heft(k: float) -> void:
	var land: Node3D = then.under.get_node("Land")
	land.position = SINKING + Vector3(0, 0.6 + 25.0 * k + sin(Time.get_ticks_msec() * 0.0013) * 0.25, 0)
	ride.mount.global_position = middle + land.position - Vector3(0, 12.4, 0)
	ride.mount.yaw = 0.6
	ride.mount.climb = 0.10 * k
	ride._set_figure()


func _lifting(delta: float) -> void:
	var held := Input.is_action_pressed("jump")
	_heave = clampf(_heave + (0.075 if held else -0.02) * delta, _third / 4.0, 1.0)
	ride.mount.climb = 0.0
	_heft(_heave)
	ride.figure.climb = 0.5 if held else 0.1
	ride.figure.speed = 0.0
	var a := 0.55 + _heave * 0.9
	_eye.position = SINKING + Vector3(sin(a) * 54.0, 9.0 + _heave * 7.0, cos(a) * 54.0)
	_eye.look_at(middle + SINKING + Vector3(0, 1.0 + _heave * 15.0, 0))
	if int(_heave * 4.0) > _third and _third < 3:
		_third += 1
		said.emit(StarWords.MEMORIES.under.lines[_third - 1])
		Sound.play("ding", -9.0, NOTES[_third])
		Sound.play("splash", -9.0, 0.6)
	if _heave >= 1.0:
		_then_at = "held"
		Sound.play("swell", -4.0)
		Music.moment("first_star", 60.0)
		play(StarWords.MEMORIES.under.shut, then.under.get_node("Land").position, {}, "", _wake_up.bind("under"))


# ---- the nest ----

func _empty() -> void:
	Music.moment("heart", 60.0)
	mark("empty")
	_show_marks()
	play(StarWords.EMPTY, on_nest(Vector3.ZERO), {2: [1.2, func():
		ride.create_tween().tween_property(ride.figure, "low", 1.0, 5.0).set_trans(Tween.TRANS_SINE)
		ride.create_tween().tween_property(ride.figure, "sleepy", 0.7, 5.0)
		Sound.play("breath", -4.0, 0.6)]}, "It used to be so bright", func():
		ask(StarWords.ASIDE, func(i: int):
			said.emit(StarWords.KNEW[i])
			if i == 1:
				player.grace("sigh")))


func _eleven() -> void:
	mark("sung")
	var c := on_nest(SEATS)
	player.cast(middle + c + Vector3(0, 1.4, 0), "trace", Color("a8d4ff"))
	Sound.play("wish", -8.0, 0.8)
	Music.moment("first_star", 60.0)
	for i in 11:
		var a := _seat(i)
		var one := EchoFigure.of(StarWords.SINGERS[i][0], StarWords.SINGERS[i][1], [Color("b4dcff"), Color("d6c4ff"), Color("ffd8ea")][i % 3])
		add_child(one)
		one.position = on_nest(SEATS + Vector3(cos(a), 0, sin(a)) * (4.35 if StarWords.SINGERS[i][1] == "ual/Sitting_Idle" else 3.7) + Vector3(0, 0.40 if StarWords.SINGERS[i][1] == "ual/Sitting_Idle" else 0.0, 0))
		one.rotation.y = atan2(-cos(a), -sin(a))
		one.come(2.0 + i * 0.12)
		_choir.append(one)
	player.global_position = middle + on_nest(SEATS + Vector3(-1.5, 0.1, -6.8))
	player._model.rotation.y = PI
	play(StarWords.SINGING, c, {}, "All the verses that they'd got", func():
		for one: EchoFigure in _choir:
			one.go(3.0)
		_choir.clear()
		_gift())


func _gift() -> void:
	var c := here()
	player._model.rotation.y = PI + 0.4
	ride.figure.sleepy = 0.0
	play(StarWords.GIFT, c, {
		0: [2.4, func():
			Sound.play("breath", 0.0, 0.6)
			burst(c + Vector3(0, 1.3, -0.4), [Color("cfe4ff"), Color("ffd0e8"), Color("fff0c8")], 120, 0.10, 0.6)],
		1: [0.4, func():
			if player.wings == null:
				LightWings.give(player)
			player._model.rotation.y = 0.35
			player.wings.proud = 7.5
			Sound.play("swell", -6.0)],
	}, "It was warm, and it smelled of snow", func():
		StoryState.set_flag("spell:wing")
		said.emit("A new spell on your wheel: Wing. Jump, and they'll open. Space again to beat them"))


func _light_it() -> void:
	mark("lit")
	_leapt = false
	var c := NEST + LAMP
	player.global_position = middle + c + Vector3(-1.7, 0.05, 1.3)
	player._model.rotation.y = -1.0
	player.cast(middle + c + Vector3(0, 2.4, 0), "place", Color("fff0c8"))
	Music.moment("first_star", 100.0)
	play(StarWords.LIT, c, {
		0: [1.6, func():
			Sound.play("wish", -4.0)
			_lamp_up(2.0)],
		1: [0.6, func():
			Sound.play("swell", -3.0)
			create_tween().tween_method(_waken, 0.0, 1.0, 7.0)],
	}, "Somebody's in", func(): said.emit("Well. There's only one way down. And you've got wings"))


func _lamp_up(seconds: float) -> void:
	if _lamp.has_node("Lit"):
		return
	var glow := OmniLight3D.new()
	glow.name = "Lit"
	glow.light_color = Color("ffe2a8")
	glow.omni_range = 60.0
	glow.position = Vector3(0, 2.6, 0)
	_lamp.add_child(glow)
	var glint := MeshInstance3D.new()
	glint.mesh = SpellLight._star_of(0.62)
	glint.material_override = SpellLight.paint(Color("ffe9bd"))
	glint.position = Vector3(0, 3.0, 0)
	_lamp.add_child(glint)
	_beams.lamp.visible = true
	if seconds > 0.0:
		glint.scale = Vector3.ONE * 0.01
		glint.create_tween().tween_property(glint, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		glow.light_energy = 0.0
		glow.create_tween().tween_property(glow, "light_energy", 1.6, seconds)
	else:
		glow.light_energy = 1.6


func _waken(k: float) -> void:
	_petals.set_shader_parameter("glow", lerpf(0.5, 1.5, k))
	_land.set_shader_parameter("awake", k)
	_pale.set_shader_parameter("awake", k)


## Off the edge, and somebody there.
func _caught() -> void:
	_leapt = true
	var c := here()
	ride.scoop()
	ride.figure.starlit = 0.0
	Music.moment("first_star", 80.0)
	Sound.play("dragon", -8.0)
	_along([c - Vector3(0, 2.6, 0), Vector3(c.x + 14.0, c.y - 16.0, c.z - 46.0), Vector3(40, 96, -190), Vector3(-10, 150, -330), Vector3(-60, 196, -470), Vector3(-90, 214, -620)], StarWords.CAUGHT, {
		2: [2.6, func():
			Sound.play("dragon", -2.0, 1.15)
			burst(ride.where() - middle + Vector3(0, 6, 0), [Color("fff0c8"), Color("cfe4ff"), Color("ffd0e8")], 260, 0.5, 5.0)],
	}, "She sang the next line", func():
		mark("home")
		StoryState.set_flag("star_home")
		StoryState.set_flag("spell:call")
		for ware: String in ["look:%d" % RIDER_LOOK, "wear:skirt:rider", "wear:back:rider"]:
			Shops.owned[ware] = true
		player.wear(Wardrobe.ready_made(RIDER_LOOK))
		said.emit(StarWords.HOMEWARD))


# ---- all the time ----

func _show_marks() -> void:
	var next := next_light()
	for which: String in ORDER:
		_beams[which].visible = which == next


func came() -> void:
	_show_marks()
	player._model.visible = true
	_then_at = ""
	now.visible = true
	for which: String in then:
		then[which].visible = false
	_waken(1.0 if has("lit") else 0.0)
	if has("lit"):
		_lamp_up(0.0)
	if ride.state != "ridden":
		ride.wait_at(middle + on_nest(BED) + Vector3(0, DragonRide.LOW, 0), 0.0)
	if has("empty") and not has("lit"):
		ride.figure.low = 1.0


func left() -> void:
	_rain.emitting = false
	if ride.state == "down":
		ride.vanish()


func _physics_process(delta: float) -> void:
	super(delta)
	if ride and ride.state == "ridden" and not going and not busy and not scene.playing() and FarPlace.at(ride.where()) == null and ride.where().y > DragonRide.CEILING:
		_go_in()


func mind(delta: float) -> void:
	_air(here(), delta)
	_storm(delta)
	if _then_at == "under" and not scene.playing() and not going:
		_lifting(delta)
		return
	if scene.playing() or going or busy:
		return
	if _then_at == "down":
		if (ride.where() - middle).distance_to(FIRE) < 42.0:
			_landed()
		return
	if _then_at != "":
		return
	if ride.state == "ridden":
		if not has("storm") and Vector2(here().x, here().z).length() < STORM - 70.0:
			mark("storm")
			said.emit("It's only weather. On the other side of it it's night, and there are islands in it, and all of them have got their lamps lit")
		elif Vector2(here().x, here().z).length() > OUT:
			_go_out()
		return
	_rising()
	var top: Vector3 = NEST + LAMP
	if has("lit") and not has("home") and not _leapt and not player.is_on_floor() and (here().y < top.y - 3.0 or Vector2(here().x - top.x, here().z - top.z).length() > 11.0):
		_caught()
	elif here().y < FLOOR + 34.0 or (here().y < NEST.y - 26.0 and not player.is_on_floor()):
		ride.scoop()
		said.emit("She was under you before you'd finished saying “oh”")


func _rising() -> void:
	if player.wings == null:
		return
	player.wings.lift = 0.0
	var q := here() - NEST
	for one: Array in RISES:
		var off := Vector2(q.x - one[0].x, q.z - one[0].z)
		if off.length() < 3.4 and q.y > one[0].y - 6.0 and q.y < one[1] + 2.0:
			player.wings.lift = clampf((one[1] - q.y) * 2.5, 0.05, 9.0)
			if player.is_on_floor():
				player.velocity.y = 5.0
				player.global_position.y += 0.1


## A flicker a long way inside it, and after a while a grumble.
func _storm(delta: float) -> void:
	_flash -= delta
	if _flash > 0.0 or _wet < 0.35:
		return
	_flash = randf_range(3.5, 7.0)
	create_tween().tween_method(func(k: float): world.fog_light_energy = 1.0 + 0.9 * sin(k * PI), 0.0, 1.0, 0.9)
	get_tree().create_timer(randf_range(0.6, 1.6)).timeout.connect(func(): Sound.play("thunder", -11.0))


func clue() -> String:
	if _then_at == "song":
		return "1, 2, 3, 4: give them back their tune" if _round < ROUNDS.size() else ""
	if _then_at == "down":
		return "Down, to the only light there is"
	if _then_at == "under":
		return "Hold Space"
	if has("home"):
		return "Fly out past the weather, and you're home"
	if not has("storm"):
		return "There's weather all round it. She isn't worried"
	if not all_three():
		return "She's remembering something. There's a light on it" if a_light() == "" else "E   Let her remember"
	if not has("empty"):
		return "The middle of it" if a_light() == "" else "E   Come down"
	if not has("shoes"):
		return "Somebody else has been here"
	if not has("letter"):
		return "There's something under the saucer"
	if not has("sung"):
		return "There's a ring of stones, by her chin. Ask the air"
	if not has("lit"):
		return "There's a lamp, right up at the top. The water goes that way"
	return "There's only one way down"


func target() -> Vector3:
	if _then_at == "down":
		return FIRE + Vector3(0, 3, 0)
	if _then_at != "" or has("home"):
		return Vector3.INF
	if not has("empty"):
		var which := next_light()
		return on_nest(BED) if which == "nest" else LIGHTS[which]
	if not has("letter"):
		return on_nest(SHOES)
	if not has("sung"):
		return on_nest(SEATS)
	if not has("lit"):
		for i in RISES.size():
			if here().y < NEST.y + [18.0, 36.0, 54.0][i]:
				return NEST + RISES[i][0]
		return NEST + LAMP
	return Vector3.INF
