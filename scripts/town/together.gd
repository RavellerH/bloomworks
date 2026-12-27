class_name Together
extends Node3D
## The one thing at each festival that wants everybody: the witch goes round to all of them, with a flame, or a breath,
## or something to drink, and when she has been to the last one it happens all at once. There's no clock on it, and she
## can walk off in the middle. The day before, somebody's getting the square ready and could do with a hand; for some
## days after, it's still being talked about.
## Festival.together keeps when each was last done, and how often.

const MODELS := "res://assets/sites/fest_%s.glb"
const AT := Vector3(0, 0, 8.7)          # where it begins, in front of the south way in
const CLOSE := 1.75
const PLACES := [48.0, 112.0, 135.0, 180.0, 228.0, 250.0, 300.0, 345.0]   # degrees round the plaza, 90 is south
const ROUND := 7.6
const FAR := 34.0
const EVE := [10.0, 17.0]
const EVE_AT := Vector3(0, 0, 9.4)
const TALKED := 4                       # days that it's still talked about

const ALL := {
	"lantern": {
		"hint": "Take a light from the taper, and go round", "again": "The big one has gone up. You can still see it, if you know where",
		"begin": "Go round to everybody. They'll pass it on",
		"last": "That's everybody. ...Nobody's given the word. They're all looking at you",
		"shots": ["Nobody gives a signal. Everybody lets go at the same time.", "", "The big lantern goes last. Everybody in town has helped to mend it over the years."],
		"two": [
			["fennick", "vesper", "Fennick's went sideways, and has come down on Vesper's hat. Vesper has decided not to have noticed."],
			["tobin", "garrick", "Garrick had the smallest one. Tobin made it for him. He held it as if it might wake up."],
		],
		"after": {
			"vesper": "There's candle wax on my hat. I have looked into having it removed. I've decided against it.",
			"fennick": "It landed on his HAT! He stood there with it lit for a quarter of an hour! He said, 'I am aware of it, Fennick'!",
			"isolde": "I've seen it sixty times. This year I had my eyes shut for the first bit. I wanted to hear it.",
			"garrick": "Tobin's lantern. ...I didn't let go of it straight off. Had to be told.",
			"tobin": "The big one's got a bit of my drawing on it now. It's the bit by the bottom. It went ever so high.",
			"nettie": "I found one in my gutter this morning, pet. Still warm. I've put it in the window.",
		},
		"eve": [["nettie", "It's to go up between the two posts, pet. I've measured it with my arms. It's three Netties and a bit."], ["tobin", "I'm holding the end. Somebody has to hold the end. It's quite an important end."]],
	},
	"bloom": {
		"hint": "Breathe on the big bud, and go round", "again": "They'll stay open until morning. They've been looked at properly",
		"begin": "They're all shut, still. Go up to them, one by one. Gently",
		"last": "That was the last of them",
		"shots": ["All the flowers are open, and the whole square smells sweet.", "", "Somebody begins to hum along with the flowers. Soon everybody's humming."],
		"two": [
			["amabel", "juniper", "Amabel has measured how far each one opens. They're all different. The ruler has gone back in the pocket."],
			["orin", "sorrel", "Orin asked Sorrel whether they were good for anything. \"No,\" said Sorrel, and smelled one again."],
		],
		"after": {
			"juniper": "They opened for you as if they'd been waiting to be asked. I plant them, and I water them. I never thought of asking.",
			"amabel": "Nine flowers, nine different angles. I had been going to find out which one was right. I've thrown the page away.",
			"sorrel": "No medicinal value whatsoever. I've got one by my bed. That's got nothing to do with anything.",
			"orin": "I'd always thought that I was a night person because of the stars. It might be the flowers.",
			"lumi": "I've still got the note! I had it for breakfast! It goes with toast!",
			"wren": "Everybody's asking for hats that open. I said, 'They don't open, they're HATS'. And then I went away and thought about it.",
		},
		"eve": [["juniper", "They're asleep, all along there. We're doing it on tiptoe. Mind the one by your foot, she's a light sleeper."], ["wren", "I'm allowed to do the flags! I'm not allowed to do them ALL yellow! We've talked about it!"]],
	},
	"harvest": {
		"hint": "See that everybody has a cup", "again": "Every cup's been drunk, and somebody's washing up, and somebody's drying",
		"begin": "The cups will follow you. Go round, and see that nobody's without",
		"last": "Everybody has one. There's one left over, and it turns out to be yours",
		"shots": ["There used to be a speech, but it was so long that the soup went cold. Now they just raise their cups.", "", "You can taste what everybody put in. And there, at the end, is the part that you added."],
		"two": [
			["marlow", "nettie", "There was a button in Marlow's cup. It was back in Nettie's hand before she could ask, and it had been polished."],
			["sorrel", "barnaby", "Sorrel has finished every drop of it. Barnaby saw. Neither of them is going to mention it."],
		],
		"after": {
			"nettie": "He gave me my button back! He'd POLISHED it! I don't think that he knows what he's like, that one.",
			"marlow": "I could have sold that button. It was a good button. I don't know what came over me. Don't tell anybody.",
			"barnaby": "Somebody I know had two helpings. I'm not saying who. I'm only saying that I've washed the cup, and I was whistling.",
			"sorrel": "It was adequate. I may have said so out loud, in front of people. I'm resting.",
			"bramble": "You went round with those cups and you didn't miss anybody. I was watching. Somebody always gets missed. Not this time.",
			"rowan": "You brought one out to me first, last time, or near enough. I'm by the gate. People forget the gate. ...It was hot, too.",
		},
		"eve": [["barnaby", "Forty cups, and I've counted forty-one. There's always one more than there ought to be. I've stopped arguing with it."], ["marlow", "I'm carrying things. For nothing. If you see anybody that I owe money to, I'm not here."]],
	},
	"stars": {
		"hint": "Take the snuffer, and put the lamps out", "again": "It's quite dark. Nobody's in any hurry to change that",
		"begin": "Go round to the lamps, one by one. They won't mind",
		"last": "That was the last one. ...Wait. Give it a moment",
		"shots": ["With the lamps out it's very dark. Everybody has gone quiet, and some are holding hands.", "", "They've been there the whole time, behind the lamps."],
		"two": [
			["orin", "kito", "Everybody's looking up but Orin. Orin has seen the stars. Orin is looking at everybody looking."],
			["pippa", "tobin", "Pippa has wished for a horse, a boat and a volcano. Tobin wished that they'd be let stay up until the end. They have been."],
		],
		"after": {
			"orin": "I've had that telescope for nineteen years. It had never once occurred to me to point it the other way.",
			"pippa": "I haven't got the volcano yet! It's only been a FEW DAYS! They're probably BUSY!",
			"tobin": "I stayed awake for all of it. I didn't even need the pinching. Pippa needed the pinching.",
			"kito": "I drew the dark. I used up a whole pencil. It's my best one.",
			"thessaly": "I wrote it up by candle, and then I blew the candle out and went back to the window. The ledger can wait. It has always been able to.",
			"elowen": "They're the same ones that I have. I'd thought that mine were further off. It's nice to have been wrong about that.",
		},
		"eve": [["orin", "We'll want it dark. I've been round and asked every window. They all said yes, before I'd got to the end of the question."], ["pippa", "I'm good at ladders! I'm not ALLOWED on ladders! I'm good at standing NEXT to ladders!"]],
	},
}
const EVE_DONE := "It goes up, and one end's a bit lower than the other. It is every year. They'd worry if it weren't"

