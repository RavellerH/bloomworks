class_name Settlers
extends Node3D
## People who came to Moonwell because it had begun to grow, and stayed. Each comes with a rank of the town
## (or with something in it), keeps their own hours, walks where they're going, and has a good deal to say (settler_words.gd).

const PACE := 1.45
const GATE := Vector3(0.9, 0, -65.0)   # by the one gate there is
const NEAR := 45.0                 # nearer than this they walk; further off, they've simply gone
## The flag that brings them, and by the hour: [from, where, which way they look, what they're doing ("" for
## indoors, behind that door)].
const DAYS := {
	"corwin": ["town:rank2", [[0, Vector3(-14.0, 6, -155.2), 0.4, ""], [8, Vector3(-9.0, 6, -145.4), 0.2, "ual/Idle_Talking"], [13, Vector3(5.6, 0, -80.0), -2.6, "ual/Idle"], [14.5, Vector3(86.5, 10.6, -163.5), 2.4, "ual/Idle"], [16, Vector3(-9.0, 6, -145.4), 0.2, "ual/Fixing_Kneeling"], [20, Vector3(-14.0, 6, -155.2), 0.4, ""]]],
	"mirelle": ["town:rank3", [[0, Vector3(-19.4, 0, -96.0), 1.2, ""], [9, Vector3(-9.6, 0, -84.0), 1.9, "ual/Idle"], [14, Vector3(5.0, 3, -116.0), -0.4, "ual/Idle_Talking"], [18, Vector3(-9.6, 0, -84.0), 1.9, "ual/Dance"], [22, Vector3(-19.4, 0, -96.0), 1.2, ""]]],
	"linnea": ["town:rank3", [[0, Vector3(19.4, 0, -100.0), -1.6, ""], [7, Vector3(-33.0, 0, -110.6), 3.0, "ual/Fixing_Kneeling"], [9.5, Vector3(98.0, 9.9, -164.0), 0.6, "ual/Fixing_Kneeling"], [12, Vector3(9.4, 0, -84.4), -1.8, "ual/Idle"], [15, Vector3(17.0, 0, -103.5), -1.2, "ual/Fixing_Kneeling"], [20, Vector3(19.4, 0, -100.0), -1.6, ""]]],
	"sunniva": ["town:rank4", [[0, Vector3(-19.4, 0, -97.4), 1.4, ""], [8, Vector3(-10.4, 0, -90.6), 1.2, "ual/Idle_Talking"], [13, Vector3(-2.0, 0, -72.5), 0.2, "ual/Idle"], [17, Vector3(-10.4, 0, -90.6), 1.2, "ual/Idle"], [21, Vector3(-19.4, 0, -97.4), 1.4, ""]]],
	"dot": ["town:rank4", [[0, Vector3(-19.4, 0, -94.6), 1.4, ""], [9, Vector3(4.2, 0, -81.0), -2.2, "ual/Dance"], [12, Vector3(-12.8, 0, -91.4), 1.0, "ual/Idle_Talking"], [15, Vector3(7.8, 0, -92.4), -1.4, "ual/Dance"], [20, Vector3(-19.4, 0, -94.6), 1.4, ""]]],
	"dash": ["town:rank4", [[0, Vector3(-19.4, 0, -95.4), 1.4, ""], [9, Vector3(5.8, 0, -80.2), -2.5, "ual/Dance"], [12, Vector3(-11.8, 0, -90.2), 1.4, "ual/Idle_Talking"], [15, Vector3(8.4, 0, -90.8), -1.6, "ual/Idle"], [20, Vector3(-19.4, 0, -95.4), 1.4, ""]]],
	"pell": ["guide_done", [[0, Vector3(-19.4, 0, -98.6), 1.3, ""], [15.8, Vector3.ZERO, 0.7, "ual/Idle"], [19.5, Vector3(-19.4, 0, -98.6), 1.3, ""]]],      # out by the stall (Stall.beside)
}
## And once there's somewhere over the town, when they're up there: [from, till, where, facing, doing].
const UP := {
	"corwin": [10, 13, Vector3(-21.21, 153.20, -441.03), 0.9, "ual/Idle"],
	"mirelle": [16, 18, Vector3(4.00, 150.00, -467.00), 0.8, "ual/Idle_Talking"],
	"linnea": [15, 18.5, Vector3(-1.67, 154.00, -509.93), 2.0, "ual/Fixing_Kneeling"],
	"sunniva": [14, 17, Vector3(39.80, 151.80, -492.77), 1.0, "ual/Idle"],
	"dot": [13.5, 15, Vector3(-29.05, 152.60, -486.91), 2.0, "ual/Idle"],
	"dash": [13.5, 15, Vector3(-28.64, 152.60, -485.69), 2.4, "ual/Dance"],
}

