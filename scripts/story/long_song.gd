class_name LongSong
extends Node3D
## Every place had one verse of it, and thought that it was the whole thing. When she has got them all she
## sings it from the top of the island. The words are in LongWords; what comes of it is in StarFlock.

const SPOT := Vector3(19.0, 76.4, -211.4)
const FOLK := {"bramble": [0.0, 9.0, "ual/Idle"], "pim": [-1.5, 8.2, "cheer"], "fennick": [-3.0, 7.6, "cheer"], "moira": [1.8, 6.6, "ual/Idle"], "isolde": [2.9, 6.3, "ual/Idle"], "barnaby": [-4.4, 6.6, "ual/Idle"], "sorrel": [-2.4, 5.8, "ual/Idle"],
	"odile": [-5.4, 8.6, "heart"], "juniper": [4.6, 7.4, "ual/Idle"], "orin": [-0.5, 6.2, "point_up"], "thessaly": [5.6, 8.8, "ual/Idle"], "marlow": [6.4, 6.6, "ual/Idle"], "wren": [-6.8, 7.0, "cheer"], "rowan": [7.4, 8.2, "ual/Idle"],
	"vesper": [3.9, 5.2, "ual/Idle"], "pippa": [1.0, 7.9, "ual/Dance"], "tobin": [-0.9, 7.4, "ual/Idle"], "nettie": [-7.8, 9.0, "clap"]}
const NIGHTS := 3                # one night in so many they are over the island
const HUSH := 14.0
const LOOK := 25

var main: Node
var player: CharacterBody3D
var build: Node
var scene: Cutscene
var pages: CanvasLayer
var flock: StarFlock
var _stone: StaticBody3D
var _asker: FarPlace             # to put a question, and nothing else
var _lamps: Array = []           # [lantern, whose, which bone]
var _lights: MultiMeshInstance3D
var _was_kind := ""
var _busy := false
var _look := 0.0
var _star: MeshInstance3D
var _dome: MultiMeshInstance3D


static func open() -> bool:
	return Quests.is_active("orin_song") or Quests.is_completed("orin_song")


static func have() -> Array:
	return LongWords.VERSES.filter(func(v: Dictionary) -> bool: return StoryState.has_flag("verse:" + v.at))


static func whole() -> bool:
	return have().size() == LongWords.VERSES.size()


## Whether this one has a verse that she hasn't heard, and she's asking.
static func wanted_by(who: String) -> bool:
	return Quests.is_active("orin_song") and not _of(who).is_empty() and not StoryState.has_flag("verse:" + _of(who).at)


static func _of(who: String) -> Dictionary:
	for v: Dictionary in LongWords.VERSES:
		if v.who == who and who != "":
			return v
	return {}


static func lines(who: String) -> Array:
	return _of(who).told


static func page() -> Array:
	var out := []
	for v: Dictionary in LongWords.VERSES:
		out.append("\n".join(v.lines) if StoryState.has_flag("verse:" + v.at) else "(%s)" % v.where)
	return [LongWords.TITLE, "\n\n".join(out)]


## She has been told it. Returns what to do once they part.
func learned(who: String) -> Callable:
	StoryState.set_flag("verse:" + _of(who).at)
	Sound.play("page_found", -6.0)
	if whole():
		StoryState.set_flag("song_whole")
	return func():
		pages.open(page())
		if whole():
			build.say(LongWords.ALL_OF_IT)


func _ready() -> void:
	_stone = StaticBody3D.new()
	_stone.collision_layer = 0
	_stone.collision_mask = 0
	_stone.set_meta("story", "long_song")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.0, 1.4, 1.0)
	shape.position.y = 0.6
	_stone.add_child(shape)
	add_child(_stone)
	_stone.position = spot() + Vector3(-2.6, 0, -0.4)
	var plinth := Palette.cyl(0.30, 0.42, 0.9, Color("b8aec8"), Vector3(0, 0.40, 0))
	_stone.add_child(plinth)
	var lamp := GateProps.lantern()
	lamp.position.y = 1.28
	_stone.add_child(lamp)
	_stone.visible = false
	_asker = FarPlace.new()
	_asker.id = "nowhere"
	_asker.player = player
	add_child(_asker)
	_asker.set_physics_process(false)
	FarPlace.all.erase(_asker)


func spot() -> Vector3:
	return SPOT


