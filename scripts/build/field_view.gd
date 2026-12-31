class_name FieldView
extends Node3D
## How Fields look: rows of what grows, a fence round it that's open where a basket stands, and a round of stone
## before each opening for whoever picks. Everything of one kind in a field is drawn at once.

const MODELS := "res://assets/sites/%s.glb"
const FAR := 110.0
const DETAIL := 9.0            # and single grains of wheat from here
const PATCH := 4.0
const NEAR := 45.0             # what's in a basket is seen from here

var foliage: Node
var player: Node3D

var _nodes := {}               # id -> Node3D
var _growing := false
var _look := 0.0
static var _fence: Array = []


func _ready() -> void:
	Fields.view = self
	for id: int in Fields.all:
		changed(id, {})


## The next one comes up out of the ground, rather than being there.
func grow() -> void:
	_growing = true


func changed(id: int, was: Dictionary) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)
	var f: Dictionary = Fields.all.get(id, {})
	if not was.is_empty() and (f.is_empty() or Fields.rect(f) != Fields.rect(was)):
		_plants(was, false)
	if f.is_empty():
		return
	_plants(f, true)
	var node := Node3D.new()
	_nodes[id] = node
	add_child(node)
	var r := Fields.rect(f)
	var middle := (Vector2(r.position) + Vector2(r.size) * 0.5) * Factory.CELL
	node.position = Vector3(middle.x, Island.height(middle.x, middle.y), middle.y)
	var fence := Node3D.new()
	fence.name = "Fence"
	node.add_child(fence)
	_many(fence, _fence_parts(), _rails(f, node.position), FAR, true)
	_solid(fence, f, node.position)
	var crop := Node3D.new()
	crop.name = "Crop"
	node.add_child(crop)
	var def: Dictionary = Fields.CROPS[f.crop]
	var beds: Array[Transform3D] = []
	var spots: Array[Transform3D] = []
	if not def.has("pen"):
		spots = _rows(f, node.position, beds)
	if def.has("pen"):
		var pen := PenView.new()
		pen.field = f
		pen.id = id
		pen.player = player
		crop.add_child(pen)
		pen.settle(node.position)
	elif f.crop == "wheat":
		wheat(crop, spots, FAR)
	else:
		_many(crop, _parts(f.crop), spots, FAR, true)
	if def.has("soil"):
		_many(crop, _parts("soil"), beds, FAR, false)
	var those := Fields.points_of(f)
	for k in those.size():
		_basket(node, f, k, those[k])
	if _growing:
		_growing = false
		fence.scale.y = 0.02
		crop.scale.y = 0.02
		var up := create_tween()
		up.tween_property(fence, "scale:y", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		up.tween_property(crop, "scale:y", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## What grew there by itself makes room, or comes back.
func _plants(f: Dictionary, gone: bool) -> void:
	if foliage == null:
		return
	var r := Fields.rect(f)
	foliage._clear(Rect2(Vector2(r.position) * Factory.CELL, Vector2(r.size) * Factory.CELL).grow(0.5), gone)
	for cell in Fields.points_of(f):
		foliage._clear(Rect2(Vector2(cell) * Factory.CELL, Vector2.ONE * Factory.CELL), gone)


## Where each plant stands, from the middle of the field. The rows run across from the baskets.
func _rows(f: Dictionary, from: Vector3, beds: Array[Transform3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var def: Dictionary = Fields.CROPS[f.crop]
	var r := Fields.rect(f)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([r.position, f.crop])
	var corner := Vector2(r.position) * Factory.CELL + Vector2.ONE * 0.35
	var size := Vector2(r.size) * Factory.CELL - Vector2.ONE * 0.7
	var rows := int(size.y / def.row)
	var n := int(size.x / def.gap)
	var free: Array[Vector2] = []
	for cell in Fields.points_of(f):
		free.append(_stand(f, cell))
	for i in rows:
		var z: float = corner.y + (i + 0.5) * size.y / rows
		for k in n:
			var p := Vector2(corner.x + (k + 0.5) * size.x / n + rng.randf_range(-0.09, 0.09), z + rng.randf_range(-0.07, 0.07))
			var turn := rng.randf() * TAU
			var large: float = rng.randf_range(0.84, 1.16) * def.size
			if free.any(func(q: Vector2) -> bool: return q.distance_to(p) < 0.95):
				continue
			var y := Island.height(p.x, p.y) + (0.10 if def.has("soil") else -0.03)
			out.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * large), Vector3(p.x, y, p.y) - from))
		if def.has("soil"):
			for k in int(size.x):
				var x: float = corner.x + (k + 0.5) * size.x / int(size.x)
				if free.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(x, z)) < 1.0):
					continue
				var a := Island.height(x - 0.5, z)
				var b := Island.height(x + 0.5, z)
				beds.append(Transform3D(Basis(Vector3.BACK, atan2(b - a, 1.0)), Vector3(x, (a + b) / 2.0, z) - from))
	return out


## The middle of a basket: in the opening of the fence, so a gatherer has its square to itself.
func _stand(f: Dictionary, cell: Vector2i) -> Vector2:
	var w := Factory.cell_to_world(cell)
	var into := -Vector2(Fields.SIDES[int(f.side)])
	return Vector2(w.x, w.z) + into * 1.55


