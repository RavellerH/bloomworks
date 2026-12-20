extends SkeletonModifier3D
## Keeps the dress in the design sheet's compact A-line silhouette. The VRoid skirt has no cloth
## simulation here, so its root bones follow the *shared* thigh swing: sitting drapes it over the
## lap, while opposite walking strides cancel instead of pulling the skirt between the legs.

const WEIGHTS := {"Front": 0.58, "Side": 0.42, "Back": 0.22}
const MAX_SWING := deg_to_rad(58.0)
const FOLLOW_SPEED := 10.0

var _thighs: Array[int] = []
var _roots: Array = []  # [bone index, weight]
var _follow := Quaternion.IDENTITY


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if _thighs.is_empty():
		_thighs = [skel.find_bone("LeftUpperLeg"), skel.find_bone("RightUpperLeg")]
		for i in skel.get_bone_count():
			for part in WEIGHTS:
				if skel.get_bone_name(i).match("J_Sec_?_Skirt%s0_01" % part):
					_roots.append([i, WEIGHTS[part]])
		if _thighs.has(-1):
			set_process(false)
			return
	var swing := skel.get_bone_pose_rotation(_thighs[0]).slerp(
		skel.get_bone_pose_rotation(_thighs[1]), 0.5).normalized()
	# Limit imported animation extremes and ease the cloth-like response over several frames.
	var angle := swing.get_angle()
	if angle > MAX_SWING:
		swing = Quaternion.IDENTITY.slerp(swing, MAX_SWING / angle)
	_follow = _follow.slerp(swing, 1.0 - exp(-FOLLOW_SPEED * delta)).normalized()
	for r in _roots:
		# Bone poses are offsets from rest. Multiplying the rest rotation here applies it twice and
		# was the cause of the skirt exploding into a wide horizontal fan.
		skel.set_bone_pose_rotation(r[0], Quaternion.IDENTITY.slerp(_follow, r[1]))
