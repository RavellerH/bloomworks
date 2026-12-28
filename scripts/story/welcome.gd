class_name Welcome
extends Node
## Her first day in Moonwell: Pim is waiting at the gate of her plot with something warm, there is a small
## house there with a bed aired, a parcel on it from Odile, and a town to say good morning to. The machines
## come after. The guide shows the way; none of it has to be done, and a new game is the only place it happens.

const STEPS := ["hello", "home", "dress", "town"]
const WORDS := {
	"hello": "Somebody is waiting for you at the gate, with a basket",
	"home": "Go in. The door is open, and it's yours",
	"dress": "There's a parcel on the bed",
	"town": "Moonwell would like to meet you. Say hello to three people  (%d of 3)",
	"asleep": "Moonwell has gone to bed. Yours is made, if you want it",
}
const FIRST := ["odile", "barnaby", "vesper"]   # whom she is shown the way to; anybody counts
const GIFT := "look:18"
const PIM := [
	"You're HERE! You're really here! I promised myself I wouldn't shout. I'm Pim! I bake things. Oh, these are for you! They're still warm.",
	"And that's your house! It's a little small, I know. We all helped fix it up. Everyone did a bit of the wall. You can tell which part was Fennick's. He isn't very good with straight lines.",
	"This is where your gran's workshop stood, you know. Moira's! The roof fell in, so we built your house on the same stones. We saved her workbench. Nobody could open the drawer. She was our witch, the first one in ages! Then one night, she just went away. Eleven whole years! And now there's you!",
	"See that little gap over the mountain? That's where our star used to be. It went dark on the very same night Moira left. Everything's felt a little greyer since then. Quite a few people moved away, too. Nobody likes talking about it, though. They'll probably just be extra, extra nice to you instead.",
	"Oh! Barnaby aired the bed for you. Odile left a parcel on it, too. She says it isn't a present, it's an opinion. I don't really know what that means, but it sounds like Odile.",
	"You don't have to do anything today{, name}. Not a single thing. You've travelled all this way, and that's quite enough for one day. Come on, I'll walk you to your door!",
]
const TA_DA := "Ta-da! Home sweet home! I'll let you get settled. Come and find me when you're ready. Just follow the smell of fresh bread!"
const NOTE := ["A card, pinned carefully", "To the new witch{, name},\n\nI wasn't sure what you'd like, so I've made something I'd wear myself. If it isn't quite your taste, tuck it away at the back of your wardrobe. It won't sulk. Neither will I. I've made plenty more.\n\nWear whatever you please in this town. To the bakery, to bed, up a mountain, or even to the market in your slippers. Nobody here will ask what the occasion is. Around here, you are quite enough of an occasion yourself.\n\nAnd if anything pinches, pulls, or refuses to sit properly, come and see me. We'll sort it out.\n\nWith warm stitches,\n\nOdile Thimbleworth\nThimble & Thread"]

## The house, on the 4 m grid: [slot, piece, inside paint, outside paint] and [thing, where, turned].
const IN := "ffe6d2:0.03"
const OUT := "fff4e0:0.02"
const PIECES := [
	["tile|-13|1|20", "foundation", "", ""], ["tile|-12|1|20", "foundation", "", ""], ["tile|-13|1|21", "foundation", "", ""], ["tile|-12|1|21", "foundation", "", ""],
	["edge|-13|1|20|0", "wall_window_box", IN, OUT], ["edge|-12|1|20|0", "wall_door_arch", IN, OUT],
	["edge|-13|1|22|0", "wall_window", OUT, IN], ["edge|-12|1|22|0", "wall", OUT, IN],
	["edge|-13|1|20|1", "wall", IN, OUT], ["edge|-13|1|21|1", "wall_window", IN, OUT],
	["edge|-11|1|20|1", "wall", OUT, IN], ["edge|-11|1|21|1", "wall_window_round", OUT, IN],
	["tile|-13|2|20", "roof_auto", "b8a3e3:0.05", OUT], ["tile|-12|2|20", "roof_auto", "b8a3e3:0.05", OUT], ["tile|-13|2|21", "roof_auto", "b8a3e3:0.05", OUT], ["tile|-12|2|21", "roof_auto", "b8a3e3:0.05", OUT],
]
const FLOOR := 3.03
const THINGS := [
	["bed", Vector3(-44.75, FLOOR, 86.75), PI], ["rug", Vector3(-48.6, FLOOR, 83.8), 0.0], ["wardrobe", Vector3(-51.5, FLOOR, 82.0), PI / 2.0],
	["vanity", Vector3(-47.3, FLOOR, 87.25), PI], ["fireplace", Vector3(-44.45, FLOOR, 82.25), -PI / 2.0], ["table", Vector3(-50.3, FLOOR, 86.4), 0.0],
	["chair", Vector3(-50.3, FLOOR, 85.4), 0.0], ["floor_lamp", Vector3(-44.45, FLOOR, 84.4), 0.0], ["plant", Vector3(-44.5, FLOOR, 80.5), 0.0],
	["bread", Vector3(-50.55, FLOOR + 0.78, 86.4), 0.0], ["vase", Vector3(-49.85, FLOOR + 0.78, 86.5), 0.0],
	["bed_lavender", Vector3(-50.0, 3.0, 79.25), 0.0], ["garden_lamp", Vector3(-44.25, 3.0, 79.0), 0.0], ["bench", Vector3(-41.5, 3.0, 82.5), PI / 2.0],
	["moira_bench", Vector3(-51.52, FLOOR, 83.9), PI / 2.0],
]

