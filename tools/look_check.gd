extends SceneTree
## What the headless tests can't see: that the world still looks like itself. Draws a few places and measures
## them. Run with a window: godot --path . -s res://tools/look_check.gd  (add -- <folder> to keep the pictures)

## Hour, eye, what it looks at, and what has to be so: [name, least, most] of what _measure() gives.
const VIEWS := [
	["the meadow is green", 12.0, Vector3(0, 4, 24), Vector3(0, 0, 8), "green", 0.80, 1.0],
	["noon isn't burnt out", 12.0, Vector3(4, 3.2, -68), Vector3(-1, 2.4, -92), "burnt", 0.0, 0.10],
	["the evening's still light", 18.2, Vector3(4, 3.2, -68), Vector3(-1, 2.4, -92), "light", 0.30, 0.75],
	["the night isn't black", 22.0, Vector3(4, 3.2, -68), Vector3(-1, 2.4, -92), "light", 0.17, 0.45],
]


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	for screen in main.get_children():
		if screen.has_method("_dismiss"):      # the title
			screen.queue_free()
	await create_timer(1.5).timeout
	main.playing = true
	for layer in main.get_children():
		if layer is CanvasLayer:
			layer.visible = false
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	root.get_node("Weather").debug_kind = "clear"
	var cam := Camera3D.new()
	cam.far = 2000.0
	cam.fov = 60.0
	main.add_child(cam)
	cam.make_current()
	var keep: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	var bad := 0
	for v: Array in VIEWS:
		town.minutes = 1440.0 + v[1] * 60.0
		main.player.global_position = v[3] + Vector3(0, 0.3, 0)
		cam.look_at_from_position(v[2], v[3])
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if keep != "":
			image.save_jpg("%s/%s.jpg" % [keep, String(v[0]).validate_filename().replace(" ", "_")], 0.9)
		var got := _measure(image, v[4])
		var ok: bool = got >= v[5] and got <= v[6]
		bad += int(not ok)
		print("%s: %s (%s %.2f)" % ["PASS" if ok else "FAIL", v[0], v[4], got])
	quit(1 if bad else 0)


func _measure(image: Image, what: String) -> float:
	image.resize(160, 90)
	var got := 0.0
	var many := 0
	for x in 160:
		for y in range(45 if what == "green" else 0, 86):
			var c := image.get_pixel(x, y)
			many += 1
			match what:
				"green": got += float(c.g > c.r * 1.05 and c.g > c.b * 1.2)
				"burnt": got += float(maxf(c.r, maxf(c.g, c.b)) > 0.985)
				"light": got += c.get_luminance()
	return got / many
