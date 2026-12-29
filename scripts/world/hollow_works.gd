class_name HollowWorks
extends Node3D
## One floor of Hollowhearth with everything on it: timbers and lanterns, veins that sing where they want to be
## knocked, and what each floor has to be worked out: a cart and a stone with opinions, a beam to turn and nine
## bells, water that says things back, and at the bottom a wall to put her hand on.

const MODELS := "res://assets/sites/%s.glb"
const REST := 3              # days before a vein sings again
const KNOCKS := 3
const ORES := {"copper": "copperbloom", "silver": "moonsilver", "echo": "echo_crystal"}
const TOLL := {"plank": 6, "copperbloom": 4}   # to set the cart back on its rails

var hollow: Hollow
var plan: Dictionary
var cave: HollowCave
var crust: Array[Crustling] = []
var big: OldStubborn
var lamps: Array[Dictionary] = []       # {at, lit, light, flame, way}
var _veins: Array[Dictionary] = []      # {id, kind, node, knobs, sing, left, light}
var _solid: Array = []                  # [spot, radius]
var _tick := 0.0
var _turns: Array[int] = [2, 3]
var _lens: Array[Node3D] = []
var _beams: Array[MeshInstance3D] = []
var _bridge: Node3D
var _gate: Node3D
var _bells: Array[Node3D] = []          # nine on the arch, then five on the rail
var _rung := 0
var _echo := -1
var _echoed := 0
var _echo_wait := 0.0
var _water: MeshInstance3D
var _fires: Array[Dictionary] = []
var _boulder: Node3D
var _wall: Node3D
var _warm: Array[OmniLight3D] = []
var _garrick: SchoolPerson


static func thing(model: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	return ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at), 1, true)


static func touch(on: Node3D, tag: String, size: Vector3, at: Vector3, layer := 2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("hollow", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)
	return body


func _ready() -> void:
	cave = HollowCave.new()
	add_child(cave)
	cave.grow(plan)
	hollow.cave = cave
	var stands := Node3D.new()
	add_child(stands)
	for p: Array in plan.props:
		_set_down(p[0], Vector2(p[1], p[2]), p[3], p[4]).reparent(stands)
		if p[5] > 0.0:
			_drum(Vector2(p[1], p[2]), p[5], 5.0)
	Solid.each(stands, func(x: float, z: float) -> float: return cave.floor_at(Vector2(x, z)))
	for r: Array in plan.rails:
		var n := int(r[0].distance_to(r[1]) / 2.0)
		for k in n:
			_set_down("mine_rail", r[0].lerp(r[1], (k + 0.5) / n), atan2(r[1].x - r[0].x, r[1].y - r[0].y))
	for l: Array in plan.ways_lamps:
		_lamp(Vector2(l[0], l[1]), true)
	for l: Array in plan.road_lamps:
		_lamp(Vector2(l[0], l[1]), false)
	for k in plan.veins.size():
		_vein(k, plan.veins[k])
	for c: Array in plan.crust:
		var one := Crustling.new()
		one.kind = c[0]
		one.id = "%d:%d" % [hollow.floor_no, crust.size()]
		one.home = Vector2(c[1], c[2])
		one.lamp = c[3] if c.size() > 3 else -1
		one.hollow = hollow
		one.works = self
		add_child(one)
		crust.append(one)
	_lift(Vector2(plan.lift[0], plan.lift[1]), PI, "lift")
	if not plan.down.is_empty():
		_lift(Vector2(plan.down[0], plan.down[1]), 0.0, "liftdown")
	for h: Array in plan.halls:   # just enough to see the shape of the place by
		var fill := OmniLight3D.new()
		fill.position = Vector3(h[0].x, h[2] + plan.high * 0.62, h[0].y)
		fill.omni_range = h[1] * 1.9 + 4.0
		fill.light_color = Color(plan.light[0])
		fill.light_energy = plan.light[1] * 3.4
		fill.light_specular = 0.0
		add_child(fill)
	[_first, _second, _third, _fourth][hollow.floor_no].call()


func _set_down(model: String, p: Vector2, yaw := 0.0, size := 1.0) -> Node3D:
	var node := thing(model, Vector3(p.x, cave.floor_at(p), p.y), yaw, size)
	add_child(node)
	return node


## Something round and solid; with a tag she can use it.
func _drum(p: Vector2, r: float, high: float, tag := "") -> void:
	_solid.append([p, r])
	var body := StaticBody3D.new()
	if tag != "":
		body.collision_layer = 3
		body.set_meta("hollow", tag)
	else:
		body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = r
	shape.shape.height = high
	body.add_child(shape)
	body.position = Vector3(p.x, cave.floor_at(p) + high / 2.0, p.y)
	add_child(body)


func obstacle(p: Vector2, room: float) -> bool:
	return _solid.any(func(s: Array) -> bool: return p.distance_to(s[0]) < float(s[1]) + room)


func _lift(p: Vector2, yaw: float, tag: String) -> void:
	_set_down("mine_lift", p, yaw)
	_solid.append([p, 1.5])
	var on := Node3D.new()
	on.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, cave.floor_at(p), p.y))
	add_child(on)
	for wall: Array in [[Vector3(2.6, 3.0, 0.2), Vector3(0, 1.5, -1.25)], [Vector3(0.2, 3.0, 2.6), Vector3(-1.25, 1.5, 0)], [Vector3(0.2, 3.0, 2.6), Vector3(1.25, 1.5, 0)]]:
		touch(on, tag, wall[0], wall[1], 3)
	touch(on, tag, Vector3(2.2, 2.4, 1.4), Vector3(0, 1.3, -0.5))