var main: Node
var _here := {}                    # id -> SchoolPerson
var _way := {}                     # id -> where they still have to walk
var _fare := {}                    # id -> the stop they're bound for, by tram
var _day := 0
var _look := 0.0


func _ready() -> void:
	add_child(SettlerThings.new())


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		_another_day()
		_come_and_go()
	for id: String in _way:
		_walk(id, delta)


static func now(id: String) -> Array:
	var up: Array = UP.get(id, [99])
	if up[0] < 24 and StoryState.has_flag("town:high") and Town.hour() >= up[0] and Town.hour() < up[1]:
		return [up[0], up[2], up[3], up[4]]
	var out: Array = DAYS[id][1][0]
	for one: Array in DAYS[id][1]:
		if Town.hour() >= one[0]:
			out = one
	return out if out[1] != Vector3.ZERO else [out[0], Stall.beside(), out[2], out[3]]


func _come_and_go() -> void:
	for id: String in DAYS:
		var come: bool = StoryState.has_flag(DAYS[id][0]) and (id == "pell" or StoryState.has_flag("town:amabel"))
		if come and not _here.has(id):
			var one := SchoolPerson.new()
			one.id = id
			one.tag = "story"
			var at: Array = now(id)
			one.position = at[1]
			one.clip = _doing(at)
			add_child(one)
			one.look(at[2])
			_here[id] = one
		elif not come and _here.has(id):
			_get_out(id)
			_here[id].queue_free()
			_here.erase(id)
			_way.erase(id)
		if not _here.has(id):
			continue
		var it: SchoolPerson = _here[id]
		var cam := get_viewport().get_camera_3d()
		var away: float = cam.global_position.distance_to(it.global_position) if cam else 0.0
		var to: Array = now(id)
		var indoors: bool = to[3] == "" and not _way.has(id) and it.position.distance_to(to[1]) < 0.7
		it.visible = away < 95.0 and not indoors
		it.collision_layer = 0 if indoors else 3
		if _fare.has(id):
			_ride(id, far(away, it, to, cam))
			continue
		if _way.has(id) or it._talking:
			continue
		if it.position.distance_to(to[1]) > 0.6:
			var far_off := far(away, it, to, cam)
			if not far_off and PetalTram.running() and stop_by(it.position) != stop_by(to[1]):
				_fare[id] = stop_by(to[1])
				continue
			if not far_off and absf(it.position.y - to[1].y) > 1.0:
				continue                 # not while she's looking: they'll go when she isn't
			if far_off:
				it.position = to[1]
				it.look(to[2])
				it.clip = _doing(to)
			else:
				var path: Array[Vector3] = [to[1]]
				if (it.position.z > GATE.z) != (to[1].z > GATE.z):
					path.push_front(GATE)
				_way[id] = Footpaths.round_things(it.position, path)
		elif it.clip != _doing(to):
			it.look(to[2])
			it.clip = _doing(to)


func far(away: float, it: Node3D, to: Array, cam: Camera3D) -> bool:
	if cam == null:
		return true
	var off := cam.global_position.distance_to(to[1])
	return (away > NEAR and off > NEAR) or (cam.is_position_behind(it.global_position) and cam.is_position_behind(to[1]) and minf(away, off) > 9.0)


