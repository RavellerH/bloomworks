class_name Palette
## Shared cute-style materials and quick placeholder meshes.
## Later: swap toon() for a real cel/toon shader and keep every call site unchanged.

static var _vertex_paint: StandardMaterial3D
static var _craft: ShaderMaterial
static var _cache: Dictionary = {}
static var _shapes := {}   # blocks and turned things made in code
static var _breathed := 0
static var watched := Callable()     # told at every breath, while the loading screen is up


## Called now and then while the world is being built, so Windows sees the game is still alive.
static func breathe() -> void:
	if watched.is_valid():
		watched.call()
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


## The same, and from a street away the edges taken off blocks are left out, which nobody sees from there: they are
## three quarters of what there is to draw of one.
static func with_plain_edges(mesh: ArrayMesh) -> ArrayMesh:
	const FAR := 0.026
	var smooth := with_lods(mesh)
	var maker := ImporterMesh.from_mesh(smooth)
	var out := ArrayMesh.new()
	for s in maker.get_surface_count():
		breathe()
		var arrays := maker.get_surface_arrays(s)
		var lods := {}
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var faces := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var a := ix[i]
			var b := ix[i + 1]
			var c := ix[i + 2]
			if minf(n[a].dot(n[b]), minf(n[b].dot(n[c]), n[a].dot(n[c]))) < 0.2:       # from one side of a block to the next
				var ab := v[b] - v[a]
				var ac := v[c] - v[a]
				var bc := v[c] - v[b]
				if ab.cross(ac).length() < 0.05 * maxf(ab.length(), maxf(ac.length(), bc.length())):
					continue
			faces.append(a)
			faces.append(b)
			faces.append(c)
		var fewer := faces.size() < ix.size() * 0.8 and not faces.is_empty()
		for k in maker.get_surface_lod_count(s):
			var size := maker.get_surface_lod_size(s, k)
			var those := maker.get_surface_lod_indices(s, k)
			if not fewer or size < FAR or those.size() < faces.size():
				lods[size] = those
		if fewer:
			lods[FAR] = faces
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		out.surface_set_material(s, maker.get_surface_material(s))
	return out


## Draws what stands still right under `root` together, by material and by squares of ground `wide` across; what's
## solid about it stays where it was.
static func gather(root: Node3D, skip: Array = [], wide := 40.0) -> void:
	var groups := {}
	for mi: Node in root.get_children():
		if not mi is MeshInstance3D or mi.mesh == null or mi.get_script() != null or mi in skip or not mi.visible or mi.visibility_range_end > 0.0:
			continue
		for s: int in mi.mesh.get_surface_count():
			var key := [Vector3i((mi.position / wide).floor()), mi.get_active_material(s), mi.cast_shadow]
			groups.get_or_add(key, []).append([mi.mesh, s, mi.transform])
		mi.mesh = null
	for key: Array in groups:
		var st := SurfaceTool.new()
		for one: Array in groups[key]:
			st.append_from(one[0], one[1], one[2])
		var all := MeshInstance3D.new()
		all.mesh = with_plain_edges(st.commit())
		all.material_override = key[1]
		all.cast_shadow = key[2]
		root.add_child(all)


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


## Joins parts made in tools/blender/craft.py [[surface arrays, colour, glows]] into one surface: each
## spot's colour with its shade and wear worked in, and in the alpha what it's made of.
static func add_craft_surface(mesh: ArrayMesh, parts: Array) -> void:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for part: Array in parts:
		var from := vertices.size()
		var v: PackedVector3Array = part[0][Mesh.ARRAY_VERTEX]
		vertices.append_array(v)
		normals.append_array(part[0][Mesh.ARRAY_NORMAL])
		uvs.append_array(part[0][Mesh.ARRAY_TEX_UV])
		var tint: Color = part[1]
		for c: Color in part[0][Mesh.ARRAY_COLOR]:
			var lit := (0.52 + 0.48 * c.r) if not part[2] else 1.0
			var worn := clampf((c.b - 0.5) * 2.0, -1.0, 1.0)
			var at := tint.lerp(Color(1.0, 0.97, 0.9), worn * 0.22) if worn > 0.0 else tint.darkened(-worn * 0.28)
			colors.append(Color(at.r * lit, at.g * lit, at.b * lit, c.g if not part[2] else 7.0 / 15.0))
		for i: int in part[0][Mesh.ARRAY_INDEX]:
			indices.append(from + i)
	out[Mesh.ARRAY_VERTEX] = vertices
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(mesh.get_surface_count() - 1, craft())


## The paint for a model that carries its colours: with grain, if it was made with any.
static func paint_of(mesh: Mesh) -> Material:
	return craft() if mesh and mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV else vertex_paint()


