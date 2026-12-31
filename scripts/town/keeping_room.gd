class_name KeepingRoom
extends Node3D
## Where things are kept in the castle's library. A case for the oldest things on the island (OldThings): a bay for each
## of the six people they belonged to, a shelf for each thing. Across from it a board of all the fish, one of flowers
## and what they say, and a low case with a piece of every land. Whatever has been found goes on at one touch, and can be
## looked at from then on. Nothing is taken from the bag, and nothing waits for it. Thessaly had it made: she writes
## when the first thing turns up, and is there when there's something to put away or something she has yet to say.

signal said(text: String)
signal page(content: Array)
signal moved(npc: Node3D)      # she has something to say about it

const AT := TownCastle.AT + Vector3(7.72, TownCastle.FLOOR, -TownCastle.DEEP + TownCastle.THICK + 0.31)
const WIDE := 1.02
const CARGO := preload("res://scripts/factory/cargo_mesh.gd")
const SHELVES := [0.555, 1.075, 1.595]      # the tops of the cushions
const ROOM := Vector3(0.44, 0.33, 0.24)     # what a thing has to fit in
const SEEN := 22.0
const FLIES := 0.9                          # seconds from her hand to the shelf
const APART := 0.22
## The boards for fish and flowers across the room, and the case for what the lands are made of, under the east window.
const FISH := Transform3D(Basis(Vector3.UP, PI), Vector3(2.88, 0, 5.27))
const FLOWERS := Transform3D(Basis(Vector3.UP, PI), Vector3(0.38, 0, 5.27))
const CASE := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(5.86, 0, 3.15))
const STONES := ["blossom", "bog_peat", "bamboo", "sea_salt", "sunstone", "moonbloom", "elder_sap", "ember_coal", "frost_crystal", "tideglass"]
const ROOMS := {"fish": Vector3(0.40, 0.22, 0.05), "flower": Vector3(0.24, 0.42, 0.05), "stone": Vector3(0.30, 0.30, 0.24)}
const HERS := Vector3(5.5, 0.02, 1.25)      # where Thessaly stands
const COMES := 17.0            # metres from here at which she's sent for
const UNSEEN := 9.0            # but not from under the witch's nose
## Who comes to look, once these are there: [the things, where they stand, which way they look, what they say].
const GUESTS := {
	"bramble": [["stamp"], Vector3(-0.35, 0.02, 1.05), Vector3(0.25, 0, -1), "That's a good stamp. Worn on the left, look. She leaned on it. So do I."],
	"tobin": [["duck"], Vector3(2.35, 0.02, 1.0), Vector3(-0.2, 0, -1), "Did they get their duck back? ...Oh. Then we'd better look after it."],
	"garrick": [["stone:"], Vector3(4.85, 0.02, 3.55), Vector3(1, 0, -0.2), "All that, off one island. I've only ever seen the bit I dig."],
	"juniper": [["flower:"], Vector3(-0.15, 0.02, 4.35), Vector3(0.3, 0, 1), "I know they're only pictures. I still said good morning to them."],
	"orin": [["fish:"], Vector3(2.55, 0.02, 4.2), Vector3(0.2, 0, 1), "Sixteen. I'd have said four. I only ever look up."],
}
## What she may have for her own house when a part is full (Keepsakes), and who is there that day: where, which way.
const FULL := {
	"fish": ["fish_frame", {"barnaby": [Vector3(3.40, 0.02, 4.15), Vector3(-0.25, 0, 1)], "orin": [Vector3(2.45, 0.02, 4.15), Vector3(0.25, 0, 1)]}],
	"flowers": ["flower_frame", {"juniper": [Vector3(0.0, 0.02, 4.40), Vector3(0.2, 0, 1)], "thessaly": [Vector3(-0.95, 0.02, 4.30), Vector3(0.9, 0, 0.6)]}],
	"stones": ["stone_rack", {"garrick": [Vector3(5.05, 0.02, 3.35), Vector3(1, 0, 0.5)]}],
}
const LETTER := ["From Thessaly", "I hear that you've found something old. Please don't put it in a drawer. Things in drawers get forgotten, and this town has forgotten enough already.\n\nI've had some shelves put up in the castle library. They're empty. Would you bring it there?\n\nThessaly\n\nP.S. I have dusted them twice."]
const FIRST := "There. Now it has somewhere to be. I've left the label blank. We don't know whose it was yet."
const WHOLE := {
	"baker": "She brought her bread stamp. I'd have brought books, and we'd all have been hungry by Tuesday.",
	"rower": "He went back for people, over and over. I can't write that down sitting. Excuse me.",
	"child": "Somebody carried this child, and the child carried a duck. I'm perfectly all right. It's dusty in here.",
	"ringer": "All night, with one good glove. And I complain when my tea goes cold.",
	"weaver": "The thread was never tied off. Do you think that she meant to come back to it?",
	"writer": "One of my own sort. Used the ink right down to the glass. I'd have liked to lend them a bottle.",
}
const WRITTEN := ["The town book", "One baked. One rowed back until there was nobody left to fetch. One was very small, and was carried. One rang all night. One held the thread. One wrote it down, so that we could find it.\n\nI don't know what they were called. I know what they did. I've left the rest of the page empty. It's for us."]

