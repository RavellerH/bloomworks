class_name NestProps
extends Node3D
## Chapter Eight on the smallest sky island: Moira's little camp, her letter under a teacup, the egg
## she has kept company for eleven years, and Moira herself, who comes back with the water.

signal said(text: String)

const NPC := preload("res://scripts/town/npc.gd")
const EGG := Vector3(-3.0, 0, -3.4)
const TENT := Vector3(-5.6, 0, 2.4)
const CRATE := Vector3(-1.9, 0, 3.6)
const FIRE := Vector3(-3.4, 0, 0.9)
const WOOD := Color("8a5a3c")
const BEAT := 0.55                     # seconds between knocks
const THINK := 1.3                     # quiet that long, and the witch has finished knocking

var hatchling: Hatchling
var moira: CharacterBody3D
var _egg: Node3D
var _half: Node3D                      # the top of the shell, for the hatching
var _cracks: Node3D
var _heart: OmniLight3D
var _letter: Node3D
var _letter_body: StaticBody3D
var _nest_body: StaticBody3D
var _egg_body: StaticBody3D
var _blanket: Node3D
var _coals: Node3D
var _shell: ShaderMaterial
var _ring: MeshInstance3D              # round the nest, while there's something to do at it
var _wanted := 0.0
var _wobble := 0.0
var _clock := 0.0                      # how far into its knocking the egg is
var _knocked := 0
var _quiet := -1.0                     # seconds since the witch last knocked, -1 when she hasn't
var _where := ""                       # where Moira is: "", "isle", "hatching" or "town"


var _cloud: MultiMeshInstance3D
var _smelt := false


func _ready() -> void:
	var isle: Dictionary = SkyIslands.LIST.sky_west
	position = Vector3(isle.center.x, 0, isle.center.y)
	_camp()
	_build_egg()
	moira = NPC.new()
	moira.id = "moira"
	add_child(moira)
	hatchling = Hatchling.new()
	add_child(hatchling)
	Chapter.changed.connect(_refresh)
	Chapter.knocked.connect(func():
		_quiet = 0.0
		_wobble = 0.35
		_say("knock"))
	_refresh()


func _refresh() -> void:
	if _where in ["isle", "hatching"] and StoryState.has_flag("chapter_8"):
		_where = "hatching"   # the scene shows the rest, and calls settle() at its end
		return
	var step: String = Chapter.current().get("done", "")
	_letter.visible = not StoryState.has_flag("letter_found")
	_letter_body.collision_layer = 2 if step == "letter_found" else 0
	_nest_body.collision_layer = 2 if step == "nest_laid" else 0
	_egg_body.collision_layer = 2 if step == "egg_answered" else 0
	_blanket.visible = StoryState.has_flag("nest_laid")
	_coals.visible = _blanket.visible
	var out := StoryState.has_flag("chapter_8")
	hatchling.visible = out
	_half.visible = not out
	_cracks.visible = false
	_heart.visible = not out
	_place_moira()


## Moira is nowhere until the egg has been answered, then here, and in town once it has hatched.
func _place_moira() -> void:
	var now := "town" if StoryState.has_flag("chapter_8") else ("isle" if StoryState.has_flag("egg_answered") else "")
	moira.visible = now != ""
	moira.process_mode = Node.PROCESS_MODE_INHERIT if now != "" else Node.PROCESS_MODE_DISABLED
	moira.collision_layer = NPC.NPC_LAYER if now != "" else 0
	if now != _where:
		_where = now
		if now != "":
			moira.unpose()


func at(p: Vector3) -> Vector3:
	var x := position.x + p.x
	var z := position.z + p.z
	return Vector3(x, SkyIslands.top(x, z) + p.y, z)


