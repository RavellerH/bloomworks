extends CanvasLayer
## Minimap (toggle with M). Top-down orthographic view around the player, north-up,
## with blips for townsfolk, quest markers and the town. Wheel zooms.

const OVERLAY := preload("res://scripts/ui/minimap_overlay.gd")
const SIZE := Vector2i(220, 220)
const MARGIN := Vector2(16, 16)
const HEIGHT := 90.0
const ORTHO_SIZE := 90.0
const ORTHO_MIN := 36.0
const ORTHO_MAX := 220.0

var player: Node3D

var _panel: PanelContainer
var _subviewport: SubViewport
var _cam: Camera3D
var _pivot: Node3D
var _overlay: Control
var _ortho := ORTHO_SIZE


func _ready() -> void:
	layer = 2
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -(SIZE.x + MARGIN.x)
	_panel.offset_right = -MARGIN.x
	_panel.offset_top = MARGIN.y
	_panel.offset_bottom = MARGIN.y + SIZE.y
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.12, 0.55)
	style.border_color = Color(0.92, 0.86, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(4)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_panel.add_child(vb)

	var title := Label.new()
	title.text = "Minimap (M)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("f3ecff"))
	title.add_theme_font_size_override("font_size", 14)
	vb.add_child(title)

	_subviewport = SubViewport.new()
	_subviewport.size = SIZE
	_subviewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_subviewport.world_3d = get_viewport().world_3d
	_subviewport.transparent_bg = false
	vb.add_child(_subviewport)

	var frame := Control.new()
	frame.custom_minimum_size = Vector2(SIZE.x - 8, SIZE.y - 28)
	vb.add_child(frame)
	var tex := TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.texture = _subviewport.get_texture()
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	frame.add_child(tex)
	_overlay = OVERLAY.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_overlay)

	_pivot = Node3D.new()
	_subviewport.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = _ortho
	_cam.near = 0.1
	_cam.far = 250.0
	_cam.position = Vector3(0, HEIGHT, 0)
	_cam.rotation_degrees = Vector3(-90, 0, 0)
	_cam.current = true
	_pivot.add_child(_cam)

	visible = "--show-minimap" in OS.get_cmdline_user_args()
	_subviewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible else SubViewport.UPDATE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_minimap"):
		visible = not visible
		_subviewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible else SubViewport.UPDATE_DISABLED
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ortho = clampf(_ortho * 0.85, ORTHO_MIN, ORTHO_MAX)
			_cam.size = _ortho
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ortho = clampf(_ortho / 0.85, ORTHO_MIN, ORTHO_MAX)
			_cam.size = _ortho


func _process(_delta: float) -> void:
	if not visible or player == null:
		return
	_pivot.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)
	_overlay.ortho = _ortho
	_overlay.player = player
	_overlay.npcs = get_tree().get_nodes_in_group("npc")
	_overlay.queue_redraw()
