class_name Undercloud
extends UnderLand
## The green country in the west, and who has been living in it. There's a ship across the gorge that three
## people tell three stories about; there are forty boxes in it, and a book. One of the boxes belongs to
## somebody. Then there are three stones to say good morning to, and something to be sent, a good deal late.
## The country itself is in UnderLand, the words are in UnderWords, the flying is in DragonRide.

const GATE := Vector3(24, 96, 650)
const OUT := 1040.0               # past this, it's home
const LOOK := 26
const MAELIS := HOME + Vector3(6.5, 0, -2.0)
const FENNA := HOME + Vector3(-11, 0, 10)
const WARM := Vector3(-215, 0, 53)    # where the air goes up, between the two towers
const DECK := Vector3(-12, 0, 0)      # aboard: where they stand, in the evening
const ORDER := ["flat", "thin", "ring"]
## What there is to see on her deck, before the door: where, and which way it's turned.
const SEEN := {"helm": [Vector3(35, 0, 0), -PI / 2.0], "horn": [Vector3(39, 0, -4.6), -0.9], "lamp": [Vector3(46.6, 0, -2.9), -PI / 2.0]}

var ride: DragonRide
var _folk := {}
var _door: Node3D
var _hers: Node3D                 # the box with a leaf on it
var _beams := {}
var _was := INF                   # which side of the ring she was
var _small := {}
var _leaves: CPUParticles3D
var _crowd: Array = []
var _lamps: Array = []


static func open() -> bool:
	return Quests.is_active("rowan_cloud") or Quests.is_completed("rowan_cloud")


func _ready() -> void:
	ride = build.dragon


func doorstep() -> Array:
	return [HOME + Vector3(0, 0.3, 4), 0.0]


func way_home() -> Array:
	return [Vector3(-60, Island.height(-60, 60) + 0.3, 60), 0.0]


func song() -> String:
	return "town_night" if _late > 0.5 else "grove"


func underfoot(p: Vector3) -> String:
	var q := _ship.global_transform.affine_inverse() * p
	return "wood" if absf(q.x) < LONG / 2.0 and absf(q.z) < 9.0 and q.y > -0.5 else "stone" if p.y - middle.y > LEVEL + 24.0 else "grass"


# ---- there and back ----

func _go_in() -> void:
	veil(func():
		raise()
		ride.move(middle + GATE, 0.0)
		wear(true)
		came()
		if not has("in"):
			mark("in")
			var r := ring_at().origin
			_along([GATE, Vector3(66, 62, 330), r + Vector3(0, 3, 30), r + Vector3(-4, 4, -20), Vector3(16, 66, 40), Vector3(-2, 92, 6), Vector3(-24, 108, -34), Vector3(-20, 130, -150)], UnderWords.FIRST, {}, "Something that had arrived", func():
				said.emit("There's a tree, by the near end of it, and somebody under the tree")), Color(0.94, 0.98, 1.0))


func _go_out() -> void:
	veil(func():
		wear(false)
		left()
		ride.move(Vector3(-DragonRide.EDGE + 70.0, 130, 0), -PI / 2.0), Color(0.94, 0.98, 1.0))


func veil(then: Callable, colour := Color(0.97, 0.95, 0.98)) -> void:
	Sound.play("whoosh", -9.0)
	super(then, colour)


## Where the dragon may fly to.
func keep(p: Vector3) -> Vector3:
	var q := p - middle
	q.y = clampf(q.y, maxf(ground(q.x, q.z), 0.0) + 3.6, 520.0)
	return middle + q


func came() -> void:
	if has("hold") and not has("worked"):      # in from before there was anything to look at
		mark("worked")
	player._model.visible = true
	_door.visible = not has("hold")
	_door.get_node("Shut").process_mode = Node.PROCESS_MODE_DISABLED if has("hold") else Node.PROCESS_MODE_INHERIT
	for which: String in ORDER:
		_beams[which].visible = has("stone:" + which)
	_wake(1.0 if has("home") else 0.0)
	_ring_stone.set_shader_parameter("awake", 0.6 if has("stone:ring") else 0.0)
	_was = INF
	hour(_evening())


func left() -> void:
	if ride.state == "down":
		ride.vanish()


func _evening() -> float:
	return 1.0 if has("home") and (Town.hour() >= 18.5 or Town.hour() < 5.0) else 0.0


