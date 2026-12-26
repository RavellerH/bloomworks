extends CharacterBody3D
## A townsperson: their own body (a CC0 VRoid sample, or one dressed by
## tools/blender/make_shopkeepers.py), an optional role hat from make_npc_hats.py, and a walk between the places on their Town schedule.

const ARRIVE := 0.25
const GRAVITY := 14.0
const BLEND := 0.25
## Mouth shapes run through while speaking (blend shape name endings).
const MOUTH := ["MTH_A", "MTH_I", "MTH_O", "MTH_E", "MTH_U"]
const STUCK_TIME := 3.0
## Farther than this (or indoors and past INDOOR_RANGE) the body isn't drawn; the walk goes on.
const SHOW_RANGE := 90.0
const INDOOR_RANGE := 22.0
const SHADOW_RANGE := 32.0
const FAR_STEPS := 4
const UMBRELLAS := ["rose", "teal", "honey", "lilac"]
const HAIR_RANGE := 15.0    # past this, hair and cloth hold still
const SEAT_REACH := 1.0    # from here she can sit down on it, when its edge keeps her from coming nearer
const ACTIVITY_CLIPS := {"idle": &"ual/Idle", "talk": &"ual/Idle_Talking", "sit": &"ual/Sitting_Idle", "kneel": &"ual/Fixing_Kneeling", "dance": &"ual/Dance", "sleep": &"ual/Idle"}
## Layer 3 (value 4): the build ray can aim at townsfolk; the player walks through them.
const NPC_LAYER := 4
const NOTICES := 5.5       # this near, they look over at her now and then
const ATTENDS := 2.4       # and this near, when she stops, they turn to her
const LINGERS := 0.7       # seconds she stands there first
const TALKS := 1.7         # from farther off than this they come up to her to talk

var id := ""
var _model: Node3D
var _anim: AnimationPlayer
var _place := ""
var _activity := "idle"
var _route: Array[Vector3] = []
var _talk_timer := 0.0
var _talk_face := Vector3.ZERO
var _stuck_timer := 0.0
var _near: Array = []       # who is about, to be walked round (ElbowRoom)
var _near_look := randf() * 0.2
var _heading := Vector3.FORWARD
var _spot := Vector3.INF    # where they really stop: beside the place when somebody has it
var _skeleton: Skeleton3D
var _hips := -1
var speaking := false
var pausing := false       # for breath, in the middle of a sentence
var _in_talk := false
var _posed := false
var _pose_clip := &""
var _slip := false         # getting up from her furniture: through the arm of the chair, not over it
var _settled := false      # standing where they should be: nothing to work out until that changes
var _look := 0.0
var _seen := true
var _away := 0.0
var _saved := [0.0]
var _springs: Array[Node] = []
var _face_mesh: MeshInstance3D
var _casters: Array[MeshInstance3D] = []
var _shapes: Dictionary = {}  # name ending -> blend shape index
var _blink := 1.0
var _label: Label3D
var _head: Node3D
var _marker: Label3D
var _marker_timer := 0.0
var _word: Label3D          # something said in passing
var _word_left := 0.0
var _bearing: Bearing
var _glance: Glance
var _stride := 1.0          # metres a second at which their feet stay put
var _pace := 1.5
var _mood := "calm"
var _felt: Dictionary = {}   # face shape -> how much of it shows
var _fidget := randf_range(3.0, 12.0)
var _lantern: OmniLight3D
var _with: CharacterBody3D   # whom he is walking beside
var _crown: Node3D         # flowers, in season
var _pop: Label3D           # what comes up over their head: ! ? ♪
var _umbrella: Umbrella    # while it rains
var abed := ""             # "bed" where it can be seen, "up" when that's upstairs
var _hat: Node3D
var _quilt: MeshInstance3D
var _col: CollisionShape3D
var _stays := false        # talks from their chair
var _coming := false       # up to her, to talk
var _finish := 0.0         # seconds to leave off what they were doing first
var _attend := 0.0         # seconds they go on facing her after she's moved off
var _linger := 0.0         # how long she's been standing there
var _heed := 0.0           # seconds they go on looking her way
var _heedless := randf_range(0.0, 2.0)   # and till they look again
var _home := Vector3.INF   # where they came from to talk


