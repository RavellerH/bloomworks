extends Node
## The witch town: day clock, layout, townsfolk and friendship. Pure data, no nodes or meshes
## (the town is drawn by town_view.gd, townsfolk by npc.gd).
##
## Moonwell Town is tiered (Sandrock-inspired): Tier 0 plaza/market, Tier 1 main street,
## Tier 2 uptown. Buildings sit on the house-building grid (Structures.TILE). Places are strings:
##   "front:<building>"  just outside its door      "inside:<building>"  middle of its ground floor
##   "stall:<n>"         behind a market stall      "seat:<n>"           a cafe terrace chair
##   "plaza:<n>"         around the fountain        "garden:<n>"         at a flower bed

signal friendship_changed(id: String)

const SECONDS_PER_HOUR := 50.0  # a 20-minute day
const START_HOUR := 9.0
const PLAZA := Vector3(0, 0, -88)
const PLAZA_SIZE := 30.0
const FOUNTAIN_RADIUS := 2.8
## Sakura trees standing in grassy bays bitten out of the plaza edge (relative to PLAZA).
const PLAZA_TREES: Array[Vector3] = [Vector3(-14.5, 0, 4.5), Vector3(14.5, 0, 3.5), Vector3(6.5, 0, -12.5)]
const MAX_FRIENDSHIP := 10
const TILE := 4.0
const TIER_Y := [0.0, 3.0, 6.0]

## tile = north-west corner tile; size in tiles; door = side the door faces (S = +Z).
## tier selects the authored plateau elevation (see TIER_Y / Island town plateaus).
## Optional: roof (piece type, default roof_auto), chimney, porch (a balcony over the door on posts).
const BUILDINGS := {
	"guild": {"name": "Guild Hall", "tile": Vector2i(-1, -41), "size": Vector2i(2, 3), "door": "S", "material": "stone", "storeys": 2, "tier": 2, "roof": "roof_hip", "porch": true},
	"cafe": {"name": "Moonbean Cafe", "tile": Vector2i(-5, -30), "size": Vector2i(2, 2), "door": "N", "material": "timber", "storeys": 2, "tier": 1, "chimney": true, "porch": true},
	"tailor": {"name": "Thimble & Thread", "tile": Vector2i(2, -34), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 3, "tier": 1, "roof": "roof_hip"},
	"hats": {"name": "Pepperpot Hats", "tile": Vector2i(3, -30), "size": Vector2i(2, 2), "door": "N", "material": "brick", "storeys": 1, "tier": 1, "chimney": true},
	"house1": {"name": "", "tile": Vector2i(7, -38), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 2, "tier": 1, "chimney": true},
	"house2": {"name": "", "tile": Vector2i(-10, -27), "size": Vector2i(2, 2), "door": "E", "material": "stone", "storeys": 1, "tier": 0, "chimney": true},
	"house3": {"name": "", "tile": Vector2i(-9, -37), "size": Vector2i(2, 2), "door": "E", "material": "timber", "storeys": 1, "tier": 1},
	"house4": {"name": "", "tile": Vector2i(4, -20), "size": Vector2i(2, 2), "door": "W", "material": "stone", "storeys": 2, "tier": 0, "roof": "roof_hip", "chimney": true},
	"house5": {"name": "", "tile": Vector2i(5, -35), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 2, "tier": 1, "porch": true},
	"house6": {"name": "", "tile": Vector2i(2, -38), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 2, "tier": 2, "chimney": true},
	"bakery": {"name": "Bramble Bakery", "tile": Vector2i(5, -26), "size": Vector2i(2, 2), "door": "W", "material": "timber", "storeys": 2, "tier": 0, "chimney": true, "porch": true},
	"apothecary": {"name": "Starlight Apothecary", "tile": Vector2i(6, -22), "size": Vector2i(2, 2), "door": "W", "material": "brick", "storeys": 3, "tier": 0, "roof": "roof_hip"},
	"inn": {"name": "Crescent Inn", "tile": Vector2i(-8, -25), "size": Vector2i(3, 2), "door": "E", "material": "timber", "storeys": 2, "tier": 0, "chimney": true, "porch": true},
	"store": {"name": "Odds & Ends", "tile": Vector2i(-6, -20), "size": Vector2i(2, 2), "door": "E", "material": "stone", "storeys": 1, "tier": 0, "roof": "roof_hip", "porch": true},
	"gate_w": {"name": "", "tile": Vector2i(-2, -16), "size": Vector2i(1, 1), "door": "E", "material": "stone", "storeys": 3, "tier": 0, "roof": "roof_cone"},
	"gate_e": {"name": "", "tile": Vector2i(1, -16), "size": Vector2i(1, 1), "door": "W", "material": "stone", "storeys": 3, "tier": 0, "roof": "roof_cone"},
	"books": {"name": "Quill & Candle", "tile": Vector2i(-9, -35), "size": Vector2i(2, 2), "door": "S", "material": "timber", "storeys": 3, "tier": 1, "roof": "roof_auto"},
	"lab": {"name": "Copper Kettle Lab", "tile": Vector2i(-4, -34), "size": Vector2i(2, 2), "door": "S", "material": "brick", "storeys": 2, "tier": 1, "chimney": true},
	"observatory": {"name": "", "tile": Vector2i(-4, -40), "size": Vector2i(1, 1), "door": "S", "material": "stone", "storeys": 3, "tier": 2, "roof": "roof_flat"},
	"tower_e": {"name": "", "tile": Vector2i(3, -40), "size": Vector2i(1, 1), "door": "S", "material": "stone", "storeys": 3, "tier": 2, "roof": "roof_cone"},
}

