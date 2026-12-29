class_name Bearing
extends SpellPose
## Carries a townsperson the way they carry themselves: hands on hips, arms crossed, a wave, a shrug
## (see Manners). Laid over the plain idle, with the arms reached into place as the witch's are.

const EASE := 0.28
const FOLDED := 0.30         # a wrist is never nearer to its own shoulder, in arms
## Which way the fingers go in what is done with hands on oneself or together: inwards, up, forward.
const FINGERTIPS := {"heart": Vector3(0.80, 0.55, 0.05), "bow": Vector3(0.80, 0.50, 0.05), "sniff": Vector3(0.40, 0.90, 0.15), "kiss": Vector3(0.35, 0.90, 0.25)}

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
var girth: Girth             # what their hands are kept out of
var close := true            # near enough for it to be seen
var _pushed := {"Left": [Vector3.ZERO, 0.0], "Right": [Vector3.ZERO, 0.0]}
var _palm := {"Left": Vector3.ZERO, "Right": Vector3.ZERO}   # where each is to look; nothing, as the clip has it

var chats := false            # talking with somebody from the chair
var says := false             # and it's their turn
var _round := 0.0             # how far the shoulders have come round to her
var _attends := 0.0
var _hand := 0.0              # how much one hand is in it
var regard := Vector3.INF     # what their head is turned to, in the world
var _turned := Vector2.ZERO  # how far round it is by now: to the side, and up
var _aside := 0.0            # seconds of looking away to think
var _away := 1.0             # to which side
var _tilt := 0.0             # seconds of a head on one side
var _tilted := 0.0
var _nodding := 0.0          # seconds left of a small nod

const BENDS := 0.80          # as far as a wrist goes, in radians, without anybody noticing it
const TURNS := 2.30          # and as far as a forearm turns
const NEAR := 0.022          # from the middle of a hand to what it lies on
## Where the palms look: "in" to their own body, "me" to whoever is in front, "up", "each" to the other hand.
const PALMS := {"wave": "me", "shrug": "up", "conjure": "up", "point_up": "me", "cheer": "me", "stretch": "up", "clap": "each", "box": "each", "curtsy": "down", "twirl": "down", "hem": "in", "hammer": "each", "sip": "each", "hug": "in", "hug_down": "in", "kiss": "in", "hat": "down", "hush": "each", "letter": "up", "treasure": "up"}
const RAISED := ["wave", "point_up", "cheer"]
## How far the fingers close, beyond what they do by themselves: the first one, and the other three.
const SHUT := {"point_up": [0.0, 1.35], "hush": [0.0, 1.35], "box": [1.25, 1.35], "hammer": [1.2, 1.3], "hat": [0.45, 0.5], "glasses": [0.25, 0.9], "curtsy": [0.7, 0.8], "sip": [0.8, 0.85], "brush": [0.9, 1.0], "chin": [0.80, 1.05], "think": [0.80, 1.05], "hem": [0.6, 0.7],
	"wave": [0.08, 0.14], "clap": [0.05, 0.08], "cheer": [0.10, 0.16], "letter": [0.40, 0.52], "treasure": [0.50, 0.62],
	"clasped": [0.10, 0.16], "shy": [0.40, 0.50], "lap": [0.40, 0.50], "crossed": [0.24, 0.30], "hips": [0.25, 0.45], "one_hip": [0.25, 0.45]}
const EASY := [0.24, 0.36]      # for whatever has none of its own: nobody holds their fingers straight
## A hand at the face, from the chin of whoever it is: [how far along the hand, from the wrist, that place is (in
## forearms), where it goes, which way the fingers point]. For the right one.
const FACE := {"chin": [0.36, Vector3(-0.012, -0.040, 0.030), Vector3(0.50, 0.80, -0.20)], "think": [0.36, Vector3(-0.012, -0.040, 0.030), Vector3(0.50, 0.80, -0.20)],
	"glasses": [0.62, Vector3(-0.060, 0.080, 0.000), Vector3(0.25, 0.85, -0.30)], "hush": [0.66, Vector3(0.0, 0.050, 0.030), Vector3(0.25, 0.95, -0.05)], "giggle": [0.42, Vector3(-0.010, 0.012, 0.045), Vector3(0.60, 0.75, -0.10)]}
