class_name TownView
extends Node3D
## Draws Moonwell Town from Town's layout data: tiered terraces, ramps, plaza, buildings,
## market/cafe props, and trees. Spawns one NPC per entry in Town.NPCS.

const NPC := preload("res://scripts/town/npc.gd")
const TOWNSFOLK := preload("res://scripts/town/townsfolk.gd")
## Unnamed townsfolk per tier (plaza, Main Street, uptown).
const CROWD := [6, 3, 2]
const COBBLE := Color("c9ab82")
const MEADOW_LANE := preload("res://scripts/world/meadow_lane.gdshader")
const STONE_PAINT := ["cec6da", "a397ba"]
const MOSS := Color("86b46a")
const SAKURA := [Color("ffb7d5"), Color("ffc9de"), Color("f7a1c4"), Color("ffd9e8")]
const FOREST := preload("res://scripts/world/forest_meshes.gd")
const STONE := Color("cfcade")
const TREE_SEED := 11
## Static town meshes are merged into one mesh per material per square of this size (metres):
## the same picture with a few hundred draws instead of tens of thousands, still frustum-culled.
const MERGE_CELL := 16.0

var _kept := []                     # its joined meshes, when they needn't be worked out again
var _rocks: Array[ArrayMesh] = []
var _fountain: TownFountain
var _sakura_meshes: Array[ArrayMesh] = []
var _sakura_paint: ShaderMaterial
var _poles: Array[Vector3] = []
var plaza_strings: Node3D        # over the square, until there are lanterns for it (PlazaLife)
var _late := {}                   # those who came later: id -> them
## Paints per building material: wall, wainscot, floor, roof.
const STYLE := {
	"timber": {"wall": "f6ead4:0.06:plaster:e2d2b6", "low": "c98b5a:0.35:planks:6b4a3a", "floor": "c98b5a:0.40:boards:6b4a3a", "roof": "b5654f:0.25:shingle:000000"},
	"stone": {"wall": "a59db0:0.06:plaster:948ca0", "low": "a59db0:0.06:plaster:948ca0", "floor": "c9c2d8:0.25:tiles:8f88a6", "roof": "6c8fb3:0.20:rooftile:000000"},
	"brick": {"wall": "cdbfb0:0.06:plaster:bba998", "low": "cdbfb0:0.06:plaster:bba998", "floor": "b8705f:0.30:herringbone:6b4a3a", "roof": "8a4f5c:0.25:shingle:000000"},
}


var _walls := {}   # kind, material and paints -> a wall to copy while the town is built


func _ready() -> void:
	_kept = Baked.town()
	TownStone.quick = not _kept.is_empty()
	_build_plaza()
	_build_terraces()
	_build_ramps()
	for id in Town.BUILDINGS:
		Palette.breathe()
		_build_building(id)
	for i in Town.STALLS.size():
		_build_stall(Town.STALLS[i], i)
	for t in Town.CAFE_TABLES:
		_build_cafe_table(t)
	for bed in Town.FLOWER_BEDS:
		_build_flower_bed(bed)
	add_child(TownWalls.new())
	_build_trees()
	_build_railings()
	_build_street_furniture()
	_build_request_board()
	_build_street_strings()
	_build_market_clutter()
	for id in Town.BUILDINGS:
		_dress_building(id)
	TownCastle.furnish(_prop.bind("castle"))
	for home: String in Night.THINGS:
		Night.furnish(home, _keep.bind(true, home))
	var straw := Night.roll("garrick")
	straw.position = Night.bed("garrick")[0]
	straw.rotation.y = Night.bed("garrick")[1]
	add_child(straw)
	add_child(TownStreet.new())
	_build_crowd()
	_merge_static()
	_build_plaza_strings()
	for wall: Node3D in _walls.values():
		wall.free()
	_walls.clear()
	TownStone.quick = false
	_kept = []
	add_child(ShopInteriors.new())
	add_child(TownGrowth.new())
	add_child(CaravanView.new())
	add_child(StallView.new())
	add_child(MayorDesk.new())
	for id in Town.NPCS:
		if Town.NPCS[id].get("caravan", false) or Town.NPCS[id].has("later"):
			continue
		Palette.breathe()
		var npc := NPC.new()
		npc.id = id
		var spot: Vector3 = Town.place(Town.scheduled(id)[0])[0]
		npc.position = spot
		add_child(npc)
	StoryState.changed.connect(_who_is_here)
	_who_is_here()


## Whoever has come to live here since, or hasn't come yet in this game.
func _who_is_here() -> void:
	for id: String in Town.NPCS:
		if not Town.NPCS[id].has("since"):
			continue
		var there := _late.has(id)
		if Town.here(id) and not there:
			var npc := NPC.new()
			npc.id = id
			npc.position = Town.place(Town.scheduled(id)[0])[0]
			add_child(npc)
			_late[id] = npc
		elif there and not Town.here(id):
			_late[id].queue_free()
			_late.erase(id)


func _piece(type: String, material: String, key: String, dir := 0, p := {}) -> Node3D:
	# "town" as the collider key: the build ray sees it, but nothing can dismantle it.
	# Every wall of one kind and paint is the same, so the first is copied.
	var alike := "%s|%s|%s" % [type, material, p]
	var node: Node3D = _walls[alike].duplicate() if _walls.has(alike) else StructureView.build_piece(type, material, "town", p)
	if type.begins_with("wall") and not _walls.has(alike):
		_walls[alike] = node.duplicate()
	node.set_meta("piece", true)
	node.transform = Structures.piece_transform(key, dir)
	if type in StructureView.ROOF_TYPES:
		node.basis = Basis()
	add_child(node)
	_own_panes(node)
	return node


func _own_panes(node: Node3D) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):     # panes that know whose they are
		if mi.mesh and mi.get_active_material(0) == Palette.toon(StructureView.GLASS, 0.45):
			mi.material_override = Night.pane()


## One stretch of a house's wall. A few of every kind are made, and those are copied.
func _wall(b: Dictionary, kind: String, edge: String, paints: Dictionary) -> Node3D:
	var part := edge.split("|")
	var along := part[4] == "1"
	var o := Vector2i(part[1].to_int(), part[3].to_int()) - Vector2i(b.tile)
	var step: int = o.y if along else o.x
	var first: bool = (o.x if along else o.y) == 0
	var ends := [step == 0, step == (b.size.y if along else b.size.x) - 1]
	if along:
		ends.reverse()                                         # its own +X looks north
	var last: bool = part[2].to_int() == b.storeys - 1
	var alike := "%s|%s|%s|%s|%s|%s|%s|%d" % [kind, b.material, paints, along, first, ends, last, posmod(hash(edge), 3) + 3 * mini(part[2].to_int(), 1)]
	if not _walls.has(alike):
		var one := Node3D.new()
		var faces := {"a": StructureView.surface(paints.paint, "", Color.WHITE, 3 if first else 0),
			"b": StructureView.surface(paints.paint_b, "", Color.WHITE, 0 if first else 3),
			"a_low": StructureView.surface(paints.paint_low, "", Color.WHITE, 3) if paints.has("paint_low") else null,
			"b_low": StructureView.surface(paints.paint_b_low, "", Color.WHITE, 3) if paints.has("paint_b_low") else null}
		TownHouse.wall(one, kind, b.material, faces, -1.0 if first else 1.0, ends, last, along, part[2] == "0", alike)
		_walls[alike] = one
	var node: Node3D = _walls[alike].duplicate()
	node.set_meta("piece", true)
	node.transform = Structures.piece_transform(edge, 0)
	add_child(node)
	_own_panes(node)
	return node


