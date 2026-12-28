class_name Kitchen
extends Node3D
## Oma Bramble's table, with room to stand behind it: one dish at a time, made by hand and a little magic (Dishes).
## She stands at the far side, and one looks at her over the table. Nothing is held: it hangs in the air before her
## open hands, on threads of light, and goes where the mouse goes.
## Nothing goes wrong here: there's no clock, and every way that it can turn out is a way that somebody likes.

const MODELS := "res://assets/sites/%s.glb"
const BED := Vector3(-43.0, 0, -121.9)      # Isolde's onions, in the municipal roses
const TOP := 0.785                     # the table's top
const PAN := Vector3(0.10, TOP, -0.25)
const BOWL := Vector3(-0.04, TOP, -0.22)
const SALT := Vector3(-0.26, TOP, -0.20)
const BOARD := Vector3(-0.12, TOP, -0.27)
const STEPS := ["chop", "honey", "stir", "pour", "salt", "warm", "toast"]
const KEYS := {
	"chop": "LMB  Cut", "honey": "Hold LMB  Honey", "stir": "Go round with the mouse", "pour": "Hold LMB  Water",
	"salt": "LMB  on the salt, or on the pot, just as it is", "warm": "Hold LMB  Ask it nicely", "toast": "LMB  This one",
}
const WALL := -1.36
const AIR := 0.045                     # the onions hang over the board, too
const SLICES := 6                      # of each of the two onions
const RAW := Color("fbf3dc")
const GOLD := Color("dc9a3a")
const DARK := Color("6e3517")
const THREAD := Color("ffb84a")

var main: Node
var steps: Array = STEPS
var beside: Beside                    # the same table, when somebody else is standing at it too
var dish := ""
var _step := -1
var _done := 0.0
var _cuts := 0
var _busy := 0.0
var _point := Vector2.ZERO             # where the mouse is, and whether it is held down
var _held := false
var _cam: Camera3D
var _ui: CanvasLayer
var _card: VBoxContainer
var _keys: HBoxContainer
var _line: Label
var _spoken := 0.0
var _things := {}
var _rings: Array = []                 # [MeshInstance3D, angle, how far out, how high, lean]
var _marks: Array[Node3D] = []
var _tool: Node3D
var _long := 0.2                       # from the grip to the end that does the work
var _threads: MeshInstance3D
var _seals: Array[MeshInstance3D] = []
var _glint: GPUParticles3D
var _will := 0.0                       # how strongly she calls just now
var _tip := Vector3.ZERO
var _dip := 0.0
var _swirl := 0.0
var _last := 0.0
var _flame: Node3D
var _steam: CPUParticles3D
var _circle: Node3D
var _lamp: OmniLight3D
var _sizzle: AudioStreamPlayer
var _hidden: Array[CanvasLayer] = []
var _back := Vector3.ZERO
var _cooked := 0.0
var _salted := false
var _bed: Node3D
var _pull: StaticBody3D
var _still: Array[Node3D] = []         # what lies on the table when nobody's cooking


func _ready() -> void:
	var out: Vector3 = Town.door("bakery")[1]
	transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Town._in_shop("bakery", 0.15, 2.5))
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "dish:table")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.6, 0.98, 1.0)
	shape.position.y = 0.5
	body.add_child(shape)
	add_child(body)
	for spot: Array in [["cook_board", BOARD + Vector3(-0.30, 0, 0.12), 0.3], ["cook_pot", PAN + Vector3(0.20, 0, 0.0), 0.6], ["cook_honey", Vector3(0.08, TOP, 0.24), 0.0]]:
		_still.append(_put(spot[0], spot[1], spot[2]))
	_put("cook_wall", Vector3(-0.02, 1.53, WALL))
	process_priority = 5
	_bed = Node3D.new()
	_bed.top_level = true
	add_child(_bed)
	_bed.global_position = Town._with_surface(BED)
	for spot: Array in [["rose_onions", Vector3.ZERO, 0.0], ["rose_sign", Vector3(0.55, 0, 0.25), 0.2]]:
		_bed.add_child(ShopInteriors.furnish((load(MODELS % spot[0]) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, spot[2]), spot[1]), 1))
	var words := Label3D.new()
	words.text = "We don't know."
	words.font = UiKit.hand_font()
	words.font_size = 48
	words.pixel_size = 0.0011
	words.outline_size = 0
	words.modulate = Color("5a4632")
	words.position = Vector3(0.55, 0.33, 0.25) + Basis(Vector3.UP, 0.2) * Vector3(0, 0, 0.030)
	words.rotation = Vector3(-0.1, 0.2, -0.05)
	_bed.add_child(words)
	_pull = body.duplicate()
	_pull.set_meta("story", "dish:onions")
	_pull.get_child(0).position.y = 0.25
	_pull.get_child(0).shape = BoxShape3D.new()
	_pull.get_child(0).shape.size = Vector3(1.0, 0.7, 0.8)
	_bed.add_child(_pull)
	StoryState.changed.connect(_refresh)
	_refresh()


func _put(model: String, at: Vector3, yaw := 0.0) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1)
	add_child(node)
	return node


