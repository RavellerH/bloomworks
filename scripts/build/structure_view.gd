class_name StructureView
extends Node3D
## Draws house pieces from Structures (one node each, with colliders so you can walk on, aim at
## and dismantle them). `build_piece` also makes the collider-free ghost previews.

const STRUCTURES := preload("res://scripts/build/structures.gd")
const T := STRUCTURES.TILE
const S := STRUCTURES.STOREY
const B := STRUCTURES.BLOCK
const WALL := 0.2
const ROOF_RISE := 2.0
## Height of the chair rail that splits a wall face into wainscot and upper wall.
const WAINSCOT := 1.0
## Smart roofs: rise per metre, overhang past the walls, slab thickness.
const ROOF_PITCH := 0.7
const ROOF_EAVE := 0.4
const ROOF_THICK := 0.14
const DOOR_OPEN_DEG := -95.0

const COLORS := {
	"timber": {"wall": Color("f3dcc0"), "trim": Color("a86b45"), "floor": Color("c98b5a"), "roof": Color("b5654f"), "block": Color("d9a06e")},
	"stone": {"wall": Color("cfcade"), "trim": Color("8f88a6"), "floor": Color("a7a1b8"), "roof": Color("6f6a8a"), "block": Color("bdb7cf")},
	"brick": {"wall": Color("e39a85"), "trim": Color("f4e6dc"), "floor": Color("b8705f"), "roof": Color("8a4f5c"), "block": Color("d9826b")},
}
## Each block is shaded a little lighter or darker so walls read as separate bricks.
const BLOCK_JITTER := 0.07
const GLASS := Color("bfe6ff")

static var _block_mats: Dictionary = {}
static var _patterns: Dictionary = {}  # material -> ImageTexture

var _nodes: Dictionary = {}  # slot key -> Node3D


var _painted := {}
var _roofs := {}  # keys of smart roof tiles drawn  # key -> paint the node was built with


func _ready() -> void:
	Structures.piece_added.connect(_on_added)
	Structures.piece_removed.connect(_on_removed)
	Structures.piece_changed.connect(_on_changed)


## `key` is set for real pieces (colliders carry it as meta so the build ray knows what it hit);
## leave it empty for ghosts, which get no colliders.
## A painted colour, with this piece's own small drift when the paint has variance
## ("rrggbb:0.40"): brightness and a touch of hue, steady per piece so it never flickers.
static func paint_color(paint: String, key: String) -> Color:
	var color := Color(paint.get_slice(":", 0))
	var variance := paint.get_slice(":", 1).to_float() if ":" in paint else 0.0
	if variance <= 0.0 or key == "":
		return color
	var r1 := float(hash(key) % 1000) / 999.0 * 2.0 - 1.0
	var r2 := float(hash(key + "h") % 1000) / 999.0 * 2.0 - 1.0
	color.v = clampf(color.v + r1 * variance * 0.22, 0.0, 1.0)
	color.h = fposmod(color.h + r2 * variance * 0.04, 1.0)
	return color


## Material for a painted surface: plain colour, or a two-colour motif ("rrggbb:var:motif:accent").
static func surface(paint: String, key: String, fallback: Color, mode := 0) -> Material:
	if paint == "":
		return Palette.toon(fallback)
	var parts := paint.split(":")
	if parts.size() > 2 and parts[2] != "":
		var accent := Color(parts[3]) if parts.size() > 3 else Color("f4e6dc")
		return Motifs.material(parts[2], paint_color(paint, key), accent, mode)
	return Palette.toon(paint_color(paint, key))


