class_name CaravanView
extends Node3D
## The Lantern Caravan's camp east of the gate road: three painted wagons, the giant snails that
## pull them, a counter, a campfire with log seats, lantern strings and its three travellers. The
## camp stands only while Caravan.here(); between visits a fire ring and a signpost remain.

const NPC := preload("res://scripts/town/npc.gd")
const WOOD := Color("8a5a3c")
const DARK := Color("4a2f22")
const GOLD := Color("e8b84a")
const GOODS := [Color("ff9cc6"), Color("8dd8ff"), Color("ffd56b"), Color("9fd88a"), Color("c9b6ff"), Color("ff8a65")]

var _camp: Node3D
var _snails: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _fire_light: OmniLight3D
var _lamps: Array[OmniLight3D] = []
var _sign: Label3D
var _folk: Array[Node3D] = []
var _rolls: Array[Node3D] = []       # put out for the night


func _ready() -> void:
	var at: Array = Island.PEAK_SITES.camp
	position = Vector3(at[0].x, at[2], at[0].y)
	_fire_ring()
	_signpost(Vector3(-11.5, 0, 3.0))
	_camp = Node3D.new()
	add_child(_camp)
	_wagon(Vector3(3.5, 0, -7.2), 0.12, Color("a8324a"), Color("1f6f78"))
	_wagon(Vector3(8.3, 0, -0.6), -PI / 2.0 + 0.15, Color("2f6f8a"), Color("e8b84a"))
	_wagon(Vector3(3.0, 0, 7.4), PI - 0.1, Color("6f5fd0"), Color("ff9cc6"))
	_snail(Vector3(-2.4, 0, -9.6), 1.35, Color("d98a5a"))
	_snail(Vector3(-2.8, 0, 7.8), 1.9, Color("8a7fd0"))
	_counter(Vector3(-4.2, 0, -3.8), -0.5)
	_fire()
	_seat(Vector3(-1.9, 0, 1.6), Vector3(0.75, 0, -0.65))
	_seat(Vector3(2.1, 0, 1.6), Vector3(-0.75, 0, -0.65))
	var poles: Array[Vector3] = [Vector3(-7.4, 0, -1.2), Vector3(-6.4, 0, 5.0), Vector3(-0.6, 0, -4.9), Vector3(5.6, 0, 3.6)]
	for p in poles:
		_camp.add_child(Palette.cyl(0.07, 0.09, 3.6, DARK, p + Vector3(0, 1.8, 0)))
	var up := Vector3(0, 3.5, 0)
	_lights(poles[0] + up, poles[2] + up)
	_lights(poles[2] + up, poles[3] + up)
	_lights(poles[3] + up, poles[1] + up)
	_rug(Vector3(-5.0, 0.02, -2.0), -0.5, Color("a8324a"))
	_rug(Vector3(0.0, 0.02, 3.4), 0.0, Color("1f6f78"))
	for id: String in Night.ROLLS:
		var straw := Night.roll(id)
		straw.position = Night.bed(id)[0] - position
		straw.rotation.y = Night.bed(id)[1]
		_camp.add_child(straw)
		_rolls.append(straw)
	for id: String in Caravan.MEMBERS:
		var npc := NPC.new()
		npc.id = id
		npc.position = Vector3(Town.place(Town.scheduled(id)[0])[0]) - position
		_camp.add_child(npc)
		_folk.append(npc)
	Solid.wrap(_camp, _snails + _folk + _rolls)
	Caravan.changed.connect(_show)
	Hearts.changed.connect(_show)
	_show()


func _show() -> void:
	var here := Caravan.here()
	for npc: Node3D in _folk:   # a spouse stays behind when the wagons roll
		var home: Node3D = self if Hearts.stage(npc.id) == "married" else _camp
		if npc.get_parent() != home:
			npc.reparent(home)
	_camp.visible = here
	_camp.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	_sign.text = "Lantern Caravan\n%s" % ("Come trade!" if here else "back on day %d" % Caravan.next_day())


