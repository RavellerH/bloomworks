class_name TownHouse
extends RefCounted
## What the houses of Moonwell are built of, laid piece by piece: oak frames round lime plaster, dressed
## stone, brick between stone corners, and roofs of tiles. Sizes, openings and colliders are those of
## the pieces in structure_view.gd, so rooms, doors and paths stay where they were.

const T := 4.0
const S := 3.0
const OAK := [Color("7a5640"), Color("835f47"), Color("704e3a")]
const ASHLAR := [Color("c3bccb"), Color("b8b0c2"), Color("cdc6d2"), Color("aea7ba"), Color("c9bfc4")]
const PALE := [Color("d9d0c6"), Color("cfc6bd"), Color("e0d8cd")]
const BRICK := [Color("b0705d"), Color("a56553"), Color("bb7e69"), Color("9b5c4e"), Color("b57766"), Color("a86f63")]
const ROOFS := {
	"timber": [Color("94624f"), Color("865849"), Color("a06e59"), Color("8d6151"), Color("7a5145"), Color("986f5d")],
	"stone": [Color("5f7690"), Color("566c86"), Color("6a819a"), Color("627488"), Color("4f637b"), Color("70849a")],
	"brick": [Color("77505b"), Color("6c4752"), Color("825a64"), Color("745360"), Color("633f4a"), Color("7d5c66")],
}
const SHUTTERS := {"timber": Color("5e7f8c"), "brick": Color("6f8a72"), "stone": Color("7a6a8f")}
const IRON := Color("3a3740")
const OUT := 0.1                # the outer face of a wall, from its middle


static func _slices(w: float, spring: float) -> Array:
	var out := []
	for i in 12:
		var x0 := -w + 2.0 * w * i / 12.0
		var x1 := x0 + w / 6.0
		out.append([x0, x1, spring + sqrt(maxf(w * w - pow((x0 + x1) / 2.0, 2.0), 0.0))])
	return out


## `outside` is 1 where the street is on the wall's +Z side, else -1. `ends` tells for each end whether the
## house has its corner there; `last` that there's a roof on this storey and not another one.
static func wall(root: Node3D, type: String, material: String, faces: Dictionary, outside: float, ends: Array, last: bool, along: bool, low: bool, luck: String) -> void:
	var rng := CottageKit._luck(luck)
	var w := 0.0
	var y0 := 0.0
	var y1 := 0.0
	var arch := type == "wall_window_arch"
	match type:
		"wall_window", "wall_window_box":
			w = 0.7
			y0 = 1.0
			y1 = 2.3
		"wall_window_arch":
			w = 0.6
			y0 = 1.0
			y1 = 1.9
		"wall_door", "wall_door_glass":
			w = 0.6
			y1 = 2.3
	var trim: Color = OAK[0] if material == "timber" else PALE[1]
	var spans := [[-T / 2, T / 2, 0.0, S]]
	if w > 0.0:
		spans = [[-T / 2, -w, 0.0, S], [w, T / 2, 0.0, S]]
		if y0 > 0.0:
			spans.append([-w, w, 0.0, y0])
		if arch:
			for one: Array in _slices(w, y1):
				spans.append([one[0], one[1], one[2], S])
		else:
			spans.append([-w, w, y1, S])
	for s: Array in spans:
		StructureView._wall_box(root, s[0], s[1], s[2], s[3], faces, trim, "town")
	var parts := []
	match material:
		"timber":
			_timber(parts, w, y0, y1, outside, last, along, low, rng)
		"stone":
			_stone(root, w, y0, y1, arch, outside, rng)
			_corners(parts, ends, outside, last, along, ASHLAR, rng)
		"brick":
			_brick(root, w, y0, y1, arch, outside, rng)
			_corners(parts, ends, outside, last, along, PALE, rng)
	if material != "timber" and w > 0.0:
		_surround(parts, w, y0, y1, arch, outside, rng)
	if type.begins_with("wall_window"):
		_sash(parts, w, y0, y1, arch, outside)
		if material != "stone" and not arch:
			_shutters(parts, w, y0, y1, outside, SHUTTERS[material])
	TownStone.skin(CottageKit._join(root, parts))
	if type.begins_with("wall_window"):
		StructureView._box(root, Vector3(2 * w, y1 - y0, 0.03), Vector3(0, (y0 + y1) / 2, 0), StructureView.GLASS, "town", 0.45)
		if arch:
			for one: Array in _slices(w, y1):
				StructureView._box(root, Vector3(one[1] - one[0], one[2] - y1, 0.03), Vector3((one[0] + one[1]) / 2, (one[2] + y1) / 2, 0), StructureView.GLASS, "", 0.45)
		if type == "wall_window_box":
			CottageKit._flowers(root, w, y0, outside, rng)
	elif w > 0.0:
		CottageKit._door(root, type, w, y1, outside, "town")