## `p` is the piece's save data; walls read four paints from it: each face (front = local +Z,
## back = −Z) and, when set, a separate wainscot below the chair rail on that face.
static func build_piece(type: String, material: String, key := "", p := {}) -> Node3D:
	var root := Node3D.new()
	var c: Dictionary = COLORS[material]
	var paint: String = p.get("paint", "")
	var floor_mat := surface(paint, key, c.floor)
	var block_color: Color = paint_color(paint, key) if paint != "" else c.block
	if key != "":
		var shade := (float(hash(key) % 9) / 8.0 - 0.5) * 2.0 * BLOCK_JITTER
		block_color = block_color.lightened(shade) if shade > 0.0 else block_color.darkened(-shade)
	var block_mat: Material = _block_material(material, block_color)
	if paint.split(":").size() > 2:
		block_mat = surface(paint, key, c.block)
	if type.begins_with("wall"):
		var faces := {
			"a": surface(paint, key, c.wall), "b": surface(p.get("paint_b", ""), key + "b", c.wall),
			"a_low": surface(p.paint_low, key + "l", c.wall) if p.get("paint_low", "") != "" else null,
			"b_low": surface(p.paint_b_low, key + "bl", c.wall) if p.get("paint_b_low", "") != "" else null,
		}
		_build_wall(root, type, faces, c.trim, key)
		return root
	match type:
		"block":
			_box(root, Vector3(B, B, B), Vector3(0, B / 2, 0), block_color, key, 1.0, block_mat)
		"slab":
			_box(root, Vector3(B, B / 2, B), Vector3(0, B / 4, 0), block_color, key, 1.0, block_mat)
		"glass_block":
			_box(root, Vector3(B, B, B) * 0.98, Vector3(0, B / 2, 0), GLASS, key, 0.45)
			for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
				_box(root, Vector3(0.08, B, 0.08), Vector3(corner.x * (B - 0.08) / 2, B / 2, corner.y * (B - 0.08) / 2), c.trim, "")
		"block_stairs":
			_box(root, Vector3(B, B / 2, B), Vector3(0, B / 4, 0), block_color, key, 1.0, block_mat)
			_box(root, Vector3(B / 2, B / 2, B), Vector3(B / 4, B * 0.75, 0), block_color, key, 1.0, block_mat)
		"foundation_thin", "foundation", "foundation_thick":
			var thick: float = Structures.PIECES[type].thickness
			_box(root, Vector3(T, thick, T), Vector3(0, 0.03 - thick / 2.0, 0), c.floor, key, 1.0, floor_mat)
			_box(root, Vector3(T + 0.06, 0.12, T + 0.06), Vector3(0, -0.06, 0), c.trim, "")
		"floor":
			_box(root, Vector3(T, 0.2, T), Vector3(0, -0.1, 0), c.floor, key, 1.0, floor_mat)
		"roof_auto":
			_build_roof(root, key, surface(paint, key, c.roof, 2), surface(p.get("paint_b", ""), key + "b", c.wall), c.trim)
		"railing":
			var rail := surface(paint, key, c.trim)
			for x in [-T / 2 + 0.06, T / 2 - 0.06]:
				_box(root, Vector3(0.12, 1.1, 0.12), Vector3(x, 0.55, 0), c.trim, "", 1.0, rail)
				_box(root, Vector3(0.16, 0.06, 0.16), Vector3(x, 1.13, 0), c.trim, "", 1.0, rail)
			_box(root, Vector3(T, 0.07, 0.12), Vector3(0, 1.0, 0), c.trim, "", 1.0, rail)
			_box(root, Vector3(T, 0.05, 0.09), Vector3(0, 0.1, 0), c.trim, "", 1.0, rail)
			for i in 18:
				_box(root, Vector3(0.045, 0.85, 0.045), Vector3(-T / 2 + 0.25 + i * (T - 0.5) / 17.0, 0.55, 0), c.trim, "", 1.0, rail)
			if key != "":
				var guard := BoxShape3D.new()
				guard.size = Vector3(T, 1.1, 0.14)
				_add_collider(root, guard, Vector3(0, 0.55, 0), key)
		"pillar":
			var post := surface(paint, key, c.trim)
			_box(root, Vector3(0.42, 0.2, 0.42), Vector3(0, 0.1, 0), c.trim, "", 1.0, post)
			_shape(root, _column(0.13, S - 0.4), Vector3(0, S / 2, 0), c.trim, key, 1.0, post)
			_box(root, Vector3(0.44, 0.16, 0.44), Vector3(0, S - 0.08, 0), c.trim, "", 1.0, post)
			_box(root, Vector3(0.34, 0.08, 0.34), Vector3(0, S - 0.2, 0), c.trim, "", 1.0, post)
		"roof":
			var prism := PrismMesh.new()
			prism.size = Vector3(T, ROOF_RISE, T)
			prism.left_to_right = 1.0
			_shape(root, prism, Vector3(0, ROOF_RISE / 2, 0), c.roof, key, 1.0, surface(paint, key, c.roof, 1))
		"stairs":
			var steps := 10
			for i in steps:
				var h := (i + 1) * S / steps
				_box(root, Vector3(T / steps, h, 1.6), Vector3(-T / 2 + (i + 0.5) * T / steps, h / 2, 0), c.floor, "", 1.0, floor_mat)
			if key != "":
				# One smooth ramp collider so walking up doesn't snag on every step.
				var ramp := PrismMesh.new()
				ramp.size = Vector3(T, S, 1.6)
				ramp.left_to_right = 1.0
				_add_collider(root, ramp.create_convex_shape(), Vector3(0, S / 2, 0), key)
		"ramp":
			var ramp_mesh := PrismMesh.new()
			ramp_mesh.size = Vector3(T, S, T)
			ramp_mesh.left_to_right = 1.0
			_shape(root, ramp_mesh, Vector3(0, S / 2, 0), c.floor, key, 1.0, floor_mat)
			# Side rails for readability.
			for side in [-T / 2 + 0.08, T / 2 - 0.08]:
				_box(root, Vector3(0.12, 0.5, T), Vector3(side, S * 0.35, 0), c.trim, "")
	return root


