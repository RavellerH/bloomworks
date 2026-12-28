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
## Roof pieces that shape themselves from their neighbours on the same level.
const ROOF_TYPES := ["roof_auto", "roof_hip", "roof_flat"]
const DOOR_OPEN_DEG := -95.0

const COLORS := {
	"timber": {"wall": Color("f3dcc0"), "trim": Color("a86b45"), "floor": Color("c98b5a"), "roof": Color("b5654f"), "block": Color("d9a06e")},
	"stone": {"wall": Color("cfcade"), "trim": Color("8f88a6"), "floor": Color("a7a1b8"), "roof": Color("6f6a8a"), "block": Color("bdb7cf")},
	"brick": {"wall": Color("e39a85"), "trim": Color("f4e6dc"), "floor": Color("b8705f"), "roof": Color("8a4f5c"), "block": Color("d9826b")},
	"cottage": {"wall": Color("f6ecdc"), "trim": Color("6b4a36"), "floor": Color("b98a62"), "roof": Color("a9604a"), "block": Color("aaa297")},
}
const BOARDS := "b98a62:0.35:boards:5a3d2c"
## Each block is shaded a little lighter or darker so walls read as separate bricks.
const BLOCK_JITTER := 0.07
const GLASS := Color("bfe6ff")

static var _block_mats: Dictionary = {}
static var _patterns: Dictionary = {}  # material -> ImageTexture

var _nodes: Dictionary = {}  # slot key -> Node3D
## Placed pieces are drawn through one merged mesh per material per MERGE_CELL square (thousands of
## little boxes would be thousands of draws). Each piece keeps its own nodes and colliders, with its
## static meshes hidden; a cell is re-merged on the next frame after anything in it changes.
const MERGE_CELL := 16.0
var _cell_of := {}     # key -> Vector3i
var _hidden := {}      # key -> Array[MeshInstance3D] drawn by the merge instead
var _merged := {}      # Vector3i -> Array of merged MeshInstance3D (one per shadow setting)
var _dirty := {}       # Vector3i -> true
var raising := {}      # key -> true: still coming together (see Raising)


const EACH := 6.0              # milliseconds of a frame for a house that is being pulled
var _held := false             # one is: its pieces are drawn singly, and a few at a time
var _rests := false            # and once they're all there, with the others again
var _loose := {}
var _queue := {}               # key -> true: to be drawn, or drawn again
var _again := {}               # roofs to be drawn again, with what is under them painted
var _soft := {}                # cells to put together one by one, with what is in them still showing


var _painted := {}
var _beside := false
var _stale := {}               # storey -> a roof that was taken out of it: the others look again once
var _roofs := {}  # keys of smart roof tiles drawn  # key -> paint the node was built with


