class_name RoofCharm
extends Node3D
## Puts a dormer or a skylight into a roof, on the slope that she points at; and makes the roof of a whole
## house steeper or flatter.

const NAMES := ["low", "medium", "steep"]

var build: Node3D

var _shown := Node3D.new()
var _of := []
var _said := ""
var _next := {}                # what the tile would be


func _ready() -> void:
	add_child(_shown)
	for news: Signal in [Structures.piece_added, Structures.piece_removed, Structures.piece_changed]:
		news.connect(func(_key: String) -> void: _of = [])


func let_go() -> void:
	_of = []
	for c in _shown.get_children():
		c.queue_free()


static func sloping(key: String) -> bool:
	return Structures.pieces.get(key, {}).get("type", "") in ["roof_auto", "roof_hip"]


func aimed() -> String:
	var key: String = build.aimed_object.trim_prefix("piece|")
	return key if build.has_aim and sloping(key) else ""


## The roof that a tile is part of: {tile, level, rect, x, hip, pitch, tiles, joined}.
static func roof(key: String) -> Dictionary:
	var p: Dictionary = Structures.pieces[key]
	var s := key.split("|")
	var tile := Vector2i(s[1].to_int(), s[3].to_int())
	var level := s[2].to_int()
	var all := StructureView.roof_group(key, p.type, int(p.get("pitch", 1)))
	var out := {"tile": tile, "level": level, "hip": p.type == "roof_hip", "pitch": int(p.get("pitch", 1)), "joined": false,
		"tiles": HouseShape.room(tile, level - 1, func(t: Vector2i) -> bool: return all.has(t))}
	if out.hip:
		out.rect = StructureView._roof_rects(all)[tile]
		out.x = out.rect.size.x >= out.rect.size.y
		return out
	var parts := StructureView._wings(all, level - 1)
	for part: Dictionary in parts:
		if part.rect.has_point(tile):
			out.rect = part.rect
			out.x = part.x
		elif part.reach.has_point(tile):
			out.joined = true
	return out


## [the tile with that window in it, or {}; why not].
static func plan(key: String, kind: String, at: Vector3) -> Array:
	var r := roof(key)
	if r.joined:
		return [{}, "Two roofs meet here. Try a square beside it"]
	var away := 0
	var least := INF
	for k in 4:                                               # toward the nearest edge of the roof
		var d: Vector2i = HousePlan.SIDES[k]
		var axis := 0 if d.x != 0 else 1
		if (axis == 0) == r.x and not r.hip:
			continue
		var edge: float = (r.rect.end[axis] if d[axis] > 0 else r.rect.position[axis]) * StructureView.T
		var far := absf(edge - (at.x if axis == 0 else at.z))
		if far < least:
			least = far
			away = k
	var fit := func(pitch: int) -> Dictionary: return RoofWindow.spot(kind, r.tile, r.rect, r.x, r.hip, away, StructureView.PITCHES[pitch])
	var spot: Dictionary = fit.call(r.pitch)
	if spot.is_empty():
		for more in range(r.pitch + 1, 3):
			if not fit.call(more).is_empty():
				return [{}, "The roof is too low here. T makes it steeper, and a Skylight may fit as it is"]
		return [{}, "There's no room for it here. Try a square further from the corner" if r.hip else "There's no room for it here. A Skylight needs less" if kind == "dormer" else "There's no room for it here"]
	if _chimney_in(r, spot):
		return [{}, "The chimney is in the way here"]
	var p: Dictionary = Structures.pieces[key].duplicate()
	if p.get("window", "") == kind and RoofWindow.spot(kind, r.tile, r.rect, r.x, r.hip, int(p.dir), StructureView.PITCHES[r.pitch]).get("side", -1) == spot.side:
		return [{}, "There's one here already   ·   RMB  Take it out"]
	p.window = kind
	p.dir = spot.side
	return [p, ""]


static func _chimney_in(r: Dictionary, spot: Dictionary) -> bool:
	var hole := RoofWindow.hole(spot, r.tile, r.rect).grow(0.1)
	if spot.kind == "dormer":                                 # its own roof goes on further up
		var d: Vector2i = HousePlan.SIDES[spot.side]
		var more: float = RoofWindow.WIDE.dormer * RoofWindow.PEAK / StructureView.PITCHES[r.pitch]
		hole = hole.grow_side([SIDE_BOTTOM, SIDE_LEFT, SIDE_TOP, SIDE_RIGHT][HousePlan.SIDES.find(d)], more)
	for x in range(floori(hole.position.x), ceili(hole.end.x)):
		for z in range(floori(hole.position.y), ceili(hole.end.y)):
			for y in range(r.level * 3, r.level * 3 + 12):
				if Structures.pieces.get("block|%d|%d|%d" % [x, y, z], {}).get("type", "") == "chimney":
					return true
	return false


func hint() -> String:
	var key := aimed()
	if key == "":
		let_go()
		var type: String = Structures.pieces.get(build.aimed_object.trim_prefix("piece|"), {}).get("type", "") if build.has_aim else ""
		return "This roof has no long slope for a window. Roof and Hip Roof do" if type in ["roof_flat", "roof_cone", "roof"] else "Point at the slope of a roof, from outside or from the room under it   ·   Q  Put it away"
	_look(key)
	var next: String = NAMES[(int(Structures.pieces[key].get("pitch", 1)) + 1) % 3]
	if _said != "":
		return _said + ("" if "T  " in _said or "T makes" in _said else "   ·   T  Make the roof %s" % next)
	return "LMB  Put it in here   ·   T  Make the roof %s%s   ·   Q  Put it away" % [NAMES[(int(Structures.pieces[key].get("pitch", 1)) + 1) % 3], "   ·   RMB  Take the window out" if Structures.pieces[key].has("window") else ""]


