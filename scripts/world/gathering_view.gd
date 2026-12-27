class_name GatheringView
extends Node3D
## The places out in the biomes (see Gathering) as they stand: the old stones, the house coming together out of the
## air, and the people who come to it once it's open.

const FOLK := preload("res://scripts/town/townsfolk.gd")
const RISES := 4.2
const FLIES := 0.85
const NEAR := 7.5
const AT_THE_CAFE := Vector3(-9.8, 3.0, -123.4)
## Who comes to the tea house: [from, till, what they do], and who they are ("a", "o" old, "c" a child).
const TEA := [
	[7.0, 21.4, "keep", "o"], [7.5, 17.0, "pick", "a"], [8.0, 17.4, "pick", "a"],
	[14.5, 19.2, "rest", "a"], [14.6, 19.2, "play", "c"], [16.5, 21.2, "rest", "o"],
]
## What one hears there: in the morning, in the afternoon, and when the lamps are lit.
const TALK := [
	["“Only the open ones. The others want another day”", "“How many baskets is that?” “Two. And the one that I dropped”", "“They're best before noon,” somebody says, and goes on picking", "“Is the kettle on?” “The kettle's always on”"],
	["“I only came to sit down.” “That's what it's for”", "“One more cup, and then I'll walk home.” They've said that twice", "“Did you put honey in this?” “I might have”", "“You can see the whole field from here”"],
	["“Leave the lanterns on. Somebody might still be walking”", "“Same time tomorrow?” “Same bench”", "The racks are covered up for the night. It still smells of petals"],
]

var main: Node
var arcane := Arcane.new()
var _standing := {}                  # id -> [site, step]
var _houses := {}                    # id -> Node3D
var _panes: Array[MeshInstance3D] = []
var _rise := {}
var _folk := {}                      # id -> [townsfolk, ...], in the order of TEA
var _spots := {}                     # id -> {what: spots}
var _wait := 0.6
var _line := 5.0
var _said := 0
static var _glass: ShaderMaterial


func _ready() -> void:
	add_child(arcane)
	arcane.player = main.player
	StoryState.changed.connect(_show)
	_show()


func _show() -> void:
	for id: String in Gathering.ALL:
		var now := [Gathering.site(id), Gathering.step(id)]
		if _standing.get(id, []) != now and _rise.get("id", "") != id:
			_build(id, now)


func _build(id: String, now: Array) -> void:
	if _houses.has(id):
		_houses[id].queue_free()
		_houses.erase(id)
	for one: Node in _folk.get(id, []):
		one.queue_free()
	_folk.erase(id)
	_panes.clear()
	_standing[id] = now
	if now[0] < 0:
		return
	var house := Node3D.new()
	house.transform = Gathering.at(id, now[0])
	add_child(house)
	_houses[id] = house
	if now[1] == 0:
		house.add_child(_joined(TeaHouse.ruin()))
	else:
		var parts := TeaHouse.stones(true) + TeaHouse.frame()
		if now[1] > 1:
			parts += TeaHouse.shell()
		house.add_child(_joined(parts))
		_floor(house, now[1] > 1)
	if now[1] > 1:
		_glaze(house)
	if now[1] == Gathering.DONE:
		_furnish(id, house)
		_in_town(house)
	_sign(id, house, now[1])
	_mow(house)


