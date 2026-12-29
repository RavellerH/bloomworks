class_name Waterway
extends Node3D
## Why the fountain stopped. Everybody has a reason ready; the water has its own. Lids with a moon on them run
## from the plaza to the terrace wall, and there somebody has turned the water back and tucked the stone in for
## the night. Warmed, by hand or with something out of a cauldron, it lets go, and the witch walks home with it.

signal said(text: String)

## What is known so far, each a flag; a later one is known with everything before it.
const STAGES := ["fount:heard", "fount:way", "fount:gate", "fount:open"]
const LIDS: Array[Vector3] = [Vector3(11.6, 0, -86.0), Vector3(23.5, 0, -92.2), Vector3(33.0, 0, -101.5)]
const GATE := Vector3(40.35, 0, -136.6)
const HOME := 13.0             # how near the fountain she is when it comes
const TOUCH := 1.7             # how near the stone a spark has to land
const WARM := 3                # sparks
const DRINK := {"moon_potion": 2}
const HEARD := [
	"Dry. But somebody rinsed it before they went. And under the paving there are lids, going east, with a moon on each",
	"Quiet. ...No. A long way off there's a trickle, and it's going away from you",
	"Louder. It comes this far, and it changes its mind",
	"It's right under you, and it turns north, for the terrace wall by the spout",
]
const NOTE := ["A label, tied on with wool", "Not broken. Resting.\n\nPlease don't bang on it. It has sung every night for longer than anybody can remember, and nobody has ever once asked it if it was tired.\n\nIt will want somebody to sing for. When there is somebody, warm the stone. Two hands will do. So will something from a cauldron, if it was made kindly.\n\n— M."]
## Why it stopped, by those who weren't there. One of them is nearly right, and one is quite right.
const REASONS := {
	"vesper": ["I have it down as 'out of order'. That's not a reason, I'm aware. It is merely where the reason would go.", "My desk faces the plaza. I have watched people walk round that fountain for eleven years. Not one of them walks past it. They walk round."],
	"fennick": ["It's the pump! Obviously. I've drawn it. I've drawn it TWICE, with the lid off, and, um.", "I've not found it. The pump. There isn't... there doesn't seem to be one. But if there WAS a pump, it'd be that!"],
	"marlow": ["The sea wanted it back. That's what I tell customers, and then I sell them an umbrella.", "Truth? I don't know, friend. Nobody's asked me what I think happened. They ask me how much."],
	"sorrel": ["You're in my light. ...The fountain. Water doesn't stop. It goes somewhere else.", "That stream has been a hand too high for eleven years. I said so. I was told that it was a lovely thought. Go and look at something wet."],
	"barnaby": ["Frost, I'd say. Frost gets into everything. Have you eaten?", "My wife did her mending on that bench, the near one. For the company, she said. I'd bring her out a... Sit down, there's soup. It's no trouble."],
	"thessaly": ["The last entry says, 'Fountain, as usual.' Then there's a night missing. Then nobody mentions it again.", "One doesn't, you know. When somebody has left the table. One passes the salt."],
	"isolde": ["It failed by itself, dear. Old stone does.", "There's really nothing to look into. Have you met Juniper? She has some lovely stocks."],
	"pippa": ["It's not BROKEN! It's holding its BREATH! I can do it too! Watch! Hhhhp—", "—pfffah! It's better at it than me. My boats are waiting for it. They don't mind. They're very good at waiting, they're PAPER."],
	"tobin": ["...I counted the lids. The ones with a moon on. If you put your ear on them they aren't all the same.", "I didn't tell anybody. Nobody asked what I was doing on the floor."],
	"wren": ["Everybody was crying about the star. I think that it felt left out. I would.", "I was little. I put my hat in it, to cheer it up. The hat's probably still in there somewhere."],
	"juniper": ["It isn't ill. I'd know. The beds on that side still lean toward it, a little. They wouldn't do that for something that was gone."],
}
## Once it is home.
const THANKS := ["I had a line ready for this. I've had it ready for nine years.", "...It's gone.", "Look at that. They're sitting down. I didn't put out a notice, or anything."]

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var _stone: Node3D
var _light: OmniLight3D
var _run: Node3D               # what comes out from behind the stone
var _voice: AudioStreamPlayer3D
var _warm := 0
var _gone := 0.0               # how far along the way home the water has got, in metres
var _burst: Array[bool] = [false, false, false]
var _look := 0.0
var _coming := false
var _cast: Array[Node3D] = []
var _basin: StaticBody3D
var _moons: Array[OmniLight3D] = []
var _cart: Node3D


