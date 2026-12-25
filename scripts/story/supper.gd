class_name Supper
extends Node3D
## Why the soup stops at the step. Three people each have a piece of it, and each of them has it the wrong way
## round: Barnaby thinks that Sorrel can't bear him, Sorrel thinks that he's being civil about what she couldn't
## do, and Fennick thinks that the first good thing he ever made went in a drawer. She only has to carry it across.

signal said(text: String)

const ID := "barnaby_soup"
const WHO := ["barnaby", "sorrel", "fennick"]
const SEATS := {"sorrel": 0, "barnaby": 1, "fennick": 2}
## On the benches at the long table by the inn's windows: to the side, back from the middle, which way they look.
const PLACES := [Vector3(1.0, -5.16, 1), Vector3(1.0, -3.94, -1), Vector3(2.25, -3.94, -1), Vector3(2.25, -5.16, 1)]
const CHAIR := Vector2(3.32, -4.55)
const FROM := 17.0
const TILL := 21.5
const LIT := 20.2              # when the windows are dark, and they've come
const EVERY := 3               # evenings, and then they all sit down again

const ASK := [
	"You're about. Good. Take the weight off. ...No? Would you carry something, then?",
	"It's soup. It goes over to the apothecary. On the step, mind, not in the hand. She'd only say she was busy.",
	"And I'd go myself, only I've... there's the kettle. There's always the kettle. Mind, it's hot.",
]
const PIECES := {
	"sorrel": [
		"You're in my light. ...It was you with the bowl. I heard the wrong feet.",
		"He leaves it every evening. He knocks once, and he goes. He sends it so that I shan't think he's forgotten. It's a very civil way of being angry with somebody.",
		"It wants salt. It has wanted salt for eleven years. Don't you tell him so. Next.",
	],
	"barnaby": [
		"Took it in, did she? That's good. That's... did she look thin?",
		"She used to come every Sunday. She'd sit just there, and she'd tell the worst jokes you ever heard, and my Nell would laugh till she had to hold on to the table. Then we had a bad winter. And now she goes round by the wall, so as not to pass my window.",
		"Some folk can't be near it, after. I don't hold it against her. Sit down, there's soup.",
	],
	"fennick": [
		"Barnaby's NELL? She was... I made her a thing! For her feet! They were always cold, and I got a box, and a spring, and some salts that keep warm, and it WORKED, it was the first one that ever, it didn't even smoke, and I ran all the way over with it, and...",
		"...",
		"And nobody ever said. So it can't have been. People don't say, when it's bad. They say 'thank you, Fennick', and you don't see it again.",
	],
}
const TAG := ["Scratched underneath, with a nail", "F. BRASSWHISTLE\n\nNUMBER 1\n\n\n(please don't laugh)"]
const TOLD := [
	"You've been under her chair. ...Sit down a minute. No, I'll stand.",
	"That's Nell's. There was a fever, that winter. Eleven of them had it. The doctor off the boat gave her a week. Sorrel put him out of the door. She brewed forty pots and she didn't sleep, and she got her up out of that bed. She gave us a year. Nell saw the apples twice.",
	"You can't, can you? You can't go up to somebody and say, 'Thank you for the year.' There isn't a way to say it. So I make soup.",
	"And the box, I've had that lit every night since. It was the one thing that kept her feet warm. Fennick's a marvel. I thought he knew.",
]
const ANSWERS := [
	["She thinks you're angry with her.", "Angry? With... I've been leaving it on the STEP. So that she needn't look at me. Oh, you daft old man. Eleven years."],
	["Fennick thinks that it didn't work.", "Didn't WORK? It's the only thing in this house that's never once let me down. He thinks... oh, the poor lad. Oh, that won't do."],
	["(Say nothing. Put the kettle on.)", "...Aye. Thank you. There's always the kettle. I say that, don't I? I only say it when I don't like to go and do the other thing."],
]
const PLATES := "I'll get the good plates down. Would you ask them? Tonight, or any night. The both of them. Say that it's only supper."
const CARRY := {
	"sorrel": [
		"Well? You've got a face like a message. Out with it.",
		"He said that? He said, 'She gave us a year'?",
		"He's got it down as a year. I've got it down as the one that I didn't... Eleven of them, and ten of them walk past this window every day, and I've never once counted those.",
		"What time does he shut? No. Never mind what time he shuts. I'm bringing my own salt.",
	],
	"fennick": [
		"Under her chair? It's still UNDER her chair?",
		"It's lit? Lit NOW? It can't be, the spring in that's only good for a winter. He'd have had to... somebody must have been putting new ones in. Every year. Somebody's been MENDING it.",
		"People don't mend a thing that they didn't like. Do they? They don't. ...They don't!",
		"What time should I come? I'll wash. I'll come in by the DOOR.",
	],
}
const AGAIN := "The soup goes to the apothecary, across the plaza. On the step, on the left. There'll be a clean bowl waiting"

