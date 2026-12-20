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
	_check("odile_moonlit_hem" in Quests.board_offers(), "odile request on board")
	_check(Quests.accept("odile_moonlit_hem"), "accept odile request")
	Factory.totals["moon_potion"] = 1
	_check(not Quests.can_deliver("odile_moonlit_hem"), "needs two potions")
	Factory.add_items("moon_potion", 1)
	_check(Quests.can_deliver("odile_moonlit_hem"), "two potions ready")
	_check(Quests.deliver("odile_moonlit_hem"), "deliver odile request")
	_check(Quests.is_active("odile_moonlit_hem"), "repeatable request stays active")
	_check(Factory.totals.get("moon_potion", 0) == 0, "repeatable delivery paid")

	# Town project unlocks after Pim delivery and sets fountain_fixed.
	_check("vesper_fountain" in Quests.board_offers(), "fountain project on board after pim")
	_check(Quests.accept("vesper_fountain"), "accept fountain project")
	Factory.add_items("stone", 10)
	Factory.add_items("moon_potion", 2)
	_check(Quests.deliver("vesper_fountain"), "deliver fountain project")
	_check(StoryState.has_flag("fountain_fixed"), "fountain flag set")
	_check(not Quests.is_active("vesper_fountain"), "town project not repeatable")

	# Save round-trip.
	var saved = JSON.parse_string(JSON.stringify(Quests.to_save()))
	var fresh = load("res://scripts/story/quests.gd").new()
	fresh.from_save(saved)
	_check(fresh.delivered.get("vesper_fountain", 0) == 1, "delivered count saved")
	_check(fresh.is_active("odile_moonlit_hem"), "repeatable active after load")
	fresh.free()

	if _failures.is_empty():
		print("PASS")
		get_tree().quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		get_tree().quit(1)
