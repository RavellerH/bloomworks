class_name KeepingRoom
extends Node3D
## The case in the castle's library where the oldest things on the island are kept (OldThings): a bay for each of the
## six people they belonged to, a shelf for each thing. Whatever has been found goes on at one touch, and can be
## looked at from then on. Nothing is taken from the bag, and nothing waits for it. Thessaly had it made: she writes
## when the first thing turns up, and is there when there's something to put away or something she has yet to say.

signal said(text: String)
signal page(content: Array)
signal moved(npc: Node3D)      # she has something to say about it

const AT := TownCastle.AT + Vector3(7.72, TownCastle.FLOOR, -TownCastle.DEEP + TownCastle.THICK + 0.31)
const WIDE := 1.02
const SHELVES := [0.555, 1.075, 1.595]      # the tops of the cushions
const ROOM := Vector3(0.44, 0.33, 0.24)     # what a thing has to fit in
const SEEN := 22.0
const FLIES := 0.9                          # seconds from her hand to the shelf
const APART := 0.22
const HERS := Vector3(5.5, 0.02, 1.25)      # where Thessaly stands
const COMES := 17.0            # metres from here at which she's sent for
const UNSEEN := 9.0            # but not from under the witch's nose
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
var _things := {}              # id -> the thing on its shelf
var _light: OmniLight3D
var _flying := 0
var _thessaly: Node3D          # while she's here
var _look := 0.0


static func kept(id: String) -> bool:
	return StoryState.has_flag("kept:" + id)


## Found, and not on a shelf yet.
static func brought() -> Array:
	return OldThings.ALL.keys().filter(func(id: String) -> bool: return OldThings.got(id) and not kept(id))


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


static func shelf(id: String) -> Vector3:
	var who: String = OldThings.ALL[id][0]
	return Vector3(OldThings.WHO.keys().find(who) * WIDE, SHELVES[2 - OldThings.mine(who).find(id)], 0.0)


func _ready() -> void:
	name = "KeepingRoom"
	position = AT
	for k in OldThings.WHO.size():
		var bay := PlazaLife.model("case", "keep")
		bay.position.x = k * WIDE
		add_child(bay)
		_ear(OldThings.WHO.keys()[k], k * WIDE)
	var wall := StaticBody3D.new()
	wall.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(WIDE * 6, 2.3, 0.42)
	shape.position = Vector3(WIDE * 2.5, 1.15, 0)
	wall.add_child(shape)
	add_child(wall)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffdca8")
	_light.light_energy = 0.7
	_light.omni_range = 4.5
	_light.position = Vector3(WIDE * 2.5, 2.1, 1.7)
	add_child(_light)
	StoryState.changed.connect(_sort_out)
	_sort_out()


func _ear(who: String, x: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "keep:" + who)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(WIDE, 2.3, 0.5)
	shape.position = Vector3(x, 1.15, 0)
	body.add_child(shape)
	add_child(body)


func _sort_out() -> void:
	for id: String in OldThings.ALL:
		if kept(id) and not _things.has(id):
			_things[id] = _thing(id)
		elif not kept(id) and _things.has(id):
			_things[id].queue_free()
			_things.erase(id)


## A small thing on its cushion, as large as the shelf lets it be, turned a little to one side.
func _thing(id: String) -> Node3D:
	var it := ShopInteriors.furnish((load("res://assets/sites/old_%s.glb" % id) as PackedScene).instantiate(), Transform3D(), 1, true)
	for body in it.find_children("*", "StaticBody3D", true, false):
		body.free()
	var box := AABB()
	for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		var own: AABB = mi.transform * mi.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var size := minf(minf(ROOM.x / box.size.x, ROOM.y / box.size.y), ROOM.z / box.size.z)
	var middle := box.get_center()
	it.transform = Transform3D(Basis().scaled(Vector3.ONE * size), shelf(id) - Vector3(middle.x, box.position.y, middle.z) * size)
	add_child(it)
	return it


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


## Thessaly comes while nobody is looking, and goes back to her day the same way.
func _fetch() -> void:
	var far := player.global_position.distance_to(to_global(HERS))
	if _thessaly:
		if far > SEEN and not _thessaly._in_talk:
			_thessaly.unpose()
			_thessaly = null
		return
	if far > COMES or far < UNSEEN or absf(player.global_position.y - global_position.y) > 4.0 or brought().is_empty() and owed().is_empty():
		return
	if Festival.is_open() or CountDay.is_open() or Together.helping("thessaly") or Chapter.current().get("npc", "") == "thessaly" or Stories.due("thessaly") or Visits.guests.has("thessaly") or not Company.spot("thessaly").is_empty():
		return
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == "thessaly" and not npc._posed and not npc._in_talk and npc._with == null and npc.global_position.distance_to(player.global_position) > UNSEEN:
			_thessaly = npc
			npc.visible = true
			npc.wait_for(to_global(HERS), Vector3(-0.6, 0, -1))


func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0 and player:
		_look = 0.4
		_fetch()
	var cam := get_viewport().get_camera_3d()
	visible = cam != null and cam.global_position.distance_to(global_position + Vector3(WIDE * 2.5, 1, 0)) < SEEN


func hint(who: String) -> String:
	if not brought().is_empty():
		return "E  Put what you've found on the shelves"
	return "E  Look closer" if OldThings.mine(who).any(kept) else "E  Look at the empty shelves"


func use(who: String) -> void:
	if _flying > 0:
		return
	var new := brought()
	if new.is_empty() and to_write():
		_write()
		return
	if new.is_empty():
		page.emit(_card(who))
		return
	said.emit("%s on the shelves" % ("1 thing goes" if new.size() == 1 else "%d things go" % new.size()))
	for k in new.size():
		StoryState.set_flag("kept:" + new[k])
		_bring(_things[new[k]], k * APART)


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
		if _flying == 0 and _thessaly and not owed().is_empty():
			moved.emit(_thessaly))


## What stands in this bay, in her own words; and once all three are there, whose they were.
func _card(who: String) -> Array:
	var mine := OldThings.mine(who)
	if mine.all(kept):
		return [OldThings.WHO[who].name, OldThings.WHO[who].note]
	var lines := []
	for id: String in mine:
		var about: Array = OldThings.ALL[id]
		lines.append("%s\n%s" % [about[1], about[3]] if kept(id) else "An empty cushion\nWhat belongs here is still lying somewhere in %s." % _land(about[2]))
	return ["Somebody's three things" if mine.any(kept) else "Nobody's yet", "\n\n".join(lines)]


static func _land(id: String) -> String:
	var called: String = Biomes.LIST[id].name
	return called if id in ["lake", "reef", "frost", "elder"] else "the " + called
