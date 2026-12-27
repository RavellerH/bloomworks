class_name TownStreet
extends Node3D
## Street life for Moonwell: hanging shop signs with a picture of the trade, chalkboard A-frames,
## blue star banners on poles and walls, and ivy trailing over the terrace walls and up house corners.

const ICONS := {
	"cafe": "cup", "tailor": "spool", "hats": "hat", "bakery": "bread", "apothecary": "potion",
	"lab": "flask", "inn": "mug", "store": "sack", "books": "book", "guild": "star",
}
const WOOD := Color("8a5a3c")
const IRON := Color("3a3440")
const IVY := [Color("3f7a2e"), Color("4f8a32"), Color("5f9a3a"), Color("356b2a")]
const LEAF_CELL := 16.0
const BLOSSOM := [Color("ff9cc6"), Color("fffaf0"), Color("c9b6ff")]

var _leaves: Array[Transform3D] = []
var _leaf_colors: Array[Color] = []


func _ready() -> void:
	for id in ICONS:
		if Town.BUILDINGS.has(id):
			_shop_sign(id)
	for p in [Vector3(-5.6, 3, -117), Vector3(5.6, 3, -117), Vector3(-5.6, 3, -131.5), Vector3(5.6, 3, -131.5),
			Vector3(-6, 0, -73), Vector3(6, 0, -73), Vector3(-30, 3, -127), Vector3(29, 3, -130)]:
		_banner_pole(p)
	for at in [[1, 60.0], [1, 72.0], [1, 108.0], [1, 120.0], [1, 172.0], [1, 8.0], [2, 57.0], [2, 128.0], [2, 157.0]]:
		_wall_banner(at[0], deg_to_rad(at[1]))
	for tier in [1, 2]:
		_drape(tier)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for id in Town.BUILDINGS:
		var b: Dictionary = Town.BUILDINGS[id]
		if b.size == Vector2i.ONE or b.get("round", false) or rng.randf() < 0.35:
			continue
		_climb(id, rng)
	for id: String in ["gate_w", "gate_e"]:
		for one: Array in [[128.0, 4.6], [205.0, 6.2], [320.0, 3.4]]:
			var y := 0.0
			while y < one[1]:
				for k in 5:
					var a: float = one[0] + rng.randf_range(-13.0, 13.0) * (1.0 - y / one[1] * 0.75) + sin(y * 1.7) * 3.0
					_leaf(Town.center(id) + TownGate.spot(id, a, 4.17 - y * 0.012, y + rng.randf_range(-0.05, 0.05)), TownGate.spot(id, a, 1.0, 0.0), rng, one[0] > 200.0)
				y += 0.075
	_plant_leaves()