func _look(key: String) -> void:
	var r: Vector3 = build.aim_point
	var now := [key, build.tool, r.snappedf(0.25)]
	if now == _of:
		return
	_of = now
	for c in _shown.get_children():
		c.queue_free()
	var got := plan(key, build.tool, r)
	_next = got[0]
	_said = got[1]
	if _next.is_empty():
		return
	var it := roof(key)
	var one := Node3D.new()
	var pitch: float = StructureView.PITCHES[it.pitch]
	RoofWindow.build(one, RoofWindow.spot(build.tool, it.tile, it.rect, it.x, it.hip, _next.dir, pitch), it.tile, it.rect, {"wood": CottageKit.OAK, "tiles": CottageKit.CLAY, "wall": build._ghost_ok, "boards": build._ghost_ok, "pitch": pitch, "lift": 0.0 if it.hip else CottageKit.LIFT}, "")
	one.position = Structures.piece_transform(key, 0).origin
	for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = build._ghost_ok
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(one)


func takes(event: InputEvent) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not (event.is_action_pressed("place") or event.is_action_pressed("remove") or event.is_action_pressed("cycle_material")):
		return event.is_action_pressed("rotate_build")
	var key := aimed()
	if key == "":
		build.say("Point at the slope of a roof")
	elif event.is_action_pressed("cycle_material"):
		steeper(key)
	elif event.is_action_pressed("remove"):
		if Structures.pieces[key].has("window"):
			var bare: Dictionary = Structures.pieces[key].duplicate()
			bare.erase("window")
			_put(key, bare)
		else:
			build.say("There's no window in this bit of roof")
	else:
		_of = []
		_look(key)
		if _next.is_empty():
			build.say(_said)
		else:
			_put(key, _next)
			StoryState.set_flag("knack:window")
	return true


func _put(key: String, state: Dictionary) -> void:
	var before := Edits.state_of("piece", key)
	Structures.pieces[key] = state.duplicate()
	Structures.piece_changed.emit(key)
	build.edits.note([["piece", key, before, state.duplicate()]])
	build._cast("place")


## The whole roof of that house goes on to the next of three slopes, its chimneys with it.
func steeper(key: String) -> void:
	var r := roof(key)
	var next: int = (r.pitch + 1) % 3
	var changed := []
	var lost := false
	for t: Vector2i in r.tiles:
		var at := "tile|%d|%d|%d" % [t.x, r.level, t.y]
		var before := Edits.state_of("piece", at)
		var after := before.duplicate()
		after.pitch = next
		changed.append(["piece", at, before, after])
		if before.has("window"):
			var own := roof(at)
			lost = lost or RoofWindow.spot(before.window, t, own.rect, own.x, own.hip, int(before.dir), StructureView.PITCHES[next]).is_empty()
	changed.append_array(_chimneys(r, next))
	HouseShape.put(changed)
	build.edits.note(changed)
	build._cast("place")
	StoryState.set_flag("knack:roof")
	build.say("A %s roof%s" % [NAMES[next], ". A window in it has no room now, and comes back when it's steeper" if lost else ""])


func _chimneys(r: Dictionary, next: int) -> Array:
	var stacks := {}
	for key: String in Structures.pieces:
		if Structures.pieces[key].type == "chimney":
			var s := key.split("|")
			var at := Vector2i(s[1].to_int(), s[3].to_int())
			var tile := Vector2i(floori(at.x / 4.0), floori(at.y / 4.0))
			var y := s[2].to_int()
			if r.tiles.has(tile) and y >= r.level * 3 - 3 and y < r.level * 3 + 14:
				stacks.get_or_add(at, {})[y] = Structures.pieces[key]
	var out := []
	for at: Vector2i in stacks:
		var own := roof("tile|%d|%d|%d" % [floori(at.x / 4.0), r.level, floori(at.y / 4.0)])
		var half: float = (mini(own.rect.size.x, own.rect.size.y) if own.hip else own.rect.size.y if own.x else own.rect.size.x) * StructureView.T / 2
		var now := HousePlan.stack(r.level, StructureView.PITCHES[r.pitch] * half)
		var then := HousePlan.stack(r.level, StructureView.PITCHES[next] * half)
		var ys: Array = stacks[at].keys()
		ys.sort()
		var want := range(then.x, then.y)
		if ys != range(now.x, now.y):                          # one of her own: only ever taller
			want = ys + range(ys[-1] + 1, then.y)
		for y: int in ys:
			if not y in want:
				out.append(["piece", "block|%d|%d|%d" % [at.x, y, at.y], stacks[at][y].duplicate(), {}])
		for y: int in want:
			var key := "block|%d|%d|%d" % [at.x, y, at.y]
			if not y in ys and not Structures.pieces.has(key):
				out.append(["piece", key, {}, stacks[at][ys[0]].duplicate()])
	return out
