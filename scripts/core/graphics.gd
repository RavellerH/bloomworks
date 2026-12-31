extends Node
## Picture quality, switched with F10 and remembered between sessions.
##   Smooth   FSR 2 from 77% size: the calmest when things move. Its second set of pipelines for
##            everything keeps 3.4 GB more of the computer's memory
##   Sharp    every pixel drawn, 4x MSAA
##   Clear    77% size with 4x MSAA: as clean as Smooth in stills, and a little faster
##   Light    67% size and nearer shadows, for older cards
##   Feather  half size, plain light and thinner grass, for laptops without a card of their own
## Whoever draws something that costs much looks at `detail()` and listens for `applied`.

signal changed(mode_name: String)
signal applied

const PATH := "user://settings.cfg"
const MODES := ["Smooth", "Sharp", "Clear", "Light", "Feather"]
const BEFORE := ["Smooth", "Sharp", "Light", "Feather"]   # they were kept by number up to 0.14
## scale and how it is enlarged; soft corners, glow and a blurred distance; how far shadows go, in how
## many steps and how fine; how much of the grass stands and how far off it is seen; how coarse things may get;
## and past how many metres people move in fewer, larger steps.
const DETAIL := {
	"Smooth": {"scale": 0.77, "up": Viewport.SCALING_3D_MODE_FSR2, "ssao": true, "glow": true, "blur": true, "shade": 115.0, "splits": 4, "shadow": 4096, "grass": 1.0, "reach": 1.0, "coarse": 1.0, "calm": 45.0},
	"Sharp": {"scale": 1.0, "up": Viewport.SCALING_3D_MODE_BILINEAR, "ssao": true, "glow": true, "blur": true, "shade": 115.0, "splits": 4, "shadow": 4096, "grass": 1.0, "reach": 1.0, "coarse": 1.0, "calm": 45.0},
	"Clear": {"scale": 0.77, "up": Viewport.SCALING_3D_MODE_FSR, "ssao": true, "glow": true, "blur": true, "shade": 115.0, "splits": 4, "shadow": 2048, "grass": 1.0, "reach": 1.0, "coarse": 1.0, "calm": 45.0},
	"Light": {"scale": 0.67, "up": Viewport.SCALING_3D_MODE_FSR, "ssao": false, "glow": true, "blur": false, "shade": 75.0, "splits": 2, "shadow": 2048, "grass": 0.75, "reach": 0.8, "coarse": 1.6, "calm": 28.0},
	"Feather": {"scale": 0.5, "up": Viewport.SCALING_3D_MODE_FSR, "ssao": false, "glow": false, "blur": false, "shade": 40.0, "splits": 1, "shadow": 2048, "grass": 0.45, "reach": 0.55, "coarse": 3.0, "calm": 18.0},
}

## The most milliseconds the card may take over the title view in Light, for each picture to be the one a
## new player starts with. Clear takes about 1.7 times as long, Sharp 2.1 times, Feather two thirds.
const FITS := [["Sharp", 6.0], ["Clear", 17.0], ["Light", 30.0], ["Feather", INF]]

var mode := 0
var fitted := false    # chosen by `fit`, and not by the player since
var _known := false


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	var kept: String = file.get_value("graphics", "picture", "")
	if kept == "" and file.has_section_key("graphics", "mode"):
		kept = BEFORE[clampi(int(file.get_value("graphics", "mode")), 0, BEFORE.size() - 1)]
		if kept == "Smooth" and OS.get_memory_info().physical < 12 * 1073741824:
			kept = "Clear"
	_known = kept in MODES
	mode = MODES.find(kept if _known else "Light")
	fitted = file.get_value("graphics", "fitted", false)
	_apply()


## The first time the game is opened: times the title view once the shaders are done, and picks the picture by that.
func fit() -> void:
	if _known:
		return
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var made := -1.0
	for i in 15:
		await get_tree().create_timer(2.0).timeout
		if made == Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION):
			break
		made = Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
	var took: Array[float] = []
	for i in 60:
		await get_tree().process_frame
		took.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	RenderingServer.viewport_set_measure_render_time(view, false)
	if _known:
		return
	took.sort()
	set_mode(fitting(took[30]), true)
	print("Picture: %s, for %.1f ms on %s" % [MODES[mode], took[30], RenderingServer.get_video_adapter_name()])


func fitting(took: float) -> int:
	return MODES.find(FITS.filter(func(f: Array) -> bool: return took <= f[1])[0][0])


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


func set_mode(to: int, by_itself := false) -> void:
	mode = to
	fitted = by_itself
	_known = true
	_apply()
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("graphics", "picture", MODES[mode])
	file.set_value("graphics", "fitted", fitted)
	file.save(PATH)


func _apply() -> void:
	var view := get_viewport()
	var look := detail()
	view.scaling_3d_mode = look.up
	view.scaling_3d_scale = look.scale
	# Detail is picked for the size the world is really drawn at, before it is scaled up.
	view.mesh_lod_threshold = float(look.coarse) / look.scale
	view.msaa_3d = Viewport.MSAA_4X if MODES[mode] in ["Sharp", "Clear"] else Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if MODES[mode] in ["Light", "Feather"] else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(look.shadow, true)
	applied.emit()
