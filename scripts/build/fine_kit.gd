class_name FineKit

## What house pieces look like in timber, stone and brick: lapped boards under a carved cornice, cut stone
## with wedges over its openings, and brick between corners of pale stone. Openings, sizes and slots are
## those they always had; painted faces keep the player's paint and lose only what would hide it.

const T := 4.0
const S := 3.0
const BRASS := Color("c9a85c")
static var _bricks: ShaderMaterial
static var _cut := {}           # [size, colour] -> its block
const LOOK := {
	"timber": {"skin": [Color("f3dcc0"), Color("ecd2b3"), Color("f7e4cc"), Color("e9cdab")], "post": [Color("a06844"), Color("93603f"), Color("ab734d")],
		"foot": [Color("b7a99b"), Color("a99b8e"), Color("c3b6a8")], "door": [Color("7f4f45"), Color("87564a"), Color("774940")], "sash": Color("fbf0de"),
		"roof": [Color("b5654f"), Color("a85b48"), Color("c07058"), Color("9d5443"), Color("b96a53")], "floor": "c98b5a:0.35:boards:8a5a3d", "inside": Color("f6e8d4")},
	"stone": {"skin": [Color("cfcade"), Color("c4bed4"), Color("d9d4e5"), Color("bcb6cd"), Color("d2cbdc")], "post": [Color("a49dba"), Color("9a93b1"), Color("aea7c3")],
		"foot": [Color("8f88a6"), Color("857e9c"), Color("9992ae")], "door": [Color("565a86"), Color("5e6290"), Color("4f537c")], "sash": Color("6a648a"),
		"roof": [Color("6f6a8a"), Color("666181"), Color("787395"), Color("5f5a79"), Color("736f90")], "floor": "b3adc4:0.25:tiles:8f88a6", "inside": Color("e4dfea")},
	"brick": {"skin": [Color("e39a85")], "post": [Color("f0e2d6"), Color("e6d6c9"), Color("f7ebe0")],
		"foot": [Color("c9b8ac"), Color("bdaca1"), Color("d3c3b7")], "door": [Color("48696b"), Color("507376"), Color("416062")], "sash": Color("fbf3ea"),
		"roof": [Color("8a4f5c"), Color("7f4754"), Color("955866"), Color("74404c"), Color("8f5462")], "floor": "a3776a:0.25:herringbone:c49a8b", "inside": Color("f3e3d6")},
	"cottage": {"skin": [CottageKit.LIME], "post": CottageKit.OAK, "foot": CottageKit.STONES, "door": CottageKit.OAK, "sash": CottageKit.OAK[2], "inside": CottageKit.LIME},      # only the openings its own kit hasn't got
}
## half width, foot, head, and what the head is like
const HOLES := {
	"wall_window": [0.7, 1.0, 2.3, ""], "wall_window_box": [0.7, 1.0, 2.3, ""], "wall_window_wide": [1.3, 1.0, 2.3, ""],
	"wall_window_arch": [0.6, 1.0, 2.5, "arch"], "wall_window_round": [0.55, 1.2, 2.3, "round"],
	"wall_door": [0.6, 0.0, 2.3, ""], "wall_door_glass": [0.6, 0.0, 2.3, ""], "wall_door_double": [1.0, 0.0, 2.4, ""], "wall_door_arch": [0.6, 0.0, 2.6, "arch"],
}


## Brickwork half as big as the pattern a player paints with: it's what the wall is built of.
static func bricks() -> Material:
	if _bricks == null:
		_bricks = Motifs.material("brick", LOOK.brick.skin[0], Color("f4e6dc")).duplicate()
		_bricks.set_shader_parameter("scale", 1.8)
	return _bricks


## Cut square, without the worn edges of Palette's: there are hundreds in a house.
static func _put(out: Array, size: Vector3, dye: Color, at: Vector3, turn := Basis()) -> void:
	size = size.snappedf(0.001)
	var key := [size, dye]
	if not _cut.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := size / 2
		var along := size.max_axis_index()
		var tone := Palette._tone(dye, Palette.kind_of(dye))
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			for side: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[axis] = side
				var points := []
				var uv := []
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var p := Vector3.ZERO
					p[axis] = side * h[axis]
					p[u] = q.x * h[u]
					p[v] = q.y * h[v]
					points.append(p)
					uv.append(Vector2(p[v], p[u]) if u == along else Vector2(p[u], p[v]))
				Palette._facet(st, points, [n, n, n, n], uv, tone)
		st.index()
		_cut[key] = Near.commit(st)
	out.append([_cut[key], Transform3D(turn, at)])


