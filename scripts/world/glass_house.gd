class_name GlassHouse
extends RefCounted
## The glass workshop in the Sunspire Desert, as Gathering builds it: mud walls, and a dome with eyes of coloured glass.
## In front of it a screen of panes throws its colours on the sand, and moves them along with the sun; and there's a
## dead tree that has glass on its branches. The floor is y = 0, the front is +Z.

const WIDE := 3.1
const BACK := -2.9
const WALL := 1.7                 # the room ends here, and the porch begins
const FRONT := 4.3
const TOP := 2.95
const DOME := Vector3(0.75, 3.34, -0.55)
const MUD := Color("d9a883")
const PALE := Color("ecd2b4")
const POLE := Color("8a6448")
const TILE := Color("d9a58a")
const DYES := [Color("ff8f7d"), Color("ffc766"), Color("6fd3cb"), Color("f29ac0"), Color("7fb4f2"), Color("a9dc8c"), Color("c3a0ee"), Color("ffe9b8")]
const SHAPES := {
	"bottle": [Vector2(0.001, 0), Vector2(0.075, 0.0), Vector2(0.095, 0.03), Vector2(0.10, 0.12), Vector2(0.085, 0.20), Vector2(0.036, 0.27), Vector2(0.027, 0.36), Vector2(0.038, 0.385)],
	"vase": [Vector2(0.001, 0), Vector2(0.05, 0.0), Vector2(0.065, 0.02), Vector2(0.112, 0.12), Vector2(0.118, 0.20), Vector2(0.07, 0.30), Vector2(0.055, 0.34), Vector2(0.09, 0.40)],
	"orb": [Vector2(0.001, 0), Vector2(0.06, 0.012), Vector2(0.105, 0.06), Vector2(0.12, 0.12), Vector2(0.105, 0.18), Vector2(0.06, 0.228), Vector2(0.022, 0.245), Vector2(0.02, 0.275)],
	"drop": [Vector2(0.001, 0), Vector2(0.05, 0.015), Vector2(0.085, 0.06), Vector2(0.09, 0.11), Vector2(0.06, 0.18), Vector2(0.026, 0.25), Vector2(0.012, 0.33)],
	"bell": [Vector2(0.115, 0), Vector2(0.10, 0.03), Vector2(0.082, 0.10), Vector2(0.072, 0.17), Vector2(0.045, 0.22), Vector2(0.016, 0.245), Vector2(0.014, 0.28)],
	"bowl": [Vector2(0.001, 0), Vector2(0.05, 0.0), Vector2(0.056, 0.015), Vector2(0.12, 0.06), Vector2(0.155, 0.12), Vector2(0.165, 0.145)],
}
const HUNG := 1.35               # how much bigger the ones in the tree are
const OVEN := Vector2(-1.75, -1.55)
const SCREEN := Vector2(-5.4, 9.4)
const TREE := Vector2(5.2, 9.6)
const SEAT := Vector2(1.2, 13.6)
const SAND := Vector2(-6.6, 4.4)
const STAND := Vector3(1.75, 0, 3.0)
const GATE := Vector2(11.5, 6.5)
const TOWN := "Coloured glass\nfrom the desert"
const THINGS := [
	Rect2(-3.4, -3.2, 6.8, 0.55), Rect2(-3.4, -3.2, 0.55, 5.2), Rect2(2.85, -3.2, 0.55, 5.2), Rect2(-3.4, 1.35, 1.75, 0.7), Rect2(1.65, 1.35, 1.75, 0.7),      # walls
	Rect2(-3.6, 1.8, 0.35, 2.9), Rect2(3.25, 1.8, 0.35, 2.9), Rect2(-3.6, 4.35, 2.65, 0.4), Rect2(0.95, 4.35, 2.65, 0.4),                                       # the edge of the porch
	Rect2(-2.9, -2.7, 2.3, 2.2), Rect2(1.0, -2.75, 1.9, 1.15), Rect2(2.05, -0.75, 0.85, 1.9), Rect2(-2.95, 1.9, 1.75, 0.65), Rect2(1.1, 2.65, 1.5, 0.75),         # what stands in it
	Rect2(-7.5, 9.0, 4.2, 0.8), Rect2(4.75, 9.15, 0.9, 0.9), Rect2(-0.05, 13.2, 2.5, 0.36), Rect2(-8.0, 3.2, 2.0, 2.3), Rect2(1.85, 5.75, 1.3, 0.7), Rect2(-3.15, 5.55, 0.9, 0.9), Rect2(-7.0, 6.9, 0.4, 0.4), Rect2(6.8, 5.9, 0.4, 0.4)]
const TURNS := [
	Vector2(0, 0.9), Vector2(0, 2.4), Vector2(-0.4, 0.2), Vector2(-0.4, -1.2), Vector2(0.8, -1.3), Vector2(1.8, 0.6), Vector2(0, 3.6), Vector2(-1.0, 2.9), Vector2(0.8, 2.3), Vector2(0.8, 3.7), Vector2(2.75, 3.7), Vector2(2.8, 2.4),
	Vector2(0, 5.2), Vector2(-3.9, 5.1), Vector2(3.9, 5.1), Vector2(-3.9, -3.5), Vector2(3.9, -3.5), Vector2(1.6, 5.35), Vector2(1.6, 6.7), Vector2(3.4, 6.7), Vector2(3.4, 5.3), Vector2(-2.0, 5.3), Vector2(-2.0, 6.7), Vector2(-3.4, 6.7), Vector2(-3.4, 5.3),
	Vector2(-7.8, 8.7), Vector2(-3.0, 8.7), Vector2(-7.8, 10.1), Vector2(-3.0, 10.1), Vector2(4.5, 8.9), Vector2(5.9, 8.9), Vector2(4.5, 10.3), Vector2(5.9, 10.3), Vector2(-0.3, 12.9), Vector2(2.7, 12.9), Vector2(-0.3, 14.2), Vector2(2.7, 14.2),
	Vector2(-5.7, 2.9), Vector2(-5.7, 5.8), Vector2(-8.3, 5.8), Vector2(-8.3, 2.9), Vector2(6.5, 5.6), Vector2(6.5, 6.6), Vector2(7.5, 5.6), Vector2(7.5, 6.6), Vector2(-6.3, 6.6), Vector2(-7.3, 6.6), Vector2(-6.3, 7.6), Vector2(-7.3, 7.6)]