static var sitting := false     # the evening itself, while it's being watched
static var _day := -1

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var _bowl: Node3D
var _clean: Node3D
var _steam: GPUParticles3D
var _lamp: OmniLight3D
var _step: StaticBody3D
var _ticks: StaticBody3D
var _chair: StaticBody3D
var _table: StaticBody3D
var _glow: OmniLight3D
var _laid: Node3D
var _warmers: Node3D
var _busy := false
var _look := 0.0


# ---- what is known ----

static func has(what: String) -> bool:
	return StoryState.has_flag("sup:" + what)


static func _all() -> bool:
	return has("sorrel") and has("barnaby") and has("fennick")


static func clue() -> String:
	if not has("step"):
		return "Take the soup to the apothecary, and put it down on the step"
	if not _all() or not has("box"):
		var left := []
		for id: String in ["sorrel", "barnaby", "fennick"]:
			if not has(id):
				left.append(Town.NPCS[id].name.get_slice(" ", 0))
		if left.is_empty():
			return "Something is glowing under the empty chair at the inn. Have a look"
		return "Ask why the soup stops at the step: %s" % (" or ".join(left) if left.size() < 3 else "Sorrel, Barnaby or Fennick")
	if not has("told"):
		return "Ask Barnaby whose chair it is"
	if not has("ask:sorrel") and not has("ask:fennick"):
		return "Tell Sorrel and Fennick what Barnaby said"
	for id: String in ["sorrel", "fennick"]:
		if not has("ask:" + id):
			return "Tell %s what Barnaby said" % Town.NPCS[id].name.get_slice(" ", 0)
	return "Sit down to supper at the long table in the Crescent Inn"


## Where to go next: to whoever is nearest, while there's a choice.
static func target(from: Vector3) -> Vector3:
	if not has("step"):
		return step_at()
	var out: Array[String] = []
	if not _all():
		out.assign(["sorrel", "barnaby", "fennick"].filter(func(id: String) -> bool: return not has(id)))
	elif not has("box"):
		return Town._in_shop("inn", CHAIR.x, CHAIR.y)
	elif not has("told"):
		out = ["barnaby"]
	else:
		out.assign(["sorrel", "fennick"].filter(func(id: String) -> bool: return not has("ask:" + id)))
	var best := Vector3.INF
	for id in out:
		var there: Vector3 = Town.place(Town.scheduled(id)[0])[0]
		if there.distance_to(from) < best.distance_to(from):
			best = there
	return best if best != Vector3.INF else Town._in_shop("inn", 1.65, -4.55)


## Whether this one has something to say about it: "ask", "piece", "told", "carry" or "".
static func word(id: String) -> String:
	if not id in WHO or has("home"):
		return ""
	if not has("asked"):
		return "ask" if id == "barnaby" and Quests.prereqs_met(ID) and Town.met(id) else ""
	if not has("step"):
		return ""
	if not has(id):
		return "piece"
	if id == "barnaby":
		return "told" if _all() and has("box") and not has("told") else ""
	return "carry" if has("told") and not has("ask:" + id) else ""


static func lines(id: String) -> Array:
	return {"ask": ASK, "piece": PIECES[id], "told": TOLD, "carry": CARRY.get(id, [])}[word(id)]


static func heard(id: String) -> void:
	Town.spoke(id)
	match word(id):
		"ask":
			StoryState.set_flag("sup:asked")
			Quests.accept(ID)
		"piece":
			StoryState.set_flag("sup:" + id)
		"told":
			StoryState.set_flag("sup:told")
		"carry":
			StoryState.set_flag("sup:ask:" + id)


## Whether they are sat round the table: that night, and every few evenings after.
static func at_table(id: String) -> bool:
	if not id in WHO:
		return false
	if sitting:
		return true
	var h := Town.hour()
	return has("home") and ((h >= 19.0 and h < 21.0 and Town.day() % EVERY == 0) or (h >= 19.0 and h < 22.0 and Town.day() == _day))


