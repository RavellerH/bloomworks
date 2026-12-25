extends SceneTree
## Headless test for the wardrobe: every item has its pieces and picture, every look can be worn and saved.
## Run: godot --headless --path . -s res://tests/test_wardrobe.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var wardrobe: Script = load("res://scripts/player/wardrobe.gd")
	var witch: CharacterBody3D = load("res://scripts/player/player.gd").new()
	root.add_child(witch)
	for slot: String in wardrobe.SLOTS:
		for item: String in wardrobe.SLOTS[slot][1]:
			for piece: String in wardrobe.SLOTS[slot][1][item][1]:
				_check(piece == "witch" or wardrobe._library.has(piece) or ResourceLoader.exists("res://assets/characters/hats/%s.glb" % piece.trim_prefix("hat:")), "%s %s: %s exists" % [slot, item, piece])
			_check(item == "none" or ResourceLoader.exists("res://assets/ui/icons/wear_%s_%s.png" % [slot, item]), "%s %s has a picture" % [slot, item])
			var look: Dictionary = wardrobe.ready_made(0)
			look[slot] = [item, "a8324a", "ffd56b"]
			witch.wear(look)
			_check(witch.wardrobe.look[slot][0] == item and witch.wardrobe._worn[slot].size() == wardrobe.SLOTS[slot][1][item][1].size(), "%s %s goes on" % [slot, item])
	for top: String in wardrobe.LONG_TOPS:
		for skirt: String in ["plain", "long", "wide"]:
			witch.wear({"top": [top, "a8324a", "ffd56b"], "skirt": [skirt, "a8324a", "ffd56b"]})
			_check(String(witch.wardrobe._worn.top[0].name).ends_with("_legs") or String(witch.wardrobe._worn.top[0].name).ends_with("_slim") == (skirt != "plain"), "%s is cut to go over %s" % [top, skirt])
	for top: String in ["coat", "puff"]:
		witch.wear({"top": [top, "a8324a", "ffd56b"], "skirt": ["gown", "a8324a", "ffd56b"]})
		_check((witch.wardrobe._worn.skirt[0].get_surface_override_material(0).get_shader_parameter("_Under") != null) == (top == "coat"), "a ball gown stays under a coat, not under a blouse (%s)" % top)
	witch.wear({"top": ["robe", "a8324a", "ffd56b"], "skirt": ["gown", "a8324a", "ffd56b"]})
	_check(not witch.wardrobe._worn.skirt[0].visible, "nothing pokes out of a robe")
	for i in wardrobe.LOOKS.size():
		witch.apply_outfit(i)
		_check(wardrobe.name_of(witch.wardrobe.look) == wardrobe.LOOKS[i][0], "look %d knows its name" % i)
		for slot in wardrobe.LOOKS[i][1]:
			_check(wardrobe.SLOTS[slot][1].has(wardrobe.LOOKS[i][1][slot][0]), "look %d: %s is real" % [i, slot])
	var kept: Dictionary = witch.wardrobe.look.duplicate(true)
	witch.apply_outfit(0)
	witch.wear(JSON.parse_string(JSON.stringify(kept)))
	_check(witch.wardrobe.look == kept, "a look survives a save")
	witch.wear({"hat": ["no such hat", "ffffff", "ffffff"], "hair": ["bob", "ffffff", "ffffff"]})
	_check(witch.wardrobe.look.hat[0] == "none" and witch.wardrobe.look.hair[0] == "bob", "unknown things are left off")
	_check(wardrobe.colours("hat", "circlet") == 0 and wardrobe.colours("hat", "moon") == 2 and wardrobe.colours("neck", "moon") == 0, "how many colours")
	witch.wear({"extra": ["glasses", "ffffff", "ffffff"]})
	_check(witch.wardrobe.look.eyes[0] == "round" and witch.wardrobe.look.extra[0] == "none", "glasses from an old save are still on her nose")
	witch.wear({"eyes": ["heart", "e8bd62", "ff9cbc"], "extra": ["satchel", "8a5a3c", "ffd56b"]})
	_check(witch.wardrobe._worn.eyes.size() == 1 and witch.wardrobe._worn.extra.size() == 1, "glasses and a satchel go together")
	_check(witch.wardrobe._body.get_surface_override_material(0).get_shader_parameter("_Under") > 0.1, "her thighs stay under her skirt")
	# Her own face: every part goes on, outlasts a look and a save, and nothing unknown gets in.
	var faces: Script = load("res://scripts/player/witch_face.gd")
	for id: String in faces.PARTS:
		for style: String in faces.PARTS[id][1]:
			var face: Dictionary = faces.PLAIN.duplicate(true)
			face[id][0] = style
			if not faces.colours(id).is_empty():
				face[id][1] = faces.colours(id).back()
			witch.wardrobe.make_up(face)
			_check(witch.wardrobe.face.worn == face, "%s %s goes on" % [id, style])
			_check(style in ["none", "own", "same"] or faces.SHAPES.has(style) or ResourceLoader.exists(faces.MASKS % [id, style]), "%s %s has a mask" % [id, style])
	# The shape of it: every knob moves her face, and it stops at its ends.
	var shapes: Mesh = witch.wardrobe.face._face.mesh
	for id: String in faces.FORMS:
		witch.wardrobe.face.form(id, 0.5)
		_check(id == "lips" or is_equal_approx(witch.wardrobe.face._face.get("blend_shapes/Form_" + id), 0.5), "%s can be shaped" % id)
	_check(shapes.get_blend_shape_count() > 60, "she keeps every expression as well")
	_check(faces.whole({"form": {"chin": 9.0, "wings": 1.0, "nose": "big"}}).form == {"chin": 1.0}, "a shape stops at its end, and unknown ones are left off")
	var hers: Dictionary = faces.surprise()
	witch.wardrobe.make_up(hers)
	witch.apply_outfit(3)
	_check(witch.wardrobe.face.worn == hers, "a new look leaves her face alone")
	witch.wardrobe.make_up(JSON.parse_string(JSON.stringify(hers)))
	_check(witch.wardrobe.face.worn == hers, "a face survives a save")
	var painted: Material = witch.wardrobe.face._face.get_surface_override_material(3)
	witch.set_first_person(true)
	witch.set_first_person(false)
	_check(witch.wardrobe.face._face.get_surface_override_material(3) == painted, "looking through her eyes leaves her make-up on")
	witch.wear({"legs": ["bare", "ffffff", "ffffff"], "top": ["puff", "a8324a", "ffffff"]})
	witch.wardrobe.make_up({"skin": ["own", "74452e"], "nose": ["big", ""]})
	_check(witch.wardrobe.look.legs[0] == "bare" and witch.wardrobe.look.top[0] == "puff" and not witch.wardrobe.face.worn.has("nose"), "bare legs match, and unknown parts are left off")
	var story: Node = root.get_node("StoryState")
	_check(story.address("Hello{, name}. Come in, little witch.") == "Hello. Come in, little witch.", "nobody knows her name yet")
	story.witch_name = "Luna"
	_check(story.address("Hello{, name}. Come in, little witch.") == "Hello, Luna. Come in, Luna.", "people use her name")
	var pictures := range(wardrobe.LOOKS.size()).map(func(i: int): return "look_%d" % i)
	for slot: String in wardrobe.SLOTS:
		for item: String in wardrobe.SLOTS[slot][1]:
			if item != "none":
				pictures.append("wear_%s_%s" % [slot, item])
	for id: String in root.get_node("Factory").ITEMS:
		pictures.append("item_" + id)
	for picture: String in pictures:
		_check(ResourceLoader.exists("res://assets/ui/icons/%s.png" % picture), "there is a picture of " + picture)
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
