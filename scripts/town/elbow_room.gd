class_name ElbowRoom
extends RefCounted
## Manners for people on foot: they go round one another, always a little to the right, and nobody
## stops where somebody is already standing. Townsfolk of both kinds use it, and mind the witch too.

const NOTICE := 2.4          # how far off somebody is minded
const CLOSE := 0.95          # shoulder to shoulder, with their elbows
const SPOT := 0.85           # two people don't stand nearer than this
const LOOK := 0.2            # seconds between two looks round


## Who is near enough to mind, on the same floor. Not the one walked with.
static func near(me: Node3D, player: Node3D) -> Array:
	var out := []
	for group: String in ["npc", "townsfolk"]:
		for other: Node3D in me.get_tree().get_nodes_in_group(group):
			if other != me and other.visible and _by(me.global_position, other.global_position, NOTICE):
				out.append(other)
	if player and player.visible and _by(me.global_position, player.global_position, NOTICE):
		out.append(player)
	return out


static func _by(a: Vector3, b: Vector3, reach: float) -> bool:
	return absf(a.y - b.y) < 1.4 and Vector2(a.x - b.x, a.z - b.z).length() < reach


## The way to go so as to pass everybody by, wanting to go `dir`.
static func round_them(at: Vector3, dir: Vector3, others: Array) -> Vector3:
	var right := dir.cross(Vector3.UP)
	var out := dir
	for other: Node3D in others:
		if not is_instance_valid(other):
			continue
		var to := (other.global_position - at).slide(Vector3.UP)
		var far := maxf(to.length(), 0.01)
		var ahead := to.dot(dir)
		if ahead > -0.1 and ahead < NOTICE:   # in the way: step aside, to the right unless they are well over there
			var over := to.dot(right)
			var side := -1.0 if over > 0.28 else 1.0
			out += right * side * clampf(1.0 - absf(over) / CLOSE, 0.0, 1.0) * clampf(1.35 - ahead / NOTICE, 0.0, 1.2) * 1.5
		if far < CLOSE:
			out -= to / far * (1.0 - far / CLOSE) * 1.6
	return out.normalized() if out.length() > 0.05 else right


## Whether somebody stands at a place, or is on the way to stand there.
static func taken(p: Vector3, me: Node3D) -> bool:
	for group: String in ["npc", "townsfolk"]:
		for other: Node3D in me.get_tree().get_nodes_in_group(group):
			if other == me or not other.visible:
				continue
			var goal: Vector3 = other.goal()
			if goal != Vector3.INF and _by(p, goal, SPOT):
				return true
	return false


## The place itself, or the nearest bit of open ground beside it when it is taken.
static func beside(p: Vector3, me: CharacterBody3D) -> Vector3:
	if not taken(p, me):
		return p
	var space := me.get_world_3d().direct_space_state
	for ring: float in [0.95, 1.5, 2.1]:
		for k in 8:
			var q := p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0 + ring) * ring
			if taken(q, me):
				continue
			var way := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), q + Vector3(0, 0.9, 0) + (q - p).normalized() * 0.35, 1)
			var floor := PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.9, 0), q - Vector3(0, 0.5, 0), 1)
			if space.intersect_ray(way).is_empty() and not space.intersect_ray(floor).is_empty():
				return q
	return p


## Whether something is built where a body would be.
static func _filled(p: Vector3, me: CollisionObject3D) -> bool:
	var body := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.2
	shape.height = 1.1
	body.shape = shape
	body.transform.origin = p + Vector3(0, 1.0, 0)
	body.collision_mask = 1 | Solid.LAYER
	body.exclude = [me.get_rid(), Town.witch.get_rid()] if Town.witch != null else [me.get_rid()]
	if not me.get_world_3d().direct_space_state.intersect_shape(body, 1).is_empty():
		return true
	return Factory.column(Factory.world_to_cell(p)).any(func(cell: Vector2i) -> bool: return absf(Factory.height_of(cell) - p.y) < 1.5)


## Where they can stand for a scene: the place itself, or the nearest one that nothing has been built on.
static func clear(p: Vector3, me: CollisionObject3D) -> Vector3:
	if not _filled(p, me):
		return p
	var space := me.get_world_3d().direct_space_state
	for ring: float in [0.5, 0.9, 1.4, 2.0, 2.7, 3.5]:
		for k in 12:
			var q := p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12.0) * ring
			var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.8, 0), q - Vector3(0, 0.8, 0), 1, [me.get_rid()]))
			if floor.is_empty() or floor.normal.y < 0.8 or floor.position.y - Island.height(q.x, q.z) > maxf(p.y - Island.height(p.x, p.z), 0.0) + 0.2:   # not up on it either
				continue
			q.y = floor.position.y + 0.02
			if not _filled(q, me) and not taken(q, me):
				return q
	return p


## Moves a body so that its hips come to rest at `seat`, a point in its model's own space.
static func settle_down(body: Node3D, skeleton: Skeleton3D, hips: int, seat: Vector3, sitting: bool, delta: float, anim: AnimationPlayer = null) -> void:
	if not sitting and body.position.length() < 0.002:
		return
	var want := Vector3.ZERO
	if sitting:
		want = seat - body.basis * (skeleton.transform * skeleton.get_bone_global_pose(hips).origin)
		if anim and anim.current_animation == Gait.DOWN:   # feet on the floor till the seat takes the weight
			want = seat - Basis(Vector3.UP, PI) * (skeleton.transform * Gait.seat(anim, skeleton))
			want.y *= smoothstep(0.35, 0.68, anim.current_animation_position / anim.current_animation_length)
	body.position = body.position.lerp(want, 1.0 - exp(-9.0 * delta))


## Turns somebody at once, but lets the look of them follow: see come_round().
static func face(model: Node3D, direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() < 0.01:
		return
	var was := model.rotation.y
	model.rotation.y = atan2(-direction.x, -direction.z)
	var body: Node3D = model.get_child(0)
	body.rotation.y = PI + wrapf(body.rotation.y - PI + was - model.rotation.y, -PI, PI)


static func come_round(model: Node3D, delta: float) -> void:
	var body: Node3D = model.get_child(0)
	body.rotation.y = lerpf(body.rotation.y, PI, 1.0 - exp(-8.0 * delta))


## Puts somebody a step further on, and leaves the look of them to catch up.
static func shift(who: Node3D, model: Node3D, to: Vector3) -> void:
	var body: Node3D = model.get_child(0)
	var here := body.global_position
	who.global_position = to
	body.global_position = here