func _refresh() -> void:
	var fetch := ""
	var out := false
	for id: String in Dishes.ALL:
		if Dishes.flag(id, "asked") and not Dishes.flag(id, "onions"):
			fetch = id
		out = out or (Dishes.flag(id, "onions") and not Dishes.flag(id, "eaten"))
	_bed.visible = int(Stories.met.get("isolde", 0)) >= 2 or fetch != ""
	_bed.get_child(0).visible = not out
	_pull.collision_layer = 2 if _bed.visible and not out else 0


func _about() -> Dictionary:
	return Dishes.ALL[dish]


func _key(step: String) -> String:
	return KEYS[step]


func busy() -> bool:
	return _step >= 0


func hint(what: String) -> String:
	if what == "onions":
		return "E  Pull up two large onions" if _fetching() != "" else "Two onions, among the roses. They're doing very well"
	if beside and beside.wanted(what) != "":
		return beside.hint(what)
	if what == "counter":
		return ""
	var id := Dishes.ready_to_cook()
	return "E  Cook: %s" % Dishes.ALL[id].name if id != "" else "It's been scrubbed so often that it's worn a dip in the middle"


func _fetching() -> String:
	for id: String in Dishes.ALL:
		if Dishes.flag(id, "asked") and not Dishes.flag(id, "onions"):
			return id
	return ""


func use(what: String) -> void:
	if what == "onions":
		var wanted := _fetching()
		if wanted != "":
			main.player.cast(_bed.global_position, "gather")
			Sound.at("rustle", _bed.global_position, -6.0)
			StoryState.set_flag("dish:%s:onions" % wanted)
			main.build.say("Two large onions. They come up with a squeak. Oma Bramble's table is waiting")
		return
	if beside and beside.wanted(what) != "":
		beside.use(what)
		return
	var id := Dishes.ready_to_cook()
	if what == "table" and id != "" and not busy():
		begin(id)


# ---- to the table ----

func begin(id: String) -> void:
	dish = id
	Cutscene.melt(get_tree())
	var player: CharacterBody3D = main.player
	if player.first_person:
		player.set_first_person(false)
	_back = player.global_position
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	player.global_position = to_global(Vector3(0.22, 0.03, -0.80))
	player._model.rotation.y = global_rotation.y + PI
	for node in _still:
		node.visible = false
	_cam = Camera3D.new()
	_cam.fov = 48.0
	add_child(_cam)
	_cam.position = Vector3(0.0, 1.80, 0.96)
	_cam.look_at(to_global(Vector3(0.0, 1.06, -0.40)))
	_cam.make_current()
	_hidden = TalkCamera.hide_layers(main, null)
	_lay()
	_show_card()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_point = get_viewport().get_visible_rect().size * 0.5
	_held = false
	_sizzle = AudioStreamPlayer.new()
	_sizzle.stream = Sound.stream("fire", true)
	_sizzle.volume_db = -60.0
	add_child(_sizzle)
	_sizzle.play()
	_go(0)


func _lay() -> void:
	_things.cloth = _put("cook_cloth", Vector3(0.02, TOP, -0.06))
	_things.candles = _put("cook_candles", Vector3(-0.66, TOP, -0.36))
	_things.herbs = _put("cook_herbs", Vector3(0.70, TOP, -0.38))
	_things.board = _put("cook_board", BOARD)
	_things.pan = _put("cook_pot", PAN + Vector3(0.34, 0, 0.0))
	_things.honey = _put("cook_honey", Vector3(0.62, TOP, -0.30))
	_things.jug = _put("cook_jug", Vector3(-0.44, TOP, -0.02), 0.5)
	_things.salt = _put("cook_salt", Vector3(-0.20, TOP, 0.06))
	for n in 2:
		for k in SLICES:
			var ring := _slice(0.066 * [0.55, 0.85, 1.0, 1.0, 0.85, 0.55][k], 0.017, RAW)
			ring.position = BOARD + Vector3(-0.13 + n * 0.25 - 0.05 + k * 0.020, 0.095 + AIR, 0.0)
			ring.rotation.z = PI / 2.0
			add_child(ring)
			_rings.append([ring, randf() * TAU, randf_range(0.0, 0.062), randf_range(0.0, 0.03), Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))])
	_steam = Kitchen._puffs()
	_steam.emitting = false
	add_child(_steam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffcf8a")
	_lamp.omni_range = 1.8
	_lamp.light_energy = 0.35
	_lamp.position = Vector3(0, 1.7, 0.4)
	add_child(_lamp)


## One slice of an onion: rings inside one another.
static func _slice(r: float, thick: float, dye: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band: Array in [[1.0, 0.84], [0.74, 0.58], [0.48, 0.30]]:
		for k in 18:
			var a := k * TAU / 18.0
			var b := (k + 1) * TAU / 18.0
			var p := func(angle: float, q: float, y: float) -> Vector3: return Vector3(cos(angle) * r * q, y * thick * 0.5, sin(angle) * r * q)
			for face: Array in [[p.call(a, band[0], 1), p.call(b, band[0], 1), p.call(b, band[1], 1), p.call(a, band[1], 1), Vector3.UP],
					[p.call(a, band[1], -1), p.call(b, band[1], -1), p.call(b, band[0], -1), p.call(a, band[0], -1), Vector3.DOWN],
					[p.call(a, band[0], -1), p.call(b, band[0], -1), p.call(b, band[0], 1), p.call(a, band[0], 1), Vector3(cos(a), 0, sin(a))],
					[p.call(b, band[1], -1), p.call(a, band[1], -1), p.call(a, band[1], 1), p.call(b, band[1], 1), Vector3(-cos(a), 0, -sin(a))]]:
				for i: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(face[4])
					st.add_vertex(face[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := Palette.toon(dye).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


static func _puffs() -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.amount = 14
	steam.lifetime = 2.4
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.09
	steam.direction = Vector3.UP
	steam.gravity = Vector3(0, 0.05, 0)
	steam.initial_velocity_min = 0.10
	steam.initial_velocity_max = 0.22
	steam.scale_amount_min = 0.5
	steam.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	steam.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.24, 0.24)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	paint.albedo_texture = soft
	puff.material = paint
	steam.mesh = puff
	return steam


# ---- the card ----

func _show_card() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiKit.box(Color("fbf0d6"), Color("e0c896"), 6, 2, 20.0))
	paper.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	paper.grow_vertical = Control.GROW_DIRECTION_BOTH
	paper.position = Vector2(26, 0)
	paper.rotation = -0.025
	paper.custom_minimum_size.x = 292
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(paper)
	paper.offset_left = 26
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 9)
	paper.add_child(_card)
	for line: String in _about().card:
		var l := UiKit.label(line, 19, UiKit.INK)
		l.add_theme_font_override("font", UiKit.hand_font())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 250
		_card.add_child(l)
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", UiKit.panel(10.0, 14))
	foot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_bottom = -22
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(foot)
	_line = UiKit.label("", 21, Color("fff8ea"))
	_line.add_theme_color_override("font_outline_color", Color("4a3226"))
	_line.add_theme_constant_override("outline_size", 8)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -124
	_line.offset_bottom = -84
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_line)
	_keys = HBoxContainer.new()
	foot.add_child(_keys)


