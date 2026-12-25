class_name Glasshouse
extends Node3D
## The glasshouse at Cloudmere, where weather is grown. Three small clouds have each drifted over the wrong
## pot; a spark behind one sends it along. When every plant has the weather it likes, the little storm at the
## back wakes up, and its lightning can be picked: that is Stormglass. Entered from the garden island.

signal said(text: String)

const REACH := 4.0           # how far out a cloud may drift: she can always get behind it
const HIGH := 2.15           # how high they hang
const STORM := Vector3(0, 0, -4.3)
const PICK := 4              # strokes of lightning, each day
## [cloud and pot, where the pot stands, where the cloud begins, what the plant says of its own and of any other].
const WEATHER := [
	["rain", Vector3(-2.7, 0, -0.9), Vector3(3.6, 0, 0.6), "The fern puts out its tongue, and is rained on. It has waited for this since Tuesday"],
	["snow", Vector3(2.7, 0, -0.9), Vector3(-1.0, 0, 3.4), "It snows, very quietly, on one lily. It opens"],
	["sun", Vector3(0, 0, 2.3), Vector3(-3.7, 0, 0.4), "The sunflowers all turn round at once to see who's come"],
]

var player: CharacterBody3D
var folk: SchoolFolk
var _clouds: Array[Node3D] = []
var _go: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _home: Array[bool] = [false, false, false]
var _plants: Array[Node3D] = []
var _bolts: Array[Node3D] = []
var _t := 0.0
var _flash: OmniLight3D


static func done() -> bool:
	return StoryState.has_flag("glass_done")


static func picked_today() -> bool:
	return StoryState.has_flag("storm:%d" % Town.day())


func _ready() -> void:
	_stand("school_glass", Vector3.ZERO)
	_solid(CylinderShape3D.new(), Vector3(0, -0.5, 0), 8.6, 1.0)
	for k in 12:
		var a := k * TAU / 12.0
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(4.4, 6.0, 0.4)
		wall.add_child(shape)
		wall.position = Vector3(sin(a) * 7.85, 3.0, cos(a) * 7.85)
		wall.rotation.y = a
		add_child(wall)
	for a: float in [200.0, 232.0, -20.0, -52.0, 150.0, 30.0]:
		var bed := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(3.2, 0.9, 1.1)
		bed.add_child(shape)
		bed.position = Vector3(cos(deg_to_rad(a)) * 6.6, 0.45, -sin(deg_to_rad(a)) * 6.6)
		bed.rotation.y = deg_to_rad(a + 90.0)
		add_child(bed)
	touch("glassout", Vector3(2.6, 2.6, 0.6), Vector3(0, 1.3, 7.7))
	for i in WEATHER.size():
		var w: Array = WEATHER[i]
		_stand("pot_" + w[0], w[1])
		_solid(CylinderShape3D.new(), w[1] + Vector3(0, 0.35, 0), 0.62, 0.7)
		touch("pot:%d" % i, Vector3(1.4, 1.8, 1.4), w[1] + Vector3(0, 0.9, 0))
		var plant := _stand("plant_" + w[0], w[1] + Vector3(0, 0.5, 0))
		_plants.append(plant)
		var cloud := Node3D.new()
		cloud.position = w[2] + Vector3(0, HIGH, 0)
		add_child(cloud)
		cloud.add_child(ShopInteriors.furnish((load("res://assets/sites/cloud_%s.glb" % w[0]) as PackedScene).instantiate(), Transform3D(), 1, true))
		touch("puff:%d" % i, Vector3(1.4, 0.9, 1.0), Vector3.ZERO, cloud)
		_clouds.append(cloud)
	_stand("storm_bed", STORM)
	_solid(CylinderShape3D.new(), STORM + Vector3(0, 0.4, 0), 1.2, 0.8)
	touch("storm", Vector3(2.4, 2.0, 2.4), STORM + Vector3(0, 1.0, 0))
	for k in 5:
		var bolt := _stand("bolt", STORM + Vector3(cos(k * 2.4) * 0.5 * float(k > 0), 0.82, sin(k * 2.4) * 0.5 * float(k > 0)))
		bolt.rotation.y = k * 1.7
		bolt.scale = Vector3.ONE * (0.75 + 0.12 * (k % 3))
		_bolts.append(bolt)
	_flash = OmniLight3D.new()
	_flash.position = STORM + Vector3(0, 1.6, 0)
	_flash.light_color = Color("bfe0ff")
	_flash.omni_range = 7.0
	add_child(_flash)
	folk = SchoolFolk.new()
	folk.only = "glass"
	add_child(folk)


func _stand(model: String, at: Vector3) -> Node3D:
	var node := ShopInteriors.furnish((load("res://assets/sites/%s.glb" % model) as PackedScene).instantiate(), Transform3D(Basis(), at), 1, true)
	add_child(node)
	return node