## All those pieces, for one draw call.
static func _joined(parts: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		st.append_from(part[0], 0, part[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Palette.craft()
	return mi


func _solid(house: Node3D, size: Vector3, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.transform = at
	house.add_child(body)


func _floor(house: Node3D, walls: bool) -> void:
	_solid(house, Vector3(9.24, 1.6, 7.7), Transform3D(Basis(), Vector3(0, -0.8, 0)))
	_solid(house, Vector3(2.5, 0.2, 2.35), Transform3D(Basis(Vector3.RIGHT, 0.53), Vector3(0, -0.60, TeaHouse.FRONT + 1.12)))
	for x: float in [-TeaHouse.WIDE, -1.6, 1.6, TeaHouse.WIDE]:
		_solid(house, Vector3(0.2, 2.9, 0.2), Transform3D(Basis(), Vector3(x, 1.4, TeaHouse.FRONT)))
	if not walls:
		return
	var deep := TeaHouse.WALL - TeaHouse.BACK
	_solid(house, Vector3(8.8, 2.9, 0.18), Transform3D(Basis(), Vector3(0, 1.45, TeaHouse.BACK)))
	for s: float in [-1.0, 1.0]:
		_solid(house, Vector3(0.18, 2.9, deep), Transform3D(Basis(), Vector3(s * TeaHouse.WIDE, 1.45, TeaHouse.BACK + deep * 0.5)))
		_solid(house, Vector3(2.7, 2.9, 0.18), Transform3D(Basis(), Vector3(s * 2.95, 1.45, TeaHouse.WALL)))
		_solid(house, Vector3(10.4, 0.12, 5.6), Transform3D(Basis(Vector3.RIGHT, s * 0.45), Vector3(0, 3.72, s * 2.5)))


func _glaze(house: Node3D) -> void:
	for pane: Array in TeaHouse.panes():
		var mi := MeshInstance3D.new()
		if pane[3]:
			mi.mesh = CylinderMesh.new()
			mi.mesh.top_radius = pane[2].x * 0.5
			mi.mesh.bottom_radius = pane[2].x * 0.5
			mi.mesh.height = 0.01
			mi.mesh.radial_segments = 28
			mi.transform = Transform3D(Basis(Vector3.UP, pane[1]) * Basis(Vector3.RIGHT, PI / 2.0), pane[0])
		else:
			mi.mesh = QuadMesh.new()
			mi.mesh.size = pane[2]
			mi.transform = Transform3D(Basis(Vector3.UP, pane[1]), pane[0])
		mi.material_override = _pane()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.add_child(mi)
		_panes.append(mi)


## Paper in the windows: pale by day, and lit from inside in the evening.
static func _pane() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled;
uniform float lit = 0.0;
void fragment() {
	float weave = 0.96 + 0.04 * sin(UV.x * 160.0) * sin(UV.y * 160.0);
	ALBEDO = vec3(0.86, 0.80, 0.68) * weave;
	ROUGHNESS = 0.9;
	EMISSION = vec3(1.0, 0.56, 0.22) * lit * (1.15 - 0.55 * length(UV - vec2(0.5, 0.35))) * weave;
}
")
	return _glass


## The board by the steps, that says what it is and what it needs.
func _sign(id: String, house: Node3D, now: int) -> void:
	var node := Node3D.new()
	node.position = Vector3(2.5, 0, TeaHouse.FRONT + 1.5)
	house.add_child(node)
	node.global_position.y = Island.height(node.global_position.x, node.global_position.z)
	var out := []
	TeaHouse._put(out, Vector3(0.11, 1.7, 0.11), TeaHouse.OAK, Vector3(0, 0.75, 0))
	TeaHouse._put(out, Vector3(1.18, 0.50, 0.07), TeaHouse.PINE, Vector3(0, 1.32, 0.07))
	TeaHouse._put(out, Vector3(1.32, 0.07, 0.24), TeaHouse.SHINGLE, Vector3(0, 1.63, 0.05))
	node.add_child(_joined(out))
	var words := Label3D.new()
	words.text = Gathering.ALL[id].name
	words.font = UiKit.heading_font()
	words.font_size = 64
	words.pixel_size = 0.0034
	words.outline_size = 0
	words.modulate = Color("4a3324")
	words.position = Vector3(0, 1.32, 0.112)
	words.visibility_range_end = 40.0
	node.add_child(words)
	var body := StaticBody3D.new()
	body.collision_layer = 3
	body.collision_mask = 0
	body.set_meta("story", "place:" + id)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.3, 1.8, 0.35)
	shape.position.y = 0.9
	body.add_child(shape)
	node.add_child(body)
	if now < Gathering.DONE:
		var ring := Arcane.seal(Arcane.GOLD)
		Arcane._say(ring, 1.0, 0.45, 0.0, 0.0)
		ring.scale = Vector3(1.1, 1, 1.1)
		ring.position.y = 0.08
		ring.visibility_range_end = 60.0
		node.add_child(ring)


# ---- what's in it ----

func _furnish(id: String, house: Node3D) -> void:
	for thing: Array in TeaHouse.INSIDE:
		var node := DecorView.build_item(thing[0])
		node.transform = Transform3D(Basis(Vector3.UP, thing[2]), thing[1])
		house.add_child(node)
		var def: Dictionary = Decor.ITEMS[thing[0]]
		if def.has("seat"):
			_seat(node, thing[0])
		elif thing[0] in ["counter", "coffee_table", "wood_stove", "potion_shelf", "barrel"]:
			_solid(house, def.size, node.transform * Transform3D(Basis(), Vector3(0, def.size.y * 0.5, 0)))
	_near_only(house, 70.0)
	for at: Vector3 in TeaHouse.LANTERNS:
		house.add_child(ShopInteriors.lantern(at, 0.75))
	var trim := MeshInstance3D.new()
	trim.mesh = TeaHouse.trim()
	trim.material_override = TownGrowth._material(TownKit.PAINT)
	house.add_child(trim)
	var cloth := MeshInstance3D.new()
	cloth.mesh = TeaHouse.curtain()
	cloth.material_override = LaneView._wash()
	cloth.position = Vector3(0, 2.33, TeaHouse.WALL + 0.09)
	cloth.visibility_range_end = 90.0
	house.add_child(cloth)
	_touch(house, id + ".cup", Vector3(1.0, 0.5, 0.7), Vector3(-1.2, 1.1, -1.5))
	_outside(house)
	house.add_child(_steam(Vector3(3.1, 1.25, -3.0), 0.05, 10, 0.5))
	var pipe := Palette.cyl(0.11, 0.11, 2.6, Color("4b4854"), Vector3(3.1, 3.4, -3.35))
	house.add_child(pipe)
	house.add_child(Palette.cyl(0.02, 0.19, 0.14, Color("4b4854"), Vector3(3.1, 4.86, -3.35)))
	house.add_child(_steam(Vector3(3.1, 4.95, -3.35), 0.08, 26, 1.5))
	_people(id, house)


## What's picked out there turns up in Moonwell: a basket by the cafe's tables, with a card on it.
func _in_town(house: Node3D) -> void:
	var node := _joined(TeaHouse.basket())
	node.top_level = true
	house.add_child(node)
	node.global_position = AT_THE_CAFE
	var on := MeshInstance3D.new()
	on.mesh = TeaHouse.heap()
	on.material_override = TownGrowth._material(TownKit.PAINT)
	node.add_child(on)
	var out := []
	TeaHouse._put(out, Vector3(0.03, 0.62, 0.03), TeaHouse.OAK, Vector3(0, 0.31, -0.32))
	TeaHouse._put(out, Vector3(0.62, 0.24, 0.025), TeaHouse.PLASTER, Vector3(0, 0.66, -0.31))
	node.add_child(_joined(out))
	var words := Label3D.new()
	words.text = "Petal tea\nfrom the Tea House"
	words.font = UiKit.heading_font()
	words.font_size = 48
	words.pixel_size = 0.0013
	words.outline_size = 0
	words.modulate = Color("4a3324")
	words.position = Vector3(0, 0.66, -0.296)
	node.add_child(words)
	for mi: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false) + [node]:
		mi.visibility_range_end = 45.0


func _seat(node: Node3D, type: String) -> void:
	var seat := StaticBody3D.new()
	seat.set_meta("seat", [Vector3.ZERO, 0.0, Decor.ITEMS[type].seat])
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Decor.ITEMS[type].size
	shape.position.y = Decor.ITEMS[type].size.y * 0.5
	seat.add_child(shape)
	node.add_child(seat)


func _touch(node: Node3D, what: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "place:" + what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	node.add_child(body)


static func _near_only(house: Node3D, far: float) -> void:
	for mi: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if mi.get_aabb().size.length() < 2.6 and mi.visibility_range_end == 0.0:
			mi.visibility_range_end = far


## A place on the ground beside the house, at house coordinates.
static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	var p := house.global_transform * Vector3(x, 0, z)
	return Vector3(x, Island.height(p.x, p.z) - house.global_position.y, z)


func _outside(house: Node3D) -> void:
	var leaf := TreeKit.material("leaf", 0.003, false)
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var rows: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for row in 3:
		for k in 8:
			var at := _ground(house, TeaHouse.ROWS_AT.x - 2.2 + row * 1.9, TeaHouse.ROWS_AT.y - 4.4 + k * 1.12)
			rows.append(Transform3D(Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.08, 0.08) + PI * (k % 2)).scaled(Vector3.ONE * rng.randf_range(0.92, 1.1)), at - Vector3(0, 0.04, 0)))
	for made: Array in [[TeaHouse.bush(), leaf], [TeaHouse.blooms(), paint]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = made[0]
		many.instance_count = rows.size()
		for i in rows.size():
			many.set_instance_transform(i, rows[i])
			many.set_instance_custom_data(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = many
		mi.material_override = made[1]
		mi.visibility_range_end = 160.0
		house.add_child(mi)
	var tray := _joined(TeaHouse.rack())
	var spread := TeaHouse.petals()
	for at: Vector3 in TeaHouse.RACKS:
		var node := Node3D.new()
		node.position = _ground(house, at.x, at.z)
		node.rotation.y = PI / 2.0
		house.add_child(node)
		node.add_child(tray.duplicate())
		var on := MeshInstance3D.new()
		on.mesh = spread
		on.material_override = paint
		on.visibility_range_end = 45.0
		node.add_child(on)
		_solid(node, Vector3(1.66, 1.0, 0.94), Transform3D(Basis(), Vector3(0, 0.45, 0)))
	tray.free()
	var heap := TeaHouse.heap()
	for at: Array in [[_ground(house, 6.1, -2.2), 1.0], [_ground(house, 8.1, 4.8), 1.0], [_ground(house, -5.6, 2.9), 1.0], [Vector3(1.9, 0, 0.95), 0.9], [Vector3(-1.75, 0, -2.5), 0.9]]:
		var node := _joined(TeaHouse.basket())
		node.position = at[0]
		node.scale = Vector3.ONE * at[1]
		node.visibility_range_end = 60.0
		var on := MeshInstance3D.new()
		on.mesh = heap
		on.material_override = paint
		on.visibility_range_end = 60.0
		node.add_child(on)
		house.add_child(node)
	_picnic(house)


## The cherry tree beside it, a cloth on the grass, and two benches in the shade.
func _picnic(house: Node3D) -> void:
	var foot := _ground(house, TeaHouse.TREE.x, TeaHouse.TREE.y)
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_custom_data = true
	one.mesh = TreeKit.tree(38, Color("6b4a3a"), 3.7, 8, 1.65, 1.12, Color(0.78, 0.6, 0.74, 0), Color(0.98, 0.88, 0.95, 0), 20)
	one.instance_count = 1
	one.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 1.5), foot - Vector3(0, 0.1, 0)))
	one.set_instance_custom_data(0, Color("ffc4dc"))
	var crown := MultiMeshInstance3D.new()
	crown.multimesh = one
	crown.material_override = TreeKit.material("blossom", 0.003)
	house.add_child(crown)
	_solid(house, Vector3(0.6, 3.0, 0.6), Transform3D(Basis(), foot + Vector3(0, 1.5, 0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for i in 12:
		for j in 10:
			var c := []
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				c.append(_ground(house, TeaHouse.TREE.x + 1.9 + (i + q.x) * 0.19, TeaHouse.TREE.y - 0.4 + (j + q.y) * 0.19) + Vector3(0, 0.05 + 0.012 * sin((i + q.x) * 1.9 + (j + q.y) * 2.3), 0))
			var dye := Color("f3e6d6") if (i / 2 + j / 2) % 2 else Color("e58ea8")
			TownKit.tri(st, c[0], c[1], c[2], Vector3.UP, dye)
			TownKit.tri(st, c[0], c[2], c[3], Vector3.UP, dye)
	var cloth := MeshInstance3D.new()
	cloth.mesh = st.commit()
	cloth.material_override = TownGrowth._material(TownKit.PAINT)
	cloth.visibility_range_end = 80.0
	house.add_child(cloth)
	for thing: Array in [["tea_set", 2.7, 0.3, 0.5, 0.07], ["cake_stand", 3.4, 0.9, 0.0, 0.07], ["bench", 3.0, -1.5, 0.0, 0.0], ["bench", 0.6, 2.4, 2.5, 0.0]]:
		var node := DecorView.build_item(thing[0])
		node.position = _ground(house, TeaHouse.TREE.x + thing[1], TeaHouse.TREE.y + thing[2]) + Vector3(0, thing[4], 0)
		node.rotation.y = thing[3]
		house.add_child(node)
		if thing[0] == "bench":
			_seat(node, "bench")


func _steam(at: Vector3, wide: float, many: int, big: float) -> CPUParticles3D:
	var it := CPUParticles3D.new()
	it.position = at
	it.amount = many
	it.lifetime = 4.0 + big * 2.0
	it.preprocess = it.lifetime
	it.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	it.emission_sphere_radius = wide
	it.direction = Vector3.UP
	it.spread = 9.0
	it.gravity = Vector3(0.05, 0.04, 0.03) * big
	it.initial_velocity_min = 0.25 * big
	it.initial_velocity_max = 0.45 * big
	it.scale_amount_min = 0.35 * big
	it.scale_amount_max = 0.8 * big
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 1.0))
	it.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.95, 0.94, 0.96, 0.22), Color(1, 1, 1, 0)])
	it.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	paint.albedo_texture = soft
	puff.material = paint
	it.mesh = puff
	it.visibility_range_end = 60.0 if big < 1.0 else 170.0
	return it