static func spot(id: String) -> Array:
	return ["table:inn:%d" % SEATS[id], "sit"]


static func place(i: int) -> Array:
	var p: Vector3 = PLACES[i]
	return [Town._in_shop("inn", p.x, p.y), Vector3(-1, 0, 0) * p.z]


static func step_at() -> Vector3:
	var d: Array = Town.door("apothecary")
	var out: Vector3 = d[1]
	var at: Vector3 = d[0] + out * 0.50 - out.cross(Vector3.UP) * 0.86
	at.y = maxf(Island.height(at.x, at.z), 0.0)
	return at


# ---- what E does ----

func hint(what: String) -> String:
	match what:
		"step":
			if has("asked") and not has("step"):
				return "E  Put the soup down on the step"
			return "E  Look at the bowl"
		"ticks":
			return "E  Look at the pencil marks"
		"chair":
			return "E  Look under the empty chair" if not has("home") else "Nell's chair. It's warm underneath"
		"table":
			var h := Town.hour()
			return "E  Sit down to supper" if h >= FROM and h < TILL else "E  Wait for the evening, and sit down to supper"
	return ""


func use(what: String) -> void:
	if _busy:
		return
	match what:
		"step":
			if has("asked") and not has("step"):
				_put_down()
			else:
				said.emit("A bowl of soup, still hot, and nobody about. Somebody put it down, and knocked, and went")
				StoryState.set_flag("sup:bowl")
		"ticks":
			StoryState.set_flag("sup:ticks")
			said.emit("Pencil ticks, in sevens, all the way down the doorpost and along the wall. The top ones have nearly washed off")
		"chair":
			if has("home"):
				return
			StoryState.set_flag("sup:box")
			main._page_panel.open(TAG)
		"table":
			_sit_down()


func _put_down() -> void:
	_busy = true
	_bowl.visible = true
	_steam.emitting = true
	_lamp.visible = false
	Sound.at("place", step_at(), -8.0)
	said.emit("“Leave it,” says the door. “On the left.”")
	await get_tree().create_timer(2.6).timeout
	Sound.at("shop_bell", step_at() + Vector3(0, 2, 0), -14.0)
	_bowl.visible = false
	_clean.visible = true
	build.touched = Time.get_ticks_msec()
	said.emit("The door opens about a hand's width. A clean bowl comes out, and the full one goes in")
	StoryState.set_flag("sup:step")
	_busy = false


func _sit_down() -> void:
	var h := Town.hour()
	_busy = true
	main._veil(Town.minutes if h >= LIT and h < TILL else WhileAway.next(Town.minutes, LIT), 0.9, false, _begin)
	get_tree().create_timer(1.35).timeout.connect(_seat_them)


func _npc(id: String) -> Node3D:
	return get_tree().get_nodes_in_group("npc").filter(func(n: Node3D) -> bool: return n.id == id)[0]


## In the dark: everybody to their places, and Sorrel still outside.
func _seat_them() -> void:
	sitting = true
	_refresh()
	_day = Town.day()
	_laid.visible = true
	var cast: Array[Node3D] = []
	for id: String in WHO:
		var npc := _npc(id)
		cast.append(npc)
		npc.visible = true
		npc.unpose()
	talks._cast = cast
	var d: Array = Town.door("inn")
	var out: Vector3 = d[1]
	var at: Vector3 = d[0] + out * 3.4 + out.cross(Vector3.UP) * 0.5
	at.y = Island.height(at.x, at.z)
	_npc("sorrel").pose(at, -out)
	var mine := place(3)
	player.set_flying(false)
	player.rest("sit", mine[0], atan2(-mine[1].x, -mine[1].z), mine[0] + Vector3(0, Town.HIPS - 0.06, 0))


func _begin() -> void:
	main._scene.ended.connect(_after, CONNECT_ONE_SHOT)
	main._play_scene("supper")


func _in(right: float, back: float, up: float) -> Vector3:
	return Town._in_shop("inn", right, back) + Vector3(0, up, 0)


