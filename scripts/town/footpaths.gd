class_name Footpaths
extends Node
## Where one can walk in Moonwell. Once the town stands it is felt out half a metre at a time, a little
## each frame, and from then on the townsfolk go round walls, stalls and barrels instead of into them.

const STEP := 0.5
const FROM := Vector2(-62.0, -176.0)
const SIZE := Vector2i(248, 224)
const A_FRAME := 700
const LEDGE := 0.42          # a bigger step than this is a wall or a drop
const ROOM := 0.34

static var _grid: AStarGrid2D

var _next := 0
var _height := PackedFloat32Array()
var _wait := 1.5


func _ready() -> void:
	_grid = null
	_height.resize(SIZE.x * SIZE.y)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if _next == 0:
		_grid = null
		for i in _height.size():
			_height[i] = Town._surface(FROM.x + (i % SIZE.x) * STEP, FROM.y + (i / SIZE.x) * STEP)
		set_meta("grid", _blank())
	var grid: AStarGrid2D = get_meta("grid")
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = ROOM
	cap.height = 1.1
	q.shape = cap
	q.collision_mask = 1
	var space := get_viewport().get_world_3d().direct_space_state
	for k in A_FRAME:
		if _next >= _height.size():
			_grid = grid
			set_physics_process(false)
			return
		var c := Vector2i(_next % SIZE.x, _next / SIZE.x)
		var y := _height[_next]
		var walled := false
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var n := c + side
			if n.x >= 0 and n.y >= 0 and n.x < SIZE.x and n.y < SIZE.y and absf(_height[n.y * SIZE.x + n.x] - y) > LEDGE:
				walled = true
		if not walled:
			q.transform = Transform3D(Basis(), Vector3(FROM.x + c.x * STEP, y + 1.0, FROM.y + c.y * STEP))
			for hit: Dictionary in space.intersect_shape(q, 4):
				if not hit.collider is CharacterBody3D:
					walled = true
		if walled:
			grid.set_point_solid(c)
		_next += 1


static func _blank() -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, SIZE)
	grid.cell_size = Vector2(STEP, STEP)
	grid.offset = FROM
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	return grid


## Something put out for the day, or taken in again: `what` in meters, x and z.
static func block(what: Rect2, there: bool) -> void:
	var a := (what.position - FROM) / STEP
	var b := (what.end - FROM) / STEP
	for y in range(ceili(a.y), floori(b.y) + 1):
		for x in range(ceili(a.x), floori(b.x) + 1):
			_grid.set_point_solid(Vector2i(x, y), there)


static func felt_out() -> bool:
	return _grid != null


## The nearest free cell to a place, or (-1, -1) when it is out of town or hemmed in.
static func _free(p: Vector3) -> Vector2i:
	return free_near(_grid, Vector2i(roundi((p.x - FROM.x) / STEP), roundi((p.z - FROM.y) / STEP)), 5)


static func free_near(grid: AStarGrid2D, c: Vector2i, rings: int) -> Vector2i:
	for ring in rings:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var at := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and grid.is_in_boundsv(at) and not grid.is_point_solid(at):
					return at
	return Vector2i(-1, -1)


## The nearest place to stand with nothing in the way.
static func clear_of(p: Vector3) -> Vector3:
	var c := _free(p) if _grid else Vector2i(-1, -1)
	if c.x < 0:
		return p
	var at := FROM + Vector2(c) * STEP
	return Vector3(at.x, p.y, at.y)


## The same way, but round whatever is in between. What it can't work out it leaves as it was.
static func round_things(from: Vector3, route: Array[Vector3]) -> Array[Vector3]:
	if _grid == null:
		return route
	var out: Array[Vector3] = []
	var at := from
	for stop: Vector3 in route:
		if Vector2(stop.x - at.x, stop.z - at.z).length() > 1.4:
			var a := _free(at)
			var b := _free(stop)
			if a.x >= 0 and b.x >= 0:
				for c: Vector2i in along(_grid, a, b):
					var p := FROM + Vector2(c) * STEP
					out.append(Vector3(p.x, Town._surface(p.x, p.y), p.y))
		out.append(stop)
		at = stop
	return out


## The corners of the way from one cell to another: straight on as far as it is clear.
static func along(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cells := grid.get_id_path(a, b)
	var i := 0
	while i < cells.size() - 1:
		var far := i + 1
		for j in range(mini(cells.size() - 1, i + 40), i + 1, -1):
			if _clear(grid, cells[i], cells[j]):
				far = j
				break
		i = far
		out.append(cells[i])
	return out


static func _clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for i in range(1, n):
		var p := Vector2(a).lerp(Vector2(b), float(i) / n)
		for c: Vector2i in [Vector2i(p.floor()), Vector2i(p.ceil())]:
			if grid.is_point_solid(c):
				return false
	return true
