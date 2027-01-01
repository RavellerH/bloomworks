class_name RoomCharm
extends Node3D
## The charm that furnishes a room: point at the floor, and everything stands where it would go. Every piece is
## furniture like any other afterwards. Her own rooms can be kept with it, and put down again.

var build: Node3D
var way := 0
var turn := -1                  # quarter turns, or -1 for whatever goes best with the walls

var _from := Vector2i.MAX
var _level := 0
var _height := 0.0
var _sure := false              # she has been asked whether she means it
var _plan := {}
var _done := []                 # the square that has just been furnished, and with what
var _of := []                   # what the plan was made for
var _shown := Node3D.new()
var _frame: MeshInstance3D


func _ready() -> void:
	add_child(_shown)
	_frame = Palette.plain_box(Vector3.ONE, Color.WHITE)
	_frame.material_override = build._ghost_ok
	_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame.visible = false
	add_child(_frame)
	Decor.item_removed.connect(func(_id: int) -> void: _done = [])
	for news: Signal in [Structures.piece_added, Structures.piece_removed, Decor.item_added, Decor.item_removed]:
		news.connect(func(_which: Variant) -> void: _of = [])


func keeping() -> bool:
	return way >= RoomSets.all().size()


func _room() -> Dictionary:
	return RoomSets.all()[way]


func let_go() -> void:
	_from = Vector2i.MAX
	_sure = false
	turn = -1
	_of = []


func _on_floor() -> bool:
	return build.has_aim and _floor(Blueprint.tile_of(build.aim_point), _storey())


func _storey() -> int:
	return floori((build.aim_point.y + 0.1) / Structures.STOREY)      # whatever she points at in there, a table too


func _height_of(tile: Vector2i, level: int) -> float:
	return level * Structures.STOREY + float(build.DECK_TOP.get(Structures.pieces.get("tile|%d|%d|%d" % [tile.x, level, tile.y], {}).get("type", ""), 0.0))


func _floor(tile: Vector2i, level: int) -> bool:
	return Structures.pieces.get("tile|%d|%d|%d" % [tile.x, level, tile.y], {}).get("type", "") in RoomSets.FLOORS


func _look() -> void:
	var tile := Blueprint.tile_of(build.aim_point)
	var now := [way, turn, tile, _storey(), _on_floor()]
	if now == _of:
		return
	_of = now
	_plan = RoomSets.best(_room(), tile, _storey(), _height_of(tile, _storey()), turn, build.aim_point) if _on_floor() and _done != [way, tile, _storey()] else {}
	for c in _shown.get_children():
		c.queue_free()
	for t: Array in _plan.get("things", []):
		var one := DecorView.model(t[1]) if ResourceLoader.exists(DecorView.MODELS % t[1]) else DecorView.build_item(t[1])
		one.transform = Transform3D(Basis(Vector3.UP, t[3]).scaled_local(Decor.stretch(t[1], t[4])), t[2])
		for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = build._ghost_ok
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shown.add_child(one)