## Arms folded as men fold them. For the right one and then the left: how far down the other upper arm the hand goes
## in, how far inside of it, how far forward; then where each elbow points, and how much each hand looks up.
const FOLDS := {
	"marlow": [0.62, 1.376, 0.037, 0.719, 1.273, -0.049, 1.479, 0.609, 0.967, 1.2, 0.111, -0.172],
	"fennick": [0.606, 1.38, 0.034, 0.728, 1.325, -0.055, 1.14, 0.911, 0.463, 1.2, 0.076, -0.122],
	"orin": [0.692, 1.668, 0.025, 0.803, 1.052, -0.039, 1.166, 1.2, 0.755, 1.2, 0.066, 0.187],
	"rowan": [0.633, 1.509, 0.033, 0.823, 1.419, -0.068, 1.267, 1.116, 0.569, 1.2, 0.102, -0.154],
	"vesper": [0.699, 1.862, 0.023, 0.855, 1.107, -0.04, 1.116, 1.155, 0.966, 1.195, 0.179, 0.193],
	"garrick": [0.733, 1.674, 0.021, 0.701, 1.097, -0.033, 1.436, 1.2, 0.717, 1.2, 0.118, 0.423],
	"barnaby": [0.723, 1.934, 0.017, 0.95, 1.352, -0.05, 1.007, 1.2, 0.561, 1.2, 0.087, 0.102],
}
var fold: Array = FOLDS.orin
const AHEAD := Vector3(1.30, -1.0, -0.15)      # where a broad chest leaves room for the elbow of a hand at the chin
const LAID := {"crossed": 0.0, "clasped": 0.030, "shy": 0.030, "lap": 0.030}      # the right hand lies on the left


## A little something with the head while they talk or listen: "aside", "tilt" or "nod".
func hint(what: String) -> void:
	match what:
		"aside":
			_aside = randf_range(0.8, 1.3)
			_away = -_away
		"tilt":
			_tilt = randf_range(0.9, 1.5)
		"nod":
			_nodding = NOD


const NOD := 0.62
const ROUND := Vector2(1.15, 0.42)       # as far as a head goes without the rest: to the side, and up or down


