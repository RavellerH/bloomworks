class_name Girth
extends RefCounted
## How far somebody comes out, cloth and all, at every height and all the way round, as they were modelled.
## Hands and arms are kept outside of it (Bearing), whatever a clip made for a slimmer person says.

const ROUND := 32
const UP := 44
const ALONG := 12              # pieces of an arm, and as many ways round it
const STEP := 0.04             # metres of height
const TRUNK := ["Hips", "Spine", "Chest", "UpperChest", "LeftUpperLeg", "RightUpperLeg"]
const LIMBS := ["Arm", "Hand", "Shoulder", "Neck", "Head", "Eye", "Hair", "Sleeve", "Thumb", "Index", "Middle", "Ring", "Little"]

static var _made := {}

var far := PackedFloat32Array()    # by height, then round, from straight ahead toward the left
var bones := PackedInt32Array()
var rests: Array[Transform3D] = []
var backs: Array[Transform3D] = []
var arm := Vector2(0.045, 0.036)   # how thick an upper arm is with its sleeve, and a forearm
var folds := PackedFloat32Array()  # the same at every place on it: upper arm and forearm, by how far down, then round
var chin := Vector3(0.0, 0.01, 0.075)   # from where the head turns
var tops := PackedFloat32Array()   # where each bone's share of the body begins


static func of(who: String, skel: Skeleton3D) -> Girth:
	if _made.has(who):
		return _made[who]
	var g := Girth.new()
	for bone: String in TRUNK:
		var b := skel.find_bone(bone)
		g.bones.append(b)
		g.rests.append(skel.get_bone_global_rest(b))
		g.backs.append(skel.get_bone_global_rest(b).affine_inverse())
		g.tops.append(skel.get_bone_global_rest(b).origin.y)
	var kept: Variant = Baked.part("girth_" + who)
	if kept == null:
		g._measure(skel)
		Baked.keep("girth_" + who, g.far)
	else:
		g.far = kept
	var thick: Variant = Baked.part("sleeve_" + who)
	if thick == null:
		g._feel_arms(skel)
		Baked.keep("sleeve_" + who, g.arm)
	else:
		g.arm = thick
	var puffs: Variant = Baked.part("folds_" + who)
	if puffs == null:
		g._feel_folds(skel)
		Baked.keep("folds_" + who, g.folds)
	else:
		g.folds = puffs
	var low: Variant = Baked.part("chin_" + who)
	if low == null:
		g._find_chin(skel)
		Baked.keep("chin_" + who, g.chin)
	else:
		g.chin = low
	_made[who] = g
	return g


func _feel_arms(skel: Skeleton3D) -> void:
	var from: Array[Vector3] = []
	var way: Array[Vector3] = []
	for pair: Array in [["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"]]:
		from.append(skel.get_bone_global_rest(skel.find_bone(pair[0])).origin)
		way.append(skel.get_bone_global_rest(skel.find_bone(pair[1])).origin - from[-1])
	var far_out := [PackedFloat32Array(), PackedFloat32Array()]
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh.get_blend_shape_count() > 0:
			continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				for i in 2:
					var along := (v - from[i]).dot(way[i]) / way[i].length_squared()
					var off := (v - from[i] - way[i] * along).length()
					if along > 0.45 and along < 0.9 and off < 0.13:
						far_out[i].append(off)
	for i in 2:
		if far_out[i].size() > 8:
			far_out[i].sort()
			arm[i] = clampf(far_out[i][int(far_out[i].size() * 0.93)], 0.028, 0.095)


## Which piece of a sleeve this is: `off` is straight out of the left arm, as it was modelled.
static func _fold(limb: int, along: float, off: Vector3) -> int:
	return (limb * ALONG + clampi(int(along * ALONG), 0, ALONG - 1)) * ALONG + int(fposmod(atan2(off.y, off.z) / TAU, 1.0) * ALONG) % ALONG


func _feel_folds(skel: Skeleton3D) -> void:
	folds.resize(2 * ALONG * ALONG)
	var from: Array[Vector3] = []
	var way: Array[Vector3] = []
	for pair: Array in [["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"]]:
		from.append(skel.get_bone_global_rest(skel.find_bone(pair[0])).origin)
		way.append(skel.get_bone_global_rest(skel.find_bone(pair[1])).origin - from[-1])
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh.get_blend_shape_count() > 0 or mi.name.begins_with("Hair"):
			continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if v.x < from[0].x:
					continue
				for i in 2:
					var along := (v - from[i]).dot(way[i]) / way[i].length_squared()
					var off := v - from[i] - way[i] * along
					if along >= 0.0 and along < 1.0 and off.length() < 0.16:
						var k := _fold(i, along, off)
						folds[k] = maxf(folds[k], off.length())


