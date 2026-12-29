class_name TownWalls
extends Node3D
## Moonwell's curtain wall: an oval of warm sandstone with merlons around the lower ring, round
## towers with blue cone roofs spaced evenly along it, blue star banners, and an arched gate with
## open oak doors between the two gate towers in the south. The wall is one merged mesh.

const CENTRE := Vector2(0, -120)
const RADII := Vector2(51, 58)
const GATE_HALF := 11.8                # the gate towers are eight metres wide
## Towers, as angles from the gate (degrees, both ways round).
const TOWERS := [38.0, 80.0, 122.0, 152.0]
const HEIGHT := 7.0
const THICK := 1.6
const STEP := 3.0
const GATE_Z := -62.0
## Open loop from the west gate tower round the north to the east one.
static var PATH: Array[Vector2] = _path()
const SAND := Color("d9b48f")
const TRIM := Color("c9a27a")
const ROOF := Color("4f6aa8")
const BANNER := Color("34479a")
const GOLD := Color("f0c24a")


static func _oval(angle: float) -> Vector2:
	return CENTRE + Vector2(RADII.x * cos(angle), RADII.y * sin(angle))


static func _path() -> Array[Vector2]:
	var gap := asin(GATE_HALF / RADII.x)
	var out: Array[Vector2] = []
	var count := 72
	for i in count + 1:
		out.append(_oval(PI / 2.0 + gap + (TAU - 2.0 * gap) * i / count))
	return out


## Distance from (x, z) to the wall's centre line.
static func distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for i in PATH.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, PATH[i], PATH[i + 1])))
	return best


var _line := []                 # along the middle of the wall: where, which way is out, how high


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := []
	for i in PATH.size() - 1:
		_wall(st, parts, PATH[i], PATH[i + 1], i % 6 == 3)
		if i % 5 == 4 or i == PATH.size() - 2:
			CottageKit._join(self, parts)
			parts = []
	for side: float in [-1.0, 1.0]:                             # its stones, inside and out
		var line := []
		for i in _line.size():
			var one: Array = _line[i]
			var out: Vector2 = one[1] * side
			var p: Vector2 = one[0] + out * THICK * 0.5
			var foot: Vector2 = p + out * 0.6
			line.append([p, out, one[2], Island.height(foot.x, foot.y)])
		TownStone.along(self, line, 0.5, 0.75, 1.5, TownStone.SANDS, int(side) + 7)
	for a: float in TOWERS:
		for side: float in [-1.0, 1.0]:
			_tower(_oval(PI / 2.0 + side * deg_to_rad(a)), 2.6)
	_gate(st)
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	wall.material_override = Motifs.material("plaster", TownStone.CORE, TownStone.CORE.darkened(0.1))
	add_child(wall)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = wall.mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


## Ground just inside the wall at `p`, where `inward` points into town.
func _inside(p: Vector2, inward: Vector2) -> float:
	var q := p + inward * 3.0
	return Island.height(q.x, q.y)


func _wall(st: SurfaceTool, parts: Array, a: Vector2, b: Vector2, banner: bool) -> void:
	var along := (b - a).normalized()
	var inward := Vector2(-along.y, along.x)
	var length := a.distance_to(b)
	var count := maxi(int(ceil(length / STEP)), 1)
	var piece := length / count
	var basis := Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(inward.x, 0, inward.y) * -1.0).orthonormalized()
	for k in count:
		var c := a.lerp(b, (k + 0.5) / count)
		var top := _inside(c, inward) + HEIGHT
		var bottom := minf(Island.height(c.x, c.y), Island.height(c.x - inward.x * 2.5, c.y - inward.y * 2.5)) - 1.5
		var centre := Vector3(c.x, (top + bottom) / 2.0, c.y)
		_box(st, centre, Vector3(piece + 0.05, top - bottom, THICK), basis)
		var out := Vector3(-inward.x, 0, -inward.y)
		var turn := Basis(basis.x, Vector3.UP, basis.x.cross(Vector3.UP))
		for e: float in [-0.48, 0.48]:
			var at := c + along * e * piece
			_line.append([at, Vector2(out.x, out.z), top])
		for m in 2:                                             # slabs along the top, and a ledge below them on the outside
			var mc := c + along * (m - 0.5) * piece * 0.5
			CottageKit._put(parts, Vector3(piece * 0.5 + 0.01, 0.20, THICK + 0.34), TownStone.COPE[(k + m) % 3], Vector3(mc.x, top + 0.08, mc.y), turn)
			CottageKit._put(parts, Vector3(piece * 0.5 + 0.01, 0.18, 0.24), TownStone.COPE[(k + m + 1) % 3], Vector3(mc.x, top - 0.95, mc.y) + out * (THICK * 0.5 + 0.04), turn)
		for m in 2:
			var mc := c + along * (m - 0.5) * piece * 0.5
			var up := Vector3(mc.x, top, mc.y) + out * (THICK * 0.5 - 0.3)
			CottageKit._put(parts, Vector3(piece * 0.3, 0.44, 0.55), TownStone.SANDS[(k * 2 + m) % 6], up + Vector3(0, 0.39, 0), turn)
			for h: float in [-1.0, 1.0]:
				CottageKit._put(parts, Vector3(piece * 0.15 - 0.01, 0.42, 0.55), TownStone.SANDS[(k * 2 + m + int(h) + 2) % 6], up + Vector3(along.x, 0, along.y) * h * piece * 0.075 + Vector3(0, 0.82, 0), turn)
			CottageKit._put(parts, Vector3(piece * 0.3 + 0.12, 0.12, 0.68), TownStone.COPE[(k + m) % 3], up + Vector3(0, 1.08, 0), turn)
		if banner and k == 0:
			_banner(Vector3(c.x, top - 0.6, c.y) + out * (THICK * 0.5 + 0.04), atan2(out.x, out.z))


