class_name TownObservatory
extends RefCounted
## Orin's observatory: a round tower with a bed and a table at the foot, a study over it, and under a dome of glass
## the big brass telescope. Angles are in degrees from the door, which looks south.

const ID := "observatory"
const FLOORS := [0.04, 4.6, 9.2]
const RIM := 10.55                 # where the dome begins
const DOME := 3.55
const BRASS := Color("b98a3e")
const BED := [300.0, 2.05]
const THINGS := [["bed", 300.0, 2.05, 0, 90.0], ["table", 180.0, 0.7, 0, 0.0], ["stool", 180.0, 0.0, 0, 0.0], ["barrel", 262.0, 2.6, 0, 0.0], ["pendant", 0.0, 0.0, 1, 0.0],
	["writing_desk", 100.0, 1.05, 1, 0.0], ["stool", 100.0, 0.35, 1, 0.0], ["rug", 0.0, 0.0, 1, 0.0], ["globe", 230.0, 1.2, 1, 0.0], ["pendant", 0.0, 0.0, 2, 0.0],
	["orrery", 205.0, 2.3, 2, 0.0], ["bench", 285.0, 2.45, 2, 0.0]]

static var shape: RoundTower


static func tower() -> RoundTower:
	if shape:
		return shape
	var t := RoundTower.new()
	t.front = 0.0
	t.outline = [[-3.5, 4.0], [0.0, 3.92], [9.14, 3.74], [RIM, 3.74]]
	t.base = -3.5
	t.foot = -3.0
	t.room = 3.1
	t.well = 1.7
	t.floors = FLOORS
	t.flights = [[35.0, 245.0], [265.0, 475.0]]
	t.doors = [[0.0, 0.68, 0.0, 2.2]]
	t.windows = [[90.0, 3.2, 0.6, 1.1], [180.0, 6.4, 0.7, 1.2], [320.0, 8.0, 0.6, 1.1]]
	t.blind = [[300.0, 2.4, 0.5, 0.9], [0.0, 6.4, 0.7, 1.2], [90.0, 7.6, 0.6, 1.1]]
	t.row = 0.46
	t.dyes = TownHouse.ASHLAR
	t.plaster = Color("cfc8d2")
	t.rings = [[-0.3, 0.0, 0.14], [4.42, 4.60, 0.10], [9.0, 9.2, 0.10], [RIM - 0.2, RIM + 0.04, 0.16]]
	t.roofed = false
	t.luck = 87
	shape = t
	return t


static func build() -> Node3D:
	var t := tower()
	var root := t.build()
	t.leaf(root, t.doors[0])
	TownStone.round_lining(root, t.room, FLOORS[2], RIM, t.spot, [], [], t.dyes, 93)
	_dome(root, t)
	_telescope(root)
	return root


static func _dome(root: Node3D, t: RoundTower) -> void:
	var st := SurfaceTool.new()                                   # the engine's own half ball has a flat bottom, at head height
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 12:
		for k in 40:
			var at := []
			for one: Array in [[k, q], [k + 1, q], [k + 1, q + 1], [k, q], [k + 1, q + 1], [k, q + 1]]:
				var up: float = PI / 2.0 * one[1] / 12.0
				at.append(t.spot(one[0] * 9.0, cos(up), sin(up)))
			for n: Vector3 in at:
				st.set_normal(n)
				st.add_vertex(n * DOME)
	var ball := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.74, 0.88, 0.98, 0.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic_specular = 0.9
	mat.roughness = 0.05
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass := MeshInstance3D.new()
	glass.mesh = ball
	glass.material_override = mat
	glass.position.y = RIM
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	var bars := []
	for k in 12:
		var a := k * 30.0
		for q in 9:
			var p := []
			for e in 2:
				var up := PI / 2.0 * (q + e) / 9.0
				p.append(t.spot(a, cos(up) * (DOME + 0.02), RIM + sin(up) * (DOME + 0.02)))
			var way: Vector3 = (p[1] - p[0]).normalized()
			var side := t.spot(a + 90.0, 1.0, 0.0)
			CottageKit._put(bars, Vector3(0.09, p[0].distance_to(p[1]) + 0.03, 0.10), BRASS, (p[0] + p[1]) / 2.0, Basis(side, way, side.cross(way)))
	for up: float in [0.38, 0.80]:
		for k in 36:
			CottageKit._put(bars, Vector3(TAU * cos(up) * DOME / 36.0 + 0.02, 0.08, 0.10), BRASS, t.spot(k * 10.0, cos(up) * (DOME + 0.02), RIM + sin(up) * (DOME + 0.02)), Basis(Vector3.UP, t.turn(k * 10.0)))
	TownStone.skin(CottageKit._join(root, bars))
	TownStone.put(root, TownStone.turned([[0.0, 0.0], [0.42, 0.0], [0.44, 0.10], [0.20, 0.18], [0.10, 0.34], [0.20, 0.52], [0.14, 0.70], [0.03, 0.86], [0.0, 1.3]], BRASS, 18, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, RIM + DOME - 0.03, 0)))
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	body.collision_layer = 1 | Solid.BIG
	var it := CollisionShape3D.new()
	var tri: ConcavePolygonShape3D = ball.create_trimesh_shape()
	tri.backface_collision = true
	it.shape = tri
	it.position.y = RIM
	body.add_child(it)
	root.add_child(body)


