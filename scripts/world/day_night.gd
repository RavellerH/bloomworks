class_name DayNightEnvironment
extends WorldEnvironment
## Lightweight clock-driven lighting for the cozy pastel world. Uses one shadowed sun, a soft
## moon fill, subtle ambient occlusion, glow and distance fog—no expensive real-time GI.

var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _last_minute := -1


func _ready() -> void:
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sun_angle_max = 8.0
	_sky_material.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.12
	env.ssao_enabled = true
	env.ssao_radius = 2.0
	env.ssao_intensity = 1.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_length = 180.0
	env.volumetric_fog_detail_spread = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	environment = env

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 95.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.06
	_sun.light_angular_distance = 0.65
	add_child(_sun)

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.shadow_enabled = false
	_moon.light_color = Color("9eb9ff")
	add_child(_moon)
	_apply_time(true)


func _process(_delta: float) -> void:
	var minute := int(Town.minutes)
	if minute != _last_minute:
		_apply_time(false)


func _apply_time(force: bool) -> void:
	_last_minute = int(Town.minutes)
	var hour := Town.hour()
	var phase := (hour - 6.0) / 24.0 * TAU
	var height := sin(phase)
	var daylight := smoothstep(-0.12, 0.25, height)
	var sunset := pow(1.0 - absf(height), 5.0) * smoothstep(-0.2, 0.05, height)

	_sun.rotation_degrees = Vector3(-maxf(4.0, height * 72.0), hour / 24.0 * 360.0 - 110.0, 0)
	_sun.light_energy = lerpf(0.03, 1.05, daylight)
	_sun.light_color = Color("ffd0a3").lerp(Color("fff4df"), daylight).lerp(Color("ff9c78"), sunset * 0.45)
	_sun.visible = height > -0.18

	_moon.rotation_degrees = Vector3(-maxf(18.0, -height * 55.0), _sun.rotation_degrees.y + 180.0, 0)
	_moon.light_energy = lerpf(0.28, 0.0, daylight)
	_moon.visible = daylight < 0.95

	var night_top := Color("11152f")
	var night_horizon := Color("34325b")
	var day_top := Color("83a9e8")
	var day_horizon := Color("ffe0e6")
	var dusk_horizon := Color("ff9fb2")
	_sky_material.sky_top_color = night_top.lerp(day_top, daylight)
	_sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, daylight).lerp(dusk_horizon, sunset * 0.6)
	_sky_material.ground_horizon_color = Color("313354").lerp(Color("d7e8c9"), daylight)
	_sky_material.ground_bottom_color = Color("0a1024").lerp(Color("87a979"), daylight)

	environment.background_energy_multiplier = lerpf(0.22, 0.9, daylight)
	environment.ambient_light_energy = lerpf(0.22, 0.62, daylight)
	environment.volumetric_fog_albedo = Color("6972a5").lerp(Color("ffe6dc"), daylight)
	environment.volumetric_fog_emission = Color("20284d").lerp(Color("ffc8c0"), sunset * 0.18)
	environment.volumetric_fog_emission_energy = 0.35 if sunset > 0.05 else 0.0
	environment.adjustment_brightness = lerpf(0.88, 1.02, daylight)