# ---- lanterns ----

func _lamp(p: Vector2, way: bool) -> void:
	var y := cave.floor_at(p)
	add_child(thing("way_lamp" if way else "road_lamp", Vector3(p.x, y, p.y)))
	var light := OmniLight3D.new()
	light.position = Vector3(p.x + (0.42 if way else 0.0), y + (1.95 if way else 2.55), p.y)
	light.light_color = Color("ffc07a") if way else Color("8fbcff")
	light.omni_range = 11.0
	light.light_energy = 2.8
	add_child(light)
	var flame: Node3D = thing("way_flame", light.position, 0.0, 0.95) if way else Palette.cyl(0.25, 0.21, 0.5, Color("e4f0ff"), light.position, true)
	add_child(flame)
	_drum(p, 0.25, 2.8, "" if way else "lamp:%d" % (lamps.size() - plan.ways_lamps.size()))
	lamps.append({"at": p, "lit": true, "light": light, "flame": flame, "way": way})
	if way:
		_set_lit(lamps[-1], lamps.size() == 1)


func _set_lit(l: Dictionary, on: bool) -> void:
	l.lit = on
	l.light.visible = on
	l.flame.visible = on


func _road(i: int) -> Dictionary:
	return lamps[plan.ways_lamps.size() + i]


func lamp_lit(i: int) -> bool:
	return _road(i).lit


func snuff(i: int) -> void:
	_set_lit(_road(i), false)
	Sound.at("whoosh", _road(i).light.global_position, -8.0, 0.1)


## The way lantern she is standing by, lit if it wasn't; -1 for none.
func near_lantern() -> int:
	for i in plan.ways_lamps.size():
		if lamps[i].at.distance_to(hollow.her()) < 4.0:
			if not lamps[i].lit:
				_set_lit(lamps[i], true)
				Sound.at("spell", lamps[i].light.global_position, -8.0, 0.1)
			return i
	return -1


func peace() -> bool:
	return not crust.any(func(c: Crustling) -> bool: return c.cross()) and not (big and big.cross())


func freed(who: Crustling) -> void:
	hollow.tell("freed", "The stone falls off, and there's somebody in there. They blink at you. They'd like to be friends, if that's all right")
	StoryState.set_flag("hollow_met_one")
	if who.kind == "drip":
		_set_lit(_road(who.lamp), true)


# ---- knocking on the rock ----

func _vein(k: int, v: Array) -> void:
	var p := Vector2(v[1], v[2])
	var node := _set_down("vein_" + v[0], p, v[3])
	_drum(p - Vector2(sin(v[3]), cos(v[3])) * 0.35, 0.95, 1.8)
	var one := {"id": "%d-%d" % [hollow.floor_no, k], "kind": v[0], "node": node, "knobs": [], "sing": randi() % 3, "left": KNOCKS, "light": OmniLight3D.new()}
	for s in 3:
		var at := Vector3([-0.62, 0.05, 0.66][s], [0.72, 1.22, 0.64][s], [0.42, 0.55, 0.42][s])
		var knob := thing("knob_" + v[0], at)
		node.add_child(knob)
		touch(node, "knob:%d:%d" % [k, s], Vector3(0.56, 0.56, 0.6), at + Vector3(0, 0, 0.12))
		one.knobs.append(knob)
	one.light.omni_range = 2.6
	one.light.light_color = Factory.ITEMS[ORES[v[0]]].color.lightened(0.2)
	node.add_child(one.light)
	_veins.append(one)
	if _resting(one):
		_quiet(one)