# ---- what is known ----

static func stage() -> int:
	return STAGES.filter(StoryState.has_flag).size()


static func _learn(upto: int) -> void:
	for i in upto:
		StoryState.set_flag(STAGES[i])


## Whether it is anybody's business yet; asking makes it so.
static func on() -> bool:
	if StoryState.has_flag("fountain_fixed"):
		return false
	return Quests.is_active("vesper_fountain") or Quests.accept("vesper_fountain")


## Where to go and look next.
static func target() -> Vector3:
	match stage():
		1:
			for i in LIDS.size():
				if not StoryState.has_flag("fount:lid%d" % i):
					return LIDS[i]
		2, 3:
			return GATE
	return Town.PLAZA


static func has_reason(id: String) -> bool:
	return REASONS.has(id) and Town.met(id) and not StoryState.has_flag("fount:asked:" + id) and stage() < 4 and Quests.is_active("vesper_fountain")


static func reason(id: String) -> Array:
	StoryState.set_flag("fount:asked:" + id)
	_learn(1)
	Town.spoke(id)
	return REASONS[id]


func hint(what: String) -> String:
	var known := stage()
	if what == "gate":
		if StoryState.has_flag("fountain_fixed") or known == 4:
			return "It's humming to itself"
		if not Quests.is_active("vesper_fountain") and not Quests.prereqs_met("vesper_fountain"):
			return "A round stone, shut, with a blanket on it"
		if known < 3:
			return "E  Look closer"
		return "E  Pour two Moon Potions over it   ·   LMB  Or warm it with a few sparks" if Factory.bag_missing(DRINK).is_empty() else "E  Warm it with your hands"
	if StoryState.has_flag("fountain_fixed"):
		return "" if what == "basin" else "Water, going by underneath"
	return "E  Put your ear to it"


func use(what: String) -> void:
	if StoryState.has_flag("fountain_fixed") or stage() == 4:
		return
	if not on():
		said.emit("Dry. It has been for a good while")
		return
	if what == "gate":
		_at_gate()
		return
	if what == "basin":
		_learn(1)
		said.emit(HEARD[0])
		return
	var i := what.get_slice(":", 1).to_int()
	StoryState.set_flag("fount:lid%d" % i)
	_learn(2 if i == LIDS.size() - 1 else 1)
	Sound.at("drip", LIDS[i], -10.0 + i * 4.0)
	said.emit(HEARD[i + 1])


func _at_gate() -> void:
	if stage() >= 3 and Factory.bag_missing(DRINK).is_empty():
		Factory.spend(DRINK)
		Sound.at("pour", GATE + Vector3(0, 1, 0), -4.0)
		_open()
		return
	if stage() >= 3:
		_warmer()
		return
	_learn(3)
	main._page_panel.open(NOTE)


## A spark, wherever it landed.
func spark(point: Vector3) -> void:
	if stage() == 4 or point.distance_to(_stone.global_position) > TOUCH or not on():
		return
	_learn(3)
	_warmer()


func _warmer() -> void:
	_warm += 1
	_glow(_warm / float(WARM))
	Sound.at("heart", _stone.global_position, -8.0 + _warm * 2.0)
	if _warm >= WARM:
		_open()
	else:
		said.emit(["It's a little less cold. Again", "Something behind it has turned over. Once more"][_warm - 1])


func _glow(k: float) -> void:
	_light.visible = k > 0.0
	create_tween().tween_property(_light, "light_energy", 1.8 * k, 0.5)


func _open() -> void:
	_learn(4)
	_gone = 0.0
	_glow(1.0)
	Sound.at("stone", GATE + Vector3(0, 1, 0), -2.0)
	Sound.at("breath", GATE + Vector3(0, 1, 0), -4.0)
	_turn(true, 2.6)
	said.emit("The stone sighs, and rolls over. It's coming. Walk back with it")


func _turn(open: bool, seconds: float) -> void:
	_run.visible = open
	var to := Vector3(0.42, 0.86, 1.02) if open else Vector3(0.42, 0.86, 0.0)
	var round_by := -1.5 if open else 0.0
	if seconds <= 0.0:
		_stone.position = to
		_stone.rotation.x = round_by
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_stone, "position", to, seconds)
	tw.tween_property(_stone, "rotation:x", round_by, seconds)


