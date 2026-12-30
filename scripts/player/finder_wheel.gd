class_name FinderWheel
extends CanvasLayer
## Hold U, lean the mouse toward what she's looking for, let go. A ring of light runs out over the land, and
## where that thing grows nearest a column of light comes up, with how far it is. The plain things are on the
## inner ring; what each land has of its own is on the outer one, from the second chapter on.

const INNER := ["moonpetal", "sugar_crystal", "wood", "stone", "quartz", "clay", "spring_water", "glowcap", "honey", "cloudcotton", "aether_mote"]
const OUTER := ["frost_crystal", "ember_coal", "sunstone", "moonbloom", "bamboo", "blossom", "bog_peat", "sea_salt", "elder_sap", "tideglass", "star_ore", "copperbloom", "moonsilver"]
const NEAR := 118.0
const FAR := 208.0
const LEAN := 30.0             # how far the mouse has to go before it means anything
const OUT := 105.0             # and how far for the outer ring
const SHOWN := 3               # places at a time
const STAYS := 45.0
const RUNS := 95.0             # metres the ring of light goes
const TAKES := 2.6

var player: CharacterBody3D
var build: Node
var found: Array = []          # [middle, where, whether there's room]
var item := ""
var _wheel: Control
var _marks: Control
var _lean := Vector2.ZERO
var _pick := ""
var _open := 0.0
var _wave: MeshInstance3D
var _gone := INF               # how long the ring has been running
var _left := 0.0
var _beams: Array[MeshInstance3D] = []


func _ready() -> void:
	layer = 6
	_marks = Control.new()
	_marks.draw.connect(_draw_marks)
	_wheel = Control.new()
	_wheel.draw.connect(_draw_wheel)
	for c: Control in [_marks, _wheel]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		add_child(c)
	var ball := SphereMesh.new()
	ball.radius = 3.0
	ball.height = 6.0
	ball.radial_segments = 16
	ball.rings = 8
	_wave = MeshInstance3D.new()
	_wave.mesh = ball
	_wave.material_override = ShaderMaterial.new()
	_wave.material_override.shader = load("res://scripts/player/finder_wheel.gdshader")
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.extra_cull_margin = 100.0
	_wave.visible = false
	add_child(_wave)
	var column := CylinderMesh.new()
	column.top_radius = 0.9
	column.bottom_radius = 1.7
	column.height = 34.0
	column.radial_segments = 20
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	for i in SHOWN:
		var beam := MeshInstance3D.new()
		beam.mesh = column
		beam.material_override = ShaderMaterial.new()
		beam.material_override.shader = load("res://scripts/player/finder_beam.gdshader")
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		add_child(beam)
		_beams.append(beam)


static func outer() -> Array:
	return OUTER.filter(func(id: String) -> bool: return Factory.grows(id)) if StoryState.has_flag("chapter_2") else []


func is_open() -> bool:
	return _wheel.visible


