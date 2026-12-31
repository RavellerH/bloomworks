extends CharacterBody3D
## An unnamed townsperson who drifts between spots on one tier of town: strolling, chatting,
## browsing stalls, sitting on benches. One of four plain Folk bodies, each with hair, height, build
## and years of their own, their cloth recoloured.

const MATERIAL_SLOTS := {"Wear_main": "top", "Wear_trim": "bottom", "Shoes": "shoes"}
const BODIES := ["Folk_A", "Folk_B", "Folk_C", "Folk_D"]
const CHILDREN := ["Folk_E", "Folk_F"]
const WITH := {"Folk_A": ["", "Bag", "Scarf", "Apron"], "Folk_B": ["", "Bag", "Scarf"], "Folk_C": ["", "Bag", "Scarf", "Apron"], "Folk_D": ["", "Bag", "Scarf", "Apron"], "Folk_E": ["", "Bag", "Scarf"], "Folk_F": ["", "Bag", "Scarf"]}
const LEATHER: Array[Color] = [Color("8a5a3c"), Color("6a4632"), Color("a8764a"), Color("7a6a4a"), Color("5f5468")]
const CLIPS := {"idle": &"ual/Idle", "talk": &"ual/Idle_Talking", "sit": &"ual/Sitting_Idle", "kneel": &"ual/Fixing_Kneeling"}
const CUTS := {"Folk_A": ["Folk_A", "Folk_B", "Celandine", "Sorrel"], "Folk_B": ["Folk_B", "Folk_A", "Celandine", "Sorrel"], "Folk_C": ["Folk_C"], "Folk_D": ["Folk_D"], "Folk_E": ["Folk_E", "Linnet", "Posy"], "Folk_F": ["Folk_F", "Basil"]}
const PAINTED := {"Folk_A": Color(0.42, 0.285, 0.207), "Folk_B": Color(0.6, 0.377, 0.224), "Folk_C": Color(0.275, 0.216, 0.2), "Folk_D": Color(0.43, 0.4, 0.46), "back": Color(0.7, 0.686, 0.714),
	"Celandine": Color(0.78, 0.78, 0.84), "Sorrel": Color(0.7, 0.35, 0.22),
	"Folk_E": Color(0.49, 0.337, 0.237), "Linnet": Color(0.95, 0.77, 0.49), "Posy": Color(0.253, 0.163, 0.148), "Folk_F": Color(0.257, 0.177, 0.148), "Basil": Color(0.173, 0.148, 0.182)}   # the colour each head of hair was painted in
const HAIR: Array[Color] = [Color("2e2622"), Color("453229"), Color("5c4030"), Color("7a5238"), Color("8f4f30"), Color("a8683a"), Color("b88a55"), Color("cfae78")]
const SILVER: Array[Color] = [Color("7d7a7c"), Color("a39e9e"), Color("c4beb8")]
const GRAVITY := 14.0
const SHOW_RANGE := 40.0
const FAR_STEPS := 4        # out of sight they walk in steps this many ticks long

## Each spot: [position, facing, activity]. "sit" spots are bench seats.
var spots: Array = []
var seed_value := 0
var night_owl := false
var old := false
var child := false
var carries := ""            # a bag, a scarf or an apron
var hair := Color.WHITE
var cut := ""

var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _body: Node3D
var _hat: Node3D
var _anim: AnimationPlayer
var way := Callable()        # (from, to) -> where to go next, where a straight line would run into something
var _corners: Array[Vector3] = []   # on the way there, round the walls
var _corners_to := -1
var _lost := 0             # how many times running they have got nowhere
var _target := -1
var _sitting := -1
var _doing := &""          # the clip that goes with it, seen or not
var _wait := 0.0
var _stuck := 0.0
var _near: Array = []
var _near_look := randf() * 0.2
var _heading := Vector3.FORWARD
var _skeleton: Skeleton3D
var _pace := 1.3
var _step := 1.0             # how quick the walk is played, for the feet to stay where they are put
var _hips := -1
var _cull_timer := 0.0
var _away := 0.0
var _saved := [0.0]
var own_hours := false       # somebody else says when they come and go
var _far := false
var _settled := false      # standing on the ground with nowhere to go: nothing to work out

static var _cuts := {}


