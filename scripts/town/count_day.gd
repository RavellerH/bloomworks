class_name CountDay
extends Node3D
## Twice a year, in the middle and at the end, Moonwell puts a long table out in the square and counts what it has.
## Everybody lays down the thing that they do for the others, and Isolde reads out what goes to the kingdom and what
## for. It is paid from the town's own chest: nothing is ever asked of the witch, there's nothing to be late for, and
## if she doesn't come it is counted without her. She may put something of hers on the table, if she'd like to.
## StoryState flags: "count:seen:<n>", "count:gave:<n>", with n the number of the count.

const HALF := 10             # days from one to the next but one is a year of four seasons (Festival.EVERY each)
const MIDDLE := 14
const END := 20
const OUT := [8.0, 16.0]     # when the table is there
const HOURS := [10.0, 14.0]  # and when everybody is
const AT := Vector3(-0.3, 0, 8.9)               # from the middle of the plaza
const MODELS := "res://assets/sites/count_%s.glb"
const LAMPS := [Vector3(-3.6, 0, -32.0), Vector3(3.6, 0, -24.0)]
const ROWS := [
	["thessaly", "odile", "amabel", "rowan", "isolde", "vesper", "garrick", "bramble", "orin", "elowen"],
	["marlow", "juniper", "pim", "sorrel", "fennick", "barnaby", "nettie", "wren", "moira", "zahra", "kito", "lumi"],
]
const ENDS := {"pippa": Vector3(-4.0, 0, -0.35), "tobin": Vector3(-4.1, 0, 0.45)}

const SAYS := {
	"pim": "Buns! They go first, so I put them where the children can't reach. The children have a system. I've stopped looking into it.",
	"odile": "One coat. It's a warm one. There isn't a name on it, and I'd be obliged if you hadn't seen it.",
	"marlow": "My best scales. With nobody's thumb on them. Take a good look, it's only twice a year.",
	"vesper": "I've counted the winter stores three times. It's the same every time. I do it for how it feels when it's the same.",
	"wren": "I haven't got anything on the table! I've got it ON! Everybody at the end of the row has a hat that they didn't have yesterday!",
	"juniper": "That's seed for two bad years. We've never had two bad years. That isn't why, is it? It's so that nobody has to lie there wondering.",
	"isolde": "I only read it out, dear. In an ordinary voice. The minute that a town has to be told in a grand voice what it's paying for, something's gone wrong.",
	"barnaby": "It's the key to number seven. I never let number seven. It's for whoever comes in at two in the morning and hasn't got the words for it.",
	"sorrel": "I taste the well every Thursday. You'd know if I'd stopped. No, that's just it. You wouldn't.",
	"fennick": "That's a spare! For the pump! There's a whole other pump! I've never told anybody! ...I've just told you! Don't tell anybody!",
	"thessaly": "That's the first agreement, the one with the crown. I bring it in case somebody has forgotten what they promised us. They generally have. I'm very polite about it.",
	"orin": "I've written down the weather for the winter. It'll be wrong. But it'll be wrong a day early, and one can get the washing in.",
	"nettie": "Odd mittens, pet. I look out in the morning and I count the chimneys. If there's one not smoking I go round with a mitten and say, 'Is this yours?'",
	"zahra": "We mark the good road for whoever comes after. We don't sign it. This town doesn't sign things either. It's why we stop here.",
	"kito": "They let me put a map on! I've marked where all of you live. It's just a dot. It's a really good dot.",
	"lumi": "I haven't brought a thing. Isolde said, 'You've brought the tune, dear.' I didn't know that that counted!",
	"moira": "I used to stand just there. I thought that I was the only one holding anything up. Look at that table! What a goose I was.",
	"amabel": "I knock on every beam in the town once a month. With that. If it says 'tock' I go home. I'm fond of 'tock'.",
	"bramble": "First loaf out goes to whoever has been up all night. There's always somebody. I don't ask who. I leave it on the step.",
	"garrick": "Hinge. ...Doors ought to shut. That's all.",
	"rowan": "That's the spare for the gate. I write down who's out, and I don't go to bed until I've rubbed them all off again.",
	"elowen": "I light the fire on the days when I can see somebody climbing. They never know that it was for them. They think that I'm just a person who has a fire.",
	"pippa": "The boat's from both of us! We know EVERYWHERE! If you got lost we'd find you in about a MINUTE!",
	"tobin": "We put a boat. Pippa said it should be bigger. I think that it's all right small.",
}
const PENNY := [
	"Mr Penny, from the capital: Good morning. One witch. I'll put you under 'light, heat and sundries'. I do hope that that's all right.",
	"Mr Penny: I came on foot. It's only three days. They did offer me a broom. I'm sure that they're very safe.",
	"Mr Penny: Mr Barnaby has given me the empty room. I asked what I owed for it, and he laughed until he had to sit down.",
	"Mr Penny: I count eight towns. The others tell me what they've got. This one shows me what it's for. I haven't a column for that.",
	"Mr Penny: Nobody here has asked me what they get for it. I've got it all written out, too. I practised.",
]
const LEDGER := [
	["The Middle of the Year", "To the crown, out of the chest, as agreed: for the roads and the lighthouse. For the road wardens. For the doctor who goes round. For the school. For the barn that belongs to whichever town has had a bad year.\n\nPut down on the table, by hand: bread. Seed, for two years. A coat. A hinge. The well, tasted. The beams, knocked on. A room, kept.%s\n\nAnd at the foot of the page, in very old ink that somebody has gone over again this morning:\n\nFor whoever is cold.\n\nThere's no name beside it. It's there on the page before, and on the page before that."],
	["The End of the Year", "To the crown, out of the chest, as agreed.\n\nCome back since the summer: two lamps for the south road, with the flower on them. The doctor, for one whole day. He looked at Garrick's shoulder, and Garrick let him. A letter, very kind and rather late.\n\nPut down on the table, by hand: the same as ever.\n\nIt's the same as ever that takes the doing.%s\n\nAnd at the foot of the page:\n\nFor whoever is cold.\n\nI've been all the way back to the beginning of the book now. It's the first thing in it."],
]

