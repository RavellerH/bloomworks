class_name SpellPose
extends SkeletonModifier3D
## The witch's hands at work: a gesture for each kind of spell, laid over whatever her legs are doing,
## so that she can cast walking, running or on her broom. A gesture is a row of moments: when, where the
## right hand is, which way the wand points, and how far her chest turns. Places are in arm's lengths
## from her shoulder (to her right, up, toward what she is casting at).

const HANDS := "hands"       # a gesture done with the open hand: no wand
const GESTURES := {
	"place": [[0.0, Vector3(0.18, -0.30, 0.55), Vector3(0.0, 0.7, 0.7), 0.0], [0.17, Vector3(0.32, 0.62, 0.40), Vector3(0.25, 1.0, -0.15), 14.0],
		[0.31, Vector3(0.04, 0.06, 0.93), Vector3(-0.05, -0.30, 1.0), -12.0], [0.42, Vector3(0.02, -0.02, 0.91), Vector3(0.0, -0.45, 0.9), -10.0], [0.66, Vector3(0.14, -0.18, 0.72), Vector3(0.0, 0.25, 1.0), 0.0]],
	"remove": [[0.0, Vector3(0.10, -0.10, 0.80), Vector3(0.0, -0.3, 1.0), 0.0], [0.13, Vector3(-0.26, 0.02, 0.82), Vector3(-0.5, 0.0, 0.9), -10.0], [0.24, Vector3(0.02, -0.34, 0.80), Vector3(0.0, -0.7, 0.8), 0.0],
		[0.33, Vector3(0.34, -0.02, 0.80), Vector3(0.5, 0.0, 0.9), 8.0], [0.46, Vector3(0.28, 0.80, 0.46), Vector3(0.15, 1.0, 0.0), 12.0], [0.74, Vector3(0.20, 0.10, 0.66), Vector3(0.1, 0.8, 0.5), 0.0]],
	"gather": [[0.0, Vector3(0.14, -0.35, 0.60), Vector3(0.0, -0.2, 1.0), 0.0], [0.20, Vector3(0.02, -0.08, 0.98), Vector3(0.0, 0.1, 1.0), -14.0], [0.34, Vector3(0.02, -0.02, 0.94), Vector3(0.0, 0.6, 0.8), -12.0],
		[0.52, Vector3(0.10, 0.20, 0.86), Vector3(0.1, 1.0, 0.5), -4.0], [0.80, Vector3(-0.06, 0.04, 0.52), Vector3(-0.2, 1.0, 0.4), 5.0], [1.05, Vector3(-0.06, 0.00, 0.50), Vector3(-0.2, 1.0, 0.4), 3.0]],
	"paint": [[0.0, Vector3(-0.30, 0.10, 0.78), Vector3(-0.7, 0.2, 0.8), -8.0], [0.12, Vector3(-0.42, 0.24, 0.74), Vector3(-0.9, 0.3, 0.7), -14.0], [0.34, Vector3(0.50, 0.12, 0.74), Vector3(-0.3, -0.1, 1.0), 14.0],
		[0.44, Vector3(0.54, -0.02, 0.70), Vector3(0.7, -0.1, 0.8), 14.0], [0.66, Vector3(-0.38, -0.14, 0.78), Vector3(0.3, 0.0, 1.0), -12.0], [0.88, Vector3(0.02, -0.12, 0.76), Vector3(-0.2, 0.1, 1.0), 0.0]],
	"trace": [[0.0, Vector3(0.02, 0.30, 0.82), Vector3(0.0, 0.4, 1.0), 0.0], [0.12, Vector3(0.30, 0.06, 0.84), Vector3(0.35, 0.05, 1.0), 6.0], [0.24, Vector3(0.02, -0.22, 0.84), Vector3(0.0, -0.3, 1.0), 2.0],
		[0.36, Vector3(-0.28, 0.06, 0.84), Vector3(-0.35, 0.05, 1.0), -6.0], [0.48, Vector3(0.02, 0.30, 0.82), Vector3(0.0, 0.4, 1.0), 0.0], [0.60, Vector3(0.02, 0.04, 0.97), Vector3(0.0, 0.0, 1.0), -8.0], [0.80, Vector3(0.10, -0.10, 0.76), Vector3(0.0, 0.2, 1.0), 0.0]],
	"attack": [[0.0, Vector3(0.36, 0.20, 0.10), Vector3(0.1, 0.9, 0.4), 16.0], [0.10, Vector3(0.40, 0.30, -0.06), Vector3(0.1, 1.0, 0.1), 22.0], [0.19, Vector3(0.02, 0.05, 0.99), Vector3(0.0, 0.0, 1.0), -18.0], [0.30, Vector3(0.02, 0.08, 0.95), Vector3(0.0, 0.25, 1.0), -14.0], [0.52, Vector3(0.12, -0.12, 0.72), Vector3(0.0, 0.2, 1.0), 0.0]],
	"offer": [[0.0, Vector3(0.02, -0.40, 0.45), Vector3(-0.2, 0.5, 0.9), 0.0], [0.28, Vector3(-0.10, -0.10, 0.80), Vector3(-0.3, 0.5, 0.9), 0.0], [0.52, Vector3(0.06, 0.06, 0.88), Vector3(0.2, 0.2, 1.0), 0.0], [0.90, Vector3(0.10, -0.12, 0.76), Vector3(0.2, 0.3, 1.0), 0.0]],
}
## When the spell leaves her hand, and what is cast with the bare hand.
const RELEASE := {"place": 0.30, "remove": 0.44, "gather": 0.22, "paint": 0.14, "trace": 0.60, "attack": 0.18, "offer": 0.36}
const BARE := ["gather", "offer"]
const EASE_IN := 0.09
## With the wand out and nothing to cast, she keeps it clear of her skirts.
const READY := [Vector3(0.34, -0.80, 0.40), Vector3(0.12, 0.30, 1.0)]
const EASE_OUT := 0.24
const FINGERS := ["Index", "Middle", "Ring", "Little"]

