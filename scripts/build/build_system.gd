extends Node3D
## Building: aim from screen center with a physics ray, ghost preview, place/dismantle/rotate,
## a 9-slot hotbar, costs paid from the bag (free in Creative), and hand-gathering from source nodes.
## Tools are machine ids (Factory.MACHINES, on the 2 m factory grid) or house piece ids
## (Structures.PIECES, snapped to 4 m tiles). Hold the build button and drag to place rows of
## house pieces; T switches their material.

signal seat_requested(seat: Array)
signal tool_changed(tool: String)
signal talk_requested(npc: Node3D)
signal caravan_requested
signal festival_requested(kind: String)
signal story_requested(object: String)
signal board_requested
signal recipe_requested(cell: Vector2i)
signal storage_requested(cell: Vector2i)
signal travel_requested(cell: Vector2i)
## E on a chair or bed: sit down or sleep.
signal use_requested(id: int)
## The witch casts a spell at `point`: building, dismantling and gathering are crafted by magic;
## `attack` is a bare-handed cast with no tool out.
signal cast(point: Vector3, attack: bool)
signal gathered(id: String)

const REACH := 35.0
const GATHER_REACH := 6.0
const HOTBAR_SIZE := 9
const MESSAGE_TIME := 2.5
const AIM_MASK := 1 | 2 | 4  # 2: walk-through things the ray should still hit (ribbons); 4: townsfolk
## How far above its storey line each deck piece's top sits.
const DECK_TOP := {"foundation_thin": 0.03, "foundation": 0.03, "foundation_thick": 0.03, "floor": 0.0, "roof_flat": 0.24}
const DEFAULT_HOTBAR := ["gatherer", "ribbon", "ribbon_splitter", "cauldron", "alchemy_table", "chest", "foundation", "wall", "roof_auto"]

var camera: Camera3D
var player: CollisionObject3D
var tool := ""
var dir := 0
var material := "timber"
var aimed_cell := Vector2i.ZERO
var aimed_slot := ""     # slot the current house piece would fill
var secrets: SecretSites
var aimed_seat: Array = []   # [foot, yaw, hips] of a shop chair
var aimed_object := ""   # what the ray hit: "piece|<key>", "cell|x|y", "npc|<id>", or ""
var aimed_npc: Node3D
var aim_point := Vector3.ZERO  # where the crosshair ray ends, hit or not
var has_aim := false
var hotbar: Array[String] = []
var menu_open := false
var message := ""
var hint := ""  # what the keys do on the aimed thing, shown under the crosshair

var _message_timer := 0.0
var _drag_from := ""
var _ghost: Node3D
var _ghost_ok: Material
var _ghost_bad: Material
## Furniture placement: where the ghost sits, its turn, and a fine grid drawn round the cursor.
var decor_yaw := 0.0
var _decor := {}
var _carry_paint := ""
var _grid: MeshInstance3D


func _ready() -> void:
	_ghost_ok = Palette.toon(Color("7dffb2"), 0.45)
	_ghost_bad = Palette.toon(Color("ff6b6b"), 0.45)
	hotbar.assign(DEFAULT_HOTBAR)
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 9:
		var o := -1.0 + i * Decor.GRID
		for v in [Vector3(o, 0, -1), Vector3(o, 0, 1), Vector3(-1, 0, o), Vector3(1, 0, o)]:
			lines.surface_add_vertex(v)
	lines.surface_end()
	var grid_mat := StandardMaterial3D.new()
	grid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grid_mat.albedo_color = Color(1, 1, 1, 0.5)
	_grid = MeshInstance3D.new()
	_grid.mesh = lines
	_grid.material_override = grid_mat
	_grid.visible = false
	add_child(_grid)


static func is_piece(id: String) -> bool:
	return Structures.PIECES.has(id)


static func is_decor(id: String) -> bool:
	return Decor.ITEMS.has(id)


