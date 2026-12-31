extends CanvasLayer
## The island on parchment (N). The chart is a painting of the real world, made by
## tools/render_map.gd and tools/paint_map.py from a tilted camera; `_uv` repeats that camera's
## projection so every mark lands on its spot. The wheel zooms, dragging moves it.

const CHART := preload("res://assets/ui/map/island.jpg")
const PITCH := 52.0
const SPAN := Vector2(2100.0, 1400.0)
const CENTRE := Vector3(0, 20, -5)
const ZOOM_MAX := 5.0
const NEAR := 1.63                 # how it opens: the island, all of it. The wheel goes back as far as the clouds
const ROSE := Color("e0668f")
const PLACES := {
	"Workshop Meadow": Vector2(0, 48),
	"Moonwell Town": Vector2(0, -62),
	"Moon Gate": Vector2(92, -26),
	"Your Plot": Vector2(-47, 96),
}
const LEGEND := [["story", "Story"], ["people", "Townsfolk"], ["things", "Resources"], ["travel", "Waystones, brooms"], ["names", "Place names"]]

var player: Node3D
var build: Node
var _panel: Control
var _chart: Control
var _old_mouse_mode := Input.MOUSE_MODE_CAPTURED
var _zoom := 1.0
var _middle := Vector2(0.5, 0.5)   # the chart point at the centre of the view
var _shown := {"story": true, "people": true, "things": true, "travel": true, "names": true}
var _resources: Array = []         # [item id, uv]
var _far: Undercloud               # the other island, while she's there: it has a map of its own
var _under: Array = []             # what the pointer is over: [distance, title, note]


func _ready() -> void:
	layer = 5
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.12, 0.25, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(shade)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(14.0, 20))
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	_panel.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	_chart = Control.new()
	_chart.clip_contents = true
	_chart.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chart.draw.connect(_draw_chart)
	_chart.gui_input.connect(_on_chart_input)
	row.add_child(_chart)
	row.add_child(_make_side())
	_panel.hide()


func _make_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 226
	side.add_theme_constant_override("separation", 8)
	var title := UiKit.heading("Island Map", 27)
	side.add_child(title)
	for entry: Array in LEGEND:
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = true
		b.text = entry[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 42
		b.add_theme_font_size_override("font_size", 15)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := UiKit.box(UiKit.TILE if "pressed" in state else Color("f3ece2"), UiKit.GOLD if "pressed" in state else Color("ddd2c2"), 12, 2, 6.0)
			s.content_margin_left = 46
			b.add_theme_stylebox_override(state, s)
		b.add_theme_color_override("font_color", Color("b3a398"))
		b.draw.connect(func(): _draw_sample(b, entry[0]))
		b.toggled.connect(func(on: bool): _shown[entry[0]] = on)
		side.add_child(b)
	side.add_child(UiKit.heading("Found in the wild", 17, UiKit.GOLD_DEEP))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for id in Factory.ITEMS:
		if Factory.ITEMS[id].has("biome") or id == "star_ore":
			grid.add_child(UiKit.item_tile(id, "", 42.0))
	side.add_child(grid)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)
	side.add_child(UiKit.key_row([["Wheel", "Zoom"], ["Drag", "Move"]], 13))
	var close := Button.new()
	close.text = "Close  (N)"
	close.pressed.connect(set_open.bind(false))
	side.add_child(close)
	return side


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
		_far = FarPlace.at(player.global_position) as Undercloud
		_find_resources()
		_zoom = 1.0 if _far else NEAR
		_middle = Vector2(0.5, 0.5)
		_old_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _old_mouse_mode
	Sound.play("page" if open else "page_back", -8.0)
	_panel.visible = open
	build.menu_open = open
	player.controls_locked = open


func _process(_delta: float) -> void:
	if _panel.visible:
		_chart.queue_redraw()


func _on_chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var held: Vector2 = _middle + (event.position - _chart.size / 2.0) / _picture()
		_zoom = clampf(_zoom * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 1.0, ZOOM_MAX * (1.0 if _far else NEAR))
		_middle = held - (event.position - _chart.size / 2.0) / _picture()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_middle -= event.relative / _picture()
	var half := _chart.size / _picture() / 2.0
	_middle = _middle.clamp(half, Vector2.ONE - half)