const WHO := [
	[7.5, 21.4, "keep", "o"], [7.5, 18.4, "blow", "a"], [8.4, 20.0, "blow", "a"],
	[8.0, 16.8, "sand", "a"], [13.5, 18.6, "play", "c"], [16.4, 21.6, "rest", "a"],
]
const TALK := [
	["“Slowly. It isn't going anywhere.” “It's dripping.” “Then a little less slowly”", "“What's it going to be?” “A vase.” “It looks like a pear.” “It's going to be a pear”", "The sand goes through the sieve. What's left behind is small stones and one button", "“Don't touch that one.” “It isn't red any more.” “That's when they get you”"],
	["“Stand there. No, there. Now you're blue”", "“This was all lying on the ground, this morning.” “What was?” “The vase”", "“Pippa wants a marble as big as her head.” “How big is her head?” “She's sent a string”", "“Is that one bent?” “It's looking at the tree”"],
	["“Look at the dome. Someone's left the stars on”", "“The sand's still warm.” “It'll be warm till midnight”", "When the wind comes up, you can hear the tree"],
]
const INSIDE := [
	["rug", Vector3(0.3, 0.012, -0.1), 0.0], ["table", Vector3(1.95, 0, -2.15), 0.0], ["bench", Vector3(2.5, 0, 0.2), -PI / 2.0], ["shelf", Vector3(1.95, 1.55, -2.66), 0.0], ["candle", Vector3(2.5, 0.78, -2.3), 0.0],
	["stool", Vector3(-2.35, 0, 0.75), 0.0],
]
const LANTERNS := [Vector3(1.9, 2.55, -1.2), Vector3(-1.9, 2.25, 3.9), Vector3(1.9, 2.25, 3.9)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	for bit: Array in [[Vector3(-2.9, 0.35, -2.0), Vector3(0.44, 1.5, 1.9)], [Vector3(-2.0, 0.55, -2.9), Vector3(2.1, 1.9, 0.44)], [Vector3(0.4, 0.10, -2.9), Vector3(1.7, 0.95, 0.42)], [Vector3(2.9, 0.15, -1.3), Vector3(0.43, 1.05, 1.5)], [Vector3(2.45, 0.35, 1.7), Vector3(1.0, 1.45, 0.44)], [Vector3(-1.75, 0.0, -1.55), Vector3(1.5, 0.85, 1.4)]]:
		out.append([mud(bit[1], MUD.darkened(0.06), int(bit[0].x * 10.0), 0.16), Transform3D(Basis(), bit[0])])
	TeaHouse._block(out, Vector3(0.17, 2.4, 0.17), POLE.lightened(0.1), Transform3D(Basis(Vector3.BACK, 0.07), Vector3(-2.75, 0.9, FRONT - 0.25)))
	return out


static func parts(k: int, _sea: float) -> Array:
	return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _walls() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.6) / 5.0, 0.0, 1.0)


## A lump of mud wall: every edge worn round, and nowhere quite straight.
static func mud(size: Vector3, dye: Color, seeds: int, r := 0.10) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seeds
	noise.frequency = 0.55
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := []
	for axis in 3:
		var some := [-h[axis], -h[axis] + r * 0.35, -h[axis] + r]
		var many := maxi(1, int(ceil((size[axis] - 2.0 * r) / 0.42)))
		for k in range(1, many):
			some.append(lerpf(-h[axis] + r, h[axis] - r, k / float(many)))
		cuts.append(some + [h[axis] - r, h[axis] - r * 0.35, h[axis]])
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			for i in cuts[u].size() - 1:
				for j in cuts[v].size() - 1:
					var at := []
					var ns := []
					var uvs := []
					for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var p := Vector3.ZERO
						p[axis] = s * h[axis]
						p[u] = cuts[u][q.x]
						p[v] = cuts[v][q.y]
						var core := p.clamp(-h + Vector3.ONE * r, h - Vector3.ONE * r)
						var n := (p - core).normalized()
						var bump := noise.get_noise_3dv(p * 2.2)
						at.append(core + n * (r + 0.035 * bump))
						ns.append(n)
						uvs.append(Vector2(p.z, p.y) if axis == 0 else Vector2(p.x, p.z) if axis == 1 else Vector2(p.x, p.y))
					Palette._facet(st, at, ns, uvs, Palette._tone(dye, 0))
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


## Something turned round: rings of (how wide, how high), seen from outside, or from inside.
static func spun(rings: Array, dye: Color, kind := 0, sides := 28, inside := false, wobble := 0.0) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := []
	for i in rings.size():
		var t: Vector2 = rings[mini(i + 1, rings.size() - 1)] - rings[maxi(i - 1, 0)]
		normals.append(Vector2(t.y, -t.x).normalized() * (-1.0 if inside else 1.0))
	for i in rings.size() - 1:
		for k in sides:
			var at := []
			var ns := []
			var uvs := []
			for q: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var a := TAU * q.y / sides
				var out := Vector3(cos(a), 0, sin(a))
				var ring: Vector2 = rings[q.x]
				at.append(out * (ring.x + wobble * noise.get_noise_3d(cos(a) * 2.0, ring.y * 2.0, sin(a) * 2.0)) + Vector3(0, ring.y, 0))
				ns.append((out * normals[q.x].x + Vector3(0, normals[q.x].y, 0)).normalized())
				uvs.append(Vector2(a * rings[0].x, ring.y))
			Palette._facet(st, at, ns, uvs, Palette._tone(dye, kind))
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


static func _walls() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for row in 12:                                                           # tiles, a row at a time
		var some := []
		for k in 10:
			TeaHouse._put(some, Vector3(0.60, 0.07, 0.585), TILE.lerp([Color("cd9880"), Color("e3b89c"), Color("d6a184")][rng.randi() % 3], 0.55 * float(rng.randi() % 3) / 2.0), Vector3((k - 4.5) * 0.612, -0.035, BACK + 0.32 + row * 0.597))
		out.append(OldBridge._chunk(some))
	TeaHouse._put(out, Vector3(1.8, 0.14, 0.46), TeaHouse.STONE.lerp(PALE, 0.5), Vector3(0, -0.20, FRONT + 0.42))
	var lay := func(size: Vector3, at: Vector3, seeds: int) -> void:
		out.append([mud(size, MUD.lightened(0.025 * (seeds % 3)), seeds), Transform3D(Basis(), at)])
	for row in 3:                                                            # mud goes up a lift at a time
		lay.call(Vector3(6.2, 1.06, 0.46 - row * 0.02), Vector3(0, 0.48 + row * 0.98, BACK), 3 + row)
		for s: float in [-1.0, 1.0]:
			if row != 1:
				lay.call(Vector3(0.46 - row * 0.02, 1.06, 4.75), Vector3(s * 2.9, 0.48 + row * 0.98, -0.6), 10 + row + int(s) * 4)
			else:                                                             # with a window in it
				lay.call(Vector3(0.44, 1.06, 1.75), Vector3(s * 2.9, 1.46, -2.10), 20 + int(s))
				lay.call(Vector3(0.44, 1.06, 2.05), Vector3(s * 2.9, 1.46, 0.75), 24 + int(s))
			if row < 2:
				lay.call(Vector3(1.55 - row * 0.03, 1.06, 0.48 - row * 0.02), Vector3(s * 2.42, 0.48 + row * 0.98, WALL), 30 + row + int(s) * 4)
	TeaHouse._put(out, Vector3(4.4, 0.20, 0.36), POLE, Vector3(0, 2.07, WALL))
	lay.call(Vector3(6.2, 0.84, 0.44), Vector3(0, 2.57, WALL), 44)
	return out


