class_name TalkCamera
extends Camera3D
## The conversation camera: glides over the witch's shoulder to frame whoever she is talking to,
## changes angle with every line, and glides back when they part. Only the view and the player's
## controls pause; the factory and the town keep running.

signal next_line(npc: Node3D)
signal ended
signal reply(key: String)

const BUSHES := 7.0
const CHAT := 3         # lines in one idle chat before they part
const GLIDE := 3.6
const RETURN_TIME := 0.7
## Angles, in turn: [metres back from the face, metres to the side, height over the face, fov, frame].
## "shoulder" starts behind the witch; "both" stands beside the pair.
const STALL := [0.64, 0.24, 0.04, 54.0, "face"]   # on their side of the shelf
const STALL_CALM := [1.12, 0.46, 0.10, 58.0, "face"]
const CLOSE := [[0.85, 0.80, 0.14, 36.0, "shoulder"], [1.5, 0.5, -0.02, 32.0, "face"], [0.0, 2.7, -0.05, 42.0, "both"]]
## The calm way: far enough off to see their hands, and another place only now and then.
const CALM := [[0.0, 3.1, 0.12, 44.0, "both"], [1.35, 1.10, 0.20, 42.0, "shoulder"]]
## Where there isn't the room for those.
const TIGHT := [[0.45, 0.62, 0.16, 48.0, "shoulder"], [1.15, 0.35, 0.10, 46.0, "face"], [0.95, 0.75, 0.30, 50.0, "face"], [0.3, 0.45, 0.62, 52.0, "shoulder"]]
const NAMES := 1 << 12  # name tags and marks: not wanted in here
const NO_ROOM := 99
const STAY := 4         # lines before the calm one moves
enum View {BACK, CALM, CLOSE}   # Settings: talk_view

var player: CharacterBody3D
var dialogue: CanvasLayer
var _bushes: Array = []          # round those who are talking (_look_for_bushes)
var npc: Node3D
var waiting := false     # for an answer, before the next line can come
var paused := false      # while a panel is open over the conversation
var _line := 0
var _lines := CHAT
var _side := 1.0
var _since := 0.0        # how long it has been on its way to where it's going
var _bound := []
var _asked := []
var _chosen := []        # [angle, side] it looks from
var _look_again := 0.0
var _ball := SphereShape3D.new()
var _returning := 0.0
var _from := Transform3D()
var _hidden: Array[CanvasLayer] = []
var _player_head_hidden := false
var _others: Array[Node3D] = []   # who else has been part of it
var last: Node3D         # whom she has just left
var _listens := 3.0      # till they nod, while she makes up her mind


func _ready() -> void:
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_transition = 7.0
	lens.dof_blur_amount = 0.07
	attributes = lens
	Graphics.applied.connect(func(): lens.dof_blur_far_enabled = Graphics.detail().blur)
	lens.dof_blur_far_enabled = Graphics.detail().blur
	far = 2000.0
	cull_mask &= ~NAMES
	_ball.radius = 0.24
	set_process(false)


func active() -> bool:
	return npc != null


## Which line of the conversation is showing, from 0.
func line() -> int:
	return _line


## Hides every CanvasLayer beside `keep`, returning the ones it hid.
static func hide_layers(parent: Node, keep: CanvasLayer) -> Array[CanvasLayer]:
	var out: Array[CanvasLayer] = []
	for layer in parent.get_children():
		if layer is CanvasLayer and layer != keep and layer.visible:
			layer.visible = false
			out.append(layer)
	return out


static func show_layers(layers: Array[CanvasLayer]) -> void:
	for layer in layers:
		if is_instance_valid(layer):
			layer.visible = true


func begin(who: Node3D, lines := CHAT) -> void:
	npc = who
	_lines = lines
	_line = 0
	_since = 0.0
	_asked = []
	_returning = 0.0
	global_transform = player.camera.global_transform
	fov = player.camera.fov
	make_current()
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	player.step_down()
	if player.first_person:
		player._set_fp_head_hidden(false)
		_player_head_hidden = true
	npc.start_talk(player.global_position)
	_look_for_bushes()
	_hidden = hide_layers(get_parent(), dialogue)
	_side = 1.0
	set_process(true)


