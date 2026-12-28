class_name Beside
extends Kitchen
## Two people at one table, making one thing: Gran's cakes with Pim, and a balm for a root with Sorrel. The things
## go in by hand, one after another, and what's said over them is said while they do. Nothing can go wrong here either.

const MADE := {
	"gran_cakes": {
		"what": "table", "shop": "bakery", "at": Vector2(0.15, 2.5), "high": 0.0, "friend": "pim", "steps": ["pour_honey", "petals", "mix", "splash", "press", "bake"],
		"from": "fff0cf", "to": "f6c6b4", "wet": "ffb9d2", "drop": "blossom",
		"card": ["For somebody who's had a very long day", "Honey. Go on until you're ashamed of yourself.", "Blossom, one at a time. Say who it's for, but not out loud.", "Round and round.", "A splash of something strong.", "Everybody does one with their thumb.", "Hold it warm. Don't hurry it. It's been hurried enough.", "NEVER BY YOURSELF."],
		"says": {
			"pour_honey": "“She never let me do the honey. She said that I'd be sensible about it.”",
			"petals": "“You say who it's for, when you drop one in. In your head. You needn't tell me.”",
			"mix": "“I've never made these. I've got the book. I read it, and then I shut it again.”",
			"half": "“What if they come out like mine, and not like hers?”",
			"splash": "“That's the bit that's yours. She used plum brandy. I was allowed to smell the cork.”",
			"press": "“Everybody does one. Go on. You choose what it is.”",
			"pressed": "“Mine's gone wonky. ...I quite like it wonky.”",
			"bake": "“My hands are shaking. Would you put yours over the top?”",
			"done": "“It smells like her. It smells like her coming in at the door.”"},
	},
	"root_balm": {
		"what": "counter", "shop": "apothecary", "at": Vector2(1.40, 1.15), "high": 0.175, "friend": "sorrel", "steps": ["petals", "splash", "mix", "hold"],
		"from": "9fd8b0", "to": "58d69a", "wet": "bfe6ee", "drop": "salve",
		"card": ["Balm. For a root.", "Hers first. Not mine.", "Spring water, until it looks like a pond that something might live in.", "Slowly. It isn't soup.", "Both hands, and keep them there."],
		"says": {
			"petals": "“Those are yours. I shan't touch them. In they go, one after another, and don't breathe on it.”",
			"splash": "“Don't measure it. Look at it. It'll tell you.”",
			"mix": "“You're doing it wrong. ...No. You aren't. Go on.”",
			"half": "“I used to do that without looking. Forty pots, one winter.”",
			"hold": "“It wants holding, now, while it makes up its mind. I'd do it. But it would only go grey on me.”",
			"tired": "“Your arms are shaking. It wants another pair. ...I'll spoil it. I spoil all of them.”",
			"grey": "“There. You see? It's going. I told you that it w...”",
			"done": "“...It isn't. I've got my hands on it, and it isn't.”"},
	},
}
const TOGETHER_KEYS := {
	"pour_honey": "Hold LMB  Honey", "petals": "LMB  Drop one in", "mix": "Go round with the mouse", "splash": "Hold LMB  Pour",
	"press": "LMB  This one", "bake": "Hold LMB  Ask it nicely", "hold": "Hold LMB  Keep it warm", "room": "LMB  Move over, and make room for her hands",
}
const TRAY := Vector3(-0.12, TOP, -0.24)
const MANY := {"blossom": 3, "salve": 2}

var talks: Node
var _friend: Node3D
var _dropped := 0
var _level := 0.0
var _halfway := false
var _room := 0                 # 0: by herself, 1: she's asked, 2: there are four hands on it
var _grey := 0.0
var _cakes: Array[Node3D] = []
var _reach: SpellPose            # her arm, when it goes to the jar


## Where one goes to do it.
static func spot(id: String) -> Vector3:
	return Town._in_shop(MADE[id].shop, MADE[id].at.x, MADE[id].at.y)


func _ready() -> void:
	process_priority = 5
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_meta("story", "dish:counter")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.6, 0.9, 0.9)
	body.add_child(shape)
	add_child(body)
	body.top_level = true
	var out: Vector3 = Town.door("apothecary")[1]
	body.global_transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Beside.spot("root_balm") + Vector3(0, 0.75, 0))
	_pull = body
	Chapter.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_pull.collision_layer = 2 if wanted("counter") != "" else 0


