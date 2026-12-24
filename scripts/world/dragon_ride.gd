class_name DragonRide
extends Node3D
## The old dragon, up and about: on the mountain she lies as she always did (Frostpeak.dragon_body); when
## she's asked, or called, it is this one that flies. The witch sits between her shoulders. She looks where
## she wants to go; W is quicker, S is slower, Space is up. E, low down, where there's room, and she lands.

const BIG := 1.3
const LOW := 2.05            # how far her middle is from what she lies on
const REACH := 15.0          # how near the ground is near enough to come down
const ZOOM := 19.0
const CEILING := 262.0       # over this, on the island, it's another sky
const EDGE := 900.0
const SIDE := 4.6

signal said(text: String)

var main: Node
var player: CharacterBody3D
var place: FirstStar         # the place she knows the way to
var mount: Mount
var figure: SkyDragon
var state := "home"          # home, ridden, down, busy
var _touch: StaticBody3D
var _tw: Tween
var _was_zoom := 7.0
var _told := false


func _ready() -> void:
	mount = Mount.new()
	mount.player = player
	mount.wings = true
	mount.top = 21.0
	mount.girth = 2.0
	mount.seat = Vector3(0, 1.62, -1.45) * BIG
	mount.limit = _limit
	var holder := Node3D.new()
	mount.figure = holder
	figure = SkyDragon.new()
	figure.scale = Vector3.ONE * BIG
	holder.add_child(figure)
	figure.beaten.connect(func():
		if state != "home" and visible:
			Sound.at("wingbeat", mount.global_position, -9.0, randf_range(0.85, 1.0)))
	add_child(mount)
	_touch = place.touch("dragon", Vector3(6.5, 5.0, 17.0), Vector3(0, 0.4, -1.0), mount)
	visible = false
	_lie_down(false)


func _lie_down(on: bool) -> void:
	_touch.collision_layer = 2 if on else 0
	mount.collision_mask = 0 if on else 1


## On the mountain, or not.
func _at_home(on: bool) -> void:
	visible = not on
	Frostpeak.show_dragon(on)
	main._props.away = not on


func hint() -> String:
	if place.visible and place.a_light() != "":
		return "E  Come down" if place.a_light() == "nest" else "E  Let her remember"
	return "E  Land here" if room(where()) == "" else ""


func where() -> Vector3:
	return mount.global_position


func turn(yaw: float) -> void:
	mount.yaw = yaw
	mount.figure.global_rotation = Vector3(0, yaw, 0)


## Up between her shoulders, wherever she is.
func board() -> void:
	if state == "ridden":
		return
	_still()
	_at_home(false)
	_lie_down(false)
	state = "ridden"
	player.set_flying(false)
	mount.get_on()
	_was_zoom = player._zoom
	player._zoom = ZOOM
	player.aloft = 1.0
	mount.led = false
	mount.speed = 9.0
	mount.climb = 0.5
	_unfold()
	Sound.play("mount", -8.0)


