class_name Evermere
extends FarPlace
## The night school. It stands on a black sea under the northern lights, with the stars for a roof, and has
## been kept ready for three hundred years by a headmistress one can see through. What the air remembers can
## be asked for (Echo); in the end the witch brings the dark in with her (Nightfall), and there is a ball.
## The words are in EverWords, the shaders in EverLight, the stone is cut by Masonry.

const DECK := 1.2                 # how high the school stands out of the water
## Where things are, from the middle of the great hall.
const SPOTS := {"hall": Vector3(0, DECK, 13), "library": Vector3(-34, DECK, 2), "looms": Vector3(34, DECK, 2), "beds": Vector3(-20, DECK, -31), "jetty": Vector3(0, 0.5, 47)}
const DOOR := Vector3(0, 0.6, 74)
const DANCE := Vector3(0, DECK, -46)
const CHARTS := Vector3(23, DECK, -31)
const LIBRARY := Vector3(-34, DECK, 0)
const LOOMS := Vector3(34, DECK, 0)
const BEDS := Vector3(-20, DECK, -31)
const STEPS := ["hall", "library", "looms", "beds", "jetty"]
const WARP := {"moon_silk": 3, "cloud_thread": 6}
const DARK_LOOK := 23
const PALE := Color("a9b2d8")
const DEEP := Color("5a6098")
const FLAG := Color("7e88bc")
const TINTS := [Color("b4dcff"), Color("d6c4ff"), Color("bff5dc"), Color("ffd0e4"), Color("fff0c8")]

var _noise: Texture2D
var _sky: ShaderMaterial
var _water: ShaderMaterial
var _stone: ShaderMaterial
var _panes: ShaderMaterial
var _floor: ShaderMaterial
var _much := 0.55                 # how bright the lights in the sky are
var _head: SchoolPerson
var _small := 0
var _marks := {}                  # place -> the shimmer that says there's something to ask for
var _books: Array = []            # [node, which line, home]
var _said_lines := 0
var _threads: Array = []          # [node, caught]
var _cloth: MeshInstance3D
var _candles: Array = []          # [light, lit]
var _roof: Node3D
var _bell: StaticBody3D
var _dancers: Array = []
var _ring: Node3D
var _spin := 0.0
var _ghosts: Array = []


func _init() -> void:
	id = "ever"
	title = "Evermere"
	middle = Vector3(1500, 640, 1500)
	wide = 130.0
	low = -30.0
	high = 140.0
	sight = 420.0


# ---- the little bell at the stargazing spot ----

static func open() -> bool:
	return Quests.is_active("orin_bell") or Quests.is_completed("orin_bell")


static func _dark() -> bool:
	return Town.hour() >= 19.5 or Town.hour() < 5.0


func _ready() -> void:
	_bell = StaticBody3D.new()
	_bell.collision_layer = 2
	_bell.collision_mask = 0
	_bell.set_meta("far", "ever|bell")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.9, 2.2, 0.9)
	shape.position.y = 1.1
	_bell.add_child(shape)
	_bell.add_child(Palette.cyl(0.05, 0.07, 1.9, Color("5a4634"), Vector3(0, 0.95, 0)))
	_bell.add_child(Palette.box(Vector3(0.62, 0.06, 0.06), Color("5a4634"), Vector3(0.24, 1.88, 0)))
	_bell.add_child(Palette.cyl(0.05, 0.13, 0.18, Color("dfe6f4"), Vector3(0.46, 1.70, 0)))
	_bell.add_child(Palette.cyl(0.024, 0.024, 0.06, Color("8f9ab8"), Vector3(0.46, 1.59, 0)))
	_bell.position = Vector3(-22.4, 6.0, -158.6)
	_bell.visible = false
	beside(_bell)


func way_home() -> Array:
	return [Vector3(-20.6, 6.2, -157.0), -2.2]


func doorstep() -> Array:
	return [DOOR + Vector3(0, 0.3, -9.0), 0.0]


# ---- raising it ----

