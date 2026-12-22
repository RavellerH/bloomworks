class_name Palette
## Shared cute-style materials and quick placeholder meshes.
## Later: swap toon() for a real cel/toon shader and keep every call site unchanged.

static var _vertex_paint: StandardMaterial3D
static var _cache: Dictionary = {}
static var _breathed := 0


## Called now and then while the world is being built, so Windows sees the game is still alive.
static func breathe() -> void:
	if Time.get_ticks_msec() - _breathed > 250:
		_breathed = Time.get_ticks_msec()
		DisplayServer.process_events()


static func toon(color: Color, alpha: float = 1.0, glow: bool = false) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), alpha, glow]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.roughness = 0.82
	mat.metallic_specular = 0.3
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.6
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = mat
	return mat


## Whether a material is just a flat matte colour, as toon() makes them.
static func is_plain(mat: Material) -> bool:
	return mat is StandardMaterial3D and mat.albedo_texture == null and mat.normal_texture == null and not mat.emission_enabled \
		and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.vertex_color_use_as_albedo \
		and is_equal_approx(mat.roughness, 0.82) and is_equal_approx(mat.metallic_specular, 0.3) and mat.metallic == 0.0 \
		and mat.cull_mode == BaseMaterial3D.CULL_BACK and mat.next_pass == null and not mat.rim_enabled


## A copy of a mesh built in code with the automatic levels of detail imported models get; the
## engine only steps down where the difference is under a pixel.
static func with_lods(mesh: ArrayMesh) -> ArrayMesh:
	breathe()
	var maker := ImporterMesh.new()
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.create_from(mesh, s)
		st.index()
		maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, mesh.surface_get_material(s))
	maker.generate_lods(25.0, 60.0, [])
	return maker.get_mesh()


## Joins flat-coloured parts [[surface arrays, colour]] into one surface that carries the colours
## in its vertices: the same picture for a single draw call.
static func add_plain_surface(mesh: ArrayMesh, parts: Array) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for part: Array in parts:
		var from := vertices.size()
		var v: PackedVector3Array = part[0][Mesh.ARRAY_VERTEX]
		vertices.append_array(v)
		normals.append_array(part[0][Mesh.ARRAY_NORMAL])
		var tint := PackedColorArray()
		tint.resize(v.size())
		tint.fill(part[1])
		colors.append_array(tint)
		if part[0][Mesh.ARRAY_INDEX] == null:
			for i in v.size():
				indices.append(from + i)
		else:
			for i: int in part[0][Mesh.ARRAY_INDEX]:
				indices.append(from + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, vertex_paint())


static func vertex_paint() -> StandardMaterial3D:
	if _vertex_paint == null:
		_vertex_paint = StandardMaterial3D.new()
		_vertex_paint.vertex_color_use_as_albedo = true
		_vertex_paint.vertex_color_is_srgb = true
		_vertex_paint.roughness = 0.82
		_vertex_paint.metallic_specular = 0.3
	return _vertex_paint


static func box(size: Vector3, color: Color, offset: Vector3 = Vector3.ZERO, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = toon(color, 1.0, glow)
	mi.mesh = bm
	mi.position = offset
	return mi


static func cyl(top: float, bottom: float, height: float, color: Color, offset: Vector3 = Vector3.ZERO, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = height
	cm.radial_segments = 16 if maxf(top, bottom) > 0.07 else 8
	cm.rings = 0
	cm.material = toon(color, 1.0, glow)
	mi.mesh = cm
	mi.position = offset
	return mi