## The painting's size on screen: it always covers the whole view.
func _picture() -> Vector2:
	var span := Vector2(SPAN.y, SPAN.y) if _far else SPAN
	return span * maxf(_chart.size.x / span.x, _chart.size.y / span.y) * _zoom


static func _uv(world: Vector3) -> Vector2:
	var p := deg_to_rad(PITCH)
	if world.y > 100.0 and Vector2(world.x - Highbloom.MIDDLE.x, world.z - Highbloom.MIDDLE.z).length() < 90.0:
		world += Vector3(-215.0, 0, 103.0)   # the paper ends just short of Highbloom, so it's drawn a little nearer, and beside the summit
	return Vector2(world.x - CENTRE.x, (world.z - CENTRE.z) * sin(p) - (world.y - CENTRE.y) * cos(p)) / SPAN + Vector2(0.5, 0.5)


## The same for a spot on the ground.
static func _ground(at: Vector2) -> Vector2:
	return _uv(Vector3(at.x, maxf(Island.height(at.x, at.y), Island.SEA_LEVEL), at.y))


func _screen(uv: Vector2) -> Vector2:
	return (uv - _middle) * _picture() + _chart.size / 2.0


## One mark per patch of a biome's own resource.
func _find_resources() -> void:
	_resources.clear()
	var seen := {}
	for cell: Vector2i in Factory.source_nodes:
		var id: String = Factory.source_nodes[cell]
		if not (Factory.ITEMS[id].has("biome") or id == "star_ore") or WildPatches.hidden(cell):
			continue
		var w := Factory.cell_to_world(cell)
		var spots: Array = seen.get_or_add(id, [])
		if spots.any(func(q: Vector3): return q.distance_to(w) < 20.0):
			continue
		spots.append(w)
		w.y = SkyIslands.ground(w.x, w.z)
		_resources.append([id, _uv(w)])
	for spot: Array in WildPatches.all.known():
		_resources.append([spot[0], _uv(spot[1] + Vector3.UP * SkyIslands.ground(spot[1].x, spot[1].z))])