var player: Node3D
var main: Node
var _things := {}              # id -> the thing on its shelf
var _light: OmniLight3D
var _flying := 0
var _thessaly: Node3D          # while she's here
var _look := 0.0
var _here := {}                # who else has come: id -> them
var _scene_of := ""           # which part of it a scene is about


static func kept(id: String) -> bool:
	return StoryState.has_flag("kept:" + id)


## What there is a place for: the old things by their own names, the rest as "fish:…", "flower:…" and "stone:…".
static func all() -> Array:
	return OldThings.ALL.keys() + Fishing.KINDS.keys().map(func(k: String) -> String: return "fish:" + k) + Flowers.LANGUAGE.keys().map(func(k: String) -> String: return "flower:" + k) + STONES.map(func(k: String) -> String: return "stone:" + k)


static func got(id: String) -> bool:
	var what := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"fish": return Fishing.met.has(what)
		"flower": return what in Memories.pressed
		"stone": return int(Factory.totals.get(what, 0)) > 0
	return OldThings.got(id)


## Found, and not on a shelf yet.
static func brought() -> Array:
	return all().filter(func(id: String) -> bool: return not kept(id) and got(id))


## Whose three things are all on their shelves.
static func whole(who: String) -> bool:
	return OldThings.mine(who).all(kept)


## What Thessaly has yet to say: [flag, words] each.
static func owed() -> Array:
	var out := []
	for who: String in WHOLE:
		if whole(who) and not StoryState.has_flag("keep_said:" + who):
			out.append(["keep_said:" + who, WHOLE[who]])
	if out.is_empty() and not StoryState.has_flag("keep_said:first") and OldThings.ALL.keys().any(kept):
		out.append(["keep_said:first", FIRST])
	return out


## The page she writes once she has said something about all six.
static func to_write() -> bool:
	return not StoryState.has_flag("keep_written") and WHOLE.keys().all(func(who: String) -> bool: return StoryState.has_flag("keep_said:" + who))


## Where it goes, and how that faces.
static func shelf(id: String) -> Transform3D:
	var what := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"fish":
			var n := Fishing.KINDS.keys().find(what)
			return FISH * Transform3D(Basis(), Vector3(-0.75 + n % 4 * 0.5, 0.71 + (3 - n / 4) * 0.34, 0.0))
		"flower":
			var n := Flowers.LANGUAGE.keys().find(what)
			return FLOWERS * Transform3D(Basis(), Vector3(-0.64 + n % 5 * 0.32, 0.91 + (1 - n / 5) * 0.56, 0.0))
		"stone":
			var n := STONES.find(what)
			return CASE * Transform3D(Basis(), Vector3(-0.976 + n % 5 * 0.488, 0.334 + (1 - n / 5) * 0.54, 0.0))
	var who: String = OldThings.ALL[id][0]
	return Transform3D(Basis(), Vector3(OldThings.WHO.keys().find(who) * WIDE, SHELVES[2 - OldThings.mine(who).find(id)], 0.0))