signal released

var wand_out := false            # her fingers close round it
var close_up := false            # seen through her own eyes: hands held higher
var work: Array = []             # at a table: [where her right hand goes, which way it points, whether it holds something, which way her palm faces (if it matters)]
var stoop := 0.0                 # how far she bends down to it
var work_left: Array = []        # and the other hand: [where it goes, which way its fingers point]
var _at_work := 0.0
var _stooped := 0.0
var _left_at_work := 0.0
var _what := ""
var _t := 0.0
var _weight := 0.0
var _aim := Vector3.ZERO         # what she casts at, in the world
var _grip := 0.0
var _loose := false              # the spell has left her hand
var _bones: Dictionary = {}
var bends := Vector3(0.55, -1.0, -0.15)   # which way the elbow goes: outward, up, forward
var _last: Array = []            # where the hands were, for a gesture that follows on another


func begin(what: String, at: Vector3) -> void:
	_what = what
	_t = 0.0
	_aim = at
	_loose = false


func busy() -> bool:
	return _what != ""


func bare() -> bool:
	return _what in BARE


static func length(what: String) -> float:
	return GESTURES[what][-1][0]


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if _bones.is_empty():
		for b in ["Spine", "Chest", "UpperChest", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"]:
			_bones[b] = skel.find_bone(b)
	_grip = move_toward(_grip, 1.0 if wand_out or (not work.is_empty() and work[2]) else 0.0, delta * 7.0)
	if _what != "":
		_t += delta
		if not _loose and _t >= RELEASE[_what]:
			_loose = true
			released.emit()
		if _t >= length(_what) + EASE_OUT:
			_what = ""
			_last = []
	if _what == "" or _t > length(_what):
		_weight = move_toward(_weight, 0.0, delta / EASE_OUT)
	else:
		_weight = move_toward(_weight, 1.0, delta / EASE_IN)
	var idle := _grip * (1.0 - (_weight if _what != "" else 0.0))
	if idle > 0.01 and work.is_empty():
		var up := Vector3(0, 0.30 if close_up else 0.0, 0)
		_reach(skel, "Right", Vector3(-READY[0].x, READY[0].y, READY[0].z) + up, Vector3(-READY[1].x, READY[1].y, READY[1].z).normalized(), idle * 0.85, false)
	if _weight > 0.001 and _what != "":
		_gesture(skel, smoothstep(0.0, 1.0, _weight), delta)
	_at_work = move_toward(_at_work, 1.0 if not work.is_empty() else 0.0, delta * 4.0)
	_stooped = lerpf(_stooped, stoop, 1.0 - exp(-5.0 * delta))
	if _stooped > 0.005:
		for bone: String in ["Spine", "Chest", "UpperChest"]:
			_spin(skel, _bones[bone], Vector3.RIGHT, _stooped / 3.0)
	if not work.is_empty():
		var back := skel.global_transform.affine_inverse()
		var shoulder := skel.get_bone_global_pose(_bones.RightUpperArm).origin
		var arm := shoulder.distance_to(skel.get_bone_global_pose(_bones.RightLowerArm).origin) + skel.get_bone_global_pose(_bones.RightLowerArm).origin.distance_to(skel.get_bone_global_pose(_bones.RightHand).origin)
		_reach(skel, "Right", (back * (work[0] as Vector3) - shoulder) / (arm * 0.97), (back.basis * (work[1] as Vector3)).normalized(), smoothstep(0.0, 1.0, _at_work), not work[2])
		if work.size() > 3:
			_turn_palm(skel, (back.basis * (work[1] as Vector3)).normalized(), (back.basis * (work[3] as Vector3)).normalized(), smoothstep(0.0, 1.0, _at_work))
	_left_at_work = move_toward(_left_at_work, 1.0 if not work_left.is_empty() else 0.0, delta * 4.0)
	if not work_left.is_empty():
		var back := skel.global_transform.affine_inverse()
		var shoulder := skel.get_bone_global_pose(_bones.LeftUpperArm).origin
		var arm := shoulder.distance_to(skel.get_bone_global_pose(_bones.LeftLowerArm).origin) + skel.get_bone_global_pose(_bones.LeftLowerArm).origin.distance_to(skel.get_bone_global_pose(_bones.LeftHand).origin)
		_reach(skel, "Left", (back * (work_left[0] as Vector3) - shoulder) / (arm * 0.97), (back.basis * (work_left[1] as Vector3)).normalized(), smoothstep(0.0, 1.0, _left_at_work), true)
	if _grip > 0.01 or (_what != "" and bare() and _weight > 0.01):
		_fingers(skel)


## The moment of a gesture at time t, smoothly between the ones given.
static func moment(what: String, t: float) -> Array:
	var keys: Array = GESTURES[what]
	t = clampf(t, 0.0, keys[-1][0])
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= b[0]:
			var k: float = (t - a[0]) / (b[0] - a[0])
			var before: Array = keys[maxi(i - 1, 0)]
			var after: Array = keys[mini(i + 2, keys.size() - 1)]
			return [(a[1] as Vector3).cubic_interpolate(b[1], before[1], after[1], k), (a[2] as Vector3).lerp(b[2], smoothstep(0.0, 1.0, k)), lerpf(a[3], b[3], smoothstep(0.0, 1.0, k))]
	return [keys[-1][1], keys[-1][2], keys[-1][3]]


func _gesture(skel: Skeleton3D, w: float, delta: float) -> void:
	var now := moment(_what, _t)
	# Toward what she casts at, as far round as an arm goes. Her front is +Z here and her right is -X.
	var chest := skel.get_bone_global_pose(_bones.UpperChest)
	var to := skel.global_transform.affine_inverse() * _aim - chest.origin
	var yaw := clampf(atan2(to.x, to.z), deg_to_rad(-105.0), deg_to_rad(80.0))
	var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.75, 0.75) * 0.6
	var twist := clampf(yaw * 0.55, -0.7, 0.7) - deg_to_rad(now[2])
	for bone: String in ["Spine", "Chest", "UpperChest"]:
		_spin(skel, _bones[bone], Vector3.UP, twist / 3.0 * w)
	var ahead := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var place := ahead * Vector3(-now[0].x, now[0].y + (0.26 if close_up else 0.0), now[0].z)
	var point := (ahead * Vector3(-now[1].x, now[1].y, now[1].z)).normalized()
	if _last.is_empty():
		_last = [place, point]
	var follow := 1.0 - exp(-38.0 * delta)
	_last = [_last[0].lerp(place, follow), _last[1].slerp(point, follow) if _last[1].dot(point) > -0.98 else point]
	_reach(skel, "Right", _last[0], _last[1], w)
	if _what == "offer":   # both hands together
		_reach(skel, "Left", ahead * Vector3(now[0].x * 0.8 + 0.02, now[0].y - 0.02, now[0].z), (ahead * Vector3(now[1].x, now[1].y, now[1].z)).normalized(), w)