func _draw_chart() -> void:
	_under = [16.0, "", ""]
	var size := _picture()
	if _far:
		_draw_far(size)
		return
	_chart.draw_texture_rect(CHART, Rect2(_chart.size / 2.0 - _middle * size, size), false)
	_draw_isles()
	if Highbloom.up():
		_draw_highbloom()
	if _zoom < NEAR * 0.8:      # so far out that there's only the island, and the others
		if _shown.names:
			_banner(_screen(_uv(Vector3(0, 0, 470))) + Vector2(0, 14), "Moonwell", 18)
		if _elsewhere() == "":
			_draw_player(_screen(_uv(player.global_position)), PITCH)
		_frame()
		return
	if _shown.things:
		for spot: Array in _resources:
			var at := _screen(spot[1])
			_chart.draw_circle(at, 13.0, UiKit.CREAM, true, -1.0, true)
			_chart.draw_arc(at, 13.0, 0.0, TAU, 28, UiKit.GOLD, 1.5, true)
			_chart.draw_texture_rect(UiKit.item_icon(spot[0]), Rect2(at - Vector2(10, 10), Vector2(20, 20)), false)
			_touch(at, Factory.ITEMS[spot[0]].name, "Resource")
	if _shown.travel:
		_draw_travel()
	if _shown.names:
		for biome: String in Biomes.LIST:
			var at := _screen(_ground(Biomes.LIST[biome].center)) - Vector2(0, 34)
			while _shown.things and _resources.any(func(spot: Array):
					var gap := (_screen(spot[1]) - at).abs()
					return gap.x < 92.0 and gap.y < 27.0):
				at.y -= 3.0
			_banner(at, Biomes.LIST[biome].name, 15)
		for place: String in PLACES:
			_banner(_screen(_ground(PLACES[place])), place, 15)
		if WeaversLane.begun() and _zoom > 1.6:
			_note(_screen(_ground(WeaversLane.at(20.0))), "Weavers' Lane")
		if MayorDesk.lane() != "" and _zoom > 1.6:
			_note(_screen(_ground(Vector2(0, -70))) + Vector2(0, 18), MayorDesk.lane())
		for sky: String in SkyIslands.LIST:
			var isle: Dictionary = SkyIslands.LIST[sky]
			_note(_screen(_uv(Vector3(isle.center.x, isle.y, isle.center.y))) + Vector2(0, 40), "%d m up" % int(isle.y))
		if Highbloom.up():
			var high := _screen(_uv(Highbloom.MIDDLE))
			_banner(high + Vector2(-118.0 * sqrt(_zoom / NEAR), -4), "Highbloom", 15)
			_note(high + Vector2(-118.0 * sqrt(_zoom / NEAR), 24), "%d m up" % int(Highbloom.MIDDLE.y))
	if _shown.people:
		_draw_people()
	if _shown.story:
		for id in Caravan.maps:
			var at := _screen(_ground(Island.PEAK_SITES[id][0]))
			_disc(at, 9.0, UiKit.GOLD)
			UiKit.star(_chart, at, 6.0, UiKit.CREAM)
			_touch(at, Caravan.MAPS[id], "From Kito's map")
		for id: String in Shops.maps:
			if not Secrets.solved.has(id):
				var hid := _screen(_ground(Secrets.ALL[id].at))
				_disc(hid, 9.0, ROSE)
				UiKit.star(_chart, hid, 6.0, UiKit.CREAM)
				_touch(hid, "Something hidden", "From a map at Quill & Candle")
		for id: String in Secrets.solved:
			var found := _screen(_ground(Secrets.ALL[id].at))
			_disc(found, 9.0, Color("7fc8b8"))
			UiKit.star(_chart, found, 6.0, UiKit.CREAM)
			_touch(found, Secrets.ALL[id].name, "A keeper's secret")
		for id: String in Dishes.ALL:
			if Dishes.flag(id, "asked") and not Dishes.flag(id, "made"):
				var to: Vector3 = Kitchen.BED if not Dishes.flag(id, "onions") else Town.center("bakery")
				var spot := _screen(_ground(Vector2(to.x, to.z)))
				_disc(spot, 7.0, Color("d6a24e"))
				_touch(spot, "Two large onions" if not Dishes.flag(id, "onions") else "Oma Bramble's table", Dishes.ALL[id].asked if not Dishes.flag(id, "onions") else "She's cleared it for you")
		if WeaversLane.asked():
			var lane := _screen(_ground(WeaversLane.at(4.0)))
			_disc(lane, 7.0, Color("d6a24e"))
			_touch(lane, "Weavers' Lane", "There's a gap in the wall, and it's yours" if not WeaversLane.begun() else "The hill's ready for another house" if not WeaversLane.due().is_empty() else "%d of %d windows" % [WeaversLane.many(), WeaversLane.PLOTS.size()])
		for id: String in Gathering.ALL:
			if Gathering.site(id) >= 0 and (Gathering.step(id) > 0 or StoryState.has_flag("chapter_1")):
				var there := _screen(_ground(Gathering.ALL[id].sites[Gathering.site(id)][0]))
				_disc(there, 7.0, Color("d6a24e"))
				_touch(there, Gathering.ALL[id].name if Gathering.step(id) > 0 else "Old stones", "People come here to work and to rest" if Gathering.opened(id) else "You can build this. The sign by the steps says what it needs")
		if Stall.opened():
			var stall := _screen(_uv(Stall.spot))
			_disc(stall, 7.0, Color("8a6aa8"))
			_touch(stall, "Moira's stall", "%d coins in the box" % Stall.box if Stall.box > 0 else "Mr Pell comes by before supper")
		var goal := Chapter.target()
		if goal != Vector3.INF:
			var at := _screen(_uv(goal))
			var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
			_chart.draw_circle(at, 17.0 + beat * 7.0, Color(ROSE, 0.30 - beat * 0.18), true, -1.0, true)
			_disc(at, 12.0, ROSE)
			UiKit.star(_chart, at, 8.0, UiKit.CREAM)
			_touch(at, Chapter.title(), Chapter.goal())
		elif StoryState.has_flag("chapter_8") and not Onward.next().is_empty():
			var at := _screen(_uv(Town.place(Town.scheduled(Onward.next().who)[0])[0]))
			_disc(at, 12.0, ROSE)
			UiKit.star(_chart, at, 8.0, UiKit.CREAM)
			_touch(at, "Another story", Onward.next().say)
	if _shown.names and StoryState.has_flag("under:in"):
		_banner(Vector2(148, _chart.size.y * 0.42), "←  Undercloud, over the sea", 15)
	var away := _elsewhere()
	if away == "":
		_draw_player(_screen(_uv(player.global_position)), PITCH)
	else:
		_banner(Vector2(_chart.size.x / 2.0, 44), "You're in %s. It isn't on this map" % away, 18)
	_frame()


