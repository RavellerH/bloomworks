class_name StoryProps
extends Node3D
## The things the story is found in: Moira's room at the back of the Crescent Inn with its warm
## door and trunk, the three crystal stones at the Frostpeak springs with the page behind them, and
## the crystal that starts to grow by the old bones when the chapter ends.

const WOOD := Color("8a5a3c")
const DARK := Color("4a2f22")
const GOLD := Color("e8b84a")
const STONE := Color("b8aec8")
const FLOOR := 0.24         # top of a town building's floor

var _door: Node3D
var _door_shape: CollisionShape3D
var _door_glow: OmniLight3D
var _lid: Node3D
var _trunk_light: OmniLight3D
var _crystals: Array[MeshInstance3D] = []
var _slab: Node3D
var _page: Node3D
var _bloom: Node3D
var away := false                # she has gone flying
var _heart: MeshInstance3D       # the light under the old dragon's ribs
var _heart_light: OmniLight3D
var _eyes: Node3D
var _lids: Array[MeshInstance3D] = []
var _wakes := 0.0                # 0 asleep, 1 awake
var _hand: StaticBody3D
var _faces: Array[Node3D] = []   # one more ring of crystal for every chapter after the first


func _ready() -> void:
	_room()
	_springs()
	_growth()
	Chapter.changed.connect(_refresh)
	Chapter.touched.connect(func(object: String, right: bool, _others: Array):
		if right and object.begins_with("stone"):
			var i := object.get_slice(":", 1).to_int()
			LightThread.run(self, _crystals[i].global_position, _slab.global_position + Vector3(0, 0.55, 0), Chapter.STONE_COLORS[Chapter.stones[i]], 0.8, 1.1, 0.07)
			LightThread.run(self, _crystals[i].global_position, _crystals[i].global_position + Vector3(0, 16, 0), Chapter.STONE_COLORS[Chapter.stones[i]], 1.4, 0.0, 0.12))
	_refresh()


func _refresh() -> void:
	var open := StoryState.has_flag("room_open")
	_door_shape.disabled = open
	_door_glow.visible = not open
	_ease(_door, "rotation:y", -1.75 if open else 0.0, 1.2)
	var read := StoryState.has_flag("journal_found")
	_ease(_lid, "rotation:x", -1.9 if read else 0.0, 0.8)
	_trunk_light.visible = open and not read
	for i in 3:
		_crystals[i].material_override = Gem.paint(Chapter.STONE_COLORS[Chapter.stones[i]], 0.9)
	var solved := StoryState.has_flag("springs_solved")
	_ease(_slab, "position:x", 1.7 if solved else 0.0, 1.6)
	_page.visible = solved and not StoryState.has_flag("page_1")
	grow(StoryState.has_flag("chapter_1"), 0.0)
	for i in _faces.size():
		open_face(i, StoryState.has_flag("chapter_%d" % (i + 2)), 0.0)
	_hand.collision_layer = 2 if Chapter.current().get("object", "") == "heart" else 0
	wake(StoryState.has_flag("chapter_5"), 0.0)
	mend(StoryState.has_flag("chapter_7"), 0.0)


func _ease(node: Node3D, property: String, value: float, seconds: float) -> void:
	if not is_equal_approx(node.get_indexed(property), value):
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(node, property, value, seconds)


## The new crystal by the dragon's bones, grown at once or over some seconds.
func grow(on: bool, seconds: float) -> void:
	var size := Vector3.ONE * (1.0 if on else 0.001)
	if seconds > 0.0:
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_bloom, "scale", size, seconds)
	else:
		_bloom.scale = size
	_bloom.visible = on


