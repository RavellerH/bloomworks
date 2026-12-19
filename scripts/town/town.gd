extends Node
## The witch town: day clock, layout, townsfolk and friendship. Pure data, no nodes or meshes
## (the town is drawn by town_view.gd, townsfolk by npc.gd).
##
## Buildings sit on the house-building grid (Structures.TILE) around a plaza. Places are strings:
##   "front:<building>"  just outside its door      "inside:<building>"  middle of its ground floor
##   "stall:<n>"         behind a market stall      "seat:<n>"           a café terrace chair
##   "plaza:<n>"         around the fountain        "garden:<n>"         at a flower bed

signal friendship_changed(id: String)

const SECONDS_PER_HOUR := 50.0  # a 20-minute day
const START_HOUR := 9.0
const PLAZA := Vector3(0, 0, -80)
const PLAZA_SIZE := 24.0
const FOUNTAIN_RADIUS := 2.6
const MAX_FRIENDSHIP := 10
const TILE := 4.0

## tile = north-west corner tile; size in tiles; door = side the door faces (S = +Z).
const BUILDINGS := {
	"guild": {"name": "Guild Hall", "tile": Vector2i(-1, -27), "size": Vector2i(2, 3), "door": "S", "material": "stone", "storeys": 2},
	"cafe": {"name": "Moonbean Café", "tile": Vector2i(-5, -26), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 1},
	"tailor": {"name": "Thimble & Thread", "tile": Vector2i(3, -26), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 1},
	"hats": {"name": "Pepperpot Hats", "tile": Vector2i(-5, -16), "size": Vector2i(2, 2), "door": "N", "material": "brick", "storeys": 1},
	"house1": {"name": "", "tile": Vector2i(3, -16), "size": Vector2i(2, 2), "door": "N", "material": "timber", "storeys": 1},
	"house2": {"name": "", "tile": Vector2i(-9, -16), "size": Vector2i(2, 2), "door": "N", "material": "stone", "storeys": 1},
	"house3": {"name": "", "tile": Vector2i(-8, -22), "size": Vector2i(2, 2), "door": "E", "material": "timber", "storeys": 1},
	"house4": {"name": "", "tile": Vector2i(-8, -19), "size": Vector2i(2, 2), "door": "E", "material": "brick", "storeys": 1},
	"house5": {"name": "", "tile": Vector2i(6, -22), "size": Vector2i(2, 2), "door": "W", "material": "stone", "storeys": 1},
	"house6": {"name": "", "tile": Vector2i(6, -19), "size": Vector2i(2, 2), "door": "W", "material": "timber", "storeys": 1},
}

const STALLS: Array[Vector3] = [Vector3(-7, 0, -86), Vector3(7, 0, -86), Vector3(-7, 0, -74), Vector3(7, 0, -74)]
const CAFE_TABLES: Array[Vector3] = [Vector3(-16, 0, -89), Vector3(-10.5, 0, -90)]
const FLOWER_BEDS: Array[Vector3] = [Vector3(-6, 0, -94), Vector3(6, 0, -94)]

