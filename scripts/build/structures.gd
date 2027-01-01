extends Node
## House pieces: pure data, no nodes or meshes (visuals live in structure_view.gd).
##
## The world is cut into TILE-wide squares and STOREY-high levels. Each piece fills one slot:
##   "tile|x|l|z"    the floor of a tile at level l (foundation at l = 0, floors and roofs above)
##   "fill|x|l|z"    something standing inside a tile's storey (stairs)
##   "edge|x|l|z|a"  a wall on a tile edge: a = 0 runs along X on the tile's north side,
##                   a = 1 runs along Z on its west side. Neighbouring tiles share edges.
##   "diag|x|l|z|a"  a wall across a tile, corner to corner: a = 0 from its north-west to its south-east,
##                   a = 1 from its north-east to its south-west
##   "block|x|y|z"   a BLOCK-sized cube cell, for building brick by brick. 4 blocks span a tile
##                   and 3 stack to a storey, so blocks line up with foundations and floors.
## Direction 0..3 = N, E, S, W like the factory; roofs and stairs rise toward their direction. A "roof_auto" or
## "roof_hip" may have a `pitch` (0 low, 1 as ever, 2 steep) and a `window` in it that looks out toward `dir`.

signal piece_added(key: String)
signal piece_removed(key: String)
signal piece_changed(key: String)
signal many_added(all: Dictionary)

const TILE := 4.0
const STOREY := 3.0
const BLOCK := 1.0
const MAX_DRAG := 64

const MATERIALS := {
	"timber": {"name": "Timber", "item": "wood"},
	"stone": {"name": "Stone", "item": "stone"},
	"brick": {"name": "Brick", "item": "stone"},
	"cottage": {"name": "Cottage", "item": "wood"},
}

## Build/customization pieces are free by design (see MASTER_PLAN: build bebas, craft/factory ber-cost).
## `cost` is kept for legacy/display reference but not charged.
const PIECES := {
	"foundation_thin": {"name": "Thin Foundation 0.5 m", "slot": "tile", "cost": 0, "thickness": 0.5},
	"foundation": {"name": "Foundation 1 m", "slot": "tile", "cost": 0, "thickness": 1.0},
	"foundation_thick": {"name": "Thick Foundation 2 m", "slot": "tile", "cost": 0, "thickness": 2.0},
	"floor": {"name": "Floor", "slot": "tile", "cost": 0},
	"wall": {"name": "Wall", "slot": "edge", "cost": 0},
	"wall_window": {"name": "Window Wall", "slot": "edge", "cost": 0},
	"wall_window_box": {"name": "Window Wall + Flower Box", "slot": "edge", "cost": 0},
	"wall_window_wide": {"name": "Wide Window Wall", "slot": "edge", "cost": 0},
	"wall_window_arch": {"name": "Arched Window Wall", "slot": "edge", "cost": 0},
	"wall_window_round": {"name": "Round Window Wall", "slot": "edge", "cost": 0},
	"wall_door": {"name": "Door Wall", "slot": "edge", "cost": 0},
	"wall_door_glass": {"name": "Glass Door Wall", "slot": "edge", "cost": 0},
	"wall_door_double": {"name": "Double Door Wall", "slot": "edge", "cost": 0},
	"wall_door_arch": {"name": "Arched Door Wall", "slot": "edge", "cost": 0},
	"roof_auto": {"name": "Roof", "slot": "tile", "cost": 0},
	"roof_hip": {"name": "Hip Roof", "slot": "tile", "cost": 0},
	"roof_flat": {"name": "Flat Roof", "slot": "tile", "cost": 0},
	"roof_cone": {"name": "Tower Roof", "slot": "tile", "cost": 0},
	"chimney": {"name": "Chimney", "slot": "block", "cost": 0},
	"roof": {"name": "Roof Slope", "slot": "tile", "cost": 0},
	"opening": {"name": "Open Frame", "slot": "edge", "cost": 0},
	"railing": {"name": "Railing", "slot": "edge", "cost": 0},
	"landing": {"name": "Landing", "slot": "tile", "cost": 0, "hidden": true},   # the floor beside the top of a house's own stairs
	"pillar": {"name": "Porch Pillar", "slot": "block", "cost": 0},
	"stairs": {"name": "Stairs", "slot": "fill", "cost": 0},
	"ramp": {"name": "Ramp", "slot": "fill", "cost": 0},
	"block": {"name": "Block", "slot": "block", "cost": 0},
	"slab": {"name": "Slab", "slot": "block", "cost": 0},
	"glass_block": {"name": "Glass Block", "slot": "block", "cost": 0},
	"block_stairs": {"name": "Block Stairs", "slot": "block", "cost": 0},
}