## Every wall type is a 4 m panel with one opening, given as the hole's (bottom, top) at each
## slice across it. Rectangles need one slice; arches and circles use thin slices.
static func _build_wall(root: Node3D, type: String, faces: Dictionary, trim: Color, key: String) -> void:
	var w := 0.0
	var slices := 1
	var hole := func(_x: float) -> Vector2: return Vector2(-1, -1)
	match type:
		"wall_window", "wall_window_box":
			w = 0.7
			hole = func(_x: float) -> Vector2: return Vector2(1.0, 2.3)
		"wall_window_wide":
			w = 1.3
			hole = func(_x: float) -> Vector2: return Vector2(1.0, 2.3)
		"wall_window_arch":
			w = 0.6
			slices = 16
			hole = func(x: float) -> Vector2: return Vector2(1.0, 1.9 + sqrt(maxf(w * w - x * x, 0.0)))
		"wall_window_round":
			w = 0.55
			slices = 16
			hole = func(x: float) -> Vector2:
				var dy := sqrt(maxf(w * w - x * x, 0.0))
				return Vector2(1.75 - dy, 1.75 + dy)
		"wall_door", "wall_door_glass":
			w = 0.6
			hole = func(_x: float) -> Vector2: return Vector2(0.0, 2.3)
		"wall_door_double":
			w = 1.0
			hole = func(_x: float) -> Vector2: return Vector2(0.0, 2.4)
		"wall_door_arch":
			w = 0.6
			slices = 16
			hole = func(x: float) -> Vector2: return Vector2(0.0, 2.0 + sqrt(maxf(w * w - x * x, 0.0)))
	if w == 0.0:
		_wall_box(root, -T / 2, T / 2, 0.0, S, faces, trim, key)
		return
	_wall_box(root, -T / 2, -w, 0.0, S, faces, trim, key)
	_wall_box(root, w, T / 2, 0.0, S, faces, trim, key)
	for i in slices:
		var x0 := -w + 2.0 * w * i / slices
		var x1 := -w + 2.0 * w * (i + 1) / slices
		var span: Vector2 = hole.call((x0 + x1) / 2.0)
		if span.x > 0.001:
			_wall_box(root, x0, x1, 0.0, span.x, faces, trim, key)
		_wall_box(root, x0, x1, span.y, S, faces, trim, key)
	var depth := WALL + 0.1
	var glass := Palette.toon(GLASS, 0.45)
	match type:
		"wall_window", "wall_window_box", "wall_window_wide":
			_frame(root, w, 1.0, 2.3, depth, trim)
			_box(root, Vector3(2 * w + 0.3, 0.1, WALL + 0.24), Vector3(0, 0.98, 0), trim, "")
			_box(root, Vector3(2 * w, 1.3, 0.04), Vector3(0, 1.65, 0), GLASS, key, 0.45)
			_box(root, Vector3(0.07, 1.3, depth - 0.04), Vector3(0, 1.65, 0), trim, "")
			_box(root, Vector3(2 * w, 0.06, depth - 0.04), Vector3(0, 1.75, 0), trim, "")
			if type == "wall_window_wide":
				for x in [-w / 2, w / 2]:
					_box(root, Vector3(0.05, 1.3, depth - 0.06), Vector3(x, 1.65, 0), trim, "")
			if type == "wall_window_box":
				_flower_box(root, w, trim)
		"wall_window_arch":
			_frame(root, w, 1.0, 1.9, depth, trim, false)
			_arc(root, Vector2(0, 1.9), w + 0.05, 0.0, PI, 10, depth, trim)
			_box(root, Vector3(2 * w, 0.1, WALL + 0.24), Vector3(0, 0.98, 0), trim, "")
			_box(root, Vector3(2 * w, 0.9, 0.04), Vector3(0, 1.45, 0), GLASS, key, 0.45)
			_disc(root, Vector2(0, 1.9), w, glass)
			_box(root, Vector3(0.06, 1.5, depth - 0.04), Vector3(0, 1.75, 0), trim, "")
			_box(root, Vector3(2 * w, 0.06, depth - 0.04), Vector3(0, 1.9, 0), trim, "")
		"wall_window_round":
			_arc(root, Vector2(0, 1.75), w + 0.05, 0.0, TAU, 18, depth, trim)
			_disc(root, Vector2(0, 1.75), w, glass)
			_box(root, Vector3(0.06, 2 * w, depth - 0.04), Vector3(0, 1.75, 0), trim, "")
			_box(root, Vector3(2 * w, 0.06, depth - 0.04), Vector3(0, 1.75, 0), trim, "")
			if key != "":
				var shape := BoxShape3D.new()
				shape.size = Vector3(2 * w, 2 * w, 0.05)
				_add_collider(root, shape, Vector3(0, 1.75, 0), key)
		"wall_door", "wall_door_glass":
			_frame(root, w, 0.0, 2.3, depth, trim, true, false)
			var hinge := _hinge(root, "Hinge", -w)
			if type == "wall_door":
				_box(hinge, Vector3(2 * w, 2.3, 0.08), Vector3(w, 1.15, 0), trim, key)
				for y in [0.6, 1.7]:
					_box(hinge, Vector3(2 * w - 0.3, 0.6, 0.11), Vector3(w, y, 0), trim.darkened(0.12), "")
			else:
				_frame(hinge, w - 0.02, 0.0, 2.28, 0.09, trim, true, true, w)
				_box(hinge, Vector3(2 * w - 0.2, 2.1, 0.03), Vector3(w, 1.15, 0), GLASS, key, 0.45)
				_box(hinge, Vector3(2 * w - 0.2, 0.08, 0.08), Vector3(w, 1.0, 0), trim, "")
		"wall_door_double":
			_frame(root, w, 0.0, 2.4, depth, trim, true, false)
			for side in [-1.0, 1.0]:
				var leaf := _hinge(root, "Hinge" if side < 0 else "Hinge2", side * w)
				_box(leaf, Vector3(w - 0.01, 2.4, 0.08), Vector3(-side * w / 2, 1.2, 0), trim, key)
				_box(leaf, Vector3(w - 0.25, 1.2, 0.03), Vector3(-side * w / 2, 1.55, 0.03), GLASS, "", 0.45)
				_box(leaf, Vector3(0.05, 0.22, 0.14), Vector3(-side * (w - 0.12), 1.1, 0), Color("c9a85c"), "")
		"wall_door_arch":
			_frame(root, w, 0.0, 2.0, depth, trim, false, false)
			_arc(root, Vector2(0, 2.0), w + 0.05, 0.0, PI, 10, depth, trim)
			var hinge := _hinge(root, "Hinge", -w)
			_box(hinge, Vector3(2 * w, 2.0, 0.08), Vector3(w, 1.0, 0), trim, key)
			_disc(hinge, Vector2(w, 2.0), w, Palette.toon(trim), 0.08)
			for x in [0.3, 0.6, 0.9]:
				_box(hinge, Vector3(0.03, 2.4, 0.1), Vector3(x, 1.2, 0), trim.darkened(0.15), "")