## The tram stop for a place: the town's, the one by the cable car, or the one above.
static func stop_by(p: Vector3) -> int:
	return 2 if p.y > 120.0 else 1 if p.distance_to(PetalTram.STOPS[1]) < 45.0 else 0


## Somewhere of their own on the platform to stand and wait.
static func _elbow(id: String) -> Vector3:
	var a := (id.hash() % 100) / 100.0 * 2.6 - 1.3
	return Vector3(cos(a) * 1.5, 0, sin(a) * 1.5)


## Waiting for it, in it, and out at the other end.
func _ride(id: String, unseen: bool) -> void:
	var it: SchoolPerson = _here[id]
	var tram: PetalTram = main.build.skyworks.tram
	if unseen:
		_get_out(id)
		return
	if _way.has(id):
		return
	var from := stop_by(it.position)
	if it._seat == INF:
		_fare[id] = stop_by(now(id)[1])            # it's got late, and they've somewhere else to be
		if from == _fare[id]:
			_fare.erase(id)
			return
		var car := tram.waiting(from, _fare[id])
		if it.position.distance_to(PetalTram.STOPS[from]) > 3.5:
			var way: Array[Vector3] = [PetalTram.STOPS[from] + _elbow(id)]
			_way[id] = Footpaths.round_things(it.position, way) if from == 0 else way
			return
		it.clip = &"ual/Idle"
		if car >= 0 and not it._talking and tram.take(it, car):
			it.sit(0.58)
		return
	if tram.stop_of(it) == _fare[id]:
		var out: Vector3 = PetalTram.STOPS[_fare[id]] + _elbow(id)
		_get_out(id)
		it.position = out


func _get_out(id: String) -> void:
	_fare.erase(id)
	if _here.has(id) and is_instance_valid(_here[id]):
		main.build.skyworks.tram.put_out(_here[id])
		_here[id].sit(INF)


static func _doing(at: Array) -> StringName:
	return StringName(at[3]) if at[3] != "" else &"ual/Idle"


func _walk(id: String, delta: float) -> void:
	var it: SchoolPerson = _here[id]
	if it._talking:
		it.clip = &"ual/Idle"
		return
	var path: Array = _way[id]
	if path.is_empty():
		_way.erase(id)
		var to: Array = now(id)
		it.look(to[2])
		it.clip = _doing(to)
		return
	var off: Vector3 = (path[0] - it.position).slide(Vector3.UP)
	if off.length() < 0.2:
		path.pop_front()
		return
	it.clip = &"ual/Walk"
	var way := off.normalized()
	it.position += way * minf(PACE * delta, off.length())
	it.position.y = lerpf(it.position.y, _floor(it.position), 1.0 - exp(-10.0 * delta))
	it.look(atan2(way.x, way.z))


func hint(id: String) -> String:
	return "E  Talk to %s" % ("Dot, or Dash" if id in ["dot", "dash"] else str(SchoolFolk.WHO[id].name).get_slice(" ", 0))


func talk(id: String) -> void:
	main.get_node("Talks").begin(_here[id])


## One new thing a day from each of them.
func _another_day() -> void:
	if _day == Town.day():
		return
	_day = Town.day()
	for id: String in DAYS:
		SchoolFolk._said.erase(id)


## How high the ground is there, or a tram stop, if it's one of those.
static func _floor(p: Vector3) -> float:
	for stop: Vector3 in PetalTram.STOPS:
		var off := Vector2(p.x - stop.x, p.z - stop.z).length()
		if off < 3.6 and absf(p.y - stop.y) < 3.0:
			return stop.y + PetalTram.TOP * (1.0 - smoothstep(2.9, 3.6, off))
	return p.y if p.y > 120.0 else Town._surface(p.x, p.z) if stop_by(p) == 0 else Island.height(p.x, p.z)