static func _shell() -> Array:
	var out := []
	for k in 9:                                                              # poles across, that stick out at both sides
		FireHut._log(out, Vector3(-3.55 - 0.05 * (k % 3), 2.76, BACK + 0.42 + k * 0.47), Vector3(3.52 + 0.06 * (k % 2), 2.76, BACK + 0.42 + k * 0.47), 0.075, POLE.darkened(0.04 * (k % 3)))
	var y := TOP
	for slab: Array in [[Vector3(5.9, 0.16, 1.5), Vector3(0, y, -2.15)], [Vector3(5.9, 0.16, 1.45), Vector3(0, y, 1.0)], [Vector3(2.8, 0.15, 1.9), Vector3(-1.5, y, -0.55)], [Vector3(1.4, 0.15, 1.9), Vector3(2.3, y, -0.55)]]:
		out.append([mud(slab[0], PALE, 50 + out.size(), 0.05), Transform3D(Basis(), slab[1])])
	for s: float in [-1.0, 1.0]:                                             # the rim round the roof
		out.append([mud(Vector3(0.40, 0.52, 5.0), MUD.lightened(0.05), 60 + int(s), 0.14), Transform3D(Basis(), Vector3(s * 2.9, 3.18, -0.6))])
		out.append([mud(Vector3(6.2, 0.55, 0.40), MUD.lightened(0.07), 64 + int(s), 0.14), Transform3D(Basis(), Vector3(0, 3.18, BACK if s < 0.0 else WALL))])
		for z: float in [BACK, WALL]:
			out.append([spun([Vector2(0.27, 0), Vector2(0.27, 0.25), Vector2(0.22, 0.38), Vector2(0.12, 0.50), Vector2(0.001, 0.56)], MUD.lightened(0.08), 0, 16, false, 0.02), Transform3D(Basis(), Vector3(s * 2.9, 3.35, z))])
	out.append([spun([Vector2(1.45, -0.42), Vector2(1.43, 0.0), Vector2(1.36, 0.10), Vector2(1.16, 0.11)], MUD.lightened(0.10), 0, 36, false, 0.015), Transform3D(Basis(), DOME)])
	var cup := []
	var hollow := [Vector2(1.20, -0.42)]
	for i in 13:
		var a := PI * 0.5 * i / 12.0
		cup.append(Vector2(maxf(1.27 * cos(a), 0.001), 0.10 + 1.12 * sin(a)))
		hollow.append(Vector2(maxf(1.20 * cos(a), 0.001), 0.02 + 1.10 * sin(a)))
	out.append([spun(cup, PALE.lightened(0.06), 0, 36, false, 0.018), Transform3D(Basis(), DOME)])
	out.append([spun(hollow, PALE, 0, 30, true), Transform3D(Basis(), DOME)])
	out.append([spun([Vector2(0.11, 0), Vector2(0.10, 0.10), Vector2(0.045, 0.16), Vector2(0.09, 0.25), Vector2(0.045, 0.34), Vector2(0.03, 0.42), Vector2(0.001, 0.60)], Color("d8a24a"), 2, 14), Transform3D(Basis(), DOME + Vector3(0, 1.20, 0))])
	for eye: Array in _eyes():
		out.append([Palette.cyl_shape(eye[2] + 0.04, eye[2] + 0.055, 0.09, MUD), Transform3D(_facing(eye[1]), eye[0])])
	var flue := Vector3(OVEN.x, 0, OVEN.y - 0.15)                            # the chimney, thinner as it goes up
	for row in 4:
		out.append([spun([Vector2(0.27 - row * 0.022, 0), Vector2(0.26 - row * 0.022, 0.30), Vector2(0.245 - row * 0.022, 0.62)], MUD.darkened(0.03 * (row % 2)), 0, 18, false, 0.02), Transform3D(Basis(), flue + Vector3(0, 2.45 + row * 0.58, 0))])
	out.append([spun([Vector2(0.19, 0), Vector2(0.27, 0.05), Vector2(0.27, 0.14), Vector2(0.15, 0.16), Vector2(0.14, 0.02)], MUD.darkened(0.12), 0, 18), Transform3D(Basis(), flue + Vector3(0, 4.76, 0))])
	for x: float in [-2.85, -1.15, 1.15, 2.85]:
		FireHut._log(out, Vector3(x, -0.05, FRONT - 0.2), Vector3(x, 2.42, FRONT - 0.2), 0.075, POLE)
	FireHut._log(out, Vector3(-3.15, 2.45, FRONT - 0.2), Vector3(3.15, 2.45, FRONT - 0.2), 0.07, POLE.darkened(0.06))
	for s: float in [-1.0, 1.0]:
		for t: float in [-0.52, 0.0, 0.52]:                                      # bars and a frame in the windows
			TeaHouse._put(out, Vector3(0.10, 1.02, 0.06), POLE.darkened(0.1), Vector3(s * 2.9, 1.46, -0.75 + t))
		for y_: float in [0.98, 1.46, 1.94]:
			TeaHouse._put(out, Vector3(0.10, 0.06, 1.06), POLE.darkened(0.1), Vector3(s * 2.9, y_, -0.75))
	return out


## The eyes in the dome: [middle, which way they look, how big].
static func _eyes() -> Array:
	var out := []
	for ring: Array in [[0.30, 9, 0.105], [0.68, 7, 0.10], [1.06, 4, 0.085]]:
		for k in ring[1]:
			var a: float = TAU * (k + 0.5 * (out.size() % 2)) / ring[1]
			var n := Vector3(cos(a) * cos(ring[0]), sin(ring[0]) * 1.1, sin(a) * cos(ring[0])).normalized()
			out.append([DOME + Vector3(cos(a) * cos(ring[0]) * 1.265, 0.10 + 1.12 * sin(ring[0]), sin(a) * cos(ring[0]) * 1.265), n, ring[2]])
	return out


## Turned so that what stood up looks along n.
static func _facing(n: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, n))


static func panes() -> Array:
	return []


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(6.4, 1.2, 7.4), Transform3D(Basis(), Vector3(0, -0.6, 0.7)))
	v._solid(house, Vector3(1.8, 0.2, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, -0.22, FRONT + 0.48)))
	v._solid(house, Vector3(6.2, 3.4, 0.48), Transform3D(Basis(), Vector3(0, 1.7, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.48, 3.4, 4.8), Transform3D(Basis(), Vector3(s * 2.9, 1.7, -0.6)))
		v._solid(house, Vector3(1.55, 3.4, 0.48), Transform3D(Basis(), Vector3(s * 2.42, 1.7, WALL)))
	v._solid(house, Vector3(3.4, 1.4, 0.48), Transform3D(Basis(), Vector3(0, 2.75, WALL)))
	if not walls:
		return
	v._solid(house, Vector3(6.0, 0.2, 4.8), Transform3D(Basis(), Vector3(0, TOP, -0.6)))
	v._solid(house, Vector3(2.1, 0.95, 2.1), Transform3D(Basis(), DOME + Vector3(0, 0.45, 0)))
	for x: float in [-2.85, -1.15, 1.15, 2.85]:
		v._solid(house, Vector3(0.17, 2.4, 0.17), Transform3D(Basis(), Vector3(x, 1.2, FRONT - 0.2)))


# ---- glass ----

static var _see: ShaderMaterial


## Clear in the middle and deep at the rims, and it takes the light in. `heat`: still soft, out of the fire;
## `grow`: how far it has been blown.
static func clear_glass() -> ShaderMaterial:
	if _see == null:
		_see = ShaderMaterial.new()
		_see.shader = Shade.of("
shader_type spatial;
uniform float day = 1.0;
uniform float night = 0.0;
instance uniform float heat = 0.0;
instance uniform float grow = 1.0;
void vertex() {
	vec2 out_ = length(VERTEX.xz) > 0.0001 ? normalize(VERTEX.xz) : vec2(0.0);
	vec3 blob = vec3(out_.x, 0.0, out_.y) * 0.055 * sqrt(max(sin(3.14159 * clamp(UV.y * 0.92 + 0.04, 0.0, 1.0)), 0.0));
	blob.y = UV2.y - 0.15 * (1.0 - UV.y);
	VERTEX = mix(blob, VERTEX, grow);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(3.4));
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.6);
	vec3 hot = mix(vec3(1.0, 0.10, 0.01), vec3(1.0, 0.36, 0.06), heat) * (1.0 - 0.45 * f);
	ALBEDO = mix(c * mix(1.0, 0.55, f), hot * 0.4, heat);
	ALPHA = mix(mix(COLOR.a, 0.95, f), 1.0, heat);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	EMISSION = c * (0.10 + 0.32 * f) * day * (1.0 - heat) + mix(c, vec3(1.0, 0.62, 0.30), 0.55 * (1.0 - f) * smoothstep(0.7, 0.1, UV.y)) * UV.x * night * 1.3 * (1.0 - heat) + hot * heat * 1.15;
}
")
	return _see