## Nothing grows through the floor, nor through the rows.
func _mow(house: Node3D) -> void:
	var back := house.transform.affine_inverse()
	var mid := Vector2(house.position.x, house.position.z)
	var box := Rect2(mid, Vector2.ZERO).grow(16.0)
	var open: bool = _standing.values().any(func(now: Array) -> bool: return now[1] == Gathering.DONE)
	for stand: MultiMeshInstance3D in get_tree().get_nodes_in_group("growing"):
		var bounds := stand.global_transform * stand.get_aabb()
		if not box.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
			continue
		var hidden: Dictionary = stand.get_meta("hidden", {})
		for i in stand.multimesh.instance_count:
			if hidden.has(i):
				continue
			var t := stand.multimesh.get_instance_transform(i)
			var p := back * t.origin
			var gone := absf(p.x) < 5.0 and p.z > -4.3 and p.z < 5.9
			if open:
				gone = gone or Rect2(TeaHouse.ROWS_AT - Vector2(3.0, 5.2), Vector2(5.4, 9.4)).has_point(Vector2(p.x, p.z)) or Rect2(TeaHouse.TREE + Vector2(1.7, -0.6), Vector2(2.7, 2.3)).has_point(Vector2(p.x, p.z))
			if gone:
				hidden[i] = t
				stand.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
		stand.set_meta("hidden", hidden)