## [the middle of each length of fence, which way it runs] all round, but for the openings.
func _lengths(f: Dictionary) -> Array:
	var out := []
	var r := Fields.rect(f)
	var open := Fields.points_of(f)
	for x in r.size.x:
		for side: int in [0, 2]:
			var cell := Vector2i(r.position.x + x, r.position.y - 1 if side == 0 else r.end.y)
			if not (side == int(f.side) and cell in open):
				out.append([Vector2(cell.x + 0.5, r.position.y if side == 0 else r.end.y) * Factory.CELL, Vector2.RIGHT])
	for z in r.size.y:
		for side: int in [1, 3]:
			var cell := Vector2i(r.end.x if side == 1 else r.position.x - 1, r.position.y + z)
			if not (side == int(f.side) and cell in open):
				out.append([Vector2(r.end.x if side == 1 else r.position.x, cell.y + 0.5) * Factory.CELL, Vector2.DOWN])
	return out


func _rails(f: Dictionary, from: Vector3) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for one: Array in _lengths(f):
		var a: Vector2 = one[0] - one[1]
		var b: Vector2 = one[0] + one[1]
		var ya := Island.height(a.x, a.y)
		var yb := Island.height(b.x, b.y)
		out.append(Transform3D(Basis(Vector3.UP, -one[1].angle()) * Basis(Vector3.BACK, atan2(yb - ya, 2.0)), Vector3(one[0].x, (ya + yb) / 2.0 - 0.05, one[0].y) - from))
	return out


func _solid(to: Node3D, f: Dictionary, from: Vector3) -> void:
	var body := StaticBody3D.new()
	for at in _rails(f, from):
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(2.0, 1.0, 0.12)
		shape.transform = at * Transform3D(Basis(), Vector3(0, 0.5, 0))
		body.add_child(shape)
	to.add_child(body)


func _basket(node: Node3D, f: Dictionary, k: int, cell: Vector2i) -> void:
	var p := _stand(f, cell)
	var basket := PlazaLife.model("basket", "field")
	basket.name = "Basket%d" % k
	basket.position = Vector3(p.x, Island.height(p.x, p.y), p.y) - node.position
	node.add_child(basket)
	var item: String = f.crop
	for i in 4:                                    # what's in it, a quarter at a time
		var one := MeshInstance3D.new()
		one.mesh = preload("res://scripts/factory/cargo_mesh.gd").for_item(item, Factory.ITEMS[item].color)
		one.name = "In%d" % i
		var a := TAU * i / 4.0 + 0.4
		one.transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35), Vector3(cos(a) * 0.13, 0.27 + 0.05 * i, sin(a) * 0.13))
		one.visibility_range_end = NEAR
		basket.add_child(one)
	var w := Factory.cell_to_world(cell)
	var mark := PlazaLife.model("mark", "field")
	mark.name = "Mark%d" % k
	mark.position = Vector3(w.x, Island.height(w.x, w.z), w.z) - node.position
	node.add_child(mark)
	_fill(node, f, k)


func _fill(node: Node3D, f: Dictionary, k: int) -> void:
	var worked := Factory.machines.has(Fields.points_of(f)[k])
	node.get_node("Mark%d" % k).visible = not worked
	var n := 1 if worked else ceili(Fields.ripe(f, k) * 4.0 / Fields.FULL)
	for i in 4:
		node.get_node("Basket%d/In%d" % [k, i]).visible = i < n


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or player == null:
		return
	_look = 0.4
	for id: int in _nodes:
		if _nodes[id].global_position.distance_to(player.global_position) < NEAR + 12.0:
			for k in Fields.all[id].picked.size():
				_fill(_nodes[id], Fields.all[id], k)


## [[mesh, material]] of a crop.
static func _parts(name: String) -> Array:
	var out := []
	var model: Node3D = (load(MODELS % name) as PackedScene).instantiate()
	for mi: MeshInstance3D in model.get_children():
		var paint := Palette.paint_of(mi.mesh)
		if mi.name == "Glow":
			paint = Palette.vertex_paint().duplicate()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		out.append([mi.mesh, paint])
	model.free()
	return out


## One length of fence in as few pieces as it has materials.
static func _fence_parts() -> Array:
	if _fence.is_empty():
		var one := DecorView.build_item("fence")
		var by := {}
		for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			var there := mi.transform
			var n := mi.get_parent()
			while n is Node3D and n != one:
				there = n.transform * there
				n = n.get_parent()
			for s in mi.mesh.get_surface_count():
				by.get_or_add(mi.get_active_material(s), []).append([mi.mesh, s, there])
		for paint: Material in by:
			var st := SurfaceTool.new()
			for part: Array in by[paint]:
				st.append_from(part[0], part[1], part[2])
			_fence.append([Palette.with_lods(st.commit()), paint])
		one.free()
	return _fence


## Wheat in patches, each as fine as it can be seen.
static func wheat(to: Node3D, spots: Array, far: float) -> void:
	var patches := {}
	for at: Transform3D in spots:
		patches.get_or_add(Vector2i(floori(at.origin.x / PATCH), floori(at.origin.z / PATCH)), []).append(at)
	for patch: Vector2i in patches:
		var middle: Vector3 = patches[patch][0].origin
		middle = Vector3((patch.x + 0.5) * PATCH, middle.y, (patch.y + 0.5) * PATCH)
		var there: Array[Transform3D] = []
		for at: Transform3D in patches[patch]:
			there.append(Transform3D(at.basis, at.origin - middle))
		for near: bool in [true, false]:
			for node: MultiMeshInstance3D in _many(to, _parts("wheat" if near else "wheat_far"), there, DETAIL if near else far, false):
				node.position = middle
				if not near:
					node.visibility_range_begin = DETAIL
					node.lod_bias = 16.0          # it has nothing left to leave out


static func _many(to: Node3D, parts: Array, spots: Array[Transform3D], far: float, shade: bool) -> Array:
	var out := []
	for part: Array in parts:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part[0]
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = far
		to.add_child(node)
		out.append(node)
	return out
