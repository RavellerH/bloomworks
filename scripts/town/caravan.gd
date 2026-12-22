extends Node
## The Lantern Caravan: when it camps outside the south gate, what it barters, and its big order.
## Pure data; the camp is drawn by caravan_view.gd and traded with through caravan_panel.gd.
##
## Every EVERY days it stays STAY days (days 2-3, 7-8, 12-13...). Its goods are always a shortcut
## or a treat, never the only way to get something, and a missed order costs nothing.

signal changed

const EVERY := 5
const STAY := 2
const FIRST_DAY := 2
const ARRIVES := 7.0
const LEAVES := 22.0
const TRADES := 5
const DEALS_EACH := 3   # times one trade can be made per visit
const MEMBERS := ["zahra", "kito", "lumi"]

## What a thing is worth to them.
const WANTS := {"moon_potion": 4, "sweet_elixir": 4, "glowcap_salve": 6, "plank": 3, "moon_glass": 6, "glass_jar": 4,
	"clay_brick": 5, "cloud_thread": 3, "cloud_cloth": 8, "glowing_lantern": 14, "starlight_tonic": 14}
## What they carry: [worth, how many in a bundle].
const WARES := {"frost_crystal": [3, 12], "ember_coal": [3, 12], "sunstone": [4, 10], "moonbloom": [4, 10], "bamboo": [2, 20],
	"blossom": [2, 20], "bog_peat": [2, 16], "sea_salt": [3, 14], "elder_sap": [4, 10], "star_ore": [8, 6],
	"aether_mote": [5, 8], "moon_dye": [10, 4], "wind_charm": [14, 2], "moon_silk": [15, 2]}
const ORDERS := [
	{"title": "Lanterns for the long road", "need": {"moon_potion": 30, "plank": 20}, "gives": {"star_ore": 10, "aether_mote": 10}},
	{"title": "Sweets for the coast children", "need": {"sweet_elixir": 40}, "gives": {"sea_salt": 30, "moon_silk": 3}},
	{"title": "Glass for the desert watchers", "need": {"moon_glass": 20, "glass_jar": 20}, "gives": {"sunstone": 24, "wind_charm": 3}},
	{"title": "Blankets before the frost", "need": {"cloud_cloth": 16, "cloud_thread": 20}, "gives": {"frost_crystal": 30, "moon_dye": 8}},
	{"title": "A chapel wall, brick by brick", "need": {"clay_brick": 40, "plank": 20}, "gives": {"elder_sap": 24, "star_ore": 12}},
]
## Kito's maps: a sight on Frostpeak (Island.PEAK_SITES) marked on the world map.
const MAPS := {"springs": "Hot springs", "dragon": "Something very old", "watchtower": "Ruined watchtower", "shrine": "Summit shrine", "mine": "Old crystal mine"}
const MAP_PRICE := {"moon_potion": 6}

var maps: Array[String] = []   # sights bought from Kito
var _deals: Dictionary = {}    # "visit|trade" -> times made
var _orders: Dictionary = {}   # visit -> true once delivered
var _was_here := false


func _process(_delta: float) -> void:
	if here() != _was_here:
		_was_here = here()
		changed.emit()


## Which visit a day belongs to (0, 1, 2...), or -1 on days without them.
func visit_on(day: int) -> int:
	var since := day - FIRST_DAY
	return floori(float(since) / EVERY) if since >= 0 and since % EVERY < STAY else -1


func here() -> bool:
	var v := visit_on(Town.day())
	if v < 0:
		return false
	var arriving := visit_on(Town.day() - 1) != v
	var leaving := visit_on(Town.day() + 1) != v
	return not (arriving and Town.hour() < ARRIVES) and not (leaving and Town.hour() >= LEAVES)


func visit() -> int:
	return visit_on(Town.day()) if here() else -1


## The next day they arrive, counting today if they haven't come yet.
func next_day() -> int:
	var d := Town.day()
	while visit_on(d) < 0 or visit_on(d - 1) == visit_on(d) or (d == Town.day() and Town.hour() >= ARRIVES):
		d += 1
	return d


## This visit's barters: [{"give": id, "n": count, "get": id, "m": count}].
func trades(v: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (v + 1)
	var wares := WARES.keys()
	var wants := WANTS.keys()
	var out: Array[Dictionary] = []
	for i in TRADES:
		var ware: String = wares.pop_at(rng.randi() % wares.size())
		var want: String = wants.pop_at(rng.randi() % wants.size())
		var worth: float = WARES[ware][0] * WARES[ware][1]
		out.append({"give": want, "n": maxi(roundi(worth * 0.9 / WANTS[want]), 1), "get": ware, "m": WARES[ware][1]})
	return out


func deals_left(v: int, i: int) -> int:
	return DEALS_EACH - int(_deals.get("%d|%d" % [v, i], 0))


func trade(i: int) -> bool:
	var v := visit()
	if v < 0 or deals_left(v, i) <= 0:
		return false
	var t := trades(v)[i]
	if not Factory.bag_missing({t.give: t.n}).is_empty():
		return false
	Factory.spend({t.give: t.n})
	Factory.add_items(t.get, t.m)
	_deals["%d|%d" % [v, i]] = int(_deals.get("%d|%d" % [v, i], 0)) + 1
	changed.emit()
	return true


func order(v: int) -> Dictionary:
	return ORDERS[v % ORDERS.size()]


## Orders they will take right now: this visit's, and last visit's if it was left open.
func open_orders() -> Array[int]:
	var out: Array[int] = []
	var v := visit()
	for o: int in [v - 1, v]:
		if v >= 0 and o >= 0 and not _orders.has(o):
			out.append(o)
	return out


func deliver(v: int) -> bool:
	if not v in open_orders() or not Factory.bag_missing(order(v).need).is_empty():
		return false
	Factory.spend(order(v).need)
	for id in order(v).gives:
		Factory.add_items(id, order(v).gives[id])
	_orders[v] = true
	Town.befriend("zahra")
	changed.emit()
	return true


func next_map() -> String:
	for id in MAPS:
		if not id in maps:
			return id
	return ""


func buy_map() -> bool:
	var id := next_map()
	if visit() < 0 or id == "" or not Factory.bag_missing(MAP_PRICE).is_empty():
		return false
	Factory.spend(MAP_PRICE)
	maps.append(id)
	Town.befriend("kito")
	changed.emit()
	return true


func to_save() -> Dictionary:
	return {"deals": _deals.duplicate(), "orders": _orders.keys(), "maps": maps.duplicate()}


func from_save(data: Dictionary) -> void:
	_deals = {}
	_orders = {}
	maps.clear()
	for key in data.get("deals", {}):
		_deals[key] = int(data.deals[key])
	for v in data.get("orders", []):
		_orders[int(v)] = true
	for id in data.get("maps", []):
		if MAPS.has(id):
			maps.append(id)
	changed.emit()