var pieces: Dictionary = {}  # slot key -> {type, material, dir, open}; stairs along a wall and their landing: side, 1 when it is on the right going up
var fresh := {}              # keys that are being put up together


static func is_foundation(type: String) -> bool:
	return PIECES.has(type) and PIECES[type].has("thickness")


func cost(type: String, material: String) -> Dictionary:
	return {MATERIALS[material].item: PIECES[type].cost}


## Which slot a piece of `type` would fill when aimed at point `p`
## (`p` is the ray hit nudged a little off the surface, toward the camera).
func target(type: String, p: Vector3, slanted := false) -> String:
	var tx := floori(p.x / TILE)
	var tz := floori(p.z / TILE)
	match PIECES[type].slot:
		"block":
			return "block|%d|%d|%d" % [floori(p.x / BLOCK), maxi(floori(p.y / BLOCK), 0), floori(p.z / BLOCK)]
		"tile":
			if not is_foundation(type):
				return "tile|%d|%d|%d" % [tx, maxi(roundi(p.y / STOREY), 1), tz]
			# Foundations go anywhere: their top sits on the storey line at or just above the
			# ground (so walls and floors above stay on the grid), and aiming at a foundation's
			# top stacks the next one on it, for factories that tower up.
			var level := maxi(ceili((p.y - 0.5) / STOREY), 0)
			while pieces.has("tile|%d|%d|%d" % [tx, level, tz]):
				level += 1
			return "tile|%d|%d|%d" % [tx, level, tz]
		"fill":
			return "fill|%d|%d|%d" % [tx, maxi(floori(p.y / STOREY), 0), tz]
		_:
			var level := maxi(floori(p.y / STOREY), 0)
			var fx := p.x / TILE - tx
			var fz := p.z / TILE - tz
			if slanted:
				return "diag|%d|%d|%d|%d" % [tx, level, tz, 0 if absf(fx - fz) < absf(fx + fz - 1.0) else 1]
			var nearest := [[fz, tx, tz, 0], [1.0 - fz, tx, tz + 1, 0], [fx, tx, tz, 1], [1.0 - fx, tx + 1, tz, 1]]
			nearest.sort_custom(func(a, b): return a[0] < b[0])
			return "edge|%d|%d|%d|%d" % [nearest[0][1], level, nearest[0][2], nearest[0][3]]


func can_place(type: String, key: String) -> bool:
	if key.begins_with("diag|"):
		var at := key.split("|")
		return type.begins_with("wall") and not pieces.has(key) and not pieces.has("diag|%s|%s|%s|%d" % [at[1], at[2], at[3], 1 - at[4].to_int()]) and not pieces.has("fill|%s|%s|%s" % [at[1], at[2], at[3]])
	if pieces.has(key) or PIECES[type].slot != key.get_slice("|", 0):
		return false
	if key.begins_with("fill|") and (pieces.has(key.replace("fill", "diag") + "|0") or pieces.has(key.replace("fill", "diag") + "|1")):
		return false
	var level := key.get_slice("|", 2).to_int()
	if is_foundation(type):
		return level >= 0
	match type:
		"floor", "landing", "roof", "roof_auto", "roof_hip", "roof_flat", "roof_cone":
			return level >= 1
	return true


func place(type: String, material: String, key: String, dir: int, pitch := 1) -> bool:
	if not PIECES.has(type) or not MATERIALS.has(material) or not can_place(type, key):
		return false
	pieces[key] = {"type": type, "material": material, "dir": dir % 4, "open": false}
	if pitch != 1:
		pieces[key].pitch = pitch
	piece_added.emit(key)
	return true


## The slope that new pieces of a roof take over from the one beside them.
func pitch_by(type: String, keys: Array[String]) -> int:
	if type in ["roof_auto", "roof_hip"]:
		for key in keys:
			var s := key.split("|")
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var by: Dictionary = pieces.get("tile|%d|%s|%d" % [s[1].to_int() + d.x, s[2], s[3].to_int() + d.y], {})
				if by.get("type", "") == type and by.has("pitch"):
					return by.pitch
	return 1


## Puts a piece back exactly as it was.
func restore(key: String, piece: Dictionary) -> void:
	pieces[key] = piece.duplicate()
	piece_added.emit(key)


## Puts up many at once: each finds the others there already.
func restore_all(all: Dictionary) -> void:
	for key: String in all:
		pieces[key] = all[key].duplicate()
	fresh = all
	for key: String in all:
		piece_added.emit(key)
	fresh = {}
	many_added.emit(all)


func remove(key: String) -> bool:
	if not pieces.erase(key):
		return false
	piece_removed.emit(key)
	return true


## Places a piece. Build/customization is free by design (no stash cost).
func build(type: String, material: String, key: String, dir: int) -> bool:
	return place(type, material, key, dir)


func dismantle(key: String) -> bool:
	# Free-build pieces: remove without refund.
	return remove(key)


