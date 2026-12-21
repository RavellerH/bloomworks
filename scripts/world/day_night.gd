class_name DayNightEnvironment
extends WorldEnvironment
## Lightweight clock-driven lighting for the cozy pastel world. Uses one shadowed sun, a soft
## moon fill, subtle ambient occlusion, glow and distance fog—no expensive real-time GI.

const MEADOW_SKY := preload("res://scripts/world/meadow_sky.gdshader")

var _sky_material: ShaderMaterial
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _last_minute := -1


func _ready() -> void:
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = MEADOW_SKY
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.93
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.0
	env.ssao_enabled = true
	env.ssao_radius = 1.15
	env.ssao_intensity = 1.45
	env.fog_enabled = true
	env.fog_density = 0.00155
	env.fog_sky_affect = 0.12
	env.fog_sun_scatter = 0.10
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.04
	environment = env

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 115.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.085
	_sun.light_angular_distance = 0.9
	add_child(_sun)

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.shadow_enabled = false
	_moon.light_color = Color("9eb9ff")
	add_child(_moon)
	_apply_time()


func _process(_delta: float) -> void:
	var minute := int(Town.minutes)
	if minute != _last_minute:
		_apply_time()


func _apply_time() -> void:
	_last_minute = int(Town.minutes)
	var hour := Town.hour()
	var phase := (hour - 6.0) / 24.0 * TAU
	var height := sin(phase)
	var daylight := smoothstep(-0.12, 0.25, height)
	var sunset := pow(1.0 - absf(height), 5.0) * smoothstep(-0.2, 0.05, height)

	_sun.rotation_degrees = Vector3(-maxf(4.0, height * 58.0), hour / 24.0 * 360.0 - 110.0, 0)
	_sun.light_energy = lerpf(0.0, 0.88, daylight)
	_sun.light_color = Color("ffbe88").lerp(Color("fff3d9"), daylight).lerp(Color("ffae78"), sunset * 0.62)
	_sun.visible = height > -0.18

	_moon.rotation_degrees = Vector3(-maxf(18.0, -height * 55.0), _sun.rotation_degrees.y + 180.0, 0)
	_moon.light_energy = lerpf(0.28, 0.0, daylight)
	_moon.visible = daylight < 0.95

	var horizon := Color("2d3b60").lerp(Color("add4e7"), daylight).lerp(Color("e9a68d"), sunset * 0.67)
	_sky_material.set_shader_parameter("zenith", Color("101e43").lerp(Color("368ac8"), daylight))
	_sky_material.set_shader_parameter("horizon", horizon)
	_sky_material.set_shader_parameter("ground", Color("131c30").lerp(Color("788d79"), daylight))
	_sky_material.set_shader_parameter("cloud_light", Color("475978").lerp(Color("fff1da"), daylight))
	_sky_material.set_shader_parameter("cloud_shadow", Color("263956").lerp(Color("92b1c9"), daylight))
	_sky_material.set_shader_parameter("daylight", daylight)
	_sky_material.set_shader_parameter("moon_direction", _moon.basis.z.normalized())

	environment.ambient_light_color = Color("9cb9ff").lerp(Color("c0d5f2"), daylight)
	environment.ambient_light_energy = lerpf(0.20, 0.36, daylight)
	environment.fog_light_color = Color("536795").lerp(Color("9fbbce"), daylight).lerp(horizon, sunset * 0.44)
