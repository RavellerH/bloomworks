class_name Happenings
extends Node3D
## Small things that go on in Moonwell by themselves: somebody has a kite up, somebody has dropped their apples. Two of
## them a day, at their own hours, never announced and nothing given for them. She can walk past, or stop and join in
## for a moment. They come and go while nobody's looking, and stay away in the rain and when a festival is being hung.

const UNSEEN := 27.0
const HEARD := 7.0
## ground: no two on the same one in a day. people: [where from the middle, which way they look, what they do, years].
const ALL := {
	"kite": {"ground": "west", "at": Vector3(-20.5, 0, -84.5), "from": 10.0, "till": 17.8, "touch": Vector3(0, 0.9, 0),
		"people": [[Vector3(0.25, 0, 0), Vector3(1, 0, 0.25), "idle", "c"], [Vector3(-1.6, 0, 1.1), Vector3(1, 0, -0.4), "idle", "a"]],
		"talk": ["“Let it out a bit!” “I AM letting it out!”", "“It pulls! It really pulls!”", "“Whose turn is it?” “Still mine”"]},
	"butterfly": {"ground": "west", "at": Vector3(-20.0, 0, -85.0), "from": 9.5, "till": 17.0, "touch": Vector3.ZERO,
		"people": [[Vector3(1.8, 0, 0), Vector3(0, 0, 1), "idle", "c"], [Vector3(-1.6, 0, 0.8), Vector3(0, 0, -1), "idle", "c"]],
		"talk": ["“It went that way!” “It went BOTH ways!”", "“Don't catch it. Only nearly catch it”", "“I think it's playing too”"]},
	"bubbles": {"ground": "east", "at": Vector3(18.5, 0, -85.0), "from": 9.0, "till": 17.4, "touch": Vector3(0, 0.6, 0.55),
		"people": [[Vector3(0, 0, -0.1), Vector3(0, 0, 1), "kneel", "a"], [Vector3(1.0, 0, 2.3), Vector3(-0.4, 0, -1), "idle", "c"], [Vector3(-0.9, 0, 2.1), Vector3(0.4, 0, -1), "idle", "c"]],
		"talk": ["“That one's got the whole castle in it!”", "“Slowly. You have to breathe out slowly”", "“Nobody pop the big one.” Somebody pops the big one"]},
	"apples": {"ground": "steps", "at": Vector3(9.9, 0, -100.9), "from": 8.0, "till": 16.5, "touch": Vector3(0, 0.3, 0.55),
		"people": [[Vector3(0, 0, -0.35), Vector3(0, 0, 1), "kneel", "a"]],
		"talk": ["“Seven, eight... there was one more, I'm sure there was”", "“It was a very good basket until a moment ago”"]},
	"cards": {"ground": "upper", "at": Vector3(13.0, 3, -125.0), "from": 13.5, "till": 20.8, "touch": Vector3(0, 0.85, 0),
		"people": [[Vector3(-0.98, 0, 0), Vector3(1, 0, 0), "sit", "o"], [Vector3(0.98, 0, 0), Vector3(-1, 0, 0), "sit", "o"]],
		"talk": ["“You always say that when you're losing.” “I always say it”", "“Is that allowed?” “It is now”", "“One more, and then I really must go home”"]},
	"painter": {"ground": "view", "at": Vector3(-24.0, 3, -129.0), "from": 8.5, "till": 17.6, "touch": Vector3(0.0, 1.25, 0.72),
		"people": [[Vector3(0, 0, -0.1), Vector3(0, 0, 1), "idle", "a"]],
		"talk": ["“It's the roofs. I can never get the roofs”", "“Don't look yet.” You've already looked", "“The light was better a minute ago. It's always better a minute ago”"]},
}
const CARDS := [
	"“The cat! That's a nap, that is. It's always a nap”", "“Rooftops. That means somebody in town is thinking of you”", "“Flowers. Something that you planted is doing well”",
	"“The hat! Well, that one's you. We didn't even need the card”", "“The teacup. It says sit down for a minute. The card says so, not me”", "“The island. You'll go a long way up, and come back hungry”",
]

var main: Node
var stages := {}            # id -> what's there now
var _tick := 0.4
var _line := 5.0
var _said := 0
var _tidied := -1           # the day on which the apples were picked up