## One stretch of wall from x0..x1, y0..y1, split into its two faces. A face with a wainscot paint
## changes paint below the chair rail and gets the rail itself.
static func _wall_box(root: Node3D, x0: float, x1: float, y0: float, y1: float, faces: Dictionary, trim: Color, key: String) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	for side in ["a", "b"]:
		var z := WALL / 4 if side == "a" else -WALL / 4
		var low: Material = faces[side + "_low"]
		var cut := clampf(WAINSCOT, y0, y1) if low else y0
		if cut > y0:
			_box(root, Vector3(x1 - x0, cut - y0, WALL / 2), Vector3((x0 + x1) / 2, (y0 + cut) / 2, z), Color.WHITE, key, 1.0, low)
		if y1 > cut:
			_box(root, Vector3(x1 - x0, y1 - cut, WALL / 2), Vector3((x0 + x1) / 2, (cut + y1) / 2, z), Color.WHITE, key, 1.0, faces[side])
		if low and y0 < WAINSCOT and y1 > WAINSCOT:
			_box(root, Vector3(x1 - x0, 0.08, 0.05), Vector3((x0 + x1) / 2, WAINSCOT, signf(z) * (WALL / 2 + 0.02)), trim, "")
	if y0 == 0.0:
		_box(root, Vector3(x1 - x0, 0.22, WALL + 0.05), Vector3((x0 + x1) / 2, 0.11, 0), trim, "")


