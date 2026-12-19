class_name Palette
## Shared cute-style materials and quick placeholder meshes.
## Later: swap toon() for a real cel/toon shader and keep every call site unchanged.

static var _cache: Dictionary = {}


static func toon(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), alpha]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.roughness = 0.9
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = mat
	return mat


static func box(size: Vector3, color: Color, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = toon(color)
	mi.mesh = bm
	mi.position = offset
	return mi