func _build() -> void:
	_noise = drift()
	_sky = sky(EverLight.SKY.replace("LIGHTS", EverLight.LIGHTS))
	_sky.set_shader_parameter("drift", _noise)
	world.ambient_light_color = Color("7f8fd8")
	world.ambient_light_energy = 0.55
	world.fog_enabled = true
	world.fog_light_color = Color("16204a")
	world.fog_density = 0.0022
	world.fog_sky_affect = 0.0
	world.glow_intensity = 0.55
	world.glow_bloom = 0.10
	sun(Color("bcd0ff"), 0.55, Vector3(deg_to_rad(-34), deg_to_rad(-143), 0), true)
	_water = EverLight.paint(EverLight.WATER, _noise)
	_stone = EverLight.paint(EverLight.STONE, _noise)
	_panes = EverLight.paint(EverLight.PANES, _noise)
	var sheet := MeshInstance3D.new()
	sheet.mesh = PlaneMesh.new()
	sheet.mesh.size = Vector2(900, 900)
	sheet.material_override = _water
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var under := BoxShape3D.new()     # the sea holds her up, just under the surface
	under.size = Vector3(260, 1, 260)
	solid(under, Vector3(0, -0.62, 0))
	_causeway()
	_hall()
	_library()
	_looms()
	_dormitory()
	_ballroom()
	_chart_room()
	_lamps()
	_head = person("ottoline", SPOTS.hall + Vector3(0, 0, 9.5), 0.0)
	_thin(_head)
	for spot: String in STEPS:
		_mark(spot)
	_recall()


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _place(st: SurfaceTool, mat: Material, shadows := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A flat disc painted with one of the shaders.
func _disc(r: float, where: Vector3, code: String) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	mi.mesh = CylinderMesh.new()
	mi.mesh.top_radius = r
	mi.mesh.bottom_radius = r
	mi.mesh.height = 0.04
	mi.mesh.radial_segments = 72
	mi.material_override = EverLight.paint(code, _noise)
	mi.position = where
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi.material_override


func _deck(st: SurfaceTool, where: Vector3, size: Vector2) -> void:
	Masonry.box(st, Transform3D(Basis(), where + Vector3(0, -0.5, 0)), Vector3(size.x, 1.0, size.y), FLAG)
	Masonry.box(st, Transform3D(Basis(), where + Vector3(0, -0.12, 0)), Vector3(size.x + 0.5, 0.16, size.y + 0.5), PALE)
	var hull := BoxShape3D.new()
	hull.size = Vector3(size.x, 1.6, size.y)
	solid(hull, where + Vector3(0, -0.8, 0))


func _round_deck(st: SurfaceTool, where: Vector3, r: float) -> void:
	Masonry.lathe(st, where - Vector3(0, 1.6, 0), [[0.0, r * 0.90], [1.2, r], [1.42, r + 0.3], [1.6, r + 0.3], [1.601, 0.0]], FLAG, 48)
	var hull := CylinderShape3D.new()
	hull.radius = r + 0.2
	hull.height = 1.6
	solid(hull, where - Vector3(0, 0.8, 0))


func _post(where: Vector3, r: float, tall: float) -> void:
	var hull := CylinderShape3D.new()
	hull.radius = r
	hull.height = tall
	solid(hull, where + Vector3(0, tall / 2.0, 0))


func _causeway() -> void:
	var st := _begin()
	_round_deck(st, DOOR, 4.2)
	for i in 13:
		Masonry.lathe(st, Vector3(sin(i * 0.8) * 0.35, -0.8, 68.0 - i * 2.05), [[0.0, 0.9], [0.95, 1.25], [1.18, 1.25], [1.181, 0.0]], FLAG, 9)
	var hull := BoxShape3D.new()
	hull.size = Vector3(2.6, 0.6, 30.0)
	solid(hull, Vector3(0, 0.10, 56.0))
	_deck(st, Vector3(0, 0.5, 42.0), Vector2(11, 8))
	for i in 5:
		Masonry.box(st, Transform3D(Basis(), Vector3(0, 0.5 + i * 0.14, 38.0 - i * 0.45)), Vector3(9.0 - i * 0.3, 0.30, 0.9), PALE)
	var slope := BoxShape3D.new()
	slope.size = Vector3(9.0, 0.3, 3.4)
	solid(slope, Vector3(0, 0.70, 37.0), Vector3(atan2(0.7, 2.9), 0, 0))
	for s: float in [-1.0, 1.0]:
		Masonry.pillar(st, Vector3(4.6 * s, 0.5, 44.0), 4.6, 0.32, PALE)
		Masonry.pillar(st, Vector3(2.8 * s, 0.4, DOOR.z + 2.2), 4.4, 0.26, PALE)
	Masonry.rib(st, Transform3D(Basis(), Vector3(0, 4.8, DOOR.z + 2.2)), Masonry.ogive(5.6, 3.0), 0.34, 0.5, PALE)
	_place(st, _stone)
	touch("door", Vector3(5.0, 5.0, 1.2), DOOR + Vector3(0, 2.6, 2.4))
	var glass := _begin()
	Masonry.pane(glass, Transform3D(Basis(), Vector3(0, 0.6, DOOR.z + 2.2)), 5.1, 7.0, 3.0)
	_place(glass, _panes, false)


## The great hall: two rows of pillars, ribs from side to side with nothing between them, tall windows.
func _hall() -> void:
	var st := _begin()
	_deck(st, Vector3(0, DECK, 8.0), Vector2(20, 56))
	var glass := _begin()
	for i in 8:
		var z := 33.0 - i * 7.0
		for s: float in [-1.0, 1.0]:
			Masonry.pillar(st, Vector3(8.4 * s, DECK, z), 9.0, 0.42, PALE)
			_post(Vector3(8.4 * s, DECK, z), 0.6, 9.0)
			if i == 7:
				continue
			Masonry.rib(st, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(8.4 * s, DECK + 7.0, z - 3.5)), Masonry.ogive(6.1, 3.2), 0.30, 0.5, PALE)
			if i != 3 and i != 4:
				Masonry.pane(glass, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(8.4 * s, DECK + 1.0, z - 3.5)), 5.6, 8.8, 3.2)
				Masonry.box(st, Transform3D(Basis(), Vector3(8.4 * s, DECK + 0.5, z - 3.5)), Vector3(0.6, 1.0, 6.4), DEEP)
				var wall := BoxShape3D.new()
				wall.size = Vector3(0.5, 9.0, 6.2)
				solid(wall, Vector3(8.4 * s, DECK + 4.5, z - 3.5))
		Masonry.rib(st, Transform3D(Basis(), Vector3(0, DECK + 9.0, z)), Masonry.ogive(16.8, 10.5, 14), 0.42, 0.46, PALE)
	Masonry.box(st, Transform3D(Basis(), Vector3(0, DECK + 19.7, 8.5)), Vector3(0.4, 0.4, 49.0), PALE)
	_place(st, _stone)
	_place(glass, _panes, false)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var z := 27.0 - k * 6.4
			add_child(Palette.box(Vector3(1.5, 0.12, 5.6), Color("4a3a5c"), Vector3(4.6 * s, DECK + 0.82, z)))
			add_child(Palette.box(Vector3(0.5, 0.03, 5.6), Color("c9d4ff"), Vector3(4.6 * s, DECK + 0.89, z)))
			for e: float in [-2.2, 2.2]:
				add_child(Palette.box(Vector3(1.1, 0.8, 0.16), Color("382c48"), Vector3(4.6 * s, DECK + 0.4, z + e)))
			var hull := BoxShape3D.new()
			hull.size = Vector3(1.5, 0.95, 5.6)
			solid(hull, Vector3(4.6 * s, DECK + 0.47, z))
			for q in 3:
				var on := Vector3(4.6 * s, DECK + 0.90, z - 1.9 + q * 1.9)
				stand("furniture/candle", on, 0.0, 1.2)
				stand("furniture/tea_set", on + Vector3(0.4 * s, 0, 0.7), q * 1.3, 0.8)
				stand("furniture/stool", Vector3(3.4 * s, DECK, z - 1.9 + q * 1.9), 0.0, 1.0)
	touch("place", Vector3(1.4, 1.6, 1.4), Vector3(-3.4, DECK + 0.8, 12.4))
	stand("furniture/chandelier", Vector3(0, DECK + 7.5, 26), 0.0, 2.2)
	stand("furniture/chandelier", Vector3(0, DECK + 7.5, 12), 0.0, 2.2)
	# The ways out of it, over the water.
	var way := _begin()
	_deck(way, Vector3(-17.0, DECK, 5.0), Vector2(14.0, 4.4))
	_deck(way, Vector3(17.0, DECK, 5.0), Vector2(14.0, 4.4))
	_deck(way, Vector3(0, DECK, -26.0), Vector2(9.0, 13.0))
	_deck(way, Vector3(-9.0, DECK, -27.5), Vector2(10.0, 3.6))
	_deck(way, Vector3(11.0, DECK, -27.5), Vector2(14.0, 3.6))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var x := (12.0 + k * 4.6) * s
			for z: float in [3.2, 6.8]:
				Masonry.pillar(way, Vector3(x, DECK, z), 3.0, 0.16, PALE)
			Masonry.rib(way, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, DECK + 3.0, 5.0)), Masonry.ogive(3.6, 1.7), 0.16, 0.24, PALE)
	_place(way, _stone)