func _ready() -> void:
	name = "KeepingRoom"
	position = AT
	for k in OldThings.WHO.size():
		var bay := PlazaLife.model("case", "keep")
		bay.position.x = k * WIDE
		add_child(bay)
		_ear(OldThings.WHO.keys()[k], Transform3D(Basis(), Vector3(k * WIDE, 1.15, 0)), Vector3(WIDE, 2.3, 0.5))
	for one: Array in [["fish", FISH, Vector3(2.2, 1.7, 0.4), 1.4], ["flowers", FLOWERS, Vector3(1.8, 1.5, 0.4), 1.4], ["stones", CASE, Vector3(2.5, 1.4, 0.5), 0.7]]:
		var stand := PlazaLife.model(one[0], "keep")
		stand.transform = one[1]
		add_child(stand)
		_ear(one[0], one[1] * Transform3D(Basis(), Vector3(0, one[3], 0)), one[2])
	var wall := StaticBody3D.new()
	wall.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(WIDE * 6, 2.3, 0.42)
	shape.position = Vector3(WIDE * 2.5, 1.15, 0)
	wall.add_child(shape)
	var low := CollisionShape3D.new()
	low.shape = BoxShape3D.new()
	low.shape.size = Vector3(2.55, 1.4, 0.42)
	low.transform = CASE * Transform3D(Basis(), Vector3(0, 0.7, 0))
	wall.add_child(low)
	add_child(wall)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffdca8")
	_light.light_energy = 0.7
	_light.omni_range = 4.5
	_light.position = Vector3(WIDE * 2.5, 2.1, 1.7)
	add_child(_light)
	StoryState.changed.connect(_sort_out)
	_sort_out()


func _ear(who: String, at: Transform3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "keep:" + who)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.transform = at
	body.add_child(shape)
	add_child(body)


func _sort_out() -> void:
	for id: String in all():
		if kept(id) and not _things.has(id):
			_things[id] = _thing(id)
		elif not kept(id) and _things.has(id):
			_things[id].queue_free()
			_things.erase(id)


static func figure(id: String) -> Node3D:
	var what := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"fish":
			var one := Node3D.new()
			one.add_child(FishKit.fish(what, 0.0))
			return one
		"flower" when Flowers.LANGUAGE[what][0] != "":
			return FlowersView.figure(what)
		"flower", "stone":
			var one := Node3D.new()
			var lump := MeshInstance3D.new()
			lump.mesh = CARGO.for_item(what, Factory.ITEMS[what].color)
			one.add_child(lump)
			return one
	return ShopInteriors.furnish((load("res://assets/sites/old_%s.glb" % id) as PackedScene).instantiate(), Transform3D(), 1, true)


## A small thing in its place, as large as that lets it be.
func _thing(id: String) -> Node3D:
	var kind := id.get_slice(":", 0)
	var it := figure(id)
	it.transform = shelf(id) * fit(it, ROOMS.get(kind, ROOM), kind)
	for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 16.0
		if kind in ["fish", "flower"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it)
	return it


## What makes it stand in the middle of `room`, and fill it. Fish and flowers are only a picture of themselves, and
## flat. It loses its walls: it isn't in anybody's way.
static func fit(it: Node3D, room: Vector3, kind: String) -> Transform3D:
	for body in it.find_children("*", "StaticBody3D", true, false):
		body.free()
	var box := AABB()
	for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		var own := mi.get_aabb()
		var n: Node3D = mi
		while n != it:
			own = n.transform * own
			n = n.get_parent()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var size := minf(room.x / box.size.x, room.y / box.size.y)
	var deep := minf(size, room.z / box.size.z)
	if not kind in ["fish", "flower"]:
		size = deep
	var middle := box.get_center()
	var foot := (room.y - box.size.y * size) / 2.0 if kind == "fish" else 0.0
	return Transform3D(Basis().scaled(Vector3(size, size, deep)), Vector3(-middle.x * size, foot - box.position.y * size, -middle.z * deep))


func hosts(npc: Node3D) -> bool:
	return npc == _thessaly


## She has said these; if it was the last of them, she writes.
func heard(said_: Array) -> Callable:
	StoryState.set_flag("keep_said:first")
	for one: Array in said_:
		StoryState.set_flag(one[0])
	return _write if to_write() else Callable()


func _write() -> void:
	StoryState.set_flag("keep_written")
	Music.moment("mystery", 42.0)
	page.emit(WRITTEN)
	said.emit(Keepsakes.give("toy_duck"))


## Whether what brings this one here is all there.
static func ready_for(who: String) -> bool:
	return GUESTS[who][0].all(func(what: String) -> bool: return kept(what) if not what.ends_with(":") else all().filter(func(id: String) -> bool: return id.begins_with(what)).all(kept))


## What a visitor says about it the first time; "" when it has been said.
func word_of(npc: Node3D) -> String:
	return GUESTS[npc.id][3] if _here.get(npc.id) == npc and GUESTS.has(npc.id) and not StoryState.has_flag("keep_word:" + npc.id) else ""


