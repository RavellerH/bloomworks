class_name Cutscene
extends Camera3D
## Plays short scenes in the live world: a list of camera moves with captions between the cinema
## bars. The world, the factory and the witch's outfit are whatever they are at that moment.
## E, Space, click or Esc skips to the end; every shot's action still happens.
##
## A shot: {from, to: camera positions, look, look_to: what it faces, time: seconds, fov, text,
## at: when `act` (a Callable) runs, in seconds}.

signal ended

var player: CharacterBody3D
var dialogue: CanvasLayer
var _shots: Array = []
var _index := -1
var _time := 0.0
var _acted := false
var _hidden: Array[CanvasLayer] = []


func _ready() -> void:
	far = 3000.0
	set_process(false)


func playing() -> bool:
	return _index >= 0


func play(shots: Array) -> void:
	_shots = shots
	_index = 0
	_time = 0.0
	_acted = false
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	_hidden = TalkCamera.hide_layers(get_parent(), dialogue)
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
			if event.is_action_pressed(action) and not event.is_echo() and (_index > 0 or _time > 0.4):
				_skip()
				return


func _skip() -> void:
	for i in range(_index, _shots.size()):
		if _shots[i].has("act") and not (i == _index and _acted):
			_shots[i].act.call()
	_stop()


func _process(delta: float) -> void:
	_time += delta
	var shot: Dictionary = _shots[_index]
	if shot.has("act") and not _acted and _time >= shot.get("at", 0.0):
		_acted = true
		shot.act.call()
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
	look_at_from_position(shot.from.lerp(shot.to, t), shot.look.lerp(shot.get("look_to", shot.look), t))


func _stop() -> void:
	_index = -1
	set_process(false)
	dialogue.caption("")
	TalkCamera.show_layers(_hidden)
	player.camera.make_current()
	player.controls_locked = false
	ended.emit()