## A ring of stalls round the fountain, as angles on the plaza (degrees; 90 = south toward the gate).
const STALL_ANGLES := [-28.0, 35.0, 65.0, 115.0, 145.0, 232.0]
const STALL_RING := 11.5
var STALLS: Array[Vector3] = _stalls()
const CAFE_TABLES: Array[Vector3] = [Vector3(-7.5, 3, -123), Vector3(-12.0, 3, -122.6)]
const FLOWER_BEDS: Array[Vector3] = [Vector3(-40, 0, -113), Vector3(-44, 0, -119)]
## The grand stairs (Island.STAIRS) NPCs climb between tiers.
const GRAND_STAIRS := [0, 3]
const GATE := Vector3(0, 0, -68)

## body: a CC0 VRoid sample (assets/characters/npcs/LICENSE.txt). outfit (optional) recolours its
## tops, bottoms and shoes. schedule: [from hour, place, activity]; activity is idle, talk, sit or kneel.
const NPCS := {
	"pim": {
		"name": "Pim Bramblecake", "role": "Baker", "home": "house1", "hat": "toque", "body": "Sendagaya_Shibu",
		"outfit": {"top": Color("fffaf0"), "bottom": Color("ffb38a"), "shoes": Color("6b4f3f")},
		"schedule": [[0, "inside:house1", "idle"], [6, "front:cafe", "talk"], [12, "seat:0", "sit"], [13, "front:cafe", "talk"], [19, "plaza:0", "idle"], [21, "inside:house1", "idle"]],
		"likes": "sweet_elixir",
		"lines": ["Moonberry buns come out of the oven at dawn. Come early!", "If you ever brew Sweet Elixir, my cafe could use a few bottles.", "The fountain hums after dark. Have you heard it?"],
	},
	"odile": {
		"name": "Odile Thimbleworth", "role": "Tailor", "home": "house2", "hat": "beret", "body": "Victoria_Rubin", "fashion": true,
		"schedule": [[0, "inside:house2", "idle"], [8, "front:tailor", "talk"], [12, "seat:1", "sit"], [13, "front:tailor", "talk"], [18, "plaza:2", "idle"], [21, "inside:house2", "idle"]],
		"likes": "moon_potion",
		"lines": ["Bring me cloth spun from cloud cotton and I'll make you something wonderful.", "A good hem is like a good spell. Nobody notices until it fails.", "I'm planning a whole collection in moonlit blue."],
	},
	"marlow": {
		"name": "Marlow Finch", "role": "Merchant", "home": "house3", "hat": "straw_hat", "body": "Sakurada_Fumiriya",
		"outfit": {"top": Color("9cc07a"), "bottom": Color("6b4f3f"), "shoes": Color("3a2f2a")},
		"schedule": [[0, "inside:house3", "idle"], [7, "stall:0", "talk"], [12, "stall:1", "talk"], [15, "stall:0", "talk"], [19, "seat:2", "sit"], [22, "inside:house3", "idle"]],
		"likes": "sugar_crystal",
		"lines": ["Potions sell well on market day. Bring me a crate sometime!", "I trade with three islands, and this one has the best sunsets.", "A Sugar Crystal that size? You've been busy."],
	},
	"vesper": {
		"name": "Vesper Vale", "role": "Guildmaster", "home": "house4", "hat": "top_hat", "body": "Vita",
		"schedule": [[0, "inside:house4", "idle"], [9, "front:guild", "idle"], [12, "seat:3", "sit"], [14, "plaza:4", "idle"], [16, "front:guild", "idle"], [20, "inside:house4", "idle"]],
		"likes": "moon_potion",
		"lines": ["The guild posts requests on the board. Your workshop could take a few.", "One day we'll light the old clock tower again.", "A town grows when its makers do."],
	},
	"wren": {
		"name": "Wren Pepperpot", "role": "Milliner", "home": "house5", "hat": "bonnet", "body": "Sendagaya_Shino", "fashion": true,
		"outfit": {"top": Color("ffd1e6"), "bottom": Color("fff4c2"), "shoes": Color("c2185b")},
		"schedule": [[0, "inside:house5", "idle"], [8, "front:hats", "talk"], [12, "plaza:6", "idle"], [13, "front:hats", "talk"], [18, "plaza:5", "idle"], [21, "inside:house5", "idle"]],
		"likes": "sweet_elixir",
		"lines": ["A hat is a promise of what kind of day you'll have.", "Ribbons, feathers, little moons. I could trim a hat for you!", "My bonnets sell out every spring."],
	},
	"juniper": {
		"name": "Juniper Moss", "role": "Gardener", "home": "house6", "hat": "flower_crown", "body": "Vivi",
		"schedule": [[0, "inside:house6", "idle"], [6, "garden:0", "kneel"], [10, "garden:1", "kneel"], [12, "plaza:7", "idle"], [14, "garden:0", "kneel"], [18, "seat:3", "sit"], [20, "inside:house6", "idle"]],
		"likes": "moonpetal",
		"lines": ["Moonpetals open wider when someone hums to them.", "These beds need more colour. Maybe crystals as edging?", "Every seed is a tiny bit of hope."],
	},
}