static func _beam(out: Array, a: Vector3, b: Vector3, wide: float, deep: float, dye: Color) -> void:
	var way := (b - a).normalized()
	_put(out, Vector3(wide, a.distance_to(b), deep), dye, (a + b) * 0.5, Basis(way.cross(Vector3.BACK), way, Vector3.BACK))


## How far to each side a hole reaches between two heights.
static func _gap(hole: Array, a: float, b: float) -> float:
	if hole.is_empty() or b <= hole[1] or a >= hole[2]:
		return 0.0
	var w: float = hole[0]
	if hole[3] == "":
		return w
	var mid: float = hole[2] - w
	if hole[3] == "arch" and a < mid:
		return w
	var off := absf(clampf(mid, a, b) - mid)
	return sqrt(maxf(w * w - off * off, 0.0))


static func _row(out: Array, dyes: Array, a: float, b: float, y: float, high: float, deep: float, z: float, tilt: float, least: float, most: float, rng: RandomNumberGenerator) -> void:
	var s := a
	while s < b - 0.02:
		var one := snappedf(rng.randf_range(least, most), 0.1)
		if b - s - one < least * 0.6:
			one = b - s
		_put(out, Vector3(one - 0.012, high - 0.012, deep), dyes[rng.randi() % dyes.size()], Vector3(s + one / 2, y + high / 2, z), Basis(Vector3.RIGHT, tilt))
		s += one


static func wall(root: Node3D, material: String, type: String, faces: Dictionary, bare: Dictionary, outside: float, key: String) -> void:
	var look: Dictionary = LOOK[material]
	var rng := CottageKit._luck(key)
	var post: Array = look.post
	var hole: Array = HOLES.get(type, [])
	var out_face := "a" if outside > 0.0 else "b"
	faces = faces.duplicate()
	if bare["b" if out_face == "a" else "a"]:
		faces["b" if out_face == "a" else "a"] = Palette.toon(look.inside)
	if bare[out_face] and material == "brick":
		faces[out_face] = bricks()
	_body(root, hole, faces, post[0], key)
	var w: float = hole[0] if hole else 0.0
	var own := []

	if bare[out_face] and material in ["timber", "stone"]:                  # boards that lap, or cut stone
		var skin := []
		var high := 0.22 if material == "timber" else 0.30
		var rows := roundi(2.44 / high)
		high = 2.44 / rows
		for k in rows:
			var y := 0.34 + k * high
			var free := _gap(hole, y, y + high)
			for side: Array in [[-1.86, 1.86]] if free == 0.0 else [[-1.86, -free - 0.02], [free + 0.02, 1.86]]:
				if material == "timber":
					_row(skin, look.skin, side[0], side[1], y, high + 0.02, 0.026, outside * 0.113, -outside * 0.075, 1.4, 3.8, rng)
				else:
					_row(skin, look.skin, side[0], side[1], y, high, 0.05 + 0.012 * (k % 2), outside * 0.112, 0.0, 0.45, 0.85, rng)
		CottageKit._join(root, skin)

	var foot := []
	var door: bool = not hole.is_empty() and hole[1] == 0.0
	var above := CottageKit._stands_on_another(key)
	for g: Array in [[-1.86, -w - 0.06], [w + 0.06, 1.86]] if door else [[-1.86, 1.86]]:
		if above and material in ["timber", "cottage"]:                        # upstairs it's a sill
			_put(foot, Vector3(g[1] - g[0], 0.26, 0.29), post[1], Vector3((g[0] + g[1]) / 2, 0.14, 0))
			_put(foot, Vector3(g[1] - g[0], 0.06, 0.34), post[2], Vector3((g[0] + g[1]) / 2, 0.30, 0))
			continue
		_row(foot, look.foot, g[0], g[1], 0.0, 0.27, 0.32, 0.0, 0.0, 0.5, 1.0, rng)
		_put(foot, Vector3(g[1] - g[0], 0.07, 0.36), look.foot[2], Vector3((g[0] + g[1]) / 2, 0.30, 0))
	CottageKit._join(root, foot)

	var along := key.ends_with("|1")
	for s: float in [-1.0, 1.0]:                                # nested in one another where walls meet
		var thick := 0.300 - (0.016 if along else 0.0) - (0.008 if s < 0.0 else 0.0)
		var x := s * T / 2
		_put(own, Vector3(thick, S, thick), post[0], Vector3(x, S / 2, 0))
		if material == "cottage":
			continue
		if material == "timber":
			for q: Array in [[0.18, 0.36, 0.07], [0.40, 0.05, 0.03], [2.52, 0.05, 0.03], [2.68, 0.22, 0.06]]:
				_put(own, Vector3(thick + q[2], q[1], thick + q[2]), post[2] if q[1] < 0.1 else post[1], Vector3(x, q[0], 0))
		else:
			for k in 8:
				var more := 0.10 if k % 2 else 0.05
				_put(own, Vector3(thick + more, S / 8 - 0.014, thick + 0.045), post[k % 3], Vector3(x, (k + 0.5) * S / 8, 0))
	# The cornice, and what carries it.
	_put(own, Vector3(T - 0.30, 0.17, 0.29), post[1], Vector3(0, 2.865, 0))
	_put(own, Vector3(T - 0.30, 0.05, 0.37), post[2], Vector3(0, 2.955, 0))
	if material == "stone":
		_put(own, Vector3(T - 0.30, 0.05, 0.33), post[0], Vector3(0, 2.76, 0))
	elif material != "cottage":
		for k in 9:
			_put(own, Vector3(0.09 if material == "timber" else 0.16, 0.12, 0.09), post[k % 3], Vector3(-1.6 + k * 0.4, 2.80, outside * 0.165))
	if hole.is_empty():
		if material == "timber":                                # a rail half way up and a board down the middle
			_put(own, Vector3(0.14, 2.44, 0.05), post[1], Vector3(0, 1.56, outside * 0.135))
			_put(own, Vector3(T - 0.32, 0.11, 0.05), post[2], Vector3(0, 1.56, outside * 0.142))
		else:
			_put(own, Vector3(T - 0.32, 0.12, 0.31), post[2], Vector3(0, 1.56, 0))
	else:
		_surround(own, "timber" if material == "cottage" else material, look, hole, outside)
	CottageKit._join(root, own)
	if hole.is_empty():
		return
	if door:
		_door(root, type, look, hole, key)
	else:
		_window(root, type, look, hole, outside, key)
		if type == "wall_window_box":
			CottageKit._flowers(root, w, hole[1], outside, rng)


