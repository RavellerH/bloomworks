extends SceneTree
## Headless test for the things she does for the pleasure of it: every grace and way of standing is a
## pose that exists, the snacks and night things are really there, and a save keeps her scent and looks.
## Run: godot --headless --path . -s res://tests/test_graces.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	var graces: GDScript = load("res://scripts/player/graces.gd")
	var manners: GDScript = load("res://scripts/town/manners.gd")
	var rituals: GDScript = load("res://scripts/player/rituals.gd")
	var wheel: GDScript = load("res://scripts/player/spell_wheel.gd")
	var remarks: GDScript = load("res://scripts/town/remarks.gd")
	var wardrobe: GDScript = load("res://scripts/player/wardrobe.gd")
	for id: String in graces.ALL:
		_check(manners.GESTURES.has(graces.ALL[id][1]), "%s is a gesture" % id)
		_check(graces.ALL[id][2] == "" or ResourceLoader.exists("res://assets/sounds/%s.ogg" % graces.ALL[id][2]), "%s: its sound" % id)
	for id: String in graces.STANDS:
		_check(manners.STANCES.has(id), "%s is a way to stand" % id)
	for id: String in graces.ANSWERS:
		_check(manners.GESTURES.has(graces.ANSWERS[id][0]) and manners.GESTURES.has(graces.ANSWERS[id][1]) and not graces.ANSWERS[id][3].is_empty(), "%s is answered" % id)
	for what: String in wheel.SNACKS:
		_check(ResourceLoader.exists("res://assets/sites/snack_%s.glb" % what), "%s can be called up" % what)
	for spell: Array in wheel.SPELLS:
		_check(wheel.COLOURS.has(spell[0]), "%s has a colour" % spell[0])
	for part: Dictionary in [rituals.NIGHT, rituals.TUB]:
		var whole: Dictionary = wardrobe.whole(part)
		for slot: String in part:
			_check(whole[slot][0] == part[slot][0], "%s: %s is in the wardrobe" % [slot, part[slot][0]])
	for what: String in ["brushed", "scent", "bathed"]:
		for id: String in remarks.LOOKS[what]:
			_check(town.NPCS.has(id), "%s notices (%s)" % [id, what])

	var player: Node3D = load("res://scripts/player/player.gd").new()
	root.add_child(player)
	var mine: CanvasLayer = rituals.new()
	mine.player = player
	root.add_child(mine)
	rituals.scent = "rose"
	rituals._did = {"scent": town.day()}
	mine.night = true
	mine._looks = {"day": wardrobe.ready_made(3), "night": wardrobe.ready_made(0)}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(mine.to_save()))
	mine.from_save({})
	_check(not rituals.shows("scent") and rituals.scent == "" and not mine.night, "a new game knows nothing of it")
	mine.from_save(saved)
	_check(rituals.shows("scent") and rituals.scent == "rose" and mine.night and mine._looks.day == wardrobe.ready_made(3), "a save keeps it")
	town.minutes += 1440.0
	_check(not rituals.shows("scent"), "a scent lasts the day")
	player.grace("curtsy")
	_check(player._bearing._doing == "curtsy", "she curtsies")
	player.grace("twirl")
	_check(player._twirl >= 0.0, "and turns")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
