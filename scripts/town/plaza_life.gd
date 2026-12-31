class_name PlazaLife
extends Node3D
## What the first milestone gives the plaza (see Milestones): Pim's tea table, tables to play cards at, a telescope,
## strings of lanterns, and a stage with a harp that plays by itself. People use all of it, at hours of their own.
## On days when a festival or the long table needs the room, it's cleared away.

const ID := "plaza"
const TEA := 1
const CARDS := 2
const SCOPE := 3
const LANTERNS := 4
const STAGE := 5
## Where each thing stands, from the middle of the plaza, and which way it's turned.
const STANDS := {"tea": [Vector3(-12.6, 0.02, -2.4), 0.6], "a": [Vector3(9.0, 0.02, -1.6), 0.2], "b": [Vector3(-8.6, 0.02, -3.2), -0.3],
	"scope": [Vector3(-11.3, 0.02, 9.4), 3.6], "stage": [Vector3(11.2, 0.02, -10.2), -0.832]}
const MASTS: Array[Vector3] = [Vector3(6.8, 0, 8.1), Vector3(-6.8, 0, 8.1), Vector3(-9.9, 0, -5.8), Vector3(3.6, 0, -11.6), Vector3(11.6, 0, 3.4)]
const HOOK := 4.62
const EACH := 4                   # lanterns to a string
const LAMPS := [0, 1, 3]          # the strings that light up the ground as well: every one of them costs frames
const FLOOR := Vector3(7.0, 0, -6.5)    # where people dance
const RING := 1.45
const CHAIR := Vector3(0, 0.62, 0.02)
const LIT := 19.0                 # when somebody lights them, if she hasn't
const OUT := 1.5
const SONG := 75.0
const SONGS := [["fest_harvest", "The harp begins a quick one"], ["cine_tender", "The harp begins a slow one"], ["market", "The harp begins one that everybody knows"]]
const NEAR := 48.0
const COLOURS := [Color("ffe2b0"), Color("e6d4ff"), Color("ffd3c4"), Color("cfe6ff")]

## Who's there of an evening: from when, till when, where, what they do, and from which level.
const HOURS := {
	"pim": [[16.0, 19.0, "host", "talk", TEA], [20.0, 21.6, "dance0", "dance", STAGE]],
	"isolde": [[16.2, 17.8, "tea1", "sit", TEA], [20.0, 21.4, "hear0", "idle", STAGE]],
	"moira": [[16.0, 17.0, "tea2", "sit", TEA]],
	"tobin": [[17.0, 18.0, "tea2", "sit", TEA], [18.0, 18.7, "look", "idle", SCOPE], [18.7, 19.4, "mast", "idle", LANTERNS]],
	"orin": [[17.4, 19.0, "point", "talk", SCOPE]],
	"pippa": [[18.7, 19.6, "look", "idle", SCOPE]],
	"juniper": [[18.0, 19.0, "a1", "sit", CARDS], [20.0, 21.4, "dance3", "dance", STAGE]],
	"marlow": [[19.0, 22.0, "a1", "sit", CARDS]],
	"bramble": [[18.0, 20.0, "b1", "sit", CARDS]],
	"thessaly": [[20.0, 21.6, "b1", "sit", CARDS]],
	"wren": [[20.0, 21.6, "dance1", "dance", STAGE]],
	"odile": [[20.0, 21.6, "dance2", "dance", STAGE]],
	"nettie": [[20.0, 21.4, "hear1", "talk", STAGE]],
	"vesper": [[20.0, 21.6, "hear2", "idle", STAGE]],
	"lumi": [[19.5, 22.0, "sing", "talk", STAGE]],
}
const AT_TABLE := [
	"Pim pours. It smells of honey and warm milk",
	"It's sweet, and a little too hot. You can see the whole plaza from here",
	"“That's your elixir in there. One spoon to the pot. Don't tell anybody, they think that it's me”",
	"“People used to buy a bun and go home. Now they buy a bun and sit down. I like the second one better”",
	"“Isolde had three cups yesterday, and she told us about a goose. The mayor! A goose!”",
]
const ALONE := "The pot's still warm. Pim leaves it out for whoever comes by"

static var cast := {}             # id -> [place, activity], while a scene needs them there
static var called := {}           # id -> which dancer they are, while a song lasts