func _tower(p: Vector2, r: float) -> void:
	var low := INF
	var high := -INF
	for a in 8:
		var q := p + Vector2.from_angle(TAU * a / 8.0) * (r + 1.0)
		var h := Island.height(q.x, q.y)
		low = minf(low, h)
		high = maxf(high, h)
	var top := high + HEIGHT + 2.5
	var bottom := low - 1.5
	var tower := Palette.cyl(r - 0.07, r + 0.13, top - bottom, SAND, Vector3(p.x, (top + bottom) / 2.0, p.y))
	tower.material_override = Motifs.material("plaster", TownStone.CORE, TownStone.CORE.darkened(0.1))
	add_child(tower)
	TownStone.drum(self, Vector3(p.x, 0, p.y), r + 0.22, r + 0.01, low - 0.3, top, 0.5, TownStone.SANDS, 0, 0.0, int(p.x * 7.0))
	for m in 20:                                                # corbels under the walk round its head
		var a := TAU * m / 20.0
		var corbel := Palette.box(Vector3(0.24, 0.34, 0.24), TownStone.COPE[m % 3], Vector3(p.x + cos(a) * (r + 0.13), top - 0.17, p.y + sin(a) * (r + 0.13)))
		corbel.rotation.y = -a
		add_child(corbel)
	add_child(Palette.cyl(r + 0.30, r + 0.30, 0.3, TownStone.COPE[1], Vector3(p.x, top + 0.15, p.y)))
	TownStone.spire(self, Vector3(p.x, top + 0.4, p.y), r + 0.55, 3.42, 16)
	add_child(Palette.cyl(0.03, 0.045, 1.7, Color("4a4258"), Vector3(p.x, top + 4.5, p.y)))
	TownStone.put(self, TownStone.turned([[0.0, 0.0], [0.05, 0.02], [0.07, 0.07], [0.04, 0.13], [0.0, 0.22]], Color("c9a24a"), 12), Transform3D(Basis(), Vector3(p.x, top + 5.33, p.y)))
	var flag := cloth(true)
	flag.position = Vector3(p.x + 0.04, top + 5.28, p.y)
	add_child(flag)
	var out := (p - CENTRE).normalized()
	for s: float in [-1.0, 1.0]:
		TownStone.window(self, Transform3D(Basis(Vector3.UP, atan2(out.x * s, out.y * s)), Vector3(p.x + out.x * s * (r + 0.08), top - 1.8, p.y + out.y * s * (r + 0.08))), 0.6, 1.0)


func _banner(at: Vector3, yaw: float) -> void:
	var banner := make_banner()
	banner.position = at
	banner.rotation.y = yaw
	add_child(banner)


## A blue cloth banner with a gold star, hung from a rod at its origin; faces +Z.
static func make_banner() -> Node3D:
	var banner := Node3D.new()
	var parts := []
	var iron := Color("4a4258")
	parts.append([Palette.cyl_shape(0.03, 0.03, 1.5, iron, Vector3.ZERO), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.05, 0.08))])
	for s: float in [-1.0, 1.0]:
		parts.append([TownStone.turned([[0.0, 0.0], [0.045, 0.01], [0.06, 0.05], [0.04, 0.10], [0.0, 0.16]], Color("c9a24a"), 12), Transform3D(Basis(Vector3.BACK, -s * PI / 2.0), Vector3(s * 0.74, 0.05, 0.08))])
		CottageKit._put(parts, Vector3(0.03, 0.03, 0.12), iron, Vector3(s * 0.55, 0.05, 0.03))
	for k in 5:                                                 # loops over the rod
		CottageKit._put(parts, Vector3(0.09, 0.11, 0.085), Color("c9a24a"), Vector3((k - 2) * 0.26, 0.04, 0.08))
	CottageKit._join(banner, parts)
	banner.add_child(cloth(false))
	return banner


