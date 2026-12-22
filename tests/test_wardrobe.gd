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
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