static var main: Node
static var _hung_on := -1               # the day that the garland was sent up

var _stand: Node3D
var _made := ""
var _marks: Array[Dictionary] = []      # {at, who, thing, lit, dot}
var _going := false
var _over := false
var _two: Array[Node] = []              # whom the picture is of
var _with: OmniLight3D
var _flame: MeshInstance3D
var _behind: Array[Node3D] = []         # cups, on their way
var _up: Array[Dictionary] = []         # what has been let go of: {node, speed, sway}
var _streaks: Array[MeshInstance3D] = []
var _shower := 0.0
var _big: Node3D
var _eve: Node3D
var _garland: Node3D
var _look := 0.0
var _body: StaticBody3D
var _eve_body: StaticBody3D


## Not on the evening that the story has called for: that one has its own.
static func wanted() -> bool:
	return Festival.is_open() and not (StoryState.has_flag("festival_called") and not StoryState.has_flag("chapter_6"))


static func done_today() -> bool:
	return int(Festival.together.get(Festival.kind(), [-1, 0])[0]) == Town.day()


## Which festival is tomorrow, or "".
static func eve() -> String:
	return Festival.kind_on(Town.day() + 1) if Festival.is_day(Town.day() + 1) and StoryState.has_flag("chapter_1") else ""


static func eve_open() -> bool:
	return eve() != "" and Town.hour() >= EVE[0] and Town.hour() < EVE[1]


static func helping(id: String) -> bool:
	return eve_open() and (ALL[eve()].eve as Array).any(func(e: Array) -> bool: return e[0] == id)


static func eve_spot(id: String) -> Array:
	return ["eve:%d" % (0 if ALL[eve()].eve[0][0] == id else 1), "talk"]