func _ready() -> void:
	var data: Dictionary = Town.NPCS[id]
	collision_layer = NPC_LAYER
	collision_mask = 1
	set_meta("npc", id)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	_col = col

	_model = Node3D.new()
	add_child(_model)
	var body: Node3D = Baked.person(data.body)
	body.rotation.y = PI  # VRM faces +Z; our forward is -Z
	_model.add_child(body)
	_model.scale = Vector3.ONE * float(data.get("size", Manners.MEN.get(id, 1.0)))
	_springs = body.find_children("*", "VRMSecondary", true, false)
	_anim = body.get_node("AnimationPlayer")
	_head = body.get_node("GeneralSkeleton/Head")
	_skeleton = body.get_node("GeneralSkeleton")
	_anim.add_animation_library(&"ual", Gait.of(data.body, _skeleton))
	_stride = Gait.stride(_anim, _skeleton) * _model.scale.x
	_pace = Gait.pace(_anim, _skeleton, _model.scale.x)
	_hips = _skeleton.find_bone("Hips")
	_bearing = Bearing.new()
	_glance = Glance.new(_skeleton)
	_bearing.stance = Manners.WHO[id].stance
	_bearing.ease = Manners.EASE.get(id, 0.7)
	_bearing.man = data.body in Gait.MEN
	_bearing.fold = Bearing.FOLDS.get(id, _bearing.fold)
	if Manners.MEN.has(id):
		_bearing.apart = 0.07
		var bones: Skeleton3D = body.get_node("GeneralSkeleton")
		for side: String in ["Left", "Right"]:
			var shoulder := bones.find_bone(side + "UpperArm")
			bones.set_bone_pose_position(shoulder, bones.get_bone_rest(shoulder).origin * Manners.SHOULDERS)
	_bearing.girth = Girth.of(data.body, _skeleton)
	_skeleton.add_child(_bearing)
	_skeleton.move_child(_bearing, 0)
	if data.body in Gait.GOWNS:
		var drape := Drape.new()
		_skeleton.add_child(drape)
		_skeleton.move_child(drape, 0)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_blend_shape_count() == 0:
			_casters.append(mi)
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_face_mesh = mi
		for i in mi.mesh.get_blend_shape_count():
			_shapes[String(mi.mesh.get_blend_shape_name(i)).get_slice("Fcl_", 1)] = i
	if id == "isolde" and StoryState.has_flag("mere:home"):
		wear_ribbon()
	if data.has("hat"):
		_hat = _wear(data.hat, body.get_node("GeneralSkeleton/Head"))

	var label := Label3D.new()
	label.text = "%s\n%s" % [data.name, data.role]
	label.position.y = 2.0 if not data.has("size") else 1.62
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS   # or the blur of what is far behind it takes it too
	label.pixel_size = 0.0036
	label.font_size = 36
	label.outline_size = 10
	label.modulate = Color("5a3d5c")
	label.outline_modulate = Color.WHITE
	label.visibility_range_begin = 1.8      # too near to be read, and it would only be in the way
	label.visibility_range_end = 12.0
	add_child(label)
	label.layers = TalkCamera.NAMES
	_label = label

	# Quest marker: "!" when they can take a delivery, "?" for an open board request.
	_marker = Label3D.new()
	_marker.layers = TalkCamera.NAMES
	_marker.position.y = 2.45 if not data.has("size") else 2.05
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	_marker.pixel_size = 0.004
	_marker.font_size = 72
	_marker.outline_size = 14
	_marker.modulate = Color("ffcf4d")
	_marker.outline_modulate = Color("5a3d5c")
	_marker.visibility_range_end = 22.0
	_marker.text = ""
	add_child(_marker)
	add_to_group("npc")

	var now: Array = Town.scheduled(id)
	_place = now[0]
	_activity = now[1]
	_face(Town.place(_place)[1])


## In Blossom Season the women who go bareheaded put flowers in their hair.
func dress_for(season: String) -> void:
	if Town.NPCS[id].has("hat") or Manners.MEN.has(id) or id == "tobin":
		return
	if _crown:
		_crown.queue_free()
		_crown = null
	if season == "bloom":
		_crown = _wear("flower_crown", _model.find_child("GeneralSkeleton", true, false).get_node("Head"))


func _wear(hat_name: String, head: Node3D) -> Node3D:
	var hat: Node3D = load("res://assets/characters/hats/%s.glb" % hat_name).instantiate()
	hat.position = Vector3(0, 0.15, 0)
	hat.rotation_degrees.x = -8.0
	for mi in hat.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				mi.set_surface_override_material(i, Palette.toon(src.albedo_color))
	head.add_child(hat)
	return hat


## Stop whatever we're doing and turn to someone who's talking to us, until stop_talk().
func start_talk(from: Vector3) -> void:
	get_up()
	if not _in_talk:
		var to := (from - global_position).slide(Vector3.UP)
		_stays = _activity == "sit" and _route.is_empty() and not _posed and _with == null and absf((Town.place(_place)[1] as Vector3).signed_angle_to(to, Vector3.UP)) < 1.25
		_finish = 0.7 if _activity in ["kneel", "dance"] and _route.is_empty() else 0.0
		_coming = not _stays and not _posed and to.length() > TALKS and to.length() < 7.0 and absf(from.y - global_position.y) < 0.7 and _may_leave() and _open_to(from)
		_home = global_position if _coming and _route.is_empty() else Vector3.INF
	_in_talk = true
	_talk_face = from - global_position
	_label.visible = false
	_marker.visible = false


## Not from behind a counter, or out of a house.
func _may_leave() -> bool:
	return not ["counter:", "stall:", "visit:", "inside:", "yours:", "garden:"].any(func(p: String) -> bool: return _place.begins_with(p)) and not Town.indoors(_place)


## Nothing in the way that they would have to walk through.
func _open_to(from: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for up: float in [0.35, 1.1]:
		var way := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, up, 0), from + Vector3(0, up, 0), 1)
		way.exclude = [get_rid()] + ([Town.witch.get_rid()] if Town.witch else [])
		if not space.intersect_ray(way).is_empty():
			return false
	return true