## How thick `side`'s sleeve is `along` that limb (0 the upper arm, 1 the forearm), toward `off` as the arm is held now,
## with what lies next to that: a hand is wider than one fold.
func sleeve(skel: Skeleton3D, side: String, limb: int, along: float, off: Vector3) -> float:
	var bone := skel.find_bone(side + ["UpperArm", "LowerArm"][limb])
	var was := skel.get_bone_global_rest(bone).basis.orthonormalized() * (skel.get_bone_global_pose(bone).basis.orthonormalized().inverse() * off)
	var most: float = arm[limb]
	for near in 3:
		for turn in 3:
			most = maxf(most, folds[_fold(limb, along + (near - 1.0) / ALONG, was.rotated(Vector3.RIGHT, (turn - 1) * TAU / ALONG))])
	return minf(most, 0.13)


func _find_chin(skel: Skeleton3D) -> void:
	var turns := skel.get_bone_global_rest(skel.find_bone("Head")).origin
	var most := -INF
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh.get_blend_shape_count() == 0:
			continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := v - turns
				if absf(p.x) < 0.012 and p.z > 0.03 and p.y > -0.06 and p.z - p.y * 0.8 > most:
					most = p.z - p.y * 0.8
					chin = Vector3(0.0, p.y, p.z)


func _measure(skel: Skeleton3D) -> void:
	far.resize(ROUND * UP)
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh.get_blend_shape_count() > 0:
			continue
		var counts := PackedByteArray()
		for i in mi.skin.get_bind_count():
			var bone := String(mi.skin.get_bind_name(i))
			if bone == "":
				bone = skel.get_bone_name(mi.skin.get_bind_bone(i))
			counts.append(0 if LIMBS.any(func(l: String) -> bool: return l in bone) else 1)
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var which: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weigh: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var each := which.size() / at.size()
			for v in at.size():
				var most := v * each
				for j in range(most + 1, most + each):
					if weigh[j] > weigh[most]:
						most = j
				if counts[which[most]] == 0:
					continue
				var limb := 0.0          # an armhole goes along with the arm
				for j in range(v * each, v * each + each):
					limb += weigh[j] * (1 - counts[which[j]])
				if limb > 0.22:
					continue
				var p := at[v]
				var h := clampi(int(p.y / STEP), 0, UP - 1)
				var a := int(fposmod(atan2(p.x, p.z) / TAU, 1.0) * ROUND) % ROUND
				far[h * ROUND + a] = maxf(far[h * ROUND + a], Vector2(p.x, p.z).length())
	for pass_ in 2:            # what falls between two corners of the cloth is cloth as well
		var was := far.duplicate()
		for h in UP:
			for a in ROUND:
				var i := h * ROUND + a
				var beside := (was[h * ROUND + (a + 1) % ROUND] + was[h * ROUND + (a + ROUND - 1) % ROUND]) * 0.5
				var above := (was[mini(h + 1, UP - 1) * ROUND + a] + was[maxi(h - 1, 0) * ROUND + a]) * 0.5
				far[i] = maxf(was[i], maxf(beside, above) * 0.985)


func _reach(p: Vector3) -> float:
	var h := clampf(p.y / STEP - 0.5, 0.0, UP - 1.001)
	var a := fposmod(atan2(p.x, p.z) / TAU, 1.0) * ROUND - 0.5
	var h0 := int(h)
	var a0 := posmod(floori(a), ROUND)
	var a1 := (a0 + 1) % ROUND
	var f := a - floorf(a)
	var low := lerpf(far[h0 * ROUND + a0], far[h0 * ROUND + a1], f)
	var high := lerpf(far[(h0 + 1) * ROUND + a0], far[(h0 + 1) * ROUND + a1], f)
	return lerpf(low, high, h - h0)


## The trunk as it is held now, for out().
func pose(skel: Skeleton3D) -> Array[Transform3D]:
	var now: Array[Transform3D] = []
	for i in bones.size():
		now.append(skel.get_bone_global_pose(bones[i]) * backs[i])
	return now


## What moves `p` out of the body until `room` is left between them; nothing when it is clear of it.
func out(p: Vector3, room: float, now: Array[Transform3D]) -> Vector3:
	var best := Vector3.ZERO
	var most := 0.0
	for i in now.size():
		var q := now[i].affine_inverse() * p
		if i >= 4:
			if q.y > tops[i] or q.y < 0.06 or (q.x > 0.0) != (i == 4):
				continue
		elif q.y < tops[i] - (0.08 if i == 0 else 0.0) or (i < 3 and q.y > tops[i + 1]) or q.y > tops[3] + 0.16:
			continue
		var r := Vector2(q.x, q.z).length()
		var short := _reach(q) + room - r
		if short > most:
			most = short
			var way := Vector3(q.x, 0.0, q.z) / r if r > 0.01 else Vector3(0, 0, 1)
			best = now[i].basis * (way * short)
	return best