var minutes := START_HOUR * 60.0  # game minutes since day 1, 00:00
var debug_clock_frozen := false
var friendship: Dictionary = {}   # npc id -> points
var _last_talk_day: Dictionary = {}
var _talk_count: Dictionary = {}


func _process(delta: float) -> void:
	if not debug_clock_frozen:
		minutes += delta * 60.0 / SECONDS_PER_HOUR


func debug_set_hour(value: float) -> void:
	if OS.is_debug_build():
		minutes = floorf(minutes / 1440.0) * 1440.0 + fposmod(value, 24.0) * 60.0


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


static func _stalls() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a: float in STALL_ANGLES:
		out.append(PLAZA + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * STALL_RING)
	return out


func building_tier(building: String) -> int:
	return int(BUILDINGS[building].get("tier", 0))


func building_y(building: String) -> float:
	return TIER_Y[building_tier(building)]


## Plaza edge distance from its centre at angle `a` (x = cos, z = sin): a near-round disc that reaches the
## meadow lane and the ramp, stays clear of the retaining wall, with bays for the sakura trees.
static func plaza_radius(a: float) -> float:
	var r := 15.5 + 0.6 * sin(2.0 * a + 0.6) + 0.4 * sin(3.0 * a + 2.1) + 0.3 * sin(7.0 * a + 1.3)
	if absf(angle_difference(a, PI / 2.0)) < 0.3:
		r = maxf(r, 15.6)
	if absf(angle_difference(a, -PI / 2.0)) < 0.3:
		r = maxf(r, 15.0)
	if sin(a) < -0.01:
		r = minf(r, 16.2 / -sin(a))
	for t in PLAZA_TREES:
		var d := Vector2(t.x, t.z).length()
		var w := 2.8 / d
		var dt := absf(angle_difference(a, atan2(t.z, t.x)))
		if dt < w:
			r = minf(r, d - 2.8 * sqrt(1.0 - (dt / w) * (dt / w)))
	return r


static func _surface(x: float, z: float) -> float:
	var h := Island.height(x, z)
	return h if not is_inf(h) else 0.0