# ---- home with it ----

static func _way() -> Array[Vector3]:
	return [GATE, LIDS[2], LIDS[1], LIDS[0], Town.PLAZA] as Array[Vector3]


## How far along the way home somebody at `p` is, in metres.
static func along(p: Vector3) -> float:
	var way := _way()
	var gone := 0.0
	var best := 0.0
	var near := INF
	for i in way.size() - 1:
		var on_it := Geometry3D.get_closest_point_to_segment(p, way[i], way[i + 1])
		if on_it.distance_to(p) < near:
			near = on_it.distance_to(p)
			best = gone + way[i].distance_to(on_it)
		gone += way[i].distance_to(way[i + 1])
	return best


static func point(far: float) -> Vector3:
	var way := _way()
	for i in way.size() - 1:
		var long := way[i].distance_to(way[i + 1])
		if far <= long:
			return way[i].move_toward(way[i + 1], far)
		far -= long
	return way[-1]


func _process(delta: float) -> void:
	var ahead := -1
	if stage() < 3 and Quests.is_active("vesper_fountain"):      # the lid to go to next shows itself
		for i in LIDS.size():
			if ahead < 0 and not StoryState.has_flag("fount:lid%d" % i):
				ahead = i
	for i in _moons.size():
		_moons[i].visible = i == ahead
		_moons[i].light_energy = 1.1 + 0.5 * sin(Time.get_ticks_msec() * 0.0022)
	var waking := stage() == 4 and not StoryState.has_flag("fountain_fixed") and not _coming
	if _voice.playing != waking:
		_voice.playing = waking
	if not waking:
		return
	var here := player.global_position
	_gone = move_toward(_gone, maxf(_gone, along(here) + 3.5), 7.0 * delta)     # it keeps a little ahead of her
	_voice.global_position = point(_gone) + Vector3(0, 0.2, 0)
	for i in LIDS.size():
		if not _burst[i] and _gone >= along(LIDS[i]):
			_burst[i] = true
			_spurt(LIDS[i])
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	if main.playing and here.distance_to(Town.PLAZA) < HOME and not main._scene.playing() and not talks.camera.active() and not player.controls_locked and not Festival.is_open():
		_arrive()


