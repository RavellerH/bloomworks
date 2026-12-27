extends CanvasLayer
## Round minimap (M): the painted island chart under a gold ring, north up, with the town's walls
## and roofs drawn in, townsfolk, story and machines as marks. The wheel zooms it with Ctrl held.

const RADIUS := 86.0
const RANGE_MIN := 30.0
const RANGE_MAX := 260.0
const CHART := 640           # chart pixels per side, painted a few rows a frame
const ROWS := 5
const CROP := """shader_type canvas_item;
uniform sampler2D chart : filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5);
uniform float span = 0.1;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = fwidth(length(p));
	COLOR = vec4(texture(chart, centre + p * span * 0.5).rgb, 1.0 - smoothstep(1.0 - edge * 2.0, 1.0, length(p)));
}
"""

var player: Node3D
var _face: Control
var _range := 78.0
var _image: Image
var _texture: ImageTexture
var _row := 0
var _crop: ShaderMaterial
var _far: Undercloud              # the other island, while she's there
var _drawn_at := Vector3.INF     # where, facing and how zoomed the marks were last drawn
var _drawn_facing := Vector3.ZERO
var _drawn_range := 0.0
var _stale := 0.0


func _ready() -> void:
	layer = 2
	_image = Image.create_empty(CHART, CHART, false, Image.FORMAT_RGB8)
	_image.fill(Color("5f93a8"))
	_texture = ImageTexture.create_from_image(_image)
	var shader := Shader.new()
	shader.code = CROP
	_crop = ShaderMaterial.new()
	_crop.shader = shader
	_crop.set_shader_parameter("chart", _texture)
	var disc := ColorRect.new()
	disc.material = _crop
	disc.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	disc.offset_left = -RADIUS * 2.0 - 22.0
	disc.offset_right = -22.0
	disc.offset_top = 20.0
	disc.offset_bottom = 20.0 + RADIUS * 2.0
	add_child(disc)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_draw_face)
	disc.add_child(_face)
	var rim := Control.new()
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.draw.connect(_draw_rim.bind(rim))
	disc.add_child(rim)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_minimap"):
		visible = not visible
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventMouseButton and event.pressed and event.ctrl_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_range = clampf(_range * 0.85, RANGE_MIN, RANGE_MAX)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_range = clampf(_range / 0.85, RANGE_MIN, RANGE_MAX)


func _process(delta: float) -> void:
	if _row < CHART:
		for y in range(_row, mini(_row + ROWS, CHART)):
			for x in CHART:
				var at := (Vector2(x + 0.5, y + 0.5) / CHART - Vector2(0.5, 0.5)) * Island.SIZE
				_image.set_pixel(x, y, _paint(at))
		_row += ROWS
		if _row % 40 == 0 or _row >= CHART:
			_texture.update(_image)
	if not visible or player == null:
		return
	var p := player.global_position
	var place := FarPlace.at(p)
	var under: Undercloud = place as Undercloud if place and place.made else null
	get_child(0).visible = under != null or not (Cloudmere.up(p) or place or Mirrormere.within(p) or Hollow.within(p))
	var chart: Texture2D = under.chart() if under else _texture
	if chart != _crop.get_shader_parameter("chart"):
		_crop.set_shader_parameter("chart", chart)
		_drawn_at = Vector3.INF
	_far = under
	var wide := UnderLand.ACROSS if under else float(Island.SIZE)
	var here := Vector2(p.x, p.z) - (Vector2(under.middle.x, under.middle.z) if under else Vector2.ZERO)
	_crop.set_shader_parameter("centre", here / wide + Vector2(0.5, 0.5))
	_crop.set_shader_parameter("span", _range * 2.0 / wide)
	_stale += delta
	var facing: Vector3 = player.map_forward()
	if _stale > 0.2 or _drawn_range != _range or player.global_position.distance_to(_drawn_at) > 0.04 or facing.distance_to(_drawn_facing) > 0.01:
		_stale = 0.0
		_drawn_at = player.global_position
		_drawn_facing = facing
		_drawn_range = _range
		_face.queue_redraw()


## Soft map colours: grass by height, biome washes, sand at the waterline.
static func _paint(at: Vector2) -> Color:
	var h := Island.height(at.x, at.y)
	if h < Island.SEA_LEVEL:
		return Color("6fa8bd").lerp(Color("4f86a3"), clampf((Island.SEA_LEVEL - h) / 7.0, 0.0, 1.0))
	if h < Island.SEA_LEVEL + 1.0:
		return Color("ecdcae")
	var c := Color("b9d68c").lerp(Color("cdbb9a"), smoothstep(6.0, 60.0, h))
	var biome := Biomes.dominant(at.x, at.y)
	if biome != "":
		c = c.lerp(Biomes.LIST[biome].map, 0.6)
	return c.darkened(0.12) if fposmod(h, 9.0) < 0.6 and h > 6.0 else c