## A long brass tube on a turning stand, looking up over the town.
static func _telescope(root: Node3D) -> void:
	var y: float = FLOORS[2]
	TownStone.put(root, TownStone.turned([[0.62, 0.0], [0.62, 0.12], [0.30, 0.22], [0.20, 0.60], [0.24, 1.15], [0.34, 1.25], [0.34, 1.36], [0.0, 1.38]], Color("5a4634"), 20, 0, 0.0, 1), Transform3D(Basis(), Vector3(0, y, 0)))
	var tilt := Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.80)       # its far end up, and to the south
	var hub := Vector3(0, y + 1.72, 0)
	TownStone.put(root, TownStone.turned([[0.0, -1.62], [0.10, -1.62], [0.10, -1.42], [0.16, -1.38], [0.17, -0.80], [0.22, -0.78], [0.23, 0.55], [0.29, 0.60], [0.30, 1.62], [0.35, 1.66], [0.35, 1.80], [0.28, 1.80], [0.27, 1.70], [0.0, 1.69]], BRASS, 24, 0, 0.0, 2), Transform3D(tilt, hub))
	var parts := []
	for s: float in [-1.0, 1.0]:
		CottageKit._put(parts, Vector3(0.07, 0.62, 0.20), BRASS.darkened(0.15), hub + tilt.x * s * 0.33 - Vector3(0, 0.18, 0), Basis(Vector3.UP, 0.35))
	CottageKit._put(parts, Vector3(0.78, 0.08, 0.08), BRASS.darkened(0.2), hub, Basis(Vector3.UP, 0.35))
	for k in 12:                                                  # the wheel that turns it
		var a := TAU * k / 12.0
		CottageKit._put(parts, Vector3(0.05, 0.16, 0.05), BRASS, hub + Basis(Vector3.UP, 0.35) * Vector3(0.52, sin(a) * 0.29, cos(a) * 0.29), Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -a))
	for k in 3:
		CottageKit._put(parts, Vector3(0.03, 0.56, 0.03), BRASS, hub + Basis(Vector3.UP, 0.35) * Vector3(0.52, 0, 0), Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, PI * k / 3.0))
	TownStone.skin(CottageKit._join(root, parts))
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var it := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.62
	tube.height = 2.6
	it.shape = tube
	it.position.y = y + 1.3
	body.add_child(it)
	root.add_child(body)


static func furnish(put: Callable) -> void:
	var t := tower()
	var from: Vector3 = Town.center(ID)
	for one: Array in THINGS:
		var hangs: bool = one[0] == "pendant"
		put.call(one[0], from + t.spot(one[1], one[2], FLOORS[one[3]] - (0.25 if hangs else 0.0)), t.facing(one[1]) + deg_to_rad(one[4]), not hangs and one[0] != "rug")
	put.call("wall_lamp", from + t.spot(-20.0, 4.02, 2.1), t.turn(-20.0), false)
	put.call("plant", from + t.spot(34.0, 4.5, 0.0), 0.0, true)
	put.call("vase", from + t.spot(-28.0, 4.5, 0.0), 0.0, true)
