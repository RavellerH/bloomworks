extends Node
## Picture quality, switched with F10 and remembered between sessions.
##   Smooth   FSR 2 from 77% size: as clean as Sharp in stills, and a good deal faster
##   Sharp    every pixel drawn, 4x MSAA
##   Light    67% size and nearer shadows, for older cards
##   Feather  half size, plain light and thinner grass, for laptops without a card of their own
## Whoever draws something that costs much looks at `detail()` and listens for `applied`.

signal changed(mode_name: String)
signal applied

const PATH := "user://settings.cfg"
const MODES := ["Smooth", "Sharp", "Light", "Feather"]
## scale and how it is enlarged; soft corners, glow and a blurred distance; how far shadows go, in how
## many steps and how fine; how much of the grass stands and how far off it is seen; how coarse things may get;
## and past how many metres people move in fewer, larger steps.
const DETAIL := {
	"Smooth": {"scale": 0.77, "up": Viewport.SCALING_3D_MODE_FSR2, "ssao": true, "glow": true, "blur": true, "shade": 115.0, "splits": 4, "shadow": 4096, "grass": 1.0, "reach": 1.0, "coarse": 1.0, "calm": 45.0},
	"Sharp": {"scale": 1.0, "up": Viewport.SCALING_3D_MODE_BILINEAR, "ssao": true, "glow": true, "blur": true, "shade": 115.0, "splits": 4, "shadow": 4096, "grass": 1.0, "reach": 1.0, "coarse": 1.0, "calm": 45.0},
	"Light": {"scale": 0.67, "up": Viewport.SCALING_3D_MODE_FSR, "ssao": false, "glow": true, "blur": false, "shade": 75.0, "splits": 2, "shadow": 4096, "grass": 0.75, "reach": 0.8, "coarse": 1.6, "calm": 28.0},
	"Feather": {"scale": 0.5, "up": Viewport.SCALING_3D_MODE_FSR, "ssao": false, "glow": false, "blur": false, "shade": 40.0, "splits": 1, "shadow": 2048, "grass": 0.45, "reach": 0.55, "coarse": 3.0, "calm": 18.0},
}

var mode := 0


func _ready() -> void:
	var file := ConfigFile.new()
	var known := file.load(PATH) == OK and file.has_section_key("graphics", "mode")
	if known:
		mode = clampi(int(file.get_value("graphics", "mode", 0)), 0, MODES.size() - 1)
	elif RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		mode = MODES.find("Feather")   # the first time on a laptop that shares its memory
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_graphics"):
		set_mode((mode + 1) % MODES.size())
		changed.emit(MODES[mode])


func detail() -> Dictionary:
	return DETAIL[MODES[mode]]


## Moves somebody's animation on: every frame close by, every third one farther off, where nobody can
## tell. `state` keeps what has been saved up.
func animate(anim: AnimationPlayer, delta: float, away: float, state: Array) -> void:
	var saving: bool = away > detail().calm
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if saving else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if not saving:
		state[0] = 0.0
		return
	state[0] += delta
	if (Engine.get_process_frames() + anim.get_instance_id() / 64) % 3 == 0:
		anim.advance(state[0])
		state[0] = 0.0


func set_mode(to: int) -> void:
	mode = to
	_apply()
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("graphics", "mode", mode)
	file.save(PATH)


func _apply() -> void:
	var view := get_viewport()
	var look := detail()
	view.scaling_3d_mode = look.up
	view.scaling_3d_scale = look.scale
	# Detail is picked for the size the world is really drawn at, before it is scaled up.
	view.mesh_lod_threshold = float(look.coarse) / look.scale
	view.msaa_3d = Viewport.MSAA_4X if MODES[mode] == "Sharp" else Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if look.up == Viewport.SCALING_3D_MODE_FSR else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(look.shadow, true)
	applied.emit()