static func eve_stand(i: int) -> Array:
	var at: Vector3 = EVE_AT + ([Vector3(-1.6, 0, 1.0), Vector3(1.75, 0, 1.15)] as Array)[i]
	return [Town.PLAZA + at, Vector3([0.6, -0.6][i], 0, -0.8).normalized()]


## What somebody has to say about tomorrow, or about the last one.
static func word(id: String) -> String:
	if helping(id):
		for e: Array in ALL[eve()].eve:
			if e[0] == id:
				return e[1]
	if Festival.is_open():
		return ""
	for kind: String in Festival.together:
		var ago: int = Town.day() - int(Festival.together[kind][0])
		if ago >= 1 and ago <= TALKED:
			return ALL[kind].after.get(id, "")
	return ""


static func hint(what: String) -> String:
	if what == "eve":
		return "E  Send the garland up" if _hung_on != Town.day() else "It'll do very nicely"
	if not Festival.is_open():
		return "%s opens at %d:00" % [Festival.about().name, int(Festival.about().opens)]
	return ALL[Festival.kind()].again if done_today() else "E  " + str(ALL[Festival.kind()].hint)


func _ready() -> void:
	name = "Together"
	position = Town.PLAZA


func _model(what: String, on: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % what) as PackedScene).instantiate(), Transform3D(Basis(), at), 1, true)
	on.add_child(node)
	return node


func _solid(tag: String, size: Vector3, on: Node3D, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("story", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)
	return body


# ---- the evening itself ----

func _set_out(kind: String) -> void:
	_made = kind
	_stand = Node3D.new()
	_stand.position = AT
	add_child(_stand)
	match kind:
		"lantern":
			_model("cradle", _stand)
			_big = _model("great", _stand)
			_body = _solid("fest:start", Vector3(1.7, 2.3, 1.7), _stand, Vector3(0, 1.15, 0))
		"bloom":
			_big = _model("bud", _stand)
			_big.scale = Vector3.ONE * 1.45
			_body = _solid("fest:start", Vector3(0.7, 1.9, 0.7), _stand, Vector3(0, 0.95, 0))
		"harvest":
			_model("rack", _stand)
			_body = _solid("fest:start", Vector3(1.6, 1.0, 0.7), _stand, Vector3(0, 0.5, 0))
		"stars":
			_model("snuffer", _stand)
			_body = _solid("fest:start", Vector3(0.75, 0.95, 0.55), _stand, Vector3(0, 0.47, 0))
	if kind in ["bloom", "stars"]:
		for deg: float in PLACES:
			var a := deg_to_rad(deg)
			var at := Vector3(cos(a), 0, sin(a)) * ROUND
			var thing := Node3D.new()
			thing.position = at
			thing.rotation.y = a * 3.0
			add_child(thing)
			var mark := {"at": at, "who": null, "thing": thing, "lit": false, "dot": null}
			if kind == "bloom":
				mark.shut = _model("bud", thing)
				mark.open = _model("open", thing)
				mark.open.visible = false
			else:
				_model("stake", thing)
				mark.flame = _glow(0.17, Color("ffd08a"), 1.0)
				mark.flame.position = Vector3(0, 1.17, 0)
				thing.add_child(mark.flame)
				var light := OmniLight3D.new()
				light.light_color = Color("ffc67a")
				light.omni_range = 4.5
				light.light_energy = 0.9
				light.position = Vector3(0, 1.3, 0)
				thing.add_child(light)
				mark.light = light
			_marks.append(mark)
	if done_today():
		_finish_marks()


func _clear() -> void:
	_leave_off()
	if _made == "stars":
		main.get_node("FestivalView").dim(false)
	for mark in _marks:
		if mark.thing:
			mark.thing.queue_free()
	_marks.clear()
	for up in _up:
		up.node.queue_free()
	_up.clear()
	if _stand:
		_stand.queue_free()
	_stand = null
	_big = null
	_made = ""
	_over = false


## As it is afterwards, for whoever comes back into the square.
func _finish_marks() -> void:
	_over = true
	for mark in _marks:
		mark.lit = true
		if mark.has("open"):
			mark.shut.visible = false
			mark.open.visible = true
		if mark.has("flame"):
			mark.flame.visible = false
			mark.light.visible = false
	if _made == "lantern" and _big:
		_big.visible = false
	if _made == "bloom" and _big:
		_big.queue_free()
		_big = _model("open", _stand)
		_big.scale = Vector3.ONE * 1.45


static func _glow(size: float, color: Color, strong: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	node.mesh.size = Vector2.ONE * size * 2.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.97, 0.88, strong), Color(color, strong * 0.55), Color(color, 0.0)])
	var disc := GradientTexture2D.new()
	disc.gradient = ramp
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = disc
	mat.disable_fog = true
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func use(what: String) -> void:
	if what == "eve":
		_send_up()
	elif wanted() and not _going and not done_today():
		_begin()