static var _cloths := {}


## The cloth itself: a banner hanging in folds from its rod, or a pennant standing out from its pole.
static func cloth(pennant: bool) -> MeshInstance3D:
	if not _cloths.has(pennant):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var across := 14 if not pennant else 10
		var down := 14 if not pennant else 4
		for j in down + 1:
			for i in across + 1:
				var u := i / float(across)
				var v := j / float(down)
				if pennant:                                     # it narrows, to two tails
					var high := lerpf(0.5, 0.26, u)
					var y := 0.25 + (v - 0.5) * high
					var x := u * (1.0 + 0.22 * absf(v - 0.5) * 2.0)
					st.set_normal(Vector3.BACK)
					st.set_uv(Vector2(x, 0.25 + (v - 0.5) * 0.5))
					st.add_vertex(Vector3(x, -y, 0.03 * sin(u * 7.0) * u))
				else:
					var x := (u - 0.5) * 1.2
					var long := 2.72 - absf(x) * 0.83
					var y := v * long
					var k := 12.0
					var deep := 0.012 + 0.016 * v
					st.set_normal(Vector3(-cos(x * k) * k * deep, 0, 1).normalized())
					st.set_uv(Vector2(x, y))
					st.add_vertex(Vector3(x, -y, 0.085 + sin(x * k) * deep))
		for j in down:
			for i in across:
				var a := j * (across + 1) + i
				for one: int in [a, a + 1, a + across + 2, a, a + across + 2, a + across + 1]:
					st.add_index(one)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/town/banner.gdshader")
		mat.set_shader_parameter("grain", load("res://assets/textures/craft.png"))
		mat.set_shader_parameter("pennant", pennant)
		_cloths[pennant] = [st.commit(), mat]
	var mi := MeshInstance3D.new()
	mi.mesh = _cloths[pennant][0]
	mi.material_override = _cloths[pennant][1]
	return mi


