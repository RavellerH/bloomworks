class_name Umbrella
extends SpellPose
## An umbrella held by its handle, in the left hand, over the head of whoever holds it, or between two
## who share it. Goes on the skeleton after everything else that moves the arms.

const OPENS := 0.4
const HELD := Vector3(0.06, -0.40, 0.50)   # where the fist is, in arm's lengths from the shoulder

var up := false
var lean := Vector3.ZERO      # toward somebody else under it, in the world
var _cloth: Node3D
var _open := 0.0
var _head := -1


static func give(skel: Skeleton3D, colour: String) -> Umbrella:
	var it := Umbrella.new()
	it._cloth = ShopInteriors.furnish((load("res://assets/sites/umbrella_%s.glb" % colour) as PackedScene).instantiate(), Transform3D(), 1, true)
	it._cloth.visible = false
	skel.add_child(it._cloth)
	skel.add_child(it)
	it.add_to_group("umbrella")
	return it


func put_away() -> void:
	_cloth.queue_free()
	queue_free()


func _process_modification_with_delta(delta: float) -> void:
	if up and _open == 0.0:
		Sound.at("umbrella", _cloth.global_position, -6.0)
	elif not up and _open == 1.0:
		Sound.at("cloth", _cloth.global_position, -9.0)
	_open = move_toward(_open, 1.0 if up else 0.0, delta / OPENS)
	_cloth.visible = _open > 0.0
	if _open <= 0.0:
		return
	var skel := get_skeleton()
	if _bones.is_empty():
		for b in ["LeftUpperArm", "LeftLowerArm", "LeftHand"]:
			_bones[b] = skel.find_bone(b)
		_head = skel.find_bone("Head")
	var w := smoothstep(0.0, 0.6, _open)
	var shoulder := skel.get_bone_global_pose(_bones.LeftUpperArm).origin
	var reach := shoulder.distance_to(skel.get_bone_global_pose(_bones.LeftLowerArm).origin) * 2.0
	var top := skel.get_bone_global_pose(_head).origin + skel.global_basis.orthonormalized().inverse() * lean
	var way := top - (shoulder + HELD * reach)
	way.y = 1.25
	way = way.normalized()
	_reach(skel, "Left", HELD, way, w, false)
	for finger: String in FINGERS:
		for part: Array in [["Proximal", 1.05], ["Intermediate", 1.35], ["Distal", 0.9]]:
			var i := skel.find_bone("Left%s%s" % [finger, part[0]])
			var across := skel.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3(0, 0, -1)
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(across, part[1]), w))
	var hand := skel.get_bone_global_pose(_bones.LeftHand)
	var palm := skel.get_bone_global_rest(_bones.LeftHand).basis.orthonormalized().inverse() * Vector3(0, -0.028, 0)
	var spread := ease(_open, 0.35)
	_cloth.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(lerpf(0.12, 1.0 + lean.length() * 0.35, spread), lerpf(0.5, 1.0, spread), lerpf(0.12, 1.0 + lean.length() * 0.35, spread))), hand.origin + hand.basis.orthonormalized() * (finger_axis(skel, "Left") * 0.065 + palm))
