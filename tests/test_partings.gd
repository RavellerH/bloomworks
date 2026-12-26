extends SceneTree
## Headless test for how talks begin and end: a word for everybody, once a day, and breath taken in
## the middle of a sentence.
## Run: godot --headless --path . -s res://tests/test_partings.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var P: GDScript = load("res://scripts/town/partings.gd")
	var notes: GDScript = load("res://scripts/town/remarks.gd")
	notes.heard = {}
	var all := {}
	for id: String in town.NPCS:
		_check(P.BYE.get(id, []).size() >= 3 and not P.AGAIN.get(id, []).is_empty() and not P.WHILE.get(id, []).is_empty(), "%s can say hello and goodbye" % id)
		for lines: Array in [P.BYE[id], P.AGAIN[id], P.WHILE[id]]:
			for line: String in lines:
				_check(not all.has(line), "nobody else says '%s'" % line)
				all[line] = true
	town.minutes = 1440.0 * 9 + 600.0
	_check(P.opener("barnaby") == "", "a stranger hasn't been missed")
	town.spoke("barnaby")
	_check(P.opener("barnaby") == "", "nor anybody spoken to today")
	_check(P.bye("barnaby") in P.BYE.barnaby and P.bye("barnaby") == "", "a goodbye in words once a day")
	town.minutes += 10.0
	_check(P.opener("barnaby") in P.AGAIN.barnaby and P.opener("barnaby") == "", "straight back: remarked on once")
	town.minutes += 1440.0 * 4
	_check(P.opener("barnaby") in P.WHILE.barnaby, "after some days")
	town.minutes = 60.0
	P.opener("barnaby")
	var ui: CanvasLayer = load("res://scripts/ui/dialogue_ui.gd").new()
	_check(ui.breath_at("Well... now. Go", 7) == "…" and ui.breath_at("Well, now", 5) == "," and ui.breath_at("Well, now", 4) == "" and ui.breath_at("Done.", 5) == "", "where a breath goes")
	root.add_child(ui)
	var beats: Array[String] = []
	ui.beat.connect(func(m: String): beats.append(m))
	ui.muse()
	ui.say("barnaby", "Aye, well... sit down. Hungry? Good.")
	_check(ui.typing() and ui.resting(), "they think first")
	var rested := false
	for i in 400:
		ui._process(0.016)
		rested = rested or ui.resting() and ui._text.visible_characters > 0
	_check(rested and "".join(beats) == ",….?" and not ui.typing(), "breath by breath to the end: %s" % [beats])
	ui.say("barnaby", "One. Two. Three.")
	ui.reveal()
	ui._process(0.016)
	_check(not ui.typing() and not ui.resting(), "and all at once when she's in a hurry")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