## The paint brush: not a building, a tool that colours pieces and machines.
const PAINT := "paint"
## Design-study palette: lilac, pink, mint, cream, gold, plus deeper and softer partners.
const PAINTS := [
	["Lilac", "b8a3e3"], ["Pink", "f4b6cf"], ["Mint", "b9e4d0"], ["Cream", "fff4e0"],
	["Gold", "ffd56b"], ["Plum", "6c4d87"], ["Rose", "d9708f"], ["Sage", "8fb98a"],
	["Sky", "9ccfee"], ["Peach", "f6c09a"], ["Slate", "8f88a6"], ["Snow", "ffffff"],
]

signal paint_panel_requested
## Current brush: a colour plus how much each painted piece may drift from it (0..1), so a
## room of planks or tiles never looks flat, and optionally a motif drawn in an accent colour.
## Saved on pieces as "rrggbb", "rrggbb:variance" or "rrggbb:variance:motif:accent".
var paint_color := Color("b8a3e3")
var paint_variance := 0.0
var paint_motif := ""
var paint_accent := Color("fff4e0")
var recent_paints: Array[String] = []
## Which face of a wall the brush is on: the back face (local −Z) can carry its own paint.
var aimed_back := false
## Paint the wainscot (below the chair rail) instead of the whole face.
var paint_low := false


func paint_value() -> String:
	var hex := paint_color.to_html(false)
	if paint_motif != "":
		return "%s:%.2f:%s:%s" % [hex, paint_variance, paint_motif, paint_accent.to_html(false)]
	return hex if paint_variance <= 0.0 else "%s:%.2f" % [hex, paint_variance]


func set_paint(value: String) -> void:
	var parts := value.split(":")
	paint_color = Color(parts[0])
	if parts.size() > 1:
		paint_variance = parts[1].to_float()
	if parts.size() > 3:
		paint_motif = parts[2]
		paint_accent = Color(parts[3])


func paint_name() -> String:
	var name := "#" + paint_color.to_html(false)
	for p in PAINTS:
		if p[1] == paint_color.to_html(false):
			name = p[0]
	if paint_motif != "":
		name += " " + Motifs.display_name(paint_motif)
	return name


static func is_tool(id: String) -> bool:
	return id == PAINT or Factory.MACHINES.has(id) or Structures.PIECES.has(id) or Decor.ITEMS.has(id)


func name_of(id: String) -> String:
	if id == PAINT:
		return "Paint Brush"
	if is_decor(id):
		return Decor.ITEMS[id].name
	return Structures.PIECES[id].name if is_piece(id) else Factory.MACHINES[id].name


func cost_of(id: String) -> Dictionary:
	# Build/customization is free; only factory/craft machines require resources.
	if is_piece(id) or is_decor(id) or id == PAINT:
		return {}
	return Factory.MACHINES[id].cost


func requires_cost(id: String) -> bool:
	return not is_piece(id) and not is_decor(id)


func set_tool(t: String) -> void:
	tool = t
	_drag_from = ""
	_remake_ghost()
	tool_changed.emit(t)


func _remake_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if tool == "" or tool == PAINT:
		return
	if is_decor(tool):
		_ghost = DecorView.build_item(tool)
	else:
		_ghost = StructureView.build_piece(tool, material) if is_piece(tool) else FactoryView.build_machine_mesh(tool)
	add_child(_ghost)


func say(text: String) -> void:
	message = text
	_message_timer = MESSAGE_TIME


func _unhandled_input(event: InputEvent) -> void:
	if menu_open:
		return
	for i in HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			set_tool(hotbar[i])
	if event.is_action_pressed("tool_none"):
		set_tool("")
	elif event.is_action_pressed("rotate_build") and is_decor(tool):
		decor_yaw = fposmod(decor_yaw + deg_to_rad(15.0 if Input.is_key_pressed(KEY_SHIFT) else 90.0), TAU)
	elif event.is_action_pressed("rotate_build"):
		dir = (dir + 1) % 4
	elif event.is_action_pressed("paint_tool"):
		set_tool("" if tool == PAINT else PAINT)
	elif event.is_action_pressed("cycle_material") and tool == PAINT:
		paint_panel_requested.emit()
	elif event.is_action_pressed("cycle_material"):
		var names := Structures.MATERIALS.keys()
		material = names[(names.find(material) + 1) % names.size()]
		say("Material: %s" % Structures.MATERIALS[material].name)
		_remake_ghost()
		tool_changed.emit(tool)
	elif event.is_action_pressed("place") and tool == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cast.emit(aim_point, true)
	elif event.is_action_released("place") and _drag_from != "":
		_build_pieces(Structures.keys_between(_drag_from, aimed_slot if has_aim else _drag_from))
		_drag_from = ""
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_aim:
		if tool == PAINT and (event.is_action_pressed("place") or event.is_action_pressed("remove")):
			_paint_aimed("" if event.is_action_pressed("remove") else paint_value())
		elif event.is_action_pressed("place") and is_decor(tool):
			_place_decor()
		elif event.is_action_pressed("place") and tool != "":
			if is_piece(tool):
				_drag_from = aimed_slot
			else:
				_try_build_machine()
		elif event.is_action_pressed("remove"):
			_dismantle_aimed()
		elif event.is_action_pressed("interact"):
			_interact()