func _ready() -> void:
	Structures.piece_added.connect(_on_added)
	Structures.piece_removed.connect(_on_removed)
	Structures.piece_changed.connect(_on_changed)
	Structures.many_added.connect(_on_many)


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
	var cottage := material == "cottage"
	if cottage and paint == "":
		floor_mat = surface(BOARDS, key, c.floor)
	if type.begins_with("wall"):
		var in_a := 3 if p.get("indoors", "") == "a" else 0   # no moss or dirt on wallpaper
		var in_b := 3 if p.get("indoors", "") == "b" else 0
		var faces := {
			"a": surface(paint, key, c.wall, in_a), "b": surface(p.get("paint_b", ""), key + "b", c.wall, in_b),
			"a_low": surface(p.paint_low, key + "l", c.wall, in_a) if p.get("paint_low", "") != "" else null,
			"b_low": surface(p.paint_b_low, key + "bl", c.wall, in_b) if p.get("paint_b_low", "") != "" else null,
		}
		if cottage and (type == "wall" or CottageKit.HOLES.has(type)):
			var plain: bool = paint == "" and p.get("paint_b", "") == "" and faces.a_low == null and faces.b_low == null
			CottageKit.wall(root, type, faces, plain, 1.0 if int(p.get("dir", 0)) < 2 else -1.0, key)
			return root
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
		"block_stairs" when cottage:
			CottageKit.steps(root, key)
		"block_stairs":
			_box(root, Vector3(B, B / 2, B), Vector3(0, B / 4, 0), block_color, key, 1.0, block_mat)
			_box(root, Vector3(B / 2, B / 2, B), Vector3(B / 4, B * 0.75, 0), block_color, key, 1.0, block_mat)
		"foundation_thin", "foundation", "foundation_thick":
			var thick: float = Structures.PIECES[type].thickness
			if key.begins_with("tile|"):
				# On a slope the slab reaches down to the lowest corner of the ground, so it never floats.
				var tx := key.get_slice("|", 1).to_int() * T
				var tz := key.get_slice("|", 3).to_int() * T
				var low := INF
				for corner in [Vector2(0, 0), Vector2(T, 0), Vector2(0, T), Vector2(T, T), Vector2(T, T) / 2.0]:
					low = minf(low, SkyIslands.ground(tx + corner.x, tz + corner.y))
				thick = clampf(key.get_slice("|", 2).to_int() * Structures.STOREY + 0.03 - low + 0.3, thick, 12.0)
				if cottage:
					var back := Basis(Vector3.UP, (int(p.get("dir", 0)) - 1) * PI / 2.0)
					var open := _open_sides(key)
					var drops := open.filter(func(d: Vector2i) -> bool: return _drops(key, d))
					if not drops.is_empty():
						CottageKit.veranda(root, drops, back, key)
					if thick > (1.3 if open.is_empty() else STILTS):
						_box(root, Vector3(T, 0.55, T), Vector3(0, 0.03 - 0.275, 0), c.floor, key, 1.0, floor_mat)
						CottageKit.stilts(root, open, back, key)
						return root
			_box(root, Vector3(T, thick, T), Vector3(0, 0.03 - thick / 2.0, 0), c.floor, key, 1.0, floor_mat)
			if cottage:
				CottageKit.plinth(root, thick, _open_sides(key), Basis(Vector3.UP, (int(p.get("dir", 0)) - 1) * PI / 2.0), key)
				return root
			_box(root, Vector3(T + 0.06, 0.12, T + 0.06), Vector3(0, -0.06, 0), c.trim, "")
		"floor":
			_box(root, Vector3(T, 0.208, T), Vector3(0, -0.096, 0), c.floor, key, 1.0, floor_mat)   # a hair above the tops of the walls under it, or the two flicker
		"roof_auto", "roof_hip":
			_build_roof(root, type, key, surface(paint, key, c.roof, 2), surface(p.get("paint_b", ""), key + "b", c.wall), c.trim, p.get("roof_tiles", {}), p.get("tile", Vector2i.ZERO), cottage and type == "roof_auto", paint)
		"roof_flat":
			_box(root, Vector3(T, 0.24, T), Vector3(0, 0.12, 0), c.roof, key, 1.0, surface(paint, key, c.floor))
			var parapet := surface(p.get("paint_b", ""), key + "b", c.wall)
			var here := Vector2i.ZERO
			var level := ""
			if key != "":
				here = Vector2i(key.get_slice("|", 1).to_int(), key.get_slice("|", 3).to_int())
				level = key.get_slice("|", 2)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = here + d
				if key != "" and Structures.pieces.get("tile|%d|%s|%d" % [n.x, level, n.y], {}).get("type", "") == "roof_flat":
					continue
				var long := Vector3(T + 0.2, 0.5, 0.2) if d.y != 0 else Vector3(0.2, 0.5, T + 0.2)
				_box(root, long, Vector3(d.x * T / 2, 0.45, d.y * T / 2), c.wall, key, 1.0, parapet)
				_box(root, long + Vector3(0.08, -0.4, 0.08), Vector3(d.x * T / 2, 0.73, d.y * T / 2), c.trim, "")
		"roof_cone":
			var cone := CylinderMesh.new()
			cone.rings = 0
			cone.top_radius = 0.0
			cone.bottom_radius = T * 0.66
			cone.height = 4.6
			cone.radial_segments = 8
			cone.rings = 1
			_shape(root, cone, Vector3(0, 2.3, 0), c.roof, key, 1.0, surface(paint, key, c.roof))
			var tip := CylinderMesh.new()
			tip.rings = 0
			tip.top_radius = 0.0
			tip.bottom_radius = 0.08
			tip.height = 0.9
			_shape(root, tip, Vector3(0, 5.0, 0), Color("e8c060"), "")
			var ball := SphereMesh.new()
			ball.radial_segments = 16
			ball.rings = 8
			ball.radius = 0.13
			ball.height = 0.26
			_shape(root, ball, Vector3(0, 4.62, 0), Color("e8c060"), "")
		"chimney" when cottage:
			var over := "block|%s|%d|%s" % [key.get_slice("|", 1), key.get_slice("|", 2).to_int() + 1, key.get_slice("|", 3)]
			var top: bool = key == "" or Structures.pieces.get(over, {}).get("type", "") != "chimney"
			CottageKit.chimney(root, key, top)
			if top and key != "":
				var smoke := _smoke()
				smoke.position.y += 0.4
				root.add_child(smoke)
		"chimney":
			var brick := Motifs.material("brick", Color("b5654f"), Color("f4e6dc"))
			_box(root, Vector3(0.8, B, 0.8), Vector3(0, B / 2, 0), Color("b5654f"), key, 1.0, brick)
			_box(root, Vector3(0.95, 0.12, 0.95), Vector3(0, B - 0.06, 0), c.trim, "")
			if key != "":
				var above := "block|%s|%d|%s" % [key.get_slice("|", 1), key.get_slice("|", 2).to_int() + 1, key.get_slice("|", 3)]
				if Structures.pieces.get(above, {}).get("type", "") != "chimney":
					root.add_child(_smoke())
		"opening":
			CottageKit.opening(root, key)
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
		"stairs" when p.get("side", 0) != 0:
			CottageKit.flight(root, p.side, key)
		"landing":
			_box(root, Vector3(T, 0.208, T / 2 + 0.5), Vector3(0, -0.096, -int(p.side) * (T / 4 - 0.25)), c.floor, key, 1.0, floor_mat)
			CottageKit.balustrade(root, p.side, p.get("open", false), key)
		"stairs" when cottage:
			CottageKit.stairs(root, key)
		"stairs":
			var steps := 10
			for i in steps:
				var h := (i + 1) * S / steps
				_box(root, Vector3(T / steps, h, 1.6), Vector3(-T / 2 + (i + 0.5) * T / steps, h / 2, 0), c.floor, "", 1.0, floor_mat)
			if key != "":
				# One smooth ramp collider so walking up doesn't snag on every step.
				_add_collider(root, CottageKit.slope(-0.8, 0.8), Vector3.ZERO, key)
		"ramp":
			var ramp_mesh := PrismMesh.new()
			ramp_mesh.size = Vector3(T, S, T)
			ramp_mesh.left_to_right = 1.0
			_shape(root, ramp_mesh, Vector3(0, S / 2, 0), c.floor, "", 1.0, floor_mat)
			if key != "":
				_add_collider(root, CottageKit.slope(-T / 2, T / 2), Vector3.ZERO, key)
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


