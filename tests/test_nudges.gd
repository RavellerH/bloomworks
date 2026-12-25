extends SceneTree
## Headless test for the hints at the story's puzzles: following the arrow solves each of them.
## Run: godot --headless --path . -s res://tests/test_nudges.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var chapter: Node = root.get_node("Chapter")
	var story: Node = root.get_node("StoryState")
	var nudges: Script = load("res://scripts/story/nudges.gd")
	story.set_flag("pim_delivery_done")
	_check(nudges.puzzle() == "" and nudges.words() == "" and nudges.pointed() == "", "nothing to help with yet")
	for step: Dictionary in chapter.STEPS:
		var kind: String = step.get("object", "")
		if nudges.WORDS.has(kind):
			_check(chapter.current().done == step.done and nudges.puzzle() == kind, "at the %s" % kind)
			_check(nudges.words() == "" and nudges.more(), "%s: not a word until she asks" % kind)
			nudges.ask()
			_check(nudges.words() != "" and nudges.pointed() == "", "%s: first only words" % kind)
			nudges.ask()
			_check(nudges.words() != "", "%s: then more" % kind)
			if kind == "egg":
				_check(nudges.words().contains("twice") and not nudges.more(), "how many knocks")
			else:
				if kind == "vent":
					chapter.use("vent:2")
				if kind == "cup":
					chapter.use("cup:0")
					chapter.use("cup:2")
					chapter.use("cup:0")
				nudges.ask()
				_check(nudges.pointed() != "" and not nudges.more(), "%s: then the arrow" % kind)
				var touched := 0
				while not story.has_flag(step.done) and touched < 40 and nudges.pointed() != "":
					chapter.use(nudges.pointed())
					touched += 1
				_check(story.has_flag(step.done), "following the arrow solves the %s, in %d" % [kind, touched])
				print("%s: %d" % [kind, touched])
		story.set_flag(step.done)
	_check(nudges.puzzle() == "", "and then there's nothing more to ask")
	var quests: Node = root.get_node("Quests")
	quests.accept("marlow_market_crate")
	var kept: Dictionary = quests.to_save()
	quests.followed = ""
	quests.from_save(kept)
	_check(quests.followed == "marlow_market_crate", "what she follows is kept")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