## Paints a piece; an empty colour clears it back to its material's own colour.
func is_wall(key: String) -> bool:
	return pieces.has(key) and String(pieces[key].type).begins_with("wall")


## Walls keep four paints: front/back face, each with an optional wainscot (`low`).
func paint(key: String, color: String, back := false, low := false) -> bool:
	var field := ("paint_b" if back else "paint") + ("_low" if low else "") if is_wall(key) else "paint"
	if not pieces.has(key) or pieces[key].get(field, "") == color:
		return false
	pieces[key][field] = color
	piece_changed.emit(key)
	return true


## A wall becomes another kind of wall: a window or a door where it was plain.
func become(key: String, type: String) -> void:
	pieces[key].type = type
	pieces[key].open = false
	piece_changed.emit(key)


func toggle_door(key: String) -> bool:
	if not pieces.has(key) or not String(pieces[key].type).begins_with("wall_door"):
		return false
	pieces[key].open = not pieces[key].open
	piece_changed.emit(key)
	return true


## Every slot between two aimed slots, for drag-building: a rectangle of tiles on the start's
## level, or a straight run of edges along the start's axis. Capped at MAX_DRAG pieces.
func keys_between(from: String, to: String) -> Array[String]:
	var out: Array[String] = []
	var a := from.split("|")
	var b := to.split("|")
	if a[0] != b[0]:
		out.append(to)
		return out
	var ax := a[1].to_int()
	var az := a[3].to_int()
	var bx := b[1].to_int()
	var bz := b[3].to_int()
	if a[0] == "block":
		# A box of blocks: drag along the ground for a row, or across a face for a wall.
		var ay := a[2].to_int()
		var by := b[2].to_int()
		for y in range(mini(ay, by), maxi(ay, by) + 1):
			for x in range(mini(ax, bx), maxi(ax, bx) + 1):
				for z in range(mini(az, bz), maxi(az, bz) + 1):
					out.append("block|%d|%d|%d" % [x, y, z])
	elif a[0] == "edge":
		var axis := a[4].to_int()
		if axis == 0:
			bz = az  # a wall along X runs in x only
		else:
			bx = ax
		for x in range(mini(ax, bx), maxi(ax, bx) + 1):
			for z in range(mini(az, bz), maxi(az, bz) + 1):
				out.append("edge|%d|%s|%d|%d" % [x, a[2], z, axis])
	else:
		for x in range(mini(ax, bx), maxi(ax, bx) + 1):
			for z in range(mini(az, bz), maxi(az, bz) + 1):
				out.append("%s|%d|%s|%d" % [a[0], x, a[2], z])
	return out.slice(0, MAX_DRAG)


## Where a piece in slot `key` sits. Roofs and stairs are modelled rising toward +X,
## so they turn by `dir`; walls on a = 1 edges turn to run along Z.
func piece_transform(key: String, dir: int) -> Transform3D:
	var s := key.split("|")
	var x := s[1].to_int()
	var level := s[2].to_int()
	var z := s[3].to_int()
	var y := level * STOREY
	if s[0] == "block":
		return Transform3D(Basis(Vector3.UP, (1 - dir) * PI / 2.0), Vector3((x + 0.5) * BLOCK, level * BLOCK, (z + 0.5) * BLOCK))
	if s[0] == "edge":
		if s[4] == "0":
			return Transform3D(Basis(), Vector3((x + 0.5) * TILE, y, z * TILE))
		return Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x * TILE, y, (z + 0.5) * TILE))
	if s[0] == "diag":
		return Transform3D(Basis(Vector3.UP, -PI / 4.0 if s[4] == "0" else PI / 4.0), Vector3((x + 0.5) * TILE, y, (z + 0.5) * TILE))
	return Transform3D(Basis(Vector3.UP, (1 - dir) * PI / 2.0), Vector3((x + 0.5) * TILE, y, (z + 0.5) * TILE))


func to_save() -> Dictionary:
	return {"pieces": pieces.duplicate(true)}


func from_save(data: Dictionary) -> void:
	for key in pieces.keys():
		remove(key)
	var all := {}
	for key: String in data.pieces:
		var p: Dictionary = data.pieces[key]
		all[key] = {"type": p.type, "material": p.material, "dir": int(p.dir), "open": bool(p.open), "paint": str(p.get("paint", "")), "paint_b": str(p.get("paint_b", "")),
			"paint_low": str(p.get("paint_low", "")), "paint_b_low": str(p.get("paint_b_low", ""))}
		if p.has("side"):
			all[key].side = int(p.side)
		if p.has("pitch"):
			all[key].pitch = clampi(int(p.pitch), 0, 2)
		if p.get("window", "") in ["dormer", "skylight"]:
			all[key].window = str(p.window)
	restore_all(all)