## Something on the street side: its back is just inside the wall's face, `proud` how far it stands out.
static func _on(parts: Array, size: Vector2, proud: float, dye: Color, at: Vector2, outside: float, tilt := 0.0) -> void:
	CottageKit._put(parts, Vector3(size.x, size.y, proud + 0.04), dye, Vector3(at.x, at.y, outside * (OUT + (proud - 0.04) / 2)), Basis(Vector3.BACK, tilt))


static func _brace(parts: Array, a: Vector2, b: Vector2, wide: float, proud: float, dye: Color, outside: float) -> void:
	var way := b - a
	_on(parts, Vector2(wide, way.length()), proud, dye, (a + b) / 2, outside, way.angle() - PI / 2)


static func _timber(parts: Array, w: float, y0: float, y1: float, outside: float, last: bool, along: bool, low: bool, rng: RandomNumberGenerator) -> void:
	var top := S - (0.16 if last else 0.0)
	for s: float in [-1.0, 1.0]:                                # where two walls meet they share the post
		var thick := 0.300 - (0.016 if along else 0.0) - (0.008 if s < 0.0 else 0.0)
		CottageKit._put(parts, Vector3(thick, top, thick), OAK[0], Vector3(s * T / 2, top / 2, 0))
	var door := w > 0.0 and y0 == 0.0
	var gaps := [[-1.85, -w - 0.16], [w + 0.16, 1.85]] if door else [[-1.85, 1.85]]
	for g: Array in gaps:                                         # its stone foot
		if not low:                                               # higher up a carved beam lies there
			_on(parts, Vector2(g[1] - g[0], 0.20), 0.055, OAK[rng.randi() % 3], Vector2((g[0] + g[1]) / 2, 0.10), outside)
			_on(parts, Vector2(g[1] - g[0], 0.15), 0.004, CottageKit.LIME, Vector2((g[0] + g[1]) / 2, 0.28), outside)
			for x in range(ceili(g[0] / 0.4), floori(g[1] / 0.4) + 1):       # on the ends of the joists
				_on(parts, Vector2(0.13, 0.13), 0.10, OAK[2], Vector2(x * 0.4 - 0.1, -0.02), outside)
		for row in 2 if low else 0:
			var x: float = g[0]
			while x < g[1] - 0.05:
				var one: float = minf(rng.randf_range(0.36, 0.66), g[1] - x)
				if g[1] - x - one < 0.22:
					one = g[1] - x
				_on(parts, Vector2(one - 0.014, 0.176), 0.075 - row * 0.02, CottageKit.STONES[rng.randi() % 5], Vector2(x + one / 2, 0.09 + row * 0.18), outside)
				x += one
		_on(parts, Vector2(g[1] - g[0], 0.13), 0.035, OAK[rng.randi() % 3], Vector2((g[0] + g[1]) / 2, 0.42), outside)
	_on(parts, Vector2(3.7, 0.21), 0.035, OAK[rng.randi() % 3], Vector2(0, S - 0.12), outside)
	if w > 0.0:
		for s: float in [-1.0, 1.0]:
			_on(parts, Vector2(0.15, S - 0.71), 0.030, OAK[rng.randi() % 3], Vector2(s * (w + 0.075), 0.485 + (S - 0.71) / 2), outside)
			if door:
				_brace(parts, Vector2(s * 1.80, 0.52), Vector2(s * (w + 0.2), 2.70), 0.13, 0.026, OAK[rng.randi() % 3], outside)
			else:
				_brace(parts, Vector2(s * 1.80, 0.52), Vector2(s * (w + 0.55), 0.96), 0.12, 0.026, OAK[rng.randi() % 3], outside)
				_brace(parts, Vector2(s * 1.80, 2.72), Vector2(s * (w + 0.18), 2.44), 0.12, 0.026, OAK[rng.randi() % 3], outside)
		if y1 < 2.0:                                              # an arched one has a pair of curved braces for a head
			for one: Array in _slices(w, y1):
				var x: float = (one[0] + one[1]) / 2
				var a := atan2(sqrt(maxf(w * w - x * x, 0.0)), x)
				_on(parts, Vector2(0.20, 0.12), 0.032, OAK[0], Vector2(cos(a), sin(a)) * (w + 0.05) + Vector2(0, y1), outside, a + PI / 2)
		else:
			_on(parts, Vector2(2 * w + 0.02, 0.15), 0.036, OAK[rng.randi() % 3], Vector2(0, y1 + 0.075), outside)
		if not door:
			for x: float in [-w / 3, w / 3]:
				_on(parts, Vector2(0.11, y0 - 0.55), 0.028, OAK[rng.randi() % 3], Vector2(x, 0.48 + (y0 - 0.55) / 2), outside)
	else:
		var way := rng.randi() % 3
		_on(parts, Vector2(0.16, S - 0.71), 0.030, OAK[rng.randi() % 3], Vector2(0, 0.485 + (S - 0.71) / 2), outside)
		for s: float in [-1.0, 1.0]:
			match way:
				0:
					_brace(parts, Vector2(s * 1.78, 0.52), Vector2(s * 0.14, 2.72), 0.14, 0.026, OAK[rng.randi() % 3], outside)
				1:                                                # a cross below a rail, and struts above
					_on(parts, Vector2(1.76, 0.13), 0.034, OAK[1], Vector2(s * 0.95, 1.62), outside)
					_brace(parts, Vector2(s * 1.78, 0.50), Vector2(s * 0.12, 1.56), 0.12, 0.026, OAK[0], outside)
					_brace(parts, Vector2(s * 0.12, 0.50), Vector2(s * 1.78, 1.56), 0.12, 0.022, OAK[2], outside)
					_brace(parts, Vector2(s * 1.78, 1.70), Vector2(s * 1.05, 2.74), 0.12, 0.026, OAK[1], outside)
				2:
					_on(parts, Vector2(0.13, S - 0.71), 0.028, OAK[1], Vector2(s * 0.95, 0.485 + (S - 0.71) / 2), outside)
					_on(parts, Vector2(1.76, 0.13), 0.034, OAK[1], Vector2(s * 0.95, 1.62), outside)
					_brace(parts, Vector2(s * 1.78, 1.68), Vector2(s * 1.03, 2.72), 0.12, 0.026, OAK[2], outside)
					_brace(parts, Vector2(s * 0.10, 1.68), Vector2(s * 0.87, 2.72), 0.12, 0.026, OAK[2], outside)