## The town in the sky, with a little of its own shade on the water.
func _draw_highbloom() -> void:
	var floors := Highbloom.plan()
	var high := Highbloom.MIDDLE.y
	for pass_ in 2:
		var drop := Vector2(0, 9.0) if pass_ == 0 else Vector2.ZERO
		var middle := _screen(_uv(Vector3(floors[0][0].x, high, floors[0][0].y))) + drop
		var k := _picture().x / SPAN.x
		for one: Array in floors:
			_chart.draw_line(_screen(_uv(Vector3(one[0].x, high, one[0].y))) + drop, middle, UiKit.GOLD_DEEP if pass_ else Color(UiKit.INK, 0.18), maxf(3.6 * k, 2.0), true)
		for one: Array in floors:
			var disc := PackedVector2Array()
			for i in 32:
				var p: Vector2 = one[0] + Vector2.from_angle(TAU * i / 32.0) * one[1] * 1.15
				disc.append(_screen(_uv(Vector3(p.x, high, p.y))) + drop)
			_chart.draw_colored_polygon(disc, one[2] if pass_ else Color(UiKit.INK, 0.18))
			if pass_:
				disc.append(disc[0])
				_chart.draw_polyline(disc, UiKit.GOLD_DEEP, 1.4, true)
	UiKit.star(_chart, _screen(_uv(Highbloom.MIDDLE)), 6.0 * sqrt(_zoom / NEAR), Color("3b3568"))


## The islands beyond the clouds. They're much further off than the paper goes, so they stand at the edge of it.
func _draw_isles() -> void:
	var k := _picture().x / SPAN.x
	for one: Array in FarIsles.LIST:
		var way := Vector2(one[0].x, one[0].z).normalized()
		var spot := CENTRE + Vector3(way.x, 0, way.y) * minf(935.0 / maxf(absf(way.x), 0.01), 760.0 / maxf(absf(way.y), 0.01))
		var at := _screen(_uv(spot))
		var capital: bool = one[2] == "capital"
		var r := (112.0 if capital else 58.0) * k
		var rock := PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(0.72, 0.34), Vector2(0.40, 0.46), Vector2(0.12, 0.98), Vector2(-0.16, 0.70), Vector2(-0.42, 0.52), Vector2(-0.76, 0.28)])
		var top := PackedVector2Array()
		for i in 20:
			top.append(at + Vector2.from_angle(TAU * i / 20.0) * Vector2(1.0, 0.24) * r)
		for i in rock.size():
			rock[i] = at + rock[i] * r
		_chart.draw_colored_polygon(rock, Color("a797ac"))
		rock.append(rock[0])
		_chart.draw_polyline(rock, Color("6b4a5e"), maxf(1.2 * k, 1.0), true)
		_chart.draw_colored_polygon(top, Color("a5c283"))
		top.append(top[0])
		_chart.draw_polyline(top, Color("6b4a5e"), maxf(1.2 * k, 1.0), true)
		var houses: Array = [[-0.66, 0.34], [0.66, 0.34], [-0.42, 0.56], [0.42, 0.56], [-0.2, 0.74], [0.2, 0.74], [0.0, 1.05]] if capital else [[-0.5, 0.36], [0.46, 0.34], [-0.05, 0.86]]
		for house: Array in houses:
			var foot := at + Vector2(house[0], 0.06) * r
			var wide := (0.10 if capital else 0.17) * r
			var tall: float = house[1] * r * 0.7
			_chart.draw_rect(Rect2(foot - Vector2(wide, tall), Vector2(wide * 2.0, tall)), Color("f6ead4"))
			_chart.draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide * 1.3, -tall), foot + Vector2(wide * 1.3, -tall), foot + Vector2(0, -tall - wide * 2.4)]), UiKit.GOLD if capital else Color("c47558"))
			_chart.draw_polyline(PackedVector2Array([foot + Vector2(-wide, 0), foot + Vector2(-wide, -tall), foot + Vector2(0, -tall - wide * 2.4), foot + Vector2(wide, -tall), foot + Vector2(wide, 0)]), Color("6b4a5e"), maxf(0.9 * k, 1.0), true)
		if _shown.names and capital:
			_banner(at + Vector2(0, r * 1.05 + 16.0), "Aurelune", 15)
		_touch(at, "Aurelune, the capital" if capital else "Another island", "A long way off, over the clouds")


