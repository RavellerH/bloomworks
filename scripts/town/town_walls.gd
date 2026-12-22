class_name TownWalls
extends Node3D
## Moonwell's curtain wall: an oval of warm sandstone with merlons around the lower ring, round
## towers with blue cone roofs spaced evenly along it, blue star banners, and an arched gate with
## open oak doors between the two gate towers in the south. The wall is one merged mesh.

const CENTRE := Vector2(0, -120)
const RADII := Vector2(51, 58)
const GATE_HALF := 8.0
## Towers, as angles from the gate (degrees, both ways round).
const TOWERS := [38.0, 80.0, 122.0, 164.0]
const HEIGHT := 5.5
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


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PATH.size() - 1:
		_wall(st, trim, PATH[i], PATH[i + 1], i % 6 == 3)
	for a: float in TOWERS:
		for side: float in [-1.0, 1.0]:
			_tower(_oval(PI / 2.0 + side * deg_to_rad(a)), 2.6)
	_gate(st, trim)
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	wall.material_override = Motifs.material("brick", SAND, Color("f4e6dc"))
	add_child(wall)
	var caps := MeshInstance3D.new()
	caps.mesh = trim.commit()
	caps.material_override = Palette.toon(TRIM)
	add_child(caps)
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


func _wall(st: SurfaceTool, trim: SurfaceTool, a: Vector2, b: Vector2, banner: bool) -> void:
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
		_box(trim, Vector3(c.x, top + 0.08, c.y), Vector3(piece + 0.06, 0.16, THICK + 0.25), basis)
		_box(trim, Vector3(c.x, bottom + 1.6, c.y), Vector3(piece + 0.06, 0.25, THICK + 0.3), basis)
		var out := Vector3(-inward.x, 0, -inward.y)
		for m in 2:
			var mc := c + along * (m - 0.5) * piece * 0.5
			_box(st, Vector3(mc.x, top + 0.55, mc.y) + out * (THICK * 0.5 - 0.3), Vector3(piece * 0.3, 0.95, 0.55), basis)
			_box(trim, Vector3(mc.x, top + 1.06, mc.y) + out * (THICK * 0.5 - 0.3), Vector3(piece * 0.3 + 0.08, 0.08, 0.63), basis)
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
	var tower := Palette.cyl(r, r + 0.25, top - bottom, SAND, Vector3(p.x, (top + bottom) / 2.0, p.y))
	tower.material_override = Motifs.material("brick", SAND, Color("f4e6dc"))
	add_child(tower)
	add_child(Palette.cyl(r + 0.25, r + 0.25, 0.3, TRIM, Vector3(p.x, top + 0.15, p.y)))
	for m in 8:
		var a := TAU * m / 8.0
		var merlon := Palette.box(Vector3(0.7, 0.8, 0.45), SAND, Vector3(p.x + cos(a) * (r + 0.05), top + 0.7, p.y + sin(a) * (r + 0.05)))
		merlon.rotation.y = -a
		add_child(merlon)
	add_child(Palette.cyl(0.0, r + 0.55, 3.4, ROOF, Vector3(p.x, top + 2.1, p.y)))
	add_child(Palette.cyl(0.04, 0.04, 1.0, Color("5a4a5c"), Vector3(p.x, top + 4.2, p.y)))
	var flag := Palette.box(Vector3(0.7, 0.4, 0.03), BANNER, Vector3(p.x + 0.38, top + 4.45, p.y))
	add_child(flag)
	var out := (p - CENTRE).normalized()
	var window := Palette.box(Vector3(0.45, 0.9, 0.1), Color("ffe08a"), Vector3(p.x + out.x * (r + 0.18), top - 1.6, p.y + out.y * (r + 0.18)), true)
	window.rotation.y = atan2(out.x, out.y)
	add_child(window)


func _banner(at: Vector3, yaw: float) -> void:
	var banner := make_banner()
	banner.position = at
	banner.rotation.y = yaw
	add_child(banner)


## A blue cloth banner with a gold star, hung from a rod at its origin; faces +Z.
static func make_banner() -> Node3D:
	var banner := Node3D.new()
	banner.add_child(Palette.cyl(0.04, 0.04, 1.5, Color("5a4a5c"), Vector3(0, 0.05, 0.05)))
	banner.get_child(0).rotation.z = PI / 2.0
	banner.add_child(Palette.box(Vector3(1.2, 2.2, 0.05), BANNER, Vector3(0, -1.05, 0.06)))
	var tip := Palette.box(Vector3(0.85, 0.85, 0.05), BANNER, Vector3(0, -2.15, 0.06))
	tip.rotation.z = PI / 4.0
	banner.add_child(tip)
	banner.add_child(Palette.box(Vector3(1.24, 0.08, 0.06), GOLD, Vector3(0, -0.02, 0.07)))
	for spin in [0.0, PI / 4.0]:
		var ray := Palette.box(Vector3(0.12, 0.8, 0.02), GOLD, Vector3(0, -1.1, 0.1), true)
		ray.rotation.z = spin
		banner.add_child(ray)
		var ray2 := Palette.box(Vector3(0.8, 0.12, 0.02), GOLD, Vector3(0, -1.1, 0.1), true)
		ray2.rotation.z = spin
		banner.add_child(ray2)
	return banner


## The gatehouse between the two gate towers: a round arch, a crenellated top and open oak doors.
func _gate(st: SurfaceTool, trim: SurfaceTool) -> void:
	var y := Island.height(0, GATE_Z)
	var basis := Basis.IDENTITY
	var spring := y + 3.6
	var radius := 3.6
	var top := y + 9.0
	for k in 28:
		var a0 := PI * k / 28.0
		var a1 := PI * (k + 1) / 28.0
		var am := (a0 + a1) / 2.0
		var x0 := cos(a0) * radius
		var x1 := cos(a1) * radius
		var arc := spring + sin(am) * radius
		_box(st, Vector3((x0 + x1) / 2.0, (arc + top) / 2.0, GATE_Z), Vector3(absf(x1 - x0) + 0.05, top - arc, 2.4), basis)
		var stone := Basis(Vector3.BACK, am - PI / 2.0)
		_box(trim, Vector3(cos(am) * (radius + 0.3), spring + sin(am) * (radius + 0.3), GATE_Z + 1.25), Vector3(0.38, 0.6, 0.12), stone)
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 3.8, (y + spring) / 2.0, GATE_Z), Vector3(0.4, spring - y, 2.4), basis)
	_box(trim, Vector3(0, top + 0.1, GATE_Z), Vector3(8.4, 0.2, 2.8), basis)
	for m in 5:
		_box(st, Vector3(-3.2 + m * 1.6, top + 0.65, GATE_Z + 1.0), Vector3(0.8, 0.95, 0.5), basis)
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
		add_child(Palette.box(Vector3(0.36, 0.5, 0.36), Color("3a3440"), lamp))
		add_child(Palette.box(Vector3(0.26, 0.38, 0.26), Color("ffd27a"), lamp, true))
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