## One stone or brick in the face of a wall: its front, and the edges that catch the light.
static func _face(st: TownStone.Faces, x0: float, x1: float, y0: float, y1: float, proud: float, cut: float, outside: float, dye: Color, kind: int, rng: RandomNumberGenerator) -> void:
	var z := outside * (OUT + proud)
	var back := outside * (OUT + 0.002)
	var c := Palette._tone(dye, kind)
	var uv := Vector2(rng.randf(), rng.randf()) * 7.0
	if TownStone.quick:
		return
	var a := [Vector3(x0 + cut, y0 + cut, z), Vector3(x1 - cut, y0 + cut, z), Vector3(x1 - cut, y1 - cut, z), Vector3(x0 + cut, y1 - cut, z)]
	var b := [Vector3(x0, y0, back), Vector3(x1, y0, back), Vector3(x1, y1, back), Vector3(x0, y1, back)]
	var n := Vector3(0, 0, outside)
	var u1 := uv + Vector2(x1 - x0, 0)
	var u2 := uv + Vector2(x1 - x0, y1 - y0)
	var u3 := uv + Vector2(0, y1 - y0)
	st.quad(a[0], a[1], a[2], a[3], n, uv, u1, u2, u3, c, true)
	st.quad(a[0], a[1], b[1], b[0], (Vector3.DOWN + n * 0.9).normalized(), uv, u1, u1, uv, c)
	st.quad(a[2], a[3], b[3], b[2], (Vector3.UP + n * 0.9).normalized(), u2, u3, u3, u2, c)
	if cut > 0.01:                                             # a brick shows only its top and its foot
		st.quad(a[1], a[2], b[2], b[1], (Vector3.RIGHT + n * 0.9).normalized(), u1, u2, u2, u1, c)
		st.quad(a[3], a[0], b[0], b[3], (Vector3.LEFT + n * 0.9).normalized(), u3, uv, uv, u3, c)


