class_name Admiral
extends Node3D
## A round fish in a captain's hat, who plays hide-and-seek with Pippa and Tobin at the bottom of
## Starfall Lake. He has five places. Coming close finds him, and off he goes to the next; a thread of
## bubbles gives him away. Once he has been found everywhere he is in no hurry any more.

signal said(text: String)

const FOUND := 2.9
const SPOTS := [Vector2(-136, 47), Vector2(-110.6, 41.4), Vector2(-107.5, -7.1), Vector2(-86, 40), Vector2(-136, 47)]
const LINES := ["Found him! The Admiral lifts his hat, and is gone", "Found him again! He pretends that he was only passing", "There he is, being a pearl. He wasn't a very good pearl", "Four! He goes round you twice to make you dizzy, and off",
	"Five. He doesn't dash away this time. He's having too good a day  ·  tell Pippa"]
const SPEED := 9.0

var player: CharacterBody3D
var _fish: Node3D
var _off := 0.0              # seconds left of dashing away
var _way := Vector3.ZERO
var _bubble := 0.0
var _t := 0.0


## How many times he has been found.
static func found() -> int:
	return range(1, SPOTS.size() + 1).filter(func(i: int) -> bool: return StoryState.has_flag("admiral_%d" % i)).size()


static func _place(i: int) -> Vector3:
	var p: Vector2 = SPOTS[mini(i, SPOTS.size() - 1)]
	return Vector3(p.x, Island.height(p.x, p.y) + 1.15, p.y)


func _ready() -> void:
	_fish = Node3D.new()
	add_child(_fish)
	var body: Node3D = (load("res://assets/sites/fish_round.glb") as PackedScene).instantiate()
	_fish.add_child(body)
	var skin := Deep._shader(WhiteGarden.SKIN)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = skin
		mi.set_instance_shader_parameter("tint", Color("ff8a5c"))
		mi.set_instance_shader_parameter("shine", 0.35)
	var hat: Node3D = (load("res://assets/characters/hats/tricorn.glb") as PackedScene).instantiate()
	hat.scale = Vector3.ONE * 0.62
	hat.position = Vector3(0, 0.135, 0.045)
	hat.rotation_degrees.x = 8.0
	_fish.add_child(hat)
	_fish.scale = Vector3.ONE * 1.6
	_fish.position = _place(found())
	Quests.changed.connect(_show)
	_show()


func _show() -> void:
	visible = Quests.is_active("pippa_admiral") or Quests.is_completed("pippa_admiral")
	set_process(visible)
	if _off <= 0.0:
		_fish.position = _place(found())


func _process(delta: float) -> void:
	_t += delta
	var her := player.global_position + Vector3(0, 0.9, 0)
	if her.distance_to(_fish.position) > 90.0 and _off <= 0.0:
		return
	var n := found()
	if _off > 0.0:
		_off -= delta
		_go(_fish.position + _way * SPEED * delta, delta)
		_fish.scale = Vector3.ONE * 1.6 * clampf(_off * 2.5, 0.01, 1.0)
		if _off <= 0.0:
			_fish.position = _place(n)
			_fish.scale = Vector3.ONE * 1.6
		return
	var home := _place(n)
	var near := her.distance_to(_fish.position)
	if n < SPOTS.size():
		if player.diving and near < FOUND:
			_catch(n)
			return
		_go(home + Vector3(sin(_t * 0.9) * 0.25, sin(_t * 1.7) * 0.10, cos(_t * 0.7) * 0.25), delta, her if near < 9.0 else Vector3.INF)
	elif player.diving and her.distance_to(home) < 26.0:   # round and round whoever comes to see him
		var a := _t * 0.9
		var to := her + Vector3(cos(a) * 1.9, 0.25 + sin(_t * 1.3) * 0.3, sin(a) * 1.9)
		to.y = clampf(to.y, Island.height(to.x, to.z) + 0.5, Deep.SEA - 0.6)
		_go(_fish.position.move_toward(to, delta * 5.0), delta)
	else:
		var a := _t * 0.5
		var to := home + Vector3(cos(a) * 2.6, sin(_t * 0.8) * 0.3, sin(a) * 2.6)
		_go(_fish.position.move_toward(to, delta * 2.0), delta)
	_bubble -= delta
	if _bubble <= 0.0 and near < 45.0:
		_bubble = 1.6
		player._light._burst(_fish.position + Vector3(0, 0.3, 0), Color("dff8ff"), 6, 0.12, 0.5, Vector3(0, 1.3, 0), 0.07)


func _go(to: Vector3, delta: float, look := Vector3.INF) -> void:
	var way := to - _fish.position if look == Vector3.INF else look - _fish.position
	_fish.position = to
	if Vector2(way.x, way.z).length() > 0.002:
		_fish.rotation.y = lerp_angle(_fish.rotation.y, atan2(way.x, way.z), 1.0 - exp(-7.0 * delta))
	_fish.rotation.z = sin(_t * 5.0) * 0.06


func _catch(n: int) -> void:
	StoryState.set_flag("admiral_%d" % (n + 1))
	Quests.changed.emit()
	player._light._burst(_fish.position, Color("dff8ff"), 26, 0.4, 1.6, Vector3(0, 1.0, 0), 0.09)
	Sound.at("squeak", _fish.position, -4.0, 0.1)
	if n + 1 < SPOTS.size():
		var next := _place(n + 1) - _fish.position
		_way = Vector3(next.x, 0.0, next.z).normalized() + Vector3(0, 0.12, 0)
		_off = 1.3
		said.emit("%s  ·  %s" % [LINES[n], Quests.clue("pippa_admiral")])
	else:
		Sound.play("found", -9.0)
		said.emit(LINES[n])
