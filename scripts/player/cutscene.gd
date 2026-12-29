class_name Cutscene
extends Camera3D
## Plays short scenes in the live world: a list of camera moves with captions between the cinema
## bars. The world, the factory and the witch's outfit are whatever they are at that moment.
## E, Space, click or Esc skips to the end; every shot's action still happens.
##
## A shot: {from, to: camera positions, look, look_to: what it faces, time: seconds, fov, text,
## at: when `act` (a Callable) runs, in seconds, roll, roll_to: how far over the camera is, in degrees}.
## More captions in the same shot: `words`, [[seconds, text], ...]. `choices`, a list of things she could say, stops
## the scene at the end of the shot until one is picked. `over`: the chapter that ends with this shot; whoever skips
## the scene is told so as well, unless it's `quiet`, because a panel opens next.
##
## The camera goes round what it looks at rather than past it, comes to a wide view from further off, and is
## never quite still. A scene that's long enough has a song of its own (`score`; "none" for none).

signal ended

const GO_BACK := 0.9
const WIDE := 9.0            # from here on it's a view, and not somebody's face
const RUN_UP := 0.9          # how much further off a view begins, in lengths of its own way
const LONG_ENOUGH := 9.0     # seconds, for a song

var player: CharacterBody3D
var dialogue: CanvasLayer
var _shots: Array = []
var _index := -1
var _time := 0.0
var _acted := false
var _worded := 0             # how many of the shot's `words` have been shown
var _asking := false
var _hidden: Array[CanvasLayer] = []
var _leaving := 0.0          # a last moment of it, on the way back to her
var _left_at := Transform3D()
var keep_at := 1             # the shot it is taken in
var score := "cine_wonder"
var plain := false           # just as it is written: the first scene of all
var _lens := CameraAttributesPractical.new()
var _going := 0.0            # since the scene began
var kept := ""               # what to write under a picture of it for the scrapbook; "" for none


func _ready() -> void:
	far = 3000.0
	_lens.dof_blur_far_transition = 9.0
	_lens.dof_blur_amount = 0.06
	attributes = _lens
	set_process(false)


func playing() -> bool:
	return _index >= 0


func play(shots: Array) -> void:
	if not plain:
		melt(get_tree())
	if player.resting == "" and not player.flying:
		player.global_position = ElbowRoom.clear(player.global_position, player)
	_shots = shots if plain else shots.map(_run_up).map(_clear_view)
	_index = 0
	_going = 0.0
	var long := 0.0
	for shot: Dictionary in shots:
		long += shot.time
	if not plain and score != "none" and long >= LONG_ENOUGH:
		Music.accompany(score, long)
	_leaving = 0.0
	_time = 0.0
	_acted = false
	_worded = 0
	_asking = false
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
		if _asking:
			var key: int = event.physical_keycode - KEY_1 if event is InputEventKey and event.pressed and not event.is_echo() else -1
			if key >= 0 and key < _shots[_index].choices.size():
				_asking = false
				dialogue.ask([])
				_next()
			if not event.is_action_pressed("ui_cancel"):
				return
		for action in ["interact", "place", "jump", "ui_cancel", "release_mouse"]:
			if event.is_action_pressed(action) and not event.is_echo() and (_index > 0 or _time > 1.5):
				_skip()
				return


## A view is come upon from a little further back, as far as there's nothing in the way.
func _run_up(shot: Dictionary) -> Dictionary:
	var from: Vector3 = shot.from
	var back: Vector3 = from - shot.to
	if from.distance_to(shot.look) < WIDE or back.length() < 0.5:
		return shot
	var start := from + back.limit_length(14.0) * RUN_UP
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, start + back.normalized() * 1.5, 1))
	if not hit.is_empty() or start.y < Island.height(start.x, start.z) + 1.5 and from.y > Island.height(from.x, from.z):
		return shot
	return shot.merged({"from": start}, true)


## The same view from a little to the side, higher or closer, if something built stands before it now.
func _clear_view(shot: Dictionary) -> Dictionary:
	var least := _covered(shot)
	if least == 0:
		return shot
	var best := shot
	var close: bool = shot.from.distance_to(shot.look) < WIDE
	for lift: float in ([0.0, 0.35, 0.8] if close else [0.0, 2.0, 5.0, 9.0]):
		for pull: float in [1.0, 0.78, 0.58]:
			for yaw: float in [0.0, 14.0, -14.0, 28.0, -28.0, 45.0, -45.0, 65.0, -65.0]:
				var one := shot.duplicate()
				one.from = shot.look + (shot.from - shot.look).rotated(Vector3.UP, deg_to_rad(yaw)) * pull + Vector3(0, lift, 0)
				var last: Vector3 = shot.get("look_to", shot.look)
				one.to = last + (shot.to - last).rotated(Vector3.UP, deg_to_rad(yaw)) * pull + Vector3(0, lift, 0)
				var bad := _covered(one)
				if bad < least:
					least = bad
					best = one
				if bad == 0:
					return one
	return best