# ---- who's there ----

func _people(id: String, house: Node3D) -> void:
	var g := house.global_transform
	var out := func(x: float, z: float, way: Vector3, what: String) -> Array:
		return [g * _ground(house, x, z), g.basis * way, what]
	var inside := func(at: Vector3, way: Vector3, what: String) -> Array: return [g * at, g.basis * way, what]
	var pick := []
	for row in 2:
		for k in 5:
			pick.append(out.call(TeaHouse.ROWS_AT.x - 1.25 + row * 1.9, -3.4 + k * 1.7, Vector3(1.0 if k % 2 else -1.0, 0, 0), "kneel" if k % 3 else "idle"))
	pick.append(out.call(6.0, -1.4, Vector3(0.1, 0, -1), "kneel"))
	pick.append(out.call(8.0, 5.7, Vector3(0, 0, -1), "talk"))
	var rest := [inside.call(Vector3(-2.65, 0, 1.24), Vector3.BACK, "sit"), inside.call(Vector3(2.65, 0, 1.24), Vector3.BACK, "sit"),
		out.call(TeaHouse.TREE.x + 2.65, TeaHouse.TREE.y - 1.48, Vector3.BACK, "sit"), out.call(TeaHouse.TREE.x + 3.35, TeaHouse.TREE.y - 1.48, Vector3.BACK, "sit"), inside.call(Vector3(0.9, 0, 2.6), Vector3(0.2, 0, 1), "talk")]
	_spots[id] = {"pick": pick, "rest": rest,
		"keep": [inside.call(Vector3(-0.6, 0, -2.35), Vector3.BACK, "idle"), inside.call(Vector3(2.5, 0, -2.2), Vector3(0.5, 0, -1), "idle"), inside.call(Vector3(0.9, 0, 1.9), Vector3(-0.3, 0, 1), "talk"), inside.call(Vector3(1.0, 0, -2.6), Vector3(0, 0, -1), "idle")],
		"play": [out.call(TeaHouse.TREE.x + 1.2, TeaHouse.TREE.y + 1.2, Vector3(1, 0, -0.3), "kneel"), out.call(TeaHouse.TREE.x + 4.8, TeaHouse.TREE.y + 1.0, Vector3(-1, 0, 0), "idle"), out.call(3.6, 7.6, Vector3(0, 0, -1), "talk"), out.call(-2.0, 7.9, Vector3(0, 0, 1), "idle")]}
	_folk[id] = []
	for k in TEA.size():
		var one := FOLK.new()
		one.spots = _spots[id][TEA[k][2]]
		one.seed_value = LaneView._seed(2300 + k * 130, TEA[k][3])
		one.top_level = true
		one.way = func(from: Vector3, to: Vector3) -> Vector3:
			var a := g.affine_inverse() * from
			var b := g.affine_inverse() * to
			var next := TeaHouse.way(Vector2(a.x, a.z), Vector2(b.x, b.z))
			return g * Vector3(next.x, 0, next.y)
		house.add_child(one)
		_folk[id].append(one)
		_leave(one)
		one.add_to_group("at_%s" % id)


