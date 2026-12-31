class_name ShrineProps
extends Node3D
## Chapter Five at the red gate in the Verdant Bamboo: three bamboo cups on a stone table, to be
## poured from one to another until two hold the same, and behind the gate the altar with the
## last page.

const UNIT := 0.19                    # height of one measure of water
const CUPS := [Vector3(-1.45, 0, 0), Vector3(0.1, 0, 0), Vector3(1.4, 0, 0)]
const WIDE := [0.40, 0.36, 0.32]
const STONE := Color("9a96a4")
const BAMBOO := Color("a9c46c")
const WATER := Color("7fd6ea")
const LIT := Color("ffd98a")
const TABLE := Vector3(0, 0, -3.0)
const TOP := 0.82
const ALTAR := Vector3(0, 0, 5.6)

var _cups: Array[Node3D] = []
var _water: Array[MeshInstance3D] = []
var _signs: Array[Label3D] = []
var _level: Array[float] = [0.0, 0.0, 0.0]    # what each cup shows, easing to what it holds
var _page: Node3D
var _page_body: StaticBody3D
var _cakes: Node3D
var _glow: OmniLight3D


func _ready() -> void:
	var s: Array = Island.PEAK_SITES.bamboo
	position = Vector3(s[0].x, s[2], s[0].y)
	rotation.y = 0.7
	_path()
	_table()
	for i in 3:
		_cup(i)
		_level[i] = Chapter.cups[i]
	_altar()
	for x: float in [-2.6, 2.6]:
		_lantern(Vector3(x, 0, -5.6))
		_lantern(Vector3(x, 0, 4.0))
	Chapter.changed.connect(_refresh)
	Chapter.touched.connect(func(object: String, right: bool, others: Array):
		if object.begins_with("cup"):
			var i := object.get_slice(":", 1).to_int()
			for k in 3:
				LightThread.run(self, _cups[others[0]].global_position + Vector3(0, 0.9, 0), _cups[i].global_position + Vector3(0, 0.75, 0), WATER, 0.5, 0.5, 0.06, k * 0.14)
			if right and i < 2:
				LightThread.run(self, _cups[i].global_position + Vector3(0, 0.9, 0), global_transform * (ALTAR + Vector3(0, 1.4, 0)), LIT, 1.0, 1.4, 0.07, 0.5))
	_refresh()


func _refresh() -> void:
	var shared := StoryState.has_flag("water_shared")
	_page.visible = shared and not StoryState.has_flag("page_5")
	_page_body.collision_layer = 2 if _page.visible else 0
	_cakes.visible = StoryState.has_flag("cakes_made")
	_glow.visible = shared
	for sign in _signs:
		sign.visible = StoryState.has_flag("cakes_made") and not shared


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_page.position.y = 1.75 + sin(t * 1.6) * 0.08
	_page.rotation.y = t * 0.7
	for i in 3:
		_level[i] = move_toward(_level[i], Chapter.cups[i], delta * 5.0)
		var water := _water[i]
		water.visible = _level[i] > 0.02
		water.scale.y = maxf(_level[i], 0.02)
		water.position.y = 0.06 + _level[i] * UNIT / 2.0
		var up := 0.38 if Chapter.lifted == i else 0.0
		_cups[i].position.y = lerpf(_cups[i].position.y, TOP + up, 1.0 - exp(-9.0 * delta))
		_cups[i].rotation.z = lerpf(_cups[i].rotation.z, 0.16 * sin(t * 2.2) if up > 0.0 else 0.0, 1.0 - exp(-9.0 * delta))
		_signs[i].text = "%d of %d" % [Chapter.cups[i], Chapter.CUP_SIZES[i]]


func _solid(size: Vector3, at: Vector3, story: String, layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("story" if story != "" else "piece_key", story if story != "" else "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body


func _path() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 9:
		var big := rng.randf_range(0.56, 0.72)
		var slab := TownStone.slab(big, 0.085, STONE.lightened(rng.randf() * 0.12), 11, 0.10, i)
		TownStone.put(self, slab, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1, 1, rng.randf_range(0.75, 1.0))), Vector3(sin(i * 1.7) * 0.35 + (1.9 if i in [3, 4] else 0.0), 0.0, -9.4 + i * 1.55)))