## How far the ship, and what's over it, have woken up.
func _wake(k: float) -> void:
	_plate.set_shader_parameter("awake", k)
	_heap.set_shader_parameter("lamps", k)
	_spires.set_shader_parameter("lamps", k)
	_windows.set_shader_parameter("lamps", k)
	_cloud.position = CLOUD * lerpf(1.0, 0.86, k)


# ---- who and what is there ----

func _build() -> void:
	super()
	for one: Array in [["maelis", MAELIS, HOME + Vector3(-6, 0, 8)], ["fenna", FENNA, HOME], ["tavren", aboard(Vector3(47, 0, 15)), HOME]]:
		var at: Vector3 = on_land(Vector3(one[1].x, 0.05, one[1].z))
		_folk[one[0]] = person(one[0], at, atan2(one[2].x - at.x, one[2].z - at.z))
	_front()
	_on_deck()
	_coat()
	for which: String in ["flat", "thin"]:
		stand("sites/echo_stone", stone_at(which), PI, 1.5, true)
		touch("stone:" + which, Vector3(2.4, 3.2, 2.4), stone_at(which) + Vector3(0, 1.6, 0))
	for which: String in ORDER:
		var at := stone_at(which)
		_beams[which] = _beam(at + Vector3(0, 3.4 if which != "ring" else -30.0, 0), 0.32 if which != "ring" else 5.0)
	_warm_air()


func stone_at(which: String) -> Vector3:
	match which:
		"flat":
			return top_of(0) + Vector3(-7, 0, -9)
		"thin":
			return top_of(1) + Vector3(1.2, 0, 1.8)
	return ring_at().origin