## The narrow piece at the end of a slanted wall: the same skin, foot and cornice, and a post at its far end (`far`, 1 or -1).
static func narrow(root: Node3D, material: String, faces: Dictionary, bare: Dictionary, outside: float, far: float, above: bool, key: String) -> void:
	var look: Dictionary = LOOK[material]
	var rng := CottageKit._luck(key + str(far))
	var post: Array = look.post
	var cottage := material == "cottage"
	var half := StructureView.SLANT / 2.0
	var out_face := "a" if outside > 0.0 else "b"
	faces = faces.duplicate()
	if not cottage and bare["b" if out_face == "a" else "a"]:
		faces["b" if out_face == "a" else "a"] = Palette.toon(look.inside)
	if material == "brick" and bare[out_face]:
		faces[out_face] = bricks()
	var own := []
	if cottage and bare.a and bare.b:
		CottageKit._put(own, Vector3(half * 2.0, S, StructureView.WALL), CottageKit.LIME, Vector3(0, S / 2.0, 0))
		CottageKit._join(root, own)
		own = []
	else:
		StructureView._wall_box(root, -half, half, 0.0, S, faces, post[0], "")
	var a := -half + (0.15 if far > 0.0 else 0.10)
	var b := half - (0.10 if far > 0.0 else 0.15)
	if bare[out_face] and material in ["timber", "stone"]:
		var rows := 11 if material == "timber" else 8
		for k in rows:
			var high := 2.44 / rows
			_row(own, look.skin, a, b, 0.34 + k * high, high + (0.02 if material == "timber" else 0.0), 0.026 if material == "timber" else 0.05 + 0.012 * (k % 2), outside * (0.113 if material == "timber" else 0.112), -outside * 0.075 if material == "timber" else 0.0, 0.45, 0.85, rng)
	var mid := Vector3((a + b) / 2.0, 0, 0)
	if above and material in ["timber", "cottage"]:
		_put(own, Vector3(b - a, 0.26, 0.29), post[1], mid + Vector3(0, 0.14, 0))
	elif cottage:
		for row in 2:
			CottageKit._course(own, Vector3(a, row * 0.18, 0), Vector3(b, row * 0.18, 0), 0.18, 0.33 - row * 0.03, rng)
	else:
		_row(own, look.foot, a, b, 0.0, 0.27, 0.32, 0.0, 0.0, 0.5, 1.0, rng)
		_put(own, Vector3(b - a, 0.07, 0.36), look.foot[2], mid + Vector3(0, 0.30, 0))
	if cottage:
		_put(own, Vector3(b - a, 0.22, 0.27), post[1], mid + Vector3(0, S - 0.115, 0))
		_put(own, Vector3(b - a, 0.13, 0.28), post[2], mid + Vector3(0, 0.42, 0))
	else:
		_put(own, Vector3(b - a, 0.17, 0.29), post[1], mid + Vector3(0, 2.865, 0))
		_put(own, Vector3(b - a, 0.05, 0.37), post[2], mid + Vector3(0, 2.955, 0))
	_put(own, Vector3(0.2, S, 0.2), post[0], Vector3(far * half, S / 2.0, 0))
	CottageKit._join(root, own)