func _spurt(at: Vector3) -> void:
	Sound.at("splash", at, -9.0)
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.6
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.46
	pm.emission_ring_inner_radius = 0.40
	pm.emission_ring_height = 0.02
	pm.direction = Vector3.UP
	pm.spread = 16.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	p.process_material = pm
	var drop := SphereMesh.new()
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Palette.toon(Color("d8f3ff"), 0.85)
	p.draw_pass_1 = drop
	p.position = at + Vector3(0, 0.12, 0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _arrive() -> void:
	_coming = true
	StoryState.set_flag("fount:home")
	Quests.deliver("vesper_fountain")
	main._play_scene("fountain")


## The people it comes home to, and what is seen of it.
func shots(fill: Callable) -> Array:
	var f := Town.PLAZA
	fill.call(false, 0.0)
	var places := {"barnaby": [Vector3(-6.6, 0, 2.0), &"ual/Idle_Talking"], "pippa": [Vector3(4.75, 0, 0.55), &""], "sorrel": [Vector3(7.8, 0, -2.4), &""], "vesper": [Vector3(-2.4, 0, 6.3), &""], "marlow": [Vector3(-6.4, 0, -2.2), &""], "wren": [Vector3(1.2, 0, -6.6), &""]}
	_cast.clear()
	var who := {}
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if places.has(npc.id):
			who[npc.id] = npc
			_cast.append(npc)
			npc.visible = true
			npc.pose(_ground(f + places[npc.id][0]), -Vector3(places[npc.id][0]), places[npc.id][1])
	talks._cast = _cast.duplicate()
	player.set_flying(false)
	player.global_position = _ground(f + Vector3(-0.7, 0, 6.6))
	player._model.rotation.y = atan2(-0.7, 6.6)
	main._scene.ended.connect(_after, CONNECT_ONE_SHOT)
	return [
		{"from": f + Vector3(5.0, 2.0, 2.1), "to": f + Vector3(4.0, 1.75, 1.4), "look": f + Vector3(2.0, 1.12, 0.0), "time": 5.0, "fov": 40.0, "text": "Something was coming, under the paving."},
		_face(who.barnaby, 1.0, 4.2, "Barnaby stopped, in the middle of a word.", _still.bind(who.barnaby)),
		_face(who.pippa, -1.0, 4.0, "Pippa held her breath, to help."),
		_face(who.sorrel, -1.0, 4.4, "Sorrel told herself that it was only the stream."),
		{"from": f + Vector3(5.6, 1.9, 5.8), "to": f + Vector3(4.4, 2.7, 4.7), "look": f + Vector3(0, 1.4, 0), "look_to": f + Vector3(0, 2.7, 0), "time": 7.5, "fov": 44.0,
			"text": "After eleven years, the fountain was running again.", "at": 1.4, "act": fill.bind(true, 4.5)},
		{"from": f + Vector3(3.7, 2.2, -0.9), "to": f + Vector3(3.1, 1.85, -0.5), "look": f + Vector3(1.55, 0.86, 0.05), "time": 4.4, "fov": 42.0, "text": "They floated.", "at": 3.2, "act": _cheer.bind(who.pippa)},
		_face(who.pippa, -1.0, 3.2, "Pippa breathed out."),
		{"from": f + Vector3(1.6, 1.9, 9.6), "to": f + Vector3(-0.6, 2.0, 9.2), "look": f + Vector3(-1.8, 1.4, 2.0), "time": 5.5, "fov": 46.0, "text": "Nobody said anything. They were all too happy to speak."},
		{"from": f + Vector3(9, 5, 17), "to": f + Vector3(5, 12, 24), "look": f + Vector3(0, 3, -6), "look_to": f + Vector3(0, 12, -60), "time": 6.0, "fov": 50.0, "text": "That evening, people stayed in the square long after supper. They hadn't done that for eleven years."},
	]


## Somebody's face, a little from the side.
func _face(npc: Node3D, side: float, seconds: float, text: String, act := Callable()) -> Dictionary:
	var head: Vector3 = npc.global_position + Vector3(0, {"pippa": 1.18, "barnaby": 1.72}.get(npc.id, 1.50), 0)
	var ahead := (Town.PLAZA - npc.global_position).slide(Vector3.UP).normalized()
	var aside := ahead.cross(Vector3.UP) * side
	var shot := {"from": head + ahead * 1.75 + aside * 0.9 + Vector3(0, 0.06, 0), "to": head + ahead * 1.4 + aside * 0.75 + Vector3(0, 0.03, 0), "look": head, "time": seconds, "fov": 36.0, "text": text}
	if act.is_valid():
		shot.at = 0.9
		shot.act = act
	return shot


func _still(npc: Node3D) -> void:
	npc.pose(npc.global_position, Town.PLAZA - npc.global_position)


func _cheer(npc: Node3D) -> void:
	npc.smile_for(npc.global_position, Town.PLAZA - npc.global_position, "cheer")


func _ground(at: Vector3) -> Vector3:
	at.y = 0.09
	return at


func _after() -> void:
	_coming = false
	talks._cast = []
	var vesper: Node3D
	for npc in _cast:
		npc._bearing.held = ""
		if npc.id == "vesper":
			vesper = npc
			continue
		npc.stop_talk()
		npc.walk_off([npc.global_position] as Array[Vector3])
	_cast.clear()
	_refresh()
	vesper.turn_to(player.global_position)
	await get_tree().create_timer(1.1).timeout
	talks.tell(vesper, THANKS, func(): talks._after = func():
		vesper.stop_talk()
		vesper.walk_off([vesper.global_position] as Array[Vector3]))


# ---- what there is to see ----

func _ready() -> void:
	for i in LIDS.size():
		_lid(i)
	_gutter()
	_basin = _ear("basin", Town.PLAZA + Vector3(0, 0.75, 0), Vector3.ZERO)
	_barrow()
	_gatehouse()
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = Sound.stream("trickle", true)
	_voice.bus = "Around"
	_voice.volume_db = 2.0
	_voice.max_distance = 30.0
	add_child(_voice)
	StoryState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_basin.collision_layer = 2 if Quests.prereqs_met("vesper_fountain") and not StoryState.has_flag("fountain_fixed") else 0
	_cart.visible = StoryState.has_flag("fountain_fixed") and not _coming
	_cart.process_mode = Node.PROCESS_MODE_INHERIT if _cart.visible else Node.PROCESS_MODE_DISABLED
	var open := stage() == 4
	if open != _run.visible:       # a game that was saved with it open, or before
		_turn(open, 0.0)
		_light.visible = open
		_light.light_energy = 1.8 if open else 0.0
		_warm = 0
		_burst = [false, false, false]
		_gone = 0.0


func _ear(what: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "fount:" + what)
	var shape := CollisionShape3D.new()
	if size == Vector3.ZERO:
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = 3.8
		shape.shape.height = 1.3
	else:
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body


## Where Marlow has got to, since it woke: as near to the water as a barrow will go.
func _barrow() -> void:
	var there: Array = Town.place("stall:water")
	_cart = DecorView.build_item("market_cart")
	_cart.position = there[0] + there[1] * 1.0
	_cart.rotation.y = atan2(there[1].x, there[1].z)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Decor.ITEMS.market_cart.size
	shape.position.y = shape.shape.size.y / 2.0
	body.add_child(shape)
	_cart.add_child(body)
	add_child(_cart)


## Flat stones over the channel, from the fountain to the wall: the way it went can be seen, and walked.
func _gutter() -> void:
	var st := MultiMesh.new()
	st.transform_format = MultiMesh.TRANSFORM_3D
	st.mesh = BoxMesh.new()
	st.mesh.size = Vector3(0.34, 0.05, 0.52)
	var spots: Array[Transform3D] = []
	var way := _way()
	way.reverse()
	for i in way.size() - 1:
		var step := (way[i + 1] - way[i]).normalized()
		var from := 4.7 if i == 0 else 1.0
		var till := way[i].distance_to(way[i + 1]) - (1.4 if i == way.size() - 2 else 1.0)
		while from < till:
			var p := way[i] + step * from
			p.y = Island.height(p.x, p.z) + (0.062 if p.distance_to(Town.PLAZA) < 15.4 else 0.012)
			spots.append(Transform3D(Basis(Vector3.UP, atan2(-step.z, step.x)), p))
			from += 0.62
	st.instance_count = spots.size()
	for i in spots.size():
		st.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = st
	node.material_override = Motifs.material("plaster", Color("a9c3d6"), Color("7f93b0"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A round lid let into the ground, with a moon on it.
func _lid(i: int) -> void:
	var at := LIDS[i]
	var y := maxf(Island.height(at.x, at.z), 0.07 if i == 0 else 0.0)
	var n := Node3D.new()
	n.position = Vector3(at.x, y, at.z)
	n.rotation.y = 0.4 + i
	add_child(n)
	var rim := Palette.cyl(0.62, 0.66, 0.08, Color("bdb7cf"), Vector3(0, 0.02, 0))
	rim.material_override = Motifs.material("plaster", Color("bdb7cf"), Color("8f88a6"))
	n.add_child(rim)
	n.add_child(Palette.cyl(0.52, 0.52, 0.06, Color("6f6a86"), Vector3(0, 0.045, 0)))
	n.add_child(Palette.cyl(0.24, 0.24, 0.02, Color("e8c878"), Vector3(0, 0.080, 0)))
	n.add_child(Palette.cyl(0.20, 0.20, 0.02, Color("6f6a86"), Vector3(0.09, 0.085, 0.03)))
	for k in 8:
		var a := TAU * k / 8.0
		n.add_child(Palette.cyl(0.03, 0.03, 0.02, Color("3a3550"), Vector3(cos(a) * 0.40, 0.071, sin(a) * 0.40)))
	var moon := OmniLight3D.new()
	moon.light_color = Color("ffe0a0")
	moon.omni_range = 2.6
	moon.position.y = 0.55
	moon.visible = false
	n.add_child(moon)
	_moons.append(moon)
	_ear("lid:%d" % i, n.position + Vector3(0, 0.25, 0), Vector3(1.5, 0.6, 1.5))


## The arch in the terrace wall, and the stone in it. It looks east.
func _gatehouse() -> void:
	var g := Node3D.new()
	g.position = GATE
	add_child(g)
	var stone := Color("bdb7cf")
	var block := func(size: Vector3, at: Vector3, tilt := 0.0) -> void:
		var b := Palette.box(size, stone, at)
		b.rotation.x = tilt
		b.material_override = Motifs.material("plaster", stone.darkened(0.05 * (int(at.y * 7.0 + at.z * 5.0) % 3)), Color("8f88a6"))
		g.add_child(b)
	var back := Palette.box(Vector3(1.4, 2.6, 4.3), stone, Vector3(-0.72, 1.3, 0.35))
	back.material_override = Motifs.material("brick", stone, Color("8f88a6"))
	g.add_child(back)
	var dark := Palette.cyl(0.80, 0.80, 0.06, Color("241f38"), Vector3(0.0, 0.92, 0))
	dark.rotation.z = PI / 2.0
	g.add_child(dark)
	for k in 9:
		var a := PI * k / 8.0
		block.call(Vector3(0.44, 0.30, 0.37), Vector3(0.14, 0.92 + sin(a) * 1.0, cos(a) * 1.0), -(a - PI / 2.0))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			block.call(Vector3(0.46 + 0.02 * k, 0.30, 0.34), Vector3(0.14, 0.14 + k * 0.27, s * 1.02))
	block.call(Vector3(1.6, 0.16, 4.4), Vector3(-0.70, 2.66, 0.35))
	block.call(Vector3(1.0, 0.12, 3.2), Vector3(0.62, 0.02, 0.4))
	_stone = Node3D.new()
	_stone.position = Vector3(0.42, 0.86, 0)
	g.add_child(_stone)
	var disc := Palette.cyl(0.78, 0.78, 0.26, Color("a39bb8"), Vector3.ZERO, false, 40)
	disc.rotation.z = PI / 2.0
	disc.material_override = Motifs.material("plaster", Color("a39bb8"), Color("6f6a86"))
	_stone.add_child(disc)
	for part: Array in [[0.34, Color("e8c878"), Vector3(0.135, 0.12, 0)], [0.29, Color("a39bb8"), Vector3(0.140, 0.18, 0.12)]]:
		var moon := Palette.cyl(part[0], part[0], 0.02, part[1], part[2])
		moon.rotation.z = PI / 2.0
		_stone.add_child(moon)
	_blanket()
	_light = OmniLight3D.new()
	_light.light_color = Color("ffcf8a")
	_light.omni_range = 4.5
	_light.light_energy = 0.0
	_light.position = Vector3(1.0, 1.0, 0)
	_light.visible = false
	g.add_child(_light)
	_run = Node3D.new()
	_run.visible = false
	g.add_child(_run)
	var wet := ShaderMaterial.new()
	wet.shader = TownFountain.WATER
	wet.set_shader_parameter("shallow", Color("7fd8ff"))
	wet.set_shader_parameter("deep", Color("3f8fe0"))
	var sheet := MeshInstance3D.new()
	sheet.mesh = PlaneMesh.new()
	sheet.mesh.size = Vector2(1.0, 1.1)
	sheet.position = Vector3(0.55, 0.12, -0.1)
	sheet.material_override = wet
	_run.add_child(sheet)
	for k in 5:
		g.add_child(Palette.box(Vector3(0.05, 0.05, 1.1), Color("3a3550"), Vector3(0.72 + k * 0.09, 0.10, -0.1)))
	var body := StaticBody3D.new()
	body.set_meta("story", "fount:gate")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.9, 2.7, 4.3)
	shape.position = Vector3(-0.40, 1.35, 0.35)
	body.add_child(shape)
	g.add_child(body)


## Green wool, tucked round the top of the stone, with a label on a thread.
func _blanket() -> void:
	var wool := Color("4f8f63")
	for k in 7:
		var a := lerpf(0.55, PI - 0.55, k / 6.0)
		var strip := Palette.box(Vector3(0.36, 0.06, 0.30), wool if k % 2 else wool.lightened(0.10), Vector3(0.02, sin(a) * 0.80, cos(a) * 0.80))
		strip.rotation.x = -(a - PI / 2.0)
		_stone.add_child(strip)
		strip.add_child(Palette.box(Vector3(0.035, 0.20 + 0.03 * (k % 3), 0.29), wool if k % 2 else wool.lightened(0.10), Vector3(0.165, -0.10, 0)))
		strip.add_child(Palette.box(Vector3(0.040, 0.035, 0.29), Color("e9dcc0"), Vector3(0.166, -0.13, 0)))
	var label := Palette.box(Vector3(0.012, 0.17, 0.24), Color("fff3d6"), Vector3(0.16, -0.22, 0.05))
	label.rotation.x = 0.12
	_stone.add_child(label)
	for k in 3:
		label.add_child(Palette.box(Vector3(0.004, 0.010, 0.17), Color("5a3d5c"), Vector3(0.007, 0.045 - k * 0.04, 0)))
	_stone.add_child(Palette.box(Vector3(0.006, 0.12, 0.006), Color("e9dcc0"), Vector3(0.155, -0.08, 0.04)))
