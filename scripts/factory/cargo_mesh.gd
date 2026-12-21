extends RefCounted
## Hand-shaped belt cargo. Each item is baked to one vertex-colored surface for MultiMesh.

const WOOD := Color("895632")
const CUT := Color("d79d5d")
const BRASS := Color("ce9a50")
const CORK := Color("b57e50")
const INK := Color("47455b")
const LINEN := Color("fff0d1")
const LEAF := Color("548f55")

static var _meshes: Dictionary = {}
static var _material: StandardMaterial3D
var _surface := SurfaceTool.new()


static func for_item(id: String, color: Color) -> ArrayMesh:
	if not _meshes.has(id):
		if _material == null:
			_material = StandardMaterial3D.new()
			_material.vertex_color_use_as_albedo = true
			_material.vertex_color_is_srgb = true
			_material.roughness = 0.69
		var cargo := new()
		cargo._surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		cargo._shape(id, color)
		cargo._surface.set_material(_material)
		_meshes[id] = cargo._surface.commit()
	return _meshes[id]


func _shape(id: String, color: Color) -> void:
	match id:
		"clay":
			_rock(Vector3(-0.065, 0.092, 0.015), Vector3(0.31, 0.19, 0.31), Color("b46d48"), 0.35)
			_rock(Vector3(0.111, 0.078, -0.025), Vector3(0.23, 0.17, 0.24), Color("ca8556"), -0.48)
			_rock(Vector3(0.065, 0.043, 0.126), Vector3(0.16, 0.11, 0.16), Color("a96243"), 0.6)
		"wood":
			for i in 2:
				var x := -0.08 + i * 0.16
				var sideways := Vector3(PI / 2, 0, 0)
				_cylinder(Vector3(x, 0.083, 0), 0.084, 0.072, 0.39, WOOD, 7, sideways)
				for end in [-1.0, 1.0]:
					_cylinder(Vector3(x, 0.083, end * 0.196), 0.064, 0.064, 0.008, CUT, 7, sideways)
					_cylinder(Vector3(x, 0.083, end * 0.202), 0.028, 0.028, 0.006, CORK, 7, sideways)
		"stone":
			_rock(Vector3(-0.027, 0.13, 0), Vector3(0.35, 0.26, 0.32), Color("80798a"), 0.25)
			_rock(Vector3(0.125, 0.06, 0.11), Vector3(0.20, 0.14, 0.17), Color("aaa2ae"), -0.4)
		"quartz", "sugar_crystal":
			_crystal(Vector3(-0.05, 0.023, 0), 0.108, 0.37, color.darkened(0.13), -0.20)
			_crystal(Vector3(0.095, 0.019, 0.04), 0.078, 0.23, color, 0.41)
			_rock(Vector3(0, 0.03, -0.018), Vector3(0.31, 0.085, 0.24), INK.lightened(0.19), 0.25)
		"moonpetal", "petal_residue":
			if id == "moonpetal":
				_flower(color)
			else:
				for i in 6:
					var a := i * TAU / 6.0
					_rock(Vector3(cos(a) * 0.095, 0.04 + 0.012 * (i % 2), sin(a) * 0.085),
						Vector3(0.19, 0.07, 0.11), color.darkened(i * 0.035), a)
		"glowcap":
			for i in 2:
				var x := -0.10 + i * 0.18
				var h := 0.17 + i * 0.065
				_cylinder(Vector3(x, h * 0.5, 0), 0.038, 0.027, h, LINEN)
				_rock(Vector3(x, h, 0), Vector3(0.23, 0.13, 0.21), color.darkened(0.22), 0.4)
				for spot in [Vector3(-0.035, 0.060, 0.03), Vector3(0.055, 0.05, -0.019)]:
					_rock(Vector3(x, h, 0) + spot, Vector3(0.041, 0.018, 0.034), LINEN)
		"cloudcotton":
			for i in 4:
				var a := i * TAU / 4.0
				var pos := Vector3(cos(a) * 0.087, 0.105 + 0.022 * (i % 3), sin(a) * 0.072)
				_rock(pos, Vector3(0.19, 0.19, 0.19), color.darkened(0.05 * i), a)
			_box(Vector3(0, 0.026, 0), Vector3(0.22, 0.053, 0.05), LEAF)
		"spring_water", "honey", "moon_dew", "dew_jar", "glowcap_salve", "glass_jar":
			_jar(id, color)
		"moon_potion", "sweet_elixir", "starlight_tonic", "faerie_cordial", "dew_tonic", "aether_foam", "astral_elixir", "moon_dye":
			_bottle(id, color)
		"plank":
			for i in 3:
				_box(Vector3(0, 0.032 + i * 0.054, 0), Vector3(0.21, 0.052, 0.42), color.darkened(i * 0.12), i * 0.13 - 0.13)
		"timber_frame":
			for x in [-0.145, 0.145]:
				_box(Vector3(x, 0.065, 0), Vector3(0.065, 0.12, 0.32), WOOD)
			for z in [-0.145, 0.145]:
				_box(Vector3(0, 0.065, z), Vector3(0.35, 0.12, 0.063), color)
			_box(Vector3(0, 0.075, 0), Vector3(0.065, 0.09, 0.36), CUT, PI / 4)
		"clay_brick":
			_box(Vector3(0, 0.060, 0), Vector3(0.22, 0.12, 0.39), color.darkened(0.14))
			_box(Vector3(0.04, 0.176, -0.02), Vector3(0.22, 0.11, 0.36), color, -0.31)
			for z in [-0.11, 0.0, 0.11]:
				_box(Vector3(0.04 + sin(-0.31) * z, 0.232, -0.02 + cos(-0.31) * z), Vector3(0.10, 0.006, 0.051), color.darkened(0.42), -0.31)
		"starmetal_ingot":
			_cylinder(Vector3(0, 0.080, 0), 0.235, 0.177, 0.16, color.darkened(0.13), 4, Vector3(0, PI / 4, 0), Vector3(0.78, 1, 1.25))
			_box(Vector3(0, 0.163, 0), Vector3(0.08, 0.01, 0.16), color, PI / 4)
		"moon_glass":
			for i in 2:
				_box(Vector3(0, 0.047 + i * 0.057, 0), Vector3(0.27, 0.054, 0.36), color.darkened(0.22 - 0.09 * i), i * 0.23)
				_box(Vector3(0, 0.076 + i * 0.057, 0), Vector3(0.23, 0.004, 0.32), color, i * 0.23)
		"glass_lens":
			_cylinder(Vector3(0, 0.06, 0), 0.181, 0.181, 0.12, INK, 14)
			_rock(Vector3(0, 0.115, 0), Vector3(0.32, 0.11, 0.32), color.darkened(0.15))
			_ring(Vector3(0, 0.119, 0), 0.164, 0.017, BRASS)
		"cloud_thread":
			_cylinder(Vector3(0, 0.119, 0), 0.112, 0.112, 0.19, color)
			for y in [0.027, 0.214]:
				_cylinder(Vector3(0, y, 0), 0.143, 0.143, 0.050, WOOD)
			for y in [0.077, 0.108, 0.139, 0.170]:
				_ring(Vector3(0, y, 0), 0.112, 0.013, color.darkened(0.09))
		"cloud_cloth", "moon_silk":
			for i in 3:
				_box(Vector3(0.018 * i, 0.037 + i * 0.044, 0), Vector3(0.28, 0.045, 0.34 - i * 0.022), color.darkened(0.18 - i * 0.06), 0.15 * i)
			_box(Vector3(0.025, 0.103, 0.005), Vector3(0.065, 0.20, 0.35), LINEN, 0.16)
		"glowing_lantern":
			_cylinder(Vector3(0, 0.157, 0), 0.118, 0.104, 0.22, color, 6)
			for y in [0.040, 0.267]:
				_cylinder(Vector3(0, y, 0), 0.143, 0.143, 0.075, INK, 6)
			for i in 6:
				var a := i * TAU / 6.0
				_box(Vector3(cos(a) * 0.112, 0.150, sin(a) * 0.112), Vector3(0.022, 0.213, 0.025), BRASS)
			_ring(Vector3(0, 0.33, 0), 0.041, 0.012, BRASS, Vector3(PI / 2, 0, 0))
		"wind_charm":
			_ring(Vector3(0, 0.179, 0), 0.129, 0.022, BRASS, Vector3(PI / 2, 0, 0))
			_crystal(Vector3(0, 0.09, 0), 0.062, 0.22, color, 0.30)
			for x in [-0.075, 0.075]:
				_crystal(Vector3(x, 0.008, 0), 0.038, 0.107, color.darkened(0.11), -x * 3.0)
		"aether_mote":
			_crystal(Vector3(0, 0.065, 0), 0.091, 0.27, color, 0.22)
			_ring(Vector3(0, 0.15, 0), 0.15, 0.018, color.darkened(0.28), Vector3(0.30, 0, 0.41))
			_crystal(Vector3(-0.14, 0.16, 0.09), 0.036, 0.11, LINEN, -0.4)
		"aether_dust":
			_rock(Vector3(0, 0.10, 0), Vector3(0.27, 0.21, 0.24), LINEN.darkened(0.1))
			_cylinder(Vector3(0, 0.195, 0), 0.097, 0.062, 0.073, color, 7)
			_ring(Vector3(0, 0.177, 0), 0.073, 0.014, WOOD)
		"moon_gate_key":
			_ring(Vector3(0, 0.28, 0), 0.095, 0.026, BRASS, Vector3(PI / 2, 0, 0))
			_crystal(Vector3(0, 0.23, 0), 0.053, 0.11, color, 0)
			_box(Vector3(0, 0.117, 0), Vector3(0.046, 0.20, 0.043), BRASS)
			_box(Vector3(0.057, 0.049, 0), Vector3(0.145, 0.04, 0.043), BRASS)
			_box(Vector3(0.111, 0.075, 0), Vector3(0.036, 0.052, 0.043), color)
		_:
			push_warning("No bespoke belt model for " + id)
			_box(Vector3(0, 0.115, 0), Vector3(0.28, 0.23, 0.29), color)