## See Bearing.hint().
func hint(what: String) -> void:
	_bearing.hint(what)


## The end of a talk: a look, a hand up or a nod, and a word as she goes.
func part(from: Vector3, words: String) -> void:
	if _posed or abed != "" or _with:
		return
	if not _stays and _home == Vector3.INF:
		_talk_face = (from - global_position).slide(Vector3.UP).normalized()
	_talk_timer = 1.9
	_heed = 3.5
	_bearing.start(Partings.gesture(id))
	if words != "":
		murmur(words, 3.0)


## Somebody is talking to them, or a scene has them.
func busy() -> bool:
	return _in_talk or _posed or not _seen or abed != ""


## A word over the shoulder: it hangs over their head for a moment while they look round.
func murmur(text: String, seconds: float) -> void:
	if _word == null:
		_word = Label3D.new()
		_word.position.y = _marker.position.y + 0.02
		_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_word.pixel_size = 0.0034
		_word.font_size = 40
		_word.outline_size = 12
		_word.modulate = Color("fff8ec")
		_word.outline_modulate = Color("5a3d5c")
		_word.no_depth_test = true
		_word.width = 860
		_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_word.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_word.layers = TalkCamera.NAMES
		add_child(_word)
	_word.position.y = 1.35 if abed != "" else _marker.position.y + 0.02
	if abed == "":
		_bearing.start("wave" if Manners.WHO[id].stance != "behind" else "nod")
	_word.text = text
	_word.visible = true
	_word_left = seconds
	speaking = true
	Sound.voice(id, "hello")


## Says something to somebody beside them, for whoever cares to listen.
func tell(text: String, seconds: float, to: Vector3) -> void:
	murmur(text, seconds)
	react(text)
	if _activity != "sit":
		_talk_face = (to - global_position).slide(Vector3.UP).normalized()
		_talk_timer = seconds


## Lets somebody else speak.
func hush() -> void:
	_word_left = minf(_word_left, 0.25)
	_talk_timer = 0.0
	_mood = "calm"


## Standing or sitting where the day has them, with nothing else to do.
func arrived() -> bool:
	return abed == "" and visible and _seen and _route.is_empty() and not _in_talk and not _posed and _with == null


## How they feel about what they are saying: it shows on the face, in the hands and in the voice.
func react(text: String) -> void:
	_mood = Manners.mood_of(text)
	var how: Array = Manners.MOODS[_mood]
	_bearing.start(Manners.gesture_for(id, _mood))
	if _mood != "calm" or randf() < 0.3:
		Sound.voice(id, "grumble" if id == "garrick" and _mood == "calm" else how[2])
	if how[1] != "":
		_show_pop(how[1])