static func today(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 3
	var ids := ALL.keys()
	for k in range(ids.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var was: String = ids[k]
		ids[k] = ids[j]
		ids[j] = was
	var out := [ids[0]]
	for id: String in ids:
		if out.size() < 2 and ALL[id].ground != ALL[out[0]].ground:
			out.append(id)
	return out


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.7
		_look_round()
	_listen(delta)
	for stage: Stage in stages.values():                     # who has got where they belong stays there
		stage.age += delta
		for one: Node3D in stage.folk:
			if stage.age > 1.5 and one.spots.size() == 1 and one._settled and (one._sitting >= 0 or one.spots[0][2] != "sit"):
				one._wait = 9.0


func _look_round() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var about := today(Town.day())
	var dry: bool = Weather.amount("rain") < 0.3 and not Festival.hanging() and not Festival.today()
	for id: String in ALL:
		var h := Town.hour()
		var on: bool = dry and id in about and h >= ALL[id].from and h < ALL[id].till and not (id == "apples" and _tidied == Town.day())
		if on == stages.has(id) or cam.global_position.distance_to(ALL[id].at) < UNSEEN:
			continue
		if on:
			raise(id)
		else:
			stages[id].queue_free()
			stages.erase(id)


## Puts it there, unless something has been built in the way.
func raise(id: String) -> bool:
	var at: Vector3 = ALL[id].at
	var space := get_world_3d().direct_space_state
	var around := PhysicsShapeQueryParameters3D.new()
	around.shape = CylinderShape3D.new()
	around.shape.radius = 1.7
	around.shape.height = 1.4
	around.transform = Transform3D(Basis(), at + Vector3(0, 1.1, 0))
	around.collision_mask = 1
	if not space.intersect_shape(around, 1).is_empty():
		return false
	var stage: Stage = {"kite": Kite, "butterfly": Butterfly, "bubbles": Bubbles, "apples": Apples, "cards": Cards, "painter": Painter}[id].new()
	stage.main = main
	stage.id = id
	stage.position = at
	add_child(stage)
	stages[id] = stage
	return true


func _listen(delta: float) -> void:
	for id: String in stages:
		if main.player.global_position.distance_to(ALL[id].at) > HEARD or main.player.controls_locked and main.player.resting == "":
			continue
		_line -= delta
		if _line <= 0.0:
			_line = 18.0
			_said += 1
			main.build.say(ALL[id].talk[_said % ALL[id].talk.size()])


func hint(id: String) -> String:
	return stages[id].hint() if stages.has(id) else ""


func use(id: String) -> void:
	if stages.has(id) and stages[id].use():
		main.player.grace("wave")
		_line = maxf(_line, 9.0)
		if id == "apples":
			_tidied = Town.day()


## Somebody of those years; for a stool, somebody in trousers with nothing on their lap, and not the double of
## whoever sits across.
static func who(from: int, years: String, seated: bool, across := -1) -> int:
	var s := LaneView._seed(from, years)
	while seated:
		var one := _body(s)
		var a := RandomNumberGenerator.new()
		a.seed = s + 23
		a.randf()
		if not one in Gait.GOWNS and not GatheringView.FOLK.WITH[one][a.randi() % GatheringView.FOLK.WITH[one].size()] in ["Bag", "Apron"] and (across < 0 or _body(across) != one):
			break
		s = LaneView._seed(s + 1, years)
	return s


static func _body(of: int) -> String:
	var a := RandomNumberGenerator.new()
	a.seed = of
	return GatheringView.FOLK.BODIES[a.randi() % GatheringView.FOLK.BODIES.size()]


static func _paint(on: Node3D, st: SurfaceTool, far := 60.0) -> MeshInstance3D:
	return GatheringView._thing(on, st.commit(), TownGrowth._material(TownKit.PAINT), Vector3.ZERO, far)


static func _begun() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	return st


class Stage extends Node3D:
	var main: Node
	var id := ""
	var folk: Array[Node3D] = []
	var body: StaticBody3D
	var t := 0.0
	var age := 0.0

	func _ready() -> void:
		var what: Dictionary = Happenings.ALL[id]
		for k in what.people.size():
			var who: Array = what.people[k]
			var one := GatheringView.FOLK.new()
			var foot: Vector3 = global_position + who[0]
			foot.y = floor_at(foot)
			one.spots = _spots(k, [foot, who[1].normalized(), who[2]])
			one.seed_value = Happenings.who(5200 + Happenings.ALL.keys().find(id) * 700 + k * 130 + Town.day() % 5 * 41, who[3], who[2] == "sit", folk[0].seed_value if k > 0 else -1)
			one.own_hours = true
			one.top_level = true
			add_child(one)
			one.global_position = foot
			one._wait = 0.0
			one._model.rotation.y = atan2(-who[1].x, -who[1].z)
			folk.append(one)
		body = StaticBody3D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		body.set_meta("story", "happen:" + id)
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.55
		body.add_child(shape)
		body.position = what.touch
		add_child(body)
		_dress()

	func _spots(_k: int, own: Array) -> Array:
		return [own]

	func floor_at(p: Vector3) -> float:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, position.y + 1.6, p.z), Vector3(p.x, position.y - 1.6, p.z), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		return position.y if hit.is_empty() else hit.position.y

	func _low(x: float, z: float) -> float:
		return floor_at(position + Vector3(x, 0, z)) - position.y

	func _firm(size: Vector3, at: Vector3) -> void:
		var it := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		it.add_child(shape)
		it.position = at
		add_child(it)

	func _dress() -> void:
		pass

	func hint() -> String:
		return ""

	func use() -> bool:
		return false


class Kite extends Stage:
	var _kite: Node3D
	var _tail: Array[MeshInstance3D] = []
	var _string: MeshInstance3D
	var _wind := -1.0

	func _dress() -> void:
		_kite = Node3D.new()
		add_child(_kite)
		var st := Happenings._begun()
		var dye := [Color("e58fa8"), Color("fff0d8"), Color("8a6bbd"), Color("ffd28a")]
		var tips := [Vector3(0, 0.62, 0), Vector3(0.46, 0.12, 0.05), Vector3(0, -0.78, 0), Vector3(-0.46, 0.12, 0.05)]
		for k in 4:
			for face: float in [-1.0, 1.0]:
				TownKit.tri(st, Vector3(0, 0.12, -0.05 + face * 0.004), tips[k], tips[(k + 1) % 4], Vector3(0, 0, face), dye[k])
		TownKit.tube(st, tips[0], tips[2], 0.010, 0.010, Color("8a5a3c"), 5)
		TownKit.tube(st, tips[1], tips[3], 0.010, 0.010, Color("8a5a3c"), 5)
		Happenings._paint(_kite, st, 140.0)
		for k in 6:
			var bow := Happenings._begun()
			for s: float in [-1.0, 1.0]:
				for face: float in [-1.0, 1.0]:
					TownKit.tri(bow, Vector3.ZERO, Vector3(s * 0.21, 0.10, 0), Vector3(s * 0.21, -0.10, 0), Vector3(0, 0, face), dye[k % 4])
			TownKit.tube(bow, Vector3.ZERO, Vector3(0, 0.48, 0), 0.006, 0.005, Color("8a5a3c"), 4)
			var one := Happenings._paint(self, bow, 110.0)
			_tail.append(one)
		var line := Happenings._begun()
		TownKit.tube(line, Vector3.ZERO, Vector3(0, 0, -1), 0.006, 0.006, Color("f4ead6"), 4)
		_string = Happenings._paint(self, line, 60.0)
		_string.extra_cull_margin = 20.0

	func hint() -> String:
		return "E  Send the kite some wind"

	func use() -> bool:
		if _wind >= 0.0:
			return false
		_wind = 0.0
		Sound.at("spell", global_position + Vector3(0, 2, 0), -12.0)
		return true

	func _process(delta: float) -> void:
		t += delta
		var up := 0.0
		if _wind >= 0.0:
			_wind += delta
			up = smoothstep(0.0, 1.5, _wind) * (1.0 - smoothstep(6.5, 9.0, _wind))
			if _wind > 9.0:
				_wind = -1.0
		var was := _kite.position
		var turn := maxf(_wind, 0.0) * 2.6
		_kite.position = Vector3(3.8 + 1.4 * sin(t * 0.31), 10.6 + 0.9 * sin(t * 0.7) + 2.6 * up, 1.0 + 1.1 * cos(t * 0.23)) + Vector3(sin(turn), 1.0 - cos(turn), 0.0) * 1.7 * up
		var lean := clampf((_kite.position.x - was.x) / maxf(delta, 0.001) * 0.16, -1.0, 1.0)
		var hand := to_local(folk[0].global_position) + Vector3(0.24, 0.92, 0.12)
		_kite.basis = Basis.looking_at((hand + Vector3(0, 3.5, 0) - _kite.position).normalized()) * Basis(Vector3.BACK, lean + 0.08 * sin(t * 2.3) + turn * up) * Basis.from_scale(Vector3.ONE * 1.8)
		var far := _kite.position + _kite.basis * Vector3(0, 0.1, 0) - hand
		_string.transform = Transform3D(Basis.looking_at(far.normalized()).scaled_local(Vector3(1, 1, far.length())), hand)
		var last := _kite.position + _kite.basis * Vector3(0, -0.78, 0)
		for k in 6:
			var next := last + (Vector3(0.10 * sin(t * 3.1 - k * 0.8), -0.44, 0.12 * cos(t * 2.4 - k * 0.7)) + (was - _kite.position) / maxf(delta, 0.001) * 0.03).limit_length(0.48)
			_tail[k].position = next
			var way := (last - next).normalized()
			var side := way.cross(Vector3.BACK).normalized()
			_tail[k].basis = Basis(side, way, side.cross(way))
			last = next


class Butterfly extends Stage:
	var _it: Node3D
	var _wings: Array[Node3D] = []
	var _hand := -1.0

	func _spots(k: int, own: Array) -> Array:
		var out := []
		for j in 7:
			var a := TAU * j / 7.0 + k * 0.45
			var p := global_position + Vector3(cos(a), 0, sin(a)) * (2.3 if k == 0 else 1.4)
			p.y = floor_at(p)
			out.append([p, Vector3(-sin(a), 0, cos(a)), own[2]])
		return out

	func _dress() -> void:
		for one: Node3D in folk:                      # at a run
			one._pace *= 1.7
			one._step *= 1.7
		_it = Node3D.new()
		add_child(_it)
		for s: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			_it.add_child(wing)
			_wings.append(wing)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			TownKit.kind(st, TownKit.GLOW)
			for part: Array in [[Vector3(s * 0.055, 0, -0.035), 0.060, 0.045, Color("9fc6ff")], [Vector3(s * 0.042, 0, 0.032), 0.042, 0.035, Color("d8b8ff")]]:
				for k in 10:
					var a := TAU * k / 10.0
					var b := TAU * (k + 1) / 10.0
					for face: float in [-1.0, 1.0]:
						TownKit.tri(st, part[0] + Vector3(0, face * 0.001, 0), part[0] + Vector3(cos(a) * part[1], face * 0.001, sin(a) * part[2]), part[0] + Vector3(cos(b) * part[1], face * 0.001, sin(b) * part[2]), Vector3(0, face, 0), part[3])
			Happenings._paint(wing, st, 45.0)
		var mid := Happenings._begun()
		TownKit.tube(mid, Vector3(0, 0, -0.05), Vector3(0, 0, 0.06), 0.008, 0.005, Color("4a3a56"), 6)
		Happenings._paint(_it, mid, 30.0)
		_it.scale = Vector3.ONE * 1.5
		_it.position = Vector3(0, 1.3, 0)

	func hint() -> String:
		return "" if _hand >= 0.0 else "E  Hold out your hand"

	func use() -> bool:
		if _hand >= 0.0:
			return false
		_hand = 0.0
		Sound.at("ding", _it.global_position, -20.0, 0.1)
		return true

	func _process(delta: float) -> void:
		t += delta
		var to := position + Vector3(cos(t * 0.8) * 1.9 + 0.5 * sin(t * 2.1), 1.35 + 0.30 * sin(t * 1.7), sin(t * 0.8) * 1.9 + 0.4 * cos(t * 1.9))
		var still := 0.0
		if _hand >= 0.0:
			_hand += delta
			var she: Node3D = main.player
			still = smoothstep(0.0, 1.0, _hand) * (1.0 - smoothstep(6.0, 7.0, _hand))
			to = to.lerp(she.global_position + Vector3(0, 1.72, 0), still)
			if _hand - delta < 1.6 and _hand >= 1.6:
				main.build.say("“It's sitting on your hat! Don't move!”")
			if _hand > 7.0:
				_hand = -1.0
		var was := _it.global_position
		_it.global_position = was.lerp(to, 1.0 - exp(-4.0 * delta))
		var go := _it.global_position - was
		go.y = 0.0
		if go.length() > 0.002:
			_it.rotation.y = lerp_angle(_it.rotation.y, atan2(-go.x, -go.z), 1.0 - exp(-6.0 * delta))
		var flap := absf(sin(t * lerpf(9.0, 1.3, still))) * 1.15
		_wings[0].rotation.z = -flap
		_wings[1].rotation.z = flap
		body.global_position = _it.global_position
		for one: Node3D in folk:
			one._wait = minf(one._wait, 0.5)


class Bubbles extends Stage:
	static var _skin: ShaderMaterial
	var _big: MeshInstance3D
	var _t := -1.0

	static func skin() -> ShaderMaterial:
		if _skin == null:
			_skin = ShaderMaterial.new()
			_skin.shader = Shade.of("
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
varying vec3 at;
void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.025 * sin(TIME * 3.0 + VERTEX.y * 9.0) * length(VERTEX);
}
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float film = rim * 5.0 + at.y * 3.0 + TIME * 0.35;
	vec3 hue = 0.72 + 0.28 * cos(film + vec3(0.0, 2.1, 4.2));
	ALBEDO = hue;
	EMISSION = hue * rim * 0.45;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	ALPHA = 0.09 + 0.85 * pow(rim, 1.8);
}
")
		return _skin

	func _dress() -> void:
		var st := Happenings._begun()                    # a bowl on a stump, with the rings standing in it
		var low := _low(0, 0.62)
		TownKit.tube(st, Vector3(0, low, 0.62), Vector3(0, low + 0.36, 0.62), 0.20, 0.17, Color("8a6246"), 12)
		TownKit.tube(st, Vector3(0, low + 0.36, 0.62), Vector3(0, low + 0.47, 0.62), 0.10, 0.17, Color("8fb6c9"), 14)
		TownKit.tube(st, Vector3(0, low + 0.44, 0.62), Vector3(0, low + 0.445, 0.62), 0.155, 0.155, Color("dff0f2"), 14)
		for k in 3:
			var foot := Vector3((k - 1) * 0.07, low + 0.44, 0.62)
			var top := foot + Vector3((k - 1) * 0.10, 0.20 + 0.05 * (k % 2), 0.03)
			TownKit.tube(st, foot, top, 0.007, 0.007, Color("c08a4a"), 5)
			TownKit.ring(st, top + Vector3(0, 0.06, 0), 0.06, 0.008, Vector3(0.2 * (k - 1), 0, 1).normalized(), Color("c08a4a"), 18)
		Happenings._paint(self, st, 50.0)
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 20
		ball.rings = 10
		var many := CPUParticles3D.new()
		many.mesh = ball
		many.material_override = skin()
		many.amount = 30
		many.lifetime = 6.5
		many.preprocess = 6.0
		many.randomness = 0.6
		many.position = Vector3(0, 0.85, 0.66)
		many.direction = Vector3(0.2, 1.0, 0.7)
		many.spread = 26.0
		many.gravity = Vector3(0.03, 0.03, 0.02)
		many.initial_velocity_min = 0.25
		many.initial_velocity_max = 0.65
		many.scale_amount_min = 0.09
		many.scale_amount_max = 0.26
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.2))
		grow.add_point(Vector2(0.08, 1.0))
		grow.add_point(Vector2(0.98, 1.0))
		grow.add_point(Vector2(1, 0))
		many.scale_amount_curve = grow
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		many.visibility_range_end = 45.0
		add_child(many)
		_big = MeshInstance3D.new()
		_big.mesh = ball
		_big.material_override = skin()
		_big.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_big.visible = false
		add_child(_big)

	func hint() -> String:
		return "" if _t >= 0.0 else "E  Blow a very big one"

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		_big.visible = true
		Sound.at("spell", global_position + Vector3(0, 1.4, 0.6), -14.0)
		return true

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		_t += delta
		var grown := smoothstep(0.0, 2.6, _t)
		_big.position = Vector3(0.25 * sin(_t * 0.8), 0.95 + grown * 0.85 + maxf(_t - 2.6, 0.0) * 0.42, 0.7 + grown * 0.5 + 0.10 * _t)
		var wobble := 0.06 * sin(_t * 5.0) * exp(-maxf(_t - 2.6, 0.0) * 0.5)
		_big.scale = Vector3(1.0 + wobble, 1.0 - wobble, 1.0 + wobble) * maxf(grown * 1.15, 0.05)
		if _t > 11.0:
			Sound.at("ding", _big.global_position, -14.0, 0.1)
			_big.visible = false
			_t = -1.0