## Shelves with no walls to them, going round and up; and four lines that have got out of their books.
func _library() -> void:
	var st := _begin()
	_round_deck(st, LIBRARY, 11.0)
	for k in 10:
		var a := deg_to_rad(38.0 + k * 31.5)
		Masonry.pillar(st, LIBRARY + Vector3(cos(a) * 10.2, 0, sin(a) * 10.2), 7.0, 0.26, PALE)
	_place(st, _stone)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spines := []
	var planks := []
	for k in 46:
		var a := k * 0.44 + 0.9
		var r := 8.6 - 1.4 * sin(k * 0.7)
		var y := 0.5 + k * 0.24
		if y < 3.4 and absf(angle_difference(a, 0.45)) < 0.62:       # the way in
			continue
		var turn := Basis(Vector3.UP, -a + PI / 2.0)
		var where := LIBRARY + Vector3(cos(a) * r, y, sin(a) * r)
		planks.append([Transform3D(turn, where), Color("6a5488")])
		for b in 9:
			var h := rng.randf_range(0.26, 0.42)
			spines.append([Transform3D(turn.scaled_local(Vector3(rng.randf_range(0.07, 0.13), h, 0.26)), where + turn * Vector3(-0.82 + b * 0.2, 0.04 + h / 2.0, 0)), Color.from_hsv(rng.randf_range(0.55, 0.95), rng.randf_range(0.3, 0.6), rng.randf_range(0.5, 0.95))])
	var plank := BoxMesh.new()
	plank.size = Vector3(1.9, 0.07, 0.32)
	many(plank, planks, _simple(0.05))
	many(BoxMesh.new(), spines, _simple(0.16))
	for i in 4:
		var a := deg_to_rad(210.0 + [2, 0, 3, 1][i] * 38.0)
		var it := Node3D.new()
		it.position = LIBRARY + Vector3(cos(a) * 5.0, 1.35, sin(a) * 5.0)
		it.rotation.y = atan2(-cos(a), -sin(a))
		add_child(it)
		for s: float in [-1.0, 1.0]:
			var page := Palette.box(Vector3(0.52, 0.03, 0.70), Color("fff6e4"), Vector3(0.25 * s, 0, 0), true)
			page.rotation.z = 0.24 * s
			it.add_child(page)
		it.add_child(Palette.box(Vector3(1.10, 0.03, 0.76), Color("4a3f9a"), Vector3(0, -0.07, 0)))
		var words := Label3D.new()
		words.text = EverWords.LINES[i]
		words.font_size = 40
		words.pixel_size = 0.0042
		words.width = 620
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.outline_size = 14
		words.modulate = Color("e6f4ff")
		words.outline_modulate = Color("2a3070")
		words.position = Vector3(0, 0.85, 0)
		words.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		it.add_child(words)
		touch("book:%d" % i, Vector3(1.5, 1.8, 1.3), Vector3(0, 0.1, 0), it)
		_books.append([it, i, it.position])


