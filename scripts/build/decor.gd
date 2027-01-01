extends Node
## Furniture and decorations: placed freely on a fine grid on floors, walls and ceilings, with
## small things stacked on tables, counters and shelves. Pure data; DecorView draws it.

signal item_added(id: int)
signal item_removed(id: int)
signal item_changed(id: int)
signal charmed(id: int)       # a little spell went over it: nothing to keep

const GRID := 0.25
const STACK_GRID := 0.125
const SIZES := Vector2(0.8, 1.3)       # how small and how large a thing can be made
const SAT_ON := Vector2(0.9, 1.1)      # what somebody sits on or cooks at: wider or narrower, never higher
## mount: what it attaches to. size: its box (floor items stand on their base, wall items stick
## out along +Z, ceiling items hang down). top: small things may sit on it. small: may sit on a top.
## floorlike: anything may stand on it without being tied to it (rugs).
## use: what E does with it (sit, sleep, a "moment" of HomeLife); seat: where her hips go, in the item's own space.
## like: a kind of something else, to sit at or look through. corner: another side goes against a wall too, its left.
## back: how far behind its middle it goes, if not half its depth. window: how high it hangs over a window.
## light: [where, colour, reach, energy] of the glow it gives; flicker for fires.
const ITEMS := {
	"table": {"name": "Wooden Table", "mount": "floor", "size": Vector3(1.5, 0.78, 0.9), "top": true},
	"chair": {"name": "Cushioned Chair", "mount": "floor", "size": Vector3(0.5, 0.98, 0.5), "use": "sit", "seat": Vector3(0, 0.62, 0.02)},
	"stool": {"name": "Round Stool", "mount": "floor", "size": Vector3(0.42, 0.5, 0.42), "top": true, "use": "sit", "seat": Vector3(0, 0.62, 0)},
	"counter": {"name": "Kitchen Counter", "mount": "floor", "size": Vector3(1.0, 0.9, 0.6), "top": true},
	"counter_drawers": {"name": "Counter with Drawers", "mount": "floor", "size": Vector3(1.0, 0.9, 0.64), "top": true},
	"counter_sink": {"name": "Kitchen Sink", "mount": "floor", "size": Vector3(1.0, 0.9, 0.64)},
	"counter_corner": {"name": "Corner Counter", "mount": "floor", "size": Vector3(1.4, 0.9, 1.4), "top": true, "corner": true},
	"wall_cupboard": {"name": "Wall Cupboard", "mount": "wall", "size": Vector3(1.0, 0.76, 0.34)},
	"wall_cupboard_glass": {"name": "Glass Cupboard", "mount": "wall", "size": Vector3(1.0, 0.76, 0.34)},
	"pan_rack": {"name": "Pan Rack", "mount": "wall", "size": Vector3(1.0, 0.5, 0.14)},
	"bookshelf": {"name": "Bookshelf", "mount": "floor", "size": Vector3(1.0, 1.9, 0.4), "use": "moment", "top": true},
	"bookcase_low": {"name": "Low Bookcase", "mount": "floor", "size": Vector3(1.0, 0.9, 0.36), "use": "moment", "like": "bookshelf", "top": true},
	"shelf_open": {"name": "Open Shelves", "mount": "floor", "size": Vector3(1.0, 1.9, 0.36), "use": "moment", "like": "bookshelf"},
	"shelf_corner": {"name": "Corner Shelves", "mount": "floor", "size": Vector3(0.5, 1.86, 0.5), "corner": true},
	"bed": {"name": "Cozy Bed", "mount": "floor", "size": Vector3(1.1, 0.95, 2.1), "use": "sleep", "seat": Vector3(0, 0.66, 0.1)},
	"nightstand": {"name": "Nightstand", "mount": "floor", "size": Vector3(0.52, 0.59, 0.44), "top": true},
	"blanket_chest": {"name": "Blanket Chest", "mount": "floor", "size": Vector3(1.12, 0.62, 0.52)},
	"rug": {"name": "Round Rug", "mount": "floor", "size": Vector3(2.0, 0.03, 2.0), "floorlike": true},
	"rug_square": {"name": "Flower Rug", "mount": "floor", "size": Vector3(2.5, 0.03, 1.9), "floorlike": true},
	"rug_runner": {"name": "Long Rug", "mount": "floor", "size": Vector3(2.56, 0.03, 0.9), "floorlike": true},
	"rug_half": {"name": "Half-Moon Rug", "mount": "floor", "size": Vector3(1.3, 0.03, 0.64), "floorlike": true},
	"plant": {"name": "Potted Plant", "mount": "floor", "size": Vector3(0.34, 0.62, 0.34), "use": "moment", "small": true},
	"books": {"name": "Book Stack", "mount": "floor", "size": Vector3(0.3, 0.2, 0.22), "use": "moment", "small": true},
	"bread": {"name": "Bread Basket", "mount": "floor", "size": Vector3(0.4, 0.2, 0.3), "use": "moment", "small": true},
	"candle": {"name": "Candle", "mount": "floor", "size": Vector3(0.12, 0.3, 0.12), "small": true, "light": [Vector3(0, 0.28, 0), Color("ffc977"), 3.0, 0.6], "flicker": true},
	"shelf": {"name": "Wall Shelf", "mount": "wall", "size": Vector3(1.0, 0.06, 0.28), "top": true},
	"curtain_short": {"name": "Short Curtains", "mount": "wall", "size": Vector3(1.9, 1.5, 0.17), "window": 1.72},
	"curtain_short_wide": {"name": "Short Wide Curtains", "mount": "wall", "size": Vector3(3.2, 1.5, 0.17), "window": 1.72},
	"curtain_long": {"name": "Long Curtains", "mount": "wall", "size": Vector3(1.9, 2.44, 0.17), "window": 1.25},
	"curtain_wide": {"name": "Wide Curtains", "mount": "wall", "size": Vector3(3.2, 2.44, 0.17), "window": 1.25},
	"half_wall": {"name": "Low Wall", "mount": "floor", "size": Vector3(2.0, 0.99, 0.28), "top": true},
	"painting": {"name": "Meadow Painting", "mount": "wall", "size": Vector3(0.8, 0.6, 0.05)},
	"clock": {"name": "Moon Clock", "mount": "wall", "size": Vector3(0.46, 0.46, 0.07), "use": "moment"},
	"pendant": {"name": "Pendant Lamp", "mount": "ceiling", "size": Vector3(0.42, 0.75, 0.42), "light": [Vector3(0, -0.72, 0), Color("ffd9a0"), 6.0, 1.1]},
	"hanging_plant": {"name": "Hanging Plant", "mount": "ceiling", "size": Vector3(0.45, 0.85, 0.45)},
	"sofa": {"name": "Chunky Sofa", "mount": "floor", "size": Vector3(1.8, 0.92, 0.85), "use": "sit", "seat": Vector3(0, 0.6, 0.05)},
	"sofa_left": {"name": "Sofa, Left End", "mount": "floor", "size": Vector3(1.0, 0.94, 0.8), "use": "sit", "like": "sofa", "seat": Vector3(0.24, 0.58, 0.1)},
	"sofa_middle": {"name": "Sofa, Middle", "mount": "floor", "size": Vector3(1.0, 0.94, 0.8), "use": "sit", "like": "sofa", "seat": Vector3(0, 0.58, 0.1)},
	"sofa_right": {"name": "Sofa, Right End", "mount": "floor", "size": Vector3(1.0, 0.94, 0.8), "use": "sit", "like": "sofa", "seat": Vector3(-0.24, 0.58, 0.1)},
	"sofa_corner": {"name": "Sofa, Corner", "mount": "floor", "size": Vector3(1.0, 0.94, 1.0), "corner": true, "back": 0.4},
	"armchair": {"name": "Armchair", "mount": "floor", "size": Vector3(0.9, 1.0, 0.85), "use": "sit", "seat": Vector3(0, 0.6, 0.05)},
	"coffee_table": {"name": "Coffee Table", "mount": "floor", "size": Vector3(1.1, 0.45, 0.6), "top": true},
	"floor_lamp": {"name": "Floor Lamp", "mount": "floor", "size": Vector3(0.45, 1.56, 0.45), "light": [Vector3(0, 1.38, 0), Color("ffd9a0"), 5.0, 1.0]},
	"fireplace": {"name": "Fireplace", "mount": "floor", "size": Vector3(1.56, 1.2, 0.62), "use": "moment", "top": true, "light": [Vector3(0, 0.4, 0.45), Color("ff9a4d"), 6.0, 1.6], "flicker": true},
	"wardrobe": {"name": "Wardrobe", "mount": "floor", "size": Vector3(1.3, 2.0, 0.66), "use": "dress"},
	"potion_shelf": {"name": "Potion Shelf", "mount": "floor", "size": Vector3(1.0, 1.62, 0.35), "top": true},
	"cauldron_deco": {"name": "Brewing Cauldron", "mount": "floor", "size": Vector3(0.8, 0.64, 0.8), "use": "moment", "light": [Vector3(0, 0.8, 0), Color("8dffb0"), 3.0, 0.7]},
	"crystal": {"name": "Crystal Cluster", "mount": "floor", "size": Vector3(0.3, 0.34, 0.3), "use": "moment", "small": true},
	"potion": {"name": "Potion Bottle", "mount": "floor", "size": Vector3(0.14, 0.26, 0.14), "small": true},
	"vase": {"name": "Flower Vase", "mount": "floor", "size": Vector3(0.2, 0.42, 0.2), "use": "moment", "small": true},
	"wall_lamp": {"name": "Wall Lamp", "mount": "wall", "size": Vector3(0.24, 0.3, 0.32), "light": [Vector3(0, 0.1, 0.22), Color("ffd9a0"), 5.0, 0.9]},
	"mirror": {"name": "Arched Mirror", "mount": "wall", "size": Vector3(0.62, 0.9, 0.05), "use": "moment"},
	"moon_ornament": {"name": "Moon & Stars", "mount": "wall", "size": Vector3(0.66, 0.66, 0.08)},
	"signboard": {"name": "Hanging Sign", "mount": "wall", "size": Vector3(0.1, 0.7, 0.9)},
	"flower_box": {"name": "Window Flower Box", "mount": "wall", "size": Vector3(1.04, 0.42, 0.3)},
	"chandelier": {"name": "Candle Chandelier", "mount": "ceiling", "size": Vector3(0.84, 0.76, 0.84), "light": [Vector3(0, -0.6, 0), Color("ffc977"), 8.0, 1.5], "flicker": true},
	"hanging_star": {"name": "Hanging Star", "mount": "ceiling", "size": Vector3(0.34, 0.5, 0.34), "light": [Vector3(0, -0.45, 0), Color("fff0a8"), 2.5, 0.4]},
	"bench": {"name": "Garden Bench", "mount": "floor", "size": Vector3(1.5, 0.88, 0.6), "use": "sit", "seat": Vector3(0, 0.6, -0.02)},
	"garden_lamp": {"name": "Garden Lamp", "mount": "floor", "size": Vector3(0.34, 2.3, 0.34), "light": [Vector3(0, 1.98, 0), Color("ffe2a8"), 8.0, 1.3]},
	"mailbox": {"name": "Mailbox", "mount": "floor", "size": Vector3(0.3, 1.2, 0.46), "use": "moment"},
	"barrel": {"name": "Barrel", "mount": "floor", "size": Vector3(0.6, 0.77, 0.6), "top": true},
	"crate": {"name": "Fruit Crate", "mount": "floor", "size": Vector3(0.62, 0.66, 0.62), "top": true},
	"sack": {"name": "Flour Sack", "mount": "floor", "size": Vector3(0.44, 0.52, 0.38)},
	"fence": {"name": "Picket Fence", "mount": "floor", "size": Vector3(2.0, 1.05, 0.12)},
	"market_cart": {"name": "Market Cart", "mount": "floor", "size": Vector3(2.8, 2.1, 1.1)},
	"vanity": {"name": "Dressing Table", "mount": "floor", "size": Vector3(1.24, 1.9, 1.15), "use": "vanity", "seat": Vector3(0, 0.60, 0.34), "light": [Vector3(0, 1.5, -0.2), Color("ffe2b8"), 3.2, 0.7]},
	"bubble_bath": {"name": "Bubble Bath", "mount": "floor", "size": Vector3(1.75, 0.7, 1.08), "use": "bath", "seat": Vector3(-0.26, 0.46, 0), "light": [Vector3(0.44, 0.95, 0.34), Color("ffc977"), 2.2, 0.5], "flicker": true},
	# patterns and seeds from the town's shops (Shops.LIST); grows: hours from seed to flower
	"fish_pond": {"name": "Fish Pond", "mount": "floor", "size": Vector3(2.8, 0.5, 2.8), "use": "moment"},
	"aquarium": {"name": "Aquarium", "mount": "floor", "size": Vector3(1.3, 1.26, 0.56), "use": "moment", "light": [Vector3(0, 1.12, 0.05), Color("d8f4ff"), 2.4, 0.5]},
	"tea_set": {"name": "Tea for Two", "mount": "floor", "size": Vector3(0.44, 0.24, 0.32), "small": true, "use": "tea"},
	"parasol": {"name": "Cafe Parasol", "mount": "floor", "size": Vector3(2.2, 2.4, 2.2)},
	"cake_stand": {"name": "Cake Stand", "mount": "floor", "size": Vector3(0.36, 0.5, 0.36), "use": "moment", "small": true},
	"bread_oven": {"name": "Bread Oven", "mount": "floor", "size": Vector3(1.4, 1.7, 1.1), "use": "moment", "light": [Vector3(0, 0.75, 0.6), Color("ff9a4d"), 4.0, 1.1], "flicker": true},
	"dress_form": {"name": "Dress Form", "mount": "floor", "size": Vector3(0.5, 1.55, 0.5)},
	"folding_screen": {"name": "Folding Screen", "mount": "floor", "size": Vector3(1.8, 1.75, 0.4)},
	"hat_stand": {"name": "Hat Stand", "mount": "floor", "size": Vector3(0.7, 1.85, 0.7)},
	"bed_moonpetal": {"name": "Moonpetal Bed", "mount": "floor", "size": Vector3(1.5, 0.5, 0.8), "grows": 20.0},
	"bed_sunflower": {"name": "Sunflower Bed", "mount": "floor", "size": Vector3(1.5, 1.5, 0.8), "grows": 24.0},
	"bed_lavender": {"name": "Lavender Bed", "mount": "floor", "size": Vector3(1.5, 0.7, 0.8), "grows": 20.0},
	"bed_toadstool": {"name": "Toadstool Bed", "mount": "floor", "size": Vector3(1.5, 0.6, 0.8), "grows": 16.0},
	"wood_stove": {"name": "Wood Stove", "mount": "floor", "size": Vector3(0.8, 1.9, 0.7), "use": "moment", "light": [Vector3(0, 0.6, 0.45), Color("ff9a4d"), 5.0, 1.3], "flicker": true},
	"bunting": {"name": "Bunting", "mount": "wall", "size": Vector3(2.0, 0.45, 0.06)},
	"grandfather_clock": {"name": "Grandfather Clock", "mount": "floor", "size": Vector3(0.6, 2.1, 0.42), "use": "moment"},
	"gramophone": {"name": "Gramophone", "mount": "floor", "size": Vector3(0.42, 0.62, 0.5), "use": "moment", "small": true},
	"snow_globe": {"name": "Snow Globe", "mount": "floor", "size": Vector3(0.22, 0.28, 0.22), "use": "moment", "small": true},
	"writing_desk": {"name": "Writing Desk", "mount": "floor", "size": Vector3(1.3, 0.8, 0.7), "use": "moment", "top": true},
	"globe": {"name": "Island Globe", "mount": "floor", "size": Vector3(0.62, 1.15, 0.62), "use": "moment"},
	"moira_bench": {"name": "Moira's Workbench", "mount": "floor", "size": Vector3(1.5, 0.86, 0.66), "use": "moment", "top": true},
	"orrery": {"name": "Brass Orrery", "mount": "floor", "size": Vector3(1.2, 1.4, 1.2), "use": "moment", "light": [Vector3(0, 1.05, 0), Color("ffe2a0"), 3.5, 0.7]},
	"bubble_lamp": {"name": "Bubble Lamp", "mount": "floor", "size": Vector3(0.2, 0.5, 0.2), "small": true, "light": [Vector3(0, 0.28, 0), Color("8fe8ff"), 2.8, 0.6]},
	"guild_banner": {"name": "Guild Banner", "mount": "wall", "size": Vector3(0.8, 1.5, 0.08)},
	"star_tree": {"name": "Star Tree", "mount": "floor", "size": Vector3(1.6, 2.6, 1.6), "light": [Vector3(0, 1.8, 0), Color("ffe6a8"), 6.0, 1.1]},
	"moon_arch": {"name": "Moon Arch", "mount": "floor", "size": Vector3(2.6, 2.9, 0.6), "light": [Vector3(0, 2.0, 0), Color("cfdcff"), 5.0, 0.7]},
	"star_fountain": {"name": "Star Fountain", "mount": "floor", "size": Vector3(1.8, 1.7, 1.8), "use": "moment", "light": [Vector3(0, 0.9, 0), Color("9fd8ff"), 5.0, 0.9]},
	"gold_cauldron": {"name": "Golden Cauldron", "mount": "floor", "size": Vector3(1.0, 1.5, 1.0), "use": "moment"},
	"comet_lamp": {"name": "Comet Lamp", "mount": "ceiling", "size": Vector3(1.1, 0.9, 0.5), "light": [Vector3(0.2, -0.55, 0), Color("ffe9b0"), 7.0, 1.3]},
	"moon_swing": {"name": "Moon Seat", "mount": "floor", "size": Vector3(1.5, 1.9, 0.7), "use": "sit", "seat": Vector3(-0.05, 0.62, 0.06)},
	"ever_hearth": {"name": "Everwarm Hearth", "mount": "floor", "size": Vector3(1.6, 1.28, 0.72), "use": "moment", "top": true, "light": [Vector3(0, 0.5, 0.45), Color("ffa05a"), 8.0, 1.9], "flicker": true},
	"copper_lamp": {"name": "Curled Copper Lamp", "mount": "wall", "size": Vector3(0.2, 0.5, 0.34), "light": [Vector3(0, -0.08, 0.24), Color("ffc88a"), 6.0, 1.1]},
	"music_box": {"name": "Singing Music Box", "mount": "floor", "size": Vector3(0.36, 0.4, 0.3), "use": "moment", "small": true, "light": [Vector3(0, 0.25, 0), Color("a6f2ec"), 1.8, 0.35]},
	# given when a part of the KeepingRoom is full (Keepsakes)
	"fish_frame": {"name": "Little Fish Board", "mount": "wall", "size": Vector3(0.9, 0.76, 0.17)},
	"flower_frame": {"name": "Pressed Flowers", "mount": "wall", "size": Vector3(1.0, 0.68, 0.17)},
	"stone_rack": {"name": "Three Lands on a Stand", "mount": "floor", "size": Vector3(0.78, 0.32, 0.25), "small": true},
	"toy_duck": {"name": "Wooden Duck", "mount": "floor", "size": Vector3(0.28, 0.22, 0.18), "small": true},
	"guild_lamp": {"name": "Guild Lamp", "mount": "floor", "size": Vector3(0.5, 1.9, 0.5), "light": [Vector3(0, 1.6, 0), Color("c9b6ff"), 6.0, 1.2]},
}

