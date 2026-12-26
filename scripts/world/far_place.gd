class_name FarPlace
extends Node3D
## Somewhere that can only be got to by magic: a country with a sky of its own, high above everything,
## made the first time the witch sets foot in it. What each one is like is in its own script; this is what
## they have in common: coming and going, the sky the camera wears there, things to touch, a question
## asked, a scene played, and the marks that are kept.
##
## What is touched is tagged "<id>|<what>" (build_system.gd asks hint() and use()).

signal said(text: String)

static var all: Array[FarPlace] = []

var id := ""
var title := ""
var middle := Vector3.ZERO        # where in the world it lies
var wide := 200.0                 # how far out it goes
var low := -40.0
var high := 200.0
var sight := 420.0                # how far one sees there
var flies := false                # whether the broom will go there

var main: Node
var player: CharacterBody3D
var build: Node
var scene: Cutscene
var dialogue: CanvasLayer
var pages: CanvasLayer
var world: Environment
var made := false
var going := false
var busy := false                 # something is happening that isn't to be interrupted
var _far := 4000.0
var _choice: Control
var _answers: Array = []
var _then := Callable()
var _song: AudioStreamPlayer
var _outside: Array[Node] = []    # what it keeps out in the ordinary world
var _veil: CanvasLayer


## The place a point lies in, or null.
static func at(p: Vector3) -> FarPlace:
	if p.y < 400.0:
		return null
	for place in all:
		if place.within(p):
			return place
	return null


func within(p: Vector3) -> bool:
	var d := p - middle
	return absf(d.x) < wide and absf(d.z) < wide and d.y > low and d.y < high


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


## Puts something of its own out in the ordinary world, where she'll find it.
func beside(thing: Node) -> void:
	_outside.append(thing)
	get_parent().add_child.call_deferred(thing)


## Another game is being opened: everything goes, and she isn't in the middle of anything.
func forget() -> void:
	if made and visible:
		wear(false)
	if _veil or _choice:
		player.controls_locked = false
	if _veil:
		_veil.queue_free()
	for thing in _outside:
		if is_instance_valid(thing):
			thing.queue_free()


# ---- what each place says for itself ----

## Makes everything that stands there. Children are placed from the middle of it.
func _build() -> void:
	pass


## How high one stands over a point, from the middle of the place.
func floor_at(_x: float, _z: float) -> float:
	return 0.0


## What the card in the corner says, and where the lamps lead (from the middle), or INF.
func clue() -> String:
	return ""


func target() -> Vector3:
	return Vector3.INF


func hint(_tag: String) -> String:
	return ""


func use(_tag: String) -> void:
	pass


## Every physics tick that she is there.
func mind(_delta: float) -> void:
	pass


## She is in it again, or just now: things as they were left.
func came() -> void:
	pass


func left() -> void:
	pass


func song() -> String:
	return "elder"


func underfoot(_p: Vector3) -> String:
	return "grass"


## Where she comes in, and which way she looks; and where she finds herself on going home.
func doorstep() -> Array:
	return [Vector3.ZERO, 0.0]


func way_home() -> Array:
	return [Vector3(0, 1, 6), 0.0]


# ---- marks ----

func has(what: String) -> bool:
	return StoryState.has_flag(id + ":" + what)


func mark(what: String) -> void:
	StoryState.set_flag(id + ":" + what)


# ---- in and out ----

func raise() -> void:
	if made:
		return
	made = true
	_far = player.camera.far
	position = middle
	_build()
	Solid.each(self, floor_at)


## Goes there, through a moment of `colour`.
func enter(colour := Color(0.97, 0.95, 0.98)) -> void:
	if going or scene.playing():
		return
	Sound.play("whoosh", -9.0)
	veil(func():
		raise()
		var step := doorstep()
		put(step[0], step[1])
		wear(true)
		came(), colour)


func leave(colour := Color(0.97, 0.95, 0.98)) -> void:
	if going or scene.playing():
		return
	Sound.play("whoosh", -9.0)
	veil(func():
		wear(false)
		left()
		var home := way_home()
		player.set_flying(false)
		player.hold(null)
		player.stand_up()
		player.global_position = home[0]
		player.velocity = Vector3.ZERO
		player._model.rotation.y = home[1]
		player._yaw.rotation.y = home[1], colour)


func veil(then: Callable, colour := Color(0.97, 0.95, 0.98)) -> void:
	going = true
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var shade := ColorRect.new()
	shade.color = Color(colour, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	get_parent().add_child(layer)
	_veil = layer
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 1.0, 0.8)
	tw.tween_callback(func():
		player.controls_locked = false
		then.call())
	tw.tween_interval(0.6)
	tw.tween_property(shade, "color:a", 0.0, 1.5)
	tw.tween_callback(func():
		layer.queue_free()
		_veil = null
		going = false)