## Machines need an authored flat build surface (meadow/lane/town tiers).
## Foundations, blocks and other pieces go anywhere, hills included.
static func needs_flat(id: String) -> bool:
	return Factory.MACHINES.has(id)


static func is_flat(p: Vector3) -> bool:
	var h := Island.height(p.x, p.z)
	for clearing: Array in [Island.PEAK_SITES.elder, Island.PEAK_SITES.gate]:
		if Vector2(p.x, p.z).distance_to(clearing[0]) < clearing[1]:
			return true
	var surface := Island.surface_height(p.x, p.z)
	if not is_inf(surface):
		return absf(h - surface) < 0.35 and absf(Island.height(p.x + 0.8, p.z) - h) < 0.35 and absf(Island.height(p.x, p.z + 0.8) - h) < 0.35
	return absf(h) < 0.25


## What a machine in `cell` would stand on: a foundation, floor or flat roof near the aimed
## height, else flat ground. {"h", "ground"}, or {} when there's nothing to stand on.
func _support(cell: Vector2i) -> Dictionary:
	var c := Factory.cell_to_world(cell)
	var tx := floori(c.x / Structures.TILE)
	var tz := floori(c.z / Structures.TILE)
	var level := roundi(aim_point.y / Structures.STOREY)
	for l in [level, level - 1, level + 1]:
		var piece: Dictionary = Structures.pieces.get("tile|%d|%d|%d" % [tx, l, tz], {})
		var top: float = float(l) * Structures.STOREY + float(DECK_TOP.get(piece.get("type", ""), NAN))
		if not is_nan(top) and absf(top - aim_point.y) < 0.8:
			return {"h": top, "ground": false}
	var sky := SkyIslands.top(c.x, c.z)
	if not is_nan(sky) and absf(sky - aim_point.y) < 3.0:
		return {"h": sky, "ground": true}
	if is_flat(c) or Factory.source_nodes.has(cell):
		return {"h": Island.height(c.x, c.z), "ground": true}
	return {}


func _try_build_machine() -> void:
	var support := _support(aimed_cell)
	if support.is_empty():
		say("Machines need flat ground or a foundation")
		return
	if not Factory.can_place(tool, aimed_cell, support.ground):
		return
	if _say_missing(cost_of(tool)):
		return
	if Factory.build(tool, aimed_cell, dir, support.h, support.ground):
		cast.emit(aim_point, false)


func _build_pieces(keys: Array[String]) -> void:
	var built := 0
	for key in keys:
		if not Structures.can_place(tool, key):
			continue
		if needs_flat(tool) and not is_flat(Structures.piece_transform(key, 0).origin):
			say("Foundations need flat ground")
			continue
		# Build/customization is free by design.
		if Structures.place(tool, material, key, dir):
			built += 1
	if built > 0:
		cast.emit(aim_point, false)
	if built > 1:
		say("Built %d %s" % [built, name_of(tool)])


## Shows what's short and returns true if `cost` can't be paid.
func _say_missing(cost: Dictionary) -> bool:
	var missing := Factory.missing(cost)
	if missing.is_empty():
		return false
	var parts := []
	for id in missing:
		parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
	say("Need %s more" % ", ".join(parts))
	return true


