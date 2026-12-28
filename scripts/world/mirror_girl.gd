class_name MirrorGirl
extends Node3D
## Whoever walks on the other side of the water, sole to sole with the witch. Everything the witch does she
## does too, bone for bone, until she makes up her own mind (lead), and in the end she comes up out of it.

const BELOW := 1 << 10             # the layer she is drawn and lit on
const BODY := preload("res://assets/characters/witch.vrm")
const LOOK := {"hair": ["straight", "8a6c78", "c9aebb"], "top": ["puff", "ffffff", "eae4f6"], "skirt": ["tiers", "ffffff", "ece6f7"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "f3d9e4", "f3d9e4"], "back": ["bow", "ffffff", "ffffff"]}

var wardrobe: Wardrobe
var alike := true                  # doing as the witch does
var plane := 0.0                   # how high the glass is that they stand on either side of
var bow: Node3D                    # the ribbon in her hair
var _her: CharacterBody3D
var _body: Node3D
var _bones: Skeleton3D
var _anim: AnimationPlayer
var _bearing: Bearing
var _same: Array = []
var _hips := -1
var _seat := Vector3.INF
var _turn := -1.0
var _turn_from := 0.0


func _ready() -> void:
	scale.y = -1.0
	_body = BODY.instantiate()
	_body.rotation.y = PI
	_body.scale = Vector3.ONE * Wardrobe.SIZE
	add_child(_body)
	_bones = _body.get_node("GeneralSkeleton")
	_hips = _bones.find_bone("Hips")
	_anim = _body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", Gait.clips(_bones, false))
	wardrobe = Wardrobe.new(_bones, _bones.get_node("Head"))
	wardrobe.make_up({})
	wardrobe.wear(LOOK)
	for spring in _body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	_bearing = Bearing.new()
	_bearing.stance = "clasped"
	_bearing.active = false
	_bones.add_child(_bearing)
	_bones.move_child(_bearing, 0)
	_draw_on(BELOW)


func _draw_on(bits: int) -> void:
	for part: GeometryInstance3D in _body.find_children("*", "GeometryInstance3D", true, false):
		part.layers = bits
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
	position = Vector3(at.x, plane * 2.0 - at.y, at.z)
	rotation.y = _her._model.rotation.y


## Back to doing what the witch does.
func again() -> void:
	alike = true
	_seat = Vector3.INF
	_bearing.active = false
	_anim.stop()
	_body.position = Vector3.ZERO
	scale.y = -1.0
	_draw_on(BELOW)


## Stands somewhere of her own accord: on her side of the glass, or on ours.
func lead(at: Vector3, yaw: float, up := false, clip := &"ual/Idle") -> void:
	alike = false
	_seat = Vector3.INF
	_body.position = Vector3.ZERO
	_bones.reset_bone_poses()
	scale.y = 1.0 if up else -1.0
	_draw_on(1 if up else BELOW)
	position = Vector3(at.x, at.y if up else plane * 2.0 - at.y, at.z)
	rotation.y = yaw
	_anim.play(clip, 0.25)
	_bearing.active = true
	_bearing.standing = clip == &"ual/Idle"


func sit(at: Vector3, yaw: float) -> void:
	lead(at, yaw, false, &"ual/Sitting_Idle")
	_bearing.stance = "lap"
	_bearing.upright = false
	_bearing.standing = true
	_seat = Vector3(0, 0.52, 0)


func walk_to(at: Vector3, seconds: float) -> void:
	var to := Vector3(at.x, position.y, at.z)
	rotation.y = atan2(-(to.x - position.x), -(to.z - position.z))
	_anim.play(&"ual/Jog_Fwd", 0.2)
	_bearing.standing = false
	create_tween().tween_property(self, "position", to, seconds)


func perform(what: String) -> void:
	_bearing.start(what)
	if what == "twirl":
		_turn = 0.0
		_turn_from = rotation.y


func _process(delta: float) -> void:
	if alike:
		return
	if _seat != Vector3.INF:
		ElbowRoom.settle_down(_body, _bones, _hips, _seat, true, delta)
	if _turn >= 0.0:
		_turn += delta / 1.35
		rotation.y = _turn_from + TAU * smoothstep(0.0, 1.0, _turn)
		if _turn >= 1.0:
			_turn = -1.0


## The ribbon, once she has it back.
func tie() -> void:
	if bow:
		return
	bow = hair_bow(_bones.get_node("Head"), 1.0)
	for part: GeometryInstance3D in bow.find_children("*", "GeometryInstance3D", true, false):
		part.layers = BELOW if scale.y < 0.0 else 1


static func hair_bow(head: Node3D, size: float, at := Vector3(0, 0.155, -0.075), yaw := PI) -> Node3D:
	var it := ShopInteriors.furnish((load("res://assets/sites/mere_bow.glb") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at), 1, true)
	head.add_child(it)
	return it
