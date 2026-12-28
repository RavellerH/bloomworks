class_name ClearSight
extends Node
## Whatever comes between the camera and the witch turns to glass while it's there. Only what the camera
## doesn't already keep out of by itself (Solid.BIG): awnings, barrels, posts, signs. What is larger (all that
## stands in a shop is one model) it comes round to the near side of instead.

const FADED := 0.86
const MOST := 5.0              # nothing larger: a whole shop mustn't go
const HUGE := 14.0
const EVERY := 0.08
const POINTS := [Vector3(0, 1.42, 0), Vector3(0, 1.0, 0), Vector3(0, 0.55, 0)]

var player: Node3D
var room := INF               # how far back the camera may stand

var _left := 0.0
var _way := {}                 # instance id -> how clear it should be
var _was := {}                 # and how clear it was before
var _solid := {}               # mesh -> its triangles, null for what one can see through


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = EVERY
		_look()
	for id: int in _way.keys():
		var mi := instance_from_id(id) as MeshInstance3D
		if mi == null:
			_way.erase(id)
			_was.erase(id)
			continue
		mi.transparency = move_toward(mi.transparency, _way[id], delta * 4.5)
		if _way[id] == _was[id] and mi.transparency == _was[id]:
			_way.erase(id)
			_was.erase(id)


func _look() -> void:
	for id: int in _way:
		_way[id] = _was[id]
	var eye: Camera3D = player.camera
	room = INF
	if player.first_person or not eye.current or not player.visible:
		return
	_stand_closer()
	var from := eye.global_position
	var hits := {}
	for p: Vector3 in POINTS:
		var to := player.global_position + p
		to += (from - to).normalized() * 0.45
		for id: int in RenderingServer.instances_cull_ray(from, to, player.get_world_3d().scenario):
			var mi := instance_from_id(id) as MeshInstance3D
			if mi != null and _size(mi) <= MOST and _hit(mi, from, to) != null:
				hits[id] = int(hits.get(id, 0)) + 1
	for id: int in hits:
		if hits[id] < 2 and not _way.has(id):
			continue
		if not _way.has(id):
			_was[id] = (instance_from_id(id) as MeshInstance3D).transparency
		_way[id] = FADED


## The near side of what is too large to fade: only when it's in the way to the left and to the right alike.
func _stand_closer() -> void:
	var arm: Node3D = player._arm
	var from := arm.global_position
	var side := arm.global_basis.x.normalized() * 0.16
	var to := from + arm.global_basis.z.normalized() * float(player._zoom)
	var near := {}
	for k: float in [-1.0, 1.0]:
		for id: int in RenderingServer.instances_cull_ray(from + side * k, to + side * k, player.get_world_3d().scenario):
			var mi := instance_from_id(id) as MeshInstance3D
			if mi == null or _size(mi) <= MOST:
				continue
			var at: Variant = _hit(mi, from + side * k, to + side * k)
			if at != null:
				near[k] = minf(near.get(k, INF), from.distance_to(at))
	if near.size() == 2:
		room = maxf(maxf(near[-1.0], near[1.0]) - 0.25, 1.1)


func _size(mi: MeshInstance3D) -> float:
	if mi.mesh == null:
		return INF
	var size := (mi.global_transform * mi.mesh.get_aabb()).size
	return maxf(size.x, maxf(size.y, size.z))


## Where the way from one to the other first meets it, or null.
func _hit(mi: MeshInstance3D, from: Vector3, to: Vector3) -> Variant:
	if _size(mi) > HUGE or mi.skin != null or player.is_ancestor_of(mi) or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not mi.is_visible_in_tree():
		return null
	if not _solid.has(mi.mesh):
		_solid[mi.mesh] = null if Solid._airy(mi) else mi.mesh.generate_triangle_mesh()
	var faces: TriangleMesh = _solid[mi.mesh]
	if faces == null:
		return null
	var home := mi.global_transform.affine_inverse()
	var met := faces.intersect_segment(home * from, home * to)
	return null if met.is_empty() else mi.global_transform * Vector3(met.position)
