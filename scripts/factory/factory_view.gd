class_name FactoryView
extends Node3D
## Draws machines (one node each) and belt items (one MultiMesh per item type).
## Machines get a collider so the build ray can aim at them. Solid ones sit on layer 1 so the
## player bumps into them; ribbons sit only on layer 2, which the ray sees but the player doesn't.
## Existing Blender GLBs are used when present; newer machines get a small procedural proxy
## built from Palette primitives so every catalog entry is visible and buildable.

const IDLE_BREW := Color("8dffcf")
const CARGO_MESH := preload("res://scripts/factory/cargo_mesh.gd")
const BADGE_RANGE := 17.0
const SIGN_RANGE := 110.0
const SIGN_AFTER := 6.0       # seconds a machine has to have been stuck
const SIGN_ROUND := 0.5       # seconds to look at them all once
const SIGNS := {"hungry": preload("res://assets/ui/signs/hungry.png"), "full": preload("res://assets/ui/signs/full.png"), "wrong": preload("res://assets/ui/signs/wrong.png")}
const MOVES_WITHIN := 90.0       # farther off the turning of a wheel can't be seen
const THINGS_WITHIN := 140.0     # and a thing on a ribbon is less than a pixel or two
const WORKING := Color("7cc58a")
const BLOCKED := Color("e0668f")
const RESTING := Color("c9b6ff")
const BADGE := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
instance uniform float progress = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = fwidth(r);
	float turn = fract(atan(p.x, -p.y) / TAU);
	vec3 ring = mix(vec3(0.60, 0.50, 0.36), tint.rgb * 0.8, step(turn, progress));
	ALBEDO = mix(vec3(0.74, 0.67, 0.56), ring, smoothstep(0.78 - edge, 0.78, r));
	ALPHA = 1.0 - smoothstep(0.98 - edge, 0.98, r);
}
"""

static var _badge_mesh: QuadMesh

var _machine_nodes: Dictionary = {}  # Vector2i -> Node3D
var _labels: Dictionary = {}         # Vector2i -> its status badge
var _signs := {}                     # Vector2i -> the sign over it, while it is stuck
var _stuck := {}                     # Vector2i -> [why, for how long]
var _round: Array = []               # the machines still to be looked at this time round
var _owed := 0.0
var _item_mm: Dictionary = {}        # item id -> MultiMeshInstance3D
var _bends: Dictionary = {}          # ribbon -> the side it is fed from, +1 right or -1 left, where it turns a corner
static var _bent: Dictionary = {}    # [mesh, where it sat, side] -> the mesh taken round the corner
const FINE_WITHIN := 26.0             # small work on large machines isn't drawn from farther off
var _squares := {}                   # cell -> the squares of what stands there, or stood there just now
static var _joined: Dictionary = {}  # [type, group, side, paint] -> the parts of a machine that keep still, as one mesh
static var _stripped: Dictionary = {} # type -> a machine with those parts joined already, to make others from
var _lively: Dictionary = {}         # cell -> {"spin", "bob", "own"}: the parts of it that move
var _belts: Dictionary = {}          # ribbon -> its machine
var _lanes: Dictionary = {}          # ribbon -> where things on it are, worked out once: see _lane
var _arcs: Dictionary = {}           # Soaring Ribbon cell -> its Curve3D
var _charms: Dictionary = {}         # machine -> the shards going round it and the sprout on top
var _brooms: Dictionary = {}         # Broom Post cell -> its flying broom
var workings := Workings.new()


func _ready() -> void:
	workings.view = self
	add_child(workings)
	Factory.machine_added.connect(_on_added)
	Factory.machine_removed.connect(_on_removed)
	Factory.charmed.connect(_show_charms)
	Factory.rails_changed.connect(func(): _face_rails.call_deferred())
	Factory.lift_turned.connect(_mind_corners)
	Factory.faced.connect(func(cell: Vector2i):
		var node: Node3D = _machine_nodes.get(cell)
		if node:
			var to := node.rotation.y + angle_difference(node.rotation.y, dir_to_yaw(Factory.machines[cell].dir))
			node.create_tween().tween_property(node, "rotation:y", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_mind_corners(cell))
	Factory.titled.connect(func(cell: Vector2i):
		get_tree().set_group("stop_%d_%d" % [cell.x, cell.y], "text", Factory.machines[cell].title))
	Factory.machine_painted.connect(func(cell: Vector2i):
		var paint: String = Factory.machines[cell].get("paint", "")
		_tint(_machine_nodes[cell], Color(paint.get_slice(":", 0)) if paint != "" else Color(0, 0, 0, 0))
		_wear(cell))
	for id in Factory.ITEMS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = CARGO_MESH.for_item(id, Factory.ITEMS[id].color)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_item_mm[id] = mmi


## Models come from tools/blender/make_machines.py. Imported materials are swapped for the
## shared toon ones so machines match the rest of the world.
static func build_machine_mesh(type: String) -> Node3D:
	var path := "res://assets/machines/%s.glb" % type
	if ResourceLoader.exists(path):
		var root: Node3D = load(path).instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if src:
					mi.set_surface_override_material(i, _machine_material(src))
		if type != "cauldron" and Factory.recipes_for(type).any(func(rid: String) -> bool: return Factory.RECIPES[rid]["in"].size() > 1):
			for side in ["right"] if FlowArrows.spares(type) else ["left", "right"]:
				var horn := build_machine_mesh("way_beside_" + side)
				horn.name = "WayBeside" + side
				root.add_child(horn)
		if type == "ribbon_lift":
			turn_lift(root, false)
		elif type.begins_with("ribbon"):
			root.add_child(ManaStream.bed(type))
		return root
	if Factory.MACHINES.get(type, {}).has("brook"):
		return BrookView.sample(type)
	if ResourceLoader.exists("res://assets/sites/%s.glb" % type):   # stops, docks and rail posts
		return _sited(type)
	if type == "ribbon_arc_end":
		return build_machine_mesh("ribbon_arc")
	if type in ["ribbon_mk2", "ribbon_mk3", "ribbon_mk4", "ribbon_mk5", "ribbon_mk6"]:
		return _variant_of("ribbon", type)
	return _procedural_mesh(type)


# ---- Large machines: a model of their own, and ground of several squares about their front one ----

## Whether a machine is built large now. (Those from before keep to one square.)
static func grows(type: String) -> bool:
	return Factory.MACHINES.get(type, {}).has("size") and ResourceLoader.exists("res://assets/machines/%s_large.glb" % type)


## What it's called among the models.
static func look(type: String, wide: bool) -> String:
	return type + "_large" if wide and grows(type) else type


## How far it stretches, across and deep, in metres.
static func spread(type: String, wide: bool) -> Vector2:
	var size: Array = Factory.MACHINES[type].size if wide else [1, 1]
	return Vector2(size[0], size[1]) * Factory.CELL


## The middle of its ground, from the square it is named after; it faces north.
static func middle(type: String, wide: bool) -> Vector3:
	if not wide:
		return Vector3.ZERO
	var far := spread(type, true) / Factory.CELL - Vector2.ONE
	return Vector3(far.x / 2.0 - int(Factory.MACHINES[type].get("front", 0)), 0, far.y / 2.0) * Factory.CELL


## How high it is, and where its badge hangs.
static func tall(type: String, wide: bool) -> float:
	var def: Dictionary = Factory.MACHINES[type]
	return float(def.tall) if wide and def.has("tall") else float(def.get("collider", 1.2))


static func badge_height(type: String, wide: bool) -> float:
	var def: Dictionary = Factory.MACHINES[type]
	return tall(type, true) + 0.2 if wide and def.has("tall") else float(def.get("label_y", float(def.get("collider", 1.2)) + 0.3))


static func turn_lift(node: Node3D, down: bool) -> void:
	for old: String in ["Rise", "Way"]:
		if node.has_node(old):
			node.get_node(old).free()
	for light in ManaStream.lift(3.0, down):
		node.add_child(light)


static func _sited(piece: String) -> Node3D:
	var stand := Couriers.piece(piece)
	for mi: MeshInstance3D in stand.find_children("*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, mi.material_override)
		mi.material_override = null
	return stand


static func _machine_material(source: StandardMaterial3D) -> StandardMaterial3D:
	return Palette.toon(source.albedo_color, 1.0, source.emission_enabled)


static func _variant_of(base: String, type: String) -> Node3D:
	var root: Node3D = load("res://assets/machines/%s.glb" % base).instantiate()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				var mat := _machine_material(src)
				if base == "ribbon" and mi.name.begins_with("TierGem"):
					mat = Palette.toon(Color(ManaStream.DYES[type][0]), 1.0, true)
				mi.set_surface_override_material(i, mat)
	if base == "ribbon":
		root.add_child(ManaStream.bed(type))
	return root


static func _broom() -> Node3D:
	var broom := Node3D.new()
	var stick := _cyl(0.03, 0.03, 1.5, Color("8a5a3a"), Vector3.ZERO)
	stick.rotation.z = PI / 2.0
	broom.add_child(stick)
	var bristles := _cyl(0.05, 0.16, 0.45, Color("e8c060"), Vector3(-0.85, 0, 0))
	bristles.rotation.z = -PI / 2.0
	broom.add_child(bristles)
	broom.add_child(_sphere(0.16, Color("c9a0ff"), Vector3(0.1, -0.2, 0)))
	return broom


static func _mesh(mesh: Mesh, color: Color, pos: Vector3 = Vector3.ZERO, glow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.toon(color, 1.0, glow)
	mi.position = pos
	return mi


static func _box(size: Vector3, color: Color, pos: Vector3, glow: bool = false) -> MeshInstance3D:
	return Palette.plain_box(size, color, pos, glow)


static func _cyl(top: float, bottom: float, height: float, color: Color, pos: Vector3, glow: bool = false) -> MeshInstance3D:
	return Palette.plain_cyl(top, bottom, height, color, pos, glow)


static func _sphere(radius: float, color: Color, pos: Vector3 = Vector3.ZERO, glow: bool = false) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	return _mesh(sm, color, pos, glow)


static func _torus(major: float, minor: float, color: Color, pos: Vector3, glow: bool = false) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = major - minor
	tm.outer_radius = major + minor
	tm.rings = 24
	tm.ring_segments = 10
	return _mesh(tm, color, pos, glow)


static func _spin(node: MeshInstance3D) -> MeshInstance3D:
	node.name = "Spin" + node.name
	return node


static func _bob(node: MeshInstance3D) -> MeshInstance3D:
	node.name = "Bob" + node.name
	node.set_meta("y0", node.position.y)
	return node


static func _procedural_mesh(type: String) -> Node3D:
	var root := Node3D.new()
	var c: Color = Factory.MACHINES.get(type, {}).get("color", Color("d6b3ff"))
	var cream := Color("fff2e0")
	var wood := Color("b98255")
	var stone := Color("b9b4c9")
	var ink := Color("4a3b5c")
	match type:
		"kiln":
			root.add_child(_box(Vector3(1.5, 0.25, 1.5), stone, Vector3(0, 0.125, 0)))
			root.add_child(_box(Vector3(1.25, 0.8, 1.25), c, Vector3(0, 0.65, 0)))
			var dome := _sphere(0.55, c, Vector3(0, 1.35, 0))
			dome.scale = Vector3(1.1, 0.75, 1.1)
			root.add_child(dome)
			root.add_child(_box(Vector3(0.5, 0.42, 0.12), ink, Vector3(0, 0.62, -0.63)))
			root.add_child(_box(Vector3(0.32, 0.22, 0.06), Color("ffb347"), Vector3(0, 0.5, -0.7), true))
			root.add_child(_cyl(0.14, 0.18, 0.7, stone, Vector3(0.42, 1.75, 0.32)))
			root.add_child(_sphere(0.09, Color("ffb347"), Vector3(0.42, 2.12, 0.32), true))
		"carpenter_bench":
			root.add_child(_box(Vector3(1.55, 0.12, 0.85), c, Vector3(0, 0.85, 0)))
			for x in [-0.65, 0.65]:
				for z in [-0.32, 0.32]:
					root.add_child(_box(Vector3(0.12, 0.8, 0.12), wood, Vector3(x, 0.4, z)))
			root.add_child(_box(Vector3(0.55, 0.06, 0.25), Color("e8d2b0"), Vector3(-0.3, 0.94, 0.05)))
			var blade := _torus(0.24, 0.045, Color("dfe8ff"), Vector3(0.38, 1.16, 0), true)
			blade.rotation.x = PI / 2.0
			root.add_child(_spin(blade))
			root.add_child(_box(Vector3(0.5, 0.5, 0.08), stone, Vector3(0, 0.62, -0.4)))
		"spinning_wheel":
			root.add_child(_box(Vector3(1.35, 0.16, 0.7), wood, Vector3(0, 0.3, 0)))
			root.add_child(_box(Vector3(0.12, 1.05, 0.12), wood, Vector3(-0.45, 0.85, 0)))
			root.add_child(_box(Vector3(0.12, 1.05, 0.12), wood, Vector3(0.45, 0.85, 0)))
			var wheel := _torus(0.48, 0.06, c, Vector3(0, 1.05, 0), true)
			wheel.rotation.x = PI / 2.0
			root.add_child(_spin(wheel))
			for i in 4:
				var spoke := _box(Vector3(0.07, 0.85, 0.07), cream, Vector3(0, 1.05, 0))
				spoke.rotation.z = i * PI / 4.0
				root.add_child(spoke)
			root.add_child(_sphere(0.12, cream, Vector3(0, 1.05, 0)))
			root.add_child(_cyl(0.22, 0.28, 0.3, cream, Vector3(0.55, 0.5, 0.18)))
		"ember_hearth":
			root.add_child(_box(Vector3(1.5, 0.3, 1.4), stone, Vector3(0, 0.15, 0)))
			root.add_child(_box(Vector3(1.15, 0.85, 1.05), c, Vector3(0, 0.72, 0)))
			root.add_child(_box(Vector3(0.62, 0.5, 0.12), ink, Vector3(0, 0.62, -0.54)))
			root.add_child(_bob(_box(Vector3(0.42, 0.26, 0.08), Color("ffb347"), Vector3(0, 0.46, -0.62), true)))
			root.add_child(_cyl(0.2, 0.24, 0.7, stone, Vector3(0.35, 1.55, 0.28)))
			root.add_child(_sphere(0.11, Color("ff8a5c"), Vector3(0, 0.72, -0.66), true))
		"loom":
			root.add_child(_box(Vector3(1.5, 0.16, 0.85), wood, Vector3(0, 0.25, 0)))
			for x in [-0.65, 0.65]:
				root.add_child(_box(Vector3(0.13, 1.8, 0.13), wood, Vector3(x, 1.05, 0)))
			root.add_child(_box(Vector3(1.4, 0.13, 0.13), wood, Vector3(0, 1.85, 0)))
			var cloth := _box(Vector3(1.05, 0.95, 0.06), c, Vector3(0, 1.25, -0.05))
			cloth.rotation.x = 0.12
			root.add_child(_bob(cloth))
			var rail := _cyl(0.08, 0.08, 1.15, cream, Vector3(0, 1.83, 0.1))
			rail.rotation.z = PI / 2.0
			root.add_child(rail)
			root.add_child(_box(Vector3(0.7, 0.1, 0.35), cream, Vector3(0, 0.45, -0.15)))
		"dye_vat":
			root.add_child(_cyl(0.72, 0.62, 0.95, stone, Vector3(0, 0.5, 0)))
			root.add_child(_torus(0.72, 0.08, wood, Vector3(0, 0.98, 0)))
			var dye := _cyl(0.62, 0.62, 0.06, c, Vector3(0, 0.99, 0), true)
			root.add_child(_bob(dye))
			var paddle := _box(Vector3(0.07, 1.15, 0.07), wood, Vector3(0.28, 1.2, 0.15))
			paddle.rotation.z = -0.35
			root.add_child(paddle)
			root.add_child(_sphere(0.19, c, Vector3(-0.6, 1.3, -0.15), true))
		"grand_alembic":
			root.add_child(_box(Vector3(1.35, 0.18, 0.95), wood, Vector3(0, 0.42, 0)))
			for x in [-0.55, 0.55]:
				root.add_child(_box(Vector3(0.12, 0.42, 0.12), wood, Vector3(x, 0.21, 0)))
			root.add_child(_sphere(0.5, c, Vector3(-0.15, 1.05, 0), true))
			root.add_child(_cyl(0.11, 0.16, 0.75, Color("d8f3ff"), Vector3(-0.15, 1.68, 0)))
			root.add_child(_torus(0.22, 0.05, Color("e8d2b0"), Vector3(-0.15, 2.02, 0), true))
			var tube := _box(Vector3(0.5, 0.07, 0.07), Color("d8f3ff"), Vector3(0.2, 1.45, 0))
			tube.rotation.z = 0.6
			root.add_child(tube)
			root.add_child(_sphere(0.22, Color("bfe9ff"), Vector3(0.48, 0.78, 0), true))
		"jarring_table":
			root.add_child(_box(Vector3(1.45, 0.12, 0.85), c, Vector3(0, 0.8, 0)))
			for x in [-0.6, 0.6]:
				for z in [-0.3, 0.3]:
					root.add_child(_box(Vector3(0.12, 0.76, 0.12), wood, Vector3(x, 0.38, z)))
			for i in 3:
				var jx := -0.42 + i * 0.42
				root.add_child(_cyl(0.15, 0.15, 0.34, Color("e6f7ff"), Vector3(jx, 1.04, 0.06)))
				root.add_child(_cyl(0.12, 0.12, 0.18, Color("b8ecff"), Vector3(jx, 0.99, 0.06), true))
				root.add_child(_cyl(0.17, 0.17, 0.05, wood, Vector3(jx, 1.24, 0.06)))
			root.add_child(_box(Vector3(0.5, 0.08, 0.3), Color("ffd9a8"), Vector3(0, 0.9, -0.2)))
		"whisking_basin":
			root.add_child(_cyl(0.82, 0.5, 0.5, c, Vector3(0, 0.3, 0)))
			root.add_child(_cyl(0.7, 0.7, 0.06, Color("e8fbff"), Vector3(0, 0.56, 0), true))
			var whisk := _box(Vector3(0.07, 1.1, 0.07), cream, Vector3(0.15, 1.0, 0))
			root.add_child(_spin(whisk))
			root.add_child(_torus(0.18, 0.035, cream, Vector3(0.15, 0.62, 0)))
			root.add_child(_box(Vector3(0.9, 0.1, 0.9), stone, Vector3(0, 0.05, 0)))
			root.add_child(_sphere(0.1, c, Vector3(-0.55, 0.95, -0.3), true))
		"comet_carousel":
			root.add_child(_cyl(0.55, 0.7, 0.28, stone, Vector3(0, 0.14, 0)))
			root.add_child(_cyl(0.13, 0.17, 1.75, wood, Vector3(0, 1.05, 0)))
			for i in 2:
				var ring := _torus(0.62 - i * 0.12, 0.055, c, Vector3(0, 1.25 + i * 0.4, 0), true)
				ring.rotation.z = i * 0.35
				root.add_child(_spin(ring))
			for i in 3:
				var a := i * TAU / 3.0
				root.add_child(_bob(_sphere(0.11, Color("fff0b8"), Vector3(cos(a) * 0.62, 1.46 + i * 0.28, sin(a) * 0.62), true)))
			root.add_child(_sphere(0.16, Color("ffe08a"), Vector3(0, 2.05, 0), true))
		"aether_sieve":
			for x in [-0.55, 0.55]:
				for z in [-0.45, 0.45]:
					root.add_child(_box(Vector3(0.1, 1.35, 0.1), wood, Vector3(x, 0.68, z)))
			root.add_child(_box(Vector3(1.35, 0.12, 1.15), stone, Vector3(0, 1.35, 0)))
			root.add_child(_box(Vector3(1.1, 0.05, 0.9), c, Vector3(0, 1.44, 0), true))
			for i in 3:
				root.add_child(_bob(_sphere(0.08, Color("f0d5ff"), Vector3(-0.35 + i * 0.35, 1.75 + 0.15 * i, -0.15 + i * 0.15), true)))
			root.add_child(_cyl(0.18, 0.18, 0.28, cream, Vector3(0, 0.68, 0)))
		"transmutation_mirror":
			root.add_child(_cyl(0.45, 0.55, 0.25, stone, Vector3(0, 0.12, 0)))
			root.add_child(_box(Vector3(0.15, 0.65, 0.15), c, Vector3(0, 0.55, 0)))
			var frame := _torus(0.52, 0.07, Color("ffe08a"), Vector3(0, 1.4, 0), true)
			frame.rotation.x = PI / 2.0
			frame.scale = Vector3(0.85, 1.0, 1.0)
			root.add_child(frame)
			var glass := _sphere(0.5, Color("cfd6ff"), Vector3(0, 1.4, 0), true)
			glass.scale = Vector3(0.8, 1.0, 0.14)
			root.add_child(_bob(glass))
			root.add_child(_box(Vector3(0.5, 0.08, 0.3), Color("ffe08a"), Vector3(0, 0.28, -0.28)))
		"enchanting_altar":
			root.add_child(_cyl(0.72, 0.82, 0.24, stone, Vector3(0, 0.12, 0)))
			root.add_child(_cyl(0.5, 0.58, 0.5, cream, Vector3(0, 0.5, 0)))
			root.add_child(_torus(0.56, 0.06, c, Vector3(0, 0.78, 0), true))
			var crystal := _sphere(0.3, Color("e6d5ff"), Vector3(0, 1.55, 0), true)
			crystal.scale = Vector3(0.75, 1.45, 0.75)
			root.add_child(_spin(_bob(crystal)))
			for x in [-0.5, 0.5]:
				root.add_child(_cyl(0.06, 0.08, 0.35, cream, Vector3(x, 0.95, -0.25)))
				root.add_child(_sphere(0.08, Color("ffe08a"), Vector3(x, 1.17, -0.25), true))
		"waystone":
			root.add_child(_sited("way_stone"))
			for part: String in ["way_gem", "way_hoop"]:
				for mi: MeshInstance3D in _sited(part).find_children("*", "MeshInstance3D", true, false):
					mi.owner = null
					mi.get_parent().remove_child(mi)
					mi.position = Vector3(0, 2.17, 0)
					root.add_child(_spin(_bob(mi) if part == "way_gem" else mi))
		"giving_bowl":
			root.add_child(_cyl(0.62, 0.78, 0.16, stone, Vector3(0, 0.08, 0)))
			root.add_child(_cyl(0.3, 0.46, 0.34, stone.lightened(0.12), Vector3(0, 0.33, 0)))
			root.add_child(_cyl(0.84, 0.36, 0.38, Color("d9d3e6"), Vector3(0, 0.66, 0)))
			root.add_child(_torus(0.8, 0.07, Color("e8c069"), Vector3(0, 0.86, 0)))
			root.add_child(_cyl(0.72, 0.72, 0.03, c, Vector3(0, 0.86, 0), true))
			root.add_child(_spin(_torus(0.4, 0.025, Color("f4fbff"), Vector3(0, 0.885, 0), true)))
			for i in 8:
				var a := TAU * i / 8.0
				root.add_child(_sphere(0.055, Color("fff0c0"), Vector3(cos(a) * 0.64, 0.68, sin(a) * 0.64), true))
			root.add_child(_bob(_sphere(0.09, Color("c9a6ff"), Vector3(0, 1.2, 0), true)))
		"broom_post":
			root.add_child(_cyl(0.6, 0.7, 0.3, stone, Vector3(0, 0.15, 0)))
			root.add_child(_cyl(0.09, 0.11, 2.2, wood, Vector3(0, 1.4, 0)))
			for z: float in [-0.135, 0.135]:
				root.add_child(_box(Vector3(1.3, 0.42, 0.05), wood, Vector3(0, 1.55, z)))
				root.add_child(_box(Vector3(1.22, 0.34, 0.07), Color("fff4e0"), Vector3(0, 1.55, z)))
			root.add_child(_box(Vector3(1.2, 0.08, 0.8), wood, Vector3(0, 2.2, 0)))
			var roof := _cyl(0.0, 0.85, 0.5, Color("b5654f"), Vector3(0, 2.55, 0))
			roof.scale = Vector3(1, 1, 0.7)
			root.add_child(roof)
			root.add_child(_box(Vector3(0.7, 0.45, 0.5), Color("c98b5a"), Vector3(0.35, 0.55, 0.35)))
			root.add_child(_bob(_sphere(0.1, Color("ffe08a"), Vector3(0, 2.0, 0.45), true)))
			var rest := _broom()
			rest.position = Vector3(-0.3, 2.32, 0)
			root.add_child(rest)
		"crystal_chipper":
			root.add_child(_box(Vector3(1.35, 0.24, 1.35), stone, Vector3(0, 0.12, 0)))
			for i in 3:
				var spike := _cyl(0.04, 0.22, 1.15 - i * 0.18, c, Vector3(-0.35 + i * 0.35, 0.8 - i * 0.06, -0.2 + i * 0.2), true)
				spike.rotation.z = -0.22 + i * 0.22
				root.add_child(_spin(spike))
			root.add_child(_box(Vector3(0.5, 0.3, 0.45), wood, Vector3(0.3, 0.38, -0.3)))
		"dew_collector":
			root.add_child(_cyl(0.7, 0.78, 0.22, stone, Vector3(0, 0.11, 0)))
			root.add_child(_cyl(0.62, 0.62, 0.08, c, Vector3(0, 0.25, 0), true))
			for x in [-0.45, 0.45]:
				root.add_child(_box(Vector3(0.1, 1.35, 0.1), wood, Vector3(x, 0.85, 0)))
			root.add_child(_cyl(0.95, 0.35, 0.35, cream, Vector3(0, 1.55, 0)))
			root.add_child(_cyl(0.55, 0.55, 0.06, Color("d8f3ff"), Vector3(0, 1.75, 0)))
			root.add_child(_bob(_sphere(0.1, Color("bfe9ff"), Vector3(0, 1.3, -0.3), true)))
		"cloud_spinner":
			root.add_child(_box(Vector3(1.1, 0.18, 1.1), stone, Vector3(0, 0.09, 0)))
			root.add_child(_cyl(0.1, 0.14, 1.2, wood, Vector3(0, 0.7, 0)))
			for p in [Vector3(0, 1.45, 0), Vector3(-0.35, 1.3, 0.15), Vector3(0.35, 1.35, -0.1), Vector3(0.05, 1.7, 0.08)]:
				root.add_child(_bob(_sphere(0.36 if p == Vector3(0, 1.45, 0) else 0.26, c, p, true)))
			var spin := _torus(0.55, 0.05, Color("fff0f6"), Vector3(0, 1.45, 0), true)
			root.add_child(_spin(spin))
		"beehive":
			root.add_child(_box(Vector3(1.2, 0.18, 1.2), wood, Vector3(0, 0.09, 0)))
			for i in 4:
				root.add_child(_cyl(0.48 - i * 0.09, 0.52 - i * 0.09, 0.28, c, Vector3(0, 0.33 + i * 0.28, 0), true))
			root.add_child(_sphere(0.22, c, Vector3(0, 1.45, 0), true))
			root.add_child(_box(Vector3(0.22, 0.12, 0.08), ink, Vector3(0, 0.42, -0.5)))
			for i in 3:
				root.add_child(_bob(_sphere(0.055, Color("ffe08a"), Vector3(-0.55 + i * 0.55, 1.15 + 0.15 * (i % 2), -0.35), true)))
		"mushroom_ring":
			for i in 5:
				var a := i * TAU / 5.0
				var pos := Vector3(cos(a) * 0.55, 0, sin(a) * 0.55)
				var h := 0.35 + (i % 2) * 0.18
				root.add_child(_cyl(0.07, 0.09, h, cream, pos + Vector3(0, h * 0.5, 0)))
				var cap := _sphere(0.22 if i % 2 == 0 else 0.17, c, pos + Vector3(0, h + 0.02, 0), true)
				cap.scale = Vector3(1.0, 0.55, 1.0)
				root.add_child(cap)
			root.add_child(_torus(0.55, 0.04, Color("d9ffcf"), Vector3(0, 0.05, 0), true))
		"rain_barrel":
			root.add_child(_cyl(0.52, 0.48, 0.95, wood, Vector3(0, 0.58, 0)))
			for y in [0.32, 0.82]:
				root.add_child(_torus(0.53, 0.045, stone, Vector3(0, y, 0)))
			root.add_child(_cyl(0.44, 0.44, 0.05, c, Vector3(0, 1.07, 0), true))
			root.add_child(_box(Vector3(0.4, 0.3, 0.05), stone, Vector3(0, 0.98, -0.52)))
			root.add_child(_bob(_sphere(0.09, Color("bfe9ff"), Vector3(0, 1.28, 0), true)))
			root.add_child(_sphere(0.18, cream, Vector3(0.5, 0.35, -0.25)))
		"storehouse_hatch":
			root.add_child(Storehouse.hatch())
			root.add_child(_torus(0.27, 0.022, Color("ffe2a0"), Vector3(0, 0.86, -0.03), true))
		"cistern":
			root.add_child(_box(Vector3(1.55, 0.24, 1.45), stone, Vector3(0, 0.12, 0)))
			root.add_child(_cyl(0.68, 0.74, 1.25, c, Vector3(0, 0.85, 0)))
			for y in [0.34, 1.16]:
				root.add_child(_torus(0.72, 0.06, stone, Vector3(0, y, 0)))
			root.add_child(_cyl(0.62, 0.62, 0.06, Color("bfe9ff"), Vector3(0, 1.5, 0), true))
			root.add_child(_box(Vector3(0.16, 0.34, 0.42), Color("e0b487"), Vector3(0, 0.8, -0.76)))
			root.add_child(_bob(_sphere(0.1, Color("d8f3ff"), Vector3(0, 1.72, 0), true)))
		_:
			# Safe generic processor body for any future catalog entry.
			root.add_child(_box(Vector3(1.35, 0.25, 1.35), stone, Vector3(0, 0.125, 0)))
			root.add_child(_box(Vector3(1.05, 0.9, 1.05), c, Vector3(0, 0.7, 0)))
			root.add_child(_cyl(0.42, 0.5, 0.35, cream, Vector3(0, 1.33, 0)))
			root.add_child(_spin(_sphere(0.18, c, Vector3(0, 1.62, 0), true)))
	return root


## One line about what a machine is doing right now: input → output and progress.
static func status_line(cell: Vector2i) -> String:
	var m: Dictionary = Factory.machines[cell]
	var def: Dictionary = Factory.MACHINES[m.type]
	if def.has("gathers"):
		var id: String = Factory.source_at(cell)
		var item_name: String = Factory.ITEMS[id].name if id != "" and Factory.ITEMS.has(id) else "?"
		if m.output != "":
			return "%s ready. %s" % [item_name, way_out(cell)]
		return "Gathering %s  %d%%" % [item_name, int(float(m.timer) / float(def.interval) * 100.0)]
	if def.get("role", "") == "processor":
		if m.recipe != "" and Factory.RECIPES.has(m.recipe):
			var r: Dictionary = Factory.RECIPES[m.recipe]
			var outs := []
			for id in r["out"]:
				outs.append(Factory.ITEMS[id].name)
			return "%s → %s  %d%%" % [inputs_text(r["in"]), " + ".join(outs), int(float(m.timer) / float(r["time"]) * 100.0)]
		if m.output != "":
			return "%s ready. E: take it. %s" % [Factory.ITEMS[m.output].name, way_out(cell)]
		if not m.side.is_empty():
			return "%s waiting to leave on the left" % inputs_text(m.side)
		if not m.in_items.is_empty():
			var needs := Factory.still_needs(cell)
			var stuck := Factory.in_the_way(cell)
			if not stuck.is_empty() and not needs.is_empty():
				var what: String = Factory.ITEMS[stuck[0]].name
				var way := "Lead %s in on its own ribbon, at a purple arrow" % inputs_text(needs)
				if m.selected_recipe == "" and Factory.recipes_for(m.type).size() > 1:
					way = "Press E and choose what it makes. Then it takes in plenty of each"
				elif FlowArrows.open_sides(cell).is_empty():
					way = "Put a chest at the end of that ribbon, facing this machine. A chest hands over only what is needed"
				return "Needs %s. The ribbon %s is full of %s. %s" % [inputs_text(needs), "behind" if stuck[1] == "behind" else "on the " + stuck[1], what, way]
			return "Has %s. Waiting for %s" % [inputs_text(m.in_items), inputs_text(needs)] if not needs.is_empty() else "Holding %s" % inputs_text(m.in_items)
		var why := Factory.waits(cell)
		if why == "wrong" and m.selected_recipe == "":
			var at := Factory.in_the_way(cell)
			return "The ribbon %s brings %s, and nothing here is made from that alone" % ["behind" if at[1] == "behind" else "on the " + at[1], Factory.ITEMS[at[0]].name]
		if why == "hungry" and m.selected_recipe == "":
			return "The ribbon into it is empty. E: make something from your bag"
		return "Nothing in it yet. E: make something from your bag" if m.selected_recipe == "" else "Waiting for %s%s" % [inputs_text(Factory.still_needs(cell)), ". Each can come in on its own ribbon, at the purple arrows" if Factory.still_needs(cell).size() > 1 else ""]
	if def.has("speed"):
		return "Carrying %s" % Factory.ITEMS[m.item].name if m.item != "" else "Empty"
	if def.has("brook"):
		var brook := Factory.brook_at(cell)
		return "%s %d/%d" % [Factory.ITEMS[brook.liquid].name, brook.amount, brook.room] if int(brook.get("amount", 0)) > 0 else "Dry"
	if def.has("fixed"):
		return "Lead a ribbon in here. It takes only what the town needs" if not Factory.asked.is_empty() else "The town needs nothing just now"
	if def.has("well"):
		return "%d things thrown in" % int(m.get("thrown", 0))
	if def.has("gives"):
		return ("%d things given back" if Warmth.at_gate(cell) else "%d things given back · too far from the Moon Gate, or from the old channel in front of the town") % int(m.get("given", 0))
	if def.has("capacity"):
		var those := Factory.pile(cell)
		var filter: String = Factory.machines[those[0]].out_filter
		var out := "everything" if filter == Factory.FILTER_ANY else filter_name(filter).to_lower()
		var here := "%d things, %d of %d slots" % [Factory.held(cell), Factory.slots_used(cell), int(def.slots)]
		if those.size() > 1:
			here += " · %d things in the whole pile" % those.reduce(func(n: int, one: Vector2i) -> int: return n + Factory.held(one), 0)
		return "%s · sends out %s" % [here, out]
	return ""


static func filter_name(value: String) -> String:
	return Factory.ITEMS[value].name if Factory.ITEMS.has(value) else value.capitalize()


static func inputs_text(items: Dictionary) -> String:
	var parts := []
	for id in items:
		if not Factory.ITEMS.has(id):
			parts.append(str(id))
		elif int(items[id]) > 1:
			parts.append("%s ×%d" % [Factory.ITEMS[id].name, int(items[id])])
		else:
			parts.append(Factory.ITEMS[id].name)
	return " + ".join(parts)


## What a machine takes and makes, for the aim readout.
static func recipe_line(cell: Vector2i) -> String:
	var m: Dictionary = Factory.machines[cell]
	var def: Dictionary = Factory.MACHINES[m.type]
	if def.has("gathers"):
		var id: String = Factory.source_at(cell)
		return "Gathers %s %s a minute" % [UiKit.much(Factory.gathered_in_a_minute(m.type, m)), Factory.ITEMS[id].name if id != "" and Factory.ITEMS.has(id) else "?"]
	if def.get("role", "") == "processor":
		var selected: String = m.selected_recipe
		if Factory.RECIPES.has(m.recipe if m.recipe != "" else selected):
			return "In a minute: %s" % minute_text(m.recipe if m.recipe != "" else selected, m)
		return "E: make from your bag, or choose what ribbons make · by-products %s · " % ("come out in front, beside it" if m.get("wide", false) else "exit left") + ("Automatic" if selected == "" else recipe_summary(selected))
	if def.has("teleport"):
		return "E: travel to another waystone"
	if def.has("gives"):
		return "Takes anything from a ribbon and gives it back · what took more making is warmer"
	if def.has("sorts"):
		return "E: set filters · Fwd %s · Left %s · Right %s" % [filter_name(m.filters[0]), filter_name(m.filters[1]), filter_name(m.filters[2])]
	if m.type == "ribbon_splitter" or m.type == "ribbon_merger":
		return "Merges items from behind, left and right" if m.type == "ribbon_merger" else "Routes items forward, left and right in turn"
	if def.has("lift"):
		return "Takes things %s · T: turn it %s" % (["down", "up"] if Factory.lift_span(cell)[1] < Factory.lift_span(cell)[0] else ["up", "down"])
	if def.has("speed"):
		return "Carries up to %s things a minute" % UiKit.much(float(def.speed) * 60.0)
	if def.get("category", "") == "storage":
		var those := Factory.pile(cell)
		var more := " · %d in this pile, filled from the bottom up" % those.size() if those.size() > 1 else " · Another can stand on top"
		if def.has("accepts_kind"):
			return "E: open · Shift+E: take all · takes %ss only%s" % [def.accepts_kind, more]
		return "E: open · Shift+E: take all%s" % more
	return ""


## What to do about something that can't leave.
static func way_out(cell: Vector2i) -> String:
	return "The way out is full: give it more room at the far end" if Factory.machines.has(Factory.beside(cell, Factory.machines[cell].dir)) else "Lead a ribbon out"


static func minute_text(recipe_id: String, m := {}) -> String:
	var sides := Factory.in_a_minute(recipe_id, m).map(func(side: Dictionary) -> String:
		return " + ".join(side.keys().map(func(id: String) -> String: return "%s %s" % [UiKit.much(side[id]), Factory.ITEMS[id].name])))
	return "%s → %s" % sides


static func recipe_summary(recipe_id: String) -> String:
	var recipe: Dictionary = Factory.RECIPES[recipe_id]
	var line := "%s → %s" % [inputs_text(recipe["in"]), inputs_text(recipe["out"])]
	if recipe.has("byproduct"):
		line += " (+%s)" % inputs_text(recipe.byproduct)
	return line


static func dir_to_yaw(dir: int) -> float:
	return -dir * PI / 2.0


func _on_added(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	var def: Dictionary = Factory.MACHINES.get(m.type, {})
	var wide: bool = m.get("wide", false)
	var middle := middle(m.type, wide)
	var node := _made(look(m.type, wide)) if not def.has("brook") else Node3D.new()   # pipes are drawn by BrookView
	node.position = Factory.cell_to_world(cell) + Vector3.UP * float(m.h)
	node.rotation.y = dir_to_yaw(m.dir)
	var height := tall(m.type, wide)
	var body := StaticBody3D.new()
	body.set_meta("cell", cell)
	if m.type.begins_with("ribbon") or def.has("brook"):
		body.collision_layer = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var stretch := spread(m.type, wide)
	box.size = Vector3(stretch.x - Factory.CELL * 0.15, height, stretch.y - Factory.CELL * 0.15)
	shape.shape = box
	shape.position = middle + Vector3(0, height * 0.5, 0)
	body.add_child(shape)
	node.add_child(body)
	if def.has("label_y") or def.get("role", "") == "processor":
		var badge := _make_badge()
		badge.position = middle + Vector3(0, badge_height(m.type, wide) + 0.2, 0)
		node.add_child(badge)
		_labels[cell] = badge
	if m.has("to"):
		_arcs[cell] = _hang_arc(node, cell, m)
	_stones(node, cell, m)
	if m.has("title"):
		_name_board(node, cell, m, def)
	add_child(node)
	_machine_nodes[cell] = node
	_squares[cell] = Factory.squares_of(cell)
	_lively[cell] = _moving_parts(node, m.type)
	if def.has("speed"):
		_belts[cell] = m
	_mind_corners(cell)
	if m.has("rails"):
		_face_rails.call_deferred()
	if m.has("shards") or m.has("sprout"):
		_show_charms(cell)
	if m.get("paint", "") != "":
		_tint(node, Color(String(m.paint).get_slice(":", 0)))
		_wear(cell)


## A stop's name: on its own two boards, or over it where there is no post to nail them to.
func _name_board(node: Node3D, cell: Vector2i, m: Dictionary, def: Dictionary) -> void:
	var sides := [0.0, PI] if m.type == "broom_post" else [0.0]
	for yaw: float in sides:
		var words := Label3D.new()
		words.name = "Title"
		words.text = m.title
		words.pixel_size = 0.0032
		words.font_size = 48
		words.modulate = Color("5a3d5c")
		words.outline_size = 0
		words.visibility_range_end = 32.0
		if sides.size() == 2:
			words.width = 370.0
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.line_spacing = -10.0
			words.font_size = 40
			words.position = Vector3(0, 1.55, 0.175).rotated(Vector3.UP, yaw)
			words.rotation.y = yaw
		else:
			words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			words.outline_size = 14
			words.outline_modulate = Color("fff4e0")
			words.position.y = float(def.get("label_y", 2.4)) + 0.75
		words.add_to_group("stop_%d_%d" % [cell.x, cell.y])
		node.add_child(words)


# ---- One mesh for all of a machine that keeps still, shared by every machine like it ----

## Which part of a machine a mesh moves with: "" for what keeps still, or null when it goes its own way.
static func _group_of(mi: Node, root: Node) -> Variant:
	var at := mi
	while at != root:
		var called := String(at.name)
		if called.begins_with("Spin") or called.begins_with("Bob") or called in ["Sprout", "Bubbles", "Fine"]:
			return called
		if called.begins_with("TableCrystal") or called == "Brew":
			return null
		at = at.get_parent()
	return ""


static func _groups(root: Node3D) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var group: Variant = _group_of(mi, root)
		if group != null and mi.mesh:
			if not out.has(group):
				out[group] = []
			out[group].append(mi)
	return out


## With `lit`, what glows keeps a surface and a material of its own, so it can be put out.
static func _join(parts: Array, onto: Node3D, lit := false) -> ArrayMesh:
	var plain := []
	var crafted := []
	var others := {}
	for mi: MeshInstance3D in parts:
		var at := Transform3D()
		var up: Node = mi
		while up != onto:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if not others.has(mat):
				others[mat] = SurfaceTool.new()
			others[mat].append_from(Near.ready(mi.mesh), i, at)
	for mat: Material in others.keys():
		var glows: bool = mat is StandardMaterial3D and mat.emission_enabled and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		var dull: bool = lit and mat is StandardMaterial3D and not mat.emission_enabled and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_texture == null
		if not dull and not Palette.is_plain(mat) and (lit or not glows):
			if lit:   # its corners say what it's made of, which is no colour
				var bare: Array = others[mat].commit_to_arrays()
				bare[Mesh.ARRAY_COLOR] = null
				others[mat] = SurfaceTool.new()
				others[mat].create_from_arrays(bare)
			continue
		var arrays: Array = others[mat].commit_to_arrays()
		if arrays[Mesh.ARRAY_COLOR] != null and arrays[Mesh.ARRAY_TEX_UV] != null:
			crafted.append([arrays, mat.albedo_color, glows])
			others.erase(mat)
		elif not glows:
			plain.append([arrays, mat.albedo_color])
			others.erase(mat)
	var mesh := ArrayMesh.new()
	if not plain.is_empty():
		Palette.add_plain_surface(mesh, plain)
	if not crafted.is_empty():
		Palette.add_craft_surface(mesh, crafted)
	for mat: Material in others:
		others[mat].set_material(mat)
		others[mat].commit(mesh)
	return Palette.with_lods(mesh)


static func _joined_mesh(type: String, group: String, side: int, paint: String) -> ArrayMesh:
	var key := [type, group, side, paint]
	if not _joined.has(key):
		var whole := build_machine_mesh(type)
		if type == "ribbon_lift":
			turn_lift(whole, side < 0)
		elif side != 0:
			bend(whole, side)
		if paint != "":
			_tint(whole, Color(paint.get_slice(":", 0)))
		var groups := _groups(whole)
		for name: String in groups:
			_joined[[type, name, side, paint]] = _join(groups[name], whole.get_node(name) if name != "" else whole)
		whole.free()
	return _joined[key]


## A new machine with its still parts joined.
static func _made(type: String) -> Node3D:
	if not _stripped.has(type):
		var node := build_machine_mesh(type)
		var from := node.scene_file_path
		var groups := _groups(node)
		for name: String in groups:
			var onto: Node3D = node.get_node(name) if name != "" else node
			var mesh := _joined_mesh(type, name, 0, "")
			for i in range(groups[name].size() - 1, -1, -1):
				var mi: MeshInstance3D = groups[name][i]
				if mi == onto or mi.get_child_count() > 0:
					mi.mesh = null
				else:
					mi.free()
			var one: MeshInstance3D = onto as MeshInstance3D
			if one == null:
				one = MeshInstance3D.new()
				one.name = "Joined"
				onto.add_child(one)
			one.mesh = mesh
			for i in one.get_surface_override_material_count():      # the joined mesh has its own
				one.set_surface_override_material(i, null)
			one.material_override = null
			if name == "Fine":
				one.visibility_range_end = FINE_WITHIN
				one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			one.set_meta("joined", name)
		_stripped[type] = [node, from]
	var made: Node3D = _stripped[type][0].duplicate(0)
	made.scene_file_path = _stripped[type][1]
	for part in made.find_children("*", "", true, false):
		part.owner = made
	return made


## Puts the joined parts of a machine in the paint and round the corner they should be.
func _wear(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	for mi: MeshInstance3D in _machine_nodes[cell].find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("joined"):
			mi.mesh = _joined_mesh(look(m.type, m.get("wide", false)), mi.get_meta("joined"), int(_bends.get(cell, 0)), m.get("paint", ""))
		elif mi.name == "Stones" and m.type != "ribbon_lift":
			bend(mi, int(_bends.get(cell, 0)))
	_lively[cell].erase("held")   # so a cauldron's brew takes its own colour again


static func _moving_parts(node: Node3D, type: String) -> Dictionary:
	var out := {"spin": [], "bob": [], "own": []}
	for child in node.get_children():
		if child is Node3D and child.name.begins_with("Spin"):
			out.spin.append(child)
		elif child is Node3D and child.name.begins_with("Bob"):
			child.set_meta("y0", child.position.y)
			out.bob.append(child)
	match type:
		"gatherer", "gatherer_mk2", "gatherer_mk3":
			if node.has_node("Sprout"):
				out.own.append(node.get_node("Sprout"))
		"cauldron":
			for part: String in ["Brew", "Bubbles"]:
				if node.has_node(part):
					out.own.append(node.get_node(part))
		"alchemy_table":
			out.own = node.find_children("TableCrystal*", "MeshInstance3D", true, false)
	return {} if out.spin.is_empty() and out.bob.is_empty() and out.own.is_empty() else out


## Where the ground falls away under a machine it stands on a few courses of stone.
func _stones(node: Node3D, cell: Vector2i, m: Dictionary) -> void:
	var ground := Island.lie(Factory.cell_to_world(cell))
	var wide_one: bool = m.get("wide", false)
	if wide_one:
		for square in Factory.squares_of(cell):
			var lie := Island.lie(Factory.cell_to_world(square))
			ground = Vector2(maxf(ground.x, lie.x), minf(ground.y, lie.y))
	if Factory.MACHINES[m.type].has("anywhere") or absf(ground.x - float(m.h)) > 0.05 or ground.x - ground.y < 0.12:
		return
	var thin: bool = m.type.begins_with("ribbon")
	var deep := ground.x - ground.y + 0.25
	var wide := 0.7 if thin else Factory.CELL * 0.96
	var size := Vector3(wide, deep, wide if not thin else Factory.CELL * 0.98)
	if wide_one:
		var stretch := spread(m.type, true) - Vector2.ONE * 0.08
		size = Vector3(stretch.x, deep, stretch.y)
	var base := Palette.plain_box(size, Color("b9b0c4"), middle(m.type, wide_one) + Vector3(0, -deep / 2.0 + 0.01, 0))
	base.material_override = Motifs.material("brick", Color("b9b0c4"), Color("ece4f0"))
	base.name = "Stones"
	node.add_child(base)


## Turns posts and stations so that their rails go straight through them.
func _face_rails() -> void:
	for cell: Vector2i in _machine_nodes:
		var on := Factory.rails_of(cell)
		if on.is_empty():
			continue
		var way := Factory.rail_top(on[0]) - Factory.rail_top(cell)
		if on.size() == 2:
			way = Factory.rail_top(on[0]) - Factory.rail_top(on[1])
		_machine_nodes[cell].rotation.y = atan2(way.x, way.z)


## Paint keeps a machine's shading and detail: every part leans most of the way to the colour.
## A transparent colour clears the paint. Each part remembers its own material for that.
static func _tint(node: Node3D, color: Color) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("joined") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var meta := "unpainted_%d" % i
			if not mi.has_meta(meta):
				mi.set_meta(meta, mi.get_active_material(i))
			var light := mi.get_meta(meta) as ShaderMaterial
			if light and light.get_shader_parameter("one") != null:
				mi.set_surface_override_material(i, light if color.a == 0.0 else ManaStream.dyed(light, color))
				continue
			var own: BaseMaterial3D = mi.get_meta(meta) as BaseMaterial3D
			if own == null:
				continue
			if color.a == 0.0:
				mi.set_surface_override_material(i, own)
				continue
			var mat := own.duplicate() as BaseMaterial3D
			mat.albedo_color = own.albedo_color.lerp(color, 0.7)
			mi.set_surface_override_material(i, mat)


## Brooms in flight follow an arc between their posts.
func _fly_brooms() -> void:
	for cell in _brooms.keys():
		if not Factory.machines.has(cell) or float(Factory.machines[cell].get("trip", -1.0)) < 0.0:
			_brooms[cell].queue_free()
			_brooms.erase(cell)
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		if float(m.get("trip", -1.0)) < 0.0 or m.type != "broom_post":
			continue
		var dest := Factory.link_of(cell)
		if dest == cell:
			continue
		if not _brooms.has(cell):
			var broom := _broom()
			broom.scale = Vector3.ONE * 2.4
			add_child(broom)
			_brooms[cell] = broom
		var a := Factory.cell_to_world(cell) + Vector3.UP * (float(m.h) + 2.4)
		var b := Factory.cell_to_world(dest) + Vector3.UP * (Factory.height_of(dest) + 2.4)
		var k: float = clampf(m.trip, 0.0, 1.0)
		var p := a.lerp(b, k) + Vector3.UP * sin(PI * k) * clampf(a.distance_to(b) * 0.15, 6.0, 40.0)
		var node: Node3D = _brooms[cell]
		node.position = p
		node.rotation.y = atan2(-(b.z - a.z), b.x - a.x)


## A round picture over a machine: what it is busy with, and a ring that fills as it works.
func _make_badge() -> MeshInstance3D:
	if _badge_mesh == null:
		_badge_mesh = QuadMesh.new()
		_badge_mesh.size = Vector2(0.62, 0.62)
		var look := ShaderMaterial.new()
		look.shader = Shade.of(BADGE)
		_badge_mesh.material = look
	var badge := MeshInstance3D.new()
	badge.mesh = _badge_mesh
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.visible = false
	var icon := Sprite3D.new()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.pixel_size = 0.0026
	icon.render_priority = 1
	icon.modulate = Color(0.82, 0.82, 0.82)
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.add_child(icon)
	return badge


## What a waiting machine has of each thing it needs, when that's more than one: [[item id, has, needs], ...].
static func parts_of(cell: Vector2i) -> Array:
	var m: Dictionary = Factory.machines[cell]
	if Factory.MACHINES[m.type].get("role", "") != "processor" or m.recipe != "" or m.output != "" or not m.side.is_empty():
		return []
	var lacks := Factory.still_needs(cell)
	if lacks.is_empty() or (m.selected_recipe == "" and m.in_items.is_empty()):
		return []
	var out := []
	for id: String in Factory.RECIPES[m.selected_recipe]["in"] if m.selected_recipe != "" else m.in_items.merged(lacks):
		var has := int(m.in_items.get(id, 0))
		out.append([id, has, has + int(lacks.get(id, 0)) if lacks.has(id) else mini(has, int(Factory.RECIPES[m.selected_recipe]["in"][id])) if m.selected_recipe != "" else has])
	return out if out.size() > 1 else []


## Those, in a row over its badge, each with how many there are.
func _show_parts(badge: Node3D, parts: Array) -> void:
	while badge.get_child_count() < 1 + parts.size() * 2:
		var one := Sprite3D.new()
		one.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		one.pixel_size = 0.0021
		one.render_priority = 2
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		badge.add_child(one)
		var much := Label3D.new()
		much.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		much.font = UiKit.body_font()
		much.font_size = 64
		much.outline_size = 22
		much.outline_modulate = Color("2a1c40")
		much.pixel_size = 0.0030
		much.render_priority = 4
		much.outline_render_priority = 3
		badge.add_child(much)
	for i in (badge.get_child_count() - 1) / 2:
		var one: Sprite3D = badge.get_child(1 + i * 2)
		var much: Label3D = badge.get_child(2 + i * 2)
		one.visible = i < parts.size()
		much.visible = one.visible
		if not one.visible:
			continue
		var there: bool = parts[i][1] >= parts[i][2]
		var x := (i - (parts.size() - 1) / 2.0) * 0.66
		one.texture = UiKit.item_icon(parts[i][0])
		one.offset = Vector2(x / one.pixel_size, 0.62 / one.pixel_size)
		one.modulate = Color(0.9, 0.9, 0.9) if there else Color(0.72, 0.62, 0.72, 0.85)
		much.text = "%d/%d" % [parts[i][1], parts[i][2]]
		much.offset = Vector2(x / much.pixel_size, 0.36 / much.pixel_size)
		much.modulate = Color("c9f5c0") if there else Color("ffb3cd")


## What a machine's badge shows: [item id, how far along 0..1, ring colour], or [] for none.
static func badge_of(cell: Vector2i) -> Array:
	var m: Dictionary = Factory.machines[cell]
	var def: Dictionary = Factory.MACHINES[m.type]
	if def.has("gathers"):
		var id: String = Factory.source_at(cell)
		if not Factory.ITEMS.has(id):
			return []
		return [id, 1.0, BLOCKED] if m.output != "" else [id, float(m.timer) / float(def.interval), WORKING]
	if def.get("role", "") == "processor":
		if Factory.RECIPES.has(m.recipe):
			var r: Dictionary = Factory.RECIPES[m.recipe]
			return [r["out"].keys()[0], float(m.timer) / float(r["time"]), WORKING]
		if m.output != "":
			return [m.output, 1.0, BLOCKED]
		if not m.side.is_empty():
			return [m.side.keys()[0], 1.0, BLOCKED]
		if not m.in_items.is_empty():
			var needs := Factory.still_needs(cell)
			if not needs.is_empty() and not Factory.in_the_way(cell).is_empty():
				return [needs.keys()[0], 1.0, BLOCKED]
			return [m.in_items.keys()[0], 0.0, RESTING]
		if m.selected_recipe != "":
			return [Factory.RECIPES[m.selected_recipe]["out"].keys()[0], 0.0, RESTING]
		return []
	if def.has("capacity"):
		var those := Factory.pile(cell)
		if those[-1] != cell:      # what is on top shows it for all of them
			return []
		var held := {}
		var used := 0
		var slots := 0
		for one in those:
			used += Factory.slots_used(one)
			slots += int(Factory.MACHINES[Factory.machines[one].type].slots)
			for id: String in Factory.machines[one].contents:
				held[id] = int(held.get(id, 0)) + int(Factory.machines[one].contents[id])
		var most := ""
		for id: String in held:
			if held[id] > 0 and (most == "" or held[id] > held[most]):
				most = id
		return [most, float(used) / float(slots), RESTING] if most != "" else []
	return []


func _show_badges(t: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for cell in _labels:
		var badge: MeshInstance3D = _labels[cell]
		var state := badge_of(cell) if Factory.machines.has(cell) and cam.global_position.distance_to(badge.global_position) < BADGE_RANGE else []
		badge.visible = not state.is_empty()
		if state.is_empty():
			continue
		_show_parts(badge, parts_of(cell))
		var icon: Sprite3D = badge.get_child(0)
		icon.texture = UiKit.item_icon(state[0])
		badge.set_instance_shader_parameter("progress", clampf(state[1], 0.0, 1.0))
		badge.set_instance_shader_parameter("tint", state[2].lerp(Color("ffe3a0"), 0.5 + 0.5 * sin(t * 4.0)) if state[2] == BLOCKED else state[2])


## Looks at the machines a few at a time, and hangs a sign over those that have been stuck for a while. It keeps
## its size from far off, so a workshop can be read from a broom.
func _show_signs(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_owed += delta * maxf(_labels.size(), 1.0) / SIGN_ROUND
	while _owed >= 1.0:
		_owed -= 1.0
		if _round.is_empty():
			_round = _labels.keys()
			if _round.is_empty():
				break
		_look_at(_round.pop_back())
	for cell: Vector2i in _signs:
		var sign: Sprite3D = _signs[cell]
		var far := cam.global_position.distance_to(sign.global_position)
		sign.visible = far < SIGN_RANGE and Settings.values.stuck_signs
		sign.scale = Vector3.ONE * clampf(far / 16.0, 0.42, 3.6)


func _look_at(cell: Vector2i) -> void:
	if not Factory.machines.has(cell) or not _labels.has(cell):
		_stuck.erase(cell)
		return
	var why := Factory.trouble(cell)
	var was: Array = _stuck.get(cell, ["", 0.0])
	_stuck[cell] = [why, float(was[1]) + SIGN_ROUND if why == was[0] else 0.0]
	if why == "" or _stuck[cell][1] < SIGN_AFTER:
		if _signs.has(cell):
			_signs[cell].queue_free()
			_signs.erase(cell)
		return
	if not _signs.has(cell):
		var sign := Sprite3D.new()
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.pixel_size = 0.0048
		sign.render_priority = 5
		sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign.position = _labels[cell].position + Vector3(0, 0.95, 0)
		_machine_nodes[cell].add_child(sign)
		_signs[cell] = sign
	_signs[cell].texture = SIGNS[why]


## The band of a Soaring Ribbon, with the crystals that hold it up; the ray can find it all along.
func _hang_arc(node: Node3D, cell: Vector2i, m: Dictionary) -> Curve3D:
	var path := Factory.arc_points(cell, m.dir, m.h, Vector2i(m.to[0], m.to[1]), m.to_dir, m.to_h, m.arch)
	var band := ManaStream.high(path)
	band.name = "Band"
	band.top_level = true
	node.add_child(band)
	var body := StaticBody3D.new()
	body.set_meta("cell", cell)
	body.collision_layer = 2
	body.top_level = true
	node.add_child(body)
	for i in range(1, path.size() - 2, 2):
		var a := path[i]
		var b := path[mini(i + 2, path.size() - 1)]
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.0, 0.3, a.distance_to(b))
		shape.transform = Transform3D(Basis.looking_at(b - a), (a + b) / 2.0)
		body.add_child(shape)
	var curve := Curve3D.new()
	for p in path:
		curve.add_point(p)
	return curve


## Starshards going round a machine, and a Golden Sprout over it.
func _show_charms(cell: Vector2i) -> void:
	if _charms.has(cell):
		_charms[cell].queue_free()
		_charms.erase(cell)
	var m: Dictionary = Factory.machines[cell]
	var shards := int(m.get("shards", 0))
	if not _machine_nodes.has(cell) or (shards == 0 and not m.get("sprout", false)):
		return
	var ring := Node3D.new()
	var wide: bool = m.get("wide", false)
	var high := tall(m.type, wide)
	var stretch := spread(m.type, wide)
	var out := (stretch.x + stretch.y) * 0.2625
	ring.position = middle(m.type, wide) + Vector3(0, high * 0.62, 0)
	for i in shards:
		var a := i * TAU / shards
		for up: float in [1.0, -1.0]:
			var gem := _cyl(0.0, 0.10, 0.22, Color("9fc4ff"), Vector3(cos(a) * out, up * 0.11, sin(a) * out), true)
			gem.rotation.x = 0.0 if up > 0.0 else PI
			ring.add_child(gem)
	if m.get("sprout", false):
		for side: float in [-1.0, 1.0]:
			var leaf := _sphere(0.15, Color("ffd34d"), Vector3(side * 0.13, high * 0.38 + 0.34, 0), true)
			leaf.scale = Vector3(1.2, 0.35, 0.7)
			leaf.rotation.z = side * 0.5
			ring.add_child(leaf)
		ring.add_child(_cyl(0.02, 0.025, 0.24, Color("d9a51f"), Vector3(0, high * 0.38 + 0.18, 0), true))
	_machine_nodes[cell].add_child(ring)
	_charms[cell] = ring


## Ribbons beside a change may now turn a corner, or go straight on again.
func _mind_corners(cell: Vector2i) -> void:
	var about := []
	for square: Vector2i in _squares.get(cell, [Factory.flat(cell)]):
		for d: Vector2i in [Vector2i.ZERO] + Factory.DIRS:
			for c: Vector2i in Factory.column(square + d):
				if not c in about:
					about.append(c)
	if not Factory.machines.has(cell):
		_squares.erase(cell)
	for c: Vector2i in about:
		_lanes.erase(c)
		if Factory.machines.has(c) and Factory.machines[c].type in RibbonPath.BANDS and _machine_nodes.has(c):
			var side := corner_of(c)
			if side != int(_bends.get(c, 0)):
				_bends[c] = side
				_wear(c)
		elif Factory.machines.has(c) and Factory.MACHINES[Factory.machines[c].type].has("lift") and _machine_nodes.has(c):
			var span := Factory.lift_span(c)
			var side := -1 if span[1] < span[0] else 0
			if side != int(_bends.get(c, 0)):
				_bends[c] = side
				_wear(c)
			for part: Node3D in _machine_nodes[c].find_children("Joined", "", false, false) + _machine_nodes[c].find_children("Spin*", "", false, false):
				part.position.y = minf(span[0], span[1]) - Factory.height_of(c)
				part.scale.y = absf(span[1] - span[0]) / 3.0


## Which side a ribbon is fed from when that is the only thing feeding it: +1 right, -1 left, 0 for none.
static func corner_of(cell: Vector2i) -> int:
	var d := int(Factory.machines[cell].dir)
	var fed := []
	for k: int in [1, 2, 3]:
		var from := Factory.feeder(cell, (d + k) % 4)
		if Factory.machines.has(from) and cell == Factory.beside(from, Factory.machines[from].dir):
			fed.append(k)
	return {1: 1, 3: -1}.get(fed[0], 0) if fed.size() == 1 else 0


## Where something `along` the way (0 to 1) and `across` it is, on a corner.
static func round_corner(along: float, across: float, side: int) -> Vector3:
	var a := clampf(along, -0.02, 1.02) * PI / 2.0
	var r := 1.0 - across * side
	return Vector3((1.0 - r * sin(a)) * side, 0, -1.0 + r * cos(a))


static func bend(node: Node3D, side: int) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("straight"):
			mi.set_meta("straight", [mi.mesh, mi.transform])
		var was: Array = mi.get_meta("straight")
		if side == 0:
			mi.mesh = was[0]
			mi.transform = was[1]
			continue
		var key := [was[0], was[1], side]
		if not _bent.has(key):
			_bent[key] = _take_round(was[0], was[1], side)
		mi.mesh = _bent[key]
		mi.transform = Transform3D()


static func _take_round(mesh: Mesh, at: Transform3D, side: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in points.size():
			var p := at * points[i]
			var along := (1.0 - p.z) / 2.0
			points[i] = round_corner(along, p.x, side) + Vector3(0, p.y, 0)
			normals[i] = (at.basis * normals[i]).rotated(Vector3.UP, (1.0 - along) * PI / 2.0 * side).normalized()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


func _on_removed(cell: Vector2i) -> void:
	_bends.erase(cell)
	_mind_corners.call_deferred(cell)
	_charms.erase(cell)
	_arcs.erase(cell)
	_labels.erase(cell)
	_signs.erase(cell)
	_stuck.erase(cell)
	_lively.erase(cell)
	_belts.erase(cell)
	_lanes.erase(cell)
	if _machine_nodes.has(cell):
		_machine_nodes[cell].queue_free()
		_machine_nodes.erase(cell)


func _exit_tree() -> void:
	for made: Array in _stripped.values():
		made[0].free()
	_stripped.clear()
	_joined.clear()


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_fly_brooms()
	if not is_inside_tree():
		return
	_show_badges(t)
	_show_signs(delta)
	for ring: Node3D in _charms.values():
		ring.rotation.y = t * 0.9
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else Vector3.ZERO
	for cell: Vector2i in _lively:
		var moving: Dictionary = _lively[cell]
		if moving.is_empty() or not Factory.machines.has(cell) or _machine_nodes[cell].position.distance_squared_to(eye) > MOVES_WITHIN * MOVES_WITHIN:
			continue
		var m: Dictionary = Factory.machines[cell]
		var busy: bool = m.recipe != "" or m.item != "" or m.timer > 0.0
		match m.type:
			"gatherer", "gatherer_mk2", "gatherer_mk3":
				if m.output == "":
					for sprout: Node3D in moving.own:
						sprout.rotate_y(delta * 2.0)
			"cauldron":
				var held: String = ""
				if m.recipe != "" and Factory.RECIPES.has(m.recipe):
					held = Factory.RECIPES[m.recipe]["in"].keys()[0]
				elif not m.in_items.is_empty():
					held = m.in_items.keys()[0]
				elif m.output != "":
					held = m.output
				if moving.get("held", "none") != held:
					moving.held = held
					var brew_mat := Palette.toon(Factory.ITEMS[held].color if held != "" and Factory.ITEMS.has(held) else IDLE_BREW, 1.0, true)
					for part: Node3D in moving.own:
						for mi: MeshInstance3D in ([part] if part is MeshInstance3D else part.get_children()):
							mi.material_override = brew_mat
				if moving.own.size() > 1:
					moving.own[1].position.y = 0.04 * sin(t * 5.0) if (m.recipe != "" or not m.in_items.is_empty()) else 0.0
			"alchemy_table":
				for crystal: Node3D in moving.own:
					crystal.rotate_y(delta * (1.8 if busy else 0.35))
		for part: Node3D in moving.spin:
			part.rotate_y(delta * (1.6 if busy else 0.35))
		for part: Node3D in moving.bob:
			part.position.y = float(part.get_meta("y0")) + (0.05 * sin(t * 3.2 + cell.x + cell.y) if busy else 0.0)
	# Collect belt item transforms per type, then write each MultiMesh once.
	var per_type: Dictionary = {}
	for cell: Vector2i in _belts:
		var m: Dictionary = _belts[cell]
		if m.item == "":
			continue
		if not _lanes.has(cell):
			_lanes[cell] = _lane(cell, m)
		var lane: Array = _lanes[cell]   # [middle, the way it goes, turned so, height in, height out, corner, yaw]
		if lane[0].distance_squared_to(eye) > THINGS_WITHIN * THINGS_WITHIN:
			continue
		var along: float = m.progress
		var up := Vector3(0, 0.505 + 0.025 * sin(t * 4.0 + lane[0].x + lane[0].z) + lerpf(lane[3], lane[4], smoothstep(0.22, 0.78, along)), 0)
		var there: Transform3D
		if lane[3] != lane[4]:      # in, straight up or down the middle, and out
			along = along / 0.44 if along < 0.22 else 0.5 if along < 0.78 else 0.5 + (along - 0.78) / 0.44
		if lane[5] == 0:
			there = Transform3D(lane[2], lane[0] + lane[1] * (along - 0.5) + up)
		else:
			there = Transform3D(Basis(Vector3.UP, lane[6] + (1.0 - along) * PI / 2.0 * lane[5]), lane[0] + round_corner(along, 0.0, lane[5]).rotated(Vector3.UP, lane[6]) + up)
		if not per_type.has(m.item):
			per_type[m.item] = []
		per_type[m.item].append(there)
	for cell in _arcs:
		var curve: Curve3D = _arcs[cell]
		for load: Array in Factory.machines.get(cell, {}).get("load", []):
			var at := curve.sample_baked(load[1])
			var on := curve.sample_baked(float(load[1]) + 0.3)
			if not per_type.has(load[0]):
				per_type[load[0]] = []
			per_type[load[0]].append(Transform3D(Basis(Vector3.UP, atan2(at.x - on.x, at.z - on.z) if on.distance_to(at) > 0.01 else 0.0), at + Vector3(0, 0.12, 0)))
	workings.work(delta, t, eye)
	for id: String in workings.hopping:
		if not per_type.has(id):
			per_type[id] = []
		per_type[id].append_array(workings.hopping[id])
	for id in _item_mm:
		var mm: MultiMesh = _item_mm[id].multimesh
		var list: Array = per_type.get(id, [])
		if mm.instance_count != list.size():
			mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])


## Where things on a ribbon are: see where it's used.
func _lane(cell: Vector2i, m: Dictionary) -> Array:
	var h: float = m.h
	var from := h
	var to := h
	if Factory.MACHINES[m.type].has("lift"):
		from = Factory.lift_span(cell)[0]
		to = Factory.lift_span(cell)[1]
	var yaw := dir_to_yaw(m.dir)
	return [Factory.cell_to_world(cell), Vector3(Factory.DIRS[m.dir].x, 0, Factory.DIRS[m.dir].y) * Factory.CELL, Basis(Vector3.UP, yaw), from, to, int(_bends.get(cell, 0)), yaw]
