class_name CoatDay
extends Node3D
## A few days after the whole town has given something to keep the island up, it has given something to her: a coat
## with a piece of everybody's own clothes in it, and their names on the lining. First somebody has a bit missing and
## won't say why, then Odile would like her to stop by, and then it's hanging there. Nothing is asked for.
## StoryState: coat_day (the day it was begun), "coat:<who>" (has made excuses), "coat:asked", "coat:given".

const WARE := "wear:top:every"
const DYES := ["3a2c4a", "d9c08a"]
const HIDE_AFTER := 1            # days since chapter 7
const READY_AFTER := 3
const HOURS := [8.0, 20.0]
const HIDING := {
	"zahra": [["My sash? It's always been this short.", "...It has not always been this short. Don't ask me, ask Odile. No! Don't ask Odile!"], "A corner of Zahra's sash is missing. Somebody has cut it very neatly"],
	"barnaby": [["Pocket? What pocket? A man only needs the one.", "It's nothing. Off you go. And if you see Pim, I said nothing."], "One of Barnaby's pockets is gone. There are only a few threads left"],
}
const COMES := ["There you are. Would you stop by Thimble & Thread when you have a minute? There's something on a stand that I'd like you to look at.", "No, I won't tell you what it is. I'm terrible at secrets, and I've kept this one for three whole days."]
const ASKED := "Odile has something to show you at Thimble & Thread, between 8:00 and 20:00"
const AT := Vector2(-1.9, 1.9)   # metres to the side and back, as Town._in_shop has it
## Who is there: [where, which way they look (side, back), how].
const FOLK := {
	"odile": [Vector2(-1.0, 1.25), Vector2(-0.8, -0.9), "ual/Idle"], "isolde": [Vector2(-3.05, 0.55), Vector2(1.0, -0.35), "ual/Idle"], "pim": [Vector2(-0.7, 0.3), Vector2(-1.0, 0.1), "giggle"],
	"barnaby": [Vector2(-2.8, -0.75), Vector2(-1.0, 0.2), "ual/Idle"], "zahra": [Vector2(-0.4, -2.35), Vector2(1.0, -0.3), "ual/Idle"], "sorrel": [Vector2(-0.4, -2.35), Vector2(1.0, -0.3), "ual/Idle"],
}

var main: Node
var player: CharacterBody3D
var build: Node
var scene: Cutscene
var _stand: Node3D
var _ear: StaticBody3D
var _look := 0.0
var _told := false
var _busy := false


static func _since() -> int:
	return Town.day() - StoryState.coat_day if StoryState.coat_day >= 0 and not StoryState.has_flag("coat:given") else -1


## What this one has to say about it now: "hide", "come" or "".
static func word(who: String) -> String:
	if who == "odile" and _since() >= READY_AFTER and not StoryState.has_flag("coat:asked"):
		return "come"
	if HIDING.has(who) and _since() >= HIDE_AFTER and not StoryState.has_flag("coat:" + who):
		return "hide"
	return ""


static func lines(who: String) -> Array:
	return COMES if word(who) == "come" else HIDING[who][0]


## She has been told. Returns what to do once they part.
static func heard(who: String) -> String:
	if word(who) == "come":
		StoryState.set_flag("coat:asked")
		return ASKED
	StoryState.set_flag("coat:" + who)
	return HIDING[who][1]


func _ready() -> void:
	var out: Vector3 = Town.door("tailor")[1]
	_stand = Node3D.new()
	add_child(_stand)
	_stand.position = _in(AT)
	_stand.rotation.y = atan2(out.x, out.z)
	var wood := Color("7a523c")
	_stand.add_child(Palette.cyl(0.24, 0.28, 0.05, wood, Vector3(0, 0.03, -0.02)))
	_stand.add_child(Palette.cyl(0.022, 0.022, 1.42, wood, Vector3(0, 0.71, -0.02)))
	var bar := Palette.cyl(0.016, 0.016, 1.36, wood, Vector3(0, 1.335, -0.02))
	bar.rotation.z = PI / 2.0
	_stand.add_child(bar)
	var coat := MeshInstance3D.new()
	coat.name = "top_every"
	coat.mesh = Wardrobe._library.top_every.mesh
	coat.scale = Vector3.ONE * Wardrobe.SIZE
	_stand.add_child(coat)
	player.wardrobe._paint(coat, Color(DYES[0]), Color(DYES[1]))
	_ear = StaticBody3D.new()
	_ear.collision_mask = 0
	_ear.set_meta("story", "coat")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.0, 1.5, 0.6)
	shape.position.y = 0.75
	_ear.add_child(shape)
	_stand.add_child(_ear)
	_show()


func _in(at: Vector2) -> Vector3:
	return Town._in_shop("tailor", at.x, at.y) + Vector3(0, 0.03, 0)


func _way(to: Vector2) -> Vector3:
	return (_in(to) - _in(Vector2.ZERO)).normalized()


