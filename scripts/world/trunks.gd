class_name Trunks
extends Node3D
## There are far too many trees and boulders on the island for each to be solid. Those within a few steps of
## the witch are, and nobody can tell. What has been felled or cleared away for a building isn't.

const NEAR := 7.0
const EVERY := 1.5       # looks again after so many metres
const KINDS := ["tree", "rock", "pine", "glowtree", "sakura", "bamboo", "cactus", "deadtree", "bigoak", "cypress", "birch"]
const WAIST := 0.5       # a boulder no taller than this is stepped over

var player: Node3D
var _from := Vector3.INF
var _stood := {}         # stand -> [its box, where each of them is]
var _bodies: Array[StaticBody3D] = []
static var _shapes := {} # mesh -> [shape, how high its middle is], for one of its own size


func _physics_process(_delta: float) -> void:
	if player == null or player.global_position.distance_to(_from) < EVERY:
		return
	_from = player.global_position
	var used := 0
	for stand: MultiMeshInstance3D in get_tree().get_nodes_in_group("growing") + get_tree().get_nodes_in_group("trunks"):
		if not stand.get_meta("kind", "") in KINDS:
			continue
		if not _stood.has(stand):
			_stood[stand] = _where(stand)
			stand.tree_exiting.connect(func() -> void: _stood.erase(stand))
		if not _stood[stand][0].has_point(_from):
			continue
		var at: PackedVector3Array = _stood[stand][1]
		for i in at.size():
			if at[i].distance_to(_from) < NEAR:
				used += int(_put(used, stand, i))
	for k in range(used, _bodies.size()):
		_bodies[k].collision_layer = 0


func _where(stand: MultiMeshInstance3D) -> Array:
	var at := PackedVector3Array()
	var box := AABB(stand.global_position, Vector3.ZERO)
	for i in stand.multimesh.instance_count:
		var p := stand.global_transform * stand.multimesh.get_instance_transform(i).origin
		box = AABB(p, Vector3.ZERO) if i == 0 else box.expand(p)
		at.append(p)
	return [box.grow(NEAR), at]


func _put(k: int, stand: MultiMeshInstance3D, i: int) -> bool:
	var t := stand.global_transform * stand.multimesh.get_instance_transform(i)
	var big := t.basis.get_scale()
	var mesh := stand.multimesh.mesh
	if big.x < 0.05:
		return false
	var rock: bool = stand.get_meta("kind") == "rock"
	if rock and mesh.get_aabb().end.y * big.y < WAIST:
		return false
	if not _shapes.has(mesh):
		_shapes[mesh] = _hull(mesh) if rock else _trunk(mesh)
	if k >= _bodies.size():
		var body := StaticBody3D.new()
		body.collision_mask = 0
		body.add_child(CollisionShape3D.new())
		add_child(body)
		_bodies.append(body)
	var holder: CollisionShape3D = _bodies[k].get_child(0)
	if rock:
		var shape := ConvexPolygonShape3D.new()
		shape.points = Transform3D(t.basis, Vector3.ZERO) * (_shapes[mesh] as PackedVector3Array)
		holder.shape = shape
		_bodies[k].global_transform = Transform3D(Basis(), t.origin)
	else:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(float(_shapes[mesh]) * big.x, 0.1)
		shape.height = 4.0
		holder.shape = shape
		_bodies[k].global_transform = Transform3D(Basis(), t.origin + Vector3(0, 1.4, 0))
	_bodies[k].collision_layer = Solid.LAYER
	return true


static func _hull(mesh: Mesh) -> PackedVector3Array:
	return (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points


## How thick a trunk is at the height of one's hands. Leaves that hang so low are further out than it is.
static func _trunk(mesh: Mesh) -> float:
	var out: Array[float] = []
	for p: Vector3 in mesh.get_faces():
		if p.y > 0.3 and p.y < 1.4:
			out.append(Vector2(p.x, p.z).length())
	out.sort()
	return out[out.size() / 4] if not out.is_empty() else 0.2