static func _column(radius: float, height: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 1.1
	cm.height = height
	cm.radial_segments = 12
	return cm


## Smart roof: every "roof_auto" tile on one level joins its 4-neighbours into one gable roof. The
## ridge runs along the group's longer side; each tile draws its own stretch of the slopes, with
## eaves and gable-end walls where the group ends.
static func _build_roof(root: Node3D, key: String, mat: Material, gable_mat: Material, trim: Color) -> void:
	var tile := Vector2i.ZERO
	var level := "0"
	var group := {tile: true}
	if key != "":
		var s := key.split("|")
		tile = Vector2i(s[1].to_int(), s[3].to_int())
		level = s[2]
		group = {tile: true}
		var todo: Array[Vector2i] = [tile]
		while not todo.is_empty():
			var t: Vector2i = todo.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = t + d
				if not group.has(n) and Structures.pieces.get("tile|%d|%s|%d" % [n.x, level, n.y], {}).get("type", "") == "roof_auto":
					group[n] = true
					todo.append(n)
	var lo := tile
	var hi := tile
	for t: Vector2i in group:
		lo = Vector2i(mini(lo.x, t.x), mini(lo.y, t.y))
		hi = Vector2i(maxi(hi.x, t.x), maxi(hi.y, t.y))
	var along_x := hi.x - lo.x >= hi.y - lo.y
	var across := Vector2i(0, 1) if along_x else Vector2i(1, 0)
	var along := Vector2i(1, 0) if along_x else Vector2i(0, 1)
	var a_lo := float(lo.y if along_x else lo.x) * T
	var a_hi := float((hi.y if along_x else hi.x) + 1) * T
	var ridge := (a_lo + a_hi) / 2.0
	var half := (a_hi - a_lo) / 2.0
	var a0 := float(tile.y if along_x else tile.x) * T
	var a1 := a0 + T
	var r0 := float(tile.x if along_x else tile.y) * T
	var r1 := r0 + T
	var ea0 := a0 - (0.0 if group.has(tile - across) else ROOF_EAVE)
	var ea1 := a1 + (0.0 if group.has(tile + across) else ROOF_EAVE)
	var end0 := not group.has(tile - along)
	var end1 := not group.has(tile + along)
	var er0 := r0 - (0.25 if end0 else 0.0)
	var er1 := r1 + (0.25 if end1 else 0.0)
	var mid := Vector2((tile.x + 0.5) * T, (tile.y + 0.5) * T)
	var at := func(r: float, a: float, y: float) -> Vector3:
		return Vector3(r - mid.x, y, a - mid.y) if along_x else Vector3(a - mid.x, y, r - mid.y)
	var h := func(a: float) -> float: return ROOF_PITCH * (half - absf(a - ridge))
	var slant := sqrt(1.0 + ROOF_PITCH * ROOF_PITCH)
	var axis_r := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var axis_a := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var breaks := [ea0]
	if ea0 < ridge and ridge < ea1:
		breaks.append(ridge)
	breaks.append(ea1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in breaks.size() - 1:
		var p0: float = breaks[i]
		var p1: float = breaks[i + 1]
		var v0 := absf(p0 - ridge) * slant
		var v1 := absf(p1 - ridge) * slant
		for drop in [0.0, ROOF_THICK]:
			_quad(st, [at.call(er0, p0, h.call(p0) - drop), at.call(er1, p0, h.call(p0) - drop), at.call(er1, p1, h.call(p1) - drop), at.call(er0, p1, h.call(p1) - drop)],
				[Vector2(er0, v0), Vector2(er1, v0), Vector2(er1, v1), Vector2(er0, v1)], Vector3.UP if drop == 0.0 else Vector3.DOWN)
		for r in ([er0] if end0 else []) + ([er1] if end1 else []):
			_quad(st, [at.call(r, p0, h.call(p0)), at.call(r, p1, h.call(p1)), at.call(r, p1, h.call(p1) - ROOF_THICK), at.call(r, p0, h.call(p0) - ROOF_THICK)],
				[Vector2(0, v0), Vector2(0, v1), Vector2(0.1, v1), Vector2(0.1, v0)], axis_r * (-1.0 if r == er0 else 1.0))
	for a in [ea0, ea1]:
		if a == a0 or a == a1:
			continue
		_quad(st, [at.call(er0, a, h.call(a)), at.call(er1, a, h.call(a)), at.call(er1, a, h.call(a) - ROOF_THICK), at.call(er0, a, h.call(a) - ROOF_THICK)],
			[Vector2(er0, 0), Vector2(er1, 0), Vector2(er1, 0.1), Vector2(er0, 0.1)], axis_a * (-1.0 if a == ea0 else 1.0))
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	root.add_child(mi)
	if key != "":
		_add_collider(root, mesh.create_trimesh_shape(), Vector3.ZERO, key)
	# Gable ends: the triangle of wall under the roof where the ridge line stops.
	var gable := SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := [a0]
	if a0 < ridge and ridge < a1:
		inner.append(ridge)
	inner.append(a1)
	for r in ([r0] if end0 else []) + ([r1] if end1 else []):
		for side in [-WALL / 2, WALL / 2]:
			for i in inner.size() - 1:
				var p0: float = inner[i]
				var p1: float = inner[i + 1]
				_quad(gable, [at.call(r + side, p0, 0.0), at.call(r + side, p1, 0.0), at.call(r + side, p1, h.call(p1) - ROOF_THICK), at.call(r + side, p0, h.call(p0) - ROOF_THICK)],
					[Vector2(p0, 0), Vector2(p1, 0), Vector2(p1, 1), Vector2(p0, 1)], axis_r * signf(side))
		var ridge_y: float = h.call(clampf(ridge, a0, a1))
		_box(root, Vector3(0.18, 0.18, 0.18), at.call(r, clampf(ridge, a0, a1), ridge_y + 0.02), trim, "")
	if end0 or end1:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gable.commit()
		gmi.material_override = gable_mat
		root.add_child(gmi)
		if key != "":
			_add_collider(root, gmi.mesh.create_trimesh_shape(), Vector3.ZERO, key)


## A flat quad facing `out`: wound clockwise as seen from that side (Godot's front face).
static func _quad(st: SurfaceTool, v: Array, uv: Array, out: Vector3) -> void:
	var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]).normalized()
	var order := [0, 1, 2, 0, 2, 3]
	if n.dot(out) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	st.set_normal(n if n.dot(out) > 0.0 else -n)
	for i in order:
		st.set_uv(uv[i])
		st.add_vertex(v[i])


