extends Node3D
## Building: aim from screen center with a physics ray, ghost preview, place/dismantle/rotate,
## a 9-slot hotbar, costs paid from the bag (free in Creative), and hand-gathering from source nodes.
## Tools are machine ids (Factory.MACHINES, on the 2 m factory grid) or house piece ids
## (Structures.PIECES, snapped to 4 m tiles). Hold the build button and drag to place rows of
## house pieces; T switches their material.

signal old_found(id: String)
signal notebook_found(page: String)
signal seat_requested(seat: Array)
signal tool_changed(tool: String)
signal talk_requested(npc: Node3D)
signal caravan_requested
signal shop_requested(shop: String)
signal festival_requested(kind: String)
signal story_requested(object: String)
signal board_requested
signal recipe_requested(cell: Vector2i)
signal storage_requested(cell: Vector2i)
signal travel_requested(cell: Vector2i)
## E on a chair or bed: sit down or sleep.
signal use_requested(id: int)
## The witch casts a spell at `point`: building, dismantling and gathering are crafted by magic;
## `how` is the gesture for it (SpellPose.GESTURES); a clear glow leaves the colour to the spell.
signal cast(point: Vector3, how: String, glow: Color)
signal gathered(id: String)

const REACH := 35.0
const GATHER_REACH := 6.0
const HOTBAR_SIZE := 9
const MESSAGE_TIME := 2.5
const AIM_MASK := 1 | 2 | 4  # 2: walk-through things the ray should still hit (ribbons); 4: townsfolk
## How far above its storey line each deck piece's top sits.
const WALL_HALF := 0.1
const DECK_TOP := {"foundation_thin": 0.03, "foundation": 0.03, "foundation_thick": 0.03, "floor": 0.0, "roof_flat": 0.24}
const DEFAULT_HOTBAR := ["gatherer", "ribbon", "ribbon_splitter", "cauldron", "alchemy_table", "chest", "foundation", "wall", "roof_auto"]

var camera: Camera3D
var player: CollisionObject3D
var tool := ""
var dir := 0
var material := "timber"
var aimed_cell := Vector2i.ZERO
var _upon := {}                # with a store in her hand and another one aimed at: Factory.stack_on, and "roof" if there's no room
var aimed_slot := ""     # slot the current house piece would fill
var secrets: SecretSites
var cable: CableCar
var driver: Driver
var gloomlings: GloomlingView
var cat: WitchCat
var deep: Deep
var cloud: Cloudmere
var hollow: Hollow
var touched := -9999           # when she last put a hand to something
var answered := false          # what is being said is the answer to that
var fountain: Node3D       # the way the water comes (Waterway)
var keeping: Node3D        # where the oldest things are kept (KeepingRoom)
var tales: Node3D          # what small things are asked for, and why (Errands)
var supper: Node3D         # why the soup stops at the step (Supper)
var mere: Mirrormere
var still: Stillgarden
var ever: Evermere
var star: FirstStar
var under: Undercloud
var settlers: Settlers
var lane: LaneView
var plaza: PlazaLife
var gathering: GatheringView
var landings: Landings
var happenings: Happenings
var travellers: Travellers
var kitchen: Kitchen
var home_kitchen: HomeKitchen
var count: CountDay
var together: Together
var skyworks: Skyworks
var dragon: DragonRide
var long_song: LongSong
var coat: CoatDay
var aimed_seat: Array = []   # [foot, yaw, hips] of a shop chair
var aimed_pen: PenView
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
var _drag_ghosts: Array[Node3D] = []   # the row of house pieces being drawn out
var _drag_of := []
var _walls := WallPath.new()          # and the way a wall is being drawn
var _ghost: Node3D
var _ghost_ok: Material
var _ghost_bad: Material
## Furniture placement: where the ghost sits, its turn, and a fine grid drawn round the cursor.
var decor_yaw := 0.0
var decor_size := 1.0
var slant := false              # walls go across a tile, from corner to corner
var _cuts := {}                # [slot, tool, material] -> [the house as it is, and with that corner cut off]
var again := false              # it was asked for from one that stands there
var loose := false              # off the grid, while Alt is held
var edits := Edits.new()
var raising := Raising.new()
var blueprint: Blueprint
var _turn := 0                   # quarter turns of the copy
var _copy_from := Vector2i.MAX   # the tile a copy was begun on
var _frame: MeshInstance3D       # what the copy will take in
var _lay_from := Vector2i.MAX    # where a row of ribbons being drawn out begins
var _lay_height := 0.0
var _lay: Array = []             # the ribbons it would be (see RibbonPath)
var _lay_of: Array = []          # what that was worked out for
var _lay_ghosts: Array[Node3D] = []
var _moving := {}                # what was chosen on a machine that is being moved
var _arc_from := {}              # the first end of the Soaring Ribbon being placed
var _arch := 1
var _down := false            # which way the lift in hand goes
var _band: Node3D
var _band_of := []
var _decor := {}
var _carry_paint := ""
var _grid: MeshInstance3D
var _land := LandCharm.new()
var _house := HouseCharm.new()
var _line := LineCharm.new()
var _garden := LineCharm.new()
var _field := FieldCharm.new()
var _rooms := RoomCharm.new()
var _roof := RoofCharm.new()
var _tower := TowerCharm.new()


func _ready() -> void:
	for news: Signal in [Structures.piece_added, Structures.piece_removed, Structures.piece_changed, Decor.item_added, Decor.item_removed]:
		news.connect(func(_which: Variant) -> void: _cuts.clear())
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
	var arrows := FlowArrows.new()
	arrows.build = self
	add_child(raising)
	edits.worked.connect(raising.watch)
	add_child(arrows)
	_land.build = self
	add_child(_land)
	_house.build = self
	add_child(_house)
	_line.build = self
	add_child(_line)
	_garden.build = self
	_garden.tool = GARDEN
	_garden.garden = true
	add_child(_garden)
	_field.build = self
	add_child(_field)
	_rooms.build = self
	add_child(_rooms)
	_roof.build = self
	add_child(_roof)
	_tower.build = self
	add_child(_tower)


static func is_piece(id: String) -> bool:
	return Structures.PIECES.has(id)


static func is_decor(id: String) -> bool:
	return Decor.ITEMS.has(id)


## The paint brush: not a building, a tool that colours pieces and machines.
const PAINT := "paint"
## Drag over what is built to copy it; then put the copy down as often as you like.
const COPY := "copy"
const PASTE := "paste"
## Shapes the wild ground, a patch at a time.
const LAND := "land"
## Draw a rectangle and a whole house comes up on it (see HousePlan).
const HOUSE := "house"
## Draw a line, and a path, a fence, a wall or a hedge comes up along it (see Drawn).
const LINE := "line"
## The same for a bed of flowers, a pond, or ground that's trodden bare.
const GARDEN := "garden"
## Pull a round tower out of the ground (see TowerCharm).
const TOWER := "tower"
## Drag out a field of your own (see FieldCharm).
const FIELD := "field"
## Furnishes a room at once, and keeps rooms of her own (see RoomCharm).
const ROOM := "room"
## Windows for a roof (see RoofCharm).
const DORMER := "dormer"
const SKYLIGHT := "skylight"
const ARCHES := [0.0, 2.5, 5.0, 9.0]   # how high a Soaring Ribbon can go over things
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
	return id in [PAINT, COPY, PASTE, LAND, HOUSE, ROOM, LINE, GARDEN, TOWER, FIELD, DORMER, SKYLIGHT] or Factory.MACHINES.has(id) or Structures.PIECES.has(id) or Decor.ITEMS.has(id)


func name_of(id: String) -> String:
	if id == PAINT:
		return "Paint Brush"
	if id in [COPY, PASTE]:
		return "Copying Glass"
	if id == LAND:
		return "Land Charm"
	if id == HOUSE:
		return "House"
	if id == ROOM:
		return "Ready-made Rooms"
	if id == DORMER:
		return "Dormer Window"
	if id == SKYLIGHT:
		return "Skylight"
	if id == LINE:
		return "Paths and Fences"
	if id == GARDEN:
		return "Garden Brush"
	if id == TOWER:
		return "Round Tower"
	if id == FIELD:
		return "Field"
	if is_decor(id):
		return Decor.ITEMS[id].name
	return Structures.PIECES[id].name if is_piece(id) else Factory.MACHINES[id].name


func cost_of(id: String) -> Dictionary:
	# Build/customization is free; only factory/craft machines require resources.
	if is_piece(id) or is_decor(id) or id in [PAINT, COPY, LAND, HOUSE, ROOM, LINE, GARDEN, TOWER, FIELD, DORMER, SKYLIGHT]:
		return {}
	if id == PASTE:
		return blueprint.cost()
	return {} if _moving.get("free", false) else Factory.MACHINES[id].cost


func requires_cost(id: String) -> bool:
	return not is_piece(id) and not is_decor(id)


## Which of the far places the thing she is looking at belongs to.
func far_place() -> FarPlace:
	return FarPlace.all.filter(func(f: FarPlace) -> bool: return f.id == aimed_object.get_slice("|", 1))[0]


func set_tool(t: String) -> void:
	if t != "" and player and Cloudmere.up(player.global_position):
		say("The school is particular about its lawns. Nobody builds up here")
		return
	if Unlocks.waits_for(t) != "":
		say("%s opens with the end of %s" % [name_of(t), Unlocks.waits_for(t)])
		t = ""
	tool = t
	decor_size = 1.0
	again = false
	_carry_paint = ""
	slant = slant and t.begins_with("wall")
	if player:
		player.set("armed", t != "")
		player.set("sizing", is_decor(t))
	_drag_from = ""
	_drop_drag()
	aimed_slot = ""
	_copy_from = Vector2i.MAX
	_arc_from = {}
	_moving = {}
	_drop_band()
	_drop_lay()
	_land.let_go()
	_house.let_go()
	_line.let_go()
	_garden.let_go()
	_field.let_go()
	_rooms.let_go()
	_roof.let_go()
	_tower.let_go()
	if _frame:
		_frame.visible = false
	_remake_ghost()
	Raising.ready_for(FactoryView.look(t, large()))
	tool_changed.emit(t)


func _remake_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if tool in ["", PAINT, COPY, LAND, HOUSE, ROOM, LINE, GARDEN, TOWER, FIELD, DORMER, SKYLIGHT]:
		return
	if tool == PASTE:
		_ghost = blueprint.ghost()
	elif is_decor(tool):
		_ghost = DecorView.build_item(tool)
	else:
		_ghost = StructureView.build_piece(tool, material, "", {"slant": slant and tool.begins_with("wall")}) if is_piece(tool) else FactoryView.build_machine_mesh(FactoryView.look(tool, large()))
		if tool == "ribbon_lift":
			FactoryView.turn_lift(_ghost, _down)
	add_child(_ghost)