## The head goes to whatever they are attending to, the neck with it and the shoulders a little.
func _regard(skel: Skeleton3D, delta: float) -> void:
	_aside = maxf(_aside - delta, 0.0)
	_tilt = maxf(_tilt - delta, 0.0)
	_nodding = maxf(_nodding - delta, 0.0)
	var to := Vector2.ZERO
	if regard != Vector3.INF:
		var way := skel.global_transform.affine_inverse() * regard - skel.get_bone_global_pose(_bones.Head).origin
		to = Vector2(atan2(way.x, way.z), atan2(way.y, Vector2(way.x, way.z).length()))
		to.x -= _round
		to = to.clamp(-ROUND, ROUND) if absf(to.x) < 2.2 else Vector2.ZERO
		if _aside > 0.0:
			to += Vector2(0.34 * _away, 0.10)
	_turned = _turned.lerp(to, 1.0 - exp(-(4.2 if regard != Vector3.INF else 2.4) * delta))
	_tilted = lerpf(_tilted, 0.13 if _tilt > 0.0 else 0.0, 1.0 - exp(-5.0 * delta))
	var nod := sin((1.0 - _nodding / NOD) * PI) * 0.17 if _nodding > 0.0 else 0.0
	if _turned.length() + _tilted + nod < 0.004:
		return
	for part: Array in [["UpperChest", 0.12], ["Neck", 0.36], ["Head", 0.52]]:
		var bone: int = _bones[part[0]]
		_spin(skel, bone, Vector3.RIGHT, (nod - _turned.y) * float(part[1]))
		_spin(skel, bone, Vector3.UP, _turned.x * float(part[1]))
	_spin(skel, _bones.Head, Vector3.BACK, _tilted)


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
	var quick := EASE * (1.7 if stance == "behind" else 1.0)      # it's a longer way round
	if _doing != "":
		_at += delta
		if _at > Manners.GESTURES[_doing][0] or not standing:
			_act = move_toward(_act, 0.0, delta / quick)
			if _act == 0.0:
				_doing = ""
		else:
			_act = move_toward(_act, 1.0, delta / quick)
	_seat = move_toward(_seat, 1.0 if sitting else 0.0, delta / EASE)
	if _seat > 0.01 and _hold < 0.99:
		_sit_easy(skel)
		_sit_and_talk(skel, delta)
	if _hold < 0.01:
		_regard(skel, delta)
		_keep_clear(skel, delta)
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
	for bone: String in ["Neck", "Head"]:
		_spin(skel, _bones[bone], Vector3.RIGHT, head.x * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.UP, head.y * 0.5 * _hold)
		_spin(skel, _bones[bone], Vector3.BACK, head.z * 0.5 * _hold)
	_regard(skel, delta)
	var met := _meet(skel, stance) if stance in LAID or stance in FACE else []
	var goes := _meet(skel, _doing) if k > 0.0 and _doing in FACE else []
	for side: String in ["Right", "Left"]:
		var i := 0 if side == "Right" else 1
		var still = rest[i] if not rest.is_empty() else null
		var moved = does[1 + i] if k > 0.0 else null
		if still == null and moved == null:
			continue
		var place: Vector3 = still if still != null else moved
		var weight := _hold * (1.0 if still != null else k)
		var chest_out := man and still != null and stance == "chin"
		bends = AHEAD if chest_out else (rest[2] if stance != "crossed" or not man else Vector3(fold[6 + i * 2], -1.0, fold[7 + i * 2])) if still != null else does[5]
		var there := not met.is_empty() and still != null
		if there:
			place = met[i][0]
			if moved == null and side == "Left" and k > 0.0 and does[1] != null:     # nothing left for it to hold on to
				weight *= 1.0 - k
		if moved != null:
			var beat := sin(_at * TAU * float(does[4])) * (does[3] as Vector3)
			var to: Vector3 = moved
			if not goes.is_empty() and goes[i] != null:
				to = goes[i][0]
			elif there and to.x < 0.0:
				to.x *= _wide
			place = _sweep(place, to + beat, k)
			bends = bends.lerp(AHEAD if man and _doing == "think" else does[5], k)
		place.y += sin(_breath * 1.6) * 0.008
		if moved != null and place.length() < FOLDED * k and (goes.is_empty() or goes[i] == null):
			place = place.normalized() * FOLDED * k
		var out := -1.0 if side == "Right" else 1.0
		if place.x < 0.0 and not there and (goes.is_empty() or goes[i] == null):     # what meets in the middle meets there on anybody
			place.x *= _wide
		var point := Vector3(-out * 0.7, -0.25, 0.65).lerp(Vector3(-out * 0.2, 1.0, 0.15), smoothstep(0.12, 0.46, place.y))
		if _doing == "conjure" and k > 0.3:      # palms up, on either side of it
			point = Vector3(-out * 0.15, 0.25, 1.0)
		elif _doing in FINGERTIPS and k > 0.0:
			var tips: Vector3 = FINGERTIPS[_doing]
			point = point.lerp(Vector3(-out * tips.x, tips.y, tips.z), k)
		if still != null and stance in MEETING:
			point = Vector3(-out * MEETING[stance].x, MEETING[stance].y, MEETING[stance].z).lerp(point, smoothstep(0.25, 0.75, k))
		if there:
			point = (met[i][1] as Vector3).lerp(point, k if moved != null else 0.0)
		if not goes.is_empty() and goes[i] != null:
			point = point.lerp(goes[i][1], k)
		if not there:
			point = point.lerp(Vector3(-out * 0.9, -0.3, -0.2), smoothstep(0.06, -0.10, place.z) * smoothstep(0.06, -0.10, place.y))
		var what := _doing if k > 0.5 and moved != null else stance
		_palm[side] = _looks(what, side, place)
		if still == null and weight > 0.02 and weight < 1.0:      # from hanging down: round the shoulder too, not past it
			place = _from_hanging(skel, side, place, weight)
		_reach(skel, side, Vector3(place.x * out, place.y, place.z), point.normalized(), weight, true)
		if girth:
			_close(skel, side, what, SHUT.get(what, EASY) if side == "Right" or what not in ["chin", "think"] else ([0.80, 0.95] if man else [0.42, 0.50]), absf(k * 2.0 - 1.0) * weight)
	_keep_clear(skel, delta)
	_shrug_up(skel)


## An arm that goes up takes its shoulder along.
func _shrug_up(skel: Skeleton3D) -> void:
	for side: String in ["Left", "Right"]:
		var arm := skel.get_bone_global_pose(_bones[side + "UpperArm"])
		var up := (skel.get_bone_global_pose(_bones[side + "LowerArm"]).origin - arm.origin).normalized().y
		var much := smoothstep(-0.35, 0.95, up) * 0.42
		if much < 0.004:
			continue
		var turn := Quaternion(Vector3.BACK, much if side == "Left" else -much)
		_turn_by(skel, skel.find_bone(side + "Shoulder"), turn)
		_turn_by(skel, _bones[side + "UpperArm"], turn.inverse())