func _frame() -> void:
	_draw_compass(Vector2(84, _chart.size.y - 88))
	_chart.draw_rect(Rect2(Vector2.ONE, _chart.size - Vector2.ONE * 2.0), UiKit.GOLD, false, 2.0)
	_chart.draw_rect(Rect2(Vector2.ONE * 6.0, _chart.size - Vector2.ONE * 12.0), Color(UiKit.GOLD, 0.55), false, 1.0)
	_draw_hover()


## Where she is, if it's nowhere that a map of the island would show.
func _elsewhere() -> String:
	var p := player.global_position
	return Memories.place_at(p) if FarPlace.at(p) or Mirrormere.within(p) or Hollow.within(p) else ""


static func _over(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) / UnderLand.ACROSS + Vector2(0.5, 0.5)


## The island in the west, from straight above.
func _draw_far(size: Vector2) -> void:
	_chart.draw_texture_rect(_far.chart(), Rect2(_chart.size / 2.0 - _middle * size, size), false)
	var k := size.x / UnderLand.ACROSS
	for t: Array in UnderLand.TOWERS:
		var at := _screen(_over(Vector3(t[0], 0, t[1])))
		_chart.draw_circle(at, maxf(t[2] * k, 3.0) + 1.5, UiKit.GOLD_DEEP, true, -1.0, true)
		_chart.draw_circle(at, maxf(t[2] * k, 3.0), Color("f0e6cc"), true, -1.0, true)
	var ends := [_screen(_over(_far.aboard(Vector3(-84, 0, 0)))), _screen(_over(_far.aboard(Vector3(84, 0, 0))))]
	_chart.draw_line(ends[0], ends[1], UiKit.GOLD_DEEP, 20.0 * k, true)
	_chart.draw_line(ends[0], ends[1], Color("fbf6ea"), 15.0 * k, true)
	var ring: Vector3 = _far.ring_at().origin
	_chart.draw_line(_screen(_over(ring - Vector3(36, 0, 0))), _screen(_over(ring + Vector3(36, 0, 0))), Color("f0e6cc"), 6.0 * k, true)
	_chart.draw_circle(_screen(_over(UnderLand.TREE)), 24.0 * k, Color("4f8a44"), true, -1.0, true)
	if _shown.people:
		for who: String in _far._folk:
			var at := _screen(_over(_far._folk[who].position))
			_disc(at, 4.5, Color("9a7fe0"))
			_touch(at, SchoolFolk.WHO[who].name, SchoolFolk.WHO[who].role)
	if _shown.names:
		for one: Array in _far.names():
			_banner(_screen(_over(one[0])) - Vector2(0, 24.0 * k + 20.0), one[1], 15)
		_banner(Vector2(_chart.size.x - 148, _chart.size.y * 0.42), "Moonwell, over the sea  →", 15)
	var goal := _far.target()
	if _shown.story and goal != Vector3.INF:
		var at := _screen(_over(goal))
		_disc(at, 12.0, ROSE)
		UiKit.star(_chart, at, 8.0, UiKit.CREAM)
		_touch(at, _far.title, _far.clue())
	_draw_player(_screen(_over(_far.here())), 90.0)
	_frame()


