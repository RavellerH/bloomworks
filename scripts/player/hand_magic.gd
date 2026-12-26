class_name HandMagic
extends Node3D
## Making a thing or two without a machine: what goes into it comes out of her bag, goes round between her
## hands and turns into the other. For small amounts and faraway places; it asks for the same ingredients as a
## machine does and gives no more, and a machine goes on by itself while this doesn't. What two hands can
## manage grows with the story.

const CARGO := preload("res://scripts/factory/cargo_mesh.gd")
const SECONDS := 2.6
const MOST := 5
## How far up the recipes two hands reach -> the flag for it.
const REACH := [["", 1], ["chapter_2", 2], ["chapter_4", 3], ["chapter_6", 4]]

signal made(item: String, count: int)

var player: CharacterBody3D
var _item := ""
var _count := 0
var _t := 0.0
var _pieces: Array[Node3D] = []
var _whole: Node3D
var _light: OmniLight3D


static func reach() -> int:
	var out := 1
	for step: Array in REACH:
		if step[0] == "" or StoryState.has_flag(step[0]):
			out = maxi(out, step[1])
	return out


## Why it can't be done with two hands, or "". What's missing isn't a reason: that can be fetched.
static func why_not(item: String) -> String:
	var how := Factory.recipe_for(item)
	if how == "":
		return "It grows. It doesn't want making"
	if Factory.ITEMS[item].kind in ["key", "keepsake"]:
		return "Something like this wants a proper table, and some thought"
	if int(Factory.RECIPES[how].tier) > reach() and not Quests.wants(item):   # what somebody has asked her for, she can always manage
		return "It's more than two hands can hold together yet" if int(Factory.RECIPES[how].tier) <= 4 else "Only a machine is patient enough for this"
	return ""


## What `times` batches of it would take out of the bag, making whatever goes into it on the way, or {} if the
## bag hasn't enough for it.
static func cost(item: String, times: int) -> Dictionary:
	var bag := {}
	var spent := {}
	for id: String in Factory.totals:
		bag[id] = int(Factory.totals[id])
	return spent if _use(Factory.recipe_for(item), times, bag, spent, 0) else {}


static func _use(how: String, times: int, bag: Dictionary, spent: Dictionary, deep: int) -> bool:
	if deep > 5:
		return false
	for id: String in Factory.RECIPES[how]["in"]:
		var need := int(Factory.RECIPES[how]["in"][id]) * times
		var have := mini(int(bag.get(id, 0)), need)
		if have > 0:
			bag[id] = int(bag[id]) - have
			spent[id] = int(spent.get(id, 0)) + have
		if have == need:
			continue
		if why_not(id) != "":
			return false
		var under := Factory.recipe_for(id)
		var gives := int(Factory.RECIPES[under]["out"][id])
		var batches := ceili(float(need - have) / gives)
		if not _use(under, batches, bag, spent, deep + 1):
			return false
		bag[id] = int(bag.get(id, 0)) + batches * gives - (need - have)      # what's over goes back
		spent[id] = int(spent.get(id, 0)) - (batches * gives - (need - have))
	return true


static func can(item: String, times := 1) -> bool:
	return why_not(item) == "" and not cost(item, times).is_empty()


func busy() -> bool:
	return _item != ""


func begin(item: String, times: int) -> bool:
	if busy() or not can(item, times):
		return false
	var spend := cost(item, times)
	_item = item
	_count = int(Factory.RECIPES[Factory.recipe_for(item)]["out"][item]) * times
	_t = 0.0
	Factory.spend(spend)      # what was over from a batch is a negative cost, and comes back
	for id: String in spend:
		for k in clampi(int(spend[id]), 0, 5):
			_pieces.append(_thing(id))
	_whole = _thing(item)
	_whole.visible = false
	_light = OmniLight3D.new()
	_light.light_color = Color("ffd9a0")
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	add_child(_light)
	player.grace("conjure")
	Sound.play("lamp", -9.0, 0.9)
	return true


func _thing(id: String) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = CARGO.for_item(id, Factory.ITEMS[id].color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if not busy():
		return
	_t += delta
	var ahead: Vector3 = -player._model.global_basis.orthonormalized().z
	global_position = player.global_position + ahead * 0.46 + Vector3(0, 1.17, 0)
	var k := clampf(_t / SECONDS, 0.0, 1.0)
	for i in _pieces.size():
		var a := TAU * i / _pieces.size() + _t * lerpf(2.2, 9.0, k * k)
		var out := lerpf(0.04, 0.27, smoothstep(0.0, 0.16, k)) * (1.0 - smoothstep(0.62, 0.86, k))
		_pieces[i].position = Vector3(cos(a) * out, 0.05 * sin(_t * 3.0 + i) + 0.10 * (1.0 - k), sin(a) * out)
		_pieces[i].rotation = Vector3(_t * 1.3 + i, _t * 2.0, 0)
		_pieces[i].scale = Vector3.ONE * 0.24 * smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.70, 0.88, k))
	_light.light_energy = 1.0 * smoothstep(0.2, 0.84, k) * (1.0 - smoothstep(0.90, 1.0, k))
	if k > 0.82:
		if not _whole.visible:
			_whole.visible = true
			Sound.play("made", -6.0, 1.25)
		var up := smoothstep(0.82, 1.0, k)
		_whole.position = Vector3(0, 0.10 * up, 0)
		_whole.rotation.y = _t * 1.6
		_whole.scale = Vector3.ONE * 0.46 * sin(minf(up * 1.5, 1.0) * PI / 2.0)
	if _t > SECONDS + 0.55:
		var item := _item
		var count := _count
		_item = ""
		for c in get_children():
			c.queue_free()
		_pieces.clear()
		Factory.add_items(item, count)
		made.emit(item, count)