## Where to reach for, so that reaching `w` of the way there from where the hand hangs is on the way of _sweep.
func _from_hanging(skel: Skeleton3D, side: String, to: Vector3, w: float) -> Vector3:
	var shoulder := skel.get_bone_global_pose(_bones[side + "UpperArm"]).origin
	var elbow := skel.get_bone_global_pose(_bones[side + "LowerArm"]).origin
	var wrist := skel.get_bone_global_pose(_bones[side + "Hand"]).origin
	var now := (wrist - shoulder) / ((shoulder.distance_to(elbow) + elbow.distance_to(wrist)) * 0.97)
	now.x *= -1.0 if side == "Right" else 1.0
	return now + (_sweep(now, to, w) - now) / w


## From one place to another as an arm goes: round its own shoulder, and round the body when one of the two is
## behind it. Straight there is through both.
static func _sweep(a: Vector3, b: Vector3, k: float) -> Vector3:
	if k <= 0.0 or k >= 1.0:
		return a.lerp(b, k)
	var way: Array[Vector3] = [a]
	if minf(a.z, b.z) < -0.12 and maxf(a.z, b.z) > 0.0 and minf(a.y, b.y) < -0.3:
		way.append(Vector3(0.95, -0.80, -0.10))       # well out to the side, and only then to the front
	if a.y < -0.1 and b.y > 0.1:
		way.append(Vector3(0.30, -0.10, 0.85))        # up in front of them
	elif way.size() == 2 and b.x < -0.2:
		way.append(Vector3(0.25, -0.45, 0.85))        # and across from the front
	if b.y > 0.1 and b.z < -0.05:
		way.append(Vector3(0.85, 0.42, 0.15))         # round the side of the head, to the back of it
	way.append(b)
	if way.size() == 2:
		return a.lerp(b, k) if a.normalized().dot(b.normalized()) < -0.98 else a.normalized().slerp(b.normalized(), k) * maxf(lerpf(a.length(), b.length(), k), minf(minf(a.length(), b.length()), 0.42))
	while way.size() > 1:
		for i in way.size() - 1:
			way[i] = way[i].lerp(way[i + 1], k)
		way.pop_back()
	return way[0]


