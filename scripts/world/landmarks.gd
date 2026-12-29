class_name Landmarks
extends Node3D
## Big set pieces that mark each biome from afar: the smoking Ember Crater, the Elder Tree, the
## Azure Coast lighthouse, the bamboo shrine gate and the old sanctum ruins in Mossveil; Frostpeak's
## sights are their own node.

const CRATER := Vector2(-255, -265)


static var elder: ElderTree
var _plume: StandardMaterial3D


func _ready() -> void:
	_smoke(Vector3(CRATER.x, Island.height(CRATER.x, CRATER.y) + 4.0, CRATER.y))
	elder = ElderTree.new()
	elder.position = _at(Island.PEAK_SITES.elder[0] + Vector2(7, 0))
	add_child(elder)
	var light := Lighthouse.new()
	light.position = _at(Island.PEAK_SITES.beacon[0] + Vector2(-6, 0))
	add_child(light)
	var gate := ShrineGate.new()
	gate.position = _at(Island.PEAK_SITES.bamboo[0])
	gate.rotation.y = 0.7
	add_child(gate)
	add_child(Sanctum.new())
	add_child(Frostpeak.new())


func _process(_delta: float) -> void:
	_plume.albedo_color = Color(1, 1, 1, 0.45).lerp(Color(0.40, 0.41, 0.55, 0.42), TownWonders.night())


func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, Island.height(p.x, p.y), p.y)


## Slow, puffy plumes that drift and fade high above the crater; visible from most of the island.
func _smoke(p: Vector3) -> void:
	var parts := GPUParticles3D.new()
	parts.amount = 140
	parts.lifetime = 14.0
	parts.preprocess = 14.0
	parts.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 160, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 9.0
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(1.2, 0.4, 0.6)
	pm.damping_min = 0.2
	pm.damping_max = 0.4
	pm.scale_min = 2.0
	pm.scale_max = 3.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 2.4))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	pm.scale_curve = grow_tex
	var fade := Gradient.new()
	fade.set_color(0, Color(0.42, 0.36, 0.36, 0.0))
	fade.add_point(0.15, Color(0.36, 0.31, 0.32, 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(0.7, 0.68, 0.72, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	parts.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(18, 18)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.add_point(0.45, Color(1, 1, 1, 0.55))
	soft.set_color(soft.get_point_count() - 1, Color(1, 1, 1, 0))
	var blob := GradientTexture2D.new()
	blob.gradient = soft
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	blob.width = 64
	blob.height = 64
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = blob
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.45)
	puff.material = mat
	_plume = mat
	parts.draw_pass_1 = puff
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = p
	add_child(parts)