func _flower(color: Color) -> void:
	_cylinder(Vector3(0, 0.122, 0), 0.016, 0.016, 0.245, LEAF, 6, Vector3(0, 0, 0.15))
	for side in [-1.0, 1.0]:
		_rock(Vector3(side * 0.067, 0.102, 0), Vector3(0.146, 0.046, 0.084), LEAF, side * 0.30)
	for i in 5:
		var a := i * TAU / 5.0
		_rock(Vector3(cos(a) * 0.082, 0.261, sin(a) * 0.082), Vector3(0.146, 0.059, 0.103), color.darkened(i * 0.022), -a)
	_rock(Vector3(0, 0.286, 0), Vector3(0.09, 0.057, 0.09), BRASS)


func _jar(id: String, color: Color) -> void:
	var h := 0.21 if id == "glowcap_salve" else 0.286
	var body_color := color.darkened(0.22) if id != "glass_jar" else Color("739ea5")
	_cylinder(Vector3(0, h / 2, 0), 0.127, 0.11, h, body_color, 10)
	_cylinder(Vector3(0, 0.029, 0), 0.131, 0.111, 0.056, color.lightened(0.12), 10)
	_cylinder(Vector3(0, h, 0), 0.133, 0.132, 0.059, BRASS if id == "honey" else CORK, 10)
	_box(Vector3(0, h * 0.52, 0.12), Vector3(0.113, 0.093, 0.021), LINEN)
	_box(Vector3(0, h * 0.52, 0.134), Vector3(0.039, 0.047, 0.006), body_color, PI / 4)