static func vessel(st: SurfaceTool, at: Transform3D, shape: String, dye: Color, thick := 0.55, lit := 0.0) -> void:
	var rough: Array = SHAPES[shape]
	var ring := []
	for i in rough.size() - 1:
		for j in 3:
			ring.append((rough[i] as Vector2).cubic_interpolate(rough[i + 1], rough[maxi(i - 1, 0)], rough[mini(i + 2, rough.size() - 1)], j / 3.0))
	ring.append(rough[-1])
	const SIDES := 18
	var tall: float = rough[-1].y
	var c := Color(dye, thick)
	for i in ring.size() - 1:
		for k in SIDES:
			var p := []
			var n := []
			for q: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var a := TAU * q.y / SIDES
				var t: Vector2 = ring[mini(q.x + 1, ring.size() - 1)] - ring[maxi(q.x - 1, 0)]
				p.append(Vector3(cos(a) * maxf(ring[q.x].x, 0.001), ring[q.x].y, sin(a) * maxf(ring[q.x].x, 0.001)))
				n.append(Vector3(cos(a) * t.y, -t.x, sin(a) * t.y).normalized())
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal((at.basis * n[j]).normalized())
				st.set_uv(Vector2(lit, p[j].y / tall))
				st.set_uv2(Vector2(0, (at.origin + at.basis.y * tall).y))
				st.set_color(c)
				st.add_vertex(at * p[j])


static func one(shape: String, dye: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	vessel(st, Transform3D(), shape, dye, 0.55, 1.0)
	st.index()
	return st.commit()


## A flat pane, and one behind it so that it's glass from both sides.
static func _pane(st: SurfaceTool, at: Transform3D, size: Vector2, dye: Color) -> void:
	for s: float in [1.0, -1.0]:
		var p := [Vector3(-size.x, -size.y, 0), Vector3(-size.x, size.y, 0), Vector3(size.x, size.y, 0), Vector3(size.x, -size.y, 0)]
		for j: int in ([0, 1, 2, 0, 2, 3] if s > 0.0 else [0, 2, 1, 0, 3, 2]):
			st.set_normal((at.basis * Vector3(0, 0, s)).normalized())
			st.set_uv(Vector2(0, 1))
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(dye, 0.80))
			st.add_vertex(at * (p[j] * 0.5))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.GLOW)
	for eye: Array in _eyes():
		var b := _facing(eye[1])
		var dye: Color = DYES[int(absf(eye[0].x * 37.0 + eye[0].z * 11.0)) % 7]
		for face: float in [1.0, -1.0]:
			var mid: Vector3 = eye[0] + eye[1] * (0.052 if face > 0.0 else -0.09)
			for k in 12:
				TownKit.tri(st, mid + eye[1] * 0.02 * face, mid + b * Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)) * eye[2], mid + b * Vector3(cos(TAU * (k + 1) / 12.0), 0, sin(TAU * (k + 1) / 12.0)) * eye[2], eye[1] * face, dye)
	TownKit.kind(st, TownKit.MATTE)
	const CLOTH := [Color("e8836c"), Color("fbeedd"), Color("6fb7b2"), Color("fbeedd"), Color("eab35e"), Color("fbeedd")]
	for k in 30:                                                             # the awning, with the wind under it
		var at := func(i: float, t: float) -> Vector3:
			var sag := 0.16 * sin(PI * t) + 0.035 * sin(i * 0.62) * t
			return Vector3((i - 15.0) * 0.203, lerpf(2.86, 2.55, t) - sag, lerpf(WALL + 0.24, FRONT - 0.12, t))
		for j in 7:
			var a: Vector3 = at.call(k, j / 7.0)
			var b: Vector3 = at.call(k + 1, j / 7.0)
			var c: Vector3 = at.call(k + 1, (j + 1) / 7.0)
			var d: Vector3 = at.call(k, (j + 1) / 7.0)
			for face: float in [1.0, -1.0]:
				var n := (c - a).cross(b - a).normalized()
				n = (n if n.y > 0.0 else -n) * face
				TownKit.tri(st, a, b, c, n, CLOTH[k / 2 % 6])
				TownKit.tri(st, a, c, d, n, CLOTH[k / 2 % 6])
		if k % 2 == 0:                                                         # a scallop to each stripe
			var a: Vector3 = at.call(k, 1.0)
			var b: Vector3 = at.call(k + 2, 1.0)
			for i in 6:
				var p := a.lerp(b, i / 6.0)
				var q := a.lerp(b, (i + 1) / 6.0)
				for face: float in [1.0, -1.0]:
					TownKit.tri(st, p, q, q - Vector3(0, 0.05 + 0.13 * sin(PI * (i + 1) / 6.0), 0), Vector3(0, 0, face), CLOTH[k / 2 % 6])
					TownKit.tri(st, p, q - Vector3(0, 0.05 + 0.13 * sin(PI * (i + 1) / 6.0), 0), p - Vector3(0, 0.05 + 0.13 * sin(PI * i / 6.0), 0), Vector3(0, 0, face), CLOTH[k / 2 % 6])
	return st.commit()


## A piece of a branch, thinner at the far end, and round where it bends.
static func _limb(out: Array, a: Vector3, b: Vector3, r0: float, r1: float, dye: Color) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var long := a.distance_to(b)
	out.append([spun([Vector2(r0 * 0.7, -r0 * 0.5), Vector2(r0, 0), Vector2(r1, long), Vector2(r1 * 0.7, long + r1 * 0.5), Vector2(0.001, long + r1 * 0.7)], dye, 1, 10 if r0 > 0.05 else 6), Transform3D(Basis(side, up, side.cross(up)), a)])