## Something in somebody's house: its lamp goes out when they sleep.
func _keep(type: String, at: Vector3, yaw: float, solid: bool, home: String) -> void:
	var thing := _prop(type, at, yaw, solid, home)
	if type in ["bubble_lamp", "wall_lamp"]:          # left on, for the night
		return
	for lamp: Node in thing.find_children("*", "OmniLight3D", true, false):
		lamp.set_meta("house", home)
		lamp.add_to_group("house_lamp")


func _build_building(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	if b.get("round", false):
		var tower := TownObservatory.build() if id == TownObservatory.ID else TownGate.build(id)
		tower.position = Town.center(id)
		add_child(tower)
		return
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	var y := Town.building_y(id)
	var style: Dictionary = STYLE[b.material]
	var wall_p := {"paint": style.wall, "paint_b": style.wall}
	var door_key: String = {
		"S": "edge|%d|0|%d|0" % [t.x, t.y + s.y],
		"N": "edge|%d|0|%d|0" % [t.x, t.y],
		"E": "edge|%d|0|%d|1" % [t.x + s.x, t.y],
		"W": "edge|%d|0|%d|1" % [t.x, t.y],
	}[b.door]
	for x in s.x:
		for z in s.y:
			_piece("foundation", "stone", "tile|%d|0|%d" % [t.x + x, t.y + z], 0, {"paint": ShopInteriors.ROOMS[id][2] if id in ShopInteriors.ROOMS else style.floor}).position.y += y
	var room: Array = ShopInteriors.ROOMS.get(id, [])
	for level in b.storeys:
		if level > 0:
			for x in s.x:
				for z in s.y:
					_piece("floor", b.material, "tile|%d|%d|%d" % [t.x + x, level, t.y + z], 0, {"paint": style.floor}).position.y += y
		var edges: Array[String] = []
		for x in s.x:
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y])
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y + s.y])
		for z in s.y:
			edges.append("edge|%d|%d|%d|1" % [t.x, level, t.y + z])
			edges.append("edge|%d|%d|%d|1" % [t.x + s.x, level, t.y + z])
		for i in edges.size():
			if not room and _shops_wall(edges[i], level, b.tier):
				continue
			var paints := wall_p
			var kind: String = ["wall_window_box", "wall_window", "wall"][i % 3] if level == 0 else ["wall_window_arch", "wall_window", "wall"][i % 3]
			if room and level == 0:
				var side := _side_of(b, edges[i])
				kind = {"front": "wall_window_box", "side": "wall_window", "back": "wall"}[side[0]]
				paints = wall_p.duplicate()
				paints["indoors"] = "a" if side[1] else "b"
				paints["paint" if side[1] else "paint_b"] = room[0]
				paints["paint_low" if side[1] else "paint_b_low"] = room[1]
			if edges[i] == door_key:
				var door := _wall(b, "wall_door", edges[i], paints)
				door.position.y += y
				door.get_node("Hinge").rotation_degrees.y = StructureView.DOOR_OPEN_DEG
			else:
				var wall := _wall(b, kind, edges[i], paints)
				wall.position.y += y
				wall.set_meta("town_edge", edges[i])
	var roof_tiles := {}
	for x in s.x:
		for z in s.y:
			roof_tiles[Vector2i(t.x + x, t.y + z)] = true
	var roof: String = b.get("roof", "roof_auto")
	for tile: Vector2i in roof_tiles:
		_piece(roof, b.material, "tile|%d|%d|%d" % [tile.x, b.storeys, tile.y], 0,
			{"paint": style.roof, "paint_b": style.wall, "roof_tiles": roof_tiles, "tile": tile}).position.y += y
	var tiled := TownHouse.roof(roof, b.material, Vector2(s) * Town.TILE, id, 1.15 if id == "guild" else StructureView.ROOF_PITCH)
	tiled.position = Town.center(id) + Vector3(0, b.storeys * StructureView.S, 0)
	tiled.set_meta("piece", true)
	add_child(tiled)
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var centre := Town.center(id)
	var depth: float = (s.y if out.z != 0 else s.x) * Town.TILE
	var width: float = (s.x if out.z != 0 else s.y) * Town.TILE
	if b.get("chimney", false):
		var base := centre - out * (depth / 2.0 - 0.9) + side * (width / 2.0 - 0.9) + Vector3(0, b.storeys * StructureView.S, 0)
		var chimney := TownHouse.chimney(4, id)
		chimney.position = base
		chimney.set_meta("piece", true)
		add_child(chimney)
		var smoke := StructureView._smoke()
		smoke.position = base + Vector3(0, 4.6, 0)
		add_child(smoke)
	if b.get("porch", false) and b.storeys > 1:
		_build_porch(id, roof_tiles, wall_p, style)
	if b.name != "":
		_build_sign(id, b.name)


## Whether a shop next door already has this wall.
func _shops_wall(edge: String, level: int, tier: int) -> bool:
	var part := edge.split("|")
	var at := Vector2i(part[1].to_int(), part[3].to_int())
	for id: String in ShopInteriors.ROOMS:
		var b: Dictionary = Town.BUILDINGS[id]
		var o := at - Vector2i(b.tile)
		var ends: Vector2i = b.size
		if b.tier != tier or level >= b.storeys:
			continue
		if part[4] == "0" and o.x >= 0 and o.x < ends.x and (o.y == 0 or o.y == ends.y):
			return true
		if part[4] == "1" and o.y >= 0 and o.y < ends.y and (o.x == 0 or o.x == ends.x):
			return true
	return false


