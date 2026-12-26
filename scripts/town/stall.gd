extends Node
## Moira's old stall on the gate road. Whatever is put out on it by hand is taken over to Aurelune by the courier,
## who comes by late every afternoon, and what it fetched waits in the box. Nothing spoils, nothing is late, and an
## empty stall is only a stall. Pure data; drawn by stall_view.gd, filled through stall_panel.gd.

signal changed
signal collected(paid: int)
signal moved

const TRAYS := 6
const A_TRAY := 24
const COMES := 17.0
const GOES := 19.5
## Where it stands, unless she had already built there: west of the road, or a little nearer the town.
const SPOTS := [Vector3(-8.5, 0, -43), Vector3(-8.5, 0, -34), Vector3(-8.5, 0, -52), Vector3(-8.5, 0, -25)]

var spot: Vector3 = SPOTS[0]
var shelf: Array = []          # a tray each: [] or [item, how many]
var box := 0                   # coins waiting
var slip := ""                 # what he wrote
var went: Dictionary = {}      # what he took last time
var _day := 0                  # the last one he came on
var _slips := 0


func _ready() -> void:
	_clear()


func _process(_delta: float) -> void:
	if opened() and _calls() > _day:
		_day = _calls()
		_collect()


static func opened() -> bool:
	return StoryState.has_flag("stall_open")


## Where he stands while he's here, by the box.
func beside() -> Vector3:
	return spot + Vector3(0.75, 0, -2.2)


static func waiting() -> bool:
	return Town.hour() >= COMES - 0.4 and Town.hour() < GOES


## How many times five o'clock has struck.
func _calls() -> int:
	return floori((Town.minutes - COMES * 60.0) / 1440.0) + 1


func open_up() -> void:
	if opened():
		return
	_day = _calls()
	StoryState.set_flag("stall_open")
	changed.emit()


static func takes(item: String) -> bool:
	return Shops.WORTH.has(item)


func on_it() -> int:
	return shelf.reduce(func(n: int, t: Array) -> int: return n + (int(t[1]) if not t.is_empty() else 0), 0)


func room_for(item: String) -> int:
	return shelf.reduce(func(n: int, t: Array) -> int: return n + (A_TRAY if t.is_empty() else A_TRAY - int(t[1]) if t[0] == item else 0), 0)


## What all of it will fetch.
func worth() -> int:
	return shelf.reduce(func(n: int, t: Array) -> int: return n + (int(t[1]) * int(Shops.WORTH[t[0]]) if not t.is_empty() else 0), 0)


func put(item: String, n: int) -> int:
	if not opened() or not takes(item):
		return 0
	n = mini(n, int(Factory.totals.get(item, 0)))
	var left := n
	for pass_ in 2:            # beside its own kind first, then in an empty tray
		for i in TRAYS:
			if left > 0 and (shelf[i].is_empty() if pass_ == 1 else not shelf[i].is_empty() and shelf[i][0] == item):
				var had: int = 0 if shelf[i].is_empty() else shelf[i][1]
				var add := mini(left, A_TRAY - had)
				if add > 0:
					shelf[i] = [item, had + add]
					left -= add
	if left == n:
		return 0
	Factory.spend({item: n - left})
	changed.emit()
	return n - left


func take_back(i: int) -> void:
	if shelf[i].is_empty():
		return
	Factory.add_items(shelf[i][0], shelf[i][1])
	shelf[i] = []
	changed.emit()


func empty_box() -> int:
	var got := box
	box = 0
	Shops.coins += got
	if got > 0:
		Shops.changed.emit()
		changed.emit()
	return got


func _collect() -> void:
	var paid := worth()
	if paid == 0:
		return
	went = {}
	for tray: Array in shelf:
		if not tray.is_empty():
			went[tray[0]] = int(went.get(tray[0], 0)) + int(tray[1])
	_clear()
	box += paid
	slip = PellWords.SLIPS[_slips if _slips < PellWords.SLIPS.size() else 1 + (_slips - 1) % (PellWords.SLIPS.size() - 1)]
	_slips += 1
	StoryState.set_flag("stall_sold")
	changed.emit()
	collected.emit(paid)


func _clear() -> void:
	shelf = []
	for i in TRAYS:
		shelf.append([])


func _settle() -> void:
	spot = SPOTS[0]
	for at: Vector3 in SPOTS:
		if _free(at):
			spot = at
			break
	moved.emit()


static func _free(at: Vector3) -> bool:
	for cell: Vector2i in Factory.machines:
		if Factory.cell_to_world(cell).distance_to(at) < 3.6:
			return false
	for it: Dictionary in Decor.items.values():
		if it.pos.distance_to(at) < 3.4:
			return false
	for key: String in Structures.pieces:
		if Structures.piece_transform(key, Structures.pieces[key].dir).origin.distance_to(at) < 4.8:
			return false
	return true


func to_save() -> Dictionary:
	return {"shelf": shelf.duplicate(true), "box": box, "slip": slip, "went": went.duplicate(), "day": _day, "slips": _slips, "at": SPOTS.find(spot)}


func from_save(data: Dictionary) -> void:
	_clear()
	var kept: Array = data.get("shelf", [])
	for i in mini(kept.size(), TRAYS):
		if kept[i].size() == 2 and takes(kept[i][0]) and Factory.ITEMS.has(kept[i][0]):
			shelf[i] = [kept[i][0], int(kept[i][1])]
	box = int(data.get("box", 0))
	slip = data.get("slip", "")
	went = data.get("went", {})
	_day = int(data.get("day", _calls()))
	_slips = int(data.get("slips", 0))
	_settle()
	if data.has("at"):
		spot = SPOTS[clampi(int(data.at), 0, SPOTS.size() - 1)]
		moved.emit()
	changed.emit()
