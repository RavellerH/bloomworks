extends Node
## The mouse pointer: an arrow with a star, a hand that points at whatever can be clicked, and one that
## takes hold of what can be dragged. Drawn by tools/make_cursors.py, and as large as the window asks for.

const LOOKS := {
	Input.CURSOR_ARROW: ["arrow", Vector2(0.09, 0.08)],
	Input.CURSOR_POINTING_HAND: ["point", Vector2(0.36, 0.08)],
	Input.CURSOR_DRAG: ["open", Vector2(0.48, 0.5)],
	Input.CURSOR_CAN_DROP: ["hold", Vector2(0.48, 0.5)],
	Input.CURSOR_MOVE: ["hold", Vector2(0.48, 0.5)],
}
const SMALLEST := 32
const LARGEST := 80

var _size := 0
var _drawn := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_shape)
	if DisplayServer.get_name() == "headless":
		set_process_input(false)
		return
	get_window().size_changed.connect(_fit)
	_fit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_show(Input.CURSOR_DRAG, Input.CURSOR_CAN_DROP if event.pressed else Input.CURSOR_DRAG)


static func _shape(node: Node) -> void:
	if node is Control and node.mouse_default_cursor_shape == Control.CURSOR_ARROW:
		if node is BaseButton:
			node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		elif node is Slider:
			node.mouse_default_cursor_shape = Control.CURSOR_DRAG


func _fit() -> void:
	var size := clampi(roundi(get_window().size.y / 24.0 / 4.0) * 4, SMALLEST, LARGEST)
	if size == _size:
		return
	_size = size
	for shape: int in LOOKS:
		var image: Image = load("res://assets/ui/cursors/%s.png" % LOOKS[shape][0]).get_image()
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_drawn[shape] = ImageTexture.create_from_image(image)
		_show(shape, shape)


func _show(shape: int, look: int) -> void:
	Input.set_custom_mouse_cursor(_drawn[look], shape, LOOKS[look][1] * _size)
