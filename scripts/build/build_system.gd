extends Node3D
## Building: aim from screen center with a physics ray, ghost preview, place/dismantle/rotate,
## a 9-slot hotbar, costs paid from the stash, and hand-gathering from source nodes.

signal tool_changed(tool: String)

const REACH := 35.0
const GATHER_REACH := 6.0
const HOTBAR_SIZE := 9
const MESSAGE_TIME := 2.5

var camera: Camera3D
var player: CollisionObject3D
var tool := ""
var dir := 0
var aimed_cell := Vector2i.ZERO
var has_aim := false
var hotbar: Array[String] = []
var menu_open := false
var message := ""

var _message_timer := 0.0
var _ghost: Node3D
var _ghost_ok: Material
var _ghost_bad: Material


func _ready() -> void:
	_ghost_ok = Palette.toon(Color("7dffb2"), 0.45)
	_ghost_bad = Palette.toon(Color("ff6b6b"), 0.45)
	hotbar.resize(HOTBAR_SIZE)
	hotbar.fill("")
	var ids := Factory.MACHINES.keys()
	for i in mini(ids.size(), HOTBAR_SIZE):
		hotbar[i] = ids[i]


func set_tool(t: String) -> void:
	tool = t
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if t != "":
		_ghost = FactoryView.build_machine_mesh(t)
		add_child(_ghost)
	tool_changed.emit(t)


func say(text: String) -> void:
	message = text
	_message_timer = MESSAGE_TIME


func _unhandled_input(event: InputEvent) -> void:
	if menu_open:
		return
	for i in HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			set_tool(hotbar[i])
	if event.is_action_pressed("tool_none"):
		set_tool("")
	elif event.is_action_pressed("rotate_build"):
		dir = (dir + 1) % 4
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_aim:
		if event.is_action_pressed("place") and tool != "":
			_try_build()
		elif event.is_action_pressed("remove"):
			Factory.dismantle(aimed_cell)
		elif event.is_action_pressed("interact"):
			_try_gather()


func _try_build() -> void:
	if not Factory.can_place(tool, aimed_cell):
		return
	var missing := Factory.missing_for(tool)
	if not missing.is_empty():
		var parts := []
		for id in missing:
			parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
		say("Need %s more" % ", ".join(parts))
		return
	Factory.build(tool, aimed_cell, dir)


func _try_gather() -> void:
	var spot := Factory.cell_to_world(aimed_cell)
	if player and Vector2(spot.x, spot.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) > GATHER_REACH:
		return
	var id := Factory.gather(aimed_cell)
	if id != "":
		say("+1 %s" % Factory.ITEMS[id].name)


func _physics_process(_delta: float) -> void:
	has_aim = false
	if camera == null:
		return
	var center := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(center)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(center) * REACH)
	if player:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		has_aim = true
		# Step just inside whatever was hit so aiming at a machine's side picks that machine's cell.
		aimed_cell = Factory.world_to_cell(hit.position - hit.normal * 0.05)


func _process(delta: float) -> void:
	_message_timer = maxf(_message_timer - delta, 0.0)
	if _message_timer == 0.0:
		message = ""
	if _ghost:
		_ghost.visible = has_aim
		_ghost.position = Factory.cell_to_world(aimed_cell) + Vector3(0, 0.02, 0)
		_ghost.rotation.y = FactoryView.dir_to_yaw(dir)
		var ok := Factory.can_place(tool, aimed_cell) and Factory.can_afford(tool)
		for c in _ghost.get_children():
			(c as MeshInstance3D).material_override = _ghost_ok if ok else _ghost_bad