func hint() -> String:
	if _busy:
		return ""
	if StoryState.has_flag("long_song"):
		return "E  The long song"
	if not whole():
		return LongWords.NOT_YET.short
	return "E  Sing it" if _night() and _clear() else LongWords.NOT_YET.clear if _night() else LongWords.NOT_YET.dark


static func _night() -> bool:
	return Town.hour() >= 20.0 or Town.hour() < 4.0


static func _clear() -> bool:
	return Weather.amount("rain") < 0.2 and Weather.amount("mist") < 0.5


func use() -> void:
	if _busy or scene.playing():
		return
	if StoryState.has_flag("long_song"):
		pages.open(page())
	elif whole() and _night() and _clear():
		_sing()


# ---- the night of it ----

func _play(shots: Array, c: Vector3, acts := {}, words := "", then := Callable()) -> void:
	var out := []
	for i in shots.size():
		var s: Array = shots[i]
		var shot := {"from": c + s[0], "to": c + s[1], "look": c + s[2], "look_to": c + s[3], "time": s[4], "fov": s[5], "text": StoryState.address(s[6])}
		if acts.has(i):
			shot.at = acts[i][0]
			shot.act = acts[i][1]
		out.append(shot)
	scene.environment = null
	scene.kept = words
	scene.play(out)
	if then.is_valid():
		scene.ended.connect(then, CONNECT_ONE_SHOT)


func _sing() -> void:
	_busy = true
	_was_kind = Weather.debug_kind
	Weather.debug_kind = "clear"
	if Town.hour() >= 20.0:
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 21.6 * 60.0)
	player.set_flying(false)
	player.stand_up()
	player.global_position = spot() + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player._model.rotation.y = PI
	player._yaw.rotation.y = PI
	Music.moment("", 34.0)
	_stars_out()
	_play(LongWords.ALONE, spot(), {
		0: [2.0, _tune.bind(0.55)],
		2: [0.5, func(): Sound.play("breath", -16.0, 0.8)],
	}, "", func():
		flock = StarFlock.new()
		add_child(flock)
		flock.middle = spot() + Vector3(0, 9, 34)
		flock.wide = 30.0
		flock.hatch()
		flock.visible = false
		_asker.ask(LongWords.AGAIN, func(_i: int): _once_again()))


## More stars than there are as a rule, and every one of them awake.
func _stars_out() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in mm.instance_count:
		var up := rng.randf_range(0.03, 1.0)
		var a := rng.randf() * TAU
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up)) * 900.0))
		mm.set_instance_custom_data(i, Color(rng.randf(), pow(rng.randf(), 4.0), rng.randf(), 0))
	_dome = MultiMeshInstance3D.new()
	_dome.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = StarFlock.DOME
	_dome.material_override = mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.position = spot()
	add_child(_dome)
	create_tween().tween_method(func(k: float): mat.set_shader_parameter("show", k), 0.0, 1.0, 4.0)


## A few notes of it, thin.
func _tune(loud: float) -> void:
	var notes := [0, 3, 5, 7, 5, 3, 0, -2, 0, 3, 5, 10, 7]
	for i in notes.size():
		get_tree().create_timer(i * 0.62).timeout.connect(func(): Sound.play("note", linear_to_db(loud) - 9.0, pow(2.0, (notes[i] - 5) / 12.0)))


func _once_again() -> void:
	_gather()
	_play(LongWords.JOINED, spot(), {0: [4.6, func():
		_light_up(1)
		Sound.play("lamp", -10.0, 0.6)]}, "", _in_town)


## Everybody who sings, on the plaza, with something lit.
func _gather() -> void:
	var keeper := _npc("elowen")
	keeper.smile_for(spot() + Vector3(-4.4, 0, -0.3), Vector3(0.1, 0, 1.0), "ual/Idle")
	keeper.speaking = true
	for id: String in FOLK:
		var npc: Node3D = _npc(id)
		if npc == null:
			continue
		var at: Array = FOLK[id]
		var p := Town.PLAZA + Vector3(at[0], 0, at[1])
		npc.smile_for(p, Vector3(at[0] * 0.06, 0, 1.0), at[2])
		npc.speaking = true
		var body: Array = npc.find_children("*", "Skeleton3D", true, false)
		if body.is_empty():
			continue
		var lamp := GateProps.lantern()
		if _lamps.size() % 3 != 0:
			lamp.get_child(-1).queue_free()       # a light for every third is plenty
		add_child(lamp)
		_lamps.append([lamp, body[0], body[0].find_bone("LeftHand")])