func _unfold() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(figure, "rest", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(figure, "low", 0.0, 1.0)
	tw.tween_property(figure, "sleepy", 0.0, 0.5)


func _still() -> void:
	if _tw:
		_tw.kill()
		_tw = null


## Off her, and onto the ground.
func _down_you_get() -> void:
	var side := mount.figure.global_basis.x.normalized()
	for s: float in [1.0, -1.0]:
		var at := floor_under(where() + side * SIDE * s + Vector3(0, 4, 0))
		if at != Vector3.INF and absf(at.y - (where().y - LOW)) < 3.5:
			_let_go(at + Vector3(0, 0.15, 0))
			return
	_let_go(where() + Vector3(0, 2.0, 0))


func _let_go(to: Vector3) -> void:
	mount.get_off(to)
	player.global_position = to
	player.aloft = 0.0
	player._zoom = _was_zoom
	player.camera.fov = float(Settings.values.view_angle)


func floor_under(p: Vector3, deep := 60.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, deep, 0), 1, [player.get_rid(), mount.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3.INF if hit.is_empty() else hit.position


## Whether there's room to lie down just there: flat enough, dry, and nobody's garden. "" if there is.
func room(p: Vector3) -> String:
	var mid := floor_under(p + Vector3(0, 6, 0), REACH + 14.0)
	if mid == Vector3.INF:
		return "Lower, and somewhere flat"
	if FarPlace.at(p) == null:
		if Vector2(p.x - Town.PLAZA.x, p.z - Town.PLAZA.z).length() < 88.0:
			return "Not in the town. She'd have somebody's chimney off"
		if mid.y < Island.SEA_LEVEL + 0.4:
			return "She doesn't care for wet feet"
	for k in 8:
		var a := k * TAU / 8.0
		var at := floor_under(mid + Vector3(cos(a) * 5.0, 8, sin(a) * 5.0), 20.0)
		if at == Vector3.INF or absf(at.y - mid.y) > 3.2:
			return "There isn't room for all of her, just there"
	return ""


func land() -> void:
	var why := room(where())
	if why != "":
		said.emit(why)
		return
	var to := floor_under(where() + Vector3(0, 6, 0), REACH + 14.0) + Vector3(0, LOW, 0)
	settle(to, mount.yaw, func():
		_down_you_get()
		if not _told:
			_told = true
			said.emit("She'll wait here for you. She'll go home by herself, if you wander off"))


## Comes down to `to`, ridden or not, and folds herself up.
func settle(to: Vector3, yaw: float, then := Callable(), seconds := 1.9) -> void:
	_still()
	var was := state
	state = "busy"
	mount.led = true
	mount.velocity = Vector3.ZERO
	var from := where()
	var pitch := mount.climb
	var bank := mount.bank
	var start := mount.yaw
	_tw = create_tween().set_trans(Tween.TRANS_SINE)
	_tw.tween_method(func(k: float):
		mount.global_position = from.lerp(to, k)
		mount.yaw = lerp_angle(start, yaw, k)
		mount.climb = lerpf(pitch, 0.0, k)
		mount.bank = lerpf(bank, 0.0, k)
		_set_figure(), 0.0, 1.0, seconds)
	_tw.parallel().tween_property(figure, "rest", 1.0, 0.9).set_delay(maxf(seconds - 0.7, 0.0))
	_tw.tween_callback(func():
		Sound.at("land", where(), -2.0, 0.6)
		mount.led = false
		state = "down"
		_lie_down(true)
		if was == "home":
			_at_home(false)
		if then.is_valid():
			then.call())


func _set_figure() -> void:
	mount.figure.global_basis = Basis(Vector3.UP, mount.yaw) * Basis(Vector3.RIGHT, mount.climb) * Basis(Vector3.BACK, mount.bank)


## Along a line of points, in so many seconds, for a scene (or for coming when she's called).
func follow(points: Array, seconds: float, then := Callable()) -> void:
	_still()
	_at_home(false)
	mount.led = true
	mount.speed = 20.0
	_lie_down(false)
	if figure.rest > 0.0:
		_unfold()
	var curve := Curve3D.new()
	for i in points.size():
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (a - b) / 6.0, (b - a) / 6.0)
	var long := curve.get_baked_length()
	_tw = create_tween()
	_tw.tween_method(func(k: float):
		var at := curve.sample_baked(k * long, true)
		var next := curve.sample_baked(minf(k * long + 2.0, long), true)
		var way := next - at
		mount.global_position = at
		if way.length() > 0.3:
			var yaw := atan2(-way.x, -way.z)
			mount.bank = lerpf(mount.bank, clampf(angle_difference(mount.yaw, yaw) * 14.0, -0.6, 0.6), 0.06)
			mount.yaw = yaw
			mount.climb = lerpf(mount.climb, asin(clampf(way.normalized().y, -1.0, 1.0)), 0.12)
		_set_figure(), 0.0, 1.0, seconds)
	_tw.tween_callback(func():
		if then.is_valid():
			then.call())


## Somewhere else altogether, and still flying.
func move(to: Vector3, yaw: float) -> void:
	_still()
	mount.led = false
	mount.global_position = to
	mount.yaw = yaw
	mount.climb = 0.0
	mount.bank = 0.0
	mount.velocity = Vector3.ZERO
	_set_figure()
	if state == "ridden":
		mount._carry()
		player._yaw.rotation.y = yaw
		player._pitch.rotation.x = -0.2


## Under her, before she has finished saying oh.
func scoop() -> void:
	_still()
	_at_home(false)
	var yaw: float = player._model.rotation.y
	mount.global_position = player.global_position - Vector3(0, 2.6, 0)
	turn(yaw)
	figure.rest = 0.0
	board()
	mount.climb = 0.1


## The spell of Call: out of the sky, to somewhere near by with room for her.
func come() -> void:
	if state == "ridden" or state == "busy":
		return
	if state == "down" and where().distance_to(player.global_position) < 60.0:
		go_home()
		said.emit("She stretches, every bit of her, one bit at a time, and goes home")
		return
	var far := FarPlace.at(player.global_position)
	if (far != null and not far.has_method("keep")) or (far == null and Cloudmere.up(player.global_position)) or Deep.under:
		said.emit("She hears you. It's only that there's a good deal in the way")
		return
	var p := player.global_position
	if far == null and Vector2(p.x - Town.PLAZA.x, p.z - Town.PLAZA.z).length() < 100.0:
		said.emit("Outside the town, she thinks. She remembers the chimneys")
		return
	var spot := Vector3.INF
	for r: float in [15.0, 21.0, 28.0, 36.0]:
		for k in 12:
			var a: float = player._yaw.rotation.y + PI / 2.0 + (k / 2) * 0.52 * (1.0 if k % 2 == 0 else -1.0)
			var at := p + Vector3(cos(a) * r, 0, -sin(a) * r)
			var under := floor_under(at + Vector3(0, 9, 0), 24.0)
			if under != Vector3.INF and room(under) == "":
				spot = under
				break
		if spot != Vector3.INF:
			break
	if spot == Vector3.INF:
		said.emit("There isn't room for her just here. Somewhere wide, and flat, and dry")
		return
	state = "busy"
	figure.rest = 0.0
	figure.low = 0.0
	var toward := (p - spot).slide(Vector3.UP).normalized()
	var aside := toward.cross(Vector3.UP)
	var from := spot + aside * 130.0 + Vector3(0, 75, 0) - toward * 60.0
	mount.global_position = from
	Sound.play("dragon", -15.0)
	said.emit("You call. And up in the light, something turns round")
	follow([from, spot + aside * 60.0 + Vector3(0, 32, 0) - toward * 34.0, spot + aside * 16.0 + Vector3(0, 11, 0)], 5.0, func():
		settle(spot + Vector3(0, LOW, 0), mount.yaw))


func go_home() -> void:
	_still()
	if state == "ridden":
		return
	state = "busy"
	_lie_down(false)
	var away := -mount.figure.global_basis.z
	follow([where(), where() + away * 30.0 + Vector3(0, 12, 0), where() + away * 160.0 + Vector3(0, 90, 0)], 6.0, vanish)


## Waiting for her, there.
func wait_at(to: Vector3, yaw: float) -> void:
	_still()
	_at_home(false)
	mount.led = false
	mount.global_position = to
	turn(yaw)
	figure.rest = 1.0
	state = "down"
	_lie_down(true)


## Home, at once, with nobody looking.
func vanish() -> void:
	_still()
	if state == "ridden":
		_let_go(player.global_position)
	state = "home"
	mount.led = false
	_lie_down(false)
	_at_home(true)


func _limit(p: Vector3) -> Vector3:
	var far := FarPlace.at(p)
	if far != null and far.has_method("keep"):
		return far.call("keep", p)
	p.x = clampf(p.x, -EDGE, EDGE)
	p.z = clampf(p.z, -EDGE, EDGE)
	p.y = clampf(p.y, maxf(SkyIslands.ground(p.x, p.z) if p.y > 60.0 else Island.height(p.x, p.z), Island.SEA_LEVEL) + 3.4, CEILING + 8.0)
	return p


func _unhandled_input(event: InputEvent) -> void:
	if state == "ridden" and not player.controls_locked and not mount.led and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if place.visible and place.a_light() != "":
			place.arrive(place.a_light())
		else:
			land()


func _physics_process(delta: float) -> void:
	if state == "home":
		return
	figure.speed = mount.speed
	figure.lean = lerpf(figure.lean, mount.bank, 1.0 - exp(-4.0 * delta))
	figure.climb = mount.climb
	if state == "ridden":
		player.aloft = maxf(mount.speed, 0.1)
		if not player.first_person:
			player.camera.fov = lerpf(player.camera.fov, float(Settings.values.view_angle) + clampf(mount.speed - 18.0, 0.0, 24.0) * 0.55, 1.0 - exp(-2.0 * delta))
	elif state == "down" and FarPlace.at(where()) == null and where().distance_to(player.global_position) > 170.0:
		vanish()