## What goes through her head, over the table.
func _say(text: String) -> void:
	_line.text = text
	_spoken = 5.5


func _say_keys(what: String) -> void:
	for c in _keys.get_children():
		_keys.remove_child(c)
		c.queue_free()
	_keys.add_child(UiKit.key_row(UiKit.parse_keys(what + "   ·   Esc  Another day")))


# ---- one thing after another ----

func _go(n: int) -> void:
	_step = n
	_done = 0.0
	_busy = 0.55
	for i in _card.get_child_count():
		_card.get_child(i).modulate.a = 1.0 if i == n + 1 or i == 0 else 0.55
	_say_keys(_key(steps[n]))
	match steps[n]:
		"chop":
			_hold("cook_knife", 0.24)
		"honey":
			_slide(_things.pan, PAN)
			_slide(_things.board, BOARD + Vector3(-0.1, 0, 0.62), true)
			for k in _rings.size():
				_hop(_rings[k], _in_pan(k), 0.25 + k * 0.03)
			_hold("cook_dipper", 0.21)
			_busy = 1.3
		"stir":
			_slide(_things.honey, Vector3(0.50, TOP, -0.02))
			_flame = Kitchen._fire()
			add_child(_flame)
			_flame.position = PAN + Vector3(0, 0.012, 0)
			_things.pan.create_tween().tween_property(_things.pan, "position", PAN + Vector3(0, 0.085, 0), 0.5).set_trans(Tween.TRANS_SINE)
			_steam.position = PAN + Vector3(0, 0.2, 0)
			_steam.emitting = true
			_hold("cook_spoon", 0.25)
			Sound.play("spell", -12.0)
			_swirl = 0.0
		"pour":
			_hold("", 0.12)
			var soup := Palette.cyl(0.141, 0.118, 0.004, Color("a5662a"))
			soup.visible = false
			_things.pan.add_child(soup)
			_things.soup = soup
			_things.pool.visible = false
		"salt":
			_hold("", 0.12)
			_slide(_things.jug, Vector3(-0.46, TOP, 0.02))
			_slide(_things.salt, SALT)
			_say("There's a gap on the card, just here")
		"warm":
			_hold("", 0.16)
			_slide(_things.salt, Vector3(-0.30, TOP, 0.05))
		"toast":
			_hold("", 0.10)
			_steam.emitting = false
			_things.bowl = _put("cook_bowl", BOWL + Vector3(-0.5, 0, 0.1))
			_slide(_things.bowl, BOWL)
			_ladle()
			for k in WeaversLane.MARKS.size():
				var m := _shape(k)
				m.position = Vector3(-0.30 + k * 0.20, TOP + 0.36, 0.16)
				m.rotation.x = 0.85
				add_child(m)
				_marks.append(m)
			_busy = 1.5


