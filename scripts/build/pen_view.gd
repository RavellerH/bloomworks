class_name PenView
extends Node3D
## Who lives in a pen: hens that stroll, scratch and look up, come over to see what she's doing, and go in when it
## gets dark. All of them together are drawn in five goes. Where they are is nobody's business but theirs.

const PLACES := {"hen": 6}
const NECK := Vector3(0, 0.285, 0.105)       # where the head turns
const HIP := Vector3(0.052, 0.165, 0)
const SPEED := 0.55
const SEEN := 48.0
const CHICKS := 3
const INDOORS := [20.0, 6.0]

var player: Node3D
var field := {}

var _hens := []
var _many := {}                # part -> MultiMesh
var _area := Rect2()
var _coop := Transform2D()     # from the coop to the world
var _door := Vector2.ZERO
var _posts: Array = []         # [middle, how far to stay off]


## `from` is where the pen's own node is.
func settle(from: Vector3) -> void:
	var r := Fields.rect(field)
	_area = Rect2(Vector2(r.position) * Factory.CELL, Vector2(r.size) * Factory.CELL).grow(-0.45)
	var out := Vector2(Fields.SIDES[int(field.side)])
	var deep: float = (r.size.y if int(field.side) % 2 == 0 else r.size.x) * Factory.CELL
	var at := _area.get_center() - out * (deep / 2.0 - 1.35)
	var yaw := atan2(out.x, out.y)
	_coop = Transform2D(-yaw, at)
	_door = _coop * Vector2(-0.55, 2.15)
	var coop := PlazaLife.model("coop", "pen")
	coop.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, _level(), at.y) - from)
	add_child(coop)
	var wide: float = (r.size.x if int(field.side) % 2 == 0 else r.size.y) * Factory.CELL
	var meal := _coop * Vector2(minf(wide / 2.0 - 0.9, 2.6), 2.1)
	var trough := PlazaLife.model("trough", "pen")
	trough.transform = Transform3D(Basis(Vector3.UP, yaw + 0.35), Vector3(meal.x, Island.height(meal.x, meal.y), meal.y) - from)
	add_child(trough)
	var body := StaticBody3D.new()
	for box: Array in [[Vector3(2.4, 2.1, 1.8), Vector3(0, 1.05, 0)], [Vector3(0.46, 0.9, 1.3), Vector3(1.38, 0.5, 0)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.position = box[1]
		body.add_child(shape)
	coop.add_child(body)
	_posts = [[meal, 0.62]]
	for cell in Fields.points_of(field):
		var w := Factory.cell_to_world(cell)
		_posts.append([Vector2(w.x, w.z) - out * 1.55, 0.72])
	var n := clampi(roundi(r.get_area() / 4.0), 3, PLACES.hen)
	for k in n + CHICKS:
		var p := _free()
		_hens.append({"at": p, "way": randf() * TAU, "goal": p, "does": "stand", "wait": randf() * 3.0, "step": randf() * TAU, "peck": 0.0, "pace": 0.0, "in": false, "chick": k >= n, "size": randf_range(0.94, 1.08)})
	var pale := n / 2
	for part: Array in [["hen_body", n - pale], ["hen_head", n - pale], ["pale_body", pale], ["pale_head", pale], ["hen_leg", n * 2], ["chick", CHICKS]]:
		var one := PlazaLife.model(part[0], "pen")
		var node := MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = one.get_child(0).mesh
		node.multimesh.instance_count = part[1]
		node.material_override = one.get_child(0).material_override
		node.visibility_range_end = SEEN
		node.custom_aabb = AABB(Vector3(-_area.size.x, -2, -_area.size.y), Vector3(_area.size.x * 2, 4, _area.size.y * 2))
		if part[0] in ["hen_leg", "chick"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.free()
		add_child(node)
		_many[part[0]] = node.multimesh
	_draw()


## On the highest ground under the coop: its feet go deep.
func _level() -> float:
	var high := -INF
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-0.7, 0.7]:
			var p := _coop * Vector2(x, z)
			high = maxf(high, Island.height(p.x, p.y))
	return high - 0.02


func _free() -> Vector2:
	for k in 20:
		var p := _area.position + Vector2(randf(), randf()) * _area.size
		if _kept_off(p).distance_to(p) < 0.01:
			return p
	return _door


## Where it has to be instead, so as not to be in the coop, a basket or the trough, or through the fence.
func _kept_off(p: Vector2) -> Vector2:
	var q := _coop.affine_inverse() * p
	if absf(q.x) < 1.9 and q.y > -1.3 and q.y < 1.25:                   # round the house, by the shortest way
		var ways := [Vector2(1.9, q.y), Vector2(-1.9, q.y), Vector2(q.x, 1.25)]
		ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(q) < b.distance_to(q))
		p = _coop * (ways[0] as Vector2)
	elif absf(q.x + 0.55) < 0.42 and q.y >= 1.25 and q.y < 2.0:         # nor up the side of the ramp
		p = _coop * Vector2(-0.55 + (0.42 if q.x > -0.55 else -0.42), q.y)
	for post: Array in _posts:
		if p.distance_to(post[0]) < post[1]:
			p = post[0] + (post[0].direction_to(p) if p != post[0] else Vector2.RIGHT) * post[1]
	return p.clamp(_area.position, _area.end)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or Vector2(eye.global_position.x, eye.global_position.z).distance_to(_area.get_center()) > SEEN + 8.0:
		return
	var night: bool = Town.hour() >= INDOORS[0] or Town.hour() < INDOORS[1]
	var her := Vector2(player.global_position.x, player.global_position.z) if player else Vector2.INF
	var visits := _area.grow(1.6).has_point(her)
	for k in _hens.size():
		_live(_hens[k], delta, night, her, visits)
	for k in _hens.size():
		for other in range(k + 1, _hens.size()):
			var a: Dictionary = _hens[k]
			var b: Dictionary = _hens[other]
			var near := 0.17 if a.chick and b.chick else 0.5
			var gap: float = a.at.distance_to(b.at)
			if gap < near and gap > 0.001 and not a.in and not b.in:
				var push: Vector2 = a.at.direction_to(b.at) * (near - gap) * minf(delta * 6.0, 0.5)
				a.at = _kept_off(a.at - push)
				b.at = _kept_off(b.at + push)
	_draw()


func _live(h: Dictionary, delta: float, night: bool, her: Vector2, visits: bool) -> void:
	h.wait -= delta
	if h.in:
		if not night and h.wait <= 0.0:                # out again, one after the other
			h.in = false
			h.at = _door
			h.wait = 0.0
		return
	if night:
		h.goal = _door
		h.does = "walk"
		if h.at.distance_to(_door) < 0.35:
			h.in = true
			h.wait = randf_range(1.0, 9.0)
			return
	elif h.wait <= 0.0:
		var what := randf()
		h.wait = randf_range(1.5, 4.5)
		if h.chick:                                    # the little ones run after the first
			h.does = "walk"
			h.goal = _kept_off(_hens[0].at + Vector2.from_angle(randf() * TAU) * randf_range(0.35, 0.8))
		elif visits and what < 0.55:
			h.does = "walk"
			h.goal = _kept_off(her + Vector2.from_angle(randf() * TAU) * randf_range(0.8, 1.5))
			h.wait = 5.0
		elif what < 0.70:
			h.does = "peck"
		elif what < 0.93:
			h.does = "walk"
			h.goal = _free()
			h.wait = 8.0
		else:
			h.does = "stand"
	var far: float = h.at.distance_to(h.goal)
	if h.does == "walk" and far < 0.12:
		h.does = "peck" if randf() < 0.6 else "stand"
		h.wait = randf_range(1.2, 3.5)
	var walks: bool = h.does == "walk"
	h.pace = move_toward(h.pace, SPEED * (1.5 if h.chick and far > 0.8 else 1.0) if walks else 0.0, delta * 1.6)
	if walks:
		var to: Vector2 = h.goal - h.at
		h.way = lerp_angle(h.way, atan2(to.x, to.y), minf(delta * 5.0, 1.0))
	var next: Vector2 = h.at + Vector2(sin(h.way), cos(h.way)) * h.pace * delta
	var kept := _kept_off(next)
	if her.distance_to(kept) < 0.5:                    # out from under her feet
		kept = _kept_off(her + (her.direction_to(kept) if kept != her else Vector2.RIGHT) * 0.5)
	if kept.distance_to(next) > 0.02 and walks and randf() < delta * 2.0:
		h.goal = _free()
	h.at = kept
	h.step += h.pace * delta * 21.0
	h.peck = move_toward(h.peck, 1.0 if h.does == "peck" else 0.0, delta * 3.0)


func _draw() -> void:
	var seen := {"hen_body": 0, "pale_body": 0, "chick": 0, "hen_leg": 0}
	var grown := 0
	for h: Dictionary in _hens:
		var y := Island.height(h.at.x, h.at.y)
		var size: float = 0.0001 if h.in else h.size
		var at := Transform3D(Basis(Vector3.UP, h.way).scaled(Vector3.ONE * size), Vector3(h.at.x, y, h.at.y) - global_position if is_inside_tree() else Vector3.ZERO)
		var going: float = h.pace / SPEED
		if h.chick:
			at.origin.y += absf(sin(h.step * 1.4)) * 0.012 * going
			_many.chick.set_instance_transform(seen.chick, at)
			seen.chick += 1
			continue
		var now: float = Time.get_ticks_msec() / 1000.0 + h.size * 40.0
		var dab: float = h.peck * (0.62 + 0.38 * sin(now * 7.0) if fmod(now, 2.6) < 1.7 else 0.4)      # scratches about, looks up, goes on
		var body := at * Transform3D(Basis(Vector3.RIGHT, dab * 0.62) * Basis(Vector3.BACK, sin(h.step) * 0.05 * going), Vector3(0, HIP.y, 0)) * Transform3D(Basis(), Vector3(0, -HIP.y, 0))
		var kind := "hen" if grown % 2 == 0 else "pale"
		var look: float = sin(now * 0.7) * 0.5 * (1.0 - h.peck) * (1.0 - going)
		var head := body * Transform3D(Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, dab * 1.15), NECK + Vector3(0, 0, sin(h.step * 2.0) * 0.016 * going))
		_many[kind + "_body"].set_instance_transform(seen[kind + "_body"], body)
		_many[kind + "_head"].set_instance_transform(seen[kind + "_body"], head)
		seen[kind + "_body"] += 1
		for s: float in [-1.0, 1.0]:
			var leg := at * Transform3D(Basis(Vector3.RIGHT, sin(h.step + (PI if s > 0.0 else 0.0)) * 0.55 * going), Vector3(HIP.x * s, HIP.y, 0))
			_many.hen_leg.set_instance_transform(seen.hen_leg, leg)
			seen.hen_leg += 1
		grown += 1