## The years, in the back.
class Stoop extends SkeletonModifier3D:
	const BENT := {"Spine": 0.09, "Chest": 0.12, "Neck": -0.05, "Head": -0.09}

	func _process_modification() -> void:
		var bones := get_skeleton()
		for bone: String in BENT:
			var i := bones.find_bone(bone)
			bones.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, BENT[bone]) * bones.get_bone_pose_rotation(i))


func _ready() -> void:
	_rng.seed = seed_value
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.87        # clear of the ground, or a steep flight pushes the slow ones back down
	add_child(col)
	_model = Node3D.new()
	add_child(_model)
	var who: String = BODIES[_rng.randi() % BODIES.size()]
	var about := RandomNumberGenerator.new()
	about.seed = seed_value + 23
	child = about.randf() < 0.22
	if child:
		who = CHILDREN[about.randi() % CHILDREN.size()]
	carries = WITH[who][about.randi() % WITH[who].size()]
	var body: Node3D = Baked.person(who, carries)
	body.rotation.y = PI
	_model.add_child(body)
	for spring in body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tall := _rng.randf_range(0.9, 1.04)
	var own := RandomNumberGenerator.new()
	own.seed = seed_value + 11
	old = own.randf() < 0.22 and not child
	var broad := tall * own.randf_range(0.95, 1.09)
	_model.scale = Vector3(broad, tall, broad)
	_anim = body.get_node("AnimationPlayer")
	_body = body
	_skeleton = body.get_node("GeneralSkeleton")
	_anim.add_animation_library(&"ual", Gait.of(who, _skeleton, true))
	_pace = Gait.pace(_anim, _skeleton, tall) * (0.78 if old else 1.0)
	_step = _pace / (Gait.stride(_anim, _skeleton) * tall)
	_hips = _skeleton.find_bone("Hips")
	if who in Gait.GOWNS:
		_skeleton.add_child(Drape.new())
	if old:
		_skeleton.add_child(Stoop.new())
	_comb(who, own)
	dress_for(Season.about())
	add_to_group("townsfolk")
	_wait = _rng.randf_range(0.0, 6.0)
	_anim.play(CLIPS.idle)
	_anim.seek(_rng.randf() * 2.0)


## A head of hair of their own: whose cut it is, and its colour, brows and all.
func _comb(who: String, own: RandomNumberGenerator) -> void:
	cut = CUTS[who][own.randi() % CUTS[who].size()]
	var shades := SILVER if old else HAIR
	hair = shades[own.randi() % shades.size()]
	var mine: MeshInstance3D = _skeleton.get_node("Hair001")
	if cut != who:
		var lent: Array = _cut(cut)
		mine.mesh = lent[0]
		mine.skin = lent[1]
	for mi: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D", false, false):
		for s in mi.mesh.get_surface_count():
			var plain := mi.mesh.surface_get_material(s) as ShaderMaterial
			if plain == null or not ("_HAIR" in plain.resource_name or "FaceBrow" in plain.resource_name):
				continue
			var from: Color = PAINTED["back" if "HairBack" in plain.resource_name else cut]
			var tint := hair * 0.72 if "FaceBrow" in plain.resource_name else Color(hair.r / from.r, hair.g / from.g, hair.b / from.b)
			tint.a = 1.0
			var mat := _dyed(plain, tint)
			if plain.next_pass:
				mat.next_pass = _dyed(plain.next_pass, tint)
			mi.set_surface_override_material(s, mat)


static func _dyed(plain: ShaderMaterial, tint: Color) -> ShaderMaterial:
	var mat := plain.duplicate() as ShaderMaterial
	mat.set_shader_parameter("_Color", tint)
	mat.set_shader_parameter("_ShadeColor", tint * Color(0.86, 0.84, 0.88))
	return mat


## Somebody's hair, to sit on any head: held by the head alone.
static func _cut(whose: String) -> Array:
	if not _cuts.has(whose):
		var body := Baked.person(whose)
		var bones: Skeleton3D = body.get_node("GeneralSkeleton")
		var worn: MeshInstance3D = bones.get_node("Hair001")
		var skin := Skin.new()
		var head := bones.get_bone_global_rest(bones.find_bone("Head")).affine_inverse()
		for i in worn.skin.get_bind_count():
			var bone := bones.find_bone(worn.skin.get_bind_name(i))
			skin.add_named_bind("Head", head * bones.get_bone_global_rest(bone) * worn.skin.get_bind_pose(i))
		_cuts[whose] = [worn.mesh, skin]
		body.free()
	return _cuts[whose]


