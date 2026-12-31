class_name SpellWheel
extends CanvasLayer
## Eight small spells on a wheel: hold Alt, lean the mouse toward one, let go. None of them is needed for
## anything. And now and then she fancies something warm or something sweet; one of the eight sees to that.
## Nothing comes of not bothering.

const SPELLS := [["light", "A light to go by"], ["snack", "Something nice to eat"], ["petals", "A shower of petals"], ["star", "Send up a star"],
	["butterflies", "Butterflies of light"], ["melody", "A tune out of the air"], ["umbrella", "An umbrella"], ["cat", "Call the cat"], ["make", "Make a thing or two"]]
## The great spells, each learned somewhere a long way off. They join the wheel as they come.
const GREAT := {"bloom": "Bloom, from the feet up", "echo": "Echo: what the air remembers", "nightfall": "Nightfall, for a while", "wing": "Wing, on your own back", "call": "Call her down", "lullaby": "Lullaby"}
const COLOURS := {"make": "ffcf8a", "bloom": "9fd87a", "echo": "a8d4ff", "nightfall": "5a5fc0", "wing": "ff9ad0", "call": "6b7cc9", "lullaby": "ffcf80", "light": "ffd873", "snack": "ffab7a", "petals": "ff9cc4", "star": "b9a4ff", "butterflies": "8fe8ff", "melody": "c9b6ff", "umbrella": "9fd8c8", "cat": "e8c08a"}
const RADIUS := 168.0
const LEAN := 34.0           # how far the mouse has to go before it means anything
## what -> [its name, what sort of thing it is, what she thinks when she fancies it].
const SNACKS := {
	"cocoa": ["Cocoa, with four marshmallows", "Something warm and chocolatey would be nice"], "tea": ["Petal tea", "A cup of tea wouldn't come amiss"], "soup": ["A bowl of soup", "It's soup weather, somehow"],
	"cake": ["A little strawberry cake", "Something sweet. With a strawberry on it, for choice"], "tart": ["A berry tart", "What about a tart?"], "bun": ["An iced bun", "You could just fancy a bun"],
}
const FANCY_HOURS := [10.0, 20.0]
const SHOWN := 9.0

var player: CharacterBody3D
var build: Node
var graces: Graces
var _wheel: Control
var _lean := Vector2.ZERO
var _pick := -1
var _open := 0.0
var _left: BoneAttachment3D      # her other hand
var _orb: Node3D
var _shade: Umbrella
var _bloom: BloomWalk
var journal: CanvasLayer         # where she looks up how
var _things: Array = []          # [node, how long is left, what to do each frame]
var _fancy := ""                 # what she would like today; "" for nothing in particular
var _fancy_day := 0
var _fancy_at := 0.0
var _thought: Node3D
var _look := 0.0


func _ready() -> void:
	layer = 6
	_wheel = Control.new()
	_wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.draw.connect(_draw_wheel)
	_wheel.visible = false
	add_child(_wheel)
	_left = BoneAttachment3D.new()
	_left.bone_name = "LeftHand"
	player._skeleton.add_child(_left)


# ---- the wheel ----