func _process(_delta: float) -> void:
	if not _camp.visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	var h := Town.hour()
	var night := h < 6.5 or h > 18.0
	for i in _snails.size():
		var neck: Node3D = _snails[i].get_node("Neck")
		neck.rotation.x = sin(t * 0.7 + i * 2.0) * 0.12
		neck.rotation.y = sin(t * 0.43 + i) * 0.35
		_snails[i].get_node("Shell").position.y = 1.35 + sin(t * 1.1 + i) * 0.03
	for i in _flames.size():
		_flames[i].scale.y = 0.85 + 0.25 * sin(t * (7.0 + i * 2.3) + i)
	_fire_light.light_energy = (2.6 if night else 0.8) * (0.9 + 0.1 * sin(t * 11.0) * sin(t * 7.3))
	for lamp in _lamps:
		lamp.visible = night
	for i in _rolls.size():
		_rolls[i].visible = Town.hour() >= 21.0 or Night.hours(Night.ROLLS.keys()[i])


func _solid(size: Vector3, at: Vector3, yaw: float, meta: String) -> void:
	var body := StaticBody3D.new()
	body.set_meta(meta, "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.rotation.y = yaw
	body.add_child(shape)
	_camp.add_child(body)


func _group(at: Vector3, yaw: float, parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _ball(r: float, color: Color, at: Vector3, squash := Vector3.ONE, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 18
	sm.rings = 9
	mi.mesh = sm
	mi.material_override = Palette.toon(color, 1.0, glow)
	mi.position = at
	mi.scale = squash
	return mi


## A vardo: a painted box on four spoked wheels under a striped barrel roof, with windows, a stair
## and lanterns fore and aft. Its long side runs along local X, the door faces local +Z.
func _wagon(at: Vector3, yaw: float, paint: Color, trim: Color) -> void:
	var w := _group(at, yaw, _camp)
	var body := Palette.box(Vector3(4.4, 2.1, 2.2), paint, Vector3(0, 2.05, 0))
	body.material_override = Motifs.material("planks", paint, paint.darkened(0.35))
	w.add_child(body)
	w.add_child(Palette.box(Vector3(4.8, 0.2, 2.4), WOOD, Vector3(0, 0.95, 0)))
	for y: float in [1.12, 3.04]:
		w.add_child(Palette.box(Vector3(4.54, 0.14, 2.32), trim, Vector3(0, y, 0)))
	for x: float in [-2.2, 2.2]:
		for z: float in [-1.1, 1.1]:
			w.add_child(Palette.box(Vector3(0.16, 2.1, 0.16), GOLD, Vector3(x, 2.05, z)))
	for k in 12:
		var a := PI * (k + 0.5) / 12.0
		var here := Vector2(cos(a) * 1.34, sin(a) * 0.95)
		var slope := Vector2(-sin(a) * 1.34, cos(a) * 0.95)
		var slat := Palette.box(Vector3(4.9, 0.09, slope.length() * PI / 12.0 + 0.03), trim if k % 2 == 0 else Color("fff4e0"), Vector3(0, 3.08 + here.y, here.x))
		slat.rotation.x = -atan2(slope.y, slope.x)
		w.add_child(slat)
	for x: float in [-2.25, 2.25]:
		var gable := Palette.cyl(1.0, 1.0, 0.1, paint.lightened(0.12), Vector3(x, 3.05, 0))
		gable.rotation.z = PI / 2.0
		gable.scale = Vector3(0.9, 1.0, 1.25)
		w.add_child(gable)
	for x: float in [-1.25, 1.25]:
		w.add_child(Palette.box(Vector3(0.95, 0.95, 0.08), GOLD, Vector3(x, 2.25, 1.1)))
		w.add_child(Palette.box(Vector3(0.75, 0.75, 0.1), Color("ffe08a"), Vector3(x, 2.25, 1.11), true))
		w.add_child(Palette.box(Vector3(0.06, 0.75, 0.12), GOLD, Vector3(x, 2.25, 1.12)))
		w.add_child(Palette.box(Vector3(0.95, 0.2, 0.22), WOOD, Vector3(x, 1.66, 1.22)))
		for k in 5:
			w.add_child(_ball(0.09, GOODS[(k * 2 + int(x > 0.0)) % GOODS.size()], Vector3(x - 0.36 + k * 0.18, 1.84, 1.24)))
	w.add_child(Palette.box(Vector3(0.85, 1.7, 0.08), trim.darkened(0.2), Vector3(0, 1.95, 1.11)))
	w.add_child(_ball(0.05, GOLD, Vector3(0.3, 1.9, 1.18)))
	for k in 3:
		w.add_child(Palette.box(Vector3(0.95, 0.08, 0.3), WOOD, Vector3(0, 0.8 - k * 0.28, 1.35 + k * 0.28)))
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.22, 1.22]:
			var wheel := _group(Vector3(x, 0.62, z), 0.0, w)
			var rim := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.rings = 32
			torus.ring_segments = 8
			torus.inner_radius = 0.5
			torus.outer_radius = 0.62
			rim.mesh = torus
			rim.material_override = Palette.toon(GOLD)
			rim.rotation.x = PI / 2.0
			wheel.add_child(rim)
			for s in 4:
				var spoke := Palette.box(Vector3(1.06, 0.07, 0.07), trim, Vector3.ZERO)
				spoke.rotation.z = PI * s / 4.0
				wheel.add_child(spoke)
			wheel.add_child(_ball(0.12, GOLD, Vector3.ZERO))
	for x: float in [-2.55, 2.55]:
		w.add_child(Palette.box(Vector3(0.05, 0.3, 0.05), DARK, Vector3(x, 3.0, 0.9)))
		_lantern(w, Vector3(x, 2.68, 0.9), x > 0.0)
	_solid(Vector3(4.8, 4.0, 2.4), at + Vector3(0, 2.0, 0), yaw, "piece_key")


func _lantern(parent: Node3D, at: Vector3, lit: bool) -> void:
	parent.add_child(Palette.box(Vector3(0.3, 0.05, 0.3), DARK, at + Vector3(0, 0.2, 0)))
	parent.add_child(Palette.box(Vector3(0.22, 0.34, 0.22), Color("ffc870"), at, true))
	parent.add_child(Palette.box(Vector3(0.28, 0.05, 0.28), DARK, at - Vector3(0, 0.19, 0)))
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color("ffb765")
		light.light_energy = 1.1
		light.omni_range = 6.0
		light.position = at
		parent.add_child(light)
		_lamps.append(light)


## A cart snail: soft body, spiral shell with a saddle blanket and a lantern, eyes on stalks.
func _snail(at: Vector3, yaw: float, shell_color: Color) -> void:
	var s := _group(at, yaw, _camp)
	_snails.append(s)
	var skin := Color("ecd9b8")
	s.add_child(_ball(0.62, skin, Vector3(0, 0.36, 0), Vector3(1.0, 0.62, 2.4)))
	s.add_child(_ball(0.4, skin, Vector3(0, 0.2, 1.35), Vector3(0.8, 0.45, 1.8)))
	var shell := _group(Vector3(0, 1.35, 0.25), 0.0, s)
	shell.name = "Shell"
	shell.add_child(_ball(1.05, shell_color, Vector3.ZERO, Vector3(0.62, 1.0, 1.0)))
	for side: float in [-1.0, 1.0]:
		for k in 34:
			var a := k * 0.42
			var r := 0.86 - k * 0.024
			var bulge := 0.62 * sqrt(maxf(1.1025 - r * r, 0.0))
			shell.add_child(_ball(0.13, shell_color.lightened(0.3), Vector3(side * bulge, sin(a) * r, cos(a) * r), Vector3(0.55, 1, 1)))
	shell.add_child(Palette.box(Vector3(1.0, 0.06, 0.9), Color("a8324a"), Vector3(0, 1.03, 0)))
	for z: float in [-0.4, 0.4]:
		shell.add_child(Palette.box(Vector3(1.02, 0.07, 0.14), GOLD, Vector3(0, 1.03, z)))
	_lantern(shell, Vector3(0, 1.3, 0), true)
	var neck := _group(Vector3(0, 0.45, -1.1), 0.0, s)
	neck.name = "Neck"
	var throat := Palette.cyl(0.26, 0.4, 1.0, skin, Vector3(0, 0.4, -0.18))
	throat.rotation.x = -0.4
	neck.add_child(throat)
	neck.add_child(_ball(0.38, skin, Vector3(0, 0.92, -0.42), Vector3(0.95, 0.85, 1.15)))
	for side: float in [-1.0, 1.0]:
		var stalk := Palette.cyl(0.045, 0.07, 0.6, skin, Vector3(side * 0.2, 1.4, -0.5))
		stalk.rotation.z = -side * 0.25
		neck.add_child(stalk)
		neck.add_child(_ball(0.15, Color("fffaf0"), Vector3(side * 0.28, 1.72, -0.5)))
		neck.add_child(_ball(0.095, Color("2e2a33"), Vector3(side * 0.285, 1.73, -0.6)))
		neck.add_child(_ball(0.03, Color("fffaf0"), Vector3(side * 0.31, 1.78, -0.68), Vector3.ONE, true))
		neck.add_child(_ball(0.07, Color("ff9cae"), Vector3(side * 0.24, 0.86, -0.72), Vector3(1, 0.6, 0.5)))
	_solid(Vector3(1.4, 2.4, 3.0), at + Vector3(0, 1.2, 0), yaw, "piece_key")


## The trading counter under a striped awning; interacting with it opens the caravan panel.
func _counter(at: Vector3, yaw: float) -> void:
	var c := _group(at, yaw, _camp)
	var front := Palette.box(Vector3(3.2, 0.95, 0.8), WOOD, Vector3(0, 0.48, 0))
	front.material_override = Motifs.material("planks", WOOD, DARK)
	c.add_child(front)
	c.add_child(Palette.box(Vector3(3.4, 0.08, 1.0), Color("1f6f78"), Vector3(0, 0.99, 0)))
	c.add_child(Palette.box(Vector3(1.2, 0.09, 1.04), GOLD, Vector3(0, 0.995, 0)))
	for k in 6:
		var x := -1.4 + k * 0.56
		var tone: Color = GOODS[k % GOODS.size()]
		if k % 3 == 0:
			c.add_child(Palette.cyl(0.16, 0.13, 0.22, Color("c97b5a"), Vector3(x, 1.14, 0.1)))
			c.add_child(_ball(0.15, tone, Vector3(x, 1.25, 0.1), Vector3(1, 0.6, 1)))
		elif k % 3 == 1:
			for j in 3:
				var roll := Palette.cyl(0.08, 0.08, 0.6, GOODS[(k + j) % GOODS.size()], Vector3(x + j * 0.15, 1.1 + 0.12 * (j % 2), 0.0))
				roll.rotation.x = PI / 2.0
				c.add_child(roll)
		else:
			c.add_child(Palette.cyl(0.07, 0.1, 0.28, tone, Vector3(x, 1.17, 0.12), true))
			c.add_child(Palette.cyl(0.03, 0.03, 0.1, WOOD, Vector3(x, 1.35, 0.12)))
	for x: float in [-1.65, 1.65]:
		for z: float in [-0.55, 0.55]:
			c.add_child(Palette.box(Vector3(0.1, 2.7 - z * 0.5, 0.1), DARK, Vector3(x, 1.35 - z * 0.25, z)))
	for k in 9:
		var stripe := Palette.box(Vector3(0.41, 0.05, 1.8), Color("a8324a") if k % 2 == 0 else Color("fff4e0"), Vector3(-1.64 + k * 0.41, 2.68, 0.1))
		stripe.rotation.x = 0.28
		c.add_child(stripe)
	_lantern(c, Vector3(-1.4, 2.1, 0.7), false)
	_lantern(c, Vector3(1.4, 2.1, 0.7), true)
	_solid(Vector3(3.4, 1.4, 1.0), at + Vector3(0, 0.7, 0), yaw, "caravan")


func _fire_ring() -> void:
	for k in 9:
		var a := TAU * k / 9.0
		add_child(_ball(0.2, Color("9a94a8").darkened(0.08 * (k % 3)), Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), Vector3(1.2, 0.8, 1)))
	add_child(Palette.cyl(0.62, 0.62, 0.04, Color("3a3038"), Vector3(0, 0.03, 0)))


func _fire() -> void:
	for k in 4:
		var log := Palette.cyl(0.09, 0.1, 0.95, DARK, Vector3(0, 0.2, 0))
		log.rotation = Vector3(PI / 2.0 - 0.35, PI * k / 2.0, 0)
		_camp.add_child(log)
	for k in 4:
		var a := TAU * k / 3.0
		var flame := _group(Vector3(cos(a) * 0.16, 0.18, sin(a) * 0.16) if k < 3 else Vector3(0, 0.18, 0), 0.0, _camp)
		var tall := 0.7 if k < 3 else 1.05
		flame.add_child(Palette.cyl(0.0, 0.2, tall, Color("ff9a3c") if k < 3 else Color("ffd56b"), Vector3(0, tall / 2.0, 0), true))
		_flames.append(flame)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("ff9a4a")
	_fire_light.omni_range = 11.0
	_fire_light.position = Vector3(0, 1.0, 0)
	_camp.add_child(_fire_light)


func _seat(at: Vector3, facing: Vector3) -> void:
	var b := _group(at, atan2(facing.x, facing.z), _camp)
	var log := Palette.cyl(0.24, 0.26, 1.9, Color("9a6a42"), Vector3(0, 0.26, 0))
	log.rotation.z = PI / 2.0
	b.add_child(log)
	for x: float in [-0.95, 0.95]:
		var end := Palette.cyl(0.2, 0.2, 0.03, Color("e8cf9a"), Vector3(x, 0.26, 0))
		end.rotation.z = PI / 2.0
		b.add_child(end)


func _rug(at: Vector3, yaw: float, color: Color) -> void:
	var r := _group(at, yaw, _camp)
	r.add_child(Palette.box(Vector3(3.0, 0.03, 1.7), color, Vector3.ZERO))
	r.add_child(Palette.box(Vector3(2.7, 0.035, 1.4), GOLD, Vector3.ZERO))
	r.add_child(Palette.box(Vector3(2.58, 0.04, 1.28), color.lightened(0.1), Vector3.ZERO))
	for k in 3:
		var d := Palette.box(Vector3(0.42, 0.045, 0.42), GOLD, Vector3(-0.8 + k * 0.8, 0, 0))
		d.rotation.y = PI / 4.0
		r.add_child(d)


func _lights(a: Vector3, b: Vector3) -> void:
	var steps := 12
	var last := a
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.7, 0)
		var wire := Palette.box(Vector3(0.025, 0.025, last.distance_to(p)), DARK, (last + p) / 2.0)
		wire.basis = Basis.looking_at(p - last)
		_camp.add_child(wire)
		if i % 2 == 1 and i < steps:
			_camp.add_child(_ball(0.13, GOODS[i % GOODS.size()].lightened(0.25), p - Vector3(0, 0.2, 0), Vector3(1, 1.2, 1), true))
		last = p


func _signpost(at: Vector3) -> void:
	add_child(Palette.cyl(0.08, 0.1, 2.0, DARK, at + Vector3(0, 1.0, 0)))
	var yaw := -PI / 2.0 + 0.5
	var board := _group(at + Vector3(sin(yaw), 0, cos(yaw)) * 0.14 + Vector3(0, 1.75, 0), yaw, self)
	board.add_child(Palette.box(Vector3(1.9, 0.75, 0.08), WOOD))
	board.add_child(Palette.box(Vector3(1.76, 0.61, 0.1), Color("fff4e0")))
	_sign = Label3D.new()
	_sign.pixel_size = 0.0032
	_sign.font_size = 58
	_sign.outline_size = 0
	_sign.modulate = Color("5a3d5c")
	_sign.position.z = 0.06
	board.add_child(_sign)