func _simple(glow: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
varying vec3 dye;
uniform float glow = 0.0;
void vertex() { dye = pow(INSTANCE_CUSTOM.rgb, vec3(2.2)); }
void fragment() { ALBEDO = dye; EMISSION = dye * glow; ROUGHNESS = 0.8; }"""
	mat.set_shader_parameter("glow", glow)
	return mat


## A loom as tall as a house. What is woven on it comes from the sky: three ends of the lights hang down.
func _looms() -> void:
	var st := _begin()
	_round_deck(st, LOOMS, 11.0)
	for s: float in [-1.0, 1.0]:
		Masonry.pillar(st, LOOMS + Vector3(3.6, 0, 3.4 * s), 8.0, 0.30, PALE)
		_post(LOOMS + Vector3(3.6, 0, 3.4 * s), 0.5, 8.0)
	Masonry.box(st, Transform3D(Basis(), LOOMS + Vector3(3.6, 7.6, 0)), Vector3(0.35, 0.35, 7.4), PALE)
	Masonry.box(st, Transform3D(Basis(), LOOMS + Vector3(3.6, 0.7, 0)), Vector3(0.45, 0.35, 7.0), PALE)
	for k in 9:
		var a := deg_to_rad(-150.0 + k * 37.0)
		if absf(angle_difference(a, PI)) > 0.5:
			Masonry.pillar(st, LOOMS + Vector3(cos(a) * 10.2, 0, sin(a) * 10.2), 6.4, 0.24, PALE)
	_place(st, _stone)
	var warp := []
	for k in 44:
		warp.append([Transform3D(Basis(), LOOMS + Vector3(3.6, 4.15, -3.1 + k * 0.144)), Color("dfe8ff")])
	var thread := CylinderMesh.new()
	thread.top_radius = 0.008
	thread.bottom_radius = 0.008
	thread.height = 6.7
	thread.radial_segments = 4
	many(thread, warp, _simple(0.8))
	_cloth = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_X
	sheet.size = Vector2(6.3, 6.4)
	sheet.subdivide_depth = 16
	sheet.subdivide_width = 16
	_cloth.mesh = sheet
	_cloth.material_override = EverLight.paint(EverLight.CLOTH, _noise)
	_cloth.position = LOOMS + Vector3(3.55, 4.1, 0)
	_cloth.visible = false
	add_child(_cloth)
	touch("loom", Vector3(1.6, 5.0, 7.0), LOOMS + Vector3(3.4, 2.5, 0))
	for i in 3:
		var a := deg_to_rad([100.0, 250.0, 180.0][i])
		var where := LOOMS + Vector3(cos(a) * 6.4 - 0.8, 0, sin(a) * 6.4)
		var end := MeshInstance3D.new()
		var strip := PlaneMesh.new()
		strip.orientation = PlaneMesh.FACE_Z
		strip.size = Vector2(1.1, 26.0)
		strip.subdivide_depth = 40
		end.mesh = strip
		var silk := EverLight.paint(EverLight.CLOTH, _noise)
		silk.set_shader_parameter("shift", i * 0.33)
		silk.set_shader_parameter("hang", 1.0)
		end.material_override = silk
		end.position = where + Vector3(0, 14.0, 0)
		end.rotation.y = i * 0.9
		end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		end.visible = false
		add_child(end)
		_threads.append([end, false])
		touch("thread:%d" % i, Vector3(1.6, 3.0, 1.6), where + Vector3(0, 1.5, 0))


## Beds in the round, with a candle by each.
func _dormitory() -> void:
	var st := _begin()
	_round_deck(st, BEDS, 9.0)
	for k in 9:
		var a := deg_to_rad(k * 40.0 + 60.0)
		Masonry.pillar(st, BEDS + Vector3(cos(a) * 8.4, 0, sin(a) * 8.4), 5.4, 0.22, PALE)
	_place(st, _stone)
	for k in 7:
		var a := deg_to_rad(75.0 + k * 40.0)
		stand("furniture/bed", BEDS + Vector3(cos(a) * 6.3, 0, sin(a) * 6.3), atan2(-cos(a), -sin(a)), 1.0, true)
		var beside := BEDS + Vector3(cos(a + 0.24) * 6.6, 0, sin(a + 0.24) * 6.6)
		add_child(Palette.cyl(0.24, 0.18, 0.62, Color("5a4a7c"), beside + Vector3(0, 0.31, 0)))
		stand("furniture/candle", beside + Vector3(0, 0.62, 0), 0.0, 1.5)
		var flame := OmniLight3D.new()
		flame.light_color = Color("ffbe78")
		flame.light_energy = 0.9
		flame.omni_range = 4.2
		flame.position = beside + Vector3(0, 1.1, 0)
		add_child(flame)
		touch("candle:%d" % k, Vector3(0.9, 1.5, 0.9), beside + Vector3(0, 0.8, 0))
		_candles.append([flame, true])
	# What is up there, once the candles are out.
	_roof = Node3D.new()
	_roof.position = BEDS + Vector3(0, 7.0, 0)
	add_child(_roof)
	var sparks := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 420:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 9.0
		sparks.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.10, 0.40)), Vector3(cos(a) * r, rng.randf_range(-2.4, 3.0) - r * 0.16, sin(a) * r)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = sparks.size()
	for i in sparks.size():
		mm.set_instance_transform(i, sparks[i])
		mm.set_instance_color(i, TINTS[i % 5])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Mirrormere._sparkle()
	_roof.add_child(mmi)
	_roof.visible = false


func _ballroom() -> void:
	var st := _begin()
	for k in 40:
		var a := k * TAU / 40.0
		Masonry.box(st, Transform3D(Basis(Vector3.UP, -a), DANCE + Vector3(cos(a) * 14.6, -0.25, sin(a) * 14.6)), Vector3(1.6, 0.6, 2.4), PALE if k % 2 == 0 else FLAG)
	for k in 12:
		var a := deg_to_rad(k * 30.0 + 15.0)
		Masonry.pillar(st, DANCE + Vector3(cos(a) * 14.8, 0, sin(a) * 14.8), 7.0, 0.26, PALE)
		var b := deg_to_rad(k * 30.0 + 30.0)
		Masonry.rib(st, Transform3D(Basis(Vector3.UP, -b + PI / 2.0), DANCE + Vector3(cos(b) * 14.3, 7.0, sin(b) * 14.3)), Masonry.ogive(2.0 * 14.8 * sin(deg_to_rad(15.0)), 3.0), 0.20, 0.30, PALE)
	_place(st, _stone)
	var hull := CylinderShape3D.new()
	hull.radius = 15.4
	hull.height = 1.0
	solid(hull, DANCE - Vector3(0, 0.5, 0))
	_floor = _disc(13.9, DANCE - Vector3(0, 0.03, 0), EverLight.FLOOR)
	touch("floor", Vector3(3.0, 2.4, 3.0), DANCE + Vector3(0, 1.2, 0))


func _chart_room() -> void:
	var st := _begin()
	_round_deck(st, CHARTS, 6.5)
	for k in 7:
		var a := deg_to_rad(k * 45.0 - 135.0)
		Masonry.pillar(st, CHARTS + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0), 5.0, 0.20, PALE)
	_place(st, _stone)
	_disc(5.4, CHARTS + Vector3(0, 0.02, 0), EverLight.CHART)
	stand("furniture/orrery", CHARTS + Vector3(-4.2, 0, 2.6), 0.4, 1.3)
	touch("chart", Vector3(3.6, 1.2, 3.6), CHARTS + Vector3(0.6, 0.6, -0.5))


func _lamps() -> void:
	var at_: Array[Vector3] = [Vector3(3.9, DECK, -22), Vector3(-3.9, DECK, -22), Vector3(3.9, DECK, -31), Vector3(-3.9, DECK, -31), LIBRARY + Vector3(3, 0, -7), LOOMS + Vector3(-3, 0, -7), LOOMS + Vector3(-3, 0, 8), LIBRARY + Vector3(2, 0, 9)]
	for s: float in [-1.0, 1.0]:
		for i in 4:
			at_.append(Vector3(1.9 * s, 0.4, 66.0 - i * 5.4))
		for i in 4:
			at_.append(Vector3(6.9 * s, DECK, 30.0 - i * 14.0))
	for i in at_.size():
		stand("sites/cloud_lamp", at_[i], 0.0, 1.0)
		if i % 2 == 0:
			var glow := OmniLight3D.new()
			glow.light_color = Color("ffcf9a")
			glow.light_energy = 1.1
			glow.omni_range = 9.0
			glow.position = at_[i] + Vector3(-at_[i].x * 0.9 if absf(at_[i].x) < 8.0 else 0.0, 2.6, 0)
			add_child(glow)


## There's a light in her that isn't falling on her from anywhere. She is as solid as you please.
func _thin(who: SchoolPerson) -> void:
	var sheen := ShaderMaterial.new()
	sheen.shader = Shader.new()
	sheen.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = vec3(0.50, 0.74, 1.0) * (0.05 + rim * 0.8) * (0.85 + 0.15 * sin(TIME * 1.4));
}"""
	for part: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = sheen
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := OmniLight3D.new()
	glow.light_color = Color("b8d4ff")
	glow.light_energy = 0.9
	glow.omni_range = 4.5
	glow.position = Vector3(0, 1.3, 0.8)
	who.add_child(glow)


## A shimmer in the shape of somebody who isn't there.
func _mark(spot: String) -> void:
	var it := MeshInstance3D.new()
	it.mesh = QuadMesh.new()
	it.mesh.size = Vector2(1.5, 2.3)
	it.material_override = EverLight.paint(EverLight.SHAPE, _noise)
	it.position = SPOTS[spot] + Vector3(0, 1.15, 0)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it)
	_marks[spot] = it
	touch("echo:" + spot, Vector3(1.8, 2.4, 1.8), SPOTS[spot] + Vector3(0, 1.2, 0))


