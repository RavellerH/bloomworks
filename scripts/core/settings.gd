extends Node
## The player's preferences, kept in the same file as Graphics' picture mode. `store()` writes them;
## the settings screen calls it when it closes.

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"full_screen": false, "window": Vector2i.ZERO, "interface": 1.0, "vsync": true, "view_angle": 50.0,
	"mouse_speed": 1.0, "invert_y": false,
	"quiet_caves": false,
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
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUSES[key]), linear_to_db(values[key]))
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
