class_name LineCharm
extends Node3D
## The charm for drawing on the ground: hold and draw, and a path, a fence, a wall or a hedge comes up where
## the line went. The other button rubs out. What is drawn is in Drawn.

const LIGHT := Color("ffe2a0")
const ROSE := Color("ff8f8f")
const RUB := 0.9

var build: Node3D
var tool := "line"
var garden := false
var way := 0
var size := 0

var _stroke := PackedVector2Array()
var _drawing := false
var _rubs := false
var _before := {}              # id -> what it was, for one step to undo
var _tall := 0.0                # how high up the wall the stroke has been
var _filled := {}              # where a pond was: Vector2i -> [how high it was with it, and without]
var _no := ""
var _band := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.no_depth_test = true
	_band.mesh = ImmediateMesh.new()
	_band.material_override = _paint
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)


func _kind() -> String:
	return _kinds()[way]


func _kinds() -> Array:
	return Drawn.KINDS.keys().filter(func(k: String) -> bool: return Drawn.KINDS[k].get("garden", false) == garden and not Drawn.KINDS[k].has("charm"))


## Whether this key was meant for it.
func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_material"):
		let_go()
		way = (way + 1) % _kinds().size()
		return true
	if event.is_action_pressed("rotate_build"):
		size = (size + 1) % 3
		return true
	if event.is_action_pressed("place") or event.is_action_pressed("remove"):
		if _drawing and event.is_action_pressed("remove"):
			_drawing = false
			_stroke.clear()
			return true
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not build.has_aim:
			return true
		if event.is_action_pressed("remove"):
			_rubs = true
			return true
		var no := _here()
		if no != "":
			build.say(no)
			return true
		_drawing = true
		_no = ""
		_tall = 0.0
		_stroke = PackedVector2Array([Vector2(build.aim_point.x, build.aim_point.z)])
		return true
	if event.is_action_released("place") or event.is_action_released("remove"):
		let_go()
		return true
	return false


func _here() -> String:
	var p: Vector3 = build.aim_point
	if _kind() == "ivy":
		if not _rubs and _wall() == "":
			return "Point it at a wall of your own, as high as it should grow"
		return Drawn.why_not(Vector2(p.x, p.z))
	if absf(p.y - Island.height(p.x, p.z)) > 1.3:
		return "Point it at the ground"
	return Drawn.why_not(Vector2(p.x, p.z))


## The wall she's pointing at.
func _wall() -> String:
	var key: String = build.aimed_object.trim_prefix("piece|")
	return key if Structures.is_wall(key) or key == "town" and Drawn.tower_at(Vector2(build.aim_point.x, build.aim_point.z), 0.8) >= 0 else ""


## Whether the end of the stroke has come round to where it began.
func _closes() -> bool:
	if _kind() == "pond":
		return _stroke.size() > 5
	return _kind() in Drawn.GATED and _stroke.size() > 10 and _stroke[0].distance_to(_stroke[-1]) < 1.3


func let_go() -> void:
	if _rubs:
		_rubs = false
		var changed := []
		for id: int in _before:
			var now := Edits.state_of("line", id)
			if now != _before[id]:
				changed.append(["line", id, _before[id], now])
		_before.clear()
		if not _filled.is_empty():
			var full := {}
			var dry := {}
			for at: Vector2i in _filled:
				full[at] = _filled[at][0]
				dry[at] = _filled[at][1]
			changed.append(["ground", 0, full, dry])
			_filled.clear()
		build.edits.note(changed)
	if _drawing:
		_drawing = false
		if _kind() == "ivy" and Drawn.length(_stroke) < 1.2:       # one plant, where she clicked or drew straight up
			var across: Vector3 = build.camera.global_basis.x
			var a := Vector2(across.x, across.z).normalized() * 0.65
			_stroke = PackedVector2Array([_stroke[0] - a, _stroke[0], _stroke[0] + a])
		if _kind() == "pond":
			_stroke = Drawn.basin(_stroke)
		if Drawn.length(_stroke) >= 1.2:
			var closed := _closes()
			var p := Drawn.smooth(_stroke, closed)
			add_line({"kind": _kind(), "points": Array(p).map(func(q: Vector2) -> Array: return [q.x, q.y]), "round": closed})
		_stroke.clear()


func add_line(line: Dictionary) -> int:
	var also := []
	if Drawn.WIDTHS.has(line.kind) and size > 0:
		line.get_or_add("wide", Drawn.WIDTHS[line.kind][size])
	if line.kind == "ivy":
		line.merge({"tall": snappedf(clampf(_tall, 0.8, 9.0), 0.01), "from": [snappedf(build.camera.global_position.x, 0.01), snappedf(build.camera.global_position.z, 0.01)]})
	if line.kind == "pond":
		var hole := Drawn.dug(get_world_3d().direct_space_state, Drawn.points(line))
		if hole.no != "":
			build.say(hole.no)
			return -1
		line.level = hole.level
		line.was = []
		var before := {}
		for at: Vector2i in hole.ground:
			before[at] = Island.height(at.x, at.y)
			line.was.append_array([at.x, at.y, snappedf(before[at], 0.01)])
		Shaping.put(get_tree(), hole.ground)
		also.append(["ground", 0, before, hole.ground])
	var id := Drawn.new_id()
	Drawn.view.grow(id)
	Drawn.put(id, line)
	build.edits.note([["line", id, {}, Edits.state_of("line", id)]] + also)
	StoryState.set_flag("knack:garden" if garden else "knack:draw")
	build._cast("place", LIGHT)
	return id


