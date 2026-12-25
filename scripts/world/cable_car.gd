class_name CableCar
extends Node3D
## The old cable car from the lower station north of Moonwell up to the hermitage on Frostpeak. It
## stands still until Fennick has put it right (the "cable_fixed" flag); after that the witch can ride
## it, sitting on its bench with the whole valley in front of her, or ring for it from either end.
## Models from tools/blender/make_sites.py.

const MODELS := "res://assets/sites/%s.glb"
const LOW := Vector2(80, -172)
const HIGH := Vector3(40, 76.4, -212)
const CABLE := 4.72          # above the cabin's floor
const RIDE_SECONDS := 38.0
const REACH := 6.0
const FAR := 120.0           # with nobody this near it runs up and down by itself
const REST_SECONDS := 14.0
const SEAT := Vector3(0.70, 0.02, 0.0)
const HIPS := Vector3(0.70, 0.66, 0.0)

var player: CharacterBody3D
var say: Callable

var _low: Vector3
var _yaw := 0.0
var _cabin: AnimatableBody3D
var _t := 0.0                # 0 at the bottom, 1 at the top
var _to := 0.0
var _speed := 0.0
var _riding := false
var _rest := 0.0


func _ready() -> void:
	_low = Vector3(LOW.x, Island.height(LOW.x, LOW.y) + 0.1, LOW.y)
	var way := Vector2(HIGH.x, HIGH.z) - LOW
	_yaw = atan2(-way.x, -way.y)
	var out := Basis(Vector3.UP, _yaw)
	for end: Array in [[_low, 0.0, 1.0], [HIGH, PI, -1.0]]:
		_stand("cable_station", end[0], _yaw + end[1])
		for x: float in [-1.75, 1.75]:
			for z: float in [-1.95, 1.95]:
				_wall(end[0] + out * Vector3(x, 2.85, z), Vector3(0.36, 5.7, 0.36))
		var bell := _stand("cable_bell", end[0] + out * (Vector3(1.95, 0, 3.0) if end[2] > 0.0 else Vector3(-1.05, 0, -4.2)) + Vector3(0, 0.0 if end[2] < 0.0 else -0.1, 0), _yaw + end[1])
		bell.add_child(_named("bell", Vector3(0.7, 1.9, 0.7), Vector3(0, 0.95, 0.2)))
	_stand("cable_deck", HIGH + out * Vector3(0, 0, -1.48), _yaw)
	_wall(HIGH + out * Vector3(0, -0.15, -4.7), Vector3(2.9, 0.3, 6.4))
	for x: float in [-1.4, 1.4]:
		_wall(HIGH + out * Vector3(x, 0.55, -4.5), Vector3(0.14, 1.1, 5.9))
	_legs(out)
	_cabin = AnimatableBody3D.new()
	_cabin.sync_to_physics = false
	_cabin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_cabin.set_meta("cable", "cabin")
	_cabin.rotation.y = _yaw
	add_child(_cabin)
	_cabin.add_child(ShopInteriors.furnish((load(MODELS % "cable_cabin") as PackedScene).instantiate(), Transform3D(), 1, true))
	for box: Array in [[Vector3(0, -0.06, 0), Vector3(2.2, 0.12, 2.8)], [Vector3(1.0, 0.55, 0), Vector3(0.16, 1.1, 2.7)], [Vector3(-1.05, 0.34, 0), Vector3(0.12, 0.68, 2.7)], [Vector3(0.72, 0.28, 0), Vector3(0.5, 0.56, 2.3)], [Vector3(0, 2.6, 0), Vector3(2.4, 0.5, 3.0)]]:
		_cabin.add_child(_box(box[1], box[0]))
	_ropes()
	_cabin.position = at(0.0)


## Where the cabin's floor is, `t` of the way up: level out of the lower station, and steepest halfway.
func at(t: float) -> Vector3:
	var p := _low.lerp(HIGH, t)
	p.y = lerpf(_low.y, HIGH.y, (smoothstep(0.0, 1.0, t) + t * t) / 2.0)
	return p


func hint(what: String) -> String:
	if not StoryState.has_flag("cable_fixed"):
		return "The cable has come off its wheel. Fennick keeps meaning to fix it"
	if _riding:
		return ""
	if what == "bell":
		return "The cabin is on its way" if _speed > 0.0 else ("The cabin is right here" if _here() else "E  Ring for the cabin")
	return "" if _speed > 0.0 else "E  Ride %s" % ("up to the hermitage" if _t < 0.5 else "down to the valley")