## Wood, metal, stone, cloth and glaze in one material: what is what stands in the vertex colours.
static func craft() -> ShaderMaterial:
	if _craft == null:
		_craft = ShaderMaterial.new()
		_craft.shader = load("res://scripts/core/craft.gdshader")
		_craft.set_shader_parameter("grain", load("res://assets/textures/craft.png"))
	return _craft


static func vertex_paint() -> StandardMaterial3D:
	if _vertex_paint == null:
		_vertex_paint = StandardMaterial3D.new()
		_vertex_paint.vertex_color_use_as_albedo = true
		_vertex_paint.vertex_color_is_srgb = true
		_vertex_paint.roughness = 0.82
		_vertex_paint.metallic_specular = 0.3
	return _vertex_paint


## What a colour stands for in a thing built in code: 1 wood, 2 metal, 3 stone, 4 cloth, 6 leaf, 0 anything else
## (the kinds of craft.gdshader).
static func kind_of(c: Color) -> int:
	if c.h > 0.09 and c.h < 0.15 and c.s > 0.55 and c.v > 0.8:
		return 2
	if c.h > 0.03 and c.h < 0.16 and c.s < 0.42 and c.s > 0.12 and c.v > 0.72 and c.v < 0.95:   # sandstone
		return 3
	if c.h > 0.015 and c.h < 0.13 and c.s > 0.26 and c.v < 0.88 and not (c.s > 0.6 and c.v > 0.72):
		return 1
	if c.v < 0.42 and c.s < 0.45:
		return 2 if c.h > 0.55 and c.h < 0.76 else 3
	if c.s < 0.24 and c.v < 0.87:
		return 3
	if c.h > 0.68 and c.h < 0.97 and c.s > 0.25:
		return 4
	if c.h > 0.2 and c.h < 0.42 and c.s > 0.25 and c.v < 0.8:
		return 6
	return 0


## A block with its edges taken off, and the grain along it.
static func box(size: Vector3, color: Color, offset: Vector3 = Vector3.ZERO, glow := false) -> MeshInstance3D:
	if glow or size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return plain_box(size, color, offset, glow)
	var mi := MeshInstance3D.new()
	mi.mesh = box_shape(size, color, offset)
	mi.position = offset
	return mi


## The mesh alone, for what is going to be joined. (`box(...).mesh` leaves a node behind that nobody frees, and those
## crash the game as it closes.)
static func box_shape(size: Vector3, color: Color, offset := Vector3.ZERO) -> Mesh:
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return only_mesh(plain_box(size, color, offset))
	var key := [size, color, posmod(hash(offset), 3)]
	if not _shapes.has(key):
		_shapes[key] = _block(size, color, key[2] * 0.37)
	return _shapes[key]


static func only_mesh(mi: MeshInstance3D) -> Mesh:
	var mesh := mi.mesh
	mi.free()
	return mesh


static func cyl(top: float, bottom: float, height: float, color: Color, offset: Vector3 = Vector3.ZERO, glow := false, sides := 0) -> MeshInstance3D:
	if glow or height <= 0.0:
		var it := plain_cyl(top, bottom, height, color, offset, glow)
		if sides > 0:
			(it.mesh as CylinderMesh).radial_segments = sides
		return it
	var mi := MeshInstance3D.new()
	mi.mesh = cyl_shape(top, bottom, height, color, offset, sides)
	mi.position = offset
	return mi


static func cyl_shape(top: float, bottom: float, height: float, color: Color, offset := Vector3.ZERO, sides := 0) -> Mesh:
	if height <= 0.0:
		return only_mesh(plain_cyl(top, bottom, height, color, offset))
	var wide := maxf(top, bottom)
	var n := sides if sides > 0 else (8 if wide < 0.07 else (16 if wide < 0.35 else 28))
	var key := [top, bottom, height, color, n, posmod(hash(offset), 3)]
	if not _shapes.has(key):
		_shapes[key] = _turned(top, bottom, height, color, n, sides > 0 and sides < 9, key[5] * 0.37)
	return _shapes[key]


static func _facet(st: SurfaceTool, points: Array, normals: Array, uvs: Array, color: Color) -> void:
	var out: Vector3 = normals[0] + normals[1] + normals[2]
	for k in range(1, points.size() - 1):
		var three := [0, k, k + 1]
		if (points[k] - points[0]).cross(points[k + 1] - points[0]).dot(out) > 0.0:   # seen clockwise from outside
			three = [0, k + 1, k]
		for i: int in three:
			st.set_normal(normals[i])
			st.set_uv(uvs[i])
			st.set_color(color)
			st.add_vertex(points[i])


static func _tone(color: Color, kind: int, worn := false) -> Color:
	var c := color.lerp(Color(1.0, 0.97, 0.9), 0.16) if worn else color
	c.a = kind / 15.0
	return c


