extends SceneTree
## Photographs the whole island for the world map: an orthographic camera tilted down from the
## south, noon light, no mist. tools/paint_map.py then turns the picture into the parchment chart.
##   godot --path . -s res://tools/render_map.gd -- <out.png>
## The numbers here must match WORLD_MAP's PITCH, SPAN and CENTRE (scripts/ui/world_map.gd).

const SIZE := Vector2i(4096, 2731)
const PITCH := 52.0
const SPAN := Vector2(2100.0, 1400.0)
const CENTRE := Vector3(0, 20, -5)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.0).timeout
	for c in main.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	town.minutes = 10.0 * 60.0
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_begin > 0.0:
			g.visible = false
		g.visibility_range_end = 0.0
	for n in main.get_children():
		if n.get_script() and (n.get_script().resource_path.ends_with("mist.gd") or n.get_script().resource_path.ends_with("world_rim.gd")):
			n.set_process(false)
			n.visible = false
	main.player.visible = false
	var view := SubViewport.new()
	view.size = SIZE
	view.msaa_3d = Viewport.MSAA_4X
	view.mesh_lod_threshold = 0.0
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SPAN.y
	camera.near = 1.0
	camera.far = 3000.0
	view.add_child(camera)
	camera.rotation_degrees.x = -PITCH
	camera.position = CENTRE + camera.basis.z * 1200.0
	camera.make_current()
	var middle := Camera3D.new()
	main.add_child(middle)
	middle.position = Vector3(0, 60, 0)
	for t in main.find_children("*", "Terrain3D", true, false):
		t.set_camera(middle)
	await create_timer(3.0).timeout
	var day: Node = main.get_node("DayNight")
	day.environment.fog_enabled = false
	day.environment.glow_enabled = false
	day.get_node("Sun").directional_shadow_max_distance = 2600.0
	await create_timer(4.0).timeout
	var out := OS.get_cmdline_user_args()[0]
	view.get_texture().get_image().save_png(out)
	var island: Script = load("res://scripts/world/island.gd")
	var heights := PackedFloat32Array()
	for z in 1024:
		for x in 1024:
			heights.append(island.height(x - 512.0, z - 512.0))
	FileAccess.open(out + ".heights", FileAccess.WRITE).store_buffer(heights.to_byte_array())
	quit()