func rub(at: Vector2) -> void:
	for id: int in Drawn.lines.keys():
		var left: Variant = Drawn.rubbed(Drawn.lines[id], at, RUB)
		if left == null:
			continue
		_before.get_or_add(id, Edits.state_of("line", id))
		var was: Array = Drawn.lines[id].get("was", [])
		if not was.is_empty():
			var dry := {}
			for i in range(0, was.size() - 2, 3):
				var spot := Vector2i(int(was[i]), int(was[i + 1]))
				dry[spot] = float(was[i + 2])
				_filled[spot] = [Island.height(spot.x, spot.y), dry[spot]]
			Shaping.put(get_tree(), dry)
		Drawn.put(id, left[0] if not left.is_empty() else {})
		for more: Dictionary in left.slice(1):
			var new := Drawn.new_id()
			_before[new] = {}
			Drawn.put(new, more)


func hint() -> String:
	if not build.has_aim:
		return "Point it at the ground   ·   Q  Put it away"
	if _drawing:
		if _no != "":
			return _no
		if _kind() == "pond" and Drawn.length(_stroke) < 3.0:
			return "Let go for a small pond, or draw all the way round a bigger one   ·   RMB  Never mind"
		return "Let go to build it: %d m%s   ·   RMB  Never mind" % [roundi(Drawn.length(_stroke)), ", all the way round" if _closes() else ""]
	var no := _here()
	if no != "" and not _rubs:
		return no
	return "LMB  Hold and draw: %s   ·   T  %s instead%s   ·   RMB  Hold to rub out" % [Drawn.KINDS[_kind()].name.to_lower(), Drawn.KINDS[_kinds()[(way + 1) % _kinds().size()]].name, "   ·   R  How wide" if Drawn.WIDTHS.has(_kind()) else ""]


func _process(_delta: float) -> void:
	_band.visible = build.tool == tool and build.has_aim
	if build.tool != tool or not build.has_aim:
		return
	var here := Vector2(build.aim_point.x, build.aim_point.z)
	if _rubs:
		rub(here)
	if _drawing and _wall() != "":
		_tall = maxf(_tall, build.aim_point.y - Island.height(here.x, here.y))
	if _drawing and here.distance_to(_stroke[-1]) > 0.3 and (_kind() != "ivy" or _wall() != ""):
		_draw_to(here)
	_show(here)


func _draw_to(here: Vector2) -> void:
	_no = ""
	var from := _stroke[-1]
	var many := ceili(from.distance_to(here) / Drawn.STEP)
	for k in many:
		var p := from.lerp(here, (k + 1.0) / many)
		_no = Drawn.why_not(p)
		if _no == "" and Drawn.length(_stroke) > (Drawn.LONGEST - 2) * Drawn.STEP:
			_no = "That's as long as one line can be. Let go, and draw on from its end"
		if _no != "":
			return
		_stroke.append(p)


func _show(here: Vector2) -> void:
	var line := _stroke if _drawing and _stroke.size() > 1 else PackedVector2Array([here - Vector2(0.3, 0), here + Vector2(0.3, 0)])
	if _drawing and _closes() and line[0].distance_to(line[-1]) > 0.3:
		line = line.duplicate()
		var from := line[-1]
		for k in range(1, ceili(from.distance_to(line[0]) / Drawn.STEP) + 1):
			line.append(from.lerp(line[0], float(k) / ceili(from.distance_to(line[0]) / Drawn.STEP)))
	var wide: float = maxf(Drawn.WIDTHS[_kind()][size] if Drawn.WIDTHS.has(_kind()) else Drawn.KINDS[_kind()].wide, 0.24) / 2.0
	_paint.albedo_color = Color(ROSE if _no != "" or _rubs or not _drawing and _here() != "" else LIGHT, 0.55)
	var mesh: ImmediateMesh = _band.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	if _rubs or not _drawing:                              # a ring where it would begin, or rub
		var r := RUB if _rubs else maxf(wide, 0.3)
		for i in 33:
			for q: float in [r - 0.05, r + 0.05]:
				var p := here + Vector2.from_angle(TAU * i / 32.0) * q
				mesh.surface_add_vertex(Vector3(p.x, Island.height(p.x, p.y) + 0.07, p.y))
	else:
		for i in line.size():
			var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			for side: float in [-wide, wide]:
				var p := line[i] + Vector2(-along.y, along.x) * side
				mesh.surface_add_vertex(Vector3(p.x, Island.height(p.x, p.y) + 0.07, p.y))
	mesh.surface_end()
