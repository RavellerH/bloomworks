class_name TreeKit
## Leafy crowns: a dark low-poly core wrapped in tilted cards that each show a cluster of leaves.
## Used by the wild trees (foliage.gd) and the sakura in town.

const SHADER := preload("res://scripts/world/canopy.gdshader")

## Leaf detail this fine (metres) is dropped once it is under a pixel: about 50 m away at 900p.
const FAR_DETAIL := 0.06

static var _pictures: Dictionary = {}   # "leaf" / "blossom" -> ImageTexture
static var _far: SurfaceTool            # fewer, larger cards for the far level of detail


## Starts a crown mesh; draw into it with limb() and puff(), then finish() it.
static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	_far = SurfaceTool.new()
	_far.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## The mesh with two levels of detail: every card, or the wood and cores with a third as many
## cards, each larger.
static func finish(st: SurfaceTool) -> ArrayMesh:
	var arrays := st.commit_to_arrays()
	var far := _far.commit_to_arrays()
	var near_count: int = arrays[Mesh.ARRAY_VERTEX].size()
	var cards: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var close := PackedInt32Array(range(near_count))
	var distant := PackedInt32Array()
	for i in near_count:
		if cards[i].x < 0.5:
			distant.append(i)
	for i: int in far[Mesh.ARRAY_VERTEX].size():
		distant.append(near_count + i)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var joined = arrays[kind]
		joined.append_array(far[kind])
		arrays[kind] = joined
	arrays[Mesh.ARRAY_INDEX] = close
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {FAR_DETAIL: distant})
	return mesh


static func material(picture: String, sway := 0.004, tint_leaves := true, glow := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("cluster", _cluster(picture))
	mat.set_shader_parameter("grain", load("res://assets/textures/craft.png"))
	mat.set_shader_parameter("veined", picture == "leaf")
	mat.set_shader_parameter("sway", sway)
	mat.set_shader_parameter("tint_leaves", tint_leaves)
	mat.set_shader_parameter("glow", glow)
	return mat


## A cut-out cluster: pointed leaves fanning from the middle, or round five-petal blossoms. Red
## holds each leaf's brightness.
static func _cluster(kind: String) -> Texture2D:
	if kind == "leaf":
		return load("res://assets/textures/leaves.png")
	if _pictures.has(kind):
		return _pictures[kind]
	var n := 128
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3 if kind == "leaf" else 8
	var count := 34 if kind == "leaf" else 26
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(float(i) / count) * n * 0.38
		var at := Vector2(n / 2.0, n / 2.0) + Vector2.from_angle(a) * d
		var tone := rng.randf_range(0.25, 1.0)
		var facing := a + rng.randf_range(-0.7, 0.7)
		var long := rng.randf_range(11.0, 15.0) if kind == "leaf" else rng.randf_range(8.0, 11.0)
		var reach := ceili(long) + 1
		for y in range(maxi(int(at.y) - reach, 1), mini(int(at.y) + reach, n - 1)):
			for x in range(maxi(int(at.x) - reach, 1), mini(int(at.x) + reach, n - 1)):
				var p := (Vector2(x, y) - at).rotated(-facing)
				var inside := false
				var shade := tone
				if kind == "leaf":
					var u := p.x / long
					var half := long * 0.42 * (1.0 - u * u) * (1.0 - 0.35 * u)
					inside = absf(u) < 1.0 and absf(p.y) < half
					shade -= 0.25 if absf(p.y) < 0.9 else 0.0
				else:
					var r := long * (0.72 + 0.28 * absf(cos(p.angle() * 2.5)))
					inside = p.length() < r
					shade -= 0.35 if p.length() < long * 0.22 else 0.0
				if inside:
					img.set_pixel(x, y, Color(clampf(shade, 0.0, 1.0), 0.5, 0.5, 1.0))
	img.generate_mipmaps()
	_pictures[kind] = ImageTexture.create_from_image(img)
	return _pictures[kind]


## One puff of foliage: the core plus `cards` leaf cards standing off its surface.
## low/high colour the bottom and top; alpha 0 means "use the instance colour, times this".
static func puff(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, radius: float, crown: Vector3, low: Color, high: Color, cards: int, squash := Vector3.ONE) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 7
	sphere.rings = 3
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var round_: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for idx: int in arrays[Mesh.ARRAY_INDEX]:
		var v := verts[idx]
		var p := centre + v * radius * 0.64 * squash
		_vertex(st, p, _soft(p, centre, crown), _shade(low, high, v.y, 0.62), round_[idx] * Vector2(4, 2), Vector2(0, 1))   # UV2.y: leaves in the shade, not bark
	var turn := rng.randf() * TAU
	for i in cards:
		var y := 1.0 - 2.0 * (i + 0.5) / cards
		var a := turn + i * 2.39996
		var ring := sqrt(1.0 - y * y)
		var out := Vector3(cos(a) * ring, y, sin(a) * ring)
		var mid := centre + out * radius * rng.randf_range(0.78, 0.96) * squash
		var tilt := (out + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.6, 0.6))).normalized()
		var u := tilt.cross(Vector3.UP if absf(tilt.y) < 0.95 else Vector3.RIGHT).normalized().rotated(tilt, rng.randf() * TAU)
		var w := tilt.cross(u)
		var size := radius * rng.randf_range(0.62, 0.82)
		var corners := [-u - w, u - w, u + w, -u + w]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var phase := rng.randf()
		for k: int in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = mid + corners[k] * size
			_vertex(st, p, _soft(p, centre, crown), _shade(low, high, out.y, 1.0), uvs[k], Vector2(1, phase))
			if i % 3 == 0:
				var q: Vector3 = mid + corners[k] * size * 1.6
				_vertex(_far, q, _soft(q, centre, crown), _shade(low, high, out.y, 1.0), uvs[k], Vector2(1, phase))