## Out of the pot and into the bowl: over the table in an arc, by itself.
func _ladle() -> void:
	var soup := Palette.cyl(0.098, 0.080, 0.004, _things.soup.material_override.albedo_color if _things.soup.material_override is StandardMaterial3D else Color("8a4a1c"))
	soup.position.y = 0.05
	soup.scale = Vector3(0.01, 1, 0.01)
	_things.bowl.add_child(soup)
	LightThread.run(main, to_global(_things.pan.position + Vector3(0, 0.12, 0)), to_global(BOWL + Vector3(0, 0.05, 0)), Color("e09a4a"), 1.0, 0.28, 0.022, 0.3)
	Sound.play("pour", -10.0)
	var tw := soup.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(soup, "scale", Vector3.ONE, 0.7)
	tw.tween_callback(func() -> void:
		_slide(_things.pan, PAN + Vector3(0.34, 0, 0.0))
		for k in _rings.size():
			var ring: MeshInstance3D = _rings[k][0]
			ring.visible = k < 4
			if k < 4:
				ring.reparent(_things.bowl)
				ring.position = Vector3(cos(k * 1.7) * 0.05, 0.053, sin(k * 1.7) * 0.05)
				ring.rotation = Vector3.ZERO)


func _slide(node: Node3D, to: Vector3, away := false) -> void:
	var tw := node.create_tween()
	tw.tween_property(node, "position", to, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if away:
		tw.tween_property(node, "visible", false, 0.0)


func _in_pan(k: int) -> Transform3D:
	var one: Array = _rings[k]
	var c: Vector3 = _things.pan.position if _step >= 2 else PAN
	return Transform3D(Basis.from_euler(one[4]), c + Vector3(cos(one[1]) * one[2], 0.030 + one[3], sin(one[1]) * one[2]))


func _hop(one: Array, to: Transform3D, wait: float) -> void:
	var ring: Node3D = one[0]
	var from := ring.transform
	var tw := ring.create_tween()
	tw.tween_interval(wait)
	tw.tween_method(func(t: float) -> void:
		ring.transform = from.interpolate_with(to, t)
		ring.position.y += sin(PI * t) * 0.20, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	if one == _rings[0] or one == _rings[7]:
		tw.tween_callback(Sound.play.bind("tap", -16.0))


## Toast in a shape, for the top, the same four as on the stones (WeaversLane.MARKS).
func _shape(k: int) -> Node3D:
	var node := Node3D.new()
	var dots: Array = []
	match WeaversLane.MARKS[k][0]:
		"moon":
			for j in 9:
				var a := 0.75 + j * 0.6
				dots.append([Vector2(-cos(a), sin(a)) * 0.042, 0.019 * (1.2 - absf(j - 4) * 0.17)])
		"flower":
			dots.append([Vector2.ZERO, 0.019])
			for j in 5:
				dots.append([Vector2.from_angle(PI / 2.0 + j * TAU / 5.0) * 0.036, 0.021])
		"heart":
			dots = [[Vector2(-0.0212, 0.0212), 0.030], [Vector2(0.0212, 0.0212), 0.030], [Vector2.ZERO, 0.030, true]]     # two rounds, and a square on its corner
		"paw":
			dots.append([Vector2(0, -0.016), 0.030])
			for j in 4:
				dots.append([Vector2.from_angle(PI / 2.0 + (j - 1.5) * 0.55) * 0.052 - Vector2(0, 0.008), 0.014])
	var mat := Palette.toon(Color("f0c680"))
	var crust := Palette.toon(Color("a8642c"))
	for dot: Array in dots:
		for layer: Array in [[0.0, 0.005, crust], [-0.0055, 0.0, mat], [0.003, 0.0, mat]]:     # the crust, and the crumb inside it
			var mi := MeshInstance3D.new()
			mi.mesh = CylinderMesh.new()
			mi.mesh.top_radius = dot[1] + layer[1]
			mi.mesh.bottom_radius = dot[1] + layer[1]
			mi.mesh.height = 0.012
			mi.mesh.radial_segments = 20
			mi.mesh.rings = 1
			if dot.size() > 2:
				mi.mesh = BoxMesh.new()
				mi.mesh.size = Vector3((dot[1] + layer[1]) * 2.0, 0.012, (dot[1] + layer[1]) * 2.0)
				mi.rotation.y = PI / 4.0
			mi.position = Vector3(dot[0].x, layer[0], -dot[0].y)
			mi.material_override = layer[2]
			node.add_child(mi)
	return node


## A ring of small flames that nobody lit with a match.
static func _fire() -> Node3D:
	var node := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float high = 0.6;
void vertex() {
	float a = atan(VERTEX.z, VERTEX.x);
	float lick = 0.6 + 0.4 * sin(a * 9.0 + TIME * 7.0) * sin(a * 5.0 - TIME * 4.3);
	VERTEX.y *= lick * high;
	VERTEX.xz *= 1.0 - 0.25 * UV.y;
}
void fragment() {
	float up = 1.0 - UV.y;
	vec3 c = mix(vec3(0.20, 0.42, 0.95), vec3(1.0, 0.62, 0.22), smoothstep(0.0, 0.7, UV.y < 0.0 ? 0.0 : 1.0 - up));
	ALBEDO = c * up * up * 0.9;
	ALPHA = up;
}
")
	var wall := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.10
	tube.bottom_radius = 0.10
	tube.height = 0.11
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 60
	tube.rings = 4
	var st := SurfaceTool.new()       # from the bottom up, with the height in the UV
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: float in [0.075, 0.105]:
		for k in 60:
			for j in 4:
				for q: Array in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j], [k + 1, j + 1], [k, j + 1]]:
					st.set_uv(Vector2(q[0] / 60.0, q[1] / 4.0))
					st.add_vertex(Vector3(cos(q[0] * TAU / 60.0) * ring, q[1] / 4.0 * 0.10, sin(q[0] * TAU / 60.0) * ring))
	wall.mesh = st.commit()
	wall.material_override = mat
	wall.name = "Flames"
	node.add_child(wall)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb45e")
	glow.omni_range = 0.9
	glow.light_energy = 0.16
	glow.position.y = 0.16
	node.add_child(glow)
	return node