var items := {}  # id -> {type, pos: Vector3, yaw: float (radians), paint: String, parent: int, born: Town.minutes, size: float if not 1}
var _next_id := 1


func place(type: String, pos: Vector3, yaw: float, parent := -1, paint := "", size := 1.0) -> int:
	if not ITEMS.has(type):
		return -1
	var id := _next_id
	_next_id += 1
	items[id] = {"type": type, "pos": pos, "yaw": yaw, "paint": paint, "parent": parent, "born": Town.minutes}
	if not is_equal_approx(size, 1.0):
		items[id].size = size
	item_added.emit(id)
	return id


## Removes an item and everything stacked on it.
func remove(id: int) -> bool:
	if not items.has(id):
		return false
	for child in children_of(id):
		remove(child)
	items.erase(id)
	item_removed.emit(id)
	return true


## Puts an item back exactly as it was, under its old id.
func restore(id: int, item: Dictionary) -> void:
	items[id] = item.duplicate()
	_next_id = maxi(_next_id, id + 1)
	item_added.emit(id)


static func kind(type: String) -> String:
	return ITEMS[type].get("like", type)


## How small and how large one can be made. What a scene is played at stays as it is.
static func sizes(type: String) -> Vector2:
	var use: String = ITEMS[type].get("use", "")
	if use in ["vanity", "bath", "tea"]:
		return Vector2.ONE
	return SAT_ON if use in ["sit", "sleep"] or type in ["wood_stove", "bread_oven"] else SIZES