static func _soft(p: Vector3, centre: Vector3, crown: Vector3) -> Vector3:
	return ((p - centre).normalized() + (p - crown).normalized() * 1.3 + Vector3(0, 0.25, 0)).normalized()


static func _shade(low: Color, high: Color, y: float, dim: float) -> Color:
	var c := low.lerp(high, clampf(y * 0.5 + 0.5, 0.0, 1.0))
	return Color(c.r * dim, c.g * dim, c.b * dim, c.a)


static func _vertex(st: SurfaceTool, p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2) -> void:
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


## A bent, tapering limb through `points`.
static func limb(st: SurfaceTool, points: Array, r0: float, r1: float, low: Color, high: Color, sides := 7) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var t0 := float(k) / (points.size() - 1)
		var t1 := float(k + 1) / (points.size() - 1)
		var axis := (b - a).normalized()
		var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
		var v := axis.cross(u)
		for i in sides:
			var d0 := u * cos(TAU * i / sides) + v * sin(TAU * i / sides)
			var d1 := u * cos(TAU * (i + 1) / sides) + v * sin(TAU * (i + 1) / sides)
			var quad := [a + d0 * lerpf(r0, r1, t0), a + d1 * lerpf(r0, r1, t0), b + d1 * lerpf(r0, r1, t1), b + d0 * lerpf(r0, r1, t1)]
			var normals := [d0, d1, d1, d0]
			var colors := [low.lerp(high, t0), low.lerp(high, t0), low.lerp(high, t1), low.lerp(high, t1)]
			for q: int in [0, 1, 2, 0, 2, 3]:
				_vertex(st, quad[q], normals[q], colors[q], Vector2((i + (1 if q in [1, 2] else 0)) * TAU / sides * r0, (a if q < 2 else b).y), Vector2.ZERO)   # the bark lies round it


## A spreading tree: leaning trunk with root flare, limbs reaching into each puff of the crown.
static func tree(seed: int, bark: Color, height: float, puffs: int, spread: float, puff_size: float, low := Color(0.74, 0.7, 0.78, 0), high := Color(1.06, 1.05, 1.04, 0), cards := 15) -> ArrayMesh:
	var st := begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var thick := height * 0.075
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * height
	var fork := lean + Vector3(0, height * 0.72, 0)
	limb(st, [Vector3(0, -0.15, 0), Vector3(0, height * 0.12, 0)], thick * 1.9, thick * 1.1, bark.darkened(0.15), bark, 8)
	limb(st, [Vector3(0, height * 0.1, 0), lean * 0.2 + Vector3(0, height * 0.35, 0), fork], thick * 1.12, thick * 0.72, bark, bark.lightened(0.1), 8)
	var crown := fork + Vector3(0, spread * 0.45, 0)
	for i in puffs:
		var a := TAU * i / maxf(puffs - 1, 1.0) + rng.randf_range(-0.25, 0.25)
		var top := i == puffs - 1
		var d := 0.0 if top else spread * rng.randf_range(0.6, 0.95)
		var at := fork + Vector3(cos(a) * d, spread * (rng.randf_range(0.85, 1.05) if top else rng.randf_range(0.1, 0.6)), sin(a) * d)
		limb(st, [fork - Vector3(0, height * 0.06, 0), fork.lerp(at, 0.5) - Vector3(0, spread * 0.08, 0), at], thick * 0.5, thick * 0.18, bark, bark.lightened(0.1), 5)
		puff(st, rng, at, puff_size * rng.randf_range(0.85, 1.15) * (1.15 if top else 1.0), crown, low, high, cards, Vector3(1.0, 0.8, 1.0))
	return finish(st)