func _draw_face() -> void:
	var c := Vector2(RADIUS, RADIUS)
	var k := RADIUS / _range
	if _far:
		_draw_far(c, k)
		_draw_her(c)
		return
	var here := Vector2(player.global_position.x, player.global_position.z)
	var spot := func(p: Vector2) -> Vector2: return c + (p - here) * k
	if here.distance_to(Vector2(0, -120)) < _range + 70.0:
		_draw_town(spot, k)
	if Highbloom.up() and here.distance_to(Vector2(Highbloom.MIDDLE.x, Highbloom.MIDDLE.z)) < _range + 70.0:
		_draw_highbloom(spot, k)
	for cell: Vector2i in Factory.machines:
		var w := Factory.cell_to_world(cell)
		var p: Vector2 = spot.call(Vector2(w.x, w.z))
		if p.distance_to(c) < RADIUS - 5.0:
			_face.draw_rect(Rect2(p - Vector2.ONE * k, Vector2.ONE * maxf(k * 2.0, 2.0)), Color("a98be0"))
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if not npc.is_visible_in_tree():
			continue
		var p: Vector2 = spot.call(Vector2(npc.global_position.x, npc.global_position.z))
		var mark: String = Quests.npc_marker(npc.id)
		if p.distance_to(c) < RADIUS - 7.0:
			_face.draw_circle(p, 4.6 if mark != "" else 3.4, UiKit.CREAM, true, -1.0, true)
			_face.draw_circle(p, 3.4 if mark != "" else 2.3, Color("e0668f") if mark == "!" else (UiKit.GOLD if mark == "?" else Color("8a7288")), true, -1.0, true)
	var goal := Chapter.target()
	if goal != Vector3.INF and not Chapter.current().is_empty():
		var p: Vector2 = spot.call(Vector2(goal.x, goal.z))
		if p.distance_to(c) > RADIUS - 9.0:
			p = c + (p - c).normalized() * (RADIUS - 9.0)
		UiKit.star(_face, p, 8.0, UiKit.CREAM)
		UiKit.star(_face, p, 6.0, Color("e0668f"))
	_draw_her(c)


## Who and what is about, on the other island.
func _draw_far(c: Vector2, k: float) -> void:
	var here := _far.here()
	var marks := UnderLand.TOWERS.map(func(t: Array) -> Array: return [Vector2(t[0], t[1]), maxf(t[2] * k, 2.5), Color("f0e6cc")])
	marks.append([Vector2(UnderLand.TREE.x, UnderLand.TREE.z), 8.0 * k, Color("4f8a44")])
	for t: float in [-70.0, -52.0, -35.0, -17.0, 0.0, 17.0, 35.0, 52.0, 70.0]:
		var on := _far.aboard(Vector3(t, 0, 0))
		marks.append([Vector2(on.x, on.z), 9.0 * k, Color("fbf6ea")])
	for who: String in _far._folk:
		var at: Vector3 = _far._folk[who].position
		marks.append([Vector2(at.x, at.z), 2.6, Color("8a7288")])
	for one: Array in marks:
		var p: Vector2 = c + (one[0] - Vector2(here.x, here.z)) * k
		if p.distance_to(c) < RADIUS - 6.0 - one[1]:
			_face.draw_circle(p, one[1] + 1.0, UiKit.CREAM if one[1] < 3.0 else UiKit.GOLD_DEEP, true, -1.0, true)
			_face.draw_circle(p, one[1], one[2], true, -1.0, true)
	var goal := _far.target()
	if goal != Vector3.INF:
		var p := c + ((Vector2(goal.x, goal.z) - Vector2(here.x, here.z)) * k).limit_length(RADIUS - 9.0)
		UiKit.star(_face, p, 8.0, UiKit.CREAM)
		UiKit.star(_face, p, 6.0, Color("e0668f"))


func _draw_her(c: Vector2) -> void:
	var f: Vector3 = player.map_forward()
	var d := Vector2(f.x, f.z).normalized()
	var r := d.orthogonal()
	_face.draw_colored_polygon(PackedVector2Array([c + d * 10.0, c - d * 7.0 + r * 7.5, c - d * 3.0, c - d * 7.0 - r * 7.5]), UiKit.CREAM)
	_face.draw_colored_polygon(PackedVector2Array([c + d * 7.5, c - d * 5.0 + r * 5.2, c - d * 2.0, c - d * 5.0 - r * 5.2]), Color("7a56c8"))