func _resting(v: Dictionary) -> bool:
	for flag: String in StoryState.flags.keys():
		if flag.begins_with("vein:%s:" % v.id):
			if flag.get_slice(":", 2).to_int() > Town.day():
				return true
			StoryState.flags.erase(flag)
	return false


func _quiet(v: Dictionary) -> void:
	v.left = 0
	v.light.visible = false
	for knob: Node3D in v.knobs:
		knob.visible = false


func knock(k: int, s: int) -> void:
	var v: Dictionary = _veins[k]
	if v.left <= 0:
		return
	var item: String = ORES[v.kind]
	var sang: bool = s == v.sing
	var at: Vector3 = v.knobs[s].global_position
	hollow.player.cast(at, "gather", Factory.ITEMS[item].color)
	Sound.at("crack", at, -5.0, 0.15)
	if sang:
		Sound.at("glass", at, -3.0, 0.05)
	hollow.puff(at, Factory.ITEMS[item].color, 26 if sang else 10)
	Factory.add_items(item, (2 if v.kind == "echo" else 4) if sang else 1)
	if not sang:
		hollow.tell("knock", "A little came away. Another part of it is humming. Knock where it sings")
	v.left -= 1
	if v.left == 0:
		StoryState.set_flag("vein:%s:%d" % [v.id, Town.day() + REST])
		_quiet(v)
		hollow.tell("rest", "That's all it can spare. It will sing again in a few days")
		return
	v.sing = (v.sing + 1 + randi() % 2) % 3


## Which knob sings: it swells and shines, and now and then it can be heard.
func _hum(delta: float) -> void:
	var beat := pow(maxf(sin(_tick * 3.4), 0.0), 2.0)
	for v in _veins:
		if v.left <= 0:
			continue
		for s in 3:
			v.knobs[s].scale = v.knobs[s].scale.lerp(Vector3.ONE * (1.0 + (0.28 * beat if s == v.sing else 0.0)), 1.0 - exp(-14.0 * delta))
		v.light.position = v.knobs[v.sing].position + Vector3(0, 0, 0.5)
		v.light.light_energy = 0.4 + 2.4 * beat
		if fmod(_tick, 1.848) < delta and v.node.global_position.distance_to(hollow.player.global_position) < 7.0:
			Sound.at("glass", v.knobs[v.sing].global_position, -19.0, 0.02)


# ---- the first floor: Garrick, the cart, a stone with opinions ----

func _first() -> void:
	_garrick = SchoolPerson.new()
	_garrick.id = "garrick_below"
	_garrick.tag = "hollow"
	_garrick.position = Vector3(-3.4, cave.floor_at(Vector2(-3.4, -1.8)), -1.8)
	add_child(_garrick)
	_garrick.look(1.0)
	var mended := StoryState.has_flag("rails_run")
	var cart := _set_down("mine_cart", HollowPlans.CART, 1.1 if mended else 1.7)
	if mended:
		cart.add_child(thing("cart_load", Vector3.ZERO))
	else:
		cart.rotation.z = 0.42
		cart.position.y += 0.12
	_drum(HollowPlans.CART, 0.8, 1.2, "cart")
	if StoryState.has_flag("hollow_boulder"):
		return
	_boulder = Node3D.new()
	_boulder.position = Vector3(HollowPlans.BOULDER.x, cave.floor_at(HollowPlans.BOULDER), HollowPlans.BOULDER.y)
	_boulder.rotation.y = 0.75
	add_child(_boulder)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caps := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 7:
		var faces := Rock.cuts(20 + k, 15)
		var big := Vector3(1.0, 0.9, 1.0) * (1.5 - 0.10 * k)
		var on := Transform3D(Basis(Vector3.UP, k * 2.0).scaled_local(big), Vector3([0.0, -1.6, 1.6, -0.8, 0.9, -2.4, 2.4][k], [1.2, 0.9, 0.9, 2.5, 2.5, 0.6, 0.6][k], [0.0, 0.2, -0.2, 0.1, 0.0, 0.0, 0.0][k]))
		Rock.add(st, on, faces, Color("6e6478").lightened(0.05 * (k % 3)), 15)
		for i in 15:   # they like the sides that look out into the hall
			var way := Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.15, 1.0), 0.7).normalized()
			var up := (on.basis.inverse().transposed() * way).normalized()
			var size := rng.randf_range(0.6, 1.5)
			caps.append(Transform3D(Basis(Quaternion(Vector3.UP, (up + Vector3(0, 0.5, 0)).normalized())).scaled_local(Vector3.ONE * size), on * (on.basis.orthonormalized().inverse() * way * Rock.reach(faces, on.basis.orthonormalized().inverse() * way))))
	st.index()
	st.generate_normals()
	var stone := MeshInstance3D.new()
	stone.mesh = st.commit()
	stone.material_override = Rock.paint(0.30, 1.3, 0.45)
	_boulder.add_child(stone)
	for part: Array in [[[[-0.04, 0.03], [0.05, 0.022]], "d8efe0", false], [[[0.035, 0.0], [0.045, 0.085], [0.06, 0.10], [0.085, 0.085], [0.11, 0.045], [0.118, 0.0]], "6fd8ac", true]]:
		var cap := SurfaceTool.new()
		cap.begin(Mesh.PRIMITIVE_TRIANGLES)
		Masonry.lathe(cap, Vector3.ZERO, part[0], Color.WHITE, 9)
		var all := MultiMeshInstance3D.new()
		all.multimesh = MultiMesh.new()
		all.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		all.multimesh.mesh = cap.commit()
		all.multimesh.instance_count = caps.size()
		for i in caps.size():
			all.multimesh.set_instance_transform(i, caps[i])
		all.material_override = Palette.toon(Color(part[1]), 1.0, part[2])
		all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_boulder.add_child(all)
	touch(_boulder, "boulder", Vector3(5.8, 3.8, 3.0), Vector3(0, 1.9, 0), 3)


