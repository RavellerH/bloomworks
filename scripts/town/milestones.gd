extends Node
## What Moonwell could be again, a piece at a time. Each milestone asks for five loads at the Town Storehouse, and
## each load changes one thing in town that somebody uses. Nothing is owed and there's no day to have it done by.
## Pure data and state: Storehouse draws where it's brought, TownMilestones what comes of it.

signal changed
signal brought(item: String, count: int)
signal finished(id: String, level: int)      # 1 to 5; the milestone is done with the fifth

const TOP := 5
const ALL := {
	"plaza": {"name": "The Plaza", "after": "pim_delivery_done", "why": "People cross the plaza and go home. Give them a reason to stay for the evening.",
		"done": "Moonwell stays up late again",
		"levels": [
			{"name": "Pim's tea table", "cost": {"sweet_elixir": 12}, "gets": "Pim opens a tea table on the plaza. Sit down and have a cup"},
			{"name": "Benches round the fountain", "cost": {"plank": 40}, "gets": "There are tables and benches round the fountain. Sit down, or play a hand of cards"},
			{"name": "The town telescope", "cost": {"plank": 30, "glass_lens": 10}, "gets": "There's a telescope at the edge of the plaza. Look at the peak, the sea and the town"},
			{"name": "Lanterns over the plaza", "cost": {"glowing_lantern": 20}, "gets": "Strings of lanterns hang over the plaza. Light them when the sun goes down"},
			{"name": "A small stage", "cost": {"moon_potion": 60, "sweet_elixir": 30, "plank": 40}, "gets": "There's a stage on the plaza. Ask for a song, and people will come and dance"}]},
}

var level := {}        # id -> how many of its loads are complete
var stock := {}        # id -> {item: how many have come for the load it's at}
var site := -1         # which of its places the Storehouse stands at, once something has been brought
var chosen := ""       # the one she's working on; what comes in goes to it


func _ready() -> void:
	Factory.housed.connect(func(item: String) -> void: bring(item, 1))
	StoryState.changed.connect(_ask)
	changed.connect(_ask)
	_ask()


## Has the hatches know what they may take.
func _ask() -> void:
	Factory.asked.clear()
	for item: String in load_of(now()).get("cost", {}):
		if wants(item) > 0:
			Factory.asked[item] = wants(item)


func open(id: String) -> bool:
	return StoryState.has_flag(ALL[id].after)


func at(id: String) -> int:
	return int(level.get(id, 0))


## The load a milestone is at, or {} when all of them have come.
func load_of(id: String) -> Dictionary:
	return {} if id == "" or at(id) >= TOP else ALL[id].levels[at(id)]


## The one that's being worked on: what she chose, or else the first that's open and not done.
func now() -> String:
	if chosen != "" and open(chosen) and at(chosen) < TOP:
		return chosen
	for id: String in ALL:
		if open(id) and at(id) < TOP:
			return id
	return ""


func choose(id: String) -> void:
	if open(id) and at(id) < TOP:
		chosen = id
		changed.emit()


## How many more of an item the Storehouse takes. Nothing over: what isn't needed stays on the ribbon.
func wants(item: String) -> int:
	var id := now()
	var cost: Dictionary = load_of(id).get("cost", {})
	return maxi(int(cost.get(item, 0)) - int(stock.get(id, {}).get(item, 0)), 0)


## In a line: "Storehouse: 5 of 12 Sweet Elixir".
func words() -> String:
	var id := now()
	if id == "":
		return ""
	var left := []
	for item: String in load_of(id).cost:
		var need := int(load_of(id).cost[item])
		if wants(item) > 0:
			left.append("%d of %d %s" % [need - wants(item), need, Factory.ITEMS[item].name])
	return "Town Storehouse: " + ", ".join(left)


## Takes in what it can use and says how many that was.
func bring(item: String, count: int) -> int:
	var id := now()
	var n := mini(count, wants(item))
	if n <= 0:
		return 0
	if not stock.has(id):
		stock[id] = {}
	stock[id][item] = int(stock[id].get(item, 0)) + n
	brought.emit(item, n)
	if load_of(id).cost.keys().all(func(i: String) -> bool: return wants(i) == 0):
		level[id] = at(id) + 1
		stock.erase(id)
		finished.emit(id, at(id))
	changed.emit()
	return n


## All she carries that's wanted here.
func bring_from_bag() -> int:
	var sum := 0
	var id := now()
	for item: String in load_of(id).get("cost", {}).keys():
		var n := mini(wants(item), int(Factory.totals.get(item, 0)))
		if n > 0:
			Factory.add_items(item, -n)
			sum += bring(item, n)
	return sum


func to_save() -> Dictionary:
	return {"level": level.duplicate(), "stock": stock.duplicate(true), "chosen": chosen, "site": site}


func from_save(data: Dictionary) -> void:
	level = {}
	stock = {}
	for id: String in data.get("level", {}):
		if ALL.has(id):
			level[id] = clampi(int(data.level[id]), 0, TOP)
	for id: String in data.get("stock", {}):
		if ALL.has(id) and at(id) < TOP:
			var cost: Dictionary = load_of(id).cost
			stock[id] = {}
			for item: String in data.stock[id]:
				if cost.has(item):
					stock[id][item] = clampi(int(data.stock[id][item]), 0, cost[item])
	site = int(data.get("site", -1))
	chosen = str(data.get("chosen", ""))
	if not ALL.has(chosen):
		chosen = ""
	changed.emit()
