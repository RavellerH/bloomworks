extends SceneTree
## The mouse pointer: a hand on what can be clicked, an open one on what can be dragged, and the picture
## that suits the computer.

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	var box := Control.new()
	root.add_child(box)
	var button := Button.new()
	var slider := HSlider.new()
	var words := Label.new()
	var own := Button.new()
	own.mouse_default_cursor_shape = Control.CURSOR_HELP
	for c: Control in [button, slider, words, own]:
		box.add_child(c)
	_check(button.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "a hand points at a button")
	_check(slider.mouse_default_cursor_shape == Control.CURSOR_DRAG, "an open hand on a slider")
	_check(words.mouse_default_cursor_shape == Control.CURSOR_ARROW, "an arrow on words")
	_check(own.mouse_default_cursor_shape == Control.CURSOR_HELP, "whatever has one of its own keeps it")
	for shape: int in load("res://scripts/ui/pointer.gd").LOOKS:
		var look: Array = load("res://scripts/ui/pointer.gd").LOOKS[shape]
		_check(ResourceLoader.exists("res://assets/ui/cursors/%s.png" % look[0]), "%s is drawn" % look[0])

	var g: Node = root.get_node("Graphics")
	var last := -1
	for took: float in [2.0, 6.5, 20.0, 60.0]:
		var fits: int = g.fitting(took)
		_check(fits > last, "a slower card gets a lighter picture (%s at %.1f ms)" % [g.MODES[fits], took])
		_check(g.MODES[fits] != "Smooth", "and never the one that needs so much memory")
		last = fits

	if _failures.is_empty():
		print("PASS test_pointer")
	else:
		for failure in _failures:
			print("FAIL ", failure)
	quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