## Who comes this time: whoever hasn't said anything yet, or on some days one of the others, only to look.
func _guest() -> String:
	var able := GUESTS.keys().filter(func(who: String) -> bool: return ready_for(who) and _free(who))
	for who: String in able:
		if not StoryState.has_flag("keep_word:" + who):
			return who
	return able[Town.day() % able.size()] if not able.is_empty() and Town.day() % 3 == 0 and Town.hour() >= 9.0 and Town.hour() < 19.0 else ""


## A part that's full and hasn't been looked at together yet; "" for none.
static func due() -> String:
	for what: String in FULL:
		if not StoryState.has_flag("keep_full:" + what) and _of(what).all(kept):
			return what
	return ""


static func _npc(who: String) -> Node3D:
	for npc: Node3D in Engine.get_main_loop().get_nodes_in_group("npc"):
		if npc.id == who:
			return npc
	return null


## Not wanted anywhere else.
static func _free(who: String) -> bool:
	var npc := _npc(who)
	return npc != null and not npc._posed and not npc._in_talk and npc._with == null and not Together.helping(who) and Chapter.current().get("npc", "") != who and not Stories.due(who) and not Visits.guests.has(who) and Company.spot(who).is_empty()


func _come(who: String, at: Vector3, way: Vector3) -> void:
	var npc := _npc(who)
	npc.visible = true
	npc.wait_for(to_global(at), way)
	if who == "thessaly":
		_thessaly = npc
	else:
		_here[who] = npc


## Everybody together before a part of it that's full. They stay till she goes.
func _celebrate(what: String) -> void:
	StoryState.set_flag("keep_full:" + what)
	for who: String in FULL[what][1]:
		if _npc(who) == null:
			said.emit(Keepsakes.give(FULL[what][0]))
			return
	_scene_of = what
	player.visible = false
	main._scene.ended.connect(func() -> void:
		player.visible = true
		for who: String in FULL[what][1]:
			var npc := _npc(who)
			npc._bearing.held = ""
			npc._mood = "calm"
			npc.wait_for(npc.global_position, -npc.global_basis.z)
		said.emit(Keepsakes.give(FULL[what][0])), CONNECT_ONE_SHOT)
	main._play_scene("keep")


func _stage() -> void:
	for who: String in FULL[_scene_of][1]:
		_come(who, FULL[_scene_of][1][who][0], FULL[_scene_of][1][who][1])


func _feel(who: String, mood: String, gesture := "") -> void:
	var npc := _npc(who)
	npc._mood = mood
	npc._bearing.held = gesture


