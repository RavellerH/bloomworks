class_name GatheringView
extends Node3D
## The places out in the biomes (see Gathering) as they stand: the old stones, the house coming together out of the
## air, and the people who come to it once it's open.

const FOLK := preload("res://scripts/town/townsfolk.gd")
const RISES := 4.2
const FLIES := 0.85
const NEAR := 7.5
const EDGE := 64              # a layer that only the people here keep to
static var HOUSES := {"tea": TeaHouse, "boat": BoatHouse, "hut": FireHut, "cap": MushroomHouse, "bridge": OldBridge, "salt": SaltHut, "glass": GlassHouse, "reed": ReedHouse, "weave": WeaveHall, "kiln": CoalKiln}
## Where what they bring in turns up in Moonwell.
const IN_TOWN := {"tea": Vector3(-9.8, 3.0, -123.4), "boat": Vector3(4.2, 0.0, -84.6), "hut": Vector3(8.6, 0.0, -101.2), "cap": Vector3(20.4, 0.0, -89.4), "bridge": Vector3(-9.6, 0.0, -100.4), "salt": Vector3(18.7, 0.0, -95.6), "glass": Vector3(-17.0, 0.0, -95.4), "reed": Vector3(-23.2, 0.0, -91.1), "weave": Vector3(-26.2, 0.0, -91.1), "kiln": Vector3(-10.6, 0.0, -104.8)}
## Who has a lantern along.
const LANTERN_FOR := {"cap": ["pick"]}

var main: Node
var arcane := Arcane.new()
var _standing := {}                  # id -> [site, step]
var _houses := {}                    # id -> Node3D
var boat: RowBoat
var angling: Angling
var sticks: OldBridge.Sticks
var comb: SaltHut.Comb
var pipe: GlassHouse.Pipe
var raft: ReedHouse.Raft
var sickle: ReedHouse.Sickle
var chimes: WeaveHall.Chimes
var weaver: WeaveHall.Weaver
var kiln: CoalKiln.Kiln
var stick: CoalKiln.Stick
var _rise := {}
var _folk := {}                      # id -> [townsfolk, ...], in the order of WHO
var _spots := {}                     # id -> {what: spots}
var _wait := 0.6
var _line := 5.0
var _said := 0
var _lamps := []                     # [who, lantern]
var _pipes := []                     # [who, pipe, the glass at the end of it]
static var _glass := {}              # open late or not -> what the windows are made of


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
	_standing[id] = now
	if now[0] < 0:
		return
	var house := Node3D.new()
	house.transform = Gathering.at(id, now[0])
	add_child(house)
	_houses[id] = house
	if now[1] == 0:
		house.add_child(_joined(HOUSES[id].ruin(sea(house))))
	else:
		var parts: Array = TeaHouse.stones(true) if id == "tea" else HOUSES[id].base() if id in ["cap", "bridge", "reed"] else TeaHouse.stones(true, HOUSES[id].WIDE - 0.3, HOUSES[id].BACK + 0.25, HOUSES[id].FRONT - 0.25)
		for k in mini(now[1], 2):
			parts += HOUSES[id].parts(k, sea(house))
		house.add_child(_joined(parts))
		HOUSES[id].solids(self, house, now[1] > 1, sea(house))
	if now[1] > 1:
		_glaze(id, house)
	if now[1] == Gathering.DONE:
		_furnish(id, house)
		_in_town(id, house)
	_sign(id, house, now[1])
	_mow(id, house)


## How high the water stands, as this house sees it.
static func sea(house: Node3D) -> float:
	return Island.SEA_LEVEL - house.position.y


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


func _solid(house: Node3D, size: Vector3, at: Transform3D, layer := 1) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.transform = at
	house.add_child(body)


func _glaze(id: String, house: Node3D) -> void:
	for pane: Array in HOUSES[id].panes():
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
		mi.material_override = _pane(id == "cap")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.add_child(mi)


