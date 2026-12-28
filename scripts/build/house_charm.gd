class_name HouseCharm
extends Node3D
## The charm for a whole house: hold, draw a rectangle on the ground, and let go. While she draws, the
## house stands there in light, with its door on the side where the way comes by. What goes where is
## in HousePlan. A house that stands is chosen with a click, and then its sides and its roof can be pulled,
## and all of it moved and turned (HouseShape).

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

const RAISE := 4                 # after the four sides
const MOVE := 5
const FAR := 60.0

var _mine: HouseShape            # the chosen one, as it stands now
var _was: HouseShape             # and as it was when she took hold of it
var _held := -1                  # a side, RAISE or MOVE
var _aimed := -1
var _pull := 0                   # how far it has been pulled
var _axis := []                  # [from, along, where along it she took hold]
var _grab := []                  # for moving: [round, down, its tile, how she looked, the point under it]
var _next: HouseShape            # where it would stand
var _no := ""
var _high := 1
var _handles: Array[MeshInstance3D] = []
var _glow: Array[StandardMaterial3D] = []
var _foot := MeshInstance3D.new()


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
	_foot.mesh = ImmediateMesh.new()
	_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foot.top_level = true
	_foot.material_override = _line.duplicate()
	_foot.material_override.albedo_color = Color(LIGHT, 0.9)
	add_child(_foot)
	for k in 5:
		var mi := MeshInstance3D.new()
		mi.mesh = _arrow()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.vertex_color_use_as_albedo = true
		mi.material_override = mat
		_glow.append(mat)
		_handles.append(mi)
		add_child(mi)
	build.edits.worked.connect(_looked_again)
	_choose(null)
	visible = false


func let_go() -> void:
	_set_down()
	_choose(null)
	_drop()


func _drop() -> void:
	_from = Vector2i.MAX
	_of = []
	visible = false