## Hands that lie on one another, or on the other arm, go by where that is on this very body: [where the wrist
## goes, as in Manners.STANCES, and which way the fingers point] for the right one and the left. So does one
## at the face; the other then holds up the elbow, or is left alone (null).
func _meet(skel: Skeleton3D, what: String) -> Array:
	var out := []
	var at := {}
	for side: String in ["Right", "Left"]:
		var s := skel.get_bone_global_pose(_bones[side + "UpperArm"]).origin
		var e := skel.get_bone_global_pose(_bones[side + "LowerArm"]).origin
		var h := skel.get_bone_global_pose(_bones[side + "Hand"]).origin
		at[side] = [s, s.distance_to(e), e.distance_to(h)]
	var thick := girth.arm if girth else Vector2(0.045, 0.036)
	var long: float = at.Left[1] + at.Left[2]
	var palm: float = at.Left[2] * 0.36        # from the wrist to the middle of the hand
	var goal := {}
	var way := {}
	if what == "crossed" and man:          # both hands out of sight, each between the other arm and the ribs
		var f := fold
		way = {"Right": Vector3(0.74, f[10], -0.66).normalized(), "Left": Vector3(-0.70, f[11], -0.70).normalized()}
		goal = {"Right": at.Left[0] + Vector3(-0.10, -0.66 * at.Left[1], 0.10), "Left": at.Right[0] + Vector3(0.10, -0.66 * at.Left[1], 0.08)}
		for turn in 4:                         # each arm lies where the other lets it
			var el := _elbow(at.Left[0], goal.Left, at.Left[1], at.Left[2], Vector3(f[8], -1.0, f[9]))
			var er := _elbow(at.Right[0], goal.Right, at.Right[1], at.Right[2], Vector3(-f[6], -1.0, f[7]))
			goal = {"Right": at.Left[0].lerp(el, f[0]) + Vector3(-thick.x * f[1], 0.0, f[2]) - way.Right * palm,
				"Left": at.Right[0].lerp(er, f[3]) + Vector3(thick.x * f[4], 0.0, f[5]) - way.Left * palm}
	elif what == "crossed":
		way = {"Right": Vector3(0.93, 0.30, -0.16).normalized(), "Left": Vector3(-0.68, 0.24, -0.70).normalized()}
		goal = {"Right": at.Left[0] + Vector3(-0.10, -0.62 * at.Left[1], 0.10), "Left": at.Right[0] + Vector3(0.10, -0.70 * at.Left[1], 0.10)}
		for turn in 4:                         # each arm lies where the other lets it
			var el := _elbow(at.Left[0], goal.Left, at.Left[1], at.Left[2], Vector3(0.45, -1.0, 0.25))
			var er := _elbow(at.Right[0], goal.Right, at.Right[1], at.Right[2], Vector3(-0.45, -1.0, 0.30))
			var off := _off(at.Left[0], el)
			var on: Vector3 = at.Left[0].lerp(el, 0.70) + off * (thick.x + 0.016)
			way.Right = (Vector3(0.93, 0.34, 0.0) - off * (Vector3(0.93, 0.34, 0.0).dot(off) + 0.12)).normalized()
			var under: Vector3 = at.Right[0].lerp(er, 0.56) + Vector3(thick.x + 0.020, 0.0, -0.005)
			goal = {"Right": on - way.Right * palm, "Left": under - way.Left * palm}
	elif what in FACE:
		var face := skel.get_bone_global_pose(_bones.Head)
		var chin := girth.chin if girth else Vector3(0.0, 0.01, 0.075)
		way = {"Right": (FACE[what][2] as Vector3).normalized()}
		goal = {"Right": face.origin + (face.basis * skel.get_bone_global_rest(_bones.Head).basis.inverse()).orthonormalized() * (chin + FACE[what][1]) - way.Right * at.Right[2] * float(FACE[what][0])}
		if what in ["chin", "think"]:
			var er := _elbow(at.Right[0], goal.Right, at.Right[1], at.Right[2], Vector3(-AHEAD.x, AHEAD.y, AHEAD.z) if man else Vector3(-0.5, -1.0, -0.45))
			way.Left = Vector3(-0.92, 0.12, 0.10).normalized()
			goal.Left = er + Vector3(0.0, -thick.y - 0.014, 0.012) - way.Left * palm
	else:
		var rest: Array = Manners.STANCES[what]
		var middle := Vector3(0.0, at.Left[0].y + rest[1].y * long, at.Left[0].z + rest[1].z * long)
		way = {"Right": Vector3(MEETING[what].x, MEETING[what].y, MEETING[what].z).normalized(), "Left": Vector3(-MEETING[what].x, MEETING[what].y, MEETING[what].z).normalized()}
		var over := 0.020 if what == "clasped" else 0.0      # one across the other, not tip to tip
		goal = {"Right": middle + Vector3(over, 0.004, 0.030) - way.Right * palm, "Left": middle - Vector3(over, 0, 0) - way.Left * palm}
	for side: String in ["Right", "Left"]:
		if not goal.has(side):
			out.append(null)
			continue
		var o := -1.0 if side == "Right" else 1.0
		var p: Vector3 = (goal[side] - at[side][0]) / ((at[side][1] + at[side][2]) * 0.97)
		out.append([Vector3(p.x * o, p.y, p.z), way[side]])
	return out


## Straight out of the front of an arm.
static func _off(from: Vector3, to: Vector3) -> Vector3:
	var along := (to - from).normalized()
	return (Vector3(0, 0, 1) - along * along.z).normalized()


## Where a wrist belongs, now that the arm its hand lies on, or the elbow it holds up, is where it is going to stay.
func _touch(skel: Skeleton3D, side: String, ahead: Vector3, long: float) -> Variant:
	var by := "Left" if side == "Right" else "Right"
	var up := skel.get_bone_global_pose(_bones[by + "UpperArm"]).origin
	var low := skel.get_bone_global_pose(_bones[by + "LowerArm"]).origin
	if side == "Right" and stance == "crossed" and not man and _act < 0.5:
		return up.lerp(low, 0.70) + _off(up, low) * (girth.sleeve(skel, by, 0, 0.70, _off(up, low)) + 0.016) - ahead * long * 0.36
	if side == "Left" and (stance == "chin" and _act < 0.5 or _doing == "think" and _act > 0.5):
		return low + Vector3(0.0, -girth.sleeve(skel, by, 1, 0.06, Vector3.DOWN) - 0.014, 0.012) - ahead * long * 0.36
	return null