class Apples extends Stage:
	const LIES := [Vector2(0.9, 0.7), Vector2(1.5, 1.3), Vector2(-0.8, 1.2), Vector2(0.3, 1.7), Vector2(-1.4, 0.5), Vector2(1.7, 0.2), Vector2(-0.4, 2.1), Vector2(0.9, 2.2), Vector2(-1.7, 1.6)]
	const INTO := Vector3(0, 0.18, 0.55)
	var _all: Array[MeshInstance3D] = []
	var _from: Array[Vector3] = []
	var _t := -1.0

	func _dress() -> void:
		var out := [[ReedHouse.basket(0.27, 0.24, Color("b98f55")), Transform3D(Basis(), Vector3(0, _low(0, 0.55), 0.55))]]
		var one := GatheringView._joined(out)
		one.visibility_range_end = 50.0
		add_child(one)
		for k in LIES.size():
			var st := Happenings._begun()
			TownKit.ball(st, Vector3.ZERO, Vector3(0.050, 0.046, 0.050), [Color("c8413a"), Color("d8653a"), Color("b8333f")][k % 3], 10)
			TownKit.tube(st, Vector3(0, 0.038, 0), Vector3(0.008, 0.070, 0), 0.004, 0.003, Color("5a4030"), 4)
			TownKit.leaf(st, Vector3(0.006, 0.058, 0), Vector3(1, 0.4, 0).normalized(), Vector3.UP, 0.045, Color("6f9a4a"))
			var apple := Happenings._paint(self, st, 40.0)
			apple.position = Vector3(LIES[k].x, _low(LIES[k].x, LIES[k].y) + 0.046, LIES[k].y)
			apple.rotation = Vector3(k * 1.3, k * 0.7, k * 2.1)
			_all.append(apple)
			_from.append(apple.position)

	func hint() -> String:
		return "" if _t >= 0.0 else "E  Lift the apples back into the basket"

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		Sound.at("spell", global_position + Vector3(0, 0.6, 0.6), -10.0)
		return true

	func _process(delta: float) -> void:
		if _t < 0.0 or _t > 10.0:
			return
		var was := _t
		_t += delta
		for k in _all.size():
			var go := smoothstep(0.0, 1.0, clampf((_t - 0.25 - k * 0.24) / 1.3, 0.0, 1.0))
			var a := k * 2.4
			var home := INTO + Vector3(cos(a) * 0.12 * (0.0 if k == 8 else 1.0), _low(0, 0.55) + (0.0 if k < 5 else 0.07), sin(a) * 0.12)
			_all[k].position = _from[k].lerp(home, go) + Vector3(0, 1.0 * sin(PI * go), 0)
			_all[k].rotation.y = k * 0.7 + go * 5.0
			var lands := 0.25 + k * 0.24 + 1.3
			if was < lands and _t >= lands:
				Sound.at("tap", global_position + INTO, -20.0, 0.12)
		if was < 3.9 and _t >= 3.9:
			main.build.say("“Oh! Thank you. I'd still have been here at supper”")