## Soft grey puffs drifting up from a chimney.
static func _smoke() -> GPUParticles3D:
	var smoke := GPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 4.0
	smoke.position = Vector3(0, B + 0.1, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0.15, 0.05, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	pm.scale_curve = grow_tex
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.7))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	smoke.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	puff.radial_segments = 10
	puff.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ece8f2")
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mat
	smoke.draw_pass_1 = puff
	return smoke


static func _column(radius: float, height: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.rings = 0
	cm.top_radius = radius
	cm.bottom_radius = radius * 1.1
	cm.height = height
	cm.radial_segments = 12
	return cm


## Smart roofs: tiles of one roof type on one level join their 4-neighbours. The group splits into
## rectangles, biggest first (an L becomes a main roof plus a wing); each rectangle is a gable or,
## for "roof_hip", a hipped roof with its ridge along the longer side. Each tile draws its own part
## of that surface, sampled on a 0.5 m grid so creases fall on cell diagonals, plus eaves and the
## triangle of gable wall where a gable ends.
## `tiles` (with `start`) stands in for the saved pieces: the town's buildings use it.
static func _build_roof(root: Node3D, type: String, key: String, mat: Material, gable_mat: Material, trim: Color, tiles := {}, start := Vector2i.ZERO, cottage := false, paint := "") -> void:
	var tile := start
	var group := tiles.duplicate()
	if tiles.is_empty() and key != "":
		var s := key.split("|")
		tile = Vector2i(s[1].to_int(), s[3].to_int())
		group[tile] = true
		var todo: Array[Vector2i] = [tile]
		while not todo.is_empty():
			var t: Vector2i = todo.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = t + d
				if not group.has(n) and Structures.pieces.get("tile|%d|%s|%d" % [n.x, s[2], n.y], {}).get("type", "") == type:
					group[n] = true
					todo.append(n)
	group[tile] = true
	if not cottage:
		var whole: Rect2i = _roof_rects(group)[tile]
		_roof_part(root, type, key, mat, gable_mat, trim, tile, whole, whole.size.x >= whole.size.y, cottage, paint)
		return
	var parts := _wings(group, key.get_slice("|", 2).to_int() - 1 if key != "" else -1)
	var own: Dictionary = parts.filter(func(p: Dictionary) -> bool: return p.rect.has_point(tile))[0]
	var over := parts.filter(func(p: Dictionary) -> bool: return is_same(p.over, own) and p.reach.has_point(tile))
	var shut := []                 # the sides where the roof goes on into another, or up against a wall
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := tile + d
		if own.toward == d and own.over.rect.has_point(n) or parts.any(func(p: Dictionary) -> bool: return is_same(p.over, own) and p.rect.has_point(n) and p.reach != p.rect):
			shut.append(d)
		elif key != "":
			var s := key.split("|")
			var edge := "edge|%d|%s|%d|%d" % [tile.x + maxi(d.x, 0), s[2], tile.y + maxi(d.y, 0), absi(d.x)]
			if String(Structures.pieces.get(edge, {}).get("type", "")).begins_with("wall"):
				shut.append(d)
	var under := func(x: float, z: float) -> bool:
		return over.any(func(p: Dictionary) -> bool: return _roof_height(p, x, z) > _roof_height(own, x, z) + 0.12)
	_roof_part(root, type, key, mat, gable_mat, trim, tile, own.rect, own.x, cottage, paint, shut, under if not over.is_empty() else Callable())
	if key != "":
		_stand(root, key, own.rect, group)
	for p: Dictionary in over:
		var main := func(x: float, z: float) -> float: return _roof_height(own, x, z)
		_roof_part(root, type, key, mat, gable_mat, trim, tile, p.reach, p.x, cottage, paint, [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)], Callable(), main)


