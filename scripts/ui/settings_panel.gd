class_name SettingsPanel
extends PanelContainer
## Picture, sound and controls, on one card. The title screen and the game menu both hold one.

signal closed

const TABS := [["Picture", "decor_painting"], ["Light", "item_glowing_lantern"], ["Sound", "item_wind_charm"], ["Controls", "broom_post"]]
const NOTES := {
	"Smooth": "The calmest picture while you move. Uses about 3 GB more memory: for computers with 16 GB or more.",
	"Sharp": "Every pixel drawn at full size. Needs a strong graphics card.",
	"Clear": "Clean edges, and faster than Sharp. For most graphics cards.",
	"Light": "A softer picture with nearer shadows, for older cards.",
	"Feather": "The lightest of all, for laptops without a graphics card of their own.",
}

## Window sizes to offer: common 16:9 and 16:10 screens, handhelds and ultrawides.
const WINDOWS := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(3440, 1440), Vector2i(3840, 2160), Vector2i(5120, 1440)]
const INTERFACE := [["Small", 0.85], ["Normal", 1.0], ["Large", 1.2]]

var _tabs: Array[Button] = []
var _page: VBoxContainer
var _tab := 0


func _ready() -> void:
	custom_minimum_size = Vector2(880, 560)
	add_theme_stylebox_override("panel", UiKit.panel(22.0, 20))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := UiKit.heading("Settings", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := Button.new()
	back.text = "Done"
	back.custom_minimum_size.x = 110
	back.pressed.connect(func(): closed.emit())
	head.add_child(back)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	column.add_child(body)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 8)
	body.add_child(rail)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i][0]
		b.icon = load(UiKit.ICONS + TABS[i][1] + ".png")
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(168, 58)
		b.pressed.connect(show_tab.bind(i))
		rail.add_child(b)
		_tabs.append(b)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 14)
	body.add_child(_page)
	visibility_changed.connect(func():
		if is_visible_in_tree():
			show_tab(_tab)
		else:
			Settings.store())
	show_tab(0)


func show_tab(index: int) -> void:
	_tab = index
	for i in _tabs.size():
		for state in ["normal", "hover", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if i == index else UiKit.TILE, UiKit.GOLD if i == index else Color("e3cfa6"), 12, 2, 8.0))
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	_page.add_theme_constant_override("separation", 4 if TABS[index][0] == "Light" else 14)
	match TABS[index][0]:
		"Picture":
			var note := UiKit.label(NOTES[Graphics.MODES[Graphics.mode]] + ("\nChosen to suit your computer. Change it whenever you like." if Graphics.fitted else ""), 14, UiKit.INK_SOFT)
			_row("Quality", _choice(Graphics.MODES, Graphics.mode, func(i: int):
				Graphics.set_mode(i)
				note.text = NOTES[Graphics.MODES[i]]))
			_page.add_child(note)
			_row("Full screen", _toggle("full_screen"))
			_row("Window size", _windows())
			var at := INTERFACE.map(func(e): return e[1]).find(Settings.values.interface)
			_row("Interface", _choice(INTERFACE.map(func(e): return e[0]), at, func(i: int): Settings.put("interface", INTERFACE[i][1])))
			_row("V-Sync", _toggle("vsync"))
			_row("View angle", _slider("view_angle", 40.0, 75.0, 1.0, func(v: float): return "%d°" % int(v)))
		"Light":
			var names := Taste.READY.map(func(e: Array) -> String: return e[0])
			var note := UiKit.label("" if Taste.worn() >= 0 else "A look of your own.", 14, UiKit.INK_SOFT)
			_page.add_child(_choice(names, Taste.worn(), func(i: int):
				Taste.wear(i)
				show_tab.call_deferred(index)))
			_page.add_child(note)
			var often := func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
			var own := func(): note.text = "" if Taste.worn() >= 0 else "A look of your own."
			for row: Array in [["Brightness", "bright", 0.7, 1.4], ["Contrast", "contrast", 0.8, 1.25], ["Colour", "colour", 0.5, 1.4], ["How light the nights are", "nights", 0.6, 2.2], ["Glow", "glow", 0.0, 2.0], ["Haze in the distance", "haze", 0.0, 2.0]]:
				_row(row[0], _slider(row[1], row[2], row[3], 0.01, often))
			_row("Cooler or warmer", _slider("warmth", -1.0, 1.0, 0.01, func(v: float): return "as it is" if absf(v) < 0.01 else "%+d" % roundi(v * 100.0)))
			_row("Shadows", _choice(["Crisp", "Soft", "Softest"], Settings.values.shade, func(i: int): Settings.put("shade", i)))
			_row("Blur what's far away", _toggle("distance_blur"))
			Settings.changed.connect(own)
			note.tree_exiting.connect(func(): Settings.changed.disconnect(own))
		"Sound":
			var percent := func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
			_row("Overall", _slider("master", 0.0, 1.0, 0.05, percent))
			_row("Music", _slider("music", 0.0, 1.0, 0.05, percent))
			_row("Effects", _slider("effects", 0.0, 1.0, 0.05, percent))
			_page.add_child(HSeparator.new())
			_row("Surroundings: weather, crowds", _slider("surroundings", 0.0, 1.0, 0.05, percent))
			_row("Workshop: machines and ribbons", _slider("workshop", 0.0, 1.0, 0.05, percent))
			_row("Voices", _slider("voices", 0.0, 1.0, 0.05, percent))
			_row("Soften sudden loud sounds", _toggle("soften"))
		"Controls":
			_row("Mouse speed", _slider("mouse_speed", 0.3, 2.5, 0.05, func(v: float): return "%.2f×" % v))
			_row("Flip up and down", _toggle("invert_y"))
			_row("How softly the camera follows", _slider("camera_ease", 0.0, 1.0, 0.05, func(v: float): return "%d%%" % roundi(v * 100.0)))
			_row("Camera when somebody talks", _choice(["Stays back", "Calm", "Close"], Settings.values.talk_view, func(i: int): Settings.put("talk_view", i)))
			_row("How long a day lasts", _choice(["20 minutes", "30", "40"], Settings.values.day_span, func(i: int): Settings.put("day_span", i)))
			_row("Quiet caves: nobody in Hollowhearth is cross", _toggle("quiet_caves"))
			_row("A key now and then, when it would come in handy", _toggle("tips"))
			_row("A sign over machines that are stuck", _toggle("stuck_signs"))
			_page.add_child(HSeparator.new())
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 22)
			grid.add_theme_constant_override("v_separation", 4)
			_page.add_child(grid)
			for entry: Array in Hud.HELP:
				grid.add_child(UiKit.key_row([entry], 13))