func _solid(round: CylinderShape3D, at: Vector3, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	round.radius = r
	round.height = h
	shape.shape = round
	body.add_child(shape)
	body.position = at
	add_child(body)


func touch(tag: String, size: Vector3, at: Vector3, on: Node3D = self) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("cloud", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)


## She has come in.
func arrive() -> void:
	folk.arrive()
	for i in WEATHER.size():
		_home[i] = done()
		_go[i] = Vector3.ZERO
		_clouds[i].position = (WEATHER[i][1] if done() else WEATHER[i][2]) + Vector3(0, HIGH, 0)
		if done():
			_fall(i)


## A spark behind a cloud: off it goes, away from her.
func spark(point: Vector3) -> void:
	var at := to_local(point)
	var from := to_local(player.global_position)
	for i in _clouds.size():
		if not _home[i] and _clouds[i].position.distance_to(at) < 1.25:
			_go[i] += (_clouds[i].position - from).slide(Vector3.UP).normalized() * 2.6
			Sound.at("whoosh", point, -14.0, 0.2)


func hint(what: String) -> String:
	match what.get_slice(":", 0):
		"glassout":
			return "E  Go out to the garden"
		"puff":
			return "" if _home[what.get_slice(":", 1).to_int()] else "LMB  Send it along"
		"pot":
			var i := what.get_slice(":", 1).to_int()
			return "" if _home[i] else ["This fern is parched", "This lily is shut up tight. It's far too warm for it", "The sunflowers are all looking at their feet"][i]
		"storm":
			if not done():
				return "A very small storm, asleep"
			return "It's tired out. It will crackle again tomorrow" if picked_today() else "E  Pick the lightning"
	return ""


func use(what: String) -> void:
	if what == "storm" and done() and not picked_today():
		for flag: String in StoryState.flags.keys():
			if flag.begins_with("storm:"):
				StoryState.flags.erase(flag)
		StoryState.set_flag("storm:%d" % Town.day())
		Factory.add_items("stormglass", PICK)
		Sound.at("glass", global_position + STORM, -4.0, 0.1)
		said.emit("Stormglass! It hums between your fingers. %d of them" % PICK if not StoryState.has_flag("storm_picked") else "%d Stormglass" % PICK)
		StoryState.set_flag("storm_picked")
	elif what.begins_with("pot"):
		said.emit(hint(what))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for i in _clouds.size():
		var c := _clouds[i]
		var pot: Vector3 = WEATHER[i][1]
		if _home[i]:
			c.position = c.position.lerp(pot + Vector3(0, HIGH, 0), 1.0 - exp(-3.0 * delta))
		else:
			var flat := (c.position * Vector3(1, 0, 1))
			if flat.length() > REACH:
				_go[i] = _go[i].bounce(-flat.normalized()) if _go[i].dot(flat) > 0.0 else _go[i]
				_go[i] -= flat.normalized() * 2.5 * delta
			var bed := flat - STORM
			if bed.length() < 1.9:   # nor does anything sit on the storm
				_go[i] += bed.normalized() * 3.0 * delta
			for k in WEATHER.size():
				var off: Vector3 = flat - WEATHER[k][1]
				if off.length() < (2.0 if k == i else 1.0):
					_go[i] += (-off * 2.6 if k == i else off.normalized() * 1.4) * delta   # its own calls it in; the others would rather not
				if k == i and off.length() < 0.75:
					_settle(i)
			_go[i] *= exp(-0.9 * delta)
			c.position += _go[i] * delta
		c.position.y = HIGH + sin(_t * 1.1 + i * 2.0) * 0.09
		c.get_child(0).rotation.y = lerp_angle(c.get_child(0).rotation.y, atan2(player.global_position.x - c.global_position.x, player.global_position.z - c.global_position.z), 1.0 - exp(-2.0 * delta))
		var well := 1.0 if _home[i] else 0.0
		_plants[i].scale = _plants[i].scale.lerp(Vector3(lerpf(0.75, 1.0, well), lerpf(0.42, 1.0, well), lerpf(0.75, 1.0, well)), 1.0 - exp(-1.6 * delta))
		_plants[i].rotation.x = lerpf(_plants[i].rotation.x, lerpf(0.35, 0.0, well), 1.0 - exp(-1.6 * delta))
	var awake := done() and not picked_today()
	for bolt in _bolts:
		bolt.visible = awake
	_flash.light_energy = (0.5 + 2.2 * pow(maxf(sin(_t * 1.7) * sin(_t * 5.3), 0.0), 6.0)) if awake else 0.0


func _settle(i: int) -> void:
	_home[i] = true
	_fall(i)
	Sound.at("found", _clouds[i].global_position, -5.0, 0.1)
	said.emit(WEATHER[i][3])
	if _home.all(func(h: bool) -> bool: return h) and not done():
		StoryState.set_flag("glass_done")
		await get_tree().create_timer(3.0).timeout
		Sound.play("wake", -8.0)
		said.emit("Something at the back of the glasshouse goes crack, and stretches")


## Its weather, coming down on the plant.
func _fall(i: int) -> void:
	if _clouds[i].get_child_count() > 2:
		return
	var drops := CPUParticles3D.new()
	drops.amount = [46, 34, 26][i]
	drops.lifetime = [0.7, 2.2, 2.0][i]
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(0.42, 0.05, 0.30)
	drops.position.y = -0.25
	drops.direction = Vector3.DOWN
	drops.spread = [2.0, 25.0, 40.0][i]
	drops.gravity = [Vector3(0, -3.0, 0), Vector3(0, -0.15, 0), Vector3(0, -0.2, 0)][i]
	drops.initial_velocity_min = [1.2, 0.3, 0.3][i]
	drops.initial_velocity_max = [1.6, 0.5, 0.6][i]
	var bit := SphereMesh.new()
	bit.radius = [0.010, 0.020, 0.018][i]
	bit.height = [0.11, 0.04, 0.036][i]
	bit.radial_segments = 6
	bit.rings = 3
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = [Color("a8d4ff"), Color("ffffff"), Color("ffd98a")][i]
	bit.material = paint
	drops.mesh = bit
	_clouds[i].add_child(drops)
