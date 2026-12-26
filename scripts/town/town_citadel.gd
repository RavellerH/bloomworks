class_name TownCitadel
extends Node3D
## The climb through Moonwell: wide stone stairs up the middle of each tier, an arched wooden
## footbridge over the upper stairs, the witch's citadel tower behind the Guild Hall with a
## glowing crystal on its spire, and a glass dome with a telescope on the observatory.

const SAND := Color("d9b48f")
const CREAM := Color("ece0c8")
const ROOF := Color("4f6aa8")
const WOOD := Color("9a6a42")
const DARK_WOOD := Color("6b4630")
const FLOWERS := [Color("ff9cc6"), Color("c9b6ff"), Color("fff4c2"), Color("ff8a65"), Color("8dd8ff")]

const LIFT := 0.30        # how far the narrow steps stand above the ground's own slope

var _crystal: Node3D


func _ready() -> void:
	for i in Island.STAIRS.size():
		var s := Island.stair(i)
		var lo: Vector3 = s[0]
		var hi: Vector3 = s[1]
		var dir := Vector3(hi.x - lo.x, 0, hi.z - lo.z).normalized()
		_stairs(lo - dir * 0.5, hi + dir * 0.5, s[2], 18 if s[3] else 10)
		_tread(lo - dir * 0.5, hi + dir * 0.5, s[2], not s[3])
	var upper: Vector3 = Island.stair(3)[0]
	_bridge(upper.z - 1.6, 6.2, 6.4)
	_citadel(Vector3(0, 6.0, -166.95))
	_dome(Town.center("observatory") + Vector3(0, 9.24, 0))
	var corner := Town.center("tower_e") + Vector3(4.0, 0, 4.0)       # a turret on the mayor's tower
	add_child(_skin(Palette.cyl(1.0, 0.15, 1.6, CREAM, corner + Vector3(0, 4.3, 0)), "brick", CREAM))
	add_child(_skin(Palette.cyl(1.0, 1.0, 6.2, CREAM, corner + Vector3(0, 8.2, 0)), "brick", CREAM))
	add_child(Palette.cyl(1.18, 1.18, 0.22, Color("cbbfd9"), corner + Vector3(0, 11.4, 0)))
	add_child(Palette.cyl(0.0, 1.35, 3.8, ROOF, corner + Vector3(0, 13.4, 0)))
	add_child(Palette.cyl(0.03, 0.03, 0.8, Color("f0c24a"), corner + Vector3(0, 15.6, 0)))
	for a: float in [0.0, PI / 2.0]:
		var pane := Palette.box(Vector3(0.5, 1.1, 0.1), Color("ffe08a"), corner + Vector3(sin(a), 0, cos(a)) * 0.97 + Vector3(0, 9.2, 0), true)
		pane.rotation.y = a
		add_child(pane)


func _process(_delta: float) -> void:
	if _crystal:
		var t := Time.get_ticks_msec() * 0.001
		_crystal.rotation.y = t * 0.6
		_crystal.position.y = _crystal.get_meta("y") + sin(t * 1.3) * 0.25


func _skin(mi: MeshInstance3D, motif: String, base: Color) -> MeshInstance3D:
	mi.material_override = Motifs.material(motif, base, Color("f4e6dc"))
	return mi