func _npc(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


## Lights in the town, as they're seen from up here.
func _light_up(many: int) -> void:
	if _lights == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = SpellLight._star_of(1.5)
		mm.instance_count = 90
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 90:
			var p := Vector2.from_angle(rng.randf() * TAU) * (sqrt(rng.randf()) * 62.0 if i > 0 else 0.0)
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (rng.randf_range(0.6, 1.2) if i > 0 else 2.2)), Town.PLAZA + Vector3(p.x, 9.0 + rng.randf_range(0, 7), p.y + 6.0)))
		_lights = MultiMeshInstance3D.new()
		_lights.multimesh = mm
		_lights.material_override = SpellLight.paint(Color("ffcf80"))
		_lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_lights)
	_lights.multimesh.visible_instance_count = many


func _in_town() -> void:
	Music.moment("long_song", 170.0)
	_lights.visible = false
	_play(LongWords.TOWN, Town.PLAZA, {
		0: [0.8, func(): Sound.voice("bramble", "hm")],
		1: [0.4, func(): Sound.play("cheer", -24.0)],
		3: [1.6, func():
			Sound.play("great_bell", -13.0, 1.0)
			get_tree().create_timer(4.4).timeout.connect(func(): Sound.play("great_bell", -19.0, 1.25))],
	}, "Nobody left over to listen", _hers)


func _hers() -> void:
	_lights.visible = true
	_light_up(90)
	var c := spot()
	var ride: DragonRide = build.dragon
	ride.vanish()
	ride.follow([c + Vector3(52, -34, 6), c + Vector3(38, -14, 26), c + Vector3(8, -1, 27), c + Vector3(-24, 9, 26), c + Vector3(-50, 20, 0), c + Vector3(-20, 34, -50), c + Vector3(40, 30, -34), c + Vector3(62, 18, 20), c + Vector3(10, 8, 60), c + Vector3(-60, 12, 50), c + Vector3(-90, 30, -20)], 58.0)
	_star = MeshInstance3D.new()
	_star.mesh = SpellLight._star_of(1.6)
	_star.material_override = SpellLight.paint(Color("fff2cc"))
	add_child(_star)
	_star.global_position = c + Vector3(-22, 62, 60)
	flock.visible = true
	flock.here = 0.0
	flock.rain(c + Vector3(-10, 66, 70), 120.0)
	_play(LongWords.HERS, c, {
		0: [0.8, func(): Sound.play("dragon", -5.0, 0.85)],
		1: [2.4, func():
			Sound.play("tender", -5.0, 0.7)
			var tw := _star.create_tween().set_parallel()
			tw.tween_property(_star, "global_position", c + Vector3(26, 34, 52), 6.4).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_star, "scale", Vector3.ONE * 2.2, 6.4)],
		2: [0.0, func():
			_star.visible = false
			flock.pour(1.0, 5.0)
			Sound.play("swell", -4.0)],
	}, "", _oh)


func _oh() -> void:
	_lights.visible = false
	_play(LongWords.OH, Town.PLAZA, {}, "", _wings)


func _wings() -> void:
	_lights.visible = true
	var c := spot()
	_play(LongWords.WINGS, c, {
		0: [0.0, func():
			create_tween().tween_property(flock, "here", 1.0, 4.0).set_trans(Tween.TRANS_SINE)
			for i in 4:
				get_tree().create_timer(1.0 + i * 1.7).timeout.connect(func(): Sound.play("chirp", -12.0, randf_range(0.6, 0.9)))],
		1: [0.0, func():
			player._model.rotation.y = -PI / 2.0
			flock.visit(c + Vector3(3.7, 0.52, -0.1), PI / 2.0, 2.2)
			get_tree().create_timer(4.0).timeout.connect(func():
				Sound.play("chirp", -7.0, 0.7)
				player.grace("giggle"))],
		2: [0.5, func(): _tune(0.35)],
	}, "The night that they came down", _afterwards)