## Posts under the edge of a roof where there is no wall.
static func _stand(root: Node3D, key: String, rect: Rect2i, group: Dictionary) -> void:
	var s := key.split("|")
	var tile := Vector2i(s[1].to_int(), s[3].to_int())
	var l := s[2].to_int()
	for d: Vector2i in HousePlan.SIDES:
		if group.has(tile + d) or Structures.pieces.has("edge|%d|%d|%d|%d" % [tile.x + maxi(d.x, 0), l - 1, tile.y + maxi(d.y, 0), absi(d.x)]):
			continue
		var deep := 0.0
		if not Structures.pieces.has("tile|%d|%d|%d" % [tile.x, l - 1, tile.y]):
			deep = clampf((l - 1) * Structures.STOREY - SkyIslands.ground((tile.x + 0.5 + d.x * 0.5) * T, (tile.y + 0.5 + d.y * 0.5) * T) + 0.3, 0.0, 9.0)
		var right := Vector2i(d.y, -d.x)
		CottageKit.bare_frame(root, d, deep, not group.has(tile + right), key)


## How high a part of a roof is over a point, as if it went on for ever along its ridge.
static func _roof_height(part: Dictionary, x: float, z: float) -> float:
	var lo: float = (part.rect.position.y if part.x else part.rect.position.x) * T
	var hi: float = (part.rect.end.y if part.x else part.rect.end.x) * T
	return ROOF_PITCH * ((hi - lo) / 2.0 - absf((z if part.x else x) - (lo + hi) / 2.0))


## What a roof is made of: {rect, x (its ridge runs along X), over (the part that it runs into), toward (where
## that is), reach (the tiles that it covers, some of the other's among them)}.
static func _wings(group: Dictionary, storey: int) -> Array:
	var out := []
	var all := []
	var rest := group.duplicate()
	while not rest.is_empty():                       # every house by itself
		var one := HouseShape.room(rest.keys()[0], storey, func(t: Vector2i) -> bool: return rest.has(t))
		for t: Vector2i in one:
			rest.erase(t)
		for r: Rect2i in _roof_rects(one).values():
			if not r in all:
				all.append(r)
	all.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.get_area() > b.get_area() or a.get_area() == b.get_area() and a.position < b.position)
	for r: Rect2i in all:
		var part := {"rect": r, "x": r.size.x >= r.size.y, "over": {}, "toward": Vector2i.ZERO, "reach": r}
		for main: Dictionary in out:
			var m: Rect2i = main.rect
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var axis := 0 if d.x != 0 else 1
				var touches := r.end[axis] == m.position[axis] if d[axis] > 0 else r.position[axis] == m.end[axis]
				if not part.over.is_empty() or not touches or r.position[1 - axis] < m.position[1 - axis] or r.end[1 - axis] > m.end[1 - axis]:
					continue
				var into_eave: bool = main.x != (axis == 0)
				if into_eave and r.size[1 - axis] > m.size[axis]:
					continue
				part.x = axis == 0
				part.over = main
				part.toward = d
				if into_eave:
					var far := ceili(r.size[1 - axis] / 2.0)
					part.reach.size[axis] += far
					if d[axis] < 0:
						part.reach.position[axis] -= far
		out.append(part)
	return out


