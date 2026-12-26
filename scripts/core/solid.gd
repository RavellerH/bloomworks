class_name Solid
extends RefCounted
## What can be seen can't be walked through. Whatever stands about at the height of a person, and has nothing
## solid of its own, is gathered up just as it is drawn, a square of ground at a time. Only the witch minds it
## (LAYER): the townsfolk keep to their ways, and things are built as they were.

const LAYER := 16
const BIG := 32        # as well, for what the camera can't be in either
const CELL := 16.0
const LOW := 0.42      # lower than this is stepped over
const HIGH := 1.7      # and what begins above this is walked under
const SMALL := 0.16    # flowers and buttons

var _faces := {}
var _big := {}


## All that stands under a node, but for what moves.
static func wrap(under: Node3D, but: Array = [], tag := "town") -> void:
	var all := Solid.new()
	var to_local := under.global_transform.affine_inverse()
	for mi: MeshInstance3D in under.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree() and not but.any(func(n: Node) -> bool: return n == mi or n.is_ancestor_of(mi)):
			all.add(mi.mesh, to_local * mi.global_transform, func(x: float, z: float) -> Vector2:
				var p := under.global_transform * Vector3(x, 0, z)
				return ground(p.x, p.z) - Vector2.ONE * p.y, false)
	all.put(under, tag)


## The same where things may yet move or go away: each is solid by itself, for as long as it's there.
## `floor`: how high one stands at x and z, from `under`; what is close to it or far over it is left out.
static func each(under: Node3D, floor: Callable) -> void:
	var known := {}
	var level := func(x: float, z: float) -> Vector2:
		var at := Vector2i(roundi(x), roundi(z))
		if not known.has(at):
			var y: float = floor.call(x, z)
			var out := Vector2(y, y)
			for k in 4:
				var h: float = floor.call(x + [1.2, 0.0, -1.2, 0.0][k], z + [0.0, 1.2, 0.0, -1.2][k])
				out = Vector2(minf(out.x, h), maxf(out.y, h))
			known[at] = out
		return known[at]
	var home := under.global_transform.affine_inverse()
	for mi: MeshInstance3D in under.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin != null or _airy(mi) or _alive(mi, under):
			continue
		var to: Transform3D = home * mi.global_transform
		var box := to * mi.mesh.get_aabb()
		if box.size.y < 0.3 or maxf(box.size.x, box.size.z) < SMALL:
			continue
		var faces := mi.mesh.get_faces()
		var kept := PackedVector3Array()
		var whole := maxf(box.size.x, box.size.z) < 4.0
		var y: Vector2 = level.call(box.get_center().x, box.get_center().z)
		if whole and (box.end.y < y.x + LOW or box.position.y > y.y + HIGH):
			continue
		for i in range(0, faces.size(), 3):
			var a := to * faces[i]
			var b := to * faces[i + 1]
			var c := to * faces[i + 2]
			if not whole:
				y = level.call(a.x, a.z)
			if maxf(a.y, maxf(b.y, c.y)) > (y.x + 0.1 if whole else y.x + LOW) and minf(a.y, minf(b.y, c.y)) < y.y + HIGH:
				kept.append_array([faces[i], faces[i + 1], faces[i + 2]])
		if kept.is_empty():
			continue
		var body := StaticBody3D.new()
		body.collision_layer = LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var tri := ConcavePolygonShape3D.new()
		tri.backface_collision = true
		tri.set_faces(kept)
		shape.shape = tri
		body.add_child(shape)
		mi.add_child(body)
		var seen := func() -> void: body.collision_layer = LAYER if mi.is_visible_in_tree() else 0
		mi.visibility_changed.connect(seen)
		seen.call()


## Light, water, leaves: whatever one can see through.
static func _airy(mi: MeshInstance3D) -> bool:
	for s in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(s)
		if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
		if mat is ShaderMaterial and mat.shader != null and mat.shader.code.contains("ALPHA"):
			return true
	return false


static func _alive(mi: Node, under: Node) -> bool:
	while mi != under:
		if mi is CharacterBody3D or mi is Skeleton3D:
			return true
		mi = mi.get_parent()
	return false


## The lowest and the highest one can stand within a few steps of here. Beside a terrace those differ.
static func ground(x: float, z: float) -> Vector2:
	var y := Island.height(x, z)
	var out := Vector2(y, y)
	for k in 6:
		var h := Island.height(x + cos(TAU * k / 6.0) * 1.6, z + sin(TAU * k / 6.0) * 1.6)
		out = Vector2(minf(out.x, h), maxf(out.y, h))
	return out


## `floor`: the lowest and highest ground about x and z. `big_too`: the camera stays out of the large ones.
func add(mesh: Mesh, xform: Transform3D, floor: Callable, big_too := true) -> void:
	var box := xform * mesh.get_aabb()
	if maxf(box.size.x, box.size.z) < SMALL and box.size.y < 0.5 or box.size.y < 0.06:
		return
	var mid := box.get_center()
	var y: Vector2 = floor.call(mid.x, mid.z)
	if box.end.y < y.x + LOW or box.position.y > y.y + HIGH:
		return
	var cell := Vector2i(floori(mid.x / CELL), floori(mid.z / CELL))
	var by := _big if big_too and minf(box.size.x, box.size.z) > 0.9 and box.size.y > 1.8 else _faces
	if not by.has(cell):
		by[cell] = PackedVector3Array()
	var faces: PackedVector3Array = xform * mesh.get_faces()
	if by == _faces and box.end.y > y.y + 4.0:   # nobody gets up there
		var low := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			if minf(faces[i].y, minf(faces[i + 1].y, faces[i + 2].y)) < y.y + 3.0:
				low.append_array(faces.slice(i, i + 3))
		faces = low
	by[cell].append_array(faces)


func put(under: Node3D, tag := "town") -> void:
	for by: Dictionary in [_faces, _big]:
		if by.is_empty():
			continue
		var body := StaticBody3D.new()
		body.name = "Solid" if by == _faces else "SolidBig"
		body.collision_layer = LAYER if by == _faces else LAYER | BIG
		body.collision_mask = 0
		body.set_meta("piece_key", tag)
		for cell: Vector2i in by:
			if by[cell].is_empty():
				continue
			var shape := CollisionShape3D.new()
			var tri := ConcavePolygonShape3D.new()
			tri.set_faces(by[cell])
			shape.shape = tri
			body.add_child(shape)
		under.add_child(body)