func _cast(how: String, glow := Color.TRANSPARENT) -> void:
	cast.emit(aim_point, how, glow)


func say(text: String) -> void:
	answered = Time.get_ticks_msec() - touched < 700
	message = text
	_message_timer = MESSAGE_TIME


func _unhandled_input(event: InputEvent) -> void:
	if menu_open or (driver and driver.busy()) or (player and player.controls_locked):   # asleep, reading, in a scene
		return
	for i in HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			set_tool(hotbar[i])
	if tool == HOUSE and _house.takes(event):
		pass
	elif event.is_action_pressed("tool_none"):
		if not _arc_from.is_empty():   # let go of the ribbon's first end before the tool itself
			set_tool(tool)
		else:
			set_tool("")
	elif event.is_action_pressed("copy_tool"):
		set_tool("" if tool == COPY else COPY)
	elif event.is_action_pressed("undo"):
		say(edits.undo())
		_cast("trace")
	elif event.is_action_pressed("redo"):
		say(edits.redo())
		_cast("trace")
	elif tool == LAND and _land.takes(event):
		pass
	elif tool == GARDEN and _garden.takes(event):
		pass
	elif tool == ROOM and _rooms.takes(event):
		pass
	elif tool in [DORMER, SKYLIGHT] and _roof.takes(event):
		pass
	elif tool == FIELD and _field.takes(event):
		pass
	elif tool == TOWER and _tower.takes(event):
		pass
	elif tool == LINE and _line.takes(event):
		pass
	elif event.is_action_pressed("rotate_build") and tool == PASTE:
		_turn = (_turn + 1) % 4
	elif event.is_action_pressed("cycle_material") and tool == "ribbon_arc":
		_arch = (_arch + 1) % ARCHES.size()
		say("The ribbon goes %s" % ["straight across", "over a fence", "over a machine", "over a house"][_arch])
	elif event.is_action_pressed("cycle_material") and tool == "ribbon_lift":
		_down = not _down
		FactoryView.turn_lift(_ghost, _down)
		say("The lift takes things %s" % ("down" if _down else "up"))
	elif event.is_action_pressed("cycle_material") and tool == "" and aimed_object.begins_with("pet|"):
		if player and aim_point.distance_to(player.global_position) <= GATHER_REACH:
			aimed_pen.rename(aimed_object.trim_prefix("pet|").to_int())
	elif event.is_action_pressed("cycle_material") and tool == "" and has_aim and aimed_object.begins_with("cell|") and Factory.machines.has(aimed_cell) and Factory.MACHINES[Factory.machines[aimed_cell].type].has("lift"):
		var span := Factory.lift_span(aimed_cell)
		if edits.change([["machine", aimed_cell]], func(): Factory.set_down(aimed_cell, span[1] > span[0])):
			_cast("trace")
		say("The lift takes things %s now" % ("down" if span[1] > span[0] else "up"))
	elif event.is_action_released("place") and _copy_from != Vector2i.MAX:
		_take_copy()
	elif event.is_action_pressed("rotate_build") and is_decor(tool):
		decor_yaw = fposmod(decor_yaw + deg_to_rad(15.0 if Input.is_key_pressed(KEY_SHIFT) else 45.0), TAU)
	elif event is InputEventMouseButton and event.pressed and event.ctrl_pressed and is_decor(tool) and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_size(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event.is_action_pressed("cycle_material") and tool == "" and _roof.aimed() != "":
		_roof.steeper(_roof.aimed())
	elif event.is_action_pressed("cycle_material") and tool == "" and aimed_object.begins_with("decor|"):
		_another()
	elif event.is_action_pressed("cycle_material") and is_decor(tool):
		pass
	elif event.is_action_pressed("rotate_build") and tool == "" and (aimed_object.begins_with("deep|bed") or aimed_object.begins_with("deep|salt")):
		deep.swap(aimed_object)
	elif event.is_action_pressed("rotate_build") and tool == "" and aimed_object.begins_with("mere|letter") and mere.story.hand != "":
		mere.story.reread(aimed_object.trim_prefix("mere|"))
	elif event.is_action_pressed("rotate_build") and tool == "" and (aimed_object.begins_with("hollow|lift") or aimed_object == "hollow|door"):
		hollow.swap()
	elif event.is_action_pressed("rotate_build") and tool == "" and has_aim and aimed_object.begins_with("cell|") and _turnable(aimed_cell):
		_turn_round(aimed_cell)
	elif event.is_action_pressed("rotate_build") and tool.begins_with("wall"):
		dir = 2 if dir < 2 else 0          # the other way round, then slanted, and that the other way round
		if dir == 0:
			slant = not slant
			aimed_slot = ""
			_remake_ghost()
	elif event.is_action_pressed("rotate_build"):
		dir = (dir + 1) % 4
	elif event.is_action_pressed("paint_tool"):
		set_tool("" if tool == PAINT else PAINT)
	elif event.is_action_pressed("cycle_material") and tool == "" and has_aim and aimed_object.begins_with("cell|") and Factory.machines.has(aimed_cell) and Factory.MACHINES[Factory.machines[aimed_cell].type].has("gives"):
		_offer = (_offer + 1) % maxi(_offerings().size(), 1)
	elif event.is_action_pressed("cycle_material") and tool == "" and has_aim and _ride_hint(aimed_cell) != "":
		driver.ride(aimed_cell, driver.ride_to(aimed_cell))
	elif event.is_action_pressed("cycle_material") and tool == PAINT:
		paint_panel_requested.emit()
	elif event.is_action_pressed("cycle_material"):
		var names := Structures.MATERIALS.keys()
		material = names[(names.find(material) + 1) % names.size()]
		say("Material: %s" % Structures.MATERIALS[material].name)
		_remake_ghost()
		tool_changed.emit(tool)
	elif event.is_action_pressed("place") and tool == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not EverydayMagic.cast(self):
			_cast("attack")
	elif event.is_action_released("place") and _lay_from != Vector2i.MAX:
		_lay_ribbons()
	elif event.is_action_released("place") and _drag_from != "":
		_build_pieces(_drag_keys())
		_drag_from = ""
		_drop_drag()
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_aim:
		if tool == COPY and event.is_action_pressed("place"):
			_copy_from = Blueprint.tile_of(aim_point)
		elif tool == PASTE and event.is_action_pressed("place"):
			_paste()
		elif tool == PAINT and (event.is_action_pressed("place") or event.is_action_pressed("remove")):
			_paint_aimed("" if event.is_action_pressed("remove") else paint_value())
		elif event.is_action_pressed("place") and is_decor(tool):
			_place_decor()
		elif event.is_action_pressed("place") and tool != "":
			if is_piece(tool):
				_drag_from = aimed_slot
				_drag_of = []
				if _is_wall_slot(aimed_slot):
					_walls.slanted = slant
					_walls.begin(aimed_slot, Vector2(aim_point.x, aim_point.z))
					_wall_height = aim_point.y
			elif tool == "ribbon_arc":
				_place_arc_end()
			elif tool in RibbonPath.BANDS:
				_lay_from = aimed_cell
				_lay_height = aim_point.y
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


var _offer := 0              # which of the things in her bag she means for a Giving Bowl
const STEEP := 2.2           # metres of slope across one cell that a machine's stones will make up for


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
## height, else the ground, on stones of its own where that slopes (see FactoryView). {"h", "ground"},
## or {} when there's nothing to stand on.
func _support(cell: Vector2i, near := NAN, type := "") -> Dictionary:
	if not _upon.is_empty() and cell == _upon.get("cell"):
		return {"h": _upon.h, "ground": false}
	var y := aim_point.y if is_nan(near) else near
	var c := Factory.cell_to_world(cell)
	var tx := floori(c.x / Structures.TILE)
	var tz := floori(c.z / Structures.TILE)
	var level := roundi(y / Structures.STOREY)
	for look: int in 6:          # first what is just here; then a foundation she's at the foot of, or up to the knees in a hill on
		var l: int = [level, level - 1, level + 1][look % 3]
		var piece: Dictionary = Structures.pieces.get("tile|%d|%d|%d" % [tx, l, tz], {})
		var top: float = float(l) * Structures.STOREY + float(DECK_TOP.get(piece.get("type", ""), NAN))
		if not is_nan(top) and (absf(top - y) < 0.8 or (look > 2 and Structures.is_foundation(piece.type) and y - top < 2.4 and top - y <= Factory.LIFT_REACH)):
			return {"h": top, "ground": false}
	var sky := SkyIslands.top(c.x, c.z)
	if not is_nan(sky) and absf(sky - y) < 3.0:
		return {"h": sky, "ground": true}
	if is_flat(c) or Factory.source_at(cell) != "":
		return {"h": Island.height(c.x, c.z), "ground": true}
	if Factory.MACHINES.get(type if type != "" else tool, {}).has("anywhere"):   # stops and rail posts have feet for any slope
		return {"h": maxf(Island.height(c.x, c.z), Island.SEA_LEVEL), "ground": true}
	var ground := Island.lie(c)
	if ground.x - ground.y < STEEP and ground.y > Couriers.WATER + 0.05:
		return {"h": ground.x, "ground": true}
	return {}


## Whether what is in her hand will stand on several squares.
func large() -> bool:
	return _moving.get("wide", false) if not _moving.is_empty() else FactoryView.grows(tool)


## The cell the machine in her hand would be named after: the aimed one, or that at the front of a large one whose
## middle is where she looks.
func spot() -> Vector2i:
	if not large():
		return _upon.get("cell", aimed_cell)
	var at := aim_point - FactoryView.middle(tool, true).rotated(Vector3.UP, FactoryView.dir_to_yaw(dir))
	var square := Factory.world_to_cell(at)
	return Factory.slot_for(square, _stand(square, tool, dir, true).get("h", aim_point.y))


## What a machine would stand on with all of its squares: the highest of them, if stones will make up for the rest.
func _stand(cell: Vector2i, type: String, way: int, wide: bool, near := NAN) -> Dictionary:
	if not wide:
		return _support(cell, near, type)
	var best := {}
	var least := INF
	var decks := 0
	var squares := Factory.ground_of(type, cell, way)
	for square in squares:
		var under := _support(square, near, type)
		if under.is_empty():
			return {}
		least = minf(least, under.h)
		decks += 0 if under.ground else 1
		if best.is_empty() or under.h > best.h:
			best = under
	return best if best.h - least < (0.3 if decks > 0 else STEEP) else {}


func _in_her_way(cell: Vector2i, h: float) -> bool:
	if player == null or absf(player.global_position.y - h) > 2.4:
		return false
	return Factory.ground_of(tool, cell, dir).any(func(square: Vector2i) -> bool:
		var off := (player.global_position - Factory.cell_to_world(square)).abs()
		return off.x < Factory.CELL * 0.5 + 0.25 and off.z < Factory.CELL * 0.5 + 0.25)


func _try_build_machine() -> void:
	var cell := spot()
	var wide := large()
	var support := _stand(cell, tool, dir, wide)
	if support.is_empty():
		say("It's too steep here, or too wet. Put a foundation down first")
		return
	if not Factory.can_place(tool, cell, support.ground, support.h, dir, wide):
		return
	if wide and _in_her_way(cell, support.h):
		say("You're standing where it would go. Step back a little")
		return
	if _say_missing(cost_of(tool)):
		return
	if edits.change([["machine", cell]], func():
			if Factory.build(tool, cell, dir, support.h, support.ground, _moving.get("free", false), wide):
				if tool == "ribbon_lift":
					Factory.set_down(cell, _down)
				if not _moving.is_empty():
					Edits.choose(cell, _moving)):
		_cast("place")
		if not _moving.is_empty():
			set_tool("")


# ---- Rows of ribbons: hold, draw, let go ----

## Lays the row that has been drawn out. One cell is one ribbon, facing the way it was turned.
func _lay_ribbons() -> void:
	var from := _lay_from
	_plan_lay()
	var row := _lay.duplicate()
	_drop_lay()
	if row.size() <= 1 and from == aimed_cell and (row.is_empty() or _turned_to(from, row[0]).is_empty()):
		_try_build_machine()
		return
	if row.is_empty():
		say("There's no way through for a ribbon")
		return
	var cost := {}
	for id: String in cost_of(tool):
		cost[id] = int(cost_of(tool)[id]) * row.size()
	if _say_missing(cost):
		return
	var turns := _turned_to(from, row[0])
	if edits.change(row.map(func(r: Array): return ["machine", r[0]]) + turns.map(func(t: Array): return ["machine", t[0]]), func():
			for t: Array in turns:
				Factory.face(t[0], t[1])
			for r: Array in row:
				if Factory.build("ribbon_lift" if r[4] else tool, r[0], r[1], r[2], r[3]) and r[4]:
					Factory.set_down(r[0], r[5])):
		_cast("place")
		var lifts := row.filter(func(r: Array) -> bool: return r[4]).size()
		say("%d ribbons%s" % [row.size() - lifts, ", and %d lift%s where it's steep" % [lifts, "s" if lifts > 1 else ""] if lifts > 0 else ""])


## The gatherer that a row starts at, when it has to turn for it: [[cell, dir]], or [].
func _turned_to(from: Vector2i, start: Array) -> Array:
	var cell := from if Factory.machines.has(from) else Factory.feeder(start[0], (int(start[1]) + 2) % 4)
	if not Factory.machines.has(cell) or not Factory.MACHINES[Factory.machines[cell].type].has("gathers"):
		return []
	var way := Factory.DIRS.find(Factory.flat(start[0]) - Factory.flat(cell))
	if way < 0 or way == int(Factory.machines[cell].dir) or (cell != from and Factory.machines.has(Factory.beside(cell, Factory.machines[cell].dir))):
		return []
	return [[cell, way]]


func _plan_lay() -> void:
	var now := [_lay_from, aimed_cell, dir, Factory.machines.size()]
	if now == _lay_of:
		return
	_lay_of = now
	_lay = RibbonPath.between(_lay_from, aimed_cell, _lay_height, dir, func(cell: Vector2i, near: float) -> Dictionary: return _support(cell, near), _support(aimed_cell).get("h", NAN))
	while _lay_ghosts.size() < _lay.size():
		var ghost := FactoryView.build_machine_mesh(tool)
		add_child(ghost)
		_lay_ghosts.append(ghost)
	for i in _lay_ghosts.size():
		_lay_ghosts[i].visible = i < _lay.size()
		if i < _lay.size():
			_lay_ghosts[i].position = Factory.cell_to_world(_lay[i][0]) + Vector3(0, _lay[i][2] + 0.02, 0)
			_lay_ghosts[i].rotation.y = FactoryView.dir_to_yaw(_lay[i][1])
			var before: int = _lay[i - 1][1] if i > 0 else int(_lay[i][1])
			FactoryView.bend(_lay_ghosts[i], {1: 1, 3: -1}.get(posmod(int(_lay[i][1]) - before, 4), 0))


func _drop_lay() -> void:
	_lay_from = Vector2i.MAX
	_lay = []
	_lay_of = []
	for ghost in _lay_ghosts:
		ghost.queue_free()
	_lay_ghosts = []


## Shows the row as it is being drawn; returns what to say about it.
func _show_lay() -> String:
	if has_aim:
		_plan_lay()
	_ghost.visible = _lay.size() <= 1
	var per: Dictionary = cost_of(tool)
	var short := _lay.is_empty() and _lay_from != aimed_cell
	for id: String in per:
		if not Factory.creative and int(per[id]) * _lay.size() > int(Factory.totals.get(id, 0)):
			short = true
	for i in mini(_lay.size(), _lay_ghosts.size()):
		for mi: MeshInstance3D in _lay_ghosts[i].find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _ghost_bad if short else _ghost_ok
	if _lay.is_empty():
		return "There's no way through for a ribbon" if _lay_from != aimed_cell else "Draw it to where it should go"
	return "Let go to lay %d ribbons   ·   Q  Never mind" % _lay.size() if _lay.size() > 1 else "Draw it to where it should go, or let go for one   ·   R  Turn it"


# ---- Soaring Ribbons: one end, then the other ----

func _arc_end() -> Dictionary:
	var support := _support(aimed_cell)
	return {} if support.is_empty() else {"cell": aimed_cell, "dir": dir, "h": support.h, "ground": support.ground}


func _place_arc_end() -> void:
	var end := _arc_end()
	if end.is_empty() or _placement_problem() != "":
		return
	if _arc_from.is_empty():
		_arc_from = end
		return
	var from := _arc_from
	if edits.change([["machine", from.cell], ["machine", end.cell]], func():
			if Factory.place_arc(from, end, ARCHES[_arch]):
				Factory.charge(from.cell)):
		_cast("place")
	_arc_from = {}
	_drop_band()


## The rails a post under the crosshair would be given.
func _rails_to() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var support := _support(aimed_cell)
	if support.is_empty() or Factory.machines.has(aimed_cell):
		return out
	var at := Factory.cell_to_world(aimed_cell) + Vector3(0, support.h + Factory.RAIL_RIDE, 0)
	for other in Factory.rail_mates(tool, aimed_cell, support.h):
		var path := PackedVector3Array()
		for i in 13:
			path.append(at.lerp(Factory.rail_top(other), i / 12.0))
		out.append(path)
	return out


func _show_rails(ok: bool) -> void:
	var ways := _rails_to()
	if ways != _band_of or _band == null:
		_drop_band()
		_band_of = ways
		_band = Node3D.new()
		for path in ways:
			_band.add_child(Couriers.rail_band(path))
		add_child(_band)
	for mi: MeshInstance3D in _band.get_children():
		mi.material_override = _ghost_ok if ok else _ghost_bad


func _drop_band() -> void:
	if _band:
		_band.queue_free()
		_band = null
	_band_of = []


## Shows the way the ribbon would go from its first end to the crosshair.
func _show_band() -> void:
	var end := _arc_end()
	if end.is_empty() or end.cell == _arc_from.cell:
		_drop_band()
		return
	var now := [_arc_from.cell, end.cell, dir, end.h, _arch]
	if now != _band_of:
		_drop_band()
		_band_of = now
		_band = ManaStream.high(Factory.arc_points(_arc_from.cell, _arc_from.dir, _arc_from.h, end.cell, end.dir, end.h, ARCHES[_arch]))
		add_child(_band)
	for mi: MeshInstance3D in _band.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _ghost_ok if _placement_problem() == "" else _ghost_bad


# ---- Copying ----

func _take_copy() -> void:
	var copy := Blueprint.copied(_copy_from, Blueprint.tile_of(aim_point) if has_aim else _copy_from)
	_copy_from = Vector2i.MAX
	_frame.visible = false
	if copy.size() == 0:
		say("There's nothing of yours there to copy")
		return
	blueprint = copy
	_turn = 0
	set_tool(PASTE)
	_cast("trace")
	say("Copied %d things. Put them down where you like" % copy.size())


func _paste_up() -> int:
	return roundi(aim_point.y / Structures.STOREY) - blueprint.level


func _paste() -> void:
	if _say_missing(blueprint.cost()):
		return
	var to := Blueprint.tile_of(aim_point)
	var plan := blueprint.laid(to, _turn, _paste_up())
	var changed := []
	var links := []
	var left := 0
	for p: Array in plan.pieces:
		if Structures.can_place(p[1].type, p[0]) and (not needs_flat(p[1].type) or is_flat(Structures.piece_transform(p[0], 0).origin)):
			Structures.restore(p[0], p[1])
			changed.append(["piece", p[0], {}, Edits.state_of("piece", p[0])])
		else:
			left += 1
	var called := {}   # what each machine is called where it now stands
	for m: Array in plan.machines:
		called[m[0]] = Factory.slot_for(m[0], _stand(m[0], m[1].type, m[1].dir, m[1].get("wide", false), m[1].h).get("h", m[1].h))
	for m: Array in plan.machines:
		for key: String in ["to", "link"]:
			if m[1].get(key, []).size() == 2:
				var far: Vector2i = called.get(Vector2i(m[1][key][0], m[1][key][1]), Vector2i(m[1][key][0], m[1][key][1]))
				m[1][key] = [far.x, far.y]
		if m[1].has("rails"):
			m[1].rails = m[1].rails.map(func(r: Array) -> Array:
				var far: Vector2i = called.get(Vector2i(r[0], r[1]), Vector2i(r[0], r[1]))
				return [far.x, far.y])
	plan.machines.sort_custom(func(a: Array, b: Array) -> bool: return a[1].h < b[1].h)
	var tops := {}     # square -> [the store that was put down there last, how high its top was in the copy]
	for m: Array in plan.machines:
		if m[1].type == "ribbon_arc_end":
			continue
		var square: Vector2i = Factory.flat(m[0])
		var was_h: float = m[1].h
		if tops.has(square) and absf(tops[square][1] - was_h) < 0.1:
			var on := Factory.stack_on(m[1].type, tops[square][0])
			m[1].h = on.get("h", 0.0)
			if on.has("cell") and Edits.put_machine(on.cell, m[1]):
				changed.append(["machine", on.cell, {}, {}])
				tops[square] = [on.cell, was_h + float(Factory.MACHINES[m[1].type].stack)]
			else:
				left += 1
			continue
		var here := _stand(m[0], m[1].type, m[1].dir, m[1].get("wide", false), m[1].h)
		m[0] = called[m[0]]
		if here.is_empty() or absf(here.h - m[1].h) > 1.0:
			left += 1
			continue
		m[1].h = here.h
		if m[1].has("to"):
			var there := _support(Vector2i(m[1].to[0], m[1].to[1]), m[1].to_h)
			m[1].to_h = there.get("h", m[1].to_h)
		if not Factory.machines.has(m[0]) and Edits.put_machine(m[0], m[1]):
			links.append(m)
			if Factory.MACHINES[m[1].type].has("stack"):
				tops[square] = [m[0], was_h + float(Factory.MACHINES[m[1].type].stack)]
			for cell: Vector2i in Factory.cells_of(m[0]):
				changed.append(["machine", cell, {}, {}])
		else:
			left += 1
	for m: Array in links:
		Edits.set_link(m[0], m[1])
	for e: Array in changed:
		if e[0] == "machine":
			e[3] = Edits.state_of("machine", e[1])
	var ids := {}
	for d: Array in plan.decor:
		ids[d[0]] = Decor.place(d[1].type, d[1].pos, d[1].yaw, ids.get(d[1].parent, -1), d[1].paint, d[1].get("size", 1.0))
		changed.append(["decor", ids[d[0]], {}, Edits.state_of("decor", ids[d[0]])])
	if edits.note(changed):
		_cast("place")
	say("Put down %d %s%s" % [blueprint.size() - left, "thing" if blueprint.size() - left == 1 else "things", "  ·  %d had no room" % left if left > 0 else ""])


## The rectangle of tiles a copy will take in, drawn on the ground.
func _show_frame() -> void:
	if _frame == null:
		_frame = Palette.plain_box(Vector3.ONE, Color.WHITE)
		_frame.material_override = _ghost_ok
		_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_frame)
	_frame.visible = has_aim
	var a := Blueprint.tile_of(aim_point)
	var b := a if _copy_from == Vector2i.MAX else _copy_from
	var lo := Vector2(mini(a.x, b.x), mini(a.y, b.y)) * Structures.TILE
	var hi := Vector2(maxi(a.x, b.x) + 1, maxi(a.y, b.y) + 1) * Structures.TILE
	_frame.position = Vector3((lo.x + hi.x) / 2.0, aim_point.y + 0.15, (lo.y + hi.y) / 2.0)
	_frame.scale = Vector3(hi.x - lo.x, 0.3, hi.y - lo.y)