func _shop_sign(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var d: Array = Town.door(id)
	var door: Vector3 = d[0]
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var sign := Node3D.new()
	sign.position = door + side * 1.55 + Vector3(0, 2.9, 0)
	sign.rotation.y = atan2(out.x, out.z)
	add_child(sign)
	sign.add_child(Palette.box(Vector3(0.06, 0.06, 1.25), IRON, Vector3(0, 0.3, 0.62)))
	sign.add_child(Palette.box(Vector3(0.05, 0.5, 0.05), IRON, Vector3(0, 0.08, 0.05)))
	var brace := Palette.box(Vector3(0.04, 0.04, 0.7), IRON, Vector3(0, 0.08, 0.32))
	brace.rotation.x = -0.6
	sign.add_child(brace)
	sign.add_child(Palette.box(Vector3(0.12, 0.72, 0.82), WOOD, Vector3(0, -0.15, 0.78)))
	sign.add_child(Palette.box(Vector3(0.14, 0.62, 0.72), Color("e0b07a"), Vector3(0, -0.15, 0.78)))
	for z in [0.48, 1.08]:
		sign.add_child(Palette.box(Vector3(0.015, 0.26, 0.015), IRON, Vector3(0, 0.2, z)))
	for face: float in [-1.0, 1.0]:
		var icon := _icon(ICONS[id])
		icon.position = Vector3(face * 0.1, -0.15, 0.78)
		icon.rotation.y = face * PI / 2.0
		sign.add_child(icon)
	if b.name != "":
		var label := Label3D.new()
		label.text = b.name
		label.font_size = 36
		label.pixel_size = 0.0018
		label.outline_size = 8
		label.modulate = Color("5a3d5c")
		label.outline_modulate = Color("fff4e0")
		label.rotation.y = PI / 2.0
		label.position = Vector3(0.08, -0.62, 0.78)
		sign.add_child(label)
	if id != "guild":
		_aframe(door + out * 1.7 - side * 1.6, atan2(out.x, out.z) + 0.25, ICONS[id])


## The trade's picture, about 0.45 m tall, facing +Z.
func _icon(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"cup":
			n.add_child(Palette.cyl(0.14, 0.11, 0.22, Color("fffaf0"), Vector3(0, -0.02, 0)))
			n.add_child(Palette.box(Vector3(0.06, 0.12, 0.04), Color("fffaf0"), Vector3(0.16, -0.01, 0)))
			n.add_child(Palette.cyl(0.18, 0.18, 0.02, Color("fffaf0"), Vector3(0, -0.14, 0)))
			for k in 2:
				n.add_child(Palette.box(Vector3(0.03, 0.12, 0.02), Color("c9b6ff"), Vector3(-0.04 + k * 0.08, 0.17, 0)))
		"spool":
			n.add_child(Palette.cyl(0.08, 0.08, 0.26, Color("ff7fae"), Vector3.ZERO))
			for y in [-0.15, 0.15]:
				n.add_child(Palette.cyl(0.15, 0.15, 0.04, WOOD, Vector3(0, y, 0)))
			var needle := Palette.box(Vector3(0.02, 0.4, 0.02), Color("d8d8e8"), Vector3(0.16, 0, 0.05))
			needle.rotation.z = 0.5
			n.add_child(needle)
		"hat":
			n.add_child(Palette.cyl(0.24, 0.24, 0.03, Color("5a3d8c"), Vector3(0, -0.14, 0)))
			var cone := Palette.cyl(0.0, 0.13, 0.36, Color("5a3d8c"), Vector3(0.02, 0.04, 0))
			cone.rotation.z = -0.25
			n.add_child(cone)
			n.add_child(Palette.cyl(0.135, 0.135, 0.04, Color("f0c24a"), Vector3(0, -0.1, 0)))
		"bread":
			var loaf := Palette.cyl(0.14, 0.14, 0.42, Color("d89a4a"), Vector3.ZERO)
			loaf.rotation.z = PI / 2.0
			loaf.scale = Vector3(1, 1, 0.7)
			n.add_child(loaf)
			for k in 3:
				var cut := Palette.box(Vector3(0.03, 0.04, 0.2), Color("fff0d0"), Vector3(-0.12 + k * 0.12, 0.12, 0))
				cut.rotation.y = 0.5
				n.add_child(cut)
		"potion":
			var bulb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radial_segments = 14
			sm.rings = 7
			sm.radius = 0.15
			sm.height = 0.3
			bulb.mesh = sm
			bulb.material_override = Palette.toon(Color("b07bff"), 1.0, true)
			bulb.position.y = -0.06
			n.add_child(bulb)
			n.add_child(Palette.cyl(0.05, 0.05, 0.14, Color("d8f0ff"), Vector3(0, 0.14, 0)))
			n.add_child(Palette.cyl(0.06, 0.06, 0.05, WOOD, Vector3(0, 0.23, 0)))
		"flask":
			n.add_child(Palette.cyl(0.05, 0.18, 0.26, Color("7fe0c0"), Vector3(0, -0.07, 0), true))
			n.add_child(Palette.cyl(0.045, 0.045, 0.16, Color("d8f0ff"), Vector3(0, 0.14, 0)))
		"mug":
			n.add_child(Palette.cyl(0.13, 0.13, 0.26, Color("c98b5a"), Vector3.ZERO))
			n.add_child(Palette.cyl(0.135, 0.135, 0.06, Color("fff4e0"), Vector3(0, 0.12, 0)))
			n.add_child(Palette.box(Vector3(0.07, 0.16, 0.05), Color("c98b5a"), Vector3(0.17, 0, 0)))
		"sack":
			var bag := Palette.cyl(0.12, 0.17, 0.3, Color("c9a27a"), Vector3(0, -0.04, 0))
			n.add_child(bag)
			n.add_child(Palette.cyl(0.05, 0.08, 0.08, Color("c9a27a"), Vector3(0, 0.15, 0)))
			n.add_child(Palette.cyl(0.07, 0.07, 0.025, Color("b5654f"), Vector3(0, 0.12, 0)))
		"book":
			var cover := Palette.box(Vector3(0.36, 0.28, 0.06), Color("5f7fe8"), Vector3.ZERO)
			cover.rotation.z = 0.15
			n.add_child(cover)
			var pages := Palette.box(Vector3(0.33, 0.25, 0.07), Color("fffaf0"), Vector3(0.01, 0, 0))
			pages.rotation.z = 0.15
			n.add_child(pages)
		"star":
			for spin in [0.0, PI / 4.0]:
				var ray := Palette.box(Vector3(0.08, 0.42, 0.04), Color("f0c24a"), Vector3.ZERO, true)
				ray.rotation.z = spin
				n.add_child(ray)
				var ray2 := Palette.box(Vector3(0.42, 0.08, 0.04), Color("f0c24a"), Vector3.ZERO, true)
				ray2.rotation.z = spin
				n.add_child(ray2)
	return n


## A chalkboard A-frame with a little drawing of the trade.
func _aframe(at: Vector3, yaw: float, kind: String) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation.y = yaw
	add_child(stand)
	for face: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0.95, 0)
		leaf.rotation.x = face * 0.22
		stand.add_child(leaf)
		leaf.add_child(Palette.box(Vector3(0.62, 0.92, 0.04), WOOD, Vector3(0, -0.46, face * 0.0)))
		leaf.add_child(Palette.box(Vector3(0.52, 0.76, 0.02), Color("2f3a34"), Vector3(0, -0.46, face * 0.025)))
		for k in 3:
			leaf.add_child(Palette.box(Vector3(0.3 - k * 0.06, 0.02, 0.01), Color("f4f0e0"), Vector3(0, -0.66 - k * 0.08, face * 0.037)))
		var icon := _icon(kind)
		icon.scale = Vector3.ONE * 0.55
		icon.position = Vector3(0, -0.36, face * 0.05)
		icon.rotation.y = 0.0 if face > 0.0 else PI
		leaf.add_child(icon)


func _banner_pole(p: Vector3) -> void:
	add_child(Palette.cyl(0.07, 0.09, 4.6, IRON, p + Vector3(0, 2.3, 0)))
	add_child(Palette.cyl(0.12, 0.16, 0.3, IRON, p + Vector3(0, 0.15, 0)))
	add_child(_ball(0.1, Color("f0c24a"), p + Vector3(0, 4.7, 0)))
	var toward := -signf(p.x) if p.x != 0.0 else 1.0
	add_child(Palette.box(Vector3(0.9, 0.06, 0.06), IRON, p + Vector3(toward * 0.45, 4.3, 0)))
	var banner := TownWalls.make_banner()
	banner.scale = Vector3.ONE * 0.85
	banner.position = p + Vector3(toward * 0.55, 4.3, 0)
	add_child(banner)


func _wall_banner(tier: int, angle: float) -> void:
	var p := Island.tier_point(tier, angle)
	var n := Island.tier_normal(tier, angle)
	var banner := TownWalls.make_banner()
	banner.scale = Vector3.ONE * 0.8
	banner.position = Vector3(p.x + n.x * 0.36, Island.TOWN_TIERS[tier][2] - 0.4, p.y + n.y * 0.36)
	banner.rotation.y = atan2(n.x, n.y)
	add_child(banner)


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


## Ivy curtains hanging from the top of a tier's retaining wall, skipping the stair gaps.
func _drape(tier: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13 * tier
	var top: float = Island.TOWN_TIERS[tier][2]
	for spot: Array in TownView.rim(tier, 1.1, 0.8):
		if spot[2] or rng.randf() > 0.75:
			continue
		var n: Vector2 = spot[1]
		var facing := Vector3(n.x, 0, n.y)
		var along := Vector3(-n.y, 0, n.x)
		var base := Vector3(spot[0].x, 0, spot[0].y) + facing * 0.17
		var length := rng.randf_range(0.6, 3.6)
		var width := rng.randf_range(0.5, 1.4)
		var blooms := rng.randf() < 0.35
		var y := top + 0.15
		while y > top - length:
			var spread := width * (1.0 - (top - y) / length * 0.6)
			for k in 5:
				_leaf(base + along * rng.randf_range(-spread, spread) * 0.5 + facing * rng.randf_range(0.0, 0.05) + Vector3(0, y + rng.randf_range(-0.08, 0.08), 0), facing, rng, blooms)
			y -= 0.08


## Ivy climbing one front corner of a building, from the ground up a storey or two.
func _climb(id: String, rng: RandomNumberGenerator) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var centre := Town.center(id)
	var half_w: float = (b.size.x if out.z != 0 else b.size.y) * Town.TILE / 2.0
	var half_d: float = (b.size.y if out.z != 0 else b.size.x) * Town.TILE / 2.0
	var corner_side := 1.0 if rng.randf() < 0.5 else -1.0
	var base := centre + out * (half_d + 0.14) + side * corner_side * (half_w - 0.2)
	var height := rng.randf_range(2.2, minf(b.storeys * 3.0 - 0.5, 5.5))
	var blooms := rng.randf() < 0.4
	var y := 0.0
	while y < height:
		var spread := 0.9 * (1.0 - y / height * 0.7)
		for k in 4:
			var off := -rng.randf_range(0.0, spread)
			_leaf(base + side * corner_side * off + Vector3(0, y + rng.randf_range(-0.06, 0.06), 0), out, rng, blooms)
		y += 0.09


func _leaf(at: Vector3, facing: Vector3, rng: RandomNumberGenerator, blooms: bool) -> void:
	var basis := Basis.looking_at(-facing, Vector3.UP).rotated(facing, rng.randf() * TAU)
	var s := rng.randf_range(0.075, 0.12)
	_leaves.append(Transform3D(basis.scaled(Vector3(s, s, s * 0.35)), at))
	if blooms and rng.randf() < 0.18:
		_leaf_colors.append(BLOSSOM[rng.randi() % BLOSSOM.size()])
	else:
		_leaf_colors.append(IVY[rng.randi() % IVY.size()].lightened(rng.randf_range(0.0, 0.12)))


## One small pointed leaf shape, in a batch per LEAF_CELL square so walls out of view cost nothing.
func _plant_leaves() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	for i in 5:
		rim.append(Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0))
	for tip: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		for i in 5:
			var a := rim[i] if tip.z > 0.0 else rim[(i + 1) % 5]
			var b := rim[(i + 1) % 5] if tip.z > 0.0 else rim[i]
			for v: Vector3 in [tip, b, a]:
				st.set_normal((v + tip * 0.4).normalized())
				st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	st.set_material(mat)
	var mesh := st.commit()
	var cells := {}
	for i in _leaves.size():
		var key := Vector3i((_leaves[i].origin / LEAF_CELL).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(i)
	for key in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = cells[key].size()
		for k in cells[key].size():
			mm.set_instance_transform(k, _leaves[cells[key][k]])
			mm.set_instance_color(k, _leaf_colors[cells[key][k]])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 160.0
		add_child(mmi)
