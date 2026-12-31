class_name Edits
extends RefCounted
## What has been built, taken down and painted, so it can be undone and done again. A change is a list
## of [kind, key, before, after]; kind is "machine" (its cell), "piece" (its slot key), "decor" (its
## id), "line" (a drawn one, its id), "field" (its id) or "ground", and before and after are what stood there, {} for nothing. Costs go back to the bag and come
## out of it again as they would by hand.

signal worked(changed: Array, first: int)     # by hand: from e[first] to the other (2 before, 3 after)

const REMEMBERS := 100
## What of a machine is a choice, rather than what it happens to be holding.
const CHOICES := ["type", "dir", "h", "paint", "selected_recipe", "filters", "out_filter", "carries", "title", "link", "to", "to_dir", "to_h", "arch", "from", "rails", "shut", "shards", "sprout", "free", "down", "wide"]

var _done: Array = []
var _undone: Array = []


static func state_of(kind: String, key: Variant) -> Dictionary:
	match kind:
		"machine":
			var out := {}
			var m: Dictionary = Factory.machines.get(key, {})
			for choice: String in CHOICES:
				if m.has(choice):
					out[choice] = m[choice].duplicate(true) if m[choice] is Array else m[choice]
			return out
		"piece":
			return Structures.pieces.get(key, {}).duplicate()
		"line":
			return Drawn.lines.get(key, {}).duplicate(true)
		"field":
			return Fields.all.get(key, {}).duplicate(true)
	return Decor.items.get(key, {}).duplicate()


## Runs `op`, and remembers whatever it did to `keys` ([kind, key] each). Returns whether it did anything.
func change(keys: Array, op: Callable) -> bool:
	var before := keys.map(func(k: Array): return state_of(k[0], k[1]))
	op.call()
	var changed := []
	for i in keys.size():
		var after := state_of(keys[i][0], keys[i][1])
		if after != before[i]:
			changed.append([keys[i][0], keys[i][1], before[i], after])
	return note(changed)


func note(changed: Array, shown := true) -> bool:
	if changed.is_empty():
		return false
	_done.append(changed)
	if _done.size() > REMEMBERS:
		_done.pop_front()
	_undone.clear()
	if shown:
		worked.emit(changed, 2)
	return true


func forget() -> void:
	_done.clear()
	_undone.clear()


func undo() -> String:
	if _done.is_empty():
		return "Nothing to undo"
	var step: Array = _done.pop_back()
	_undone.append(step)
	var failed := _apply(step, 2)
	worked.emit(step, 3)
	return _words("Undone", step, failed)


func redo() -> String:
	if _undone.is_empty():
		return "Nothing to do again"
	var step: Array = _undone.pop_back()
	_done.append(step)
	var failed := _apply(step, 3)
	worked.emit(step, 2)
	return _words("Done again", step, failed)


static func _words(what: String, step: Array, failed: int) -> String:
	var n := step.size() - failed
	return "%s%s%s" % [what, ": %d things" % n if n > 1 else "", "  ·  %d couldn't go back" % failed if failed > 0 else ""]


## Puts everything in a step to its state at index `side` (2 before, 3 after). Returns how many wouldn't go.
static func _apply(step: Array, side: int) -> int:
	var failed := 0
	for e: Array in step:
		if e[0] == "ground":
			Shaping.put(Engine.get_main_loop(), e[side])
			continue
		if e[0] == "line":
			Drawn.put(e[1], e[side])
			continue
		if e[0] == "field":
			if not Fields.swap(e[1], e[side]):
				failed += 1
			continue
		var now := state_of(e[0], e[1])
		if now.is_empty() or now == e[side]:
			continue
		match e[0]:
			"machine":
				if not now.get("wide", false) and _only("dir", now, e[side]):   # turned where it stood, with all that's in it
					Factory.face(e[1], e[side].dir)
				elif not _only("paint", now, e[side]):
					Factory.dismantle(e[1])
			"piece":
				Structures.remove(e[1])
			"decor":
				Decor.items.erase(e[1])
				Decor.item_removed.emit(e[1])
	var links := []
	var standing := {}
	for e: Array in step:
		if e[0] == "piece" and not e[side].is_empty() and state_of(e[0], e[1]) != e[side]:
			standing[e[1]] = e[side]
	if not standing.is_empty():
		Structures.restore_all(standing)
	for order: String in ["machine", "decor"]:
		for e: Array in step:
			if e[0] != order or e[side].is_empty() or state_of(e[0], e[1]) == e[side]:
				continue
			match order:
				"machine":
					if put_machine(e[1], e[side]):
						links.append(e)
					else:
						failed += 1
				"decor":
					Decor.restore(e[1], e[side])
	for e: Array in links:
		set_link(e[1], e[side])
	return failed


static func _only(what: String, a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty():
		return false
	var x := a.duplicate()
	var y := b.duplicate()
	x.erase(what)
	y.erase(what)
	return x == y


## Builds a machine as it was and sets what had been chosen on it. False when it can't be paid for or
## there is no room. The far end of a Soaring Ribbon comes with its near one.
static func put_machine(cell: Vector2i, s: Dictionary) -> bool:
	if s.type == "ribbon_arc_end":
		return true
	if not Factory.machines.has(cell):
		var free: bool = s.get("free", false)
		if not free and not Factory.can_afford(s.type):
			return false
		if s.has("to"):
			var end := Vector2i(s.to[0], s.to[1])
			if not Factory.place_arc({"cell": cell, "dir": s.dir, "h": s.h, "ground": on_ground(cell, s.h)}, {"cell": end, "dir": s.to_dir, "h": s.to_h, "ground": on_ground(end, s.to_h)}, s.arch):
				return false
			Factory.charge(cell, free)
		elif not Factory.build(s.type, cell, s.dir, s.h, on_ground(cell, s.h), free, s.get("wide", false)):
			return false
	choose(cell, s)
	return true


## Sets what had been chosen on a machine.
static func choose(cell: Vector2i, s: Dictionary) -> void:
	if s.get("selected_recipe", "") != "":
		Factory.select_recipe(cell, s.selected_recipe)
	for i in s.get("filters", []).size():
		Factory.set_filter(cell, i, s.filters[i])
	if s.has("out_filter"):
		Factory.set_out_filter(cell, s.out_filter)
	if s.has("title"):
		Factory.set_title(cell, s.title)
	if s.has("carries"):
		Factory.set_carries(cell, s.carries)
	if s.has("shards") or s.has("sprout"):
		Factory.set_charms(cell, int(s.get("shards", 0)), s.get("sprout", false))
	if s.has("down"):
		Factory.set_down(cell, s.down)
	if s.has("shut"):
		Factory.set_gate(cell, s.shut)
	if s.has("rails"):
		Factory.set_rails(cell, s.rails)
	Factory.paint(cell, s.get("paint", ""))


static func set_link(cell: Vector2i, s: Dictionary) -> void:
	if s.get("link", []).size() == 2:
		Factory.set_link(cell, Vector2i(s.link[0], s.link[1]))


## Whether something at height `h` in a cell stands on the earth and not on a deck.
static func on_ground(cell: Vector2i, h: float) -> bool:
	var c := Factory.cell_to_world(cell)
	var sky := SkyIslands.top(c.x, c.z)
	return absf(Island.height(c.x, c.z) - h) < 0.4 or absf(Island.lie(c).x - h) < 0.05 or (not is_nan(sky) and absf(sky - h) < 0.4)
