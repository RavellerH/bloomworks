class_name LaneView
extends Node3D
## Weavers' Lane as it stands (see WeaversLane): the low wall with everybody's stone in it, the paving, the string
## round what's kept for somebody, and the houses, which come together out of the air one at a time while she's there
## to see it. Then somebody walks up the lane to each, and there's one more window lit.

const MODELS := "res://assets/sites/%s.glb"
const FOLK := preload("res://scripts/town/townsfolk.gd")
const PART := 6.0                      # the paving is laid in lengths of this
const SEEN := 75.0                     # how near she has to be for a house to go up
const PIECES := 46
const RISES := 4.6                     # from a house's first piece to its last
const FLIES := 0.95
const WALL := [3.0, -4.4]              # where the low wall stands: how far up, how far off
const LATE := [22.2, 23.4, 21.6, 22.8, 21.2, 21.8, 23.9, 22.5, 23.1, 24.0]
## Who's at home there: one of them old, or a child ("o", "c"), or neither.
const PEOPLE := ["aac", "o", "aa", "a", "ac", "o", "a", "a", "a", ""]
const CLOTHS := [Color("ff9cc4"), Color("fff4e0"), Color("8dc8e8"), Color("f2c46a"), Color("c9b6ff"), Color("9fd0b0"), Color("f0a08a")]

var main: Node
var arcane := Arcane.new()
var _wall: Node3D
var _spare: Array[Node3D] = []         # the four stones in the grass
var _hers: Node3D
var _paving: Array[Node3D] = []
var _plots := {}
var _houses := {}                      # n -> its Node3D
var _panes := {}                       # n -> [MeshInstance3D, ...]
var _lines := {}
var _things: Array[Node3D] = []
var _spots: Array = []
var _folk := {}
var _rise := {}                        # the house that's going up: n, t, parts
var _mown := false
var _wait := 1.2
var _rest := 0.0
var _turn := 0
var _laying := 0.0
static var _glass: ShaderMaterial


func _ready() -> void:
	add_child(arcane)
	arcane.player = main.player
	StoryState.changed.connect(_show)
	_show()


# ---- what stands ----

func _show() -> void:
	var asked := WeaversLane.asked()
	if asked and _wall == null:
		_low_wall()
	elif not asked and _wall:
		_forget()
	if not asked:
		return
	var mark := WeaversLane.mark()
	for k in _spare.size():
		_spare[k].visible = mark < 0
		_spare[k].get_child(-1).collision_layer = 2 if mark < 0 else 0
	if mark >= 0 and _hers == null:
		_hers = _stone(mark, _gap())
	if mark >= 0 and _paving.is_empty():
		_pave()
		for n in WeaversLane.PLOTS.size():
			_plots[n] = _stand("plot", WeaversLane.plot(n))
			_lie(_plots[n], 2.4, 2.7)
			_touch(_plots[n], "plot%d" % n, Vector3(0.3, 1.0, 0.3), Vector3(0, 0.3, 2.7))
		_mown = false
		_wait = minf(_wait, 0.4)
	for n in WeaversLane.PLOTS.size() + 1:
		if WeaversLane.stands(n) and not _houses.has(n) and _rise.get("n", -1) != n:
			_build(n)


func _forget() -> void:
	for node: Node in get_children():
		if node != arcane:
			node.queue_free()
	_wall = null
	_hers = null
	_rise = {}
	for some: Variant in [_spare, _paving, _plots, _houses, _panes, _lines, _things, _spots, _folk]:
		some.clear()


func _stand(name: String, at: Transform3D, parent: Node3D = self) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), at, 1, true)
	parent.add_child(node)
	return node


## The string follows the ground: the plot is tilted to lie on it.
func _lie(node: Node3D, w: float, d: float) -> void:
	var h := func(x: float, z: float) -> Vector3:
		var p := node.transform * Vector3(x, 0, z)
		return Vector3(p.x, Island.height(p.x, p.z), p.z)
	var a: Vector3 = h.call(-w, -d)
	var b: Vector3 = h.call(w, -d)
	var c: Vector3 = h.call(-w, d)
	var e: Vector3 = h.call(w, d)
	var x := (b + e - a - c).normalized()
	var up := (c + e - a - b).cross(x).normalized()
	node.transform = Transform3D(Basis(x, up, x.cross(up)), (a + b + c + e) * 0.25)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pegs := [Vector3(-w, 0.44, -d), Vector3(w, 0.44, -d), Vector3(w, 0.44, d), Vector3(-w, 0.44, d)]
	for k in 4:
		TownKit.tube(st, pegs[k], (pegs[k] + pegs[(k + 1) % 4]) * 0.5 - Vector3(0, 0.05, 0), 0.012, 0.012, Color("fff4e0"), 4)
		TownKit.tube(st, (pegs[k] + pegs[(k + 1) % 4]) * 0.5 - Vector3(0, 0.05, 0), pegs[(k + 1) % 4], 0.012, 0.012, Color("fff4e0"), 4)
	var string := MeshInstance3D.new()
	string.mesh = st.commit()
	string.material_override = Palette.vertex_paint()
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(string)