func _draw_travel() -> void:
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		var stone: bool = Factory.MACHINES[m.type].has("teleport")
		if not stone and not m.has("link"):
			continue
		var at := _screen(_uv(_machine_top(cell)))
		if not stone and Factory.link_of(cell) != cell:
			_chart.draw_dashed_line(at, _screen(_uv(_machine_top(Factory.link_of(cell)))), UiKit.GOLD_DEEP, 2.0, 7.0)
		_disc(at, 12.0, Color("8fd6ea") if stone else Color("d9b98a"))
		_chart.draw_texture_rect(UiKit.tool_icon(m.type), Rect2(at - Vector2(10, 10), Vector2(20, 20)), false)
		if not stone and _zoom >= 1.8 * NEAR:
			_note(at + Vector2(0, 27), m.title)
		_touch(at, Factory.title_of(cell), "" if stone else Factory.MACHINES[m.type].name)


func _machine_top(cell: Vector2i) -> Vector3:
	var w := Factory.cell_to_world(cell)
	w.y = Factory.height_of(cell)
	return w


func _draw_people() -> void:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if not npc.is_visible_in_tree():
			continue
		var mark: String = Quests.npc_marker(npc.id)
		var at := _screen(_uv(npc.global_position))
		var tint := ROSE if mark == "!" else (UiKit.GOLD if mark == "?" else Color("9a7fe0"))
		_disc(at, 7.0 if mark != "" else 4.5, tint)
		if mark != "":
			_chart.draw_string(UiKit.body_font(), at + Vector2(-6, 5), mark, HORIZONTAL_ALIGNMENT_CENTER, 12, 13, UiKit.CREAM)
		_touch(at, Town.NPCS[npc.id].name, Town.NPCS[npc.id].role)
		if _zoom > 3.0 * NEAR:
			_note(at + Vector2(0, 19), Town.NPCS[npc.id].name.get_slice(" ", 0))


## A witch's hat where the player is, with a point turned the way she faces.
func _draw_player(at: Vector2, pitch: float) -> void:
	var f: Vector3 = player.map_forward()
	var d := Vector2(f.x, f.z * sin(deg_to_rad(pitch))).normalized()
	var r := d.orthogonal()
	_chart.draw_circle(at, 18.0, UiKit.CREAM, true, -1.0, true)
	_chart.draw_colored_polygon(PackedVector2Array([at + d * 29.0, at + d * 17.0 + r * 9.0, at + d * 17.0 - r * 9.0]), Color("7a56c8"))
	_chart.draw_arc(at, 18.0, 0.0, TAU, 40, Color("7a56c8"), 2.5, true)
	_chart.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-3, -6), at + Vector2(3, -13), at + Vector2(4, -7), at + Vector2(7, 5)]), Color("8f76d6"))
	_chart.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-5.6, 1), at + Vector2(6, 1), at + Vector2(7, 5)]), Color("4b3570"))
	var brim := PackedVector2Array()
	for i in 20:
		brim.append(at + Vector2(0, 6) + Vector2(cos(TAU * i / 20.0) * 13.0, sin(TAU * i / 20.0) * 3.2))
	_chart.draw_colored_polygon(brim, Color("8f76d6"))
	_touch(at, "You", "")


func _draw_compass(c: Vector2) -> void:
	_chart.draw_circle(c, 52.0, Color(UiKit.CREAM, 0.55), true, -1.0, true)
	for ring in [52.0, 47.0, 20.0]:
		_chart.draw_arc(c, ring, 0.0, TAU, 72, UiKit.GOLD, 1.6, true)
	for i in 16:
		var tip := Vector2.UP.rotated(TAU * i / 16.0)
		_chart.draw_line(c + tip * 47.0, c + tip * 52.0, UiKit.GOLD, 1.4, true)
	for turn in [0.5, 0.0]:
		for i in 4:
			var d := Vector2.UP.rotated(TAU * (i + turn) / 4.0)
			var reach := 30.0 if turn else 44.0
			var side := d.rotated(PI / 4.0) * (8.0 if turn else 11.0)
			var other := d.rotated(-PI / 4.0) * (8.0 if turn else 11.0)
			_chart.draw_colored_polygon(PackedVector2Array([c, c + side, c + d * reach]), UiKit.GOLD_DEEP)
			_chart.draw_colored_polygon(PackedVector2Array([c, c + d * reach, c + other]), UiKit.HONEY)
	_chart.draw_string_outline(UiKit.heading_font(), c + Vector2(-12, -54), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 20, 6, UiKit.CREAM)
	_chart.draw_string(UiKit.heading_font(), c + Vector2(-12, -54), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 20, UiKit.GOLD_DEEP)