func _bottle(id: String, color: Color) -> void:
	var slender := id in ["starlight_tonic", "dew_tonic", "astral_elixir"]
	var wide := 0.092 if slender else 0.128
	var shoulder := 0.28 if slender else 0.208
	var glass := color.darkened(0.26)
	_cylinder(Vector3(0, 0.04, 0), wide, wide * 0.74, 0.076, glass, 10)
	_cylinder(Vector3(0, shoulder * 0.5 + 0.02, 0), wide, wide, shoulder - 0.035, color.darkened(0.11), 10)
	_cylinder(Vector3(0, shoulder + 0.032, 0), wide * 0.39, wide, 0.071, color.lightened(0.13), 10)
	_cylinder(Vector3(0, shoulder + 0.095, 0), wide * 0.43, wide * 0.41, 0.052, glass, 10)
	_cylinder(Vector3(0, shoulder + 0.130, 0), wide * 0.49, wide * 0.45, 0.058, CORK, 10)
	_ring(Vector3(0, shoulder + 0.080, 0), wide * 0.46, 0.012, BRASS)
	_box(Vector3(0, shoulder * 0.59, wide * 0.95), Vector3(wide * 1.14, 0.096, 0.014), LINEN)
	_box(Vector3(0, shoulder * 0.59, wide * 1.02), Vector3(0.048, 0.035, 0.007), glass)


func _crystal(p: Vector3, r: float, h: float, color: Color, tilt: float) -> void:
	var rot := Vector3(0, 0.23, tilt)
	var axis := Basis.from_euler(rot) * Vector3.UP
	_cylinder(p + axis * h * 0.34, r, r * 0.83, h * 0.68, color, 6, rot)
	_cylinder(p + axis * h * 0.84, 0.0, r, h * 0.32, color.lightened(0.21), 6, rot)


func _rock(p: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 2
	mesh.radius = 0.5
	mesh.height = 1.0
	_append(mesh, p, size, Vector3(0, yaw, 0), color)


func _box(p: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_append(mesh, p, Vector3.ONE, Vector3(0, yaw, 0), color)


func _cylinder(p: Vector3, bottom: float, top: float, h: float, color: Color, sides := 8,
		rotation := Vector3.ZERO, scale := Vector3.ONE) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 0
	_append(mesh, p, scale, rotation, color)


func _ring(p: Vector3, r: float, tube: float, color: Color, rotation := Vector3.ZERO) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = r - tube
	mesh.outer_radius = r + tube
	mesh.rings = 12
	mesh.ring_segments = 5
	_append(mesh, p, Vector3.ONE, rotation, color)


func _append(mesh: PrimitiveMesh, p: Vector3, scale: Vector3, rotation: Vector3, color: Color) -> void:
	var data := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var basis := Basis.from_euler(rotation).scaled_local(scale)
	# Flat face normals keep tiny objects readable without extra surfaces or texture maps.
	for i in range(0, indices.size(), 3):
		var a := basis * vertices[indices[i]]
		var b := basis * vertices[indices[i + 1]]
		var c := basis * vertices[indices[i + 2]]
		var normal := (c - a).cross(b - a).normalized()
		if normal.is_zero_approx():
			continue
		_surface.set_normal(normal)
		_surface.set_color(color)
		_surface.add_vertex(a + p)
		_surface.add_vertex(b + p)
		_surface.add_vertex(c + p)