func _group(p: Vector3, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = at(p) - position
	g.rotation.y = yaw
	add_child(g)
	return g


func _ball(parent: Node3D, radius: float, color: Color, p: Vector3, squash := Vector3.ONE, glow := false) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 22
	mesh.rings = 11
	ball.mesh = mesh
	ball.material_override = Palette.toon(color, 1.0, glow)
	ball.position = p
	ball.scale = squash
	parent.add_child(ball)
	return ball


func _solid(size: Vector3, p: Vector3, story := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2 if story != "" else 1
	body.collision_mask = 0
	body.set_meta("story" if story != "" else "piece_key", story if story != "" else "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at(p) - position
	body.add_child(shape)
	add_child(body)
	return body


func _model(model: String, p: Vector3, yaw := 0.0) -> Node3D:
	var node := _group(p, yaw)
	node.add_child(ShopInteriors.furnish((load("res://assets/sites/%s.glb" % model) as PackedScene).instantiate(), Transform3D(), 1, true))
	return node


func _shine(parent: Node3D, color: Color, energy: float, reach: float, p: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = p
	parent.add_child(light)


func _camp() -> void:
	var tent := _model("camp_tent", TENT, 1.15)
	_shine(tent, Color("ffd08a"), 0.8, 3.2, Vector3(0, 1.3, 0.45))
	_solid(Vector3(2.2, 1.8, 2.6), TENT + Vector3(0, 0.9, 0))
	# A crate for a table: her cup, her books, and the letter.
	var crate := _model("camp_table", CRATE, 0.3)
	_letter = Node3D.new()
	_letter.position = Vector3(-0.04, 0.618, 0.10)
	_letter.rotation.y = 0.2
	crate.add_child(_letter)
	_letter.add_child(Palette.box(Vector3(0.34, 0.012, 0.24), Color("fff2cf"), Vector3.ZERO, true))
	_letter.add_child(Palette.cyl(0.035, 0.035, 0.02, Color("c0405a"), Vector3(0, 0.01, 0)))
	_shine(_letter, Color("ffe0a0"), 0.9, 3.0, Vector3(0, 0.6, 0))
	_solid(Vector3(0.95, 0.6, 0.65), CRATE + Vector3(0, 0.3, 0))
	_letter_body = _solid(Vector3(1.4, 1.2, 1.1), CRATE + Vector3(0, 0.7, 0), "letter")
	# The kettle on its small fire, and one bucket to sit on. Only ever one.
	_shine(_model("camp_fire", FIRE, 0.6), Color("ffb066"), 1.2, 5.5, Vector3(0, 0.5, 0))
	_model("camp_wood", Vector3(-4.7, 0, -0.35), 0.5)
	_model("camp_stool", Vector3(-1.9, 0, -1.4))
	_model("camp_line", Vector3(-6.3, 0, -1.5), 1.05)


func _build_egg() -> void:
	var nest := _group(EGG)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 120:   # twigs wound round and round, over and under one another
		var up := rng.randf()
		var ring := 0.86 + 0.24 * sin(up * PI * 0.8) + rng.randf_range(-0.05, 0.05)
		var a := rng.randf() * TAU
		var turn := rng.randf_range(0.6, 1.25) * (1.0 if k % 3 else -1.0)
		var fat := rng.randf_range(0.012, 0.030)
		var bark := WOOD.darkened(0.25).lerp(Color("c9a27a"), rng.randf())
		var rings := []
		for i in 6:
			var t := i / 5.0
			var b := a + turn * (t - 0.5)
			var out := ring + sin(t * TAU + k) * 0.045 + 0.10 * absf(t - 0.5) * (1.0 if k % 4 == 0 else 0.0)
			rings.append([Vector3(cos(b) * out, 0.05 + up * 0.36 + sin(t * 5.0 + k * 1.7) * 0.035, sin(b) * out), fat * (1.0 - 0.65 * t), fat * (1.0 - 0.65 * t), bark.lightened(0.10), bark.darkened(0.25)])
		Loft.skin(st, rings, 6, true, 0.0, 2)
	for k in 90:   # and dry grass laid flat for a floor
		var a := rng.randf() * TAU
		var mid := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 0.78
		var way := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.14, 0.26)
		var straw := Color("d9bf8a").lerp(Color("b98f5c"), rng.randf())
		Loft.skin(st, [[mid - way + Vector3(0, 0.03, 0), 0.010, 0.008, straw, straw.darkened(0.3)], [mid + Vector3(0, 0.07 + 0.03 * rng.randf(), 0), 0.013, 0.009, straw, straw.darkened(0.3)], [mid + way + Vector3(0, 0.03, 0), 0.005, 0.005, straw, straw.darkened(0.3)]], 3, false, 0.0, 2)
	for k in 150:   # moss in the gaps, and down for a floor
		var a := rng.randf() * TAU
		var low := k % 3 == 0
		var far := sqrt(rng.randf()) * 0.80 if low else rng.randf_range(0.90, 1.20)
		var root := Vector3(cos(a) * far, 0.05 if low else rng.randf_range(0.03, 0.34) * (1.25 - (far - 0.9) * 2.0), sin(a) * far)
		var green := Color("d9cbb0").darkened(rng.randf() * 0.15) if low else Color("8fae62").lerp(Color("5f7f46"), rng.randf())
		for n in 5:
			var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.35, 1.0), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.07, 0.13)
			Loft.skin(st, [[root, 0.022, 0.022, green.darkened(0.25), green.darkened(0.35)], [root + way * 0.6, 0.017, 0.017, green, green.darkened(0.2)], [root + way + Vector3(0, -0.02, 0), 0.002, 0.002, green.lightened(0.15), green]], 3, false, 0.0, 1)
	nest.add_child(_drawn(st, Palette.vertex_paint()))
	_blanket = Node3D.new()
	nest.add_child(_blanket)
	_blanket.add_child(_quilt())
	_coals = Node3D.new()
	nest.add_child(_coals)
	var ember := ShaderMaterial.new()
	ember.shader = load("res://scripts/story/ember.gdshader")
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var coal := _ball(_coals, 0.10 + 0.02 * (k % 3), Color.WHITE, Vector3(cos(a) * 0.99, 0.40, sin(a) * 0.99), Vector3(1.15, 0.72, 0.9))
		coal.rotation = Vector3(k * 0.7, k * 1.9, k * 0.4)
		coal.mesh.radial_segments = 9
		coal.mesh.rings = 4
		coal.material_override = ember
	_egg = Node3D.new()
	_egg.position.y = 0.16
	nest.add_child(_egg)
	_half = Node3D.new()
	_egg.add_child(_half)
	_shell = ShaderMaterial.new()
	_shell.shader = load("res://scripts/story/egg_shell.gdshader")
	_half.add_child(_ovoid())
	_cracks = Node3D.new()
	_egg.add_child(_cracks)
	var line := SurfaceTool.new()
	line.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pale := Color("fff6c8")
	var bends := []
	for k in 23:   # one crack right round, that never runs straight, and little ones off it
		bends.append(_on_shell(TAU * k / 22.0, 0.92 + (0.0 if k % 22 == 0 else (0.075 if k % 2 else -0.075) * rng.randf_range(0.5, 1.2))))
	for k in 22:
		Loft.skin(line, [[bends[k], 0.012, 0.012, pale, pale], [bends[k + 1], 0.012, 0.012, pale, pale]], 5, false)
		if k % 3 == 0:
			var a := TAU * k / 22.0
			var up := 1.0 if k % 2 else -1.0
			Loft.skin(line, [[bends[k], 0.010, 0.010, pale, pale], [_on_shell(a + 0.10, 0.92 + up * 0.17), 0.007, 0.007, pale, pale], [_on_shell(a + 0.03, 0.92 + up * 0.28), 0.002, 0.002, pale, pale]], 5, false)
	_cracks.add_child(_drawn(line, Palette.toon(pale, 1.0, true)))
	_heart = OmniLight3D.new()
	_heart.light_color = Color("ffe6b0")
	_heart.omni_range = 5.0
	_heart.position.y = 1.0
	_egg.add_child(_heart)
	_nest_body = _solid(Vector3(2.6, 1.8, 2.6), EGG + Vector3(0, 0.9, 0), "nest")
	_egg_body = _solid(Vector3(1.9, 2.0, 1.9), EGG + Vector3(0, 1.0, 0), "egg")
	_solid(Vector3(1.5, 1.4, 1.5), EGG + Vector3(0, 0.7, 0))
	_ring = Arcane.seal(Color("ffd79a"))
	var lie := Plane(at(EGG + Vector3(0, 0, -1.6)), at(EGG + Vector3(1.6, 0, 1.2)), at(EGG + Vector3(-1.6, 0, 1.2))).normal
	lie *= signf(lie.y)
	_ring.basis = Basis(Quaternion(Vector3.UP, lie)).scaled(Vector3.ONE * 1.75)
	_ring.position.y = 0.09
	nest.add_child(_ring)


func _drawn(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = Palette.with_lods(st.commit())
	it.material_override = mat
	return it


## The shell's outline, from its foot (0) to its top (PI): how far out, and how high.
func _outline(t: float) -> Vector2:
	return Vector2(0.625 * sin(t) * (1.0 + 0.11 * cos(t)), 0.74 - 0.80 * cos(t))


## A point on the shell, by the way it faces and its height.
func _on_shell(a: float, high: float) -> Vector3:
	var out := _outline(acos(clampf((0.74 - high) / 0.80, -1.0, 1.0))).x + 0.002
	return Vector3(cos(a) * out, high, sin(a) * out)


func _ovoid() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for k in 40:
			for q: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1)]:
				var t := PI * q.x / 28.0
				var a := TAU * q.y / 40.0
				var here := _outline(t)
				var slope := _outline(minf(t + 0.02, PI)) - _outline(maxf(t - 0.02, 0.0))
				st.set_normal(Vector3(cos(a) * slope.y, -slope.x, sin(a) * slope.y).normalized())
				st.add_vertex(Vector3(cos(a) * here.x, here.y, sin(a) * here.x))
	return _drawn(st, _shell)


