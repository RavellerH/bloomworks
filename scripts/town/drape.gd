class_name Drape
extends SkeletonModifier3D
## A long skirt goes with the legs it hangs on, and so it stood up like a bell when a knee did. Here the cloth
## settles on the lap: the thigh under it is flattened, front to back, by as much as it is raised.

const FLAT := 0.40

var _legs: Array = []


func _process_modification_with_delta(_delta: float) -> void:
	var skel := get_skeleton()
	if _legs.is_empty():
		for side: String in ["Left", "Right"]:
			_legs.append([skel.find_bone(side + "UpperLeg"), skel.find_bone(side + "LowerLeg")])
	for leg: Array in _legs:
		var up := skel.get_bone_global_pose(leg[0])
		var low := skel.get_bone_global_pose(leg[1])
		var raised := (low.origin - up.origin).normalized().angle_to(Vector3.DOWN)
		var flat := lerpf(1.0, FLAT, smoothstep(0.55, 1.35, raised))
		if flat > 0.995:
			continue
		var along := (up.basis.get_rotation_quaternion().inverse() * low.basis.get_rotation_quaternion() * Vector3(0, 1, 0)).normalized()
		skel.set_bone_pose_scale(leg[0], Vector3(1, 1, flat))
		skel.set_bone_pose_scale(leg[1], Vector3(1, 1.0 / lerpf(1.0, flat, absf(along.z)), 1))