static func _elbow(shoulder: Vector3, wrist: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var line := wrist - shoulder
	var d := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.002)
	line = line.normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	return shoulder + line * along + (pole - line * pole.dot(line)).normalized() * sqrt(maxf(a * a - along * along, 0.0))


## Fingers, wrists and elbows, all of them outside of the body and what it has on.
func _keep_clear(skel: Skeleton3D, delta: float) -> void:
	if girth == null or not close:
		return
	var now := girth.pose(skel)
	var soft := 1.0 - exp(-16.0 * delta)
	for side: String in ["Right", "Left"] if stance == "chin" or _doing == "think" else ["Left", "Right"]:
		var up: int = _bones[side + "UpperArm"]
		var low: int = _bones[side + "LowerArm"]
		var hand: int = _bones[side + "Hand"]
		var over: float = LAID.get(stance, 0.0) * _hold * (1.0 - _act) if side == "Right" else 0.0
		var shoulder := skel.get_bone_global_pose(up).origin
		var elbow := skel.get_bone_global_pose(low).origin
		var held := skel.get_bone_global_pose(hand)
		var wrist := held.origin
		var ahead := (held.basis.orthonormalized() * finger_axis(skel, side)).normalized()
		var long := elbow.distance_to(wrist)
		var push := Vector3.ZERO
		var tucked := (side == "Left" or man) and stance == "crossed" and _hold > 0.5 and _act < 0.5   # out of sight, under the other arm
		if side == "Right" and _hold > 0.5 and (_act > 0.5 and _doing in FACE or _act < 0.5 and stance in FACE):
			tucked = true
		for part: Array in [[0.0, 0.012]] if tucked else [[0.0, 0.012], [0.30, 0.0], [0.62, -0.006]]:      # wrist, palm, fingertips
			var more := girth.out(wrist + push + ahead * long * float(part[0]), NEAR + over + float(part[1]), now)
			push += more
		if _doing in RAISED and _act > 0.2:      # beside the head, not before the face
			var face := skel.get_bone_global_pose(_bones.Head).origin + Vector3(0, 0.09, 0)
			var from_it := (wrist + push + ahead * long * 0.35 - face) * Vector3(1, 0, 1)
			push += (Vector3(1.0 if side == "Left" else -1.0, 0, 0.35)).normalized() * maxf(0.21 - from_it.length(), 0.0) * _act
		if _hold > 0.5:
			var there: Variant = _touch(skel, side, ahead, long)
			if there != null:
				push = push.lerp((there as Vector3) - wrist, absf(_act * 2.0 - 1.0))
				if side == "Left":
					push += girth.out(wrist + push, NEAR, now)
		var was: Array = _pushed[side]
		was[0] = (was[0] as Vector3).lerp(push, soft)
		var goal: Vector3 = wrist + was[0]
		if not tucked or not man and stance == "crossed":          # the easing lets a quick hand in; the body doesn't
			for part: float in [0.0, 0.30, 0.62]:
				goal += girth.out(goal + ahead * long * part, -0.012 if tucked else 0.0, now)
		var a := shoulder.distance_to(elbow)
		var line := goal - shoulder
		var d := clampf(line.length(), absf(a - long) + 0.01, a + long - 0.002)
		line = line.normalized()
		var along := (a * a - long * long + d * d) / (2.0 * d)
		var wide := sqrt(maxf(a * a - along * along, 0.0))
		var pole := elbow - shoulder
		pole = pole - line * pole.dot(line)
		if pole.length() < 0.004:
			pole = Vector3(0, 0, -1) - line * -line.z
		pole = pole.normalized()
		var outward := Vector3(1.0 if side == "Left" else -1.0, 0.15, 0.0)
		var sign_ := 1.0 if pole.cross(outward).dot(line) > 0.0 else -1.0
		var swing := 0.0
		if wide > 0.02 and not (tucked and man and stance == "crossed"):
			for k in 6:
				var e := shoulder + line * along + pole.rotated(line, sign_ * k * 0.22) * wide
				var mid := girth.out(e.lerp(shoulder + line * d, 0.45), 0.034 + over, now).length()
				swing = k * 0.22
				if maxf(girth.out(e, 0.030, now).length(), mid) < 0.006:
					break
		was[1] = lerpf(was[1], swing * sign_, soft)
		if (was[0] as Vector3).length() < 0.001 and absf(was[1]) < 0.01:
			continue
		var bend := shoulder + line * along + pole.rotated(line, was[1]) * wide
		var kept := held.basis.get_rotation_quaternion()
		_swing(skel, up, elbow - shoulder, bend - shoulder)
		var from := skel.get_bone_global_pose(low).origin
		_swing(skel, low, skel.get_bone_global_pose(hand).origin - from, shoulder + line * d - from)
		_turn_by(skel, hand, kept * skel.get_bone_global_pose(hand).basis.get_rotation_quaternion().inverse())
		_ease_wrist(skel, side, hand, low)