func _beam(at: Vector3, r: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r * 1.8
	mesh.bottom_radius = r
	mesh.height = 420.0
	mesh.radial_segments = 20
	mesh.cap_top = false
	mesh.cap_bottom = false
	var mat := StarLight.paint(StarLight.BEAM.replace("1.0 - UV.y", "clamp(UV.y * 2.0, 0.0, 1.0)").replace("smoothstep(0.0, 0.02, UV.y)", "1.0"), _noise)
	mat.set_shader_parameter("tint", Color("5a90b8"))
	var mi := _mesh(mesh, mat, false)
	mi.position = at + Vector3(0, 210, 0)
	return mi


## The front of the ship: a wall across her, with a door in it, and what she brought.
func _front() -> void:
	var st := _begin()
	var t := 0.795
	var x := (t - 0.5) * LONG
	for i in 25:
		var z := (i - 12) * 0.62
		var g := _girth(t)
		var tall := g.y * sqrt(maxf(1.0 - pow(z / g.x, 2.0), 0.0))
		var low := maxf(_keel(t).y - tall, 0.0) if absf(z) > 1.0 else 3.1
		var top := _keel(t).y + tall
		if top - low < 0.2:
			continue
		Masonry.box(st, Transform3D(Basis(), Vector3(x, (low + top) / 2.0, z)), Vector3(0.24, top - low, 0.60), WHITE.darkened(0.06 * (i % 3)))
	Masonry.rib(st, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 2.0, 0)), Masonry.ogive(2.1, 1.5, 7), 0.22, 0.5, GOLD)
	for s: float in [-1.0, 1.0]:
		Masonry.box(st, Transform3D(Basis(), Vector3(x, 1.0, 1.16 * s)), Vector3(0.5, 2.0, 0.22), GOLD)
	var wall := _mesh(st.commit(), _plate, true, _ship)
	wall.create_trimesh_collision()
	_door = Node3D.new()
	_ship.add_child(_door)
	var leaf := _begin()
	Masonry.box(leaf, Transform3D(Basis(), Vector3(x, 1.55, 0)), Vector3(0.14, 3.1, 2.1), Color("c9b48a"))
	Masonry.box(leaf, Transform3D(Basis(), Vector3(x - 0.09, 1.55, 0)), Vector3(0.06, 3.0, 0.08), GOLD)
	for s: float in [-1.0, 1.0]:
		Masonry.lathe(leaf, Vector3(x - 0.16, 1.2, 0.2 * s), [[0.0, 0.05], [0.14, 0.07], [0.28, 0.05]], GOLD, 8)
	_mesh(leaf.commit(), _plate, true, _door)
	var shut := touch("front", Vector3(0.6, 3.1, 2.2), Vector3(x, 1.55, 0), _door)
	shut.collision_layer = 3
	shut.name = "Shut"
	# Forty boxes, each done up in a blanket, and one that's been left where one would see it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var goods := _begin()
	var dyes := [Color("a8604e"), Color("54708f"), Color("b8924a"), Color("66805e"), Color("7c6488"), Color("c8b898")]
	var cards := _begin()
	for i in 39:
		var side := 1.0 if i % 2 == 0 else -1.0
		var along := i / 2 % 7
		var at := Vector3(x + 1.5 + along * 0.84, 0.32 + i / 14 * 0.62, side * (3.0 - 0.10 * along + rng.randf_range(-0.08, 0.08)))
		var turn := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), at)
		var dye: Color = dyes[rng.randi() % 6]
		if i == 25:                    # the one that somebody has opened
			stand("sites/gift_open", at - Vector3(0, 0.31, 0), 0.0, 1.0, false, _ship)
			stand("sites/gift_shoes", at + Vector3(0.84, 0.335, 0.24), 0.0, 1.0, false, _ship)
			continue
		if i == 38:                    # her sister's, till it goes home
			_hers = Node3D.new()
			_ship.add_child(_hers)
			var own := _begin()
			Bundle.add(own, turn, Vector3(0.80, 0.63, 0.72), Color("66805e"), rng)
			_mesh(own.commit(), _paint, true, _hers)
			_hers.visible = not has("given")
		else:
			Bundle.add(goods, turn, Vector3(0.80, 0.63, 0.72), dye, rng)
		var on := turn * Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3(0, 0.05, -side * 0.405))
		if i == 38:
			var card := _begin()
			Masonry.box(card, on, Vector3(0.50, 0.17, 0.012), Color("efe4cc"))
			Masonry.box(card, on * Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(-0.18, 0, 0.006)), Vector3(0.075, 0.075, 0.008), Color("5f8a4a"))
			_mesh(card.commit(), _paint, false, _hers)
			_name_on(on * Transform3D(Basis(), Vector3(0.05, 0, 0)), "HALLA", _hers)
		else:
			Masonry.box(cards, on, Vector3(0.50, 0.17, 0.012), Color("efe4cc"))
			_name_on(on, UnderWords.LIDS[i % UnderWords.LIDS.size()], _ship)
	Bundle.add(goods, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x + 9.6, 0.31, 0)), Vector3(1.24, 0.64, 0.84), Color("a89a80"), rng)
	_mesh(goods.commit(), _paint, true, _ship)
	_mesh(cards.commit(), _paint, false, _ship)
	touch("boxes", Vector3(6.4, 2.2, 1.3), Vector3(x + 4.0, 1.1, 2.7), _ship)
	touch("boxes", Vector3(6.4, 2.2, 1.3), Vector3(x + 4.0, 1.1, -2.7), _ship)
	for one: Array in [["books", Vector3(x + 9.5, 0.62, -0.2), 1.2, 1.0], ["candle", Vector3(x + 9.6, 0.62, 0.34), 0.0, 1.2]]:
		stand("furniture/" + one[0], one[1], one[2], one[3], false, _ship)
	touch("log", Vector3(1.3, 1.6, 1.3), Vector3(x + 9.5, 0.9, 0), _ship)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffd9a0")
	glow.light_energy = 1.4
	glow.omni_range = 11.0
	glow.position = Vector3(x + 6.0, 3.4, 0)
	_ship.add_child(glow)


func _name_on(on: Transform3D, words: String, box: Node3D) -> void:
	var name_card := Label3D.new()
	name_card.text = words
	name_card.font = load("res://assets/ui/fonts/Caveat.ttf")
	name_card.font_size = 56
	name_card.pixel_size = 0.0021 * minf(1.0, 8.5 / words.length())
	name_card.modulate = Color("4a3a30")
	name_card.outline_size = 0
	name_card.shaded = true
	name_card.double_sided = false
	name_card.visibility_range_end = 13.0
	name_card.transform = on * Transform3D(Basis(), Vector3(0, 0, 0.009))
	box.add_child(name_card)


func _on_deck() -> void:
	for what: String in SEEN:
		var at: Vector3 = SEEN[what][0]
		_ship.add_child(ShopInteriors.furnish((load("res://assets/sites/ship_%s.glb" % what) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, SEEN[what][1]), at), 1, true))
		var tall: float = {"helm": 2.1, "horn": 1.8, "lamp": 2.4}[what]
		touch("look:" + what, Vector3(1.0, tall, 1.0), at + Vector3(0, tall / 2.0, 0), _ship).collision_layer = 3


func looked() -> int:
	return SEEN.keys().filter(func(w: String) -> bool: return has("look:" + w)).size()


