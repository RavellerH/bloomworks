class_name EchoSpots
extends Node3D
## What the air of the island remembers. With the spell of Echo, anybody can be asked for who once stood in
## one of these places. A faint chime tells her when she is near one, once she has the spell. They can be
## heard again as often as she likes.

const NEAR := 9.0
## id -> where, [who (a body), where they stand, which way (0 is south), what they do], the two or three
## things said, and how it is written down.
const ALL := {
	"fountain": {"at": Vector3(5.2, 0, -82.0), "who": [["Wren", Vector3(-0.6, 0, 0), 1.2, "ual/Idle_Talking"], ["Pippa", Vector3(0.6, 0, 0.1), -1.2, "ual/Idle"]], "name": "Two girls and a tea tray",
		"said": ["“If we're caught,” said one girl to the other, “I'll say that it was me.” “You always say that it was you.” “I know. I'm working up to it being true.”", "They were about eleven. One of them had the mayor's best tea tray up the back of her coat."]},
	"stair": {"at": Vector3(-20.0, 0, -96.0), "who": [["Juniper", Vector3(0, 0, 0), 0.2, "ual/Idle"]], "name": "The third stair",
		"said": ["Somebody comes down in the dark at five in the morning, on the sides of her feet, so as not to wake a man who's been awake for ten minutes.", "Squeak. “Oh, you,” she says, to the stair. She sounds very fond of it."]},
	"stall": {"at": Vector3(9.5, 0, -95.0), "who": [["Marlow", Vector3(0, 0, 0), 0.0, "ual/Idle"]], "name": "One more day",
		"said": ["A young man with one bag stands and looks at the light on the wall. The boat's bell goes. It goes again.", "“One more day,” he says, to nobody. He puts the bag down. He puts it down very carefully, as if it might notice."]},
	"gate": {"at": Vector3(0.6, 0, -66.0), "who": [["Moira", Vector3(0.5, 0, 0.6), 0.0, "ual/Idle"], ["Rowan", Vector3(-0.7, 0, -0.4), 0.4, "ual/Idle_Torch"]], "name": "Bit late for a walk",
		"said": ["“Bit late for a walk,” says the boy with the lantern. “It is, isn't it?” says she.", "She stops, a little way along, and looks back at every window in the town. The boy thinks that she's forgotten something. She's making sure that she doesn't."]},
	"tailor": {"at": Vector3(11.0, 3, -125.0), "who": [["Odile", Vector3(-0.4, 0, 0), 0.6, "ual/Fixing_Kneeling"], ["Isolde", Vector3(0.5, 0, 0.1), -0.8, "ual/Idle"]], "name": "A hem, taken down",
		"said": ["“Hold still.” “I am holding still.” “You're holding still like somebody who'd rather be running.”", "“It's a very good dress,” says the one with the pins. “It's a pity about where it's going.” It was going into a box."]},
	"mill": {"at": Vector3(12.0, 0, 12.0), "who": [["Moira", Vector3(-0.3, 0, 0), 0.4, "ual/Fixing_Kneeling"], ["Fennick", Vector3(0.8, 0, 0.2), -0.9, "ual/Idle_Talking"]], "name": "Listen first",
		"said": ["“What's it DOING?” says a boy of fourteen, hopping. “Nothing yet.” “When's it going to?” “Listen first, Fennick. Then hammer.”", "There's a hum, so low that it's mostly in the feet. The boy stops hopping. It may be the first time in his life."]},
	"garden": {"at": Vector3(-41.5, 0, -110.0), "who": [["Juniper", Vector3(0, 0, 0), 3.0, "ual/Fixing_Kneeling"]], "name": "The first row",
		"said": ["Somebody puts one seed into a very large empty bed, and pats it, and sits back on her heels.", "“There's only you and me,” she says to it. “So one of us had better come up.”"]},
	"overlook": {"at": Vector3(-5.6, 6, -144.8), "who": [["Isolde", Vector3(-0.5, 0, 0), 0.0, "ual/Sitting_Idle"], ["Moira", Vector3(0.5, 0, 0), 0.0, "ual/Sitting_Idle"]], "name": "Four o'clock",
		"said": ["“You bring the biscuits and I'll bring the town.” “What if there isn't any town, one day?” “Then you'll have to bring more biscuits.”", "Somebody's humming, and somebody else is pretending not to join in. It goes on for thirty years."]},
	"lighthouse": {"at": Vector3(-262, 0, 214), "who": [["Moira", Vector3(0, 0, 0), 0.0, "ual/Idle_Torch"]], "name": "One honest light",
		"said": ["A woman trims a lamp with a pair of sewing scissors. It's the only pair she took.", "“That one's mine,” she says, out over the water. “You needn't thank me for that one. I did it myself.”"]},
	"meadow": {"at": Vector3(-14.0, 0, 6.0), "who": [["Moira", Vector3(-0.8, 0, 0.2), 1.3, "ual/Idle_Talking"], ["Linnet", Vector3(0.5, 0, 0), -1.3, "ual/Dance"]], "name": "A Thursday in the petals",
		"said": ["A very small person is turning round and round until she falls over. “Again,” says somebody. “I'm watching.”", "She gets up, and she does it again. She's got no hat on. You know that jumper. It itched."]},
}