## A wrist that would have to bend further than one does lets the fingers point elsewhere instead.
func _ease_wrist(skel: Skeleton3D, side: String, hand: int, low: int) -> void:
	var held := skel.get_bone_global_pose(hand)
	var arm := (held.origin - skel.get_bone_global_pose(low).origin).normalized()
	var ahead := (held.basis.orthonormalized() * finger_axis(skel, side)).normalized()
	var bent := arm.angle_to(ahead)
	if bent > BENDS:
		_turn_by(skel, hand, Quaternion(ahead.cross(arm).normalized(), bent - BENDS))


## The fingers toward `point`, as far as the wrist allows, and the palm where it belongs: most of that turning
## is done by the forearm, as it is in anybody.
func _lay_hand(skel: Skeleton3D, side: String, hand: int, point: Vector3, w: float, open: bool) -> void:
	super(skel, side, hand, point, w, open)
	if girth == null:
		return
	var low: int = _bones[side + "LowerArm"]
	_ease_wrist(skel, side, hand, low)
	var look: Vector3 = _palm[side]
	if look == Vector3.ZERO:
		return
	var held := skel.get_bone_global_pose(hand)
	var ahead := (held.basis.orthonormalized() * finger_axis(skel, side)).normalized()
	var palm := held.basis.orthonormalized() * (skel.get_bone_global_rest(hand).basis.orthonormalized().inverse() * Vector3.DOWN)
	look = look - ahead * look.dot(ahead)
	palm = palm - ahead * palm.dot(ahead)
	if look.length() < 0.25 or palm.length() < 0.05:
		return
	var turn := clampf(palm.signed_angle_to(look, ahead), -TURNS, TURNS) * w
	var arm := (held.origin - skel.get_bone_global_pose(low).origin).normalized()
	_turn_by(skel, low, Quaternion(arm, turn * 0.6))
	ahead = (skel.get_bone_global_pose(hand).basis.orthonormalized() * finger_axis(skel, side)).normalized()
	_turn_by(skel, hand, Quaternion(ahead, turn * 0.4))
	_ease_wrist(skel, side, hand, low)


func _looks(what: String, side: String, place: Vector3) -> Vector3:
	var out := -1.0 if side == "Right" else 1.0
	match PALMS.get(what, "in") if side == "Right" or what not in ["chin", "think"] else "up":
		"me":
			return Vector3(-out * 0.25, 0.0, 1.0).normalized()
		"up":
			return Vector3(-out * 0.15, 1.0, 0.25).normalized()
		"down":
			return Vector3(-out * 0.5, -1.0, 0.0).normalized()
		"each":
			return Vector3(-out, 0.0, -0.15).normalized()
	return Vector3(-place.x * out if place.x > 0.0 else -out * 0.15, 0.0, -maxf(absf(place.z), minf(absf(place.z) * 2.4, 0.12)) * signf(place.z)).normalized()


## A finger half open, each closing a little more than the one before it, as a hand does when nobody thinks of it.
static func loose(skel: Skeleton3D, bone: int, side: String, finger: String, joint: String) -> Quaternion:
	if HandPoses.has("easy"):
		return HandPoses.of("easy", skel, bone)
	var rest := skel.get_bone_rest(bone).basis.get_rotation_quaternion()
	var across := skel.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
	var curl: float = {"Index": 0.16, "Middle": 0.26, "Ring": 0.34, "Little": 0.40}.get(finger, 0.0) * {"Proximal": 1.0, "Intermediate": 1.35, "Distal": 0.8}.get(joint, 0.0)
	return rest * Quaternion(across, curl * (1.0 if side == "Right" else -1.0))


