class_name TowerCharm
extends Node3D
## A round tower of her own: she presses where its middle is and pulls outward for how wide it is, and it stands
## with its door toward her, and a stair inside that winds up to the top. Drawn keeps it, and DrawnView builds it.

const LIGHT := Color("ffe2a0")
const ROSE := Color("ff8f8f")
const NARROW := 3.4
const WIDE := 5.0
const HIGHEST := 4
const STOREY := 3.3
const LOOKS := [["Warm stone, blue slates", TownStone.SANDS, TownStone.BLUES],
	["Grey stone, red tiles", [Color("a39d9a"), Color("aca5a0"), Color("98928f"), Color("b3aca6")], [Color("9a5442"), Color("a55e49"), Color("8c4a3b"), Color("ae6a52")]],
	["White stone, green slates", [Color("ddd6c8"), Color("d3cbbc"), Color("e4ddd0"), Color("cbc3b5")], [Color("5f7a62"), Color("6b876c"), Color("546d58"), Color("78937a")]]]

var build: Node3D
var floors := 2
var look := 0

var _middle := Vector2.INF
var _r := NARROW
var _ghost := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.mesh = ImmediateMesh.new()
	_ghost.material_override = _paint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)


## The tower as RoundTower builds it.
static func shape(line: Dictionary) -> RoundTower:
	var t := RoundTower.new()
	var n := int(line.floors)
	var r := float(line.r)
	var top := n * STOREY - 0.35
	t.front = float(line.front)
	t.outline = [[-3.0, r + 0.16], [0.0, r + 0.06], [top, r - 0.06 * n]]
	t.base = -3.0
	t.foot = -1.2
	t.room = r - 0.06 * n - 0.52
	t.well = t.room - 1.12
	t.floors = []
	var a := 40.0
	for k in n:
		t.floors.append(0.04 + k * STOREY)
		if k < n - 1:
			var turn := clampf(rad_to_deg(6.0 / (t.room - 0.5)), 100.0, 215.0)
			t.flights.append([a, a + turn])
			a += turn + 25.0
		if k > 0:
			t.windows.append([k * 40.0, k * STOREY + 1.15, 0.62, 1.15])
			t.rings.append([k * STOREY - 0.2, k * STOREY, 0.10])
		for side: float in [125.0, 235.0]:
			t.windows.append([side + k * 40.0, k * STOREY + 1.15, 0.62, 1.15])
	for one: Array in t.windows.duplicate():               # where the stair goes past, a window's only there from outside
		for k in t.flights.size():
			for turn: float in [0.0, 360.0]:
				var a_here := fposmod(one[0], 360.0) + turn
				if a_here > t.flights[k][0] - 14.0 and a_here < t.flights[k][1] + 14.0:
					var step := t._climb(k, a_here)
					if step > one[1] - 0.45 and step < one[1] + 1.9 and one in t.windows:
						t.windows.erase(one)
						t.blind.append(one)
	t.clear = 2.15
	t.doors = [[0.0, 0.62, 0.0, 1.85]]
	t.row = 0.40
	t.dyes = LOOKS[int(line.look)][1]
	t.rings.append([-0.3, 0.0, 0.14])
	t.rings.append([top - 0.22, top, 0.14])
	t.luck = 11 + int(absf(line.points[0][0]) * 7.0) % 50
	return t


## Why there can't be a tower round `middle`, or the ground it takes (Vector2i -> height) and how high it stands.
static func room_for(space: PhysicsDirectSpaceState3D, middle: Vector2, r: float, front: float) -> Dictionary:
	var level := Island.height(middle.x + sin(front) * (r + 0.6), middle.y + cos(front) * (r + 0.6))
	if Drawn.tower_at(middle, r + 0.2) >= 0:
		return {"no": "Another tower is standing there"}
	var ground := {}
	for x in range(ceili(middle.x - r - 3.5), floori(middle.x + r + 3.5) + 1):
		for z in range(ceili(middle.y - r - 3.5), floori(middle.y + r + 3.5) + 1):
			var at := Vector2(x, z)
			var far := at.distance_to(middle)
			if far > r + 3.5:
				continue
			var now := Island.height(x, z)
			var no := Drawn.why_not(at) if far < r + 1.5 else ""
			if no == "" and far < r + 1.5 and absf(now - level) > 2.6:
				no = "It's too steep for a tower. Level the ground with the Land Charm first"
			if no == "" and far < r + 1.0 and Shaping._stood_on(space, Vector2i(x, z)):
				no = "Something is standing there"
			if no != "":
				return {"no": no}
			var new := lerpf(level, now, smoothstep(r + 1.4, r + 3.5, far))
			if absf(new - now) > 0.01 and (far < r + 1.5 or Drawn.why_not(at) == "" and not Shaping._stood_on(space, Vector2i(x, z))):
				ground[Vector2i(x, z)] = snappedf(new, 0.01)
	return {"no": "", "level": snappedf(level, 0.01), "ground": ground}


## The tower she's pointing at, or -1.
func aimed() -> int:
	if not build.has_aim or not build.aimed_object.begins_with("piece|town"):
		return -1
	return Drawn.tower_at(Vector2(build.aim_point.x, build.aim_point.z), 0.8)