## A sign over the head, the way it's done in comics: it springs up and is gone.
func _show_pop(sign: String) -> void:
	if _pop == null:
		_pop = Label3D.new()
		_pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_pop.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		_pop.pixel_size = 0.0036
		_pop.font_size = 84
		_pop.outline_size = 18
		_pop.outline_modulate = Color("fff8ec")
		add_child(_pop)
	_pop.text = sign
	_pop.modulate = {"♥": Color("ff6f9c"), "♪": Color("8a6cff"), "!": Color("ff9a3c"), "?": Color("4aa3d8")}.get(sign, Color("8f88a6"))
	_pop.outline_modulate.a = 1.0
	_pop.global_position = head_position() + _model.global_basis.x.normalized() * 0.30 + Vector3(0, 0.24, 0)
	_pop.scale = Vector3.ONE * 0.2
	var tw := _pop.create_tween()
	tw.tween_property(_pop, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(_pop, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(_pop, "outline_modulate:a", 0.0, 0.3)


## Goes along beside her, at her pace, until let_go().
func keep_company(who: CharacterBody3D) -> void:
	get_up()
	_with = who
	_route.clear()
	if _lantern == null:
		_lantern = OmniLight3D.new()
		_lantern.light_color = Color("ffc98a")
		_lantern.omni_range = 7.5
		_lantern.position = Vector3(0, 1.3, 0)
		add_child(_lantern)
	_settled = false
	_talk_timer = 0.0


func let_go() -> void:
	_with = null
	_lantern.queue_free()
	_lantern = null
	_settled = false
	var now: Array = Town.scheduled(id)
	_place = now[0]
	_activity = now[1]
	_route = [] if Town.away(_place) or _away > SHOW_RANGE else Footpaths.round_things(global_position, [Town.place(_place)[0]] as Array[Vector3])
	if _route.is_empty():
		global_position = Vector3(Town.place(_place)[0]) + Vector3(0, 0.05, 0)


func _accompany(delta: float) -> void:
	var h := Town.hour()
	_lantern.light_energy = 1.5 * (1.0 - smoothstep(5.5, 7.0, h) * (1.0 - smoothstep(17.5, 19.0, h)))   # after dark he carries a light
	var front: Vector3 = -_with._model.global_basis.z
	var pace := Vector2(_with.velocity.x, _with.velocity.z).length()
	var goal: Vector3 = _with.global_position + front.cross(Vector3.UP) * 0.82 - front * 0.10
	var to: Vector3 = (goal - global_position).slide(Vector3.UP)
	var going: Vector3 = to.normalized() * minf(to.length() * 3.2, pace + 2.4) if to.length() > 0.25 else Vector3.ZERO
	velocity.x = lerpf(velocity.x, going.x, 1.0 - exp(-9.0 * delta))
	velocity.z = lerpf(velocity.z, going.z, 1.0 - exp(-9.0 * delta))
	velocity.y = 0.0
	move_and_slide()
	global_position.y = lerpf(global_position.y, _ground_height(), 1.0 - exp(-14.0 * delta))
	var mine := Vector2(velocity.x, velocity.z).length()
	_face(velocity.normalized() if mine > 0.6 else front if pace > 0.3 else (_with.global_position - global_position).slide(Vector3.UP).normalized())
	_play(&"ual/Sprint" if mine > 7.0 else &"ual/Jog_Fwd" if mine > 2.3 else &"ual/Walk" if mine > 0.5 else &"ual/Idle")
	_anim.speed_scale = Gait.beat(_anim, _skeleton, _anim.current_animation, mine, _model.scale.x) if mine > 0.5 else 1.0


## Somebody has been gracious to them.
func answer(from: Vector3, gesture: String, sign: String, words: String) -> void:
	if _route.is_empty():
		_talk_face = (from - global_position).slide(Vector3.UP).normalized()
		_talk_timer = 2.4
	_bearing.start(gesture)
	if sign != "":
		_show_pop(sign)
	murmur(words, 2.6)


func stop_talk() -> void:
	_in_talk = false
	_mood = "calm"
	speaking = false
	pausing = false
	_coming = false
	_finish = 0.0
	for ending in MOUTH:
		_shape(ending, 0.0)
	_talk_timer = 0.8
	_label.visible = true
	_marker.visible = true


## Stands somewhere for a scene, whatever the schedule says, until unpose().
func pose(at: Vector3, facing: Vector3, clip := &"") -> void:
	get_up()
	_posed = true
	_pose_clip = clip
	_settled = false
	speaking = false
	_in_talk = true
	_route.clear()
	velocity = Vector3.ZERO
	global_position = at
	_label.visible = false
	_marker.visible = false
	_face(facing)
	_model.get_child(0).rotation.y = PI


## Stands in a picture: `how` is a gesture held (see Manners), a clip, or "" for only being there.
func smile_for(at: Vector3, facing: Vector3, how: String) -> void:
	pose(at, facing, StringName(how) if how.begins_with("ual/") else &"")
	_bearing.held = how if Manners.GESTURES.has(how) else ""
	_mood = "joy" if how in ["giggle", "cheer", "ual/Dance"] else "glad"


## Out of the picture, and back to whatever they were doing, from where they were.
func step_out(was: Vector3) -> void:
	_bearing.held = ""
	stop_talk()
	global_position = was
	if Town.away(_place) or Vector3(Town.place(Town.scheduled(id)[0])[0]).distance_to(was) < 1.5:
		unpose()
	else:
		walk_off([was] as Array[Vector3])


## Stands and waits for somebody, who can come and talk.
func wait_for(at: Vector3, facing: Vector3) -> void:
	pose(at, facing)
	_in_talk = false
	_label.visible = true
	_marker.visible = true


func turn_to(at: Vector3) -> void:
	_face(at - global_position)


## From waiting to walking along.
func join(who: CharacterBody3D) -> void:
	_posed = false
	keep_company(who)


## Goes back to their own day, by way of these places.
func walk_off(way: Array[Vector3]) -> void:
	get_up()
	_posed = false
	_with = null
	if _lantern:
		_lantern.queue_free()
		_lantern = null
	_settled = false
	_talk_timer = 0.0
	var now: Array = Town.scheduled(id)
	_place = now[0]
	_activity = now[1]
	_route = way + Footpaths.round_things(way[-1], [Town.place(_place)[0]] as Array[Vector3])


func unpose() -> void:
	get_up()
	_posed = false
	_route.clear()
	_spot = Vector3.INF
	_settled = false
	stop_talk()
	_talk_timer = 0.0
	var now: Array = Town.scheduled(id)
	_place = now[0]
	_activity = now[1]
	global_position = Vector3(Town.place(_place)[0]) + Vector3(0, 0.05, 0)


## How far up their eyes are when they stand.
func eye_height() -> float:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).origin.y * _model.scale.y + 0.07


func head_position() -> Vector3:
	return _head.global_position + Vector3(0, 0.07, 0)


# ---- To bed, and up again ----

func _lie_down() -> void:
	var bed := Night.bed(id)
	_settled = false
	velocity = Vector3.ZERO
	if bed.is_empty():
		abed = "up"
		_model.visible = false
		_col.disabled = true
		return
	abed = "bed"
	_talk_timer = 0.0
	var tall := _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).origin.y * _model.scale.y
	global_position = bed[0]
	# On their back: up is towards the pillow, forward is the ceiling.
	var size := _model.scale.x
	_model.basis = Basis(Vector3.UP, bed[1]) * Basis(Vector3.RIGHT, 0.105) * Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)) * Basis.from_scale(Vector3.ONE * size)
	_model.position = Basis(Vector3.UP, bed[1]) * Vector3(0, bed[2] + 0.05, tall - 0.62)
	_model.get_child(0).rotation.y = PI
	_press(Vector3(0.75, clampf(1.0 - (tall - 1.40) / (0.55 * tall), 0.6, 1.0), 0.42))      # the tall ones draw their knees up
	_quilt = Night.quilt(id, tall)
	_quilt.position = Basis(Vector3.UP, bed[1]) * Vector3(0, bed[2], -0.52)
	_quilt.rotation.y = bed[1]
	add_child(_quilt)
	_col.transform = Transform3D(Basis(Vector3.UP, bed[1]) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, bed[2] + 0.2, 0))
	if _hat:
		_hat.visible = false
	_play(&"ual/Idle")
	_mood = "calm"