## What hangs on the wall of Maelis's house.
func coat_at() -> Vector3:
	return house(1) + Vector3(0, 0, 4.3)


func _coat() -> void:
	var st := _begin()
	for s: float in [-1.0, 1.0]:
		for i in 11:
			var k := i / 10.0
			for layer: Array in [[lerpf(0.10, -1.45, k), lerpf(1.55, 1.05, k), 0.19, 0.0], [lerpf(0.05, -1.35, k), lerpf(0.85, 0.60, k), 0.16, 0.05]]:
				var way := Vector3(cos(layer[0]) * s, sin(layer[0]), 0)
				var side := Vector3(-way.y, way.x, 0)
				var root := Vector3(0.14 * s + 0.35 * s * (1.0 - k), 1.95 - 0.1 * k, 0.06 + layer[3] + 0.012 * i)
				var last := []
				for q in 7:
					var u := q / 6.0
					var broad: float = layer[2] * sin(PI * pow(u * 0.94 + 0.03, 0.6)) + 0.01
					var mid: Vector3 = root + way * layer[1] * u - Vector3(0, 0.10 * u * u, 0)
					var now := [mid - side * broad, mid + Vector3(0, 0, 0.03), mid + side * broad]
					if q > 0:
						for e in 2:
							Masonry.quad(st, last[e], now[e], now[e + 1], last[e + 1], Color("fbfaf4").darkened(0.10 * (1.0 - u) + 0.04 * (i % 2)))
					last = now
	var white := _paint.duplicate() as StandardMaterial3D
	white.emission_enabled = true
	white.emission = Color("b8a890")
	white.emission_energy_multiplier = 0.55
	var mi := _mesh(st.commit(), white)
	mi.position = coat_at()
	for s: float in [-1.0, 1.0]:
		add_child(Palette.cyl(0.03, 0.03, 0.4, Color("6a5038"), coat_at() + Vector3(0.45 * s, 2.02, -0.1)))
	touch("coat", Vector3(3.6, 2.6, 0.8), coat_at() + Vector3(0, 1.3, 0))


## Leaves, going up between the towers when everything else comes down.
func _warm_air() -> void:
	_leaves = CPUParticles3D.new()
	_leaves.amount = 90
	_leaves.lifetime = 9.0
	_leaves.preprocess = 9.0
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(6, 1, 6)
	_leaves.direction = Vector3.UP
	_leaves.spread = 4.0
	_leaves.gravity = Vector3.ZERO
	_leaves.initial_velocity_min = 5.0
	_leaves.initial_velocity_max = 7.5
	_leaves.orbit_velocity_min = 0.0
	_leaves.angular_velocity_min = -160.0
	_leaves.angular_velocity_max = 160.0
	_leaves.scale_amount_min = 0.6
	_leaves.scale_amount_max = 1.5
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.5, 0.62)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color("d8e88a")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.albedo_texture = Mirrormere._petal()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	leaf.material = paint
	_leaves.mesh = leaf
	_leaves.position = Vector3(WARM.x, top_of(1).y - 48.0, WARM.z)
	add_child(_leaves)


# ---- things to touch ----

func awake() -> int:
	return ORDER.filter(func(w: String) -> bool: return has("stone:" + w)).size()


func hint(tag: String) -> String:
	if busy or asking():
		return ""
	match tag:
		"dragon":
			return "E  Up you get" if ride.state == "down" else ""
		"front":
			if not has("asked"):
				return "It's shut. Ask Maelis about it"
			return "E  Say what you think happened" if looked() == 3 else "Look at the wheel, the lamp and the horn first (%d/3)" % looked()
		"boxes":
			return "E  Thirty-nine boxes" if has("box") else "E  Read the lids" if has("log") else "Forty boxes, with a name on every lid"
		"log":
			return "E  The pilot's book"
		"coat":
			return "E  Look" if has("given") else "Something white, on two pegs"
		"stone:flat", "stone:thin":
			return "" if has(tag) else "E  Say good morning to it" if has("given") else "A stone, with its face to the sky"
	if tag.begins_with("look:"):
		return "E  Look at " + UnderWords.LOOKS[tag.get_slice(":", 1)][0]
	if tag.begins_with("person:"):
		return "E  Talk to " + str(SchoolFolk.WHO[tag.get_slice(":", 1)].name)
	return ""