func _begin() -> void:
	var kind := _made
	if kind == "":
		return
	_going = true
	Festival.still = true
	for mark in _marks:
		_point_out(mark)
	_welcome()
	_with = OmniLight3D.new()
	_with.light_color = Color("cfd8ff") if kind == "bloom" else Color("ffc67a")
	_with.omni_range = 5.0
	_with.light_energy = 0.0 if kind == "stars" else 1.0
	add_child(_with)
	_flame = _glow(0.16, _with.light_color, 1.0)
	_flame.visible = kind in ["lantern", "bloom"]
	_with.add_child(_flame)
	_with.global_position = main.player.global_position + Vector3(0.4, 1.5, 0)
	if kind == "bloom":
		_open_big()
	Sound.play({"lantern": "wish", "bloom": "breath", "harvest": "cup", "stars": "tender"}[kind], -6.0)
	main.build.say(ALL[kind].begin)
	main.build._message_timer = 7.0


## Whoever has got here by now is in it, and has a cup if there are cups.
func _welcome() -> void:
	if not _made in ["lantern", "harvest"]:
		return
	for npc in get_tree().get_nodes_in_group("npc"):
		if not npc.visible or npc._posed or npc._in_talk or not str(npc._place).begins_with("fest:") or not npc._route.is_empty() or npc.global_position.distance_to(global_position) > 9.0:
			continue
		var mark := {"at": npc.global_position - global_position, "who": npc, "thing": null, "lit": false, "dot": null}
		npc.smile_for(npc.global_position, (global_position - npc.global_position).slide(Vector3.UP).normalized(), "hold" if _made == "lantern" else "")
		if _made == "lantern":
			_give(mark, "lantern")
		else:
			var cup := _model("mug", self, AT + Vector3(-0.4 + 0.2 * (_behind.size() % 5), 0.95 + 0.02 * _behind.size(), 0))
			_behind.append(cup)
		_marks.append(mark)
		_point_out(mark)


func _point_out(mark: Dictionary) -> void:
	var dot := _glow(0.13, Color("ffd9a0") if _made != "bloom" else Color("cfd8ff"), 0.9)
	dot.position = mark.at + Vector3(0, 2.25 if mark.who else 1.75, 0)
	add_child(dot)
	mark.dot = dot


func _open_big() -> void:
	var was := _big
	_big = _model("open", _stand)
	_open(was, _big, 1.45)