func _table() -> void:
	var parts := []
	for k in 3:                                       # a thick slab in three lengths, on two piles of rough blocks
		CottageKit._put(parts, Vector3([1.32, 1.62, 1.34][k], 0.2, 1.3 - 0.04 * (k % 2)), STONE.lightened([0.05, 0.0, 0.08][k]), TABLE + Vector3([-1.48, 0.0, 1.49][k], TOP - 0.1, 0))
	for x: float in [-1.45, 1.45]:
		for row in 2:
			for k in 2:
				var wide := 0.55 if k == row else 0.39
				CottageKit._put(parts, Vector3(0.68 - 0.05 * row, 0.35, wide), STONE.darkened(0.08 + 0.05 * ((row + k) % 3)), TABLE + Vector3(x, 0.135 + row * 0.325, (-0.24 if k == 0 else 0.24) + (0.06 if k == row else 0.0)))
	CottageKit._join(self, parts)
	_solid(Vector3(4.3, TOP, 1.3), TABLE + Vector3(0, TOP / 2.0, 0), "")
	# A bamboo spout that keeps a small bowl brimming at the end of the table.
	var bowl := TABLE + Vector3(-3.1, 0, 0.1)
	TownStone.put(self, TownStone.turned([[0.40, -0.1], [0.44, 0.05], [0.58, 0.22], [0.66, 0.42], [0.65, 0.51], [0.58, 0.52], [0.52, 0.46], [0.0, 0.42]], STONE.darkened(0.08), 26), Transform3D(Basis(), bowl))
	add_child(Palette.cyl(0.53, 0.53, 0.02, WATER.darkened(0.45), bowl + Vector3(0, 0.45, 0)))
	var pool := Palette.cyl(0.53, 0.53, 0.004, WATER, bowl + Vector3(0, 0.50, 0))
	pool.material_override = ShaderMaterial.new()
	pool.material_override.shader = Shade.of(FishPond.WATER.replace("0.98, 1.08", "0.44, 0.53"))
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	add_child(Palette.cyl(0.07, 0.08, 1.5, BAMBOO, bowl + Vector3(-0.55, 0.75, 0.3)))
	var spout := Palette.cyl(0.06, 0.06, 1.0, BAMBOO.lightened(0.1), bowl + Vector3(-0.25, 1.2, 0.16))
	spout.rotation = Vector3(0.35, 0, -1.25)
	add_child(spout)
	add_child(Palette.cyl(0.02, 0.03, 0.62, Color("d9f6ff"), bowl + Vector3(0.18, 0.8, 0.02), true))


## A bamboo tube cut open along its front, so the water and the notches inside can be read.
func _cup(i: int) -> void:
	var cup := Node3D.new()
	cup.position = TABLE + CUPS[i] + Vector3(0, TOP, 0)
	add_child(cup)
	_cups.append(cup)
	var tall: float = Chapter.CUP_SIZES[i] * UNIT + 0.16
	var r: float = WIDE[i]
	cup.add_child(Palette.cyl(r + 0.05, r + 0.03, 0.06, BAMBOO.darkened(0.25), Vector3(0, 0.03, 0)))
	for k in 7:   # staves round the back and sides
		var a := lerpf(-0.25, PI + 0.25, k / 6.0)
		var stave := Palette.box(Vector3(r * 0.56, tall, 0.05), BAMBOO.lerp(Color("8fb052"), (k % 3) * 0.35), Vector3(cos(a) * (r + 0.02), tall / 2.0, sin(a) * (r + 0.02)))
		stave.rotation.y = PI / 2.0 - a
		cup.add_child(stave)
	for y: float in [0.1, tall - 0.03]:
		var band := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = r + 0.02
		ring.outer_radius = r + 0.085
		ring.rings = 18
		ring.ring_segments = 6
		band.mesh = ring
		band.material_override = Palette.toon(Color("c9834a"))
		band.position.y = y
		cup.add_child(band)
	for n in range(1, Chapter.CUP_SIZES[i] + 1):   # one notch a measure
		cup.add_child(Palette.box(Vector3(r * 0.5, 0.018, 0.03), Color("6b4a3a"), Vector3(r * 0.62, 0.06 + n * UNIT, -r * 0.72)))
	var water := Palette.cyl(r - 0.03, r - 0.03, UNIT, WATER, Vector3.ZERO, true)
	cup.add_child(water)
	_water.append(water)
	var sign := Label3D.new()
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font = UiKit.heading_font()
	sign.font_size = 60
	sign.outline_size = 9
	sign.pixel_size = 0.0052
	sign.modulate = UiKit.INK
	sign.outline_modulate = UiKit.CREAM
	sign.position.y = tall + 0.26
	sign.visibility_range_end = 14.0
	cup.add_child(sign)
	_signs.append(sign)
	_solid(Vector3(r * 2.0 + 0.45, tall + 0.6, 1.1), TABLE + CUPS[i] + Vector3(0, TOP + tall / 2.0 + 0.1, 0), "cup:%d" % i, 2)