## Skirts and coats lie flat under a blanket: from the hips down, and not the rest of them.
func _press(by: Vector3) -> void:
	_skeleton.set_bone_pose_scale(_hips, by)
	_skeleton.set_bone_pose_scale(_skeleton.find_bone("Spine"), Vector3.ONE / by)


func get_up() -> void:
	if abed == "":
		return
	var bed := Night.bed(id)
	abed = ""
	_col.disabled = false
	_col.transform = Transform3D(Basis(), Vector3(0, 0.8, 0))
	_settled = false
	if bed.is_empty():
		return
	var size := _model.scale.x
	_model.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	_press(Vector3.ONE)
	_quilt.queue_free()
	_quilt = null
	if _hat:
		_hat.visible = true
	_shape("EYE_Close", 0.0)
	global_position = Vector3(bed[3]) + Vector3(0, 0.05, 0)
	_face(Basis(Vector3.UP, bed[1]) * Vector3.BACK)


## Woken by somebody standing there: up, a word, and a while awake.
func wake(from: Vector3) -> void:
	Night.rouse(id)
	get_up()
	_activity = "idle"
	_model.visible = true
	_bearing.start("stretch")
	_talk_face = (from - global_position).slide(Vector3.UP).normalized()
	_talk_timer = 2.6
	_face(_talk_face)
	murmur(Night.WORDS[id][0], 4.2)


func _shape(ending: String, value: float) -> void:
	if _shapes.has(ending):
		_face_mesh.set_blend_shape_value(_shapes[ending], value)


## The witch, when she's near or they are talking; else whatever goes by.
func _looks_at() -> Vector3:
	var her: Node3D = Town.witch
	if her == null or not (_in_talk or _heed > 0.0 or _attend > 0.0):
		return Vector3.INF
	return her.global_position + Vector3(0, 1.42, 0)


## She comes near: they look over for a moment, and back to what they were doing. When she stops by
## somebody with nothing in their hands, they turn to her, and turn back once she has gone.
func _notice(delta: float) -> void:
	var her: CharacterBody3D = Town.witch
	_heed -= delta
	_heedless -= delta
	_attend -= delta
	if her == null or not her.is_visible_in_tree() or _posed or abed != "":
		_heed = 0.0
		_attend = 0.0
		return
	if _in_talk:
		return
	var to := (her.global_position - global_position).slide(Vector3.UP)
	var far := to.length() if absf(her.global_position.y - global_position.y) < 2.5 else INF
	var ahead := -_model.global_basis.z.normalized()
	if far < NOTICES and _heedless < 0.0 and absf(ahead.signed_angle_to(to, Vector3.UP)) < 1.9:
		_heed = randf_range(1.6, 3.2) if far > ATTENDS else randf_range(2.6, 4.6)
		_heedless = _heed + (randf_range(3.5, 9.0) if far > ATTENDS else randf_range(1.0, 2.6))
	_linger = _linger + delta if far < ATTENDS and her.velocity.length() < 0.4 else 0.0
	if _linger > LINGERS and _activity in ["idle", "talk"] and arrived() and _talk_timer <= 0.0 and not id in Company.engaged and not her.controls_locked:
		_attend = 1.2


## Blinks now and then; while speaking the mouth runs through vowels.
func _animate_face(delta: float) -> void:
	if _face_mesh == null:
		return
	if abed != "":
		_shape("EYE_Close", 1.0)
		return
	_feel(delta)
	if _away < 14.0:
		_glance.look(delta, _looks_at())
		if _glance.moved and _blink > 0.3 and randf() < 0.5:
			_blink = 0.0
	_blink -= delta
	if _blink < 0.0 and _mood not in ["joy", "love"]:
		_shape("EYE_Close", sin(clampf(-_blink / 0.16, 0.0, 1.0) * PI))
		if _blink < -0.16:
			_blink = 0.12 if randf() < 0.14 else randf_range(1.6, 5.0)      # sometimes twice
			_shape("EYE_Close", 0.0)
	if not _in_talk:
		return
	var beat := Time.get_ticks_msec() * 0.0085
	if speaking:      # brows go up on the words that matter
		_shape("BRW_Surprised", maxf(float(_felt.get("BRW_Surprised", 0.0)), 0.30 * pow(maxf(sin(beat * 0.37) * sin(beat * 0.23), 0.0), 2.0)))
	for i in MOUTH.size():
		var open := maxf(sin(beat * 2.3), 0.0) * 0.62 if speaking and not pausing and int(beat) % MOUTH.size() == i else 0.0
		var shape: int = _shapes.get(MOUTH[i], -1)
		if shape >= 0:
			_face_mesh.set_blend_shape_value(shape, lerpf(_face_mesh.get_blend_shape_value(shape), open, 1.0 - exp(-18.0 * delta)))


