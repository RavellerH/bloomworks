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