func _row(text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 38 if TABS[_tab][0] == "Light" else 44
	var l := UiKit.label(text, 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	_page.add_child(row)


func _slider(key: String, low: float, high: float, step: float, words: Callable) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = Settings.values[key]
	s.custom_minimum_size = Vector2(270, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(s)
	var value := UiKit.label(words.call(s.value), 16, UiKit.GOLD_DEEP)
	value.custom_minimum_size.x = 56
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(value)
	s.value_changed.connect(func(v: float):
		Settings.put(key, v)
		value.text = words.call(v))
	return box


## The window sizes this screen has room for. Full screen always uses the whole screen.
func _windows() -> Control:
	var list := OptionButton.new()
	list.custom_minimum_size = Vector2(190, 38)
	list.disabled = Settings.values.full_screen
	var room := DisplayServer.screen_get_size()
	var now := DisplayServer.window_get_size()
	list.add_item("%d × %d" % [now.x, now.y])
	list.set_item_metadata(0, now)
	for size: Vector2i in WINDOWS:
		if size != now and size.x <= room.x and size.y <= room.y:
			list.add_item("%d × %d" % [size.x, size.y])
			list.set_item_metadata(list.item_count - 1, size)
	list.item_selected.connect(func(i: int): Settings.put("window", list.get_item_metadata(i)))
	var follow := func(): list.disabled = Settings.values.full_screen
	Settings.changed.connect(follow)
	list.tree_exiting.connect(func(): Settings.changed.disconnect(follow))
	return list


## Buttons side by side, one of them chosen.
func _choice(names: Array, at: int, pick: Callable) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.LILAC_SOFT, UiKit.LILAC, 16, 2, 3.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	frame.add_child(row)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == at
		b.custom_minimum_size = Vector2(104, 38)
		b.add_theme_stylebox_override("normal", UiKit.box(Color.TRANSPARENT, Color.TRANSPARENT, 13, 0, 4.0))
		b.add_theme_stylebox_override("hover", UiKit.box(Color(1, 1, 1, 0.6), Color.TRANSPARENT, 13, 0, 4.0))
		for state in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY, UiKit.GOLD, 13, 2, 4.0))
		b.pressed.connect(pick.bind(i))
		row.add_child(b)
	return frame


## A switch whose knob is a crescent when off and a full moon when on.
func _toggle(key: String) -> Control:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = Settings.values[key]
	b.custom_minimum_size = Vector2(70, 36)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		var on := b.button_pressed
		var fill := UiKit.LILAC if on else Color("5b5580")
		b.draw_style_box(UiKit.box(fill, UiKit.GOLD, 18, 2, 0.0), Rect2(Vector2.ZERO, b.size))
		var c := Vector2(b.size.x - 18.0 if on else 18.0, b.size.y / 2.0)
		b.draw_circle(c, 12.0, Color("fff4d0"), true, -1.0, true)
		if not on:
			b.draw_circle(c + Vector2(6.0, -3.0), 10.0, fill, true, -1.0, true))
	b.toggled.connect(func(on: bool): Settings.put(key, on))
	return b
