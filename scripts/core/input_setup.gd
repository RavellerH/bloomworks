extends Node
## Registers input actions in code so project.godot stays tiny and readable.

const KEYS := {
	"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
	"jump": [KEY_SPACE], "sprint": [KEY_SHIFT],
	"toggle_view": [KEY_V], "rotate_build": [KEY_R], "tool_none": [KEY_Q],
	"build_menu": [KEY_TAB], "interact": [KEY_E], "cycle_material": [KEY_T], "quick_save": [KEY_F5], "quick_load": [KEY_F9],
	"hotbar_1": [KEY_1], "hotbar_2": [KEY_2], "hotbar_3": [KEY_3], "hotbar_4": [KEY_4], "hotbar_5": [KEY_5],
	"hotbar_6": [KEY_6], "hotbar_7": [KEY_7], "hotbar_8": [KEY_8], "hotbar_9": [KEY_9],
	"wardrobe": [KEY_C], "toggle_broom": [KEY_F], "paint_tool": [KEY_P], "fly_down": [KEY_CTRL], "release_mouse": [KEY_ESCAPE],
	"toggle_minimap": [KEY_M], "toggle_bag": [KEY_I], "toggle_help": [KEY_H], "debug_readout": [KEY_F3], "quest_log": [KEY_J],
	"toggle_world_map": [KEY_N], "photo": [KEY_K], "graces": [KEY_G], "spell_wheel": [KEY_ALT], "finder": [KEY_U], "skip_guide": [KEY_BACKSPACE], "nudge": [KEY_L], "quick_build": [KEY_B], "copy_tool": [KEY_X], "undo": [KEY_Z], "redo": [KEY_Y],
	"debug_time_preset": [KEY_F6], "debug_time_freeze": [KEY_F7], "toggle_creative": [KEY_F8], "cycle_graphics": [KEY_F10],
	"debug_time_back": [KEY_BRACKETLEFT], "debug_time_forward": [KEY_BRACKETRIGHT],
}
const MOUSE := { "place": MOUSE_BUTTON_LEFT, "remove": MOUSE_BUTTON_RIGHT }


func _enter_tree() -> void:
	for action in KEYS:
		_ensure(action)
		for k in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	for action in MOUSE:
		_ensure(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE[action]
		InputMap.action_add_event(action, ev)


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