## schedule: [from hour, place, activity]; activity is idle, talk, sit or kneel.
const NPCS := {
	"pim": {
		"name": "Pim Bramblecake", "role": "Baker", "home": "house1", "hat": "toque", "height": 1.0,
		"outfit": {"top": Color("fffaf0"), "bottom": Color("ffb38a"), "shoes": Color("6b4f3f")},
		"schedule": [[0, "inside:house1", "idle"], [6, "front:cafe", "talk"], [12, "seat:0", "sit"], [13, "front:cafe", "talk"], [19, "plaza:0", "idle"], [21, "inside:house1", "idle"]],
		"likes": "sweet_elixir",
		"lines": ["Moonberry buns come out of the oven at dawn. Come early!", "If you ever brew Sweet Elixir, my café could use a few bottles.", "The fountain hums after dark. Have you heard it?"],
	},
	"odile": {
		"name": "Odile Thimbleworth", "role": "Tailor", "home": "house2", "hat": "beret", "height": 0.95, "fashion": true,
		"outfit": {"top": Color("2b2238"), "bottom": Color("c2185b"), "shoes": Color("1f1b3a")},
		"schedule": [[0, "inside:house2", "idle"], [8, "front:tailor", "talk"], [12, "seat:1", "sit"], [13, "front:tailor", "talk"], [18, "plaza:2", "idle"], [21, "inside:house2", "idle"]],
		"likes": "moon_potion",
		"lines": ["Bring me cloth spun from cloud cotton and I'll make you something wonderful.", "A good hem is like a good spell. Nobody notices until it fails.", "I'm planning a whole collection in moonlit blue."],
	},
	"marlow": {
		"name": "Marlow Finch", "role": "Merchant", "home": "house3", "hat": "straw_hat", "height": 1.05,
		"outfit": {"top": Color("9cc07a"), "bottom": Color("6b4f3f"), "shoes": Color("3a2f2a")},
		"schedule": [[0, "inside:house3", "idle"], [7, "stall:0", "talk"], [12, "stall:1", "talk"], [15, "stall:0", "talk"], [19, "seat:2", "sit"], [22, "inside:house3", "idle"]],
		"likes": "sugar_crystal",
		"lines": ["Potions sell well on market day. Bring me a crate sometime!", "I trade with three islands, and this one has the best sunsets.", "A Sugar Crystal that size? You've been busy."],
	},
	"ambrose": {
		"name": "Ambrose Vale", "role": "Guildmaster", "home": "house4", "hat": "top_hat", "height": 1.06,
		"outfit": {"top": Color("3a2f66"), "bottom": Color("2b2238"), "shoes": Color("1f1b3a")},
		"schedule": [[0, "inside:house4", "idle"], [9, "front:guild", "idle"], [12, "seat:3", "sit"], [14, "plaza:4", "idle"], [16, "front:guild", "idle"], [20, "inside:house4", "idle"]],
		"likes": "moon_potion",
		"lines": ["The guild posts requests on the board. Your workshop could take a few.", "One day we'll light the old clock tower again.", "A town grows when its makers do."],
	},
	"wren": {
		"name": "Wren Pepperpot", "role": "Milliner", "home": "house5", "hat": "bonnet", "height": 0.92, "fashion": true,
		"outfit": {"top": Color("ffd1e6"), "bottom": Color("fff4c2"), "shoes": Color("c2185b")},
		"schedule": [[0, "inside:house5", "idle"], [8, "front:hats", "talk"], [12, "plaza:6", "idle"], [13, "front:hats", "talk"], [18, "plaza:5", "idle"], [21, "inside:house5", "idle"]],
		"likes": "sweet_elixir",
		"lines": ["A hat is a promise of what kind of day you'll have.", "Ribbons, feathers, little moons. I could trim a hat for you!", "My bonnets sell out every spring."],
	},
	"juniper": {
		"name": "Juniper Moss", "role": "Gardener", "home": "house6", "hat": "flower_crown", "height": 0.97,
		"outfit": {"top": Color("f4ecd6"), "bottom": Color("7fcf6a"), "shoes": Color("6b4f3f")},
		"schedule": [[0, "inside:house6", "idle"], [6, "garden:0", "kneel"], [10, "garden:1", "kneel"], [12, "plaza:7", "idle"], [14, "garden:0", "kneel"], [18, "seat:3", "sit"], [20, "inside:house6", "idle"]],
		"likes": "moonpetal",
		"lines": ["Moonpetals open wider when someone hums to them.", "These beds need more colour. Maybe crystals as edging?", "Every seed is a tiny bit of hope."],
	},
}

var minutes := START_HOUR * 60.0  # game minutes since day 1, 00:00
var friendship: Dictionary = {}   # npc id -> points
var _last_talk_day: Dictionary = {}
var _talk_count: Dictionary = {}


func _process(delta: float) -> void:
	minutes += delta * 60.0 / SECONDS_PER_HOUR


func hour() -> float:
	return fmod(minutes / 60.0, 24.0)


func day() -> int:
	return int(minutes / 1440.0) + 1


func clock_text() -> String:
	var h := hour()
	return "Day %d  %02d:%02d" % [day(), int(h), int(fmod(h * 60.0, 60.0))]


## Where an NPC should be right now: [place, activity].
func scheduled(id: String) -> Array:
	var h := hour()
	var current: Array = NPCS[id].schedule[0]
	for entry in NPCS[id].schedule:
		if h >= entry[0]:
			current = entry
	return [current[1], current[2]]