var main: Node
var _table: Node3D
var _lots: Array[Node3D] = []
var _gift: Node3D
var _bodies: Array[StaticBody3D] = []
var _penny: Node3D
var _lamps: Array[Node3D] = []
var _glow: Array[OmniLight3D] = []
var _was := [false, false]
var _look := 0.0
var _said := 0
var _blocked := false


static func which(day: int) -> String:
	if day >= MIDDLE and (day - MIDDLE) % (HALF * 2) == 0:
		return "middle"
	if day >= END and (day - END) % (HALF * 2) == 0:
		return "end"
	return ""


## Which count it is today, from 0, or how many there have been.
static func number(day: int) -> int:
	var n := 0
	for d in range(MIDDLE, day):
		if which(d) != "":
			n += 1
	return n


static func today() -> bool:
	return which(Town.day()) != "" and StoryState.has_flag("chapter_1")


static func out() -> bool:
	return today() and Town.hour() >= OUT[0] and Town.hour() < OUT[1]


static func is_open() -> bool:
	return today() and Town.hour() >= HOURS[0] and Town.hour() < HOURS[1]


static func seen(n: int) -> bool:
	return StoryState.has_flag("count:seen:%d" % n)


static func now() -> int:
	return number(Town.day())


## Where somebody stands: behind the table, in two rows, or at the end of it if they couldn't see over anybody.
static func spot(id: String) -> Array:
	return ["count:" + id, "talk" if id == "isolde" else "idle"]