# ---- her hand ----

## What's in her hand, or "" for only her hand.
func _hold(model: String, long: float) -> void:
	if _tool:
		_tool.queue_free()
		_tool = null
	_long = long
	if model == "":
		return
	_tool = Node3D.new()
	_tool.add_child(ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(), 1))
	add_child(_tool)
	_tool.position = Vector3(0.10, TOP + 0.42, -0.36)
	Sound.play("wish", -20.0)


## What works by itself, and the hands that ask it to: open, over the table, each on its own side of her.
func _lead(lean: Vector3, delta: float, other := Vector3.INF) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var calls := _held or _dip > 0.05 or absf(_swirl) > 0.4
	_will = lerpf(_will, 1.0 if calls else 0.35, 1.0 - exp(-6.0 * delta))
	if _tool:
		var flat := (Vector3.RIGHT - lean * lean.x).normalized()
		var to := Transform3D(Basis(flat, lean, flat.cross(lean)), _tip - lean * _long + Vector3(0, 0.004 * sin(now * 2.3), 0))
		_tool.transform = Transform3D(Basis(_tool.quaternion.slerp(to.basis.get_rotation_quaternion(), 1.0 - exp(-14.0 * delta))), _tool.position.lerp(to.origin, 1.0 - exp(-22.0 * delta)))
	var sway := Vector3(_tip.x - PAN.x, 0, _tip.z - PAN.z).limit_length(0.3)
	var right := Vector3(-0.02, TOP + 0.36 - 0.05 * _dip, -0.52) + sway * 0.42 + Vector3(0, 0.010 * sin(now * 1.7), 0)
	var left := Vector3(0.45, TOP + 0.33, -0.53) - sway * 0.16 + Vector3(0, 0.010 * sin(now * 1.7 + 1.4), 0) if other == Vector3.INF else other
	var spell: SpellPose = main.player._spell
	spell.work = [to_global(right), global_basis * Vector3(0.10, 0.18 - 0.30 * _dip, 1.0).normalized(), false]
	spell.work_left = [to_global(left), global_basis * Vector3(-0.12, 0.22, 1.0).normalized()]
	_light_up(right, left, now)


## The threads from her fingers to what they move, a small seal before each palm, and glints about the tool.
func _light_up(right: Vector3, left: Vector3, now: float) -> void:
	if _threads == null:
		_threads = MeshInstance3D.new()
		_threads.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		_threads.material_override = mat
		_threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_threads)
		for k in 2:
			var seal := Arcane.seal(THREAD, true)
			add_child(seal)
			_seals.append(seal)
		_glint = SpellLight.trail()
		_glint.material_override = SpellLight.paint(Color("ffd98a"))
		_glint.amount = 12
		_glint.draw_pass_1 = SpellLight._star_of(0.020)
		add_child(_glint)
	var pan: Vector3 = _things.pan.position + Vector3(0, 0.10, 0) if _things.has("pan") else PAN
	var goals := [_tool.position + _tool.basis.y * 0.02 if _tool else pan, pan]
	_glint.emitting = _will > 0.5
	_glint.position = goals[0]
	var eye := to_local(_cam.global_position)
	var mesh: ImmediateMesh = _threads.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in 2:
		var palm: Vector3 = [right, left][h] + Vector3(0, -0.01, 0.13)
		var seal := _seals[h]
		var way: Vector3 = (goals[h] - palm).normalized()
		var side := way.cross(Vector3.UP).normalized()
		seal.transform = Transform3D(Basis(side, way, side.cross(way)).scaled(Vector3.ONE * (0.050 + 0.012 * _will)), palm + way * 0.035)
		Arcane._say(seal, 1.0, 0.35 + 0.55 * _will, 0.0, now * (0.9 if h == 0 else -0.7))
		for s in 3:
			var a := s * TAU / 3.0
			var last := Vector3.ZERO
			for k in 15:
				var t := k / 14.0
				var p := palm.lerp(goals[h], t) + Vector3(0, 0.045 * sin(PI * t), 0)
				p += (side * cos(a + t * 5.0 - now * 2.6) + Vector3.UP * sin(a + t * 5.0 - now * 2.6)) * 0.016 * sin(PI * t)
				if k > 0:
					var wide := (p - last).cross(eye - p).normalized() * 0.0026
					var glow := Color(THREAD, (0.30 + 0.70 * _will) * (0.45 + 0.55 * pow(absf(sin(t * 4.0 - now * 3.2 + s)), 3.0)) * smoothstep(0.0, 0.15, t) * (1.0 if h == 0 else 0.6))
					for v: Vector3 in [last - wide, last + wide, p + wide, last - wide, p + wide, p - wide]:
						mesh.surface_set_color(glow)
						mesh.surface_add_vertex(v)
				last = p
	mesh.surface_end()