## A bud leans in, and is a flower.
func _open(shut: Node3D, flower: Node3D, size: float) -> void:
	flower.visible = true
	flower.scale = Vector3(0.35, 0.95, 0.35) * size
	flower.rotation.y = -0.9
	var t := create_tween().set_parallel()
	t.tween_property(shut, "scale", Vector3(0.6, 1.0, 0.6) * size, 0.25)
	t.tween_callback(shut.hide).set_delay(0.12)
	t.tween_property(flower, "scale", Vector3.ONE * size, 1.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.12)
	t.tween_property(flower, "rotation:y", 0.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Puts something into somebody's right hand, the right way up whatever the hand does.
func _give(mark: Dictionary, what: String) -> void:
	if mark.thing:
		mark.thing.queue_free()
	var npc: Node3D = mark.who
	var hold := BoneAttachment3D.new()
	hold.bone_name = "RightHand"
	npc._skeleton.add_child(hold)
	var thing := _model(what, hold)
	thing.top_level = true
	thing.set_meta("hold", hold)
	thing.scale = Vector3.ONE * (0.72 if npc.id == "garrick" and what.begins_with("lantern") else 1.0)
	mark.thing = thing
	_hang(mark)


func _hang(mark: Dictionary) -> void:
	var thing: Node3D = mark.thing
	var hold: Node3D = thing.get_meta("hold")
	var npc: Node3D = mark.who
	var forth: Vector3 = (global_position - npc.global_position).slide(Vector3.UP).normalized()
	var size := thing.scale
	var fist: Vector3 = hold.global_position + hold.global_basis.orthonormalized() * Vector3(0, 0.07, 0)
	thing.global_transform = Transform3D(Basis.looking_at(-forth, Vector3.UP), fist + (forth * 0.03 if _made == "harvest" else Vector3(0, -0.01, 0)))
	thing.scale = size
	if _made == "lantern":
		thing.rotate_object_local(Vector3.RIGHT, sin(Time.get_ticks_msec() * 0.0016 + npc.global_position.x) * 0.06)


func _reach(mark: Dictionary, by: Vector3, hers: bool) -> void:
	mark.lit = true
	if mark.dot:
		mark.dot.queue_free()
		mark.dot = null
	var at: Vector3 = global_position + mark.at
	if hers:
		main.player.cast(at + Vector3(0, 1.1, 0), "offer", Color("cfd8ff") if _made == "bloom" else Color("ffc67a"))
	match _made:
		"lantern":
			LightThread.run(self, by, at + Vector3(0, 1.15, 0), Color("ffc67a"), 0.5, 0.25, 0.025)
			await get_tree().create_timer(0.45).timeout
			if not _going or not is_instance_valid(mark.who):
				return
			_give(mark, "lantern_lit")
			var light := _glow(0.42, Color("ffb45a"), 0.55)
			light.position = Vector3(0, -0.29, 0)
			mark.thing.add_child(light)
			mark.who._bearing.start("nod")
			mark.who._bearing.held = "hold"
			Sound.at("lamp", at, -8.0)
			if hers:
				await get_tree().create_timer(0.7).timeout
				var next := _nearest(mark.at, INF)
				if _going and not next.is_empty() and next.who:
					_reach(next, at + Vector3(0, 1.1, 0), false)
		"harvest":
			var cup: Node3D = _behind.pop_front()
			if cup:
				var t := create_tween()
				t.tween_property(cup, "position", mark.at + (-mark.at).normalized() * 0.35 + Vector3(0, 1.15, 0), 0.45).set_trans(Tween.TRANS_SINE)
				await t.finished
				cup.queue_free()
			if not _going or not is_instance_valid(mark.who):
				return
			mark.who.smile_for(mark.who.global_position, (-mark.at).normalized(), "hold")
			_give(mark, "mug")
			Sound.at("cup", at, -7.0)
		"bloom":
			_open(mark.shut, mark.open, 1.0)
			LightThread.run(self, by, at + Vector3(0, 0.95, 0), Color("cfd8ff"), 0.4, 0.2, 0.02)
			Sound.at("note", at, -6.0, 0.0)
		"stars":
			mark.flame.visible = false
			create_tween().tween_property(mark.light, "light_energy", 0.0, 0.5)
			var spark := _glow(0.12, Color("ffe6b0"), 1.0)
			add_child(spark)
			spark.position = mark.at + Vector3(0, 1.2, 0)
			_up.append({"node": spark, "speed": 0.0, "sway": randf() * TAU, "star": true, "most": 1.1})
			Sound.at("breath", at, -8.0)


func _nearest(at: Vector3, most: float) -> Dictionary:
	var best := {}
	for mark in _marks:
		var d := Vector2(mark.at.x - at.x, mark.at.z - at.z).length()
		if not mark.lit and d < most:
			most = d
			best = mark
	return best


func _leave_off() -> void:
	if not _going:
		return
	_going = false
	Festival.still = false
	for mark in _marks:
		if mark.dot:
			mark.dot.queue_free()
			mark.dot = null
		if mark.who:
			if mark.thing and is_instance_valid(mark.thing):
				mark.thing.get_meta("hold").queue_free()
			mark.who.unpose()
			mark.who._bearing.held = ""
	for npc in _two:
		if npc._posed:
			npc.unpose()
			npc._bearing.held = ""
	_two.clear()
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m.who == null)
	for cup in _behind:
		cup.queue_free()
	_behind.clear()
	if _with:
		_with.queue_free()
		_with = null


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_see_to()
		if _going and not _over:
			_welcome()
	var t := Time.get_ticks_msec() * 0.001
	for up in _up:
		up.speed = minf(up.speed + delta * 0.5, up.most)
		up.node.position += Vector3(sin(t * 0.7 + up.sway) * 0.22, up.speed, cos(t * 0.6 + up.sway) * 0.22 - (0.10 if up.node.position.y > 6.0 else 0.0)) * delta
	_up = _up.filter(func(u: Dictionary) -> bool:
		if u.node.position.y > 46.0:
			u.node.queue_free()
			return false
		return true)
	if _shower > 0.0:
		_rain_stars(delta, t)
	if not _going:
		return
	for mark in _marks:
		if mark.who and mark.thing and is_instance_valid(mark.thing) and mark.thing.has_meta("hold"):
			_hang(mark)
		if mark.dot:
			mark.dot.position.y = (2.25 if mark.who else 1.75) + sin(t * 1.7 + mark.at.x) * 0.05
	if _over:
		return
	var her: Vector3 = main.player.global_position - global_position
	var side: Vector3 = main.player._model.global_basis.x.normalized() if main.player._model else Vector3.RIGHT
	_with.position = _with.position.lerp(her + side * 0.42 + Vector3(0, 1.45 + sin(t * 2.1) * 0.05, 0), 1.0 - exp(-6.0 * delta))
	for k in _behind.size():
		var lead: Vector3 = _with.position if k == 0 else _behind[k - 1].position
		var gap := _behind[k].position - lead
		_behind[k].position = _behind[k].position.lerp(lead + gap.limit_length(0.24 if k else 0.4) + Vector3(0, sin(t * 2.6 - k * 0.7) * 0.012, 0), 1.0 - exp(-9.0 * delta))
		_behind[k].position.y = lerpf(_behind[k].position.y, 1.25 + sin(t * 1.8 - k * 0.6) * 0.07, 1.0 - exp(-4.0 * delta))
	if Vector2(her.x, her.z).length() > FAR or not Festival.is_open():
		main.build.say("They'll wait. It isn't the sort of thing that goes cold")
		var kind := _made
		_clear()
		_set_out(kind)
		return
	if main._scene.playing():
		return
	var near := _nearest(her, CLOSE)
	if not near.is_empty():
		_reach(near, global_position + _with.position, true)
	if _marks.all(func(m: Dictionary) -> bool: return m.lit):
		_over = true
		main.build.say(ALL[_made].last)
		main.build._message_timer = 4.0
		_all_of_it()


