extends SceneTree
## Headless test for everyday talk: everybody has plenty to say, says none of it twice before the rest,
## keeps to the weather, the season and what has happened, and a save remembers it.
## Run: godot --headless --path . -s res://tests/test_chatter.gd

const WHEN := ["any", "morning", "evening", "rain", "mist", "petals", "lantern", "bloom", "harvest", "stars", "friend", "dear", "home"]

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var weather: Node = root.get_node("Weather")
	var chatter: GDScript = load("res://scripts/town/chatter.gd")
	town.debug_clock_frozen = true
	town.minutes = 13.0 * 60.0
	weather.debug_kind = "clear"

	var all := {}
	for id: String in town.NPCS:
		_check(chatter.LINES.has(id), "%s has something to say" % id)
		var count: int = town.NPCS[id].lines.size()
		for when: String in chatter.LINES.get(id, {}):
			_check(when in WHEN, "%s: %s is a time" % [id, when])
			for line: String in chatter.LINES[id][when]:
				count += 1
				_check(not all.has(line) and line.length() < 230, "%s: new, and it fits the box: %s" % [id, line.left(40)])
				all[line] = true
		_check(count >= 19, "%s has %d things to say" % [id, count])
		for i: int in chatter.OVER.get(id, {}):
			_check(i < town.NPCS[id].lines.size(), "%s: line %d is there" % [id, i])

	for id: String in town.NPCS:
		var could: Dictionary = chatter.now(id)
		var said := {}
		for i in could.size():
			said[chatter.next(id)] = true
		_check(said.size() == could.size(), "%s says everything once first (%d of %d)" % [id, said.size(), could.size()])
		var oldest: String = chatter.heard[id].keys()[0]
		_check(chatter.next(id) == could[oldest], "%s then begins with the oldest" % id)

	var dry: Dictionary = chatter.now("pim")
	_check(not dry.has("rain:0") and not dry.has("morning:0") and not dry.has("home:0") and not dry.has("friend:0"), "keeps to the moment")
	_check(dry.has("lantern:0") and not dry.has("stars:0"), "keeps to the season")
	weather.debug_kind = "rain"
	town.minutes = 9.0 * 60.0
	town.friendship.pim = 8
	var wet: Dictionary = chatter.now("pim")
	_check(wet.has("rain:0") and wet.has("morning:0") and wet.has("friend:0") and wet.has("dear:0"), "rain, morning, friends")
	_check(chatter.next("pim") in [wet["rain:0"], wet["morning:0"], wet["friend:0"], wet["dear:0"]], "something new comes before anything old")

	_check(chatter.now("barnaby").has("first:1"), "the room is locked")
	for flag: String in ["room_open", "chapter_8"]:
		story.set_flag(flag)
	_check(not chatter.now("barnaby").has("first:1") and chatter.now("barnaby").has("home:0"), "until it isn't")

	var before: Dictionary = chatter.heard.duplicate(true)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(town.to_save()))
	town.from_save({})
	_check(chatter.heard.is_empty(), "a new game has heard nothing")
	town.from_save(saved)
	_check(chatter.heard == before, "a save remembers")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS, %d new lines" % all.size() if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
