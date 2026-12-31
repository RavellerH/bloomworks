class_name Gait
extends RefCounted
## How people walk and stand. The bought clips stoop, look at the ground and make fists, and everybody
## has the same ones. Here they are cut once into a man's and a woman's: back straight, head up, hands
## open, feet on the ground; his steady and long, hers narrow and light. The clips keep their names, so
## whoever plays "ual/Walk" gets their own, and nothing is worked out while they walk.

const CLIPS := preload("res://assets/animations/ual_standard.glb")
const KEYS := 40
const BRISK := 1.36          # how much quicker than the clip a townsperson steps
const FASTEST := 1.7

## bone -> [how much of its lean it gives up, how much of its movement it keeps]
const WALK := {
	true: {"Hips": [0.9, 0.85], "Chest": [0.85, 0.9], "UpperChest": [0.85, 0.9], "Neck": [0.9, 0.5], "Head": [0.9, 0.4], "UpperArm": [0.0, 0.72], "LowerArm": [0.25, 0.9], "Hand": [0.8, 0.6], "UpperLeg": [0.0, 0.97], "LowerLeg": [0.12, 1.0]},
	false: {"Hips": [0.9, 1.3], "Chest": [0.9, 0.8], "UpperChest": [0.9, 0.8], "Neck": [0.9, 0.5], "Head": [0.9, 0.45], "UpperArm": [0.0, 0.58], "LowerArm": [0.35, 0.8], "Hand": [0.7, 0.8], "UpperLeg": [0.0, 0.93], "LowerLeg": [0.15, 1.0]},
}
const RUN := {
	true: {"Chest": [0.35, 1.0], "UpperChest": [0.35, 1.0], "Neck": [0.5, 0.6], "Head": [0.5, 0.5]},
	false: {"Hips": [0.25, 1.0], "Chest": [0.55, 0.85], "UpperChest": [0.55, 0.85], "Neck": [0.6, 0.6], "Head": [0.6, 0.5], "UpperArm": [0.0, 0.8], "LowerArm": [0.12, 0.85]},
}
const CHILDREN := ["Pim", "Dot", "Posy", "Tobin", "Basil", "Linnet", "Pippa", "Fenna", "Folk_E", "Folk_F"]
const MEN := ["Marlow", "Vesper", "Barnaby", "Fennick", "Orin", "Kito", "Garrick", "Rowan", "Alaric", "Osbert", "Hollis", "Tavren", "Corwin", "Pell", "Tobin", "Folk_C", "Folk_D", "Folk_F"]
## Whoever has a hem at her ankles: smaller, quicker steps, and no heel kicked up through the cloth behind.
const GOWNS := ["Moira", "Thessaly", "Pim", "Wren", "Juniper", "Bramble", "Tansy", "Hesper", "Amabel", "Mirelle", "Folk_A", "Folk_B", "Isolde", "Elowen", "Celandine", "Maelis", "Ottoline"]
const HEM := {"UpperLeg": [0.18, 0.62], "LowerLeg": [0.85, 0.12]}
const ASIDE := 0.16                # how far out her arms swing over a skirt, when there's no Bearing to see to it
const TREAD := {true: 0.012, false: -0.045}   # his feet a little apart, hers nearly on one line

const STEPS := [&"ual/Walk", &"ual/Jog_Fwd", &"ual/Sprint", &"ual/Crouch_Fwd"]
const FALLS := 0.06                # how far into a stride the left foot comes down; the right one half a stride on
const STANDING := [&"ual/Idle", &"ual/Idle_Talking"]
const SIT := &"ual/Sitting_Idle"
const DOWN := &"ual/Sitting_Enter"
const UP := &"ual/Sitting_Exit"
const KNEEL := &"ual/Fixing_Kneeling"
const KNELT := [1.2, 4.0]          # the part of that clip spent down on the ground: before and after it they stand
const UPRIGHT := {"Spine": 0.42, "Chest": 0.42, "UpperChest": 0.42, "Neck": 0.3, "Head": 0.3}
const SHIN := 0.065                # how high a knee and an ankle are above the ground they lie on
const LEAN := 0.2                  # the still beginning of getting up, left out

static var _made := {}


