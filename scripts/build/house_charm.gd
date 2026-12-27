class_name HouseCharm
extends Node3D
## The charm for a whole house: hold, draw a rectangle on the ground, and let go. While she draws, the
## house stands there in light, with its door on the side where the way comes by. What goes where is
## in HousePlan.

const LIGHT := Color("ffe2a0")
const ROSE := Color("ff8f8f")

var build: Node3D
var turn := 0                    # quarter turns of the door from where it would be

var _from := Vector2i.MAX
var _of := []
var _all := {}
var _trouble := ""
var _shape := MeshInstance3D.new()
var _edge := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()
var _line := StandardMaterial3D.new()


func _ready() -> void:
	for mat: StandardMaterial3D in [_paint, _line]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mi: MeshInstance3D in [_shape, _edge]:
		mi.mesh = ImmediateMesh.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_shape.material_override = _paint
	_edge.material_override = _line
	visible = false


func let_go() -> void:
	_from = Vector2i.MAX
	_of = []
	visible = false


## Whether this key was meant for it.
func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("rotate_build"):
		turn = (turn + 1) % 4
		return true
	if event.is_action_pressed("place"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and build.has_aim:
			_from = Blueprint.tile_of(build.aim_point)
		return true
	if event.is_action_pressed("remove") and _from != Vector2i.MAX:
		let_go()
		return true
	if event.is_action_released("place"):
		if _from != Vector2i.MAX and not _of.is_empty():
			_put_up()
		let_go()
		return true
	return false


func _put_up() -> void:
	if _trouble != "":
		build.say(_trouble)
		return
	var changed := _clear_ground(_of[0], _of[2])
	Structures.restore_all(_all)
	for key: String in _all:
		changed.append(["piece", key, {}, Edits.state_of("piece", key)])
	var r: Rect2i = _of[0]
	var side: int = _of[1]
	var out := Vector3(HousePlan.SIDES[side].x, 0, HousePlan.SIDES[side].y)
	var by := HousePlan.threshold(r, _of[2], side, _of[3]) + out * 1.7 + out.cross(Vector3.UP) * 1.7
	by.y = SkyIslands.ground(by.x, by.z)
	var lamps := [[by, out, "garden_lamp"]]
	var long := r.size.x >= r.size.y                  # and one or two from the beams inside
	var n := r.size.x if long else r.size.y
	var m := HousePlan.middle(r)
	for i: int in [1, n - 1] if n > 3 else [n / 2]:
		var x := (r.position.x + i) * HousePlan.T if long else m.x
		var z := m.y if long else (r.position.y + i) * HousePlan.T
		lamps.append([Vector3(x, (_of[2] + 1) * HousePlan.S - 0.08, z), out, "pendant"])
	for one: Array in lamps:
		var lamp: int = Decor.place(one[2], one[0], atan2(one[1].x, one[1].z), -1, "")
		changed.append(["decor", lamp, {}, Edits.state_of("decor", lamp)])
	build.edits.note(changed)
	StoryState.set_flag("knack:house")
	build._cast("place", LIGHT)
	build.say("A house, %d by %d m. Z takes it back" % [r.size.x * int(HousePlan.T), r.size.y * int(HousePlan.T)])


## Takes down what of the ground would come up through the floor.
func _clear_ground(r: Rect2i, l: int) -> Array:
	var before := {}
	var after := {}
	var y := l * HousePlan.S - 0.06
	for x in range(r.position.x * 4, r.end.x * 4 + 1):
		for z in range(r.position.y * 4, r.end.y * 4 + 1):
			var h := Island.height(x, z)
			if h > y + 0.02 and Shaping.why_not(Vector2(x, z)) in ["", "This is good level ground already"]:
				before[Vector2i(x, z)] = h
				after[Vector2i(x, z)] = y
	if after.is_empty():
		return []
	Shaping.put(get_tree(), after)
	return [["ground", 0, before, after]]


## Where the way to it comes from: her own gate, the lane close by, or else where she stands.
func _way(r: Rect2i) -> Vector2:
	var m := HousePlan.middle(r)
	if m.distance_to(Island.PEAK_SITES.home[0]) < float(Island.PEAK_SITES.home[1]):
		var gate := Welcome.gate()
		return Vector2(gate.x, gate.z)
	var best := Vector2(build.player.global_position.x, build.player.global_position.z)
	var near := 40.0
	for lane: Array in Island.LANES:
		var p := Geometry2D.get_closest_point_to_segment(m, lane[0], lane[1])
		if p.distance_to(m) < near:
			near = p.distance_to(m)
			best = p
	return best


func hint() -> String:
	if not build.has_aim:
		visible = _from != Vector2i.MAX
		return "LMB  Hold and drag out a house   ·   Q  Put it away"
	var here := Blueprint.tile_of(build.aim_point)
	var r := HousePlan.rect(here if _from == Vector2i.MAX else _from, here)
	var to := _way(r) if _of.is_empty() or _of[0] != r else Vector2(_of[3])
	var side := (HousePlan.side_to(r, to) + turn) % 4
	if _of.is_empty() or _of[0] != r or _of[1] != side:
		_of = [r, side, HousePlan.level(r), to]
		_all = HousePlan.pieces(r, _of[2], side, to)
		_trouble = HousePlan.trouble(r, _all)
		_draw()
	visible = true
	if _trouble != "":
		return _trouble
	if _from == Vector2i.MAX:
		return "LMB  Hold and drag out a house   ·   R  Door to another side   ·   Q  Put it away"
	return "Let go to build it: %d by %d m   ·   R  Door to another side   ·   RMB  Never mind" % [r.size.x * int(HousePlan.T), r.size.y * int(HousePlan.T)]


func _draw() -> void:
	var r: Rect2i = _of[0]
	var lo := Vector2(r.position) * HousePlan.T
	var hi := Vector2(r.end) * HousePlan.T
	var y0: float = _of[2] * HousePlan.S + 0.04
	var y1 := y0 + HousePlan.S
	var along := r.size.x >= r.size.y
	var top := y1 + StructureView.ROOF_PITCH * (r.size.y if along else r.size.x) * HousePlan.T / 2
	var m := HousePlan.middle(r)
	var c := [Vector3(lo.x, y0, lo.y), Vector3(hi.x, y0, lo.y), Vector3(hi.x, y0, hi.y), Vector3(lo.x, y0, hi.y)]
	var up := Vector3(0, HousePlan.S, 0)
	var ridge := [Vector3(lo.x, top, m.y), Vector3(hi.x, top, m.y)] if along else [Vector3(m.x, top, lo.y), Vector3(m.x, top, hi.y)]
	var tint := LIGHT if _trouble == "" else ROSE
	_paint.albedo_color = Color(tint, 0.20)
	_line.albedo_color = Color(tint, 0.95)
	var faces := []
	var lines := []
	for k in 4:
		var a: Vector3 = c[k]
		var b: Vector3 = c[(k + 1) % 4]
		faces.append([a, b, b + up, a + up])
		lines.append_array([[a, b], [a + up, b + up], [a, a + up]])
	var e: Array = c.map(func(p: Vector3) -> Vector3: return p + up)
	if along:
		faces.append_array([[e[0], e[1], ridge[1], ridge[0]], [e[3], e[2], ridge[1], ridge[0]]])
		lines.append_array([[e[0], ridge[0]], [e[3], ridge[0]], [e[1], ridge[1]], [e[2], ridge[1]], ridge])
	else:
		faces.append_array([[e[0], e[3], ridge[1], ridge[0]], [e[1], e[2], ridge[1], ridge[0]]])
		lines.append_array([[e[0], ridge[0]], [e[1], ridge[0]], [e[3], ridge[1]], [e[2], ridge[1]], ridge])
	for key: String in _all:                          # and where the door and the windows will be
		var type: String = _all[key].type
		if CottageKit.HOLES.has(type):
			var hole: Array = CottageKit.HOLES[type]
			var at := Structures.piece_transform(key, 0)
			var out := at.basis.z * (0.12 if _all[key].dir == 0 else -0.12)
			var q := [Vector3(-hole[0], hole[1], 0), Vector3(hole[0], hole[1], 0), Vector3(hole[0], hole[2], 0), Vector3(-hole[0], hole[2], 0)].map(func(p: Vector3) -> Vector3: return at * p + out)
			if type.begins_with("wall_door"):
				faces.append_array([q, q, q])
			for k in 4:
				lines.append([q[k], q[(k + 1) % 4]])
	var solid: ImmediateMesh = _shape.mesh
	solid.clear_surfaces()
	solid.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in faces:
		for k: int in [0, 1, 2, 0, 2, 3]:
			solid.surface_add_vertex(f[k])
	solid.surface_end()
	var edge: ImmediateMesh = _edge.mesh
	edge.clear_surfaces()
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Array in lines:                            # as thin bars, to be seen from afar
		var way: Vector3 = (l[1] - l[0]).normalized()
		var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * 0.025
		var v := way.cross(u).normalized() * 0.025
		for q: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			for p: Vector3 in [l[0] + q[0], l[1] + q[0], l[1] + q[1], l[0] + q[0], l[1] + q[1], l[0] + q[1]]:
				edge.surface_add_vertex(p)
	edge.surface_end()