## One tile of a roof whose ridge runs down the middle of `rect`. `shut` are sides without an eave or a gable,
## `hole` says where another part is over it, and `main` how high the roof is that this one runs into.
static func _roof_part(root: Node3D, type: String, key: String, mat: Material, gable_mat: Material, trim: Color, tile: Vector2i, rect: Rect2i, along_x: bool, cottage: bool, paint: String, shut := [], hole := Callable(), main := Callable()) -> void:
	var hip := type == "roof_hip"
	var across := Vector2i(0, 1) if along_x else Vector2i(1, 0)
	var along := Vector2i(1, 0) if along_x else Vector2i(0, 1)
	var a_lo := float(rect.position.y if along_x else rect.position.x) * T
	var a_hi := float(rect.end.y if along_x else rect.end.x) * T
	var r_lo := float(rect.position.x if along_x else rect.position.y) * T
	var r_hi := float(rect.end.x if along_x else rect.end.y) * T
	var ridge := (a_lo + a_hi) / 2.0
	var half := (a_hi - a_lo) / 2.0
	var top_y := ROOF_PITCH * half
	var a0 := float(tile.y if along_x else tile.x) * T
	var a1 := a0 + T
	var r0 := float(tile.x if along_x else tile.y) * T
	var r1 := r0 + T
	var side_eave := func(d: Vector2i) -> bool: return not rect.has_point(tile + d) and not d in shut
	var end0: bool = side_eave.call(-along)
	var end1: bool = side_eave.call(along)
	var ea0 := a0 - (ROOF_EAVE if side_eave.call(-across) else 0.0)
	var ea1 := a1 + (ROOF_EAVE if side_eave.call(across) else 0.0)
	var end_eave := ROOF_EAVE if hip else 0.25
	var er0 := r0 - (end_eave if end0 else 0.0)
	var er1 := r1 + (end_eave if end1 else 0.0)
	var mid := Vector2((tile.x + 0.5) * T, (tile.y + 0.5) * T)
	var lift := CottageKit.LIFT if cottage else 0.0
	var at := func(r: float, a: float, y: float) -> Vector3:
		y += lift
		return Vector3(r - mid.x, y, a - mid.y) if along_x else Vector3(a - mid.x, y, r - mid.y)
	var h := func(r: float, a: float) -> float:
		var y := ROOF_PITCH * (half - absf(a - ridge))
		if hip:
			y = minf(y, ROOF_PITCH * minf(r - r_lo, r_hi - r))
		if main.is_valid():
			y = maxf(y, (main.call(r, a) if along_x else main.call(a, r)) + 0.02)
		return y
	var slant := sqrt(1.0 + ROOF_PITCH * ROOF_PITCH)
	var axis_r := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var axis_a := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var rs := _steps(er0, er1, r0, r1)
	var as_ := _steps(ea0, ea1, a0, a1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rs.size() - 1:
		for j in as_.size() - 1:
			var c := [Vector2(rs[i], as_[j]), Vector2(rs[i + 1], as_[j]), Vector2(rs[i + 1], as_[j + 1]), Vector2(rs[i], as_[j + 1])]
			if hole.is_valid() and c.all(func(q: Vector2) -> bool: return hole.call(q.x, q.y) if along_x else hole.call(q.y, q.x)):
				continue
			var hs := c.map(func(q: Vector2) -> float: return h.call(q.x, q.y))
			var centre: float = h.call((rs[i] + rs[i + 1]) / 2.0, (as_[j] + as_[j + 1]) / 2.0)
			var tris := [[0, 1, 2], [0, 2, 3]] if absf((hs[0] + hs[2]) / 2.0 - centre) <= absf((hs[1] + hs[3]) / 2.0 - centre) else [[0, 1, 3], [1, 2, 3]]
			for tri in tris:
				for drop in [0.0, ROOF_THICK]:
					var v := []
					var uv := []
					for k in tri:
						v.append(at.call(c[k].x, c[k].y, hs[k] - drop))
					var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
					var runs_along := absf(n.dot(axis_a)) >= absf(n.dot(axis_r))
					for k in tri:
						uv.append(Vector2(c[k].x if runs_along else c[k].y, (top_y - hs[k]) / ROOF_PITCH * slant))
					_tri(st, v, uv, Vector3.UP if drop == 0.0 else Vector3.DOWN)
	# Edge strips where this tile's roof stops: eaves and gable ends.
	for edge in [[er0, true, -1.0], [er1, true, 1.0], [ea0, false, -1.0], [ea1, false, 1.0]]:
		var fixed: float = edge[0]
		if fixed == r0 or fixed == r1 or fixed == a0 or fixed == a1:
			continue
		var steps: Array = as_ if edge[1] else rs
		for i in steps.size() - 1:
			var p: Array = [[fixed, steps[i]], [fixed, steps[i + 1]]] if edge[1] else [[steps[i], fixed], [steps[i + 1], fixed]]
			var y0: float = h.call(p[0][0], p[0][1])
			var y1: float = h.call(p[1][0], p[1][1])
			_quad(st, [at.call(p[0][0], p[0][1], y0), at.call(p[1][0], p[1][1], y1), at.call(p[1][0], p[1][1], y1 - ROOF_THICK), at.call(p[0][0], p[0][1], y0 - ROOF_THICK)],
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1)], (axis_r if edge[1] else axis_a) * edge[2])
	st.index()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = surface("8a6448:0.0:planks:5a3d2c", key, trim) if cottage else mat
	root.add_child(mi)
	if key != "":
		_add_collider(root, mesh.create_trimesh_shape(), Vector3.ZERO, key)
	if cottage:
		var hidden := func(r: float, a: float) -> bool:
			var x := r if along_x else a
			var z := a if along_x else r
			return hole.is_valid() and hole.call(x, z) or main.is_valid() and main.call(x, z) > ROOF_PITCH * (half - absf(a - ridge)) + 0.06
		CottageKit.roof(root, at, [r0, r1], [a0, a1], [end0, end1], [side_eave.call(-across), side_eave.call(across)], ridge, a_lo, a_hi, ROOF_PITCH, paint, key, hidden, main.is_valid())
	if hip:
		return
	# Gable ends: the triangle of wall under the roof where the ridge line stops.
	var inner := [a0]
	if a0 < ridge and ridge < a1:
		inner.append(ridge)
	inner.append(a1)
	for r in ([r0] if end0 else []) + ([r1] if end1 else []):
		var gable := SurfaceTool.new()
		gable.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-WALL / 2, WALL / 2]:
			for i in inner.size() - 1:
				var p0: float = inner[i]
				var p1: float = inner[i + 1]
				_quad(gable, [at.call(r + side, p0, 0.0), at.call(r + side, p1, 0.0), at.call(r + side, p1, maxf(h.call(r, p1) - ROOF_THICK, 0.01)), at.call(r + side, p0, maxf(h.call(r, p0) - ROOF_THICK, 0.01))],
					[Vector2(p0, 0), Vector2(p1, 0), Vector2(p1, 1), Vector2(p0, 1)], axis_r * signf(side))
		if a0 <= ridge and ridge <= a1:
			_box(root, Vector3(0.18, 0.18, 0.18), at.call(r, ridge, top_y + 0.02), trim, "")
		var gmi := MeshInstance3D.new()
		gable.index()   # like the walls: they are joined to those of the same colour, and unindexed ones would be lost there
		gmi.mesh = gable.commit()
		gmi.material_override = gable_mat
		if cottage and key != "":                       # painted like the wall under it
			var s := key.split("|")
			var last := 1 if r == r1 else 0
			var below: Dictionary = Structures.pieces.get("edge|%d|%d|%d|%d" % [tile.x + (last if along_x else 0), s[2].to_int() - 1, tile.y + (0 if along_x else last), 1 if along_x else 0], {})
			var its: String = below.get("paint" if last == 1 else "paint_b", "")
			if its != "" and Structures.pieces.get(key, {}).get("paint_b", "") == "":
				gmi.material_override = surface(its, key + "b", COLORS.cottage.wall)
		root.add_child(gmi)
		if key != "":
			_add_collider(root, gmi.mesh.create_trimesh_shape(), Vector3.ZERO, key)