static func stand(id: String) -> Array:
	if ENDS.has(id):
		return [Town.PLAZA + AT + ENDS[id], Vector3.RIGHT]
	for r in ROWS.size():
		var i: int = ROWS[r].find(id)
		if i >= 0:
			var wide: float = [0.72, 0.62][r]
			return [Town.PLAZA + AT + Vector3((i - (ROWS[r].size() - 1) * 0.5) * wide, 0, -1.05 - 0.80 * r), Vector3(0, 0, 1)]
	return [Town.PLAZA + AT + Vector3(0, 0, -3), Vector3(0, 0, 1)]


static func hint(what: String) -> String:
	var n := now()
	match what:
		"book":
			return "The ledger. They'll begin at ten" if not is_open() and not seen(n) else "E  Count with them" if not seen(n) else "E  Look in the ledger"
		"give":
			if StoryState.has_flag("count:gave:%d" % n):
				return "Yours is just there, beside the boat"
			return "E  Put a Moon Potion down with the rest" if int(Factory.totals.get("moon_potion", 0)) > 0 else "There's a bit of room left. Nobody's waiting for it to be filled"
	return "E  Talk to the man from the capital"


func _ready() -> void:
	name = "CountDay"
	position = Town.PLAZA + AT
	for k in LAMPS.size():
		var lamp := _model("lamp", Transform3D(Basis(Vector3.UP, 0.0 if LAMPS[k].x < 0.0 else PI), Town._with_surface(LAMPS[k]) - position), self)
		var light := OmniLight3D.new()
		light.light_color = Color("ffd08a")
		light.omni_range = 9.0
		light.position = Vector3(0.34, 2.1, 0)
		lamp.add_child(light)
		_lamps.append(lamp)
		_glow.append(light)
	_dress()


func _model(what: String, at: Transform3D, on: Node3D) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % what) as PackedScene).instantiate(), at, 1, true)
	on.add_child(node)
	return node


## The table and what goes with it, made the first time that it's wanted.
func _lay() -> void:
	_table = Node3D.new()
	add_child(_table)
	_model("table", Transform3D(), _table)
	for lot: String in ["things_a", "things_b", "things_c"]:
		_lots.append(_model(lot, Transform3D(), _table))
	_gift = Node3D.new()
	var bottle := MeshInstance3D.new()
	bottle.mesh = load("res://scripts/factory/cargo_mesh.gd").for_item("moon_potion", Factory.ITEMS.moon_potion.color)
	_gift.add_child(bottle)
	_gift.position = Vector3(3.02, 0.80, 0.14)
	_table.add_child(_gift)
	_solid("", Vector3(7.0, 0.85, 1.1), Vector3(0, 0.42, 0), 1)
	_solid("count:book", Vector3(1.5, 1.2, 1.2), Vector3(0, 0.6, 0.05), 2)
	_solid("count:give", Vector3(1.7, 1.2, 1.2), Vector3(2.6, 0.6, 0.05), 2)
	_solid("count:penny", Vector3(0.7, 1.8, 0.7), Vector3(3.95, 0.9, -0.45), 3)
	_penny = Baked.person("Folk_D", "Bag")
	_penny.position = Vector3(3.95, 0, -0.45)
	_penny.rotation.y = -PI / 2.0 + 0.85
	for mi: MeshInstance3D in _penny.find_children("*", "MeshInstance3D", true, false):      # his travelling things: a good dark coat, a bit dusty
		for s in mi.mesh.get_surface_count():
			var plain := mi.mesh.surface_get_material(s) as ShaderMaterial
			if plain == null:
				continue
			for part: Array in [["Wear_main", Color("4c5578")], ["Wear_trim", Color("6d5f58")], ["Shoes", Color("4e3a30")]]:
				if part[0] in plain.resource_name:
					mi.set_surface_override_material(s, load("res://scripts/town/townsfolk.gd")._dyed(plain, part[1]))
	_table.add_child(_penny)
	var anim: AnimationPlayer = _penny.get_node("AnimationPlayer")
	anim.add_animation_library(&"ual", Gait.of("Folk_D", _penny.get_node("GeneralSkeleton"), true))
	anim.play(&"ual/Idle")