func _leave(one: Node3D) -> void:
	one.global_position = Vector3(0, -400, 0)
	one.process_mode = Node.PROCESS_MODE_DISABLED
	one.visible = false


## They come up the field from the west, and go back the same way.
func _come_and_go(id: String) -> void:
	var house: Node3D = _houses[id]
	var gate := house.global_transform * _ground(house, 0.6, 16.0)
	var cam := get_viewport().get_camera_3d()
	var watched := cam != null and cam.global_position.distance_to(house.global_position) < 60.0
	for k in _folk[id].size():
		var one: CharacterBody3D = _folk[id][k]
		var here: bool = Town.hour() >= TEA[k][0] and Town.hour() < TEA[k][1]
		var away := one.process_mode == Node.PROCESS_MODE_DISABLED
		if here and away:
			one.process_mode = Node.PROCESS_MODE_INHERIT
			one.visible = true
			one.spots = _spots[id][TEA[k][2]]
			var first: int = k % one.spots.size()
			one._settled = false
			one._sitting = -1
			one._target = first if watched else -1
			one.global_position = gate + Vector3(randf_range(-1.5, 1.5), 0.05, randf_range(-1.5, 1.5)) if watched else (one.spots[first][0] as Vector3) + Vector3(0, 0.05, 0)
		elif not here and not away:
			if not watched or one.global_position.distance_to(gate) < 2.5:
				_leave(one)
			elif one.spots.size() != 1:
				one.spots = [[gate, house.global_basis.z, "idle"]]
				one._settled = false
				one._sitting = -1
				one._target = 0


