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
var ease := 0.7              # how far they let one hip take their weight; see Manners.EASE
var sitting := false         # on a chair, with nothing to do there
var man := false
var _seat := 0.0
var _slouch := randf_range(-0.12, 0.20)
var _side := 1.0 if randf() < 0.5 else -1.0   # the leg they are standing on: her left, or her right
var _lean := _side
var _shift := randf_range(5.0, 14.0)          # till they change over
var _wide := 0.0                              # how broad the shoulders are for the arms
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
	_seat = move_toward(_seat, 1.0 if sitting else 0.0, delta / EASE)
	if _seat > 0.01 and _hold < 0.99:
		_sit_easy(skel)
	if _hold < 0.01:
		return
	if upright:
		_stand_tall(skel)
		_rest_on_a_leg(skel, delta)
	if _wide == 0.0:
		var shoulder := skel.get_bone_global_pose(_bones.LeftUpperArm).origin
		var elbow := skel.get_bone_global_pose(_bones.LeftLowerArm).origin
		var long := shoulder.distance_to(elbow) + elbow.distance_to(skel.get_bone_global_pose(_bones.LeftHand).origin)
		_wide = clampf(absf(shoulder.x) / long / 0.223, 1.0, 1.7)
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
		if place.x < 0.0:            # what meets in the middle meets there on anybody
			place.x *= _wide if stance != "crossed" or k > 0.5 else _wide * 0.86
		var point := Vector3(-out * 0.7, -0.25, 0.65) if place.y < 0.3 else Vector3(-out * 0.2, 1.0, 0.15)
		if _doing == "conjure" and k > 0.3:      # palms up, on either side of it
			point = Vector3(-out * 0.15, 0.25, 1.0)
		if still != null and k < 0.5 and stance in MEETING:
			point = Vector3(-out * MEETING[stance].x, MEETING[stance].y, MEETING[stance].z)
		if place.z < 0.0 and place.y < 0.0:
			point = Vector3(-out * 0.9, -0.3, -0.2)
		_reach(skel, side, Vector3(place.x * out, place.y, place.z), point.normalized(), weight, true)
	for bone: String in ["Neck", "Head"]:
		_spin(skel, _bones[bone], Vector3.RIGHT, head.x * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.UP, head.y * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.BACK, head.z * 0.5 * _hold)


## A finger half open, each closing a little more than the one before it, as a hand does when nobody thinks of it.
static func loose(skel: Skeleton3D, bone: int, side: String, finger: String, joint: String) -> Quaternion:
	var rest := skel.get_bone_rest(bone).basis.get_rotation_quaternion()
	var across := skel.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
	var curl: float = {"Index": 0.16, "Middle": 0.26, "Ring": 0.34, "Little": 0.40}.get(finger, 0.0) * {"Proximal": 1.0, "Intermediate": 1.35, "Distal": 0.8}.get(joint, 0.0)
	return rest * Quaternion(across, curl * (1.0 if side == "Right" else -1.0))


## On a chair, too, everybody sits their own way: back in it or over their knees, turned a little to whoever is
## there, one foot further out than the other.
func _sit_easy(skel: Skeleton3D) -> void:
	var k := _seat * ease
	var slow := sin(_breath * 0.23)
	for part: Array in [["Spine", 0.5], ["Chest", 0.3], ["UpperChest", 0.2]]:
		_spin(skel, _bones[part[0]], Vector3.RIGHT, (_slouch + slow * 0.02) * float(part[1]) * k)
		_spin(skel, _bones[part[0]], Vector3.UP, _side * 0.16 * float(part[1]) * k)
		_spin(skel, _bones[part[0]], Vector3.BACK, _side * 0.09 * float(part[1]) * k)
	for bone: String in ["Neck", "Head"]:
		_spin(skel, _bones[bone], Vector3.RIGHT, -_slouch * 0.42 * k)
		_spin(skel, _bones[bone], Vector3.UP, (sin(_breath * 0.31) * 0.10 - _side * 0.05) * k)
		_spin(skel, _bones[bone], Vector3.BACK, -_side * 0.05 * k)
	for side: String in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		_spin(skel, skel.find_bone(side + "UpperLeg"), Vector3.UP, out * (0.10 if man else -0.07) * _seat)
		var reach := (0.20 if out * _side > 0.0 else -0.16) * k
		_spin(skel, skel.find_bone(side + "LowerLeg"), Vector3.RIGHT, -reach)
		_spin(skel, skel.find_bone(side + "Foot"), Vector3.RIGHT, reach)
		for finger: String in FINGERS:
			for joint: String in ["Proximal", "Intermediate", "Distal"]:
				var bone := skel.find_bone(side + finger + joint)
				if bone >= 0:
					skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(loose(skel, bone, side, finger, joint), 0.8 * _seat))


