class_name Devotion
extends Node
## The small attentions of whoever she is courting or married to: an umbrella when it rains, his coat when
## it's cold, company on the way home, and a morning now and then spent helping in the workshop. He asks
## for nothing, and he goes when she'd rather be alone.

const NEAR := 15.0
const LOST := 26.0
const HOME := 9.0
const EVENING := 17.0
const HELPS := 3             # every so many days, in the morning
const HELP_HOURS := [9.0, 12.0]
## coat: [colour, lining]. brings: what he has got ready in the workshop.
const HE := {
	"marlow": {"coat": ["6a4630", "c98a3a"], "brings": {"sugar_crystal": 12},
		"umbrella": "In under here, quick. No charge. There's room for two, if you stand close, which I'm told is the whole trick of it.", "along": "I'd have asked, if you hadn't. Mind the puddle. Give me the heavy bag.", "night": "Here we are, then. Go on in, I'll wait till I see your lamp.",
		"cold": "You're shivering. No, take it. I've got a hat. I'm practically dressed.", "help": "I sorted your crates by what they're worth. Then I thought about it, and sorted them by what you'd reach for first."},
	"fennick": {"coat": ["7a5236", "8fe0d8"], "brings": {"glass_lens": 2},
		"umbrella": "It's an UMBRELLA! I didn't add ANYTHING to it! I wanted to! I didn't!", "along": "Yes! Walking! I'm good at that! I'll go on the side with the ditch!", "night": "Good night! I'll be quiet all the way back! Listen how quiet! ...Good night.",
		"cold": "Take my coat! There's a spanner in the left pocket. And a biscuit in the right one. That's for you. The biscuit.", "help": "I oiled everything that squeaked! And I LISTENED first! Your third cauldron says hello!"},
	"orin": {"coat": ["1d2450", "8f9cc8"], "brings": {"star_ore": 2},
		"umbrella": "Forgive me. You were getting rained on, and I found that I couldn't look at anything else.", "along": "I should like that very much. We could go by way of the dark bit. There's more to see.", "night": "Good night. That one, over your chimney, will be there till four. I've asked it to keep an eye on you.",
		"cold": "It's a clear night, which is to say a cold one. Please. I have been cold on a great many roofs. I'm quite used to it.", "help": "I've swept your floor. It isn't very scientific. I wanted to do something for you that was on the ground."},
	"rowan": {"coat": ["7a2f3a", "e8bd62"], "brings": {"plank": 16},
		"umbrella": "Stay under this. I'll take the wet side. I'm on the wet side for a living.", "along": "I'd have been walking behind you anyway, at a respectful distance. This is better. Give me that lantern.", "night": "That's you home. I'll just stand here till the light goes on. ...There. All in.",
		"cold": "Here. It's regulation, so it isn't pretty, but it's warm. You can give it back whenever you like. You needn't give it back.", "help": "I checked all the bolts, and stacked your timber by the door. Nothing to report. I liked being here."},
	"vesper": {"coat": ["262b4e", "b8964a"], "brings": {"glass_jar": 6},
		"umbrella": "I had a meeting. I looked out of the window, and you were in the rain without a hat on. I no longer have a meeting.", "along": "Certainly. I've left the evening blank, and I had rather hoped that somebody would write in it.", "night": "Safely delivered. I shan't ask for a signature. Good night, my dear.",
		"cold": "Do take this. I'm told that I run warm. It isn't true, but I should like it to be of use.", "help": "I have put your shelves in order. Alphabetical, and then I remembered who lives here, and put the honey back in front."},
	"garrick": {"coat": ["4a3a34", "9a5a3a"], "brings": {"stone": 24},
		"umbrella": "Come under. ...It's not big. I'll lean.", "along": "Aye. Take my arm, it's uneven here. No hurry. You set the pace.", "night": "That's you, then. Shut the door, it's cold. I'll hear the latch.",
		"cold": "Arms out. There. It's heavy, that one. Stays put. Like me.", "help": "Fixed the step. Split you some stone. Sat down a bit. It's a good place, this. Sounds like you."},
}

static var _day_of := {}         # what -> the day of it

var main: Node
var player: CharacterBody3D
var build: Node
var _him: Node3D                 # who is walking with her
var _why := ""                   # "rain" or "home"
var _look := 0.0
var _coat: Array = []            # what he hung round her, so that it can go back
var _leaving := 0.0
var _dry := 0.0                  # seconds she has been under a roof


static func helping(id: String) -> bool:
	return Hearts.stage(id) != "" and HE.has(id) and Town.day() % HELPS == 0 and Town.hour() >= HELP_HOURS[0] and Town.hour() < HELP_HOURS[1]


## Whether he can be asked to see her home.
func can_walk(id: String) -> bool:
	return Hearts.partner() == id and _him == null and (Town.hour() >= EVENING or Town.hour() < 5.0) and _far_from_home() > HOME * 2.0 and not Festival.is_open()