## The clips for somebody. `plain` is for people without a Bearing to stand them up straight.
static func clips(skel: Skeleton3D, man: bool, plain := false, gown := false) -> AnimationLibrary:
	var hips := skel.get_bone_global_rest(skel.find_bone("Hips")).origin.y
	var key := [man, plain, gown, snappedf(skel.get_bone_global_rest(skel.find_bone("LeftUpperLeg")).origin.y / hips, 0.02), snappedf(skel.get_bone_global_rest(skel.find_bone("LeftFoot")).origin.y / hips, 0.02)]
	if _made.has(key):
		return _made[key]
	var out: AnimationLibrary = CLIPS.duplicate()
	for clip: StringName in [&"Walk", &"Jog_Fwd", &"Sprint"]:
		out.remove_animation(clip)
		out.add_animation(clip, _cut(CLIPS.get_animation(clip), skel, (WALK if clip == &"Walk" else RUN)[man].merged(HEM if gown else {}, true).merged({"aside": ASIDE} if gown and plain else {}), TREAD[man] if clip == &"Walk" else TREAD[man] * 0.4, clip == &"Walk", out))
	out.remove_animation(&"Fixing_Kneeling")
	out.add_animation(&"Fixing_Kneeling", _knelt(CLIPS.get_animation(&"Fixing_Kneeling"), skel))
	if plain:
		for clip: StringName in [&"Idle", &"Idle_Talking"]:
			out.remove_animation(clip)
			out.add_animation(clip, _stood(CLIPS.get_animation(clip), skel, man))
	var paces := {}
	for clip: StringName in STEPS:
		paces[clip] = _tread(out.get_animation(clip.trim_prefix("ual/")), skel)
	out.set_meta("paces", paces)
	skel.reset_bone_poses()
	_made[key] = out
	return out


static func of(who: String, skel: Skeleton3D, plain := false) -> AnimationLibrary:
	return clips(skel, who in MEN, plain, who in GOWNS)


## Metres a second at which this person's feet stay where they are put.
static func stride(anim: AnimationPlayer, skel: Skeleton3D) -> float:
	return float(anim.get_animation_library(&"ual").get_meta("stride")) * skel.get_bone_global_rest(skel.find_bone("Hips")).origin.y


static func pace(anim: AnimationPlayer, skel: Skeleton3D, size: float) -> float:
	var own := stride(anim, skel) * size
	return clampf(own * BRISK, minf(own * 1.8, 1.0), FASTEST)


## How fast to run a clip so that the feet of somebody going at `speed` stay where they are put.
static func beat(anim: AnimationPlayer, skel: Skeleton3D, clip: StringName, speed: float, size := 1.0) -> float:
	if not clip in STEPS:
		return 1.0
	var own: float = anim.get_animation_library(&"ual").get_meta("paces")[clip] * skel.get_bone_global_rest(skel.find_bone("Hips")).origin.y * size
	return clampf(speed / own, 0.6, 2.0 if clip == &"ual/Walk" else 1.7)


## Which foot was put down last, 0 or 1; -1 when they aren't going anywhere.
static func foot(anim: AnimationPlayer) -> int:
	if not anim.current_animation in STEPS:
		return -1
	return int(fposmod(anim.current_animation_position / anim.current_animation_length - FALLS, 1.0) * 2.0)


## From one gait into another with the same foot in front, and onto a chair or up from it by way of sitting
## down and getting up. `soft` is for people who are there to be seen doing it.
static func to(anim: AnimationPlayer, clip: StringName, blend: float, soft: bool) -> void:
	var now := anim.current_animation
	if now == clip or (now == DOWN and clip == SIT) or (now == UP and clip in STANDING):
		return
	if soft and clip == SIT and now != &"ual/Sitting_Talking":
		anim.play(DOWN, blend)
		anim.queue(SIT)
	elif soft and now == SIT and clip in STANDING:
		anim.play(UP, 0.12)
		anim.seek(LEAN)
		anim.queue(clip)
	elif soft and KNEEL in [now, clip]:
		anim.play(clip, maxf(blend, 0.55))
	else:
		var at := anim.current_animation_position / anim.current_animation_length if now in STEPS and clip in STEPS else 0.0
		anim.play(clip, blend)
		if at > 0.0:
			anim.seek(at * anim.current_animation_length)


## Where the clips leave somebody's hips when they have sat down, in the skeleton's own space.
static func seat(anim: AnimationPlayer, skel: Skeleton3D) -> Vector3:
	var down := anim.get_animation(DOWN)
	for t in down.get_track_count():
		if down.track_get_type(t) == Animation.TYPE_POSITION_3D and String(down.track_get_path(t)).ends_with(":Hips"):
			return down.position_track_interpolate(t, down.length) * skel.motion_scale
	return Vector3.ZERO


