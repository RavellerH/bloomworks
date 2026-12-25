class_name Settlers
extends Node3D
## People who came to Moonwell because it had begun to grow, and stayed. Each comes with a rank of the town
## (or with something in it), keeps their own hours, walks where they're going, and has a good deal to say (settler_words.gd).

const PACE := 1.45
const NEAR := 45.0                 # nearer than this they walk; further off, they've simply gone
## The flag that brings them, and by the hour: [from, where, which way they look, what they're doing ("" for
## indoors, behind that door)].
const DAYS := {
	"corwin": ["town:rank2", [[0, Vector3(-14.0, 6, -155.2), 0.4, ""], [8, Vector3(-9.0, 6, -145.4), 0.2, "ual/Idle_Talking"], [13, Vector3(5.6, 0, -80.0), -2.6, "ual/Idle"], [16, Vector3(-9.0, 6, -145.4), 0.2, "ual/Fixing_Kneeling"], [20, Vector3(-14.0, 6, -155.2), 0.4, ""]]],
	"mirelle": ["town:rank3", [[0, Vector3(-19.4, 0, -96.0), 1.2, ""], [9, Vector3(-9.6, 0, -84.0), 1.9, "ual/Idle"], [14, Vector3(5.0, 3, -116.0), -0.4, "ual/Idle_Talking"], [18, Vector3(-9.6, 0, -84.0), 1.9, "ual/Dance"], [22, Vector3(-19.4, 0, -96.0), 1.2, ""]]],
	"linnea": ["town:rank3", [[0, Vector3(19.4, 0, -100.0), -1.6, ""], [7, Vector3(-33.0, 0, -110.6), 3.0, "ual/Fixing_Kneeling"], [12, Vector3(9.4, 0, -84.4), -1.8, "ual/Idle"], [15, Vector3(17.0, 0, -103.5), -1.2, "ual/Fixing_Kneeling"], [20, Vector3(19.4, 0, -100.0), -1.6, ""]]],
	"sunniva": ["town:rank4", [[0, Vector3(-19.4, 0, -97.4), 1.4, ""], [8, Vector3(-10.4, 0, -90.6), 1.2, "ual/Idle_Talking"], [13, Vector3(-2.0, 0, -72.5), 0.2, "ual/Idle"], [17, Vector3(-10.4, 0, -90.6), 1.2, "ual/Idle"], [21, Vector3(-19.4, 0, -97.4), 1.4, ""]]],
	"dot": ["town:rank4", [[0, Vector3(-19.4, 0, -94.6), 1.4, ""], [9, Vector3(4.2, 0, -81.0), -2.2, "ual/Dance"], [12, Vector3(-12.8, 0, -91.4), 1.0, "ual/Idle_Talking"], [15, Vector3(7.8, 0, -92.4), -1.4, "ual/Dance"], [20, Vector3(-19.4, 0, -94.6), 1.4, ""]]],
	"dash": ["town:rank4", [[0, Vector3(-19.4, 0, -95.4), 1.4, ""], [9, Vector3(5.8, 0, -80.2), -2.5, "ual/Dance"], [12, Vector3(-11.8, 0, -90.2), 1.4, "ual/Idle_Talking"], [15, Vector3(8.4, 0, -90.8), -1.6, "ual/Idle"], [20, Vector3(-19.4, 0, -95.4), 1.4, ""]]],
}
var main: Node
var _here := {}                    # id -> SchoolPerson
var _way := {}                     # id -> where they still have to walk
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
	var out: Array = DAYS[id][1][0]
	for one: Array in DAYS[id][1]:
		if Town.hour() >= one[0]:
			out = one
	return out


func _come_and_go() -> void:
	for id: String in DAYS:
		var come: bool = StoryState.has_flag(DAYS[id][0])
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
		if _way.has(id) or it._talking:
			continue
		if it.position.distance_to(to[1]) > 0.6:
			var far_off: bool = away > NEAR or (cam.is_position_behind(it.global_position) and cam.is_position_behind(to[1]) and away > 9.0)
			if not far_off and absf(it.position.y - to[1].y) > 1.0:
				continue                 # not while she's looking: they'll go when she isn't
			if far_off:
				it.position = to[1]
				it.look(to[2])
				it.clip = _doing(to)
			else:
				var path: Array[Vector3] = [to[1]]
				_way[id] = Footpaths.round_things(it.position, path)
		elif it.clip != _doing(to):
			it.look(to[2])
			it.clip = _doing(to)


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