## The tree: [the wood, the hooks on it]. Every other hook is hers.
static func _tree() -> Array:
	var wood := []
	var hooks := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var bark := Color("c3b19c")
	var up := [Vector3(0, -0.3, 0), Vector3(0.06, 0.25, 0.03), Vector3(0.11, 0.75, 0.08), Vector3(0.02, 1.2, 0.12), Vector3(0.03, 1.6, 0.05), Vector3(0.14, 2.0, -0.02), Vector3(0.08, 2.45, -0.10)]
	for i in 6:
		_limb(wood, up[i], up[i + 1], 0.25 - i * 0.028, 0.222 - i * 0.028, bark)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		_limb(wood, Vector3(cos(a) * 0.62, -0.25, sin(a) * 0.62), Vector3(cos(a) * 0.28, 0.06, sin(a) * 0.28), 0.045, 0.085, bark)
		_limb(wood, Vector3(cos(a) * 0.28, 0.06, sin(a) * 0.28), Vector3(0.04 + cos(a) * 0.08, 0.50, 0.04 + sin(a) * 0.08), 0.085, 0.10, bark)
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf_range(-0.2, 0.2)
		var from: Vector3 = up[5].lerp(up[6], 0.9 * (k % 3) / 2.0) if k % 2 else up[4].lerp(up[5], 0.3 + 0.6 * (k % 4) / 3.0)
		var far := rng.randf_range(1.5, 2.0)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var bend := rng.randf_range(-0.35, 0.35)
		var line := [from]
		for j in range(1, 7):                                                    # out, up, and a little down again at the end
			var t := j / 6.0
			line.append(from + out * far * t + side * bend * sin(PI * t) + Vector3(0, 1.0 * t - 0.45 * t * t * t + rng.randf_range(-0.05, 0.05), 0))
		for j in 6:
			_limb(wood, line[j], line[j + 1], 0.10 - j * 0.0145, 0.0855 - j * 0.0145, bark)
		for j in [2, 3, 4, 5]:
			var s := -1.0 if j % 2 else 1.0
			var tip: Vector3 = line[j] + side * s * (0.55 - 0.05 * j) + out * 0.25 + Vector3(0, 0.30, 0)
			_limb(wood, line[j], tip, 0.034, 0.018, bark)
			_limb(wood, tip, tip + side * s * 0.05 + out * 0.10 + Vector3(0, 0.26, 0), 0.018, 0.006, bark)
			_limb(wood, tip, tip + side * s * 0.24 + Vector3(0, 0.10, 0), 0.014, 0.005, bark)
		hooks.append(line[3] - Vector3(0, 0.05, 0))
		hooks.append(line[5] - Vector3(0, 0.02, 0))
	return [wood, hooks]