# ---- all at once ----

func _all_of_it() -> void:
	var kind := _made
	await get_tree().create_timer(2.4).timeout
	while main._scene.playing() or main.player.controls_locked:
		await get_tree().create_timer(0.3).timeout
	if not _going:
		return
	var times := int(Festival.together.get(kind, [0, 0])[1])
	Festival.together[kind] = [Town.day(), times + 1]
	_with.visible = false
	var c := global_position
	var about: Dictionary = ALL[kind]
	var two: Array = about.two[times % 2]
	if _person(two[0]) == null or _person(two[1]) == null:
		two = about.two[(times + 1) % 2]
	var who := _person(two[0])
	var other := _person(two[1])
	var shots: Array = []
	var act: Callable = {"lantern": _let_go, "bloom": _all_open, "harvest": _drink, "stars": _dark}[kind]
	shots.append({"from": c + Vector3(0.9, 5.4, 14.2), "to": c + Vector3(0.5, 4.7, 12.7), "look": c + Vector3(0, 1.5, 0), "look_to": c + Vector3(0, 2.6, 0), "time": 7.0, "fov": 48.0, "text": about.shots[0], "at": 1.6, "act": act})
	if who and other:
		_pair(who, other)
		var mid := (who.global_position + other.global_position) * 0.5
		var out := (c - mid).slide(Vector3.UP).normalized()
		var high: float = (who.eye_height() + other.eye_height()) * 0.5
		shots.append({"from": mid + out * 2.5 + out.cross(Vector3.UP) * 0.35 + Vector3(0, high + 0.12, 0), "to": mid + out * 2.1 + Vector3(0, high + 0.08, 0), "look": mid + Vector3(0, high - 0.10, 0), "time": 6.5, "fov": 46.0, "text": two[2], "at": 0.1, "act": func():
			_part_for(mid + out * 2.5, mid)
			_sit_on_hat(who, other, two[0] == "fennick")})
	if kind != "harvest":
		shots.append({"from": c + Vector3(-1.0, 1.5, 12.0), "to": c + Vector3(-0.8, 1.5, 11.4), "look": c + Vector3(-1.0, 4.0, 0), "look_to": c + Vector3(0, 13.0, -4.0), "time": 7.0, "fov": 58.0, "text": about.shots[1], "at": 0.0, "act": func():
			_part_for()
			_big_one()})
	shots.append({"from": c + Vector3(9.0, 9.0, 19.0), "to": c + Vector3(11.0, 13.0, 23.0), "look": c + Vector3(0, 3.0, 0), "look_to": c + Vector3(0, 7.0, -4.0), "time": 8.0, "fov": 50.0, "text": about.shots[2]})
	main._scene.score = "cine_wonder" if kind in ["lantern", "stars"] else "cine_tender"
	main._scene.kept = Festivals.ALL[kind].name
	main._scene.keep_at = shots.size() - 1
	main._scene.play(shots)
	while main._scene.playing():
		await get_tree().process_frame
	_leave_off()
	_finish_marks()


func _person(id: String) -> Node3D:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.id == id and npc.visible and npc.global_position.distance_to(global_position) < 9.0:
			return npc
	return null