static func _body(root: Node3D, hole: Array, faces: Dictionary, trim: Color, key: String) -> void:
	if hole.is_empty():
		StructureView._wall_box(root, -T / 2, T / 2, 0.0, S, faces, trim, key)
		return
	var w: float = hole[0]
	StructureView._wall_box(root, -T / 2, -w, 0.0, S, faces, trim, key)
	StructureView._wall_box(root, w, T / 2, 0.0, S, faces, trim, key)
	var slices := 1 if hole[3] == "" else 16
	var mid: float = hole[2] - w
	for i in slices:
		var x0 := -w + 2.0 * w * i / slices
		var x1 := -w + 2.0 * w * (i + 1) / slices
		var x := (x0 + x1) / 2
		var top: float = hole[2] if hole[3] == "" else mid + sqrt(w * w - x * x)
		var low: float = hole[1] if hole[3] != "round" else mid - sqrt(w * w - x * x)
		if low > 0.001:
			StructureView._wall_box(root, x0, x1, 0.0, low, faces, trim, key)
		StructureView._wall_box(root, x0, x1, top, S, faces, trim, key)


## What goes round an opening: jambs, a sill, and over it a gable of boards, wedges of stone or a ring of them.
static func _surround(out: Array, material: String, look: Dictionary, hole: Array, outside: float) -> void:
	var w: float = hole[0]
	var post: Array = look.post
	var deep := 0.31
	var bend: float = hole[2] - w
	if hole[3] == "":
		var y: float = hole[2]
		if material == "timber":
			_put(out, Vector3(2 * w + 0.34, 0.14, deep + 0.02), post[1], Vector3(0, y + 0.07, 0))
			if y < 2.35 and w < 1.0:
				for s: float in [-1.0, 1.0]:                      # a little gable
					_beam(out, Vector3(s * (w + 0.24), y + 0.15, outside * 0.20), Vector3(0, y + 0.40, outside * 0.20), 0.07, 0.16, post[2])
				_put(out, Vector3(0.13, 0.13, 0.05), BRASS, Vector3(0, y + 0.235, outside * 0.19), Basis(Vector3.BACK, PI / 4))
			else:
				_put(out, Vector3(2 * w + 0.50, 0.06, deep + 0.14), post[2], Vector3(0, y + 0.17, 0))
		else:
			var many := 7 if w < 0.9 else 11
			for k in many:                                        # a flat arch, its middle stone the biggest
				var t := (k + 0.5) / many * 2.0 - 1.0
				var key_stone := k == many / 2
				_put(out, Vector3((2 * w + 0.30) / many - 0.012, 0.32 if key_stone else 0.24, deep + (0.07 if key_stone else 0.01)), post[k % 3], Vector3(t * (w + 0.15), y + (0.15 if key_stone else 0.12), 0), Basis(Vector3.BACK, -t * 0.20))
	else:
		var from := 0.0 if hole[3] == "arch" else -PI
		var many := 11 if hole[3] == "arch" else 20
		var step := (PI - from) / many
		for k in many:
			var a := from + (k + 0.5) * step
			var big: bool = absf(a - PI / 2) < step * 0.5 or hole[3] == "round" and k % 5 == 2
			_put(out, Vector3((w + 0.09) * step * 0.97, 0.26 if big else 0.19, deep + (0.07 if big else 0.0)), post[k % 3], Vector3(cos(a) * (w + 0.085), bend + sin(a) * (w + 0.085), 0), Basis(Vector3.BACK, a - PI / 2))
	if hole[3] == "round":
		return
	var top: float = hole[2] if hole[3] == "" else bend
	for s: float in [-1.0, 1.0]:
		if material == "timber":
			_put(out, Vector3(0.13, top - hole[1], deep), post[1], Vector3(s * (w + 0.055), (top + hole[1]) / 2, 0))
		else:
			var many := roundi((top - hole[1]) / 0.3)
			for k in many:
				var wide := 0.23 if k % 2 else 0.15
				_put(out, Vector3(wide, (top - hole[1]) / many - 0.012, deep), post[k % 3], Vector3(s * (w - 0.01 + wide / 2), lerpf(hole[1], top, (k + 0.5) / many), 0))
	if hole[1] > 0.0:
		_put(out, Vector3(2 * w + 0.44, 0.09, 0.42), post[2], Vector3(0, hole[1] - 0.045, outside * 0.05))
		for s: float in [-1.0, 1.0]:
			_put(out, Vector3(0.10, 0.16, 0.12), post[1], Vector3(s * (w + 0.05), hole[1] - 0.17, outside * 0.17))