# ---- building it ----

func use(what: String) -> void:
	var id := what.get_slice(".", 0)
	if what.ends_with(".cup"):
		main.get_node("SpellWheel").serve("tea")
		Sound.play("pour", -10.0)
		main.build.say("A cup of petal tea. Take it outside, there's room on the bench")
		return
	var k := Gathering.step(id)
	if k == Gathering.DONE or not _rise.is_empty():
		return
	var go: Dictionary = Gathering.ALL[id].goes[k]
	if not Factory.can_pay(go.cost):
		main.build.say("You still need %s" % Gathering.listed(Factory.missing(go.cost)))
		return
	if k == 0 and Gathering.taken(id, _standing[id][0]):
		main.build.say("Something of yours is standing in the way. Move it a little, and there's room")
		return
	Factory.pay(go.cost)
	if k == 0 and _standing[id][0] == 1:
		StoryState.set_flag("place:%s:other" % id)
	_rise = {"id": id, "k": k + 1, "t": 0.0, "parts": []}
	if DisplayServer.get_name() == "headless":
		_finish()
		return
	var house: Node3D = _houses[id]
	var parts: Array = [TeaHouse.frame(), TeaHouse.shell(), []][k]
	for part: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.visible = false
		mi.material_overlay = Arcane.born()
		mi.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		house.add_child(mi)
		var home: Transform3D = part[1]
		var out := (home.origin * Vector3(1, 0, 1)).normalized()
		_rise.parts.append({"node": mi, "home": home, "wait": clampf((home.origin.y + 1.2) / 6.6, 0.0, 1.0) * RISES + randf() * 0.4, "off": out * randf_range(1.2, 2.8) + Vector3(0, randf_range(1.0, 2.6), 0), "turn": Vector3(randf_range(-0.8, 0.8), randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))})
	arcane.open(house.position, 7.0, 6.0 if k < 2 else 2.0, 0.0, RISES + FLIES if k < 2 else 1.6)
	Sound.at("spell", house.position, -5.0)


