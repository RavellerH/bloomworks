class_name Palette
## Shared cute-style materials and quick placeholder meshes.
## Later: swap toon() for a real cel/toon shader and keep every call site unchanged.

static var _cache: Dictionary = {}


static func toon(color: Color, alpha: float = 1.0, glow: bool = false) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), alpha, glow]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.roughness = 0.9
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.6
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = mat
	return mat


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
	cm.radial_segments = 16
	cm.material = toon(color, 1.0, glow)
	mi.mesh = cm
	mi.position = offset
	return mi