static func _block(size: Vector3, color: Color, shift: float) -> ArrayMesh:
	var kind := kind_of(color)
	var least := minf(size.x, minf(size.y, size.z))
	var cut := minf(0.02 if size.length() < 3.0 else 0.035, least * 0.2)
	var h := size * 0.5
	var along := size.max_axis_index()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(axis: int, s: Vector3) -> Vector3:   # this face's own point near that corner
		var p := s * (h - Vector3.ONE * cut)
		p[axis] = s[axis] * h[axis]
		return p
	var lie := func(axis: int, p: Vector3) -> Vector2:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		if u == along:
			u = v
			v = along
		return Vector2(p[u] + shift, p[v] + shift * 1.7)
	var whole := _tone(color, kind)
	var worn := _tone(color, kind, kind in [1, 2, 3])
	for axis in 3:
		var b := (axis + 1) % 3
		var c := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var points := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3.ZERO
				s[axis] = side
				s[b] = q.x
				s[c] = q.y
				points.append(corner.call(axis, s))
			_facet(st, points, [n, n, n, n], points.map(func(p: Vector3) -> Vector2: return lie.call(axis, p)), whole)
			for other: float in [-1.0, 1.0]:   # the edge between this face and the next axis's
				var m := Vector3.ZERO
				m[b] = other
				var strip := []
				for end: float in [-1.0, 1.0]:
					var s := Vector3.ZERO
					s[axis] = side
					s[b] = other
					s[c] = end
					strip.append(corner.call(axis, s))
					strip.append(corner.call(b, s))
				var ring := [strip[0], strip[1], strip[3], strip[2]]
				_facet(st, ring, [n, m, m, n], ring.map(func(p: Vector3) -> Vector2: return lie.call(axis, p)), worn)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				var three := [corner.call(0, s), corner.call(1, s), corner.call(2, s)]
				_facet(st, three, [Vector3(x, 0, 0), Vector3(0, y, 0), Vector3(0, 0, z)], three.map(func(p: Vector3) -> Vector2: return lie.call(0, p)), worn)
	st.index()
	st.set_material(craft())
	return st.commit()


static func _turned(top: float, bottom: float, height: float, color: Color, n: int, flat: bool, shift: float) -> ArrayMesh:
	var kind := kind_of(color)
	var cut := minf(0.02, minf(height * 0.2, maxf(top, bottom) * 0.2))
	var whole := _tone(color, kind)
	var worn := _tone(color, kind, kind in [1, 2, 3])
	var lean := (bottom - top) / height
	var rows := []   # radius, height
	for r: Array in [[maxf(bottom - cut, 0.0), 0.0], [maxf(bottom - lean * cut, 0.0), cut], [maxf(top + lean * cut, 0.0) if top > 0.0 else 0.0, height - cut if top > 0.0 else height], [maxf(top - cut, 0.0), height]]:
		rows.append(Vector2(r[0], r[1] - height * 0.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(row: Vector2, a: float) -> Vector3: return Vector3(sin(a) * row.x, row.y, cos(a) * row.x)
	var girth := maxf(top, bottom)
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var na := Vector3(sin(a), lean, cos(a)).normalized()
		var nb := Vector3(sin(b), lean, cos(b)).normalized()
		if flat:
			na = (na + nb).normalized()
			nb = na
		var ups := [[Vector3.DOWN, Vector3.DOWN], [na, nb], [na, nb], [Vector3.UP, Vector3.UP]]
		for i in 3:
			if (i == 0 and bottom <= 0.0) or (i == 2 and top <= 0.0):
				continue
			var ring := [at.call(rows[i], a), at.call(rows[i], b), at.call(rows[i + 1], b), at.call(rows[i + 1], a)]
			var uvs := [Vector2(a * girth + shift, rows[i].y), Vector2(b * girth + shift, rows[i].y), Vector2(b * girth + shift, rows[i + 1].y), Vector2(a * girth + shift, rows[i + 1].y)]
			_facet(st, ring, [ups[i][0], ups[i][1], ups[i + 1][1], ups[i + 1][0]], uvs, whole if i == 1 else worn)
		for cap: int in [0, 3]:
			if rows[cap].x <= 0.0:
				continue
			var up: Vector3 = ups[cap][0]
			var three := [Vector3(0, rows[cap].y, 0), at.call(rows[cap], a), at.call(rows[cap], b)]
			_facet(st, three, [up, up, up], three.map(func(p: Vector3) -> Vector2: return Vector2(p.x + shift, p.z)), whole)
	st.index()
	st.set_material(craft())
	return st.commit()


static func plain_box(size: Vector3, color: Color, offset: Vector3 = Vector3.ZERO, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = toon(color, 1.0, glow)
	mi.mesh = bm
	mi.position = offset
	return mi


static func plain_cyl(top: float, bottom: float, height: float, color: Color, offset: Vector3 = Vector3.ZERO, glow := false) -> MeshInstance3D:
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
