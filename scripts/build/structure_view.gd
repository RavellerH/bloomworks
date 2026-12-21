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


var _painted := {}  # key -> paint the node was built with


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
static func surface(paint: String, key: String, fallback: Color, roof := false) -> Material:
	if paint == "":
		return Palette.toon(fallback)
	var parts := paint.split(":")
	if parts.size() > 2 and parts[2] != "":
		var accent := Color(parts[3]) if parts.size() > 3 else Color("f4e6dc")
		return Motifs.material(parts[2], paint_color(paint, key), accent, roof)
	return Palette.toon(paint_color(paint, key))


## `paint_b` is the back face of a wall (local −Z), so inside and outside can differ.
static func build_piece(type: String, material: String, key := "", paint := "", paint_b := "") -> Node3D:
	var root := Node3D.new()
	var c: Dictionary = COLORS[material]
	var floor_mat := surface(paint, key, c.floor)
	var wall_a := surface(paint, key, c.wall)
	var wall_b := surface(paint_b, key + "b", c.wall)
	var block_color: Color = paint_color(paint, key) if paint != "" else c.block
	if key != "":
		var shade := (float(hash(key) % 9) / 8.0 - 0.5) * 2.0 * BLOCK_JITTER
		block_color = block_color.lightened(shade) if shade > 0.0 else block_color.darkened(-shade)
	var block_mat: Material = _block_material(material, block_color)
	if paint.split(":").size() > 2:
		block_mat = surface(paint, key, c.block)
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
		"wall":
			_wall(root, Vector3(T, S, WALL), Vector3(0, S / 2, 0), wall_a, wall_b, key)
			_box(root, Vector3(T, 0.25, WALL + 0.04), Vector3(0, 0.125, 0), c.trim, "")
		"wall_window":
			var gap := 1.4
			var side := (T - gap) / 2
			_wall(root, Vector3(side, S, WALL), Vector3(-(gap + side) / 2, S / 2, 0), wall_a, wall_b, key)
			_wall(root, Vector3(side, S, WALL), Vector3((gap + side) / 2, S / 2, 0), wall_a, wall_b, key)
			_wall(root, Vector3(gap, 1.1, WALL), Vector3(0, 0.55, 0), wall_a, wall_b, key)
			_wall(root, Vector3(gap, S - 2.2, WALL), Vector3(0, (S + 2.2) / 2, 0), wall_a, wall_b, key)
			_box(root, Vector3(gap, 1.1, 0.05), Vector3(0, 1.65, 0), GLASS, key, 0.45)
			_box(root, Vector3(gap + 0.2, 0.1, WALL + 0.12), Vector3(0, 1.1, 0), c.trim, "")
		"wall_door":
			var gap := 1.2
			var side := (T - gap) / 2
			var height := 2.3
			_wall(root, Vector3(side, S, WALL), Vector3(-(gap + side) / 2, S / 2, 0), wall_a, wall_b, key)
			_wall(root, Vector3(side, S, WALL), Vector3((gap + side) / 2, S / 2, 0), wall_a, wall_b, key)
			_wall(root, Vector3(gap, S - height, WALL), Vector3(0, (S + height) / 2, 0), wall_a, wall_b, key)
			var hinge := Node3D.new()
			hinge.name = "Hinge"
			hinge.position = Vector3(-gap / 2, 0, 0)
			root.add_child(hinge)
			_box(hinge, Vector3(gap, height, 0.08), Vector3(gap / 2, height / 2, 0), c.trim, key)
		"roof":
			var prism := PrismMesh.new()
			prism.size = Vector3(T, ROOF_RISE, T)
			prism.left_to_right = 1.0
			_shape(root, prism, Vector3(0, ROOF_RISE / 2, 0), c.roof, key, 1.0, surface(paint, key, c.roof, true))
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


static func _wall(parent: Node3D, size: Vector3, center: Vector3, a: Material, b: Material, key: String) -> void:
	var half := Vector3(size.x, size.y, size.z / 2)
	_box(parent, half, center + Vector3(0, 0, size.z / 4), Color.WHITE, key, 1.0, a)
	_box(parent, half, center - Vector3(0, 0, size.z / 4), Color.WHITE, key, 1.0, b)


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
	var node := build_piece(p.type, p.material, key, p.get("paint", ""), p.get("paint_b", ""))
	_painted[key] = _paint_state(p)
	node.transform = Structures.piece_transform(key, p.dir)
	add_child(node)
	_nodes[key] = node
	_on_changed(key)


func _on_removed(key: String) -> void:
	if _nodes.has(key):
		_nodes[key].queue_free()
		_nodes.erase(key)


func _on_changed(key: String) -> void:
	if _painted.get(key, "") != _paint_state(Structures.pieces[key]):
		_on_removed(key)
		_on_added(key)
		return
	var hinge: Node3D = _nodes[key].get_node_or_null("Hinge")
	if hinge:
		hinge.rotation_degrees.y = DOOR_OPEN_DEG if Structures.pieces[key].open else 0.0


func _paint_state(p: Dictionary) -> String:
	return "%s|%s" % [p.get("paint", ""), p.get("paint_b", "")]