func _mend_cart() -> void:
	var missing := Factory.bag_missing(TOLL)
	if not missing.is_empty():
		hollow.said.emit("It wants %s" % " and ".join(missing.keys().map(func(id: String) -> String: return "%d more %s" % [missing[id], Factory.ITEMS[id].name])))
		return
	Factory.spend(TOLL)
	StoryState.set_flag("rails_run")
	Sound.play("roll", -4.0)
	hollow.said.emit("Up, and on. It rolls off as if it had only been waiting. The carts tip out at the old mine, up top: a Crystal Chipper can work there")
	hollow.build._message_timer = 8.0
	hollow.grow_again()


func _soften_boulder() -> void:
	if _boulder == null:
		return
	if not StoryState.has_flag("told:boulder"):
		hollow.tell("boulder", "It fills the whole way. It's covered in little pale green caps, that shine. Something made from those might agree with it")
		return
	if not Factory.bag_missing({"glowcap_salve": 1}).is_empty():
		hollow.said.emit("A Glowcap Salve would do it. %s" % ("There's one in a chest at home: bring it along in your bag" if Factory.stored("glowcap_salve") > 0 else "Two glowcaps, in a cauldron"))
		return
	Factory.spend({"glowcap_salve": 1})
	StoryState.set_flag("hollow_boulder")
	hollow.player.cast(_boulder.global_position + Vector3(0, 1.6, 0), "offer", Factory.ITEMS.glowcap_salve.color)
	Sound.at("bubble", _boulder.global_position, 0.0, 0.1)
	hollow.said.emit("The stone sighs, and goes soft, and sits down out of the way")
	for body in _boulder.find_children("*", "StaticBody3D", true, false):
		body.queue_free()
	create_tween().tween_property(_boulder, "scale", Vector3(1.25, 0.03, 1.25), 1.8).set_trans(Tween.TRANS_SINE)
	_boulder = null


# ---- the second: a beam to turn, a bridge of light, nine bells ----

## An eighth of a turn, as a way over the ground: 0 is +X, 2 is +Z, 6 is -Z.
static func way_of(k: int) -> Vector2:
	return Vector2.from_angle(k * TAU / 8.0)