## How fast the ground goes by under the foot that is on it, for legs a metre long.
static func _tread(clip: Animation, skel: Skeleton3D) -> float:
	var hips := skel.find_bone("Hips")
	var turns := {}
	var at: Array[Vector3] = []
	for t in clip.get_track_count():
		var b := skel.find_bone(String(clip.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D and b == hips:
			for i in KEYS + 1:
				at.append(clip.position_track_interpolate(t, clip.length * i / KEYS))
		elif clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var keys: Array[Quaternion] = []
			for i in KEYS + 1:
				keys.append(clip.rotation_track_interpolate(t, clip.length * i / KEYS))
			turns[t] = [b, "", keys]
	return _lowest(skel, turns, at, hips)[2] / (clip.length / KEYS) / skel.get_bone_global_rest(hips).origin.y


static func _part(bone: String) -> String:
	return bone.trim_prefix("Left").trim_prefix("Right")


static func _open(skel: Skeleton3D, b: int, bone: String) -> Quaternion:
	var side := "Left" if bone.begins_with("Left") else "Right"
	for finger: String in ["Index", "Middle", "Ring", "Little", "Thumb"]:
		if finger in bone:
			return Bearing.loose(skel, b, side, finger, bone.trim_prefix(side + finger))
	return skel.get_bone_rest(b).basis.get_rotation_quaternion()


static func _finger(bone: String) -> bool:
	return bone.ends_with("Proximal") or bone.ends_with("Intermediate") or bone.ends_with("Distal") or bone.ends_with("Metacarpal")


static func _cut(from: Animation, skel: Skeleton3D, how: Dictionary, tread: float, grounded: bool, out: AnimationLibrary) -> Animation:
	var to: Animation = from.duplicate(true)
	var hips := skel.find_bone("Hips")
	var turns := {}
	var at: Array[Vector3] = []
	var height := -1
	for t in from.get_track_count():
		var bone := String(from.track_get_path(t)).get_slice(":", 1)
		var b := skel.find_bone(bone)
		if b < 0:
			continue
		if from.track_get_type(t) == Animation.TYPE_POSITION_3D and b == hips:
			height = t
			for i in KEYS + 1:
				at.append(from.position_track_interpolate(t, from.length * i / KEYS))
		elif from.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var keys: Array[Quaternion] = []
			for i in KEYS + 1:
				keys.append(from.rotation_track_interpolate(t, from.length * i / KEYS))
			turns[t] = [b, bone, keys]
	var was := _lowest(skel, turns, at, hips)
	for t: int in turns:
		var bone: String = turns[t][1]
		var keys: Array[Quaternion] = turns[t][2]
		var rest := skel.get_bone_rest(turns[t][0]).basis.get_rotation_quaternion()
		if _finger(bone):
			for i in keys.size():
				keys[i] = keys[i].slerp(_open(skel, turns[t][0], bone), 0.82)
			continue
		var side := 1.0 if bone.begins_with("Left") else -1.0
		var rule: Array = how.get(_part(bone), [0.0, 1.0])
		var mean := _middle(keys)
		var want := mean.slerp(rest, rule[0])
		if _part(bone) == "UpperLeg":
			want = Quaternion(Vector3.BACK, side * tread) * want
		elif _part(bone) == "UpperArm" and how.has("aside"):
			var held := skel.get_bone_global_rest(skel.get_bone_parent(turns[t][0])).basis.get_rotation_quaternion()
			want = held.inverse() * Quaternion(Vector3.BACK, side * how.aside) * held * want
		for i in keys.size():
			var moved := keys[i] * mean.inverse()
			if moved.w < 0.0:
				moved = -moved
			keys[i] = (Quaternion.IDENTITY.slerp(moved, rule[1]) if rule[1] <= 1.0 else _more(moved, rule[1])) * want
	var now := _lowest(skel, turns, at, hips)
	if grounded:   # one foot is always down
		for pass_ in 2:
			var soft: Array = now[0].duplicate()
			for i in KEYS:
				soft[i] = (now[0][(i + KEYS - 1) % KEYS] + 2.0 * now[0][i] + now[0][(i + 1) % KEYS]) / 4.0
			soft[KEYS] = soft[0]
			now[0] = soft
		out.set_meta("stride", now[1] / from.length / skel.get_bone_global_rest(hips).origin.y)
	var low: float = (was[0] as Array).min() - (now[0] as Array).min()
	for i in at.size():
		at[i].y += (-now[0][i] if grounded else low) / skel.motion_scale
	for t: int in turns:
		while to.track_get_key_count(t) > 0:
			to.track_remove_key(t, 0)
		for i in KEYS + 1:
			to.rotation_track_insert_key(t, to.length * i / KEYS, turns[t][2][i])
	while to.track_get_key_count(height) > 0:
		to.track_remove_key(height, 0)
	for i in KEYS + 1:
		to.position_track_insert_key(height, to.length * i / KEYS, at[i])
	return to


static func _more(q: Quaternion, much: float) -> Quaternion:
	return q if q.get_angle() < 0.002 else Quaternion(q.get_axis().normalized(), q.get_angle() * much)


static func _middle(keys: Array[Quaternion]) -> Quaternion:
	var sum := Vector4.ZERO
	for q in keys:
		var same := 1.0 if q.dot(keys[0]) >= 0.0 else -1.0
		sum += Vector4(q.x, q.y, q.z, q.w) * same
	sum = sum.normalized()
	return Quaternion(sum.x, sum.y, sum.z, sum.w)


## The height of the lowest bit of sole at every key, and how fast the foot that is down goes backwards.
static func _lowest(skel: Skeleton3D, turns: Dictionary, at: Array[Vector3], hips: int) -> Array:
	var soles := []
	for side: String in ["Left", "Right"]:
		for part: Array in [["Foot", -0.03], ["Toes", 0.03]]:
			var b := skel.find_bone(side + part[0])
			var rest := skel.get_bone_global_rest(b)
			soles.append([b, rest.affine_inverse() * Vector3(rest.origin.x, 0.0, rest.origin.z + part[1])])
	var low := []
	var where := []
	for i in at.size():
		skel.set_bone_pose_position(hips, at[i] * skel.motion_scale)
		for t: int in turns:
			skel.set_bone_pose_rotation(turns[t][0], turns[t][2][i])
		var points := []
		for sole: Array in soles:
			points.append(skel.get_bone_global_pose(sole[0]) * (sole[1] as Vector3))
		where.append(points)
		low.append(minf(minf(points[0].y, points[1].y), minf(points[2].y, points[3].y)))
	var back := 0.0
	var on := 0.0
	var many := 0
	var floor: float = low.min() + 0.035
	for i in KEYS:
		var foot := 0
		for k in 4:
			if where[i][k].y < where[i][foot].y:
				foot = k
		back += absf(where[i + 1][foot].z - where[i][foot].z)
		if low[i] < floor and low[i + 1] < floor:
			on += absf(where[i + 1][foot].z - where[i][foot].z)
			many += 1
	return [low, back, on / maxi(many, 1)]


## Kneeling for as long as they like: only the part spent on the ground, its end led back into its beginning, and
## the back straight enough to keep the hands and the hair out of a skirt.
static func _knelt(from: Animation, skel: Skeleton3D) -> Animation:
	var to: Animation = from.duplicate(true)
	var long: float = KNELT[1] - KNELT[0]
	var many := roundi(long * 30.0)
	to.length = long
	to.loop_mode = Animation.LOOP_LINEAR
	for t in from.get_track_count():
		var kind := from.track_get_type(t)
		if not kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			continue
		while to.track_get_key_count(t) > 0:
			to.track_remove_key(t, 0)
		var bone := String(from.track_get_path(t)).get_slice(":", 1)
		var up: float = UPRIGHT.get(bone, 0.0)
		var rest := skel.get_bone_rest(skel.find_bone(bone)).basis.get_rotation_quaternion() if up > 0.0 else Quaternion.IDENTITY
		for i in many + 1:
			var at := long * i / many
			var back := smoothstep(long - 0.4, long, at)
			if kind == Animation.TYPE_POSITION_3D:
				to.position_track_insert_key(t, at, from.position_track_interpolate(t, KNELT[0] + at).lerp(from.position_track_interpolate(t, KNELT[0] + at - long), back))
			else:
				to.rotation_track_insert_key(t, at, from.rotation_track_interpolate(t, KNELT[0] + at).slerp(from.rotation_track_interpolate(t, KNELT[0] + at - long), back).slerp(rest, up))
	_on_the_knee(to, skel, many)
	return to


## The shin that is down lies on the ground, not in it, and the other foot stands on it.
static func _on_the_knee(clip: Animation, skel: Skeleton3D, many: int) -> void:
	var by := {}
	for t in clip.get_track_count():
		var b := skel.find_bone(String(clip.track_get_path(t)).get_slice(":", 1))
		if b >= 0 and clip.track_get_type(t) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			by[[b, clip.track_get_type(t)]] = t
	var hips := skel.find_bone("Hips")
	var high: int = by[[hips, Animation.TYPE_POSITION_3D]]
	var lift := -1.0
	for i in many + 1:
		for k: Array in by:
			if k[1] == Animation.TYPE_POSITION_3D:
				skel.set_bone_pose_position(k[0], clip.track_get_key_value(by[k], i) * skel.motion_scale)
			else:
				skel.set_bone_pose_rotation(k[0], clip.track_get_key_value(by[k], i))
		var up := "Left" if skel.get_bone_global_pose(skel.find_bone("LeftLowerLeg")).origin.y > skel.get_bone_global_pose(skel.find_bone("RightLowerLeg")).origin.y else "Right"
		var down := "Right" if up == "Left" else "Left"
		if lift < 0.0:
			lift = clampf(SHIN - minf(skel.get_bone_global_pose(skel.find_bone(down + "LowerLeg")).origin.y, skel.get_bone_global_pose(skel.find_bone(down + "Foot")).origin.y), 0.0, 0.16)
		var thigh := skel.find_bone(up + "UpperLeg")
		var shin := skel.find_bone(up + "LowerLeg")
		var foot := skel.find_bone(up + "Foot")
		var sole := skel.get_bone_global_pose(foot)
		var goal := Vector3(sole.origin.x, skel.get_bone_global_rest(foot).origin.y, sole.origin.z)
		clip.track_set_key_value(high, i, clip.track_get_key_value(high, i) + Vector3(0, lift / skel.motion_scale, 0))
		skel.set_bone_pose_position(hips, clip.track_get_key_value(high, i) * skel.motion_scale)
		var hip := skel.get_bone_global_pose(thigh).origin
		var knee := skel.get_bone_global_pose(shin).origin
		var a := hip.distance_to(knee)
		var b := knee.distance_to(skel.get_bone_global_pose(foot).origin)
		var line := goal - hip
		var d := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.002)
		line = line.normalized()
		var along := (a * a - b * b + d * d) / (2.0 * d)
		var pole := (knee - hip) - line * (knee - hip).dot(line)
		var bend := hip + line * along + pole.normalized() * sqrt(maxf(a * a - along * along, 0.0))
		for turn: Array in [[thigh, knee - hip, bend - hip], [shin, Vector3.ZERO, hip + line * d - bend]]:
			var from: Vector3 = turn[1] if turn[1] != Vector3.ZERO else skel.get_bone_global_pose(foot).origin - skel.get_bone_global_pose(shin).origin
			var whole := Quaternion(from.normalized(), (turn[2] as Vector3).normalized()) * skel.get_bone_global_pose(turn[0]).basis.get_rotation_quaternion()
			_face(clip, skel, by, turn[0], whole, i)
		_face(clip, skel, by, foot, sole.basis.get_rotation_quaternion(), i)


static func _face(clip: Animation, skel: Skeleton3D, by: Dictionary, bone: int, whole: Quaternion, i: int) -> void:
	var own := (skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis.get_rotation_quaternion().inverse() * whole).normalized()
	skel.set_bone_pose_rotation(bone, own)
	clip.track_set_key_value(by[[bone, Animation.TYPE_ROTATION_3D]], i, own)


## The plain idle with the fight taken out of it, as Bearing does for those who have one.
static func _stood(from: Animation, skel: Skeleton3D, man: bool) -> Animation:
	var to: Animation = from.duplicate(true)
	for t in to.get_track_count():
		var bone := String(to.track_get_path(t)).get_slice(":", 1)
		var b := skel.find_bone(bone)
		if b < 0:
			continue
		var part := _part(bone)
		var much: float = {"Hips": 0.85, "Spine": 0.7, "Chest": 0.6, "UpperChest": 0.6, "UpperLeg": 0.86, "LowerLeg": 0.86, "Foot": 0.9}.get(part, 0.68 if _finger(bone) else 0.0)
		if much == 0.0:
			continue
		for i in to.track_get_key_count(t):
			if to.track_get_type(t) == Animation.TYPE_POSITION_3D:
				to.track_set_key_value(t, i, (to.track_get_key_value(t, i) as Vector3).lerp(skel.get_bone_rest(b).origin / skel.motion_scale, 0.9))
			elif to.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				var q := (to.track_get_key_value(t, i) as Quaternion).slerp(skel.get_bone_rest(b).basis.get_rotation_quaternion(), much)
				var out := (0.07 if man else 0.015) * (1.0 if bone.begins_with("Left") else -1.0)
				to.track_set_key_value(t, i, Quaternion(Vector3.BACK, out) * q if part == "UpperLeg" else q)
	return to