static func gift() -> Array:
	var out := []
	TeaHouse._put(out, Vector3(0.84, 0.05, 0.42), POLE, Vector3(0, 0.30, 0))
	for x: float in [-0.36, 0.36]:
		TeaHouse._put(out, Vector3(0.05, 0.28, 0.36), POLE.darkened(0.1), Vector3(x, 0.14, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for k in 12:                                                              # a cloth under it, hanging over the front
		var a := Vector3(-0.30 + k * 0.05, 0.328, 0.214)
		var low := 0.13 + 0.012 * (k % 2)
		for q: Array in [[a, a + Vector3(0.05, 0, 0), a + Vector3(0.05, -low, 0.012)], [a, a + Vector3(0.05, -low, 0.012), a + Vector3(0, -low, 0.012)]]:
			TownKit.tri(st, q[0], q[1], q[2], Vector3.BACK, [Color("fbeedd"), Color("e8836c")][int(k in [2, 3, 8, 9])])
	return [out, st.commit()]


static func wares() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one_: Array in [["vase", -0.29, -0.05, 2, 1.0], ["bottle", -0.07, -0.09, 0, 1.0], ["orb", 0.10, 0.08, 1, 0.8], ["bowl", 0.27, -0.03, 3, 0.8], ["drop", -0.15, 0.11, 4, 0.7]]:
		vessel(st, Transform3D(Basis.from_scale(Vector3.ONE * one_[4]), Vector3(one_[1], 0.326, one_[2])), one_[0], DYES[one_[3]])
	st.index()
	return st.commit()


## A glassblower's pipe with a piece on it: [the pipe, the glass, when it began].
static func worked(who: Node3D, k: int) -> Array:
	var out := []
	FireHut._log(out, Vector3(0, -0.30, 0), Vector3(0, 0.55, 0), 0.012, Color("77717c"))
	FireHut._log(out, Vector3(0, -0.07, 0), Vector3(0, 0.12, 0), 0.018, POLE)
	var pipe := GatheringView._joined(out)
	pipe.top_level = true
	who.add_child(pipe)
	var shape: String = ["vase", "drop"][k % 2]
	var lump := GatheringView._thing(pipe, one(shape, DYES[2 + k]), clear_glass(), Vector3(0, -0.27 - SHAPES[shape][-1].y * 0.8, 0), 60.0)
	lump.scale = Vector3.ONE * 0.8
	return [pipe, lump, k * 9.0]


static func furnish(v: GatheringView, house: Node3D, _sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var wood := []
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the oven
	var oven := Vector3(OVEN.x, 0, OVEN.y)
	var belly := []
	for i in 12:
		var a := PI * 0.5 * i / 11.0
		belly.append(Vector2(maxf(0.92 * cos(a), 0.001), 0.62 + 0.86 * sin(a)))
	wood.append([spun([Vector2(0.98, -0.02), Vector2(0.98, 0.55), Vector2(0.92, 0.62)] + belly, MUD.darkened(0.05), 0, 30, false, 0.03), Transform3D(Basis(), oven)])
	wood.append([spun([Vector2(0.27, 0), Vector2(0.27, 1.25)], MUD, 0, 18, false, 0.02), Transform3D(Basis(), oven + Vector3(0, 1.30, -0.15))])
	for k in 9:                                                               # bricks round its mouth
		var a := lerpf(-0.12, PI + 0.12, k / 8.0)
		wood.append([mud(Vector3(0.17, 0.115, 0.26), Color("c27a5c").darkened(0.05 * (k % 3)), 90 + k, 0.025), Transform3D(Basis(Vector3.BACK, a), oven + Vector3(cos(a) * 0.36, 0.74 + sin(a) * 0.36, 0.90))])
	TeaHouse._put(wood, Vector3(1.0, 0.08, 0.36), TeaHouse.STONE.darkened(0.1), oven + Vector3(0, 0.62, 0.94))
	var fire := MeshInstance3D.new()
	fire.mesh = CylinderMesh.new()
	fire.mesh.top_radius = 0.31
	fire.mesh.bottom_radius = 0.31
	fire.mesh.height = 0.02
	fire.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), oven + Vector3(0, 0.80, 0.90))
	fire.material_override = _ember()
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house.add_child(fire)
	var light := MushroomHouse.glim(oven + Vector3(0.25, 0.95, 1.45), 5.5, 1.5)
	light.light_color = Color("ff9448")
	house.add_child(light)
	v._solid(house, Vector3(1.75, 1.5, 1.8), Transform3D(Basis(), oven + Vector3(0, 0.75, 0)))
	house.add_child(v._steam(oven + Vector3(0, 5.0, -0.15), 0.08, 20, 1.2))
	# pipes against the wall, tongs, and what stands on the table and the shelves
	for k in 4:
		FireHut._log(wood, Vector3(-2.28 + k * 0.13, 0.02, 1.18), Vector3(-2.30 + k * 0.14, 1.55, 1.40), 0.013, Color("77717c"))
		FireHut._log(wood, Vector3(-2.30 + k * 0.139, 1.35, 1.375), Vector3(-2.30 + k * 0.14, 1.55, 1.405), 0.021, POLE)
	for one_: Array in [["bowl", 1.55, 0.78, -2.05, 1], ["vase", 1.95, 0.78, -2.25, 2], ["bottle", 2.2, 0.78, -2.0, 0], ["drop", 1.65, 1.58, -2.60, 3], ["bottle", 1.95, 1.58, -2.62, 4], ["orb", 2.25, 1.58, -2.60, 6]]:
		vessel(glass, Transform3D(Basis(), Vector3(one_[1], one_[2], one_[3])), one_[0], DYES[one_[4]])
	for y: float in [0.42, 0.90, 1.38]:                                       # and the rack on the porch, where they cool
		TeaHouse._put(wood, Vector3(1.55, 0.05, 0.40), POLE.lightened(0.08), Vector3(-2.10, y, 2.20))
	for x: float in [-2.84, -1.36]:
		for z: float in [2.04, 2.36]:
			TeaHouse._put(wood, Vector3(0.06, 1.62, 0.06), POLE, Vector3(x, 0.81, z))
	for k in 12:
		vessel(glass, Transform3D(Basis().scaled(Vector3.ONE * [1.0, 0.86, 0.94][k % 3]), Vector3(-2.65 + (k % 4) * 0.36, [0.445, 0.925, 1.405][k / 4], 2.20 + 0.04 * (k % 2))), ["bottle", "bowl", "vase", "orb", "vase", "drop", "bottle"][k * 3 % 7], DYES[k * 5 % 8])
	v._solid(house, Vector3(1.6, 1.6, 0.45), Transform3D(Basis(), Vector3(-2.10, 0.8, 2.20)))
	# the screen
	var foot := GatheringView._ground(house, SCREEN.x, SCREEN.y)
	var stand := Transform3D(Basis(), foot)
	const COLS := 6
	const ROWS := 5
	for x: float in [-1.95, 1.95]:
		TeaHouse._put(wood, Vector3(0.16, 3.6, 0.16), POLE, foot + Vector3(x, 1.5, 0))
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(wood, foot + Vector3(x, 0.9, 0), foot + Vector3(x, -0.1, s * 0.38), 0.09, 0.09, POLE.darkened(0.08))
	for y: float in [0.42, 3.10]:
		TeaHouse._put(wood, Vector3(4.2, 0.13, 0.13), POLE.darkened(0.05), foot + Vector3(0, y, 0))
	TeaHouse._block(wood, Vector3(4.6, 0.06, 0.30), POLE.lightened(0.1), Transform3D(Basis(Vector3.RIGHT, 0.32), foot + Vector3(0, 3.34, 0.13)))
	TeaHouse._block(wood, Vector3(4.6, 0.06, 0.30), POLE.lightened(0.06), Transform3D(Basis(Vector3.RIGHT, -0.32), foot + Vector3(0, 3.34, -0.13)))
	for i in range(1, COLS):
		TeaHouse._put(wood, Vector3(0.05, 2.62, 0.06), POLE.darkened(0.12), foot + Vector3((i - COLS * 0.5) * 0.625, 1.76, 0))
	for j in range(1, ROWS):
		TeaHouse._put(wood, Vector3(3.80, 0.05, 0.055), POLE.darkened(0.12), foot + Vector3(0, 0.46 + j * 0.523, 0))
	var light_on_sand := Colours.new()
	for i in COLS:
		for j in ROWS:
			var far := Vector2(i - 2.5, (j - 1.0) * 1.05).length()                 # the sun, and what comes round it
			var dye: Color = DYES[[1, 0, 3, 2, 4, 6][clampi(int(far * 1.25 + 0.2), 0, 5)]]
			if (i + j) % 5 == 4:
				dye = DYES[7]
			var mid := Vector3((i - 2.5) * 0.625, 0.72 + j * 0.523, 0)
			_pane(glass, stand * Transform3D(Basis(), mid), Vector2(0.58, 0.48), dye)
			light_on_sand.dyes.append(Vector3(pow(dye.r, 2.6), pow(dye.g, 2.6), pow(dye.b, 2.6)) * 1.08)
	light_on_sand.position = foot
	light_on_sand.main = v.main
	house.add_child(light_on_sand)
	v._solid(house, Vector3(4.1, 3.3, 0.18), Transform3D(Basis(), foot + Vector3(0, 1.65, 0)))
	# the tree
	var root := GatheringView._ground(house, TREE.x, TREE.y)
	var tree := _tree()
	for part: Array in tree[0]:
		wood.append([part[0], Transform3D(Basis(), root) * part[1]])
	v._solid(house, Vector3(0.5, 2.6, 0.5), Transform3D(Basis(), root + Vector3(0, 1.3, 0)))
	var string := SurfaceTool.new()
	string.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(string, TownKit.MATTE)
	var hers := []
	for k in tree[1].size():
		var from: Vector3 = root + tree[1][k]
		var long: float = [0.16, 0.30, 0.22, 0.38][k * 3 % 4]
		if k % 2:
			hers.append(from - Vector3(0, long, 0))
			continue
		TownKit.tube(string, from, from - Vector3(0, long, 0), 0.005, 0.005, Color("e8dcc4"), 4)
		var shape: String = ["orb", "bell", "drop"][k / 2 % 3]
		vessel(glass, Transform3D(Basis.from_scale(Vector3.ONE * HUNG), from - Vector3(0, long + SHAPES[shape][-1].y * HUNG - 0.01, 0)), shape, DYES[k * 3 % 8], 0.55, 1.0)
	house.add_child(MushroomHouse.glim(root + Vector3(0.3, 2.0, 0.6), 7.0, 1.1))
	# a seat with a view, sand to sift, poles with lights
	var seat := GatheringView._ground(house, SEAT.x, SEAT.y)
	wood.append([mud(Vector3(2.3, 0.62, 0.52), MUD, 80, 0.12), Transform3D(Basis(), seat + Vector3(0, 0.12, 0))])
	for k in 3:
		wood.append([mud(Vector3(0.68, 0.10, 0.44), [Color("d9677c"), Color("f2dfc4"), Color("4f9f9c")][k], 84 + k, 0.045), Transform3D(Basis(), seat + Vector3((k - 1) * 0.72, 0.46, 0))])
	var bench := StaticBody3D.new()
	bench.position = seat
	bench.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.58, 0.02)])
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(2.3, 0.50, 0.52)
	box.position.y = 0.25
	bench.add_child(box)
	house.add_child(bench)
	var heap := GatheringView._ground(house, SAND.x - 0.5, SAND.y)
	wood.append([SaltHut.heap(0.80, 0.62, 31, Color("f3dfbd")), Transform3D(Basis(), heap - Vector3(0, 0.03, 0))])
	var fine := GatheringView._ground(house, SAND.x + 0.15, SAND.y + 0.75)
	wood.append([SaltHut.heap(0.34, 0.26, 33, Color("fdf3e0")), Transform3D(Basis(), fine - Vector3(0, 0.02, 0))])
	wood.append([spun([Vector2(0.30, 0), Vector2(0.31, 0.12), Vector2(0.285, 0.12), Vector2(0.28, 0.03), Vector2(0.001, 0.03)], POLE.lightened(0.12), 1, 22), Transform3D(Basis(Vector3.RIGHT, 0.16), fine + Vector3(0, 0.34, 0))])
	for s: float in [-1.0, 1.0]:
		FireHut._log(wood, fine + Vector3(s * 0.36, -0.1, -0.02), fine + Vector3(s * 0.33, 0.44, 0), 0.022, POLE)
	for k in 2:
		wood.append([spun([Vector2(0.16, 0), Vector2(0.20, 0.30), Vector2(0.175, 0.30), Vector2(0.16, 0.24), Vector2(0.001, 0.24)], [Color("8f8a96"), POLE][k], [2, 1][k], 18), Transform3D(Basis(), GatheringView._ground(house, SAND.x - 0.1 - k * 0.55, SAND.y - 0.92))])
	v._solid(house, Vector3(1.4, 0.8, 1.4), Transform3D(Basis(), heap + Vector3(0, 0.1, 0)))
	for at: Vector2 in [Vector2(-6.8, 7.1), Vector2(7.0, 6.1)]:
		var pole := GatheringView._ground(house, at.x, at.y)
		FireHut._log(wood, pole - Vector3(0, 0.3, 0), pole + Vector3(0, 2.95, 0), 0.065, POLE)
		v._thing(house, FireHut._lights(Vector3(signf(at.x) * 3.1, 2.48, FRONT - 0.2), pole + Vector3(0, 2.85, 0)), paint, Vector3.ZERO, 90.0)
	for x: float in [-1.35, 1.35]:                                            # aloes in pots, by the step
		var at := GatheringView._ground(house, x, FRONT + 0.75)
		wood.append([spun([Vector2(0.13, -0.05), Vector2(0.21, 0.16), Vector2(0.20, 0.30), Vector2(0.235, 0.35), Vector2(0.20, 0.36), Vector2(0.19, 0.31), Vector2(0.001, 0.31)], Color("b8674a"), 0, 20), Transform3D(Basis(), at)])
		for k in 11:
			var a := k * 2.4
			var out := Vector3(cos(a), 0, sin(a))
			TownKit.leaf(string, at + Vector3(0, 0.31, 0) + out * 0.03, (out * (0.35 + 0.07 * k) + Vector3.UP).normalized(), (Vector3.UP * 0.5 - out).normalized(), 0.42 - 0.012 * k, Color("7fb08a").lightened(0.03 * (k % 3)))
	# the stand for the pipe, and mint tea
	for x: float in [-0.52, 0.42]:
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(wood, STAND + Vector3(x, 0, s * 0.20), STAND + Vector3(x, 0.98, -s * 0.05), 0.045, 0.045, POLE)
	TeaHouse._beam(wood, STAND + Vector3(-0.52, 0.45, 0), STAND + Vector3(0.42, 0.45, 0), 0.04, 0.04, POLE.darkened(0.1))
	v._solid(house, Vector3(1.05, 0.9, 0.36), Transform3D(Basis(), STAND + Vector3(-0.05, 0.45, 0)))
	var tray := GatheringView._ground(house, -2.7, 6.0)
	wood.append([spun([Vector2(0.20, -0.05), Vector2(0.22, 0.10), Vector2(0.10, 0.22), Vector2(0.10, 0.36), Vector2(0.42, 0.44), Vector2(0.44, 0.47), Vector2(0.001, 0.47)], TILE, 0, 26), Transform3D(Basis(), tray)])
	wood.append([spun([Vector2(0.09, 0), Vector2(0.115, 0.05), Vector2(0.11, 0.12), Vector2(0.05, 0.19), Vector2(0.045, 0.23), Vector2(0.012, 0.29), Vector2(0.001, 0.30)], Color("d8a24a"), 2, 18), Transform3D(Basis(), tray + Vector3(-0.12, 0.47, -0.05))])
	TeaHouse._beam(wood, tray + Vector3(-0.03, 0.55, -0.05), tray + Vector3(0.10, 0.70, -0.05), 0.022, 0.022, Color("d8a24a"))
	for k in 3:
		vessel(glass, Transform3D(Basis().scaled(Vector3(0.36, 0.62, 0.36)), tray + Vector3(0.17 + 0.05 * (k % 2), 0.47, -0.20 + k * 0.17)), "vase", [DYES[2], DYES[5], DYES[1]][k])
	v._solid(house, Vector3(0.75, 0.5, 0.75), Transform3D(Basis(), tray + Vector3(0, 0.25, 0)))
	v._touch(house, "glass.mint", Vector3(0.95, 0.55, 0.95), tray + Vector3(0, 0.55, 0))
	house.add_child(v._joined(wood))
	glass.index()
	var clear := GatheringView._thing(house, glass.commit(), clear_glass(), Vector3.ZERO, 120.0)
	clear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v._thing(house, string.commit(), paint, Vector3.ZERO, 60.0)
	house.add_child(MushroomHouse.glim(Vector3(0, 1.9, FRONT + 0.7), 7.0, 0.9))
	house.add_child(MushroomHouse.glim(DOME + Vector3(0, 0.2, 0), 4.5, 0.8))
	var pipe := Pipe.new()
	pipe.position = STAND + Vector3(0, 1.0, 0)
	pipe.hooks = hers
	house.add_child(pipe)
	v.pipe = pipe
	v._touch(house, "glass.blow", Vector3(1.5, 0.6, 0.5), STAND + Vector3(0, 1.0, 0))