static func _window(root: Node3D, type: String, look: Dictionary, hole: Array, outside: float, key: String) -> void:
	var w: float = hole[0]
	var dye: Color = look.sash
	var sash := []
	var bend: float = hole[2] - w
	var bar := func(a: Vector2, b: Vector2, wide: float, deep: float) -> void:
		_beam(sash, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), wide, deep, dye)
	var points := PackedVector2Array()
	if hole[3] == "":
		var leaves := 2 if w < 1.0 else 4
		for k in leaves + 1:
			var x := lerpf(-w + 0.035, w - 0.035, k / float(leaves))
			bar.call(Vector2(x, hole[1]), Vector2(x, hole[2]), 0.07, 0.10)
		for y: float in [hole[1] + 0.035, hole[2] - 0.035]:
			_put(sash, Vector3(2 * w, 0.07, 0.096), dye, Vector3(0, y, 0))
		_put(sash, Vector3(2 * w - 0.1, 0.045, 0.06), dye, Vector3(0, hole[2] - 0.38, 0))
		for k in leaves:                                          # small panes over a clear one
			var x := lerpf(-w, w, (k + 0.5) / leaves)
			bar.call(Vector2(x, hole[2] - 0.38), Vector2(x, hole[2]), 0.028, 0.045)
		points = PackedVector2Array([Vector2(-w, hole[1]), Vector2(w, hole[1]), Vector2(w, hole[2]), Vector2(-w, hole[2])])
	else:
		var from := 0.0 if hole[3] == "arch" else -PI
		var many := 12 if hole[3] == "arch" else 22
		for k in many:
			var a := from + (PI - from) * k / many
			var b := from + (PI - from) * (k + 1) / many
			bar.call(Vector2(cos(a), sin(a)) * (w - 0.03) + Vector2(0, bend), Vector2(cos(b), sin(b)) * (w - 0.03) + Vector2(0, bend), 0.07, 0.10)
			points.append(Vector2(cos(a), sin(a)) * w + Vector2(0, bend))
		if hole[3] == "arch":
			points.append(Vector2(-w, bend))
			points.append_array([Vector2(-w, hole[1]), Vector2(w, hole[1])])
			for x: float in [-w + 0.035, 0.0, w - 0.035]:
				bar.call(Vector2(x, hole[1]), Vector2(x, bend), 0.07 if x != 0.0 else 0.055, 0.10)
			for y: float in [hole[1] + 0.035, bend, hole[1] + 0.47]:
				_put(sash, Vector3(2 * w, 0.07 if y != bend else 0.055, 0.096 if y < bend - 0.5 else 0.07), dye, Vector3(0, y, 0))
			for a: float in [PI * 0.25, PI * 0.5, PI * 0.75]:     # a fan of light
				bar.call(Vector2(cos(a), sin(a)) * 0.20 + Vector2(0, bend), Vector2(cos(a), sin(a)) * w + Vector2(0, bend), 0.035, 0.055)
			for k in 6:
				bar.call(Vector2(cos(PI * k / 6), sin(PI * k / 6)) * 0.20 + Vector2(0, bend), Vector2(cos(PI * (k + 1) / 6), sin(PI * (k + 1) / 6)) * 0.20 + Vector2(0, bend), 0.035, 0.05)
		else:
			for k in 8:
				var a := TAU * k / 8
				bar.call(Vector2(cos(a), sin(a)) * 0.17 + Vector2(0, bend), Vector2(cos(a), sin(a)) * w + Vector2(0, bend), 0.035, 0.055)
				var b := TAU * (k + 1) / 8
				bar.call(Vector2(cos(a), sin(a)) * 0.17 + Vector2(0, bend), Vector2(cos(b), sin(b)) * 0.17 + Vector2(0, bend), 0.035, 0.05)
	CottageKit._join(root, sash)
	root.add_child(_pane(points, outside))
	if key != "":
		CottageKit._solid(root, Vector3(2 * w, hole[2] - hole[1], 0.05), Vector3(0, (hole[1] + hole[2]) / 2, 0), key)