# ---- as it was left ----

func _recall() -> void:
	for spot: String in STEPS:
		_marks[spot].visible = has("learned") and not has("echo:" + spot)
	if has("song"):
		_order_books(0.0)
	for t: Array in _threads:
		t[0].visible = has("warp") and not has("shawl")
	_cloth.visible = has("shawl")
	if has("beds"):
		for c: Array in _candles:
			_put_out(c)
		_roof.visible = true
	_bright(0.0)


func heard() -> int:
	return STEPS.filter(func(s: String) -> bool: return has("echo:" + s)).size()


func ready_for_it() -> bool:
	return has("shawl") and has("beds") and heard() == STEPS.size()


## The more of it is remembered, the brighter the lights.
func _bright(seconds := 3.0) -> void:
	var to := 0.45 + 0.11 * heard() + 0.12 * float(has("song")) + 0.12 * float(has("shawl")) + 0.2 * float(has("home"))
	if seconds <= 0.0:
		_shine(to)
	else:
		create_tween().tween_method(_shine, _much, to, seconds)


func _shine(k: float) -> void:
	_much = k
	for mat: ShaderMaterial in [_sky, _water, _stone]:
		mat.set_shader_parameter("much", k)
	_panes.set_shader_parameter("lit", k * 0.75)


# ---- touching things ----