func _close(skel: Skeleton3D, side: String, what: String, much: Array, w: float) -> void:
	if HandPoses.has(what):
		for finger: String in FINGERS + ["Thumb"]:
			for joint: String in ["Metacarpal", "Proximal", "Intermediate", "Distal"]:
				var bone := skel.find_bone(side + finger + joint)
				if bone >= 0:
					skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(HandPoses.of(what, skel, bone), w))
		return
	for finger: String in FINGERS:
		for joint: Array in [["Proximal", 1.0], ["Intermediate", 1.25], ["Distal", 0.8]]:
			var bone := skel.find_bone(side + finger + joint[0])
			var across := skel.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
			var curl: float = much[0 if finger == "Index" else 1] * joint[1] * (1.0 if side == "Right" else -1.0)
			var turn := Quaternion(across, curl)
			if joint[0] == "Proximal":
				turn = _beside(skel, side, finger, bone) * turn
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(skel.get_bone_rest(bone).basis.get_rotation_quaternion() * turn, w))
	var thumb := skel.find_bone(side + "ThumbProximal")
	if thumb >= 0:
		skel.set_bone_pose_rotation(thumb, skel.get_bone_pose_rotation(thumb).slerp(skel.get_bone_rest(thumb).basis.get_rotation_quaternion() * _beside(skel, side, "Thumb", thumb), w))


## The turn that lays a finger along its neighbours instead of spread, and the thumb along the hand.
func _beside(skel: Skeleton3D, side: String, finger: String, bone: int) -> Quaternion:
	var next := skel.find_bone(side + finger + ("Distal" if finger == "Thumb" else "Intermediate"))
	var flat := Vector3(1, 0, 1)
	var goes := (skel.get_bone_global_rest(next).origin - skel.get_bone_global_rest(bone).origin) * flat
	var along := (skel.get_bone_global_rest(skel.find_bone(side + "MiddleIntermediate")).origin - skel.get_bone_global_rest(skel.find_bone(side + "MiddleProximal")).origin) * flat
	var much := goes.signed_angle_to(along, Vector3.UP) * (0.55 if finger == "Thumb" else 0.85)
	return Quaternion((skel.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3.UP).normalized(), much)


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


## Whoever is spoken to on a chair comes round to it from the waist and leans in; and one hand talks along.
func _sit_and_talk(skel: Skeleton3D, delta: float) -> void:
	var on := chats and sitting and regard != Vector3.INF
	_attends = move_toward(_attends, 1.0 if on else 0.0, delta / 0.7)
	var goal := 0.0
	if on:
		var way := skel.global_transform.affine_inverse() * regard - skel.get_bone_global_pose(_bones.Chest).origin
		goal = clampf(atan2(way.x, way.z) * 0.42, -0.46, 0.46)
	_round = lerpf(_round, goal, 1.0 - exp(-3.2 * delta))
	var w := smoothstep(0.0, 1.0, _attends)
	if w < 0.01:
		return
	for part: Array in [["Spine", 0.30], ["Chest", 0.40], ["UpperChest", 0.30]]:
		_spin(skel, _bones[part[0]], Vector3.UP, _round * float(part[1]))
		_spin(skel, _bones[part[0]], Vector3.RIGHT, 0.10 * float(part[1]) * w)
	var word := smoothstep(-0.15, 0.55, sin(_breath * 0.9) + sin(_breath * 0.37 + 1.0) * 0.6) if says else 0.0
	_hand = lerpf(_hand, word, 1.0 - exp(-3.4 * delta))
	if _hand < 0.01:
		return
	var side := "Left" if _side > 0.0 else "Right"
	var out := 1.0 if side == "Left" else -1.0
	var to := Vector3(0.16 + sin(_breath * 2.1) * 0.05, -0.27 + sin(_breath * 3.3) * 0.04, 0.47 + sin(_breath * 1.7) * 0.03)
	bends = Vector3(0.75, -1.0, -0.15)
	_palm[side] = _looks("conjure", side, to)
	var from := _from_hanging(skel, side, to, _hand)
	_reach(skel, side, Vector3(from.x * out, from.y, from.z), Vector3(-out * 0.15, 0.22, 1.0).normalized(), _hand, true)


## Which way the fingers lie where the hands are at rest on one another, or on the arms.
const MEETING := {"skirt": Vector3(-0.30, -0.90, 0.22), "crossed": Vector3(0.30, 0.92, -0.05), "clasped": Vector3(0.62, -0.78, 0.10), "shy": Vector3(0.92, 0.22, 0.10), "lap": Vector3(0.92, -0.30, 0.20)}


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
