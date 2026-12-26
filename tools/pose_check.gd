extends SceneTree
## Watches everybody do everything they can do, and measures it on their own skeleton: hands and arms in the
## body, in each other or in the head; joints bent the wrong way or too far; bones that jump from one frame to
## the next; feet in the ground; somebody standing beside their own feet.
## Run: godot --headless --fixed-fps 40 --path . -s res://tools/pose_check.gd [-- only=marlow,vesper what=crossed,wave out=res.json]

const CLIPS := ["ual/Idle", "ual/Idle_Talking", "ual/Sitting_Idle", "ual/Fixing_Kneeling", "ual/Dance", "ual/Walk"]
const NEEDED := {"Hips": "", "Spine": "Hips", "Chest": "Spine", "UpperChest": "Chest", "Neck": "UpperChest", "Head": "Neck",
	"LeftShoulder": "UpperChest", "LeftUpperArm": "LeftShoulder", "LeftLowerArm": "LeftUpperArm", "LeftHand": "LeftLowerArm",
	"RightShoulder": "UpperChest", "RightUpperArm": "RightShoulder", "RightLowerArm": "RightUpperArm", "RightHand": "RightLowerArm",
	"LeftUpperLeg": "Hips", "LeftLowerLeg": "LeftUpperLeg", "LeftFoot": "LeftLowerLeg",
	"RightUpperLeg": "Hips", "RightLowerLeg": "RightUpperLeg", "RightFoot": "RightLowerLeg"}
## What is let pass, in centimetres or degrees; the rest is reported.
const LET := {"hand in body": 1.5, "arm in body": 2.0, "arm in arm": 1.5, "hand in hand": 1.5, "hand in head": 1.5,
	"elbow": 150.0, "knee": 150.0, "knee forward": 12.0, "wrist": 75.0, "jump": 1500.0, "foot in ground": 4.0, "off balance": 22.0}
const HEAD := 0.088

var main: Node
var folk: Array = []
var worst := {}              # who -> what they do -> fault -> how much
var _was := {}
var _clock := {}              # by the time of the game, however fast it runs
var _doing := ""
var _count := 0


func _arg(name: String) -> PackedStringArray:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.trim_prefix(name + "=").split(",")
	return []


## How deep two limbs lie in each other, each with its own thickness at both ends.
static func _limbs(a: Vector3, b: Vector3, ra: float, rb: float, c: Vector3, d: Vector3, rc: float, rd: float) -> float:
	var deep := 0.0
	for i in 7:
		var p := a.lerp(b, i / 6.0)
		var q := Geometry3D.get_closest_point_to_segment(p, c, d)
		deep = maxf(deep, lerpf(ra, rb, i / 6.0) + lerpf(rc, rd, c.distance_to(q) / maxf(c.distance_to(d), 0.001)) - p.distance_to(q))
	return deep


func _note(npc: Node3D, fault: String, much: float) -> void:
	if much <= LET[fault]:
		return
	var act: float = npc._bearing._act
	var mine: Dictionary = worst.get_or_add(npc.id, {}).get_or_add(_doing + (" ->" if act > 0.02 and act < 0.98 else ""), {})
	mine[fault] = maxf(mine.get(fault, 0.0), snappedf(much, 0.1))