func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_material"):
		way = (way + 1) % (RoomSets.all().size() + 1)
		let_go()
		return true
	if event.is_action_pressed("rotate_build"):
		if not keeping():
			_look()
			turn = (int(_plan.get("turn", turn)) + 1) % 4
		return true
	if event.is_action_pressed("remove"):
		if _from != Vector2i.MAX:
			let_go()
		elif not keeping() and _room().has("own"):
			if not _sure:
				_sure = true
				build.say("RMB once more, and %s is forgotten" % _room().name)
				return true
			build.say("%s is forgotten. What you've furnished with it stays" % _room().name)
			RoomSets.mine.remove_at(way - RoomSets.READY.size())
			let_go()
		return true
	if event.is_action_pressed("place"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not build.has_aim:
			return true
		if not _on_floor():
			build.say("Point it into a room of a house")
		elif keeping():
			_from = Blueprint.tile_of(build.aim_point)
			_level = _storey()
			_height = _height_of(_from, _level)
		else:
			furnish()
		return true
	if event.is_action_released("place"):
		if _from != Vector2i.MAX:
			keep(_from, _to(), _level, _height)
		_from = Vector2i.MAX
		return true
	return false


func _to() -> Vector2i:
	if not build.has_aim:
		return _from
	return Blueprint.tile_of(build.aim_point).clamp(_from - Vector2i.ONE * (RoomSets.MOST - 1), _from + Vector2i.ONE * (RoomSets.MOST - 1))


func furnish() -> void:
	_look()
	if _plan.get("things", []).is_empty():
		build.say(_why_not())
		return
	var things: Array = _plan.things
	var name: String = _room().name
	var ids := {}
	var changed := []
	for t: Array in things:
		var id := Decor.place(t[1], t[2], t[3], ids.get(t[6], -1), t[5], t[4])
		ids[t[0]] = id
		changed.append(["decor", id, {}, Edits.state_of("decor", id)])
	build.edits.note(changed)
	_done = [way, Blueprint.tile_of(build.aim_point), _storey()]
	build._cast("place")
	StoryState.set_flag("knack:room")
	build.say("%s: %d things. Move, paint or take away any of them" % [name, things.size()])


func keep(a: Vector2i, b: Vector2i, level: int, floor_y: float) -> void:
	var room := RoomSets.taken(a, b, level, floor_y)
	if room.things.is_empty():
		build.say("There's no furniture there to keep")
		return
	var panel := NamePanel.new()
	panel.player = build.player
	panel.asks = "What would you like to call this room?"
	panel.names = ["My Kitchen", "My Bedroom", "The Cosy Corner", "The Tea Room", "The Quiet Room"]
	panel.empty = "My Room %d" % (RoomSets.mine.size() + 1)
	panel.agreed = "Keep it"
	panel.keep = _named.bind(room)
	get_tree().root.add_child(panel)


func _named(text: String, room: Dictionary) -> void:
	room.name = text if text != "" else "My Room %d" % (RoomSets.mine.size() + 1)
	RoomSets.mine.append(room)
	way = RoomSets.all().size() - 1
	let_go()
	build.say("%s is kept, with %d things. Point at another floor to furnish it the same way" % [room.name, room.things.size()])


func _why_not() -> String:
	if not _on_floor():
		return "Point it into a room of a house"
	var size: Array = _room().size
	if _plan.is_empty():
		return "%s needs %d by %d squares of floor with no wall between them" % [_room().name, size[0], size[1]]
	return "There's no room left here for any of it"


func hint() -> String:
	var others := "   ·   T  Another room"
	if keeping():
		if _from != Vector2i.MAX:
			return "Let go to keep this room   ·   RMB  Never mind"
		return "LMB  Hold and drag over a room of yours, to keep how it's furnished%s   ·   Q  Put it away" % others
	_look()
	var name: String = _room().name
	if _done == [way, Blueprint.tile_of(build.aim_point), _storey()]:
		return "%s, all furnished%s   ·   Z  Undo it   ·   Q  Put it away" % [name, others]
	if _plan.get("things", []).is_empty():
		return "%s   ·   %s%s" % [name, _why_not(), others]
	return "LMB  Furnish it: %s, %d things%s   ·   R  Turn it%s" % [name, _plan.things.size(), others, "   ·   RMB  Forget this one" if _room().has("own") else ""]


func _process(_delta: float) -> void:
	var on: bool = build.tool == build.ROOM
	_shown.visible = on and build.has_aim and not keeping()
	_frame.visible = on and build.has_aim and keeping() and (_from != Vector2i.MAX or _on_floor())
	if _frame.visible:
		var a := _from if _from != Vector2i.MAX else Blueprint.tile_of(build.aim_point)
		var b := _to() if _from != Vector2i.MAX else a
		var lo := Vector2(mini(a.x, b.x), mini(a.y, b.y)) * 4.0
		var hi := Vector2(maxi(a.x, b.x) + 1, maxi(a.y, b.y) + 1) * 4.0
		_frame.position = Vector3((lo.x + hi.x) / 2.0, (_level if _from != Vector2i.MAX else _storey()) * 3.0 + 0.12, (lo.y + hi.y) / 2.0)
		_frame.scale = Vector3(hi.x - lo.x - 0.3, 0.06, hi.y - lo.y - 0.3)