## The two of them side by side, in the place of the first, a little in from the ring so that nobody's in front.
## A flower or a stake that stands between the camera and two people isn't there for as long as that lasts.
func _part_for(eye := Vector3.INF, at := Vector3.INF) -> void:
	for thing: Node3D in _marks.map(func(mark: Dictionary) -> Node3D: return mark.thing) + [_stand]:
		if is_instance_valid(thing):
			var p := thing.global_position
			thing.visible = eye == Vector3.INF or Geometry3D.get_closest_point_to_segment(p, eye * Vector3(1, 0, 1) + Vector3(0, p.y, 0), at * Vector3(1, 0, 1) + Vector3(0, p.y, 0)).distance_to(p) > 1.4


func _pair(who: Node3D, other: Node3D) -> void:
	var out := (who.global_position - global_position).slide(Vector3.UP).normalized()
	var side := out.cross(Vector3.UP)
	var base := global_position + out * (7.5 if _made == "bloom" else 5.5)      # outside the big flowers round the fountain
	_two = [who, other]
	for e: Array in [[who, -0.36], [other, 0.36]]:
		var at: Vector3 = base + side * e[1]
		at.y = who.global_position.y
		e[0].smile_for(at, (-out + side * -e[1] * 0.5).normalized(), "hold" if _made == "harvest" else "")
		for mark in _marks:
			if mark.who == e[0]:
				mark.at = at - global_position


func _let_go() -> void:
	Sound.play("wish", -4.0)
	for mark in _marks:
		if mark.who == null or not is_instance_valid(mark.thing):
			continue
		mark.who._bearing.held = "raise"
	await get_tree().create_timer(1.3).timeout
	for mark in _marks:
		if mark.who == null or not is_instance_valid(mark.thing):
			continue
		var thing: Node3D = mark.thing
		var hold: Node = thing.get_meta("hold")
		var where := thing.global_transform
		hold.remove_child(thing)
		add_child(thing)
		thing.top_level = false
		thing.global_transform = where
		thing.remove_meta("hold")
		hold.queue_free()
		mark.thing = null
		_up.append({"node": thing, "speed": 0.15, "sway": randf() * TAU, "most": randf_range(0.9, 1.5), "whose": mark.who.id})
	Sound.play("swell", -8.0)
	await get_tree().create_timer(2.0).timeout
	for mark in _marks:
		if mark.who:
			mark.who._bearing.held = ""


## Fennick's comes down again, where it oughtn't to.
func _sit_on_hat(who: Node3D, other: Node3D, really: bool) -> void:
	if not really:
		return
	for up in _up:
		if up.get("whose", "") == who.id:
			_up.erase(up)
			var node: Node3D = up.node
			remove_child(node)
			var hold := BoneAttachment3D.new()
			hold.bone_name = "Head"
			other._skeleton.add_child(hold)
			hold.add_child(node)
			var top: float = other.eye_height() + 0.86
			node.global_position = other.global_position + Vector3(0.05, top + 0.5, 0)
			node.global_rotation = Vector3(0.10, 0.4, 0.16)
			create_tween().tween_property(node, "global_position:y", other.global_position.y + top, 1.4).set_trans(Tween.TRANS_SINE)
			main._scene.ended.connect(hold.queue_free, CONNECT_ONE_SHOT)
			return


func _all_open() -> void:
	Sound.play("memory", -5.0)
	for mark in _marks:
		LightThread.run(self, global_position + mark.at + Vector3(0, 1.0, 0), global_position + Vector3(0, 5.4, 0), Color("cfd8ff"), 1.4, 1.6, 0.04)
	add_child(_float_up())
	for npc in get_tree().get_nodes_in_group("npc"):
		if str(npc._place).begins_with("fest:") and npc.visible and npc.global_position.distance_to(global_position) < 9.0:
			npc.react("♪")


