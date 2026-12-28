extends Node
## Headless quest/delivery test: board acceptance, stash payment, flag hand-off, save round-trip.
## Run: godot --headless --path . res://tests/test_quests.tscn

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ready() -> void:
	_check(Quests.next_objective().contains("Brew 1 Moon Potion"), "first objective is brewing")
	Factory.totals["moon_potion"] = 1
	StoryState.set_flag("first_potion_brewed")
	_check(Quests.is_active("pim_sweet_delivery"), "pim quest auto-accepted after first potion")

	# Pim needs a Sweet Elixir; none yet.
	_check(not Quests.can_deliver("pim_sweet_delivery"), "pim quest needs sweet elixir")
	Factory.add_items("sweet_elixir", 1)
	_check(Quests.deliverable_for("pim") == "pim_sweet_delivery", "pim is ready to take delivery")
	_check(Quests.npc_marker("pim") == "!", "pim shows ! marker")
	_check(Quests.deliver("pim_sweet_delivery"), "deliver sweet elixir")
	_check(StoryState.has_flag("pim_delivery_done"), "delivery sets story flag")
	_check(Factory.totals.get("sweet_elixir", 0) == 0, "delivery paid from stash")
	_check(Town.friendship.get("pim", 0) == 1, "delivery grows friendship")

	# Board side quest: accept, can't hand in yet, then deliver.
	_check("odile_blue_hem" in Quests.board_offers(), "odile request on board")
	_check(Quests.accept("odile_blue_hem"), "accept odile request")
	Factory.totals["moon_potion"] = 1
	_check(not Quests.can_deliver("odile_blue_hem"), "it has to be told first")
	_check(Quests.is_active("odile_blue_hem"), "and it stays until it is")

	# Town project unlocks after Pim delivery and sets fountain_fixed.
	_check("vesper_fountain" in Quests.board_offers(), "fountain project on board after pim")
	_check(Quests.accept("vesper_fountain"), "accept fountain project")
	_check(not Quests.can_deliver("vesper_fountain"), "it has to come home first")
	StoryState.set_flag("fount:home")
	_check(Quests.deliver("vesper_fountain"), "deliver fountain project")
	_check(StoryState.has_flag("fountain_fixed"), "fountain flag set")
	_check(not Quests.is_active("vesper_fountain"), "town project not repeatable")

	# Chapter One, start to end.
	_check(Chapter.current().done == "met_mayor" and Quests.npc_marker("isolde") == "!", "the mayor is next")
	_check(Chapter.lines_for("barnaby").is_empty() and not Chapter.use("trunk"), "steps can't be skipped")
	_check(Chapter.news("pim") != "" and Chapter.news("pim") == "", "news is told once")
	for npc in ["isolde", "barnaby"]:
		_check(Chapter.lines_for(npc).size() >= 3, "%s has a scene" % npc)
		Chapter.finish_talk(npc)
	_check(Chapter.hint("trunk") != "" and Chapter.use("trunk") and Chapter.pages().size() == 1, "the trunk gives the journal")
	Chapter.finish_talk("thessaly")
	_check(Chapter.objective(Vector3.ZERO).contains("north)"), "the objective points to the springs")
	_check(not Chapter.use("stone:0") and not Chapter.use("stone:1") and not Chapter.use("stone:1"), "stones turn")
	_check(not Chapter.use("stone:2") and not Chapter.use("stone:2"), "still turning")
	var kept = JSON.parse_string(JSON.stringify(Chapter.to_save()))
	Chapter.from_save({})
	_check(Chapter.stones == [0, 0, 0], "chapter clears")
	Chapter.from_save(kept)
	_check(Chapter.stones == [1, 2, 2] and Chapter.news("pim") == "", "chapter survives a save")
	_check(Chapter.use("stone:2") and StoryState.has_flag("springs_solved"), "dawn, noon, night opens the slab")
	_check(Chapter.use("page") and Chapter.pages().size() == 2, "the first page")
	Chapter.finish_talk("isolde")
	_check(StoryState.has_flag("chapter_1") and Chapter.current().done == "page_2_traced" and Chapter.title() == "Chapter Two", "chapter two begins")
	# Chapter Two, start to end.
	Chapter.finish_talk("thessaly")
	Chapter.finish_talk("fennick")
	_check(Chapter.current().done == "horn_made" and Chapter.lines_for("fennick").is_empty(), "the horn waits for its parts")
	Factory.totals["moon_glass"] = 2
	Factory.totals["clay_brick"] = 3
	Factory.totals["plank"] = 3
	_check(Chapter.goal().contains("2/2 Moon Glass") and Quests.npc_marker("fennick") == "!", "parts are counted")
	Chapter.finish_talk("fennick")
	_check(Factory.totals.clay_brick == 1 and Factory.totals.plank == 0 and Chapter.current().done == "forge_answered", "the horn is paid for")
	for vent in [2, 0, 1]:
		_check(not Chapter.use("vent:%d" % vent), "not yet")
	_check(Chapter.answered.is_empty(), "a wrong bell starts over")
	_check(not Chapter.use("vent:2") and not Chapter.use("vent:0"), "two right")
	Chapter.from_save(JSON.parse_string(JSON.stringify(Chapter.to_save())))
	_check(Chapter.answered == [2, 0], "bells survive a save")
	_check(not Chapter.use("vent:3") and not Chapter.use("vent:1") and Chapter.use("vent:2"), "the forge is answered")
	var heard := []
	for k in 800:
		var b: int = Chapter.breath(k * 0.01)
		if b >= 0 and (heard.is_empty() or Chapter.breath(k * 0.01 - 0.01) != b):
			heard.append(b)
	_check(heard.slice(0, 5) == Chapter.BREATHS, "the vents breathe the answer")
	_check(Chapter.use("page2") and Chapter.pages().size() == 3, "the second page")
	Chapter.finish_talk("fennick")
	Factory.totals["moon_potion"] = 11
	_check(not Chapter.use("basin") and Factory.totals.moon_potion == 11, "eleven is not twelve")
	Factory.totals["moon_potion"] = 14
	_check(Chapter.use("basin") and Factory.totals.moon_potion == 2 and Factory.totals.starmetal_ingot >= 3, "given back, and thanked")
	_check(StoryState.has_flag("chapter_2") and Chapter.title() == "Chapter Three", "chapter three begins")
	# Chapter Three, start to end.
	Chapter.finish_talk("juniper")
	Chapter.finish_talk("sorrel")
	Factory.totals["glowcap_salve"] = 4
	Factory.totals["spring_water"] = 4
	Chapter.cooked("root_balm")
	_check(Chapter.current().done == "roots_joined" and Chapter.root_flow().is_empty(), "the roots start dry")
	var turns := {0: 2, 1: 1, 2: 2, 4: 2, 6: 1, 7: 2, 10: 2, 11: 1}
	for stone in turns:
		for k in turns[stone]:
			_check(not Chapter.use("root:%d" % stone), "still apart")
	_check(Chapter.root_flow().size() == 7, "the light is one stone short")
	Chapter.from_save(JSON.parse_string(JSON.stringify(Chapter.to_save())))
	_check(Chapter.root_flow().size() == 7 and Chapter.use("root:11"), "the last turn joins them, after a save too")
	_check(Chapter.use("page3") and Chapter.pages().size() == 4, "the third page")
	Chapter.finish_talk("thessaly")
	_check(Chapter.current().build == "waystone", "now a Waystone")
	Factory.place("waystone", Vector2i(0, 0), 0)
	await get_tree().process_frame
	_check(not StoryState.has_flag("chapter_3"), "not just anywhere")
	var stone := Factory.world_to_cell(Chapter.target() + Vector3(6, 0, 10))
	Factory.place("waystone", stone, 0)
	await get_tree().process_frame
	_check(StoryState.has_flag("stone_raised") and not StoryState.has_flag("chapter_3") and Chapter.goal().begins_with("Say good evening"), "somebody has to say it")
	Factory.remove(stone)
	_check(Chapter.goal().begins_with("Build a Waystone") and not Chapter.use("greeting"), "no stone, nobody to say it to")
	Factory.place("waystone", stone, 0)
	_check(Chapter.use("greeting"), "good evening")
	_check(StoryState.has_flag("chapter_3") and Chapter.title() == "Chapter Four" and Factory.totals.moon_silk >= 2, "chapter four begins")
	# Chapter Four, start to end.
	Chapter.finish_talk("orin")
	Chapter.finish_talk("marlow")
	Factory.totals["elder_sap"] = 3
	Factory.totals["glass_jar"] = 3
	Chapter.finish_talk("marlow")
	_check(Chapter.current().done == "lamps_lit" and Chapter.lamps.count(true) == 2, "two lamps burn at first")
	_check(not Chapter.use("lamp:0") and not Chapter.use("lamp:5"), "two of three touches")
	Chapter.from_save(JSON.parse_string(JSON.stringify(Chapter.to_save())))
	_check(Chapter.use("lamp:7") and Chapter.lamps.count(true) == 9, "nine lamps, after a save too")
	_check(Chapter.use("page4") and Chapter.pages().size() == 5, "the fourth page")
	Chapter.finish_talk("orin")
	_check(not Chapter.use("beacon"), "the lamp wants feeding")
	Factory.totals["glowing_lantern"] = 3
	Factory.totals["star_ore"] = 5
	_check(Chapter.use("beacon") and Factory.totals.star_ore == 1, "fed")
	_check(StoryState.has_flag("chapter_4") and Chapter.title() == "Chapter Five", "chapter five begins")
	# Chapter Five, start to end.
	Chapter.finish_talk("nettie")
	Chapter.finish_talk("pim")
	Factory.totals["honey"] = 3
	Factory.totals["blossom"] = 3
	Factory.totals["sweet_elixir"] = 2
	Chapter.cooked("gran_cakes")
	_check(Chapter.current().done == "water_shared" and Chapter.hint("cup:1") == "This cup is empty", "three cups, one full")
	_check(not Chapter.use("cup:0") and Chapter.lifted == 0 and Chapter.hint("cup:0") == "E  Put it back", "a cup is lifted")
	Chapter.use("cup:0")
	_check(Chapter.lifted == -1 and Chapter.cups == [8, 0, 0], "and put back")
	for pour in [[0, 1], [1, 2], [2, 0], [1, 2], [0, 1]]:
		_check(not Chapter.use("cup:%d" % pour[0]) and not Chapter.use("cup:%d" % pour[1]), "still pouring")
	Chapter.from_save(JSON.parse_string(JSON.stringify(Chapter.to_save())))
	_check(Chapter.cups == [1, 5, 2], "cups survive a save")
	Chapter.use("cup:1")
	Chapter.use("cup:2")
	Chapter.use("cup:2")
	_check(Chapter.use("cup:0") and Chapter.cups == [4, 4, 0], "four and four")
	_check(Chapter.use("page5") and Chapter.pages().size() == 6, "the last page")
	Chapter.finish_talk("isolde")
	_check(Chapter.use("heart") and StoryState.has_flag("chapter_5") and Chapter.title() == "Chapter Six", "chapter six begins")
	# Chapter Six and the Lantern Festival it calls for.
	Town.minutes = 2.0 * 1440.0 + 10.0 * 60.0
	Chapter.finish_talk("isolde")
	Chapter.finish_talk("vesper")
	Factory.totals["glowing_lantern"] = 8
	_check(not Festival.today(), "no festival on day three")
	Chapter.finish_talk("vesper")
	_check(Festival.called == 3 and Festival.today() and not Festival.is_open(), "called for this evening")
	_check(Chapter.lines_for("isolde").is_empty() and Chapter.goal().contains("today, from 17:00"), "she waits for the evening")
	await get_tree().process_frame
	Town.minutes = 2.0 * 1440.0 + 18.0 * 60.0
	_check(Town.scheduled("pim")[0].begins_with("fest:") and Town.place_name("fest:1") != "", "everyone comes")
	_check(Chapter.lines_for("isolde").size() == 3, "now she will speak")
	_check(Festival.hang().is_empty() and Festival.hang() == {"moon_dye": 2} and Factory.totals.glowing_lantern == 0, "two lanterns, one gift")
	_check(Festival.hang().is_empty() and Festival.hung == 2, "nothing to hang")
	_check(Festival.wish(2) != "" and Festival.wish(2) == "", "one wish")
	_check(Festival.can_dance("orin") and Festival.dance("orin") != "" and not Festival.can_dance("orin"), "one dance each")
	_check(Festival.caught(13).size() == 2 and Festival.caught(13).is_empty(), "wisps win once")
	var on := Town.minutes
	for i in 4:   # the four of them in turn, every one with something to say, to bring, to choose and to win
		Town.minutes = (6 + 5 * i) * 1440.0 + 20.0 * 60.0
		Festival.called = 0
		var now: Dictionary = Festival.about()
		_check(Festival.is_open() and Festival.kind() == Festivals.ORDER[i] and now.choice.of.size() == 4, "festival %d: %s" % [i, now.name])
		for id in Town.NPCS:
			_check(now.says.has(id), "%s has something to say at %s" % [id, now.name])
		for gifts: Dictionary in [now.offer.gifts, now.game.gifts]:
			for at in gifts:
				for item in gifts[at]:
					_check(Factory.ITEMS.has(item), "%s gives %s" % [now.name, item])
		_check(Factory.ITEMS.has(now.offer.item) and Festival.hint("hang") != "", "%s asks for something real" % now.name)
	_check(Festival.next_day("lantern") == 27, "the lanterns come round again")
	Town.minutes = on
	Festival.called = 3
	var fest = JSON.parse_string(JSON.stringify(Festival.to_save()))
	Festival.from_save({})
	Festival.from_save(fest)
	_check(Festival.hung == 2 and Festival.wished and not Festival.can_dance("orin") and Festival.bests.lantern == 13, "the festival survives a save")
	Chapter.finish_talk("isolde")
	_check(StoryState.has_flag("chapter_6") and Chapter.chapter() == 6, "chapter six ends, seven begins")
	Chapter.finish_talk("fennick")
	_check(Chapter.hint("wheel:0") != "" and Chapter.hint("keyhole") == "", "the wheels can be turned, the lock waits")
	_check(not Chapter.use("wheel:0") and Chapter.rings == [4, 6, 4], "a wheel drags two rings")
	var gate := Chapter.to_save()
	for i in 3:
		Chapter.use("wheel:%d" % i)
	Chapter.from_save(JSON.parse_string(JSON.stringify(gate)))
	_check(Chapter.rings == [4, 6, 4], "the rings survive a save")
	for i: int in [0, 1, 2, 2, 2]:
		Chapter.use("wheel:%d" % i)
	_check(StoryState.has_flag("gate_turned") and Chapter.rings == [0, 0, 0], "three moons at the top turn the Gate")
	Chapter.finish_talk("thessaly")
	_check(not Chapter.use("keyhole"), "the lock wants its key")
	Factory.add_items("moon_gate_key", 1)
	_check(Chapter.use("keyhole") and Factory.totals.get("moon_gate_key", 0) == 0, "the lock takes the key")
	var by_gate := Factory.world_to_cell(Vector3(Island.PEAK_SITES.gate[0].x - 6.0, 0, Island.PEAK_SITES.gate[0].y + 10.0))
	Factory.place("giving_bowl", Vector2i(3, 30), 0)
	await get_tree().process_frame
	_check(not StoryState.has_flag("bowl_set"), "a bowl far from the Gate doesn't count")
	Factory.place("giving_bowl", by_gate, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(StoryState.has_flag("bowl_set"), "a bowl by the Gate does")
	_check(Factory.accept(by_gate, "moon_potion", by_gate + Vector2i(1, 0)) and not Factory.accept(by_gate, "moon_gate_key", by_gate + Vector2i(1, 0)), "the bowl takes anything but a key")
	Factory.accept(Vector2i(3, 30), "moon_potion", Vector2i(4, 30))
	_check(Chapter.poured == 1, "only what is given at the Gate counts")
	var by_town := Factory.world_to_cell(Vector3(LightChannel.MOUTH.x, 0, LightChannel.MOUTH.y))
	Factory.place("giving_bowl", by_town, 0)
	Factory.accept(by_town, "moon_potion", by_town + Vector2i(1, 0))
	_check(Chapter.poured == 2, "and what the old channel carries there")
	Chapter.poured = 1
	Factory.remove(by_town)
	Factory.add_items("sweet_elixir", 70)
	_check(Factory.give(by_gate, "sweet_elixir", 40) == 40 and Chapter.poured == 41, "a bag can be poured in by hand")
	var brimming := Chapter.to_save()
	Chapter.from_save(JSON.parse_string(JSON.stringify(brimming)))
	_check(Chapter.poured == 41, "what was given survives a save")
	Factory.give(by_gate, "sweet_elixir", 19)
	_check(StoryState.has_flag("poured_back") and Chapter.lines_for("isolde").size() == 3, "the Gate is full")
	Factory.remove(by_gate)
	Factory.remove(Vector2i(3, 30))
	Chapter.finish_talk("isolde")
	_check(StoryState.has_flag("chapter_7") and Chapter.chapter() == 7, "chapter seven ends, eight begins")
	_check(Town.scheduled("moira")[0] == "isle:0", "Moira is still away")
	_check(Chapter.use("letter") and Chapter.PAGES.has("letter_found"), "the letter is read, and kept")
	Chapter.finish_talk("odile")
	_check(Chapter.lines_for("odile").is_empty(), "Odile needs cloth first")
	Factory.add_items("cloud_cloth", 4)
	Factory.add_items("moon_silk", 1)
	Chapter.finish_talk("odile")
	_check(not Chapter.use("nest"), "the nest wants coal")
	Factory.add_items("ember_coal", 6)
	_check(Chapter.use("nest"), "the egg is tucked in")
	Chapter.use("egg")
	_check(not Chapter.answer() and Chapter.knock_round == 0, "one knock isn't two")
	for count: int in Chapter.KNOCKS:
		for i in count:
			Chapter.use("egg")
		_check(Chapter.answer(), "%d knocks answered" % count)
	_check(StoryState.has_flag("egg_answered") and Chapter.lines_for("moira").size() == 3 and Chapter.current().more.size() == 2, "Moira is home")
	Chapter.finish_talk("moira")
	_check(StoryState.has_flag("chapter_8") and Chapter.current().is_empty() and Town.scheduled("moira")[0] != "isle:0", "the story ends, and Moira lives in town")
	Town.minutes = 6.0 * 1440.0 + 12.0 * 60.0
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Festival.today() and Festival.hung == 0 and not Festival.wished and Festival.next_day() == 7, "a new one on day seven")
	for flag in Chapter.NEWS:
		for npc in Chapter.NEWS[flag]:
			_check(Town.NPCS.has(npc), "news for someone real: %s" % npc)

	# Save round-trip.
	var saved = JSON.parse_string(JSON.stringify(Quests.to_save()))
	var fresh = load("res://scripts/story/quests.gd").new()
	fresh.from_save(saved)
	_check(fresh.delivered.get("vesper_fountain", 0) == 1, "delivered count saved")
	_check(fresh.is_active("odile_blue_hem"), "what was begun is still begun after load")
	fresh.free()

	if _failures.is_empty():
		print("PASS")
		get_tree().quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		get_tree().quit(1)
