class_name Bearing
extends SpellPose
## Carries a townsperson the way they carry themselves: hands on hips, arms crossed, a wave, a shrug
## (see Manners). Laid over the plain idle, with the arms reached into place as the witch's are.

const EASE := 0.28

var stance := "easy"
var standing := false        # on their feet with their hands free
var held := ""               # something to go on doing, for a picture
var _doing := ""
var _at := 0.0
var _hold := 0.0
var _act := 0.0
var _breath := randf() * 10.0
var upright := true          # not on a chair
var knees := 0.0             # how far her legs are doing something else: a curtsy
var apart := 0.02            # how far their feet are from being together, as an angle at the hip
var _tall: Array = []        # [bone, how much of its own rest pose it takes]


func start(what: String) -> void:
	if what != "" and _doing == "":
		_doing = what
		_at = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if _bones.is_empty():
		for b in ["Spine", "Chest", "UpperChest", "Neck", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"]:
			_bones[b] = skel.find_bone(b)
	_breath += delta
	_hold = move_toward(_hold, 1.0 if standing else 0.0, delta / EASE)
	if held != "":
		_doing = held
		_at = minf(_at, float(Manners.GESTURES[held][0]) * 0.5)
	if _doing != "":
		_at += delta
		if _at > Manners.GESTURES[_doing][0] or not standing:
			_act = move_toward(_act, 0.0, delta / EASE)
			if _act == 0.0:
				_doing = ""
		else:
			_act = move_toward(_act, 1.0, delta / EASE)
	if _hold < 0.01:
		return
	if upright:
		_stand_tall(skel)
	var rest: Array = Manners.STANCES[stance]
	var does: Array = Manners.GESTURES[_doing] if _doing != "" else []
	var k := smoothstep(0.0, 1.0, _act) if _doing != "" else 0.0
	var head := Vector3.ZERO
	if not rest.is_empty():
		head = rest[3]
	head += Vector3(sin(_breath * 0.7) * 0.02, sin(_breath * 0.31) * 0.09, sin(_breath * 0.43) * 0.03)
	if k > 0.0:
		var nod := sin(_at * TAU * 1.6) * 0.5 + 0.5 if _doing == "nod" else 1.0
		var swing := sin(_at / float(does[0]) * TAU) if _doing == "look" else 1.0
		head = head.lerp(Vector3(does[6].x * nod, does[6].y * swing, does[6].z), k)
		for bone: String in ["Spine", "Chest", "UpperChest"]:
			_spin(skel, _bones[bone], Vector3.RIGHT, float(does[7]) / 3.0 * k)
	for side: String in ["Right", "Left"]:
		var i := 0 if side == "Right" else 1
		var still = rest[i] if not rest.is_empty() else null
		var moved = does[1 + i] if k > 0.0 else null
		if still == null and moved == null:
			continue
		var place: Vector3 = still if still != null else moved
		var weight := _hold * (1.0 if still != null else k)
		bends = rest[2] if still != null else does[5]
		if moved != null:
			var beat := sin(_at * TAU * float(does[4])) * (does[3] as Vector3)
			place = place.lerp(moved + beat, k)
			bends = bends.lerp(does[5], k)
		place.y += sin(_breath * 1.6) * 0.008
		var out := -1.0 if side == "Right" else 1.0
		var point := Vector3(-out * 0.7, -0.25, 0.65) if place.y < 0.3 else Vector3(-out * 0.2, 1.0, 0.15)
		if place.z < 0.0 and place.y < 0.0:
			point = Vector3(-out * 0.9, -0.3, -0.2)
		_reach(skel, side, Vector3(place.x * out, place.y, place.z), point.normalized(), weight, true)
	for bone: String in ["Neck", "Head"]:
		_spin(skel, _bones[bone], Vector3.RIGHT, head.x * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.UP, head.y * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.BACK, head.z * 0.5 * _hold)


## The free idle this is laid over stands like somebody about to fight: knees bent, one foot back, hips
## turned, fists closed. Here most of that is let go: legs nearly straight and side by side, the back
## up, fingers loose. What is left of it is the breathing.
func _stand_tall(skel: Skeleton3D) -> void:
	if _tall.is_empty():
		for part: Array in [["Hips", 0.85], ["Spine", 0.7], ["Chest", 0.6], ["UpperChest", 0.6], ["RightUpperLeg", 0.86], ["LeftUpperLeg", 0.86], ["RightLowerLeg", 0.86], ["LeftLowerLeg", 0.86], ["RightFoot", 0.9], ["LeftFoot", 0.9]]:
			_tall.append([skel.find_bone(part[0]), part[1]])
		for side: String in ["Right", "Left"]:
			for finger: String in FINGERS + ["Thumb"]:
				for joint: String in ["Metacarpal", "Proximal", "Intermediate", "Distal"]:
					var bone := skel.find_bone(side + finger + joint)
					if bone >= 0:
						_tall.append([bone, 0.70 if finger != "Little" else 0.62])
	var legs := _hold * (1.0 - knees)
	for i in _tall.size():
		var bone: int = _tall[i][0]
		if bone >= 0:
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(skel.get_bone_rest(bone).basis.get_rotation_quaternion(), float(_tall[i][1]) * (legs if i == 0 or i > 3 and i < 10 else _hold)))
	var hips: int = _tall[0][0]
	skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips).lerp(skel.get_bone_rest(hips).origin, 0.9 * legs))
	for side: float in [1.0, -1.0]:   # feet a little apart, each straight under its own leg
		var i := 4 if side > 0.0 else 5
		_spin(skel, _tall[i][0], Vector3.BACK, -side * apart * legs)
		_spin(skel, _tall[i + 4][0], Vector3.BACK, side * apart * legs)
