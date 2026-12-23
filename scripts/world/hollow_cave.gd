class_name HollowCave
extends Node3D
## The rock of one floor of Hollowhearth, grown from a plan: round halls and the ways between them. Floor and
## walls are one skin that climbs steeply past the edge of the plan, and the roof comes down to meet it.
## `edge` says how far a spot is inside the plan (below 0) or in the rock, and `floor_at` how high it lies, so
## whoever lives here can find their way without feeling for the walls.

const STEP := 0.6
const PAST := 2.6            # how far into the rock the skin goes on

var plan: Dictionary
var _noise := FastNoiseLite.new()


## plan: halls [[middle, radius, height]], ways [[from, to, half as wide, height there, height here]], pits
## [[middle, half its size, how deep]], high (the roof), paint {floor, floor2, wall, wall2, roof, deep}, seed.
func grow(of: Dictionary) -> void:
	plan = of
	_noise.seed = plan.get("seed", 1)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.16
	var lo := Vector2(INF, INF)
	var hi := -lo
	for h: Array in plan.halls:
		lo = lo.min(h[0] - Vector2.ONE * (h[1] + PAST))
		hi = hi.max(h[0] + Vector2.ONE * (h[1] + PAST))
	var n := Vector2i(((hi - lo) / STEP).ceil())
	var far := PackedFloat32Array()
	var low := PackedFloat32Array()
	var top := PackedFloat32Array()
	var spots := PackedVector2Array()
	for j in n.y + 1:
		for i in n.x + 1:
			var p := lo + Vector2(i, j) * STEP
			p += Vector2(_noise.get_noise_2d(p.x * 9.0, p.y * 9.0), _noise.get_noise_2d(p.y * 9.0, p.x * 9.0 + 40.0)) * STEP * 0.45
			var d := edge(p)
			spots.append(p)
			far.append(d)
			if d > PAST + 1.0:
				low.append(0.0)
				top.append(0.0)
				continue
			var y := floor_at(p)
			low.append(y + _climb(d))
			top.append(level(p) + _roof(p, d))
	var ground := SurfaceTool.new()
	var roof := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground.set_smooth_group(-1)
	roof.set_smooth_group(-1)
	var c: Dictionary = plan.paint
	for j in n.y:
		for i in n.x:
			var q: Array[int] = [j * (n.x + 1) + i, j * (n.x + 1) + i + 1, (j + 1) * (n.x + 1) + i + 1, (j + 1) * (n.x + 1) + i]
			if minf(minf(far[q[0]], far[q[1]]), minf(far[q[2]], far[q[3]])) > PAST:
				continue
			for t: Array in [[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]:
				var under := t.all(func(k: int) -> bool: return top[q[k]] < low[q[k]] - 0.4)
				var tint := 0.5 + 0.5 * _noise.get_noise_2d(spots[q[t[0]]].x * 2.0, spots[q[t[0]]].y * 2.0)
				for k: int in t:
					var p := spots[q[k]]
					var steep := smoothstep(-0.6, 0.5, far[q[k]])
					var deep := clampf((level(p) - low[q[k]]) / 7.0, 0.0, 1.0)
					var stone: Color = Color(c.floor).lerp(Color(c.floor2), tint).lerp(Color(c.wall).lerp(Color(c.wall2), clampf(tint * 0.7 + (low[q[k]] - level(p)) * 0.07, 0.0, 1.0)), steep)
					ground.set_color(stone.lerp(Color(c.deep), deep))
					ground.add_vertex(Vector3(p.x, low[q[k]], p.y))
				if under:
					continue
				for k: int in [t[0], t[2], t[1]]:
					var p := spots[q[k]]
					roof.set_color(Color(c.roof).lerp(Color(c.wall), tint * 0.6))
					roof.add_vertex(Vector3(p.x, top[q[k]], p.y))
	ground.generate_normals()
	roof.generate_normals()
	for skin: SurfaceTool in [ground, roof]:
		var node := MeshInstance3D.new()
		node.mesh = skin.commit()
		node.material_override = Palette.vertex_paint()
		add_child(node)
		var body := StaticBody3D.new()
		body.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		shape.shape = node.mesh.create_trimesh_shape()
		shape.shape.backface_collision = true
		body.add_child(shape)
		add_child(body)


static func _climb(d: float) -> float:
	return pow(maxf(d + 0.45, 0.0), 1.7) * 3.4


func _roof(p: Vector2, d: float) -> float:
	var high: float = plan.high + _noise.get_noise_2d(p.x * 1.3 + 90.0, p.y * 1.3) * 1.6
	return maxf(high - pow(maxf(d + 2.6, 0.0) / 2.6, 2.0) * plan.high * 0.52, 0.4)


## How far outside the plan a spot is; inside it is below 0.
func edge(p: Vector2) -> float:
	var best := INF
	for h: Array in plan.halls:
		best = minf(best, p.distance_to(h[0]) - h[1])
	for w: Array in plan.ways:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - w[2])
	return best + _noise.get_noise_2d(p.x, p.y) * 0.55


## The height of the plan there, before bumps and pits.
func level(p: Vector2) -> float:
	var sum := 0.0
	var weight := 0.0
	for h: Array in plan.halls:
		var w := exp(-1.6 * maxf(p.distance_to(h[0]) - h[1] + 1.0, 0.0)) + 0.00001
		sum += w * h[2]
		weight += w
	for way: Array in plan.ways:
		var near := Geometry2D.get_closest_point_to_segment(p, way[0], way[1])
		var w := exp(-1.6 * maxf(p.distance_to(near) - way[2] + 1.0, 0.0)) * 0.8 + 0.00001
		sum += w * lerpf(way[3], way[4], near.distance_to(way[0]) / way[0].distance_to(way[1]))
		weight += w
	return sum / weight


func floor_at(p: Vector2) -> float:
	var y := level(p) + _noise.get_noise_2d(p.x * 1.7, p.y * 1.7) * 0.10
	for pit: Array in plan.get("pits", []):
		var off: Vector2 = (p - pit[0]).abs()
		var out: float = off.length() - pit[1].x if pit[1].y == 0.0 else maxf(off.x - pit[1].x, off.y - pit[1].y)
		y -= pit[2] * smoothstep(0.0, -float(pit[3]), out)
	return y


## Keeps a spot out of the rock: the nearest one that is at least `room` inside.
func keep_in(p: Vector2, room: float) -> Vector2:
	for i in 6:
		var d := edge(p) + room
		if d <= 0.0:
			break
		var out := Vector2(edge(p + Vector2(0.2, 0)) - edge(p - Vector2(0.2, 0)), edge(p + Vector2(0, 0.2)) - edge(p - Vector2(0, 0.2)))
		p -= out.normalized() * minf(d, 0.8)
	return p
