class_name Mist
extends MultiMeshInstance3D
## Banks of cloud that give the high country depth: mist in Frostpeak's valleys and round its
## ledges, and a skirt of cloud under each sky island. One draw call; DayNight tints it.

const SHADER := preload("res://scripts/world/mist.gdshader")
## Frostpeak's bands: [height, puffs, strength].
const BANDS := [[24.0, 34, 0.5], [52.0, 56, 0.62], [84.0, 34, 0.55]]

static var tint: ShaderMaterial


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var puffs: Array = []
	for band: Array in BANDS:
		var placed := 0
		for i in 6000:
			if placed >= band[1]:
				break
			var at := Vector3(rng.randf_range(-190, 170), band[0] + rng.randf_range(-7, 7), rng.randf_range(-415, -192))
			var ground := Island.height(at.x, at.z)
			if ground > at.y + 2.0 or ground < at.y - 42.0:
				continue
			placed += 1
			var width := rng.randf_range(38, 72)
			puffs.append([at, Vector2(width, width * rng.randf_range(0.3, 0.42)), band[2] * rng.randf_range(0.75, 1.1)])
	for id: String in SkyIslands.LIST:
		var isle: Dictionary = SkyIslands.LIST[id]
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf()
			var r: float = isle.radius * rng.randf_range(0.8, 1.3)
			var at := Vector3(isle.center.x + cos(a) * r, isle.y - rng.randf_range(12, 20), isle.center.y + sin(a) * r)
			var width := rng.randf_range(26, 44)
			puffs.append([at, Vector2(width, width * 0.38), 0.6])
	tint = ShaderMaterial.new()
	tint.shader = SHADER
	var quad := QuadMesh.new()
	quad.material = tint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = puffs.size()
	for i in puffs.size():
		var size: Vector2 = puffs[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0)), puffs[i][0]))
		mm.set_instance_custom_data(i, Color(rng.randf(), puffs[i][2], 0, 0))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-512, -20, -512), Vector3(1024, 260, 1024))