const STILTS := 2.7            # a cottage's foot is stone down to here, and past it oak


## Whether a floor without a roof has to have a rail on that side: it's a step too deep, and no stairs go down.
static func _drops(key: String, d: Vector2i) -> bool:
	var s := key.split("|")
	var x := s[1].to_int()
	var l := s[2].to_int()
	var z := s[3].to_int()
	if Structures.pieces.get("tile|%d|%d|%d" % [x, l + 1, z], {}).get("type", "") in ROOF_TYPES or not HouseShape.storeys(Vector2i(x, z)).is_empty():
		return false
	if not HousePlan.SIDES.any(func(o: Vector2i) -> bool: return not HouseShape.storeys(Vector2i(x, z) + o).is_empty()):
		return false                                       # only by a house; anywhere else she may want to jump
	if Structures.pieces.has("edge|%d|%d|%d|%d" % [x + maxi(d.x, 0), l, z + maxi(d.y, 0), absi(d.x)]) or Structures.pieces.has("fill|%d|%d|%d" % [x + d.x, l - 1, z + d.y]):
		return false
	return l * Structures.STOREY - SkyIslands.ground((x + 0.5 + d.x * 0.75) * T, (z + 0.5 + d.y * 0.75) * T) > 0.7


## The sides of a foundation where no other goes on at the same height.
static func _open_sides(key: String) -> Array:
	var all := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var s := key.split("|")
	return all if s.size() < 4 else all.filter(func(d: Vector2i) -> bool:
		return not Structures.is_foundation(Structures.pieces.get("tile|%d|%s|%d" % [s[1].to_int() + d.x, s[2], s[3].to_int() + d.y], {}).get("type", "")))


## Rectangles a roof group splits into, biggest first. Returns tile -> its rectangle.
static func _roof_rects(group: Dictionary) -> Dictionary:
	var left := group.duplicate()
	var out := {}
	while not left.is_empty():
		var best := Rect2i()
		var best_area := 0
		for t: Vector2i in left:
			var w := 0
			while left.has(t + Vector2i(w, 0)):
				w += 1
			var rows := 0
			while true:
				var run := 0
				while run < w and left.has(t + Vector2i(run, rows)):
					run += 1
				if run == 0:
					break
				w = mini(w, run)
				rows += 1
				if w * rows > best_area:
					best_area = w * rows
					best = Rect2i(t, Vector2i(w, rows))
		for x in range(best.position.x, best.end.x):
			for y in range(best.position.y, best.end.y):
				left.erase(Vector2i(x, y))
				out[Vector2i(x, y)] = best
	return out


