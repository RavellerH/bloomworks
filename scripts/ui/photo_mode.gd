class_name PhotoMode
extends CanvasLayer
## The camera (K). The world holds its pose: she stands how she is asked to, the lens goes round her, and
## what is taken goes into the scrapbook. Drag to go round, scroll to come closer, W A S D to move the frame.

## A sheet over the whole picture in one of the TONES.
static func sheet(tone: String) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(TONE)
	mat.set_shader_parameter("tone", TONES.keys().find(tone))
	rect.material = mat
	return rect


## What she does -> the clip (see ual_standard.glb). "" leaves her as she was.
const POSES := {"": "As she was", "ual/Idle": "At ease", "ual/Idle_Talking": "Chatting", "ual/Dance": "Dancing", "ual/Walk_Formal": "A stroll", "ual/Sitting_Idle": "Sitting", "ual/Fixing_Kneeling": "Kneeling", "ual/Spell_Simple_Idle": "Casting", "ual/Idle_Torch": "Holding up a light", "ual/Crouch_Idle": "Peeking",
	"grace/curtsy": "Curtsy", "grace/twirl": "Arms out", "grace/kiss": "A kiss", "grace/hair": "Hair back", "grace/heart": "Hand on heart", "grace/hem": "Skirt in hand"}
const FACES := {"": "As she is", "smile": "A small smile", "grin": "Sunny", "joy": "Laughing", "wink": "A wink", "oh": "Oh!", "soft": "Gentle", "sleepy": "Dreaming"}
const TONES := {"": "Plain", "warm": "Golden", "dream": "Dreamy", "moon": "Moonlit", "old": "Old paper"}
const TONE := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform int tone = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float light = dot(c, vec3(0.30, 0.59, 0.11));
	vec2 q = SCREEN_UV - 0.5;
	float edge = smoothstep(0.35, 0.85, length(q));
	if (tone == 1) {
		c = mix(c, c * vec3(1.12, 1.0, 0.80) + vec3(0.03, 0.01, 0.0), 0.85);
	} else if (tone == 2) {
		vec3 haze = vec3(0.0);
		for (int i = 0; i < 40; i++) {
			float a = float(i) * 2.39996;
			haze += texture(screen, SCREEN_UV + vec2(cos(a), sin(a)) * sqrt(float(i) + 0.5) * 2.6 * SCREEN_PIXEL_SIZE).rgb;
		}
		haze /= 40.0;
		c = mix(c, 1.0 - (1.0 - c) * (1.0 - haze * 0.55), 0.75) * vec3(1.03, 0.97, 1.03);
		c = mix(c, vec3(1.0, 0.90, 0.95), edge * 0.35);
	} else if (tone == 3) {
		c = mix(c, vec3(light) * vec3(0.72, 0.84, 1.22), 0.62) * 0.94;
		c *= 1.0 - edge * 0.45;
	} else if (tone == 4) {
		c = mix(c, vec3(light) * vec3(1.10, 0.95, 0.74) + vec3(0.06, 0.045, 0.02), 0.88);
		c *= 1.0 - edge * 0.40;
	}
	COLOR = vec4(c, 1.0);
}"""

signal struck(pose: String)

## Who can come into the picture: friends who are near by. Then what they do in it.
const FRIEND := 4            # hearts
const ABOUT := 45.0
const MOST := 3
const THEY := {"": "At ease", "wave": "Waving", "giggle": "Giggling", "heart": "Hand on heart", "cheer": "Hurrah!", "bow": "A bow", "look": "Looking away", "ual/Dance": "Dancing"}
const PLACES := [Vector3(0.74, 0, 0.10), Vector3(-0.74, 0, 0.10), Vector3(1.42, 0, 0.34)]   # to her side, and a little behind

var player: CharacterBody3D
var build: Node
var _beside := {}            # id -> where they were
var _they := ""
var _camera: Camera3D
var _tone: ColorRect
var _panel: PanelContainer
var _rows: VBoxContainer
var _flash: ColorRect
var _tip: Control
var _yaw := 0.0
var _pitch := -0.05
var _far := 2.6
var _shift := Vector3.ZERO
var _drag := false
var _pose := ""
var _face := ""
var _hidden: Array[CanvasLayer] = []
var _mouse := Input.MOUSE_MODE_CAPTURED
var _first_person := false
var _busy := false


func _ready() -> void:
	layer = 7
	visible = false
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_camera.far = 3000.0
	add_child(_camera)
	_tone = ColorRect.new()
	_tone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var film := ShaderMaterial.new()
	film.shader = Shade.of(TONE)
	_tone.material = film
	_tone.visible = false
	_tone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tone)
	var grab := Control.new()
	grab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grab.mouse_default_cursor_shape = Control.CURSOR_DRAG
	grab.gui_input.connect(_on_drag)
	add_child(grab)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(14.0, 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -18
	add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	_panel.add_child(_rows)
	_tip = UiKit.key_row([["Drag", "Go round her"], ["Scroll", "Closer"], ["W A S D", "Move the frame"], ["Space", "Take it"], ["K", "Put it away"]], 14)
	_tip.position = Vector2(26, 20)
	for c in _tip.get_children():
		if c is Label:
			c.add_theme_color_override("font_outline_color", UiKit.CREAM)
			c.add_theme_constant_override("outline_size", 8)
	add_child(_tip)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.98, 0.94, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	set_process(false)


func open() -> void:
	if visible or player.controls_locked or build.menu_open:
		return
	_first_person = player.first_person
	if _first_person:
		player.set_first_person(false)
	_yaw = player._model.rotation.y + PI + 0.35
	_pitch = -0.06
	_far = 2.6
	_shift = Vector3.ZERO
	_pose = ""
	_face = ""
	_they = ""
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	_hidden = TalkCamera.hide_layers(get_parent(), self)
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	set_process(true)
	_process(0.0)
	_camera.make_current()
	_set_tone("")
	_names(false)
	_fill()


func close() -> void:
	if not visible or _busy:
		return
	visible = false
	set_process(false)
	_names(true)
	for id: String in _beside.keys():
		_send_back(id)
	player.strike("")
	player.wardrobe.face.mood = ""
	player.wardrobe.face._hold(0.0)
	player.controls_locked = false
	player.camera.make_current()
	TalkCamera.show_layers(_hidden)
	Input.mouse_mode = _mouse
	if _first_person:
		player.set_first_person(true)


## Nobody's name floats over them in a picture.
func _names(on: bool) -> void:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		for words: Label3D in [npc._label, npc._marker]:
			words.transparency = 0.0 if on else 1.0


func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	if not player.flying and not player.swimming and player.resting == "":
		_row("Pose", POSES, _pose, func(id: String):
			_pose = id
			player.strike(id)
			struck.emit(id))
	_row("Face", FACES, _face, func(id: String):
		_face = id
		player.wardrobe.face.mood = id
		player.wardrobe.face._hold(0.0))
	var friends := _friends()
	if not friends.is_empty() and not player.flying and not player.swimming and player.resting == "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_rows.add_child(row)
		var l := UiKit.label("With", 14, UiKit.INK_SOFT)
		l.custom_minimum_size.x = 44
		row.add_child(l)
		for npc: Node3D in friends:
			row.add_child(_chip(Town.NPCS[npc.id].name.get_slice(" ", 0) if npc.id != "bramble" else "Oma Bramble", _beside.has(npc.id), func():
				if _beside.has(npc.id):
					_send_back(npc.id)
				elif _beside.size() < MOST:
					_beside[npc.id] = npc.global_position
				_arrange()))
	if not _beside.is_empty():
		_row("They", THEY, _they, func(id: String):
			_they = id
			_arrange())
	_row("Light", TONES, _now_tone(), _set_tone)
	var take := Button.new()
	take.text = "Take the picture"
	take.custom_minimum_size = Vector2(220, 42)
	take.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	take.pressed.connect(shoot)
	_rows.add_child(take)


func _row(text: String, styles: Dictionary, now: String, pick: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_rows.add_child(row)
	var l := UiKit.label(text, 14, UiKit.INK_SOFT)
	l.custom_minimum_size.x = 44
	row.add_child(l)
	for id: String in styles:
		row.add_child(_chip(styles[id], id == now, pick.bind(id)))


func _chip(text: String, on: bool, pick: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if on or state == "hover" else Color("e3cfa6"), 10, 2, 7.0))
	b.pressed.connect(func():
		pick.call()
		_fill())
	return b


## Friends near enough to be called over, the nearest first, and whoever is in the picture already.
func _friends() -> Array:
	var out := get_tree().get_nodes_in_group("npc").filter(func(n: Node3D) -> bool: return _beside.has(n.id) or (int(Town.friendship.get(n.id, 0)) >= FRIEND and n.arrived() and not Town.indoors(n._place) and n.global_position.distance_to(player.global_position) < ABOUT))
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _beside.get(a.id, a.global_position).distance_to(player.global_position) < _beside.get(b.id, b.global_position).distance_to(player.global_position))
	return out.slice(0, 6)


func _person(id: String) -> Node3D:
	return get_tree().get_nodes_in_group("npc").filter(func(n: Node3D) -> bool: return n.id == id)[0]


## Everybody in the picture on either side of her, turned a little towards her.
func _arrange() -> void:
	var front: Vector3 = -player._model.global_basis.z.slide(Vector3.UP).normalized()
	var right := front.cross(Vector3.UP)
	var i := 0
	for id: String in _beside:
		var at: Vector3 = player.global_position + right * PLACES[i].x * (0.85 if Town.NPCS[id].has("size") else 1.0) - front * PLACES[i].z
		var npc := _person(id)
		at.y = npc._ground_at(at.x, at.z, player.global_position.y + 0.3)
		npc.smile_for(at, front - right * signf(PLACES[i].x) * 0.22, _they)
		npc._label.transparency = 1.0
		i += 1


func _send_back(id: String) -> void:
	_person(id).step_out(_beside[id])
	_beside.erase(id)


func _set_tone(id: String) -> void:
	_tone.visible = id != ""
	_tone.material.set_shader_parameter("tone", TONES.keys().find(id))


func _now_tone() -> String:
	return TONES.keys()[int(_tone.material.get_shader_parameter("tone"))] if _tone.visible else ""


## Everything but the picture goes away for a moment.
func shoot() -> void:
	if _busy:
		return
	_busy = true
	_panel.visible = false
	_tip.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	Sound.play("shutter", -4.0)
	_flash.color.a = 0.9
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	if image:
		var where := Memories.place_at(player.global_position)
		Memories.keep(image, "", where)
		build.say("In your scrapbook. That makes %d" % Memories.photos.size())
	_panel.visible = true
	_tip.visible = true
	_busy = false


func _unhandled_input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("photo") or event.is_action_pressed("release_mouse"):
			close()
		elif event.is_action_pressed("jump"):
			shoot()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("photo"):
		open()
		get_viewport().set_input_as_handled()


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_far = clampf(_far * (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.9), 0.7, 14.0)
	elif event is InputEventMouseMotion and _drag:
		_yaw -= event.relative.x * 0.008
		_pitch = clampf(_pitch - event.relative.y * 0.005, -1.2, 0.7)


func _process(delta: float) -> void:
	var slide := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	_shift += _camera.global_basis * Vector3(slide.x, slide.y, 0) * delta * clampf(_far * 0.5, 0.5, 4.0)
	_shift = _shift.limit_length(6.0)
	var middle := player.global_position + Vector3(0, lerpf(1.28, 0.95, smoothstep(1.2, 4.0, _far)), 0) + _shift
	var way := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3(0, 0, 1)
	var spot := middle + way * _far
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, spot, 1, [player.get_rid()]))
	if not hit.is_empty():
		spot = middle + (hit.position - middle) * 0.92
	_camera.look_at_from_position(spot, middle)