func _place_decor() -> void:
	if _decor.is_empty() or _decor.problem != "":
		return
	Decor.place(tool, _decor.pos, _decor.yaw, _decor.parent, _carry_paint)
	_carry_paint = ""
	cast.emit(aim_point, false)


## Where a furniture item would go for this ray hit: snapped to the fine grid, turned to face out
## of walls, tied to the table or shelf it sits on, or why it can't go there.
func _decor_spot(hit: Dictionary) -> Dictionary:
	var def: Dictionary = Decor.ITEMS[tool]
	var n: Vector3 = hit.normal
	var p: Vector3 = hit.position
	var on_id: int = hit.collider.get_meta("decor_id", -1)
	var spot := {"pos": p, "yaw": decor_yaw, "parent": -1, "problem": "", "normal": n}
	match def.mount:
		"floor":
			if n.y < 0.7:
				spot.problem = "Furniture stands on floors, tables and shelves"
			elif on_id >= 0 and not Decor.ITEMS[Decor.items[on_id].type].get("floorlike", false):
				if not Decor.ITEMS[Decor.items[on_id].type].get("top", false):
					spot.problem = "Nothing can sit on that"
				elif not def.get("small", false):
					spot.problem = "Only small things fit on top"
				else:
					spot.parent = on_id
			var g := Decor.STACK_GRID if spot.parent >= 0 else Decor.GRID
			spot.pos = Vector3(snappedf(p.x, g), p.y, snappedf(p.z, g))
		"wall":
			var out := Vector3(n.x, 0, n.z).normalized()
			if absf(n.y) > 0.3 or not hit.collider.has_meta("piece_key"):
				spot.problem = "Hang this on a wall"
			spot.yaw = atan2(out.x, out.z)
			if absf(out.x) > absf(out.z):
				spot.pos = Vector3(p.x, snappedf(p.y, Decor.GRID), snappedf(p.z, Decor.GRID))
			else:
				spot.pos = Vector3(snappedf(p.x, Decor.GRID), snappedf(p.y, Decor.GRID), p.z)
			spot.pos += out * 0.005
		"ceiling":
			if n.y > -0.7:
				spot.problem = "Hang this from a ceiling"
			spot.pos = Vector3(snappedf(p.x, Decor.GRID), p.y, snappedf(p.z, Decor.GRID))
	return spot


func _paint_aimed(color: String) -> void:
	var done := false
	if aimed_object.begins_with("decor|"):
		done = Decor.paint(aimed_object.trim_prefix("decor|").to_int(), color)
	elif aimed_object.begins_with("piece|"):
		done = Structures.paint(aimed_object.trim_prefix("piece|"), color, aimed_back, paint_low)
	elif Factory.machines.has(aimed_cell):
		done = Factory.paint(aimed_cell, color)
	if done:
		cast.emit(aim_point, false)
		if color != "":
			recent_paints.erase(color)
			recent_paints.push_front(color)
			recent_paints.resize(mini(recent_paints.size(), 8))


func _dismantle_aimed() -> void:
	var done: bool
	if aimed_object.begins_with("decor|"):
		done = Decor.remove(aimed_object.trim_prefix("decor|").to_int())
	elif aimed_object.begins_with("piece|"):
		# Build pieces are free; no refund.
		var key := aimed_object.trim_prefix("piece|")
		if _carries_machine(key):
			say("Move the machines off it first")
			return
		done = Structures.remove(key)
	else:
		done = Factory.dismantle(aimed_cell)
	if done:
		cast.emit(aim_point, false)


func _carries_machine(key: String) -> bool:
	var s := key.split("|")
	if s[0] != "tile" or not DECK_TOP.has(Structures.pieces.get(key, {}).get("type", "")):
		return false
	var top: float = s[2].to_int() * Structures.STOREY + DECK_TOP[Structures.pieces[key].type]
	for i in 4:
		var cell := Vector2i(s[1].to_int() * 2 + i % 2, s[3].to_int() * 2 + i / 2)
		if Factory.machines.has(cell) and absf(Factory.height_of(cell) - top) < 0.1:
			return true
	return false


