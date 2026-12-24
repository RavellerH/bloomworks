extends SceneTree
## Every sound that anything asks for has a file, and loops are kept apart from what is played once.


func _init() -> void:
	await process_frame
	var sound = root.get_node("Sound")
	var bad := []
	var have := func(name: String) -> void:
		if not ResourceLoader.exists("res://assets/sounds/%s.ogg" % name):
			bad.append(name)
	for table: Dictionary in [sound.MACHINES, sound.HEARTHS]:
		for one: Array in table.values():
			have.call(one[0])
	for name: String in sound.TRAVEL.values():
		have.call(name)
	for name: String in sound.AIR:
		have.call("air_" + name)
	for spot: Array in sound.SPOTS:
		have.call(spot[1])
	for id: String in sound.CUES:
		var last := [0, 0.0]
		for cue: Array in sound.CUES[id]:
			have.call(cue[2])
			if cue[0] < last[0] or cue[0] == last[0] and cue[1] < last[1]:
				bad.append("%s: cues out of order" % id)
			last = cue
	for floor in ["grass", "stone", "wood", "snow", "sand", "water", "glass"]:
		for i in 3:
			have.call("step_%s_%d" % [floor, i])
	var call := RegEx.create_from_string("(?:Sound\\.(?:play|at|stream)|\\b_built)\\(\"([a-z_0-9]+)\"")
	for dir in DirAccess.get_directories_at("res://scripts"):
		for file in DirAccess.get_files_at("res://scripts/" + dir):
			if file.ends_with(".gd"):
				for hit in call.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [dir, file])):
					if not hit.get_string(1).ends_with("_"):   # the rest of the name is worked out
						have.call(hit.get_string(1))
	print("PASS" if bad.is_empty() else "FAIL: %s" % [bad])
	quit(0 if bad.is_empty() else 1)
