class_name CaravanView
extends Node3D
## The Lantern Caravan's camp east of the gate road: three painted wagons, the giant snails that
## pull them, a counter, a campfire with log seats, lantern strings and its three travellers. The
## camp stands only while Caravan.here(); between visits a fire ring and a signpost remain.

const NPC := preload("res://scripts/town/npc.gd")
const DARK := Color("4a2f22")
const SHELL := 1.35          # how high a snail carries its house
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
	_model("ring", Vector3.ZERO, 0.0, self)
	_signpost(Vector3(-11.5, 0, 3.0))
	_camp = Node3D.new()
	add_child(_camp)
	_wagon(Vector3(3.5, 0, -7.2), 0.12, "a")
	_wagon(Vector3(8.3, 0, -0.6), -PI / 2.0 + 0.15, "b")
	_wagon(Vector3(3.0, 0, 7.4), PI - 0.1, "c")
	_snail(Vector3(-2.4, 0, -9.6), 1.35, "a")
	_snail(Vector3(-2.8, 0, 7.8), 1.9, "b")
	_counter(Vector3(-4.2, 0, -3.8), -0.5)
	_fire()
	_seat(Vector3(-1.9, 0, 1.6), Vector3(0.75, 0, -0.65))
	_seat(Vector3(2.1, 0, 1.6), Vector3(-0.75, 0, -0.65))
	var poles: Array[Vector3] = [Vector3(-7.4, 0, -1.2), Vector3(-6.4, 0, 5.0), Vector3(-0.6, 0, -4.9), Vector3(5.6, 0, 3.6)]
	for p in poles:
		_model("pole", p, 0.0, _camp)
	var up := Vector3(0, 3.5, 0)
	_lights(poles[0] + up, poles[2] + up)
	_lights(poles[2] + up, poles[3] + up)
	_lights(poles[3] + up, poles[1] + up)
	_model("rug_a", Vector3(-5.0, 0.01, -2.0), -0.5, _camp)
	_model("rug_b", Vector3(0.0, 0.01, 3.4), 0.0, _camp)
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
		_snails[i].get_node("Shell").position.y = SHELL + sin(t * 1.1 + i) * 0.03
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


func _model(what: String, at: Vector3, yaw: float, parent: Node3D) -> Node3D:
	var thing := ShopInteriors.furnish((load("res://assets/sites/caravan_%s.glb" % what) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1, true)
	parent.add_child(thing)
	return thing


## A house on wheels: its long side runs along local X, the door faces local +Z.
func _wagon(at: Vector3, yaw: float, which: String) -> void:
	var w := _model("wagon_" + which, at, yaw, _camp)
	for x: float in [-2.6, 2.6]:
		_lantern(w, Vector3(x, 3.06, 0.9), x > 0.0)
	_solid(Vector3(4.8, 4.0, 2.5), at + Vector3(0, 2.0, 0), yaw, "piece_key")


## Hung by its ring at `at`.
func _lantern(parent: Node3D, at: Vector3, lit: bool) -> void:
	_model("lantern", at, 0.0, parent)
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color("ffb765")
		light.light_energy = 1.1
		light.omni_range = 6.0
		light.position = at - Vector3(0, 0.36, 0)
		parent.add_child(light)
		_lamps.append(light)


## A cart snail, with a saddle blanket and a lantern.
func _snail(at: Vector3, yaw: float, which: String) -> void:
	var s := _group(at, yaw, _camp)
	_snails.append(s)
	_model("snail_body", Vector3.ZERO, 0.0, s)
	var shell := _group(Vector3(0, SHELL, 0.25), 0.0, s)
	shell.name = "Shell"
	_model("shell_" + which, Vector3.ZERO, 0.0, shell)
	_lantern(shell, Vector3(0, 1.76, 0.02), true)
	var neck := _group(Vector3(0, 0.45, -1.1), 0.0, s)
	neck.name = "Neck"
	_model("snail_neck", Vector3.ZERO, 0.0, neck)
	_solid(Vector3(1.4, 2.4, 3.0), at + Vector3(0, 1.2, 0), yaw, "piece_key")


## The trading counter under a striped awning; interacting with it opens the caravan panel.
func _counter(at: Vector3, yaw: float) -> void:
	var c := _model("counter", at, yaw, _camp)
	_lantern(c, Vector3(-1.4, 2.36, 0.72), false)
	_lantern(c, Vector3(1.4, 2.36, 0.72), true)
	_solid(Vector3(3.4, 1.4, 1.0), at + Vector3(0, 0.7, 0), yaw, "caravan")


func _fire() -> void:
	_model("logs", Vector3.ZERO, 0.4, _camp)
	for k in 4:
		var a := TAU * k / 3.0
		var flame := _group(Vector3(cos(a) * 0.16, 0.18, sin(a) * 0.16) if k < 3 else Vector3(0, 0.18, 0), 0.0, _camp)
		var tall := 0.55 if k < 3 else 0.8
		flame.add_child(Palette.cyl(0.0, 0.2, tall, Color("ff9a3c") if k < 3 else Color("ffd56b"), Vector3(0, tall / 2.0, 0), true))
		_flames.append(flame)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("ff9a4a")
	_fire_light.omni_range = 11.0
	_fire_light.position = Vector3(0, 1.0, 0)
	_camp.add_child(_fire_light)


func _seat(at: Vector3, facing: Vector3) -> void:
	_model("seat", at, atan2(facing.x, facing.z), _camp)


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
			var paper := _model("paper", p - Vector3(0, 0.05, 0), 0.0, _camp)
			paper.find_child("Glow", true, false).material_override = Palette.toon(GOODS[i % GOODS.size()].lightened(0.25), 1.0, true)
		last = p


func _signpost(at: Vector3) -> void:
	var yaw := -PI / 2.0 + 0.5
	var board := _group(at + Vector3(0, 1.75, 0), yaw, self)
	_model("sign", Vector3(0, -1.75, 0), 0.0, board)
	_sign = Label3D.new()
	_sign.pixel_size = 0.0032
	_sign.font_size = 58
	_sign.outline_size = 0
	_sign.modulate = Color("5a3d5c")
	_sign.position.z = 0.062
	board.add_child(_sign)
