class_name RowBoat
extends StaticBody3D
## The boat at the end of the jetty. She sits down in it and it rows itself, once round Starfall Lake and home again;
## E in the middle of the lake has it turn back the shorter way.

const PACE := 2.7
const ROUND := 26.0
const STROKE := 2.6
const SEAT := Vector3(0, -0.02, -1.30)
const HIPS := Vector3(0, 0.47, -1.33)

var main: Node
var aboard := false
var _out := false              # out on the water, with or without her
var _along := 0.0
var _bound := 1.0
var _hurry := 1.0
var _way := Curve3D.new()
var _berth := Vector3.ZERO
var _heading := 0.0            # as it lies at the jetty
var _landing := Vector3.ZERO
var _oars: Array[Node3D] = []
var _beat := 0.0
var _body: Node3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	set_meta("story", "place:boat.row")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.4, 0.7, 3.9)
	shape.position.y = 0.2
	add_child(shape)
	_body = Node3D.new()
	add_child(_body)
	var hull := MeshInstance3D.new()
	hull.mesh = BoatHouse.boat()
	hull.material_override = Palette.craft()
	hull.visibility_range_end = 220.0
	_body.add_child(hull)
	for s: float in [-1.0, 1.0]:
		var pin := Node3D.new()
		pin.position = Vector3(s * 0.70, 0.46, -0.04)
		pin.rotation.y = 0.0 if s > 0.0 else PI
		_body.add_child(pin)
		var oar := GatheringView._joined(BoatHouse.oar())
		oar.visibility_range_end = 90.0
		pin.add_child(oar)
		_oars.append(oar)
	set_process_input(true)


## Ties it up beside the jetty of a boathouse that stands at `g`, whose planks are at `deck`.
func moor(g: Transform3D, deck: float) -> void:
	var ahead := g.basis.z.normalized()
	var side := g.basis.x.normalized()
	_berth = g * Vector3(-2.0, 0, BoatHouse.END - 1.9)
	_berth.y = Island.SEA_LEVEL
	_landing = g * Vector3(-0.35, deck + 0.05, BoatHouse.END - 1.9)
	_heading = atan2(ahead.x, ahead.z)
	var mid := Vector3(Island.LAKE[0].x, Island.SEA_LEVEL, Island.LAKE[0].y)
	var from := atan2(_berth.z - mid.z, _berth.x - mid.x)
	var points := [_berth, _berth + ahead * 6.0 - side * 1.0]
	for k in 17:
		var a := from + deg_to_rad(30.0 + k * 18.75)
		points.append(mid + Vector3(cos(a), 0, sin(a)) * ROUND)
	points.append_array([_berth + ahead * 7.0 - side * 2.6, _berth])
	if (points[2] - points[1]).dot(side) > 0.0:         # away from the jetty first, not across the end of it
		var turned := points.slice(2, 19)
		turned.reverse()
		points = points.slice(0, 2) + turned + points.slice(19)
	_way.clear_points()
	for i in points.size():
		var bend: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_way.add_point(points[i], -bend, bend)
	_home()


func _home() -> void:
	_out = false
	_along = 0.0
	_bound = 1.0
	_hurry = 1.0
	global_position = _berth
	rotation.y = _heading


func use() -> void:
	if aboard or _out:
		return
	aboard = true
	_out = true
	var player: CharacterBody3D = main.player
	player.rest("sit", to_global(SEAT + Vector3(0, 0.13, 0)), rotation.y + PI, to_global(HIPS + Vector3(0, 0.13, 0)))
	player.hold(self)
	Sound.at("mount", global_position, -12.0)
	main.build.say("Once round the lake. E, to turn back")


func hint() -> String:
	return "" if aboard else "It's on its way back" if _out else "E  Get in the boat   ·   once round the lake"


func _input(event: InputEvent) -> void:
	if not aboard or not event.is_action_pressed("interact") or event.is_echo() or main.player.controls_locked:
		return
	get_viewport().set_input_as_handled()
	if _hurry == 1.0:
		_turn_back()
		main.build.say("Back to the jetty")


func _turn_back() -> void:
	_hurry = 1.9
	_bound = -1.0 if _along < _way.get_baked_length() * 0.5 else 1.0


func _physics_process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_body.position.y = 0.13 + 0.02 * sin(t * 1.1)
	_body.rotation = Vector3(0.012 * sin(t * 0.9), 0, 0.022 * sin(t * 1.3 + 1.0))
	if not _out:
		rotation.y = lerp_angle(rotation.y, _heading, 1.0 - exp(-0.8 * delta))
		for i in 2:
			_oars[i].rotation = _oars[i].rotation.lerp(Vector3(0, (-1.25 if i == 0 else 1.25), 0.16), 1.0 - exp(-2.0 * delta))
		return
	var long := _way.get_baked_length()
	var ease_in := clampf(minf(_along, long - _along) / 5.0 + 0.16, 0.16, 1.0)
	var pull := 0.86 + 0.22 * maxf(sin(_beat * TAU), 0.0)
	_along += PACE * _hurry * ease_in * pull * _bound * delta
	if _along >= long or _along <= 0.0 and _bound < 0.0:
		_land()
		return
	_along = maxf(_along, 0.0)
	var was := rotation.y
	global_position = _way.sample_baked(_along, true)
	var next := _way.sample_baked(clampf(_along + 1.2 * _bound, 0.0, long), true)
	var to := next - global_position
	if to.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-1.4 * _hurry * delta))
	var last := _beat
	_beat = fposmod(_beat + delta / STROKE * _hurry, 1.0)
	if _beat < last and global_position.distance_to(main.player.global_position) < 40.0:
		Sound.at("paddle", global_position, -13.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_oars[i].rotation = Vector3(0, s * 0.62 * cos(_beat * TAU), -0.17 * maxf(sin(_beat * TAU), 0.0) + 0.20 * maxf(-sin(_beat * TAU), 0.0))
	if not aboard:
		return
	var player: CharacterBody3D = main.player
	if player.resting == "":                    # off on her broom, or over the side: it finds its own way home
		aboard = false
		player.hold(null)
		_turn_back()
		return
	player.global_position = to_global(SEAT + Vector3(0, _body.position.y, 0))
	player._model.rotation.y = rotation.y + PI
	player._yaw.rotation.y += wrapf(rotation.y - was, -PI, PI)


func _land() -> void:
	var heading := rotation.y
	_home()
	rotation.y = heading
	if aboard:
		aboard = false
		main.player.hold(null)
		main.player.leave(_landing)