func shots() -> Array:
	var p := func(x: float, y: float, z: float) -> Vector3: return to_global(Vector3(x, y, z))
	var word := func(flower: String) -> String: return "“%s.”" % Flowers.LANGUAGE[flower][1]
	match _scene_of:
		"fish":
			return [
				{"from": p.call(0.9, 1.85, 2.3), "to": p.call(1.4, 1.75, 2.6), "look": p.call(2.9, 1.3, 5.0), "time": 4.6, "fov": 50.0, "at": 0.0, "act": _stage},
				{"from": p.call(3.95, 1.68, 5.06), "to": p.call(3.85, 1.66, 5.06), "look": p.call(3.0, 1.60, 4.15), "time": 6.6, "fov": 52.0, "words": [[0.6, "“%s.”" % Fishing.KINDS.lake_perch.name], [2.4, "“%s.”" % Fishing.KINDS.starscale.name], [4.4, "“%s?”" % Fishing.KINDS.river_chub.name]],
					"at": 0.4, "act": func() -> void:
						_feel("barnaby", "glad")
						_feel("orin", "glad")},
				{"from": p.call(2.1, 1.5, 4.55), "to": p.call(3.5, 1.35, 4.55), "look": p.call(2.1, 1.45, 5.27), "look_to": p.call(3.5, 1.3, 5.27), "time": 5.4, "fov": 40.0, "words": [[0.8, "“%s!”" % Fishing.KINDS.button_goldfish.name], [3.0, "“%s.”" % Fishing.KINDS.sleepy_loach.name]]},
				{"from": p.call(2.95, 1.66, 5.08), "to": p.call(2.95, 1.64, 5.02), "look": p.call(2.93, 1.54, 4.15), "time": 4.4, "fov": 62.0, "at": 0.2, "act": func() -> void:
					_feel("barnaby", "joy")
					_feel("orin", "joy")},
			]
		"flowers":
			return [
				{"from": p.call(2.4, 1.85, 2.6), "to": p.call(2.0, 1.75, 2.9), "look": p.call(0.0, 1.3, 5.0), "time": 4.6, "fov": 50.0, "at": 0.0, "act": func() -> void:
					_stage()
					_feel("thessaly", "calm", "letter")},
				{"from": p.call(1.45, 1.55, 5.0), "to": p.call(1.25, 1.52, 5.0), "look": p.call(-0.1, 1.38, 4.4), "time": 6.2, "fov": 40.0, "words": [[0.6, word.call("lavender")], [2.4, word.call("sunflower")], [4.2, word.call("rose")]]},
				{"from": p.call(0.65, 1.66, 4.3), "to": p.call(0.75, 1.25, 4.35), "look": p.call(0.55, 1.66, 5.27), "look_to": p.call(0.80, 1.14, 5.27), "time": 5.4, "fov": 40.0, "words": [[0.6, word.call("snowdrop")], [2.8, word.call("forget_me_not")]]},
				{"from": p.call(0.55, 1.55, 5.0), "to": p.call(0.35, 1.52, 5.0), "look": p.call(-0.85, 1.38, 4.3), "time": 4.6, "fov": 38.0, "words": [[0.8, word.call("blossom")]], "at": 0.6, "act": func() -> void:
					_feel("juniper", "joy")
					_feel("thessaly", "glad")},
			]
	return [
		{"from": p.call(2.9, 1.85, 4.6), "to": p.call(3.2, 1.75, 4.5), "look": p.call(5.7, 1.0, 3.2), "time": 4.6, "fov": 48.0, "at": 0.0, "act": _stage},
		{"from": p.call(5.85, 1.68, 4.85), "to": p.call(5.85, 1.66, 4.7), "look": p.call(5.1, 1.60, 3.35), "time": 4.4, "fov": 44.0, "at": 1.0, "act": _feel.bind("garrick", "sad")},
		{"from": p.call(5.80, 1.95, 1.95), "to": p.call(5.80, 1.88, 2.1), "look": p.call(5.50, 1.52, 3.25), "time": 5.2, "fov": 46.0, "at": 0.3, "act": _gloves.bind(true)},
		{"from": p.call(5.85, 1.66, 4.7), "to": p.call(5.85, 1.68, 4.85), "look": p.call(5.1, 1.60, 3.35), "time": 4.4, "fov": 44.0, "at": 0.0, "act": func() -> void:
			_gloves(false)
			_feel("garrick", "glad", "heart")},
	]


## His own, on the lid among the rest of the island for as long as it takes to think better of it.
func _gloves(there: bool) -> void:
	for old in find_children("Glove*", "Node3D", false, false):
		old.queue_free()
	if there:
		for k in 2:
			var one := figure("glove")
			one.name = "Glove%d" % k
			var lie := fit(one, Vector3(0.24, 0.30, 0.24), "glove")
			one.transform = CASE * Transform3D(Basis(Vector3.UP, 0.3 - 0.5 * k) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.08 + 0.17 * k, 1.44, 0.12)) * lie
			for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
				var hide := StandardMaterial3D.new()
				hide.albedo_color = Color("7a4f30")
				hide.roughness = 0.9
				mi.material_override = hide
			add_child(one)
		Sound.at("place", to_global(CASE.origin + Vector3(0, 1.4, 0)), -10.0)


## They come while nobody is looking, and go back to their day the same way.
func _fetch() -> void:
	var far := player.global_position.distance_to(to_global(HERS))
	if far > SEEN:
		if _thessaly and not _thessaly._in_talk:
			_thessaly.unpose()
			_thessaly = null
		for who: String in _here.keys():
			if not _here[who]._in_talk:
				_here[who].unpose()
				_here.erase(who)
		return
	if far > COMES or far < UNSEEN or absf(player.global_position.y - global_position.y) > 4.0 or Festival.is_open() or CountDay.is_open():
		return
	if _thessaly == null and not (brought().is_empty() and owed().is_empty()) and _free("thessaly") and _unseen("thessaly"):
		_come("thessaly", HERS, Vector3(-0.6, 0, -1))
	if _here.is_empty():
		var who := _guest()
		if who != "" and _unseen(who):
			_come(who, GUESTS[who][1], GUESTS[who][2])


func _unseen(who: String) -> bool:
	return _npc(who).global_position.distance_to(player.global_position) > UNSEEN


func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0 and player:
		_look = 0.4
		_fetch()
	var cam := get_viewport().get_camera_3d()
	visible = cam != null and cam.global_position.distance_to(global_position + Vector3(WIDE * 2.5, 1, 0)) < SEEN


