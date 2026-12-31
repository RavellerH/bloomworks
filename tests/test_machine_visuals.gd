extends Node
## Run this scene headlessly for placement checks, or pass -- --machine-shot=<base path>
## to a normal Godot launch to capture both sides of the in-game lineup.

const GAME := preload("res://scenes/main.tscn")
const MACHINES := [
	"crystal_chipper", "dew_collector", "cloud_spinner", "beehive", "mushroom_ring", "ribbon_merger",
	"kiln", "spinning_wheel", "carpenter_bench", "ember_hearth", "loom", "dye_vat",
	"moon_mill", "moon_churn", "hearth_oven", "grand_alembic", "jarring_table", "whisking_basin", "comet_carousel", "aether_sieve", "transmutation_mirror",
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
	var grown := 0
	for i in MACHINES.size():
		var id: String = MACHINES[i]
		var cell := Vector2i((i % 6) * 2 - 5, floori(i / 6.0) * 2 + 1)
		var large := FactoryView.grows(id)
		if large:
			while grown < 4900:          # the next place with room for it
				cell = Vector2i(-35 + grown % 70, 12 + grown / 70)
				grown += 1
				var under: Dictionary = game.build._stand(cell, id, i % 4, true, 0.0)
				if not under.is_empty() and absf(under.h) < 0.05 and Factory.can_place(id, cell, under.ground, under.h, i % 4, true):
					break
		cells.append(cell)
		var definition: Dictionary = Factory.MACHINES[id]
		if definition.has("gathers"):
			Factory.source_nodes[cell] = definition.gathers[0]
		var path := "res://assets/machines/%s.glb" % FactoryView.look(id, large)
		_check(ResourceLoader.exists(path), "Imported asset exists for " + id)
		# Call the same placement method invoked when the player clicks with a tool out.
		game.build.aimed_cell = cell
		game.build.aim_point = Factory.cell_to_world(cell)
		game.build.dir = i % 4
		game.build.set_tool(id)
		game.build.aim_point += FactoryView.middle(id, large).rotated(Vector3.UP, FactoryView.dir_to_yaw(i % 4))
		game.build._try_build_machine()
		_check(Factory.machines.has(cell), "Build tool placed " + id)
		if not view._machine_nodes.has(cell):
			_check(false, "FactoryView instantiated " + id)
			continue
		var machine: Node3D = view._machine_nodes[cell]
		_check(machine.scene_file_path == path, "Placed " + id + " uses its dedicated GLB")
		_check(machine.position.distance_to(Factory.cell_to_world(cell)) < 0.05, id + " origin is grid centered")
		_check(is_equal_approx(wrapf(machine.rotation.y, 0, TAU), wrapf(FactoryView.dir_to_yaw(i % 4), 0, TAU)), id + " placement rotates correctly")
		_check(not machine.find_children("*", "MeshInstance3D").is_empty(), id + " has visible meshes")
		for part in machine.get_children():
			if part is Node3D and part.name.begins_with("Spin"):
				rotors[part] = part.rotation.y

	for part: Node3D in rotors:
		if part is MeshInstance3D:
			for k in part.get_surface_override_material_count():
				_check(part.get_surface_override_material(k) == null, part.name + " keeps the colours of its own mesh")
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
	_check(rotors.size() == 34, "Imported rotors are exposed to FactoryView")
	await get_tree().create_timer(0.15).timeout
	for rotor: Node3D in rotors:
		_check(not is_equal_approx(rotor.rotation.y, rotors[rotor]), String(rotor.name) + " rotates after placement")

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--machine-shot=") and DisplayServer.get_name() != "headless":
			await _capture(game, view, arg.trim_prefix("--machine-shot="))
	var total_placed := view._machine_nodes.size()
	_check_recipe_dialog(game, cells[MACHINES.find("kiln")])
	await _check_cargo_and_broom(game, view)
	_check_navigation(game)
	print("Machine placements: %d/%d, rotating parts: %d, cargo models: %d, failures: %d" % [
		total_placed, MACHINES.size(), rotors.size(), view._item_mm.size(), _failed])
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
	choices[0].select(picker._recipe_ids.find("moon_glass"))
	picker.confirmed.emit()
	_check(Factory.machines[cell].selected_recipe == "moon_glass", "Selecting a recipe applies to the placed kiln")
	picker.hide()


func _check_cargo_and_broom(game: Node3D, view: FactoryView) -> void:
	var unique_meshes := {}
	for id in Factory.ITEMS:
		var cargo: MultiMesh = view._item_mm[id].multimesh
		_check(cargo.mesh is ArrayMesh and cargo.mesh.get_surface_count() == 1, id + " uses one baked cargo surface")
		var bounds := cargo.mesh.get_aabb()
		_check(bounds.size.length() < 0.7 and bounds.position.y >= -0.035, id + " fits the ribbon")
		unique_meshes[cargo.mesh] = true
	_check(unique_meshes.size() == Factory.ITEMS.size(), "Each item has a dedicated cargo mesh")

	Town.debug_set_hour(9.0)
	_trigger_debug_action(game, "debug_time_preset")
	_check(is_equal_approx(Town.hour(), 12.0), "Time preset advances to noon")
	_trigger_debug_action(game, "debug_time_freeze")
	_trigger_debug_action(game, "debug_time_back")
	_check(is_equal_approx(Town.hour(), 11.0), "Time can be stepped backward while frozen")
	_trigger_debug_action(game, "debug_time_forward")
	var cargo_ids := ["clay", "wood", "moonpetal", "sugar_crystal", "moon_potion", "glowing_lantern"]
	for i in cargo_ids.size():
		var cell := Vector2i(i - 3, -2)
		_check(Factory.place("ribbon", cell, 1), "Placed sample cargo ribbon")
		_check(Factory.accept(cell, cargo_ids[i], cell + Vector2i.LEFT), "Ribbon received " + cargo_ids[i])
	await get_tree().create_timer(0.12).timeout
	for id in cargo_ids:
		var mm: MultiMesh = view._item_mm[id].multimesh
		_check(mm.instance_count == 1, "Live ribbon displays " + id)
		if mm.instance_count == 1 and DisplayServer.get_name() != "headless":
			_check(mm.get_instance_transform(0).origin.y > 0.45, id + " rides above the ribbon")
	var probe := Vector2i(4, -2)
	_check(Factory.place("ribbon", probe, 1) and Factory.accept(probe, "clay_brick", probe + Vector2i.LEFT), "Moving cargo probe accepts a brick")
	await get_tree().create_timer(0.11).timeout
	var progress_before: float = Factory.machines[probe].progress
	var cargo_probe: MultiMesh = view._item_mm["clay_brick"].multimesh
	var brick_x := 0.0
	if DisplayServer.get_name() != "headless" and cargo_probe.instance_count == 1:
		brick_x = cargo_probe.get_instance_transform(0).origin.x
	await get_tree().create_timer(0.18).timeout
	_check(Factory.machines[probe].progress > progress_before, "Cargo travels along the simulated ribbon")
	if DisplayServer.get_name() != "headless" and cargo_probe.instance_count == 1:
		_check(cargo_probe.get_instance_transform(0).origin.x > brick_x + 0.15, "The visible brick moves with the ribbon")
	Factory.remove(probe)
	_check(is_equal_approx(Town.hour(), 12.0), "Debug clock stays frozen at noon")

	var player = game.player
	player.position = Vector3(0, 0.15, -7.4)
	player.velocity = Vector3.ZERO
	player.set_flying(true)
	await get_tree().create_timer(0.40).timeout
	_check(player.flying and player.position.y > 0.35, "Broom mounts and lifts the player")
	_check(player._broom.visible and player._anim.current_animation == &"ual/Sitting_Idle", "Rider uses the mounted animation")
	var hips: Vector3 = player._body.transform * (player._skeleton.transform * player._skeleton.get_bone_global_pose(player._hips).origin)
	_check(hips.distance_to(player._broom.position) < 0.25, "Seated hips stay close to the broom")
	player.set_first_person(true)
	var hat_parts: Array[Node] = player.wardrobe._worn.hat[0].find_children("*", "MeshInstance3D", true, false)
	_check(not hat_parts.is_empty() and hat_parts.all(func(mi: MeshInstance3D) -> bool: return mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY) and player.camera.position.z < 0.0, "Mounted first-person view leaves only the hat's shadow")
	var skinned_body: Array[Node] = player._skeleton.find_children("Body*", "MeshInstance3D", true, false)
	_check(not skinned_body.is_empty(), "Test finds the rider's skinned body")
	for mesh: MeshInstance3D in skinned_body:
		_check(mesh.visible, "First person keeps the skinned body visible")
	player.set_first_person(false)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cargo-shot=") and DisplayServer.get_name() != "headless":
			await _capture_cargo(game, view, arg.trim_prefix("--cargo-shot="))
	var before_z: float = player.position.z
	Input.action_press("move_forward")
	await get_tree().create_timer(0.28).timeout
	Input.action_release("move_forward")
	_check(player.position.z < before_z - 0.35, "Mounted movement follows the camera heading")
	_check(player._flight_wind.emitting, "Wind appears at flying speed")
	Input.action_press("fly_down")
	await get_tree().create_timer(1.10).timeout
	Input.action_release("fly_down")
	_check(not player.flying and not player._broom.visible, "Touching down restores the walking rig")


func _check_navigation(game: Node3D) -> void:
	var mini := game.get_node("Minimap") as CanvasLayer
	var world = game.get_node("WorldMap")
	var catalog = game.get_node("BuildMenu")
	mini._unhandled_input(_pressed("toggle_minimap"))
	_check(not mini.visible, "M closes the minimap")
	mini._unhandled_input(_pressed("toggle_minimap"))
	_check(mini.visible, "M opens the minimap")
	for id in Factory.MACHINES.keys() + Structures.PIECES.keys() + Decor.ITEMS.keys():
		if not Structures.PIECES.get(id, {}).get("hidden", false):          # those are never in a list to pick from
			_check(UiKit.tool_icon(id) != null, "icon for %s" % id)
	for id in Factory.ITEMS:
		_check(UiKit.item_icon(id) != null, "icon for item %s" % id)
	world._unhandled_input(_pressed("toggle_world_map"))
	_check(world._panel.visible and not world._resources.is_empty() and game.build.menu_open, "N shows the island chart")
	world._unhandled_input(_pressed("toggle_world_map"))
	_check(not world._panel.visible and not game.player.controls_locked, "Closing the map restores controls")
	catalog._unhandled_input(_pressed("quick_build"))
	catalog._search.text = "kiln"
	catalog._fill_menu()
	_check(catalog._menu.visible and catalog._first_match == "kiln", "Quick build searches the machine catalog")
	catalog._search.text_submitted.emit("kiln")
	_check(game.build.tool == "kiln" and not catalog._menu.visible, "Enter equips the filtered tool")
	game.build.set_tool("")


func _trigger_debug_action(game: Node3D, action: StringName) -> void:
	game._unhandled_input(_pressed(action))


func _pressed(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _capture_cargo(game: Node3D, view: FactoryView, path: String) -> void:
	for child in game.get_children():
		if child is CanvasLayer:
			child.hide()
	for label: Node3D in view._labels.values():
		label.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.position = Vector3(-7.0, 3.5, -11.0)
	camera.fov = 52.0
	camera.look_at(Vector3(0.2, 1.30, -2.9))
	camera.make_current()
	await _save_shot(path + "_day.png")
	Input.action_press("move_forward")
	await get_tree().create_timer(0.36).timeout
	var rider_at: Vector3 = game.player.global_position
	camera.position = rider_at + Vector3(2.7, 1.25, -3.7)
	camera.look_at(rider_at + Vector3.UP * 0.82)
	await _save_shot(path + "_broom.png")
	game.player.camera.make_current()
	await _save_shot(path + "_third_person.png")
	game.player.set_first_person(true)
	var pitch: float = game.player._pitch.rotation.x
	game.player._pitch.rotation.x = -0.72
	await _save_shot(path + "_first_person.png")
	Input.action_release("move_forward")
	game.player._pitch.rotation.x = pitch
	game.player.set_first_person(false)
	camera.make_current()
	Town.debug_set_hour(23.0)
	camera.position = Vector3(-7.0, 3.5, -11.0)
	camera.look_at(Vector3(0.2, 1.30, -2.9))
	await _save_shot(path + "_night.png")


func _capture(game: Node3D, view: FactoryView, path: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.player.hide()
	for child in game.get_children():
		if child is CanvasLayer:
			child.hide()
	for label: Node3D in view._labels.values():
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