func _raise(delta: float) -> void:
	_rise.t += delta
	for p: Dictionary in _rise.parts:
		var k := clampf((_rise.t - p.wait) / FLIES, 0.0, 1.0)
		if k <= 0.0 or p.has("down"):
			continue
		var back := k - 1.0
		var away := 1.0 - (1.0 + 1.9 * back * back * back + 0.9 * back * back)
		var mi: MeshInstance3D = p.node
		mi.visible = true
		mi.transform = Transform3D(Basis.from_euler(p.turn * away).scaled(Vector3.ONE * maxf(smoothstep(0.0, 0.5, k), 0.001)) * p.home.basis, p.home.origin + p.off * away)
		mi.set_instance_shader_parameter("light", 1.0 - smoothstep(0.5, 1.0, k))
		if k >= 1.0:
			p.down = true
			mi.material_overlay = null
			Sound.at("stone" if p.home.origin.y < -0.1 else "tap", mi.global_position, -15.0, 0.16, 90)
	if _rise.t > (RISES + FLIES + 0.5 if not _rise.parts.is_empty() else 1.6):
		_finish()


func _finish() -> void:
	for p: Dictionary in _rise.parts:
		p.node.queue_free()
	var id: String = _rise.id
	var k: int = _rise.k
	_rise = {}
	StoryState.set_flag("place:%s:%d" % [id, k])
	_show()
	Sound.at("ding", _houses[id].position, -4.0)
	main.build.say(Gathering.ALL[id].goes[k - 1].done)


func _process(delta: float) -> void:
	if not _rise.is_empty():
		_raise(delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.7
		var h := Town.hour()
		_pane().set_shader_parameter("lit", (smoothstep(17.4, 19.0, h) if h > 12.0 else 0.0) if h < 21.8 else 0.0)
		for id: String in Gathering.ALL:
			if Gathering.step(id) == 0 and _rise.is_empty() and main.player.global_position.distance_to(_middle(id)) > 40.0 and Gathering.site(id) != _standing[id][0]:
				_show()
			if _folk.has(id):
				_come_and_go(id)
	_overhear(delta)


func _middle(id: String) -> Vector3:
	return _houses[id].position if _houses.has(id) else Vector3(0, -1000, 0)


## What there is to hear, when she stops there for a bit.
func _overhear(delta: float) -> void:
	for id: String in _folk:
		var near: bool = _folk[id].any(func(one: Node3D) -> bool: return one.process_mode != Node.PROCESS_MODE_DISABLED and one.global_position.distance_to(main.player.global_position) < NEAR)
		if not near or main.player.controls_locked and main.player.resting == "":
			continue
		_line -= delta
		if _line <= 0.0:
			_line = 16.0
			var h := Town.hour()
			var some: Array = TALK[0 if h < 13.0 else 1 if h < 18.5 else 2]
			_said += 1
			main.build.say(some[_said % some.size()])