func wanted(what: String) -> String:
	var id: String = Chapter.current().get("cook", "")
	return id if id != "" and MADE[id].what == what else ""


func _about() -> Dictionary:
	return MADE[dish]


func _key(step: String) -> String:
	return TOGETHER_KEYS[step]


func hint(what: String) -> String:
	var id := wanted(what)
	var short := Factory.bag_missing(Chapter.current().need)
	if not short.is_empty():
		var parts: Array = short.keys().map(func(item: String) -> String: return "%d %s" % [Chapter.current().need[item], Factory.ITEMS[item].name])
		return "%s is ready when you are. It wants %s" % [Onward.first_name(MADE[id].friend), " and ".join(parts)]
	return "E  Make them with Pim" if id == "gran_cakes" else "E  Make it with Sorrel"


func use(what: String) -> void:
	var id := wanted(what)
	if id != "" and not busy() and Factory.bag_missing(Chapter.current().need).is_empty():
		begin(id)


func begin(id: String) -> void:
	dish = id
	steps = MADE[id].steps
	var out: Vector3 = Town.door(MADE[id].shop)[1]
	transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Beside.spot(id) + Vector3(0, MADE[id].high, 0))
	_dropped = 0
	_level = 0.0
	_halfway = false
	_room = 0
	_grey = 0.0
	_cakes = []
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == MADE[id].friend:
			_friend = npc
	super.begin(id)
	main.player.global_position = to_global(Vector3(0.24, 0.03 - MADE[id].high, -0.80))
	for node: Node3D in main.build.kitchen._still:
		node.visible = false
	_friend.visible = true
	_friend.pose(to_global(Vector3(-0.56, 0.03 - MADE[id].high, -0.80)), global_basis * Vector3(0.30, 0, 1.0))