class Cards extends Stage:
	var _flying: MeshInstance3D
	var _shown: Node3D
	var _face: MeshInstance3D
	var _t := -1.0
	var _n := 0

	func _dress() -> void:
		var st := Happenings._begun()
		TownKit.tube(st, Vector3(0, 0, 0), Vector3(0, 0.70, 0), 0.05, 0.04, Color("7a5238"), 10)
		for k in 3:
			var a := TAU * k / 3.0
			TownKit.tube(st, Vector3(0, 0.16, 0), Vector3(cos(a) * 0.30, 0.02, sin(a) * 0.30), 0.03, 0.025, Color("7a5238"), 6)
		TownKit.tube(st, Vector3(0, 0.69, 0), Vector3(0, 0.73, 0), 0.46, 0.46, Color("a87850"), 28)
		TownKit.tube(st, Vector3(0, 0.73, 0), Vector3(0, 0.735, 0), 0.40, 0.40, Color("4f7a68"), 28)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				TownKit.tube(st, Vector3(s * 0.88 + cos(a) * 0.12, 0, sin(a) * 0.12), Vector3(s * 0.88 + cos(a) * 0.09, 0.41, sin(a) * 0.10), 0.022, 0.022, Color("7a5238"), 6)
			TownKit.tube(st, Vector3(s * 0.88, 0.40, 0), Vector3(s * 0.88, 0.44, 0), 0.16, 0.16, Color("a87850"), 20)
			for k in 4:                                 # a hand of cards, laid face down in a fan
				_card(st, Vector3(s * 0.27, 0.737 + k * 0.0012, (k - 1.5) * 0.045), 0.20 * (k - 1.5) * s + PI / 2.0)
		for k in 7:
			_card(st, Vector3(0, 0.737 + k * 0.0016, 0), 0.05 * sin(k * 2.0))
		Happenings._paint(self, st, 50.0)
		_firm(Vector3(0.75, 0.74, 0.75), Vector3(0, 0.37, 0))
		var one := Happenings._begun()
		_card(one, Vector3.ZERO, 0.0)
		_flying = Happenings._paint(self, one, 30.0)
		_shown = Node3D.new()
		_shown.visible = false
		add_child(_shown)
		var big := Happenings._begun()
		for face: float in [-1.0, 1.0]:
			for tri: Array in [[Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]]:
				var p := tri.map(func(v: Vector2) -> Vector3: return Vector3(v.x * 0.165, v.y * 0.105, face * 0.002))
				TownKit.tri(big, p[0], p[1], p[2], Vector3(0, 0, face), Color("f6ecd8") if face > 0.0 else Color("8a4f68"))
		Happenings._paint(_shown, big, 30.0)
		_face = MeshInstance3D.new()
		_face.material_override = CoalKiln.Stick.chalk()
		_face.scale = Vector3(0.155, 0.17, 1.0)
		_face.position.z = 0.0
		_shown.add_child(_face)

	func _card(st: SurfaceTool, at: Vector3, turn: float) -> void:
		var b := Basis(Vector3.UP, turn)
		for face: float in [-1.0, 1.0]:
			var p := [Vector3(-0.045, 0, -0.032), Vector3(0.045, 0, -0.032), Vector3(0.045, 0, 0.032), Vector3(-0.045, 0, 0.032)].map(func(v: Vector3) -> Vector3: return at + b * v + Vector3(0, face * 0.0004, 0))
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				TownKit.tri(st, p[tri[0]], p[tri[1]], p[tri[2]], Vector3(0, face, 0), Color("8a4f68") if face > 0.0 else Color("f6ecd8"))

	func hint() -> String:
		return "" if _t >= 0.0 else "E  Pick a card"

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		_n = (_n + 1 + Town.day()) % 6
		_face.mesh = CoalKiln.strokes(CoalKiln.sketch(_n))
		_shown.visible = true
		Sound.at("ding", global_position + Vector3(0, 0.9, 0), -18.0, 0.1)
		return true

	func _process(delta: float) -> void:
		t += delta
		var beat := fposmod(t, 6.4)                       # by turns, a card goes from one of them to the middle
		var s := -1.0 if beat < 3.2 else 1.0
		var go := smoothstep(1.2, 2.0, fposmod(t, 3.2))
		_flying.position = Vector3(s * 0.27, 0.744, 0.0).lerp(Vector3(0, 0.752, 0), go) + Vector3(0, 0.10 * sin(PI * go), 0)
		_flying.rotation = Vector3(TAU * go * -s * 0.5, PI / 2.0 * (1.0 - go), 0)
		if _t < 0.0:
			return
		var was := _t
		_t += delta
		var up := smoothstep(0.0, 1.0, _t) * (1.0 - smoothstep(4.6, 5.6, _t))
		var eye: Vector3 = get_viewport().get_camera_3d().global_position
		var to := eye - (global_position + Vector3(0, 1.3, 0))
		_shown.position = Vector3(0, 0.76 + 0.62 * up, 0)
		_shown.basis = Basis(Vector3.UP, atan2(to.x, to.z) + PI * 2.0 * (1.0 - up)) * Basis(Vector3.RIGHT, -PI / 2.0 * (1.0 - up)) * Basis.from_scale(Vector3.ONE * lerpf(0.28, 1.0, up))
		if was < 1.1 and _t >= 1.1:
			main.build.say(Happenings.CARDS[_n])
		if _t > 5.6:
			_shown.visible = false
			_t = -1.0