func _solid(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	add_child(body)


## The cheeks of a flight made solid, and over the steps of a narrow one a smooth slope. The ground there is
## drawn too coarsely to climb by: she sank into the steps, or slid off beside them.
func _tread(a: Vector3, b: Vector3, width: float, narrow: bool) -> void:
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := dir.cross(Vector3.UP)
	var along := Vector2(b.x - a.x, b.z - a.z).length()
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	body.position = a
	# Seen from the side: [how far along, how high], easing in at the foot and out at the head.
	var outline := [[-1.0, -0.12], [0.0, LIFT], [along, b.y - a.y + LIFT], [along + 1.0, b.y - a.y - 0.12], [along + 1.0, -2.0], [-1.0, -2.0]]
	if narrow:
		_wedge(body, outline, dir, side, -width / 2.0 - 0.1, width / 2.0 + 0.1)
	for s: float in [-1.0, 1.0]:
		var near := s * (width / 2.0 + 0.05)
		_wedge(body, [[0.0, -1.0], [0.0, 1.8], [along, b.y - a.y + 1.8], [along, b.y - a.y - 1.0]], dir, side, near, near + s * 0.75)
	add_child(body)


func _wedge(body: StaticBody3D, outline: Array, dir: Vector3, side: Vector3, from: float, to: float) -> void:
	var points := PackedVector3Array()
	for p: Array in outline:
		for x: float in [from, to]:
			points.append(dir * float(p[0]) + side * x + Vector3(0, p[1], 0))
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	shape.shape = hull
	body.add_child(shape)


## Broad stone steps up a lane, between cheek walls topped with flower troughs.
func _stairs(a: Vector3, b: Vector3, width: float, count: int) -> void:
	var run := (b - a).length() / count
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := dir.cross(Vector3.UP)
	var yaw := atan2(dir.x, dir.z)
	for i in count:
		var t := (i + 0.5) / count
		var top := lerpf(a.y, b.y, t) + (0.08 if count > 10 else LIFT)
		var p := a.lerp(b, t)
		var step := Palette.box(Vector3(width, top - a.y + 0.4, run + 0.04), Color("d2c2a8"), Vector3(p.x, (top + a.y - 0.4) / 2.0, p.z))
		step.material_override = Motifs.material("cobble", Color("d2c2a8"), Color("f4e6dc"), 3)
		step.rotation.y = yaw
		add_child(step)
		var nose := Palette.box(Vector3(width, 0.06, 0.12), Color("bfae92"), Vector3(p.x, top + 0.02, p.z) - dir * (run / 2.0 - 0.06))
		nose.rotation.y = yaw
		add_child(nose)
	for s: float in [-1.0, 1.0]:
		var edge := side * s * (width / 2.0 + 0.4)
		var low := a + edge
		var high := b + edge
		var mid := (low + high) / 2.0
		var length := (high - low).length()
		var cheek := Node3D.new()
		cheek.position = mid + Vector3(0, 0.55, 0)
		cheek.rotation.y = yaw
		cheek.rotation.x = -atan2(b.y - a.y, Vector2(b.x - a.x, b.z - a.z).length())
		add_child(cheek)
		cheek.add_child(_skin(Palette.box(Vector3(0.8, 1.9, length + 0.8), SAND), "brick", SAND))
		cheek.add_child(Palette.box(Vector3(0.95, 0.14, length + 0.9), Color("c9a27a"), Vector3(0, 1.0, 0)))
		cheek.add_child(Palette.box(Vector3(0.6, 0.25, length - 1.0), Color("6b4f3f"), Vector3(0, 1.17, 0)))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(a.z * 10.0 + s)
		var leaves := Palette.box(Vector3(0.62, 0.22, length - 1.1), Color("4f8a32"), Vector3(0, 1.36, 0))
		cheek.add_child(leaves)
		for k in int(length * 4.0):
			var z: float = -length / 2.0 + 0.7 + k * (length - 1.4) / (length * 4.0)
			cheek.add_child(_ball(rng.randf_range(0.07, 0.11), FLOWERS[rng.randi() % FLOWERS.size()], Vector3(rng.randf_range(-0.24, 0.24), 1.5, z)))
			if k % 2 == 0:
				cheek.add_child(_ball(rng.randf_range(0.14, 0.2), Color("5f9a3a").lightened(rng.randf_range(0.0, 0.15)), Vector3(rng.randf_range(-0.2, 0.2), 1.43, z + 0.1)))
		for end: Vector3 in [low, high]:
			add_child(_skin(Palette.box(Vector3(1.1, 2.1, 1.1), SAND, end + Vector3(0, 0.75, 0) - dir * 0.0), "brick", SAND))
			add_child(Palette.box(Vector3(1.25, 0.18, 1.25), Color("c9a27a"), end + Vector3(0, 1.88, 0)))
			add_child(_ball(0.32, Color("c9a27a"), end + Vector3(0, 2.15, 0)))


func _ball(r: float, color: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	sm.material = Palette.toon(color)
	mi.mesh = sm
	mi.position = at
	return mi


## An arched wooden footbridge across the upper stairs, on stone piers, walkable.
func _bridge(z: float, deck: float, half: float) -> void:
	var segments := 12
	var rise := 0.6
	for i in segments:
		var x0 := lerpf(-half, half, float(i) / segments)
		var x1 := lerpf(-half, half, float(i + 1) / segments)
		var y0 := deck + sin(PI * float(i) / segments) * rise
		var y1 := deck + sin(PI * float(i + 1) / segments) * rise
		var plank := Palette.box(Vector3(Vector2(x1 - x0, y1 - y0).length() + 0.03, 0.18, 2.2), WOOD.darkened(0.08 * (i % 2)), Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z))
		plank.rotation.z = atan2(y1 - y0, x1 - x0)
		add_child(plank)
		_solid(Vector3(x1 - x0 + 0.02, 0.3, 2.2), Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0 - 0.06, z))
		for s: float in [-1.0, 1.0]:
			var post := Palette.box(Vector3(0.12, 1.0, 0.12), DARK_WOOD, Vector3(x0, y0 + 0.5, z + s * 1.0))
			add_child(post)
			var rail := Palette.box(Vector3(Vector2(x1 - x0, y1 - y0).length() + 0.05, 0.1, 0.12), DARK_WOOD, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0 + 1.0, z + s * 1.0))
			rail.rotation.z = plank.rotation.z
			add_child(rail)
	for s: float in [-1.0, 1.0]:
		add_child(Palette.box(Vector3(0.12, 1.0, 0.12), DARK_WOOD, Vector3(half * s, deck + 0.5, z + 1.0)))
		add_child(Palette.box(Vector3(0.12, 1.0, 0.12), DARK_WOOD, Vector3(half * s, deck + 0.5, z - 1.0)))
	# The arch beneath, from pier to pier.
	for i in 16:
		var a0 := PI * i / 16.0
		var a1 := PI * (i + 1) / 16.0
		var p0 := Vector2(cos(a0) * half, deck - 0.25 - (1.0 - sin(a0)) * 1.6)
		var p1 := Vector2(cos(a1) * half, deck - 0.25 - (1.0 - sin(a1)) * 1.6)
		for s: float in [-0.95, 0.95]:
			var beam := Palette.box(Vector3(p0.distance_to(p1) + 0.05, 0.22, 0.2), DARK_WOOD, Vector3((p0.x + p1.x) / 2.0, (p0.y + p1.y) / 2.0, z + s))
			beam.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x)
			add_child(beam)
	for s: float in [-1.0, 1.0]:
		var pier := Vector3(s * (half + 0.5), (3.0 + deck) / 2.0, z)
		add_child(_skin(Palette.box(Vector3(1.3, deck - 3.0, 2.4), SAND, pier), "brick", SAND))
		_solid(Vector3(1.3, deck - 3.0, 2.4), pier)
		add_child(Palette.box(Vector3(1.45, 0.16, 2.55), Color("c9a27a"), Vector3(pier.x, deck - 0.02, z)))
		var lamp := Vector3(s * (half + 0.5), deck + 1.6, z)
		add_child(Palette.cyl(0.05, 0.06, 1.4, Color("3a3440"), lamp - Vector3(0, 0.75, 0)))
		add_child(Palette.box(Vector3(0.3, 0.42, 0.3), Color("3a3440"), lamp))
		add_child(Palette.box(Vector3(0.22, 0.32, 0.22), Color("ffd27a"), lamp, true))
	var bunting := Node3D.new()
	add_child(bunting)
	for i in 11:
		var x := lerpf(-half + 0.5, half - 0.5, i / 10.0)
		var flag := Palette.box(Vector3(0.36, 0.36, 0.02), FLOWERS[i % FLOWERS.size()], Vector3(x, deck + sin(PI * (x + half) / (2.0 * half)) * 0.6 + 0.62, z + 1.08))
		flag.rotation.z = PI / 4.0
		bunting.add_child(flag)