func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_material"):
		var id := aimed()
		if id >= 0 and _middle == Vector2.INF:
			var line: Dictionary = Drawn.lines[id].duplicate(true)
			line.look = (int(line.look) + 1) % LOOKS.size()
			_change(id, line)
		else:
			look = (look + 1) % LOOKS.size()
		return true
	if event.is_action_pressed("rotate_build"):
		var id := aimed()
		if id >= 0 and _middle == Vector2.INF:
			var line: Dictionary = Drawn.lines[id].duplicate(true)
			line.floors = int(line.floors) % HIGHEST + 1
			_change(id, line)
		else:
			floors = floors % HIGHEST + 1
		return true
	if event.is_action_pressed("remove"):
		if _middle != Vector2.INF:
			_middle = Vector2.INF
		elif aimed() >= 0:
			_take_down(aimed())
		return true
	if event.is_action_pressed("place"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not build.has_aim:
			return true
		var no := _here()
		if no != "":
			build.say(no)
			return true
		_middle = Vector2(build.aim_point.x, build.aim_point.z)
		_r = NARROW
		return true
	if event.is_action_released("place"):
		let_go()
		return true
	return event.is_action_released("remove")


func let_go() -> void:
	if _middle == Vector2.INF:
		return
	var at := _middle
	_middle = Vector2.INF
	raise(at, _r)


func _here() -> String:
	var p: Vector3 = build.aim_point
	if absf(p.y - Island.height(p.x, p.z)) > 1.3:
		return "Point it at the ground"
	return Drawn.why_not(Vector2(p.x, p.z))


func raise(at: Vector2, r: float) -> int:
	var eye: Vector3 = build.camera.global_position
	var front := snappedf(atan2(eye.x - at.x, eye.z - at.y), 0.01)
	var site := room_for(get_world_3d().direct_space_state, at, r, front)
	if site.no != "":
		build.say(site.no)
		return -1
	var before := {}
	var was := []
	for spot: Vector2i in site.ground:
		before[spot] = Island.height(spot.x, spot.y)
		was.append_array([spot.x, spot.y, snappedf(before[spot], 0.01)])
	Shaping.put(get_tree(), site.ground)
	var id := Drawn.new_id()
	Drawn.view.grow(id)
	Drawn.put(id, {"kind": "tower", "points": [[snappedf(at.x, 0.01), snappedf(at.y, 0.01)]], "round": false, "level": site.level, "was": was, "r": snappedf(r, 0.05), "floors": floors, "look": look, "front": front})
	build.edits.note([["line", id, {}, Edits.state_of("line", id)], ["ground", 0, before, site.ground]])
	StoryState.set_flag("knack:tower")
	build._cast("place", LIGHT)
	return id


func _change(id: int, line: Dictionary) -> void:
	var was := Edits.state_of("line", id)
	Drawn.put(id, line)
	build.edits.note([["line", id, was, Edits.state_of("line", id)]])
	build._cast("place", LIGHT)


func _take_down(id: int) -> void:
	var line := Edits.state_of("line", id)
	var full := {}
	var dry := {}
	for i in range(0, line.was.size() - 2, 3):
		var spot := Vector2i(int(line.was[i]), int(line.was[i + 1]))
		full[spot] = Island.height(spot.x, spot.y)
		dry[spot] = float(line.was[i + 2])
	Drawn.put(id, {})
	Shaping.put(get_tree(), dry)
	build.edits.note([["line", id, line, {}], ["ground", 0, full, dry]])
	build._cast("place", ROSE)


func hint() -> String:
	if _middle != Vector2.INF:
		return "Pull outward: %.1f m wide, %d floor%s. Let go to build it   ·   R  Floors   ·   RMB  Never mind" % [_r * 2.0, floors, "s" if floors > 1 else ""]
	if aimed() >= 0:
		return "R  More floors or fewer   ·   T  Another stone   ·   RMB  Take it down"
	if not build.has_aim:
		return "Point it at the ground   ·   Q  Put it away"
	var no := _here()
	if no != "":
		return no
	return "LMB  Hold and pull outward: a round tower, %d floor%s   ·   R  Floors   ·   T  %s" % [floors, "s" if floors > 1 else "", LOOKS[look][0]]


func _process(_delta: float) -> void:
	_ghost.visible = build.tool == build.TOWER and build.has_aim and aimed() < 0 or _middle != Vector2.INF
	if build.tool != build.TOWER:
		_middle = Vector2.INF
		_ghost.visible = false
		return
	if not _ghost.visible:
		return
	var here := Vector2(build.aim_point.x, build.aim_point.z)
	if _middle != Vector2.INF and build.has_aim:
		_r = clampf(here.distance_to(_middle), NARROW, WIDE)
	var at := here if _middle == Vector2.INF else _middle
	var r := NARROW if _middle == Vector2.INF else _r
	_paint.albedo_color = Color(LIGHT if _middle != Vector2.INF or _here() == "" else ROSE, 0.30)
	var low := Island.height(at.x, at.y)
	var top := low + floors * STOREY
	var mesh: ImmediateMesh = _ghost.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 32:
		var a := Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * r + Vector3(at.x, 0, at.y)
		var b := Vector3(cos(TAU * (k + 1) / 32.0), 0, sin(TAU * (k + 1) / 32.0)) * r + Vector3(at.x, 0, at.y)
		if _middle == Vector2.INF:                             # only a ring where it would stand
			top = low + 0.25
		else:
			for v: Vector3 in [a + Vector3(0, top, 0), b + Vector3(0, top, 0), Vector3(at.x, top + r * 1.5, at.y)]:
				mesh.surface_add_vertex(v)
		for v: Vector3 in [a + Vector3(0, low, 0), b + Vector3(0, low, 0), b + Vector3(0, top, 0), a + Vector3(0, low, 0), b + Vector3(0, top, 0), a + Vector3(0, top, 0)]:
			mesh.surface_add_vertex(v)
	mesh.surface_end()
