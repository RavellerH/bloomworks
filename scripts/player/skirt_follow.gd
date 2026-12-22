extends SkeletonModifier3D
## Pose the garment around the outside of the animated legs, in the hips' frame.
## Flying also twists the torso and head toward the broom's direction of travel.

var mounted := false
var swimming := false
var _hips := -1
var _head := -1
var _chest := -1
var _legs: Array[Vector2i] = []
var _roots: Array[Dictionary] = []
var _angles := Vector2.ZERO
var _look := 0.0
var _afloat := 0.0
var _drawn := 0.0     # how far both knees are drawn up, swimming


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if _legs.is_empty():
		_hips = skel.find_bone("Hips")
		_head = skel.find_bone("Head")
		_chest = skel.find_bone("UpperChest")
		if _chest < 0:
			_chest = skel.find_bone("Chest")
		for side in ["Left", "Right"]:
			_legs.append(Vector2i(skel.find_bone(side + "UpperLeg"), skel.find_bone(side + "LowerLeg")))
		for i in skel.get_bone_count():
			var bone_name := skel.get_bone_name(i)
			for part in ["Front", "Back", "Side"]:
				if bone_name.match("J_Sec_?_Skirt%s0_01" % part):
					_roots.append({"bone": i, "part": part})
	_look = lerpf(_look, 1.0 if mounted else 0.0, 1.0 - exp(-12.0 * delta))
	_afloat = lerpf(_afloat, 1.0 if swimming else 0.0, 1.0 - exp(-6.0 * delta))
	if _look > 0.001:
		_turn(skel, _chest, Vector3.UP, deg_to_rad(-19.0) * _look)
		_turn(skel, _head, Vector3.UP, deg_to_rad(-68.0) * _look)

	if _hips < 0:
		return
	var hip := skel.get_bone_global_pose(_hips)
	var angles := Vector2.ZERO
	var both := INF
	for leg in _legs:
		if leg.x < 0 or leg.y < 0:
			continue
		var segment := skel.get_bone_global_pose(leg.y).origin - skel.get_bone_global_pose(leg.x).origin
		var local := hip.basis.inverse() * segment
		var swing := atan2(local.z, -local.y)
		angles.x = maxf(angles.x, swing)
		angles.y = minf(angles.y, swing)
		both = minf(both, swing)
	angles.x = clampf(angles.x + _look * 0.11, 0.0, 1.57)
	angles.y = clampf(angles.y, -0.96, 0.0)
	_angles = _angles.lerp(angles, 1.0 - exp(-25.0 * delta))
	_drawn = lerpf(_drawn, clampf(both, 0.0, 1.57) * _afloat, 1.0 - exp(-9.0 * delta))
	for root in _roots:
		var i: int = root.bone
		var rest := skel.get_bone_rest(i)
		skel.set_bone_pose_rotation(i, rest.basis.get_rotation_quaternion())
		var bend := _angles.x * 0.92 if root.part == "Front" else _angles.y * 0.82
		if root.part == "Side":
			bend = _angles.x * (0.34 + 0.22 * _look) + _angles.y * 0.38 + _drawn * 0.4
		elif root.part == "Back":
			bend += _drawn * 0.85 + _afloat * 0.42
		else:
			bend -= _afloat * 0.12
		_turn(skel, i, hip.basis.x.normalized(), -bend)
		# Push the front and back cloth away from the thigh, especially across the seated lap.
		var radial := skel.get_bone_global_rest(i).origin - skel.get_bone_global_rest(_hips).origin
		radial.y = 0.0
		var offset := hip.basis * radial.normalized() * (0.021 + 0.039 * _look)
		if root.part == "Front":
			offset += hip.basis.y * (0.055 * _look)
		var parent := skel.get_bone_parent(i)
		skel.set_bone_pose_position(i, rest.origin + skel.get_bone_global_pose(parent).basis.inverse() * offset)


func _turn(skel: Skeleton3D, bone: int, axis: Vector3, radians: float) -> void:
	if bone < 0:
		return
	var parent := skel.get_bone_parent(bone)
	var parent_axis := skel.get_bone_global_pose(parent).basis.inverse() * axis
	var rotation := Quaternion(parent_axis.normalized(), radians)
	skel.set_bone_pose_rotation(bone, rotation * skel.get_bone_pose_rotation(bone))