## Whether this key was meant for it.
func takes(event: InputEvent) -> bool:
	if _held >= 0:
		if event.is_action_released("place"):
			_set_down()
		elif event.is_action_pressed("remove") or event.is_action_pressed("undo"):
			_put_back()
		elif not event.is_action_pressed("rotate_build") and not event.is_action_pressed("redo"):
			return false
		return true
	if _mine != null and event.is_action_pressed("rotate_build"):
		_turn_round()
		return true
	if _mine != null and event.is_action_pressed("remove"):
		_choose(null)
		return true
	if _mine != null and event.is_action_pressed("copy_tool"):
		_take_down()
		return true
	if event.is_action_pressed("place") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _took():
		return true
	if event.is_action_pressed("rotate_build"):
		turn = (turn + 1) % 4
		return true
	if event.is_action_pressed("place"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and build.has_aim:
			_from = Blueprint.tile_of(build.aim_point)
		return true
	if event.is_action_pressed("remove") and _from != Vector2i.MAX:
		_drop()
		return true
	if event.is_action_released("place"):
		if _from != Vector2i.MAX and not _of.is_empty():
			_put_up()
		if _mine == null:
			_drop()
		return true
	return false


func _put_up() -> void:
	if _trouble != "":
		build.say(_trouble)
		return
	var changed := _clear_ground(_of[0], _of[2])
	for key: String in _all:
		changed.append(["piece", key, Edits.state_of("piece", key), _all[key].duplicate()])
		Structures.remove(key)
	Structures.restore_all(_all)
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
	_choose(HouseShape.of("tile|%d|%d|%d" % [r.position.x, _of[2], r.position.y]))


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
	if _mine != null:
		return _hold()
	if _from == Vector2i.MAX and _over():
		visible = false
		return "LMB  Choose this house, to pull it larger, raise it or move it   ·   Q  Put it away"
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
	y1 += HousePlan.S * (_high - 1)
	var top := y1 + StructureView.ROOF_PITCH * (r.size.y if along else r.size.x) * HousePlan.T / 2
	var m := HousePlan.middle(r)
	var c := [Vector3(lo.x, y0, lo.y), Vector3(hi.x, y0, lo.y), Vector3(hi.x, y0, hi.y), Vector3(lo.x, y0, hi.y)]
	var up := Vector3(0, HousePlan.S * _high, 0)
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
	_bars(_edge.mesh, lines)


## Thin bars, to be seen from afar.
static func _bars(edge: ImmediateMesh, lines: Array) -> void:
	edge.clear_surfaces()
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Array in lines:
		var way: Vector3 = (l[1] - l[0]).normalized()
		var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * 0.025
		var v := way.cross(u).normalized() * 0.025
		for q: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			for p: Vector3 in [l[0] + q[0], l[1] + q[0], l[1] + q[1], l[0] + q[0], l[1] + q[1], l[0] + q[1]]:
				edge.surface_add_vertex(p)
	edge.surface_end()


# ---- one that stands already ----

## Whether she looks at a house.
func _over() -> bool:
	return build.has_aim and _aimed_key() != "" and HouseShape.any(_aimed_key())


func _aimed_key() -> String:
	var it: String = build.aimed_object
	if it.begins_with("piece|"):
		return it.trim_prefix("piece|")
	if it.begins_with("decor|"):
		var t := Blueprint.tile_of(build.aim_point)
		return "tile|%d|0|%d" % [t.x, t.y]
	return ""


## Takes hold of what she points at: a handle, the house itself, or another house.
func _took() -> bool:
	if _mine != null:
		if _aimed >= 0:
			_take_hold(_aimed)
			return true
		if build.has_aim and _mine.pieces.has(_aimed_key()):
			_take_hold(MOVE)
			return true
		_choose(null)
	if not _over():
		return false
	_choose(HouseShape.of(_aimed_key()))
	if _mine == null:
		build.say(HouseShape.why)
	return true


func _choose(shape: HouseShape) -> void:
	_mine = shape
	_next = null
	_high = 1
	_held = -1
	_aimed = -1
	_foot.visible = shape != null
	for mi: MeshInstance3D in _handles:
		mi.visible = shape != null
	if shape != null:
		_drop()
		visible = true
		_shape.visible = false
		_edge.visible = false
		_outline()
	else:
		_shape.visible = true
		_edge.visible = true


func _afresh() -> HouseShape:
	var m := _mine.rect.get_center()
	return HouseShape.of("tile|%d|%d|%d" % [m.x, _mine.low, m.y])


## After an undo it may be another one that stands there, or none.
func _looked_again(_changed: Array, _first: int) -> void:
	if _mine != null and _held < 0:
		_choose(_afresh())


func _outline() -> void:
	var lo := Vector2(_mine.rect.position) * HousePlan.T - Vector2(0.3, 0.3)
	var hi := Vector2(_mine.rect.end) * HousePlan.T + Vector2(0.3, 0.3)
	var y := _mine.low * HousePlan.S + 0.06
	var c := [Vector3(lo.x, y, lo.y), Vector3(hi.x, y, lo.y), Vector3(hi.x, y, hi.y), Vector3(lo.x, y, hi.y)]
	var lines := []
	for k in 4:
		lines.append([c[k], c[(k + 1) % 4]])
		lines.append([c[k], c[k] + Vector3(0, 0.7, 0)])
	_bars(_foot.mesh, lines)


## Where a handle is, and which way it pulls.
func _handle(k: int) -> Array:
	var m := HousePlan.middle(_mine.rect)
	var half := Vector2(_mine.rect.size) * HousePlan.T * 0.5
	if k < 4:
		var way := Vector2(HousePlan.SIDES[k])
		var p := m + way * (half + Vector2(1.1, 1.1))
		return [Vector3(p.x, maxf(_mine.low * HousePlan.S, SkyIslands.ground(p.x, p.y)) + 1.0, p.y), Vector3(way.x, 0, way.y)]
	var eye: Vector3 = build.camera.global_position
	var to := Vector2(eye.x, eye.z) - m
	var side := (Vector2(signf(to.x), 0) if absf(to.x) / half.x > absf(to.y) / half.y else Vector2(0, signf(to.y)))
	var at := m + side * (half + Vector2(0.7, 0.7))
	return [Vector3(at.x, _mine.top * HousePlan.S + 0.3, at.y), Vector3.UP]


func _take_hold(k: int) -> void:
	_was = _mine
	_held = k
	_pull = 0
	_no = ""
	var cam: Camera3D = build.camera
	build.raising.pieces.hold(_mine.pieces.keys())
	if k == MOVE:
		var p: Vector3 = build.aim_point - cam.global_position
		var far := maxf(Vector2(p.x, p.z).length(), 2.0)
		var down := atan2(maxf(cam.global_position.y - _mine.low * HousePlan.S, 1.0), far)
		_grab = [_look().y, down, _mine.rect.position]
		_grab.append(_ground_point())
	else:
		var h := _handle(k)
		_axis = [h[0], h[1], 0.0]
		_axis[2] = _along(0.0)


## How she looks: [down, round].
func _look() -> Vector2:
	var d: Vector3 = -build.camera.global_basis.z
	return Vector2(-asin(clampf(d.y, -1, 1)), atan2(d.x, d.z))


## Where along the handle's way she points.
func _along(otherwise: float) -> float:
	var d: Vector3 = -build.camera.global_basis.z
	var w: Vector3 = _axis[0] - build.camera.global_position
	var a: Vector3 = _axis[1]
	var b := a.dot(d)
	if 1.0 - b * b < 0.01:
		return otherwise
	var s := (b * d.dot(w) - a.dot(w)) / (1.0 - b * b)
	return s if d.dot(w) + b * s > 0.0 else otherwise


## The point under what she took hold of, as she turns and walks.
func _ground_point() -> Vector2:
	var look := _look()
	if _grab.size() == 3:
		_grab.append(look.x)
	var down := clampf(_grab[1] + look.x - _grab[3], 0.06, 1.4)
	var eye: Vector3 = build.camera.global_position
	var far := minf(maxf(eye.y - _was.low * HousePlan.S, 1.0) / tan(down), FAR)
	return Vector2(eye.x + sin(look.y) * far, eye.z + cos(look.y) * far)


func _hold() -> String:
	var m := HousePlan.middle(_mine.rect)
	var her: Vector3 = build.player.global_position
	if m.distance_to(Vector2(her.x, her.z)) > FAR:
		_choose(null)
		return ""
	if _held >= 0:
		_follow()
	else:
		_point()
	_show_handles()
	var size := "%d by %d m, %s" % [_mine.rect.size.x * int(HousePlan.T), _mine.rect.size.y * int(HousePlan.T), "%d floors" % (_mine.top - _mine.low) if _mine.top - _mine.low > 1 else "one floor"]
	if _held >= 0:
		return _no if _no != "" else "%s   ·   Let go to keep it   ·   RMB  Put it back" % size
	if _aimed == RAISE:
		return "LMB  Hold and pull up for another floor, or down to take one off"
	if _aimed >= 0:
		return "LMB  Hold and pull this side out or in"
	if build.has_aim and _mine.pieces.has(_aimed_key()):
		return "LMB  Hold to move the house   ·   R  Turn it   ·   X  Take it away   ·   RMB  Done"
	return "Pull an arrow, or hold the house itself to move it   ·   R  Turn it   ·   X  Take it away   ·   RMB  Done"


func _point() -> void:
	_aimed = -1
	var cam: Camera3D = build.camera
	var best := INF
	var wall := cam.global_position.distance_to(build.aim_point) if build.has_aim else INF
	for k in 5:
		var p: Vector3 = _handle(k)[0]
		var far := cam.global_position.distance_to(p)
		var off := (-cam.global_basis.z).angle_to(p - cam.global_position)
		if off < minf(best, minf(0.075, 0.9 / far) * (0.4 if far > wall + 0.6 else 1.0)):     # less so behind the house
			best = off
			_aimed = k


func _show_handles() -> void:
	for k in 5:
		var h := _handle(k)
		var far: float = build.camera.global_position.distance_to(h[0])
		var up: Vector3 = Vector3.UP if k < 4 else (build.camera.global_basis.z * Vector3(1, 0, 1)).normalized()
		var eye: Vector3 = (h[0] - build.camera.global_position).normalized()
		if k < 4 and absf(eye.dot(h[1])) > 0.8:                 # end on, it would only be a dot
			h[1] = (h[1] + Vector3.UP * 0.7).normalized()
		var on := k == _held or _held < 0 and k == _aimed
		_handles[k].visible = _held < 0 or k == _held
		_handles[k].global_transform = Transform3D(Basis.looking_at(h[1], up), h[0]).scaled_local(Vector3.ONE * clampf(far * 0.055, 0.6, 1.8) * (1.25 if on else 1.0))
		_glow[k].albedo_color = ROSE if on and _no != "" else Color.WHITE if on else Color(LIGHT, 0.8)


## As she pulls, the house follows, a tile at a time.
func _follow() -> void:
	var next: HouseShape = null
	if _held == MOVE:
		var to: Vector2 = Vector2(_grab[2]) + (_ground_point() - _grab[4]) / HousePlan.T
		var off := (to - Vector2(_next.rect.position if _next != null else _was.rect.position)).abs()
		if maxf(off.x, off.y) >= 0.6:
			_next = _was.moved(Vector2i(to.round()), 0)
			_no = _next.check(_was, _was)
			_trouble = _no
			_of = [_next.rect, 0, _next.low, Vector2.ZERO]
			_all = _next.pieces
			_high = _next.top - _next.low
			_draw()
			_shape.visible = true
			_edge.visible = true
		return
	else:
		var step := HousePlan.T if _held < 4 else HousePlan.S
		var by: float = (_along(_axis[2] + _pull * step) - _axis[2]) / step
		if absf(by - _pull) < 0.6:
			return
		_pull = roundi(by)
		next = _was.pulled(_held, _pull) if _held < 4 else _was.raised(_pull)
	_no = next.check(_mine, _was)
	if _no == "":
		_become(next)


func _become(next: HouseShape) -> void:
	HouseShape.put(_mine.to(next))
	_mine = next
	_outline()
	var her: Vector3 = build.player.global_position            # not under its floor
	var floor_at := next.low * HousePlan.S + 0.05
	if Rect2(next.rect).has_point(Vector2(her.x, her.z) / HousePlan.T) and her.y < floor_at and her.y > floor_at - 3.0:
		build.player.global_position.y = floor_at


func _put_back() -> void:
	HouseShape.put(_mine.to(_was))
	build.raising.pieces.let_rest()
	_choose(_was)


func _set_down() -> void:
	if _held < 0:
		return
	if _next != null:
		if _no != "":
			build.say(_no)
		else:
			_become(_next)
	_held = -1
	_no = ""
	_keep()
	_choose(_afresh())


func _keep() -> void:
	build.raising.pieces.let_rest()
	var changed := _was.to(_mine)
	if changed.is_empty():
		return
	changed.append_array(_clear_ground(_mine.rect, _mine.low))
	build.edits.note(changed, false)
	StoryState.set_flag("knack:pull")
	build._cast("place", LIGHT)


func _turn_round() -> void:
	var size := _mine.rect.size
	var next := _mine.moved(_mine.rect.position + (size - Vector2i(size.y, size.x)) / 2, 1)
	var no := next.check(_mine, _mine)
	if no != "":
		build.say(no)
		return
	_was = _mine
	build.raising.pieces.hold(_mine.pieces.keys())
	_become(next)
	_keep()
	_choose(_afresh())


## The whole house goes, with what stands in it, but for a wall that a neighbour leans on.
func _take_down() -> void:
	var keys := []
	for key: String in _mine.pieces:
		if build._carries_machine(key):
			build.say("Move the machines off it first")
			return
		if not _mine._shared(key):
			keys.append(["piece", key])
	var room := Rect2(_mine.rect).grow(0.1)
	for id: int in _mine.things:
		var at: Vector3 = _mine.things[id].pos
		if room.has_point(Vector2(at.x, at.z) / HousePlan.T):
			keys.append(["decor", id])
	_choose(null)
	build.edits.change(keys, func() -> void:
		for k: Array in keys:
			if k[0] == "piece":
				Structures.remove(k[1])
			else:
				Decor.remove(k[1]))
	build._cast("remove")
	build.say("The house is packed away. Z puts it back, with everything in it")


## An arrow along -Z, with a rim that is seen against the sky.
static func _arrow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in [[0.055, Color("6b4a2c")], [0.0, Color.WHITE]]:
		var g: float = one[0]
		st.set_color(one[1])
		var rings := [[0.42 + g, 0.0], [0.42 + g, 0.09 + g], [-0.06 + g, 0.09 + g], [-0.06 + g, 0.27 + g * 1.6], [-0.55 - g * 1.6, 0.0]]
		for i in rings.size() - 1:
			for k in 16:
				var a := TAU * k / 16
				var b := TAU * (k + 1) / 16
				var q := [[i, a], [i, b], [i + 1, b], [i + 1, a]].map(func(e: Array) -> Vector3: return Vector3(cos(e[1]) * rings[e[0]][1], sin(e[1]) * rings[e[0]][1], rings[e[0]][0]))
				for n: int in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[n])
	return st.commit()