## Trim round a rectangular opening: jambs, head and (for windows) the bottom rail.
static func _frame(parent: Node3D, w: float, y0: float, y1: float, depth: float, trim: Color, head := true, bottom := true, cx := 0.0) -> void:
	for x in [cx - w - 0.05, cx + w + 0.05]:
		_box(parent, Vector3(0.1, y1 - y0 + 0.1, depth), Vector3(x, (y0 + y1) / 2, 0), trim, "")
	if head:
		_box(parent, Vector3(2 * w + 0.2, 0.12, depth), Vector3(cx, y1 + 0.04, 0), trim, "")
	if bottom and y0 > 0.0:
		_box(parent, Vector3(2 * w + 0.2, 0.08, depth), Vector3(cx, y0 - 0.02, 0), trim, "")


## Trim following a circle (arches, round windows), built from short straight pieces.
static func _arc(parent: Node3D, center: Vector2, radius: float, from: float, to: float, pieces: int, depth: float, trim: Color) -> void:
	var step := (to - from) / pieces
	for i in pieces:
		var a := from + step * (i + 0.5)
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * absf(step) * 1.15, 0.1, depth)
		bm.material = Palette.toon(trim)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = Vector3(center.x + cos(a) * radius, center.y + sin(a) * radius, 0)
		mi.rotation.z = a + PI / 2
		parent.add_child(mi)


