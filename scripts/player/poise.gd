class_name Poise
extends SkeletonModifier3D
## The witch's legs when she is being graceful: a dip of the knees for a curtsy, and knees together with
## the feet tucked to one side on a chair. Goes before the skirt, which hangs from what the legs do.

var dip := 0.0               # 0 to 1: how far down she sinks
var seated := false
var neat := 0.0              # how close together she keeps her feet, standing
var _near := 0.0
var _sat := 0.0


func _process_modification_with_delta(delta: float) -> void:
	_sat = move_toward(_sat, 1.0 if seated else 0.0, delta * 2.5)
	_near = lerpf(_near, neat, 1.0 - exp(-6.0 * delta))
	if dip < 0.005 and _sat < 0.005 and _near < 0.005:
		return
	var skel := get_skeleton()
	var hips := skel.find_bone("Hips")
	var sink := smoothstep(0.0, 1.0, dip) * 0.50
	if sink > 0.0:
		var thigh := skel.get_bone_global_pose(skel.find_bone("LeftUpperLeg")).origin.distance_to(skel.get_bone_global_pose(skel.find_bone("LeftLowerLeg")).origin)
		skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips) - Vector3(0, thigh * 2.0 * (1.0 - cos(sink)), 0))
	for side: String in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		var up := skel.find_bone(side + "UpperLeg")
		var low := skel.find_bone(side + "LowerLeg")
		var foot := skel.find_bone(side + "Foot")
		if _near > 0.005:
			var way := skel.get_bone_global_pose(low).origin - skel.get_bone_global_pose(up).origin
			_turn(skel, up, Vector3.BACK, -atan2(way.x, -way.y) * 0.85 * _near)
			_turn(skel, up, Vector3.RIGHT, atan2(way.z, -way.y) * 0.5 * _near)
		if sink > 0.0:
			var back := 0.62 * sink if side == "Right" else 0.0   # one foot goes behind the other
			_turn(skel, up, Vector3.RIGHT, -sink + back)
			_turn(skel, low, Vector3.RIGHT, 2.0 * sink)
			_turn(skel, foot, Vector3.RIGHT, -sink - back)
		if _sat > 0.0:
			var w := smoothstep(0.0, 1.0, _sat)
			_turn(skel, up, Vector3.UP, -out * 0.10 * w)
			_turn(skel, low, Vector3.BACK, 0.20 * w)


static func _turn(skel: Skeleton3D, bone: int, axis: Vector3, radians: float) -> void:
	var parent := skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (parent.inverse() * Quaternion(axis, radians) * parent * skel.get_bone_pose_rotation(bone)).normalized())