const PACE := {"EYE": 9.0, "BRW": 5.0, "MTH": 3.2}


## Eases the face into the mood; while they are talking the mouth is left to the words.
func _feel(delta: float) -> void:
	var want: Dictionary = Manners.MOODS[_mood][0]
	for shape: String in want:
		_felt.get_or_add(shape, 0.0)
	for shape: String in _felt.keys():
		var to: float = want.get(shape, 0.0) if not (speaking and shape.begins_with("MTH")) else 0.0
		_felt[shape] += (to - _felt[shape]) * (1.0 - exp(-delta * float(PACE[shape.left(3)])))       # eyes first, then brows; a smile takes its time
		if absf(_felt[shape] - to) < 0.004:
			_felt[shape] = to
		_shape(shape, _felt[shape])
		if _felt[shape] == 0.0 and not want.has(shape):
			_felt.erase(shape)


## Stands their own way, and now and then does something with their hands.
func _carry(delta: float) -> void:
	if abed != "":
		_bearing.active = false
		return
	var clip := _anim.current_animation
	_notice(delta)
	_bearing.regard = _looks_at() if not _posed else Vector3.INF
	_bearing.active = _seen and _away < 30.0
	_bearing.close = _away < 14.0 or _in_talk or _posed
	_bearing.standing = clip in [&"ual/Idle", &"ual/Idle_Talking"]
	_bearing.sitting = clip in [&"ual/Sitting_Idle", &"ual/Sitting_Talking"]
	_fidget -= delta
	if _fidget < 0.0:
		_fidget = randf_range(5.0, 13.0)
		if _bearing.standing and not _in_talk and _bearing.active and not (_umbrella and _umbrella.up):
			_bearing.start(Manners.WHO[id].does.pick_random())


func _face(direction: Vector3) -> void:
	ElbowRoom.face(_model, direction)


func _play(clip: StringName) -> void:
	if _anim.current_animation != clip:
		Gait.to(_anim, clip, BLEND, _seen and _away < 30.0 and not _posed)
		_anim.speed_scale = 1.0


## Terrain/built-floor height at a world position: raycast down first (built floors, terrain),
## then fall back to the authored island height function.
func _ground_at(x: float, z: float, from_y: float) -> float:
	if _slip:
		return from_y
	if _place.begins_with("visit:") and _route.size() < 2:
		return Town.place(_place)[0].y
	if _place.begins_with("spot:high_"):
		return Town.SPOTS[_place.get_slice(":", 1)][0].y
	var from := Vector3(x, from_y + 2.5, z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -10.0, 0), 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position.y
	var h := Island.height(x, z)
	return h if not is_inf(h) else 0.0


## Their place, or beside it if somebody has it already. Chairs, counters and stalls are nobody else's.
func _own_spot() -> Vector3:
	if _activity == "sleep":
		var bed := Night.bed(id)
		return Town.place(_place)[0] if bed.is_empty() else bed[3]
	var at := Vector3(Town.place(_place)[0])
	if _activity == "sit" or _place.begins_with("counter:") or _place.begins_with("stall:") or _place.begins_with("meet:") or _place.begins_with("by:") or _place.begins_with("visit:") or _place.begins_with("count:") or Town.away(_place):
		return at
	return ElbowRoom.beside(at, self)


## Where they stand, or are going to stand; INF for somebody out of the way.
func goal() -> Vector3:
	if not visible or Town.away(_place) or abed == "up":
		return Vector3.INF
	if _route.is_empty():
		return global_position
	return _spot


func _sit(delta: float) -> void:
	var sitting := _activity == "sit" and _route.is_empty() and (not _in_talk or _stays) and not _posed and _with == null
	var body: Node3D = _model.get_child(0)
	ElbowRoom.settle_down(body, _skeleton, _hips, _model.to_local(Town.seat(_place)) if sitting else Vector3.ZERO, sitting, delta, _anim)


func _ground_height() -> float:
	return _ground_at(global_position.x, global_position.z, global_position.y)