## Moira's quilt, tucked round: rose and cream squares, puffed between their seams, in soft folds.
func _quilt() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var about := 112
	var over := 30
	var where := func(k: int, i: int) -> Vector3:
		var a := TAU * k / about
		var t := i / float(over)
		var puff := 0.030 * sqrt(absf(sin(k * PI / 7.0) * sin(i * PI / 6.0)))
		var fold := 0.035 * sin(a * 5.0 + 0.7) + 0.022 * sin(a * 11.0)
		var turn := lerpf(-0.35, PI + 0.55, t)
		var fat := 0.165 + puff + fold * sin(t * PI)
		var ring := 0.735 + 0.02 * sin(a * 3.0)
		return Vector3(cos(a) * (ring - cos(turn) * fat), 0.30 + sin(turn) * fat * 1.05, sin(a) * (ring - cos(turn) * fat))
	for k in about:
		for i in over:
			var c := Color("f7b6cc") if (k / 7 + i / 6) % 2 else Color("fff0ee")
			for q: Vector2i in [Vector2i(k, i), Vector2i(k, i + 1), Vector2i(k + 1, i), Vector2i(k + 1, i), Vector2i(k, i + 1), Vector2i(k + 1, i + 1)]:
				var n: Vector3 = (where.call(q.x + 1, q.y) - where.call(q.x - 1, q.y)).cross(where.call(q.x, q.y + 1) - where.call(q.x, q.y - 1))
				st.set_normal(n.normalized())
				st.set_color(c.darkened(0.22) if q.x % 7 == 0 or q.y % 6 == 0 else c)
				st.add_vertex(where.call(q.x, q.y))
	return _drawn(st, Palette.vertex_paint())