func _draw_rim(on: Control) -> void:
	var c := Vector2(RADIUS, RADIUS)
	on.draw_arc(c, RADIUS, 0.0, TAU, 96, Color(UiKit.LILAC, 0.9), 9.0, true)
	on.draw_arc(c, RADIUS - 1.0, 0.0, TAU, 96, UiKit.CREAM, 5.0, true)
	on.draw_arc(c, RADIUS - 3.5, 0.0, TAU, 96, UiKit.GOLD, 1.6, true)
	on.draw_arc(c, RADIUS + 2.0, 0.0, TAU, 96, UiKit.GOLD, 1.6, true)
	on.draw_circle(c + Vector2(0, -RADIUS), 11.0, UiKit.CREAM, true, -1.0, true)
	on.draw_arc(c + Vector2(0, -RADIUS), 11.0, 0.0, TAU, 32, UiKit.GOLD, 1.6, true)
	on.draw_string(UiKit.heading_font(), c + Vector2(-6, -RADIUS + 5.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 12, 15, UiKit.INK)


func _draw_town(spot: Callable, k: float) -> void:
	var c := Vector2(RADIUS, RADIUS)
	var inside := func(p: Vector2) -> bool: return p.distance_to(c) < RADIUS - 4.0
	var plaza: Vector2 = spot.call(Vector2(Town.PLAZA.x, Town.PLAZA.z))
	if plaza.distance_to(c) < RADIUS - 15.0 * k:
		_face.draw_circle(plaza, 15.0 * k, Color("e6cfa2"), true, -1.0, true)
		_face.draw_circle(plaza, 3.6 * k, Color("7fb8f0"), true, -1.0, true)
	for i in TownWalls.PATH.size() - 1:
		var a: Vector2 = spot.call(TownWalls.PATH[i])
		var b: Vector2 = spot.call(TownWalls.PATH[i + 1])
		if inside.call(a) and inside.call(b):
			_face.draw_line(a, b, Color("a8835a"), maxf(2.2 * k, 2.0), true)
	var castle: Vector2 = spot.call(Vector2(TownCastle.AT.x, TownCastle.AT.z))
	var half := Vector2(TownCastle.FAR, TownCastle.DEEP) * k
	if inside.call(castle - half) and inside.call(castle + half) and inside.call(castle + half * Vector2(1, -1)) and inside.call(castle + half * Vector2(-1, 1)):
		_face.draw_rect(Rect2(castle - half, half * 2.0), Color("7f9cc4"))
		_face.draw_rect(Rect2(castle - half, half * 2.0), Color(UiKit.INK, 0.35), false, 1.0)
		_face.draw_circle(castle, 6.0 * k, Color("7f9cc4"), true, -1.0, true)
		_face.draw_circle(castle, 6.0 * k, Color(UiKit.INK, 0.35), false, 1.0, true)
	for id in Town.BUILDINGS:
		var b: Dictionary = Town.BUILDINGS[id]
		var from: Vector2 = spot.call(Vector2(b.tile) * Town.TILE)
		var size: Vector2 = Vector2(b.size) * Town.TILE * k
		if inside.call(from) and inside.call(from + size) and inside.call(from + Vector2(size.x, 0)) and inside.call(from + Vector2(0, size.y)):
			if b.get("round", false):
				_face.draw_circle(from + size / 2.0, size.x / 2.0, Color("7f9cc4"), true, -1.0, true)
				_face.draw_circle(from + size / 2.0, size.x / 2.0, Color(UiKit.INK, 0.35), false, 1.0, true)
				continue
			_face.draw_rect(Rect2(from, size), {"timber": Color("d0694c"), "stone": Color("7f9cc4"), "brick": Color("a85a66")}[b.material])
			_face.draw_rect(Rect2(from, size), Color(UiKit.INK, 0.35), false, 1.0)


## The town in the sky: its terraces like petals, as much of them as is inside the ring.
func _draw_highbloom(spot: Callable, k: float) -> void:
	var c := Vector2(RADIUS, RADIUS)
	var ring := PackedVector2Array()
	for i in 48:
		ring.append(c + Vector2.from_angle(TAU * i / 48.0) * (RADIUS - 5.0))
	var floors := Highbloom.plan()
	for one: Array in floors:
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([spot.call(one[0]), spot.call(floors[0][0])]), ring):
			_face.draw_polyline(piece, UiKit.GOLD_DEEP, maxf(3.4 * k, 2.0), true)
	for one: Array in floors:
		var disc := PackedVector2Array()
		for i in 28:
			disc.append(spot.call(one[0] + Vector2.from_angle(TAU * i / 28.0) * one[1]))
		for piece in Geometry2D.intersect_polygons(disc, ring):
			_face.draw_colored_polygon(piece, one[2])
			piece.append(piece[0])
			_face.draw_polyline(piece, UiKit.GOLD_DEEP, 1.4, true)
	var middle: Vector2 = spot.call(floors[0][0])
	if middle.distance_to(c) < RADIUS - 12.0:
		UiKit.star(_face, middle, clampf(6.0 * k, 4.0, 10.0), Color("3b3568"))