## The camera looks through this sky, and only while she is here.
func wear(on: bool) -> void:
	if on:
		Taste.adopt(world)
	player.camera.environment = world if on else null
	player.camera.far = sight if on else _far
	player.camera.attributes.dof_blur_far_enabled = not on and Graphics.detail().blur
	visible = on
	scene.environment = world if on else null
	scene.far = sight if on else 3000.0
	main.get_node("BuildMenu")._hotbar.visible = not on
	for talk in main.get_children():
		if talk is TalkCamera:
			talk.environment = world if on else null


func put(where: Vector3, yaw: float) -> void:
	player.set_flying(false)
	player.stand_up()
	player.global_position = middle + where
	player.velocity = Vector3.ZERO
	player._model.rotation.y = yaw
	player._yaw.rotation.y = yaw


## Where she is, from the middle of it.
func here() -> Vector3:
	return player.global_position - middle


func _physics_process(delta: float) -> void:
	if not within(player.global_position):
		if made and visible and not going:
			wear(false)
			left()
		return
	if not made:        # a game that was saved here
		raise()
		visible = false
	if not visible:
		wear(true)
		came()
	if player.flying and not flies:
		player.set_flying(false)
		said.emit("The broom would rather not, in here")
	mind(delta)


# ---- things to touch ----

