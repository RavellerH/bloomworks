extends SceneTree
## Takes a portrait of every townsperson from their own model into assets/ui/faces/<id>.png, for
## the journal and the request board. Needs a window (not --headless).
## Run: godot --path . -s res://tools/render_faces.gd   then re-import. Pass ids after -- for a few.

const OUT := "res://assets/ui/faces/"
const SIZE := 256


func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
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
	env.environment.ambient_light_color = Color("e6dcf5")
	env.environment.ambient_light_energy = 0.5
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 25, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 18.0
	view.add_child(cam)
	cam.make_current()
	var town: Node = root.get_node("Town")
	var only := OS.get_cmdline_user_args()
	for id: String in town.NPCS:
		if not only.is_empty() and not id in only:
			continue
		var npc: Node3D = load("res://scripts/town/npc.gd").new()
		npc.id = id
		view.add_child(npc)
		npc.set_process(false)
		npc.set_physics_process(false)
		npc._label.visible = false
		npc._marker.visible = false
		npc._model.rotation.y = PI
		npc._anim.play(&"ual/Idle")
		npc._shape("ALL_Fun", 0.55)
		await create_timer(0.6).timeout
		var head: Vector3 = npc.head_position() + Vector3(0, 0.01, 0)
		cam.look_at_from_position(head + Vector3(0.42, 0.06, 1.6), head)
		await create_timer(0.3).timeout
		view.get_texture().get_image().save_png(OUT + id + ".png")
		npc.queue_free()
		await process_frame
	var school: Script = load("res://scripts/world/school_folk.gd")
	for id: String in school.WHO:
		if not only.is_empty() and not id in only:
			continue
		var one: Node3D = load("res://scripts/world/school_person.gd").new()
		one.id = id
		view.add_child(one)
		one.set_process(false)
		one._label.visible = false
		one._model.rotation.y = PI
		one._shape("ALL_Fun", 0.55)
		await create_timer(0.6).timeout
		var head: Vector3 = one.head_position() + Vector3(0, 0.01, 0)
		cam.look_at_from_position(head + Vector3(0.42, 0.06, 1.6), head)
		await create_timer(0.3).timeout
		view.get_texture().get_image().save_png(OUT + id + ".png")
		one.queue_free()
		await process_frame
	quit()