## A face across the table: `eye` is where it is seen from.
func _face(id: String, eye: Vector3, seconds: float, text: String, act := Callable()) -> Dictionary:
	var p: Vector3 = PLACES[SEATS[id]]
	var head := _in(p.x, p.y, 1.20 if id != "sorrel" else 1.14)
	var shot := {"from": eye, "to": eye.lerp(head, 0.14), "look": head - Vector3(0, 0.05, 0), "time": seconds, "fov": 34.0, "text": text}
	if act.is_valid():
		shot.at = 0.5
		shot.act = act
	return shot


func _feel(id: String, mood: String, gesture := "") -> void:
	var npc := _npc(id)
	npc._mood = mood
	npc._bearing.held = gesture


func shots() -> Array:
	var d: Array = Town.door("inn")
	var out: Vector3 = d[1]
	var side := out.cross(Vector3.UP)
	var step: Vector3 = d[0] + out * 3.4 + side * 0.5
	var walk: Vector3 = step_at()
	var chair := Town._in_shop("inn", CHAIR.x, CHAIR.y)
	return [
		{"from": step + out * 3.6 + side * 1.9 + Vector3(0, 1.7, 0), "to": step + out * 2.7 + side * 1.5 + Vector3(0, 1.55, 0), "look": step + Vector3(0, 1.25, 0), "time": 5.6, "fov": 42.0,
			"text": "Sorrel was early. She stood outside with a twist of salt in her pocket, and counted to eleven."},
		{"from": _in(-0.6, -4.5, 1.75), "to": _in(0.0, -4.5, 1.6), "look": _in(1.9, -4.55, 0.85), "time": 5.4, "fov": 50.0,
			"text": "Barnaby laid four places. Then he moved all the spoons, and then he moved them back.", "at": 0.0, "act": func(): _npc("sorrel").unpose()},
		_face("sorrel", _in(1.75, -4.05, 1.32), 4.4, "“It wants salt,” said Sorrel."),
		_face("barnaby", _in(1.75, -5.02, 1.34), 4.6, "“Aye,” said Barnaby. “It always has.”", _feel.bind("barnaby", "glad")),
		_face("fennick", _in(1.35, -5.02, 1.32), 5.2, "Fennick didn't say a word. He'd put one foot out, under the table, to see."),
		{"from": chair + Vector3(1.05, 0.62, 0.62), "to": chair + Vector3(0.82, 0.48, 0.50), "look": chair + Vector3(0, 0.20, 0), "time": 6.2, "fov": 34.0,
			"text": "It was still warm. Somebody had put a new spring in it, eleven times, and not once very well."},
		_face("fennick", _in(1.45, -5.02, 1.30), 4.8, "“You mended it,” said Fennick. “You KEPT it.”", _feel.bind("fennick", "joy", "heart")),
		_face("sorrel", _in(1.65, -4.05, 1.30), 6.2, "“Four thousand and eleven,” said Sorrel, to her spoon. “Bowls. I wrote them down. I thought that it was what I owed you.”"),
		_face("barnaby", _in(1.62, -5.02, 1.32), 6.4, "“It's what I owe YOU,” said Barnaby. “For the year. She saw the apples twice.”", _feel.bind("barnaby", "sad")),
		{"from": _in(-0.9, -3.1, 1.9), "to": _in(-0.5, -3.4, 1.75), "look": _in(1.75, -4.6, 0.95), "time": 5.0, "fov": 46.0,
			"text": "Nobody said anything, for about as long as it takes to pass the salt."},
		{"from": _in(-0.5, -3.4, 1.75), "to": _in(-0.2, -3.6, 1.65), "look": _in(1.75, -4.6, 0.95), "time": 6.4, "fov": 44.0,
			"text": "And then Sorrel told the one about the duck. It's a terrible joke. It was Nell's favourite.", "at": 2.6, "act": func():
				_feel("barnaby", "joy", "giggle")
				_feel("fennick", "joy", "giggle")
				_feel("sorrel", "glad")},
		{"from": walk + Vector3(-3.0, 1.5, 1.6), "to": walk + Vector3(-3.6, 2.1, 1.9), "look": walk + Vector3(0, 0.3, 0), "time": 6.4, "fov": 44.0,
			"text": "It was the first night in eleven years that there wasn't a bowl on the apothecary step."},
	]


func _after() -> void:
	StoryState.set_flag("sup:home")
	talks._cast = []
	for id: String in WHO:
		_feel(id, "glad")
		_npc(id).unpose()
	sitting = false
	player.stand_up()
	player.global_position = _in(-0.35, -3.0, 0.1)
	var look := _in(1.65, -4.55, 0.0) - player.global_position
	player._yaw.rotation.y = atan2(-look.x, -look.z)
	_busy = false
	_refresh()


