extends SkeletonModifier3D
## Pose the garment around the outside of the animated legs, in the hips' frame.
## Flying also twists the torso and head toward the broom's direction of travel.

const KNEES_UP := 0.60
const SHORTER := 0.30       # how much less her legs swing, in a long gown
const LOWER := 0.62         # and how much less they bend
const TIDY := Vector2(0.20, 0.12)   # the same, much less, in a short one
const CLEAR := 0.86         # how much of the way up with her knee a short skirt goes
const SIDES := 0.72         # how far the cloth at her side goes along with the leg on that side
const HEEL := 0.85          # how much of the way back to her heel the cloth goes

var mounted := false
var swimming := false
var drape := false          # on a chair: the hem hangs down over her knees
var _hang := 0.0
var gown := false           # to the ground: smaller steps, and nothing kicked up behind
var _gown := 0.0
var short := false          # to the knee: she runs so that it stays over them
var _short := 0.0
var flare := 0.0            # how far the cloth flies out as she turns
var _hips := -1
var _head := -1
var _chest := -1
var _legs: Array[Vector2i] = []
var _feet: Array[int] = []
var _roots: Array[Dictionary] = []
var _angles := Vector2.ZERO
var _own := [Vector2.ZERO, Vector2.ZERO]      # and of each leg by itself: forward, back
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
			_feet.append(skel.find_bone(side + "Foot"))
		for i in skel.get_bone_count():
			var bone_name := skel.get_bone_name(i)
			for part in ["Front", "Back", "Side"]:
				if bone_name.match("J_Sec_?_Skirt%s0_01" % part):
					_roots.append({"bone": i, "part": part, "leg": 0 if bone_name.begins_with("J_Sec_L") else 1})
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
	_gown = lerpf(_gown, 1.0 if gown and not mounted and not swimming else 0.0, 1.0 - exp(-8.0 * delta))
	_short = lerpf(_short, 1.0 if short and not mounted and not swimming and not drape else 0.0, 1.0 - exp(-8.0 * delta))
	for n in _legs.size():
		var leg := _legs[n]
		if leg.x < 0 or leg.y < 0:
			continue
		if _gown > 0.01 or _short > 0.01:
			for part: Array in [[leg.x, SHORTER * _gown + TIDY.x * _short], [leg.y, LOWER * _gown + TIDY.y * _short]]:
				var still := skel.get_bone_rest(part[0]).basis.get_rotation_quaternion()
				skel.set_bone_pose_rotation(part[0], skel.get_bone_pose_rotation(part[0]).slerp(still, part[1]))
		var segment := skel.get_bone_global_pose(leg.y).origin - skel.get_bone_global_pose(leg.x).origin
		var local := hip.basis.inverse() * segment
		var swing := atan2(local.z, -local.y)
		if _afloat > 0.01 and swing > KNEES_UP:   # a gentler frog kick, so her knees stay under the cloth
			var back := (swing - KNEES_UP) * _afloat
			_turn(skel, leg.x, hip.basis.x.normalized(), back)
			_turn(skel, leg.y, hip.basis.x.normalized(), -back)
			swing -= back
		angles.x = maxf(angles.x, swing)
		angles.y = minf(angles.y, swing)
		both = minf(both, swing)
		var mine: Vector2 = _own[n]
		mine.x = lerpf(mine.x, clampf(swing, 0.0, 1.5), 1.0 - exp((-70.0 if swing > mine.x else -13.0) * delta))
		mine.y = lerpf(mine.y, clampf(swing, -0.9, 0.0), 1.0 - exp((-70.0 if swing < mine.y else -13.0) * delta))
		_own[n] = mine
		if _feet[n] >= 0:                            # and her heel, which goes a good deal further back than her knee does
			var down := hip.basis.inverse() * (skel.get_bone_global_pose(_feet[n]).origin - skel.get_bone_global_pose(leg.x).origin)
			angles.y = minf(angles.y, atan2(down.z, -down.y) * HEEL)
	angles.x = clampf(angles.x + _look * 0.11, 0.0, 1.57)
	angles.y = clampf(angles.y, -0.96, 0.0)
	# Up with her knee at once, and down again in its own time, as cloth does.
	_angles.x = lerpf(_angles.x, angles.x, 1.0 - exp((-70.0 if angles.x > _angles.x else -13.0) * delta))
	_angles.y = lerpf(_angles.y, angles.y, 1.0 - exp((-70.0 if angles.y < _angles.y else -13.0) * delta))
	_drawn = lerpf(_drawn, clampf(both, 0.0, 1.57) * _afloat, 1.0 - exp(-9.0 * delta))
	var drawn_in := _afloat * (1.0 - smoothstep(0.12, 0.55, _angles.x))   # only while her legs are straight
	_hang = move_toward(_hang, 1.0 if drape else 0.0, delta * 2.5)
	for root in _roots:
		var i: int = root.bone
		var rest := skel.get_bone_rest(i)
		skel.set_bone_pose_rotation(i, rest.basis.get_rotation_quaternion())
		var bend := _angles.x * lerpf(lerpf(CLEAR, 1.03, smoothstep(0.75, 1.30, _angles.x)), 0.92, maxf(_look, maxf(_gown, _afloat)))  if root.part == "Front" else _angles.y * 0.82
		if root.part == "Side":
			var mine: Vector2 = _own[root.leg]
			var loose := 1.0 - maxf(_look, maxf(_gown, _afloat))
			bend = lerpf(_angles.x * (0.34 + 0.22 * _look) + _angles.y * 0.38, mine.x * SIDES + mine.y * 0.55, loose) + _drawn * 0.62
		elif root.part == "Back":
			bend += _drawn * 0.62 + drawn_in * 0.30
		else:
			bend += _drawn * 0.16 - drawn_in * 0.26
		_turn(skel, i, hip.basis.x.normalized(), -bend)
		# Push the front and back cloth away from the thigh, especially across the seated lap.
		var radial := skel.get_bone_global_rest(i).origin - skel.get_bone_global_rest(_hips).origin
		radial.y = 0.0
		if drawn_in > 0.01:   # the water draws it in round her legs
			_turn(skel, i, hip.basis.z.normalized(), -0.07 * drawn_in * radial.normalized().x)
		if flare > 0.01:
			_turn(skel, i, (hip.basis * Vector3.DOWN.cross(radial.normalized())).normalized(), 0.52 * flare)
		var below := skel.get_bone_children(i)
		if not below.is_empty():
			skel.set_bone_pose_rotation(below[0], skel.get_bone_rest(below[0]).basis.get_rotation_quaternion())
			if _hang > 0.01 and root.part != "Back":
				_turn(skel, below[0], hip.basis.x.normalized(), (0.34 if root.part == "Front" else 0.55) * _hang)
		var offset := hip.basis * radial.normalized() * (0.021 + 0.039 * _look + 0.030 * _afloat)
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