func use(tag: String) -> void:
	if busy or asking() or going or scene.playing():
		return
	match tag:
		"dragon":
			if ride.state == "down":
				ride.board()
		"front":
			if has("asked") and looked() == 3:
				said.emit(UnderWords.THINK)
				ask(UnderWords.GUESSES, _guess)
		"log":
			if not has("log"):
				mark("log")
				Sound.play("page_found", -5.0)
			pages.open(UnderWords.LOG)
		"boxes":
			if has("log") and not has("box"):
				mark("box")
				Sound.play("page_found", -6.0)
				said.emit(UnderWords.BOX_FOUND)
			elif has("box"):
				said.emit(UnderWords.BOXES_AGAIN)
		"coat":
			if has("given"):
				said.emit(UnderWords.COAT_AGAIN)
		"stone:flat", "stone:thin":
			if has("given") and not has(tag):
				_good_morning(tag.get_slice(":", 1))
	if tag.begins_with("look:"):
		mark(tag)
		Sound.play("tap", -8.0)
		said.emit(UnderWords.LOOKS[tag.get_slice(":", 1)][1])
	if tag.begins_with("person:"):
		_talk(tag.get_slice(":", 1))


func _talk(who: String) -> void:
	var lines: Array
	var then := func(): pass
	if has("home"):
		_small[who] = _small.get(who, Town.day() - 1) + 1
		lines = [UnderWords.AFTER[who][_small[who] % UnderWords.AFTER[who].size()]]
	elif not has("hello"):
		lines = UnderWords.HELLO if who == "maelis" else ["Maelis first! You have to do Maelis first!"] if who == "fenna" else ["You'll want Maelis. Under the tree. She's pretending that she hasn't seen you."]
		if who == "maelis":
			then = mark.bind("hello")
	elif who != "maelis":
		var words: Array = UnderWords.TAVREN if who == "tavren" else UnderWords.FENNA
		lines = words if not has(who) else UnderWords.TAVREN_AGAIN if who == "tavren" else UnderWords.FENNA_AGAIN
		then = mark.bind(who)
	elif not has("tavren") or not has("fenna"):
		lines = UnderWords.HELLO_AGAIN
	elif not has("asked"):
		lines = UnderWords.ASKED
		then = mark.bind("asked")
	elif not has("box"):
		lines = UnderWords.WAITING
	elif not has("given"):
		lines = UnderWords.TO_MAELIS
	elif awake() < 3:
		lines = ([UnderWords.KNEW] if looked() == 3 else []) + UnderWords.TOLD if not has("told") else UnderWords.STONES_WAITING
		then = mark.bind("told")
	else:
		lines = UnderWords.READY
	var npc: SchoolPerson = _folk[who]
	var coming := who == "maelis" and has("hello") and not has("home")
	var show_coat := coming and has("box") and not has("given")
	var evening := coming and has("given") and awake() == 3
	main.get_node("Talks").tell(npc, lines, func():
		then.call()
		if show_coat:
			_when_done(_see_the_coat)
		elif evening:
			_when_done(_go_aboard))


## As soon as they've stopped talking.
func _when_done(then: Callable) -> void:
	while main.get_node("Talks").camera.active():
		await get_tree().process_frame
	then.call()


func _guess(i: int) -> void:
	if i < UnderWords.BUT.size():
		said.emit(UnderWords.BUT[i])
		return
	mark("worked")
	_open_front()


func _open_front() -> void:
	mark("hold")
	Sound.play("door", -5.0, 0.7)
	came()
	Music.moment("mystery", 40.0)
	play(UnderWords.HOLD, aboard(Vector3(0.295 * LONG + 5.0, 0, 0)), {}, "Forty boxes")


func _see_the_coat() -> void:
	mark("given")
	_hers.visible = false
	var npc: SchoolPerson = _folk.maelis
	npc.position = coat_at() + Vector3(-1.5, 0, 1.1)
	npc.look(PI - 0.6)
	put(coat_at() + Vector3(1.5, 0.1, 1.5), PI + 0.5 - PI)
	Music.moment("heart", 60.0)
	play(UnderWords.COAT, coat_at(), {}, "She hung them up, and stayed to supper", func():
		npc.position = on_land(Vector3(MAELIS.x, 0.05, MAELIS.z))
		npc.look(atan2(-12.5, 10.0))
		said.emit("Maelis has something to say about that"))


