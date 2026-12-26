class_name Rituals
extends CanvasLayer
## Time to herself: the dressing table (brush, make-up, scent, something soft for the night) and a bath
## with bubbles up to the chin. It makes nothing and costs nothing. People notice, the same day.

const SCENTS := {"lavender": ["Lavender", "b79cf0"], "rose": ["Wild rose", "ff9cc0"], "moonpetal": ["Moonpetal", "dfe0ff"], "orange": ["Orange peel", "ffb866"], "sea": ["Sea air", "9fe6e0"], "smoke": ["Woodsmoke and honey", "e8b46a"]}
const BRUSHED := ["A hundred strokes. By the end of it you've stopped counting", "It crackles, and shines, and lies down", "The knots go, and some of the day goes with them"]
const BATH := ["Up to the chin in bubbles. Nobody is going to knock", "The candle leans one way, and then the other", "The duck has been everywhere. It isn't in a hurry, either", "Your fingers have gone like walnuts. It's worth it"]
## Something soft for the evening; whatever she has on at night the first time she changes it is kept.
const NIGHT := {"hat": ["nightcap", "ffffff", "ffffff"], "top": ["robe", "f3e4f7", "e8bd62"], "legs": ["bare", "ffffff", "ffffff"], "feet": ["ankle", "ffd1e6", "ffffff"]}
## Under all those bubbles, where nobody sees it: slim enough for the tub.
const TUB := {"top": ["vest", "ffffff", "ffffff"], "skirt": ["breeches", "ffffff", "ffffff"]}
const MIRROR := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D seen : source_color, filter_linear, repeat_disable;
void fragment() { ALBEDO = texture(seen, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y)).rgb * vec3(0.96, 0.97, 1.0); }"""

const PUBLIC := -2

static var _did := {}            # what -> the day she did it
static var scent := ""

var player: CharacterBody3D
var build: Node
var closet: Node
var night := false               # in her night things
var _looks := {}                 # "day" and "night"
var _at := -1                    # which piece of furniture, or -1
var _use := ""
var _camera: Camera3D
var _panel: PanelContainer
var _rows: VBoxContainer
var _view: SubViewport
var _seen: Camera3D
var _glass: MeshInstance3D
var _foam: Node3D
var _steam: CPUParticles3D
var _air: CPUParticles3D
var _sound: AudioStreamPlayer
var _hidden: Array[CanvasLayer] = []
var _line := 0.0
var _said := 0


static func shows(what: String) -> bool:
	return int(_did.get(what, 0)) == Town.day()


func _ready() -> void:
	layer = 5
	visible = false
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_camera.far = 2000.0
	add_child(_camera)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(16.0, 18))
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -22
	add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	_panel.add_child(_rows)
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -14.0
	add_child(_sound)
	_air = CPUParticles3D.new()   # her scent, a petal at a time
	_air.amount = 5
	_air.lifetime = 3.2
	_air.local_coords = false
	_air.position.y = 1.0
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_air.emission_sphere_radius = 0.35
	_air.gravity = Vector3(0, 0.05, 0)
	_air.initial_velocity_max = 0.15
	_air.spread = 180.0
	_air.scale_amount_min = 0.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	_air.color_ramp = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.045, 0.045)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = SeasonView._shape(true)
	dot.material = paint
	_air.mesh = dot
	_air.emitting = false
	player.add_child(_air)
	set_process(true)


# ---- sitting down to it ----

func begin(id: int) -> void:
	_sit(id, Decor.items[id])


## A tub that isn't hers, and that nobody can carry off: the one in the bath house.
func bathe(pos: Vector3, yaw: float) -> void:
	_sit(PUBLIC, {"type": "bubble_bath", "pos": pos, "yaw": yaw})


func _sit(id: int, it: Dictionary) -> void:
	Cutscene.melt(get_tree())
	_at = id
	_use = Decor.ITEMS[it.type].use
	var turn := Basis(Vector3.UP, it.yaw)
	var hips: Vector3 = it.pos + turn * Decor.ITEMS[it.type].seat
	if player.first_person:
		player.set_first_person(false)
	if _use == "vanity":
		player.rest("sit", it.pos + turn * Vector3(0, 0, 0.34), it.yaw, hips)
		player._rise = turn * Vector3(0.75, 0, 0.45)
		_camera.look_at_from_position(it.pos + turn * Vector3(0.74, 1.50, 1.38), it.pos + turn * Vector3(0.0, 1.17, -0.3))
		_hang_glass(it.pos, turn)
		_hat(false)
	else:
		_looks[_now()] = player.wardrobe.look.duplicate(true)
		var bare: Dictionary = player.wardrobe.look.duplicate(true)
		for slot: String in ["hat", "back", "neck", "eyes", "extra", "hands"]:
			bare[slot] = ["none", "ffffff", "ffffff"]
		player.wear(Wardrobe.whole(bare.merged(TUB, true)))
		player.rest("sit", it.pos + turn * Vector3(-0.22, 0, 0), it.yaw - PI / 2.0, hips)
		player._rise = turn * Vector3(0, 0, 1.0)
		player._poise.seated = true
		_camera.look_at_from_position(it.pos + turn * Vector3(0.95, 1.40, 1.55), it.pos + turn * Vector3(-0.10, 0.92, 0))
		_run_bath(it.pos, turn)
	player.controls_locked = true
	_hidden = TalkCamera.hide_layers(get_parent(), self)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_camera.make_current()
	_fill()


func end() -> void:
	if _at == -1:
		return
	Cutscene.melt(get_tree())
	_hat(true)
	if _use == "bath":
		_did["bathed"] = Town.day()
		player.soaked = 0.0
		player.wear(_looks[_now()])
	_at = -1
	_use = ""
	visible = false
	for node: Node in [_view, _glass, _foam, _steam]:
		if node:
			node.queue_free()
	_view = null
	_glass = null
	_foam = null
	_steam = null
	_sound.stop()
	TalkCamera.show_layers(_hidden)
	player.controls_locked = false
	player.stand_up()
	player.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _now() -> String:
	return "night" if night else "day"


## What she really has on, for the save: not what is under the bubbles.
func day_look() -> Dictionary:
	return _looks[_now()] if _use == "bath" else player.wardrobe.look


func _unhandled_input(event: InputEvent) -> void:
	if _at == -1 or closet.visible:
		return
	if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		end()
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_air.emitting = shows("scent") and scent != ""
	if _at == -1:
		return
	if _at != PUBLIC and not Decor.items.has(_at) or player.resting == "":   # carried off, or loaded another day
		end()
		return
	if _seen and _glass:
		_reflect()
	if _use == "bath":
		_line -= delta
		if _line <= 0.0:
			_line = 7.0
			build.say(BATH[_said % BATH.size()])
			_said += 1


# ---- the mirror ----

## A real one: a second camera looks out of the glass.
func _hang_glass(at: Vector3, turn: Basis) -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(get_viewport().get_visible_rect().size * 0.6)
	_view.world_3d = player.get_world_3d()
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_seen = Camera3D.new()
	_seen.fov = _camera.fov
	_view.add_child(_seen)
	_seen.current = true
	_glass = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.40
	disc.bottom_radius = 0.40
	disc.height = 0.004
	disc.radial_segments = 48
	_glass.mesh = disc
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = MIRROR
	paint.set_shader_parameter("seen", _view.get_texture())
	_glass.material_override = paint
	_glass.layers = 1 << 9
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seen.cull_mask &= ~(1 << 9)
	_camera.cull_mask |= 1 << 9
	get_parent().add_child(_glass)
	_glass.global_transform = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.94, 1, 1.22)), at + turn * Vector3(0, 1.32, -0.505))


## Off it comes, at the mirror.
func _hat(on: bool) -> void:
	for node: Node3D in player.wardrobe._worn.get("hat", []):
		node.visible = on


func _reflect() -> void:
	var middle := _glass.global_position
	var out := _glass.global_basis.y.normalized()
	var from := _camera.global_transform
	var flip := func(v: Vector3) -> Vector3: return v - out * 2.0 * v.dot(out)
	var basis := Basis(-flip.call(from.basis.x), flip.call(from.basis.y), flip.call(from.basis.z))
	_seen.global_transform = Transform3D(basis, middle + flip.call(from.origin - middle))
	_seen.near = maxf((middle - _seen.global_position).dot(-_seen.global_basis.z) + 0.20, 0.05)   # nothing from behind the glass


# ---- the bath ----

func _run_bath(at: Vector3, turn: Basis) -> void:
	_foam = DecorView.model("bath_foam")
	get_parent().add_child(_foam)
	_foam.global_transform = Transform3D(turn, at)
	_steam = CPUParticles3D.new()
	_steam.amount = 26
	_steam.lifetime = 4.0
	_steam.preprocess = 4.0
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam.emission_box_extents = Vector3(0.6, 0.05, 0.35)
	_steam.direction = Vector3.UP
	_steam.gravity = Vector3(0, 0.04, 0)
	_steam.initial_velocity_min = 0.08
	_steam.initial_velocity_max = 0.2
	_steam.scale_amount_min = 0.6
	_steam.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	_steam.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	puff.material = _air.mesh.material
	_steam.mesh = puff
	get_parent().add_child(_steam)
	_steam.global_transform = Transform3D(turn, at + Vector3(0, 0.85, 0))
	Sound.play("pour", -8.0)
	_sound.stream = Sound.stream("bath", true)
	_sound.play()
	_line = 1.5


# ---- what there is to do ----

func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	if _use == "bath":
		_row([["Get out, all pink", end]])
		return
	_row([["Brush her hair", _brush], ["Make-up", _make_up], ["Dress for the day" if night else "Something soft for the night", _change], ["Get up", end]])
	var row := []
	for id: String in SCENTS:
		row.append([SCENTS[id][0], _spray.bind(id), shows("scent") and scent == id])
	_row(row, "Scent")


func _row(buttons: Array, words := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if words != "":
		row.add_child(UiKit.label(words, 14, UiKit.INK_SOFT))
	for entry: Array in buttons:
		var on: bool = entry.size() > 2 and entry[2]
		var b := Button.new()
		b.text = entry[0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if on or state == "hover" else Color("e3cfa6"), 10, 2, 9.0))
		b.pressed.connect(entry[1])
		row.add_child(b)
	_rows.add_child(row)


func _brush() -> void:
	player.grace("brush")
	Sound.play("hairbrush", -8.0)
	_did["brushed"] = Town.day()
	build.say(BRUSHED.pick_random())


func _spray(id: String) -> void:
	scent = id
	_did["scent"] = Town.day()
	_tint(id)
	player.grace("hair")
	Sound.play("spray", -8.0)
	build.say("%s. It will stay with you all day" % SCENTS[id][0])
	_fill()


func _tint(id: String) -> void:
	_air.color = Color(SCENTS[id][1]) if SCENTS.has(id) else Color.WHITE


func _make_up() -> void:
	var back := _at
	end()
	player._model.rotation.y += PI   # her back to the glass, so that there is room to look at her
	closet.open(false, "make_up")
	await closet.visibility_changed
	await get_tree().process_frame
	if Decor.items.has(back) and not player.controls_locked:
		begin(back)


## Night things and day things: each is as she last left it.
func _change() -> void:
	_looks[_now()] = player.wardrobe.look.duplicate(true)
	night = not night
	if not _looks.has(_now()):
		var soft: Dictionary = player.wardrobe.look.duplicate(true)
		for slot: String in ["back", "neck", "eyes", "extra", "hands"]:
			soft[slot] = ["none", "ffffff", "ffffff"]
		_looks[_now()] = Wardrobe.whole(soft.merged(NIGHT, true))
	player.wear(_looks[_now()])
	_hat(false)
	Sound.play("cloth", -8.0)
	build.say("Something soft. The day can wait outside" if night else "Dressed, and ready for whoever is out there")
	_fill()


func to_save() -> Dictionary:
	return {"did": _did.duplicate(), "scent": scent, "night": night, "looks": _looks.duplicate(true)}


func from_save(data: Dictionary) -> void:
	end()
	_did = {}
	for what: String in data.get("did", {}):
		_did[what] = int(data.did[what])
	scent = str(data.get("scent", "")) if SCENTS.has(str(data.get("scent", ""))) else ""
	_tint(scent)
	night = bool(data.get("night", false))
	_looks = {}
	for when: String in data.get("looks", {}):
		_looks[when] = Wardrobe.whole(data.looks[when])
