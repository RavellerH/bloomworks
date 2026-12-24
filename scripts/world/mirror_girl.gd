class_name MirrorGirl
extends Node3D
## Whoever walks on the other side of the water, sole to sole with the witch. Everything the witch does she
## does too, bone for bone, until she makes up her own mind.

const BELOW := 1 << 10             # the layer she is drawn and lit on
const BODY := preload("res://assets/characters/witch.vrm")
const LOOK := {"hair": ["straight", "8a6c78", "c9aebb"], "top": ["puff", "ffffff", "eae4f6"], "skirt": ["tiers", "ffffff", "ece6f7"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "f3d9e4", "f3d9e4"], "back": ["bow", "ffffff", "ffffff"]}

var wardrobe: Wardrobe
var alike := true                  # doing as the witch does
var _her: CharacterBody3D
var _body: Node3D
var _bones: Skeleton3D
var _anim: AnimationPlayer
var _same: Array = []


func _ready() -> void:
	scale.y = -1.0
	_body = BODY.instantiate()
	_body.rotation.y = PI
	add_child(_body)
	_bones = _body.get_node("GeneralSkeleton")
	_anim = _body.get_node("AnimationPlayer")
	wardrobe = Wardrobe.new(_bones, _bones.get_node("Head"))
	wardrobe.make_up({})
	wardrobe.wear(LOOK)
	for spring in _body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	for part: GeometryInstance3D in _body.find_children("*", "GeometryInstance3D", true, false):
		part.layers = BELOW
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func follow(who: CharacterBody3D) -> void:
	_her = who
	var theirs: Skeleton3D = who._skeleton
	for i in _bones.get_bone_count():
		var j := theirs.find_bone(_bones.get_bone_name(i))
		if j >= 0:
			_same.append([i, j])
	theirs.skeleton_updated.connect(_copy)


func awake(on: bool) -> void:
	visible = on


func _copy() -> void:
	if not alike or not is_visible_in_tree():
		return
	var theirs: Skeleton3D = _her._skeleton
	for pair: Array in _same:
		_bones.set_bone_pose(pair[0], theirs.get_bone_pose(pair[1]))
	var at := _her.global_position - (get_parent() as Node3D).global_position
	position = Vector3(at.x, -at.y, at.z)
	rotation.y = _her._model.rotation.y