var main: Node
var lit := false
var lanterns: Array[ShaderMaterial] = []
var _things := {}                 # name -> Node3D
var _seats := {}                  # "tea1" -> its body
var _strings: Node3D
var _lamps := {}                  # string -> the light under it
var _shell: OmniLight3D
var _glow: Array[float] = []
var _built := 0
var _there := true
var _blocked := false
var _wait := 0.0
var _song := 0.0
var _which := -1
var _sat := 0.0
var _sip := 0
var _to_show: Array[int] = []
var _filming := false
var cards: CardTable
var scope: ScopeView


# ---- what's there, and who ----

static func level() -> int:
	return Milestones.at(ID)


static func out() -> bool:
	return level() > 0 and not Festival.hanging() and not CountDay.out()


## Where one of the townsfolk is because of it: [place, activity], or [].
static func spot(id: String) -> Array:
	if not HOURS.has(id) or not out():
		return []
	if id == "lumi" and not Caravan.here():
		return []
	var h := Town.hour()
	for one: Array in HOURS[id]:
		if h >= one[0] and h < one[1] and level() >= one[4]:
			return ["pz:" + one[2], one[3]]
	return []


## Who sits or stands somewhere now, or "".
static func at(what: String) -> String:
	for id: String in HOURS:
		if Town.here(id) and Town.scheduled(id)[0] == "pz:" + what:
			return id
	return ""


static func _around(what: String, off: Vector3) -> Vector3:
	return Town.PLAZA + STANDS[what][0] + off.rotated(Vector3.UP, STANDS[what][1])


## Position and facing of a place of its own, as Town.place gives them.
static func stand(what: String) -> Array:
	var n := what.right(1).to_int()
	match what.rstrip("0123456789"):
		"tea":
			var a := deg_to_rad([-90.0, 30.0, 150.0][n])
			var off := Vector3(cos(a), 0, -sin(a)) * 1.12
			return [_around("tea", off), -off.rotated(Vector3.UP, STANDS.tea[1]).normalized()]
		"a", "b":
			var off := Vector3(0, 0, 0.88 if n == 0 else -0.88)
			var t := what.left(1)
			return [_around(t, off), -off.rotated(Vector3.UP, STANDS[t][1]).normalized()]
		"host":
			var p := _around("tea", Vector3(1.45, 0, -0.55))
			return [p, (Town.PLAZA - p).slide(Vector3.UP).normalized()]
		"look":
			return [_around("scope", Vector3(0, 0, 1.30)), Vector3(0, 0, -1).rotated(Vector3.UP, STANDS.scope[1])]
		"point":
			return [_around("scope", Vector3(1.55, 0, 0.75)), Vector3(-1.2, 0, 0.4).rotated(Vector3.UP, STANDS.scope[1]).normalized()]
		"mast":
			return [Town.PLAZA + MASTS[1] + Vector3(0.75, 0, -0.55), Vector3(-0.75, 0, 0.55).normalized()]
		"dance":
			var a := n * TAU / 6.0 + 0.35
			var off := Vector3(cos(a), 0, sin(a)) * RING
			return [Town.PLAZA + FLOOR + off, -off.normalized()]
		"hear":
			var p: Vector3 = Town.PLAZA + [Vector3(3.7, 0, -8.4), Vector3(4.5, 0, -9.5), Vector3(8.0, 0, -3.6)][n]
			return [p, (_around("stage", Vector3.ZERO) - p).slide(Vector3.UP).normalized()]
		"sing":
			return [_around("stage", Vector3(0.35, 0.48, 0.55)), Vector3(0, 0, 1).rotated(Vector3.UP, STANDS.stage[1])]
	return [Town.PLAZA, Vector3.FORWARD]


static func place_name(what: String) -> String:
	match what.rstrip("0123456789"):
		"tea", "host":
			return "at Pim's tea table on the plaza"
		"a", "b":
			return "playing cards on the plaza"
		"look", "point":
			return "at the telescope on the plaza"
		"sing":
			return "on the stage on the plaza"
	return "on the plaza"


# ---- building it ----