func _drop_drag() -> void:
	for ghost in _drag_ghosts:
		ghost.queue_free()
	_drag_ghosts = []
	_drag_of = []


var _wall_height := 0.0


static func _is_wall_slot(key: String) -> bool:
	return key.begins_with("edge|") or key.begins_with("diag|")


## The house that has the corner she would cut off with a slanted wall here, as it would be then; or null.
func _cut(key: String) -> HouseShape:
	if not key.begins_with("diag|"):
		return null
	var one := [key, tool, material]
	if not _cuts.has(one):
		var house := HouseShape.of(key) if Structures.can_place(tool, key) else null
		_cuts[one] = [house, house.cut(key, {"type": tool, "material": material, "dir": 0, "open": false}) if house else null]
	return _cuts[one][1]


## What letting go now would build. Walls go after the crosshair, on the level they were begun on, whatever stands in between.
func _drag_keys() -> Array[String]:
	if not _is_wall_slot(_drag_from):
		return Structures.keys_between(_drag_from, aimed_slot if has_aim and aimed_slot != "" else _drag_from)
	var middle := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(middle)
	var way := camera.project_ray_normal(middle)
	var far := (_wall_height - from.y) / way.y if absf(way.y) > 0.01 else -1.0
	if far > 0.0 and far < REACH * 1.5:
		_walls.follow(Vector2(from.x + way.x * far, from.z + way.z * far))
	return _walls.keys()


