class_name Wake
extends Node3D
## What water does about the witch: rings that spread from her while she wades or swims, a splash when
## she comes down in it, and drops that run off her for a while once she is out.

const TINT := Color("eafaff")
const DRIPS := 4.0     # seconds she drips for

var _rings: GPUParticles3D
var _drips: GPUParticles3D
var _bubbles: GPUParticles3D
var _wet := 0.0


func _ready() -> void:
	top_level = true
	_rings = GPUParticles3D.new()
	_rings.amount = 14
	_rings.lifetime = 1.9
	_rings.emitting = false
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 4, 28))
	var spread := ParticleProcessMaterial.new()
	spread.gravity = Vector3.ZERO
	spread.scale_curve = _curve([0.16, 0.62, 1.0])
	spread.color_ramp = _fading([0.0, 0.42, 0.18, 0.0])
	_rings.process_material = spread
	var flat := QuadMesh.new()
	flat.size = Vector2(3.4, 3.4)
	flat.orientation = PlaneMesh.FACE_Y
	flat.material = _finish(_ring_picture())
	_rings.draw_pass_1 = flat
	add_child(_rings)
	_drips = _drops(16, 0.45, false)
	var fall := _drips.process_material as ParticleProcessMaterial
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(0.2, 0.35, 0.2)
	fall.initial_velocity_max = 0.1
	fall.initial_velocity_min = 0.0
	add_child(_drips)
	_bubbles = _drops(12, 2.4, false)
	var rise := _bubbles.process_material as ParticleProcessMaterial
	rise.gravity = Vector3(0, 0.9, 0)
	rise.initial_velocity_min = 0.15
	rise.initial_velocity_max = 0.5
	rise.spread = 60.0
	rise.scale_min = 0.6
	rise.scale_max = 1.7
	rise.color_ramp = _fading([0.0, 0.42, 0.34, 0.0])
	add_child(_bubbles)


## Called every step: where her middle is, how fast she goes, and whether she is swimming or wading.
func follow(at: Vector3, speed: float, swimming: bool, diving: bool, wading: bool, delta: float) -> void:
	_rings.global_position = Vector3(at.x, Island.SEA_LEVEL + 0.03, at.z)
	var night := 1.0 - smoothstep(-0.1, 0.2, sin((Town.hour() - 6.0) / 24.0 * TAU))   # by night the sea lights up where she stirs it
	(_rings.draw_pass_1 as QuadMesh).material.albedo_color = TINT.lerp(Color("58f0dc"), night)
	_rings.emitting = (swimming and not diving) or (wading and speed > 0.6)
	_rings.amount_ratio = clampf(0.3 + speed * 0.16, 0.3, 1.0)
	_wet = DRIPS if swimming else maxf(_wet - delta, 0.0)
	_drips.global_position = at + Vector3(0, 0.75, 0)
	_drips.emitting = _wet > 0.0 and not swimming
	_drips.amount_ratio = _wet / DRIPS


## Bubbles from her nose, a few at a time, while she is under.
func breathe(at: Vector3, diving: bool) -> void:
	_bubbles.global_position = at
	_bubbles.emitting = diving and at.y < Island.SEA_LEVEL - 0.4
	_bubbles.lifetime = 2.4
	_bubbles.amount_ratio = 0.25 + 0.75 * maxf(sin(Time.get_ticks_msec() * 0.0016), 0.0)


## Water thrown up at a spot; `size` 0..1.
func splash(at: Vector3, size: float) -> void:
	var quick := lerpf(1.7, 5.0, size)
	var p := _drops(int(lerpf(9.0, 70.0, size)), quick * 0.2, true)   # gone as they come down again
	var up := p.process_material as ParticleProcessMaterial
	up.direction = Vector3.UP
	up.spread = 38.0
	up.initial_velocity_min = quick * 0.8
	up.initial_velocity_max = quick
	up.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	up.emission_ring_axis = Vector3.UP
	up.emission_ring_height = 0.05
	up.emission_ring_radius = lerpf(0.12, 0.45, size)
	up.emission_ring_inner_radius = 0.05
	add_child(p)
	p.global_position = Vector3(at.x, Island.SEA_LEVEL + 0.04, at.z)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _drops(count: int, life: float, once: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.95 if once else 0.0
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3(0, -9.0, 0)
	m.scale_min = 0.5
	m.scale_max = 1.3
	m.color_ramp = _fading([0.95, 0.9, 0.7, 0.0])
	p.process_material = m
	var drop := SphereMesh.new()
	drop.radius = 0.016
	drop.height = 0.042
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = _finish(null)
	p.draw_pass_1 = drop
	return p


static func _finish(picture: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = TINT
	m.albedo_texture = picture
	m.render_priority = 1     # over the water, which is see-through as well
	return m


static func _ring_picture() -> Texture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.74, 0.86, 0.90, 0.97])
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	return t


static func _curve(values: Array) -> CurveTexture:
	var c := Curve.new()
	for i in values.size():
		c.add_point(Vector2(i / float(values.size() - 1), values[i]))
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _fading(alphas: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(range(alphas.size()).map(func(i: int) -> float: return i / float(alphas.size() - 1)))
	g.colors = PackedColorArray(alphas.map(func(a: float) -> Color: return Color(1, 1, 1, a)))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t