func _second() -> void:
	_set_down("light_eye", HollowPlans.NICHE, PI / 2.0)
	_drum(HollowPlans.NICHE, 0.6, 2.0, "niche")
	for i in 2:
		_lens.append(_set_down("light_lens", HollowPlans.LENSES[i]))
		_drum(HollowPlans.LENSES[i], 0.6, 2.2, "lens:%d" % i)
	_set_down("light_eye", HollowPlans.EYE, -PI / 2.0)
	_drum(HollowPlans.EYE, 0.6, 2.0)
	for i in 3:
		var beam := Palette.cyl(0.07, 0.07, 1.0, Color("cfe6ff"), Vector3.ZERO, true)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		_beams.append(beam)
	if StoryState.has_flag("hollow_bridge"):
		_turns.assign(HollowPlans.RIGHT)
	_shine()
	_gate = _set_down("nine_gate", HollowPlans.GATE)
	var disc := thing("gate_disc", Vector3(0, 3.0, 0))
	disc.name = "Disc"
	_gate.add_child(disc)
	touch(_gate, "gate", Vector3(6.4, 6.0, 0.8), Vector3(0, 3.0, 0), 3).name = "Shut"
	for s: float in [-1.0, 1.0]:
		_drum(HollowPlans.GATE + Vector2(4.7 * s, 0), 1.0, 5.0)
	for k in 9:
		var a := PI * (0.06 + 0.88 * k / 8.0)
		var bell := thing("gate_bell", Vector3(cos(a) * 3.9, 2.95 + sin(a) * 3.9, 1.0))
		_gate.add_child(bell)
		_bells.append(bell)
	for k in 5:
		var bell := thing("gate_bell", Vector3(-2.4 + 1.2 * k, 1.75, 3.0), 0.0, 1.35)
		_gate.add_child(bell)
		_bells.append(bell)
		touch(_gate, "bell:%d" % k, Vector3(0.8, 0.9, 0.6), Vector3(-2.4 + 1.2 * k, 1.5, 3.0))
	_gate.add_child(Palette.box(Vector3(6.2, 0.09, 0.09), Color("d8b36a"), Vector3(0, 1.82, 3.0)))
	for s: float in [-3.1, 3.1]:
		_gate.add_child(Palette.cyl(0.07, 0.10, 1.85, Color("a199b4"), Vector3(s, 0.92, 3.0)))
	if StoryState.has_flag("hollow_gate"):
		_open_gate(0.0)


## Lets the light run from the niche as far as it gets.
func _shine() -> void:
	for i in 2:
		_lens[i].rotation.y = PI / 2.0 - way_of(_turns[i]).angle()
	var on := StoryState.has_flag("hollow_source")
	var from: Vector2 = HollowPlans.NICHE
	var stops: Array = [HollowPlans.LENSES[0], HollowPlans.LENSES[1], HollowPlans.EYE]
	for i in 3:
		_beams[i].visible = on
		if not on:
			continue
		var to: Vector2 = stops[i]
		if i > 0:
			var way := way_of(_turns[i - 1])
			on = way.dot((to - from).normalized()) > 0.985
			if not on:
				to = from
				while cave.edge(to) < 0.4 and to.distance_to(from) < 24.0:
					to += way * 0.4
		var a := Vector3(from.x, cave.level(from) + 1.62, from.y)
		var b := Vector3(to.x, cave.level(to) + 1.62, to.y)
		_beams[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) / 2.0)
		from = to
	if on and _bridge == null:
		_make_bridge()
		if not StoryState.has_flag("hollow_bridge"):
			StoryState.set_flag("hollow_bridge")
			Sound.play("crossing", -7.0)
			hollow.said.emit("The light goes in at the eye, and comes out as a bridge")


