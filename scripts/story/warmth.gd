extends Node
## What is poured into the Giving Bowls at the Moon Gate, as warmth. Everything counts, and what took more
## making counts for more. It only ever grows: nothing is owed, nothing runs out, and there's no day it has to
## be done by. Pure data and state. GateWarmth draws it.

signal warmed(cell: Vector2i, amount: float)
signal risen(stage: int)

const NEAR := 22.0                 # how near the Gate a bowl has to stand
const STEP := 1.25                 # what each making adds to all that went in
## How much warmth, what the Gate has then, and what is said.
const STAGES := [
	[400.0, "Lamps in the windows", "Somebody has lit the windows in the Gate's towers. Nobody lives there. They only looked as if they'd like it."],
	[2500.0, "Water in the basins", "The basins at the Gate have filled by themselves, and something blue has begun to grow in them."],
	[12000.0, "The old banners", "The banners are out on the Gate again. Isolde remembers her grandmother talking about that blue."],
	[50000.0, "Towers, before and behind", "There are four more towers at the Gate this morning. They have always been in the drawings."],
	[200000.0, "The star under the keystone", "A star hangs under the keystone of the Moon Gate. You can see it from the ferry. People have started to say 'home' a little sooner."],
]

var total := 0.0
static var _worth := {}


func _ready() -> void:
	Factory.poured.connect(_on_poured)


## What one of these is worth. Anything the land gives is 1; anything made is all that went into it and the
## time it took, and a quarter more. Of several ways to make it, the cheapest one.
static func worth(item: String) -> float:
	if _worth.is_empty():
		_reckon()
	return _worth.get(item, 1.0)


static func _reckon() -> void:
	var made := {}
	for id: String in Factory.RECIPES:
		for item: String in Factory.RECIPES[id]["out"]:
			made[item] = true
	for item: String in Factory.ITEMS:
		if not made.has(item) or item in Factory.source_nodes.values():
			_worth[item] = 1.0
	for turn in 40:
		var still := true
		for id: String in Factory.RECIPES:
			var r: Dictionary = Factory.RECIPES[id]
			if not r["in"].keys().all(func(i: String) -> bool: return _worth.has(i)):
				continue
			var sum := float(r.time)
			for item: String in r["in"]:
				sum += _worth[item] * int(r["in"][item])
			var many := 0
			for item: String in r["out"]:
				many += int(r["out"][item])
			for item: String in r["out"]:
				var one := sum * STEP / many
				if one < float(_worth.get(item, INF)) - 0.001:
					_worth[item] = one
					still = false
		if still:
			return


## By the Gate itself, or by the mouth of the old channel that runs to it (LightChannel).
static func at_gate(cell: Vector2i) -> bool:
	var at := Factory.cell_to_world(cell)
	return Vector2(at.x, at.z).distance_to(Island.PEAK_SITES.gate[0]) < NEAR or LightChannel.at_mouth(Vector2(at.x, at.z))


## How many of the stages have come.
func stage() -> int:
	return stage_at(total)


static func stage_at(much: float) -> int:
	var n := 0
	while n < STAGES.size() and much >= STAGES[n][0]:
		n += 1
	return n


## [where this stage began, where the next one does], or [] after the last.
func toward() -> Array:
	var n := stage()
	return [] if n >= STAGES.size() else [STAGES[n - 1][0] if n > 0 else 0.0, STAGES[n][0]]


func _on_poured(cell: Vector2i, item: String, count: int) -> void:
	if not at_gate(cell):
		return
	var was := stage()
	var more := worth(item) * count
	total += more
	warmed.emit(cell, more)
	for n in range(was + 1, stage() + 1):
		risen.emit(n)


## 1234567 -> "1,234,567"
static func written(much: float) -> String:
	var digits := str(int(much))
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return out


func to_save() -> Dictionary:
	return {"total": total}


func from_save(data: Dictionary) -> void:
	total = maxf(float(data.get("total", 0.0)), 0.0)
	risen.emit(0)