# ---- what there is to see ----

func _ready() -> void:
	var at := step_at()
	_bowl = _soup(at, true)
	_clean = _soup(at + Vector3(0, 0, 0.30), false)
	_steam = _hot(_bowl)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffd9a0")
	_lamp.omni_range = 2.6
	_lamp.position = at + Vector3(0, 0.6, 0)
	add_child(_lamp)
	_step = _ear("step", at + Vector3(0, 0.2, 0), Vector3(1.0, 0.7, 1.0))
	_count(at)
	_nells()
	_table = _ear("table", _in(1.6, -4.55, 0.75), Vector3(1.0, 0.7, 2.7))
	_laid = Node3D.new()
	add_child(_laid)
	for p: Vector3 in PLACES:
		var b := _soup(_in(p.x, -4.55 - signf(p.z) * 0.24, 0.79), true, _laid)
		_paint(b)
	_under_benches()
	StoryState.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_look -= delta
	if _lamp.visible:
		_lamp.light_energy = 1.1 + 0.5 * sin(Time.get_ticks_msec() * 0.0022)
	if _look > 0.0:
		return
	_look = 0.5
	_refresh()


func _refresh() -> void:
	var h := Town.hour()
	var due := has("asked") and not has("step")
	var left := not has("asked") and Quests.prereqs_met(ID) and h >= 17.0 and h < 22.0
	var between := has("step") and not has("home") and not sitting
	if not _busy or sitting:
		_bowl.visible = left or (between and h >= 17.5 and h < 21.0)
		_clean.visible = due or (between and not _bowl.visible)
		_steam.emitting = _bowl.visible
		_lamp.visible = due
	_step.collision_layer = 2 if due or left else 0
	_ticks.collision_layer = 2 if between else 0
	_chair.collision_layer = 2 if Quests.prereqs_met(ID) else 0
	_table.collision_layer = 2 if has("ask:sorrel") and has("ask:fennick") and not has("home") else 0
	_laid.visible = sitting or (at_table("barnaby") and h < 20.5)
	_warmers.visible = has("home") and not sitting