static func _pane(points: PackedVector2Array, outside: float) -> MeshInstance3D:
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := Geometry2D.triangulate_polygon(points)
	var clock := Geometry2D.is_polygon_clockwise(points)
	for k in range(0, order.size(), 3):
		var three := [order[k], order[k + 1], order[k + 2]]
		var area := (points[three[1]] - points[three[0]]).cross(points[three[2]] - points[three[0]])
		if (area > 0.0) == (outside > 0.0):                       # its front looks out
			three.reverse()
		for i: int in three:
			st.set_normal(Vector3(0, 0, outside))
			st.set_uv(Vector2(1, 1) - (points[i] - low) / (high - low))
			st.add_vertex(Vector3(points[i].x, points[i].y, 0))
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = Near.commit(st)
	mi.material_override = CottageKit._glass()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Doors of frame and panel, with a brass knob on both sides; under an arch they're boards.
static func _door(root: Node3D, type: String, look: Dictionary, hole: Array, key: String) -> void:
	var w: float = hole[0]
	var dyes: Array = look.door
	var pair := type == "wall_door_double"
	for s: float in [-1.0, 1.0] if pair else [-1.0]:
		var hinge := StructureView._hinge(root, "Hinge" if s < 0.0 else "Hinge2", s * w)
		var wide := (w if pair else 2 * w) - 0.01
		var tall: float = hole[2] - 0.01
		var leaf := []
		var put := func(size: Vector3, x: float, y: float, z: float, dye: Color) -> void:
			_put(leaf, size, dye, Vector3(-s * x, y, z))
		if hole[3] == "arch":
			var boards := 7
			for k in boards:
				var x := wide * (k + 0.5) / boards
				var off := absf(x - wide / 2)
				var h: float = hole[2] - w + sqrt(maxf(w * w - off * off, 0.0)) - 0.02
				put.call(Vector3(wide / boards - 0.006, h, 0.06), x, h / 2 + 0.01, 0.0, dyes[k % 3])
			for y: float in [0.40, 1.80]:
				for z: float in [-0.037, 0.037]:
					put.call(Vector3(wide * 0.86, 0.06, 0.014), wide * 0.43, y, z, CottageKit.IRON)
					put.call(Vector3(0.12, 0.12, 0.013), wide * 0.86, y, z, CottageKit.IRON)
		else:
			var glass := type != "wall_door"
			for x: float in [0.065, wide - 0.065]:
				put.call(Vector3(0.13, tall, 0.075), x, tall / 2 + 0.005, 0.0, dyes[0])
			var rails := [0.12, 0.92, tall - 0.07] if glass else [0.12, 0.98, 1.36, tall - 0.07]
			for y: float in rails:
				put.call(Vector3(wide - 0.26, 0.24 if y == 0.12 else 0.14, 0.074), wide / 2, y, 0.0, dyes[1])
			for k in rails.size() - 1:
				var a: float = rails[k] + (0.12 if k == 0 else 0.07)
				var b: float = rails[k + 1] - 0.07
				if glass and k == 1:
					for i in 2:
						put.call(Vector3(0.03, b - a, 0.05), wide / 2, (a + b) / 2, 0.0, dyes[2]) if i == 0 else put.call(Vector3(wide - 0.26, 0.03, 0.048), wide / 2, a + (b - a) * 0.55, 0.0, dyes[2])
					StructureView._box(hinge, Vector3(wide - 0.24, b - a + 0.04, 0.02), Vector3(-s * wide / 2, (a + b) / 2, 0), StructureView.GLASS, "", 0.28)
					continue
				put.call(Vector3(wide - 0.24, b - a + 0.02, 0.035), wide / 2, (a + b) / 2, 0.0, dyes[2])
				for i in 2 if not pair and b - a > 0.3 else 1:      # raised in the middle
					var many := 2 if not pair and b - a > 0.3 else 1
					var span := (wide - 0.26) / many
					put.call(Vector3(span - 0.12, b - a - 0.12, 0.066), 0.13 + span * (i + 0.5), (a + b) / 2, 0.0, dyes[1])
		for z: float in [-0.065, 0.065]:
			put.call(Vector3(0.05, 0.20, 0.02), wide - 0.075, 1.12, z * 0.72, BRASS)
			leaf.append([Palette.cyl_shape(0.034, 0.024, 0.06, BRASS), Transform3D(Basis(Vector3.RIGHT, PI / 2 * signf(z)), Vector3(-s * (wide - 0.075), 1.14, z * 1.15))])
		CottageKit._join(hinge, leaf)
		CottageKit._solid(hinge, Vector3(wide, hole[2], 0.08), Vector3(-s * wide / 2, hole[2] / 2, 0), key)