## Lays rows over the wall's face, leaving out the opening. `cut` stretches are filled whole.
static func _rows(root: Node3D, high: float, least: float, most: float, w: float, y0: float, y1: float, arch: bool, from: float, lay: Callable) -> void:
	var st := TownStone.Faces.new()
	var many := roundi((S - from) / high)
	high = (S - from) / many
	for row in many:
		var low := from + row * high
		var half := 0.0
		if w > 0.0 and low + high > y0 + 0.02:
			if low < y1 - 0.02:
				half = w + 0.02
			elif arch and low < y1 + w:
				half = sqrt(maxf(w * w - pow(low - y1, 2.0), 0.0)) + 0.02
		for g: Array in ([[-T / 2, T / 2]] if half == 0.0 else [[-T / 2, -half], [half, T / 2]]):
			lay.call(st, g[0], g[1], low, low + high, row, least, most)
	st.put(root)


static func _stone(root: Node3D, w: float, y0: float, y1: float, arch: bool, outside: float, rng: RandomNumberGenerator) -> void:
	_rows(root, 0.3, 0.42, 0.86, w, y0, y1, arch, 0.36, func(st: TownStone.Faces, a: float, b: float, low: float, high: float, _row: int, least: float, most: float) -> void:
		var x := a
		while x < b - 0.01:
			var one := minf(rng.randf_range(least, most), b - x)
			if b - x - one < least * 0.6:
				one = b - x
			_face(st, x + 0.007, x + one - 0.007, low + 0.007, high - 0.007, rng.randf_range(0.026, 0.044), 0.016, outside, ASHLAR[rng.randi() % ASHLAR.size()], 3, rng)
			x += one)


static func _brick(root: Node3D, w: float, y0: float, y1: float, arch: bool, outside: float, rng: RandomNumberGenerator) -> void:
	_rows(root, 0.12, 0.32, 0.32, w, y0, y1, arch, 0.36, func(st: TownStone.Faces, a: float, b: float, low: float, high: float, row: int, least: float, _most: float) -> void:
		var x := floorf(a / least) * least - (least / 2 if row % 2 == 0 else 0.0)
		while x < b - 0.01:
			var p := maxf(x, a)
			var q := minf(x + least, b)
			if q - p > 0.04:
				_face(st, p + 0.006, q - 0.006, low + 0.007, high - 0.007, rng.randf_range(0.014, 0.024), 0.004, outside, BRICK[rng.randi() % BRICK.size()], 3, rng)
			x += least)


## The foot of a stone or brick wall, the moulding between storeys, and long and short stones up the corners.
static func _corners(parts: Array, ends: Array, outside: float, last: bool, along: bool, dyes: Array, rng: RandomNumberGenerator) -> void:
	for k in 4:
		_on(parts, Vector2(0.99, 0.35), 0.075, CottageKit.STONES[rng.randi() % 5], Vector2(-1.5 + k, 0.178), outside)
	_on(parts, Vector2(T + (0.1 if along else 0.0), 0.11), 0.085, PALE[1], Vector2(0, S - 0.055), outside)
	_on(parts, Vector2(T, 0.07), 0.055, PALE[0], Vector2(0, S - 0.145), outside)
	for e in 2:
		if not ends[e]:
			continue
		var s := -1.0 if e == 0 else 1.0
		for row in 7:
			var high := (S - 0.36 - 0.18) / 7.0
			var long := (row % 2 == 0) != along
			var wide := 0.50 if long else 0.28
			_on(parts, Vector2(wide, high - 0.012), 0.058, dyes[rng.randi() % dyes.size()], Vector2(s * (T / 2 + OUT + 0.058 - (0.0 if long else 0.004) - wide / 2), 0.36 + (row + 0.5) * high), outside)