func _mouse() -> Vector3:
	var at := _point
	var from := to_local(_cam.project_ray_origin(at))
	var way := global_basis.inverse() * _cam.project_ray_normal(at)
	if way.y > -0.05:
		return Vector3(0, TOP, 0)
	return from + way * ((TOP + 0.03 - from.y) / way.y)


## Where the end of what she holds is, now.
func _reach_for(delta: float) -> void:
	var m := _mouse()
	var to := m
	var lean := Vector3(-0.22, -0.95, 0.12)
	var pressed := _held
	match steps[_step]:
		"chop":
			to = Vector3(clampf(m.x, -0.36, 0.14), TOP + 0.21 - 0.13 * _dip, BOARD.z + 0.05)
			lean = Vector3(0.0, -0.25, 1.0)
		"honey":
			to = PAN + Vector3(clampf(m.x - PAN.x, -0.08, 0.08), 0.20, clampf(m.z - PAN.z, -0.07, 0.0) - 0.02)
		"stir":
			var off := Vector3(m.x - PAN.x, 0, m.z - PAN.z).limit_length(0.080)
			to = PAN + off + Vector3(0, 0.125, 0)
		"pour":
			to = Vector3(-0.10, TOP + 0.30, -0.40)
			lean = Vector3(0.5 if pressed else 0.1, 0.0, 0.8)
		"salt":
			to = Vector3(clampf(m.x, -0.34, 0.16), TOP + 0.20, -0.28)
			lean = Vector3(0.0, -0.3, 0.9)
		"warm":
			to = Vector3(-0.06, TOP + 0.34 + 0.08 * _done, -0.40)
			lean = Vector3(0.3, 0.45, 0.8)
		"toast":
			to = Vector3(clampf(m.x, -0.36, 0.20), TOP + 0.24, -0.34)
			lean = Vector3(0.0, 0.1, 1.0)
	_tip = _tip.lerp(to, 1.0 - exp(-16.0 * delta))
	_lead(lean.normalized(), delta)


# ---- what she does ----

func _input(event: InputEvent) -> void:
	if not busy():
		return
	if event is InputEventMouse:
		_point = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
	if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact"):
		end()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press()
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _press() -> void:
	if _busy > 0.0:
		return
	match steps[_step]:
		"chop":
			_cut()
		"stir":
			if _done >= 0.5:
				_off()
		"salt":
			_season(_mouse().x < (SALT.x + PAN.x) * 0.5)
		"toast":
			var m := _mouse()
			var best := 0
			for k in _marks.size():
				if absf(_marks[k].position.x - _seen(m)) < absf(_marks[best].position.x - _seen(m)):
					best = k
			_choose(best)


## The shapes hang nearer to the eye than the table does: the mouse at their height.
func _seen(_m: Vector3) -> float:
	var at := _point
	var from := to_local(_cam.project_ray_origin(at))
	var way := global_basis.inverse() * _cam.project_ray_normal(at)
	return from.x + way.x * ((0.16 - from.z) / minf(way.z, -0.05))


func _cut() -> void:
	var each := SLICES - 1
	if _cuts >= each * 2:
		return
	var n := _cuts / each
	var k := _cuts % each
	_cuts += 1
	_busy = 0.12
	var down := create_tween()
	down.tween_property(self, "_dip", 1.0, 0.06)
	down.tween_property(self, "_dip", 0.0, 0.12)
	Sound.play("tap", -9.0)
	var fallen := [k] if k < each - 1 else [k, k + 1]
	for j: int in fallen:
		var ring: MeshInstance3D = _rings[n * SLICES + j][0]
		var tw := ring.create_tween().set_parallel()
		tw.tween_property(ring, "rotation:z", 0.25, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring, "position", BOARD + Vector3(-0.13 + n * 0.25 + (j - 2.5) * 0.034, 0.036 + AIR + 0.012 * (j % 2), 0.055 * (1 if j % 2 else -1) * 0.6), 0.22).set_trans(Tween.TRANS_QUAD)
	if _cuts == 5:
		main.player.wardrobe.face.mood = "soft"
		main.player.wardrobe.face._hold(0.0)
		_say("Your eyes are running. It's the onions")
	if _cuts >= each * 2:
		_after(0.7, func(): _next())


func _off() -> void:
	_cooked = _done
	_busy = 1.0
	Sound.play("made", -12.0)
	_say(Dishes.ALL[dish].dark if _cooked > 0.92 else Dishes.ALL[dish].gold)
	_after(0.7, func(): _next())