## The faces that crystal opens at the end of Chapters Two to Five (0 to 3).
func open_face(i: int, on: bool, seconds: float) -> void:
	var face := _faces[i]
	face.visible = on
	face.scale = Vector3.ONE * (0.001 if on and seconds > 0.0 else 1.0)
	if on and seconds > 0.0:
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(face, "scale", Vector3.ONE, seconds)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_page.position.y = 1.25 + sin(t * 1.6) * 0.08
	_page.rotation.y = t * 0.7
	_door_glow.light_energy = 0.5 + 0.25 * sin(t * 1.9)
	# She breathes about eight times a minute.
	var breath := 0.5 + 0.5 * sin(t * 0.85)
	_heart.visible = _wakes > 0.01 and not away
	_heart.scale = Vector3.ONE * _wakes * (0.75 + 0.45 * breath)
	_heart_light.visible = _heart.visible
	_heart_light.light_energy = _wakes * (5.0 + 9.0 * breath)
	_eyes.visible = _wakes > 0.35
	var lids := smoothstep(0.35, 1.0, _wakes) * (0.15 if fmod(t, 9.0) < 0.22 else 1.0) * (0.0 if away else 1.0)
	for eye: Node3D in _eyes.get_children():
		DragonKit.look(eye.get_child(0), lids * 0.85)   # heavy-lidded, as someone who has just been asleep