func use(what: String) -> void:
	if not StoryState.has_flag("cable_fixed") or _riding or _speed > 0.0:
		return
	if what == "bell":
		if not _here():
			_go(1.6)
			Sound.at("ding", player.global_position + Vector3(0, 1.5, 0), 0.0)
			say.call("Ding! Somewhere up the mountain a wheel starts to turn")
		return
	_go(1.0)
	_riding = true
	player.rest("sit", _cabin.to_global(SEAT), _yaw + PI / 2.0, _cabin.to_global(HIPS))
	player.hold(_cabin)


## Whether the cabin is at the end the witch is standing at.
func _here() -> bool:
	return _cabin.global_position.distance_to(player.global_position) < 30.0


func _go(speed: float) -> void:
	_to = 1.0 if _t < 0.5 else 0.0
	_speed = speed / RIDE_SECONDS
	_rest = 0.0


func _physics_process(delta: float) -> void:
	if _speed > 0.0:
		_t = move_toward(_t, _to, delta * _speed)
		_cabin.position = at(smoothstep(0.0, 1.0, _t))
		if _riding and player.resting == "":   # off the bench and away on her broom
			_riding = false
			player.hold(null)
		if _riding:
			player.global_position = _cabin.to_global(SEAT)
		if _t == _to:
			_speed = 0.0
			if _riding:
				_riding = false
				player.hold(null)
				player.leave(_cabin.to_global(Vector3(0, 0.05, -2.6 if _t > 0.5 else 2.6)))
		return
	_rest += delta
	if _rest > REST_SECONDS and StoryState.has_flag("cable_fixed") and minf(player.global_position.distance_to(_low), player.global_position.distance_to(HIGH)) > FAR:
		_go(0.8)


func _stand(name: String, where: Vector3, yaw: float) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), where), 1, true)
	add_child(node)
	return node


func _box(size: Vector3, where: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = where
	return shape


func _named(what: String, size: Vector3, where: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("cable", what)
	body.add_child(_box(size, where))
	return body


func _wall(where: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = where
	body.rotation.y = _yaw
	body.add_child(_box(size, Vector3.ZERO))
	add_child(body)


## The upper station stands out over the drop: long legs down to the rock, and struts between them.
func _legs(out: Basis) -> void:
	var feet := {}
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.95, 1.95]:
			var top := HIGH + out * Vector3(x, 0, z)
			var foot := Vector3(top.x, Island.height(top.x, top.z) - 0.6, top.z)
			feet[Vector2(x, z)] = [top, foot]
			_beam(top, foot, 0.30)
	for pair: Array in [[Vector2(-1.75, -1.95), Vector2(1.75, -1.95)], [Vector2(1.75, -1.95), Vector2(1.75, 1.95)], [Vector2(1.75, 1.95), Vector2(-1.75, 1.95)], [Vector2(-1.75, 1.95), Vector2(-1.75, -1.95)]]:
		var a: Array = feet[pair[0]]
		var b: Array = feet[pair[1]]
		_beam(a[0] - Vector3(0, 0.2, 0), b[0] - Vector3(0, 0.2, 0), 0.24)
		var down := minf(4.0, minf(a[0].y - a[1].y, b[0].y - b[1].y) - 0.4)
		if down > 1.0:
			_beam(a[0] - Vector3(0, down, 0), b[0] - Vector3(0, down, 0), 0.18)
			_beam(a[0] - Vector3(0, 0.3, 0), b[0] - Vector3(0, down, 0), 0.13)


func _beam(a: Vector3, b: Vector3, thick: float) -> void:
	var mi := Palette.box(Vector3(thick, a.distance_to(b), thick), Color("7a4e36"), (a + b) / 2.0)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	add_child(mi)


## The cable the cabin hangs from and the two ropes that pull it, as one mesh.
func _ropes() -> void:
	var st := SurfaceTool.new()
	var rod := CylinderMesh.new()
	rod.radial_segments = 6
	rod.rings = 0
	var side := Basis(Vector3.UP, _yaw).x
	for rope: Array in [[Vector3(0, CABLE, 0), 0.045], [Vector3(0, 5.24, 0) + side * 0.92, 0.022], [Vector3(0, 5.24, 0) - side * 0.92, 0.022]]:
		rod.top_radius = rope[1]
		rod.bottom_radius = rope[1]
		for i in 28:
			var a: Vector3 = at(i / 28.0) + rope[0]
			var b: Vector3 = at((i + 1) / 28.0) + rope[0]
			rod.height = a.distance_to(b) * 1.004
			var up := (b - a).normalized()
			var across := up.cross(side).normalized()
			st.append_from(rod, 0, Transform3D(Basis(side, up, -across), (a + b) / 2.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Palette.toon(Color("3a3440"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