func touch(tag: String, size: Vector3, where: Vector3, on: Node3D = self) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("far", id + "|" + tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = where
	on.add_child(body)
	return body


func untouch(tag: String) -> void:
	for body in find_children("*", "StaticBody3D", true, false):
		if str(body.get_meta("far", "")) == id + "|" + tag:
			body.queue_free()


## Something solid that isn't seen.
func solid(shape: Shape3D, where: Vector3, turn := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = where
	body.rotation = turn
	add_child(body)
	return body


## One of the models, stood here.
func stand(path: String, where: Vector3, yaw := 0.0, big := 1.0, solid_too := false, on: Node3D = self) -> Node3D:
	var node: Node3D = DecorView.model(path.get_file()) if path.begins_with("furniture/") else (load("res://assets/%s.glb" % path) as PackedScene).instantiate()
	node.position = where
	node.rotation.y = yaw
	node.scale = Vector3.ONE * big
	for mi: MeshInstance3D in node.find_children("Paint", "MeshInstance3D"):
		mi.material_override = Palette.paint_of(mi.mesh)
	on.add_child(node)
	if solid_too:
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mi.create_convex_collision()
	return node


func person(who: String, where: Vector3, yaw: float) -> SchoolPerson:
	var one := SchoolPerson.new()
	one.id = who
	one.tag = "far"
	one.position = where
	add_child(one)
	one.set_meta("far", id + "|person:" + who)
	one.look(yaw)
	return one


func townsperson(who: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == who:
			return npc
	return null


# ---- scenes, and a question ----

## Shots of [from, to, look, look to, seconds, lens, words], all from `c` (from the middle of the place).
## acts: number of the shot -> [when, what].
func play(shots: Array, c: Vector3, acts := {}, words := "", then := Callable()) -> void:
	busy = true
	var out := []
	var o := middle + c
	for i in shots.size():
		var s: Array = shots[i]
		var shot := {"from": o + s[0], "to": o + s[1], "look": o + s[2], "look_to": o + s[3], "time": s[4], "fov": s[5], "text": StoryState.address(s[6])}
		if acts.has(i):
			shot.at = acts[i][0]
			shot.act = acts[i][1]
		out.append(shot)
	scene.environment = world
	scene.kept = words
	_name_them(false)
	scene.play(out)
	scene.ended.connect(func():
		_name_them(true)
		busy = false
		if then.is_valid():
			then.call(), CONNECT_ONE_SHOT)


## The dragon flies along a line (from the middle), and the camera with her.
func _along(points: Array, shots: Array, acts := {}, words := "", then := Callable()) -> void:
	var ride: DragonRide = build.dragon
	var total := 0.0
	for s: Array in shots:
		total += s[2]
	var curve := Curve3D.new()
	for i in points.size():
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (a - b) / 6.0, (b - a) / 6.0)
	var long := curve.get_baked_length()
	var out := []
	var t := 0.0
	for s: Array in shots:
		var a := curve.sample_baked(t / total * long, true)
		var b := curve.sample_baked((t + s[2]) / total * long, true)
		out.append([a + s[0], b + s[1], a, b, s[2], s[3], s[4]])
		t += s[2]
	ride.follow(points.map(func(p: Vector3) -> Vector3: return middle + p), total)
	play(out, Vector3.ZERO, acts, words, func():
		ride.move(ride.where(), ride.mount.yaw)
		ride.mount.speed = 20.0
		if then.is_valid():
			then.call())


## Nobody's name hangs over them in a scene.
func _name_them(on: bool) -> void:
	for one in find_children("*", "StaticBody3D", true, false):
		if one is SchoolPerson:
			one._label.modulate.a = float(on)
			one._label.outline_modulate.a = float(on)


## options: what she can say. `then` is called with the number of it.
func ask(options: Array, then: Callable) -> void:
	player.controls_locked = true
	_then = then
	_answers = options
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.60
	box.anchor_bottom = 0.60
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(box)
	for i in options.size():
		var tag := PanelContainer.new()
		var s := UiKit.panel(8.0, 14)
		s.content_margin_left = 14
		s.content_margin_right = 20
		tag.add_theme_stylebox_override("panel", s)
		tag.add_child(UiKit.key_row([[str(i + 1), StoryState.address(options[i])]], 18))
		box.add_child(tag)
	_choice = box


func asking() -> bool:
	return _choice != null


func _input(event: InputEvent) -> void:
	if _choice == null or not event is InputEventKey or not event.pressed or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	for i in _answers.size():
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			_choice.get_parent().queue_free()
			_choice = null
			player.controls_locked = false
			Sound.play("tap", -8.0)
			_then.call(i)
			return


# ---- light and air ----

func sky(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(code)
	world = Environment.new()
	world.background_mode = Environment.BG_SKY
	world.sky = Sky.new()
	world.sky.sky_material = mat
	world.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	world.sky.radiance_size = Sky.RADIANCE_SIZE_256
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.glow_enabled = true
	world.glow_intensity = 0.35
	world.glow_bloom = 0.04
	return mat


func sun(colour: Color, energy: float, turn: Vector3, shadows := false) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.rotation = turn
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	light.shadow_enabled = shadows
	light.directional_shadow_max_distance = 70.0
	add_child(light)
	return light


## Two seamless clouds of noise in one picture, for skies and water.
static func drift(size := 256) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.011
	noise.fractal_octaves = 4
	var a := noise.get_seamless_image(size, size)
	noise.seed = 7
	var b := noise.get_seamless_image(size, size)
	var both := Image.create(size, size, true, Image.FORMAT_RG8)
	for y in size:
		for x in size:
			both.set_pixel(x, y, Color(a.get_pixel(x, y).r, b.get_pixel(x, y).r, 0))
	both.generate_mipmaps()
	return ImageTexture.create_from_image(both)


## Many of one thing: transforms and colours, drawn at once.
func many(mesh: Mesh, items: Array, mat: Material, shadows := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mesh.get_aabb().end.y > 3.0:
		mmi.add_to_group("trunks")
		mmi.set_meta("kind", "tree")
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


## Many of one thing, in squares, so that what's behind her isn't drawn.
func _patches(mesh: Mesh, items: Array, mat: Material, side: float, until := 0.0, shadows := false, from := 0.0) -> void:
	var squares := {}
	for one: Array in items:
		var o: Vector3 = one[0].origin
		squares.get_or_add(Vector2i(floori(o.x / side), floori(o.z / side)), []).append(one)
	for key: Vector2i in squares:
		var c := Vector3((key.x + 0.5) * side, squares[key][0][0].origin.y, (key.y + 0.5) * side)
		var mmi := many(mesh, squares[key].map(func(one: Array) -> Array: return [Transform3D(one[0].basis, one[0].origin - c), one[1]]), mat, shadows)
		mmi.position = c
		if until > 0.0:
			mmi.visibility_range_end = until
		if from > 0.0:
			mmi.visibility_range_begin = from


## A burst of petals or stars round a place (from the middle).
func burst(where: Vector3, colours: Array, many_: int, size := 0.14, up := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.amount = many_
	p.lifetime = 4.5
	p.one_shot = true
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6 + many_ * 0.01
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0 * up
	p.initial_velocity_max = 3.6 * up
	p.gravity = Vector3(0.1, -0.8, 0)
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var leaf := QuadMesh.new()
	leaf.size = Vector2(size, size * 1.2)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.albedo_texture = Mirrormere._petal()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	leaf.material = paint
	p.mesh = leaf
	var tints := Gradient.new()
	tints.colors = PackedColorArray(colours)
	var at_ := PackedFloat32Array()
	for i in colours.size():
		at_.append(float(i) / maxf(colours.size() - 1, 1))
	tints.offsets = at_
	p.color_initial_ramp = tints
	add_child(p)
	p.position = where
	p.emitting = true
	get_tree().create_timer(5.5).timeout.connect(p.queue_free)