static func _surround(parts: Array, w: float, y0: float, y1: float, arch: bool, outside: float, rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		var many := 5 if y0 > 0.0 else 6
		var from := y0 if y0 > 0.0 else 0.0
		for k in many:
			var high := (y1 - from) / many
			var wide := 0.26 if k % 2 == 0 else 0.17
			_on(parts, Vector2(wide, high - 0.01), 0.062, PALE[rng.randi() % 3], Vector2(s * (w + wide / 2), from + (k + 0.5) * high), outside)
	if arch:
		for k in 9:
			var a := PI * (k + 0.5) / 9.0
			var key := 0.07 if k == 4 else 0.0
			_on(parts, Vector2(0.23, 0.24 + key), 0.064 + key * 0.3, PALE[k % 3], Vector2(cos(a), sin(a)) * (w + 0.115 + key / 2) + Vector2(0, y1), outside, a - PI / 2)
	else:
		for k in 5:
			var x := (k - 2) * (2 * w + 0.5) / 5.0
			_on(parts, Vector2((2 * w + 0.5) / 5.0 - 0.01, 0.30 if k == 2 else 0.24), 0.080 if k == 2 else 0.064, PALE[k % 3], Vector2(x, y1 + (0.15 if k == 2 else 0.12)), outside, -(k - 2) * 0.05)
	if y0 > 0.0:
		_on(parts, Vector2(2 * w + 0.44, 0.10), 0.13, PALE[0], Vector2(0, y0 - 0.05), outside)


static func _sash(parts: Array, w: float, y0: float, y1: float, arch: bool, outside: float) -> void:
	var dye: Color = OAK[2]
	var tall := y1 - y0
	for x: float in [-w + 0.035, 0.0, w - 0.035]:
		CottageKit._put(parts, Vector3(0.07, tall + (w - 0.04 if arch and x == 0.0 else 0.0), 0.09), dye, Vector3(x, (y0 + y1 + (w - 0.04 if arch and x == 0.0 else 0.0)) / 2, 0))
	for y: float in [y0 + 0.035, y1 - 0.035]:
		CottageKit._put(parts, Vector3(2 * w, 0.07, 0.088), dye, Vector3(0, y, 0))
	for k in 2:
		CottageKit._put(parts, Vector3(2 * w - 0.1, 0.028, 0.05), dye, Vector3(0, lerpf(y0, y1, (k + 1) / 3.0), 0))
	for x: float in [-w / 2, w / 2]:
		CottageKit._put(parts, Vector3(0.028, tall - 0.1, 0.05), dye, Vector3(x, (y0 + y1) / 2, 0))
	if arch:
		for k in 10:
			var a := PI * (k + 0.5) / 10.0
			CottageKit._put(parts, Vector3(0.20, 0.07, 0.09), dye, Vector3(cos(a) * (w - 0.03), y1 + sin(a) * (w - 0.03), 0), Basis(Vector3.BACK, a + PI / 2))
	CottageKit._put(parts, Vector3(2 * w + 0.24, 0.07, 0.30), OAK[1], Vector3(0, y0 - 0.02, outside * 0.05))


static func _shutters(parts: Array, w: float, y0: float, y1: float, outside: float, dye: Color) -> void:
	var tall := y1 - y0
	var mid := (y0 + y1) / 2
	for s: float in [-1.0, 1.0]:
		var x := s * (w + 0.37)
		for k in 3:
			_on(parts, Vector2(0.133, tall + 0.04), 0.075, dye.darkened(0.05 * ((k + int(s)) % 2)), Vector2(x + (k - 1) * 0.14, mid), outside)
		for y: float in [y0 + 0.24, y1 - 0.24]:
			_on(parts, Vector2(0.41, 0.09), 0.10, dye.darkened(0.12), Vector2(x, y), outside)
			_on(parts, Vector2(0.16, 0.035), 0.112, IRON, Vector2(s * (w + 0.17), y), outside)


## Tiles over one plane of a roof. `a` and `b` are the ends of its foot, `c` and `d` those of its top (above `a`
## and `b`; they may be the same point). Rows are cut to the slant at both sides.
static func _lay(st: TownStone.Faces, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dyes: Array, rng: RandomNumberGenerator, row_high := 0.26, wide := 0.33) -> void:
	var way := (b - a).normalized()
	var up := (c + d) / 2 - (a + b) / 2
	up = (up - way * up.dot(way))
	var tall := up.length()
	up /= tall
	var n := way.cross(up)
	if n.y < 0.0:
		n = -n
	var xa := [0.0, (c - a).dot(way)]
	var xb := [(b - a).dot(way), (d - a).dot(way)]
	var many := ceili(tall / row_high)
	for k in many:
		var low := tall * k / many
		var top := minf(low + tall / many * 1.28, tall)
		var l0 := lerpf(xa[0], xa[1], low / tall)
		var l1 := lerpf(xb[0], xb[1], low / tall)
		var t0 := lerpf(xa[0], xa[1], top / tall)
		var t1 := lerpf(xb[0], xb[1], top / tall)
		var x := floorf(l0 / wide) * wide - (wide / 2 if k % 2 == 1 else 0.0)
		while x < l1 - 0.02:
			var p0 := maxf(x + 0.005, l0)
			var p1 := minf(x + wide - 0.005, l1)
			var q0 := clampf(x + 0.005, t0, t1)
			var q1 := clampf(x + wide - 0.005, t0, t1)
			x += wide
			if p1 - p0 < 0.03:
				continue
			var lift := 0.055 + rng.randf() * 0.022
			var slip := -rng.randf() * 0.024
			var dye: Color = dyes[rng.randi() % dyes.size()]
			var uv := Vector2(rng.randf(), rng.randf()) * 7.0
			if TownStone.quick:
				continue
			var e0 := a + way * p0 + up * (low + slip) + n * lift
			var e1 := a + way * p1 + up * (low + slip) + n * lift
			var u1 := uv + Vector2(p1 - p0, 0)
			var u2 := uv + Vector2(p1 - p0, 0.3)
			var u3 := uv + Vector2(0, 0.3)
			st.quad(e0, e1, a + way * q1 + up * top + n * 0.012, a + way * q0 + up * top + n * 0.012, n, uv, u1, u2, u3, Palette._tone(dye, 3), true)
			st.quad(e0 - n * 0.05, e1 - n * 0.05, e1, e0, -up, uv, u1, u2, u3, Palette._tone(dye.darkened(0.28), 3))


## Rounded tiles over an edge where two planes meet.
static func _caps(parts: Array, a: Vector3, b: Vector3, dyes: Array, rng: RandomNumberGenerator, big := 0.17) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var turn := Basis(way, side.cross(way).normalized(), side)
	if turn.determinant() < 0.0:
		turn.z = -turn.z
	turn *= Basis(Vector3.RIGHT, PI / 4)
	var many := maxi(1, roundi(a.distance_to(b) / 0.42))
	for k in many:
		CottageKit._put(parts, Vector3(a.distance_to(b) / many + 0.03, big, big), dyes[rng.randi() % dyes.size()], a.lerp(b, (k + 0.5) / many) + Vector3(0, 0.012 * (k % 2), 0), turn)


## The roof of a whole house, `size` metres wide and deep, about its middle at the top of the walls.
static func roof(kind: String, material: String, size: Vector2, luck: String) -> Node3D:
	var root := Node3D.new()
	var rng := CottageKit._luck(luck)
	var dyes: Array = ROOFS[material]
	var st := TownStone.Faces.new()
	var parts := []
	var pitch: float = StructureView.ROOF_PITCH
	var x_long := size.x >= size.y
	var half := (minf(size.x, size.y)) / 2                      # across the ridge
	var long := maxf(size.x, size.y) / 2                        # along it
	var on := func(r: float, a: float, y: float) -> Vector3: return Vector3(r, y, a) if x_long else Vector3(a, y, r)
	match kind:
		"roof_auto":
			var e := 0.44
			var g := 0.30
			for s: float in [-1.0, 1.0]:
				_lay(st, on.call(-long - g, s * (half + e), -pitch * e), on.call(long + g, s * (half + e), -pitch * e), on.call(-long - g, 0.0, pitch * half), on.call(long + g, 0.0, pitch * half), dyes, rng)
				var x := -long + 0.25
				while x < long:                                      # the ends of the rafters
					CottageKit._put(parts, on.call(0.09, 0.40, 0.12).abs(), OAK[2], on.call(x, s * (half + 0.22), -0.30))
					x += 0.5
				for q: float in [-1.0, 1.0]:                         # boards up the gable
					CottageKit._tie(parts, on.call(q * (long + 0.27), s * (half + 0.42), -pitch * 0.42 - 0.09), on.call(q * (long + 0.27), 0.0, pitch * half - 0.09), 0.07, 0.25)
			_caps(parts, on.call(-long - 0.28, 0.0, pitch * half + 0.02), on.call(long + 0.28, 0.0, pitch * half + 0.02), dyes, rng)
			for q: float in [-1.0, 1.0]:
				_gable(parts, on, q * long, q, half, pitch, material, x_long)
		"roof_hip":
			var e := 0.42
			var top := pitch * half
			var r := long - half
			for s: float in [-1.0, 1.0]:
				_lay(st, on.call(-long - e, s * (half + e), -pitch * e), on.call(long + e, s * (half + e), -pitch * e), on.call(-r, 0.0, top), on.call(r, 0.0, top), dyes, rng)
				_lay(st, on.call(s * (long + e), -half - e, -pitch * e), on.call(s * (long + e), half + e, -pitch * e), on.call(s * r, 0.0, top), on.call(s * r, 0.0, top), dyes, rng)
				for q: float in [-1.0, 1.0]:
					_caps(parts, on.call(q * (long + e), s * (half + e), -pitch * e + 0.03), on.call(q * r, 0.0, top + 0.02), dyes, rng, 0.15)
			if r > 0.1:
				_caps(parts, on.call(-r, 0.0, top + 0.02), on.call(r, 0.0, top + 0.02), dyes, rng)
			for s: float in [-1.0, 1.0]:                          # small blocks under the eaves
				for line: Array in [[long, half, true], [half, long, false]]:
					var x: float = -line[0] + 0.25
					while x < line[0]:
						var p: Vector3 = on.call(x, s * (line[1] + 0.2), -0.29) if line[2] else on.call(s * (line[1] + 0.2), x, -0.29)
						var one: Vector3 = on.call(0.11, 0.30, 0.13) if line[2] else on.call(0.30, 0.11, 0.13)
						CottageKit._put(parts, one.abs(), OAK[1] if material != "stone" else PALE[1], p)
						x += 0.5
		"roof_cone":
			var wide := T * 0.66 + 0.06
			for k in 8:
				var a0 := TAU * k / 8.0
				var a1 := TAU * (k + 1) / 8.0
				var one := Vector3(sin(a0), 0, cos(a0))
				var two := Vector3(sin(a1), 0, cos(a1))
				var tip := Vector3(0, 4.6, 0)
				_lay(st, one * wide, two * wide, tip, tip, dyes, rng, 0.30, 0.30)
				_caps(parts, one * (wide + 0.01) + Vector3(0, 0.02, 0), tip, dyes, rng, 0.10)
	st.put(root)
	var caps := CottageKit._join(root, parts)
	if caps:
		caps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## What shows in the triangle under the end of a roof.
static func _gable(parts: Array, on: Callable, r: float, out: float, half: float, pitch: float, material: String, x_long: bool) -> void:
	var dye: Array = OAK if material == "timber" else PALE
	var z := r + out * 0.115
	var size := func(across: float, high: float, deep: float) -> Vector3: return Vector3(deep, high, across) if x_long else Vector3(across, high, deep)
	if material == "timber":
		CottageKit._put(parts, size.call(2 * half - 0.3, 0.20, 0.10), dye[0], on.call(z, 0.0, 0.10))
		CottageKit._put(parts, size.call(half * 0.92, 0.14, 0.09), dye[1], on.call(z, 0.0, pitch * half * 0.54))
		var a := -half + 1.0
		while a < half - 0.5:
			var tall := pitch * (half - absf(a)) - 0.30
			if tall > 0.2:
				CottageKit._put(parts, size.call(0.13, tall, 0.08), dye[int(absf(a)) % 3], on.call(z, a, 0.2 + tall / 2))
			a += 1.0
	else:
		CottageKit._put(parts, size.call(2 * half, 0.12, 0.12), dye[0], on.call(z, 0.0, 0.06))
	if material != "timber":                                       # a small round window
		for k in 12:
			var a := TAU * k / 12.0
			var turn := Basis(on.call(1.0, 0.0, 0.0), a) if x_long else Basis(Vector3.BACK, a)
			var p: Vector3 = on.call(z, cos(a) * 0.36, pitch * half * 0.45 + sin(a) * 0.36) if x_long else on.call(z, cos(a) * 0.36, pitch * half * 0.45 + sin(a) * 0.36)
			CottageKit._put(parts, size.call(0.15, 0.20, 0.10), dye[k % 3], p, Basis(Vector3.RIGHT, -a) * Basis(Vector3.RIGHT, PI / 2) if x_long else turn * Basis(Vector3.BACK, PI / 2))
		CottageKit._put(parts, size.call(0.56, 0.56, 0.05), Color("39445c"), on.call(z - out * 0.02, 0.0, pitch * half * 0.45))


## A chimney `high` metres tall, of the house's own stuff.
static func chimney(high: int, luck: String) -> Node3D:
	var root := Node3D.new()
	for i in high:
		var one := Node3D.new()
		one.position.y = i
		root.add_child(one)
		CottageKit.chimney(one, "town", i == high - 1)
	return root


## Oak rails for a balcony, one tile long.
static func railing(root: Node3D) -> void:
	var parts := []
	var thin := []
	for x: float in [-T / 2 + 0.07, 0.0, T / 2 - 0.07]:
		CottageKit._put(parts, Vector3(0.13, 1.12, 0.13), OAK[0], Vector3(x, 0.56, 0))
		CottageKit._put(parts, Vector3(0.18, 0.05, 0.18), OAK[1], Vector3(x, 1.14, 0))
	CottageKit._put(parts, Vector3(T, 0.07, 0.15), OAK[1], Vector3(0, 1.0, 0))
	CottageKit._put(parts, Vector3(T, 0.07, 0.09), OAK[1], Vector3(0, 0.16, 0))
	for i in 16:
		var x := -T / 2 + 0.24 + i * (T - 0.48) / 15.0
		CottageKit._put(thin, Vector3(0.045, 0.80, 0.045), OAK[2], Vector3(x, 0.58, 0))
		CottageKit._put(thin, Vector3(0.075, 0.09, 0.075), OAK[2], Vector3(x, 0.60, 0), Basis(Vector3.UP, PI / 4))
	CottageKit._join(root, parts)
	CottageKit._join(root, thin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	CottageKit._solid(root, Vector3(T, 1.1, 0.14), Vector3(0, 0.55, 0), "town")


## A post under a balcony on a stone foot, with braces to the beam it carries.
static func pillar(root: Node3D) -> void:
	var parts := []
	CottageKit._put(parts, Vector3(0.42, 0.26, 0.42), CottageKit.STONES[1], Vector3(0, 0.13, 0))
	CottageKit._put(parts, Vector3(0.22, S - 0.46, 0.22), OAK[0], Vector3(0, 0.26 + (S - 0.46) / 2, 0))
	CottageKit._put(parts, Vector3(0.30, 0.12, 0.30), OAK[1], Vector3(0, S - 0.26, 0))
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		CottageKit._tie(parts, way * 0.06 + Vector3(0, S - 0.95, 0), way * 0.62 + Vector3(0, S - 0.32, 0), 0.10, 0.10)
	CottageKit._join(root, parts)
	CottageKit._solid(root, Vector3(0.26, S, 0.26), Vector3(0, S / 2, 0), "town")