var main: Node
var player: CharacterBody3D
var build: Node
var talk: TalkCamera
var pages: CanvasLayer
var _pim: Node3D
var _waiting := false        # Pim is at the gate
var _along := false          # Pim is walking with her
var _parcel: Node3D
var _look := 0.0
var _dressing := false


static func plot() -> Vector3:
	var site: Array = Island.PEAK_SITES.home
	return Vector3(site[0].x, site[2], site[0].y)


## From the middle of the plot out through its gate.
static func out() -> Vector3:
	return (-plot()).slide(Vector3.UP).normalized()


static func gate(beyond := 0.0) -> Vector3:
	var p := plot() + out() * (float(Island.PEAK_SITES.home[1]) - 0.8 + beyond)
	return Vector3(p.x, Island.height(p.x, p.z), p.z)


static func raise_house() -> void:
	for p: Array in PIECES:
		Structures.restore(p[0], {"type": p[1], "material": "timber", "dir": 0, "open": false, "paint": p[2], "paint_b": p[3]})
	var table := -1
	for t: Array in THINGS:
		var id := Decor.place(t[0], t[1], t[2], table if t[0] in ["bread", "vase"] else -1)
		if t[0] == "table":
			table = id


static func indoors(p: Vector3) -> bool:
	return p.x > -51.9 and p.x < -44.1 and p.z > 80.2 and p.z < 87.9 and p.y > 2.5 and p.y < 6.0


## What is left of the first day, or "".
func step() -> String:
	if not StoryState.has_flag("welcome") or StoryState.has_flag("guide_done"):
		return ""
	for s: String in STEPS:
		if not StoryState.has_flag("welcome_" + s):
			return s
	return ""


func title() -> String:
	return "Your first day  ·  %d of %d" % [STEPS.find(step()) + 1, STEPS.size()]


func words() -> String:
	if step() != "town":
		return WORDS.get(step(), "")
	return WORDS.asleep if _next_door() == "" else WORDS.town % _met()


func keys() -> Array:
	match step():
		"hello":
			return [["W A S D", "Walk"], ["Mouse", "Look"], ["E", "Talk"]]
		"dress":
			return [["E", "Open it"], ["C", "Your wardrobe, any time"]]
		"town":
			return [["Shift", "Run"], ["F", "Broom"], ["E", "Talk"]]
	return []


func target() -> Vector3:
	match step():
		"hello":
			return _pim.global_position if _pim else gate()
		"home":
			return Vector3(-46, FLOOR, 80)
		"dress":
			return _parcel.global_position - Vector3(0, 1.2, 0) if _parcel else Vector3.INF
		"town":
			var who := _next_door()
			return _folk(who).global_position if who != "" else Vector3(-46, FLOOR, 80)
	return Vector3.INF


func _met() -> int:
	return mini(Town.NPCS.keys().filter(func(id: String) -> bool: return id != "pim" and Town.met(id)).size(), 3)


## Who of the first three hasn't been said hello to and is up, or "".
func _next_door() -> String:
	for id: String in FIRST:
		if not Town.met(id) and not Town.scheduled(id)[0].begins_with("inside:"):
			return id
	return ""


