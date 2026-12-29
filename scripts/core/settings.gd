extends Node
## The player's preferences, kept in the same file as Graphics' picture mode. `store()` writes them;
## the settings screen calls it when it closes.

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"full_screen": false, "window": Vector2i.ZERO, "interface": 1.0, "vsync": true, "view_angle": 50.0,
	"mouse_speed": 1.0, "invert_y": false, "camera_ease": 0.35, "talk_view": 1, "day_span": 1,
	"quiet_caves": false, "tips": true, "stuck_signs": true,
	"bright": 1.0, "contrast": 1.0, "colour": 1.0, "warmth": 0.0, "nights": 1.0, "glow": 1.0, "haze": 1.0, "shade": 1, "distance_blur": true,
	"master": 0.8, "music": 0.7, "effects": 0.8, "surroundings": 0.8, "workshop": 0.7, "voices": 0.8, "soften": true,
}
const BUSES := {"master": "Master", "music": "Music", "effects": "Effects", "surroundings": "Air", "workshop": "Works", "voices": "Voices"}
## Every bus but Master, and the one it goes through. Around is the world itself: under water and in caves it changes.
const THROUGH := {"Music": "Master", "Effects": "Master", "Around": "Effects", "Air": "Around", "Works": "Around", "Voices": "Effects"}
const TRIM := {"effects": -4.0}   # how far under full the loudest setting is

var values := DEFAULTS.duplicate()
var _unsaved := false


func _ready() -> void:
	for bus: String in THROUGH:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, THROUGH[bus])
	var press := AudioEffectCompressor.new()
	press.threshold = -24.0
	press.ratio = 4.0
	press.attack_us = 2000.0
	press.release_ms = 220.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effects"), press)
	var top := AudioEffectHardLimiter.new()
	top.ceiling_db = -3.0
	AudioServer.add_bus_effect(0, top)
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = file.get_value("settings", key, DEFAULTS[key])
		if not file.has_section_key("settings", "day_span"):      # once called day_length, and shorter by itself
			values.day_span = maxi(int(file.get_value("settings", "day_length", 0)), DEFAULTS.day_span)
		values.day_span = clampi(int(values.day_span), 0, 2)      # Town.DAYS
	for key in DEFAULTS:
		if values[key] != DEFAULTS[key] or BUSES.has(key):
			_apply(key)
	if values.window == Vector2i.ZERO:
		_fit_window()


## Shrinks the window to the screen on smaller laptops; the interface scales along with it.
func _fit_window() -> void:
	var room := DisplayServer.screen_get_usable_rect()
	var size := DisplayServer.window_get_size()
	if DisplayServer.get_name() == "headless" or values.full_screen or (size.x <= room.size.x and size.y + 40 <= room.size.y):
		return
	var k := minf(room.size.x / float(size.x), (room.size.y - 40) / float(size.y)) * 0.96
	DisplayServer.window_set_size(Vector2i(Vector2(size) * k))
	DisplayServer.window_set_position(room.position + (room.size - DisplayServer.window_get_size()) / 2 + Vector2i(0, 16))


func put(key: String, value: Variant) -> void:
	values[key] = value
	_unsaved = true
	_apply(key)
	changed.emit()


func store() -> void:
	if not _unsaved:
		return
	_unsaved = false
	var file := ConfigFile.new()
	file.load(PATH)
	for key in values:
		file.set_value("settings", key, values[key])
	file.save(PATH)


func _apply(key: String) -> void:
	if BUSES.has(key):
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUSES[key]), linear_to_db(values[key]) + float(TRIM.get(key, 0.0)))
	elif key == "soften":
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Effects"), 0, values[key])
	elif key == "full_screen":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values[key] else DisplayServer.WINDOW_MODE_WINDOWED)
		if not values[key]:
			_apply("window")
	elif key == "window" and not values.full_screen and values.window != Vector2i.ZERO:
		var room := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_size(values.window)
		DisplayServer.window_set_position((room.position + (room.size - values.window) / 2).max(room.position + Vector2i(0, 32)))
	elif key == "interface":
		get_tree().root.content_scale_factor = values.interface
	elif key == "vsync":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[key] else DisplayServer.VSYNC_DISABLED)