## A name on a paper ribbon with folded tails.
func _banner(at: Vector2, text: String, font_size: int) -> void:
	var font := UiKit.heading_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0 + 11.0
	var h := font_size * 0.72
	for s: float in [-1.0, 1.0]:
		var tail := PackedVector2Array([at + Vector2(s * (w - 7), -h + 5), at + Vector2(s * (w + 14), -h + 5), at + Vector2(s * (w + 8), 5), at + Vector2(s * (w + 14), h + 5), at + Vector2(s * (w - 7), h + 5)])
		_chart.draw_colored_polygon(tail, Color("dfc08c"))
		tail.append(tail[0])
		_chart.draw_polyline(tail, UiKit.GOLD_DEEP, 1.2, true)
	var body := Rect2(at - Vector2(w, h), Vector2(w, h) * 2.0)
	_chart.draw_rect(body, Color("fff3d9"))
	_chart.draw_rect(body, UiKit.GOLD_DEEP, false, 1.2)
	_chart.draw_string(font, at + Vector2(-w, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, w * 2.0, font_size, UiKit.INK)


func _note(at: Vector2, text: String) -> void:
	_chart.draw_string_outline(UiKit.body_font(), at + Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, 6, UiKit.CREAM)
	_chart.draw_string(UiKit.body_font(), at + Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, UiKit.INK)


func _disc(at: Vector2, radius: float, tint: Color) -> void:
	_chart.draw_circle(at, radius + 2.0, UiKit.CREAM, true, -1.0, true)
	_chart.draw_circle(at, radius, tint, true, -1.0, true)


func _touch(at: Vector2, title: String, note: String) -> void:
	var d := at.distance_to(_chart.get_local_mouse_position())
	if d < _under[0]:
		_under = [d, title, note]


func _draw_hover() -> void:
	if _under[1] == "":
		return
	var w := maxf(UiKit.heading_font().get_string_size(_under[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x,
		UiKit.body_font().get_string_size(_under[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 24.0
	var size := Vector2(w, 52.0 if _under[2] != "" else 34.0)
	var at := (_chart.get_local_mouse_position() + Vector2(18, 14)).min(_chart.size - size - Vector2(10, 10))
	_chart.draw_style_box(UiKit.panel(0.0, 10), Rect2(at, size))
	_chart.draw_string(UiKit.heading_font(), at + Vector2(12, 23), _under[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.INK)
	_chart.draw_string(UiKit.body_font(), at + Vector2(12, 42), _under[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.INK_SOFT)


## The mark beside a legend entry.
func _draw_sample(b: Button, id: String) -> void:
	var c := Vector2(25, b.size.y / 2.0)
	if id == "story":
		b.draw_circle(c, 11.0, ROSE, true, -1.0, true)
		UiKit.star(b, c, 7.5, UiKit.CREAM)
	elif id == "people":
		b.draw_circle(c, 7.0, Color("9a7fe0"), true, -1.0, true)
	elif id == "names":
		b.draw_rect(Rect2(c - Vector2(12, 6), Vector2(24, 12)), Color("fff3d9"))
		b.draw_rect(Rect2(c - Vector2(12, 6), Vector2(24, 12)), UiKit.GOLD_DEEP, false, 1.2)
	else:
		b.draw_texture_rect(UiKit.item_icon("moonbloom") if id == "things" else UiKit.tool_icon("waystone"), Rect2(c - Vector2(14, 14), Vector2(28, 28)), false)
	if not b.button_pressed:
		b.draw_circle(c, 15.0, Color(0.95, 0.925, 0.886, 0.65))