func _ready() -> void:
	cards = CardTable.new()
	cards.player = main.player
	add_child(cards)
	scope = ScopeView.new()
	scope.main = main
	add_child(scope)
	Milestones.changed.connect(_show)
	Milestones.finished.connect(func(id: String, n: int) -> void:
		if id == ID:
			_to_show.append(n))
	_show()


func _show() -> void:
	var now := level()
	if now < _built:
		_forget()
	while _built < now:
		_built += 1
		match _built:
			TEA:
				_put("tea", "tea")
				_round(_things.tea, 0.72, 0.78, Vector3.ZERO, "tea")
				for k in 3:
					_chair("tea%d" % k)
			CARDS:
				for t: String in ["a", "b"]:
					_put(t, "cards")
					_round(_things[t], 0.52, 0.76, Vector3.ZERO, t)
					for k in 2:
						_chair("%s%d" % [t, k])
			SCOPE:
				_put("scope", "scope")
				_round(_things.scope, 0.98, 0.19, Vector3.ZERO, "scope")
				_round(_things.scope, 0.30, 1.75, Vector3.ZERO, "scope")
			LANTERNS:
				_hang()
			STAGE:
				_raise_stage()
	_mind()
	_wait = 0.0


func _forget() -> void:
	for node: Node in _things.values() + _seats.values():
		node.queue_free()
	if _strings:
		_strings.queue_free()
	_strings = null
	_shell = null
	_things.clear()
	_seats.clear()
	_lamps.clear()
	_glow.clear()
	lanterns.clear()
	_built = 0
	_song = 0.0
	called.clear()
	lit = false


## A model of plaza_sites.py, or of another `kit`, in the town's own materials, all in one piece but for what's too small to see from afar.
static func model(name: String, kit := "plaza") -> Node3D:
	var from: Node3D = (load("res://assets/sites/%s_%s.glb" % [kit, name]) as PackedScene).instantiate()
	var whole := []
	var fine := []
	for mi: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, FactoryView._machine_material(mi.mesh.surface_get_material(i)))
		(fine if mi.name.begins_with("Fine") else whole).append(mi)
	var out_ := Node3D.new()
	for lot: Array in [whole, fine]:
		if lot.is_empty():
			continue
		var one := MeshInstance3D.new()
		one.mesh = FactoryView._join(lot, from)
		if lot == fine:
			one.visibility_range_end = FactoryView.FINE_WITHIN
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			one.visibility_range_end = 150.0
		out_.add_child(one)
	from.free()
	return out_


func _put(name: String, piece: String) -> void:
	var node := model(piece)
	node.position = Town.PLAZA + STANDS[name][0]
	node.rotation.y = STANDS[name][1]
	add_child(node)
	_things[name] = node