func _group(at: Vector3, parent: Node3D, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _light(color: Color, energy: float, reach: float, at: Vector3, parent: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	parent.add_child(l)
	return l


func _solid(size: Vector3, at: Vector3, parent: Node3D, story := "") -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.set_meta("story" if story != "" else "piece_key", story if story != "" else "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	parent.add_child(body)
	return shape


## The west end of the inn's ground floor (x -32..-28, z -100..-92), walled off behind a warm door.
func _room() -> void:
	var r := _group(Vector3(-28.0, FLOOR, -96.0), self)
	var plaster := Color("fff4e0")
	for part: Array in [[Vector3(0.14, 2.72, 3.3), Vector3(0, 1.36, -2.25)], [Vector3(0.14, 2.72, 3.3), Vector3(0, 1.36, 2.25)], [Vector3(0.14, 0.62, 1.2), Vector3(0, 2.41, 0)]]:
		var wall := Palette.box(part[0], plaster, part[1])
		wall.material_override = Motifs.material("halftimber", plaster, Color("6b4a3a"), 3)
		r.add_child(wall)
		_solid(part[0], part[1], r)
		var tall: float = part[0].y     # the inn's side of it is papered like the rest of the inn
		var foot: float = part[1].y - tall / 2.0
		for strip: Array in [[0, maxf(foot, 0.98), foot + tall, 0.012], [1, foot, 0.98, 0.022]]:
			if strip[2] - strip[1] < 0.05:
				continue
			var paper := Palette.box(Vector3(strip[3], strip[2] - strip[1], part[0].z), plaster, Vector3(0.07 + strip[3] / 2.0, (strip[1] + strip[2]) / 2.0, part[1].z))
			paper.material_override = StructureView.surface(ShopInteriors.ROOMS.inn[strip[0]], "inn", Color.WHITE, 3)
			paper.layers = ShopInteriors.LAMPLIT
			r.add_child(paper)
	for z: float in [-2.25, 2.25]:
		r.add_child(Palette.box(Vector3(0.05, 0.08, 3.3), WOOD, Vector3(0.095, 0.98, z)))
	for z: float in [-0.62, 0.62]:
		r.add_child(Palette.box(Vector3(0.24, 2.1, 0.1), DARK, Vector3(0, 1.05, z)))
	_door = _group(Vector3(0, 0, -0.57), r)
	var leaf := Palette.box(Vector3(0.09, 2.05, 1.12), Color("5f7fae"), Vector3(0, 1.03, 0.57))
	leaf.material_override = Motifs.material("planks", Color("5f7fae"), Color("3a4f78"), 3)
	_door.add_child(leaf)
	_door.add_child(Palette.cyl(0.05, 0.05, 0.05, GOLD, Vector3(0.09, 1.0, 1.0)))
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		_door.add_child(Palette.box(Vector3(0.12, 0.1, 0.1), GOLD, Vector3(0, 1.55 + sin(a) * 0.14, 0.57 + cos(a) * 0.14), true))
	_door_shape = _solid(Vector3(0.12, 2.05, 1.12), Vector3(0, 1.03, 0), r)
	_door_glow = _light(Color("ffb060"), 0.6, 3.0, Vector3(0.6, 0.5, 0), r)
	_bed(_group(Vector3(-2.72, 0, -2.6), r))
	_trunk(_group(Vector3(-3.15, 0, 0.3), r, PI / 2.0))
	_desk(_group(Vector3(-2.6, 0, 3.25), r, PI))
	r.add_child(Palette.box(Vector3(2.0, 0.02, 2.4), Color("6f5fd0"), Vector3(-1.9, 0.02, 0.2)))
	r.add_child(Palette.box(Vector3(1.8, 0.025, 2.2), Color("8a7fd0"), Vector3(-1.9, 0.02, 0.2)))
	_light(Color("ffcf8a"), 1.1, 6.0, Vector3(-2.0, 2.2, 0), r)


func _bed(b: Node3D) -> void:
	b.add_child(Palette.box(Vector3(2.1, 0.35, 1.2), WOOD, Vector3(0, 0.22, 0)))
	b.add_child(Palette.box(Vector3(2.0, 0.2, 1.1), Color("fffaf0"), Vector3(0, 0.48, 0)))
	b.add_child(Palette.box(Vector3(1.4, 0.1, 1.16), Color("5f7fae"), Vector3(0.3, 0.58, 0)))
	b.add_child(Palette.box(Vector3(0.42, 0.14, 0.8), Color("fff4e0"), Vector3(-0.75, 0.64, 0)))
	b.add_child(Palette.box(Vector3(0.1, 1.0, 1.24), WOOD, Vector3(-1.05, 0.55, 0)))
	_solid(Vector3(2.1, 0.7, 1.2), Vector3(0, 0.35, 0), b)


func _trunk(t: Node3D) -> void:
	var base := Palette.box(Vector3(1.1, 0.5, 0.66), WOOD, Vector3(0, 0.25, 0))
	base.material_override = Motifs.material("planks", WOOD, DARK, 3)
	t.add_child(base)
	t.add_child(Palette.box(Vector3(0.96, 0.02, 0.54), Color("2e2438"), Vector3(0, 0.505, 0)))
	_lid = _group(Vector3(0, 0.5, -0.33), t)
	var top := Palette.box(Vector3(1.14, 0.18, 0.7), WOOD.lightened(0.08), Vector3(0, 0.09, 0.33))
	top.material_override = Motifs.material("planks", WOOD.lightened(0.08), DARK, 3)
	_lid.add_child(top)
	for x: float in [-0.4, 0.4]:
		t.add_child(Palette.box(Vector3(0.08, 0.52, 0.69), GOLD, Vector3(x, 0.25, 0)))
		_lid.add_child(Palette.box(Vector3(0.08, 0.2, 0.73), GOLD, Vector3(x, 0.09, 0.33)))
	_lid.add_child(Palette.box(Vector3(0.16, 0.16, 0.05), GOLD, Vector3(0, 0.02, 0.69)))
	_trunk_light = _light(Color("ffd27a"), 1.3, 3.0, Vector3(0, 0.9, 0.3), t)
	_solid(Vector3(1.2, 0.8, 0.8), Vector3(0, 0.4, 0), t, "trunk")


func _desk(d: Node3D) -> void:
	d.add_child(Palette.box(Vector3(1.5, 0.07, 0.7), WOOD, Vector3(0, 0.78, 0)))
	for x: float in [-0.66, 0.66]:
		d.add_child(Palette.box(Vector3(0.09, 0.76, 0.6), DARK, Vector3(x, 0.38, 0)))
	for k in 4:
		var book := Palette.box(Vector3(0.36, 0.06, 0.26), [Color("a8324a"), Color("1f6f78"), Color("6f5fd0"), Color("d98a3a")][k], Vector3(-0.45, 0.845 + k * 0.062, 0))
		book.rotation.y = k * 0.3
		d.add_child(book)
	d.add_child(Palette.cyl(0.04, 0.045, 0.16, Color("fffaf0"), Vector3(0.5, 0.9, 0.05)))
	d.add_child(Flame.lit(0.12, 0.06, Vector3(0.5, 0.97, 0.05), Color("ffa040"), Color("fff0b8")))
	d.add_child(Palette.box(Vector3(0.34, 0.01, 0.42), Color("f3e3bd"), Vector3(0.08, 0.82, 0.04)))
	# A star chart above the desk, one star rubbed out.
	d.add_child(Palette.box(Vector3(1.3, 0.8, 0.04), GOLD, Vector3(0, 1.75, -0.36)))
	d.add_child(Palette.box(Vector3(1.2, 0.7, 0.045), Color("232b5c"), Vector3(0, 1.75, -0.3525)))
	for k in 9:
		if k == 5:
			d.add_child(Palette.cyl(0.05, 0.05, 0.01, Color("4a5080"), Vector3(0.2, 1.86, -0.32)))
			continue
		var at := Vector3(-0.5 + k * 0.125, 1.75 + sin(k * 2.4) * 0.25, -0.325)
		d.add_child(Palette.box(Vector3(0.035, 0.035, 0.02), Color("ffe9a0"), at, true))
	_solid(Vector3(1.5, 0.85, 0.7), Vector3(0, 0.42, 0), d)


## Three stones south of the stream, each carved with its hour, and a slab with the page beneath.
func _springs() -> void:
	var s: Array = Island.PEAK_SITES.springs
	var site := _group(Vector3(s[0].x, s[2], s[0].y), self)
	for i in 3:
		var p := _group(Vector3(3.6 - i * 3.6, 0, 7.0 + (1.0 if i == 1 else 0.0)), site)
		var dye := Color("b9b3c4").darkened(0.04 * i)
		TownStone.put(p, TownStone.turned([[0.66, -0.3], [0.66, 0.10], [0.58, 0.16], [0.50, 0.20]], dye.darkened(0.08), 8), Transform3D())
		TownStone.put(p, TownStone.turned([[0.50, 0.18], [0.50, 0.92], [0.44, 0.98]], dye, 8), Transform3D(Basis(Vector3.UP, 0.0)))
		TownStone.put(p, TownStone.turned([[0.44, 0.96], [0.58, 1.04], [0.58, 1.14], [0.52, 1.20], [0.24, 1.21], [0.0, 1.14]], dye.lightened(0.06), 8), Transform3D())
		var gem := Gem.shard(0.5, 0.9, Color.WHITE, i)
		gem.position = Vector3(0, 1.62, 0)
		p.add_child(gem)
		_crystals.append(gem)
		_carving(i, _group(Vector3(0, 0.66, -0.52), p, PI))
		_solid(Vector3(1.1, 2.1, 1.1), Vector3(0, 1.05, 0), p, "stone:%d" % i)
	var plinth := _group(Vector3(0, 0, 10.2), site)
	TownStone.put(plinth, TownStone.slab(1.22, 0.16, Color("aea7ba"), 14, 0.06, 5), Transform3D())
	TownStone.put(plinth, TownStone.slab(1.02, 0.36, Color("b9b3c4"), 12, 0.03, 8), Transform3D())
	plinth.add_child(Palette.cyl(0.62, 0.62, 0.02, Color("2e2438"), Vector3(0, 0.355, 0)))
	_slab = _group(Vector3.ZERO, plinth)
	TownStone.put(_slab, TownStone.turned([[0.76, 0.365], [0.82, 0.39], [0.82, 0.49], [0.77, 0.52], [0.0, 0.52]], Color("c5bfcd"), 32), Transform3D())
	_slab.add_child(Palette.box(Vector3(0.5, 0.04, 0.12), GOLD, Vector3(0, 0.53, 0), true))
	_slab.add_child(Palette.box(Vector3(0.12, 0.04, 0.5), GOLD, Vector3(0, 0.53, 0), true))
	_page = _group(Vector3(0, 1.25, 0), plinth)
	_page.add_child(Palette.box(Vector3(0.42, 0.56, 0.02), Color("fff0c8"), Vector3.ZERO, true))
	for k in 5:
		_page.add_child(Palette.box(Vector3(0.3 - (k % 2) * 0.06, 0.025, 0.03), Color("6b4a3a"), Vector3(0, 0.18 - k * 0.085, 0)))
	_light(Color("ffe0a0"), 1.4, 5.0, Vector3.ZERO, _page)
	_solid(Vector3(1.6, 2.0, 1.6), Vector3(0, 1.0, 0), plinth, "page")


## Dawn: half a sun on a line. Noon: a full sun. Night: a crescent.
func _carving(kind: int, at: Node3D) -> void:
	var ink := Color("5a4a6a")
	var disc := Palette.cyl(0.13, 0.13, 0.05, ink, Vector3.ZERO)
	disc.rotation.x = PI / 2.0
	at.add_child(disc)
	if kind == 2:
		var bite := Palette.cyl(0.12, 0.12, 0.06, STONE, Vector3(0.07, 0.03, 0.01))
		bite.rotation.x = PI / 2.0
		at.add_child(bite)
		return
	for k in 8:
		var a := TAU * k / 8.0
		if kind == 0 and sin(a) < -0.1:
			continue
		var ray := Palette.box(Vector3(0.1, 0.03, 0.05), ink, Vector3(cos(a) * 0.22, sin(a) * 0.22, 0))
		ray.rotation.z = a
		at.add_child(ray)
	if kind == 0:
		at.add_child(Palette.box(Vector3(0.5, 0.16, 0.07), STONE, Vector3(0, -0.08, 0.01)))
		at.add_child(Palette.box(Vector3(0.5, 0.03, 0.08), ink, Vector3(0, 0, 0.01)))


func _growth() -> void:
	var s: Array = Island.PEAK_SITES.dragon
	_bloom = _group(Vector3(s[0].x + 2.0, s[2], s[0].y + 8.5), self)
	for k in 7:
		var tall := 3.6 if k == 0 else 1.2 + (k % 3) * 0.6
		var gem := Gem.shard(1.0 if k == 0 else 0.58, tall, Color("9fe7ff") if k % 2 == 0 else Color("c9a6ff"), k)
		var a := TAU * k / 6.0
		var out := 0.0 if k == 0 else 0.8
		gem.position = Vector3(cos(a) * out, tall * 0.45, sin(a) * out)
		gem.rotation = Vector3(sin(a) * 0.35, a, -cos(a) * 0.35) if k > 0 else Vector3.ZERO
		_bloom.add_child(gem)
	_light(Color("a8d8ff"), 3.0, 14.0, Vector3(0, 2.5, 0), _bloom)
	_add_face(9, 1.2, 4.2, 0.35, [Color("ffe3a0"), Color("9fe7ff"), Color("ffc4dc")])
	_add_face(14, 2.3, 3.4, 0.62, [Color("b9f2c4"), Color("ffe3a0"), Color("9fe7ff")])
	_add_face(11, 0.7, 7.4, 0.16, [Color("9fc4ff"), Color("e6f0ff"), Color("c9a6ff")])
	_add_face(18, 3.4, 2.6, 0.75, [Color("ffd98a"), Color("fff0c8"), Color("ffc4dc")])
	_hand = StaticBody3D.new()   # only the pointing ray meets it
	_hand.collision_layer = 2
	_hand.collision_mask = 0
	_hand.set_meta("story", "heart")
	var reach := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 3.6
	reach.shape = ball
	_hand.position = _bloom.position + Vector3(0, 1.6, 0)
	_hand.add_child(reach)
	add_child(_hand)
	_dragon_wakes()


## A heart of light under the ribs and gold in the empty eyes, for when she wakes.
func _dragon_wakes() -> void:
	_heart = MeshInstance3D.new()
	var glow := SphereMesh.new()
	glow.radius = 3.4
	glow.height = 6.8
	glow.radial_segments = 20
	glow.rings = 10
	_heart.mesh = glow
	_heart.material_override = Palette.toon(Color("ffd98a"), 1.0, true)
	_heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heart.position = Frostpeak.dragon_chest
	add_child(_heart)
	_heart_light = _light(Color("ffcf8a"), 0.0, 75.0, Frostpeak.dragon_chest, self)
	_eyes = Node3D.new()
	_eyes.transform = Frostpeak.dragon_head
	add_child(_eyes)
	for s: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(s * 0.90, 0.80, 1.00)
		_eyes.add_child(eye)
		eye.add_child(DragonKit.socket(0.36, Vector3(s * 0.84, 0.02, 0.54), Color("f0b04a"), DragonBody.SIDE, DragonBody.pearl(), 0.55, 0.72))
		_lids.append_array(eye.get_child(0).get_children())


## Her own body, closing round the bones from tail to nose.
func mend(on: bool, seconds: float) -> void:
	for lid in _lids:
		lid.material_override = DragonBody.pearl() if on else Palette.toon(Frostpeak.BONE)
	for lamp: OmniLight3D in _bloom.find_children("*", "OmniLight3D", true, false) + _faces.map(func(f): return f.get_child(0)):
		lamp.light_energy = 0.6 if on else 2.2
	if seconds > 0.0:
		Frostpeak.dragon_body.fill = 0.0
		create_tween().tween_property(Frostpeak.dragon_body, "fill", 1.0, seconds)
	else:
		Frostpeak.dragon_body.fill = 1.0 if on else 0.0


## Three hundred years of snow comes off her back.
func shed() -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2(0.5, 0.5)
	var white := StandardMaterial3D.new()
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	white.albedo_texture = soft
	white.albedo_color = Color(0.96, 0.98, 1.0, 0.8)
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = white
	for place: Array in [[Frostpeak.dragon_chest + Vector3(0, 12, 0), 26.0], [Frostpeak.before_her(1.4, 0.0, 1.2), 22.0]]:
		var snow := CPUParticles3D.new()
		snow.mesh = flake
		snow.amount = 260
		snow.lifetime = 5.0
		snow.one_shot = true
		snow.explosiveness = 0.35
		snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		snow.emission_box_extents = Vector3(place[1], 3.0, place[1])
		snow.direction = Vector3.DOWN
		snow.initial_velocity_min = 1.0
		snow.initial_velocity_max = 5.0
		snow.gravity = Vector3(0, -5.0, 0)
		snow.scale_amount_min = 0.5
		snow.scale_amount_max = 2.4
		add_child(snow)
		snow.global_position = place[0]
		snow.emitting = true
		snow.finished.connect(snow.queue_free)


func wake(on: bool, seconds: float) -> void:
	Frostpeak.dragon_stone.veil(not on, seconds)
	if seconds > 0.0:
		_wakes = 0.0
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "_wakes", 1.0 if on else 0.0, seconds)
	else:
		_wakes = 1.0 if on else 0.0


## A ring of six-sided crystals leaning outward round the first one.
func _add_face(count: int, ring: float, height: float, lean: float, tints: Array) -> void:
	var faces := _group(_bloom.position, self)
	_faces.append(faces)
	_light(tints[0], 2.2, 17.0, Vector3(0, 3.0, 0), faces)
	for k in count:
		var tall := maxf(height - k * 0.2, 0.6)
		var a := TAU * k / count + ring
		var out := Vector3(cos(a), 0, sin(a))
		var gem := _group(out * ring - Vector3(0, 0.2, 0), faces)
		gem.basis = Basis(Vector3.UP.cross(out), lean + 0.12 * (k % 3))
		var stone := Gem.shard(0.72 - 0.10 * (k % 3), tall, tints[k % tints.size()], k)
		stone.position.y = tall * 0.5
		stone.rotation.y = k * 1.9
		gem.add_child(stone)