func _angles() -> Array:
	return CLOSE if Settings.values.talk_view == View.CLOSE else CALM


## Somebody else in the same conversation speaks.
func turn(who: Node3D) -> void:
	if who == npc:
		return
	npc.speaking = false
	_others.append(npc)
	_others.erase(who)
	npc = who
	npc.start_talk(player.global_position)


## Starts counting again, for a passage of `lines` lines.
func restart(lines: int) -> void:
	_lines = lines
	_line = 0


func finish() -> void:
	if npc == null:
		return
	waiting = false
	last = npc
	npc.stop_talk()
	npc = null
	_put_back()
	for who in _others:
		who.stop_talk()
	_others.clear()
	dialogue.close()
	_from = global_transform
	_returning = RETURN_TIME
	if _player_head_hidden:
		player._set_fp_head_hidden(true)
		_player_head_hidden = false
	show_layers(_hidden)
	player.controls_locked = false
	ended.emit()


func _input(event: InputEvent) -> void:
	if npc == null or paused or event is InputEventMouseMotion:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("place") or event.is_action_pressed("jump"):
		if dialogue.typing():
			dialogue.reveal()
		elif waiting:
			pass
		elif _line + 1 < _lines:
			_line += 1
			next_line.emit(npc)
		else:
			finish()
		return
	if event is InputEventKey and event.pressed and not dialogue.typing():
		match event.physical_keycode:
			KEY_1: reply.emit("1")
			KEY_2: reply.emit("2")
			KEY_3: reply.emit("3")
			KEY_4: reply.emit("4")
			KEY_B: reply.emit("B")
			KEY_F: reply.emit("F")
			KEY_G: reply.emit("G")
			KEY_H: reply.emit("H")
			KEY_K: reply.emit("K")
			KEY_R: reply.emit("R")
			KEY_T: reply.emit("T")
			KEY_U: reply.emit("U")
			KEY_V: reply.emit("V")
			KEY_Q:
				if not waiting:
					finish()
	if npc == null or waiting:
		return
	for action in ["move_left", "move_right", "move_forward", "move_back", "ui_cancel", "remove"]:
		if event.is_action_pressed(action):
			finish()
			return


func _face() -> Vector3:
	return npc.head_position() - Vector3(0, 0.03, 0)


func _spot(angle: Array) -> Vector3:
	var face := _face()
	var back := player.global_position - face
	back.y = 0.0
	var apart := clampf(back.length(), 1.0, 3.0)
	back = back.normalized() if back.length() > 0.05 else Vector3(0, 0, 1)
	var side := back.cross(Vector3.UP) * _side
	var reach: float = angle[0] + {"shoulder": apart, "both": apart * 0.5, "face": 0.0}[angle[4]]
	var off: float = angle[1] * (clampf(Vector2(player.global_position.x - face.x, player.global_position.z - face.z).length() / 2.6, 1.0, 1.5) if angle[4] == "both" else 1.0)
	return face + back * reach + side * off + Vector3(0, angle[2], 0)


## Bushes have nothing solid about them, so a ray goes through: [middle, how wide, which multimesh, which one of it, how it stood].
func _look_for_bushes() -> void:
	_bushes.clear()
	for stand: MultiMeshInstance3D in get_tree().get_nodes_in_group("tall_plants"):
		if stand.get_meta("kind") != "bush":
			continue
		var mm := stand.multimesh
		var here := stand.global_transform.affine_inverse() * npc.global_position
		if not mm.get_aabb().grow(BUSHES).has_point(here):
			continue
		var wide := mm.mesh.get_aabb().size.x * 0.5
		var tall := mm.mesh.get_aabb().size.y
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			if t.basis.x != Vector3.ZERO and t.origin.distance_to(here) < BUSHES:
				var big := t.basis.get_scale().x
				_bushes.append([stand.global_transform * (t.origin + Vector3(0, tall * 0.5 * big, 0)), wide * big, mm, i, t])