func _body(node: Node3D, shape: Shape3D, at_: Vector3, what := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	if what != "":
		body.set_meta("story", "pz:" + what)
	else:
		body.set_meta("piece_key", "town")
	var hull := CollisionShape3D.new()
	hull.shape = shape
	body.add_child(hull)
	body.position = at_
	body.set_meta("on", body.collision_layer)
	node.add_child(body)
	return body


func _round(node: Node3D, radius: float, high: float, at_: Vector3, what := "") -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = high
	_body(node, shape, at_ + Vector3(0, high / 2.0, 0), what)


func _box(node: Node3D, size: Vector3, at_: Vector3, what := "") -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_body(node, shape, at_, what)


func _chair(what: String) -> void:
	var there := stand(what)
	var node := model("chair")
	node.position = there[0]
	node.rotation.y = atan2(there[1].x, there[1].z)
	add_child(node)
	_seats[what] = node
	_box(node, Vector3(0.44, 0.48, 0.44), Vector3(0, 0.24, 0), what)
	_box(node, Vector3(0.44, 0.5, 0.08), Vector3(0, 0.73, -0.21), what)


func _raise_stage() -> void:
	_put("stage", "stage")
	var node: Node3D = _things.stage
	var deck := ConvexPolygonShape3D.new()
	var corners := PackedVector3Array()
	for y: float in [0.0, 0.48]:
		for c: Vector2 in [Vector2(-2.45, -1.15), Vector2(2.45, -1.15), Vector2(2.45, 1.15), Vector2(1.4, 1.55), Vector2(0, 1.72), Vector2(-1.4, 1.55), Vector2(-2.45, 1.15)]:
			corners.append(Vector3(c.x, y, c.y))
	deck.points = corners
	_body(node, deck, Vector3.ZERO)
	_box(node, Vector3(1.24, 0.12, 0.60), Vector3(0, 0.06, 2.04))
	_box(node, Vector3(1.12, 0.28, 0.40), Vector3(0, 0.14, 1.85))
	_box(node, Vector3(4.4, 2.6, 0.3), Vector3(0, 1.78, -1.0), "stage")
	_box(node, Vector3(0.75, 1.5, 0.45), Vector3(-1.45, 1.23, -0.10), "stage")
	_round(node, 0.16, 1.2, Vector3(1.15, 0.48, 0.25), "stage")
	_shell = OmniLight3D.new()
	_shell.light_color = Color("ffd9a0")
	_shell.omni_range = 7.0
	_shell.light_energy = 0.0
	_shell.position = Vector3(0, 2.3, 1.1)
	node.add_child(_shell)


## Five masts, and a string from each to the next with four of the lanterns that were brought.
func _hang() -> void:
	_strings = Node3D.new()
	_strings.position = Town.PLAZA
	add_child(_strings)
	for k in MASTS.size():
		var mast := model("mast")
		mast.position = MASTS[k]
		mast.rotation.y = k * 0.7
		_strings.add_child(mast)
		_round(mast, 0.16, 4.8, Vector3.ZERO, "mast")
	var cord := SurfaceTool.new()
	cord.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mesh := _lantern_mesh()
	for k in MASTS.size():
		var a := MASTS[k] + Vector3(0, HOOK, 0)
		var b := MASTS[(k + 1) % MASTS.size()] + Vector3(0, HOOK, 0)
		var sag := a.distance_to(b) * 0.05
		var on := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		for i in 14:
			TownKit.tube(cord, on.call(i / 14.0), on.call((i + 1) / 14.0), 0.013, 0.013, Color("5a4a63"), 5)
		for i in EACH:
			var p: Vector3 = on.call((i + 0.5) / EACH)
			var one := MeshInstance3D.new()
			one.mesh = mesh
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://scripts/town/plaza_lantern.gdshader")
			paint.set_shader_parameter("tint", COLOURS[(k + i) % COLOURS.size()])
			paint.set_shader_parameter("phase", k * 1.7 + i * 0.9)
			one.material_override = paint
			one.position = p
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			one.visibility_range_end = 170.0
			_strings.add_child(one)
			lanterns.append(paint)
			_glow.append(0.0)
		if not k in LAMPS:
			continue
		var light := OmniLight3D.new()
		light.position = on.call(0.5) - Vector3(0, 0.75, 0)
		light.light_color = Color("ffd29a")
		light.omni_range = 11.0
		light.light_energy = 0.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 15.0
		light.visible = false
		_strings.add_child(light)
		_lamps[k] = light
	var line := MeshInstance3D.new()
	line.mesh = cord.commit()
	line.material_override = Palette.vertex_paint()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.visibility_range_end = 90.0
	_strings.add_child(line)


## Ribbed paper between two brass rings, hanging from y = 0. In its corners' colour: red says paper, or brass.
static func _lantern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines: Array = [[0.0, 0.012, 0.0], [-0.10, 0.012, 0.0], [-0.10, 0.075, 0.0], [-0.135, 0.085, 0.0]]
	for i in 13:
		var t := i / 12.0
		lines.append([-0.135 - 0.36 * t, 0.085 + 0.115 * sin(PI * t) + (0.007 if i % 2 else 0.0), 1.0])
	lines.append_array([[-0.495, 0.085, 0.0], [-0.53, 0.070, 0.0], [-0.54, 0.014, 0.0], [-0.72, 0.022, 0.0], [-0.73, 0.0, 0.0]])
	var n := 18
	for i in lines.size() - 1:
		var up: Array = lines[i]
		var low: Array = lines[i + 1]
		var slope := Vector2(up[0] - low[0], up[1] - low[1]).normalized()
		for k in n:
			var a := k * TAU / n
			var b := (k + 1) * TAU / n
			for c: Array in [[up, a], [up, b], [low, a], [up, b], [low, b], [low, a]]:
				st.set_color(Color(minf(up[2], low[2]), 0, 0))
				st.set_normal(Vector3(cos(c[1]) * slope.x, -slope.y, sin(c[1]) * slope.x))
				st.add_vertex(Vector3(cos(c[1]) * c[0][1], c[0][0], sin(c[1]) * c[0][1]))
	st.index()
	return st.commit()


# ---- as the day goes ----

func _process(delta: float) -> void:
	_shine(delta)
	if _song > 0.0:
		_song -= delta
		if _song <= 0.0:
			called.clear()
	_drink(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_mind()
	if not _to_show.is_empty() and main.playing and out() and main.can_wait() and main.build.tool == "" and main.player.resting == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		film(_to_show.pop_front())


## Out, or cleared away; and who has which chair.
func _mind() -> void:
	var there := out()
	if there != _there or Footpaths.felt_out() and there != _blocked:
		_there = there
		for node: Node3D in _things.values() + _seats.values() + ([_strings] if _strings else []):
			node.visible = there
			for body: StaticBody3D in node.find_children("*", "StaticBody3D", true, false):
				body.collision_layer = int(body.get_meta("on")) if there else 0
		if Footpaths.felt_out() and there != _blocked:
			_blocked = there
	_walks()
	var by: TownView = main._town_view
	if by and is_instance_valid(by.plaza_strings):
		by.plaza_strings.visible = (level() < LANTERNS or not there) and not _filming
	if level() >= LANTERNS and not _filming:
		var h := Town.hour()
		var dark := h >= LIT or h < OUT
		if dark and there:
			lit = true
		elif h >= OUT and h < 16.0:
			lit = false


## People walk round what's new. Each thing is said once, when the ways have been felt out.
var _known := {}

func _walks() -> void:
	if not Footpaths.felt_out():
		return
	for name: String in _things:
		if _known.get(name, false) != _there:
			_known[name] = _there
			var p: Vector3 = _things[name].position
			var r: float = {"tea": 0.95, "a": 0.75, "b": 0.75, "scope": 1.05, "stage": 1.9}[name]
			Footpaths.block(Rect2(p.x - r, p.z - r, r * 2.0, r * 2.0), _there)
	if _strings and _known.get("masts", false) != _there:
		_known.masts = _there
		for m in MASTS:
			var p := Town.PLAZA + m
			Footpaths.block(Rect2(p.x - 0.35, p.z - 0.35, 0.7, 0.7), _there)


## They come on one after another, all round the plaza.
func _shine(delta: float) -> void:
	for i in lanterns.size():
		var to := 1.0 if lit and (i == 0 or _glow[i] > 0.0 or _glow[i - 1] > 0.35) else 0.0
		if _glow[i] == to:
			continue
		_glow[i] = move_toward(_glow[i], to, delta * 2.6)
		lanterns[i].set_shader_parameter("lit", _glow[i])
		if not _lamps.has(i / EACH):
			continue
		var lamp: OmniLight3D = _lamps[i / EACH]
		lamp.light_energy = 2.2 * (_glow[i - i % EACH] + _glow[mini(i - i % EACH + EACH - 1, _glow.size() - 1)]) * 0.5
		lamp.visible = lamp.light_energy > 0.01
	if _shell:
		var to := 1.7 if _song > 0.0 or (lit and _there) else 0.0
		_shell.light_energy = move_toward(_shell.light_energy, to, delta * 1.2)
		_shell.visible = _shell.light_energy > 0.01


func light() -> void:
	lit = true
	Sound.play("lamp", -4.0)


# ---- what she can do ----

func hint(what: String) -> String:
	var kind := what.rstrip("0123456789")
	match kind:
		"tea":
			if what == "tea" or at(what) == "":
				return "E  Sit down and have a cup"
			return "%s is sitting here" % Town.NPCS[at(what)].name.get_slice(" ", 0)
		"a", "b":
			var who := at(kind + "1")
			if who != "" and what == kind + "1":
				return "%s is sitting here" % Town.NPCS[who].name.get_slice(" ", 0)
			return "E  Play a hand of cards with %s" % Town.NPCS[who].name.get_slice(" ", 0) if who != "" else "E  Sit down  ·  Somebody comes to play from six in the evening"
		"scope":
			return "E  Look through the telescope"
		"mast":
			return "The lanterns are lit" if lit else "E  Light the lanterns" if Town.hour() >= 16.0 or Town.hour() < OUT else "E  Light the lanterns  ·  from four in the afternoon"
		"stage":
			return "E  Join in the dance" if _song > 0.0 else "E  Ask the harp for a song"
	return ""


func use(what: String) -> void:
	var kind := what.rstrip("0123456789")
	match kind:
		"tea":
			_sit("tea0" if what == "tea" or at(what) != "" else what)
		"a", "b":
			var who := at(kind + "1")
			_sit(kind + "0" if who != "" or what == kind else what)
			if who != "":
				_deal(who)
		"scope":
			scope.open()
		"mast":
			if not lit and (Town.hour() >= 16.0 or Town.hour() < OUT):
				light()
				main.build.say("One after another, all round the plaza")
		"stage":
			if _song > 0.0:
				_join_in()
			else:
				play()


func _sit(what: String) -> void:
	var there := stand(what)
	var yaw := atan2(there[1].x, there[1].z)
	main._use_seat([there[0], yaw, CHAIR])
	main.player._yaw.rotation.y = yaw + PI + (0.75 if what.begins_with("tea") else 0.35)      # the camera behind her, and under the parasol
	main.player._pitch.rotation.x = -0.20
	_sat = 1.4 if what.begins_with("tea") else 0.0


func _deal(who: String) -> void:
	var npc := person(who)
	if npc == null or not npc.arrived() or npc.global_position.distance_to(main.player.global_position) > 3.0:
		main.build.say("%s is on the way" % Town.NPCS[who].name.get_slice(" ", 0))
		return
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		if main.player.resting == "sit":
			cards.open(who, npc))


## A cup, for as long as she sits there; now and then Pim says something.
func _drink(delta: float) -> void:
	if _sat <= 0.0:
		return
	if main.player.resting != "sit":
		_sat = 0.0
		return
	_sat -= delta
	if _sat > 0.0:
		return
	_sat = 11.0
	if main.player.controls_locked:
		return
	main.get_node("SpellWheel").serve("tea")
	var pim := person("pim")
	if pim and at("host") == "pim" and pim.arrived():
		var line: String = AT_TABLE[_sip % AT_TABLE.size()]
		_sip += 1
		if line.begins_with("“"):
			pim.tell(line.trim_prefix("“").trim_suffix("”"), 6.0, main.player.global_position)
		else:
			main.build.say(line)
	else:
		main.build.say(ALONE)


func person(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


## The harp plays, and whoever's about and awake comes to dance.
func play() -> void:
	_which = (_which + 1) % SONGS.size()
	_song = SONG
	Music.moment(SONGS[_which][0], SONG)
	Sound.play("swell", -10.0)
	var near := []
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if _can_come(npc):
			near.append([npc.global_position.distance_to(Town.PLAZA + FLOOR), npc.id])
	near.sort()
	called.clear()
	for k in mini(near.size(), 6):
		called[near[k][1]] = k
	main.build.say(SONGS[_which][1] + ("" if not called.is_empty() else ". Everybody's indoors, so it's only for you"))


func _can_come(npc: Node3D) -> bool:
	var id: String = npc.id
	if not Town.NPCS.has(id) or not Town.here(id) or npc.busy() or npc.abed != "" or Company.engaged.has(id) or Town.NPCS[id].get("caravan", false) and not Caravan.here():
		return false
	var now: Array = Town.scheduled(id)
	return not Town.indoors(now[0]) and not Town.away(now[0]) and now[0].get_slice(":", 0) in ["plaza", "bench", "pz", "stall", "front", "seat", "spot", "meet", "by"] and now[0] != "pz:sing" and npc.global_position.distance_to(Town.PLAZA) < NEAR


func _join_in() -> void:
	var player: CharacterBody3D = main.player
	player.performing = &"ual/Dance"
	main.build.say("Walk away whenever you've had enough")
	var from := player.global_position
	while _song > 0.0 and player.performing == &"ual/Dance" and player.global_position.distance_to(from) < 0.4 and is_inside_tree():
		await get_tree().process_frame
	if player.performing == &"ual/Dance":
		player.performing = &""


# ---- the scenes ----

func _look(what: String, off: Vector3) -> Vector3:
	return _around(what, off)


## Puts people where a scene wants them, whatever the hour. And lets them go again.
func _assemble(who: Dictionary) -> void:
	cast = who
	for id: String in who:
		var npc := person(id)
		if npc:
			npc.unpose()


func _let_go() -> void:
	var were := cast.keys()
	cast = {}
	var near: bool = main.player.global_position.distance_to(Town.PLAZA) < 60.0
	for id: String in were:
		var npc := person(id)
		if npc == null:
			continue
		if near and not Town.away(Town.scheduled(id)[0]) and npc.global_position.distance_to(Town.place(Town.scheduled(id)[0])[0]) > 1.5:
			npc.walk_off([npc.global_position] as Array[Vector3])
		else:
			npc.unpose()


func _comes(what: Array) -> void:
	Sound.play("swell", -8.0)
	for k in what.size():
		var node: Node3D = _things.get(what[k], _seats.get(what[k]))
		var full := node.scale
		var home := node.position
		main.build.lane.arcane.open(home, 1.0 if _things.has(what[k]) else 0.5, 1.2 if _things.has(what[k]) else 0.0, k * 0.16, 1.7)
		node.scale = Vector3.ONE * 0.01
		node.position = home + Vector3(0, 1.1, 0)
		var tw := node.create_tween()
		tw.tween_interval(0.25 + k * 0.16)
		tw.tween_property(node, "scale", full, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "position", home, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## From the list on the Storehouse wall.
func again(n: int) -> void:
	if out():
		film(n)
	else:
		main.build.say("The plaza's cleared for today. Come back to it tomorrow")


func film(n: int) -> void:
	var sky: Node = main.get_node("DayNight")
	var shots := []
	var who := {}
	var hour := 17.0
	var m := Town.PLAZA
	var was_lit := lit
	_filming = true
	_mind()
	match n:
		TEA:
			who = {"pim": ["pz:host", "talk"], "isolde": ["pz:tea1", "sit"], "tobin": ["pz:tea2", "sit"]}
			shots = [{"from": _look("tea", Vector3(5.2, 2.6, 3.4)), "to": _look("tea", Vector3(3.4, 1.8, 3.0)), "look": _look("tea", Vector3(0, 1.0, 0)), "time": 7.0, "fov": 42.0, "at": 0.1, "act": _comes.bind(["tea", "tea0", "tea1", "tea2"]),
				"text": "Pim has put a table out on the plaza. The first pot is on, and there's a chair for you."}]
		CARDS:
			who = {"marlow": ["pz:a1", "sit"], "barnaby": ["pz:a0", "sit"], "bramble": ["pz:b1", "sit"], "thessaly": ["pz:b0", "sit"]}
			hour = 18.0
			shots = [{"from": _look("a", Vector3(-3.6, 2.2, 2.6)), "to": _look("a", Vector3(-2.6, 1.6, 1.4)), "look": _look("a", Vector3(0, 0.85, 0)), "time": 7.0, "fov": 42.0, "at": 0.1, "act": _comes.bind(["a", "a0", "a1", "b", "b0", "b1"]),
				"text": "Marlow says that he never plays for money. Barnaby says that's because he never wins."}]
		SCOPE:
			who = {"orin": ["pz:point", "talk"], "tobin": ["pz:look", "idle"], "pippa": ["pz:mast", "idle"]}
			hour = 18.4
			shots = [{"from": _look("scope", Vector3(-3.4, 2.0, 2.6)), "to": _look("scope", Vector3(-2.4, 1.7, 2.2)), "look": _look("scope", Vector3(0, 1.15, 0)), "time": 7.0, "fov": 42.0, "at": 0.1, "act": _comes.bind(["scope"]),
				"text": "Orin asked for a telescope that anybody may use. Tobin has already found the lighthouse, and a cow."}]
		LANTERNS:
			who = {"tobin": ["pz:mast", "idle"], "nettie": ["plaza:3", "talk"], "marlow": ["pz:a1", "sit"], "barnaby": ["pz:a0", "sit"]}
			hour = 19.9
			shots = [{"from": m + Vector3(0.3, 2.0, 10.4), "to": m + Vector3(0.3, 2.7, 9.0), "look": m + Vector3(0.6, 3.7, 0), "time": 8.0, "fov": 60.0, "at": 1.2, "act": light,
				"text": "Twenty lanterns, and not one of them will be carried home tonight. They stay up here, for everybody."}]
		STAGE:
			shots = _whole()
			who = {"pim": ["pz:host", "talk"], "isolde": ["pz:tea1", "sit"], "moira" if StoryState.has_flag("chapter_8") else "sorrel": ["pz:tea2", "sit"], "marlow": ["pz:a1", "sit"], "barnaby": ["pz:a0", "sit"], "tobin": ["pz:look", "idle"], "orin": ["pz:point", "talk"],
				"wren": ["pz:dance0", "dance"], "fennick": ["pz:dance1", "dance"], "odile": ["pz:dance2", "dance"], "juniper": ["pz:dance3", "dance"], "nettie": ["pz:dance4", "dance"], "pippa": ["pz:dance5", "dance"], "vesper": ["pz:hear2", "idle"], "bramble": ["pz:hear0", "idle"]}
			if Caravan.here():
				who["lumi"] = ["pz:sing", "talk"]
			hour = 20.3
			lit = true
	for id: String in who.keys():
		if not Town.here(id):
			who.erase(id)
	var scene: Node = main._scene
	scene.environment = null
	scene.kept = Milestones.ALL[ID].levels[n - 1].name if n < STAGE else Milestones.ALL[ID].done
	scene.keep_at = 0 if n < STAGE else shots.size() - 1
	_assemble(who)
	sky.recall = hour
	if n == STAGE:
		scene.score = "none"
		Music.moment("fest_harvest", 36.0)
	scene.ended.connect(func() -> void:
		sky.recall = -1.0
		_filming = false
		lit = was_lit
		if n == STAGE:
			_song = 0.0
			Music.let_go("fest_harvest")
		_let_go()
		_mind()
		main.build.say(Milestones.ALL[ID].levels[n - 1].gets), CONNECT_ONE_SHOT)
	scene.play(shots)


## The whole of it, once everything has come: one evening, from table to table.
func _whole() -> Array:
	var m := Town.PLAZA
	return [
		{"from": _look("stage", Vector3(-3.0, 2.3, 4.6)), "to": _look("stage", Vector3(-1.5, 1.9, 3.9)), "look": _look("stage", Vector3(0, 1.5, 0)), "time": 6.5, "fov": 58.0, "at": 0.1, "act": _begin,
			"text": "The last board is down. The harp tries a note, and then another."},
		{"from": _look("tea", Vector3(3.4, 1.7, 2.6)), "to": _look("tea", Vector3(2.7, 1.5, 2.8)), "look": _look("tea", Vector3(0, 1.0, 0)), "time": 5.0, "fov": 38.0,
			"text": "Pim was going to shut at seven. It's past eight, and nobody has asked for the bill."},
		{"from": _look("a", Vector3(-2.7, 1.5, 1.5)), "to": _look("a", Vector3(-2.3, 1.35, 1.0)), "look": _look("a", Vector3(0, 0.9, 0)), "time": 4.5, "fov": 36.0,
			"text": "Barnaby has left the inn to look after itself for an evening."},
		{"from": _look("scope", Vector3(-2.7, 1.8, 2.4)), "to": _look("scope", Vector3(-2.1, 1.6, 2.1)), "look": _look("scope", Vector3(0, 1.2, 0.3)), "time": 4.5, "fov": 40.0,
			"text": "It's long after Tobin's bedtime. Nettie has seen him. She's dancing."},
		{"from": m + FLOOR + Vector3(-2.7, 2.5, 2.3), "to": m + FLOOR + Vector3(-1.9, 2.1, 2.5), "look": m + FLOOR + Vector3(0.3, 0.95, -0.3), "time": 6.0, "fov": 60.0,
			"text": "They used to cross this square on the way to somewhere else."},
		{"from": m + Vector3(-0.5, 7.5, 20.0), "to": m + Vector3(1.8, 10.5, 24.0), "look": m + Vector3(0.5, 1.6, -2.0), "time": 7.5, "fov": 52.0,
			"text": "Moonwell stays up late again. You did that."},
	]


func _begin() -> void:
	_comes(["stage"])
	_song = SONG