func _folk(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


func _ready() -> void:
	build.story_requested.connect(func(what: String): if what == "parcel": _open_parcel())


## A new game: the house stands, and Pim has been up since four.
func begin() -> void:
	Sound.hush()
	raise_house()
	for flag: String in ["welcome", "been_home"]:
		StoryState.set_flag(flag)
	_wait_at_gate()


func _wait_at_gate() -> void:
	_pim = _folk("pim")
	_waiting = true
	_pim.wait_for(gate(-2.6), out())


func waiting() -> bool:
	return _waiting


## The last of what Pim says at the gate.
func greeted() -> void:
	Town.talk("pim", "")
	Factory.add_items("moonberry_bun", 2)
	StoryState.set_flag("welcome_hello")


func come_along() -> void:
	_waiting = false
	_along = true
	_pim.join(player)


func _part() -> void:
	_along = false
	_waiting = false
	_pim.walk_off([gate(3.0), Vector3(-4, 0, -20), Vector3(0, 0, -34), Vector3(0, 0, -66)] as Array[Vector3])


func _process(delta: float) -> void:
	if _waiting and player.global_position.distance_to(_pim.global_position) < 9.0:
		_pim.turn_to(player.global_position)
	_look -= delta
	if _look > 0.0 or not main.playing or not StoryState.has_flag("welcome"):
		return
	_look = 0.2
	_keep_parcel()
	if not StoryState.has_flag("welcome_hello") and not talk.active() and (indoors(player.global_position) or StoryState.has_flag("parcel_open")):   # she went straight in
		greeted()
		build.say("Pim has left two buns on the step for you, still warm")
	var at := step()
	if _waiting and at != "hello" and not talk.active():
		_part()
	elif at == "hello" and not _waiting and not main._scene.playing():   # a game that was saved before they met
		_wait_at_gate()
	if _along:
		if indoors(player.global_position):
			_part()
			_pim.murmur(TA_DA, 5.0)
		elif player.global_position.distance_to(_pim.global_position) > 24.0 or StoryState.has_flag("guide_done"):
			_part()
	var closet: CanvasLayer = main.get_node("WardrobePanel")
	match at:
		"home":
			if indoors(player.global_position):
				StoryState.set_flag("welcome_home")
		"dress":
			if closet.visible:
				_dressing = true
			elif _dressing:
				StoryState.set_flag("welcome_dress")
				build.say("Too small? Tab, House charm, click the house, then pull an arrow. It grows, and everything in it stays")
				build._message_timer = 7.0
		"town":
			if _met() >= 3 and not talk.active():
				StoryState.set_flag("welcome_town")
				build.say("Moonwell knows your name now")


# ---- the parcel ----

func _keep_parcel() -> void:
	var beds: Array = Decor.items.values().filter(func(it: Dictionary) -> bool: return it.type == "bed")
	if StoryState.has_flag("parcel_open") or beds.is_empty():
		if _parcel:
			_parcel.remove_from_group("parcel")
			_parcel.queue_free()
			_parcel = null
		return
	if _parcel == null:
		_parcel = _wrap()
		_parcel.add_to_group("parcel")
		add_child(_parcel)
	var bed: Dictionary = beds[0]
	_parcel.position = bed.pos + Basis(Vector3.UP, bed.yaw) * Vector3(0.05, 0.54, 0.45)
	_parcel.rotation.y = bed.yaw + 0.3


static func _wrap() -> Node3D:
	var root := Node3D.new()
	root.add_child(Palette.box(Vector3(0.58, 0.2, 0.42), Color("f4b6cf"), Vector3(0, 0.1, 0)))
	root.add_child(Palette.box(Vector3(0.61, 0.06, 0.45), Color("fbd3e2"), Vector3(0, 0.2, 0)))
	root.add_child(Palette.box(Vector3(0.62, 0.236, 0.06), Color("8c5aa8"), Vector3(0, 0.118, 0)))
	root.add_child(Palette.box(Vector3(0.06, 0.236, 0.46), Color("8c5aa8"), Vector3(0, 0.118, 0)))
	for s: float in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		loop.mesh = TorusMesh.new()
		loop.mesh.inner_radius = 0.045
		loop.mesh.outer_radius = 0.075
		loop.material_override = Palette.toon(Color("8c5aa8"))
		loop.position = Vector3(s * 0.075, 0.27, 0)
		loop.rotation = Vector3(PI / 2.0, 0, s * 0.35)
		loop.scale = Vector3(1.15, 1.0, 0.8)
		root.add_child(loop)
	root.add_child(Palette.box(Vector3(0.15, 0.012, 0.1), Color("fff6e0"), Vector3(0.17, 0.238, 0.12)))
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.set_meta("story", "parcel")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.8, 0.42, 0.62)
	shape.position.y = 0.2
	body.add_child(shape)
	root.add_child(body)
	return root


func _open_parcel() -> void:
	StoryState.set_flag("parcel_open")
	StoryState.set_flag("welcome_home")
	Shops.owned[GIFT] = true
	Shops.changed.emit()
	Sound.play("found", -8.0)
	_keep_parcel()
	pages.open(NOTE.map(StoryState.address))
	pages.closed.connect(func(): main.get_node("WardrobePanel").open(), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