## Sample points from `lo` to `hi`: the ends, plus every 0.5 m strictly inside the tile span.
static func _steps(lo: float, hi: float, t0: float, t1: float) -> Array:
	var out := [lo]
	var x := t0 if t0 > lo else t0 + 0.5
	while x < hi - 0.001:
		if x > lo + 0.001:
			out.append(x)
		x += 0.5
	out.append(hi)
	return out


static func _tri(st: SurfaceTool, v: Array, uv: Array, out: Vector3) -> void:
	var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]).normalized()
	var order := [0, 2, 1] if n.dot(out) > 0.0 else [0, 1, 2]
	st.set_normal(n if n.dot(out) > 0.0 else -n)
	for i in order:
		st.set_uv(uv[i])
		st.add_vertex(v[i])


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
	cm.rings = 0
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
		bloom.radial_segments = 8
		bloom.rings = 4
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


## A house is in her hand.
func hold(keys: Array) -> void:
	_held = true
	_rests = false
	for key: String in keys:
		if _nodes.has(key) and not _loose.has(key):
			_loose[key] = true
			_dirty[_cell_of[key]] = true
			for mi in _hidden[key]:
				mi.visible = true


## And stands again.
func let_rest() -> void:
	_rests = _held


func _build_some(delta: float) -> void:
	var until := Time.get_ticks_usec() + int(maxf(EACH, 9.0 if delta < 0.03 and _queue.size() > 40 else 0.0) * 1000.0)
	while not _queue.is_empty() and Time.get_ticks_usec() < until:
		var next := ""
		var best := 9
		for key: String in _queue:
			var rank := 0 if key.begins_with("edge") else 2 if _roofs.has(key) or String(Structures.pieces.get(key, {}).get("type", "")) in ROOF_TYPES else 1
			if rank < best:
				best = rank
				next = key
				if rank == 0:
					break
		_queue.erase(next)
		if Structures.pieces.has(next):
			if _nodes.has(next):
				_nodes[next].queue_free()
				_nodes.erase(next)
			_draw(next)
	if _queue.is_empty() and _rests:
		_held = false
		_rests = false
		for key: String in _loose:
			if _cell_of.has(key):
				_soft[_cell_of[key]] = true
		_loose.clear()


## Roofs and floors that look different with what has come or gone at `key`.
func _look_again(key: String) -> void:
	if _held or Structures.fresh.has(key):
		return
	var s := key.split("|")
	var x := s[1].to_int()
	var l := s[2].to_int()
	var z := s[3].to_int()
	var some := []
	if s[0] == "edge":
		for t: Vector2i in [Vector2i(x, z), Vector2i(x, z - 1) if s[4] == "0" else Vector2i(x - 1, z)]:
			some.append_array(["tile|%d|%d|%d" % [t.x, l + 1, t.y], "tile|%d|%d|%d" % [t.x, l, t.y]])
	elif s[0] == "fill":
		for d: Vector2i in HousePlan.SIDES:
			some.append("tile|%d|%d|%d" % [x + d.x, l + 1, z + d.y])
	for other: String in some:
		if _nodes.has(other) and Structures.pieces.get(other, {}).get("material", "") == "cottage" and String(Structures.pieces[other].type) != "floor":
			_again[other] = true


func _on_added(key: String) -> void:
	_look_again(key)
	if _held and Structures.fresh.has(key):
		_queue[key] = true
	else:
		_draw(key)


func _draw(key: String, others := true) -> void:
	var p: Dictionary = Structures.pieces[key]
	var node := build_piece(p.type, p.material, key, p)
	_painted[key] = _paint_state(p)
	node.transform = Structures.piece_transform(key, p.dir)
	if p.type in ROOF_TYPES:
		node.basis = Basis()
		if not _roofs.has(key):
			_roofs[key] = true
			if others and not Structures.fresh.has(key) and not _held:
				_refresh_roofs(key)
	add_child(node)
	_nodes[key] = node
	var cell := Vector3i((node.position / MERGE_CELL).floor())
	_cell_of[key] = cell
	if _held:
		_loose[key] = true
	else:
		_dirty[cell] = true
	var hidden: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and _mergeable(mi, node):
			mi.visible = _held
			hidden.append(mi)
	_hidden[key] = hidden
	_on_changed(key)
	if Structures.is_foundation(p.type) and not _beside and not _held:
		_refresh_beside(key)


## The roofs and floors that were there before look at what came.
func _on_many(all: Dictionary) -> void:
	var levels := {}
	for key: String in all:
		if _roofs.has(key):
			levels[key.get_slice("|", 2)] = true
		if Structures.is_foundation(all[key].type):
			_refresh_beside(key, all)
	for level: String in levels:
		_stale.erase(level)
	for other: String in _roofs.keys():
		if not all.has(other) and levels.has(other.get_slice("|", 2)):
			if _held:
				if _loose.has(other):
					_queue[other] = true
				continue
			_nodes[other].queue_free()
			_nodes.erase(other)
			_on_added(other)