## A coconut palm: a ringed trunk that leans, a crown of long drooping fronds, each with its row of leaflets.
static func palm(leaflets := 17) -> ArrayMesh:
	var st := begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var top := Vector3(1.5, 8.2, 0.3)
	var rings := 18
	var last := Vector3(-0.05, -0.4, 0)
	for i in rings:
		var u := (i + 1) / float(rings)
		var on := Vector3(1.5 * pow(u, 1.7), -0.4 + 8.6 * u, 0.3 * u)
		var r := lerpf(0.21, 0.125, u) + 0.16 * pow(1.0 - u, 5.0)
		limb(st, [last, on], r * 0.92, r * 1.10, Color("5f4d3a").lerp(Color("8a7257"), u), Color("7d6750").lerp(Color("ab9371"), u), 8)
		last = on
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var nut := top + Vector3(cos(a) * 0.22, -0.20 - 0.08 * (i % 2), sin(a) * 0.22)
		Masonry.lathe(st, nut - Vector3(0, 0.15, 0), [[0.0, 0.02], [0.05, 0.09], [0.14, 0.125], [0.24, 0.09], [0.30, 0.01]], [Color("7c8a3a"), Color("8a6a3c"), Color("9a9a48")][i % 3], 7)
	for i in 17:
		var old := i >= 15
		var a := i * 2.4
		var lift := 1.05 - i * 0.075
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var long := rng.randf_range(3.3, 4.1) * (0.75 if old else 1.0)
		var at := func(u: float) -> Vector3: return top + out * long * u * (1.0 - 0.14 * u) + Vector3(0, lift * 2.6 * u - 3.4 * u * u, 0)
		var green := (Color("a07c46") if old else Color("3f7430").lerp(Color("7fa03e"), rng.randf()))
		for k in leaflets:
			var u := (k + 0.7) / leaflets
			var here: Vector3 = at.call(u)
			var ahead: Vector3 = at.call(minf(u + 0.05, 1.0)) - here if u < 0.95 else here - (at.call(u - 0.05) as Vector3)
			var before: Vector3 = at.call(maxf(u - 1.0 / leaflets, 0.0))
			ahead = ahead.normalized()
			var broad := 0.95 * pow(sin(PI * (0.10 + 0.84 * u)), 0.7)
			var up := side.cross(ahead).normalized()
			if up.y < 0.0:
				up = -up
			var c := green.lerp(Color("c9cf6a"), u * 0.25 + rng.randf() * 0.10)
			for v: Array in [[before - side * 0.022, c.darkened(0.2)], [here, c.darkened(0.1)], [before + side * 0.022, c.darkened(0.2)]]:
				_vertex(st, v[0], up, v[1], Vector2.ZERO, Vector2.ZERO)
			for s: float in [-1.0, 1.0]:
				var tip := here + side * s * broad + ahead * broad * 0.55 + Vector3(0, -broad * rng.randf_range(0.28, 0.52), 0)
				var wide := ahead * (1.55 / leaflets)
				var mid := here.lerp(tip, 0.45) + up * 0.05
				var n := (up + side * s * 0.45).normalized()
				for v: Array in [[here, c.darkened(0.30)], [mid - wide, c.darkened(0.12)], [mid + wide, c.darkened(0.08)], [mid - wide, c.darkened(0.12)], [tip, c.lightened(0.08)], [mid + wide, c.darkened(0.08)]]:
					_vertex(st, v[0], n, v[1], Vector2.ZERO, Vector2.ZERO)
	return st.commit()