## The witch's citadel: a tall cream tower behind the Guild Hall, a steep blue spire, two turrets
## and a floating, slowly turning crystal above it all.
func _citadel(base: Vector3) -> void:
	var w := 5.6
	var h := 17.0
	var body := _skin(Palette.box(Vector3(w, h, w), CREAM, base + Vector3(0, h / 2.0, 0)), "brick", CREAM)
	add_child(body)
	_solid(Vector3(w, h, w), base + Vector3(0, h / 2.0, 0))
	for k in 4:
		var y := base.y + 3.0 + k * 3.6
		add_child(Palette.box(Vector3(w + 0.25, 0.2, w + 0.25), Color("cbbfd9"), Vector3(base.x, y, base.z)))
		for face in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
			var window := Palette.box(Vector3(0.9 if face.z != 0.0 else 0.1, 1.5, 0.1 if face.z != 0.0 else 0.9), Color("ffe08a"), base + Vector3(0, y - base.y + 1.6, 0) + face * (w / 2.0 + 0.02), true)
			add_child(window)
			add_child(Palette.box(Vector3(1.2 if face.z != 0.0 else 0.14, 0.2, 0.14 if face.z != 0.0 else 1.2), Color("cbbfd9"), base + Vector3(0, y - base.y + 2.45, 0) + face * (w / 2.0 + 0.04)))
	var top := base.y + h
	add_child(Palette.box(Vector3(w + 0.6, 0.35, w + 0.6), Color("cbbfd9"), Vector3(base.x, top + 0.15, base.z)))
	var spire := Palette.cyl(0.0, w * 0.62, 10.0, ROOF, Vector3(base.x, top + 5.3, base.z), false, 4)
	spire.rotation.y = PI / 4.0
	add_child(spire)
	for c: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		var at := base + c * (w / 2.0)
		add_child(_skin(Palette.cyl(0.75, 0.8, 3.0, CREAM, Vector3(at.x, top + 1.3, at.z)), "brick", CREAM))
		add_child(Palette.cyl(0.0, 1.0, 2.6, ROOF, Vector3(at.x, top + 4.1, at.z)))
		add_child(Palette.cyl(0.03, 0.03, 0.8, Color("f0c24a"), Vector3(at.x, top + 5.7, at.z)))
	_crystal = Node3D.new()
	_crystal.position = Vector3(base.x, top + 12.6, base.z)
	_crystal.set_meta("y", _crystal.position.y)
	add_child(_crystal)
	var gem := Gem.shard(1.2, 2.6, Color("9fe7ff"), 0, 1.0, true)
	gem.position.y = -0.5
	_crystal.add_child(gem)
	var light := OmniLight3D.new()
	light.light_color = Color("9fe7ff")
	light.light_energy = 2.0
	light.omni_range = 14.0
	_crystal.add_child(light)
	add_child(Palette.cyl(0.05, 0.05, 1.6, Color("f0c24a"), Vector3(base.x, top + 10.6, base.z)))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 5.2, base.y, base.z + 14.8)
		add_child(_skin(Palette.cyl(0.9, 1.0, 11.0, CREAM, at + Vector3(0, 5.5, 0)), "brick", CREAM))
		add_child(Palette.cyl(1.1, 1.1, 0.25, Color("cbbfd9"), at + Vector3(0, 11.1, 0)))
		add_child(Palette.cyl(0.0, 1.25, 3.4, ROOF, at + Vector3(0, 12.9, 0)))
		add_child(Palette.box(Vector3(0.5, 1.0, 0.1), Color("ffe08a"), at + Vector3(0, 8.0, 0.95), true))


