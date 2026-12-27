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
	_turret(corner + Vector3(0, 3.5, 0), 0.15, 1.0, 1.6)
	_turret(corner + Vector3(0, 5.1, 0), 1.0, 1.0, 6.2)
	add_child(Palette.cyl(1.18, 1.18, 0.22, TownStone.COPE[2], corner + Vector3(0, 11.4, 0)))
	TownStone.spire(self, corner + Vector3(0, 11.5, 0), 1.35, 3.8, 12, TownStone.BLUES, 0.0, 0.26)
	add_child(Palette.cyl(0.03, 0.03, 0.8, Color("f0c24a"), corner + Vector3(0, 15.6, 0)))
	for a: float in [0.0, PI / 2.0]:
		TownStone.window(self, Transform3D(Basis(Vector3.UP, a), corner + Vector3(sin(a), 0, cos(a)) * 1.0 + Vector3(0, 9.2, 0)), 0.46, 0.9)


## A round length of tower from its foot up: `r0` wide there, `r1` at its head.
func _turret(at: Vector3, r0: float, r1: float, high: float) -> void:
	add_child(_skin(Palette.cyl(r1 * 0.95, r0 * 0.95, high, CREAM, at + Vector3(0, high / 2.0, 0)), "plaster", TownStone.CREAMS[3]))
	TownStone.drum(self, at, r0, r1, 0.0, high, 0.42, TownStone.CREAMS, 0, 0.0, int(at.x * 9.0 + at.z))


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
		var step := Palette.box(Vector3(width, top - a.y + 0.36, run + 0.04), TownStone.CREAMS[3], Vector3(p.x, (top - 0.04 + a.y - 0.4) / 2.0, p.z))
		step.rotation.y = yaw
		add_child(step)
		var slabs := maxi(2, roundi(width / 1.3))                 # every step of a few long slabs
		var parts := []
		var from := -width / 2.0
		for q in slabs:
			var till := width / 2.0 if q == slabs - 1 else -width / 2.0 + (q + 1 + (0.22 if i % 2 == 0 else -0.22)) * width / slabs
			CottageKit._put(parts, Vector3(till - from - 0.01, 0.15, run + 0.09), [TownStone.CREAMS, TownStone.COPE][(i + q) % 2][(i * 3 + q) % 3], Vector3(p.x, top - 0.055, p.z) + side * (from + till) / 2.0 - dir * 0.03, Basis(side, Vector3.UP, side.cross(Vector3.UP)))
			from = till
		CottageKit._join(self, parts)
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
		cheek.add_child(_skin(Palette.box(Vector3(0.8, 1.9, length + 0.8), SAND), "plaster", TownStone.CORE))
		TownStone.clad(cheek, Vector3(0.8, 1.9, length + 0.8), Transform3D(), 0.38, TownStone.SANDS, int(a.z + s * 3.0))
		cheek.add_child(Palette.box(Vector3(1.0, 0.14, length + 0.9), TownStone.COPE[1], Vector3(0, 1.0, 0)))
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
			add_child(_skin(Palette.box(Vector3(1.1, 2.1, 1.1), SAND, end + Vector3(0, 0.75, 0)), "plaster", TownStone.CORE))
			TownStone.clad(self, Vector3(1.1, 2.1, 1.1), Transform3D(Basis(), end + Vector3(0, 0.75, 0)), 0.35, TownStone.SANDS, int(end.x * 5.0 + end.z))
			add_child(Palette.box(Vector3(1.38, 0.08, 1.38), TownStone.COPE[2], end + Vector3(0, 1.83, 0)))
			add_child(Palette.box(Vector3(1.28, 0.12, 1.28), TownStone.COPE[1], end + Vector3(0, 1.93, 0)))
			TownStone.ball(self, end + Vector3(0, 1.98, 0), 0.32)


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
		add_child(_skin(Palette.box(Vector3(1.3, deck - 3.0, 2.4), SAND, pier), "plaster", TownStone.CORE))
		TownStone.clad(self, Vector3(1.3, deck - 3.0, 2.4), Transform3D(Basis(), pier), 0.42, TownStone.SANDS, 9)
		_solid(Vector3(1.3, deck - 3.0, 2.4), pier)
		add_child(Palette.box(Vector3(1.5, 0.16, 2.6), TownStone.COPE[1], Vector3(pier.x, deck - 0.02, z)))
		var lamp := Vector3(s * (half + 0.5), deck + 1.6, z)
		add_child(Palette.cyl(0.05, 0.06, 1.4, Color("3a3440"), lamp - Vector3(0, 0.75, 0)))
		add_child(ShopInteriors.lantern(lamp + Vector3(0, 0.6, 0), 1.15))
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
	add_child(_skin(Palette.box(Vector3(w, h, w), CREAM, base + Vector3(0, h / 2.0, 0)), "plaster", TownStone.CREAMS[3]))
	TownStone.clad(self, Vector3(w, h, w), Transform3D(Basis(), base + Vector3(0, h / 2.0, 0)), 0.5, TownStone.CREAMS, 3)
	var quoins := []
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		for k in 34:
			var long := Vector3(0.78, 0.49, 0.52) if k % 2 == 0 else Vector3(0.52, 0.49, 0.78)
			CottageKit._put(quoins, long, TownStone.COPE[k % 3], base + Vector3(c.x * (w / 2.0 + 0.09 - long.x / 2.0), 0.25 + k * 0.5, c.y * (w / 2.0 + 0.09 - long.z / 2.0)))
	CottageKit._join(self, quoins)
	_solid(Vector3(w, h, w), base + Vector3(0, h / 2.0, 0))
	for k in 4:
		var y := base.y + 3.0 + k * 3.6
		add_child(Palette.box(Vector3(w + 0.25, 0.2, w + 0.25), TownStone.COPE[2], Vector3(base.x, y, base.z)))
		for face in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
			TownStone.window(self, Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), base + Vector3(0, y - base.y + 1.5, 0) + face * (w / 2.0 + 0.05)), 0.9, 1.3)
	var top := base.y + h
	add_child(Palette.box(Vector3(w + 0.6, 0.35, w + 0.6), TownStone.COPE[2], Vector3(base.x, top + 0.15, base.z)))
	TownStone.spire(self, Vector3(base.x, top + 0.3, base.z), w * 0.62, 10.0, 4, TownStone.BLUES, PI / 4.0, 0.36)
	for c: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		var at := base + c * (w / 2.0)
		_turret(Vector3(at.x, top - 0.2, at.z), 0.8, 0.75, 3.0)
		TownStone.spire(self, Vector3(at.x, top + 2.8, at.z), 1.0, 2.6, 12, TownStone.BLUES, 0.0, 0.24)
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
		_turret(at, 1.0, 0.9, 11.0)
		add_child(Palette.cyl(1.1, 1.1, 0.25, TownStone.COPE[2], at + Vector3(0, 11.1, 0)))
		TownStone.spire(self, at + Vector3(0, 11.2, 0), 1.25, 3.4, 12, TownStone.BLUES, 0.0, 0.26)
		TownStone.window(self, Transform3D(Basis(), at + Vector3(0, 8.0, 0.94)), 0.46, 0.9)


## A ribbed glass dome on the observatory's flat roof, with a brass telescope poking out.
func _dome(at: Vector3) -> void:
	add_child(Palette.cyl(2.3, 2.3, 0.4, TownStone.COPE[2], at + Vector3(0, 0.2, 0)))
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
