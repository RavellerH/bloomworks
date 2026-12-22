extends Node
## The player's preferences, kept in the same file as Graphics' picture mode. `store()` writes them;
## the settings screen calls it when it closes.

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"full_screen": false, "vsync": true, "view_angle": 50.0,
	"mouse_speed": 1.0, "invert_y": false,
	"master": 0.8, "music": 0.7, "effects": 0.8,
}
const BUSES := {"master": "Master", "music": "Music", "effects": "Effects"}

var values := DEFAULTS.duplicate()
var _unsaved := false


func _ready() -> void:
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = file.get_value("settings", key, DEFAULTS[key])
	for key in DEFAULTS:
		if values[key] != DEFAULTS[key] or BUSES.has(key):
			_apply(key)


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
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUSES[key]), linear_to_db(values[key]))
	elif key == "full_screen":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values[key] else DisplayServer.WINDOW_MODE_WINDOWED)
	elif key == "vsync":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[key] else DisplayServer.VSYNC_DISABLED)
