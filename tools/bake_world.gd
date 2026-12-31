extends SceneTree
## Builds the world once and saves what it worked out to res://assets/baked/world.res for the
## released game (see scripts/core/baked.gd). tools/build_windows.py runs this before exporting.
## Run: godot --path . -s res://tools/bake_world.gd   (needs a window)
## Only the people, after a change to them: ... -- bodies


func _init() -> void:
	await process_frame
	var baked: Script = load("res://scripts/core/baked.gd")
	baked.recording = true
	if not "bodies" in OS.get_cmdline_user_args():
		root.add_child(load("res://scenes/main.tscn").instantiate())
		await process_frame
		DirAccess.make_dir_recursive_absolute("res://assets/baked")
		var out := Resource.new()
		out.set_meta("parts", baked.made)
		var err := ResourceSaver.save(out, baked.PATH, ResourceSaver.FLAG_COMPRESS)
		print("baked ", baked.made.size(), " parts, ", error_string(err))
	DirAccess.make_dir_recursive_absolute(baked.BODIES)
	for file in DirAccess.get_files_at("res://assets/characters/npcs"):
		if file.ends_with(".vrm"):
			_shrink(file.get_basename(), baked.BODIES)
	quit()


## Saves a copy of a townsperson with their face shaped, and their pictures in the graphics card's own compressed format.
func _shrink(who: String, folder: String) -> void:
	var body: PackedScene = ResourceLoader.load("res://assets/characters/npcs/%s.vrm" % who, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var node := body.instantiate()
	var done := {}
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for s in part.mesh.get_surface_count():
			var mat := part.get_active_material(s)
			while mat is ShaderMaterial:
				for uniform in mat.shader.get_shader_uniform_list():
					var picture = mat.get_shader_parameter(uniform.name)
					if picture is ImageTexture and not done.has(picture) and picture.get_width() >= 64 and picture.get_width() % 4 == 0 and picture.get_height() % 4 == 0:
						done[picture] = true
						var img: Image = picture.get_image()
						if not img.is_compressed():
							img.compress(Image.COMPRESS_BPTC)
							picture.set_image(img)
				mat = mat.next_pass
		if part.mesh.get_blend_shape_count() > 0:
			part.mesh = load("res://scripts/core/face_look.gd").fitted(part.mesh, who in load("res://scripts/town/gait.gd").MEN)
		elif not who in load("res://scripts/town/gait.gd").CHILDREN and load("res://scripts/core/face_look.gd")._sewn(part.mesh):
			part.mesh = load("res://scripts/core/cloth_edge.gd").measured(part.mesh)
	node.scene_file_path = ""
	body = PackedScene.new()
	body.pack(node)
	node.free()
	print("body ", who, " ", done.size(), " pictures ", error_string(ResourceSaver.save(body, folder + who + ".scn", ResourceSaver.FLAG_COMPRESS)))