func _look(npc: Node3D) -> void:
	if _doing == "":
		return
	_count += 1
	var skel: Skeleton3D = npc._skeleton
	var girth: Girth = npc._bearing.girth
	var at := {}
	for bone: String in NEEDED:
		at[bone] = skel.get_bone_global_pose(skel.find_bone(bone)).origin
	for side: String in ["Left", "Right"]:
		at[side + "Tip"] = skel.get_bone_global_pose(skel.find_bone(side + "MiddleDistal")).origin
		at[side + "Toes"] = skel.get_bone_global_pose(skel.find_bone(side + "Toes")).origin if skel.find_bone(side + "Toes") >= 0 else at[side + "Foot"]
	var now := girth.pose(skel)
	var head := skel.get_bone_global_pose(skel.find_bone("Head"))
	var skull: Vector3 = head * Vector3(0, 0.085, 0.0)
	var fore := girth.arm.y * 0.85
	for side: String in ["Left", "Right"]:
		var other := "Right" if side == "Left" else "Left"
		for k in 5:
			_note(npc, "hand in body", girth.out((at[side + "Hand"] as Vector3).lerp(at[side + "Tip"], k / 4.0), 0.0, now).length() * 100.0)
			_note(npc, "hand in head", (HEAD - skull.distance_to((at[side + "Hand"] as Vector3).lerp(at[side + "Tip"], k / 4.0))) * 100.0)
			_note(npc, "arm in body", girth.out((at[side + "LowerArm"] as Vector3).lerp(at[side + "Hand"], k / 4.0), 0.0, now).length() * 100.0)
		_note(npc, "arm in arm", _limbs(at[side + "Hand"], at[side + "Tip"], 0.020, 0.008, at[other + "LowerArm"], at[other + "Hand"], fore, 0.026) * 100.0)
		_note(npc, "arm in arm", _limbs(at[side + "Hand"], at[side + "Tip"], 0.020, 0.008, at[other + "UpperArm"], at[other + "LowerArm"], girth.arm.x * 0.85, fore) * 100.0)
		var upper: Vector3 = at[side + "LowerArm"] - at[side + "UpperArm"]
		var lower: Vector3 = at[side + "Hand"] - at[side + "LowerArm"]
		_note(npc, "elbow", rad_to_deg(upper.angle_to(lower)))
		var hand := skel.find_bone(side + "Hand")
		_note(npc, "wrist", rad_to_deg(lower.angle_to(at[side + "Tip"] - at[side + "Hand"])))
		var thigh: Vector3 = at[side + "LowerLeg"] - at[side + "UpperLeg"]
		var shin: Vector3 = at[side + "Foot"] - at[side + "LowerLeg"]
		var bent := rad_to_deg(thigh.angle_to(shin))
		_note(npc, "knee", bent)
		var ahead := skel.get_bone_global_pose(skel.find_bone("Hips")).basis.z
		if thigh.normalized().y < -0.7 and (shin.normalized() - thigh.normalized()).dot(ahead * signf(ahead.z)) > 0.0:
			_note(npc, "knee forward", bent)
		_note(npc, "foot in ground", (0.0 - minf((at[side + "Toes"] as Vector3).y, (at[side + "Foot"] as Vector3).y)) * 100.0)
	_note(npc, "arm in arm", _limbs(at.LeftLowerArm, at.LeftHand, fore, 0.026, at.RightLowerArm, at.RightHand, fore, 0.026) * 100.0)
	_note(npc, "hand in hand", _limbs(at.LeftHand, at.LeftTip, 0.018, 0.008, at.RightHand, at.RightTip, 0.018, 0.008) * 100.0)
	if not "Sitting" in _doing and not "Kneeling" in _doing and not "Walk" in _doing and not "Dance" in _doing:
		var between: Vector3 = ((at.LeftFoot + at.RightFoot) as Vector3) * 0.5
		_note(npc, "off balance", Vector2(at.Hips.x - between.x, at.Hips.z - between.z).length() * 100.0)
	_clock[npc] = _clock.get(npc, 0.0) + root.get_process_delta_time()
	var t := int(_clock[npc] * 1e6)
	var last: Array = _was.get(npc, [])
	if not last.is_empty() and t - int(last[0]) < 60000 and t - int(last[0]) > 4000 and last[2] == _doing:
		for bone: String in ["LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "Head", "Spine", "LeftUpperLeg", "RightUpperLeg"]:
			var way: Vector3 = (at[{"LeftUpperArm": "LeftLowerArm", "RightUpperArm": "RightLowerArm", "LeftLowerArm": "LeftHand", "RightLowerArm": "RightHand", "Head": "Neck", "Spine": "Neck", "LeftUpperLeg": "LeftLowerLeg", "RightUpperLeg": "RightLowerLeg"}[bone]] - at[bone]).normalized()
			_note(npc, "jump", rad_to_deg(way.angle_to(last[1][bone])) / ((t - int(last[0])) / 1e6))
			at[bone + "_way"] = way
	var ways := {}
	for bone: String in ["LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "Head", "Spine", "LeftUpperLeg", "RightUpperLeg"]:
		ways[bone] = (at[{"LeftUpperArm": "LeftLowerArm", "RightUpperArm": "RightLowerArm", "LeftLowerArm": "LeftHand", "RightLowerArm": "RightHand", "Head": "Neck", "Spine": "Neck", "LeftUpperLeg": "LeftLowerLeg", "RightUpperLeg": "RightLowerLeg"}[bone]] - at[bone]).normalized()
	_was[npc] = [t, ways, _doing]


## The bones are all there, each on the one it belongs on, and nobody was modelled askew.
func _frame_of(npc: Node3D) -> void:
	var skel: Skeleton3D = npc._skeleton
	for bone: String in NEEDED:
		var b := skel.find_bone(bone)
		if b < 0:
			printerr("%s has no %s" % [npc.id, bone])
			continue
		if NEEDED[bone] != "" and skel.get_bone_parent(b) != skel.find_bone(NEEDED[bone]):
			printerr("%s: %s hangs on %s" % [npc.id, bone, skel.get_bone_name(skel.get_bone_parent(b))])
		if bone.begins_with("Left"):
			var l := skel.get_bone_global_rest(b).origin
			var r := skel.get_bone_global_rest(skel.find_bone(bone.replace("Left", "Right"))).origin
			if Vector3(-l.x, l.y, l.z).distance_to(r) > 0.01:
				printerr("%s: %s isn't level with the other one" % [npc.id, bone])


func _init() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	root.get_node("Town").debug_clock_frozen = true
	main.playing = true
	main.player.controls_locked = true
	var only := _arg("only")
	for npc: Node3D in get_nodes_in_group("npc"):
		if npc.get("_bearing") != null and npc._bearing.girth != null and (only.is_empty() or npc.id in only):
			folk.append(npc)
	var middle := Vector3(0, 0, -50)
	main.player.global_position = middle + Vector3(0, 0, 6)
	for i in folk.size():
		var npc: Node3D = folk[i]
		_frame_of(npc)
		npc.process_mode = Node.PROCESS_MODE_ALWAYS
		npc.pose(middle + Vector3((i % 10 - 4.5) * 1.5, 0, -(i / 10) * 1.6), Vector3(0, 0, 1))
		npc._fidget = 9999.0
		npc._skeleton.skeleton_updated.connect(_look.bind(npc))
	await create_timer(1.5).timeout
	var what := _arg("what")
	for clip: String in CLIPS:
		if not what.is_empty() and not clip in what:
			continue
		for npc: Node3D in folk:
			npc._pose_clip = StringName(clip) if clip != "ual/Idle" else &""
		await create_timer(0.8).timeout
		_doing = clip
		await create_timer(2.2).timeout
		_doing = ""
	for npc: Node3D in folk:
		npc._pose_clip = &""
	await create_timer(0.8).timeout
	for stance: String in Manners.STANCES:
		if not what.is_empty() and not stance in what:
			continue
		for npc: Node3D in folk:
			npc._bearing.stance = stance
		await create_timer(0.7).timeout
		_doing = "stands " + stance
		await create_timer(1.0).timeout
		_doing = ""
	for npc: Node3D in folk:
		npc._bearing.stance = Manners.WHO[npc.id].stance
	for g: String in Manners.GESTURES:
		if not what.is_empty() and not g in what:
			continue
		_doing = g
		for npc: Node3D in folk:
			npc._bearing.start(g)
		await create_timer(minf(float(Manners.GESTURES[g][0]), 2.4) + 0.4).timeout
		_doing = ""
		for npc: Node3D in folk:
			npc._bearing._at = 99.0
		await create_timer(0.45).timeout
	_tell()
	quit()


func _tell() -> void:
	var by := {}
	for who: String in worst:
		for doing: String in worst[who]:
			for fault: String in worst[who][doing]:
				by.get_or_add([doing, fault], []).append([worst[who][doing][fault], who])
	var keys := by.keys()
	keys.sort_custom(func(a: Array, b: Array) -> bool: return by[a].max()[0] / LET[a[1]] > by[b].max()[0] / LET[b[1]])
	printerr("%d people, %d looks, %d faults" % [folk.size(), _count, keys.size()])
	for k: Array in keys:
		by[k].sort()
		by[k].reverse()
		printerr("%-24s %-15s %3d of %d   %s" % [k[0], k[1], by[k].size(), folk.size(), ", ".join(by[k].slice(0, 5).map(func(one: Array) -> String: return "%s %.1f" % [one[1], one[0]]))])
	var out := _arg("out")
	if not out.is_empty():
		FileAccess.open(out[0], FileAccess.WRITE).store_string(JSON.stringify(worst, "\t"))
