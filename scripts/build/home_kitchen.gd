class_name HomeKitchen
extends Kitchen
## Cooking at home: at a stove or an oven of her own, out of what grew in her fields. A table comes up before it, and
## three or four small things are done with the hands, or all at once with Space. Nothing burns, nothing hurries her,
## and what goes in is only taken out of the bag when the dish is done.

const STOVES := ["wood_stove", "bread_oven"]
## What goes in, what is done with it, the colours that it goes through, and the card.
const MEALS := {
	"roast_pumpkin": {"in": {"pumpkin": 1, "butter": 1}, "steps": ["cut", "drop", "glow"], "pot": "cook_bowl", "from": "e0883e", "to": "c9702c", "cut": "pumpkin",
		"card": ["Roast pumpkin", "Cut it as thick as your thumb.", "Everything goes in, butter last.", "Ask the oven to take its time."], "eat": "Soft in the middle, and sticky round the edge"},
	"moonroot_soup": {"in": {"moonroot": 2, "milk": 1}, "steps": ["drop", "mix", "glow"], "pot": "cook_pot", "from": "cfc0e4", "to": "a994d6",
		"card": ["Moonroot soup", "Roots first, then the milk.", "Go round until it turns lilac.", "Warm it through."], "eat": "It's warm all the way down"},
	"cheese_omelette": {"in": {"egg": 2, "cheese": 1}, "steps": ["drop", "mix", "glow"], "pot": "cook_pot", "from": "f6dc84", "to": "f2c14c",
		"card": ["Cheese omelette", "Eggs, then the cheese.", "Beat it until it's one colour.", "A small fire is enough."], "eat": "The cheese has gone all to strings. That's how you want it"},
	"honey_toast": {"in": {"bread": 1, "honey": 1}, "steps": ["cut", "drop", "glow"], "pot": "cook_bowl", "from": "e9c07a", "to": "d9973f", "cut": "bread",
		"card": ["Honey toast", "Thick slices.", "Honey on both sides, if nobody's looking.", "Toast it gold."], "eat": "Crisp, and then sweet. You lick your fingers"},
	"cabbage_rolls": {"in": {"cabbage": 2, "cheese": 1}, "steps": ["cut", "drop", "glow"], "pot": "cook_bowl", "from": "a9cf8a", "to": "8fb266", "cut": "cabbage",
		"card": ["Cabbage rolls", "Take the leaves apart.", "Cheese in the middle, and roll them up.", "Bake them until the kitchen smells of it."], "eat": "Neat little parcels. They're gone in no time"},
	"honey_cake": {"in": {"flour": 2, "egg": 1, "butter": 1, "honey": 1}, "steps": ["drop", "mix", "glow"], "pot": "cook_bowl", "from": "f3e2b4", "to": "e6b45c",
		"card": ["Honey cake", "Everything into the bowl.", "Stir until there are no lumps. Two lumps are all right.", "Bake it until it's as tall as a teacup."], "eat": "Still warm, so the honey runs"},
}
const WORDS := {"cut": "LMB  Cut", "drop": "LMB  Put it in", "mix": "Go round with the mouse", "glow": "Hold LMB  Cook it", "served": "LMB  Eat it now   ·   Space  Keep it for later"}
const CUTS := 4
const DISH := Vector3(-0.02, TOP + 0.006, -0.16)
const BEFORE := 1.12                    # from the front of the stove to the middle of the table

var _menu: CanvasLayer
var _at := -1                           # which stove
var _rest: Array[Node3D] = []           # furniture that makes room for a while
var _dropped := 0
var _level := 0.0
var _wants: Array = []                  # one of each thing that goes in, in turn


func _ready() -> void:
	process_priority = 5


func _about() -> Dictionary:
	return MEALS[dish]


func _key(step: String) -> String:
	return WORDS[step] if step == "served" else WORDS[step] + "   ·   Space  All at once"


static func can(id: String) -> bool:
	return Factory.bag_missing(MEALS[id]["in"]).is_empty()


## What goes into it, in words: "2 Eggs" is left to the pictures; here it's plain counts.
static func wants(id: String) -> String:
	return FactoryView.inputs_text(MEALS[id]["in"])