func _ear(what: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "sup:" + what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


## Things in a shop are lit by its own lamps (ShopInteriors.LAMPLIT).
func _paint(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.layers = ShopInteriors.LAMPLIT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _soup(at: Vector3, full: bool, under: Node3D = self) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var clay := Color("c9705a")
	n.add_child(Palette.cyl(0.060, 0.050, 0.02, clay.darkened(0.15), Vector3(0, 0.010, 0)))
	n.add_child(Palette.cyl(0.115, 0.060, 0.065, clay, Vector3(0, 0.050, 0), false, 28))
	n.add_child(Palette.cyl(0.120, 0.120, 0.012, Color("f0dcc0"), Vector3(0, 0.086, 0), false, 28))
	n.add_child(Palette.cyl(0.104, 0.104, 0.006, Color("e8a14a") if full else clay.darkened(0.25), Vector3(0, 0.0905, 0), false, 28))
	if full:
		for k in 5:
			var a := k * 2.4
			n.add_child(Palette.cyl(0.010, 0.010, 0.004, Color("5f9a4a"), Vector3(cos(a) * (0.02 + k * 0.014), 0.0945, sin(a) * (0.02 + k * 0.014))))
	under.add_child(n)
	return n


func _hot(on: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 7
	p.lifetime = 1.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.gravity = Vector3(0, 0.05, 0)
	pm.initial_velocity_min = 0.10
	pm.initial_velocity_max = 0.18
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0)])
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	pm.color_ramp = fade
	p.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(0.13, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.gradient = Gradient.new()
	round_.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	mat.albedo_texture = round_
	puff.material = mat
	p.draw_pass_1 = puff
	p.position.y = 0.16
	p.emitting = false
	on.add_child(p)
	return p


## Little pencil marks by the door, in sevens.
func _count(at: Vector3) -> void:
	var d: Array = Town.door("apothecary")
	var out: Vector3 = d[1]
	var side := -out.cross(Vector3.UP)
	var wall: Vector3 = d[0] + side * 1.06 + out * 0.03
	var st := MultiMesh.new()
	st.transform_format = MultiMesh.TRANSFORM_3D
	st.mesh = BoxMesh.new()
	st.mesh.size = Vector3(0.006, 0.050, 0.008)
	st.instance_count = 21 * 7
	for i in st.instance_count:
		var week := i / 7
		var k := i % 7
		var p := wall + side * (0.022 * k + 0.20 * (week % 3)) + Vector3(0, 1.62 - 0.085 * (week / 3), 0)
		var turn := Basis(out, -1.15 if k == 6 else 0.05 * ((i * 37) % 5 - 2))
		if k == 6:
			p -= side * 0.075
			turn = turn.scaled_local(Vector3(1, 2.6, 1))
		st.set_instance_transform(i, Transform3D(turn, p))
	var node := MultiMeshInstance3D.new()
	node.multimesh = st
	node.material_override = Palette.toon(Color("3a3550"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 22.0
	add_child(node)
	_ticks = _ear("ticks", wall + side * 0.28 + Vector3(0, 1.32, 0), Vector3(0.3, 0.9, 0.8))


## The chair at the end of the long table that nobody sits in, and what's under it.
func _nells() -> void:
	var at := Town._in_shop("inn", CHAIR.x, CHAIR.y)
	var toward := (Town._in_shop("inn", 1.65, CHAIR.y) - at).normalized()
	var chair := DecorView.build_item("chair")
	chair.position = at + Vector3(0, 0.03, 0)
	chair.rotation.y = atan2(toward.x, toward.z)
	add_child(chair)
	for k in 6:      # her shawl, over the back
		chair.add_child(Palette.box(Vector3(0.50, 0.052, 0.088 + 0.006 * (k % 2)), Color("7f9a6a") if k % 3 else Color("e9dcc0"), Vector3(0, 0.655 + k * 0.05, -0.21)))
	for k in 9:
		chair.add_child(Palette.box(Vector3(0.012, 0.07, 0.012), Color("e9dcc0"), Vector3(-0.22 + k * 0.055, 0.60, -0.165)))
	_paint(chair)
	var solid := StaticBody3D.new()
	solid.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.5, 0.95, 0.5)
	shape.position = at + Vector3(0, 0.48, 0)
	solid.add_child(shape)
	add_child(solid)
	var box := _warmer()
	box.position = at + Vector3(0, 0.03, 0)
	box.rotation.y = chair.rotation.y + 0.2
	add_child(box)
	_paint(box)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ff9a4a")
	_glow.omni_range = 1.5
	_glow.light_energy = 0.7
	_glow.light_cull_mask = ShopInteriors.LAMPLIT
	_glow.position = at + Vector3(0, 0.30, 0) + toward * 0.30
	add_child(_glow)
	_chair = _ear("chair", at + Vector3(0, 0.45, 0), Vector3(0.7, 1.0, 0.7))


## A copper box with holes in the lid. It ticks, a little, and it's warm.
func _warmer() -> Node3D:
	var n := Node3D.new()
	var copper := Color("c97a4a")
	n.add_child(Palette.box(Vector3(0.30, 0.12, 0.22), copper, Vector3(0, 0.075, 0)))
	n.add_child(Palette.box(Vector3(0.32, 0.022, 0.24), copper.lightened(0.18), Vector3(0, 0.145, 0)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			n.add_child(Palette.box(Vector3(0.03, 0.03, 0.03), copper.darkened(0.3), Vector3(x * 0.13, 0.012, z * 0.09)))
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color(1.35, 0.72, 0.30)
	for k in 5:
		var a := TAU * k / 5.0
		var hole := Palette.cyl(0.018, 0.018, 0.006, Color.WHITE, Vector3(cos(a) * 0.065, 0.158, sin(a) * 0.055))
		hole.material_override = ember
		n.add_child(hole)
	for k in 4:
		var slit := Palette.box(Vector3(0.034, 0.012, 0.006), Color.WHITE, Vector3(-0.09 + k * 0.06, 0.085, 0.111))
		slit.material_override = ember
		n.add_child(slit)
	return n


## Fennick's first order, from the inn: one for every bench round the water.
func _under_benches() -> void:
	_warmers = Node3D.new()
	add_child(_warmers)
	for i in 4:
		var there: Array = Town.place("bench:%d" % i)
		var box := _warmer()
		box.position = Vector3(there[0].x, 0.09, there[0].z) - Vector3(there[1]) * 0.05
		box.rotation.y = atan2(there[1].x, there[1].z)
		_warmers.add_child(box)