## Shows every piece the row would build, and says how many.
func _show_drag() -> String:
	var keys := _drag_keys()
	var now := [_drag_from, keys, dir]
	if now != _drag_of:
		_drag_of = now
		keys = keys.filter(func(k: String) -> bool: return Structures.can_place(tool, k) and not (keys.size() > 1 and _over_stairs(k)))
		for i in keys.size():
			var across: bool = keys[i].begins_with("diag|")
			if i < _drag_ghosts.size() and _drag_ghosts[i].get_meta("across") == across:
				continue
			var ghost := StructureView.build_piece(tool, material, "", {"slant": across})
			ghost.set_meta("across", across)
			for mi: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = _ghost_ok
			add_child(ghost)
			if i < _drag_ghosts.size():
				_drag_ghosts[i].queue_free()
				_drag_ghosts[i] = ghost
			else:
				_drag_ghosts.append(ghost)
		for i in _drag_ghosts.size():
			_drag_ghosts[i].visible = i < keys.size()
			if i < keys.size():
				_drag_ghosts[i].transform = Structures.piece_transform(keys[i], dir)
	var n := _drag_ghosts.filter(func(g: Node3D) -> bool: return g.visible).size()
	if _is_wall_slot(_drag_from) and keys.size() == 1 and n == 0 and _swaps(keys[0]):
		return "Let go to change it to %s" % name_of(tool)
	if n == 0:
		return "All of this is built already"
	if keys.size() == 1 and _cut(keys[0]):
		return _cut(keys[0]).trouble if _cut(keys[0]).trouble != "" else "Let go to cut this corner off the house   ·   Q  Never mind"
	if not _is_wall_slot(_drag_from):
		return "Let go to build %s" % ("%d" % n if n > 1 else "it")
	if _walls.closed():
		return "A whole room. Let go to build %d walls   ·   Q  Never mind" % n
	return "Let go to build %s   ·   Draw on, round corners too   ·   Q  Never mind" % ("%d walls" % n if n > 1 else "it")


## Whether what's in this place is another kind of wall, that `tool` can take the place of.
func _swaps(key: String) -> bool:
	return tool.begins_with("wall") and Structures.is_wall(key) and Structures.pieces[key].type != tool


## Whether a floor here would close the way up of the stairs under it.
func _over_stairs(key: String) -> bool:
	var at := key.split("|")
	return at[0] == "tile" and DECK_TOP.has(tool) and Structures.pieces.get("fill|%s|%d|%s" % [at[1], at[2].to_int() - 1, at[3]], {}).get("type", "") in ["stairs", "ramp"]


func _build_pieces(keys: Array[String]) -> void:
	var built := 0
	var left_open := false
	var placed := []
	if keys.size() == 1 and _swaps(keys[0]):
		edits.change([["piece", keys[0]]], func(): Structures.become(keys[0], tool))
		_cast("place")
		return
	if keys.size() == 1 and _cut(keys[0]):
		if _cut(keys[0]).trouble != "":
			say(_cut(keys[0]).trouble)
			return
		var both: Array = _cuts[[keys[0], tool, material]]
		var changed: Array = both[0].to(both[1])
		HouseShape.put(changed)
		edits.note(changed)
		_cast("place")
		return
	var pitch := Structures.pitch_by(tool, keys)
	for key in keys:
		if not Structures.can_place(tool, key):
			continue
		if keys.size() > 1 and _over_stairs(key):
			left_open = true
			continue
		if needs_flat(tool) and not is_flat(Structures.piece_transform(key, 0).origin):
			say("Foundations need flat ground")
			continue
		# Build/customization is free by design.
		if Structures.place(tool, material, key, dir, pitch):
			built += 1
			placed.append(["piece", key, {}, Edits.state_of("piece", key)])
	edits.note(placed)
	if built > 0:
		_cast("place")
	if built > 1:
		say("Built %d %s%s" % [built, name_of(tool), ", and left the stairs open" if left_open else ""])


## Shows what's short and returns true if `cost` can't be paid.
func _say_missing(cost: Dictionary) -> bool:
	var missing := Factory.missing(cost)
	if missing.is_empty():
		return false
	var parts := []
	for id in missing:
		parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
	say("Need %s more\n%s" % [", ".join(parts), UiKit.how_to_get(missing.keys()[0])])
	return true


## A little larger or smaller, a twentieth at a time.
func _size(way: int) -> void:
	var most: Vector2 = Decor.sizes(tool)
	if most == Vector2.ONE:
		say("This one only comes in one size")
		return
	decor_size = clampf(snappedf(decor_size + way * 0.05, 0.05), most.x, most.y)
	if is_equal_approx(decor_size, 1.0):
		decor_size = 1.0


## One more like the one she's looking at: as large, as it stands, and the same colour.
func _another() -> void:
	var it: Dictionary = Decor.items.get(aimed_object.trim_prefix("decor|").to_int(), {})
	if it.is_empty():
		return
	if not Shops.has("decor:" + it.type):
		var by: String = Shops.seller("decor:" + it.type)
		say("There is only one of these" if by == "" else "The pattern for this is sold at %s" % Shops.LIST[by].name)
		return
	set_tool(it.type)
	if tool != "":
		_like(it)
		again = true
		_cast("trace")


func _like(it: Dictionary) -> void:
	decor_yaw = it.yaw
	decor_size = it.get("size", 1.0)
	_carry_paint = it.paint