func _good_morning(which: String) -> void:
	mark("stone:" + which)
	var c := stone_at(which)
	if which != "ring":
		player.cast(middle + c + Vector3(0, 1.6, 0), "trace", Color("9fe0ff"))
	Sound.play("wake", -7.0, 0.8 + 0.1 * awake())
	Sound.play("breath", -8.0, 0.7)
	var seen := []
	var from := c + (Vector3.ZERO if which == "ring" else Vector3(7.0, 0, -1.5) if which == "flat" else Vector3(-0.8, 0, -1.3))
	for one: Array in UnderWords.STONES[which].who:
		var it := EchoFigure.of(one[0], one[3], Color("fff0d0") if one[4] else Color("b4ffd8"))
		add_child(it)
		it.position = from + one[1]
		it.rotation.y = one[2]
		it.come(2.0)
		if one[4] and which == "thin":
			_wings_on(it)
		seen.append(it)
	_beams[which].visible = true
	player._model.visible = which == "ring"
	if which == "ring":
		create_tween().tween_method(func(k: float): _ring_stone.set_shader_parameter("awake", k), 0.0, 0.6, 4.0)
		ride.mount.led = true
	play(UnderWords.STONES[which].shots, from, {}, "", func():
		for it: EchoFigure in seen:
			it.go(1.5)
		player._model.visible = true
		if which == "ring":
			ride.mount.led = false
			player.camera.make_current()
		said.emit(UnderWords.STONES[which].line if awake() < 3 else UnderWords.STONES[which].line + ".  That's all three. Maelis ought to hear it"))


## As she was, that once.
func _wings_on(it: EchoFigure) -> void:
	var st := _begin()
	for s: float in [-1.0, 1.0]:
		for i in 10:
			var a := lerpf(0.75, -0.95, i / 9.0)
			var way := Vector3(cos(a) * s, sin(a), 0)
			var side := Vector3(-way.y, way.x, 0) * 0.13
			var root := Vector3(0.10 * s, 1.36, -0.16)
			var tip := root + way * lerpf(1.7, 0.9, i / 9.0)
			Masonry.quad(st, root, root.lerp(tip, 0.6) + side, tip, root.lerp(tip, 0.6) - side, Color.WHITE)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color("8a7a58")
	mi.material_override = paint
	mi.scale = Vector3.ONE * 0.01
	it.add_child(mi)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---- the evening ----

func _go_aboard() -> void:
	busy = true
	veil(func():
		hour(1.0)
		var c := aboard(DECK)
		if ride.state == "down":
			ride.move(middle + HOME + Vector3(0, DragonRide.LOW, 14), 2.4)
			ride.state = "down"
		_folk.maelis.position = c + Vector3(-1.2, 0, -0.7)
		_folk.tavren.position = c + Vector3(-3.1, 0, 0.9)
		_folk.fenna.position = c + Vector3(0.4, 0, -1.9)
		_folk.maelis.look(0.9)
		_folk.tavren.look(1.6)
		_folk.fenna.look(0.4)
		put(c + Vector3(2.0, 0.1, -1.5), -PI / 2.0 + PI)
		_everybody(c)
		Music.moment("long_song", 120.0)
		play(UnderWords.EVENING, c, {}, "On purpose", func():
			ask(UnderWords.SAY, _send)), Color(1.0, 0.86, 0.72))


