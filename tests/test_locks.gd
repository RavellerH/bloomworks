extends SceneTree
## Moira's five locks: each teaches one part of the plan, and the page it hides has that part in its margin.

var _failed := 0


func _init() -> void:
	await process_frame
	var chapter: Node = root.get_node("Chapter")
	var state: Node = root.get_node("StoryState")
	var plan: Script = load("res://scripts/story/giving_plan.gd")
	var steps: Array = chapter.STEPS.map(func(step: Dictionary) -> String: return step.done)
	_check(plan.PARTS.size() == 5 and plan.TINTS.size() == 5 and plan.FILLS.size() == 5, "five locks, five parts")
	var before := -1
	for flag: String in plan.PARTS:
		var part: Array = plan.PARTS[flag]
		_check(steps.find(flag) > before and steps.find(part[3]) == steps.find(flag) + 1, "%s opens in its turn, and %s is behind it" % [flag, part[3]])
		_check(chapter.PAGES.has(part[3]), "%s can be read" % part[3])
		_check(load("res://scripts/world/island.gd").PEAK_SITES.has(part[0]), "%s is a place" % part[0])
		before = steps.find(flag)
		var margin: Control = plan.pencil(part[3], 100.0)
		_check(margin.get_child_count() == 2 and part[1] in margin.get_child(1).text, "its margin says '%s'" % part[1])
		margin.free()
	var none: Control = plan.pencil("letter_found", 100.0)
	_check(none.get_child_count() == 0, "nothing in the margin of a letter")
	none.free()
	_check(plan.bits() == 0, "nothing is drawn at first")
	state.set_flag("springs_solved")
	state.set_flag("lamps_lit")
	_check(plan.bits() == 9, "a part for every lock that's open")
	var seen := []
	chapter.touched.connect(func(object: String, _right: bool, others: Array): seen.append([object, others]))
	for step: String in steps.slice(0, steps.find("lamps_lit")):
		state.set_flag(step)
	state.set_flag("pim_delivery_done")
	state.flags.erase("lamps_lit")
	chapter.use("lamp:0")
	_check(seen == [["lamp:0", [1, 3]]], "a corner lamp moves the two beside it: %s" % [seen])
	print("%d failures" % _failed)
	quit(_failed)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	_failed += int(not ok)