## New clothes for the time of year (see Season.ALL): the same person always picks the same way.
func dress_for(season: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 5
	var cloth: Array = season.cloth
	var outfit := {"top": cloth[rng.randi() % cloth.size()], "bottom": cloth[rng.randi() % cloth.size()], "shoes": Color("6b4f3f").lerp(Color.WHITE, rng.randf() * 0.5)}
	var skel: Skeleton3D = _body.get_node("GeneralSkeleton")
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		for s in mi.mesh.get_surface_count():
			var plain := mi.mesh.surface_get_material(s) as ShaderMaterial
			if plain == null:
				continue
			for fragment in MATERIAL_SLOTS:
				if fragment in plain.resource_name:
					var tint: Color = outfit[MATERIAL_SLOTS[fragment]]
					var mat := plain.duplicate() as ShaderMaterial
					mat.set_shader_parameter("_Color", plain.get_shader_parameter("_Color") * tint)
					mat.set_shader_parameter("_ShadeColor", plain.get_shader_parameter("_ShadeColor") * tint)
					mi.set_surface_override_material(s, mat)
	if carries:
		var spare: MeshInstance3D = skel.get_node("Spare" + carries)
		var shade: Color = LEATHER[rng.randi() % LEATHER.size()] if carries == "Bag" else cloth[rng.randi() % cloth.size()]
		for s in spare.mesh.get_surface_count():
			var plain := spare.mesh.surface_get_material(s) as ShaderMaterial
			var own: Color = plain.get_shader_parameter("_Color")
			if own.s < 0.5:      # a brass clasp stays one
				spare.set_surface_override_material(s, _dyed(plain, own * shade))
	if _hat:
		_hat.queue_free()
		_hat = null
	var hat_name: String = season.hats[rng.randi() % season.hats.size()]
	if hat_name == "":
		return
	_hat = load("res://assets/characters/hats/%s.glb" % hat_name).instantiate()
	_hat.position = Vector3(0, 0.15, 0)
	_hat.rotation_degrees.x = -8.0
	for mi in _hat.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				mi.set_surface_override_material(i, Palette.toon(src.albedo_color.lerp(cloth[rng.randi() % cloth.size()], 0.0 if hat_name == "flower_crown" else 0.5)))
	skel.get_node("Head").add_child(_hat)


func _process(delta: float) -> void:
	ElbowRoom.come_round(_model, INF if _far else delta)
	if not _far:
		var seat := _model.to_local(global_position + _model.global_basis.z.normalized() * 0.14 + Vector3(0, Town.HIPS, 0)) if _sitting >= 0 else Vector3.ZERO
		ElbowRoom.settle_down(_body, _skeleton, _hips, seat, _sitting >= 0, delta, _anim)
		Graphics.animate(_anim, delta, _away, _saved)
	_cull_timer -= delta
	if _cull_timer > 0.0:
		return
	_cull_timer = 0.5
	var cam := get_viewport().get_camera_3d()
	var h := Town.hour()
	var home := h >= 0.6 and h < 5.2 if night_owl and not child else h >= (19.5 if child else 21.5) or h < 6.5
	home = home and not own_hours
	var was := _far
	_far = home or cam == null or cam.global_position.distance_to(global_position) > SHOW_RANGE
	_away = cam.global_position.distance_to(global_position) if cam else 0.0
	visible = not home
	_model.visible = not _far
	_anim.active = not _far
	if was and _settled and _doing != &"" and not _far:   # they sat down while nobody could see it
		_anim.play(_doing)
	set_physics_process(not home)


func _physics_process(delta: float) -> void:
	if _settled:
		_wait -= delta
		if _wait <= 0.0:
			_target = _pick()
			if _target < 0:   # everywhere is taken: stay a while longer
				_wait = 3.0
				return
			_sitting = -1
			_settled = false
		return
	var steps := 1
	if _far:
		if (Engine.get_physics_frames() + seed_value) % FAR_STEPS != 0:
			return
		steps = FAR_STEPS
		delta *= steps
	var ground := _ground()
	if global_position.y < ground - 0.02:
		global_position.y = ground if ground - global_position.y > 1.0 else move_toward(global_position.y, ground, 8.0 * delta)
		velocity.y = 0.0
	elif global_position.y > ground + 0.15:
		velocity.y -= GRAVITY * delta
	else:
		global_position.y = ground
		velocity.y = 0.0
	if _target < 0:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_settled = velocity.y == 0.0
		return
	var spot: Array = spots[_target]
	var to: Vector3 = spot[0] - global_position
	to.y = 0.0
	if to.length() < (1.0 if spot[2] == "sit" and _stuck > 0.1 else 0.3):   # the edge of the bench is as near as they get
		_stuck = 0.0
		_lost = 0
		_corners_to = -1
		if spot[2] == "sit" and absf(global_position.y - spot[0].y) < 1.0:   # feet on the floor, not up on the seat
			global_position.y = spot[0].y
			_settled = true
		ElbowRoom.shift(self, _model, Vector3(spot[0].x, global_position.y, spot[0].z))
		_face(spot[1])
		_play(CLIPS[spot[2]])
		_wait = _rng.randf_range(8.0, 22.0) if spot[2] == "sit" else _rng.randf_range(3.0, 12.0)
		_sitting = _target if spot[2] == "sit" else -1
		_target = -1
		return
	if way.is_valid():
		to = way.call(global_position, spot[0]) - global_position
		to.y = 0.0
	else:
		if _corners_to != _target:
			_corners_to = _target
			_corners = Footpaths.round_things(global_position, [spot[0]] as Array[Vector3])
		while _corners.size() > 1 and (_corners[0] - global_position).slide(Vector3.UP).length() < (0.35 if _near.is_empty() else 0.8):
			_corners.pop_front()
		to = (_corners[0] - global_position).slide(Vector3.UP)
	_near_look -= delta
	if _near_look <= 0.0:
		_near_look = ElbowRoom.LOOK
		_near = ElbowRoom.near(self, Town.witch) if not _far else []
	if _anim.current_animation in [Gait.SIT, Gait.UP] and not _far and _away < 30.0:
		_play(&"ual/Idle")
		return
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
	_anim.speed_scale = _step
	_stuck = _stuck + delta if before.distance_to(global_position) < _pace * delta * 0.3 else 0.0
	if _stuck > 2.0:
		_stuck = 0.0
		_lost += 1
		if _lost > 1 and not way.is_valid():   # wedged in: one step back to where there's room
			global_position = Footpaths.clear_of(global_position)
		_target = _pick()
		_corners_to = -1


func _pick() -> int:
	for i in 6:
		var k := _rng.randi() % spots.size()
		if k == _target or (spots[k][2] == "sit" and carries in ["Bag", "Apron"]) or (spots[k].size() > 3 and not StoryState.has_flag(spots[k][3])):
			continue
		var taken := false
		if spots[k][2] == "sit":
			for other in get_tree().get_nodes_in_group("townsfolk"):
				if other != self and (other._target == k or other._sitting == k) and other.spots[k][0] == spots[k][0]:
					taken = true
		elif ElbowRoom.taken(spots[k][0], self):
			taken = true
		if not taken:
			return k
	return -1 if not ElbowRoom.taken(global_position, self) else _rng.randi() % spots.size()


## Where they stand, or are going to.
func goal() -> Vector3:
	return spots[_target][0] if _target >= 0 else global_position


func _face(direction: Vector3) -> void:
	ElbowRoom.face(_model, direction)


func _play(clip: StringName) -> void:
	_doing = clip
	if not _far and _anim.current_animation != clip:
		Gait.to(_anim, clip, 0.25, _away < 30.0)
		_anim.speed_scale = 1.0


func _ground() -> float:
	var from := global_position + Vector3(0, 2.5, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -10.0, 0), 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.position.y > global_position.y + 1.3:
		# Perhaps it was a low roof, and the floor is underneath.
		query.from = global_position + Vector3(0, 1.3, 0)
		var floor_ := get_world_3d().direct_space_state.intersect_ray(query)
		if not floor_.is_empty() and floor_.position.y > global_position.y - 1.0:
			return floor_.position.y
	if not hit.is_empty():
		return hit.position.y
	var h := Island.height(global_position.x, global_position.z)
	return h if not is_inf(h) else 0.0