## A word that hops off the shell.
func _say(word: String) -> void:
	var tap := Label3D.new()
	tap.text = word
	tap.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tap.font = UiKit.heading_font()
	tap.font_size = 72
	tap.outline_size = 14
	tap.pixel_size = 0.0062
	tap.modulate = UiKit.INK
	tap.outline_modulate = UiKit.CREAM
	tap.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS   # kept sharp by the depth of field
	tap.position = at(EGG) - position + Vector3(randf_range(-0.45, 0.45), 1.95, 0)
	add_child(tap)
	var tw := create_tween().set_parallel()
	tw.tween_property(tap, "position:y", tap.position.y + 0.7, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(tap, "pixel_size", 0.0001, 0.2).set_delay(0.7)
	tw.chain().tween_callback(tap.queue_free)


## Until the Gate pours, there's a cloud on this island that never goes anywhere, and nobody who flies by finds
## anything in it. The pictures that a scene shows from far off are another matter.
func _keep_cloud() -> void:
	var main := get_parent()
	var near: bool = main.player.global_position.distance_to(position + Vector3(0, SkyIslands.LIST.sky_west.y, 0)) < 160.0
	var on: bool = near and not StoryState.has_flag("chapter_7") and not (main._scene and main._scene.playing())
	if on == (_cloud != null):
		if on and not _smelt and main.player.global_position.distance_to(at(EGG)) < 14.0:
			_smelt = true
			said.emit("Every other cloud up here blows away. This one doesn't. It smells, very faintly, of tea")
		return
	for node in get_children():
		if node is Node3D and node != moira and node != hatchling:
			node.visible = not on
			if node is StaticBody3D and on:
				node.set_meta("layer", node.collision_layer)
				node.collision_layer = 0
			elif node is StaticBody3D and node.has_meta("layer"):
				node.collision_layer = node.get_meta("layer")
	if not on:
		_cloud.queue_free()
		_cloud = null
		_refresh()
		return
	_cloud = MultiMeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.material = Mist.tint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 26
	for i in 26:
		var a := i * 2.4
		var r := 1.3 * sqrt(i)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(9.0 + i % 4, 4.6 + i % 3, 1.0)), at(Vector3(cos(a) * r, 0.3 + (i % 5) * 0.75, sin(a) * r)) - position))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.37, 1.0), 0.9, 1, 0))
	_cloud.multimesh = mm
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cloud)


