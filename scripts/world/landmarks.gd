class_name Landmarks
extends Node3D
## Big set pieces that mark each biome from afar: the smoking Ember Crater, the Elder Tree, the
## Azure Coast lighthouse, the bamboo shrine gate and the old sanctum ruins in Mossveil; Frostpeak's
## sights are their own node.

const CRATER := Vector2(-255, -265)


static var lighthouse_at := Vector3.ZERO
var _beam: Node3D
var _beam_light: SpotLight3D


func _ready() -> void:
	_smoke(Vector3(CRATER.x, Island.height(CRATER.x, CRATER.y) + 4.0, CRATER.y))
	_elder_tree(_at(Vector2(305, -50)))
	lighthouse_at = _shore(Vector2(-270, 205), Vector2(-1, 0.6))
	_lighthouse(lighthouse_at)
	_shrine_gate(_at(Vector2(235, 245)), 0.7)
	_ruins(_at(Vector2(270, -255)))
	add_child(Frostpeak.new())


func _process(_delta: float) -> void:
	if _beam == null:
		return
	var hour: float = Town.hour()
	var night := hour < 6.5 or hour > 18.5
	_beam.visible = night
	_beam_light.visible = night
	_beam.rotation.y = Time.get_ticks_msec() * 0.0006


func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, Island.height(p.x, p.y), p.y)


## Walks from a biome's centre toward the sea and stops on the last dry ground above the waves.
func _shore(from: Vector2, toward: Vector2) -> Vector3:
	var p := from
	var last := _at(from)
	for i in 200:
		p += toward.normalized() * 2.0
		var y := Island.height(p.x, p.y)
		if y < Island.SEA_LEVEL + 2.5:
			break
		last = Vector3(p.x, y, p.y)
	return last


func _part(mi: MeshInstance3D, solid := true) -> MeshInstance3D:
	add_child(mi)
	if solid:
		mi.create_convex_collision()
	return mi