static func _disc(parent: Node3D, center: Vector2, radius: float, mat: Material, thickness := 0.04) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = thickness
	cm.radial_segments = 24
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = Vector3(center.x, center.y, 0)
	mi.rotation.x = PI / 2
	parent.add_child(mi)


static func _hinge(root: Node3D, name: String, x: float) -> Node3D:
	var hinge := Node3D.new()
	hinge.name = name
	hinge.position = Vector3(x, 0, 0)
	root.add_child(hinge)
	return hinge


static func _flower_box(root: Node3D, w: float, trim: Color) -> void:
	var z := WALL / 2 + 0.16
	_box(root, Vector3(2 * w + 0.1, 0.24, 0.3), Vector3(0, 0.84, z), trim.darkened(0.1), "")
	_box(root, Vector3(2 * w, 0.05, 0.24), Vector3(0, 0.97, z), Color("6b4a3a"), "")
	var blooms := [Color("f4b6cf"), Color("b8a3e3"), Color("ffd56b"), Color("fff4e0"), Color("d9708f")]
	for i in 7:
		var x := -w + 0.12 + (2 * w - 0.24) * i / 6.0
		_box(root, Vector3(0.14, 0.12, 0.14), Vector3(x, 1.04, z + 0.04 * (i % 2)), Color("8fb98a"), "")
		var bloom := SphereMesh.new()
		bloom.radius = 0.075
		bloom.height = 0.13
		bloom.material = Palette.toon(blooms[i % blooms.size()])
		var mi := MeshInstance3D.new()
		mi.mesh = bloom
		mi.position = Vector3(x, 1.13 + 0.03 * (i % 3), z + 0.04 * (i % 2))
		root.add_child(mi)


static func _box(parent: Node3D, size: Vector3, center: Vector3, color: Color, key: String, alpha := 1.0, mat: Material = null) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_shape(parent, bm, center, color, key, alpha, mat)


## Toon material with a per-face pattern (brick courses, planks, cobbles) so every block reads
## on its own. BoxMesh packs its six faces into a 3x2 UV grid; uv1_scale repeats the pattern once per face.
static func _block_material(material: String, color: Color) -> StandardMaterial3D:
	var cache_key := "%s_%s" % [material, color.to_html()]
	if _block_mats.has(cache_key):
		return _block_mats[cache_key]
	if not _patterns.has(material):
		_patterns[material] = ImageTexture.create_from_image(_pattern_image(material))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = _patterns[material]
	mat.uv1_scale = Vector3(3, 2, 1)
	mat.roughness = 0.9
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_block_mats[cache_key] = mat
	return mat