static func _tones(paint: String, key: String, fallback: Array) -> Array:
	if paint == "":
		return fallback
	var own := StructureView.paint_color(paint, key)
	return [own, own.darkened(0.06), own.lightened(0.07)]


## Balusters turned on a lathe under a broad rail.
static func railing(root: Node3D, material: String, paint: String, key: String) -> void:
	var post := _tones(paint, key, LOOK[material].post if material != "cottage" else CottageKit.OAK)
	var out := []
	for s: float in [-1.0, 1.0]:
		var x := s * (T / 2 - 0.09)
		_put(out, Vector3(0.18, 1.06, 0.18), post[0], Vector3(x, 0.53, 0))
		_put(out, Vector3(0.23, 0.14, 0.23), post[1], Vector3(x, 0.08, 0))
		_put(out, Vector3(0.25, 0.06, 0.25), post[2], Vector3(x, 1.08, 0))
		out.append([Palette.cyl_shape(0.02, 0.085, 0.07, post[0]), Transform3D(Basis(), Vector3(x, 1.145, 0))])
	_put(out, Vector3(T - 0.34, 0.08, 0.17), post[2], Vector3(0, 1.0, 0))
	_put(out, Vector3(T - 0.34, 0.05, 0.11), post[1], Vector3(0, 0.935, 0))
	_put(out, Vector3(T - 0.34, 0.08, 0.13), post[1], Vector3(0, 0.12, 0))
	for i in 12:
		var x := -1.65 + i * 0.30
		for q: Array in [[0.030, 0.052, 0.14, 0.23], [0.050, 0.030, 0.20, 0.40], [0.026, 0.050, 0.41, 0.705]]:
			out.append([Palette.cyl_shape(q[0], q[1], q[2], post[i % 3]), Transform3D(Basis(), Vector3(x, q[3], 0))])
	CottageKit._join(root, out)
	CottageKit._solid(root, Vector3(T, 1.1, 0.14), Vector3(0, 0.55, 0), key)


static func pillar(root: Node3D, material: String, paint: String, key: String) -> void:
	var post := _tones(paint, key, LOOK[material].post if material != "cottage" else CottageKit.OAK)
	var out := []
	_put(out, Vector3(0.44, 0.16, 0.44), post[1], Vector3(0, 0.08, 0))
	for q: Array in [[0.17, 0.20, 0.09, 0.205], [0.135, 0.16, 0.05, 0.275], [0.16, 0.12, 0.07, 2.62], [0.20, 0.15, 0.09, 2.70]]:
		out.append([Palette.cyl_shape(q[0], q[1], q[2], post[2]), Transform3D(Basis(), Vector3(0, q[3], 0))])
	out.append([Palette.cyl_shape(0.112, 0.128, 2.30, post[0]), Transform3D(Basis(), Vector3(0, 1.44, 0))])
	for k in 8:                                                    # fluted
		var a := TAU * k / 8
		_beam(out, Vector3(cos(a) * 0.128, 0.36, sin(a) * 0.128), Vector3(cos(a) * 0.114, 2.52, sin(a) * 0.114), 0.026, 0.026, post[1])
	_put(out, Vector3(0.42, 0.09, 0.42), post[1], Vector3(0, 2.79, 0))
	_put(out, Vector3(0.48, 0.17, 0.48), post[2], Vector3(0, 2.915, 0))
	CottageKit._join(root, out)
	CottageKit._solid(root, Vector3(0.28, S, 0.28), Vector3(0, S / 2, 0), key)