## What's behind the oven's mouth.
static func _ember() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("
shader_type spatial;
render_mode unshaded;
varying vec3 here;
float dice(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { here = VERTEX; }
void fragment() {
	vec2 p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * here.xz * 11.0;
	p += vec2(soft(p * 0.7 + TIME * 0.5), soft(p * 0.7 + 9.0 - TIME * 0.4)) * 1.6;
	float n = soft(p + vec2(0.0, TIME * 0.9)) * 0.55 + soft(mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * p * 2.3 + TIME) * 0.45;
	float d = length(here.xz) / 0.31;
	ALBEDO = mix(vec3(0.62, 0.07, 0.01), vec3(1.6, 0.78, 0.26), smoothstep(0.25, 0.8, n + 0.35 * (1.0 - d))) * mix(1.0, 0.35, smoothstep(0.55, 1.0, d));
}
")
	return mat


## What the screen does to the sunlight. Whatever is behind it, seen from the sun, takes the colour of the pane that
## the light came through: the sand, and whoever stands there.
class Colours extends MeshInstance3D:
	var dyes := PackedVector3Array()          # column by column, from below
	var main: Node
	var _wait := 0.0
	var _dye := ShaderMaterial.new()

	func _ready() -> void:
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 110.0
		mesh = BoxMesh.new()
		mesh.size = Vector3(20, 9, 20)
		_dye.shader = Shade.of("
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_depth_texture, filter_nearest;
uniform vec3 dyes[30];
uniform mat4 to_screen;
uniform vec3 way = vec3(0.0, -1.0, 0.3);
uniform float much = 0.0;
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(seen, SCREEN_UV, 0.0).r, 1.0);
	vec3 p = (to_screen * INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float far = p.z / way.z;
	vec2 on = (p - way * far).xy;
	vec2 cell = (on - vec2(-1.875, 0.4585)) / vec2(0.625, 0.523);
	vec3 c = vec3(1.0);
	if (far > 0.08 && far < 13.0 && cell.x > 0.0 && cell.y > 0.0 && cell.x < 6.0 && cell.y < 5.0) {
		vec2 e = min(fract(cell), 1.0 - fract(cell));
		float soft_ = 0.03 + 0.02 * far;
		float in_ = smoothstep(0.02, 0.05 + soft_, e.x) * smoothstep(0.02, 0.05 + soft_, e.y);
		c = mix(c, dyes[int(cell.x) * 5 + int(cell.y)], in_ * much * smoothstep(13.0, 7.0, far));
	}
	ALBEDO = c;
}
")
		_dye.render_priority = -1
		_dye.set_shader_parameter("dyes", dyes)
		material_override = _dye

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.25
		var sun: DirectionalLight3D = main.get_node("DayNight")._sun
		var at: Transform3D = (get_parent() as Node3D).global_transform * Transform3D(Basis(), position)
		var way := at.basis.inverse() * -sun.global_basis.z
		var much := smoothstep(0.10, 0.28, -way.y) * smoothstep(0.1, 0.5, sun.light_energy) * smoothstep(0.02, 0.12, absf(way.z)) if sun.visible else 0.0
		GlassHouse.clear_glass().set_shader_parameter("night", smoothstep(0.45, 0.05, sun.light_energy) if sun.visible else 1.0)
		GlassHouse.clear_glass().set_shader_parameter("day", clampf(sun.light_energy, 0.12, 1.0) if sun.visible else 0.12)
		visible = much > 0.01
		_dye.set_shader_parameter("to_screen", at.affine_inverse())
		_dye.set_shader_parameter("way", way)
		_dye.set_shader_parameter("much", much)


## The pipe on its stand. When she lifts a hand it goes and gets a lump of glass out of the fire, and blows it itself;
## what comes of it is hung in the tree, and stays there.
class Pipe extends Node3D:
	const REST := Vector3(0, 0, PI / 2.0)
	var hooks := []
	var _pipe: Node3D
	var _lump: MeshInstance3D
	var _t := -1.0
	var _n := 0
	var _from := Transform3D()
	var _hung := []

	func _ready() -> void:
		var out := []
		FireHut._log(out, Vector3(0, -0.62, 0), Vector3(0, 0.62, 0), 0.018, Color("8f8a96"))
		FireHut._log(out, Vector3(0, 0.12, 0), Vector3(0, 0.50, 0), 0.030, GlassHouse.POLE.lightened(0.12))
		_pipe = GatheringView._joined(out)
		_pipe.material_overlay = Arcane.born()
		_pipe.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		_pipe.set_instance_shader_parameter("light", 0.0)
		add_child(_pipe)
		_pipe.transform = _home()
		while _n < hooks.size() and StoryState.has_flag("place:glass:hung:%d" % _n):
			_hang(_new(_n), _n)
			_n += 1

	func _home() -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)

	static func shape(k: int) -> String:
		return ["orb", "drop", "bell", "bottle"][k % 4]

	func _new(k: int) -> MeshInstance3D:
		var it := MeshInstance3D.new()
		it.mesh = GlassHouse.one(shape(k), GlassHouse.DYES[[3, 1, 4, 0, 2, 6, 5, 7][k % 8]])
		it.material_override = GlassHouse.clear_glass()
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.visibility_range_end = 90.0
		add_child(it)
		return it

	func _hang(it: MeshInstance3D, k: int) -> void:
		it.set_instance_shader_parameter("heat", 0.0)
		it.set_instance_shader_parameter("grow", 1.0)
		it.transform = _place(k)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		TownKit.kind(st, TownKit.MATTE)
		var from: Vector3 = hooks[k % hooks.size()] - position
		TownKit.tube(st, from, from + Vector3(0, 0.42, 0), 0.005, 0.005, Color("e8dcc4"), 4)
		_hung.append([it, GatheringView._thing(self, st.commit(), TownGrowth._material(TownKit.PAINT), Vector3.ZERO, 50.0)])

	func _place(k: int) -> Transform3D:
		return Transform3D(Basis.from_scale(Vector3.ONE * GlassHouse.HUNG), hooks[k % hooks.size()] - position - Vector3(0, GlassHouse.SHAPES[shape(k)][-1].y * GlassHouse.HUNG - 0.01, 0))

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		return true

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		_t += delta
		var home := _home()
		var mouth := Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(GlassHouse.OVEN.x, 0.86, GlassHouse.OVEN.y + 1.62) - position)
		var door := Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, 1.45, 1.9) - position)
		var up := Transform3D(Basis(), Vector3(-1.15, 0.62, 0.35))
		var way := home
		for leg: Array in [[0.0, 0.9, up], [0.9, 1.7, door], [1.7, 2.5, mouth], [3.1, 3.9, door], [3.9, 4.8, up], [9.0, 10.2, home]]:
			way = way.interpolate_with(leg[2], smoothstep(leg[0], leg[1], _t))
		way.basis = way.basis * Basis(Vector3.UP, 5.0 * clampf(_t - 2.5, 0.0, 6.5))
		_pipe.transform = way
		_pipe.set_instance_shader_parameter("light", 0.5 * smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(9.2, 10.2, _t)))
		if _t > 2.8 and _t < 8.4 and _lump == null:
			if _hung.size() >= hooks.size():                                        # the tree's full: the oldest makes room
				for old: Node in _hung.pop_front():
					old.queue_free()
			_lump = _new(_n)
		if _lump and _t < 8.4:
			var tall: float = GlassHouse.SHAPES[shape(_n)][-1].y
			_lump.transform = way * Transform3D(Basis(), Vector3(0, -0.60 - tall * GlassHouse.HUNG, 0)).scaled_local(Vector3.ONE * GlassHouse.HUNG)
			var grow := 0.0
			for puff in 3:                                                         # three breaths
				grow += smoothstep(4.9 + puff * 0.85, 5.5 + puff * 0.85, _t) / 3.0
			_lump.set_instance_shader_parameter("grow", grow)
			_lump.set_instance_shader_parameter("heat", 1.0 - smoothstep(6.0, 8.2, _t))
			_from = _lump.transform
		elif _lump:
			var k := smoothstep(8.4, 10.8, _t)
			_lump.transform = _from.interpolate_with(_place(_n), k)
			_lump.position.y += 0.9 * sin(PI * k)
			if _t > 10.8:
				_hang(_lump, _n)
				_lump = null
				if _n < hooks.size():
					StoryState.set_flag("place:glass:hung:%d" % _n)
				_n += 1
				Sound.at("ding", global_transform * (hooks[(_n - 1) % hooks.size()] - position), -9.0, 0.1)
		if _t > 11.0:
			_t = -1.0


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * GatheringView._ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way_, what]
	return {
		"keep": [on.call(-0.35, -1.5, Vector3(-1, 0, 0.1), "idle"), on.call(1.6, -1.35, Vector3(0.1, 0, -1), "idle"), on.call(-0.95, 3.3, Vector3(-0.6, 0, -1), "idle"), on.call(0.35, 3.7, Vector3(0, 0, 1), "idle"), out.call(3.9, 10.6, Vector3(0.8, 0, -0.5), "idle")],
		"blow": [on.call(-1.75, 0.35, Vector3(0, 0, -1), "idle"), on.call(0.75, 0.55, Vector3(-0.6, 0, -0.4), "idle"), on.call(0.2, 2.75, Vector3(0, 0, 1), "idle"), out.call(-1.9, 7.0, Vector3(0.4, 0, 1), "idle"), out.call(4.6, 7.0, Vector3(-0.5, 0, 0.8), "idle")],
		"sand": [out.call(-5.55, 5.0, Vector3(-1, 0, 0), "kneel"), out.call(-6.7, 6.0, Vector3(0, 0, -1), "kneel"), out.call(-5.6, 3.7, Vector3(-1, 0, 0), "idle"), out.call(-4.3, 7.3, Vector3(-0.2, 0, 1), "idle")],
		"play": [out.call(-4.6, 10.9, Vector3(-0.3, 0, -1), "idle"), out.call(-6.3, 11.4, Vector3(0.2, 0, 1), "kneel"), out.call(-5.6, 7.9, Vector3(0, 0, 1), "idle"), out.call(3.4, 8.4, Vector3(1, 0, 0.5), "idle")],
		"rest": [out.call(0.75, SEAT.y + 0.02, Vector3.BACK, "sit"), out.call(1.65, SEAT.y + 0.02, Vector3.BACK, "sit"), out.call(6.6, 11.2, Vector3(-0.8, 0, -1), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 4.3 and p.z > -4.1 and p.z < 6.2 or open and (absf(p.x) < 9.0 and p.z > 2.4 and p.z < 16.0)


static func way(p: Vector2, t: Vector2) -> Vector2:
	return Gathering.around("glass", p, t, THINGS, TURNS)