static func _pattern_image(material: String) -> Image:
	var px := 64
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(material)
	for x in px:
		for y in px:
			var v := rng.randf_range(0.93, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	var seam := Color(0.72, 0.72, 0.72)
	match material:
		"brick":
			for course in 4:
				var y0 := course * 16
				img.fill_rect(Rect2i(0, y0, px, 2), Color.WHITE)
				var shift := 0 if course % 2 == 0 else 16
				for x0 in [shift, shift + 32]:
					img.fill_rect(Rect2i(x0 % px, y0, 2, 16), Color.WHITE)
			for x in px:
				for y in px:
					var c := img.get_pixel(x, y)
					if c != Color.WHITE:
						img.set_pixel(x, y, c * 0.86)
			return img
		"timber":
			for board in 4:
				var shade := 0.9 + 0.1 * float(board % 2)
				for x in px:
					for y in range(board * 16, board * 16 + 16):
						img.set_pixel(x, y, img.get_pixel(x, y) * shade)
				img.fill_rect(Rect2i(0, board * 16, px, 2), seam)
				img.fill_rect(Rect2i((board * 23) % px, board * 16, 2, 16), seam)
		_:
			img.fill_rect(Rect2i(30, 0, 3, 34), seam)
			img.fill_rect(Rect2i(0, 32, px, 3), seam)
			img.fill_rect(Rect2i(42, 34, 3, 30), seam)
	for i in px:
		for edge in [Vector2i(i, 0), Vector2i(i, px - 1), Vector2i(0, i), Vector2i(px - 1, i)]:
			img.set_pixelv(edge, seam)
	return img


static func _shape(parent: Node3D, mesh: PrimitiveMesh, center: Vector3, color: Color, key: String, alpha := 1.0, mat: Material = null) -> void:
	mesh.material = mat if mat else Palette.toon(color, alpha)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = center
	parent.add_child(mi)
	if key != "":
		_add_collider(parent, mesh.create_convex_shape(), center, key)


static func _add_collider(parent: Node3D, shape: Shape3D, center: Vector3, key: String) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", key)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.position = center
	body.add_child(cs)
	parent.add_child(body)


func _on_added(key: String) -> void:
	var p: Dictionary = Structures.pieces[key]
	var node := build_piece(p.type, p.material, key, p)
	_painted[key] = _paint_state(p)
	node.transform = Structures.piece_transform(key, p.dir)
	if p.type == "roof_auto":
		node.basis = Basis()
		if not _roofs.has(key):
			_roofs[key] = true
			_refresh_roofs(key)
	add_child(node)
	_nodes[key] = node
	_on_changed(key)


func _on_removed(key: String) -> void:
	if _nodes.has(key):
		_nodes[key].queue_free()
		_nodes.erase(key)
	if _roofs.has(key) and not Structures.pieces.has(key):
		_roofs.erase(key)
		_refresh_roofs(key)


## Roof tiles on one level shape each other, so redraw the others when one comes or goes.
func _refresh_roofs(changed: String) -> void:
	var level := changed.get_slice("|", 2)
	for other in _roofs.keys():
		if other != changed and other.get_slice("|", 2) == level and _nodes.has(other):
			_nodes[other].queue_free()
			_nodes.erase(other)
			_on_added(other)


func _on_changed(key: String) -> void:
	if _painted.get(key, "") != _paint_state(Structures.pieces[key]):
		_on_removed(key)
		_on_added(key)
		return
	var open: bool = Structures.pieces[key].open
	var hinge: Node3D = _nodes[key].get_node_or_null("Hinge")
	if hinge:
		hinge.rotation_degrees.y = DOOR_OPEN_DEG if open else 0.0
	var hinge2: Node3D = _nodes[key].get_node_or_null("Hinge2")
	if hinge2:
		hinge2.rotation_degrees.y = -DOOR_OPEN_DEG if open else 0.0


func _paint_state(p: Dictionary) -> String:
	return "%s|%s|%s|%s" % [p.get("paint", ""), p.get("paint_b", ""), p.get("paint_low", ""), p.get("paint_b_low", "")]