func _float_up() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 9.0
	p.one_shot = true
	p.explosiveness = 0.35
	p.position.y = 0.9
	p.visibility_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, 22, 32))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	how.emission_ring_axis = Vector3.UP
	how.emission_ring_radius = 8.2
	how.emission_ring_inner_radius = 4.0
	how.emission_ring_height = 0.6
	how.direction = Vector3.UP
	how.spread = 18.0
	how.initial_velocity_min = 0.7
	how.initial_velocity_max = 1.6
	how.gravity = Vector3(0, 0.04, 0)
	how.turbulence_enabled = true
	how.turbulence_noise_strength = 0.5
	how.scale_min = 0.5
	how.scale_max = 1.3
	p.process_material = how
	var dot := _glow(0.07, Color("dfe6ff"), 0.95)
	var leaf: QuadMesh = dot.mesh
	leaf.material = dot.material_override
	(leaf.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dot.free()
	p.draw_pass_1 = leaf
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	return p


func _drink() -> void:
	Sound.play("cheer", -7.0)
	for mark in _marks:
		if mark.who:
			mark.who._bearing.held = "raise"
	await get_tree().create_timer(3.4).timeout
	Sound.play("cup", -5.0)
	for mark in _marks:
		if mark.who:
			mark.who._bearing.held = "hold"


func _dark() -> void:
	Sound.play("breath", -4.0)
	_shower = 21.0
	main.get_node("FestivalView").dim(true)
	for up in _up:
		if up.has("star"):
			up.most = 5.0


## For the one shot that looks up.
func _big_one() -> void:
	if _made != "lantern" or _big == null:
		return
	var where := _big.global_position
	_big.queue_free()
	_big = null
	var lit := _model("great_lit", self)
	lit.global_position = where
	var light := _glow(1.9, Color("ffb45a"), 0.5)
	light.position.y = 1.4
	lit.add_child(light)
	_up.append({"node": lit, "speed": 0.4, "sway": 0.0, "most": 1.5})
	Sound.play("great_bell", -14.0)


func _rain_stars(delta: float, t: float) -> void:
	_shower -= delta
	if _streaks.is_empty():
		for i in 34:
			var streak := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(15.0, 0.42)
			streak.mesh = quad
			var ramp := Gradient.new()
			ramp.colors = PackedColorArray([Color(0.75, 0.82, 1.0, 0.0), Color(1.0, 0.97, 0.86, 1.0)])
			var line := GradientTexture2D.new()
			line.gradient = ramp
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.disable_fog = true
			mat.albedo_texture = line
			streak.material_override = mat
			streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(streak)
			_streaks.append(streak)
	for i in _streaks.size():
		var span := 1.9 + fposmod(i * 0.37, 1.6)
		var p := fposmod(t + i * 0.61, span) / 1.25
		var h := float(hash(Vector2i(i, int((t + i * 0.61) / span))) % 1000) / 1000.0
		_streaks[i].visible = _shower > 0.0 and p < 1.0
		if _streaks[i].visible:
			var way := Vector3(0.86, -0.42, 0.0).normalized()
			_streaks[i].position = Vector3(-58.0 + 96.0 * h, 34.0 + 30.0 * fposmod(h * 7.3, 1.0), -52.0 - 22.0 * fposmod(h * 3.1, 1.0)) + way * p * 34.0
			_streaks[i].rotation.z = way.signed_angle_to(Vector3.RIGHT, Vector3.FORWARD)
			_streaks[i].scale = Vector3(maxf(sin(p * PI), 0.02), 1, 1)


# ---- and the day before ----

func _see_to() -> void:
	var want := Festival.kind() if Festival.hanging() and free_day() else ""
	if want != _made:
		_clear()
		if want != "":
			_set_out(want)
	if _body and is_instance_valid(_body):
		_body.collision_layer = 3 if _made != "" else 0
	var getting_ready := eve() != "" and Town.hour() >= 8.0 or (_hung_on == Town.day() - 1 and Town.hour() < Festival.HANGS)
	if getting_ready and _eve == null:
		_eve = Node3D.new()
		_eve.position = EVE_AT
		add_child(_eve)
		_model("eve", _eve, Vector3(0.1, 0, 0.35))
		for x: float in [-3.0, 3.0]:
			_model("post", _eve, Vector3(x, 0, 0))
		_garland = _model("garland", _eve, Vector3(0, 3.06 if _hung_on >= Town.day() - 1 else 0.72, 0))
		_garland.rotation.z = -0.025
		_eve_body = _solid("fest:eve", Vector3(5.6, 1.7, 0.9), _eve, Vector3(0, 0.85, 0))
		_eve_body.collision_layer = 2
	elif _eve and not getting_ready:
		_eve.queue_free()
		_eve = null


static func free_day() -> bool:
	return not (StoryState.has_flag("festival_called") and not StoryState.has_flag("chapter_6"))


func _send_up() -> void:
	if _garland == null or _hung_on == Town.day() or eve() == "":
		return
	_hung_on = Town.day()
	var c := _eve.global_position
	main.player.cast(c + Vector3(0, 2.4, 0), "offer", Color("ffd08a"))
	for x: float in [-3.0, 3.0]:
		LightThread.run(self, main.player.global_position + Vector3(0, 1.3, 0), c + Vector3(x, 3.0, 0), Color("ffd08a"), 0.8, 0.5, 0.03)
	create_tween().tween_property(_garland, "position:y", 3.06, 1.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.5)
	Sound.at("spell", c, -7.0)
	Sound.at("cloth", c, -2.0)
	main.build.say(EVE_DONE)
	main.build._message_timer = 6.0
	for e: Array in ALL[eve()].eve:
		var npc := _person(e[0])
		if npc:
			Town.warm(e[0], 2)
			npc._bearing.start("clap")