## Everybody who lives there, with a lamp.
func _everybody(c: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var turn := Basis(Vector3.UP, SHIP_TURN)
	for i in 10:
		var one := SchoolPerson.new()
		one.who = {"name": "", "role": "", "body": ["Folk_A", "Folk_B", "Folk_C", "Folk_D"][i % 4], "voice": "pim"}
		one.id = "folk"
		one.tag = "none"
		one.position = c + turn * Vector3(-7.5 - (i % 5) * 1.9 + (22.0 if i % 2 == 0 else 0.0) + rng.randf_range(-0.4, 0.4), 0, (-3.4 if i % 4 < 2 else 3.4) + rng.randf_range(-0.8, 0.8))
		add_child(one)
		one.look(rng.randf_range(-3, 3))
		one.collision_layer = 0
		_crowd.append(one)
		var dye: Color = [Color("8aa060"), Color("b08a50"), Color("5f8a72"), Color("a86a48"), Color("6f7f9a")][i % 5]
		for part: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			for s in part.mesh.get_surface_count():
				var mat := part.get_active_material(s) as ShaderMaterial
				if mat and ("Wear_main" in mat.resource_name or "Wear_trim" in mat.resource_name):
					mat = mat.duplicate()
					for what: String in ["_Color", "_ShadeColor"]:
						mat.set_shader_parameter(what, mat.get_shader_parameter(what) * (dye if "main" in mat.resource_name else dye.lightened(0.4)))
					part.set_surface_override_material(s, mat)
	var lamps := []
	for i in 44:
		var x := rng.randf_range(-58, 40)
		lamps.append([Transform3D(Basis(), aboard(Vector3(x, 0.6, rng.randf_range(4.6, 6.4) * (1.0 if i % 2 == 0 else -1.0)))), Color("ffd08a")])
	var one_lamp := ShopInteriors.lantern(Vector3.ZERO)      # stood on the deck, all along both sides
	for part: MeshInstance3D in one_lamp.find_children("*", "MeshInstance3D", true, false):
		_lamps.append(many(part.mesh, lamps, part.material_override))
	one_lamp.free()
	for k in 5:
		var light := OmniLight3D.new()
		light.light_color = Color("ffbe78")
		light.light_energy = 2.2
		light.omni_range = 13.0
		light.position = aboard(DECK + Vector3((k - 2) * 9.0, 2.4, 0))
		add_child(light)
		_lamps.append(light)


func _send(i: int) -> void:
	var c := aboard(DECK)
	player.cast(middle + c + Vector3(0, 6, 0), "place", Color("fff0c8"))
	Sound.play("great_bell", -13.0, 1.2)
	var shots := UnderWords.SENT.duplicate(true)
	shots[0][6] = UnderWords.SAID[i]
	play(shots, c, {
		0: [0.6, func():
			Sound.play("swell", -4.0)
			create_tween().tween_method(func(k: float): _plate.set_shader_parameter("awake", k), 0.0, 1.0, 4.0)],
		2: [2.4, func():
			Sound.play("lamp", -10.0, 0.9)
			Sound.play("tender", -8.0, 1.1)
			create_tween().tween_method(func(k: float):
				for mat: ShaderMaterial in [_heap, _spires, _windows]:
					mat.set_shader_parameter("lamps", k), 0.0, 1.0, 7.0)],
		3: [0.8, _feather.bind(c + Vector3(0.0, 0, -1.4))],
	}, "Somebody lit a lamp", _home_again)


func _feather(at: Vector3) -> void:
	Sound.play("note", -14.0, 1.5)
	var st := _begin()
	Loft.skin(st, [[Vector3(0, 0, -0.26), 0.004, 0.004, Color.WHITE, Color.WHITE], [Vector3(0, 0.02, -0.10), 0.055, 0.004, Color.WHITE, Color.WHITE], [Vector3(0, 0.03, 0.08), 0.060, 0.004, Color.WHITE, Color.WHITE], [Vector3(0, 0.0, 0.28), 0.006, 0.004, Color.WHITE, Color.WHITE]], 8)
	var mi := _mesh(st.commit(), Palette.toon(Color("fffdf4"), 1.0, true), false)
	_lamps.append(mi)
	mi.position = at + Vector3(0.5, 3.6, 0.2)
	var tw := mi.create_tween()
	tw.tween_method(func(k: float):
		mi.position = at + Vector3(0.5 * cos(k * 9.0), lerpf(3.6, 1.22, k), 0.4 * sin(k * 7.0))
		mi.rotation = Vector3(sin(k * 11.0) * 0.8, k * 7.0, cos(k * 9.0) * 0.6), 0.0, 1.0, 6.5)


func _home_again() -> void:
	mark("home")
	StoryState.set_flag("under_home")
	for ware: String in ["look:%d" % LOOK, "wear:skirt:leaf", "wear:back:feather"]:
		Shops.owned[ware] = true
	player.wear(Wardrobe.ready_made(LOOK))
	said.emit(UnderWords.HOMEWARD)
	veil(func():
		for one: Node in _crowd + _lamps:
			one.queue_free()
		_crowd.clear()
		_lamps.clear()
		for one: Array in [["maelis", MAELIS, 2.2], ["fenna", FENNA, 2.3], ["tavren", aboard(Vector3(47, 0, 15)), 1.3]]:
			_folk[one[0]].position = on_land(Vector3(one[1].x, 0.05, one[1].z))
			_folk[one[0]].look(one[2])
		put(HOME + Vector3(-13, 0.2, 13), 0.45)
		player._pitch.rotation.x = 0.12
		_wake(1.0)
		hour(1.0), Color(1.0, 0.86, 0.72))


# ---- all the time ----

func _physics_process(delta: float) -> void:
	super(delta)
	if ride and ride.state == "ridden" and open() and not going and not scene.playing() and not ride.mount.led and ride.where().x < -DragonRide.EDGE + 6.0 and FarPlace.at(ride.where()) == null:
		_go_in()


func mind(delta: float) -> void:
	_wheel_about(delta)
	_cloud.position.x += sin(Time.get_ticks_msec() * 0.00006) * 0.6 * delta
	if scene.playing() or going or busy:
		return
	if has("home") and absf(_late - _evening()) > 0.001:
		hour(move_toward(_late, _evening(), delta * 0.05))
	var p := here()
	if ride.state == "ridden":
		if Vector2(p.x, p.z).length() > OUT:
			_go_out()
			return
		var q := ring_at().affine_inverse() * (ride.where() - middle)
		if has("given") and not has("stone:ring") and _was != INF and signf(q.z) != signf(_was) and absf(q.z - _was) < 12.0 and Vector2(q.x, q.y).length() < RING - 3.0:
			_good_morning("ring")
		_was = q.z
		return
	_was = INF
	if player.wings:
		player.wings.lift = 0.0
		var top := top_of(1).y + 9.0
		if Vector2(p.x - WARM.x, p.z - WARM.z).length() < 9.0 and p.y > top - 90.0 and p.y < top:
			player.wings.lift = clampf((top - p.y) * 2.5, 0.05, 8.0)
	if p.y < 0.6 and ground(p.x, p.z) < -1.4:
		ride.scoop()
		said.emit("She doesn't care for wet feet, and she doesn't see why you should have them")


func clue() -> String:
	if has("home"):
		return "To go home, fly out over the sea" if ride.state == "ridden" else "All done here. Look up: something is stopping by this evening" if _late > 0.5 else "All done here. There's soup under the tree, whenever you like"
	if not has("hello"):
		return "Land by the great tree. Somebody is under it" if ride.state == "ridden" else "Talk to whoever is under the tree"
	if not has("tavren"):
		return "Ask Tavren about the ship, at its side door"
	if not has("fenna"):
		return "Ask Fenna about the ship, too. She's by the stepping stones"
	if not has("asked"):
		return "Ask Maelis about the ship, too"
	if not has("hold"):
		for what: String in SEEN:
			if not has("look:" + what):
				return "Look at %s, on the deck of the ship (%d/3)" % [UnderWords.LOOKS[what][0], looked()]
		return "Go to the door at the front of the ship, and say what you think happened"
	if not has("log"):
		return "Read the book at the very front of the ship"
	if not has("box"):
		return "Read the names on the lids of the forty boxes"
	if not has("given"):
		return "Take the leaf you found to Maelis"
	if not has("told"):
		return "Talk to Maelis"
	if awake() < 3:
		if not has("stone:flat"):
			return "Land on the wide flat tower, and say good morning to the stone there"
		if not has("stone:thin"):
			return "The thin tower is too small for a dragon. Land beside it, then open your wings (Space) where the leaves blow upwards, and say good morning to the stone on top"
		return "Fly through the great ring"
	return "Tell Maelis"


## What's written on the map of it: [where, what it's called].
func names() -> Array:
	var out := [[TREE, "The Great Tree"], [SHIP, "The Nevel" if has("fenna") else "Something white"], [ring_at().origin, "The Ring"]]
	if has("told"):
		out.append_array([[top_of(0), "The Flat Tower"], [top_of(1) + Vector3(0, 0, -34), "The Thin Tower"]])
	return out


func target() -> Vector3:
	if has("home"):
		return Vector3.INF
	if not has("hello"):
		return MAELIS + Vector3(0, 1.6, 0)
	if not has("tavren"):
		return _folk.tavren.position + Vector3(0, 1.6, 0)
	if not has("fenna"):
		return FENNA + Vector3(0, 1.4, 0)
	if not has("asked"):
		return MAELIS + Vector3(0, 1.6, 0)
	if not has("hold"):
		for what: String in SEEN:
			if not has("look:" + what):
				return aboard(SEEN[what][0] + Vector3(0, 1.4, 0))
		return aboard(Vector3(0.295 * LONG, 1.4, 0))
	if not has("box"):
		return aboard(Vector3(0.295 * LONG + (9.5 if not has("log") else 5.0), 1.0, 0))
	if not has("told"):
		return MAELIS + Vector3(0, 1.6, 0)
	for which: String in ORDER:
		if not has("stone:" + which):
			return stone_at(which) + Vector3(0, 1.6, 0)
	return MAELIS + Vector3(0, 1.6, 0)