## At how many of seven moments something solid is where the camera is, or close before it.
func _covered(shot: Dictionary) -> int:
	var space := get_world_3d().direct_space_state
	var out := 0
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.22
	ball.collision_mask = 1 | Solid.BIG
	ball.exclude = [player.get_rid()]
	for k in 7:
		var t := k / 6.0
		var look_to: Vector3 = shot.get("look_to", shot.look)
		var at: Vector3 = shot.look.lerp(look_to, t)
		var eye := _round(shot.from, shot.to, shot.look, look_to, t)
		ball.transform.origin = eye
		if not space.intersect_shape(ball, 1).is_empty():
			out += 1
			continue
		var way := PhysicsRayQueryParameters3D.create(eye, eye.lerp(at, 0.62), 1 | Solid.BIG, [player.get_rid()])
		var back := PhysicsRayQueryParameters3D.create(way.to, eye, 1 | Solid.BIG, [player.get_rid()])
		if not space.intersect_ray(way).is_empty() or not space.intersect_ray(back).is_empty():
			out += 1
	return out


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
		if _shots[i].has("over") and i > _index and not _shots[i].has("quiet"):
			ChapterCard.show_over(get_tree(), _shots[i].over)
	_stop()


func _process(delta: float) -> void:
	if _index < 0:
		_go_back(delta)
		return
	if _asking:
		_going += delta
		_frame()
		return
	_time += delta
	_going += delta
	var shot: Dictionary = _shots[_index]
	if shot.has("act") and not _acted and _time >= shot.get("at", 0.0):
		_acted = true
		shot.act.call()
	if kept != "" and _index == mini(keep_at, _shots.size() - 1) and _time >= shot.time * 0.6:
		_keep()
	var words: Array = shot.get("words", [])
	if _worded < words.size() and _time >= words[_worded][0]:
		dialogue.caption(words[_worded][1])
		_worded += 1
	if _time >= shot.time:
		if shot.has("choices"):
			_asking = true
			dialogue.ask(shot.choices)
		elif not _next():
			return
	_frame()


func _next() -> bool:
	_index += 1
	_time = 0.0
	_acted = false
	_worded = 0
	if _index >= _shots.size():
		_stop()
		return false
	dialogue.caption(_shots[_index].get("text", ""))
	if _shots[_index].has("over"):
		ChapterCard.show_over(get_tree(), _shots[_index].over)
	return true


func _frame() -> void:
	var shot: Dictionary = _shots[_index]
	var x := clampf(_time / shot.time, 0.0, 1.0)
	var t := smoothstep(0.0, 1.0, x)
	if not plain:
		t = lerpf(x, t, 0.55)      # still moving a little when the next one comes
	if not current:
		make_current()  # a conversation camera may still be gliding home
	fov = shot.get("fov", 45.0)
	var at: Vector3 = shot.look.lerp(shot.get("look_to", shot.look), t)
	var eye: Vector3 = shot.from.lerp(shot.to, t)
	var off := eye.distance_to(at)
	_lens.dof_blur_far_enabled = not plain and off < WIDE and Graphics.detail().blur
	_lens.dof_blur_far_distance = off + 2.5
	if not plain:
		eye = _round(shot.from, shot.to, shot.look, shot.get("look_to", shot.look), t)
		if off >= WIDE:
			fov *= lerpf(1.04, 0.95, t)
		at += Vector3(sin(_going * 0.71) + sin(_going * 1.13) * 0.5, sin(_going * 0.53 + 1.0) + sin(_going * 0.97) * 0.4, 0).rotated(Vector3.UP, atan2(eye.x - at.x, eye.z - at.z)) * off * 0.0022
	look_at_from_position(eye, at, Vector3.UP.rotated((at - eye).normalized(), deg_to_rad(lerpf(shot.get("roll", 0.0), shot.get("roll_to", shot.get("roll", 0.0)), t))))


## From one place to the other round what is being looked at.
static func _round(from: Vector3, to: Vector3, look: Vector3, look_to: Vector3, t: float) -> Vector3:
	var a := from - look
	var b := to - look_to
	var near := Vector2(a.x, a.z)
	var last := Vector2(b.x, b.z)
	if near.length() < 1.0 or last.length() < 1.0 or absf(near.angle_to(last)) > 2.4:
		return from.lerp(to, t)
	var flat := Vector2.from_angle(lerp_angle(near.angle(), last.angle(), t)) * lerpf(near.length(), last.length(), t)
	return look.lerp(look_to, t) + Vector3(flat.x, lerpf(a.y, b.y, t), flat.y)


## Nobody's name hangs over them while it lasts.
func _name_them(on: bool) -> void:
	for one in get_tree().get_nodes_in_group("npc"):
		one._label.transparency = 0.0 if on else 1.0
		one._marker.transparency = 0.0 if on else 1.0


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


## What was last seen melts into what is seen now, wherever the camera has jumped to.
static func melt(tree: SceneTree, seconds := 0.55) -> void:
	var image := tree.root.get_texture().get_image()
	if image == null or image.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	var last := TextureRect.new()
	last.texture = ImageTexture.create_from_image(image)
	last.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	last.set_anchors_preset(Control.PRESET_FULL_RECT)
	last.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(last)
	tree.root.add_child(layer)
	var tw := layer.create_tween()
	tw.tween_property(last, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(layer.queue_free)


func _stop() -> void:
	_index = -1
	if _asking:
		_asking = false
		dialogue.ask([])
	keep_at = 1
	Music.let_go(score)
	score = "cine_wonder"
	plain = false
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
		melt(get_tree(), 0.7)
	player.controls_locked = false
	ended.emit()