## The gatehouse between the two gate towers: a round arch, a crenellated top and open oak doors.
func _gate(st: SurfaceTool) -> void:
	var y := Island.height(0, GATE_Z)
	var basis := Basis.IDENTITY
	var spring := y + 3.6
	var radius := 3.6
	var top := y + 9.0
	var parts := []
	for k in 28:
		var a0 := PI * k / 28.0
		var a1 := PI * (k + 1) / 28.0
		var am := (a0 + a1) / 2.0
		var x0 := cos(a0) * radius
		var x1 := cos(a1) * radius
		var arc := spring + sin(am) * radius
		_box(st, Vector3((x0 + x1) / 2.0, (arc + top) / 2.0, GATE_Z), Vector3(absf(x1 - x0) + 0.05, top - arc, 2.4), basis)
		if k % 2 == 0:
			for s: float in [-1.0, 1.0]:
				var at := (a0 + PI / 28.0)
				CottageKit._put(parts, Vector3(0.80, 0.86 if k == 14 else 0.70, 0.18), TownStone.COPE[(k / 2) % 3], Vector3(cos(at) * (radius + 0.32), spring + sin(at) * (radius + 0.32), GATE_Z + s * 1.24), Basis(Vector3.BACK, at - PI / 2.0))
			CottageKit._put(parts, Vector3(0.82, 0.10, 2.42), TownStone.SANDS[(k / 2) % 6], Vector3(cos(am + PI / 56.0) * (radius + 0.02), spring + sin(am + PI / 56.0) * (radius + 0.02), GATE_Z), Basis(Vector3.BACK, am + PI / 56.0 - PI / 2.0))
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 3.8, (y + spring) / 2.0, GATE_Z), Vector3(0.4, spring - y, 2.4), basis)
		TownStone.clad(self, Vector3(0.4, spring - y, 2.4), Transform3D(Basis(), Vector3(side * 3.8, (y + spring) / 2.0, GATE_Z)), 0.5, TownStone.SANDS, 5)
	for row in 11:                                              # the face over the arch, course by course
		var y0 := y + 3.6 + row * 0.49
		var from := sqrt(maxf(pow(radius + 0.62, 2.0) - pow(y0 - spring, 2.0), 0.0))
		for side: float in [-1.0, 1.0]:
			var x := from
			while x < 3.98:
				var one := minf(0.8 if (row + int(x * 3.0)) % 2 == 0 else 1.05, 4.0 - x)
				if 4.0 - x - one < 0.3:
					one = 4.0 - x
				for s: float in [-1.0, 1.0]:
					CottageKit._put(parts, Vector3(one - 0.012, 0.478, 0.10), TownStone.SANDS[(row * 3 + int(x * 5.0) + int(side)) % 6], Vector3(side * (x + one / 2.0), y0 + 0.245, GATE_Z + s * 1.20), basis)
				x += one
	for k in 8:
		CottageKit._put(parts, Vector3(1.04, 0.22, 2.8), TownStone.COPE[k % 3], Vector3(-3.64 + k * 1.04, top + 0.1, GATE_Z), basis)
	for m in 5:
		CottageKit._put(parts, Vector3(0.8, 0.95, 0.5), TownStone.SANDS[m], Vector3(-3.2 + m * 1.6, top + 0.65, GATE_Z + 1.0), basis)
		CottageKit._put(parts, Vector3(0.94, 0.12, 0.64), TownStone.COPE[m % 3], Vector3(-3.2 + m * 1.6, top + 1.16, GATE_Z + 1.0), basis)
	for k in 5:                                                 # a low wall on the town's side of the walk, and between the merlons
		for q in 4:
			CottageKit._put(parts, Vector3(0.805, 0.45, 0.30), TownStone.COPE[(k + q) % 3], Vector3(-3.665 + k * 1.63 + (q % 2) * 0.815, top + 0.42 + (q / 2) * 0.46, GATE_Z - 1.18), basis)
		CottageKit._put(parts, Vector3(1.62, 0.12, 0.44), TownStone.COPE[k % 3], Vector3(-3.26 + k * 1.63, top + 1.16, GATE_Z - 1.18), basis)
	for k in 8:
		CottageKit._put(parts, Vector3(1.0, 0.45, 0.34), TownStone.COPE[(k + 1) % 3], Vector3(-3.55 + k * 1.015, top + 0.42, GATE_Z + 1.0), basis)
	CottageKit._join(self, parts)
	for one: Array in [[Vector3(8.3, 0.5, 2.8), Vector3(0, top - 0.04, GATE_Z)], [Vector3(8.3, 1.2, 0.34), Vector3(0, top + 0.6, GATE_Z - 1.18)], [Vector3(8.3, 1.2, 0.5), Vector3(0, top + 0.6, GATE_Z + 1.0)]]:
		CottageKit._solid(self, one[0], one[1], "town")
	_banner(Vector3(0, top - 0.5, GATE_Z + 1.24), 0.0)
	var oak := Motifs.material("planks", Color("8a5a3c"), Color("5a3a2a"))
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(side * 3.6, y, GATE_Z - 1.3)
		leaf.rotation.y = side * -PI / 2.0 * 0.92
		add_child(leaf)
		var door := Palette.box(Vector3(3.5, 6.2, 0.22), Color("8a5a3c"), Vector3(-side * 1.75, 3.1, 0))
		door.material_override = oak
		leaf.add_child(door)
		for h in [1.0, 3.2, 5.4]:
			leaf.add_child(Palette.box(Vector3(3.3, 0.16, 0.05), Color("3a3440"), Vector3(-side * 1.75, h, 0.13)))
		var lamp := Vector3(side * 4.6, y + 3.6, GATE_Z + 1.6)
		add_child(Palette.box(Vector3(0.08, 0.08, 0.6), Color("3a3440"), lamp + Vector3(0, 0.45, -0.3)))
		add_child(ShopInteriors.lantern(lamp + Vector3(0, 0.42, 0), 1.35))
		var light := OmniLight3D.new()
		light.light_color = Color("ffc870")
		light.light_energy = 1.4
		light.omni_range = 6.0
		light.position = lamp + Vector3(0, 0, 0.3)
		add_child(light)


static func _box(st: SurfaceTool, centre: Vector3, size: Vector3, basis: Basis) -> void:
	var h := size / 2.0
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := n * h
		var du := u * h
		var dv := v * h
		var quad := [c - du - dv, c + du - dv, c + du + dv, c - du + dv]
		var world := []
		for q: Vector3 in quad:
			world.append(centre + basis * q)
		var normal: Vector3 = (basis * n).normalized()
		var tri := [0, 1, 2, 0, 2, 3]
		if (world[1] - world[0]).cross(world[2] - world[0]).dot(normal) > 0.0:
			tri = [0, 2, 1, 0, 3, 2]
		for idx in tri:
			st.set_normal(normal)
			st.add_vertex(world[idx])