## Whether a bush is where the camera would be, or between it and a face.
func _in_leaves(spot: Vector3, seen: Array) -> bool:
	for bush: Array in _bushes:
		if bush[0].distance_to(spot) < bush[1] + 0.3:
			return true
		for at: Vector3 in seen:
			if Geometry3D.get_closest_point_to_segment(bush[0], spot, at).distance_to(bush[0]) < bush[1] * 0.8:
				return true
	return false


## No better place than this one: what still hangs in the picture is gone until they've done talking.
func _part_leaves(spot: Vector3, face: Vector3) -> void:
	var between := [npc.global_position + Vector3(0, 0.6, 0), player.global_position + Vector3(0, 0.6, 0)]
	for bush: Array in _bushes:
		if bush.size() == 5 and (Geometry3D.get_closest_point_to_segment(bush[0], between[0], between[1]).distance_to(bush[0]) < bush[1] * 0.8 or bush[0].distance_to(spot) < bush[1] + 0.25 or Geometry3D.get_closest_point_to_segment(bush[0], spot, face).distance_to(bush[0]) < bush[1] * 0.75):
			bush[2].set_instance_transform(bush[3], Transform3D(Basis().scaled(Vector3.ZERO), bush[4].origin))
			bush.append(true)


func _put_back() -> void:
	for bush: Array in _bushes:
		if bush.size() == 6:
			bush[2].set_instance_transform(bush[3], bush[4])
	_bushes.clear()


## Whether a place is good to look from: with air round it, and nothing between it and whoever is to be seen.
func _open(angle: Array, side: float) -> bool:
	return _hides(angle, side) == 0


## How much of whoever is to be seen something stands before, from there; NO_ROOM when one can't be there at all.
func _hides(angle: Array, side: float) -> int:
	var spot := _at(angle, side)
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = _ball
	room.transform.origin = spot
	room.collision_mask = 1 | Solid.BIG
	room.exclude = [player.get_rid()]
	if not space.intersect_shape(room, 1).is_empty():
		return NO_ROOM
	var face := _face()
	var seen := [face, face - Vector3(0, 0.45, 0)]
	if angle[4] == "both":
		seen.append(player.global_position + Vector3(0, 1.35, 0))
	var out := 3 if _in_leaves(spot, seen) else 0
	if angle[4] == "both":                                  # nor a post in the middle of the picture
		seen.append((seen[0] + seen[2]) * 0.5)
	var wide := (face - spot).cross(Vector3.UP).normalized()
	for low: float in [0.0, 0.2, 0.45]:                     # the whole of them, not only the middle: an arm of a lantern is thin
		for w: float in [-0.16, 0.0, 0.16]:
			seen.append(face + wide * w - Vector3(0, low, 0))
	if angle[4] == "both":                                  # nor anything right before the lens, at the edges
		var way_there: Vector3 = (Vector3(seen[3]) - spot).slide(Vector3.UP).normalized()
		for w: float in [-0.5, 0.5]:
			seen.append(spot + (way_there + way_there.cross(Vector3.UP) * w) * 0.8)
	for at: Vector3 in seen:
		for way: Array in [[at, spot], [spot, at]]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(way[0], way[1], 1 | Solid.BIG | Solid.LAYER, [player.get_rid()])).is_empty():
				out += 1
				break
	return out


func _at(angle: Array, side: float) -> Vector3:
	var kept := _side
	_side = side
	var spot := _spot(angle)
	_side = kept
	return spot


## The angle asked for, on either side; or another; or, in a tight corner, close by; or the one that hides the least.
func _choose(angle: Array) -> Array:
	var best := []
	var least := NO_ROOM
	for one: Array in [angle] + _angles().filter(func(a: Array) -> bool: return a != angle) + TIGHT:
		for s: float in [_side, -_side]:
			var hides := _hides(one, s)
			if hides == 0:
				return [one, s]
			if hides < least:
				least = hides
				best = [one, s]
	return best