## Door position of a building (on its wall) and the outward direction.
func door(building: String) -> Array:
	var b: Dictionary = BUILDINGS[building]
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	var pos := Vector3.ZERO
	var out := Vector3(0, 0, 1)
	match b.door:
		"S":
			pos = Vector3((t.x + 0.5) * TILE, 0, (t.y + s.y) * TILE)
			out = Vector3(0, 0, 1)
		"N":
			pos = Vector3((t.x + 0.5) * TILE, 0, t.y * TILE)
			out = Vector3(0, 0, -1)
		"E":
			pos = Vector3((t.x + s.x) * TILE, 0, (t.y + 0.5) * TILE)
			out = Vector3(1, 0, 0)
		"W":
			pos = Vector3(t.x * TILE, 0, (t.y + 0.5) * TILE)
			out = Vector3(-1, 0, 0)
	pos.y = building_y(building)
	return [pos, out]


func center(building: String) -> Vector3:
	var b: Dictionary = BUILDINGS[building]
	return Vector3((b.tile.x + b.size.x * 0.5) * TILE, building_y(building), (b.tile.y + b.size.y * 0.5) * TILE)


func _with_surface(p: Vector3) -> Vector3:
	var out := p
	out.y = _surface(out.x, out.z)
	return out


## World position and facing (a direction to look along) of a place.
func place(p: String) -> Array:
	var kind := p.get_slice(":", 0)
	var arg := p.get_slice(":", 1)
	match kind:
		"front":
			var d: Array = door(arg)
			var pos: Vector3 = d[0] + d[1] * 2.0
			return [_with_surface(pos), d[1]]
		"inside":
			var d: Array = door(arg)
			return [center(arg), d[1]]
		"stall":
			var s: Vector3 = STALLS[arg.to_int()]
			s.y = TIER_Y[0]
			var to_plaza := (PLAZA - s).normalized()
			to_plaza.y = 0.0
			return [s - to_plaza * 0.9, to_plaza]
		"seat":
			var i := arg.to_int()
			var table: Vector3 = CAFE_TABLES[int(i / 2.0)]
			table.y = TIER_Y[1]
			var side := -1.0 if i % 2 == 0 else 1.0
			return [table + Vector3(side * 0.95, 0, 0), Vector3(-side, 0, 0)]
		"plaza":
			var a := arg.to_int() * TAU / 8.0
			var offset := Vector3(cos(a), 0, sin(a)) * (FOUNTAIN_RADIUS + 3.0)
			return [PLAZA + offset, -offset.normalized()]
		"garden":
			var bed: Vector3 = FLOWER_BEDS[arg.to_int()]
			bed.y = TIER_Y[0]
			return [bed + Vector3(0, 0, 1.0), Vector3(0, 0, -1)]
	return [PLAZA, Vector3.FORWARD]


func _tier_of_place(p: String) -> int:
	if p.begins_with("front:") or p.begins_with("inside:"):
		return building_tier(p.get_slice(":", 1))
	if p.begins_with("seat:"):
		return 1
	return 0


func _append_ramp_path(out: Array[Vector3], from_tier: int, to_tier: int) -> void:
	if from_tier == to_tier:
		return
	var step := 1 if to_tier > from_tier else -1
	var t := from_tier
	while t != to_tier:
		var next := t + step
		var flight := Island.stair(GRAND_STAIRS[mini(t, next)])
		var lower: Vector3 = flight[0]
		var upper: Vector3 = flight[1]
		var a := lower if step > 0 else upper
		var b := upper if step > 0 else lower
		# Walk the stairs in small steps so the ground follow never has to guess.
		for i in 7:
			out.append(_with_surface(a.lerp(b, float(i) / 6.0)))
		t = next


## The waypoints between two places: out through the door when leaving a building, in through it
## when entering one, and up or down the grand stairs when changing tiers.
func route(from: String, to: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from_tier := _tier_of_place(from)
	var to_tier := _tier_of_place(to)
	if from.begins_with("inside:"):
		var d: Array = door(from.get_slice(":", 1))
		out.append(_with_surface(d[0] - d[1] * 0.8))
		out.append(_with_surface(d[0] + d[1] * 2.0))
	_append_ramp_path(out, from_tier, to_tier)
	if to.begins_with("inside:"):
		var d: Array = door(to.get_slice(":", 1))
		out.append(_with_surface(d[0] + d[1] * 2.0))
		out.append(_with_surface(d[0] - d[1] * 0.8))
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