func _place_decor() -> void:
	if _decor.is_empty() or _decor.problem != "":
		return
	var id := Decor.place(tool, _decor.pos, _decor.yaw, _decor.parent, _carry_paint, decor_size)
	edits.note([["decor", id, {}, Edits.state_of("decor", id)]])
	_cast("place")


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
			var g := 0.0 if loose else Decor.STACK_GRID if spot.parent >= 0 else Decor.GRID
			spot.pos = Vector3(snappedf(p.x, g), p.y, snappedf(p.z, g))
			if not loose and spot.parent < 0 and not def.get("floorlike", false):
				_to_the_wall(spot, def)
		"wall":
			var out := Vector3(n.x, 0, n.z).normalized()
			if absf(n.y) > 0.3 or not hit.collider.has_meta("piece_key"):
				spot.problem = "Hang this on a wall"
			spot.yaw = atan2(out.x, out.z)
			if loose:
				spot.pos = p
			else:                              # along the wall, whichever way that goes
				var along := Vector3(out.z, 0, -out.x)
				spot.pos = out * p.dot(out) + along * snappedf(p.dot(along), Decor.GRID) + Vector3(0, snappedf(p.y, Decor.GRID), 0)
			var piece: String = hit.collider.get_meta("piece_key", "")
			if def.has("window") and not loose and Structures.pieces.get(piece, {}).get("type", "").begins_with("wall_window"):
				var wall := Structures.piece_transform(piece, 0)      # curtains find the middle of the window
				out = wall.basis.z * (1.0 if wall.basis.z.dot(camera.global_position - wall.origin) > 0.0 else -1.0)
				spot.normal = out
				spot.yaw = atan2(out.x, out.z)
				spot.problem = ""
				spot.pos = wall.origin + out * WALL_HALF + Vector3(0, def.window, 0)
			spot.pos += out * 0.005
		"ceiling":
			if n.y > -0.7:
				spot.problem = "Hang this from a ceiling"
			spot.pos = p if loose else Vector3(snappedf(p.x, Decor.GRID), p.y, snappedf(p.z, Decor.GRID))
	return spot


## What stands close to a wall stands against it, so that counters and sofas side by side are in line.
func _to_the_wall(spot: Dictionary, def: Dictionary) -> void:
	var turned := Basis(Vector3.UP, spot.yaw)
	var size: Vector3 = def.size * Decor.stretch(tool, decor_size)
	var sides := [[-turned.z, size.z / 2.0]]
	if def.has("corner"):
		sides.append([-turned.x, size.x / 2.0])
	var space := get_world_3d().direct_space_state
	for side: Array in sides:
		var way: Vector3 = side[0]
		var deep: float = def.back * decor_size if def.has("back") else side[1]
		var from: Vector3 = spot.pos + Vector3(0, 0.6, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * (deep + 0.2), AIM_MASK))
		if not hit.is_empty() and hit.collider.has_meta("piece_key") and hit.normal.dot(way) < -0.95:
			spot.pos += way * (from.distance_to(hit.position) - deep - 0.005)


func _paint_aimed(color: String) -> void:
	var done := false
	if aimed_object.begins_with("decor|"):
		var id := aimed_object.trim_prefix("decor|").to_int()
		done = edits.change([["decor", id]], func(): Decor.paint(id, color))
	elif aimed_object.begins_with("piece|"):
		var key := aimed_object.trim_prefix("piece|")
		var all := [[key, aimed_back]]
		if Input.is_key_pressed(KEY_SHIFT) and HouseShape.any(key):
			var house := HouseShape.of(key)
			if house == null:
				say(HouseShape.why)
			else:
				all = house.painted_with(key, aimed_back)
				raising.pieces.hold(all.map(func(a: Array) -> String: return a[0]))
		done = edits.change(all.map(func(a: Array) -> Array: return ["piece", a[0]]), func() -> void:
			for a: Array in all:
				Structures.paint(a[0], color, a[1], paint_low))
		if all.size() > 1:
			raising.pieces.let_rest()
	elif Factory.machines.has(aimed_cell):
		done = edits.change([["machine", aimed_cell]], func(): Factory.paint(aimed_cell, color))
	if done:
		_cast("paint", Color(color.get_slice(":", 0)) if color != "" else Color("cfeaff"))
		if color != "":
			recent_paints.erase(color)
			recent_paints.push_front(color)
			recent_paints.resize(mini(recent_paints.size(), 8))


func _dismantle_aimed() -> void:
	var done: bool
	if aimed_object.begins_with("decor|"):
		var id := aimed_object.trim_prefix("decor|").to_int()
		var with := [["decor", id]]
		for k in with:   # and everything stacked on it
			for child in Decor.children_of(k[1]):
				with.append(["decor", child])
		done = edits.change(with, func(): Decor.remove(id))
	elif aimed_object.begins_with("piece|"):
		# Build pieces are free; no refund.
		var key := aimed_object.trim_prefix("piece|")
		if _carries_machine(key):
			say("Move the machines off it first")
			return
		done = edits.change([["piece", key]], func(): Structures.remove(key))
	elif Factory.MACHINES.get(Factory.machines.get(aimed_cell, {}).get("type", ""), {}).has("fixed"):
		say("That belongs to the town")
		return
	elif Factory.machines.has(aimed_cell) and Factory.pile(aimed_cell)[-1] != aimed_cell:
		say("Take the one on top of it first")
		return
	else:
		done = edits.change(Factory.cells_of(aimed_cell).map(func(c: Vector2i): return ["machine", c]), func(): Factory.dismantle(aimed_cell))
	if done:
		_cast("remove")


func _carries_machine(key: String) -> bool:
	var s := key.split("|")
	if s[0] != "tile" or not DECK_TOP.has(Structures.pieces.get(key, {}).get("type", "")):
		return false
	var top: float = s[2].to_int() * Structures.STOREY + DECK_TOP[Structures.pieces[key].type]
	for i in 4:
		var cell := Vector2i(s[1].to_int() * 2 + i % 2, s[3].to_int() * 2 + i / 2)
		for one: Vector2i in Factory.column(cell):
			if absf(Factory.height_of(one) - top) < 0.1:
				return true
	return false


## What she would pour into a Giving Bowl: potions first, then whatever there's most of; T goes on to the next.
func _offering() -> String:
	var bag := _offerings()
	return "" if bag.is_empty() else bag[_offer % bag.size()]


func _offerings() -> Array:
	var bag: Array = Factory.totals.keys().filter(func(id: String) -> bool: return Factory.gives_back(id) and int(Factory.totals[id]) > 0)
	var first := func(id: String) -> int: return int(Factory.totals[id]) + (1000000 if Factory.ITEMS[id].kind == "potion" else 0)
	bag.sort_custom(func(a: String, b: String) -> bool: return a < b if first.call(a) == first.call(b) else first.call(a) > first.call(b))
	return bag


## Carriages, rafts and trains take her along to any stop they know the way to: the one she looks toward.
func _ride_hint(cell: Vector2i) -> String:
	if driver == null or not aimed_object.begins_with("cell|") or not Factory.machines.has(cell) or (player and aim_point.distance_to(player.global_position) > GATHER_REACH + 3.0):
		return ""
	var to: Vector2i = driver.ride_to(cell)
	if to == Vector2i.MAX:
		return ""
	var by: String = {"carriage": "carriage", "raft": "raft", "rail": "train"}[Factory.MACHINES[Factory.machines[cell].type].courier]
	return "T  Take the %s to %s, %d m %s   ·   " % [by, Factory.title_of(to), int(Factory.way(cell, to)[1]), _compass(Factory.cell_to_world(to) - Factory.cell_to_world(cell))]


static func _compass(d: Vector3) -> String:
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(roundi(atan2(d.x, -d.z) / (PI / 4.0)), 8)]


func _parcel_here() -> bool:
	return aimed_object.begins_with("decor|") and Decor.items.get(aimed_object.trim_prefix("decor|").to_int(), {}).get("type", "") == "bed" and get_tree().get_first_node_in_group("parcel") != null \
		and (player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.0)