class Painter extends Stage:
	const MOST := 5
	var _picture: Node3D
	var _lines: MeshInstance3D
	var stars := 0
	var _new: MeshInstance3D
	var _t := -1.0

	func _dress() -> void:
		var st := Happenings._begun()
		var low := _low(0, 0.85)
		var oak := Color("8a6246")
		for x: float in [-0.34, 0.34]:
			TownKit.tube(st, Vector3(x, low, 0.72), Vector3(x * 0.35, 1.86, 0.92), 0.020, 0.016, oak, 7)
		TownKit.tube(st, Vector3(0, low, 1.32), Vector3(0, 1.80, 0.93), 0.020, 0.016, oak, 7)
		TownKit.tube(st, Vector3(-0.46, 0.92, 0.79), Vector3(0.46, 0.92, 0.79), 0.018, 0.018, oak, 7)
		for k in 5:                                      # paints on a stool
			TownKit.tube(st, Vector3(0.62 + 0.09 * cos(k * 1.3), 0.44 + low, 0.35 + 0.09 * sin(k * 1.3)), Vector3(0.62 + 0.09 * cos(k * 1.3), 0.50 + low, 0.35 + 0.09 * sin(k * 1.3)), 0.028, 0.032, [Color("c8413a"), Color("4f86a8"), Color("e0b060"), Color("6f9a4a"), Color("f6ecd8")][k], 10)
		TownKit.tube(st, Vector3(0.62, low + 0.40, 0.35), Vector3(0.62, low + 0.44, 0.35), 0.18, 0.18, Color("a87850"), 18)
		for k in 3:
			var a := TAU * k / 3.0
			TownKit.tube(st, Vector3(0.62 + cos(a) * 0.16, low, 0.35 + sin(a) * 0.16), Vector3(0.62 + cos(a) * 0.10, low + 0.40, 0.35 + sin(a) * 0.10), 0.018, 0.018, oak, 6)
		Happenings._paint(self, st, 50.0)
		_firm(Vector3(0.9, 1.6, 0.4), Vector3(0, 0.8, 1.0))
		_firm(Vector3(0.32, 0.5, 0.32), Vector3(0.62, low + 0.25, 0.35))
		_picture = Node3D.new()
		_picture.position = Vector3(0, 1.27, 0.80)
		_picture.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.13)
		add_child(_picture)
		var board := Happenings._begun()
		const TALL := 0.32
		const WIDE := 0.56
		for face: float in [-1.0, 1.0]:                   # an evening sky, laid on in bands, over blue roofs and grass
			for k in 8:
				var y0 := lerpf(-TALL, TALL, k / 8.0)
				var y1 := lerpf(-TALL, TALL, (k + 1) / 8.0)
				var dye: Color = [Color("8fae78"), Color("a3b98a"), Color("f3d3ae"), Color("f5c4ac"), Color("e9b4bd"), Color("cfaacb"), Color("a99bcb"), Color("8b8cc0")][k] if face > 0.0 else Color("e8dcc4")
				var p := [Vector3(-WIDE, y0, face * 0.012), Vector3(WIDE, y0, face * 0.012), Vector3(WIDE, y1, face * 0.012), Vector3(-WIDE, y1, face * 0.012)]
				TownKit.tri(board, p[0], p[1], p[2], Vector3(0, 0, face), dye)
				TownKit.tri(board, p[0], p[2], p[3], Vector3(0, 0, face), dye)
		for edge: Array in [[Vector3(-WIDE, -TALL, 0), Vector3(WIDE, -TALL, 0)], [Vector3(WIDE, -TALL, 0), Vector3(WIDE, TALL, 0)], [Vector3(WIDE, TALL, 0), Vector3(-WIDE, TALL, 0)], [Vector3(-WIDE, TALL, 0), Vector3(-WIDE, -TALL, 0)]]:
			TownKit.tube(board, edge[0], edge[1], 0.013, 0.013, Color("e8dcc4"), 6)
		Happenings._paint(_picture, board, 50.0)
		_lines = MeshInstance3D.new()
		_lines.mesh = CoalKiln.strokes(CoalKiln.sketch(1))
		_lines.material_override = CoalKiln.Stick.chalk()
		_lines.scale = Vector3(0.56, 0.56, 1)
		_lines.position.z = 0.011
		_lines.visibility_range_end = 30.0
		_picture.add_child(_lines)

	func hint() -> String:
		return "" if _t >= 0.0 else "E  Paint a star into the picture" if stars < MOST else "The picture's full of stars"

	func use() -> bool:
		if _t >= 0.0 or stars >= MOST:
			return false
		_t = 0.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		TownKit.kind(st, TownKit.GLOW)
		for k in 10:
			var a := Vector2.from_angle(PI / 2.0 + TAU * k / 10.0) * (0.034 if k % 2 == 0 else 0.014)
			var b := Vector2.from_angle(PI / 2.0 + TAU * (k + 1) / 10.0) * (0.014 if k % 2 == 0 else 0.034)
			TownKit.tri(st, Vector3.ZERO, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3.BACK, Color("ffe08a"))
		_new = Happenings._paint(_picture, st, 30.0)
		stars += 1
		Sound.at("ding", _picture.global_position, -16.0, 0.15)
		return true

	func _process(delta: float) -> void:
		_lines.set_instance_shader_parameter("grow", clampf(remap(Town.hour(), 8.5, 15.0, 0.25, 1.0), 0.25, 1.0))
		if _t < 0.0:
			return
		var was := _t
		_t += delta
		var home := Vector3([-0.40, -0.12, 0.10, -0.28, 0.44][stars - 1], [0.22, 0.26, 0.18, 0.12, 0.08][stars - 1], 0.018)
		var k := smoothstep(0.0, 1.6, _t)
		_new.position = home + Vector3(0.10 * sin(_t * 5.0), 0.25, 0.45) * (1.0 - k)
		_new.scale = Vector3.ONE * lerpf(2.2, 1.0, k)
		if was < 1.7 and _t >= 1.7:
			main.build.say(["“That's better than the roofs. Can you do the roofs?”", "“Oh, I like that one”", "“Now it's evening. It was only going to be the afternoon”", "“One more. No, it's fine. One more”", "“That's enough! Now it's the best sky I've ever painted, and I didn't”"][stars - 1])
			_t = -1.0
			_new.position = home
			_new.scale = Vector3.ONE