## Paper in the windows: pale by day, and lit from inside in the evening.
static func _pane(late: bool) -> ShaderMaterial:
	if not _glass.has(late):
		_glass[late] = ShaderMaterial.new()
		_glass[late].shader = Shade.of("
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
	return _glass[late]


## The board by the steps, that says what it is and what it needs.
func _sign(id: String, house: Node3D, now: int) -> void:
	var node := Node3D.new()
	node.position = Vector3(2.5, 0, HOUSES[id].FRONT + (1.5 if id == "tea" else 1.8))
	if id == "reed":
		node.position = Vector3(ReedHouse.SIGN[0].x, 0, ReedHouse.SIGN[0].y)
		node.rotation.y = ReedHouse.SIGN[1]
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
	words.pixel_size = minf(0.0034, 1.04 / words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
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
	for thing: Array in HOUSES[id].INSIDE:
		var node := DecorView.build_item(thing[0])
		node.transform = Transform3D(Basis(Vector3.UP, thing[2]), thing[1])
		house.add_child(node)
		var def: Dictionary = Decor.ITEMS[thing[0]]
		if def.has("seat"):
			_seat(node, thing[0])
		elif thing[0] in ["counter", "coffee_table", "wood_stove", "potion_shelf", "barrel", "table", "crate"]:
			_solid(house, def.size, node.transform * Transform3D(Basis(), Vector3(0, def.size.y * 0.5, 0)))
	_near_only(house, 70.0)
	for at: Vector3 in HOUSES[id].LANTERNS:
		house.add_child(ShopInteriors.lantern(at, 0.75))
	var trim := MeshInstance3D.new()
	trim.mesh = HOUSES[id].trim()
	trim.material_override = TownGrowth._material(TownKit.PAINT)
	house.add_child(trim)
	HOUSES[id].furnish(self, house, sea(house))
	_people(id, house)


## What they bring in from there turns up in Moonwell, with a card by it.
func _in_town(id: String, house: Node3D) -> void:
	var gift: Array = HOUSES[id].gift()
	var node := _joined(gift[0])
	node.top_level = true
	house.add_child(node)
	node.global_position = IN_TOWN[id]
	_thing(node, gift[1], TownGrowth._material(TownKit.PAINT), Vector3.ZERO, 45.0)
	if id == "weave":
		for k in 3:
			WeaveHall.hung(node, k, 0.10, 45.0).position = Vector3((k - 1) * 0.27, 0.29, 0)
	if id == "glass":
		_thing(node, GlassHouse.wares(), GlassHouse.clear_glass(), Vector3.ZERO, 45.0)
	var out := []
	TeaHouse._put(out, Vector3(0.03, 0.62, 0.03), TeaHouse.OAK, Vector3(0, 0.31, -0.36))
	TeaHouse._put(out, Vector3(0.62, 0.24, 0.025), TeaHouse.PLASTER, Vector3(0, 0.66, -0.35))
	node.add_child(_joined(out))
	var words := Label3D.new()
	words.text = HOUSES[id].TOWN
	words.font = UiKit.heading_font()
	words.font_size = 48
	words.pixel_size = 0.0013
	words.outline_size = 0
	words.modulate = Color("4a3324")
	words.position = Vector3(0, 0.66, -0.336)
	node.add_child(words)
	for mi: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false) + [node]:
		mi.visibility_range_end = 45.0


static func _thing(on: Node3D, mesh: Mesh, paint: Material, at: Vector3, far: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	mi.visibility_range_end = far
	on.add_child(mi)
	return mi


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


static func _steam(at: Vector3, wide: float, many: int, big: float) -> CPUParticles3D:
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
func _mow(id: String, house: Node3D) -> void:
	var back := house.transform.affine_inverse()
	var mid := Vector2(house.position.x, house.position.z)
	var box := Rect2(mid, Vector2.ZERO).grow(34.0 if id == "boat" else 27.0 if id == "bridge" else 16.0)
	var open: bool = _standing[id][1] == Gathering.DONE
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
			if HOUSES[id].clear(p, open):
				hidden[i] = t
				stand.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
		stand.set_meta("hidden", hidden)


# ---- who's there ----

func _people(id: String, house: Node3D) -> void:
	var g := house.global_transform
	_spots[id] = HOUSES[id].spots(house, sea(house))
	_folk[id] = []
	for k in HOUSES[id].WHO.size():
		var one := FOLK.new()
		one.spots = _spots[id][HOUSES[id].WHO[k][2]]
		one.seed_value = LaneView._seed(2300 + 1800 * HOUSES.keys().find(id) + k * 130, HOUSES[id].WHO[k][3])
		one.top_level = true
		one.own_hours = true
		one.way = func(from: Vector3, to: Vector3) -> Vector3:
			var a := g.affine_inverse() * from
			var b := g.affine_inverse() * to
			var next: Vector2 = HOUSES[id].way(Vector2(a.x, a.z), Vector2(b.x, b.z))
			return g * Vector3(next.x, 0, next.y)
		house.add_child(one)
		one.collision_mask |= EDGE
		_folk[id].append(one)
		_leave(one)
		one.add_to_group("at_%s" % id)
		if HOUSES[id].WHO[k][2] in LANTERN_FOR.get(id, []):
			var lamp := ShopInteriors.lantern(Vector3.ZERO, 0.42)
			lamp.top_level = true
			lamp.add_child(MushroomHouse.glim(Vector3(0, -0.3, 0), 5.5, 1.1))
			one.add_child(lamp)
			_lamps.append([one, lamp])
		if id == "glass" and HOUSES[id].WHO[k][2] == "blow":
			_pipes.append([one] + GlassHouse.worked(one, k))


func _leave(one: Node3D) -> void:
	one.global_position = Vector3(0, -400, 0)
	one.process_mode = Node.PROCESS_MODE_DISABLED
	one.visible = false


## They come up the field from the west, and go back the same way.
func _come_and_go(id: String) -> void:
	var house: Node3D = _houses[id]
	var gate := house.global_transform * _ground(house, HOUSES[id].GATE.x, HOUSES[id].GATE.y)
	var cam := get_viewport().get_camera_3d()
	var watched := cam != null and cam.global_position.distance_to(house.global_position) < 60.0
	for k in _folk[id].size():
		var one: CharacterBody3D = _folk[id][k]
		var from: float = HOUSES[id].WHO[k][0]
		var till: float = HOUSES[id].WHO[k][1]
		var here: bool = Town.hour() >= from and Town.hour() < till if from < till else Town.hour() >= from or Town.hour() < till
		var away := one.process_mode == Node.PROCESS_MODE_DISABLED
		if here and away:
			one.process_mode = Node.PROCESS_MODE_INHERIT
			one.visible = true
			one.spots = _spots[id][HOUSES[id].WHO[k][2]]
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
	if what.ends_with(".stick"):
		if sticks.drop():
			main.build.say("Somebody drops one in next to yours. Quick, to the other side!")
		return
	if what.ends_with(".rake"):
		if comb.use():
			main.player.grace("wave")
			Sound.at("spell", comb.global_position, -12.0)
		return
	if what.ends_with(".blow"):
		if pipe.use():
			main.player.grace("wave")
			Sound.at("spell", pipe.global_position, -12.0)
		return
	if what.ends_with(".raft"):
		raft.use()
		return
	if what.ends_with(".cut"):
		if sickle.use():
			main.player.grace("wave")
			Sound.at("spell", sickle.global_position, -12.0)
		return
	if what.ends_with(".door"):
		if kiln.use():
			Sound.at("tap", kiln.to_global(Vector3(0, 0.8, 2.0)), -8.0, 0.05)
		return
	if what.ends_with(".draw"):
		if stick.use():
			main.player.grace("wave")
			Sound.at("spell", stick.global_position, -14.0)
		return
	if what.ends_with(".potato"):
		main.get_node("SpellWheel").serve("bun")
		main.build.say("A potato out of the ashes. Too hot to hold, so it changes hands a lot")
		return
	if what.ends_with(".lantern"):
		if weaver.use():
			main.player.grace("wave")
			Sound.at("spell", weaver.to_global(WeaveHall.LOOM), -12.0)
		return
	if what.ends_with(".rice"):
		main.get_node("SpellWheel").serve("bun")
		main.build.say("A rice cake with sweet beans in it. The leaf smells of rain")
		return
	if what.ends_with(".cake"):
		main.get_node("SpellWheel").serve("bun")
		main.build.say("A honey cake, still warm. It sticks to your fingers a little")
		return
	if what.ends_with(".mint"):
		main.get_node("SpellWheel").serve("tea")
		Sound.play("pour", -10.0)
		main.build.say("Cold mint tea. This morning the glass was still sand")
		return
	if what.ends_with(".bun"):
		main.get_node("SpellWheel").serve("bun")
		main.build.say("A warm bun. The butter has gone right in, and the salt's still crunchy")
		return
	if what.ends_with(".soup"):
		main.get_node("SpellWheel").serve("soup")
		main.build.say("Mushroom soup. It tastes of butter and black pepper")
		return
	if what.ends_with(".cocoa"):
		main.get_node("SpellWheel").serve("cocoa")
		main.build.say("Hot cocoa. There's a log by the fire with nobody on it")
		return
	if what.ends_with(".row"):
		boat.use()
		return
	if what.ends_with(".rod"):
		angling.use()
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
	var parts: Array = HOUSES[id].parts(k, sea(house)) if k < 2 else []
	for part: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.visible = false
		mi.material_overlay = Arcane.born()
		mi.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		house.add_child(mi)
		var home: Transform3D = part[1]
		var out := (home.origin * Vector3(1, 0, 1)).normalized()
		_rise.parts.append({"node": mi, "home": home, "wait": HOUSES[id].when(home.origin) * RISES + randf() * 0.4, "off": out * randf_range(1.2, 2.8) + Vector3(0, randf_range(1.0, 2.6), 0), "turn": Vector3(randf_range(-0.8, 0.8), randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))})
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
		var evening := smoothstep(17.4, 19.0, h)
		_pane(false).set_shader_parameter("lit", evening if h < 21.8 else 0.0)
		_pane(true).set_shader_parameter("lit", evening if h > 12.0 else smoothstep(6.4, 5.4, h))
		for id: String in Gathering.ALL:
			if Gathering.step(id) == 0 and _rise.is_empty() and main.player.global_position.distance_to(_middle(id)) > 40.0 and Gathering.site(id) != _standing[id][0]:
				_show()
			if _folk.has(id):
				_come_and_go(id)
	_carry_lamps(delta)
	_carry_pipes()
	_overhear(delta)


## In the hand while they walk, and on the ground beside them while they work.
func _carry_lamps(delta: float) -> void:
	_lamps = _lamps.filter(func(l: Array) -> bool: return is_instance_valid(l[0]) and not l[0].is_queued_for_deletion())
	for l: Array in _lamps:
		var one: Node3D = l[0]
		if not one.visible or one._far:
			continue
		var by: Transform3D = one._model.global_transform
		var held: bool = one._target >= 0
		var at: Vector3 = one._skeleton.global_transform * one._skeleton.get_bone_global_pose(one._skeleton.find_bone("RightHand")).origin - Vector3(0, 0.07, 0)
		at += ((at - one.global_position) * Vector3(1, 0, 1)).normalized() * 0.11   # clear of the skirt
		if not held:
			at = one.global_position + by.basis.x.normalized() * 0.55 + by.basis.z.normalized() * 0.25
			at.y = Island.height(at.x, at.z) + 0.30
		var lamp: Node3D = l[1]
		lamp.global_position = at if held and lamp.global_position.distance_to(at) < 0.25 or lamp.global_position.distance_to(at) > 3.0 else lamp.global_position.lerp(at, 1.0 - exp(-9.0 * delta))
		lamp.global_basis = Basis(Vector3.UP, one._model.global_rotation.y).scaled(Vector3.ONE * 0.42)


## Hanging down from the fist, where the glass gets longer by itself.
func _carry_pipes() -> void:
	_pipes = _pipes.filter(func(l: Array) -> bool: return is_instance_valid(l[0]) and not l[0].is_queued_for_deletion())
	for l: Array in _pipes:
		var one: Node3D = l[0]
		if not one.visible or one._far:
			continue
		var by: Vector3 = one._skeleton.global_transform * one._skeleton.get_bone_global_pose(one._skeleton.find_bone("RightHand")).origin
		var out := ((by - one.global_position) * Vector3(1, 0, 1)).normalized()
		var t := fposmod(Time.get_ticks_msec() * 0.001 + l[3], 26.0)
		l[1].global_transform = Transform3D(Basis(out.cross(Vector3.UP), -0.10) * Basis(Vector3.UP, Time.get_ticks_msec() * 0.0016), by + out * 0.05 - Vector3(0, 0.05, 0))
		l[2].set_instance_shader_parameter("grow", smoothstep(2.0, 13.0, t) * (1.0 - smoothstep(25.0, 26.0, t)))
		l[2].set_instance_shader_parameter("heat", 1.0 - smoothstep(10.0, 20.0, t) * (1.0 - smoothstep(25.0, 26.0, t)))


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
			var some: Array = HOUSES[id].TALK[0 if h < 13.0 else 1 if h < 18.5 else 2]
			_said += 1
			main.build.say(some[_said % some.size()])