static func stretch(type: String, size: float) -> Vector3:
	return Vector3(size, 1.0 if sizes(type) == SAT_ON else size, size)


## The box that a placed one fills, and where hips go on it.
static func box(it: Dictionary) -> Vector3:
	return ITEMS[it.type].size * stretch(it.type, it.get("size", 1.0))


static func seat(it: Dictionary) -> Vector3:
	return ITEMS[it.type].seat * stretch(it.type, it.get("size", 1.0))


## How far something planted has come up, from a sprout (0) to in flower (1).
func grown(id: int) -> float:
	return clampf((Town.minutes - items[id].born) / (ITEMS[items[id].type].grows * 60.0), 0.0, 1.0)


func children_of(id: int) -> Array[int]:
	var out: Array[int] = []
	for other in items:
		if items[other].parent == id:
			out.append(other)
	return out


func paint(id: int, color: String) -> bool:
	if not items.has(id) or items[id].paint == color:
		return false
	items[id].paint = color
	item_changed.emit(id)
	return true


func to_save() -> Dictionary:
	var out := {}
	for id in items:
		var it: Dictionary = items[id]
		out[str(id)] = {"type": it.type, "pos": [it.pos.x, it.pos.y, it.pos.z], "yaw": it.yaw, "paint": it.paint, "parent": it.parent, "born": it.born}
		for extra: String in ["out", "wet"]:   # a lamp that was put out, the day a plant was watered
			if it.has(extra):
				out[str(id)][extra] = it[extra]
		if it.has("size"):
			out[str(id)].size = it.size
	return {"items": out, "next": _next_id}


func from_save(data: Dictionary) -> void:
	for id in items.keys():
		remove(id)
	_next_id = int(data.get("next", 1))
	var saved: Dictionary = data.get("items", {})
	for key in saved:
		var it: Dictionary = saved[key]
		var id := int(key)
		items[id] = {"type": it.type, "pos": Vector3(it.pos[0], it.pos[1], it.pos[2]), "yaw": float(it.yaw), "paint": str(it.paint), "parent": int(it.parent), "born": float(it.get("born", 0.0))}
		if it.get("out", false):
			items[id].out = true
		if it.has("wet"):
			items[id].wet = int(it.wet)
		if it.has("size"):
			items[id].size = float(it.size)
		_next_id = maxi(_next_id, id + 1)
		item_added.emit(id)