func _altar() -> void:
	var parts := []
	for part: Array in [[Vector3(2.6, 0.3, 1.8), 0.15, 3], [Vector3(2.0, 0.3, 1.3), 0.45, 2], [Vector3(1.94, 0.3, 1.26), 0.75, 3], [Vector3(2.3, 0.14, 1.5), 0.97, 2]]:
		for k: int in part[2]:                          # each course of two or three stones
			var wide: float = part[0].x / part[2]
			CottageKit._put(parts, Vector3(wide - 0.015, part[0].y, part[0].z), STONE.darkened(0.04 * ((k + part[2]) % 3)), ALTAR + Vector3((k + 0.5) * wide - part[0].x / 2.0, part[1], 0))
	CottageKit._join(self, parts)
	_solid(Vector3(2.6, 1.04, 1.8), ALTAR + Vector3(0, 0.52, 0), "")
	_cakes = Node3D.new()
	_cakes.position = ALTAR + Vector3(-0.62, 1.04, -0.15)
	add_child(_cakes)
	_cakes.add_child(Palette.cyl(0.36, 0.28, 0.05, Color("f4efe6"), Vector3(0, 0.03, 0)))
	for k in 4:
		var a := TAU * k / 3.0
		var at := Vector3(cos(a) * 0.15, 0.1, sin(a) * 0.15) if k < 3 else Vector3(0, 0.2, 0)
		_cakes.add_child(Palette.cyl(0.12, 0.13, 0.1, Color("e6b36a"), at))
		_cakes.add_child(Palette.cyl(0.06, 0.06, 0.015, Color("ffb7d5"), at + Vector3(0, 0.055, 0)))
	_page = Node3D.new()
	_page.position = ALTAR + Vector3(0.1, 1.75, 0)
	add_child(_page)
	_page.add_child(Palette.box(Vector3(0.42, 0.56, 0.02), Color("fff0c8"), Vector3.ZERO, true))
	for k in 5:
		_page.add_child(Palette.box(Vector3(0.3 - (k % 2) * 0.06, 0.025, 0.03), Color("6b4a3a"), Vector3(0, 0.18 - k * 0.085, 0)))
	_page_body = _solid(Vector3(2.4, 2.2, 1.6), ALTAR + Vector3(0, 1.7, 0), "page5", 2)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffe0a0")
	_glow.light_energy = 1.6
	_glow.omni_range = 8.0
	_glow.position = ALTAR + Vector3(0, 2.2, -0.6)
	add_child(_glow)


func _lantern(at: Vector3) -> void:
	var l := Node3D.new()
	l.position = at
	add_child(l)
	TownStone.put(l, TownStone.turned([[0.40, -0.2], [0.40, 0.10], [0.34, 0.16], [0.24, 0.20]], STONE.darkened(0.12), 6), Transform3D())
	TownStone.put(l, TownStone.turned([[0.21, 0.18], [0.17, 0.26], [0.145, 0.55], [0.19, 0.60], [0.19, 0.66], [0.145, 0.71], [0.16, 0.94], [0.20, 0.98]], STONE, 18), Transform3D())
	TownStone.put(l, TownStone.turned([[0.20, 0.97], [0.36, 1.06], [0.37, 1.13], [0.0, 1.14]], STONE.darkened(0.08), 6), Transform3D())
	l.add_child(Palette.box(Vector3(0.36, 0.32, 0.36), Color("ffe2a0"), Vector3(0, 1.29, 0), true))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		l.add_child(Palette.box(Vector3(0.07, 0.34, 0.07), STONE, Vector3(cos(a) * 0.25, 1.29, sin(a) * 0.25)))
	TownStone.put(l, TownStone.turned([[0.30, 1.45], [0.56, 1.47], [0.58, 1.53], [0.34, 1.62], [0.16, 1.74], [0.11, 1.77]], STONE.darkened(0.15), 6), Transform3D())
	TownStone.put(l, TownStone.turned([[0.07, 1.75], [0.12, 1.82], [0.11, 1.89], [0.03, 1.97], [0.0, 1.99]], STONE, 14), Transform3D())
	_solid(Vector3(0.6, 1.8, 0.6), at + Vector3(0, 0.9, 0), "")