# ---- what shall it be? ----

func open(id: int) -> void:
	if _menu or busy() or main.player.controls_locked:
		return
	_at = id
	var player: CharacterBody3D = main.player
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu = CanvasLayer.new()
	_menu.layer = 6
	add_child(_menu)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centre)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.panel(20.0))
	centre.add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	sheet.add_child(box)
	box.add_child(UiKit.heading("What would you like to cook?", 24))
	var ids := MEALS.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return can(a) and not can(b))
	for meal: String in ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.item_tile(meal, "", 54.0))
		var name := UiKit.label(Factory.ITEMS[meal].name, 18)
		name.custom_minimum_size.x = 170
		name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name)
		var parts := HBoxContainer.new()
		parts.add_theme_constant_override("separation", 5)
		parts.custom_minimum_size.x = 214
		for item: String in MEALS[meal]["in"]:
			var need := int(MEALS[meal]["in"][item])
			var have := int(Factory.totals.get(item, 0))
			parts.add_child(UiKit.item_tile(item, "%d/%d" % [mini(have, need), need], 48.0, have < need))
		row.add_child(parts)
		var go := Button.new()
		go.text = "Cook"
		go.custom_minimum_size.x = 86
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go.disabled = not can(meal)
		go.pressed.connect(func() -> void:
			_shut()
			begin(meal))
		row.add_child(go)
		box.add_child(row)
	var note := UiKit.label("Point at a picture to see where it comes from. What you cook can be eaten, given to somebody, or sold on your stall.", 14, UiKit.INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 540
	box.add_child(note)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	var small := Button.new()
	small.text = "Only a little something, for now"
	small.pressed.connect(func() -> void:
		_shut()
		main._home.use(_at, true))
	foot.add_child(small)
	var no := Button.new()
	no.text = "Not today"
	no.pressed.connect(_shut)
	foot.add_child(no)


func _shut() -> void:
	if _menu == null:
		return
	_menu.queue_free()
	_menu = null
	main.player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---- to the table ----

func begin(id: String) -> void:
	var stove: Dictionary = Decor.items.get(_at, {})
	if stove.is_empty() or not can(id):
		return
	var turn := Basis(Vector3.UP, stove.yaw)
	transform = Transform3D(turn, stove.pos + turn * Vector3(0, 0, Decor.ITEMS[stove.type].size.z / 2.0 + BEFORE))
	if _wall(Vector3(0, 0.95, -0.70), Vector3(0, 0.95, 0.40)) < 1.0:
		main.build.say("There's no room to cook here. The stove wants three steps of floor in front of it")
		return
	steps = MEALS[id].steps + ["served"]
	_dropped = 0
	_cuts = 0
	_level = 0.0
	_wants.clear()
	for item: String in MEALS[id]["in"]:
		for n in int(MEALS[id]["in"][item]):
			_wants.append(item)
	_clear()
	super.begin(id)
	var eye := _cam.position
	var free := _wall(Vector3(0, 1.45, -0.30), eye + Vector3(0, 0, 0.15))
	if free < 1.0:
		_cam.position = Vector3(0, 1.45, -0.30).lerp(eye, clampf(free - 0.10, 0.45, 1.0))
		_cam.fov = 62.0
		_cam.look_at(to_global(Vector3(0, 1.02, -0.40)))


## How much of the way from one place to another is free of walls: 1.0 for all of it. Furniture doesn't count.
func _wall(from: Vector3, to: Vector3) -> float:
	var ask := PhysicsRayQueryParameters3D.create(to_global(from), to_global(to), 1)
	ask.exclude = [main.player.get_rid()]
	for i in 12:
		var hit := get_world_3d().direct_space_state.intersect_ray(ask)
		if hit.is_empty():
			return 1.0
		if not hit.collider.has_meta("decor_id"):
			return to_global(from).distance_to(hit.position) / from.distance_to(to)
		ask.exclude += [hit.rid]
	return 1.0


## Whatever stands where the table comes, or before her eyes, makes room until she has finished.
func _clear() -> void:
	var view: DecorView = main.find_children("*", "DecorView", true, false)[0]
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if id == _at or int(it.get("parent", -1)) == _at or Decor.ITEMS[it.type].has("floorlike") or not view._nodes.has(id):
			continue
		var at := to_local(it.pos)
		var wide: float = maxf(Decor.ITEMS[it.type].size.x, Decor.ITEMS[it.type].size.z) / 2.0
		if absf(at.x) < 0.80 + wide and at.z > -1.05 - wide * 0.5 and at.z < 1.0 + wide and at.y > -0.5 and at.y < 1.7 and view._nodes[id].visible:
			view._nodes[id].visible = false
			_rest.append(view._nodes[id])


func _thing(item: String, at: Vector3, size := 1.0) -> Node3D:
	var node := HomeKitchen.model(item)
	node.position = at
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


static func model(item: String) -> Node3D:
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = FactoryView.CARGO_MESH.for_item(item, Factory.ITEMS[item].color)
	node.add_child(mi)
	return node


func _lay() -> void:
	_things.table = DecorView.model("table")
	add_child(_things.table)
	_things.table.position = Vector3(0, 0, -0.06)
	_things.table.scale = Vector3(1, 0.02, 1)
	_things.table.create_tween().tween_property(_things.table, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_things.cloth = _put("cook_cloth", Vector3(0.02, TOP, -0.06))
	_things.herbs = _put("cook_herbs", Vector3(0.62, TOP, -0.34))
	_things.pan = _put(_about().pot, PAN)
	_things.pan.scale = Vector3.ONE * (1.35 if _about().pot == "cook_bowl" else 1.0)
	var r := 0.074 if _about().pot == "cook_bowl" else 0.138
	var mush := Palette.cyl(r, r * 0.84, 0.006, Color(_about().from))
	mush.material_override = Palette.toon(Color(_about().from)).duplicate()
	mush.visible = false
	_things.pan.add_child(mush)
	_things.mush = mush
	for k in _wants.size():
		_things["drop%d" % k] = _thing(_wants[k], Vector3(-0.24 - 0.17 * (k % 3), TOP, 0.05 - 0.19 * (k / 3)), 0.62)
	if "cut" in steps:
		_things.board = _put("cook_board", BOARD + Vector3(-0.20, 0, 0.02))
		_things.drop0.position = BOARD + Vector3(-0.20, 0.03, 0.02)
		for k in range(1, _wants.size()):
			_things["drop%d" % k].position = Vector3(-0.58, TOP, 0.10 - 0.22 * k)
	_steam = Kitchen._puffs()
	_steam.emitting = false
	add_child(_steam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffcf8a")
	_lamp.omni_range = 1.8
	_lamp.light_energy = 0.45
	_lamp.position = Vector3(0, 1.7, 0.4)
	add_child(_lamp)


func _go(n: int) -> void:
	_step = n
	_done = 0.0
	_busy = 0.45
	for i in _card.get_child_count():
		_card.get_child(i).modulate.a = 1.0 if i == n + 1 or i == 0 else 0.55
	_say_keys(_key(steps[n]))
	match steps[n]:
		"cut":
			_hold("cook_knife", 0.24)
		"drop":
			_hold("", 0.12)
			if _things.has("board"):
				_slide(_things.board, BOARD + Vector3(-0.1, 0, 0.62), true)
		"mix":
			_hold("cook_spoon", 0.25)
			_swirl = 0.0
		"glow":
			_hold("", 0.16)
		"served":
			_serve()


func _say_keys(what: String) -> void:
	super._say_keys(what)
	if steps[_step] == "served":
		var row: Node = _keys.get_child(_keys.get_child_count() - 1)
		_keys.remove_child(row)
		row.queue_free()
		_keys.add_child(UiKit.key_row(UiKit.parse_keys(what)))


# ---- what she does ----

func _input(event: InputEvent) -> void:
	if _menu:
		if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact"):
			_shut()
			get_viewport().set_input_as_handled()
		return
	if busy() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if steps[_step] == "served":
			_keep()
		elif _busy < 0.4:
			_go(steps.size() - 1)
		return
	super._input(event)


func _press() -> void:
	if _busy > 0.0:
		return
	match steps[_step]:
		"cut":
			_slice_off()
		"drop":
			_drop_one()
		"served":
			_eat()


## Another slice off what lies on the board.
func _slice_off() -> void:
	if _cuts >= CUTS:
		return
	_cuts += 1
	_busy = 0.16
	var down := create_tween()
	down.tween_property(self, "_dip", 1.0, 0.07)
	down.tween_property(self, "_dip", 0.0, 0.13)
	Sound.play("tap", -9.0)
	var color := Color(_about().from)
	var piece := Palette.cyl(0.056, 0.056, 0.016, color)
	piece.material_override = Palette.toon(color.lightened(0.12)).duplicate()
	piece.position = BOARD + Vector3(-0.20, 0.09, 0.02)
	add_child(piece)
	_things["slice%d" % _cuts] = piece
	var tw := piece.create_tween().set_parallel()
	tw.tween_property(piece, "position", BOARD + Vector3(-0.09 + 0.036 * _cuts, 0.045 + 0.006 * _cuts, 0.02), 0.22).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(piece, "rotation:z", -0.45, 0.22)
	var whole: Node3D = _things.drop0
	whole.create_tween().tween_property(whole, "scale", Vector3(0.62 * (1.0 - _cuts / float(CUTS)) + 0.001, 0.62, 0.62), 0.15)
	if _cuts >= CUTS:
		whole.create_tween().tween_property(whole, "visible", false, 0.0).set_delay(0.15)
		_after(0.5, func() -> void: _next())


## The next thing goes over the table and into the pot, by itself.
func _drop_one() -> void:
	if _dropped >= _wants.size():
		return
	var gone: Array = []
	if _dropped == 0 and "cut" in steps:
		for k in range(1, CUTS + 1):
			gone.append(_things["slice%d" % k])
	else:
		gone.append(_things["drop%d" % _dropped])
	_dropped += 1
	_busy = 0.5
	for k in gone.size():
		var one: Node3D = gone[k]
		var from := one.position
		var tw := one.create_tween()
		tw.tween_interval(0.06 * k)
		tw.tween_method(func(t: float) -> void:
			one.position = from.lerp(PAN + Vector3(0, 0.05, 0), t) + Vector3(0, sin(PI * t) * 0.24, 0), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(one, "scale", one.scale * 0.45, 0.42)
		tw.tween_property(one, "visible", false, 0.0)
	var land := create_tween()
	land.tween_interval(0.42)
	land.tween_callback(func() -> void:
		if busy():
			_fill(float(_dropped) / _wants.size())
			Sound.play("tap", -12.0))
	if _dropped >= _wants.size():
		_after(0.85, func() -> void: _next())


func _fill(level: float) -> void:
	_level = level
	var bowl: bool = _about().pot == "cook_bowl"
	var mush: MeshInstance3D = _things.mush
	mush.visible = level > 0.0
	mush.position.y = (0.016 + 0.030 * level) if bowl else (0.018 + 0.050 * level)


func _dye(c: Color) -> void:
	(_things.mush.material_override as StandardMaterial3D).albedo_color = c


## It's done: out of the pot and onto the table, and into the bag.
func _serve() -> void:
	_hold("", 0.12)
	Factory.spend(MEALS[dish]["in"])
	Factory.add_items(dish, 1)
	StoryState.set_flag("knack:cook")
	_steam.position = DISH + Vector3(0, 0.12, 0)
	_steam.emitting = true
	for key: String in _things:
		if key.begins_with("drop") or key.begins_with("slice") or key == "board":
			_things[key].visible = false
	_slide(_things.pan, PAN + Vector3(0.44, 0, 0.02))
	_things.mush.visible = false
	_things.meal = _thing(dish, DISH, 0.01)
	_things.meal.create_tween().tween_property(_things.meal, "scale", Vector3.ONE * 1.15, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.player.wardrobe.face.mood = "smile"
	main.player.wardrobe.face._hold(0.0)
	Sound.play("reward", -10.0)
	_say("%s. It's in your bag" % Factory.ITEMS[dish].name)


func _eat() -> void:
	var what := dish
	end()
	Factory.spend({what: 1})
	main.get_node("SpellWheel").serve(what)
	main.build.say(MEALS[what].eat)


func _keep() -> void:
	var what := dish
	end()
	main.build.say("%s, for later. Somebody might like it" % Factory.ITEMS[what].name)


func _finish() -> void:
	_keep()


func end() -> void:
	if not busy():
		return
	for node in _rest:
		if is_instance_valid(node):
			node.visible = true
	_rest.clear()
	super.end()


# ---- her hands ----

func _reach_for(delta: float) -> void:
	var m := _mouse()
	var to := m
	var lean := Vector3(0.0, -0.3, 0.9)
	match steps[_step]:
		"cut":
			to = Vector3(clampf(m.x, -0.46, -0.10), TOP + 0.21 - 0.13 * _dip, BOARD.z + 0.07)
			lean = Vector3(0.0, -0.25, 1.0)
		"drop":
			to = Vector3(clampf(m.x, -0.36, 0.18), TOP + 0.24, clampf(m.z, -0.34, 0.02))
		"mix":
			to = PAN + Vector3(m.x - PAN.x, 0, m.z - PAN.z).limit_length(0.055 if _about().pot == "cook_bowl" else 0.080) + Vector3(0, 0.135, 0)
			lean = Vector3(-0.22, -0.95, 0.12)
		"glow":
			to = Vector3(-0.06, TOP + 0.34 + 0.08 * _done, -0.40)
			lean = Vector3(0.3, 0.45, 0.8)
		"served":
			to = DISH + Vector3(-0.10, 0.26, -0.20)
	_tip = _tip.lerp(to, 1.0 - exp(-16.0 * delta))
	_lead(lean.normalized(), delta)


func _process(delta: float) -> void:
	if not busy():
		return
	_reach_for(delta)
	_spoken = maxf(_spoken - delta, 0.0)
	_line.modulate.a = clampf(_spoken * 1.5, 0.0, 1.0)
	_busy = maxf(_busy - delta, 0.0)
	match steps[_step]:
		"mix":
			_mix(delta)
		"glow":
			_glow_on(_held and _busy <= 0.0, delta)
	_sizzle.volume_db = move_toward(_sizzle.volume_db, -22.0 if steps[_step] == "glow" and _done > 0.0 and _done < 1.0 else -60.0, delta * 60.0)


func _mix(delta: float) -> void:
	var off := Vector2(_tip.x - PAN.x, _tip.z - PAN.z)
	if off.length() > 0.02 and _busy <= 0.0:
		var now := off.angle()
		var turn := clampf(wrapf(now - _last, -PI, PI), -0.6, 0.6)
		_last = now
		_things.mush.rotation.y += turn * 0.6
		_swirl = lerpf(_swirl, turn / maxf(delta, 0.001), 1.0 - exp(-5.0 * delta))
		if _done < 1.0:
			_done = minf(_done + absf(turn) / (TAU * 4.0), 1.0)
			if _done >= 1.0:
				Sound.play("made", -12.0)
				_after(0.5, func() -> void: _next())
	_dye(Color(_about().from).lerp(Color(_about().to), _done * 0.6))


func _glow_on(pressed: bool, delta: float) -> void:
	if _done >= 1.0:
		return
	if pressed:
		if _circle == null:
			_circle = Arcane.new()
			_circle.player = main.player
			add_child(_circle)
			_circle.open(to_global(PAN + Vector3(0, 0.02, 0)), 0.34, 0.0, 0.0, 3.0)
			_flame = Kitchen._fire()
			add_child(_flame)
			_flame.position = PAN + Vector3(0, 0.012, 0)
			Sound.play("spell", -9.0)
			_steam.position = PAN + Vector3(0, 0.25, 0)
			_steam.emitting = true
		_done = minf(_done + delta / 2.6, 1.0)
	_things.pan.position.y = TOP + 0.10 * smoothstep(0.0, 0.25, _done)
	_dye(Color(_about().from).lerp(Color(_about().to), 0.6 + 0.4 * _done))
	_lamp.light_energy = 0.45 + 0.9 * sin(PI * _done)
	if _done >= 1.0:
		if _flame:
			_flame.queue_free()
			_flame = null
		Sound.play("ding", -8.0)
		_after(0.5, func() -> void: _next())