func _show() -> void:
	_stand.visible = _busy or StoryState.has_flag("coat:asked") and not StoryState.has_flag("coat:given")
	_ear.collision_layer = 2 if _stand.visible and not _busy else 0


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or not main.playing or _busy:
		return
	_look = 0.5
	if StoryState.coat_day < 0 and StoryState.has_flag("chapter_7"):
		StoryState.coat_day = Town.day()
	if word("odile") != "come":
		_told = false
	elif not _told and not player.controls_locked and Town.hour() >= HOURS[0]:
		_told = true
		build.say("Odile would like a word with you: %s" % Town.whereabouts("odile"))
	_show()


static func _open() -> bool:
	return Town.hour() >= HOURS[0] and Town.hour() < HOURS[1]


func hint() -> String:
	return "" if _busy else "E  Look at the coat" if _open() else "Odile will want to be here for this. Come back between 8:00 and 20:00"


func use() -> void:
	if _busy or scene.playing() or not _stand.visible or not _open():
		return
	_busy = true
	StoryState.set_flag("coat:given")
	Shops.owned[WARE] = true
	_show()
	var was := {}
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if FOLK.has(npc.id) and npc.id != ("sorrel" if Caravan.here() else "zahra"):
			was[npc] = npc.global_position
			var at: Array = FOLK[npc.id]
			npc.smile_for(_in(at[0]), _way(at[1]), at[2])
			npc.speaking = true
	player.set_flying(false)
	player.stand_up()
	player.global_position = _in(Vector2(-1.9, 0.1))
	player.velocity = Vector3.ZERO
	var ahead := _way(Vector2(0, 1))
	player._model.rotation.y = atan2(-ahead.x, -ahead.z)
	scene.kept = "Everybody's Coat"
	scene.score = "cine_tender"
	scene.ended.connect(func() -> void:
		for npc: Node3D in was:
			npc.speaking = false
			npc.step_out(was[npc])
		_busy = false
		_show()
		build.say("Everybody's Coat is yours. It's in your wardrobe, with the tops"), CONNECT_ONE_SHOT)
	scene.play(shots())


## [camera from, camera to, look at], each (side, up, back).
func shots() -> Array:
	var p := func(at: Vector3) -> Vector3: return _in(Vector2(at.x, at.z)) + Vector3(0, at.y, 0)
	var away := not StoryState.has_flag("chapter_8")
	var out := []
	for s: Array in [
		[Vector3(-1.2, 1.75, -3.5), Vector3(-1.3, 1.65, -3.1), Vector3(-1.75, 1.05, 1.5), 7.0, 58.0, "Thimble & Thread had never been so full. Nobody was buying anything."],
		[Vector3(-2.75, 1.5, 0.25), Vector3(-2.6, 1.45, 0.35), Vector3(-1.4, 1.12, 1.6), 7.0, 58.0, "“Everyone gave a piece,” said Odile. “Nobody would let me use an old one.”"],
		[Vector3(-1.75, 1.15, 0.75), Vector3(-1.78, 0.75, 0.8), Vector3(-1.9, 1.05, 1.9), 7.5, 40.0, "Their names were on the lining, all the way down. One of them was Moira's." if not away else "Their names were on the lining, all the way down. One of them was Moira's, and Moira wasn't even home yet."],
		[Vector3(-1.85, 1.45, 0.85), Vector3(-2.0, 1.43, 0.80), Vector3(-3.05, 1.33, 0.55), 8.0, 40.0, "“She left her coat behind,” said Isolde. “I kept it eleven years. It should be worn.”"],
		[Vector3(-2.05, 1.2, 0.95), Vector3(-1.95, 1.18, 0.92), Vector3(-0.7, 1.05, 0.3), 7.0, 40.0, "“Mine's the orange one,” said Pim. “You can't lose it now, we're all on it.”"],
		[Vector3(-1.45, 1.3, -2.5), Vector3(-1.6, 1.2, -2.15), Vector3(-1.9, 0.95, 0.1), 7.0, 46.0, "It fitted. Of course it did."],
	]:
		out.append({"from": p.call(s[0]), "to": p.call(s[1]), "look": p.call(s[2]), "time": s[3], "fov": s[4], "text": s[5]})
	for face: Array in [[3, "isolde", Vector2(1.0, 0.25)], [4, "pim", Vector2(-1.0, 0.55)]]:      # wherever they've found room to stand
		for npc: Node3D in get_tree().get_nodes_in_group("npc"):
			if npc.id == face[1]:
				var head: Vector3 = npc.head_position() - Vector3(0, 0.10, 0)
				out[face[0]].merge({"from": head + _way(face[2]) * 1.35, "to": head + _way(face[2]) * 1.2, "look": head}, true)
	out[1].merge({"at": 0.3, "act": func() -> void: Sound.play("breath", -14.0)})
	out[5].merge({"at": 0.0, "act": _put_on})
	return out


func _put_on() -> void:
	_stand.visible = false
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == "barnaby":      # he would be all back, from here
			npc.global_position = _in(Vector2(-2.7, -3.0))
	var look: Dictionary = player.wardrobe.look.duplicate(true)
	look.top = ["every", DYES[0], DYES[1]]
	look.back = ["none", "ffffff", "ffffff"]
	player.wear(look)
	player._model.rotation.y += PI
	player.grace("giggle")
	Sound.play("rustle", -8.0)