## What there's a place for on one of the boards, or in one bay.
static func _of(who: String) -> Array:
	return OldThings.mine(who) if OldThings.WHO.has(who) else all().filter(func(id: String) -> bool: return id.begins_with(who.trim_suffix("s") + ":"))


func hint(who: String) -> String:
	if not brought().is_empty():
		return "E  Put what you've found on the shelves"
	return "E  Look closer" if _of(who).any(kept) else "E  Look at the empty shelves"


func use(who: String) -> void:
	if _flying > 0:
		return
	var new := brought()
	if new.is_empty() and to_write():
		_write()
		return
	if new.is_empty() and due() != "":
		_celebrate(due())
		return
	if new.is_empty():
		page.emit(_card(who))
		return
	said.emit("%s on the shelves" % ("1 thing goes" if new.size() == 1 else "%d things go" % new.size()))
	for k in new.size():
		StoryState.set_flag("kept:" + new[k])
		_bring(_things[new[k]], k * minf(APART, 4.0 / new.size()))


func _bring(it: Node3D, wait: float) -> void:
	var there := it.transform
	var from := to_local(player.global_position + Vector3(0, 1.1, 0))
	_flying += 1
	it.visible = false
	var fly := it.create_tween()
	fly.tween_interval(wait)
	fly.tween_callback(func() -> void: it.visible = true)
	fly.tween_method(func(u: float) -> void:
		var e := smoothstep(0.0, 1.0, u)
		it.transform = Transform3D(there.basis.scaled(Vector3.ONE * lerpf(0.35, 1.0, e)), from.lerp(there.origin, e) + Vector3(0, sin(e * PI) * 0.35, 0.25 * sin(e * PI))), 0.0, 1.0, FLIES)
	fly.tween_callback(func() -> void:
		it.transform = there
		Sound.at("tap", it.global_position, -14.0))
	fly.finished.connect(func() -> void:
		_flying -= 1
		if _flying > 0:
			return
		if _thessaly and not owed().is_empty():
			moved.emit(_thessaly)
		elif due() != "" and not player.controls_locked:
			_celebrate(due()))


## What stands in this bay, in her own words; and once all three are there, whose they were.
func _card(who: String) -> Array:
	if not OldThings.WHO.has(who):
		return _list(who)
	var mine := OldThings.mine(who)
	if mine.all(kept):
		return [OldThings.WHO[who].name, OldThings.WHO[who].note]
	var lines := []
	for id: String in mine:
		var about: Array = OldThings.ALL[id]
		lines.append("%s\n%s" % [about[1], about[3]] if kept(id) else "An empty cushion\nWhat belongs here is still lying somewhere in %s." % _land(about[2]))
	return ["Somebody's three things" if mine.any(kept) else "Nobody's yet", "\n\n".join(lines)]


## The same for fish, flowers and stones: what's there, and where to look for the others.
func _list(who: String) -> Array:
	var lines := []
	var places := []
	for id: String in _of(who):
		var what := id.get_slice(":", 1)
		var here := kept(id)
		var called := ""
		var about := ""
		var place := ""
		match who:
			"fish":
				called = Fishing.KINDS[what].name
				about = Fishing.KINDS[what].about
				place = Fishing.WATERS[Fishing.KINDS[what].water].name
			"flowers":
				called = "%s: %s" % [Factory.ITEMS[what].name, Flowers.LANGUAGE[what][1]]
				about = Flowers.LANGUAGE[what][3]
				place = _land(Flowers.LANGUAGE[what][0]) if Flowers.LANGUAGE[what][0] != "" else "a bed by a workshop" if what == "moonpetal" else _land(Factory.ITEMS[what].biome)
			"stones":
				called = Factory.ITEMS[what].name
				about = "From %s." % _land(Factory.ITEMS[what].biome)
				place = _land(Factory.ITEMS[what].biome)
		if here:
			lines.append("%s\n%s" % [called, about])
		elif not place in places:
			places.append(place)
	if not places.is_empty():
		lines.append("Still to be found\nThere's more in %s." % (places[0] if places.size() == 1 else ", ".join(places.slice(0, -1)) + " and " + places[-1]))
	return [{"fish": "Fish of the island", "flowers": "Flowers, and what they say", "stones": "What the lands are made of"}[who], "\n\n".join(lines)]


static func _land(id: String) -> String:
	var called: String = Biomes.LIST[id].name
	return called if id in ["lake", "reef", "frost", "elder"] else "the " + called
