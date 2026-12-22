class_name ArcPath
extends RefCounted
## The way a Soaring Ribbon goes: a smooth curve that leaves one cell the way it faces and comes into
## another the way that one faces, rising over whatever is between. Pure math, shared by the
## simulation (how long it is) and the view (what it looks like).

const RIDE := 0.40        # how far over its cell's floor a ribbon runs
const LONGEST := 60.0
const SHORTEST := 5.0
const STEPS := 28


static func points(from: Vector3, from_dir: Vector2i, to: Vector3, to_dir: Vector2i, arch: float) -> PackedVector3Array:
	var a := from + Vector3(0, RIDE, 0) + Vector3(from_dir.x, 0, from_dir.y) * 0.9
	var b := to + Vector3(0, RIDE, 0) - Vector3(to_dir.x, 0, to_dir.y) * 0.9
	var reach := clampf(Vector2(b.x - a.x, b.z - a.z).length() * 0.55, 1.5, 16.0)
	var c := a + Vector3(from_dir.x, 0, from_dir.y) * reach + Vector3(0, arch * 1.33, 0)
	var d := b - Vector3(to_dir.x, 0, to_dir.y) * reach + Vector3(0, arch * 1.33, 0)
	var out := PackedVector3Array()
	for i in STEPS + 1:
		out.append(a.bezier_interpolate(c, d, b, float(i) / STEPS))
	return out


static func length(path: PackedVector3Array) -> float:
	var sum := 0.0
	for i in path.size() - 1:
		sum += path[i].distance_to(path[i + 1])
	return sum
