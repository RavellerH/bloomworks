extends SceneTree
## Takes the wardrobe's little pictures: each ready-made look on the witch, and each thing she can
## wear, close up, into assets/ui/icons/look_<n>.png and wear_<slot>_<item>.png. Needs a window.
## Run: godot --path . -s res://tools/render_wardrobe.gd   then re-import. Pass names after -- for a few.

const OUT := "res://assets/ui/icons/"
const SIZE := 200


func _init() -> void:
	await process_frame
	var wardrobe: Script = load("res://scripts/player/wardrobe.gd")
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.9
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	view.add_child(cam)
	var witch: CharacterBody3D = load("res://scripts/player/player.gd").new()
	view.add_child(witch)
	witch.set_physics_process(false)
	witch._wand.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in wardrobe.LOOKS.size():
		witch.apply_outfit(i)
		await _snap(view, cam, Vector3(0, 0.95, 0), 4.35, 0.25, "look_%d" % i)
	var where := {"hair": [Vector3(0, 1.42, 0), 1.35, 0.4], "hat": [Vector3(0, 1.62, 0), 1.8, 0.4], "top": [Vector3(0, 1.12, 0), 2.1, 0.3], "skirt": [Vector3(0, 0.70, 0), 2.2, 0.3],
		"back": [Vector3(0, 0.95, 0), 3.0, PI - 0.5], "legs": [Vector3(0, 0.38, 0), 2.1, 0.4], "feet": [Vector3(0, 0.22, 0), 1.5, 0.7], "hands": [Vector3(0, 0.80, 0), 2.0, 0.3], "neck": [Vector3(0, 1.22, 0), 0.95, 0.3], "extra": [Vector3(0, 1.12, 0), 2.1, 0.5]}
	for slot: String in wardrobe.SLOTS:
		for item: String in wardrobe.SLOTS[slot][1]:
			if item == "none":
				continue
			var dyed := ["ffffff", "ffffff"]
			for made: Array in wardrobe.LOOKS:
				if made[1].get(slot, [""])[0] == item:
					dyed = [made[1][slot][1], made[1][slot][2]]
					break
			if dyed == ["ffffff", "ffffff"] and wardrobe.colours(slot, item) > 0:
				dyed = ["c9b6f2", "ffd56b"]
			var look: Dictionary = wardrobe.ready_made(0)
			look[slot] = [item, dyed[0], dyed[1]]
			for other in ["hat", "back", "neck", "extra"]:
				if other != slot:
					look[other] = ["none", "ffffff", "ffffff"]
			witch.wear(look)
			var at: Array = where[slot] if not (slot == "extra" and item == "glasses") else where.hair
			await _snap(view, cam, at[0], at[1], at[2], "wear_%s_%s" % [slot, item])
	print("done")
	quit()


func _snap(view: SubViewport, cam: Camera3D, at: Vector3, far: float, turn: float, file: String) -> void:
	if not OS.get_cmdline_user_args().is_empty() and not file in OS.get_cmdline_user_args():
		return
	cam.make_current()
	cam.look_at_from_position(at + Vector3(sin(turn), 0.10, -cos(turn)) * far, at)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(OUT + file + ".png")