func walk(npc: Node3D) -> void:
	_go_with(npc, "home", "along")
	if int(_day_of.get("walk", 0)) != Town.day():
		_day_of["walk"] = Town.day()
		Town.warm(npc.id, 2)


## What he says the first time she speaks to him on a morning when he is helping; "" otherwise. What he
## has got ready is in the bag by then.
static func help_line(id: String) -> Array:
	if not helping(id) or int(_day_of.get("help", 0)) == Town.day():
		return []
	_day_of["help"] = Town.day()
	for item: String in HE[id].brings:
		Factory.add_items(item, HE[id].brings[item])
	return [HE[id].help, HE[id].brings]


func _far_from_home() -> float:
	return (Town.place("yours:0")[0] - player.global_position).slide(Vector3.UP).length()


func _go_with(npc: Node3D, why: String, words: String) -> void:
	_him = npc
	_why = why
	_leaving = 0.0
	npc.keep_company(player)
	npc.murmur(HE[npc.id][words], 5.5)


func _part(words := "") -> void:
	if _him == null:
		return
	if words != "":
		_him.murmur(words, 5.0)
		_him.answer(player.global_position, "bow" if Manners.WHO[_him.id].glad == "bow" else "wave", "♥", words)
	_leaving = 5.0


func _process(delta: float) -> void:
	if _leaving > 0.0:
		_leaving -= delta
		if _leaving <= 0.0 or not is_instance_valid(_him):
			if is_instance_valid(_him):
				_him.let_go()
			_him = null
		return
	_look -= delta
	if _look > 0.0 or not main.playing:
		return
	_look = 0.4
	_mind_coat()
	var id := Hearts.partner()
	if id == "" or not HE.has(id):
		if _him:
			_part()
		return
	_dry = _dry + 0.4 if _under_roof() else 0.0
	if _him:
		if player.flying or player.swimming or _him.global_position.distance_to(player.global_position) > LOST:
			_leaving = 0.1
		elif _why == "home" and _far_from_home() < HOME:
			_part(HE[id].night)
		elif _why == "rain" and (Weather.amount("rain") < 0.2 or _dry > 6.0):   # an archway is not indoors
			_leaving = 0.1
		else:
			_offer_coat(id)
		return
	if main.player.controls_locked or player.flying or player.swimming or player.resting != "":
		return
	var npc := _find(id)
	if npc == null or npc.busy() or not npc.is_visible_in_tree() or npc.global_position.distance_to(player.global_position) > NEAR:
		return
	if Weather.amount("rain") > 0.4 and int(_day_of.get("rain", 0)) != Town.day() and not _under_roof() and not Town.indoors(npc._place):
		_day_of["rain"] = Town.day()
		_go_with(npc, "rain", "umbrella")
	elif npc.global_position.distance_to(player.global_position) < 4.0:
		_offer_coat(id)


func _find(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


func _under_roof() -> bool:
	return not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 1.8, 0), player.global_position + Vector3(0, 9.0, 0), 1, [player.get_rid()])).is_empty()


# ---- his coat ----

func _chilly() -> bool:
	var p := player.global_position
	return float(Biomes.weights(p.x, p.z).get("frost", 0.0)) > 0.4 or (Season.now() == "stars" and (Town.hour() >= EVENING or Town.hour() < 8.0))


func _offer_coat(id: String) -> void:
	if not _coat.is_empty() or int(_day_of.get("coat", 0)) == Town.day() or not _chilly() or _under_roof() or player.wardrobe.look.back[0] != "none" or player.controls_locked:
		return
	_day_of["coat"] = Town.day()
	_coat = ["short", HE[id].coat[0], HE[id].coat[1]]
	player.wear(player.wardrobe.look.merged({"back": _coat.duplicate()}, true))
	Sound.play("cloth", -8.0)
	var npc := _find(id)
	npc.murmur(HE[id].cold, 5.5)
	npc._bearing.start("heart")


## It goes back in the morning, unless she has put something else on since.
func _mind_coat() -> void:
	if _coat.is_empty() or int(_day_of.get("coat", 0)) == Town.day() and not (Town.hour() >= 8.0 and Town.hour() < EVENING and not _chilly()):
		return
	if player.wardrobe.look.back == _coat:
		player.wear(player.wardrobe.look.merged({"back": ["none", "ffffff", "ffffff"]}, true))
		build.say("You've hung his coat by the door, for next time")
	_coat = []


func to_save() -> Dictionary:
	return {"days": _day_of.duplicate(), "coat": _coat.duplicate()}


func from_save(data: Dictionary) -> void:
	if _him and is_instance_valid(_him):
		_him.let_go()
	_him = null
	_leaving = 0.0
	_day_of = {}
	for what: String in data.get("days", {}):
		_day_of[what] = int(data.days[what])
	_coat = data.get("coat", [])