## A cottage's foot shows stones only where nothing goes on.
func _refresh_beside(key: String, fresh := {}) -> void:
	_beside = true
	var s := key.split("|")
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var other := "tile|%d|%s|%d" % [s[1].to_int() + d.x, s[2], s[3].to_int() + d.y]
		if _nodes.has(other) and not Structures.fresh.has(other) and not fresh.has(other) and Structures.pieces.get(other, {}).get("material", "") == "cottage" and Structures.is_foundation(Structures.pieces[other].type):
			if _held:
				_queue[other] = true
				continue
			_on_removed(other)
			_on_added(other)
	_beside = false


func _on_removed(key: String) -> void:
	_queue.erase(key)
	_look_again(key)
	if _nodes.has(key):
		_nodes[key].queue_free()
		_nodes.erase(key)
		_hidden.erase(key)
		if not _loose.erase(key):
			_dirty[_cell_of[key]] = true
		_cell_of.erase(key)
	if _roofs.has(key) and not Structures.pieces.has(key):
		_roofs.erase(key)
		_stale[key.get_slice("|", 2)] = key
	if key.begins_with("tile|") and not Structures.pieces.has(key) and not _beside:
		_refresh_beside(key)


## Roof tiles on one level shape each other, so redraw the others when one comes or goes.
func _refresh_roofs(changed: String) -> void:
	var level := changed.get_slice("|", 2)
	for other in _roofs.keys():
		if other != changed and other.get_slice("|", 2) == level and _nodes.has(other):
			if _held:
				if _loose.has(other):
					_queue[other] = true
				continue
			_nodes[other].queue_free()
			_nodes.erase(other)
			_on_added(other)


func _on_changed(key: String) -> void:
	if _painted.get(key, "") != _paint_state(Structures.pieces[key]):
		if Structures.pieces[key].material == "cottage" and Structures.is_wall(key):      # and the gable over it
			var s := key.split("|")
			for t: Vector2i in [Vector2i(0, 0), Vector2i(0, -1) if s[4] == "0" else Vector2i(-1, 0)]:
				var roof := "tile|%d|%d|%d" % [s[1].to_int() + t.x, s[2].to_int() + 1, s[3].to_int() + t.y]
				if _roofs.has(roof) and _nodes.has(roof):
					_again[roof] = true
		if _held:
			_queue[key] = true
			return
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


func _process(delta: float) -> void:
	CottageKit.evening()
	for level: String in _stale:
		_refresh_roofs(_stale[level])
	_stale.clear()
	for key: String in _again:
		if _held:
			_queue[key] = true
		elif Structures.pieces.has(key) and _nodes.has(key):
			_nodes[key].queue_free()
			_nodes.erase(key)
			_draw(key, false)
	_again.clear()
	if _held:
		_build_some(delta)
	elif not _soft.is_empty():
		var cell: Vector3i = _soft.keys()[0]
		_soft.erase(cell)
		_dirty[cell] = true
	if _dirty.is_empty():
		return
	for cell in _dirty:
		_merge_cell(cell)
	_dirty.clear()


func _mergeable(mi: MeshInstance3D, piece: Node3D) -> bool:
	var n := mi.get_parent()
	while n != null and n != piece:
		if n.name.begins_with("Hinge"):
			return false
		n = n.get_parent()
	for s in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(s)
		if mat is ShaderMaterial and mat.get_shader_parameter("mode") == 1:
			return false
	return true


func _merge_cell(cell: Vector3i) -> void:
	var to_local := global_transform.affine_inverse()
	var groups := {}  # [material, shadow] -> SurfaceTool
	for key in _cell_of:
		if _cell_of[key] != cell or raising.has(key) or _loose.has(key):
			continue
		for mi: MeshInstance3D in _hidden[key]:
			mi.visible = false
			var xform := to_local * mi.global_transform
			for s in mi.mesh.get_surface_count():
				var group := [mi.get_active_material(s), mi.cast_shadow]
				if not groups.has(group):
					groups[group] = SurfaceTool.new()
				groups[group].append_from(mi.mesh, s, xform)
	var meshes := {}  # shadow -> ArrayMesh
	for group in groups:
		if not meshes.has(group[1]):
			meshes[group[1]] = ArrayMesh.new()
		groups[group].commit(meshes[group[1]])
		meshes[group[1]].surface_set_material(meshes[group[1]].get_surface_count() - 1, group[0])
	for old in _merged.get(cell, []):
		old.queue_free()
	var out := []
	for shadow in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[shadow]
		mi.cast_shadow = shadow
		add_child(mi)
		out.append(mi)
	_merged[cell] = out


func _paint_state(p: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [p.type, p.get("paint", ""), p.get("paint_b", ""), p.get("paint_low", ""), p.get("paint_b_low", "")]