## As far toward the place as nothing stands between.
func _short(angle: Array, side: float) -> Vector3:
	var face := _face()
	var spot := _at(angle, side)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(face, spot, 1 | Solid.BIG))
	return spot if hit.is_empty() else face + (hit.position - face) * 0.88


func _process(delta: float) -> void:
	if npc == null:
		_returning -= delta
		var t := smoothstep(0.0, 1.0, 1.0 - maxf(_returning, 0.0) / RETURN_TIME)
		global_transform = _from.interpolate_with(player.camera.global_transform, t)
		fov = lerpf(fov, player.camera.fov, t)
		if _returning <= 0.0:
			if current:
				player.camera.make_current()
			set_process(false)
		return
	player.face(npc.global_position, delta)
	npc.speaking = dialogue.typing()
	npc.pausing = dialogue.resting()
	_listens = randf_range(2.6, 5.5) if npc.speaking else _listens - delta
	if _listens < 0.0:
		_listens = randf_range(3.5, 8.0)
		npc.hint(["nod", "tilt", "tilt"].pick_random())
	if Settings.values.talk_view == View.BACK:
		attributes.dof_blur_far_distance = 60.0
		return
	var angles := _angles()
	var angle: Array = (STALL if angles == CLOSE else STALL_CALM) if npc._place.begins_with("stall:") else angles[(_line if angles == CLOSE else _line / STAY) % angles.size()]
	var stall := angle in [STALL, STALL_CALM]
	near = 0.42 if stall else 0.05
	var face := _face()
	_look_again -= delta
	if stall:
		_chosen = [angle, _side]
	elif [angle, npc] != _asked or (_look_again <= 0.0 and (_chosen.is_empty() or not _open(_chosen[0], _chosen[1]))):
		_asked = [angle, npc]
		_chosen = _choose(angle)
	if _look_again <= 0.0:
		_look_again = 0.3
	var spot: Vector3
	if stall:
		spot = _short(angle, _side)
	elif _chosen.is_empty():
		angle = TIGHT[0]
		var ways := [_short(angle, _side), _short(angle, -_side)]
		spot = ways[0] if ways[0].distance_to(face) >= ways[1].distance_to(face) else ways[1]
	else:
		angle = _chosen[0]
		spot = _at(angle, _chosen[1])
	# The speaker sits above the speech box; "both" aims between the two.
	var aim := face - Vector3(0, 0.17, 0)
	if angle[4] == "both":
		aim = Vector3((face.x + player.global_position.x) / 2.0, face.y - 0.3, (face.z + player.global_position.z) / 2.0)
	var goal := Transform3D(Basis(), spot).looking_at(aim)
	if [angle, npc] != _bound:            # somewhere new: it sets off gently, as one does
		_bound = [angle, npc]
		_since = 0.0
	_since += delta
	var k := 1.0 - exp(-GLIDE * 1.3 * smoothstep(0.0, 0.65, _since) * delta)
	global_transform = global_transform.interpolate_with(goal, k)
	fov = lerpf(fov, angle[3], k)
	attributes.dof_blur_far_distance = global_position.distance_to(face) + 1.0
	_part_leaves(global_position, face)
	for folk in get_tree().get_nodes_in_group("npc"):       # somebody on their way past stands still until they're out of the picture
		if folk == npc or folk in _others or folk._route.is_empty():
			continue
		if Geometry3D.get_closest_point_to_segment(folk.global_position + Vector3(0, 1.3, 0), global_position, face).distance_to(folk.global_position + Vector3(0, 1.3, 0)) < 2.2:
			folk.wait_a_moment()
	for folk in get_tree().get_nodes_in_group("townsfolk"):
		var near := Geometry3D.get_closest_point_to_segment(folk.global_position + Vector3(0, 1.3, 0), global_position, face)
		if near.distance_to(folk.global_position + Vector3(0, 1.3, 0)) < 0.75:
			folk._model.visible = false