func _interact() -> void:
	touched = Time.get_ticks_msec()
	if _parcel_here():   # it lies on the bed: whichever of the two she points at, the parcel comes first
		story_requested.emit("parcel")
		return
	if aimed_object.begins_with("npc|"):
		if player == null or aimed_npc.global_position.distance_to(player.global_position) <= GATHER_REACH:
			if aimed_npc.get("abed") == "bed":
				aimed_npc.wake(player.global_position)
			else:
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
	if aimed_object.begins_with("cable|"):
		if player == null or aim_point.distance_to(player.global_position) <= CableCar.REACH:
			cable.use(aimed_object.trim_prefix("cable|"))
		return
	if aimed_object == "seat|":
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			seat_requested.emit(aimed_seat)
		return
	if aimed_object.begins_with("pet|"):
		if player and aim_point.distance_to(player.global_position) <= GATHER_REACH:
			aimed_pen.use(aimed_object.trim_prefix("pet|").to_int())
		return
	if aimed_object == "cat|":
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			cat.use()
		return
	if aimed_object.begins_with("gloomling|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			gloomlings.use(aimed_object.trim_prefix("gloomling|"))
		return
	if aimed_object.begins_with("cloud|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			cloud.use(aimed_object.trim_prefix("cloud|"))
		return
	if aimed_object.begins_with("hollow|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			hollow.use(aimed_object.trim_prefix("hollow|"))
		return
	if aimed_object.begins_with("far|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.5:
			far_place().use(aimed_object.get_slice("|", 2))
		return
	if aimed_object.begins_with("mere|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH + 1.0:
			mere.use(aimed_object.trim_prefix("mere|"))
		return
	if aimed_object.begins_with("deep|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			deep.use(aimed_object.trim_prefix("deep|"))
		return
	if aimed_object.begins_with("find|"):
		var id := aimed_object.trim_prefix("find|")
		if (player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH) and Finds.take(id):
			var item: String = Finds.item_of(id)
			_fetch(item)
			if item == "diary_page":
				notebook_found.emit("diary_%d" % Finds.count(item, true))
				return
			if item == "old_thing":
				old_found.emit(id.get_slice(":", 1))
				return
			say("A %s! That makes %d of %d. %s" % [Factory.ITEMS[item].name, Finds.count(item, true), Finds.count(item), {"moon_pearl": "Wren would know what to do with it", "lost_goods": "M.F., it says on the side"}.get(item, "Press E on a machine to put it in")])
		return
	if aimed_object.begins_with("bloom|"):
		var patch := aimed_object.trim_prefix("bloom|")
		if (player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH) and Flowers.pick(patch):
			var flower: String = Flowers.flower_of(patch)
			_fetch(flower)
			get_tree().create_timer(1.1).timeout.connect(func(): player.grace("sniff"))
			if Memories.press(flower):
				say("%s. One goes in your scrapbook. It means: %s" % [Factory.ITEMS[flower].name, Flowers.LANGUAGE[flower][2]])
			else:
				say("%s ×%d. Back in the morning" % [Factory.ITEMS[flower].name, Flowers.A_PATCH])
		return
	if aimed_object.begins_with("shop|"):
		if player == null or aim_point.distance_to(player.global_position) <= GATHER_REACH:
			shop_requested.emit(aimed_object.trim_prefix("shop|"))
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
		edits.change([["decor", id]], func(): Decor.remove(id))
		set_tool(it.type)
		_like(it)
		say("Moving %s: place it anywhere" % name_of(it.type))
		_cast("gather")
		return
	if aimed_object.begins_with("piece|"):
		Structures.toggle_door(aimed_object.trim_prefix("piece|"))
		return
	var spot := Factory.cell_to_world(aimed_cell)
	if aimed_object.begins_with("cell|") and Factory.machines.has(aimed_cell):
		var type: String = Factory.machines[aimed_cell].type
		if player != null and aim_point.distance_to(player.global_position) > GATHER_REACH:
			return
		if Input.is_key_pressed(KEY_SHIFT) and _movable(aimed_cell):
			_pick_up(aimed_cell)
			return
		if Factory.MACHINES[type].has("fixed"):
			story_requested.emit("store:list")
		elif Factory.MACHINES[type].has("well"):
			shop_requested.emit(Shops.WELL)
		elif Factory.MACHINES[type].has("gate"):
			Factory.set_gate(aimed_cell, not Factory.machines[aimed_cell].shut)
			say("The gate is shut" if Factory.machines[aimed_cell].shut else "The gate is open")
		elif Factory.MACHINES[type].has("teleport"):
			travel_requested.emit(aimed_cell)
		elif Factory.MACHINES[type].has("gives"):
			var potion := _offering()
			if potion == "":
				say("You have nothing with you to pour")
			else:
				say("You pour in %d %s" % [Factory.give(aimed_cell, potion, 10), Factory.ITEMS[potion].name])
				_cast("offer")
		elif Factory.MACHINES[type].has("capacity") and Input.is_key_pressed(KEY_SHIFT):
			var n := 0
			for id in Factory.machines[aimed_cell].contents.keys():
				n += Factory.take(aimed_cell, id, int(Factory.machines[aimed_cell].contents[id]))
			say("Took %d items into your bag" % n if n > 0 else "It's empty")
		elif Factory.MACHINES[type].has("capacity"):
			storage_requested.emit(aimed_cell)
		elif not Factory.recipes_for(type).is_empty() or Factory.MACHINES[type].has("sorts") or (Factory.takes_charms(aimed_cell) and _charms_about(aimed_cell)):
			recipe_requested.emit(aimed_cell)
		return
	if player and Vector2(spot.x, spot.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) > GATHER_REACH:
		return
	var basket := Fields.spot(aimed_cell)
	if not basket.is_empty():
		var crop: String = Fields.all[basket[0]].crop
		var n := Fields.pick(basket[0], basket[1])
		say("+%d %s" % [n, Factory.ITEMS[crop].name] if n > 0 else "The basket is empty. It fills by itself")
		if n > 0:
			gathered.emit(crop)
			_fetch(crop)
		return
	var id := Factory.gather(aimed_cell)
	if id != "":
		say("+1 %s" % Factory.ITEMS[id].name)
		gathered.emit(id)
		_fetch(id)


## Calls a thing over to her hand.
func _fetch(item: String) -> void:
	if player and Factory.ITEMS.has(item):
		player.fetches = item
		_cast("gather", Color(Factory.ITEMS[item].color).lerp(SpellLight.GLOWS.gather, 0.4))
	else:
		_cast("gather")


## Whether a machine can be picked up and put down elsewhere: not one with things in it, or tied to another.
func _movable(cell: Vector2i) -> bool:
	var m: Dictionary = Factory.machines[cell]
	return not Factory.MACHINES[m.type].has("fixed") and Unlocks.waits_for(m.type) == "" and not m.has("to") and not m.has("from") and (not Factory.MACHINES[m.type].has("capacity") or m.get("contents", {}).values().all(func(n) -> bool: return int(n) <= 0))


## Whether a machine can be turned where it stands: not a post that its rails turn, or one end of a long ribbon.
func _turnable(cell: Vector2i) -> bool:
	var m: Dictionary = Factory.machines.get(cell, {})
	return not m.is_empty() and not Factory.MACHINES[m.type].has("fixed") and not Factory.MACHINES[m.type].has("rails") and not m.has("to") and not m.has("from")


## Turns a machine a quarter round on its own ground, or right round when it is wider than it is deep.
func _turn_round(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	if not m.get("wide", false):
		if edits.change([["machine", cell]], func(): Factory.face(cell, (int(m.dir) + 1) % 4)):
			_cast("trace")
		return
	var state := Edits.state_of("machine", cell)
	var ground := Factory.squares_of(cell)
	var size: Array = Factory.MACHINES[m.type].size
	state.dir = (int(m.dir) + (1 if size[0] == size[1] else 2)) % 4
	for square in ground:
		var to := cell + square - Factory.flat(cell)
		if Factory.ground_of(m.type, to, state.dir).all(func(s: Vector2i) -> bool: return s in ground):
			if edits.change([["machine", cell], ["machine", to]], func():
					Factory.dismantle(cell)
					Edits.put_machine(to, state)):
				_cast("trace")
			return


func _pick_up(cell: Vector2i) -> void:
	if Factory.pile(cell)[-1] != cell:
		say("Take the one on top of it first")
		return
	var state := Edits.state_of("machine", cell)
	if not edits.change([["machine", cell]], func(): Factory.dismantle(cell)):
		return
	set_tool(state.type)
	dir = state.dir
	_moving = state
	_remake_ghost()   # one from before keeps its size
	say("Moving the %s: put it down anywhere" % name_of(state.type))
	_cast("gather")


## Whether a floor is in the way of something `high` that would stand at height `h`.
func _roof_over(cell: Vector2i, h: float, high: float) -> bool:
	var c := Factory.cell_to_world(cell)
	for level in range(floori(h / Structures.STOREY), ceili((h + high) / Structures.STOREY) + 1):
		var type: String = Structures.pieces.get("tile|%d|%d|%d" % [floori(c.x / Structures.TILE), level, floori(c.z / Structures.TILE)], {}).get("type", "")
		if type != "" and level * Structures.STOREY > h + 0.1 and level * Structures.STOREY - 0.2 < h + high:
			return true
	return false


func _physics_process(_delta: float) -> void:
	has_aim = false
	_upon = {}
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
	aimed_cell = Factory.at_point(hit.position - hit.normal * 0.05)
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
	elif hit.collider.has_meta("pet"):
		aimed_object = "pet|%d" % hit.collider.get_meta("pet")
		aimed_pen = hit.collider.get_parent()
	elif hit.collider.has_meta("cat"):
		aimed_object = "cat|"
	elif hit.collider.has_meta("gloomling"):
		aimed_object = "gloomling|" + hit.collider.get_meta("gloomling")
	elif hit.collider.has_meta("cloud"):
		aimed_object = "cloud|" + hit.collider.get_meta("cloud")
	elif hit.collider.has_meta("hollow"):
		aimed_object = "hollow|" + hit.collider.get_meta("hollow")
	elif hit.collider.has_meta("far"):
		aimed_object = "far|" + hit.collider.get_meta("far")
	elif hit.collider.has_meta("mere"):
		aimed_object = "mere|" + hit.collider.get_meta("mere")
	elif hit.collider.has_meta("deep"):
		aimed_object = "deep|" + hit.collider.get_meta("deep")
	elif hit.collider.has_meta("find"):
		aimed_object = "find|" + hit.collider.get_meta("find")
	elif hit.collider.has_meta("bloom"):
		aimed_object = "bloom|" + hit.collider.get_meta("bloom")
	elif hit.collider.has_meta("shop"):
		aimed_object = "shop|" + hit.collider.get_meta("shop")
	elif hit.collider.has_meta("secret"):
		aimed_object = "secret|" + hit.collider.get_meta("secret")
	elif hit.collider.has_meta("cable"):
		aimed_object = "cable|" + hit.collider.get_meta("cable")
	elif hit.collider.has_meta("seat"):
		aimed_object = "seat|"
		aimed_seat = ShopInteriors.seat(hit.collider)
	elif hit.collider.has_meta("decor_id"):
		aimed_object = "decor|%d" % hit.collider.get_meta("decor_id")
	elif hit.collider.has_meta("piece_key"):
		aimed_object = "piece|" + hit.collider.get_meta("piece_key")
		aimed_back = hit.normal.dot(hit.collider.get_parent().global_basis.z) < -0.5
	elif hit.collider.has_meta("cell"):
		var c: Vector2i = hit.collider.get_meta("cell")
		aimed_cell = c
		aimed_object = "cell|%d|%d" % [c.x, c.y]
		if Factory.MACHINES.get(tool, {}).has("stack"):
			_upon = Factory.stack_on(tool, c)
			if _upon.has("cell") and _roof_over(c, _upon.h, float(Factory.MACHINES[tool].stack)):
				_upon = {"roof": true}
		elif tool.begins_with("ribbon"):
			aimed_cell = Factory.pile(c)[0]
	if Factory.MACHINES.has(tool) and not hit.collider.has_meta("cell"):   # by what it would stand on
		var under := _support(aimed_cell)
		if not under.is_empty() and not large():
			aimed_cell = Factory.slot_for(aimed_cell, under.h)
	if is_decor(tool):
		_decor = _decor_spot(hit)
	if is_piece(tool):
		# Nudge off the surface toward the camera: the empty space next to what we're looking at.
		aimed_slot = Structures.target(tool, hit.position + hit.normal * 0.1, slant and tool.begins_with("wall"))
		if aimed_slot.begins_with("diag|") and _drag_from == "":      # at a corner of a house it goes across it
			var other := aimed_slot.left(-1) + ("1" if aimed_slot.ends_with("0") else "0")
			if _cut(other):
				aimed_slot = other
		if tool.begins_with("wall_") and _drag_from == "" and hit.normal.y < 0.5 and Structures.is_wall(aimed_object.trim_prefix("piece|")) and (not slant or aimed_object.begins_with("piece|diag|")):
			aimed_slot = aimed_object.trim_prefix("piece|")   # a window or a door goes into the wall one looks at


func _process(delta: float) -> void:
	_message_timer = maxf(_message_timer - delta, 0.0)
	if _message_timer == 0.0:
		message = ""
	hint = _aim_hint()
	var charm := EverydayMagic.hint(self)
	if charm != "":
		hint = charm if hint.begins_with("LMB") or hint == "" else "%s   ·   %s" % [charm, hint]
	if driver and driver.busy():
		hint = driver.hint()
		return
	if is_instance_valid(Angling.now):
		hint = Angling.now.hint()
		return
	if tool == PAINT:
		var paintable := Structures.pieces.has(aimed_object.trim_prefix("piece|")) or aimed_object.begins_with("decor|") or Factory.machines.has(aimed_cell)
		var face := ""
		if aimed_object.begins_with("piece|") and Structures.is_wall(aimed_object.trim_prefix("piece|")):
			face = " (%s face%s)" % ["back" if aimed_back else "front", ", wainscot" if paint_low else ""]
		hint = "LMB  Paint %s%s   ·   RMB  Clear   ·   T  Colours" % [paint_name(), face] + ("   ·   Shift  The whole house" if aimed_object.begins_with("piece|") and HouseShape.any(aimed_object.trim_prefix("piece|")) else "") if paintable else "Aim at a building or machine to paint it   ·   T  Colours"
	loose = is_decor(tool) and Input.is_key_pressed(KEY_ALT)
	_grid.visible = is_decor(tool) and has_aim and not _decor.is_empty() and not loose
	if _grid.visible:
		var n: Vector3 = _decor.normal
		_grid.basis = Basis(Vector3.UP, _decor.yaw) * Basis(Vector3.RIGHT, PI / 2) if Decor.ITEMS[tool].mount == "wall" else Basis.IDENTITY
		_grid.position = _decor.pos + n * 0.012
	if tool == COPY:
		_show_frame()
		hint = "LMB  Hold and drag over what to copy   ·   Q  Put it away"
	if tool == LAND:
		hint = _land.hint()
	if tool == HOUSE:
		hint = _house.hint()
	if tool == ROOM:
		hint = _rooms.hint()
	if tool in [DORMER, SKYLIGHT]:
		hint = _roof.hint()
	if tool == LINE:
		hint = _line.hint()
	if tool == GARDEN:
		hint = _garden.hint()
	if tool == TOWER:
		hint = _tower.hint()
	if tool == FIELD:
		hint = _field.hint()
	if _ghost == null:
		return
	_ghost.visible = has_aim and (not is_piece(tool) or (aimed_slot != "" and _drag_from == "" and Structures.pieces.get(aimed_slot, {}).get("type", "") != tool))
	if _drag_from != "" and (_is_wall_slot(_drag_from) or (has_aim and aimed_slot != "")):
		hint = _show_drag()
		return
	if is_piece(tool) and aimed_slot == "":
		return
	if _band and _arc_from.is_empty():
		_band.visible = has_aim
	if tool == PASTE and has_aim:
		var to := Blueprint.tile_of(aim_point)
		_ghost.position = Vector3((to.x + 0.5) * Structures.TILE, (_paste_up() + blueprint.level) * Structures.STOREY + 0.02, (to.y + 0.5) * Structures.TILE)
		_ghost.rotation.y = -_turn * PI / 2.0
		var short := not Factory.missing(blueprint.cost()).is_empty()
		for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _ghost_bad if short else _ghost_ok
		hint = "LMB  Put the copy down   ·   R  Turn it   ·   X  Copy something else   ·   Q  Put it away"
		return
	if _lay_from != Vector2i.MAX:
		hint = _show_lay()
		return
	if not has_aim:
		hint = ""
		return
	var problem := _placement_problem()
	if Factory.MACHINES.get(tool, {}).has("rails"):
		_show_rails(problem == "")
		if problem == "" and _band.get_child_count() == 0 and tool == "moonrail_post":
			hint = "LMB  Place it here   ·   Start at a station, then no more than %d m apart" % int(Factory.RAIL_SPAN)
			problem = " "
	if tool == "ribbon_arc":
		if not _arc_from.is_empty():
			_show_band()
		if problem == "":
			hint = "LMB  Choose where it %s   ·   R  Turn   ·   T  Height" % ("starts" if _arc_from.is_empty() else "ends")
			problem = " "
	if problem == "" and tool in RibbonPath.BANDS:
		hint = "LMB  Hold and draw a row, corners and all   ·   R  Turn"
		problem = " "
	elif tool in RibbonPath.BANDS and Factory.machines.has(aimed_cell) and not Factory.machines[aimed_cell].type in RibbonPath.BANDS:
		hint = "LMB  Hold, and draw a ribbon out of the %s%s" % [name_of(Factory.machines[aimed_cell].type), ", any way you like" if Factory.MACHINES[Factory.machines[aimed_cell].type].has("gathers") else ""]
		problem = " "
	hint = hint if problem == " " else "LMB  Place %s   ·   R  Rotate%s" % [name_of(tool), "  (Shift 15°)   ·   Alt  Off the grid%s" % ("" if Decor.sizes(tool) == Vector2.ONE else "   ·   Ctrl + wheel  Size, %d%% now" % roundi(decor_size * 100.0)) if is_decor(tool) else "   ·   Every ribbon in goes behind, the way out is in front" if large() else "   ·   Hats: gold out, lilac in, pink leftovers" if FlowArrows.spares(tool) else "   ·   Hats: gold out, lilac in" if not FlowArrows.ins(tool, dir).is_empty() else "   ·   The gold hat points out" if not FlowArrows.outs(tool, dir).is_empty() else ""] if problem == "" else problem
	if tool == "ribbon_lift" and problem == "":
		hint = "LMB  Place it: takes things %s   ·   T  %s instead   ·   R  Rotate" % (["down", "Up"] if _down else ["up", "Down"])
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Way":
			continue
		(mi as MeshInstance3D).material_override = _ghost_ok if problem in ["", " "] else _ghost_bad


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
		_ghost.basis = Basis(Vector3.UP, _decor.yaw).scaled_local(Decor.stretch(tool, decor_size))
		return _decor.problem
	var flat: bool
	var free: bool
	var cell := aimed_cell
	if is_piece(tool):
		_ghost.transform = Structures.piece_transform(aimed_slot, dir)
		free = Structures.can_place(tool, aimed_slot) or _swaps(aimed_slot)
		flat = not needs_flat(tool) or is_flat(_ghost.transform.origin)
	else:
		var wide := large()
		cell = spot()
		var support := _stand(cell, tool, dir, wide)
		_ghost.position = Factory.cell_to_world(cell) + Vector3(0, support.get("h", aim_point.y if wide else 0.0) + 0.02, 0)
		_ghost.rotation.y = FactoryView.dir_to_yaw(dir)
		free = Factory.can_place(tool, cell, support.get("ground", true), support.get("h", aim_point.y), dir, wide)
		if wide and free and not support.is_empty() and _in_her_way(cell, support.h):
			return "You're standing where it would go. Step back a little"
		if wide and not free and Factory.ground_of(tool, cell, dir).any(func(s: Vector2i) -> bool: return Factory.source_at(s) != ""):
			return "A resource patch is in the way"
		flat = not support.is_empty()
	if not free:
		if is_piece(tool) or Factory.machines.has(cell) or (large() and Factory.MACHINES.has(tool) and not Factory.ground_of(tool, cell, dir).any(Factory.at_home)):
			var there: String = Structures.pieces[aimed_slot].type if is_piece(tool) and Structures.pieces.has(aimed_slot) else ""
			if _upon.has("full"):
				return "That's as high as a pile goes. Start another one beside it"
			if _upon.has("roof"):
				return "There's no room up there. Put it beside this one"
			return "%s   ·   RMB  Take it away" % name_of(there) if there != "" else "Something is already here"
		if Factory.at_home(cell) or large():
			return "This is your home plot. Machines go outside the fence"
		if Fields.at(cell) >= 0:
			return "One of your fields is here. Gatherers go on the round stones beside it"
		if Factory.MACHINES[tool].has("gathers"):
			var wants: Array = Factory.MACHINES[tool].gathers
			return "Put it on a patch of %s" % " or ".join(wants.map(func(i: String) -> String: return Factory.ITEMS[i].name)) if not wants.is_empty() else "Put it on a resource patch"
		return "Resource patches are for gatherers"
	if not flat:
		return "Too steep, or too wet. A foundation will stand here"
	if _upon.has("cell"):
		hint = "LMB  Put it on top   ·   It takes what no longer fits below   ·   R  Rotate"
		return " " if Factory.missing(cost_of(tool)).is_empty() else ""
	if is_piece(tool) and _swaps(aimed_slot):
		hint = "LMB  Change it to %s   ·   RMB  Take it away%s" % [name_of(tool), "" if slant else "   ·   R  Twice to slant it"]
		return " "
	if is_piece(tool) and _is_wall_slot(aimed_slot):
		var turn := "" if not tool.begins_with("wall") else "   ·   R  %s" % ("Turn it round" if dir < 2 else "Straight again" if slant else "Slant it, corner to corner")
		if _cut(aimed_slot):
			if _cut(aimed_slot).trouble != "":
				return _cut(aimed_slot).trouble
			hint = "LMB  Cut this corner off the house" + turn
			return " "
		hint = "LMB  Place %s%s   ·   Hold and draw for a whole row, round corners too" % [name_of(tool), turn]
		return " "
	if is_piece(tool) and _over_stairs(aimed_slot):
		hint = "LMB  Place %s   ·   It will close off the stairs below" % name_of(tool)
		return " "
	if tool in ["stairs", "ramp"]:
		var at := aimed_slot.split("|")
		if DECK_TOP.has(Structures.pieces.get("tile|%s|%d|%s" % [at[1], at[2].to_int() + 1, at[3]], {}).get("type", "")):
			hint = "LMB  Place %s   ·   R  Rotate   ·   Then take out the floor above it, to get up" % name_of(tool)
			return " "
	if tool == "ribbon_arc" and not _arc_from.is_empty():
		var end := _arc_end()
		var long := ArcPath.length(Factory.arc_points(_arc_from.cell, _arc_from.dir, _arc_from.h, end.cell, end.dir, end.h, ARCHES[_arch])) if end.cell != _arc_from.cell else 0.0
		if long < ArcPath.SHORTEST:
			return "Too close to where it starts"
		if long > ArcPath.LONGEST:
			return "Too far: a Soaring Ribbon reaches %d m" % int(ArcPath.LONGEST)
	if Factory.MACHINES.get(tool, {}).get("courier", "") == "raft" and Couriers.water_near(Factory.cell_to_world(aimed_cell)) == Vector3.INF:
		return "Needs deep water close by"
	if Factory.MACHINES.get(tool, {}).has("rails"):
		for path: PackedVector3Array in _rails_to():
			for p in path:
				if p.y < Island.height(p.x, p.z) + 0.5:
					return "The hill is in the way of the rails. Put one closer"
	var missing := Factory.missing(cost_of(tool))
	if not missing.is_empty():
		var parts := []
		for id in missing:
			parts.append("%d %s" % [missing[id], Factory.ITEMS[id].name])
		return "Need %s more" % ", ".join(parts)
	return ""


## Whether there is any shard or sprout to put in a machine, or to take out.
func _charms_about(cell: Vector2i) -> bool:
	var m: Dictionary = Factory.machines[cell]
	return Factory.takes_charms(cell) and (int(m.get("shards", 0)) > 0 or m.get("sprout", false) or int(Factory.totals.get("starshard", 0)) > 0 or int(Factory.totals.get("golden_sprout", 0)) > 0 or not Gloomlings.small_friends().is_empty())


## The machine that gathers something by itself.
static func _gatherer_for(item: String) -> String:
	for id: String in Factory.MACHINES:
		if item in Factory.MACHINES[id].get("gathers", []):
			return "a " + Factory.MACHINES[id].name
	return "a " + Factory.MACHINES.gatherer.name


## What the keys do on whatever the crosshair is on, with no tool out.
func _aim_hint() -> String:
	if dragon and dragon.state == "ridden":
		return dragon.hint()
	if not has_aim:
		return "LMB  Cast spell"
	if aimed_object.begins_with("npc|"):
		return "E  Wake %s gently" % Town.NPCS[aimed_npc.id].name.get_slice(" ", 0) if aimed_npc.get("abed") == "bed" else "E  Talk to %s" % Town.NPCS[aimed_object.trim_prefix("npc|")].name
	if aimed_object == "board|":
		return "E  Read the request board"
	if aimed_object.begins_with("story|"):
		if aimed_object == "story|long_song":
			return long_song.hint()
		if aimed_object == "story|coat":
			return coat.hint()
		if aimed_object.begins_with("story|fount:"):
			return fountain.hint(aimed_object.trim_prefix("story|fount:"))
		if aimed_object.begins_with("story|keep:"):
			return keeping.hint(aimed_object.trim_prefix("story|keep:"))
		if aimed_object.begins_with("story|sup:"):
			return supper.hint(aimed_object.trim_prefix("story|sup:"))
		if aimed_object.begins_with("story|tale:"):
			return tales.hint(aimed_object.trim_prefix("story|tale:"))
		if aimed_object.begins_with("story|person:"):
			return settlers.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|high:"):
			return skyworks.high.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|swan:"):
			return skyworks.dock.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|tram:"):
			return skyworks.tram.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|sky:"):
			return skyworks.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|fest:"):
			return together.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|count:"):
			return CountDay.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|dish:"):
			return kitchen.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|pz:"):
			return plaza.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|lane:"):
			return WeaversLane.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|happen:"):
			return happenings.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|rod:"):
			return landings.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|road:"):
			return travellers.hint(aimed_object.get_slice(":", 1))
		if aimed_object.begins_with("story|store:"):
			return Storehouse.hint()
		if aimed_object.begins_with("story|place:"):
			return gathering.boat.hint() if aimed_object.ends_with(".row") else Gathering.hint(aimed_object.get_slice(":", 1))
		if aimed_object == "story|desk":
			return MayorDesk.hint()
		if aimed_object == "story|stall":
			return "E  Put something out on the stall" if Stall.opened() else "E  Lift the old sheet"
		if aimed_object == "story|stall:box" and Stall.opened():
			return "E  Take the %d coins" % Stall.box if Stall.box > 0 else "Mr Pell's box. Empty for now"
		if aimed_object == "story|townbook":
			return "E  The Town Book"
		if aimed_object == "story|letterbox":
			return "E  Read the letter" if Letters.waiting >= 0 else "Nothing today"
		if aimed_object == "story|parcel":
			return "E  Open the parcel"
		return Chapter.hint(aimed_object.trim_prefix("story|"))
	if _parcel_here():
		return "E  Open the parcel"
	if aimed_object.begins_with("festival|"):
		return Festival.hint(aimed_object.trim_prefix("festival|"))
	if aimed_object.begins_with("secret|"):
		return secrets.hint(aimed_object.trim_prefix("secret|"))
	if aimed_object.begins_with("cable|"):
		return cable.hint(aimed_object.trim_prefix("cable|"))
	if aimed_object == "seat|":
		return "E  Sit"
	if aimed_object.begins_with("pet|"):
		return aimed_pen.hint(aimed_object.trim_prefix("pet|").to_int())
	if aimed_object == "cat|":
		return cat.hint()
	if aimed_object.begins_with("gloomling|"):
		return gloomlings.hint(aimed_object.trim_prefix("gloomling|"))
	if aimed_object.begins_with("cloud|"):
		return cloud.hint(aimed_object.trim_prefix("cloud|"))
	if aimed_object.begins_with("hollow|"):
		return hollow.hint(aimed_object.trim_prefix("hollow|"))
	if aimed_object.begins_with("far|"):
		return far_place().hint(aimed_object.get_slice("|", 2))
	if aimed_object.begins_with("mere|"):
		return mere.hint(aimed_object.trim_prefix("mere|"))
	if aimed_object.begins_with("deep|"):
		return deep.hint(aimed_object.trim_prefix("deep|"))
	if aimed_object.begins_with("bloom|"):
		return "E  Pick the %s" % Factory.ITEMS[Flowers.flower_of(aimed_object.trim_prefix("bloom|"))].name.to_lower()
	if aimed_object.begins_with("find|"):
		if "diary_page" in aimed_object:
			return "E  Read the blue page"
		if "old_thing" in aimed_object:
			return "E  Something very old, with a bit of light in it still"
		return "E  Pick up the %s" % Factory.ITEMS[Finds.item_of(aimed_object.trim_prefix("find|"))].name
	if aimed_object.begins_with("shop|"):
		return "E  Buy and sell at %s" % Shops.LIST[aimed_object.trim_prefix("shop|")].name
	if aimed_object == "caravan|":
		return "E  Trade with the Lantern Caravan"
	if aimed_object.begins_with("decor|"):
		var it: Dictionary = Decor.items.get(aimed_object.trim_prefix("decor|").to_int(), {})
		var use: String = Decor.ITEMS.get(it.get("type", ""), {}).get("use", "")
		if use != "":
			return "E  %s   ·   Shift+E  Pick up to move   ·   T  One more like it   ·   RMB  Remove" % {"sit": "Sit", "sleep": "Lie down for a while" if Town.hour() >= 7.0 and Town.hour() < 19.0 else "Sleep until morning", "dress": "Open the wardrobe", "vanity": "Sit down at the mirror", "bath": "Run a bath", "tea": "Ask somebody to tea", "moment": HomeLife.hint(it.type)}[use]
		return "%s   ·   E  Pick up to move   ·   T  One more like it   ·   RMB  Remove" % name_of(it.get("type", "chair"))
	if aimed_object.begins_with("piece|"):
		var key := aimed_object.trim_prefix("piece|")
		if key == "town":
			return ""
		if String(Structures.pieces.get(key, {}).get("type", "")).begins_with("wall_door"):
			return "E  Open / close"
		if RoofCharm.sloping(key):
			return "LMB  Cast spell   ·   T  Make this roof %s" % RoofCharm.NAMES[(int(Structures.pieces[key].get("pitch", 1)) + 1) % 3]
		return "LMB  Cast spell"
	if Factory.machines.has(aimed_cell):
		var type: String = Factory.machines[aimed_cell].type
		var def: Dictionary = Factory.MACHINES[type]
		var use := ""
		if def.has("fixed"):
			return Storehouse.hint()
		if def.has("well"):
			use = "E  Make a wish%s   ·   " % (" (you have %d)" % Shops.wishes if Shops.wishes > 0 else "")
		elif def.has("brook"):
			var brook := Factory.brook_at(aimed_cell)
			use = "%s%s   ·   " % ["E  Turn the gate   ·   " if def.has("gate") else "", "%s, %d of %d" % [Factory.ITEMS[brook.liquid].name, brook.amount, brook.room] if int(brook.get("amount", 0)) > 0 else "Dry"]
		elif def.has("teleport"):
			use = "E  Travel   ·   "
		elif def.has("gives"):
			var potion := _offering()
			use = "E  Pour in %d %s%s   ·   T  Something else   ·   " % [mini(10, Factory.totals[potion]), Factory.ITEMS[potion].name, ", %s warmth" % Warmth.written(maxf(Warmth.worth(potion) * mini(10, Factory.totals[potion]), 1.0)) if Warmth.at_gate(aimed_cell) else ""] if potion != "" else "Lead a ribbon here, with anything on it   ·   "
		elif def.has("capacity"):
			use = _ride_hint(aimed_cell) + "E  Open   ·   " + ("Shift+E  Take all   ·   " if not _movable(aimed_cell) else "")
		elif def.has("sorts"):
			use = "E  Set filters   ·   "
		elif not Factory.recipes_for(type).is_empty():
			use = "E  Choose recipe   ·   "
		elif _charms_about(aimed_cell):
			use = "E  Shards and helpers   ·   "
		return use + ("R  Turn   ·   " if _turnable(aimed_cell) else "") + ("Shift+E  Move   ·   " if _movable(aimed_cell) else "") + "RMB  Dismantle"
	var basket := Fields.spot(aimed_cell)
	if not basket.is_empty():
		var f: Dictionary = Fields.all[basket[0]]
		var place := Fields.points_of(f)[basket[1]]
		if Factory.machines.has(place):
			return "%s takes the %s from here" % [name_of(Factory.machines[place].type), Factory.ITEMS[f.crop].name]
		var lies := Fields.ripe(f, basket[1])
		return ("E  Take %d %s" % [lies, Factory.ITEMS[f.crop].name] if lies > 0 else "The basket is empty. It fills by itself") + "   ·   Put %s on the round stone, and it does it for you" % _gatherer_for(f.crop)
	if Factory.source_at(aimed_cell) != "":
		var near := player == null or player.global_position.distance_to(Factory.cell_to_world(aimed_cell)) <= GATHER_REACH
		var item: String = Factory.ITEMS[Factory.source_at(aimed_cell)].name
		var by := _gatherer_for(Factory.source_at(aimed_cell))
		return ("E  Gather %s   ·   %s gathers it for you" % [item, by]) if near else ("%s (move closer to gather)" % item)
	return "LMB  Cast spell"