var player: CharacterBody3D
var scene: Cutscene
var say := Callable()
var _look := 0.0
var _near := ""
var _busy := false


func _ready() -> void:
	add_to_group("echoes")


static func heard() -> int:
	return ALL.keys().filter(func(id: String) -> bool: return Remarks.heard.has("echo|" + id)).size()


func _ground(p: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 3.0, 0), p - Vector3(0, 6.0, 0), 1, [player.get_rid()]))
	return hit.position if not hit.is_empty() else Vector3(p.x, Island.height(p.x, p.z), p.z)


func _nearest() -> String:
	var best := ""
	var far := NEAR
	for id: String in ALL:
		var d := Vector2(ALL[id].at.x, ALL[id].at.z).distance_to(Vector2(player.global_position.x, player.global_position.z))
		if d < far and absf(_height(id) - player.global_position.y) < 5.0:
			far = d
			best = id
	return best


func _height(id: String) -> float:
	var p: Vector3 = ALL[id].at
	return p.y if p.y > 0.0 else Island.height(p.x, p.z)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or not StoryState.has_flag("spell:echo") or player.global_position.y > 300.0:
		return
	_look = 0.7
	var id := _nearest()
	if id != _near:
		_near = id
		if id != "" and not Remarks.heard.has("echo|" + id):
			Sound.play("lamp", -20.0, 0.6)
			say.call("The air's a bit crowded here.   Alt, Echo")


## The witch has asked.
func ask() -> void:
	var id := _nearest()
	if _busy or scene.playing():
		return
	if id == "":
		say.call("The air remembers wind, mostly. It's somewhere that people have stood that you want")
		return
	_busy = true
	var echo: Dictionary = ALL[id]
	var c := _ground(Vector3(echo.at.x, _height(id), echo.at.z))
	var ghosts := []
	for i in echo.who.size():
		var who: Array = echo.who[i]
		var one := EchoFigure.of(who[0], who[3], Evermere.TINTS[i])
		add_child(one)
		one.global_position = _ground(c + who[1]) + (Vector3(0, 0.45, 0) if who[3] == "ual/Sitting_Idle" else Vector3.ZERO)
		one.rotation.y = float(who[2]) + PI
		one.come()
		ghosts.append(one)
	Sound.play("memory", -10.0, 0.8)
	Music.moment("mystery", 22.0)
	var off := (player.global_position - c).slide(Vector3.UP)
	var out := off.normalized() if off.length() > 0.3 else Vector3(0, 0, 1)
	var side := out.cross(Vector3.UP)
	var shots := []
	for i in echo.said.size():
		var a: Vector3 = out * 3.6 + side * (1.4 - i * 2.4) + Vector3(0, 1.55, 0)
		shots.append({"from": c + a, "to": c + a * 0.84 + Vector3(0, 0.2, 0), "look": c + Vector3(0, 1.15, 0), "time": 3.0 + echo.said[i].length() * 0.048, "fov": 40.0, "text": echo.said[i]})
	scene.kept = echo.name if not Remarks.heard.has("echo|" + id) else ""
	scene.play(shots)
	scene.ended.connect(func():
		_busy = false
		for one: EchoFigure in ghosts:
			one.go(1.6)
		if Remarks.heard.has("echo|" + id):
			return
		Remarks.heard["echo|" + id] = Town.day()
		var many := heard()
		say.call("%s  ·  What the air remembers: %d of %d" % [echo.name, many, ALL.size()])
		if many == ALL.size():
			Factory.add_items("singing_lens", 1)
			say.call("The air has told you all it's been keeping. It feels lighter. A Singing Lens is lying in the grass"), CONNECT_ONE_SHOT)