func _process(delta: float) -> void:
	_carry(delta)
	ElbowRoom.come_round(_model, delta if _seen and not _posed else INF)
	if _seen:
		if abed == "":
			_sit(delta)
		_animate_face(delta)
		Graphics.animate(_anim, delta, _away if not _in_talk else 0.0, _saved)
	if _umbrella and _umbrella.up:   # over both of them, when there are two
		_umbrella.lean = ((_with.global_position - global_position) * 0.55).slide(Vector3.UP) if _with else Vector3.ZERO
	if _word_left > 0.0:
		_word_left -= delta
		if _word_left < 2.2 and not _in_talk and speaking:
			speaking = false
			for ending in MOUTH:
				_shape(ending, 0.0)
		_word.modulate.a = smoothstep(0.0, 0.5, _word_left)
		_word.outline_modulate.a = _word.modulate.a
		_word.visible = _word_left > 0.0 and not _in_talk
		_marker.visible = not _word.visible and not _in_talk
	if _seen and (_label.visible or _word_left > 0.0):   # right beside the camera, words needn't shout
		var eye := get_viewport().get_camera_3d()
		var by := clampf(eye.global_position.distance_to(_label.global_position) / 3.2, 0.02, 1.0) if eye else 1.0
		_label.scale = Vector3.ONE * by
		if _word:
			_word.scale = Vector3.ONE * by
			_word.visible = _word.visible and by > 0.25
		_label.layers = 0 if by < 0.25 else TalkCamera.NAMES
	_marker_timer -= delta
	if _marker_timer > 0.0:
		return
	_marker_timer = 0.35
	var cam := get_viewport().get_camera_3d()
	var reach := INDOOR_RANGE if _route.is_empty() and Town.indoors(_place) else SHOW_RANGE
	_model.visible = abed != "up" and cam != null and cam.global_position.distance_to(global_position) < reach
	_anim.active = _model.visible
	_away = cam.global_position.distance_to(global_position) if cam else 0.0
	_seen = _model.visible
	_label.visible = abed == "" and not _in_talk and not (_place.begins_with("visit:") and _route.is_empty())
	var near := _seen and cam.global_position.distance_to(global_position) < HAIR_RANGE
	for spring in _springs:   # the skeleton calls on them through this; stopping the node itself doesn't stop that
		spring.internal_modifier_node.active = near
	var shade := cam != null and cam.global_position.distance_to(global_position) < SHADOW_RANGE
	for mi in _casters:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shelter()
	_marker.text = Quests.npc_marker(id)
	if abed != "" and _marker.text != "!":
		_marker.text = ""
		return
	_marker.modulate = Color("ffcf4d") if _marker.text == "!" else Color("c9b6ff")
	if _marker.text == "" and Hearts.talk_ready(id) > 0:
		_marker.text = "♥"
		_marker.modulate = Color("ff8fb3")
	if Comfort.is_sad(id) and not Festival.is_open():
		_marker.text = "…"
		_marker.modulate = Color("a9b8dc")
		if not _in_talk:
			_mood = "sad"
	if _marker.text == "" and Waterway.has_reason(id):
		_marker.text = "?"
		_marker.modulate = Color("8fc8ff")
	if _marker.text == "" and (Supper.word(id) != "" or Errands.word(id) != ""):
		_marker.text = "?"
		_marker.modulate = Color("ffc88a")
	if _marker.text == "" and Company.asks(id):
		_marker.text = "?"
		_marker.modulate = Color("8fe0d8")


## The last few steps to her.
func _come_up(delta: float) -> void:
	var to := (Town.witch.global_position - global_position).slide(Vector3.UP)
	_talk_face = to
	_face(to)
	var before := global_position
	velocity.x = to.normalized().x * _pace
	velocity.z = to.normalized().z * _pace
	move_and_slide()
	_play(&"ual/Walk")
	_anim.speed_scale = _pace / _stride
	if to.length() < TALKS - 0.25 or before.distance_to(global_position) < _pace * delta * 0.3:
		_coming = false


func _under_roof() -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.9, 0), global_position + Vector3(0, 7.0, 0), 1)).is_empty()


## Isolde, since the morning she came across the square with it.
func wear_ribbon() -> void:
	if not has_meta("ribbon"):
		set_meta("ribbon", MirrorGirl.hair_bow(_head, 1.05, Vector3(0.0, 0.225, 0.075), 0.0))


func _shelter() -> void:
	var out := _seen and Weather.amount("rain") > 0.25 and (_with != null or not Town.away(_place) and not (_route.is_empty() and (Town.covered(_place) or _under_roof())))
	if out and _umbrella == null:
		_umbrella = Umbrella.give(_skeleton, UMBRELLAS[Town.NPCS.keys().find(id) % UMBRELLAS.size()])
	if _umbrella == null or out == _umbrella.up:
		return
	_umbrella.up = out
	_marker.position.y += 0.7 if out else -0.7