func _input(event: InputEvent) -> void:
	if not _wheel.visible:
		return
	if event is InputEventMouseMotion:
		_lean = (_lean + event.relative).limit_length(LEAN * 3.0)
		var at := -1 if _lean.length() < LEAN else posmod(roundi((_lean.angle() + PI / 2.0) / (TAU / known().size())), known().size())
		if at != _pick:
			_pick = at
			Sound.play("tap", -18.0, 1.4)
			_wheel.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("spell_wheel"):
		_shut(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("release_mouse"):
		_shut(false)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("spell_wheel") and not event.is_echo() and not player.controls_locked and not build.menu_open and not build.is_decor(build.tool) and player.resting == "" and not player.diving:
		_lean = Vector2.ZERO
		_pick = -1
		_open = 0.0
		_wheel.visible = true
		player.controls_locked = true
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _wheel and _wheel.visible:   # Alt and Tab
		_shut(false)


## The eight she always had, and whichever of the great ones she has learned.
static func known() -> Array:
	return SPELLS + GREAT.keys().filter(func(s: String) -> bool: return StoryState.has_flag("spell:" + s)).map(func(s: String) -> Array: return [s, GREAT[s]])


## Whether flowers are coming up where she steps.
func blooming() -> bool:
	return _bloom != null


func _shut(cast: bool) -> void:
	_wheel.visible = false
	player.controls_locked = false
	if cast and _pick >= 0:
		do(known()[_pick][0])


func _draw_wheel() -> void:
	var c := _wheel.size / 2.0
	var k := smoothstep(0.0, 1.0, _open)
	_wheel.draw_circle(c, RADIUS * 1.42 * k, Color(0.16, 0.10, 0.22, 0.45), true, -1.0, true)
	_wheel.draw_arc(c, RADIUS * 1.42 * k, 0.0, TAU, 96, UiKit.GOLD, 2.0, true)
	var spells := known()
	for i in spells.size():
		var a := i * TAU / spells.size() - PI / 2.0
		var on := i == _pick
		var at := c + Vector2.from_angle(a) * RADIUS * k
		var tint := Color(COLOURS[spells[i][0]])
		_wheel.draw_circle(at, (44.0 if on else 36.0) * k, UiKit.CREAM if on else Color(UiKit.CREAM, 0.86), true, -1.0, true)
		_wheel.draw_arc(at, (44.0 if on else 36.0) * k, 0.0, TAU, 40, UiKit.GOLD if on else tint, 3.0, true)
		_sign(spells[i][0], at, tint.darkened(0.12), (1.2 if on else 1.0) * k)
	var words: String = spells[_pick][1] if _pick >= 0 else "Lean toward one, and let go"
	var font := UiKit.heading_font()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	_wheel.draw_string_outline(font, c + Vector2(-wide.x / 2.0, 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, Color("2b1c38"))
	_wheel.draw_string(font, c + Vector2(-wide.x / 2.0, 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.CREAM)


## A little drawing for each.
func _sign(what: String, at: Vector2, ink: Color, s: float) -> void:
	match what:
		"light":
			_wheel.draw_circle(at, 9.0 * s, ink, true, -1.0, true)
			for k in 8:
				_wheel.draw_line(at + Vector2.from_angle(k * TAU / 8.0) * 13.0 * s, at + Vector2.from_angle(k * TAU / 8.0) * 19.0 * s, ink, 3.0 * s, true)
		"snack":
			_wheel.draw_rect(Rect2(at + Vector2(-13, -6) * s, Vector2(22, 18) * s), ink)
			_wheel.draw_arc(at + Vector2(10, 3) * s, 6.0 * s, -PI / 2.0, PI / 2.0, 14, ink, 3.0 * s, true)
			for x: float in [-7.0, 1.0]:
				_wheel.draw_arc(at + Vector2(x, -13) * s, 4.0 * s, PI / 2.0, PI * 1.5, 10, ink, 2.0 * s, true)
		"make":      # two things on their way to being one
			for x: float in [-1.0, 1.0]:
				_wheel.draw_circle(at + Vector2(x * 13, x * 5) * s, 4.6 * s, ink, true, -1.0, true)
				_wheel.draw_arc(at, 14.0 * s, PI * 0.5 - x * PI * 0.5 + 0.5, PI * 1.5 - x * PI * 0.5 - 0.7, 18, ink, 2.4 * s, true)
			UiKit.star(_wheel, at, 9.0 * s, ink)
		"petals":
			for k in 5:
				_wheel.draw_circle(at + Vector2.from_angle(k * TAU / 5.0 - PI / 2.0) * 10.0 * s, 7.0 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at, 5.0 * s, UiKit.HONEY, true, -1.0, true)
		"bloom":
			_wheel.draw_line(at + Vector2(0, 18) * s, at + Vector2(0, -4) * s, ink, 3.0 * s, true)
			for x: float in [-1.0, 1.0]:
				_wheel.draw_circle(at + Vector2(x * 7, 8) * s, 5.0 * s, ink, true, -1.0, true)
			for k in 6:
				_wheel.draw_circle(at + Vector2(0, -8) * s + Vector2.from_angle(k * TAU / 6.0) * 6.5 * s, 4.6 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(0, -8) * s, 3.6 * s, UiKit.HONEY, true, -1.0, true)
		"echo":
			for k in 3:
				_wheel.draw_arc(at, (6.0 + k * 6.0) * s, 0.0, TAU, 28, Color(ink, 1.0 - k * 0.28), 2.6 * s, true)
		"nightfall":
			_wheel.draw_circle(at, 15.0 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(6, -5) * s, 12.0 * s, UiKit.CREAM, true, -1.0, true)
			UiKit.star(_wheel, at + Vector2(7, -5) * s, 6.0 * s, ink)
		"wing":
			for x: float in [-1.0, 1.0]:
				for k in 3:
					_wheel.draw_line(at + Vector2(x * 2, 6) * s, at + Vector2(x * (19 - k * 3), -13 + k * 10) * s, ink, (5.0 - k) * s, true)
		"lullaby":
			_wheel.draw_circle(at + Vector2(-3, 0) * s, 13.0 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(3, -4) * s, 11.0 * s, UiKit.CREAM, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(7, 9) * s, 4.0 * s, ink, true, -1.0, true)
			_wheel.draw_line(at + Vector2(10.5, 9) * s, at + Vector2(10.5, -8) * s, ink, 2.4 * s, true)
			_wheel.draw_line(at + Vector2(10.5, -8) * s, at + Vector2(16, -4) * s, ink, 2.4 * s, true)
		"call":
			_wheel.draw_circle(at + Vector2(-2, 2) * s, 10.0 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(9, 6) * s, 6.0 * s, ink, true, -1.0, true)
			for x: float in [0.0, 7.0]:
				_wheel.draw_colored_polygon(PackedVector2Array([at + Vector2(-9 + x, -4) * s, at + Vector2(-16 + x, -19) * s, at + Vector2(-1 + x, -7) * s]), ink)
			_wheel.draw_circle(at + Vector2(2, 0) * s, 2.4 * s, UiKit.CREAM, true, -1.0, true)
		"star":
			UiKit.star(_wheel, at, 19.0 * s, ink)
		"butterflies":
			for x: float in [-1.0, 1.0]:
				_wheel.draw_circle(at + Vector2(x * 9, -6) * s, 9.0 * s, ink, true, -1.0, true)
				_wheel.draw_circle(at + Vector2(x * 7, 8) * s, 6.5 * s, ink, true, -1.0, true)
			_wheel.draw_line(at + Vector2(0, -12) * s, at + Vector2(0, 13) * s, UiKit.INK, 3.0 * s, true)
		"melody":
			_wheel.draw_circle(at + Vector2(-8, 11) * s, 6.0 * s, ink, true, -1.0, true)
			_wheel.draw_circle(at + Vector2(9, 8) * s, 6.0 * s, ink, true, -1.0, true)
			_wheel.draw_polyline(PackedVector2Array([at + Vector2(-3, 11) * s, at + Vector2(-3, -13) * s, at + Vector2(14, -16) * s, at + Vector2(14, 8) * s]), ink, 3.0 * s, true)
		"umbrella":
			_wheel.draw_arc(at + Vector2(0, 2) * s, 13.0 * s, PI, TAU, 20, ink, 9.0 * s, true)
			_wheel.draw_line(at + Vector2(0, -4) * s, at + Vector2(0, 15) * s, ink, 3.0 * s, true)
		"cat":
			_wheel.draw_circle(at + Vector2(0, 3) * s, 12.0 * s, ink, true, -1.0, true)
			for x: float in [-1.0, 1.0]:
				_wheel.draw_colored_polygon(PackedVector2Array([at + Vector2(x * 12, 0) * s, at + Vector2(x * 11, -15) * s, at + Vector2(x * 2, -8) * s]), ink)
				_wheel.draw_circle(at + Vector2(x * 5, 2) * s, 2.0 * s, UiKit.CREAM, true, -1.0, true)


# ---- what they do ----

func do(what: String) -> void:
	var over := player.global_position + Vector3(0, 1.4, 0)
	var ahead: Vector3 = -player._model.global_basis.z
	match what:
		"light":
			if _orb:
				_orb.queue_free()
				_orb = null
				return
			player.cast(over + ahead + Vector3(0, 0.8, 0), "trace", Color(COLOURS.light))
			_orb = _star(Color("ffd873"), 0.16, 11.0, 1.6)
		"umbrella":
			if _shade:
				_shade.put_away()
				_shade = null
				return
			player.cast(over + Vector3(0, 1.0, 0), "trace", Color(COLOURS.umbrella))
			_shade = Umbrella.give(player._skeleton, "rose")
		"petals":
			player.cast(over + ahead * 1.2 + Vector3(0, 1.4, 0), "place", Color(COLOURS.petals))
			_petals()
			_delight("twirl")
		"star":
			player.cast(over + ahead * 2.0 + Vector3(0, 4.0, 0), "place", Color(COLOURS.star))
			_send_up(over + ahead * 1.5)
			_delight("twirl")
		"butterflies":
			player.cast(over + ahead + Vector3(0, 0.5, 0), "trace", Color(COLOURS.butterflies))
			for i in 7:
				_things.append([_butterfly(i), 26.0, _flutter.bind(i, randf() * TAU)])
		"melody":
			player.grace("clap")
			_tune()
			_delight("giggle")
		"cat":
			var cat: WitchCat = build.cat
			if not cat.known:
				build.say("You call. Something with a tail is thinking about it")
				return
			player.grace("wave")
			cat.along = true
			Sound.play("mew", -10.0)
			build.say(StoryState.address("{Cat} is on the way. In its own time"))
		"snack":
			_snack()
		"make":
			journal.making()
		"echo":
			var there := get_tree().get_first_node_in_group("echoes")
			player.cast(over + ahead * 1.5, "trace", Color(COLOURS.echo))
			if FarPlace.at(player.global_position) == null and there:
				there.ask()
			else:
				build.say("The air listens. It's you that it's listening to, just now")
		"nightfall":
			player.cast(over + Vector3(0, 2.0, 0), "place", Color(COLOURS.nightfall))
			_delight("twirl")
			var sky := get_parent().find_children("*", "DayNightEnvironment", true, false)
			if FarPlace.at(player.global_position) == null and not sky.is_empty():
				sky[0].borrow_night()
		"wing":
			if player.wings:
				player.wings.put_away()
				return
			player.cast(over + ahead, "trace", Color(COLOURS.wing))
			LightWings.give(player)
			build.say("Jump, and they'll open. Space again to beat them")
		"lullaby":
			player.cast(over + Vector3(0, 1.2, 0), "trace", Color(COLOURS.lullaby))
			build.long_song.hush()
		"call":
			player.cast(over + Vector3(0, 2.5, 0), "place", Color(COLOURS.call))
			build.dragon.come()
		"bloom":
			if _bloom:
				_bloom.stop()
				return
			player.cast(player.global_position + ahead * 0.6, "trace", Color(COLOURS.bloom))
			_bloom = BloomWalk.new()
			_bloom.player = player
			get_parent().add_child(_bloom)
			_bloom.woke.connect(build.say)
			_bloom.tree_exited.connect(func(): _bloom = null)
			player.grace("clap")


func _delight(how: String) -> void:
	get_tree().create_timer(1.4).timeout.connect(graces._answer.bind(how))


func _star(color: Color, size: float, reach: float, energy: float) -> Node3D:
	var node := Node3D.new()
	var glint := MeshInstance3D.new()
	glint.mesh = SpellLight._star_of(size)
	glint.material_override = SpellLight.paint(color)
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(glint)
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy
	node.add_child(lamp)
	player.get_parent().add_child(node)
	node.global_position = player.global_position + Vector3(0.5, 1.9, 0)
	return node


func _petals() -> void:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 4.5
	p.one_shot = true
	p.explosiveness = 0.25
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.0, 0.2, 2.0)
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 20.0
	p.gravity = Vector3(0.1, -0.12, 0)
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.8
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	var petal := QuadMesh.new()
	petal.size = Vector2(0.11, 0.08)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = SeasonView._shape(false)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	petal.material = paint
	p.mesh = petal
	var tints := Gradient.new()
	tints.colors = PackedColorArray(Season.about().falls)
	p.color_initial_ramp = tints
	player.get_parent().add_child(p)
	p.global_position = player.global_position + Vector3(0, 3.4, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _send_up(from: Vector3) -> void:
	var color: Color = [Color("ff9cc4"), Color("ffd873"), Color("8fe8ff"), Color("b9a4ff")].pick_random()
	var rocket := _star(color, 0.2, 6.0, 1.2)
	rocket.global_position = from
	var top := from + Vector3(randf_range(-1.5, 1.5), 13.0, randf_range(-1.5, 1.5))
	var tw := rocket.create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(Sound.at.bind("whoosh", from, -4.0))
	tw.tween_property(rocket, "global_position", top, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		Sound.play("firework", -12.0)
		for shell: Array in [[120, 2.0, 7.0, 0.26], [60, 1.0, 3.5, 0.18]]:
			player._light._burst(top, color.lightened(0.2 if shell[0] == 60 else 0.0), shell[0], shell[1], shell[2], Vector3(0, -1.6, 0), shell[3]))
	tw.tween_property(rocket, "scale", Vector3.ZERO, 0.3)
	tw.tween_callback(rocket.queue_free)


func _butterfly(i: int) -> Node3D:
	var node := Node3D.new()
	var color := [Color("8fe8ff"), Color("c9b6ff"), Color("ffc4dc")][i % 3] as Color
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		var wing := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.10, 0.12)
		quad.orientation = PlaneMesh.FACE_Y
		wing.mesh = quad
		wing.position.x = s * 0.05
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = color * 1.3
		paint.albedo_texture = SeasonView._shape(false)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		wing.material_override = paint
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(wing)
		node.add_child(hinge)
	player.get_parent().add_child(node)
	node.global_position = player.global_position + Vector3(0, 1.2, 0)
	return node


func _flutter(node: Node3D, left: float, delta: float, i: int, start: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + start
	var a := t * (0.7 + 0.08 * i) + i
	var goal := player.global_position + Vector3(cos(a) * (0.9 + 0.12 * i), 1.25 + 0.4 * sin(t * 1.3 + i) + (4.0 if left < 1.5 else 0.0), sin(a) * (0.9 + 0.12 * i))
	var before := node.global_position
	node.global_position = before.lerp(goal, 1.0 - exp(-2.6 * delta))
	var way := (node.global_position - before).slide(Vector3.UP)
	if way.length() > 0.001:
		node.rotation.y = atan2(-way.x, -way.z)
	var flap := sin(t * 17.0) * 1.0
	node.get_child(0).rotation.z = flap
	node.get_child(1).rotation.z = -flap


func _tune() -> void:
	var at := 0
	var scale := [0, 2, 4, 7, 9, 12, 14, 16]
	for i in 9:
		at = clampi(at + [-1, 1, 1, 2, -2].pick_random(), 0, scale.size() - 1)
		var note: int = scale[at] if i < 8 else 12
		get_tree().create_timer(0.35 + i * 0.27).timeout.connect(func():
			Sound.play("note", -10.0, pow(2.0, (note - 5) / 12.0))
			_note(i))


func _note(i: int) -> void:
	var sign := Label3D.new()
	sign.text = ["♪", "♫"][i % 2]
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 80
	sign.pixel_size = 0.0032
	sign.outline_size = 0
	sign.modulate = [Color("b9a4ff"), Color("ff9cc4"), Color("8fe8ff")][i % 3]
	player.get_parent().add_child(sign)
	var from := player.global_position + Vector3(randf_range(-0.4, 0.4), 1.5, randf_range(-0.4, 0.4))
	sign.global_position = from
	var tw := sign.create_tween()
	tw.tween_property(sign, "global_position", from + Vector3(randf_range(-0.6, 0.6), 1.1, randf_range(-0.6, 0.6)), 1.5).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sign, "modulate:a", 0.0, 0.7).set_delay(0.8)
	tw.tween_callback(sign.queue_free)


# ---- something nice ----

func _snack() -> void:
	var what: String = _fancy if _fancy != "" else SNACKS.keys().pick_random()
	serve(what)
	if _fancy != "":
		_fancy = ""
		_put_away_thought()
		Shops.light_until = maxf(Shops.light_until, Town.minutes + 240.0)
		player.wardrobe.face.mood = "smile"
		get_tree().create_timer(6.0).timeout.connect(func(): player.wardrobe.face.mood = "")
		build.say("%s. That was exactly it. Your feet feel light" % SNACKS[what][0])
	else:
		build.say("%s, out of nowhere, and just the right size" % SNACKS[what][0])


## Something warm or sweet between her hands, for as long as it lasts.
func serve(what: String) -> void:
	var node: Node3D = _model(what)
	player.get_parent().add_child(node)
	node.scale = Vector3.ONE * 0.01
	player.grace("sip")
	player._light._burst(player.global_position - player._model.global_basis.z * 0.35 + Vector3(0, 1.0, 0), Color(COLOURS.snack), 16, 0.2, 0.7, Vector3(0, 0.4, 0), 0.06)
	Sound.play("cup" if what in ["cocoa", "tea", "soup", "moonroot_soup"] else "spell", -10.0)
	_things.append([node, 5.2, _carry])


static func _model(what: String) -> Node3D:
	if what == "fish":
		return FishPond.fried()
	if Factory.ITEMS.has(what):
		var dish := HomeKitchen.model(what)
		dish.get_child(0).scale = Vector3.ONE * 0.62
		return dish
	return ShopInteriors.furnish((load("res://assets/sites/snack_%s.glb" % what) as PackedScene).instantiate(), Transform3D(), 1, true)


## Between her two hands, and up to her mouth when they go there.
func _carry(node: Node3D, left: float, _delta: float) -> void:
	node.global_position = (player._hand.global_position + _left.global_position) / 2.0 - player._model.global_basis.z * 0.085 + Vector3(0, 0.005, 0)
	node.global_basis = Basis(Vector3.UP, player._model.global_rotation.y).scaled(Vector3.ONE * smoothstep(0.0, 0.5, left) * smoothstep(5.2, 4.8, left) * 1.15 + Vector3.ONE * 0.001)


## Once a day at most, a passing thought.
func _wonder() -> void:
	if _fancy_day != Town.day():
		_fancy_day = Town.day()
		_fancy = ""
		_put_away_thought()
		_fancy_at = randf_range(FANCY_HOURS[0], FANCY_HOURS[1]) if Town.day() > 1 else INF
	if _fancy == "" and Town.hour() >= _fancy_at and not player.controls_locked and not player.flying and not player.swimming and player.resting == "":
		_fancy_at = INF
		_fancy = SNACKS.keys().pick_random()
		build.say("%s. (Hold Alt, if you like)" % SNACKS[_fancy][1])
		_thought = _model(_fancy)
		player.get_parent().add_child(_thought)
		get_tree().create_timer(SHOWN).timeout.connect(_put_away_thought)


func _put_away_thought() -> void:
	if _thought and is_instance_valid(_thought):
		_thought.queue_free()
	_thought = null


func _process(delta: float) -> void:
	if _wheel.visible and _open < 1.0:
		_open = minf(_open + delta * 7.0, 1.0)
		_wheel.queue_redraw()
	for thing: Array in _things.duplicate():
		thing[1] -= delta
		if thing[1] <= 0.0:
			thing[0].queue_free()
			_things.erase(thing)
		else:
			thing[2].call(thing[0], thing[1], delta)
	var t := Time.get_ticks_msec() * 0.001
	if _orb:
		var side: Vector3 = player._model.global_basis.x
		_orb.global_position = _orb.global_position.lerp(player.global_position + side * 0.55 + Vector3(0, 1.95 + 0.06 * sin(t * 2.0), 0), 1.0 - exp(-5.0 * delta))
	if _shade:
		_shade.up = not player.first_person and not player.flying and not player.swimming
	if _thought:
		_thought.visible = not player.controls_locked and not Mirrormere.within(player.global_position) and FarPlace.at(player.global_position) == null
		_thought.global_position = player.global_position + player._model.global_basis.x * 0.42 + Vector3(0, 1.95 + 0.04 * sin(t * 2.2), 0)
		_thought.global_basis = Basis(Vector3.UP, t * 0.8).scaled(Vector3.ONE * 1.7)
	_look -= delta
	if _look <= 0.0 and player.get_parent().playing:
		_look = 1.0
		_wonder()