func _solid(tag: String, size: Vector3, at: Vector3, on: int) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("on", on)
	if tag != "":
		body.set_meta("story", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	_table.add_child(body)
	_bodies.append(body)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	_dress()
	var is_now := [today(), is_open()]
	if main and main.playing and is_now != _was:
		if is_now[1] and not _was[1]:
			main.build.say("They're counting, in the square. Everybody has brought something")
			Sound.at("hand_bell", global_position, -4.0)
		elif is_now[0] and not _was[0] and Town.hour() < HOURS[0]:
			main.build.say("It's Counting Day. There'll be a long table in the square, from ten. One needn't bring anything")
	_was = is_now


func _dress() -> void:
	var there := out()
	if there and _table == null:
		_lay()
	if Footpaths.felt_out() and there != _blocked:
		_blocked = there
		Footpaths.block(Rect2(position.x - 3.9, position.z - 0.9, 8.2, 1.8), there)
	if _table:
		_table.visible = there
		_table.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED
		for body in _bodies:
			body.collision_layer = body.get_meta("on") if there else 0
		if not main or not main._scene.playing():
			for lot in _lots:
				lot.visible = is_open() or seen(now())
		_gift.visible = StoryState.has_flag("count:gave:%d" % now())
	var lit := seen(0) and Town.day() >= MIDDLE + 3
	var dark := Town.hour() >= 17.5 or Town.hour() < 7.0
	for k in _lamps.size():
		_lamps[k].visible = lit and Factory.column(Factory.world_to_cell(LAMPS[k])).is_empty()
		_glow[k].visible = dark
		_glow[k].light_energy = 1.1


func use(what: String) -> void:
	var n := now()
	match what:
		"book":
			if not seen(n):
				if is_open():
					_scene()
				return
			var page: Array = LEDGER[0 if which(Town.day()) == "middle" else 1]
			var hers := "\n\nOne Moon Potion. (The witch. She says that it's nothing. It isn't nothing.)" if StoryState.has_flag("count:gave:%d" % n) else ""
			main._page_panel.open([page[0], page[1] % hers])
		"give":
			if StoryState.has_flag("count:gave:%d" % n) or int(Factory.totals.get("moon_potion", 0)) < 1:
				return
			Factory.spend({"moon_potion": 1})
			StoryState.set_flag("count:gave:%d" % n)
			_dress()
			Sound.at("cup", _gift.global_position, -4.0)
			main.build.say("You put it down beside the paper boat. Nobody claps. Tobin moves the boat over a little, to make room")
		"penny":
			main.build.say(PENNY[_said % PENNY.size()])
			main.build._message_timer = 7.0
			_said += 1


## Everybody who is on their way is there by the time that anybody looks.
func _gather() -> void:
	var here: Array[Node] = []
	for npc in get_tree().get_nodes_in_group("npc"):
		if String(Town.scheduled(npc.id)[0]) == "count:" + npc.id:
			var at := stand(npc.id)
			npc.pose(at[0], at[1], &"ual/Idle_Talking" if npc.id == "isolde" else &"")
			here.append(npc)
	while main._scene.playing():
		await get_tree().process_frame
	for npc in here:
		npc.unpose()


func _scene() -> void:
	var n := now()
	StoryState.set_flag("count:seen:%d" % n)
	var show := func(k: int):
		_lots[k].visible = true
		Sound.at("place", _lots[k].global_position + Vector3(k * 2.4 - 2.4, 0.8, 0), -6.0)
	for lot in _lots:
		lot.visible = n > 0
	var c := global_position
	main._scene.score = "cine_tender"
	main._scene.kept = "Counting Day"
	if n > 0:
		main._scene.keep_at = 0
		main._scene.play([
			{"from": c + Vector3(-1.9, 3.1, 6.4), "to": c + Vector3(-0.9, 2.4, 5.0), "look": c + Vector3(0, 1.1, -0.6), "time": 6.0, "fov": 46.0,
				"text": "The table's out again. Nobody has had to be told where to stand."},
			{"from": c + Vector3(-1.4, 1.75, 2.3), "to": c + Vector3(0.6, 1.70, 2.1), "look": c + Vector3(-1.0, 0.85, 0), "look_to": c + Vector3(0.9, 0.85, 0), "time": 6.5, "fov": 40.0,
				"text": "The same loaf, the same hinge, the same key. It's a different paper boat."},
			{"from": c + Vector3(0.3, 1.7, 1.7), "to": c + Vector3(0.0, 1.65, 1.35), "look": c + Vector3(0, 0.86, 0.15), "time": 6.0, "fov": 34.0,
				"text": "And there it is, at the foot of the page. Somebody's been over it again, so that it won't fade."},
		])
		_gather()
		return
	main._scene.keep_at = 7
	main._scene.play([
		{"from": c + Vector3(1.9, 3.3, 6.6), "to": c + Vector3(0.9, 2.5, 5.0), "look": c + Vector3(0, 1.0, -0.6), "time": 6.0, "fov": 46.0,
			"text": "Twice a year, Moonwell puts a table out in the square, and everybody comes to it with one thing."},
		{"from": c + Vector3(-3.4, 1.75, 2.0), "to": c + Vector3(-1.9, 1.65, 1.9), "look": c + Vector3(-2.9, 0.85, 0), "look_to": c + Vector3(-1.6, 0.85, 0), "time": 6.5, "fov": 40.0,
			"text": "Bread, for whoever has been up all night. Seed, for two bad years. Mittens, none of them a pair.", "at": 0.3, "act": show.bind(0)},
		{"from": c + Vector3(0.4, 1.70, 1.9), "to": c + Vector3(1.6, 1.65, 1.8), "look": c + Vector3(0.6, 0.85, 0), "look_to": c + Vector3(1.6, 0.85, 0), "time": 7.0, "fov": 40.0,
			"text": "A mallet that has knocked on every beam in the town. A key, to a room that's always empty, for whoever comes late.", "at": 0.3, "act": show.bind(1)},
		{"from": c + Vector3(2.5, 1.70, 1.9), "to": c + Vector3(3.1, 1.60, 1.6), "look": c + Vector3(2.4, 0.85, 0), "look_to": c + Vector3(3.1, 0.88, 0.1), "time": 7.0, "fov": 40.0,
			"text": "A coat with no name in it. The weather, a day early. A boat, from two people who had thought about it a good deal.", "at": 0.3, "act": show.bind(2)},
		{"from": c + Vector3(-0.9, 1.65, 1.5), "to": c + Vector3(-0.6, 1.62, 1.1), "look": Vector3(CountDay.stand("isolde")[0]) + Vector3(0, 1.42, 0), "time": 6.5, "fov": 34.0,
			"text": "Isolde reads out what goes to the kingdom, and what it's for. She uses the voice that she uses for soup."},
		{"from": c + Vector3(2.5, 1.75, 1.2), "to": c + Vector3(2.75, 1.68, 0.95), "look": c + Vector3(3.95, 1.45, -0.45), "time": 7.5, "fov": 36.0,
			"text": "The man from the capital writes it down, and stops, and looks along the table, and doesn't seem to have a column for it."},
		{"from": c + Vector3(0.3, 1.70, 1.7), "to": c + Vector3(0.0, 1.62, 1.3), "look": c + Vector3(0, 0.86, 0.15), "time": 6.0, "fov": 34.0,
			"text": "At the foot of the page there's one line without a name. It's there every year. Nobody asks."},
		{"from": c + Vector3(0, 2.0, 4.0), "to": c + Vector3(0, 3.0, 6.4), "look": c + Vector3(0, 1.1, -1.0), "time": 7.0, "fov": 48.0,
			"text": "Nobody had ever told you what holds the town up. They'd only put it on a table, and let you look."},
	])
	_gather()
