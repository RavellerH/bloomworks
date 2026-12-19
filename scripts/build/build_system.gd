extends Node3D
## Grid building: aim at the ground from screen center, ghost preview, place/remove/rotate.

signal tool_changed(tool: String)

const TOOLS := ["ribbon", "gatherer", "cauldron", "chest"]
const REACH := 35.0

var camera: Camera3D
var tool := ""
var dir := 0
var aimed_cell := Vector2i.ZERO
var has_aim := false

var _ghost: Node3D
var _ghost_ok: Material
var _ghost_bad: Material


func _ready() -> void:
	_ghost_ok = Palette.toon(Color("7dffb2"), 0.45)
	_ghost_bad = Palette.toon(Color("ff6b6b"), 0.45)


func set_tool(t: String) -> void:
	tool = t
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if t != "":
		_ghost = FactoryView.build_machine_mesh(t)
		add_child(_ghost)
	tool_changed.emit(t)


func _unhandled_input(event: InputEvent) -> void:
	for i in TOOLS.size():
		if event.is_action_pressed("tool_%d" % (i + 1)):
			set_tool(TOOLS[i])
	if event.is_action_pressed("tool_none"):
		set_tool("")
	elif event.is_action_pressed("rotate_build"):
		dir = (dir + 1) % 4
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_aim:
		if event.is_action_pressed("place") and tool != "":
			Factory.place(tool, aimed_cell, dir)
		elif event.is_action_pressed("remove"):
			Factory.remove(aimed_cell)


func _process(_delta: float) -> void:
	has_aim = false
	if camera == null:
		return
	var center := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(center)
	var normal := camera.project_ray_normal(center)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(from, normal)
	if hit != null and from.distance_to(hit) < REACH:
		has_aim = true
		aimed_cell = Factory.world_to_cell(hit)
	if _ghost:
		_ghost.visible = has_aim
		_ghost.position = Factory.cell_to_world(aimed_cell) + Vector3(0, 0.02, 0)
		_ghost.rotation.y = FactoryView.dir_to_yaw(dir)
		var mat := _ghost_ok if Factory.can_place(tool, aimed_cell) else _ghost_bad
		for c in _ghost.get_children():
			(c as MeshInstance3D).material_override = mat
