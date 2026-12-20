extends Node
## Run this scene headlessly for placement checks, or pass -- --machine-shot=<base path>
## to a normal Godot launch to capture both sides of the in-game lineup.

const GAME := preload("res://scenes/main.tscn")
const MACHINES := [
	"crystal_chipper", "dew_collector", "cloud_spinner", "beehive", "mushroom_ring", "ribbon_merger",
	"kiln", "spinning_wheel", "carpenter_bench", "ember_hearth", "loom", "dye_vat",
	"grand_alembic", "jarring_table", "whisking_basin", "comet_carousel", "aether_sieve", "transmutation_mirror",
	"enchanting_altar", "big_trunk", "rain_barrel", "cistern",
]

var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GAME.instantiate()
	add_child(game)
	var view: FactoryView
	for child in game.get_children():
		if child is FactoryView:
			view = child
	if view == null:
		push_error("Main scene did not create FactoryView")
		get_tree().quit(1)
		return

	_check(Factory.source_nodes.get(Vector2i(14, -4)) == "quartz", "Quartz retains its resource cell")
	_check(Factory.source_nodes.get(Vector2i(10, 10)) == "glowcap", "Glowcap retains its resource cell")
	_check(Factory.gather(Vector2i(14, -4)) == "quartz", "Quartz remains hand-gatherable")
	_check(game.get_node("ResourcePatches").get_child_count() > 0, "Resource patches render through shared mesh batches")
	for item in Factory.ITEMS:
		Factory.add_items(item, 100)
	game.build.cast.disconnect(game.player.cast)
	var cells: Array[Vector2i] = []
	var rotors: Dictionary = {}
	for i in MACHINES.size():
		var id: String = MACHINES[i]
		var cell := Vector2i((i % 6) * 2 - 5, floori(i / 6.0) * 2 + 1)
		cells.append(cell)
		var definition: Dictionary = Factory.MACHINES[id]
		if definition.has("gathers"):
			Factory.source_nodes[cell] = definition.gathers[0]
		var path := "res://assets/machines/%s.glb" % id
		_check(ResourceLoader.exists(path), "Imported asset exists for " + id)
		# Call the same placement method invoked when the player clicks with a tool out.
		game.build.aimed_cell = cell
		game.build.aim_point = Factory.cell_to_world(cell)
		game.build.dir = i % 4
		game.build.set_tool(id)
		game.build._try_build_machine()
		_check(Factory.machines.has(cell), "Build tool placed " + id)
		if not view._machine_nodes.has(cell):
			_check(false, "FactoryView instantiated " + id)
			continue
		var machine: Node3D = view._machine_nodes[cell]
		_check(machine.scene_file_path == path, "Placed " + id + " uses its dedicated GLB")
		_check(machine.position.is_equal_approx(Factory.cell_to_world(cell)), id + " origin is grid centered")
		_check(is_equal_approx(wrapf(machine.rotation.y, 0, TAU), wrapf(FactoryView.dir_to_yaw(i % 4), 0, TAU)), id + " placement rotates correctly")
		_check(not machine.find_children("*", "MeshInstance3D").is_empty(), id + " has visible meshes")
		for part in machine.get_children():
			if part is Node3D and part.name.begins_with("Spin"):
				rotors[part] = part.rotation.y

	game.build.set_tool("")
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in cells.size():
		var cell := cells[i]
		var at := Factory.cell_to_world(cell)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.UP * 0.02, 3)
		var hit := view.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and hit.collider.get_meta("cell", null) == cell, MACHINES[i] + " is raycast targetable")
		if not hit.is_empty() and hit.collider.has_meta("cell"):
			var expected_layer := 2 if MACHINES[i] == "ribbon_merger" else 1
			_check(hit.collider.collision_layer == expected_layer, MACHINES[i] + " uses the correct collision layer")
	_check(rotors.size() == 6, "Imported rotors are exposed to FactoryView")
	await get_tree().create_timer(0.15).timeout
	for rotor: Node3D in rotors:
		_check(not is_equal_approx(rotor.rotation.y, rotors[rotor]), String(rotor.name) + " rotates after placement")

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--machine-shot=") and DisplayServer.get_name() != "headless":
			await _capture(game, view, arg.trim_prefix("--machine-shot="))
	_check_recipe_dialog(game, cells[MACHINES.find("kiln")])
	print("Machine placements: %d/%d, rotating parts: %d, failures: %d" % [view._machine_nodes.size(), MACHINES.size(), rotors.size(), _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check_recipe_dialog(game: Node3D, cell: Vector2i) -> void:
	var picker := game.get_node("RecipePicker") as AcceptDialog
	game.player.position = Factory.cell_to_world(cell) + Vector3(0, 0, 2)
	game.build.aimed_cell = cell
	game.build.aimed_object = "cell|%d|%d" % [cell.x, cell.y]
	game.build.aim_point = Factory.cell_to_world(cell)
	game.build._interact()
	_check(picker.visible, "Interacting with a placed kiln opens the recipe picker")
	var choices := picker.find_children("*", "OptionButton", true, false)
	if choices.is_empty():
		_check(false, "Recipe picker contains selectable recipes")
		return
	choices[0].select(1)
	picker.confirmed.emit()
	_check(Factory.machines[cell].selected_recipe == "moon_glass", "Selecting a recipe applies to the placed kiln")
	picker.hide()


func _capture(game: Node3D, view: FactoryView, path: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.player.hide()
	for child in game.get_children():
		if child is CanvasLayer:
			child.hide()
	for label: Label3D in view._labels.values():
		label.hide()
	# The same camera and lighting used by gameplay, with a fixed overview framing.
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	camera.make_current()
	for i in 2:
		camera.position = Vector3(0, 15, 35 if i == 0 else -18)
		camera.look_at(Vector3(1, 0, 9))
		await _save_shot(path + ("_south.png" if i == 0 else "_north.png"))
	camera.size = 6.5
	camera.position = Vector3(21, 5.8, -1.0)
	camera.look_at(Vector3(28.8, 0.2, -7.0))
	await _save_shot(path + "_quartz.png")


func _save_shot(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(path) == OK, "Saved in-game screenshot " + path)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed += 1
		push_error(message)