func hint(tag: String) -> String:
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	if busy or asking():
		return ""
	match what:
		"bell":
			if not open():
				return ""
			return "E  Ring it, and wait" if _dark() else "A small bell, of the mountain's own silver. It only answers after dark"
		"door":
			return "E  Back down the stair"
		"person":
			return "E  Talk to Ottoline Vane"
		"place":
			return "A place laid, with a card. It says %s" % (StoryState.witch_name if StoryState.witch_name != "" else "yours") if has("home") else "A place laid, with a card. There's no name on it. The ink's still wet"
		"echo":
			return "E  Ask the air" if has("learned") and not has("echo:" + which) else ""
		"book":
			return "E  The song, as far as they had it" if has("song") else "E  Read it out"
		"loom":
			if has("shawl"):
				return "It goes on weaving by itself, a little"
			if not has("warp"):
				return "E  Thread it   (3 Moon Silk, 6 Cloud Thread)"
			return "E  Weave" if _threads.all(func(t: Array) -> bool: return t[1]) else "Three ends of light are hanging down. Catch them first"
		"thread":
			return "E  Catch the end" if has("warp") and not _threads[int(which)][1] and not has("shawl") else ""
		"candle":
			return "E  Good night" if not has("beds") and _candles[int(which)][1] else ""
		"floor":
			if has("home"):
				return "E  Dance"
			return "E  Bring the dark in" if ready_for_it() else "The dance floor. The ball can begin once the shawl is woven and the girls are in bed"
		"chart":
			return "E  Look at the great chart"
	return ""


func use(tag: String) -> void:
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	if busy or asking() or going or scene.playing():
		return
	match what:
		"bell":
			if open() and _dark():
				Sound.at("hand_bell", _bell.global_position + Vector3(0, 1.7, 0), 0.0)
				get_tree().create_timer(1.6).timeout.connect(func():
					Sound.play("great_bell", -14.0, 1.25)
					enter(Color(0.10, 0.14, 0.34)))
		"door":
			leave(Color(0.10, 0.14, 0.34))
		"person":
			_talk()
		"echo":
			if has("learned") and not has("echo:" + which):
				_ask_air(which)
		"book":
			if has("song"):
				pages.open(EverWords.LEARNED)
			else:
				_read(int(which))
		"loom":
			_weave()
		"thread":
			_catch(int(which))
		"candle":
			if not has("beds") and _candles[int(which)][1]:
				_put_out(_candles[int(which)])
				Sound.play("breath", -8.0, 1.2)
				if _candles.all(func(c: Array) -> bool: return not c[1]):
					_lights_out()
		"floor":
			if has("home"):
				player.grace("twirl")
				burst(here() + Vector3(0, 1, 0), [TINTS[2], TINTS[1], TINTS[4]], 60, 0.1)
			elif ready_for_it():
				_ball()
		"chart":
			if not has("chart"):
				mark("chart")
				Sound.play("page_found", -6.0)
			pages.open(EverWords.CHART)


func _talk() -> void:
	var words: Array
	if has("home") and StoryState.has_flag("star:letter") and not has("told"):
		mark("told")
		words = StarWords.TO_OTTOLINE
	elif has("home"):
		words = [EverWords.AFTER[Town.day() % EverWords.AFTER.size()]]
	elif not has("hello"):
		words = EverWords.HELLO
		mark("hello")
	elif ready_for_it():
		words = EverWords.READY
	else:
		_small += 1
		words = [EverWords.WAITING[_small % EverWords.WAITING.size()]]
	main.get_node("Talks").tell(_head, words, func():
		if not has("learned"):
			_learn())


func _learn() -> void:
	mark("learned")
	StoryState.set_flag("spell:echo")
	for spot: String in STEPS:
		_marks[spot].visible = not has("echo:" + spot)
	said.emit("A new spell on your wheel: Echo. In here, ask wherever the air is the shape of somebody")


## What the air remembers about a place.
func _ask_air(spot: String) -> void:
	var echo: Dictionary = EverWords.ECHOES[spot]
	var c: Vector3 = SPOTS[spot]
	_marks[spot].visible = false
	player.cast(middle + c + Vector3(0, 1.3, 0), "trace", TINTS[0])
	Sound.play("memory", -8.0, 0.8)
	for i in echo.who.size():
		var who: Array = echo.who[i]
		var one := EchoFigure.of(who[0], who[3], TINTS[i % 3])
		add_child(one)
		one.position = c + who[1]
		one.rotation.y = who[2] + PI
		one.come()
		_ghosts.append(one)
	var off := (here() - c).slide(Vector3.UP)
	player.global_position = middle + c + (off.normalized() if off.length() > 0.1 else Vector3(0, 0, 1)) * 4.2 + Vector3(0, 0.15, 0)
	Music.moment("mystery", 34.0)
	play(echo.shots, c, {}, echo.said, func():
		for one: EchoFigure in _ghosts:
			one.go()
		_ghosts.clear()
		mark("echo:" + spot)
		_bright()
		said.emit("The lights come down a little closer, to hear.   %d of %d" % [heard(), STEPS.size()]))


