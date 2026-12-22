extends CanvasLayer
## A north-up island chart, sampled from the same terrain function as the playfield.

const INK := Color("30423e")
const MAP_SIZE := 240
const MARKERS := {
	"Workshop meadow": Vector2(0, 10),
	"Moonwell Town": Vector2(0, -126),
	"Crystal beds": Vector2(25, -12),
}

var player: Node3D
var build: Node
var _panel: PanelContainer
var _chart: TextureRect
var _cursor := Label.new()
var _old_mouse_mode := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	layer = 5
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0.08, 0.15, 0.16, 0.94)
	shade.set_content_margin_all(20)
	_panel.add_theme_stylebox_override("panel", shade)
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "Bloomworks  ·  Island Map"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_font_override("font", UiKit.heading_font())
	title.add_theme_color_override("font_color", UiKit.CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "Close  [N / Esc]"
	close.pressed.connect(set_open.bind(false))
	header.add_child(close)
	var square := AspectRatioContainer.new()
	square.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(square)
	_chart = TextureRect.new()
	_chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chart.stretch_mode = TextureRect.STRETCH_SCALE
	square.add_child(_chart)
	_chart.draw.connect(_draw_markers)
	_cursor.text = "▲"
	_cursor.add_theme_font_size_override("font_size", 22)
	_cursor.add_theme_color_override("font_color", Color("fff2c1"))
	_cursor.add_theme_color_override("font_outline_color", INK)
	_cursor.add_theme_constant_override("outline_size", 7)
	_chart.add_child(_cursor)
	_panel.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_world_map"):
		set_open(not _panel.visible)
		get_viewport().set_input_as_handled()
	elif _panel.visible and event.is_action_pressed("release_mouse"):
		set_open(false)
		get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	if open == _panel.visible or (open and build.menu_open):
		return
	if open:
		if _chart.texture == null:
			_chart.texture = _make_chart()
		_chart.queue_redraw()
		_old_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _old_mouse_mode
	_panel.visible = open
	build.menu_open = open
	player.controls_locked = open


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	var point := Vector2(player.global_position.x, player.global_position.z)
	_cursor.position = _chart_point(point) - _cursor.size * 0.5
	_cursor.pivot_offset = _cursor.size * 0.5
	var forward: Vector3 = player.map_forward()
	_cursor.rotation = atan2(forward.x, -forward.z)


func _make_chart() -> ImageTexture:
	var image := Image.create_empty(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGB8)
	var ocean := Color("254b59")
	for y in MAP_SIZE:
		for x in MAP_SIZE:
			var world := (Vector2(x + 0.5, y + 0.5) / MAP_SIZE - Vector2(0.5, 0.5)) * Island.SIZE
			var height := Island.height(world.x, world.y)
			var color := ocean
			if height > Island.SEA_LEVEL:
				var grade := smoothstep(0.0, 72.0, height)
				color = Color("799363").lerp(Color("c2b391"), grade)
				var biome := Biomes.dominant(world.x, world.y)
				if biome != "":
					color = color.lerp(Biomes.LIST[biome].map, 0.55)
				if fposmod(height, 8.0) < 0.48 and height > 4.0:
					color = color.darkened(0.12)
				if height < Island.SEA_LEVEL + 1.2:
					color = Color("c9bc88")
			elif height > Island.SEA_LEVEL - 4.0:
				color = ocean.lightened(0.15)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _chart_point(world: Vector2) -> Vector2:
	return (world / Island.SIZE + Vector2(0.5, 0.5)).clamp(Vector2.ZERO, Vector2.ONE) * _chart.size


func _draw_markers() -> void:
	var font := ThemeDB.fallback_font
	var goal := Chapter.target()
	if goal != Vector3.INF:
		var star := _chart_point(Vector2(goal.x, goal.z))
		_chart.draw_circle(star, 9.0, INK)
		_chart.draw_circle(star, 7.0, Color("ff9ab8"))
		_chart.draw_string_outline(font, star + Vector2(12, 5), "Story", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, INK)
		_chart.draw_string(font, star + Vector2(12, 5), "Story", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd9e6"))
	for id in Caravan.maps:
		var secret := _chart_point(Island.PEAK_SITES[id][0])
		_chart.draw_circle(secret, 7.0, INK)
		_chart.draw_circle(secret, 5.0, Color("ffcf4d"))
		_chart.draw_string_outline(font, secret + Vector2(10, 5), Caravan.MAPS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, INK)
		_chart.draw_string(font, secret + Vector2(10, 5), Caravan.MAPS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffe9a0"))
	for label: String in MARKERS:
		var point := _chart_point(MARKERS[label])
		var offset := Vector2(9, -7)
		if label == "Workshop meadow":
			offset = Vector2(11, 22)
		elif label == "Crystal beds":
			offset = Vector2(16, 4)
		_chart.draw_circle(point, 5.0, Color("fff2c1"))
		_chart.draw_string_outline(font, point + offset, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, INK)
		_chart.draw_string(font, point + offset, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f8f0dd"))
	for biome: String in Biomes.LIST:
		var at := _chart_point(Biomes.LIST[biome].center)
		var title: String = Biomes.LIST[biome].name
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_chart.draw_string_outline(font, at - Vector2(width * 0.5, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, INK)
		_chart.draw_string(font, at - Vector2(width * 0.5, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff6e0"))
	for sky: String in SkyIslands.LIST:
		var isle: Dictionary = SkyIslands.LIST[sky]
		var at := _chart_point(isle.center)
		var radius: float = isle.radius / Island.SIZE * _chart.size.x
		_chart.draw_circle(at, radius, Color(0.95, 0.97, 1.0, 0.85))
		_chart.draw_arc(at, radius, 0.0, TAU, 24, INK, 1.5)
		_chart.draw_string_outline(font, at + Vector2(radius + 3, 4), "%d m" % int(isle.y), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, INK)
		_chart.draw_string(font, at + Vector2(radius + 3, 4), "%d m" % int(isle.y), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("eef4ff"))
	# One diamond per biome resource patch, in the item's colour.
	var seen := {}
	for cell: Vector2i in Factory.source_nodes:
		var id: String = Factory.source_nodes[cell]
		if not (Factory.ITEMS[id].has("biome") or id == "star_ore"):
			continue
		var w := Factory.cell_to_world(cell)
		var spots: Array = seen.get_or_add(id, [])
		if spots.any(func(q: Vector3): return q.distance_to(w) < 20.0):
			continue
		spots.append(w)
		var at := _chart_point(Vector2(w.x, w.z))
		_chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), Factory.ITEMS[id].color)
		_chart.draw_polyline(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0), at + Vector2(0, -6)]), INK, 1.5)
		if spots.size() > 1:
			continue
		_chart.draw_string_outline(font, at + Vector2(8, 4), Factory.ITEMS[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, INK)
		_chart.draw_string(font, at + Vector2(8, 4), Factory.ITEMS[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Factory.ITEMS[id].color.lightened(0.3))
	# Broom Posts, with their flight lines.
	for cell: Vector2i in Factory.machines:
		if not Factory.machines[cell].has("link"):
			continue
		var w := Factory.cell_to_world(cell)
		var at := _chart_point(Vector2(w.x, w.z))
		var dest := Factory.link_of(cell)
		if dest != cell:
			var d := Factory.cell_to_world(dest)
			_chart.draw_dashed_line(at, _chart_point(Vector2(d.x, d.z)), Color("ffe08a"), 2.0, 6.0)
		_chart.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color("e8c9a0"))
	_chart.draw_string(font, Vector2(_chart.size.x * 0.5 - 5, 25), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f8f0dd"))
