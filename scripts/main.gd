extends Node3D
## Bootstraps the prototype world in code: sky, light, ground, ore patches, player, build system, HUD.

const PLAYER := preload("res://scripts/player/player.gd")
const BUILD := preload("res://scripts/build/build_system.gd")
const BUILD_UI := preload("res://scripts/ui/build_ui.gd")
const DIALOGUE_UI := preload("res://scripts/ui/dialogue_ui.gd")
const SAVE_PATH := "user://bloomworks_save.json"
const ORE_SEED := 7  # fixed, so source nodes sit in the same cells every run and saves line up

var player: CharacterBody3D
var build: Node3D
var hud: Label
var _outfit_name := ""


func _ready() -> void:
	_make_environment()
	_make_ground()
	_make_ore_patches()

	add_child(FactoryView.new())
	add_child(StructureView.new())

	player = PLAYER.new()
	player.position = Vector3(0, 1, 6)
	player.outfit_changed.connect(func(n): _outfit_name = n)
	add_child(player)

	build = BUILD.new()
	build.camera = player.camera
	build.player = player
	add_child(build)

	for id in Factory.STARTING_ITEMS:
		Factory.add_items(id, Factory.STARTING_ITEMS[id])

	_make_hud()
	var ui := BUILD_UI.new()
	ui.build = build
	add_child(ui)
	_outfit_name = player.OUTFITS[player.outfit_index].name

	add_child(TownView.new())
	var dialogue := DIALOGUE_UI.new()
	add_child(dialogue)
	build.talk_requested.connect(func(npc: Node3D):
		npc.listen(player.global_position)
		dialogue.say(npc.id, Town.talk(npc.id, _outfit_name)))

	# Dev flags: `godot --path . -- --demo [--shot=out.png]`
	var args := OS.get_cmdline_user_args()
	if "--demo" in args:
		_build_demo_factory()
	for a in args:
		if a.begins_with("--shot="):
			_screenshot_later(a.trim_prefix("--shot="))


func _build_demo_factory() -> void:
	Factory.place("gatherer", Vector2i(-5, -4), 1)  # east edge of the moonpetal patch
	for x in range(-4, -2):
		Factory.place("ribbon", Vector2i(x, -4), 1)
	Factory.place("cauldron", Vector2i(-2, -4), 1)
	for x in range(-1, 2):
		Factory.place("ribbon", Vector2i(x, -4), 1)
	Factory.place("chest", Vector2i(2, -4), 0)
	player.position = Vector3(-3, 0.1, 3)
	build.set_tool("ribbon")
	if "--fly" in OS.get_cmdline_user_args():
		player.set_flying(true)


func _screenshot_later(path: String) -> void:
	await get_tree().create_timer(20.0).timeout
	print("frames=", Engine.get_frames_drawn(), " physics=", Engine.get_physics_frames(), " stored=", Factory.totals)
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _make_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("9fb6ff")
	sky_mat.sky_horizon_color = Color("ffd9ec")
	sky_mat.ground_horizon_color = Color("ffd9ec")
	sky_mat.ground_bottom_color = Color("c7e8c0")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0f6")
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color("fff3e0")
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	add_child(sun)


func _make_ground() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	plane.material = Palette.toon(Color("bfe8a8"))
	mi.mesh = plane
	body.add_child(mi)
	add_child(body)


func _make_ore_patches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ORE_SEED
	# Herb patch, crystal bed, fallen logs, stone rubble.
	var patches := {Vector2i(-6, -4): "moonpetal", Vector2i(6, -6): "sugar_crystal", Vector2i(-8, 6): "wood", Vector2i(9, 5): "stone"}
	for center in patches:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if absi(x) + absi(y) == 2 and rng.randf() < 0.5:
					continue
				var cell: Vector2i = center + Vector2i(x, y)
				Factory.source_nodes[cell] = patches[center]
				var rock := Palette.box(Vector3(1.6, 0.25, 1.6), Factory.ITEMS[patches[center]].color)
				rock.position = Factory.cell_to_world(cell) + Vector3(0, 0.12, 0)
				rock.rotation.y = rng.randf() * 0.4
				add_child(rock)
				# Little glowing sprouts/crystals so source nodes read as magical.
				for k in 3:
					var bud := Palette.cyl(0.0, 0.12, 0.45, Factory.ITEMS[patches[center]].color, Vector3(rng.randf_range(-0.5, 0.5), 0.45, rng.randf_range(-0.5, 0.5)), true)
					rock.add_child(bud)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		save_game()
	elif event.is_action_pressed("quick_load"):
		load_game()


func save_game() -> void:
	var data := {
		"factory": Factory.to_save(),
		"structures": Structures.to_save(),
		"town": Town.to_save(),
		"player": {"position": [player.position.x, player.position.y, player.position.z], "outfit": player.outfit_index},
		"hotbar": build.hotbar,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		build.say("Couldn't save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	build.say("Saved")


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		build.say("No save yet (F5 to save)")
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not data.has("factory"):
		build.say("Save file is damaged")
		return
	Factory.from_save(data.factory)
	Structures.from_save(data.get("structures", {"pieces": {}}))
	Town.from_save(data.get("town", {}))
	var p: Array = data.player.position
	player.position = Vector3(p[0], p[1], p[2])
	player.velocity = Vector3.ZERO
	player.apply_outfit(int(data.player.outfit))
	for i in mini(data.hotbar.size(), build.HOTBAR_SIZE):
		var id: String = data.hotbar[i]
		build.hotbar[i] = id if build.is_tool(id) else ""
	build.set_tool("")
	build.say("Loaded")


func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.add_theme_font_size_override("font_size", 28)
	layer.add_child(cross)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_color_override("font_color", Color("5a3d5c"))
	hud.add_theme_color_override("font_outline_color", Color.WHITE)
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)


func _process(_delta: float) -> void:
	var t: String = build.tool
	var tool_name: String = build.name_of(t) if t != "" else "(none)"
	if build.is_piece(t):
		tool_name += " (%s)" % Structures.MATERIALS[build.material].name
	var stored := ""
	for id in Factory.totals:
		if Factory.totals[id] > 0:
			stored += "\n  %s: %d" % [Factory.ITEMS[id].name, Factory.totals[id]]
	var looking := ""
	if build.aimed_object.begins_with("cell|") and Factory.machines.has(build.aimed_cell):
		var c: Vector2i = build.aimed_cell
		looking = "\n%s\n  %s\n  %s" % [Factory.MACHINES[Factory.machines[c].type].name, FactoryView.status_line(c), FactoryView.recipe_line(c)]
	elif build.aimed_object.begins_with("npc|"):
		looking = "\nE: talk to %s" % Town.NPCS[build.aimed_object.trim_prefix("npc|")].name
	hud.text = Town.clock_text() + "   (town: fly north)\nTool: %s   Facing: %s\nOutfit: %s   View: %s\nStash:%s\n%s\n%s\n\nTab build menu · 1-9 hotbar · Q put away · R rotate · LMB build (drag for rows) · RMB dismantle · E gather/door/talk · T material\nV view · C outfit · F broom (Space/Ctrl up/down) · F5 save · F9 load" % [
		tool_name, ["N", "E", "S", "W"][build.dir], _outfit_name,
		"First person" if player.first_person else "Third person",
		stored if stored != "" else " (empty)",
		looking,
		build.message,
	]