## A ribbed glass dome on the observatory's flat roof, with a brass telescope poking out.
func _dome(at: Vector3) -> void:
	add_child(Palette.cyl(2.3, 2.3, 0.4, Color("cbbfd9"), at + Vector3(0, 0.2, 0)))
	var glass := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 2.0
	sphere.height = 4.0
	sphere.is_hemisphere = true
	sphere.radial_segments = 24
	sphere.rings = 8
	glass.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.9, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic_specular = 0.9
	mat.roughness = 0.05
	mat.rim_enabled = true
	mat.rim = 0.6
	glass.material_override = mat
	glass.position = at + Vector3(0, 0.4, 0)
	add_child(glass)
	var brass := Color("c9a24a")
	for i in 8:
		var rib := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.rings = 32
		torus.ring_segments = 8
		torus.inner_radius = 1.97
		torus.outer_radius = 2.07
		rib.mesh = torus
		rib.material_override = Palette.toon(brass)
		rib.rotation = Vector3(PI / 2.0, 0, 0)
		var pivot := Node3D.new()
		pivot.position = at + Vector3(0, 0.4, 0)
		pivot.rotation.y = PI * i / 8.0
		add_child(pivot)
		pivot.add_child(rib)
	for ring: float in [0.9, 1.6]:
		var band := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.rings = 32
		t.ring_segments = 8
		var r := sqrt(4.0 - ring * ring)
		t.inner_radius = r - 0.04
		t.outer_radius = r + 0.05
		band.mesh = t
		band.material_override = Palette.toon(brass)
		band.position = at + Vector3(0, 0.4 + ring, 0)
		add_child(band)
	var scope := Palette.cyl(0.22, 0.32, 3.2, brass, at + Vector3(0.9, 2.4, 0.4))
	scope.rotation = Vector3(0, 0.6, -0.9)
	add_child(scope)
	add_child(Palette.cyl(0.1, 0.1, 1.4, Color("5a4a5c"), at + Vector3(0, 1.1, 0)))