## The lines go in an order. Said out of it, they only laugh and change places.
func _read(i: int) -> void:
	if i != _said_lines:
		if i < _said_lines:
			return
		_said_lines = 0
		Sound.play("page_back", -8.0)
		said.emit("The books giggle, and settle down again. It doesn't go like that")
		for b: Array in _books:
			var turn: Tween = b[0].create_tween()
			turn.tween_property(b[0], "rotation:y", b[0].rotation.y + TAU, 1.0).set_trans(Tween.TRANS_BACK)
			turn.parallel().tween_property(b[0], "position:y", b[2].y, 0.8)
		return
	_said_lines += 1
	Sound.play("note", -6.0, 0.8 + i * 0.13)
	var it: Node3D = _books[i][0]
	it.create_tween().tween_property(it, "position:y", _books[i][2].y + 0.7, 0.8).set_trans(Tween.TRANS_SINE)
	burst(it.position + Vector3(0, 0.8, 0), [Color("e6f4ff"), TINTS[1]], 26, 0.07, 0.4)
	said.emit("“%s”" % EverWords.LINES[i])
	if _said_lines == EverWords.LINES.size():
		mark("song")
		StoryState.set_flag("verse:evermere")
		get_tree().create_timer(1.8).timeout.connect(func():
			_order_books(2.0)
			_bright()
			Sound.play("swell", -8.0)
			pages.open(EverWords.LEARNED))


func _order_books(seconds: float) -> void:
	_said_lines = EverWords.LINES.size()
	for b: Array in _books:
		var a := deg_to_rad(222.0 + b[1] * 32.0)
		var to := LIBRARY + Vector3(cos(a) * 4.4, 1.5, sin(a) * 4.4)
		if seconds <= 0.0:
			b[0].position = to
		else:
			b[0].create_tween().tween_property(b[0], "position", to, seconds).set_trans(Tween.TRANS_SINE)


func _weave() -> void:
	if has("shawl"):
		return
	if not has("warp"):
		var short := Factory.bag_missing(WARP)
		if not short.is_empty():
			said.emit("It wants threading first: %s" % ", ".join(short.keys().map(func(i: String) -> String: return Factory.ITEMS[i].name)))
			return
		Factory.spend(WARP)
		mark("warp")
		Sound.play("loom", -6.0)
		for t: Array in _threads:
			t[0].visible = true
			create_tween().tween_method(func(k: float): t[0].material_override.set_shader_parameter("come", k), 0.0, 1.0, 3.0)
		said.emit("Your silk, up and down it. And something overhead leans over to see what's being made. Three ends of it come down, as light as a yawn")
		return
	if not _threads.all(func(t: Array) -> bool: return t[1]):
		return
	mark("shawl")
	StoryState.set_flag("ever_shawl")
	Shops.owned["wear:back:shawl"] = true
	Sound.play("loom", -3.0)
	Sound.play("swell", -6.0)
	_cloth.visible = true
	create_tween().tween_method(func(k: float): _cloth.material_override.set_shader_parameter("come", k), 0.0, 1.0, 5.0)
	_bright(5.0)
	get_tree().create_timer(5.2).timeout.connect(func():
		var look: Dictionary = player.wardrobe.look.duplicate(true)
		look.back = ["shawl", "bff5dc", "d6c4ff"]
		player.wear(look)
		burst(here() + Vector3(0, 1.2, 0), [TINTS[2], TINTS[1], TINTS[3]], 90, 0.12)
		said.emit("The Star Shawl. It weighs nothing, and it's warm, and whoever is up there can see you in it"))


