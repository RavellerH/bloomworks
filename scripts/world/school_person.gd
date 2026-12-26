class_name SchoolPerson
extends StaticBody3D
## One of the people at Cloudmere or down in Hollowhearth: stands about, blinks, looks round when she comes
## near, and can be talked to like the townsfolk (TalkCamera, Talks).

const NEAR := 4.5
const MOUTH := ["MTH_A", "MTH_I", "MTH_O", "MTH_E", "MTH_U"]

var id := ""
var who: Dictionary = {}
var tag := "cloud"          # whose hint and use it is
var speaking := false
var pausing := false
var clip := &"ual/Idle"
var _place := "school"
var _model := Node3D.new()
var _anim: AnimationPlayer
var _head: Node3D
var _face: MeshInstance3D
var _shapes := {}
var _own := 0.0
var _talking := false
var _to := Vector3.ZERO
var _blink := 2.0
var _label := Label3D.new()
var _seat := INF             # how high her hips are, when she sits
var _skeleton: Skeleton3D


func _ready() -> void:
	if who.is_empty():
		who = SchoolFolk.WHO[id]
	set_meta(tag, "person:" + id)
	collision_layer = 3
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.28
	shape.shape.height = 1.35 if who.get("small", false) else 1.7
	shape.position.y = shape.shape.height / 2.0
	add_child(shape)
	add_child(_model)
	var body: Node3D = Baked.person(who.body)
	body.rotation.y = PI
	_model.add_child(body)
	_model.scale = Vector3.ONE * (0.86 if who.get("small", false) else who.get("tall", 1.0))
	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", Gait.of(who.body, body.get_node("GeneralSkeleton"), true))
	_skeleton = body.get_node("GeneralSkeleton")
	_head = body.get_node("GeneralSkeleton/Head")
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if part.mesh.get_blend_shape_count() > 0:
			_face = part
			for i in part.mesh.get_blend_shape_count():
				_shapes[String(part.mesh.get_blend_shape_name(i)).get_slice("Fcl_", 1)] = i
	_anim.play(clip)
	_anim.seek(randf() * 2.0)
	_label.text = "%s\n%s" % [who.name, who.role]
	_label.position.y = 1.62 if who.get("small", false) else 2.0
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.003
	_label.font_size = 36
	_label.outline_size = 10
	_label.modulate = Color("5a3d5c")
	_label.outline_modulate = Color.WHITE
	_label.visibility_range_end = 9.0
	add_child(_label)


## Looks along `yaw` (0 is +Z) when nobody is about.
func look(yaw: float) -> void:
	_own = yaw + PI
	_model.rotation.y = _own


## Sits down where they are, hips this high; INF gets them up again.
func sit(hips: float) -> void:
	_seat = hips
	clip = &"ual/Sitting_Idle" if hips != INF else &"ual/Idle"


func head_position() -> Vector3:
	return _head.global_position + Vector3(0, 0.07, 0)


func start_talk(from: Vector3) -> void:
	_talking = true
	_to = from
	_label.visible = false


func stop_talk() -> void:
	_talking = false
	speaking = false
	_label.visible = true
	for m: String in MOUTH:
		_shape(m, 0.0)


func hint(_what: String) -> void:
	pass


func react(_text: String) -> void:
	Sound.voice(who.voice, "hello")


func _shape(which: String, much: float) -> void:
	if _shapes.has(which):
		_face.set_blend_shape_value(_shapes[which], much)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam and not _talking:
		var off := cam.global_position - global_position
		_to = cam.global_position if off.length() < NEAR + 2.5 else Vector3.INF
	var yaw := _own
	if _to != Vector3.INF:
		var d := global_transform.affine_inverse() * _to
		yaw = atan2(-d.x, -d.z)
		if not _talking:   # a glance, no more
			yaw = _own + clampf(angle_difference(_own, yaw), -0.6, 0.6)
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 1.0 - exp(-4.0 * delta))
	ElbowRoom.settle_down(_model.get_child(0), _skeleton, _skeleton.find_bone("Hips"), Vector3(0, minf(_seat, 9.0), 0), _seat != INF, delta)
	if _seat != INF:
		_model.rotation.y = _own
	var now := &"ual/Idle_Talking" if speaking and _seat == INF else clip
	if _anim.current_animation != now:
		_anim.play(now, 0.3)
	_blink -= delta
	if _blink < 0.0:
		_shape("EYE_Close", sin(clampf(-_blink / 0.16, 0.0, 1.0) * PI))
		if _blink < -0.16:
			_blink = randf_range(1.6, 5.0)
			_shape("EYE_Close", 0.0)
	if _talking:
		var beat := Time.get_ticks_msec() * 0.0085
		for i in MOUTH.size():
			_shape(MOUTH[i], maxf(sin(beat * 2.3), 0.0) * 0.6 if speaking and not pausing and int(beat) % MOUTH.size() == i else 0.0)