func _ball(radius: float, color: Color, p: Vector3, squash := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 7
	mi.mesh = sm
	mi.material_override = Palette.toon(color)
	mi.position = p
	mi.scale = squash
	add_child(mi)
	return mi


## A tree you can see from town: a fat buttressed trunk, five limbs and a cloud of canopy.
func _elder_tree(p: Vector3) -> void:
	var bark := Color("6b4a3a")
	var trunk := _part(Palette.cyl(3.2, 5.5, 34.0, bark, p + Vector3(0, 15.0, 0)))
	trunk.rotation.y = 0.4
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var root := _part(Palette.cyl(0.6, 1.6, 9.0, bark.darkened(0.1), p + Vector3(cos(a) * 5.0, 1.5, sin(a) * 5.0)), false)
		root.rotation = Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9)
	for i in 5:
		var a := i * TAU / 5.0
		var limb := _part(Palette.cyl(0.8, 1.6, 16.0, bark, p + Vector3(cos(a) * 6.0, 33.0, sin(a) * 6.0)), false)
		limb.rotation = Vector3(sin(a) * 0.95, 0, -cos(a) * 0.95)
	var greens := [Color("3f7a3a"), Color("4f8f42"), Color("5f9e48"), Color("467f3c")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 16:
		var a := rng.randf() * TAU
		var d := rng.randf_range(2.0, 16.0)
		_ball(rng.randf_range(7.0, 11.0), greens[i % 4], p + Vector3(cos(a) * d, rng.randf_range(36.0, 48.0), sin(a) * d), Vector3(1, 0.7, 1))
	for i in 24:
		var a := rng.randf() * TAU
		_ball(0.35, Color("ffe08a"), p + Vector3(cos(a) * rng.randf_range(8, 18), rng.randf_range(28, 40), sin(a) * rng.randf_range(8, 18))).material_override = Palette.toon(Color("ffe08a"), 1.0, true)


## Red-and-white striped tower with a gallery, a glowing lamp room and a sweeping beam at night.
func _lighthouse(p: Vector3) -> void:
	var stripes := [Color("f4f0ea"), Color("c8504a")]
	_part(Palette.cyl(4.2, 4.8, 2.0, Color("9a96a8"), p + Vector3(0, 1.0, 0)))
	for i in 6:
		var r0 := 3.4 - i * 0.28
		_part(Palette.cyl(r0 - 0.28, r0, 3.0, stripes[i % 2], p + Vector3(0, 3.5 + i * 3.0, 0)))
	var deck := p + Vector3(0, 20.0, 0)
	_part(Palette.cyl(2.6, 2.6, 0.4, Color("4a3b5c"), deck))
	_part(Palette.cyl(1.4, 1.4, 2.6, Color("fff2c1"), deck + Vector3(0, 1.5, 0), true), false)
	_part(Palette.cyl(0.0, 1.9, 1.6, Color("c8504a"), deck + Vector3(0, 3.6, 0)), false)
	_beam = Node3D.new()
	_beam.position = deck + Vector3(0, 1.6, 0)
	add_child(_beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.5
	cone.bottom_radius = 7.0
	cone.height = 70.0
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var ray := MeshInstance3D.new()
	ray.mesh = cone
	ray.position = Vector3(35, 0, 0)
	ray.rotation.z = PI / 2.0
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
varying float along;
void vertex() { along = 0.5 - VERTEX.y / 70.0; }
void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = vec3(1.0, 0.93, 0.72) * 0.45 * rim * pow(1.0 - along, 2.0);
}
"""
	ray.material_override = glow
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.add_child(ray)
	_beam_light = SpotLight3D.new()
	_beam_light.light_color = Color("fff2c1")
	_beam_light.light_energy = 6.0
	_beam_light.spot_range = 120.0
	_beam_light.spot_angle = 8.0
	_beam_light.rotation.y = -PI / 2.0
	_beam.add_child(_beam_light)


## A vermilion shrine gate standing among the bamboo.
func _shrine_gate(p: Vector3, yaw: float) -> void:
	var gate := Node3D.new()
	gate.position = p
	gate.rotation.y = yaw
	add_child(gate)
	var red := Color("d0483c")
	for x in [-3.2, 3.2]:
		var post := Palette.cyl(0.45, 0.55, 8.0, red, Vector3(x, 4.0, 0))
		gate.add_child(post)
		post.create_convex_collision()
		gate.add_child(Palette.cyl(0.7, 0.7, 0.6, Color("2e2a33"), Vector3(x, 0.3, 0)))
	gate.add_child(Palette.box(Vector3(9.6, 0.6, 1.0), Color("2e2a33"), Vector3(0, 8.3, 0)))
	gate.add_child(Palette.box(Vector3(8.8, 0.5, 0.8), red, Vector3(0, 7.6, 0)))
	gate.add_child(Palette.box(Vector3(7.6, 0.45, 0.6), red, Vector3(0, 6.2, 0)))
	gate.add_child(Palette.box(Vector3(0.5, 1.4, 0.5), red, Vector3(0, 6.9, 0)))
	for x in [-1.6, 1.6]:
		gate.add_child(Palette.cyl(0.25, 0.3, 0.6, Color("fff2c1"), Vector3(x, 5.5, 0.4), true))


## A broken ring of pale columns around a fallen arch.
func _ruins(p: Vector3) -> void:
	var stone := Color("d9cfa8")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 10:
		var a := i * TAU / 10.0
		var q := Vector2(p.x, p.z) + Vector2.from_angle(a) * 14.0
		var base := _at(q)
		var h := rng.randf_range(2.5, 8.0) if i % 3 == 2 or i == 9 else 10.0
		_part(Palette.cyl(0.9, 1.0, h, stone.darkened(rng.randf() * 0.12), base + Vector3(0, h * 0.5 - 0.3, 0)))
		_part(Palette.box(Vector3(2.4, 0.5, 2.4), stone.darkened(0.15), base + Vector3(0, 0.2, 0)), false)
		if i % 3 == 0 and i < 9:
			var next := _at(Vector2(p.x, p.z) + Vector2.from_angle(a + TAU / 10.0) * 14.0)
			var lintel := _part(Palette.box(Vector3(9.4, 0.9, 1.6), stone, (base + next) * 0.5 + Vector3(0, 10.2, 0)), false)
			lintel.rotation.y = -atan2(next.z - base.z, next.x - base.x)
	for i in 5:
		var drum := _part(Palette.cyl(0.9, 1.0, 1.6, stone.darkened(0.08), p + Vector3(rng.randf_range(-8, 8), 0.6, rng.randf_range(-8, 8))))
		drum.rotation = Vector3(PI / 2.0, rng.randf() * TAU, 0)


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
	parts.draw_pass_1 = puff
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = p
	add_child(parts)
