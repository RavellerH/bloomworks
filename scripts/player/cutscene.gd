class_name Cutscene
extends Camera3D
## Plays short scenes in the live world: a list of camera moves with captions between the cinema
## bars. The world, the factory and the witch's outfit are whatever they are at that moment.
## E, Space, click or Esc skips to the end; every shot's action still happens.
##
## A shot: {from, to: camera positions, look, look_to: what it faces, time: seconds, fov, text,
## at: when `act` (a Callable) runs, in seconds, roll, roll_to: how far over the camera is, in degrees}.

signal ended

const GO_BACK := 0.9

var player: CharacterBody3D
var dialogue: CanvasLayer
var _shots: Array = []
var _index := -1
var _time := 0.0
var _acted := false
var _hidden: Array[CanvasLayer] = []
var _leaving := 0.0          # a last moment of it, on the way back to her
var _left_at := Transform3D()
var keep_at := 1             # the shot it is taken in
var kept := ""               # what to write under a picture of it for the scrapbook; "" for none


func _ready() -> void:
	far = 3000.0
	set_process(false)


func playing() -> bool:
	return _index >= 0


func play(shots: Array) -> void:
	_shots = shots
	_index = 0
	_leaving = 0.0
	_time = 0.0
	_acted = false
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	_hidden = TalkCamera.hide_layers(get_parent(), dialogue)
	_name_them(false)
	_frame()
	make_current()
	dialogue.caption(_shots[0].get("text", ""))
	set_process(true)


func _input(event: InputEvent) -> void:
	if not playing() or event is InputEventMouseMotion:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		for action in ["interact", "place", "jump", "ui_cancel", "release_mouse"]:
			if event.is_action_pressed(action) and not event.is_echo() and (_index > 0 or _time > 1.5):
				_skip()
				return


## A picture for the scrapbook, without the bars and what is written on them.
func _keep() -> void:
	var words := kept
	kept = ""
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image:
		var bar := int(image.get_height() * dialogue.BAR) + 2
		Memories.keep(image.get_region(Rect2i(0, bar, image.get_width(), int(image.get_height() * 0.80) - bar)), words, Memories.place_at(global_position))


func _skip() -> void:
	kept = ""
	for i in range(_index, _shots.size()):
		if _shots[i].has("act") and not (i == _index and _acted):
			_shots[i].act.call()
	_stop()


func _process(delta: float) -> void:
	if _index < 0:
		_go_back(delta)
		return
	_time += delta
	var shot: Dictionary = _shots[_index]
	if shot.has("act") and not _acted and _time >= shot.get("at", 0.0):
		_acted = true
		shot.act.call()
	if kept != "" and _index == mini(keep_at, _shots.size() - 1) and _time >= shot.time * 0.6:
		_keep()
	if _time >= shot.time:
		_index += 1
		_time = 0.0
		_acted = false
		if _index >= _shots.size():
			_stop()
			return
		dialogue.caption(_shots[_index].get("text", ""))
	_frame()


func _frame() -> void:
	var shot: Dictionary = _shots[_index]
	var t := smoothstep(0.0, 1.0, _time / shot.time)
	if not current:
		make_current()  # a conversation camera may still be gliding home
	fov = shot.get("fov", 45.0)
	var eye: Vector3 = shot.from.lerp(shot.to, t)
	var at: Vector3 = shot.look.lerp(shot.get("look_to", shot.look), t)
	look_at_from_position(eye, at, Vector3.UP.rotated((at - eye).normalized(), deg_to_rad(lerpf(shot.get("roll", 0.0), shot.get("roll_to", shot.get("roll", 0.0)), t))))


## Nobody's name hangs over them while it lasts.
func _name_them(on: bool) -> void:
	for one in get_tree().get_nodes_in_group("npc"):
		one._label.transparency = 0.0 if on else 1.0


## From wherever it was to over her shoulder, if that's near enough to go; else the light comes up on her.
func _go_back(delta: float) -> void:
	_leaving -= delta
	if _leaving > 0.0 and current:
		var t := smoothstep(0.0, 1.0, 1.0 - _leaving / GO_BACK)
		global_transform = _left_at.interpolate_with(player.camera.global_transform, t)
		fov = lerpf(fov, player.camera.fov, t)
		return
	if current:
		player.camera.make_current()
	_leaving = 0.0
	set_process(false)


func _lift_the_dark() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	var dark := ColorRect.new()
	dark.color = Color(0.09, 0.07, 0.15)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dark)
	get_parent().add_child(layer)
	var tw := layer.create_tween()
	tw.tween_property(dark, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(layer.queue_free)


func _stop() -> void:
	_index = -1
	keep_at = 1
	set_process(false)
	dialogue.caption("")
	TalkCamera.show_layers(_hidden)
	_name_them(true)
	if current and global_position.distance_to(player.camera.global_position) < 45.0:
		_left_at = global_transform
		_leaving = GO_BACK
		set_process(true)
	else:
		player.camera.make_current()
		_lift_the_dark()
	player.controls_locked = false
	ended.emit()