func _make_bridge() -> void:
	_bridge = Node3D.new()
	add_child(_bridge)
	var a: Vector2 = HollowPlans.BRIDGE[0]
	var b: Vector2 = HollowPlans.BRIDGE[1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := PackedVector3Array()
	var n := 16
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var q := a.lerp(b, float(k + 1) / n)
		var ya := 0.06 + sin(PI * k / n) * 0.9
		var yb := 0.06 + sin(PI * (k + 1) / n) * 0.9
		var quad := [Vector3(p.x - 1.6, ya, p.y), Vector3(p.x + 1.6, ya, p.y), Vector3(q.x + 1.6, yb, q.y), Vector3(q.x - 1.6, yb, q.y)]
		var uv := [Vector2(0, float(k) / n), Vector2(1, float(k) / n), Vector2(1, float(k + 1) / n), Vector2(0, float(k + 1) / n)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.add_vertex(quad[i])
			solid.append(quad[i])
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = CloudIsles._paint(CloudIsles.GLOWING.replace("vec3(1.0, 0.70, 0.26), vec3(1.0, 0.86, 0.50)", "vec3(0.42, 0.66, 1.0), vec3(0.82, 0.93, 1.0)"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bridge.add_child(node)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.backface_collision = true
	shape.shape.set_faces(solid)
	body.add_child(shape)
	_bridge.add_child(body)
	for t: float in [0.2, 0.5, 0.8]:
		var light := OmniLight3D.new()
		light.position = Vector3(a.lerp(b, t).x, 1.6, a.lerp(b, t).y)
		light.light_color = Color("9cc8ff")
		light.omni_range = 7.0
		light.light_energy = 0.9
		_bridge.add_child(light)


func _sing_tune() -> void:
	for k in HollowPlans.TUNE.size():
		var tw := create_tween()
		tw.tween_interval(0.62 * k + 0.2)
		tw.tween_callback(_chime.bind(HollowPlans.TUNE[k]))


func _chime(k: int) -> void:
	var bell := _bells[9 + k]
	Sound.play("ding", -5.0, [0.75, 0.84, 1.0, 1.12, 1.33][k])
	hollow.puff(bell.global_position - Vector3(0, 0.2, 0), Color("ffe6a8"), 8)
	_swing(bell, 0.0)


func _swing(bell: Node3D, wait: float) -> void:
	var tw := bell.create_tween()
	tw.tween_interval(wait + 0.01)
	tw.tween_property(bell, "rotation:x", 0.5, 0.08)
	tw.tween_property(bell, "rotation:x", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func ring(k: int) -> void:
	_chime(k)
	if StoryState.has_flag("hollow_gate"):
		return
	_rung = _rung + 1 if k == HollowPlans.TUNE[_rung] else int(k == HollowPlans.TUNE[0])
	if _rung == HollowPlans.TUNE.size():
		StoryState.set_flag("hollow_gate")
		Sound.play("wake", -6.0)
		Sound.at("groan", _gate.global_position, 0.0, 0.0)
		hollow.said.emit("Nine bells answer, all by themselves. The door rolls aside, for the first time since the ninth keeper")
		_open_gate(2.6)


func _open_gate(time: float) -> void:
	_gate.get_node("Shut").queue_free()
	var disc: Node3D = _gate.get_node("Disc")
	if time == 0.0:
		disc.position = Vector3(6.4, 3.0, -0.7)
		return
	for k in 9:
		_swing(_bells[k], 0.12 * k)
	hollow.shudder(0.3)
	var tw := create_tween()
	tw.tween_property(disc, "position:z", -0.7, 0.4)
	tw.tween_property(disc, "position:x", 6.4, time).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(disc, "rotation:z", -1.93, time).set_trans(Tween.TRANS_SINE)


# ---- the third: water that says things back, and somebody across the road ----

func _third() -> void:
	_water = MeshInstance3D.new()
	_water.mesh = PlaneMesh.new()
	_water.mesh.size = Vector2(46, 24)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.035, 0.16, 0.21, 0.88)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.30
	paint.metallic_specular = 0.6
	paint.emission_enabled = true
	paint.emission = Color("06262c")
	_water.material_override = paint
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.position = Vector3(0, -2.6 if StoryState.has_flag("hollow_water") else -0.42, plan.pits[0][0].y)
	add_child(_water)
	for i in HollowPlans.STONES.size():
		_set_down("echo_stone", HollowPlans.STONES[i])
		_drum(HollowPlans.STONES[i], 0.55, 2.0, "echo:%d" % i)
	big = OldStubborn.new()
	big.hollow = hollow
	big.works = self
	big.home = HollowPlans.BOSS
	add_child(big)
	for i in HollowPlans.BRAZIERS.size():
		var node := _set_down("brazier", HollowPlans.BRAZIERS[i])
		_drum(HollowPlans.BRAZIERS[i], 0.55, 1.6, "brazier:%d" % i)
		var light := OmniLight3D.new()
		light.position = Vector3(0, 1.8, 0)
		light.light_color = Color("ff9a4d")
		light.omni_range = 9.0
		light.light_energy = 2.4
		node.add_child(light)
		var fire := Node3D.new()
		for k in 5:
			fire.add_child(Palette.cyl(0.13, 0.0, 0.5 + 0.12 * (k % 3), Color("ff9a3c") if k % 2 else Color("ffd070"), Vector3(cos(k * 2.4) * 0.17 * float(k > 0), 1.38, sin(k * 2.4) * 0.17 * float(k > 0)), true))
		node.add_child(fire)
		_fires.append({"light": light, "fire": fire, "lit": false})
		kindle(i, big.soft)


func kindle(i: int, on: bool) -> void:
	_fires[i].lit = on
	_fires[i].light.visible = on
	_fires[i].fire.visible = on


func braziers_out() -> void:
	for i in _fires.size():
		kindle(i, false)


func braziers_lit() -> int:
	return _fires.filter(func(f: Dictionary) -> bool: return f.lit).size()


func sneeze() -> void:
	Sound.at("whoosh", big.global_position, 2.0, 0.05)
	var lit := range(_fires.size()).filter(func(i: int) -> bool: return _fires[i].lit)
	if not lit.is_empty():
		kindle(lit.pick_random(), false)
		hollow.tell("sneeze", "It sneezes, and one of the fires goes out. Bless you")


## A word to one of the stones: another says it back, and that is the one to go to next.
func say_to(i: int) -> void:
	if _echo_wait > 0.0:
		return
	_chirp(i, 0.0)
	if StoryState.has_flag("hollow_water"):
		return
	if _echo >= 0 and i != _echo:
		_echoed = 0
		hollow.tell("echo", "The water goes quiet, and waits for you to begin again. Which stone answered?")
	elif _echo >= 0:
		_echoed += 1
	_echo = HollowPlans.ANSWERS[i]
	if _echoed >= 3:
		StoryState.set_flag("hollow_water")
		create_tween().tween_property(_water, "position:y", -2.6, 5.0).set_trans(Tween.TRANS_SINE)
		Sound.play("wake", -7.0)
		hollow.said.emit("The water has said all that it was keeping. It sinks away, very politely, and there's a road underneath")
		return
	_echo_wait = 1.0
	_chirp(_echo, 0.9)


func _chirp(i: int, wait: float) -> void:
	var tw := create_tween()
	tw.tween_interval(wait + 0.01)
	tw.tween_callback(func():
		var p: Vector2 = HollowPlans.STONES[i]
		Sound.play("glass", -4.0 if wait == 0.0 else -8.0, [0.7, 0.88, 1.05, 1.32][i])
		hollow.puff(to_global(Vector3(p.x, cave.floor_at(p) + 1.5, p.y + 0.4)), Color("8ff6ea"), 22))


# ---- the fourth ----

func _fourth() -> void:
	_wall = thing("warm_wall", Vector3(0, -0.9, -33.0))
	_wall.scale = Vector3(1.55, 1.12, 0.55)
	add_child(_wall)
	for skin in _wall.find_children("*", "MeshInstance3D", true, false):   # there's nothing behind it to be in its shadow
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	touch(self, "wall", Vector3(24.0, 6.0, 5.0), Vector3(0, 2.4, -32.9), 3)
	for x: float in [-9.0, 0.0, 9.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, 3.4, -26.0)
		light.light_color = Color("ff9e6a")
		light.omni_range = 13.0
		add_child(light)
		_warm.append(light)


func _hand_on_wall() -> void:
	if StoryState.has_flag("hollow_done"):
		Sound.play("breath", -6.0)
		hollow.said.emit("In, and out. It knows it's you")
		return
	var spot := Vector2(0, -29.4)
	hollow._put(spot, 0.0)
	var c := to_global(Vector3(0, cave.floor_at(spot), spot.y))
	hollow.scene.kept = "At the bottom of the mountain"
	Sound.play("breath", 0.0)
	hollow.scene.play([
		{"from": c + Vector3(6.5, 5.0, 14.0), "to": c + Vector3(4.0, 3.6, 10.0), "look": c + Vector3(0, 3.0, -3.0), "time": 6.0, "fov": 54.0,
			"text": "This was the very bottom. There was only a wall, and it was warm."},
		{"from": c + Vector3(2.0, 1.5, 1.6), "to": c + Vector3(1.6, 1.45, 1.2), "look": c + Vector3(0, 1.3, -0.6), "time": 6.5, "fov": 42.0,
			"text": "She knew whose side it was, by now. She put her hand on it. It went out, and it came back in."},
		{"from": c + Vector3(-2.6, 1.2, 2.2), "to": c + Vector3(-2.2, 1.3, 1.8), "look": c + Vector3(0, 0.9, -0.6), "time": 8.5, "fov": 42.0, "at": 1.5,
			"act": func():
				Sound.play("tender", -6.0)
				hollow.puff(c + Vector3(0, 1.4, -0.8), Color("ffb878"), 40),
			"text": "She hadn't brought anything to dig with. She only asked, about a bell. And something small came loose, by itself, and rolled to her feet."},
		{"from": c + Vector3(3.0, 2.2, 9.0), "to": c + Vector3(5.0, 5.4, 17.0), "look": c + Vector3(0, 2.6, -3.0), "time": 6.5, "fov": 54.0,
			"text": "Then she sat with it for a while, the way you do with a friend."},
	])
	hollow.scene.ended.connect(func():
		StoryState.set_flag("hollow_done")
		StoryState.set_flag("bell_silver")
		Factory.add_items("hearthgem", 1)
		Shops.owned["decor:ever_hearth"] = true
		Shops.changed.emit()
		hollow.said.emit("A Hearthgem, for a fire of your own: Tab, Decor, Everwarm Hearth. And a piece of silver that hums. That one is for a bell")
		hollow.build._message_timer = 9.0, CONNECT_ONE_SHOT)


# ---- what she can do ----

func _by_id(id: String) -> Crustling:
	return crust.filter(func(c: Crustling) -> bool: return c.id == id)[0]


func hint(what: String) -> String:
	var i := what.get_slice(":", 1).to_int()
	match what.get_slice(":", 0):
		"person":
			return "E  Talk to Garrick"
		"crust":
			return _by_id(what.trim_prefix("crust:")).hint()
		"stubborn":
			return big.hint()
		"knob":
			return "E  Knock" if _veins[i].left > 0 else "It's resting"
		"lamp":
			return "" if _road(i).lit else "LMB  Light it"
		"cart":
			return "" if StoryState.has_flag("rails_run") else "E  Set it back on its rails  (6 Planks, 4 Copperbloom)"
		"boulder":
			return "E  Pour out a Glowcap Salve" if StoryState.has_flag("told:boulder") else "E  Have a look at it"
		"niche":
			return "" if StoryState.has_flag("hollow_source") else "E  Hold up the Storm Lamp"
		"lens":
			return "" if StoryState.has_flag("hollow_bridge") else "E  Turn it"
		"gate":
			return "E  Listen at the door"
		"bell":
			return "E  Ring it"
		"echo":
			return "E  Say something to the stone"
		"brazier":
			return "" if _fires[i].lit else "LMB  Light it"
		"wall":
			return "E  Put your hand on it"
	return ""


func use(what: String) -> void:
	var i := what.get_slice(":", 1).to_int()
	match what.get_slice(":", 0):
		"person":
			hollow.talk.emit(_garrick)
		"crust":
			if _by_id(what.trim_prefix("crust:")).soft:
				_by_id(what.trim_prefix("crust:")).greet()
		"stubborn":
			if big.soft:
				big.greet()
		"knob":
			knock(i, what.get_slice(":", 2).to_int())
		"cart":
			if not StoryState.has_flag("rails_run"):
				_mend_cart()
		"boulder":
			_soften_boulder()
		"niche":
			if not StoryState.has_flag("hollow_source"):
				StoryState.set_flag("hollow_source")
				Sound.play("spell", -6.0)
				hollow.said.emit("A bit of the storm stays behind in the niche, and shines across the hall. The lenses turn")
				_shine()
		"lens":
			if not StoryState.has_flag("hollow_bridge"):
				_turns[i] = (_turns[i] + 1) % 8
				Sound.at("tap", hollow.player.global_position, -4.0, 0.1)
				_shine()
		"gate":
			hollow.tell("gate", "It's humming five notes, and the bells in front of it stir. You may have heard a frog sing that")
			_rung = 0
			_sing_tune()
		"bell":
			ring(i)
		"echo":
			say_to(i)
		"wall":
			_hand_on_wall()


func spark(point: Vector3) -> void:
	for one in crust:
		if one.middle().distance_to(point) < one.reach():
			one.struck()
			return
	if big and big.global_position.distance_to(point) < 4.6:
		big.struck(point)
		return
	for i in _fires.size():
		if not _fires[i].lit and _fires[i].light.global_position.distance_to(point) < 1.9:
			kindle(i, true)
			Sound.at("spell", point, -6.0, 0.1)
			return
	for i in plan.road_lamps.size():
		if not _road(i).lit and _road(i).light.global_position.distance_to(point) < 2.7:
			_set_lit(_road(i), true)
			Sound.at("spell", point, -6.0, 0.1)
			return


# ---- all the time ----

## Water that is too cold, and a road with somebody across it. `p` is where she is, from the lift.
func mind(p: Vector3, delta: float) -> void:
	if _water and not StoryState.has_flag("hollow_water") and p.y < -0.62:
		hollow.player.move_and_collide(Vector3(0, 0.2, signf(p.z - plan.pits[0][0].y)) * 6.0 * delta)
		hollow.tell("cold", "It's as cold as the space between two stars. Not that way. There are stones along the shore, with rings on them")
	if big and not big.soft and p.z < HollowPlans.BOSS.y - 6.5 and absf(p.x) < 6.0:   # nobody gets by
		hollow.player.global_position.z = Hollow.AT.z + HollowPlans.BOSS.y - 6.5


func _process(delta: float) -> void:
	_tick += delta
	_echo_wait = maxf(_echo_wait - delta, 0.0)
	_hum(delta)
	for f in _fires:
		if f.lit:
			f.fire.scale.y = 1.0 + 0.16 * sin(_tick * 11.0 + f.light.global_position.x)
	if _wall:
		var breath := sin(_tick * 0.9)
		_wall.scale.z = 0.55 + 0.05 * breath
		_wall.position.z = -33.0 + 0.2 * breath
		for light in _warm:
			light.light_energy = 1.7 + 0.6 * breath
		if fmod(_tick, 6.98) < delta:
			Sound.play("breath", -12.0)