## The potion there is most of in the bag, for a Giving Bowl, or "".
func _most_potions(cell: Vector2i) -> String:
	var most := ""
	for id: String in Factory.totals:
		if Factory.ITEMS[id].kind == Factory.MACHINES[Factory.machines[cell].type].gives and int(Factory.totals[id]) > int(Factory.totals.get(most, 0)):
			most = id
	return most


func _interact() -> void:
	if aimed_object.begins_with("npc|"):
		if player == null or aimed_npc.global_position.distance_to(player.global_position) <= GATHER_REACH:
			talk_requested.emit(aimed_npc)
		return
	if aimed_object == "board|":
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 2.0:
			board_requested.emit()
		return
	if aimed_object.begins_with("story|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.0:
			story_requested.emit(aimed_object.trim_prefix("story|"))
		return
	if aimed_object.begins_with("festival|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.0:
			festival_requested.emit(aimed_object.trim_prefix("festival|"))
		return
	if aimed_object.begins_with("secret|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			secrets.use(aimed_object.trim_prefix("secret|"))
		return
	if aimed_object == "seat|":
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			seat_requested.emit(aimed_seat)
		return
	if aimed_object == "caravan|":
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.0:
			caravan_requested.emit()
		return
	if aimed_object.begins_with("decor|"):
		var id := aimed_object.trim_prefix("decor|").to_int()
		if Decor.ITEMS[Decor.items[id].type].has("use") and not Input.is_key_pressed(KEY_SHIFT):
			if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
				use_requested.emit(id)
			return
		if not Decor.children_of(id).is_empty():
			say("Take the things off it first")
			return
		var it: Dictionary = Decor.items[id]
		Decor.remove(id)
		set_tool(it.type)
		decor_yaw = it.yaw
		_carry_paint = it.paint
		say("Moving %s: place it anywhere" % name_of(it.type))
		cast.emit(aim_point, false)
		return
	if aimed_object.begins_with("piece|"):
		Structures.toggle_door(aimed_object.trim_prefix("piece|"))
		return
	var spot := Factory.cell_to_world(aimed_cell)
	if aimed_object.begins_with("cell|") and Factory.machines.has(aimed_cell):
		var type: String = Factory.machines[aimed_cell].type
		if player != null and aim_point.distance_to(player.global_position) > GATHER_REACH:
			return
		if Factory.MACHINES[type].has("teleport"):
			travel_requested.emit(aimed_cell)
		elif Factory.MACHINES[type].has("gives"):
			var potion := _most_potions(aimed_cell)
			if potion == "":
				say("You have no potions with you")
			else:
				say("You pour in %d %s" % [Factory.give(aimed_cell, potion, 10), Factory.ITEMS[potion].name])
				cast.emit(aim_point, false)
		elif Factory.MACHINES[type].has("capacity") and Input.is_key_pressed(KEY_SHIFT):
			var n := 0
			for id in Factory.machines[aimed_cell].contents.keys():
				n += Factory.take(aimed_cell, id, int(Factory.machines[aimed_cell].contents[id]))
			say("Took %d items into your bag" % n if n > 0 else "It's empty")
		elif Factory.MACHINES[type].has("capacity"):
			storage_requested.emit(aimed_cell)
		elif not Factory.recipes_for(type).is_empty() or Factory.MACHINES[type].has("sorts"):
			recipe_requested.emit(aimed_cell)
		return
	if player and Vector2(spot.x, spot.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) > GATHER_REACH:
		return
	var id := Factory.gather(aimed_cell)
	if id != "":
		say("+1 %s" % Factory.ITEMS[id].name)
		gathered.emit(id)
		cast.emit(aim_point, false)


func _physics_process(_delta: float) -> void:
	has_aim = false
	aimed_object = ""
	if camera == null:
		return
	var center := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(center)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(center) * REACH, AIM_MASK)
	if player:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	aim_point = query.to
	if hit.is_empty():
		hit = _ground_hit(query.from, query.to)
	if hit.is_empty():
		return
	has_aim = true
	aim_point = hit.position
	# Step just inside whatever was hit so aiming at a machine's side picks that machine's cell.
	aimed_cell = Factory.world_to_cell(hit.position - hit.normal * 0.05)
	if hit.collider.has_meta("npc"):
		aimed_object = "npc|" + hit.collider.get_meta("npc")
		aimed_npc = hit.collider
	elif hit.collider.has_meta("board"):
		aimed_object = "board|"
	elif hit.collider.has_meta("story"):
		aimed_object = "story|" + hit.collider.get_meta("story")
	elif hit.collider.has_meta("festival"):
		aimed_object = "festival|" + hit.collider.get_meta("festival")
	elif hit.collider.has_meta("caravan"):
		aimed_object = "caravan|"
	elif hit.collider.has_meta("secret"):
		aimed_object = "secret|" + hit.collider.get_meta("secret")
	elif hit.collider.has_meta("seat"):
		aimed_object = "seat|"
		aimed_seat = hit.collider.get_meta("seat")
	elif hit.collider.has_meta("decor_id"):
		aimed_object = "decor|%d" % hit.collider.get_meta("decor_id")
	elif hit.collider.has_meta("piece_key"):
		aimed_object = "piece|" + hit.collider.get_meta("piece_key")
		aimed_back = hit.normal.dot(hit.collider.get_parent().global_basis.z) < -0.5
	elif hit.collider.has_meta("cell"):
		var c: Vector2i = hit.collider.get_meta("cell")
		aimed_cell = c
		aimed_object = "cell|%d|%d" % [c.x, c.y]
	if is_decor(tool):
		_decor = _decor_spot(hit)
	if is_piece(tool):
		# Nudge off the surface toward the camera: the empty space next to what we're looking at.
		aimed_slot = Structures.target(tool, hit.position + hit.normal * 0.1)


func _process(delta: float) -> void:
	_message_timer = maxf(_message_timer - delta, 0.0)
	if _message_timer == 0.0:
		message = ""
	hint = _aim_hint()
	if tool == PAINT:
		var paintable := aimed_object.begins_with("piece|") or aimed_object.begins_with("decor|") or Factory.machines.has(aimed_cell)
		var face := ""
		if aimed_object.begins_with("piece|") and Structures.is_wall(aimed_object.trim_prefix("piece|")):
			face = " (%s face%s)" % ["back" if aimed_back else "front", ", wainscot" if paint_low else ""]
		hint = "LMB  Paint %s%s   ·   RMB  Clear   ·   T  Colours" % [paint_name(), face] if paintable else "Aim at a building or machine to paint it   ·   T  Colours"
	_grid.visible = is_decor(tool) and has_aim and not _decor.is_empty()
	if _grid.visible:
		var n: Vector3 = _decor.normal
		_grid.basis = Basis(Vector3.UP, _decor.yaw) * Basis(Vector3.RIGHT, PI / 2) if Decor.ITEMS[tool].mount == "wall" else Basis.IDENTITY
		_grid.position = _decor.pos + n * 0.012
	if _ghost == null:
		return
	_ghost.visible = has_aim
	if not has_aim:
		hint = ""
		return
	var problem := _placement_problem()
	hint = "LMB  Place %s   ·   R  Rotate%s" % [name_of(tool), "  (Shift 15°)" if is_decor(tool) else ""] if problem == "" else problem
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _ghost_ok if problem == "" else _ghost_bad


## Terrain3D's heightmap collision misses some rays, so fall back to marching the ray over the
## island's own height function.
func _ground_hit(from: Vector3, to: Vector3) -> Dictionary:
	var steps := int(from.distance_to(to) / 0.25)
	for i in steps + 1:
		var p := from.lerp(to, float(i) / steps)
		if p.y <= Island.height(p.x, p.z):
			return {"position": Vector3(p.x, Island.height(p.x, p.z), p.z), "normal": Vector3.UP, "collider": self}
	return {}


## Why the ghost can't go here, or "" when it can.
func _placement_problem() -> String:
	if is_decor(tool):
		if _decor.is_empty():
			return ""
		_ghost.position = _decor.pos
		_ghost.rotation.y = _decor.yaw
		return _decor.problem
	var flat: bool
	var free: bool
	if is_piece(tool):
		_ghost.transform = Structures.piece_transform(aimed_slot, dir)
		free = Structures.can_place(tool, aimed_slot)
		flat = not needs_flat(tool) or is_flat(_ghost.transform.origin)
	else:
		var support := _support(aimed_cell)
		_ghost.position = Factory.cell_to_world(aimed_cell) + Vector3(0, support.get("h", 0.0) + 0.02, 0)
		_ghost.rotation.y = FactoryView.dir_to_yaw(dir)
		free = Factory.can_place(tool, aimed_cell, support.get("ground", true))
		flat = not support.is_empty()
	if not free:
		if is_piece(tool) or Factory.machines.has(aimed_cell):
			return "Something is already here"
		if Factory.MACHINES[tool].has("gathers"):
			return "Place on a resource patch it can gather"
		return "Resource patches are for gatherers"
	if not flat:
		return "Needs flat ground or a foundation"
	var missing := Factory.missing(cost_of(tool))
	if not missing.is_empty():
		var parts := []
		for id in missing:
			parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
		return "Need %s more" % ", ".join(parts)
	return ""


## What the keys do on whatever the crosshair is on, with no tool out.
func _aim_hint() -> String:
	if not has_aim:
		return "LMB  Cast spell"
	if aimed_object.begins_with("npc|"):
		return "E  Talk to %s" % Town.NPCS[aimed_object.trim_prefix("npc|")].name
	if aimed_object == "board|":
		return "E  Read the request board"
	if aimed_object.begins_with("story|"):
		if aimed_object == "story|letterbox":
			return "E  Read the letter" if Letters.waiting >= 0 else "Nothing today"
		return Chapter.hint(aimed_object.trim_prefix("story|"))
	if aimed_object.begins_with("festival|"):
		return Festival.hint(aimed_object.trim_prefix("festival|"))
	if aimed_object.begins_with("secret|"):
		return secrets.hint(aimed_object.trim_prefix("secret|"))
	if aimed_object == "seat|":
		return "E  Sit"
	if aimed_object == "caravan|":
		return "E  Trade with the Lantern Caravan"
	if aimed_object.begins_with("decor|"):
		var it: Dictionary = Decor.items.get(aimed_object.trim_prefix("decor|").to_int(), {})
		var use: String = Decor.ITEMS.get(it.get("type", ""), {}).get("use", "")
		if use != "":
			return "E  %s   ·   Shift+E  Pick up to move   ·   RMB  Remove" % {"sit": "Sit", "sleep": "Sleep until morning", "dress": "Open the wardrobe"}[use]
		return "%s   ·   E  Pick up to move   ·   RMB  Remove" % name_of(it.get("type", "chair"))
	if aimed_object.begins_with("piece|"):
		var key := aimed_object.trim_prefix("piece|")
		if key == "town":
			return ""
		if String(Structures.pieces.get(key, {}).get("type", "")).begins_with("wall_door"):
			return "E  Open / close   ·   RMB  Dismantle"
		return "RMB  Dismantle"
	if Factory.machines.has(aimed_cell):
		var type: String = Factory.machines[aimed_cell].type
		var def: Dictionary = Factory.MACHINES[type]
		var use := ""
		if def.has("teleport"):
			use = "E  Travel   ·   "
		elif def.has("gives"):
			var potion := _most_potions(aimed_cell)
			use = "E  Pour in %d %s   ·   " % [mini(10, Factory.totals[potion]), Factory.ITEMS[potion].name] if potion != "" else "Lead a ribbon of potions here   ·   "
		elif def.has("capacity"):
			use = "E  Open   ·   Shift+E  Take all   ·   "
		elif def.has("sorts"):
			use = "E  Set filters   ·   "
		elif not Factory.recipes_for(type).is_empty():
			use = "E  Choose recipe   ·   "
		return use + "RMB  Dismantle"
	if Factory.source_nodes.has(aimed_cell):
		var near := player == null or player.global_position.distance_to(Factory.cell_to_world(aimed_cell)) <= GATHER_REACH
		var item: String = Factory.ITEMS[Factory.source_nodes[aimed_cell]].name
		return ("E  Gather %s" % item) if near else ("%s (move closer to gather)" % item)
	return "LMB  Cast spell"
