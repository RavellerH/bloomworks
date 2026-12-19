extends Node3D
## Building: aim from screen center with a physics ray, ghost preview, place/dismantle/rotate,
## a 9-slot hotbar, costs paid from the stash, and hand-gathering from source nodes.
## Tools are machine ids (Factory.MACHINES, on the 2 m factory grid) or house piece ids
## (Structures.PIECES, snapped to 4 m tiles). Hold the build button and drag to place rows of
## house pieces; T switches their material.

signal tool_changed(tool: String)
signal talk_requested(npc: Node3D)

const REACH := 35.0
const GATHER_REACH := 6.0
const HOTBAR_SIZE := 9
const MESSAGE_TIME := 2.5
const AIM_MASK := 1 | 2 | 4  # 2: walk-through things the ray should still hit (ribbons); 4: townsfolk
const DEFAULT_HOTBAR := ["gatherer", "ribbon", "cauldron", "chest", "foundation", "wall", "wall_door", "block", "roof"]

var camera: Camera3D
var player: CollisionObject3D
var tool := ""
var dir := 0
var material := "timber"
var aimed_cell := Vector2i.ZERO
var aimed_slot := ""     # slot the current house piece would fill
var aimed_object := ""   # what the ray hit: "piece|<key>", "cell|x|y", "npc|<id>", or ""
var aimed_npc: Node3D
var has_aim := false
var hotbar: Array[String] = []
var menu_open := false
var message := ""

var _message_timer := 0.0
var _drag_from := ""
var _ghost: Node3D
var _ghost_ok: Material
var _ghost_bad: Material


func _ready() -> void:
	_ghost_ok = Palette.toon(Color("7dffb2"), 0.45)
	_ghost_bad = Palette.toon(Color("ff6b6b"), 0.45)
	hotbar.assign(DEFAULT_HOTBAR)


static func is_piece(id: String) -> bool:
	return Structures.PIECES.has(id)


static func is_tool(id: String) -> bool:
	return Factory.MACHINES.has(id) or Structures.PIECES.has(id)


func name_of(id: String) -> String:
	return Structures.PIECES[id].name if is_piece(id) else Factory.MACHINES[id].name


func cost_of(id: String) -> Dictionary:
	return Structures.cost(id, material) if is_piece(id) else Factory.MACHINES[id].cost


func set_tool(t: String) -> void:
	tool = t
	_drag_from = ""
	_remake_ghost()
	tool_changed.emit(t)


func _remake_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if tool == "":
		return
	_ghost = StructureView.build_piece(tool, material) if is_piece(tool) else FactoryView.build_machine_mesh(tool)
	add_child(_ghost)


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
	elif event.is_action_pressed("cycle_material"):
		var names := Structures.MATERIALS.keys()
		material = names[(names.find(material) + 1) % names.size()]
		say("Material: %s" % Structures.MATERIALS[material].name)
		_remake_ghost()
		tool_changed.emit(tool)
	elif event.is_action_released("place") and _drag_from != "":
		_build_pieces(Structures.keys_between(_drag_from, aimed_slot if has_aim else _drag_from))
		_drag_from = ""
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_aim:
		if event.is_action_pressed("place") and tool != "":
			if is_piece(tool):
				_drag_from = aimed_slot
			else:
				_try_build_machine()
		elif event.is_action_pressed("remove"):
			_dismantle_aimed()
		elif event.is_action_pressed("interact"):
			_interact()


## Machines and foundations sit at y = 0, so they need the flat meadow, lane or town ground.
## Blocks and other pieces go anywhere, hills included.
static func needs_flat(id: String) -> bool:
	return Factory.MACHINES.has(id) or id == "foundation"


static func is_flat(p: Vector3) -> bool:
	return absf(Island.height(p.x, p.z)) < 0.25


func _try_build_machine() -> void:
	if not Factory.can_place(tool, aimed_cell):
		return
	if not is_flat(Factory.cell_to_world(aimed_cell)):
		say("Machines need flat ground")
		return
	if _say_missing(cost_of(tool)):
		return
	Factory.build(tool, aimed_cell, dir)


func _build_pieces(keys: Array[String]) -> void:
	var built := 0
	for key in keys:
		if not Structures.can_place(tool, key):
			continue
		if needs_flat(tool) and not is_flat(Structures.piece_transform(key, 0).origin):
			say("Foundations need flat ground")
			continue
		if _say_missing(cost_of(tool)):
			break
		if Structures.build(tool, material, key, dir):
			built += 1
	if built > 1:
		say("Built %d %s" % [built, name_of(tool)])


## Shows what's short and returns true if `cost` can't be paid.
func _say_missing(cost: Dictionary) -> bool:
	var missing := Factory.missing(cost)
	if missing.is_empty():
		return false
	var parts := []
	for id in missing:
		parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
	say("Need %s more" % ", ".join(parts))
	return true


func _dismantle_aimed() -> void:
	if aimed_object.begins_with("piece|"):
		Structures.dismantle(aimed_object.trim_prefix("piece|"))
	else:
		Factory.dismantle(aimed_cell)


func _interact() -> void:
	if aimed_object.begins_with("npc|"):
		if player == null or aimed_npc.global_position.distance_to(player.global_position) <= GATHER_REACH:
			talk_requested.emit(aimed_npc)
		return
	if aimed_object.begins_with("piece|"):
		Structures.toggle_door(aimed_object.trim_prefix("piece|"))
		return
	var spot := Factory.cell_to_world(aimed_cell)
	if player and Vector2(spot.x, spot.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) > GATHER_REACH:
		return
	var id := Factory.gather(aimed_cell)
	if id != "":
		say("+1 %s" % Factory.ITEMS[id].name)


func _physics_process(_delta: float) -> void:
	has_aim = false
	aimed_object = ""
	if camera == null:
		return
	var center := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(center)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(center) * REACH, AIM_MASK)
	if player:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	has_aim = true
	# Step just inside whatever was hit so aiming at a machine's side picks that machine's cell.
	aimed_cell = Factory.world_to_cell(hit.position - hit.normal * 0.05)
	if hit.collider.has_meta("npc"):
		aimed_object = "npc|" + hit.collider.get_meta("npc")
		aimed_npc = hit.collider
	elif hit.collider.has_meta("piece_key"):
		aimed_object = "piece|" + hit.collider.get_meta("piece_key")
	elif hit.collider.has_meta("cell"):
		var c: Vector2i = hit.collider.get_meta("cell")
		aimed_cell = c
		aimed_object = "cell|%d|%d" % [c.x, c.y]
	if is_piece(tool):
		# Nudge off the surface toward the camera: the empty space next to what we're looking at.
		aimed_slot = Structures.target(tool, hit.position + hit.normal * 0.1)


func _process(delta: float) -> void:
	_message_timer = maxf(_message_timer - delta, 0.0)
	if _message_timer == 0.0:
		message = ""
	if _ghost == null:
		return
	_ghost.visible = has_aim
	var ok: bool
	if is_piece(tool):
		_ghost.transform = Structures.piece_transform(aimed_slot, dir)
		ok = Structures.can_place(tool, aimed_slot) and Factory.can_pay(cost_of(tool))
		ok = ok and (not needs_flat(tool) or is_flat(_ghost.transform.origin))
	else:
		_ghost.position = Factory.cell_to_world(aimed_cell) + Vector3(0, 0.02, 0)
		_ghost.rotation.y = FactoryView.dir_to_yaw(dir)
		ok = Factory.can_place(tool, aimed_cell) and Factory.can_afford(tool) and is_flat(_ghost.position)
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _ghost_ok if ok else _ghost_bad