func _process(delta: float) -> void:
	_keep_cloud()
	var t := Time.get_ticks_msec() * 0.001
	_wobble = move_toward(_wobble, 0.0, delta * 0.9)
	_egg.rotation = Vector3(sin(t * 31.0) * _wobble * 0.22, 0, cos(t * 27.0) * _wobble * 0.3)
	_heart.light_energy = 0.7 + 0.3 * sin(t * 1.7) + _wobble * 3.0
	_shell.set_shader_parameter("warm", _heart.light_energy * 0.6)
	var step: String = Chapter.current().get("done", "")
	_wanted = move_toward(_wanted, 1.0 if step in ["nest_laid", "egg_answered"] else 0.0, delta * 0.7)
	_ring.visible = _wanted > 0.0
	if _ring.visible:
		Arcane._say(_ring, _wanted, _wanted * (0.62 + 0.18 * sin(t * 1.7)), _wobble * 0.5, t * 0.25)
	if step != "egg_answered":
		return
	if _quiet >= 0.0:   # the witch's turn
		_quiet += delta
		if _quiet > THINK:
			_quiet = -1.0
			_clock = -1.6
			_knocked = 0
			said.emit("The egg gives a pleased little hop" if Chapter.answer() else "The egg waits, politely, and tries again")
		return
	var player: Node3D = get_parent().player
	if player.global_position.distance_to(at(EGG)) > 9.0:
		_clock = -0.6
		_knocked = 0
		return
	_clock += delta
	var count: int = Chapter.KNOCKS[Chapter.knock_round]
	if _knocked < count and _clock > _knocked * BEAT:
		_knocked += 1
		_wobble = 0.5
		_say("tap")
	elif _clock > count * BEAT + 3.6:
		_clock = 0.0
		_knocked = 0


## The hatching, in the scene: cracks first, then the top of the shell goes up and she is there.
func crack() -> void:
	_cracks.visible = true
	_wobble = 1.6


func hatch() -> void:
	hatchling.held = true
	hatchling.visible = true
	hatchling.flying = false
	hatchling.scale = Vector3.ONE * 0.9
	hatchling.global_position = at(EGG) + Vector3(0, 0.45, 0)
	hatchling.face(Vector3(0.8, 0, 1.0))
	_cracks.visible = false
	_wobble = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_half, "position", Vector3(-0.5, 1.6, -1.2), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_half, "scale", Vector3.ONE * 0.001, 0.9)
	tw.chain().tween_callback(func():
		_half.visible = false
		_half.position = Vector3.ZERO
		_half.scale = Vector3.ONE)


var _flight: Tween


## Sends her from the island to her mother.
func fly_home(seconds: float) -> void:
	hatchling.held = true
	hatchling.flying = true
	hatchling.scale = Vector3.ONE * 1.5
	var a := at(EGG) + Vector3(0, 2.0, 0)
	var head := Frostpeak.dragon_head
	var b := head * Vector3(0.0, 0.75, 3.3)
	var top := (a + b) / 2.0 + Vector3(0, 34.0, 60.0)
	_flight = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_flight.tween_method(func(u: float):
		var here := a.lerp(top, u).lerp(top.lerp(b, u), u)
		var way := (top - a).lerp(b - top, u)
		hatchling.global_position = here + Vector3(0, sin(u * 40.0) * 0.4, 0)
		hatchling.face(way), 0.0, 1.0, seconds)


## Beside her mother's nose, looking up at her.
func at_home() -> void:
	if _flight:
		_flight.kill()
	hatchling.held = true
	hatchling.flying = false
	hatchling.scale = Vector3.ONE * 1.5
	var head := Frostpeak.dragon_head
	var spot := head * Vector3(0.0, 0.60, 3.25)       # on her nose, between her eyes
	hatchling.global_position = spot
	hatchling.face((head.origin - spot).slide(Vector3.UP))


func settle() -> void:
	hatchling.held = false
	_where = ""
	_refresh()
