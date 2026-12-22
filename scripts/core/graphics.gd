extends Node
## Picture quality, switched with F10 and remembered between sessions.
##   Smooth  FSR 2 from 77% size: as clean as Sharp in stills, and a good deal faster
##   Sharp   every pixel drawn, 4x MSAA
##   Light   FSR 2 from 59% size, for small laptops

signal changed(mode_name: String)

const PATH := "user://settings.cfg"
const MODES := ["Smooth", "Sharp", "Light"]

var mode := 0


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		mode = clampi(int(file.get_value("graphics", "mode", 0)), 0, MODES.size() - 1)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_graphics"):
		set_mode((mode + 1) % MODES.size())
		changed.emit(MODES[mode])


func set_mode(to: int) -> void:
	mode = to
	_apply()
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("graphics", "mode", mode)
	file.save(PATH)


func _apply() -> void:
	var view := get_viewport()
	var sharp: bool = MODES[mode] == "Sharp"
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if sharp else Viewport.SCALING_3D_MODE_FSR2
	view.scaling_3d_scale = {"Smooth": 0.77, "Sharp": 1.0, "Light": 0.59}[MODES[mode]]
	# Detail is picked for the size the world is really drawn at, before it is scaled up.
	view.mesh_lod_threshold = 1.0 / view.scaling_3d_scale
	view.msaa_3d = Viewport.MSAA_4X if sharp else Viewport.MSAA_DISABLED
