class_name WallPath
extends RefCounted
## A wall being drawn out: it goes from corner to corner of the tiles after the pointer, round bends too. Going
## back takes away what was drawn, and coming home to the first corner closes the room.

const NEAR := 1.45                # metres from a corner that counts as being there
const LONGEST := 96

var slanted := false              # it goes across the tiles where that is shorter

var corners: Array[Vector2i] = []
var level := 0
var _edge := ""                   # the one piece it began as
var _from := Vector2.ZERO


func begin(edge: String, at: Vector2) -> void:
	_edge = edge
	_from = at
	level = edge.get_slice("|", 2).to_int()
	corners = []


func closed() -> bool:
	return corners.size() > 4 and corners[0] == corners[-1]


func follow(p: Vector2) -> void:
	var to := Vector2i((p / Structures.TILE).round())
	if corners.is_empty():
		if p.distance_to(_from) < 1.6:
			return
		var s := _edge.split("|")
		var a := Vector2i(s[1].to_int(), s[3].to_int())
		var along := Vector2i(1, 0) if s[4] == "0" else Vector2i(0, 1)
		if s[0] == "diag":
			along = Vector2i(1, 1) if s[4] == "0" else Vector2i(-1, 1)
			a.x += int(s[4] == "1")
		var move := p - _from
		if absf(move.dot(along)) >= absf(move.dot(Vector2(along.y, -along.x))):   # on along the first piece, all of it
			corners.append(a if move.dot(along) > 0.0 else a + along)
		else:
			corners.append(a if _from.distance_to(Vector2(a) * Structures.TILE) < _from.distance_to(Vector2(a + along) * Structures.TILE) else a + along)
	var last := corners[-1]
	if to == last or (p.distance_to(Vector2(to) * Structures.TILE) > NEAR and absi(to.x - last.x) + absi(to.y - last.y) < 2):
		return
	var straight := corners[-1] - corners[-2] if corners.size() > 1 else Vector2i((p - _from).sign()) * (Vector2i(1, 0) if absf(p.x - _from.x) > absf(p.y - _from.y) else Vector2i(0, 1))
	while slanted and corners[-1].x != to.x and corners[-1].y != to.y:
		if not _step(corners[-1] + (to - corners[-1]).sign()):
			return
	for turn in 2:                    # on the way it was going first, then round the bend
		var x_first := (straight.x != 0) == (turn == 0)
		while (corners[-1].x != to.x) if x_first else (corners[-1].y != to.y):
			var gap := to - corners[-1]
			if not _step(corners[-1] + (Vector2i(signi(gap.x), 0) if x_first else Vector2i(0, signi(gap.y)))):
				return


func _step(to: Vector2i) -> bool:
	if corners.size() > 1 and to == corners[-2]:
		corners.pop_back()
		return true
	if closed() or corners.size() > LONGEST:
		return false
	var was := corners.find(to)
	if was > 0 or (was == 0 and corners.size() < 4):
		corners.resize(was + 1)
	else:
		corners.append(to)
	return true


func keys() -> Array[String]:
	var out: Array[String] = []
	if corners.size() < 2:
		out.append(_edge)
		return out
	for i in corners.size() - 1:
		var a := corners[i]
		var b := corners[i + 1]
		if a.x != b.x and a.y != b.y:
			out.append("diag|%d|%d|%d|%d" % [mini(a.x, b.x), level, mini(a.y, b.y), 0 if (b.x > a.x) == (b.y > a.y) else 1])
			continue
		out.append("edge|%d|%d|%d|%d" % [mini(a.x, b.x), level, mini(a.y, b.y), 0 if a.y == b.y else 1])
	return out