## A foot of cut stone round a foundation, under a broad edge.
static func plinth(root: Node3D, material: String, thick: float, open: Array, back: Basis, key: String) -> void:
	var look: Dictionary = LOOK[material]
	var rng := CottageKit._luck(key)
	var out := []
	for d: Vector2i in open:
		var face := back * Vector3(d.x, 0, d.y)
		var turn := Basis(Vector3.UP, atan2(face.x, face.z))
		var reach := T / 2 + (0.10 if absi(d.x) == 1 else 0.0)
		var rows := maxi(1, roundi((thick - 0.12) / 0.40))
		var high := (thick - 0.12) / rows
		var stones := []
		for k in rows:
			_row(stones, look.foot, -reach, reach, -0.09 - (k + 1) * high, high, 0.14 + 0.014 * (k % 2), T / 2 + 0.03, 0.0, 0.6, 1.2, rng)
		_put(stones, Vector3(reach * 2 + 0.08, 0.10, 0.22), look.post[2], Vector3(0, -0.04, T / 2 + 0.03))
		for part: Array in stones:
			out.append([part[0], Transform3D(turn, Vector3.ZERO) * part[1]])
	CottageKit._join(root, out)


static func chimney(root: Node3D, material: String, key: String, top: bool) -> void:
	var look: Dictionary = LOOK[material]
	var out := []
	var skin: Array = look.skin if material == "stone" else [Color("b5654f"), Color("a85b48"), Color("c07058"), Color("9d5443")]
	var rng := CottageKit._luck(key)
	_put(out, Vector3(0.66, 1.0, 0.66), skin[0].darkened(0.25), Vector3(0, 0.5, 0))
	var rows := 8 if material != "stone" else 4
	for k in rows:
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2)
			var line := []
			_row(line, skin, -0.40 + 0.09 * (k % 2), 0.31 + 0.09 * (k % 2), k / float(rows), 1.0 / rows, 0.09, 0.355, 0.0, 0.2 if material != "stone" else 0.3, 0.3 if material != "stone" else 0.5, rng)
			for part: Array in line:
				out.append([part[0], Transform3D(turn, Vector3.ZERO) * part[1]])
	if top:
		_put(out, Vector3(0.92, 0.09, 0.92), look.post[1], Vector3(0, 0.90, 0))
		_put(out, Vector3(1.02, 0.09, 1.02), look.post[2], Vector3(0, 0.99, 0))
		for s: float in [-1.0, 1.0]:
			out.append([Palette.cyl_shape(0.10, 0.13, 0.34, look.roof[2]), Transform3D(Basis(), Vector3(s * 0.2, 1.20, 0))])
			out.append([Palette.cyl_shape(0.13, 0.13, 0.05, look.roof[0]), Transform3D(Basis(), Vector3(s * 0.2, 1.34, 0))])
	CottageKit._join(root, out)
	CottageKit._solid(root, Vector3(0.84, 1, 0.84), Vector3(0, 0.5, 0), key)


## Up a whole storey toward +X: treads that stand out over their risers, and a cheek on each side.
static func stairs(root: Node3D, material: String, paint: String, key: String) -> void:
	var look: Dictionary = LOOK[material]
	var tread := _tones(paint, key, [Color("c98b5a"), Color("bd8152"), Color("d29767")] if material == "timber" else look.skin if material == "stone" else look.post)
	var out := []
	var steps := 12
	for i in steps:
		var h := (i + 1) * S / steps
		var x := -T / 2 + (i + 0.5) * T / steps
		_put(out, Vector3(T / steps + 0.05, 0.07, 1.52), tread[i % 3], Vector3(x - 0.02, h - 0.035, 0))
		_put(out, Vector3(T / steps, h - 0.07, 1.46), look.post[1], Vector3(x, (h - 0.07) / 2, 0))
	for s: float in [-1.0, 1.0]:
		_beam(out, Vector3(-T / 2 + 0.05, 0.16, s * 0.80), Vector3(T / 2 - 0.08, S + 0.02, s * 0.80), 0.30, 0.10, look.post[0])
		_put(out, Vector3(0.20, 0.52, 0.20), look.post[2], Vector3(-T / 2 + 0.10, 0.26, s * 0.80))
	CottageKit._join(root, out)
	if key != "":
		StructureView._add_collider(root, CottageKit.slope(-0.8, 0.8), Vector3.ZERO, key)