func _lay() -> void:
	_things.pan = _put("tale_jar" if dish == "root_balm" else "cook_bowl", PAN)
	_things.pan.scale = Vector3.ONE * (1.25 if dish == "root_balm" else 1.35)
	_things.jug = _put("cook_jug", Vector3(-0.44, TOP, -0.02), 0.5)
	if dish == "gran_cakes":
		_things.honey = _put("cook_honey", Vector3(0.46, TOP, -0.12))
		_things.board = _put("cook_board", TRAY + Vector3(-0.27, 0, 0))
	for k: int in MANY[MADE[dish].drop]:
		_things["drop%d" % k] = _petal() if dish == "gran_cakes" else _put("tale_salve", Vector3.ZERO)
		_things["drop%d" % k].position = Vector3(-0.42 + k * 0.10, TOP + 0.030, -0.20 - 0.05 * (k % 2)) if dish == "gran_cakes" else Vector3(-0.27 + k * 0.10, TOP, -0.22 + 0.04 * k)
	var r := 0.062 if dish == "root_balm" else 0.074
	var mush := Palette.cyl(r, r * 0.8, 0.006, Color(MADE[dish].from))
	mush.material_override = Palette.toon(Color(MADE[dish].from)).duplicate()
	mush.visible = false
	_things.pan.add_child(mush)
	_things.mush = mush
	_steam = Kitchen._puffs()
	_steam.emitting = false
	add_child(_steam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffcf8a")
	_lamp.omni_range = 1.8
	_lamp.light_energy = 0.35
	_lamp.position = Vector3(0, 1.7, 0.4)
	add_child(_lamp)


## A sprig of sakura: five petals and a bit of stalk.
func _petal() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	for k in 5:
		var p := Palette.cyl(0.016, 0.013, 0.003, Color("ffc3d8") if k % 2 else Color("ffd6e4"), Vector3(cos(k * TAU / 5.0) * 0.019, 0.002 * k, sin(k * TAU / 5.0) * 0.019), false, 12)
		p.rotation = Vector3(0.25 * sin(k * TAU / 5.0), 0, -0.25 * cos(k * TAU / 5.0))
		node.add_child(p)
	node.add_child(Palette.cyl(0.006, 0.006, 0.006, Color("e8708f"), Vector3(0, 0.006, 0), false, 10))
	return node


func _show_card() -> void:
	super._show_card()
	_line.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_line.offset_left = 0
	_line.offset_right = 0
	_line.offset_top = -128
	_line.offset_bottom = -86
	_line.add_theme_stylebox_override("normal", UiKit.box(Color(0.22, 0.14, 0.12, 0.62), Color(0, 0, 0, 0), 12, 0, 12.0))


func _says(what: String) -> void:
	_say(MADE[dish].says[what])
	_friend.speaking = true
	get_tree().create_timer(2.6).timeout.connect(func() -> void:
		if is_instance_valid(_friend):
			_friend.speaking = false)
	Sound.speak(_friend.id)


func _go(n: int) -> void:
	_step = n
	_done = 0.0
	_busy = 0.6
	_dropped = 0
	for i in _card.get_child_count():
		_card.get_child(i).modulate.a = 1.0 if i == n + 1 or i == 0 or i > steps.size() else 0.55
	_say_keys(_key(steps[n]))
	_says(steps[n])
	match steps[n]:
		"pour_honey":
			_hold("cook_dipper", 0.21)
		"petals":
			_hold("", 0.12)
			if _things.has("honey"):
				_slide(_things.honey, Vector3(0.56, TOP, -0.02))
		"mix":
			_hold("cook_spoon", 0.25)
			if dish == "root_balm":
				_slide(_things.jug, Vector3(-0.46, TOP, 0.02))
				_things.jug.create_tween().tween_property(_things.jug, "rotation", Vector3(0, 0.5, 0), 0.4)
			_swirl = 0.0
		"splash":
			_hold("", 0.12)
			if not _things.has("stream"):
				_things.stream = _stream(Color(MADE[dish].wet))
			(_things.stream as MeshInstance3D).material_override = Palette.toon(Color(MADE[dish].wet))
		"press":
			_hold("", 0.10)
			_slide(_things.jug, Vector3(-0.62, TOP, 0.02))
			_slide(_things.board, TRAY)
			_shape_cakes()
			for k in WeaversLane.MARKS.size():
				var m := _shape(k)
				m.position = Vector3(-0.30 + k * 0.20, TOP + 0.48, 0.16)
				m.rotation.x = 0.85
				add_child(m)
				_marks.append(m)
			_busy = 1.6
		"bake", "hold":
			_hold("", 0.16)
			if dish == "root_balm":
				_slide(_things.jug, Vector3(-0.46, TOP, 0.02))


func _stream(dye: Color) -> MeshInstance3D:
	var stream := Palette.cyl(0.005, 0.008, 0.19, dye)
	add_child(stream)
	stream.visible = false
	return stream


## Out of the bowl, and into four small rounds on the board.
func _shape_cakes() -> void:
	var tw := create_tween()
	(_things.mush as Node3D).create_tween().tween_property(_things.mush, "scale", Vector3(0.001, 1, 0.001), 0.7)
	for k in 4:
		var cake := _put("tale_cake", PAN + Vector3(0, 0.09, 0))
		cake.set_meta("home", TRAY + Vector3(-0.17 + k * 0.115, 0.030, 0))
		for mi: MeshInstance3D in cake.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = Palette.toon(Color(MADE[dish].to)).duplicate()
		_things["cake%d" % k] = cake
		_cakes.append(cake)
		tw.tween_property(cake, "position", cake.get_meta("home"), 0.24).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(Sound.play.bind("tap", -14.0))
	_slide(_things.pan, PAN + Vector3(0.36, 0, 0.02))


func _reach_for(delta: float) -> void:
	var m := _mouse()
	var to := m
	var lean := Vector3(-0.22, -0.95, 0.12)
	match steps[_step]:
		"pour_honey":
			to = PAN + Vector3(clampf(m.x - PAN.x, -0.06, 0.06), 0.22, clampf(m.z - PAN.z, -0.06, 0.0) - 0.02)
		"petals":
			to = Vector3(clampf(m.x, -0.36, 0.18), TOP + 0.24, clampf(m.z, -0.34, 0.02))
			lean = Vector3(0.0, -0.3, 0.9)
		"mix":
			to = PAN + Vector3(m.x - PAN.x, 0, m.z - PAN.z).limit_length(0.055) + Vector3(0, 0.135, 0)
		"splash":
			to = Vector3(-0.10, TOP + 0.30, -0.40)
			lean = Vector3(0.5 if _held else 0.1, 0.0, 0.8)
		"press":
			to = Vector3(clampf(m.x, -0.36, 0.20), TOP + 0.24, -0.34)
			lean = Vector3(0.0, 0.1, 1.0)
		_:
			if dish == "root_balm":
				to = PAN + Vector3(-0.02 if _room == 2 else -0.07, 0.115, 0.03)
				lean = Vector3(0.25, -0.45, 0.85)
			else:
				to = TRAY + Vector3(-0.02, 0.24 + 0.02 * sin(Time.get_ticks_msec() * 0.002), -0.04)
				lean = Vector3(-0.15, -0.10, 1.0)
	_tip = _tip.lerp(to, 1.0 - exp(-16.0 * delta))
	lean = lean.normalized()
	if steps[_step] not in ["bake", "hold"]:
		_lead(lean, delta)
		return
	if _threads:                  # this one is done with her hands
		_threads.visible = false
		_glint.emitting = false
		for seal in _seals:
			seal.visible = false
	var other := PAN + Vector3(0.135, 0.075, -0.06)      # the bowl wants steadying
	var way := Vector3(-0.35, -0.30, 0.9)
	if steps[_step] == "bake":
		other = TRAY + Vector3(0.24, 0.22 + 0.02 * sin(Time.get_ticks_msec() * 0.002), -0.12)
		way = Vector3(0.10, -0.10, 1.0)
	main.player._spell.work_left = [to_global(other), global_basis * way.normalized()]
	main.player._spell.work = [to_global(_tip - lean * _long), global_basis * lean, _tool != null]


func _press() -> void:
	if _busy > 0.0:
		return
	match steps[_step]:
		"petals":
			_drop_one()
		"press":
			var best := 0
			for k in _marks.size():
				if absf(_marks[k].position.x - _seen(Vector3.ZERO)) < absf(_marks[best].position.x - _seen(Vector3.ZERO)):
					best = k
			_choose(best)
		"hold":
			if _room == 1:
				_four_hands()


func _drop_one() -> void:
	var one: Node3D = _things["drop%d" % _dropped]
	_dropped += 1
	_busy = 0.55
	var from := one.position
	var over := PAN + Vector3(0, 0.26, 0)
	var tw := one.create_tween()
	tw.tween_method(func(t: float) -> void:
		one.position = from.lerp(over, t) + Vector3(0, sin(PI * t) * 0.12, 0)
		one.rotation.x = -2.2 * t if dish == "root_balm" else t * 3.0, 0.0, 1.0, 0.38)
	if dish == "root_balm":
		tw.tween_callback(func() -> void: _rise(0.30))
		tw.tween_interval(0.25)
		tw.tween_property(one, "position", from + Vector3(-0.10, 0, 0), 0.35)
		tw.parallel().tween_property(one, "rotation:x", 0.0, 0.35)
	else:
		tw.tween_property(one, "position", PAN + Vector3(0.02 * cos(_dropped * 2.0), 0.052, 0.02 * sin(_dropped * 2.0)), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Sound.play.bind("drip", -12.0))
	if _dropped >= int(MANY[MADE[dish].drop]):
		_after(1.3, func() -> void: _next())


## So much more in the bowl.
func _rise(by: float) -> void:
	_level = minf(_level + by, 1.0)
	var mush: Node3D = _things.mush
	mush.visible = true
	mush.position.y = 0.016 + 0.050 * _level
	mush.scale = Vector3.ONE * (0.62 + 0.38 * _level)
	mush.scale.y = 1.0


func _dye(c: Color) -> void:
	(_things.mush.material_override as StandardMaterial3D).albedo_color = c


func _choose(k: int) -> void:
	_busy = 2.4
	StoryState.set_flag("tale:cakes:%s" % WeaversLane.MARKS[k][0])
	Sound.play("place", -10.0)
	for m in _marks:
		if m != _marks[k]:
			m.create_tween().tween_property(m, "scale", Vector3.ONE * 0.01, 0.25)
	for j in 4:
		var stamp: Node3D = _marks[k] if j == 0 else _shape(k if j != 2 else (k + 1) % 4)
		if j > 0:
			add_child(stamp)
			stamp.transform = _marks[k].transform
			_marks.append(stamp)
		stamp.reparent(_cakes[j])
		var tw := stamp.create_tween().set_parallel()
		tw.tween_property(stamp, "position", Vector3(0, 0.0245, 0), 0.6).set_delay(j * 0.12).set_trans(Tween.TRANS_SINE)
		tw.tween_property(stamp, "rotation", Vector3(0, 0.5 if j == 2 else 0.0, 0), 0.6).set_delay(j * 0.12)
		tw.tween_property(stamp, "scale", Vector3.ONE * 0.62, 0.6).set_delay(j * 0.12)
	_says("pressed")
	_after(2.3, func() -> void: _next())


## She asks for another pair of hands, and Sorrel puts hers on it. It goes grey, and then it doesn't.
func _four_hands() -> void:
	_room = 2
	_busy = 5.8
	_say_keys("...")
	Sound.play("breath", -12.0)
	_friend.pose(to_global(Vector3(-0.40, 0.03 - MADE[dish].high, -0.74)), global_basis * Vector3(0.45, 0, 1.0))
	_says("grey")
	_reach = SpellPose.new()
	_reach.bends = Vector3(0.7, -1.0, -0.1)
	_friend._skeleton.add_child(_reach)
	_reach.work_left = [to_global(PAN + Vector3(-0.115, 0.085, 0.0)), global_basis * Vector3(0.45, -0.25, 0.85).normalized()]
	var tw := create_tween()
	tw.tween_property(self, "_grey", 1.0, 1.4)
	tw.tween_interval(1.2)
	tw.tween_callback(func() -> void: Sound.play("swell", -12.0))
	tw.tween_property(self, "_grey", 0.0, 1.0)
	tw.tween_callback(func() -> void:
		_says("done")
		Sound.play("made", -8.0)
		main.player._light._burst(to_global(PAN + Vector3(0, 0.12, 0)), Color("8ff0bd"), 26, 0.35, 1.8, Vector3(0, 0.2, 0), 0.04))
	_after(6.6, func() -> void: _next())


func _process(delta: float) -> void:
	if not busy():
		return
	_reach_for(delta)
	_spoken = maxf(_spoken - delta, 0.0)
	_line.modulate.a = clampf(_spoken * 1.5, 0.0, 1.0)
	_busy = maxf(_busy - delta, 0.0)
	var pressed := _held and _busy <= 0.0
	match steps[_step]:
		"pour_honey":
			if not _things.has("stream"):
				_things.stream = _stream(Color("ffb52e"))
			_things.stream.visible = pressed and _done < 1.0
			if pressed and _done < 1.0:
				if _done == 0.0:
					Sound.play("pour", -14.0)
					_dye(Color("f2a52a"))
				_things.stream.position = _drop()
				_done += delta / 2.4
				_rise(delta / 2.4 * 0.45)
				if _done >= 1.0:
					_things.stream.visible = false
					_after(0.4, func() -> void: _next())
		"mix":
			_mix(delta)
		"splash":
			_splash(pressed, delta)
		"press":
			for m in _marks:
				if m.get_parent() == self and _busy <= 0.0:
					var near := absf(m.position.x - _seen(Vector3.ZERO)) < 0.10
					m.scale = m.scale.lerp(Vector3.ONE * (1.45 if near else 1.0), minf(delta * 10.0, 1.0))
		"bake", "hold":
			_keep_warm(pressed, delta)


func _mix(delta: float) -> void:
	var off := Vector2(_tip.x - PAN.x, _tip.z - PAN.z)
	var turn := 0.0
	if off.length() > 0.02 and _busy <= 0.0:
		var now := off.angle()
		turn = clampf(wrapf(now - _last, -PI, PI), -0.6, 0.6)
		_last = now
	_things.mush.rotation.y += turn * 0.6
	for k: int in MANY.blossom if dish == "gran_cakes" else 0:
		var one: Node3D = _things["drop%d" % k]
		one.position = PAN + Vector3(0, 0.040 + 0.050 * _level, 0) + (one.position - PAN - Vector3(0, one.position.y - PAN.y, 0)).rotated(Vector3.UP, -turn * 0.7)
		one.scale = Vector3.ONE * clampf(1.0 - _done * 1.1, 0.01, 1.0)
	_dye(Color("f2a52a" if dish == "gran_cakes" else MADE[dish].from).lerp(Color(MADE[dish].to), smoothstep(0.0, 1.0, _done)))
	if _busy > 0.0 or _done >= 1.0:
		return
	_done = minf(_done + absf(turn) / (TAU * 8.0), 1.0)
	_rise(absf(turn) / (TAU * 8.0) * 0.15)
	if _done >= 0.5 and not _halfway:
		_halfway = true
		_says("half")
	if _done >= 1.0:
		Sound.play("made", -12.0)
		_after(1.6, func() -> void: _next())


func _splash(pressed: bool, delta: float) -> void:
	var jug: Node3D = _things.jug
	jug.position = jug.position.lerp(PAN + Vector3(-0.21, 0.26, 0.0), 1.0 - exp(-5.0 * delta))
	jug.rotation = jug.rotation.lerp(Vector3(0, 0, -1.05 if pressed and _done < 1.0 else 0.0), 1.0 - exp(-7.0 * delta))
	var stream: Node3D = _things.stream
	stream.visible = pressed and _done < 1.0 and jug.rotation.z < -0.7
	stream.position = PAN + Vector3(-0.030, 0.17, 0)
	stream.scale = Vector3(1.6, 1.15, 1.6)
	if stream.visible:
		if _done == 0.0:
			Sound.play("pour", -10.0)
		_done = minf(_done + delta / 1.8, 1.0)
		_rise(delta / 1.8 * 0.35)
		if _done >= 1.0:
			_after(0.7, func() -> void: _next())


## Held warm in two hands, or in four.
func _keep_warm(pressed: bool, delta: float) -> void:
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0032)
	if dish == "root_balm":
		_dye(Color(MADE[dish].to).lerp(Color("8b8f8c"), _grey).lightened(0.10 * glow * _done))
	_lamp.light_energy = 0.35 + (0.7 * _done + 0.3 * glow * _done) * (1.0 - _grey)
	if _done >= 1.0 or _room == 1 or _room == 2:
		return
	if not pressed:
		return
	if _circle == null:
		_circle = Arcane.new()
		_circle.player = main.player
		add_child(_circle)
		var middle := PAN if dish == "root_balm" else TRAY
		_circle.open(to_global(middle + Vector3(0, 0.035 if dish == "root_balm" else -0.012, 0)), 0.30, 0.0, 0.0, 6.0)
		Sound.play("spell", -9.0)
		_steam.position = middle + Vector3(0, 0.12, 0)
		_steam.emitting = dish == "root_balm"
	_done = minf(_done + delta / 3.6, 1.0)
	for k in _cakes.size():
		var home: Vector3 = _cakes[k].get_meta("home")
		_cakes[k].position = home + Vector3(0, 0.10 * sin(PI * _done), 0)
		_cakes[k].scale = Vector3(1.0 + 0.10 * _done, 1.0 + 0.35 * _done, 1.0 + 0.10 * _done)
		for mi: MeshInstance3D in _cakes[k].get_child(1).find_children("*", "MeshInstance3D", true, false) if _cakes[k].get_child_count() > 1 and _cakes[k].get_child(1) is MeshInstance3D else []:
			mi.material_override.albedo_color = Color(MADE[dish].to).lerp(Color("e0a060"), _done)
	if dish == "root_balm" and _done >= 0.6:
		_room = 1
		_busy = 0.8
		_says("tired")
		_say_keys(TOGETHER_KEYS.room)
	elif _done >= 1.0:
		Sound.play("ding", -8.0)
		_says("done")
		_after(3.4, func() -> void: _next())


func _finish() -> void:
	var step := Chapter.current()
	var id := dish
	main.player.wardrobe.face.mood = ""
	Sound.play("reward", -10.0)
	end()
	Chapter.cooked(id)
	talks.tell(_friend, step.lines)


func end() -> void:
	if not busy():
		return
	var at := _friend.global_position
	for node: Node3D in main.build.kitchen._still:
		node.visible = true
	main.player._spell.work_left = []
	if _reach:
		_reach.queue_free()
		_reach = null
	_friend.speaking = false
	_friend.unpose()
	_friend.global_position = at
	_cakes = []
	super.end()