func _choose(k: int) -> void:
	_busy = 2.0
	var one := _marks[k]
	Sound.play("place", -10.0)
	for m in _marks:
		if m != one:
			m.create_tween().tween_property(m, "scale", Vector3.ONE * 0.01, 0.25)
	one.reparent(_things.bowl)
	var tw := one.create_tween().set_parallel()
	tw.tween_property(one, "position", Vector3(0, 0.060, 0), 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(one, "rotation", Vector3.ZERO, 0.6)
	_after(1.9, func(): _next())


## A pinch of it, or the gap left as it is.
func _season(with: bool) -> void:
	_salted = with
	_busy = 1.6
	if with:
		var pinch := Kitchen._puffs()
		pinch.amount = 30
		pinch.lifetime = 0.6
		pinch.one_shot = true
		pinch.direction = Vector3.DOWN
		pinch.gravity = Vector3(0, -1.5, 0)
		pinch.scale_amount_min = 0.03
		pinch.scale_amount_max = 0.06
		pinch.emission_sphere_radius = 0.04
		pinch.color_ramp = null
		pinch.position = PAN + Vector3(0, 0.30, 0)
		add_child(pinch)
		_things.pinch = pinch
		Sound.play("rustle", -12.0)
	_say(Dishes.ALL[dish].salt if with else Dishes.ALL[dish].no_salt)
	_after(1.4, func(): _next())


func _after(seconds: float, what: Callable) -> void:
	var now := _step
	_busy = seconds + 0.1
	await get_tree().create_timer(seconds).timeout
	if _step == now and busy():
		what.call()


func _next() -> void:
	if _step + 1 >= steps.size():
		_finish()
	else:
		if steps[_step] == "chop":
			main.player.wardrobe.face.mood = ""
			main.player.wardrobe.face._hold(0.0)
		Sound.play("page", -14.0)
		_go(_step + 1)


func _process(delta: float) -> void:
	if not busy():
		return
	_reach_for(delta)
	_spoken = maxf(_spoken - delta, 0.0)
	_line.modulate.a = clampf(_spoken * 1.5, 0.0, 1.0)
	_busy = maxf(_busy - delta, 0.0)
	var pressed := _held and _busy <= 0.0
	_sizzle.volume_db = move_toward(_sizzle.volume_db, -20.0 if steps[_step] == "stir" else -60.0, delta * 60.0)
	match steps[_step]:
		"honey":
			_honey(pressed, delta)
		"stir":
			_stir(delta)
		"pour":
			_pour(pressed, delta)
		"toast":
			for k in _marks.size():
				var near := absf(_marks[k].position.x - _seen(Vector3.ZERO)) < 0.10 and _busy <= 0.0
				if _marks[k].get_parent() == self:
					_marks[k].scale = _marks[k].scale.lerp(Vector3.ONE * (1.45 if near else 1.0), minf(delta * 10.0, 1.0)) if _busy <= 0.0 else _marks[k].scale
					_marks[k].position.y = TOP + 0.36 + sin(Time.get_ticks_msec() * 0.002 + k) * 0.012
		"warm":
			_warm(pressed, delta)


## Under the end of the dipper, wherever her hand has got to.
func _drop() -> Vector3:
	var end := to_local(_tool.global_transform * Vector3(0, 0.18, 0))
	var low := TOP + 0.03
	_things.stream.scale.y = maxf(end.y - low, 0.05) / 0.19
	return Vector3(end.x, (end.y + low) * 0.5, end.z)


func _honey(pressed: bool, delta: float) -> void:
	if not _things.has("stream"):
		var stream := Palette.cyl(0.005, 0.008, 0.19, Color("ffb52e"))
		add_child(stream)
		_things.stream = stream
		var pool := Palette.cyl(0.115, 0.115, 0.004, Color("f2a52a"), Vector3(0, 0.017, 0))
		pool.scale = Vector3(0.01, 1, 0.01)
		_things.pan.add_child(pool)
		_things.pool = pool
	_things.stream.visible = pressed
	if pressed:
		if _done == 0.0:
			Sound.play("pour", -14.0)
		_things.stream.position = _drop()
		_done = minf(_done + delta / 2.0, 1.0)
		_things.pool.scale = Vector3(maxf(_done, 0.01), 1, maxf(_done, 0.01))
	if _done >= 1.0:
		_things.stream.visible = false
		_done = 1.001
		if _busy <= 0.0:
			_after(0.35, func(): _next())


func _stir(delta: float) -> void:
	var off := Vector2(_tip.x - PAN.x, _tip.z - PAN.z)
	var turn := 0.0
	if off.length() > 0.03 and _busy <= 0.0:
		var now := off.angle()
		turn = clampf(wrapf(now - _last, -PI, PI), -0.6, 0.6)
		_last = now
	_swirl = lerpf(_swirl, turn / maxf(delta, 0.001), 1.0 - exp(-5.0 * delta))
	if _busy <= 0.0:
		var was := _done
		_done = minf(_done + absf(turn) / (TAU * 11.0), 1.0)
		if was < 0.5 and _done >= 0.5:
			_say_keys("Go round with the mouse   ·   LMB  That'll do")
			_say("Gold, and sweet. That would do. Or go on: her writing gets very black just here")
		if _done >= 1.0:
			_off()
	var dye := RAW.lerp(GOLD, clampf(_done * 2.0, 0.0, 1.0)).lerp(DARK, clampf(_done * 2.0 - 1.0, 0.0, 1.0) * 0.85)
	for k in _rings.size():
		var one: Array = _rings[k]
		one[1] += _swirl * delta * (0.35 + 0.5 * absf(sin(k * 1.7)))
		if _busy <= 0.0 or _done > 0.0:
			var at := _in_pan(k)
			at.origin.y += 0.004 * sin(Time.get_ticks_msec() * 0.012 + k * 2.0) * minf(absf(_swirl), 1.0)
			at.basis = at.basis.scaled(Vector3(1.0, 1.0, 1.0) * lerpf(1.0, 0.78, _done))
			one[0].transform = at
		(one[0].material_override as StandardMaterial3D).albedo_color = dye.lightened(0.10 * absf(sin(k * 2.3)))
	if _flame:
		(_flame.get_node("Flames").material_override as ShaderMaterial).set_shader_parameter("high", 0.45 + 0.5 * _done + 0.1 * minf(absf(_swirl) * 0.2, 1.0))


func _pour(pressed: bool, delta: float) -> void:
	var jug: Node3D = _things.jug
	var over := PAN + Vector3(-0.21, 0.24, 0.0)
	jug.position = jug.position.lerp(over, 1.0 - exp(-5.0 * delta))
	jug.rotation = jug.rotation.lerp(Vector3(0, 0, -1.05 if pressed and _done < 1.0 else 0.0), 1.0 - exp(-7.0 * delta))
	var stream: Node3D = _things.stream
	stream.visible = pressed and _done < 1.0 and jug.rotation.z < -0.7
	stream.position = PAN + Vector3(-0.045, 0.16, 0)
	stream.scale = Vector3(1.6, 1.15, 1.6)
	(stream as MeshInstance3D).material_override = Palette.toon(Color("d8f0f4"))
	if stream.visible:
		if _done == 0.0:
			Sound.play("pour", -10.0)
			_things.soup.visible = true
		_done = minf(_done + delta / 2.2, 1.0)
		_things.soup.material_override = Palette.toon(Color("c98f4c").lerp(Color("7a3f18"), _cooked))
	_things.soup.position.y = 0.018 + 0.056 * _done
	_afloat()
	if _done >= 1.0 and _busy <= 0.0:
		_after(0.5, func(): _next())


## The slices, in the soup.
func _afloat() -> void:
	_swirl = lerpf(_swirl, 0.35, 0.02)
	for k in _rings.size():
		var one: Array = _rings[k]
		one[1] += _swirl * 0.004 * (1.0 + sin(k * 1.7))
		var at := _in_pan(k)
		at.origin.y = maxf(at.origin.y, _things.pan.position.y + _things.soup.position.y - 0.004 + 0.006 * sin(k * 3.1)) if _things.soup.visible else at.origin.y
		at.basis = Basis.from_euler(one[4] * 0.4).scaled(Vector3.ONE * lerpf(1.0, 0.78, _cooked))
		one[0].transform = at


func _warm(pressed: bool, delta: float) -> void:
	_afloat()
	if _done >= 1.0:
		return
	if pressed:
		if _circle == null:
			_circle = Arcane.new()
			_circle.player = main.player
			add_child(_circle)
			_circle.open(to_global(PAN + Vector3(0, 0.02, 0)), 0.36, 0.0, 0.0, 3.4)
			Sound.play("spell", -9.0)
			Sound.play("bubble", -14.0)
			_steam.emitting = true
		_done = minf(_done + delta / 3.4, 1.0)
	_things.pan.position.y = TOP + 0.085 + 0.11 * sin(PI * minf(_done, 0.5)) * (1.0 - smoothstep(0.80, 1.0, _done))
	_things.pan.rotation.y = TAU * smoothstep(0.0, 1.0, _done)
	_steam.position = _things.pan.position + Vector3(0, 0.14, 0)
	_lamp.light_energy = 0.35 + 1.1 * sin(PI * _done)
	if _done >= 1.0:
		if _flame:
			_flame.queue_free()
			_flame = null
		Sound.play("ding", -8.0)
		_after(0.8, func(): _next())


func _finish() -> void:
	var id := dish
	var before := Dishes.flag(id, "eaten")
	Dishes.made(id, _cooked, _salted)
	main.player.wardrobe.face.mood = ""
	Sound.play("reward", -10.0)
	end()
	main.build.say(Dishes.ALL[id].again if before else Dishes.ALL[id].after)


## Away from the table, finished or not. What isn't finished is begun again another time: nobody minds.
func end() -> void:
	if not busy():
		return
	_step = -1
	var player: CharacterBody3D = main.player
	player._spell.work = []
	player._spell.work_left = []
	if _tool:
		_tool.queue_free()
		_tool = null
	for thing: Node in _things.values():
		if is_instance_valid(thing):
			thing.queue_free()
	for one: Array in _rings:
		if is_instance_valid(one[0]):
			one[0].queue_free()
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	for node: Node in [_cam, _ui, _steam, _lamp, _sizzle, _flame, _circle, _threads, _glint] + _seals:
		if node:
			node.queue_free()
	_things = {}
	_rings = []
	_marks = []
	_cuts = 0
	_cooked = 0.0
	_flame = null
	_circle = null
	_threads = null
	_glint = null
	_seals.clear()
	Cutscene.melt(get_tree())
	for node in _still:
		node.visible = true
	player.wardrobe.face.mood = ""
	player.wardrobe.face._hold(0.0)
	player.global_position = _back
	TalkCamera.show_layers(_hidden)
	player.controls_locked = false
	player.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