## Two bones to a place: the elbow hangs down and out.
func _reach(skel: Skeleton3D, side: String, place: Vector3, point: Vector3, w: float, open := bare()) -> void:
	var up: int = _bones[side + "UpperArm"]
	var low: int = _bones[side + "LowerArm"]
	var hand: int = _bones[side + "Hand"]
	var shoulder := skel.get_bone_global_pose(up).origin
	var elbow := skel.get_bone_global_pose(low).origin
	var wrist := skel.get_bone_global_pose(hand).origin
	var a := shoulder.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	var goal := wrist.lerp(shoulder + place * (a + b) * 0.97, w)
	var line := goal - shoulder
	var d := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.002)
	line = line.normalized()
	var out := Vector3(-bends.x if side == "Right" else bends.x, bends.y, bends.z)
	out = (out - line * out.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var bend := shoulder + line * along + out * sqrt(maxf(a * a - along * along, 0.0))
	if w < 1.0:   # her own elbow, while she eases in and out of it
		bend = shoulder + (elbow - shoulder).normalized().slerp((bend - shoulder).normalized(), w) * a
	_swing(skel, up, elbow - shoulder, bend - shoulder)
	var pose := skel.get_bone_global_pose(low)
	_swing(skel, low, skel.get_bone_global_pose(hand).origin - pose.origin, goal - pose.origin)
	_lay_hand(skel, side, hand, point, w, open)


## Which way the hand goes on from the arm.
func _lay_hand(skel: Skeleton3D, side: String, hand: int, point: Vector3, w: float, open: bool) -> void:
	var held := skel.get_bone_global_pose(hand).basis.orthonormalized()
	var axis := held * (wand_axis(skel, side) if not open else finger_axis(skel, side))
	var turn := Quaternion(axis, point) if axis.dot(point) > -0.99 else Quaternion.IDENTITY
	_turn_by(skel, hand, Quaternion.IDENTITY.slerp(turn, w * 0.9))


## Rolls her right hand about the line of its fingers until the palm faces `to`; the forearm takes half of it.
func _turn_palm(skel: Skeleton3D, point: Vector3, to: Vector3, w: float) -> void:
	var hand: int = _bones.RightHand
	var down := skel.get_bone_global_rest(hand).basis.orthonormalized().inverse() * Vector3.DOWN
	var palm := skel.get_bone_global_pose(hand).basis.orthonormalized() * down
	var roll := (palm - point * palm.dot(point)).normalized().signed_angle_to((to - point * to.dot(point)).normalized(), point) * w
	var low: int = _bones.RightLowerArm
	var arm := (skel.get_bone_global_pose(hand).origin - skel.get_bone_global_pose(low).origin).normalized()
	var held := skel.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	_turn_by(skel, low, Quaternion(arm, roll * 0.5))
	_turn_by(skel, hand, Quaternion(point, roll) * held * skel.get_bone_global_pose(hand).basis.get_rotation_quaternion().inverse())


## Which way a wand lies in her fist, and which way her fingers go, in the hand's own space.
static func wand_axis(skel: Skeleton3D, side := "Right") -> Vector3:
	var out := Vector3(-1 if side == "Right" else 1, 0, 0)
	return skel.get_bone_global_rest(skel.find_bone(side + "Hand")).basis.orthonormalized().inverse() * (Vector3(0, -0.10, 0.62) + out * 0.78).normalized()


static func finger_axis(skel: Skeleton3D, side := "Right") -> Vector3:
	return skel.get_bone_global_rest(skel.find_bone(side + "Hand")).basis.orthonormalized().inverse() * Vector3(-1 if side == "Right" else 1, 0, 0)


## Closes her hand round the wand, or opens it to call something over.
func _fingers(skel: Skeleton3D) -> void:
	var open := _what != "" and bare()
	var curl := lerpf(0.0, 0.95, _grip) if not open else 0.10 + 0.55 * smoothstep(0.72, 0.86, _t) * _weight
	for finger: String in FINGERS:
		for part: Array in [["Proximal", 1.0], ["Intermediate", 1.25], ["Distal", 0.8]]:
			var i := skel.find_bone("Right%s%s" % [finger, part[0]])
			var rest := skel.get_bone_rest(i).basis.get_rotation_quaternion()
			# Fingers close about the line across the palm (toward her front, in the rest pose).
			var across := skel.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(rest * Quaternion(across, curl * part[1]), maxf(_grip, _weight if open else 0.0)))


func _swing(skel: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	from = from.normalized()
	to = to.normalized()
	if from.dot(to) > -0.999:
		_turn_by(skel, bone, Quaternion(from, to))


## Turns a bone by `q`, given in the skeleton's own space.
func _turn_by(skel: Skeleton3D, bone: int, q: Quaternion) -> void:
	var parent := skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (parent.inverse() * q * parent * skel.get_bone_pose_rotation(bone)).normalized())


func _spin(skel: Skeleton3D, bone: int, axis: Vector3, radians: float) -> void:
	if bone >= 0:
		_turn_by(skel, bone, Quaternion(axis, radians))