## Which way the fingers lie where the hands are at rest on one another, or on the arms.
const MEETING := {"skirt": Vector3(-0.30, -0.90, 0.22), "crossed": Vector3(0.30, 0.92, -0.05), "clasped": Vector3(0.62, -0.70, 0.18), "shy": Vector3(0.70, 0.45, 0.10), "lap": Vector3(0.70, -0.45, 0.30)}


## Nobody stands on both feet for long. One hip takes the weight and goes up; the shoulders lean the other
## way to make up for it; the other knee gives, and its foot goes out a little. Now and then they change.
func _rest_on_a_leg(skel: Skeleton3D, delta: float) -> void:
	_shift -= delta
	if _shift < 0.0:
		_shift = randf_range(9.0, 22.0)
		_side = -_side
	_lean = lerpf(_lean, _side, 1.0 - exp(-2.2 * delta))
	var s := _lean * ease * _hold * (1.0 - knees)
	if absf(s) < 0.01:
		return
	var tall := skel.get_bone_global_rest(_tall[0][0]).origin.y
	var feet := {}
	for side: String in ["Left", "Right"]:
		feet[side] = skel.get_bone_global_pose(skel.find_bone(side + "Foot"))
	var hips: int = _tall[0][0]
	skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips) + Vector3(s * 0.044, -absf(s) * 0.018, 0.0) * tall)
	_spin(skel, hips, Vector3.BACK, s * 0.135)
	_spin(skel, hips, Vector3.UP, -s * 0.12)
	for part: Array in [["Spine", -0.085], ["Chest", -0.080], ["UpperChest", -0.060], ["Neck", 0.035], ["Head", 0.075]]:
		_spin(skel, _bones[part[0]], Vector3.BACK, s * float(part[1]))
	_spin(skel, _bones["Chest"], Vector3.UP, s * 0.10)
	for side: String in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		var free := maxf(-out * s, 0.0)
		var foot: Transform3D = feet[side]
		var goal := foot.origin + Vector3(out * 0.050, 0.0, 0.085) * tall * free
		_plant(skel, side, goal, Vector3(out * (0.10 + 0.25 * free), 0.0, 1.0))
		var f := skel.find_bone(side + "Foot")
		var now := skel.get_bone_global_pose(f).basis.get_rotation_quaternion()
		_turn_by(skel, f, Quaternion(Vector3.UP, out * 0.38 * free) * foot.basis.get_rotation_quaternion() * now.inverse())


## A leg to where its foot stands, the knee toward `ahead`.
func _plant(skel: Skeleton3D, side: String, goal: Vector3, ahead: Vector3) -> void:
	var up := skel.find_bone(side + "UpperLeg")
	var low := skel.find_bone(side + "LowerLeg")
	var foot := skel.find_bone(side + "Foot")
	var hip := skel.get_bone_global_pose(up).origin
	var knee := skel.get_bone_global_pose(low).origin
	var ankle := skel.get_bone_global_pose(foot).origin
	var a := hip.distance_to(knee)
	var b := knee.distance_to(ankle)
	var line := goal - hip
	var d := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.0015)
	line = line.normalized()
	ahead = (ahead - line * ahead.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var bend := hip + line * along + ahead * sqrt(maxf(a * a - along * along, 0.0))
	_swing(skel, up, knee - hip, bend - hip)
	var pose := skel.get_bone_global_pose(low).origin
	_swing(skel, low, skel.get_bone_global_pose(foot).origin - pose, hip + line * d - pose)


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
						_tall.append([bone, 0.88 if finger != "Thumb" else 0.75, loose(skel, bone, side, finger, joint)])
	var legs := _hold * (1.0 - knees)
	for i in _tall.size():
		var bone: int = _tall[i][0]
		if bone >= 0:
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(_tall[i][2] if _tall[i].size() > 2 else skel.get_bone_rest(bone).basis.get_rotation_quaternion(), float(_tall[i][1]) * (legs if i == 0 or i > 3 and i < 10 else _hold)))
	var hips: int = _tall[0][0]
	skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips).lerp(skel.get_bone_rest(hips).origin, 0.9 * legs))
	for side: float in [1.0, -1.0]:   # feet a little apart, each straight under its own leg
		var i := 4 if side > 0.0 else 5
		_spin(skel, _tall[i][0], Vector3.BACK, -side * apart * legs)
		_spin(skel, _tall[i + 4][0], Vector3.BACK, side * apart * legs)