func _afterwards() -> void:
	StoryState.set_flag("long_song")
	StoryState.set_flag("spell:lullaby")
	for ware: String in ["look:%d" % LOOK, "wear:skirt:fall", "wear:back:fall"]:
		Shops.owned[ware] = true
	for lamp: Array in _lamps:
		lamp[0].queue_free()
	_lamps.clear()
	for id: String in FOLK.keys() + ["elowen"]:
		var npc := _npc(id)
		if npc:
			npc.speaking = false
			npc.unpose()
	Weather.debug_kind = _was_kind
	flock.away()
	flock.pour(0.25, 20.0)
	_star.queue_free()
	_dome.queue_free()
	_lights.queue_free()
	_lights = null
	build.dragon.vanish()
	player.wear(Wardrobe.ready_made(LOOK))
	build.say(LongWords.DONE)
	_busy = false
	get_tree().create_timer(60.0).timeout.connect(func():
		if flock:
			flock.pour(0.0, 20.0))


# ---- and ever after ----

static func they_fly() -> bool:
	return StoryState.has_flag("long_song") and (Town.hour() >= 20.5 or Town.hour() < 4.0) and (Town.day() - (1 if Town.hour() < 4.0 else 0)) % NIGHTS == 0 and _clear()


func _process(delta: float) -> void:
	for lamp: Array in _lamps:
		lamp[0].global_position = (lamp[1].global_transform * lamp[1].get_bone_global_pose(lamp[2])).origin - Vector3(0, 0.04, 0)
	_look -= delta
	if _look > 0.0:
		return
	_look = 1.0
	var there := open() and (whole() or StoryState.has_flag("long_song"))
	_stone.visible = there
	_stone.collision_layer = 2 if there else 0
	if _busy:
		return
	var up: bool = they_fly() and main.playing
	if up and flock == null:
		flock = StarFlock.new()
		add_child(flock)
		flock.hatch()
	if flock == null:
		return
	if up:
		flock.visible = player.global_position.y < 300.0
		flock.wide = 85.0
		flock.middle = Vector3(-14, 50, -80)
		flock.here = move_toward(flock.here, 1.0, 0.1)
	elif flock.visible:
		flock.here = move_toward(flock.here, 0.0, 0.1)
		if flock.here <= 0.0:
			flock.visible = false


## The spell of Lullaby: whatever can hear her breathes out.
func hush() -> void:
	var p := player.global_position
	_tune(0.5)
	_ring(p)
	var calmed := 0
	for one: Crustling in build.hollow.find_children("*", "Crustling", true, false):
		if one.cross() and one.global_position.distance_to(p) < HUSH:
			one.soften()
			calmed += 1
	if FarPlace.at(p) == null and not Deep.under and p.y < 300.0:
		for id: String in Gloomlings.everyone():
			if id in [Gloomlings.BIG, Gloomlings.TIDE] or Gloomlings.is_friend(id):
				continue
			if Gloomlings.spots()[id][0].distance_to(p) < HUSH:
				Gloomlings.soothe(id)
				calmed += 1
	var i := 0
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.visible and npc.global_position.distance_to(p) < HUSH * 0.7:
			get_tree().create_timer(2.0 + i * 0.7).timeout.connect(npc.tell.bind(LongWords.YAWNS[i % LongWords.YAWNS.size()], 3.4, p))
			i += 1
	var ride: DragonRide = build.dragon
	if ride.state == "down" and ride.where().distance_to(p) < 40.0:
		var tw := ride.create_tween()
		tw.tween_property(ride.figure, "sleepy", 1.0, 3.0)
		tw.parallel().tween_property(ride.figure, "low", 1.0, 4.0)
		build.say("She knows this one. She's asleep before the second line")
	elif calmed == 0:
		build.say(LongWords.HUSHED[randi() % LongWords.HUSHED.size()])


func _ring(p: Vector3) -> void:
	for k in 3:
		var it := MeshInstance3D.new()
		it.mesh = TorusMesh.new()
		it.mesh.inner_radius = 0.97
		it.mesh.outer_radius = 1.0
		it.mesh.rings = 64
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = [Color("9fb4ff"), Color("ffc4e0"), Color("fff0c8")][k] * 0.7
		it.material_override = mat
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(it)
		it.global_position = p + Vector3(0, 0.5 + k * 0.25, 0)
		it.scale = Vector3.ONE * 0.3
		var tw := it.create_tween()
		tw.tween_interval(k * 0.8)
		tw.tween_property(it, "scale", Vector3(HUSH, 0.6, HUSH), 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(mat, "albedo_color", Color.BLACK, 4.0)
		tw.tween_callback(it.queue_free)
