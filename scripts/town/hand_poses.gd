class_name HandPoses
extends RefCounted
## Fingers posed by hand in Blender (tools/blender/hand_poses.py), for the stances and gestures that have been.
## The others close by numbers, as in Bearing.SHUT.

const PATH := "res://assets/characters/hand_poses.json"

static var _all: Variant = null


static func has(what: String) -> bool:
	if _all == null:
		_all = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else {}
	return _all.has(what)


## How `bone` is turned in it, to set as its pose.
static func of(what: String, skel: Skeleton3D, bone: int) -> Quaternion:
	var q: Array = _all[what].get(skel.get_bone_name(bone), [0, 0, 0, 1])
	var still := skel.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	return skel.get_bone_rest(bone).basis.get_rotation_quaternion() * (still.inverse() * Quaternion(q[0], q[1], q[2], q[3]).normalized() * still)