## Which wall of a shop an edge is: "front" (with the door), "back" (whole, for tall shelves; the last
## stretch of each side counts too) or "side", and whether its front face is the one indoors.
func _side_of(b: Dictionary, edge: String) -> Array:
	var part := edge.split("|")
	var at := Vector2i(part[1].to_int(), part[3].to_int()) - Vector2i(b.tile)
	var across := part[4] == "0"
	var first: bool = (at.y if across else at.x) == 0     # the north or west wall
	var deep: Vector2i = {"S": Vector2i(0, 1), "N": Vector2i(0, -1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}[b.door]
	if across == (deep.x == 0):
		return ["front" if first == (deep.x + deep.y < 0) else "back", first]
	var along: int = at.x if across else at.y
	var last: int = 0 if deep.x + deep.y > 0 else (b.size.x if across else b.size.y) - 1
	return ["back" if along == last else "side", first]


## A balcony on the door side: floor tiles at level 1 on posts, railed round, a glass door out.
func _build_porch(id: String, house: Dictionary, wall_p: Dictionary, style: Dictionary) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var y := Town.building_y(id)
	var step: Vector2i = {"S": Vector2i(0, 1), "N": Vector2i(0, -1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}[b.door]
	var porch := {}
	for tile: Vector2i in house:
		if not house.has(tile + step):
			porch[tile + step] = true
	var posts := {}
	for tile: Vector2i in porch:
		_piece("floor", b.material, "tile|%d|1|%d" % [tile.x, tile.y], 0, {"paint": style.floor}).position.y += y
		var edges := {Vector2i(0, -1): "edge|%d|1|%d|0" % [tile.x, tile.y], Vector2i(0, 1): "edge|%d|1|%d|0" % [tile.x, tile.y + 1],
			Vector2i(-1, 0): "edge|%d|1|%d|1" % [tile.x, tile.y], Vector2i(1, 0): "edge|%d|1|%d|1" % [tile.x + 1, tile.y]}
		for dir: Vector2i in edges:
			var n: Vector2i = tile + dir
			if porch.has(n) or house.has(n):
				continue
			var rail := Node3D.new()
			TownHouse.railing(rail)
			rail.transform = Structures.piece_transform(edges[dir], 0)
			rail.position.y += y
			rail.set_meta("piece", true)
			add_child(rail)
		var far := Vector2(tile.x + 0.5, tile.y + 0.5) + Vector2(step) * 0.45
		var across := Vector2(absf(step.y), absf(step.x)) * 0.45
		for c in [far + across, far - across]:
			posts[Vector2i(roundi(c.x * 10), roundi(c.y * 10))] = Vector3(c.x * Town.TILE, y, c.y * Town.TILE)
	var stand: Array = posts.values()
	for i in stand.size():                                     # where two tiles meet, one post for both
		for j in range(i + 1, stand.size()):
			if stand[i] != null and stand[j] != null and (stand[i] as Vector3).distance_to(stand[j]) < 0.6:
				stand[i] = ((stand[i] as Vector3) + (stand[j] as Vector3)) / 2.0
				stand[j] = null
	for at: Variant in stand:
		if at == null:
			continue
		var p: Vector3 = at
		var post := Node3D.new()
		TownHouse.pillar(post)
		post.set_meta("piece", true)
		post.position = p
		add_child(post)
	var d: Array = Town.door(id)
	var key := ""
	var t: Vector2i = b.tile
	match b.door:
		"S": key = "edge|%d|1|%d|0" % [t.x, t.y + b.size.y]
		"N": key = "edge|%d|1|%d|0" % [t.x, t.y]
		"E": key = "edge|%d|1|%d|1" % [t.x + b.size.x, t.y]
		"W": key = "edge|%d|1|%d|1" % [t.x, t.y]
	for child in get_children():
		if child.has_meta("town_edge") and child.get_meta("town_edge") == key:
			child.queue_free()
	var door := _wall(b, "wall_door_glass", key, wall_p)
	door.position.y += y


func _build_sign(id: String, text: String) -> void:
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var sign := Node3D.new()
	sign.position = d[0] + out * 0.2 + Vector3(0, 2.65, 0)
	sign.rotation.y = atan2(out.x, out.z)
	add_child(sign)
	var parts := []
	CottageKit._put(parts, Vector3(2.6, 0.5, 0.06), TownHouse.OAK[2], Vector3(0, 0, -0.01))
	CottageKit._put(parts, Vector3(2.46, 0.38, 0.03), Color("efe3cb"), Vector3(0, 0, 0.025))
	for s: float in [-1.0, 1.0]:
		CottageKit._put(parts, Vector3(2.66, 0.05, 0.09), TownHouse.OAK[0], Vector3(0, s * 0.235, 0.005))
		CottageKit._put(parts, Vector3(0.05, 0.5, 0.09), TownHouse.OAK[0], Vector3(s * 1.305, 0, 0.005))
	CottageKit._join(sign, parts)
	var label := Label3D.new()
	label.text = text
	label.position.z = 0.05
	label.pixel_size = 0.0035
	label.font_size = 64
	label.outline_size = 0
	label.modulate = Color("5a3d5c")
	sign.add_child(label)


func _build_plaza() -> void:
	add_child(_paving())
	for band: Array in [[6.0, 0.34], [8.9, 0.22], [9.5, 0.5]]:
		_paving_band(band[0], band[1])
	# Lane from meadow up to the plaza gate.
	var lane_end: float = Town.PLAZA.z + Town.PLAZA_SIZE / 2.0
	var lane := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(5.6, -lane_end + 2.4)
	lane.mesh = surface
	lane.position = Vector3(0, 0.026, lane_end / 2.0 + 1.2)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = MEADOW_LANE
	material.set_shader_parameter("ground_map", load("res://assets/textures/ground.png"))
	lane.material_override = material
	add_child(lane)

	var f := Town.PLAZA
	_fountain = TownFountain.new()
	_fountain.position = f
	add_child(_fountain)
	set_fountain(StoryState.has_flag("fountain_fixed"), 0.0)
	for i in Town.PLAZA_TREES.size():
		_sakura(f + Town.PLAZA_TREES[i], i)
	var wobble := [0.35, -0.3, 0.3, -0.35]
	for i in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0 + wobble[i]
		var p := f + Vector3(cos(a), 0, sin(a)) * (Town.plaza_radius(a) + 0.7)
		_poles.append(p)
		_lamp(p, f - p)


## The plaza floor: a cobbled blob with a shallow kerb, its rim fraying into loose flagstones.
func _paving() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 144
	var rim: Array[Vector3] = []
	for i in n + 1:
		var a := TAU * i / n
		rim.append(Vector3(cos(a), 0, sin(a)) * Town.plaza_radius(a))
	var top := Vector3(0, 0.07, 0)
	var low := Vector3(0, -0.3, 0)
	for i in n:
		st.set_normal(Vector3.UP)
		st.add_vertex(top)
		st.add_vertex(rim[i] + top)
		st.add_vertex(rim[i + 1] + top)
		var out := (rim[i] + rim[i + 1]).normalized()
		st.set_normal(out)
		for v in [rim[i] + top, rim[i] + low, rim[i + 1] + top, rim[i + 1] + top, rim[i] + low, rim[i + 1] + low]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = Town.PLAZA
	_skin(mi, "cobble", COBBLE, "b99a78")
	var faces := PackedVector3Array()                             # what is underfoot, sloping off to the grass
	for k in n:
		var a: Vector3 = Town.PLAZA + rim[k] + top
		var b: Vector3 = Town.PLAZA + rim[k + 1] + top
		var c: Vector3 = Town.PLAZA + rim[k] * 1.03 + Vector3(0, -0.06, 0)
		var d: Vector3 = Town.PLAZA + rim[k + 1] * 1.03 + Vector3(0, -0.06, 0)
		faces.append_array([Town.PLAZA + top, a, b, a, c, b, b, c, d])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var hold := CollisionShape3D.new()
	hold.shape = shape
	var floor_ := StaticBody3D.new()
	floor_.add_child(hold)
	add_child(floor_)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var i := 0
	while i < n:
		var a := TAU * i / n
		var r := Town.plaza_radius(a) + rng.randf_range(0.25, 1.1)
		var s := rng.randf_range(0.5, 1.0)
		var stone := _rock(rng.randi(), Vector3(s, 0.2, s * rng.randf_range(0.6, 0.95)), Town.PLAZA + Vector3(cos(a) * r, -0.02, sin(a) * r), rng.randf() * TAU)
		stone.material_override = Motifs.material("plaster", COBBLE, Color("b99a78"))
		i += rng.randi_range(2, 5)
	return mi


## A ring of pale slabs let into the paving round the fountain.
func _paving_band(radius: float, width: float) -> void:
	var count := int(radius * 5.0)
	for i in count:
		var a := TAU * (i + 0.5) / count
		var slab := Palette.box(Vector3(TAU * radius / count - 0.05, 0.04, width), Color("d9bd92") if i % 7 else Color("bf9c70"), Town.PLAZA + Vector3(cos(a) * radius, 0.065, sin(a) * radius))
		slab.rotation.y = PI / 2.0 - a
		add_child(slab)


## A lumpy boulder: a noisy sphere, shared between a few variants.
func _rock(variant: int, size: Vector3, p: Vector3, yaw := 0.0, mossy := false) -> MeshInstance3D:
	if _rocks.is_empty():
		var noise := FastNoiseLite.new()
		noise.frequency = 1.4
		for v in 4:
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 14
			sphere.rings = 8
			var arrays := sphere.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in verts.size():
				var q := verts[k]
				verts[k] = q * (1.0 + noise.get_noise_3dv(q * 2.0 + Vector3(v * 9.0, 0, 0)) * 0.45)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = null
			arrays[Mesh.ARRAY_TANGENT] = null
			var st := SurfaceTool.new()
			st.create_from_arrays(arrays)
			st.generate_normals()
			_rocks.append(st.commit())
	var mi := MeshInstance3D.new()
	mi.mesh = _rocks[posmod(variant, _rocks.size())]
	mi.material_override = Palette.toon(MOSS) if mossy else Motifs.material("plaster", Color(STONE_PAINT[0]), Color(STONE_PAINT[1]))
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = size
	add_child(mi)
	return mi


func set_fountain(on: bool, seconds: float) -> void:
	_fountain.wake(on, seconds)


## The cherry trees in town turn with the season: `to` is the colour, its alpha how far.
func sakura_season(to: Color) -> void:
	var plain := to.srgb_to_linear()
	_sakura_paint.set_shader_parameter("season", Vector4(plain.r, plain.g, plain.b, to.a))


## A cherry tree: leaning trunk, a few limbs and a cloud of blossom, with fallen petals below.
func _sakura(p: Vector3, index: int, size := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + index
	var tree := Node3D.new()
	tree.position = p
	tree.rotation.y = rng.randf() * TAU
	tree.scale = Vector3.ONE * size
	add_child(tree)
	if _sakura_meshes.is_empty():
		for k in 3:
			_sakura_meshes.append(TreeKit.tree(31 + k * 7, Color("6b4a3a"), 3.7, 7 + k % 2, 1.65, 1.12, Color(0.78, 0.6, 0.74, 0), Color(0.98, 0.88, 0.95, 0), 20))
		_sakura_paint = TreeKit.material("blossom", 0.003)
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_custom_data = true
	one.mesh = _sakura_meshes[index % 3]
	one.instance_count = 1
	one.set_instance_transform(0, Transform3D.IDENTITY)
	one.set_instance_custom_data(0, SAKURA[index % SAKURA.size()])
	var crown := MultiMeshInstance3D.new()
	crown.multimesh = one
	crown.material_override = _sakura_paint
	tree.add_child(crown)
	for i in 10:
		var a := rng.randf() * TAU
		var petal := Palette.cyl(0.09, 0.09, 0.01, SAKURA[i % SAKURA.size()], Vector3(cos(a), 0.02, sin(a)) * rng.randf_range(0.6, 2.4))
		tree.add_child(petal)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 2.6
	shape.shape = cyl
	shape.position.y = 1.3
	body.add_child(shape)
	tree.add_child(body)


## The tiers are real ground now (Island.TOWN_TIERS); each upper tier's rim is a curved sandstone
## retaining wall with a capstone and pilasters, broken where stairs climb through.
func _build_terraces() -> void:
	for tier in [1, 2]:
		_retaining(tier)
		_rim_walk(tier)


## A paved walk along the top of a retaining wall. The ground itself steps down behind the wall
## (Island.RIM), so it never bulges through the stones.
func _rim_walk(tier: int) -> void:
	var top: float = Island.TOWN_TIERS[tier][2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := rim(tier, 1.0, 0.5)
	for i in points.size():
		var here: Array = points[i]
		var next: Array = points[(i + 1) % points.size()]
		if here[2] or next[2]:
			continue
		var a: Vector2 = here[0] - here[1] * 0.2
		var b: Vector2 = next[0] - next[1] * 0.2
		var c: Vector2 = next[0] - next[1] * (Island.RIM + 1.5)
		var d: Vector2 = here[0] - here[1] * (Island.RIM + 1.5)
		var up := [Vector3(a.x, top + 0.03, a.y), Vector3(b.x, top + 0.03, b.y), Vector3(c.x, top + 0.03, c.y), Vector3(d.x, top + 0.03, d.y)]
		var low := Vector3(0, -0.5, 0)
		var flip: bool = (up[1] - up[0]).cross(up[2] - up[0]).y > 0.0
		for quad: Array in [[up, Vector3.UP], [[up[2], up[3], up[3] + low, up[2] + low], Vector3(-here[1].x, 0, -here[1].y)]]:
			st.set_normal(quad[1])
			for k: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(quad[0][k])
	var walk := MeshInstance3D.new()
	walk.mesh = st.commit()
	add_child(walk)
	_skin(walk, "cobble", COBBLE, "b99a78")
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = walk.mesh.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(shape)
	add_child(body)


## Points round a tier's rim about `step` metres apart: [point, outward normal], skipping stair gaps.
static func rim(tier: int, step: float, margin: float) -> Array:
	var r: Vector2 = Island.TOWN_TIERS[tier][1]
	var count := int(TAU * sqrt((r.x * r.x + r.y * r.y) / 2.0) / step)
	var out: Array = []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var p := Island.tier_point(tier, a)
		var open := false
		for k in Island.STAIRS.size():
			var s: Array = Island.STAIRS[k]
			if s[0] == tier and p.distance_to(Island.tier_point(tier, deg_to_rad(s[1]))) < s[2] / 2.0 + margin:
				open = true
		if tier == 2 and TownCastle.covers(p, 0.3):
			open = true
		out.append([p, Island.tier_normal(tier, a), open, a])
	return out


func _retaining(tier: int) -> void:
	var top: float = Island.TOWN_TIERS[tier][2]
	var bottom := top - 4.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := rim(tier, 0.8, 0.0)
	var runs := [[]]
	var caps := []
	for i in points.size() + 1:                                # lengths of wall between the stairs
		var one: Array = points[i % points.size()]
		if one[2]:
			if not runs[-1].is_empty():
				runs.append([])
			continue
		var face: Vector2 = one[0] + one[1] * 0.15
		var foot: Vector2 = one[0] + one[1] * 0.9
		runs[-1].append([face, one[1], top, Island.height(foot.x, foot.y)])
	for run: Array in runs:
		if run.size() > 1:
			TownStone.along(self, run, 0.42, 0.62, 1.15, TownStone.SANDS, tier * 40 + run.size())
	for i in points.size():
		var here: Array = points[i]
		var next: Array = points[(i + 1) % points.size()]
		if here[2] or next[2]:
			continue
		var a: Vector2 = here[0] - here[1] * 0.3
		var b: Vector2 = next[0] - next[1] * 0.3
		var along := Vector3(b.x - a.x, 0, b.y - a.y)
		var length := along.length()
		var basis := Basis(along / length, Vector3.UP, (along / length).cross(Vector3.UP))
		var mid := Vector3((a.x + b.x) / 2.0, (top + bottom) / 2.0, (a.y + b.y) / 2.0)
		TownWalls._box(st, mid, Vector3(length + 0.08, top - bottom, 0.9), basis)
		CottageKit._put(caps, Vector3(length - 0.006, 0.20, 1.14), TownStone.COPE[i % 3], Vector3(mid.x, top + 0.07, mid.z), basis)
		if i % 5 == 0:
			var out := Vector3(here[1].x, 0, here[1].y)
			for k in 8:                                         # a buttress of long and short stones
				CottageKit._put(caps, Vector3(0.60 if k % 2 == 0 else 0.46, 0.41, 0.34 if k < 7 else 0.24), TownStone.SANDS[(i + k) % 6], Vector3(mid.x, top - 0.36 - k * 0.42 if k < 7 else top - 0.12, mid.z) + out * 0.55, basis)
		if caps.size() > 60:
			CottageKit._join(self, caps)
			caps = []
	CottageKit._join(self, caps)
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	wall.material_override = Motifs.material("plaster", TownStone.CORE, TownStone.CORE.darkened(0.1))
	add_child(wall)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = wall.mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


func _skin(mi: MeshInstance3D, motif: String, base: Color, accent: String) -> MeshInstance3D:
	mi.material_override = Motifs.material(motif, base, Color(accent))
	return mi


func _build_ramps() -> void:
	# The main route climbs by TownCitadel's grand stairs.
	add_child(TownCitadel.new())


func _build_stall(pos: Vector3, kind: int) -> void:
	var to_plaza := (Town.PLAZA - pos).normalized()
	to_plaza.y = 0
	var stall := Node3D.new()
	stall.position = pos
	stall.rotation.y = atan2(-to_plaza.x, -to_plaza.z)  # local -Z faces the customers
	add_child(stall)
	TownStalls.stall(stall, kind)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.9, 0.8)
	shape.shape = box
	shape.position.y = 0.45
	body.add_child(shape)
	stall.add_child(body)


func _build_cafe_table(pos: Vector3) -> void:
	var it := Node3D.new()
	it.position = Vector3(pos.x, Town.TIER_Y[1], pos.z)
	add_child(it)
	TownStalls.table(it, int(absf(pos.x * 7.0 + pos.z * 3.0)))


func _build_flower_bed(pos: Vector3) -> void:
	var it := Node3D.new()
	it.position = Vector3(pos.x, Town.TIER_Y[0], pos.z)
	add_child(it)
	TownStalls.bed(it, int(absf(pos.x)))


## Low fences along the tier rims, with gaps where the stairs come up.
func _build_railings() -> void:
	for tier in [1, 2]:
		var y: float = Island.TOWN_TIERS[tier][2]
		var points := rim(tier, 2.0, 0.9)
		for i in points.size():
			var here: Array = points[i]
			var next: Array = points[(i + 1) % points.size()]
			if here[2] or next[2]:
				continue
			var a: Vector2 = here[0] - here[1] * 0.6
			var b: Vector2 = next[0] - next[1] * 0.6
			_railing(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))


func _railing(from: Vector3, to: Vector3, height := 1.05) -> void:
	var span := from.distance_to(to)
	if span < 0.5:
		return
	var rail := Node3D.new()
	rail.position = (from + to) * 0.5
	rail.rotation.y = atan2((to - from).x, (to - from).z)
	add_child(rail)
	var posts := maxi(2, int(span / 2.2) + 1)
	var iron := Color("5b5570")
	var parts := []
	var thin := []
	for i in posts:
		var z := -span / 2.0 + span * float(i) / float(posts - 1)
		parts.append([Palette.cyl_shape(0.035, 0.045, height, iron, Vector3.ZERO), Transform3D(Basis(), Vector3(0, height / 2.0, z))])
		parts.append([Palette.cyl_shape(0.065, 0.075, 0.10, iron, Vector3.ZERO), Transform3D(Basis(), Vector3(0, 0.05, z))])
		parts.append([TownStone.turned([[0.0, 0.0], [0.05, 0.02], [0.065, 0.06], [0.045, 0.11], [0.0, 0.15]], iron, 10), Transform3D(Basis(), Vector3(0, height - 0.01, z))])
	for h in [0.14, 0.95]:
		CottageKit._put(parts, Vector3(0.045, 0.04, span), iron, Vector3(0, h, 0))
	var bars := maxi(2, roundi(span / 0.18))
	for i in bars:
		CottageKit._put(thin, Vector3(0.018, 0.80, 0.018), iron, Vector3(0, 0.545, -span / 2.0 + (i + 0.5) * span / bars))
	CottageKit._join(rail, parts)
	CottageKit._join(rail, thin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_street_furniture() -> void:
	# Lamps: lane, plaza corners, main street, uptown.
	var lamps := [
		Vector3(-3.6, 0, -42), Vector3(3.6, 0, -42), Vector3(-3.6, 0, -56), Vector3(3.6, 0, -56),
		Vector3(-3.6, 0, -68), Vector3(3.6, 0, -68),
		Vector3(-6, 3, -118), Vector3(6, 3, -118), Vector3(-22, 3, -125), Vector3(22, 3, -126),
		Vector3(-25, 3, -143), Vector3(29.6, 3, -138), Vector3(-6.8, 3, -134), Vector3(19, 3, -128),
		Vector3(-7, 6, -147), Vector3(7, 6, -142), Vector3(-19, 6, -151), Vector3(19, 6, -152),
		Vector3(-30, 0, -108), Vector3(30, 0, -106), Vector3(-44, 0, -134), Vector3(44, 0, -130),
	]
	for p in lamps:
		_lamp(p)
	# Benches along Main Street, looking out over the plaza.
	for p in [Vector3(-7, 3, -110.5), Vector3(7, 3, -110.5)]:
		_bench(p, Vector3(0, 0, 1))
	# Planters at the plaza entrance and the stair heads.
	for p in [Vector3(-5, 0, -75), Vector3(5, 0, -75), Vector3(-5.5, 3, -114), Vector3(5.5, 3, -114)]:
		_planter(p)


## A wrought-iron street lamp: stepped base, collared post, a scrolled arm and a hanging lantern.
func _lamp(p: Vector3, toward := Vector3.ZERO) -> void:
	if toward == Vector3.ZERO:
		toward = Vector3(-signf(p.x) if p.x != 0.0 else 1.0, 0, 0)
	toward.y = 0.0
	var lamp := Node3D.new()
	lamp.position = p
	lamp.rotation.y = atan2(toward.x, toward.z)
	add_child(lamp)
	var iron := Color("3a3058")
	var brass := Color("c9a24e")
	lamp.add_child(Palette.cyl(0.17, 0.24, 0.22, iron, Vector3(0, 0.11, 0)))
	lamp.add_child(Palette.cyl(0.1, 0.15, 0.2, iron, Vector3(0, 0.32, 0)))
	lamp.add_child(Palette.cyl(0.045, 0.065, 3.1, iron, Vector3(0, 1.95, 0)))
	for y in [0.95, 2.6, 3.45]:
		lamp.add_child(Palette.cyl(0.085, 0.085, 0.07, brass, Vector3(0, y, 0)))
	lamp.add_child(_sphere(0.07, brass, Vector3(0, 3.58, 0)))
	lamp.add_child(Palette.box(Vector3(0.05, 0.05, 0.72), iron, Vector3(0, 3.3, 0.36)))
	var brace := Palette.box(Vector3(0.035, 0.035, 0.62), iron, Vector3(0, 3.02, 0.24))
	brace.rotation.x = 0.75
	lamp.add_child(brace)
	for i in 5:
		var a := PI * i / 4.0
		lamp.add_child(Palette.box(Vector3(0.03, 0.03, 0.06), iron, Vector3(0, 3.18 + sin(a) * 0.08, 0.48 + cos(a) * 0.08)))
	var hang := Vector3(0, 3.27, 0.66)
	lamp.add_child(Palette.cyl(0.012, 0.012, 0.1, iron, hang + Vector3(0, -0.03, 0)))
	var cap := MeshInstance3D.new()
	var roof := CylinderMesh.new()
	roof.top_radius = 0.03
	roof.bottom_radius = 0.24
	roof.height = 0.16
	roof.radial_segments = 4
	roof.rings = 1
	roof.material = Palette.toon(iron)
	cap.mesh = roof
	cap.position = hang + Vector3(0, -0.15, 0)
	cap.rotation.y = PI / 4.0
	lamp.add_child(cap)
	lamp.add_child(_sphere(0.04, brass, hang + Vector3(0, -0.05, 0)))
	var glass := hang + Vector3(0, -0.42, 0)
	lamp.add_child(Palette.box(Vector3(0.24, 0.34, 0.24), Color("fff0b3"), glass, true))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		lamp.add_child(Palette.box(Vector3(0.03, 0.38, 0.03), iron, glass + Vector3(c.x * 0.13, 0, c.y * 0.13)))
	lamp.add_child(Palette.box(Vector3(0.3, 0.04, 0.3), iron, glass + Vector3(0, -0.19, 0)))
	lamp.add_child(Palette.cyl(0.02, 0.06, 0.08, iron, glass + Vector3(0, -0.25, 0)))
	var light := OmniLight3D.new()
	light.position = glass
	light.light_color = Color("ffd59a")
	light.omni_range = 9.5
	light.light_energy = 1.7
	light.set_meta("energy", 1.7)
	light.set_meta("flicker", false)
	light.set_meta("street", true)
	light.add_to_group("decor_light")
	lamp.add_child(light)


func _bench(p: Vector3, facing: Vector3) -> void:
	_prop("bench", p, atan2(facing.x, facing.z))


## A Decor model as fixed town scenery: solid, lit if it has a light, but not pick-up-able.
func _prop(type: String, p: Vector3, yaw: float, solid := true, home := "") -> Node3D:
	var node := DecorView.build_item(type)
	node.position = p
	node.rotation.y = yaw
	add_child(node)
	var item: Dictionary = Decor.ITEMS[type]
	if solid and item.mount == "floor":
		var body := StaticBody3D.new()
		if home != "" and item.get("use", "") == "sit":
			body.set_meta("seat", [Vector3.ZERO, 0.0, item.seat])
		else:
			body.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = item.size
		shape.shape = box
		shape.position.y = item.size.y / 2.0
		body.add_child(shape)
		node.add_child(body)
	return node


## Bunting and fairy lights strung between posts, sagging in the middle.
func _string(a: Vector3, b: Vector3, sag: float, lights: bool, onto: Node3D = self) -> void:
	var n := int(a.distance_to(b) / (0.9 if lights else 0.55))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("8dd8ff"), Color("c9b6ff"), Color("9fd88a")]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := (b - a).normalized()
	var points: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		points.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for i in n:
		var p0 := points[i]
		var p1 := points[i + 1]
		var cord := Palette.cyl(0.012, 0.012, p0.distance_to(p1), Color("5a3d5c"), (p0 + p1) / 2.0)
		cord.look_at_from_position((p0 + p1) / 2.0, p1, Vector3.UP if absf((p1 - p0).normalized().y) < 0.99 else Vector3.RIGHT)
		cord.rotate_object_local(Vector3.RIGHT, PI / 2)
		onto.add_child(cord)
		if lights:
			onto.add_child(_sphere(0.07, colors[i % colors.size()].lightened(0.3), p0 - Vector3(0, 0.08, 0), true))
		else:
			st.set_color(colors[i % colors.size()])
			var mid := (p0 + p1) / 2.0 - Vector3(0, 0.38, 0)
			for v in [p0 + along * 0.03, mid, p1 - along * 0.03, p0 + along * 0.03, p1 - along * 0.03, mid]:
				st.set_normal(along.cross(Vector3.UP).normalized())
				st.add_vertex(v)
	if not lights:
		var flags := MeshInstance3D.new()
		flags.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		flags.material_override = mat
		onto.add_child(flags)


func _merge_static() -> void:
	var to_local := global_transform.affine_inverse()
	var solid := Solid.new()
	var groups := {}  # Vector3i cell + material + shadow -> [material, shadow, [[mesh, surface, xform]]]
	var stones := {}  # Vector3i cell -> the same: these know what to leave out far away
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or _moving(mi):
			continue
		var xform := to_local * mi.global_transform
		var cell := Vector3i((xform.origin / MERGE_CELL).floor())
		var shadow := mi.cast_shadow
		if shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and (mi.mesh.get_aabb().size * xform.basis.get_scale()).length() < 0.9:
			shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF       # too small for anybody to miss its shadow
		var skin := mi.has_meta("stones")
		var keep := false
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat is ShaderMaterial and mat.get_shader_parameter("mode") == 1:
				keep = true
		if keep:
			continue
		if not _in_piece(mi) and not mi.get_parent().has_meta("trodden"):    # steps have a slope over them
			solid.add(mi.mesh, xform, Solid.ground)
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			var into := stones if skin else groups
			var key := [cell, mat, shadow]
			if not into.has(key):
				into[key] = [mat, shadow, []]
			into[key][2].append([mi.mesh, s, xform])
		mi.mesh = null
		if mi.get_child_count() == 0 and mi.get_script() == null:
			mi.queue_free()
	solid.put(self)
	var skins := []
	if TownStone.quick:
		skins = _kept[2]
	for g: Array in stones.values():
		var mesh := ArrayMesh.new()
		Palette.breathe()
		TownStone.far_lod(mesh, g[2], null)
		skins.append([mesh, g[1]])
	for one: Array in skins:
		_add_merged(one[0], one[1]).material_override = Palette.craft()
	if TownStone.quick and _kept[0] == groups.size():
		var used := groups.values()
		for one: Array in _kept[1]:
			for k in one[2].size():
				one[0].surface_set_material(k, used[one[2][k]][0] if one[2][k] >= 0 else Palette.vertex_paint())
			_add_merged(one[0], one[1])
		return
	var from := {}    # [cell, shadow] -> which group each surface came from, -1 for the shared paint
	var count := -1
	var meshes := {}  # [cell, shadow] -> ArrayMesh
	var plain := {}   # [cell, shadow] -> [[arrays, color]]: flat paints share one vertex-coloured surface
	for key in groups:
		count += 1
		var g: Array = groups[key]
		Palette.breathe()
		var slot := [key[0], g[1]]
		var st := SurfaceTool.new()
		for part in g[2]:
			st.append_from(Near.ready(part[0]), part[1], part[2])
		if Palette.is_plain(g[0]):
			if not plain.has(slot):
				plain[slot] = []
			plain[slot].append([st.commit_to_arrays(), g[0].albedo_color])
			continue
		if not meshes.has(slot):
			meshes[slot] = ArrayMesh.new()
		st.commit(meshes[slot])
		from.get_or_add(slot, []).append(count)
		meshes[slot].surface_set_material(meshes[slot].get_surface_count() - 1, g[0])
	for slot in plain:
		if not meshes.has(slot):
			meshes[slot] = ArrayMesh.new()
		Palette.add_plain_surface(meshes[slot], plain[slot])
		from.get_or_add(slot, []).append(-1)
	var out := []
	for slot in meshes:
		var mesh: ArrayMesh = Palette.with_plain_edges(meshes[slot])
		_add_merged(mesh, slot[1])
		var bare: ArrayMesh = mesh.duplicate()
		for s in bare.get_surface_count():
			bare.surface_set_material(s, null)
		out.append([bare, slot[1], from[slot]])
	Baked.keep_town([groups.size(), out, skins])


func _add_merged(mesh: ArrayMesh, shadow: int) -> MeshInstance3D:
	var merged := MeshInstance3D.new()
	merged.mesh = mesh
	merged.cast_shadow = shadow
	merged.layers = 1 | ShopInteriors.LAMPLIT
	add_child(merged)
	return merged


## Walls and floors are solid already, but for their doors.
func _in_piece(node: Node) -> bool:
	while node != self:
		if node.has_meta("piece"):
			return true
		node = node.get_parent()
	return false


## Anything that walks or swings keeps its own meshes.
func _moving(node: Node) -> bool:
	var n := node.get_parent()
	while n != null and n != self:
		if n is CharacterBody3D or n.name.begins_with("Hinge") or n.has_meta("y"):
			return true
		n = n.get_parent()
	return false


func _build_crowd() -> void:
	var tiers: Array = [[], [], []]
	var f := Town.PLAZA
	var blocked: Array[Vector3] = [f + Vector3(-10.5, 0, 10.5), f + Vector3(10.5, 0, -10.5)]
	blocked.append_array(Town.STALLS)
	for ring in [[5.0, 8], [10.5, 12]]:
		for i in ring[1]:
			var a: float = TAU * i / ring[1] + ring[0]
			var p: Vector3 = f + Vector3(cos(a), 0, sin(a)) * ring[0]
			if blocked.all(func(q: Vector3) -> bool: return q.distance_to(p) > 2.6):
				tiers[0].append([p, Vector3(-cos(a + 1.2), 0, -sin(a + 1.2)), "talk" if i % 3 == 0 else "idle"])
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var p := f + Vector3(cos(a), 0, sin(a)) * 6.6
		var facing := (f - p).normalized()
		_bench(p, facing)
		tiers[0].append([p + facing * 0.12 + facing.cross(Vector3.UP) * 0.38, facing, "sit", "fountain_fixed"])   # nobody sits by a dry one
	for p: Vector3 in Town.STALLS:
		var to_plaza := (Town.PLAZA - p)
		to_plaza.y = 0
		var front := p + to_plaza.normalized() * 1.3
		tiers[0].append([front, -to_plaza.normalized(), "idle"])
	for z in [-68.0, -54.0]:
		tiers[0].append([Vector3(1.2, 0, z), Vector3(0, 0, -1), "idle"])
	for p: Vector3 in [Vector3(-40, 0, -122), Vector3(34, 0, -104), Vector3(-34, 0, -88), Vector3(32, 0, -94)]:
		tiers[0].append([p, Vector3(0, 0, 1), "idle"])
	for x in range(-16, 17, 8):
		for z in [-121.5, -125.5]:
			tiers[1].append([Vector3(x + 1.5 * (int(z) % 2), 3, z), Vector3(1 if x < 0 else -1, 0, 0.3), "talk" if (x + int(z)) % 3 == 0 else "idle"])
	for p: Vector3 in [Vector3(-26, 3, -130), Vector3(26, 3, -132), Vector3(-30, 3, -150), Vector3(30, 3, -142)]:
		tiers[1].append([p, Vector3(0, 0, 1), "idle"])
	for p: Vector3 in [Vector3(-4, 6, -148), Vector3(4, 6, -148.5), Vector3(-10, 6, -150), Vector3(-18, 6, -155), Vector3(18, 6, -156), Vector3(9, 6, -156)]:
		tiers[2].append([p, Vector3(0, 0, 1), "idle"])
	tiers[1].append([Vector3(-7, 3, -110.38), Vector3(0, 0, 1), "sit"])
	tiers[1].append([Vector3(7, 3, -110.38), Vector3(0, 0, 1), "sit"])
	for id in Town.BUILDINGS:
		var b: Dictionary = Town.BUILDINGS[id]
		if b.name == "" and (b.size != Vector2i(2, 2) or b.get("round", false)):
			continue
		var d: Array = Town.door(id)
		tiers[Town.building_tier(id)].append([d[0] + d[1] * 1.6, -d[1], "idle"])
	var seed_value := 1
	for tier in 3:
		for i in CROWD[tier]:
			var folk := TOWNSFOLK.new()
			folk.spots = tiers[tier]
			folk.seed_value = seed_value * 7919
			folk.night_owl = seed_value % 5 == 0
			seed_value += 1
			var start: Array = tiers[tier][(i * 5) % tiers[tier].size()]
			folk.position = start[0] + Vector3(0.6, 0, 0.4)
			add_child(folk)


func _build_plaza_strings() -> void:
	var f := Town.PLAZA
	var c: Array[Vector3] = []
	for p in _poles:
		c.append(p + Vector3(0, 3.05, 0))
	plaza_strings = Node3D.new()
	add_child(plaza_strings)
	for i in 4:
		_string(c[i], c[(i + 1) % 4], 0.45, i % 2 == 1, plaza_strings)        # its flags hang clear of her hat
	Solid.wrap(plaza_strings)


## Lights over Main Street, from eave to eave.
func _build_street_strings() -> void:
	_string(Vector3(-12, 8.6, -121), Vector3(-8, 8.6, -128), 0.6, true)
	_string(Vector3(12, 7.4, -121), Vector3(8, 8.6, -128), 0.6, false)
	_string(Vector3(-12, 8.6, -119), Vector3(12, 7.4, -119), 1.0, true)


func _build_market_clutter() -> void:
	var kinds := ["barrel", "crate", "sack", "crate", "barrel", "sack", "crate"]
	for i in Town.STALLS.size():
		var p: Vector3 = Town.STALLS[i]
		var to_plaza := (Town.PLAZA - p)
		to_plaza.y = 0
		var yaw := atan2(-to_plaza.x, -to_plaza.z)
		var basis := Basis(Vector3.UP, yaw)
		_prop(kinds[i], p + basis * Vector3(1.45, 0, 0.3), yaw + 0.3)
		_prop(kinds[i + 1], p + basis * Vector3(-1.45, 0, 0.5), yaw - 0.4)
		_prop("crate", p + basis * Vector3(1.35, 0.66, 0.35), yaw + 0.1, false)
	_prop("market_cart", Town.PLAZA + Vector3(13, 0, -1), PI * 0.55)
	_prop("market_cart", Town.PLAZA + Vector3(-12, 0, -6), PI * 1.3)
	for p in [Vector3(-3.9, 0, -74.2), Vector3(3.9, 0, -74.2)]:
		_prop("barrel", p, 0.5)
		_prop("plant", p + Vector3(0, 0.77, 0), 0.0, false)


func _dress_building(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	if b.get("round", false):
		if id == TownObservatory.ID:
			TownObservatory.furnish(_keep.bind(id))
		else:
			TownGate.furnish(id, _keep.bind(id))
		return
	var d: Array = Town.door(id)
	var door: Vector3 = d[0]
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var yaw := atan2(out.x, out.z)
	var centre := Town.center(id)
	var along := (door - centre).dot(side)
	var half_w: float = (b.size.x if out.z != 0 else b.size.y) * Town.TILE / 2.0
	_prop("wall_lamp", door + side * 1.35 + out * 0.105 + Vector3(0, 2.05, 0), yaw)
	_prop("vase" if b.name == "" else "plant", door + out * 0.45 - side * 1.3, yaw)
	_prop("plant", door + out * 0.45 + side * 1.3, yaw)
	if b.name != "":
		_prop("barrel" if id == "cafe" else "crate", door + out * 0.6 - side * (half_w - 0.9 - along), yaw + 0.4)
		if id == "guild":
			_prop("moon_ornament", door + out * 0.105 + Vector3(0, 6.6, 0), yaw)
		return
	if b.size == Vector2i.ONE:
		return
	# Houses: a picket-fenced front yard with a gate at the door, a mailbox and a garden lamp.
	var depth := 3.6
	var base := door - side * along
	for k in [-3.0, -1.0, 1.0, 3.0]:
		if absf(k - along) < 1.2:
			continue
		_yard("fence", base + out * depth + side * k, yaw)
	for e in [-half_w, half_w]:
		for k in [0.95, 2.6]:
			_yard("fence", base + side * e + out * k, yaw + PI / 2)
	_yard("mailbox", door + out * (depth + 0.4) + side * 1.25, yaw)
	_yard("garden_lamp", base + out * (depth - 0.4) + side * (-half_w + 0.4 if along > 0 else half_w - 0.4), yaw)
	_yard("bench", base + out * 1.6 + side * (-half_w + 1.4 if along > 0 else half_w - 1.4), yaw + PI / 2 * (1 if along > 0 else -1))


## Something in a front yard, unless it would stand in the way of a flight of stairs.
func _yard(type: String, p: Vector3, yaw: float) -> void:
	for i in Island.STAIRS.size():
		var s := Island.stair(i)
		var way := Vector2(s[1].x - s[0].x, s[1].z - s[0].z)
		var from := Vector2(p.x - s[0].x, p.z - s[0].z)
		var along := from.dot(way.normalized())
		if along > -4.0 and along < way.length() + 4.0 and absf(from.cross(way.normalized())) < s[2] / 2.0 + 1.3:
			return
	_prop(type, p, yaw)


func _planter(p: Vector3) -> void:
	add_child(Palette.cyl(0.55, 0.45, 0.6, Color("b5654f"), p + Vector3(0, 0.3, 0)))
	add_child(Palette.cyl(0.48, 0.48, 0.05, Color("6b4f3f"), p + Vector3(0, 0.6, 0)))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff")]
	for i in 5:
		var a := TAU * i / 5.0
		var fpos := p + Vector3(cos(a) * 0.3, 0.75, sin(a) * 0.3)
		add_child(Palette.cyl(0.015, 0.015, 0.3, Color("7fcf6a"), fpos - Vector3(0, 0.15, 0)))
		add_child(_sphere(0.1, colors[i % colors.size()], fpos))


func _build_request_board() -> void:
	var d: Array = Town.door("guild")
	var pos: Vector3 = d[0] + d[1] * 2.2 - d[1].cross(Vector3.UP) * 3.6   # beside the door, not in front of it
	pos.y = Town.building_y("guild")
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = atan2(d[1].x, d[1].z)  # panel faces away from the guild door
	add_child(board)
	TownStalls.board(board)
	var label := Label3D.new()
	label.text = "Requests"
	label.position = Vector3(0, 2.15, 0.102)
	label.pixel_size = 0.003
	label.font_size = 48
	label.outline_size = 0
	label.modulate = Color("f3e4c4")
	board.add_child(label)
	var body := StaticBody3D.new()
	body.set_meta("board", true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.3, 0.45)
	shape.shape = box
	shape.position.y = 1.2
	body.add_child(shape)
	board.add_child(body)


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var trees: Array[Transform3D] = []
	var planted := 0
	while planted < 32:
		var a := rng.randf() * TAU
		var r := rng.randf_range(34.0, 72.0)
		var p := Town.PLAZA + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < 5.0 and p.z > Town.PLAZA.z - 8.0:
			continue  # keep the main lane clear
		if Island.tier_distance(0, p.x, p.z) < 4.0 or Vector2(p.x, p.z).distance_to(Island.PEAK_SITES.camp[0]) < 15.0 or Countryside.taken(Vector2(p.x, p.z), 2.0):
			continue
		p.y = Island.height(p.x, p.z)
		if p.y < Island.SEA_LEVEL + 0.5:
			continue
		var s := rng.randf_range(0.64, 0.92)
		planted += 1
		if Vector2(p.x, p.z).distance_to(Vector2(Stall.SPOTS[0].x, Stall.SPOTS[0].z)) < 4.5 or WeaversLane.keeps(Vector2(p.x, p.z)):
			continue
		if rng.randf() < 0.4:
			_sakura(p, 50 + planted, s * 1.5)
			continue
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * s), p))
	FOREST.plant(self, trees)


func _sphere(r: float, color: Color, pos: Vector3, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16 if r > 0.2 else 10
	sm.rings = 8 if r > 0.2 else 5
	sm.material = Palette.toon(color, 1.0, glow)
	mi.mesh = sm
	mi.position = pos
	return mi