func _input(event: InputEvent) -> void:
	if not _wheel.visible:
		return
	if event is InputEventMouseMotion:
		_lean = (_lean + event.relative).limit_length(OUT * 1.5)
		var at := _under()
		if at != _pick:
			_pick = at
			Sound.play("tap", -18.0, 1.4)
		_wheel.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("finder"):
		_shut(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("release_mouse"):
		_shut(false)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("finder") and not event.is_echo() and not player.controls_locked and not build.menu_open and player.resting == "" and not player.diving:
		_lean = Vector2.ZERO
		_pick = ""
		_open = 0.0
		_wheel.visible = true
		player.controls_locked = true
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _wheel and _wheel.visible:
		_shut(false)


func _under() -> String:
	if _lean.length() < LEAN:
		return ""
	var ring := outer() if _lean.length() > OUT and not outer().is_empty() else INNER
	return ring[posmod(roundi((_lean.angle() + PI / 2.0) / (TAU / ring.size())), ring.size())]


func _shut(go: bool) -> void:
	_wheel.visible = false
	player.controls_locked = false
	if go and _pick != "":
		look_for(_pick)


func look_for(what: String) -> void:
	var at := player.global_position
	if Hollow.within(at) or Mirrormere.within(at) or FarPlace.at(at) != null:
		build.say("The light doesn't find its way out of here. Try it outside")
		return
	var every := WildPatches.find(what, at)
	var name_: String = Factory.ITEMS[what].name
	if every.is_empty():
		build.say("%s doesn't grow anywhere yet" % name_)
		return
	var free := every.filter(func(p: Array) -> bool: return p[2])
	found = (every if free.is_empty() else free).slice(0, SHOWN)
	item = what
	for p: Array in found:
		_notice(p[0])
	Quests.looking_for = what if Vector2(found[0][1].x - at.x, found[0][1].z - at.z).length() > 7.0 else ""
	StoryState.set_flag("knack:finder")
	_gone = 0.0
	_left = STAYS
	var tint: Color = Factory.ITEMS[what].color
	_wave.material_override.set_shader_parameter("middle", at)
	_wave.material_override.set_shader_parameter("tint", tint.lerp(Color("ffe9c4"), 0.45))
	for i in SHOWN:
		_beams[i].visible = i < found.size()
		if i < found.size():
			_beams[i].global_position = found[i][1] + Vector3(0, 16.5, 0)
			_beams[i].material_override.set_shader_parameter("tint", tint.lerp(Color("ffe9c4"), 0.3))
			_beams[i].material_override.set_shader_parameter("strength", 0.0)
	player.cast(at + Vector3(0, 1.4, 0) - player._model.global_basis.z, "trace", tint.lerp(Color.WHITE, 0.3))
	Sound.play("swell", -14.0, 1.25)
	Sound.play("ding", -20.0, 0.8)
	build.say("%s: the nearest is %d m away%s" % [name_, int(at.distance_to(found[0][1])), ". All of it is in use already" if free.is_empty() else ""])


func _notice(cell: Vector2i) -> void:
	for middle: Vector2i in WildPatches.all._shows:
		if absi(middle.x - cell.x) <= 2 and absi(middle.y - cell.y) <= 2:
			WildPatches.all.seen[middle] = true


func _process(delta: float) -> void:
	if _wheel.visible:
		_open = minf(_open + delta * 6.0, 1.0)
		_wheel.queue_redraw()
	var cam := get_viewport().get_camera_3d()
	if _gone < TAKES + 1.0:
		_gone += delta
		var k := _gone / TAKES
		_wave.visible = cam != null and k < 1.0
		if _wave.visible:
			_wave.global_position = cam.global_position
			_wave.material_override.set_shader_parameter("reach", RUNS * pow(k, 1.35))
			_wave.material_override.set_shader_parameter("strength", 0.85 * (1.0 - smoothstep(0.6, 1.0, k)))
	_marks.visible = _left > 0.0 and not player.controls_locked and not build.menu_open
	if _left <= 0.0:
		return
	_left -= delta
	for i in found.size():
		var p: Vector3 = found[i][1]
		var away := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		var on := smoothstep(0.5 + i * 0.45, 1.3 + i * 0.45, _gone) * smoothstep(0.0, 2.0, _left) * smoothstep(5.0, 16.0, away)
		_beams[i].material_override.set_shader_parameter("strength", on)
		_beams[i].visible = on > 0.01
		if i == 0 and away < 5.0:
			_left = minf(_left, 2.0)
	_marks.queue_redraw()


## The thing itself in a small round over each place, with how far it is.
func _draw_marks() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var font := UiKit.heading_font()
	for i in range(found.size() - 1, -1, -1):
		var p: Vector3 = found[i][1] + Vector3(0, 9.0, 0)
		var a := smoothstep(0.9 + i * 0.45, 1.5 + i * 0.45, _gone) * smoothstep(0.0, 2.0, _left)
		if a < 0.01 or cam.is_position_behind(p):
			continue
		var at := cam.unproject_position(p)
		if not Rect2(Vector2(30, 40), _marks.size - Vector2(60, 80)).has_point(at):
			continue
		var r := 21.0 if i == 0 else 16.0
		_marks.draw_circle(at, r, Color(UiKit.CREAM, a), true, -1.0, true)
		_marks.draw_arc(at, r, 0.0, TAU, 32, Color(UiKit.GOLD, a), 2.0, true)
		_marks.draw_texture_rect(UiKit.item_icon(item), Rect2(at - Vector2.ONE * r * 0.74, Vector2.ONE * r * 1.48), false, Color(1, 1, 1, a))
		if i == 0:               # the pointer says it already (Hud)
			continue
		var words := "%d m" % int(Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length())
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_marks.draw_string_outline(font, at + Vector2(-wide / 2.0, r + 16.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 7, Color(Color("fff6e8"), a))
		_marks.draw_string(font, at + Vector2(-wide / 2.0, r + 16.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Color("6b4a3e"), a))


func _draw_wheel() -> void:
	var c := _wheel.size / 2.0
	var k := smoothstep(0.0, 1.0, _open)
	var far := outer()
	var rim := (FAR if not far.is_empty() else NEAR) + 48.0
	_wheel.draw_circle(c, rim * k, Color(0.16, 0.10, 0.22, 0.5), true, -1.0, true)
	_wheel.draw_arc(c, rim * k, 0.0, TAU, 110, UiKit.GOLD, 2.0, true)
	_wheel.draw_arc(c, 58.0 * k, 0.0, TAU, 64, Color(UiKit.GOLD, 0.6), 1.4, true)
	for i in 44:                 # strokes round the edge, as on a dial
		var way := Vector2.from_angle(i * TAU / 44.0)
		_wheel.draw_line(c + way * (rim - (9.0 if i % 4 == 0 else 5.0)) * k, c + way * (rim - 2.0) * k, Color(UiKit.GOLD, 0.7), 1.4, true)
	_ring(INNER, NEAR * k, 25.0 * k, c)
	if not far.is_empty():
		_wheel.draw_arc(c, (NEAR + FAR) / 2.0 * k, 0.0, TAU, 96, Color(UiKit.GOLD, 0.45), 1.2, true)
		_ring(far, FAR * k, 27.0 * k, c)
	if _lean.length() > 6.0:     # where she's pointing
		var way := _lean.normalized()
		var side := way.orthogonal()
		_wheel.draw_colored_polygon(PackedVector2Array([c + way * 72.0 * k, c + way * 60.0 * k + side * 8.0, c + way * 60.0 * k - side * 8.0]), UiKit.GOLD)
	var font := UiKit.heading_font()
	var lines: Array = [Factory.ITEMS[_pick].name] if _pick != "" else ["Look for", "what?"]
	for n in lines.size():
		var tall := 17
		var wide := font.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		if _pick != "" and wide > 104.0:
			tall = int(tall * 104.0 / wide)
			wide = 104.0
		var at := c + Vector2(-wide / 2.0, 6.0 + (n - (lines.size() - 1) * 0.5) * 21.0)
		_wheel.draw_string_outline(font, at, lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 7, Color("2b1c38"))
		_wheel.draw_string(font, at, lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, UiKit.CREAM)


func _ring(things: Array, radius: float, size: float, c: Vector2) -> void:
	for i in things.size():
		var id: String = things[i]
		var on := id == _pick
		var at := c + Vector2.from_angle(i * TAU / things.size() - PI / 2.0) * radius
		var r := size * (1.24 if on else 1.0)
		_wheel.draw_circle(at, r, UiKit.CREAM if on else Color(UiKit.CREAM, 0.88), true, -1.0, true)
		_wheel.draw_arc(at, r, 0.0, TAU, 40, UiKit.GOLD if on else Color(Factory.ITEMS[id].color).darkened(0.1), 3.0, true)
		var icon := UiKit.item_icon(id)
		if icon:
			_wheel.draw_texture_rect(icon, Rect2(at - Vector2.ONE * r * 0.76, Vector2.ONE * r * 1.52), false)