## Door position of a building (on its wall) and the outward direction.
func door(building: String) -> Array:
	var b: Dictionary = BUILDINGS[building]
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	match b.door:
		"S":
			return [Vector3((t.x + 0.5) * TILE, 0, (t.y + s.y) * TILE), Vector3(0, 0, 1)]
		"N":
			return [Vector3((t.x + 0.5) * TILE, 0, t.y * TILE), Vector3(0, 0, -1)]
		"E":
			return [Vector3((t.x + s.x) * TILE, 0, (t.y + 0.5) * TILE), Vector3(1, 0, 0)]
	return [Vector3(t.x * TILE, 0, (t.y + 0.5) * TILE), Vector3(-1, 0, 0)]


func center(building: String) -> Vector3:
	var b: Dictionary = BUILDINGS[building]
	return Vector3((b.tile.x + b.size.x * 0.5) * TILE, 0, (b.tile.y + b.size.y * 0.5) * TILE)


## World position and facing (a direction to look along) of a place.
func place(p: String) -> Array:
	var kind := p.get_slice(":", 0)
	var arg := p.get_slice(":", 1)
	match kind:
		"front":
			var d: Array = door(arg)
			return [d[0] + d[1] * 2.0, d[1]]
		"inside":
			var d: Array = door(arg)
			return [center(arg), d[1]]
		"stall":
			var s: Vector3 = STALLS[arg.to_int()]
			var to_plaza := (PLAZA - s).normalized()
			return [s - to_plaza * 0.9, to_plaza]
		"seat":
			var i := arg.to_int()
			var table: Vector3 = CAFE_TABLES[int(i / 2.0)]
			var side := -1.0 if i % 2 == 0 else 1.0
			return [table + Vector3(side * 0.85, 0, 0), Vector3(-side, 0, 0)]
		"plaza":
			var a := arg.to_int() * TAU / 8.0
			var offset := Vector3(cos(a), 0, sin(a)) * (FOUNTAIN_RADIUS + 3.0)
			return [PLAZA + offset, -offset.normalized()]
		"garden":
			var bed: Vector3 = FLOWER_BEDS[arg.to_int()]
			return [bed + Vector3(0, 0, 1.0), Vector3(0, 0, -1)]
	return [PLAZA, Vector3.FORWARD]


## The waypoints between two places: out through the door when leaving a building, in through it
## when entering one. The streets around the plaza are open, so the rest is a straight walk.
func route(from: String, to: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if from.begins_with("inside:"):
		var d: Array = door(from.get_slice(":", 1))
		out.append(d[0] - d[1] * 0.8)
		out.append(d[0] + d[1] * 2.0)
	if to.begins_with("inside:"):
		var d: Array = door(to.get_slice(":", 1))
		out.append(d[0] + d[1] * 2.0)
		out.append(d[0] - d[1] * 0.8)
	out.append(place(to)[0])
	return out


## Talking: a greeting, then the NPC's own lines in turn. Friendship grows once per day.
func talk(id: String, outfit_name: String) -> String:
	var npc: Dictionary = NPCS[id]
	if _last_talk_day.get(id, 0) != day():
		_last_talk_day[id] = day()
		friendship[id] = mini(friendship.get(id, 0) + 1, MAX_FRIENDSHIP)
		friendship_changed.emit(id)
	var n: int = _talk_count.get(id, 0)
	_talk_count[id] = n + 1
	var h := hour()
	var hello := "Good morning" if h < 12.0 else ("Good afternoon" if h < 18.0 else "Good evening")
	if n == 0:
		return "%s! I'm %s, the %s. Welcome to town, little witch." % [hello, npc.name.get_slice(" ", 0), npc.role.to_lower()]
	if npc.get("fashion", false) and n % 3 == 1:
		return "Is that the %s look? The colours really suit you." % outfit_name
	return npc.lines[(n - 1) % npc.lines.size()]


func to_save() -> Dictionary:
	return {"minutes": minutes, "friendship": friendship.duplicate(), "last_talk_day": _last_talk_day.duplicate(), "talk_count": _talk_count.duplicate()}


func from_save(data: Dictionary) -> void:
	minutes = float(data.get("minutes", START_HOUR * 60.0))
	friendship = {}
	_last_talk_day = {}
	_talk_count = {}
	for id in data.get("friendship", {}):
		friendship[id] = int(data.friendship[id])
	for id in data.get("last_talk_day", {}):
		_last_talk_day[id] = int(data.last_talk_day[id])
	for id in data.get("talk_count", {}):
		_talk_count[id] = int(data.talk_count[id])