func _touch(node: Node3D, what: String, size: Vector3, at: Vector3, layer := 2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("story", "lane:" + what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	node.add_child(body)
	return body


func _solid(node: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	node.add_child(body)


# ---- the stones ----

func _low_wall() -> void:
	var p := WeaversLane.at(WALL[0], WALL[1])
	var y := INF
	for x: float in [-2.0, 0.0, 2.0]:
		var q := WeaversLane.at(WALL[0] + x, WALL[1] + 0.3)
		y = minf(y, Island.height(q.x, q.y))
	_wall = _stand("stone_wall", Transform3D(WeaversLane.plot(0).basis, Vector3(p.x, y + 0.02, p.y)))
	for k in WeaversLane.STONES.size():
		var at := Vector3((k % 7 - 3) * 0.56, 0.24 + 0.40 * (k / 7), 0.0)
		if k != 6:
			var cut := Label3D.new()
			cut.text = WeaversLane.STONES[k][0]
			cut.font = UiKit.heading_font()
			cut.font_size = 64
			cut.pixel_size = 0.0032
			cut.outline_size = 0
			cut.modulate = Color("6b5f86")
			cut.position = at + Vector3(0, 0, 0.238)
			cut.visibility_range_end = 30.0
			_wall.add_child(cut)
		_touch(_wall, "stone%d" % k, Vector3(0.52, 0.38, 0.5), at, 3)
	for k in WeaversLane.MARKS.size():
		var q := WeaversLane.at(WALL[0] - 1.35 + k * 0.9, WALL[1] + 1.45)
		var one := _stone(k, Transform3D(Basis(Vector3.UP, WeaversLane.plot(0).basis.get_euler().y + (k - 1.5) * 0.16) * Basis(Vector3.RIGHT, -0.5), Vector3(q.x, Island.height(q.x, q.y) + 0.20, q.y)))
		_touch(one, "take%d" % k, Vector3(0.66, 0.6, 0.6), Vector3.ZERO)
		_spare.append(one)


## The hole in the wall, for hers.
func _gap() -> Transform3D:
	return _wall.transform * Transform3D(Basis(), Vector3(3 * 0.56, 0.24, 0))


func _stone(mark: int, at: Transform3D) -> Node3D:
	var node := _stand("stone_hers", at)
	var gold := Color("e0a84a")
	var bits: Array = []
	match WeaversLane.MARKS[mark][0]:
		"moon":
			for j in 9:
				var a := 0.75 + j * 0.6
				bits.append([Vector2(-cos(a), sin(a)) * 0.085, 0.026 * (1.2 - absf(j - 4) * 0.17)])
		"flower":
			bits.append([Vector2.ZERO, 0.036])
			for j in 5:
				bits.append([Vector2.from_angle(PI / 2.0 + j * TAU / 5.0) * 0.072, 0.036])
		"heart":
			for j in 15:
				var a := j * TAU / 15.0
				bits.append([Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * 0.0065, 0.017])
		"paw":
			bits.append([Vector2(0, -0.035), 0.052])
			for j in 4:
				bits.append([Vector2.from_angle(PI / 2.0 + (j - 1.5) * 0.55) * 0.10 - Vector2(0, 0.02), 0.026])
	for bit: Array in bits:
		var dot := MeshInstance3D.new()
		dot.mesh = SphereMesh.new()
		dot.mesh.radius = bit[1]
		dot.mesh.height = bit[1] * 2.0
		dot.mesh.radial_segments = 10
		dot.mesh.rings = 5
		dot.scale.z = 0.45
		dot.position = Vector3(bit[0].x, bit[0].y, 0.232)
		dot.material_override = Palette.toon(gold)
		node.add_child(dot)
	return node


func use(what: String) -> void:
	if what.begins_with("take") and WeaversLane.asked() and not WeaversLane.begun():
		_lay(int(what.trim_prefix("take")))
	elif what == "tub":
		_houses[WeaversLane.BATH].use(what)
	elif what.begins_with("home"):
		var n := int(what.trim_prefix("home"))
		Sound.at("tap", WeaversLane.step(n) + Vector3.UP, -4.0)
		_turn += 1
		main.build.say("“%s”" % WeaversLane.knock(n, _turn) if WeaversLane.HOMES[n][0] != "" else WeaversLane.knock(n, _turn))


## Into the gap with it, and the light runs from there up the hill.
func _lay(k: int) -> void:
	var one := _spare[k]
	one.get_child(-1).collision_layer = 0
	var home := _gap()
	arcane.open(_wall.position, 1.6, 0.0, 0.0, 1.5)
	Sound.at("spell", one.position, -8.0)
	var tw := create_tween()
	tw.tween_property(one, "position", one.position + Vector3(0, 0.9, 0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(one, "basis", home.basis, 0.6)
	tw.tween_property(one, "position", home.origin + home.basis.z * 0.5, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(one, "position", home.origin, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Sound.at("stone", home.origin, -3.0)
		_laying = 0.01
		StoryState.set_flag("lane:mark:%d" % k)
		main.build.say("It fits. Something under the grass has been waiting for that"))


# ---- the paving ----

func _pave() -> void:
	var stone := Motifs.material("cobble", Color("cdbfae"), Color("f4e6dc"), 3)
	var kerb := Palette.toon(Color("b7afc6"))
	var many := int(ceil((WeaversLane.long() - WeaversLane.ROUND + 0.35) / PART))
	for k in many:
		var top := SurfaceTool.new()
		var edge := SurfaceTool.new()
		top.begin(Mesh.PRIMITIVE_TRIANGLES)
		edge.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := k * PART
		var b := minf(a + PART, WeaversLane.long() - WeaversLane.ROUND + 0.35)
		for i in int(ceil(b - a)):
			var s := a + i
			var e := minf(s + 1.0, b)
			if WeaversLane.crossed((s + e) * 0.5):
				for end: Array in [[s, 1.0], [e, -1.0]]:
					if WeaversLane.crossed(end[0] - end[1] * 0.5):
						continue
					var l := WeaversLane.paved(end[0], -WeaversLane.HALF * end[1])
					var r := WeaversLane.paved(end[0], WeaversLane.HALF * end[1])
					_quad(edge, [l, r, r - Vector3(0, 1.6, 0), l - Vector3(0, 1.6, 0)])
				continue
			_quad(top, [WeaversLane.paved(s, -WeaversLane.HALF), WeaversLane.paved(e, -WeaversLane.HALF), WeaversLane.paved(e, WeaversLane.HALF), WeaversLane.paved(s, WeaversLane.HALF)])
			for side: float in [-1.0, 1.0]:
				var inner := side * WeaversLane.HALF
				var outer := side * (WeaversLane.HALF + 0.24)
				var lift := Vector3(0, 0.05, 0)
				var ring := [WeaversLane.paved(s + 0.03, inner) + lift, WeaversLane.paved(e - 0.03, inner) + lift, WeaversLane.paved(e - 0.03, outer) + lift, WeaversLane.paved(s + 0.03, outer) + lift]
				if side < 0.0:
					ring.reverse()
				_quad(edge, ring)
				_quad(edge, [ring[3], ring[2], ring[2] - Vector3(0, 1.6, 0), ring[3] - Vector3(0, 1.6, 0)] if side > 0.0 else [ring[1], ring[0], ring[0] - Vector3(0, 1.6, 0), ring[1] - Vector3(0, 1.6, 0)])
				_quad(edge, [ring[1], ring[0], ring[0] - Vector3(0, 0.1, 0), ring[1] - Vector3(0, 0.1, 0)] if side > 0.0 else [ring[3], ring[2], ring[2] - Vector3(0, 0.1, 0), ring[3] - Vector3(0, 0.1, 0)])
		_length(top, stone, edge, kerb)
	var top := SurfaceTool.new()
	var edge := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := WeaversLane.high(WeaversLane.long()) + 0.012
	var mid := Vector3(WeaversLane.TOP.x, y, WeaversLane.TOP.y)
	for k in 40:
		var u := Vector3(cos(k * TAU / 40.0), 0, sin(k * TAU / 40.0))
		var v := Vector3(cos((k + 1) * TAU / 40.0), 0, sin((k + 1) * TAU / 40.0))
		var r := WeaversLane.ROUND
		for c: Vector3 in [mid, mid + u * r, mid + v * r]:
			top.set_normal(Vector3.UP)
			top.set_uv(Vector2(c.x, c.z) * 0.5)
			top.add_vertex(c)
		var lift := Vector3(0, 0.03, 0)
		_quad(edge, [mid + v * r + lift, mid + u * r + lift, mid + u * (r + 0.26) + lift, mid + v * (r + 0.26) + lift])
		_quad(edge, [mid + v * (r + 0.26) + lift, mid + u * (r + 0.26) + lift, mid + u * (r + 0.26) - Vector3(0, 3.0, 0), mid + v * (r + 0.26) - Vector3(0, 3.0, 0)])
	_length(top, stone, edge, kerb)
	_furnish_top()


func _length(top: SurfaceTool, stone: Material, edge: SurfaceTool, kerb: Material) -> void:
	top.generate_tangents()
	var mi := MeshInstance3D.new()
	var mesh := top.commit()
	edge.commit(mesh)
	mesh.surface_set_material(0, stone)
	mesh.surface_set_material(1, kerb)
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	mi.add_child(body)
	add_child(mi)
	_paving.append(mi)


## Clockwise, looked at from outside.
func _quad(st: SurfaceTool, c: Array) -> void:
	var n: Vector3 = (c[2] - c[0]).cross(c[1] - c[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(Vector2(c[i].x, c[i].z) * 0.5 if absf(n.y) > 0.5 else Vector2(c[i].x + c[i].z, c[i].y) * 0.5)
		st.add_vertex(c[i])


## The well, a bench, and the place to play: they come with the houses.
func _furnish_top() -> void:
	var mid := Vector3(WeaversLane.TOP.x, WeaversLane.high(99.0) + 0.012, WeaversLane.TOP.y)
	var turn := WeaversLane.plot(0).basis
	var well := _stand("lane_well", Transform3D(turn, mid + turn * Vector3(1.6, 0, -2.4)))
	_solid(well, Vector3(2.0, 1.0, 2.0), Vector3(0, 0.5, 0))
	well.set_meta("from", 3)
	for spot: Array in [["rope_swing", Vector3(3.4, 0, -8.6), 0.4, 5], ["snail_slide", Vector3(-0.8, 0, -10.4), 0.9, 5], ["hopscotch", Vector3(-2.2, 0.03, 0.9), 1.57, 1]]:
		var p: Vector3 = mid + turn * spot[1]
		if spot[0] != "hopscotch":
			p.y = Island.height(p.x, p.z)
		var thing := _stand(spot[0], Transform3D(turn * Basis(Vector3.UP, spot[2]), p))
		thing.set_meta("from", spot[3])
		if spot[0] == "snail_slide":
			_solid(thing, Vector3(1.1, 1.8, 3.6), Vector3(0, 0.9, 0.2))
		_things.append(thing)
	for spot: Array in [["bench", Vector3(0.6, 0, 3.9), PI, 0], ["garden_lamp", Vector3(-1.4, 0, 4.2), 0.0, 0], ["garden_lamp", Vector3(-1.4, 0, -4.2), 0.0, 0]]:
		var thing := DecorView.build_item(spot[0])
		thing.transform = Transform3D(turn * Basis(Vector3.UP, spot[2]), mid + turn * spot[1])
		add_child(thing)
		thing.set_meta("from", spot[3])
		if spot[0] == "bench":
			var seat := StaticBody3D.new()
			seat.set_meta("seat", [Vector3.ZERO, 0.0, Decor.ITEMS.bench.seat])
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Decor.ITEMS.bench.size
			shape.position.y = 0.44
			seat.add_child(shape)
			thing.add_child(seat)
		_things.append(thing)
	_things.append(well)
	for spot: Array in [[7.5, 1], [17.5, 3], [28.0, 7]]:       # what falls out of the windows
		var light := OmniLight3D.new()
		light.position = WeaversLane.paved(spot[0]) + Vector3(0, 3.1, 0)
		light.light_color = MayorDesk.GLASS[maxi(MayorDesk.chosen("lamps"), 0)]
		light.omni_range = 9.5
		light.light_energy = 1.5
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		light.set_meta("energy", 1.5)
		light.set_meta("flicker", false)
		light.set_meta("street", true)
		light.set_meta("from", spot[1])
		light.add_to_group("decor_light")
		var holder := Node3D.new()
		holder.set_meta("from", spot[1])
		add_child(holder)
		holder.add_child(light)
		_things.append(holder)
	_set_out()


func _set_out() -> void:
	var many := WeaversLane.many()
	for thing in _things:
		var on: bool = many >= thing.get_meta("from")
		thing.visible = on
		thing.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Nothing grows through the paving, or in anybody's kitchen.
func _mow() -> void:
	_mown = true
	var boxes: Array = []
	for n in WeaversLane.PLOTS.size():
		if _houses.has(n):
			boxes.append([WeaversLane.plot(n).affine_inverse(), 2.9, 3.6])
	if _houses.has(WeaversLane.BATH):
		boxes.append([WeaversLane.plot(WeaversLane.BATH).affine_inverse(), 4.6, 3.9])
	var d := WeaversLane.along()
	var middle := WeaversLane.at(WeaversLane.long() * 0.5)
	boxes.append([_wall.transform.affine_inverse(), 2.3, 1.2])
	boxes.append([Transform3D(Basis(Vector3.UP, -atan2(d.y, d.x)), Vector3(middle.x, 0, middle.y)).affine_inverse(), WeaversLane.long() * 0.5 + 0.4, WeaversLane.HALF + 0.5])
	var ends := [WeaversLane.FOOT, WeaversLane.TOP]
	var box := Rect2(ends[0], Vector2.ZERO).expand(ends[1]).grow(12.0)
	for stand: MultiMeshInstance3D in get_tree().get_nodes_in_group("growing"):
		var bounds := stand.global_transform * stand.get_aabb()
		if not box.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
			continue
		var hidden: Dictionary = stand.get_meta("hidden", {})
		for i in stand.multimesh.instance_count:
			if hidden.has(i):
				continue
			var t := stand.multimesh.get_instance_transform(i)
			var gone := Vector2(t.origin.x, t.origin.z).distance_to(WeaversLane.TOP) < WeaversLane.ROUND + 0.5
			for b: Array in boxes:
				var p: Vector3 = b[0] * t.origin
				gone = gone or (absf(p.x) < b[1] and absf(p.z) < b[2])
			if gone:
				hidden[i] = t
				stand.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
		stand.set_meta("hidden", hidden)


# ---- the houses ----

## Whether she has built something there herself: then nobody touches it, and the plot waits.
static func taken(n: int) -> bool:
	var back := WeaversLane.plot(n).affine_inverse()
	var half := Vector2(4.4, 3.6) if n == WeaversLane.BATH else Vector2(2.7, 3.4)
	var on := func(p: Vector3, more: float) -> bool:
		var q := back * p
		return absf(q.x) < half.x + more and absf(q.z) < half.y + more
	for cell: Vector2i in Factory.machines:
		if on.call(Factory.cell_to_world(cell), 1.0):
			return true
	for thing: Dictionary in Decor.items.values():
		if on.call(thing.pos, 0.3):
			return true
	for key: String in Structures.pieces:
		if on.call(Structures.piece_transform(key, 0).origin, 1.4):
			return true
	return false


func _build(n: int) -> void:
	var at := WeaversLane.plot(n)
	if n == WeaversLane.BATH:
		var bath := BathHouse.new()
		bath.main = main
		bath.transform = at
		add_child(bath)
		_houses[n] = bath
		_mown = false
		return
	var house := _stand("row_%d" % n, at)
	_houses[n] = house
	_solid(house, Vector3(5.3, 9.0, 6.0), Vector3(0, 3.0, 0))
	_solid(house, Vector3(5.3, 2.8, 0.5), Vector3(0, 4.1, 3.1))
	var side := 1.0 if n % 2 == 0 else -1.0
	_solid(house, Vector3(1.6, 2.6, 0.9), Vector3(side * 1.45, -1.12, 3.4))
	_touch(house, "home%d" % n, Vector3(1.1, 2.2, 0.3), Vector3(side * 1.45, 1.25, 3.1), 3)
	_panes[n] = []
	for mi: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if mi.name in ["Glass", "Glow"]:
			mi.material_override = _pane()
			mi.set_instance_shader_parameter("lamp", 1.0 if mi.name == "Glow" else 0.0)
			_panes[n].append(mi)
	if _plots.has(n):
		_plots[n].visible = false
		for body: StaticBody3D in _plots[n].find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 0
	if n == 0:
		_window_thing(house)
	for pair: Array in [[1, 2], [3, 4], [5, 6], [7, 8]]:
		if n in pair and _houses.has(pair[0]) and _houses.has(pair[1]) and not _lines.has(pair[0]):
			_lines[pair[0]] = _washing(pair[0], pair[1])
	_spots.append([WeaversLane.step(n), Vector3(1, 0, 0), "idle"])
	_spots.append([WeaversLane.paved(WeaversLane.PLOTS[n][0] - 0.9, 0.9 * WeaversLane.PLOTS[n][1]), Vector3(0, 0, 1), "talk"])
	_set_out()
	_mown = false
	_light()


## What stands in the first window is what Isolde was told (MayorDesk, "house"); a lamp, if she never asked.
func _window_thing(house: Node3D) -> void:
	var thing := Node3D.new()
	thing.position = Vector3(-0.95, 1.02, 3.20)
	house.add_child(thing)
	match maxi(MayorDesk.chosen("house"), 0):
		0:
			thing.add_child(Palette.cyl(0.10, 0.12, 0.05, Color("c9a24e"), Vector3(0, 0.03, 0)))
			thing.add_child(Palette.cyl(0.055, 0.075, 0.24, Color("ffd98a"), Vector3(0, 0.18, 0), true))
			thing.add_child(Palette.cyl(0.02, 0.09, 0.07, Color("c9a24e"), Vector3(0, 0.33, 0)))
		1:
			thing.add_child(Palette.cyl(0.10, 0.14, 0.18, Color("5fa8a0"), Vector3(0, 0.10, 0)))
			thing.add_child(Palette.cyl(0.03, 0.10, 0.06, Color("5fa8a0"), Vector3(0, 0.22, 0)))
			thing.add_child(Palette.cyl(0.02, 0.02, 0.04, Color("c9a24e"), Vector3(0, 0.27, 0)))
			var spout := Palette.cyl(0.018, 0.03, 0.17, Color("5fa8a0"), Vector3(0.17, 0.14, 0))
			spout.rotation.z = -0.8
			thing.add_child(spout)
		2:
			for x in 5:
				for y in 3:
					thing.add_child(Palette.box(Vector3(0.115, 0.095, 0.05), CLOTHS[(x * 3 + y * 2) % CLOTHS.size()], Vector3((x - 2) * 0.12, 0.05 + y * 0.10, 0)))


## Between two houses, over the lane: what's been washed.
func _washing(south: int, north: int) -> Node3D:
	var a := WeaversLane.plot(north) * Vector3(0.0, 4.6, 3.3)
	var b := WeaversLane.plot(south) * Vector3(0.0, 4.6, 3.3)
	var node := Node3D.new()
	add_child(node)
	var rope := SurfaceTool.new()
	rope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 0.45 * sin(PI * t), 0)
	for k in 12:
		TownKit.tube(rope, way.call(k / 12.0), way.call((k + 1) / 12.0), 0.013, 0.013, Color("f4e6d0"), 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = south
	var t := 0.12
	while t < 0.86:
		var wide := rng.randf_range(0.42, 0.72)
		var tall := rng.randf_range(0.5, 0.85)
		var end := t + wide / a.distance_to(b)
		var tint: Color = CLOTHS[rng.randi() % CLOTHS.size()]
		var shirt := rng.randf() < 0.45
		for i in 3:
			for j in 4:
				var c := func(u: float, v: float) -> void:
					var out: Vector3 = (way.call(lerpf(t, end, u)) as Vector3) - Vector3(0, v * tall, 0)
					cloth.set_color(tint)
					cloth.set_uv(Vector2(u + t * 7.0, v))
					cloth.set_normal((b - a).cross(Vector3.UP).normalized())
					cloth.add_vertex(out)
				if shirt and j > 0 and i != 1:
					continue
				var u0 := i / 3.0
				var u1 := (i + 1) / 3.0
				for q: Array in [[u0, j], [u1, j], [u1, j + 1], [u0, j], [u1, j + 1], [u0, j + 1]]:
					c.call(q[0], q[1] / 4.0)
		t = end + rng.randf_range(0.03, 0.07)
	for made: Array in [[rope, Palette.vertex_paint()], [cloth, _wash()]]:
		var mi := MeshInstance3D.new()
		mi.mesh = made[0].commit()
		mi.material_override = made[1]
		mi.visibility_range_end = 90.0
		node.add_child(mi)
	return node


static func _wash() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float s = sin(TIME * 1.5 + UV.x * 2.6) * 0.6 + sin(TIME * 2.7 + UV.x * 5.0 + UV.y * 2.0) * 0.4;
	VERTEX += NORMAL * s * 0.13 * UV.y * UV.y;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.95;
	BACKLIGHT = ALBEDO * 0.35;
}
"
	return mat


static func _pane() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = Shader.new()
		_glass.shader.code = "
shader_type spatial;
render_mode unshaded, shadows_disabled;
instance uniform float lamp = 0.0;
instance uniform float lit = 0.0;
uniform float night = 0.0;
void fragment() {
	vec3 day = mix(vec3(0.44, 0.60, 0.74), vec3(0.92, 0.86, 0.70), lamp);
	vec3 dark = vec3(0.022, 0.028, 0.07);
	ALBEDO = mix(day, mix(dark, vec3(1.05, 0.52, 0.16), max(lit, lamp)), night);
}
"
	return _glass


## One window after another in the evening, and out again when they go to bed.
func _light() -> void:
	var h := Town.hour()
	_pane().set_shader_parameter("night", smoothstep(17.6, 19.2, h) if h > 12.0 else 1.0 - smoothstep(5.6, 7.0, h))
	for n: int in _panes:
		var on: bool = (h > 17.0 + n * 0.17 and h < LATE[n]) or (n == 9) or (h > 5.3 + n * 0.1 and h < 8.0)
		for mi: MeshInstance3D in _panes[n]:
			mi.set_instance_shader_parameter("lit", 1.0 if on and StoryState.has_flag("lane:came:%d" % n) else 0.0)


# ---- going up ----

func _start(n: int) -> void:
	var key := ["lane", n]
	_rise = {"n": n, "t": -1.0, "parts": []}
	if DisplayServer.get_name() == "headless":
		_finish()
		return
	var model: Node3D = (load(MODELS % ("row_%d" % n if n != WeaversLane.BATH else "bath_house")) as PackedScene).instantiate()
	var paint: MeshInstance3D = model.get_node("Paint")
	var work := []
	for s in paint.mesh.get_surface_count():
		work.append([paint.mesh.surface_get_arrays(s), Palette.paint_of(paint.mesh), paint.transform])
	model.free()
	WorkerThreadPool.add_task(func(): Raising._part(key, work, PIECES))


func _raise(delta: float) -> void:
	var n: int = _rise.n
	var at := WeaversLane.plot(n)
	if _rise.t < 0.0:
		if not Raising._taken.has(["lane", n]):
			return
		_rise.t = 0.0
		if _plots.has(n):
			_plots[n].visible = false
		for p: Array in Raising._taken[["lane", n]]:
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			mi.visible = false
			mi.material_overlay = Arcane.born()
			mi.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
			add_child(mi)
			var side: Vector3 = p[1] * Vector3(1, 0, 1)
			_rise.parts.append({"node": mi, "home": p[1], "wait": clampf((p[1].y + 2.0) / 9.5, 0.0, 1.0) * RISES + randf() * 0.35, "off": side.normalized() * randf_range(1.2, 2.6) + Vector3(0, randf_range(1.0, 2.4), 0), "turn": Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1))})
		Raising._taken.erase(["lane", n])
		arcane.open(at.origin, 6.0 if n == WeaversLane.BATH else 4.6, 8.6, 0.0, RISES + FLIES)
		Sound.at("spell", at.origin, -5.0)
	_rise.t += delta
	for p: Dictionary in _rise.parts:
		var k := clampf((_rise.t - p.wait) / FLIES, 0.0, 1.0)
		if k <= 0.0 or p.has("down"):
			continue
		var back := k - 1.0
		var away := 1.0 - (1.0 + 1.9 * back * back * back + 0.9 * back * back)
		var mi: MeshInstance3D = p.node
		mi.visible = true
		mi.transform = at * Transform3D(Basis.from_euler(p.turn * away).scaled(Vector3.ONE * maxf(smoothstep(0.0, 0.5, k), 0.001)), p.home + p.off * away)
		mi.set_instance_shader_parameter("light", 1.0 - smoothstep(0.5, 1.0, k))
		if k >= 1.0:
			p.down = true
			mi.material_overlay = null
			Sound.at("stone" if p.home.y < 1.0 else "tap", mi.position, -13.0, 0.16, 90)
	if _rise.t > RISES + FLIES + 0.4:
		_finish()


func _finish() -> void:
	var n: int = _rise.n
	for p: Dictionary in _rise.parts:
		p.node.queue_free()
	_rise = {}
	_build(n)
	_rest = 7.0
	StoryState.set_flag("lane:house:%d" % n)
	Sound.at("ding", WeaversLane.step(n), -4.0)
	_come_home(n, true)


## Somebody for each house. When it's new, they come up from the bottom of the lane, and the lamp's lit when they're in.
func _come_home(n: int, new: bool) -> void:
	if _folk.has(n):
		return
	if n == WeaversLane.BATH:
		_folk[n] = _houses[n].fill([_seed(900, "a"), _seed(930, "o"), _seed(960, "a")])
		return
	_folk[n] = []
	var who: String = PEOPLE[n]
	for i in who.length():
		var one := FOLK.new()
		one.spots = _spots
		one.seed_value = _seed(n * 31 + i * 7 + 400, who[i])
		one.night_owl = false
		one.position = WeaversLane.paved(1.0 + i * 0.9, (i - 1) * 0.8) if new else WeaversLane.step(n) + Vector3(i * 0.5, 0, 0)
		add_child(one)
		_folk[n].append(one)
		if new:
			one._target = _spots.size() - 2
	if who == "":
		StoryState.set_flag("lane:came:%d" % n)


## Somebody of the right years: they're made of a number (see townsfolk.gd).
static func _seed(from: int, years: String) -> int:
	for s in range(from, from + 400):
		var a := RandomNumberGenerator.new()
		a.seed = s + 23
		var small := a.randf() < 0.22
		a.seed = s + 11
		var grey := a.randf() < 0.22
		if small == (years == "c") and (small or grey == (years == "o")):
			return s
	return from


func _process(delta: float) -> void:
	if _laying > 0.0:
		_laying += delta
		var many := _paving.size()
		for k in many:
			var t := clampf((_laying - k * 0.55) / 0.7, 0.0, 1.0)
			_paving[k].visible = t > 0.0
			_paving[k].position.y = -0.5 * pow(1.0 - t, 2.0)
			if t > 0.0 and not _paving[k].has_meta("laid"):
				_paving[k].set_meta("laid", true)
				var at := WeaversLane.paved(minf((k + 0.5) * PART, WeaversLane.long()))
				arcane.open(at, 3.6, 0.0, 0.0, 0.6)
				Sound.at("stone", at, -7.0, 0.12)
		if _laying > many * 0.55 + 0.8:
			_laying = 0.0
			_rest = 2.0
	if not _rise.is_empty():
		_raise(delta)
	_rest = maxf(_rest - delta, 0.0)
	_wait -= delta
	if _wait > 0.0 or not WeaversLane.asked():
		return
	_wait = 0.5
	if not _mown and WeaversLane.begun():
		_mow()
	_light()
	for n: int in _houses:
		if not _folk.has(n):
			_come_home(n, false)
		if not StoryState.has_flag("lane:came:%d" % n):
			_arrive(n)
	if not _rise.is_empty() or _laying > 0.0 or _rest > 0.0:
		return
	var here: Vector3 = main.player.global_position
	for n: int in WeaversLane.due():
		var plot := WeaversLane.plot(n).origin
		if here.distance_to(plot) < SEEN and here.distance_to(plot) > (7.0 if n == WeaversLane.BATH else 5.5) and not taken(n) and not main.player.controls_locked:
			_start(n)
			break


## The lamp goes on when they've got to the door, or when nobody's there to see them walk.
func _arrive(n: int) -> void:
	if n == WeaversLane.BATH:
		StoryState.set_flag("lane:came:%d" % n)
		main.build.say("The bath house is open. Somebody has their feet in already")
		return
	var first: Node3D = _folk[n][0] if not _folk[n].is_empty() else null
	if first and first.visible and first.global_position.distance_to(WeaversLane.step(n)) > 1.6 and main.player.global_position.distance_to(first.global_position) < 60.0:
		return
	StoryState.set_flag("lane:came:%d" % n)
	Sound.at("lamp", WeaversLane.step(n), -5.0)
	if main.player.global_position.distance_to(WeaversLane.step(n)) < 60.0:
		main.build.say("Somebody's home: %s" % WeaversLane.HOMES[n][0])
	_light()