func _catch(i: int) -> void:
	if not has("warp") or _threads[i][1] or has("shawl"):
		return
	_threads[i][1] = true
	Sound.play("silk", -4.0, 0.9 + i * 0.1)
	var end: Node3D = _threads[i][0]
	var tw := end.create_tween().set_parallel()
	tw.tween_property(end, "position", LOOMS + Vector3(3.6, 14.0, -2.0 + i * 2.0), 2.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(end, "scale:x", 0.5, 2.4)
	said.emit(["Caught. It's cool, like the other side of a pillow", "This one tickles", "It lets itself be led, like a very tall horse"][i])
	untouch("thread:%d" % i)


func _put_out(candle: Array) -> void:
	candle[1] = false
	candle[0].visible = false


func _lights_out() -> void:
	mark("beds")
	StoryState.set_flag("spell:nightfall")
	Sound.play("swell", -7.0)
	_roof.visible = true
	_roof.scale = Vector3.ONE * 0.2
	_roof.create_tween().tween_property(_roof, "scale", Vector3.ONE, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(k: float): _sky.set_shader_parameter("dark", k), 0.0, 1.0, 4.0)
	said.emit("The last one's out. And it isn't dark at all. ...That's how it's done. A new spell on your wheel: Nightfall")


# ---- the ball ----

func _ball() -> void:
	Music.moment("night_ball", 130.0)
	player.global_position = middle + DANCE + Vector3(0, 0.1, 7.2)
	player._model.rotation.y = 0.0
	_ring = Node3D.new()
	_ring.position = DANCE
	add_child(_ring)
	var bodies := ["Odile", "Elowen", "Thessaly", "Isolde", "Wren", "Lumi", "Celandine", "Juniper", "Pim", "Moira"]
	for i in bodies.size():
		var a := deg_to_rad(118.0 + floorf(i / 2.0) * 61.0)          # five pairs, and a gap where she stands
		var out := Vector3(cos(a), 0, sin(a))
		var along := out.cross(Vector3.UP) * (1.0 if i % 2 == 0 else -1.0)
		var one := EchoFigure.of(bodies[i], "ual/Dance", TINTS[i % 5])
		_ring.add_child(one)
		one.position = out * 6.6 + along * 0.55
		one.rotation.y = atan2(along.x, along.z)
		_dancers.append(one)
	create_tween().tween_method(func(k: float):
		_floor.set_shader_parameter("awake", k)
		_sky.set_shader_parameter("dark", k), 0.15, 1.0, 5.0)
	play(EverWords.BALL, DANCE, {
		0: [2.2, func(): Sound.play("swell", -5.0)],
		1: [0.3, func():
			for i in _dancers.size():
				get_tree().create_timer(floorf(i / 2.0) * 0.8).timeout.connect(_dancers[i].come.bind(2.0))],
		2: [0.0, func(): _spin = 0.05],
	}, "The night school's ball", _join_in)


func _join_in() -> void:
	var partner := EchoFigure.of("Ottoline", "ual/Dance", Color("ffffff"))
	add_child(partner)
	partner.position = DANCE + Vector3(0, 0, 3.4)
	_head.visible = false
	player.performing = &"ual/Dance"
	partner.come(1.5)
	_spin = 0.30
	var tw := create_tween()
	tw.tween_method(func(a: float):
		var out := Vector3(sin(a * 0.35), 0, cos(a * 0.35)) * 3.4
		var u := Vector3(cos(a * 1.1), 0, sin(a * 1.1))
		player.global_position = middle + DANCE + out + u * 0.40 + Vector3(0, 0.02, 0)
		player._model.rotation.y = atan2(u.x, u.z)
		partner.position = DANCE + out - u * 0.40
		partner.rotation.y = atan2(u.x, u.z), 0.0, 90.0, 90.0)
	play(EverWords.DANCING, DANCE, {2: [1.0, func(): burst(DANCE + Vector3(0, 6, 0), TINTS, 240, 0.14)]}, "Round they went, and round you went", func():
		tw.kill()
		player.performing = &""
		_spin = 0.0
		for one: EchoFigure in _dancers:
			one.go(3.0)
		_dancers.clear()
		partner.go(1.0)
		_after_ball())


func _after_ball() -> void:
	_head.visible = true
	_head.position = DANCE + Vector3(0.7, 0, 0)
	_head.look(-0.9)
	player.global_position = middle + DANCE + Vector3(-0.8, 0.05, 0.1)
	player._model.rotation.y = -PI / 2.0
	Music.moment("heart", 40.0)
	play(EverWords.FADED, DANCE, {}, "", func():
		ask(["(Write your name)", "Is it really all right?"], func(i: int):
			if i == 1:
				said.emit("“My dear,” she said. “I ruled the line.”")
			_sign_it()))


func _sign_it() -> void:
	mark("home")
	StoryState.set_flag("ever_home")
	Shops.owned["look:%d" % DARK_LOOK] = true
	Shops.owned["wear:skirt:dusk"] = true
	var page: Array = EverWords.REGISTER.duplicate()
	page[1] = page[1].replace("{NAME}", (StoryState.witch_name if StoryState.witch_name != "" else "YOU").to_upper())
	pages.open(page)
	_bright(4.0)
	Sound.play("page_found", -4.0)
	pages.closed.connect(func():
		_head.position = SPOTS.hall + Vector3(0, 0, 9.5)
		_head.look(0.0)
		player.wear(Wardrobe.ready_made(DARK_LOOK))
		said.emit("There's a gown on the third peg from the left, with your name in the collar: Evermere Evening. It's yours"), CONNECT_ONE_SHOT)


# ---- all the time ----

func came() -> void:
	if not has("in"):
		mark("in")
		play(EverWords.FIRST, Vector3(0, 0.6, 70), {}, "A school that never wanted a roof")


func left() -> void:
	_spin = 0.0


func mind(delta: float) -> void:
	if _ring:
		_ring.rotation.y += _spin * delta
	if not has("song"):
		for i in range(_said_lines, _books.size()):
			_books[i][0].position.y = _books[i][2].y + sin(Time.get_ticks_msec() * 0.0011 + i * 1.7) * 0.12
	if _roof.visible:
		_roof.rotation.y += delta * 0.02
	if here().y < -4.0:
		put(DOOR + Vector3(0, 0.3, -9.0), 0.0)


func _process(_delta: float) -> void:
	if _bell:
		_bell.visible = open()


func clue() -> String:
	if has("home"):
		return "All done here. There's a place laid for you, whenever you like" if has("chart") else "One more room to see: the great chart, across the bridge to the right"
	if not has("hello"):
		return "Somebody lit all these lamps. Go and talk to them"
	if heard() < STEPS.size():
		return "Find the places where the air is shaped like a person, and ask it (E)   (%d of %d)" % [heard(), STEPS.size()]
	if not has("song"):
		return "In the library, read out the four loose lines of the song in the right order"
	if not has("shawl"):
		return "Thread the great loom   (3 Moon Silk, 6 Cloud Thread)" if not has("warp") else "Catch the three hanging ends of light, then weave at the loom"
	if not has("beds"):
		return "Say good night to the girls: put out the candle by each bed"
	return "It's the evening of the ball. Go to the dance floor, and bring the dark in (E)"


func target() -> Vector3:
	if has("home"):
		return Vector3.INF if has("chart") else CHARTS
	if not has("hello"):
		return _head.position
	var best := Vector3.INF
	for spot: String in STEPS:
		if not has("echo:" + spot) and (best == Vector3.INF or SPOTS[spot].distance_to(here()) < best.distance_to(here())):
			best = SPOTS[spot]
	if best != Vector3.INF:
		return best
	return LIBRARY if not has("song") else LOOMS if not has("shawl") else BEDS if not has("beds") else DANCE


func song() -> String:
	return "evermere"


func underfoot(p: Vector3) -> String:
	var q := p - middle
	return "water" if q.y < 0.3 else "glass" if (q - DANCE).slide(Vector3.UP).length() < 13.8 else "stone"


func floor_at(_x: float, z: float) -> float:
	return DECK if z < 36.0 else 0.45
