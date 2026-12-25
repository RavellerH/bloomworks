class_name Glance
extends RefCounted
## Eyes that go somewhere. They get there before the head does, rest a moment, and slip away again; on
## somebody who is being talked to they mostly stay, and now and then look aside to think.

const WIDE := Vector2(0.30, 0.15)     # how far to the side and up an eye turns

var _skel: Skeleton3D
var _eyes: Array[int] = []
var _rest: Array[Quaternion] = []
var _head := -1
var _at := Vector2.ZERO
var _to := Vector2.ZERO
var _off := Vector2.ZERO       # where they have wandered to
var _wait := randf_range(0.4, 2.0)
var moved := false             # a wide look, which is when people blink


func _init(skel: Skeleton3D) -> void:
	_skel = skel
	_head = skel.find_bone("Head")
	for side: String in ["LeftEye", "RightEye"]:
		var bone := skel.find_bone(side)
		if bone >= 0:
			_eyes.append(bone)
			_rest.append(skel.get_bone_rest(bone).basis.get_rotation_quaternion())


## `target` is what they are looking at, in the world, or INF for nothing much.
func look(delta: float, target := Vector3.INF) -> void:
	if _eyes.is_empty():
		return
	moved = false
	_wait -= delta
	if _wait < 0.0:
		var before := _to
		if target == Vector3.INF:
			_off = Vector2(randfn(0.0, 0.13), randfn(-0.01, 0.045)) if randf() < 0.65 else Vector2.ZERO
			_wait = randf_range(0.7, 3.2)
		else:      # from one eye of theirs to the other, and sometimes right away
			var aside := randf() < 0.16
			_off = Vector2(randf_range(0.14, 0.24) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.10, 0.07)) if aside else Vector2(randf_range(-0.018, 0.018), randf_range(-0.012, 0.012))
			_wait = randf_range(0.35, 0.9) if aside else randf_range(0.6, 2.6)
		moved = before.distance_to(_off) > 0.12
	_to = _off
	var head := _skel.get_bone_global_pose(_head)
	if target != Vector3.INF:
		var way := (_skel.global_transform * head).orthonormalized().affine_inverse() * target
		if way.z > 0.05:
			_to += Vector2(atan2(way.x, way.z), atan2(way.y - 0.06, Vector2(way.x, way.z).length()))
	_to = _to.clamp(-WIDE, WIDE)
	_at = _at.lerp(_to, 1.0 - exp(-26.0 * delta))
	for i in _eyes.size():
		_skel.set_bone_pose_rotation(_eyes[i], (Quaternion(Vector3.UP, _at.x) * Quaternion(Vector3.RIGHT, -_at.y)).normalized() * _rest[i])