func _physics_process(delta: float) -> void:
	if _posed:
		_play(_pose_clip if _pose_clip != &"" else (&"ual/Idle_Talking" if speaking else &"ual/Idle"))
		return
	if _with and not _in_talk:
		_accompany(delta)
		return
	_look -= delta
	if _look <= 0.0 and _with == null:
		_look = 0.25
		var now: Array = Town.scheduled(id)
		if now[0] != _place or now[1] != _activity:
			if now[0] != _place:
				if Town.away(_place) or Town.away(now[0]):   # nobody walks to the mountain and back
					_route = []
					global_position = Vector3(Town.place(now[0])[0]) + Vector3(0, 0.05, 0)
				else:
					_route = Footpaths.round_things(global_position, Town.route(_place, now[0]))
			_slip = _place.begins_with("visit:")
			_place = now[0]
			_activity = now[1]
			if abed != "" and _activity != "sleep":
				get_up()
			elif _activity == "sleep" and abed == "":
				_route.append(_own_spot())
			_spot = Vector3.INF
			_stuck_timer = 0.0
			_settled = false
	if abed != "":
		return
	if _in_talk or _talk_timer > 0.0 or _attend > 0.0:
		_settled = false
	elif _settled:
		return
	var steps := 1
	if not _seen and not _in_talk:   # out of sight they walk in longer steps
		if (Engine.get_physics_frames() + get_index()) % FAR_STEPS != 0:
			return
		steps = FAR_STEPS
		delta *= steps

	# Town is tiered now: follow authored terrain/ramps, and built floors when there are any.
	var ground_y := _ground_height()
	if global_position.y < ground_y - 0.02:
		# Climbing a ramp or a step: ease up instead of popping.
		global_position.y = ground_y if ground_y - global_position.y > 1.0 else move_toward(global_position.y, ground_y, 8.0 * delta)
		velocity.y = 0.0
	elif global_position.y > ground_y + 0.15:
		velocity.y -= GRAVITY * delta
	else:
		global_position.y = ground_y
		velocity.y = 0.0
	if _in_talk or _talk_timer > 0.0:
		_talk_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		if _stays:
			_face(Town.place(_place)[1])
			_play(ACTIVITY_CLIPS.sit)
			return
		if _finish > 0.0:
			_finish -= delta
			_play(ACTIVITY_CLIPS[_activity])
			return
		if _coming:
			_come_up(delta)
			return
		_face(_talk_face)
		_play(&"ual/Idle_Talking" if speaking or not _in_talk else &"ual/Idle")
		move_and_slide()
		return

	_stays = false
	if _home != Vector3.INF:     # back to where they were standing
		_route = [_home]
		_spot = _home
		_home = Vector3.INF
	if _attend > 0.0 and _route.is_empty() and _spot != Vector3.INF:
		velocity.x = 0.0
		velocity.z = 0.0
		_face((Town.witch.global_position - global_position).slide(Vector3.UP))
		_play(&"ual/Idle")
		move_and_slide()
		return
	if _route.is_empty():
		if _spot == Vector3.INF:   # put here without a walk, first thing in the morning
			_spot = _own_spot()
			global_position = Vector3(_spot.x, global_position.y, _spot.z)
		velocity.x = 0.0
		velocity.z = 0.0
		if _activity == "sleep":
			_lie_down()
			return
		move_and_slide()
		_face(Town.place(_place)[1])
		_play(ACTIVITY_CLIPS[_activity])
		_settled = velocity.y == 0.0
		return

	var to := _route[0] - global_position
	to.y = 0.0
	if _route.size() == 1 and _spot == Vector3.INF and to.length() < 3.0:   # nearly there: is it free?
		_spot = _own_spot()
		_route[0] = Vector3(_spot.x, _route[0].y, _spot.z)
		return
	_near_look -= delta
	if _near_look <= 0.0:
		_near_look = ElbowRoom.LOOK
		_near = ElbowRoom.near(self, Town.witch) if _seen else []
	# A corner somebody is standing on has been turned well enough from here.
	if to.length() < (SEAT_REACH if _activity == "sit" and _route.size() == 1 and _stuck_timer > 0.1 else ARRIVE) or (_route.size() > 1 and to.length() < 1.1 and not _near.is_empty() and not _place.begins_with("visit:")):
		_route.pop_front()
		_slip = false
		_stuck_timer = 0.0
		if _route.is_empty():
			var spot: Vector3 = _spot if _spot != Vector3.INF else Vector3(Town.place(_place)[0])
			ElbowRoom.shift(self, _model, Vector3(spot.x, global_position.y, spot.z))
		return
	if _anim.current_animation in [Gait.SIT, Gait.UP] and _seen and _away < 30.0:   # up from the chair first
		_play(&"ual/Idle")
		return
	collision_mask = 0 if _slip or (_route.size() == 1 and _place.begins_with("visit:")) else 1
	var dir := to.normalized()
	if not _near.is_empty() and to.length() > 0.6:
		dir = _heading.lerp(ElbowRoom.round_them(global_position, dir, _near), 1.0 - exp(-7.0 * delta)).normalized()
	_heading = dir
	velocity.x = dir.x * _pace * steps
	velocity.z = dir.z * _pace * steps
	var before := global_position
	move_and_slide()
	_face(dir)
	_play(&"ual/Walk")
	_anim.speed_scale = _pace / _stride
	# Bumped into something and not getting anywhere: hop to the next waypoint.
	_stuck_timer = _stuck_timer + delta if before.distance_to(global_position) < _pace * delta * 0.3 else 0.0
	if _stuck_timer > STUCK_TIME:
		var hop: Vector3 = _route.pop_front()
		_slip = false
		hop.y = _ground_at(hop.x, hop.z, hop.y)
		global_position = hop
		_stuck_timer = 0.0
