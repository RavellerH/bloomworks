class_name DayNightEnvironment
extends WorldEnvironment
## Lightweight clock-driven lighting for the cozy pastel world. Uses one shadowed sun, a soft
## moon fill, subtle ambient occlusion, glow and distance fog—no expensive real-time GI.

const MEADOW_SKY := preload("res://scripts/world/meadow_sky.gdshader")

var _sky_material: ShaderMaterial
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _last_minute := -1
var _borrowed := 0.0         # how much of a night she has called down (Nightfall)
var _borrowing: Tween
var _below := false          # under the mountain
var _beyond := false         # behind the looking glass, which has light of its own
## Whose roof decides "indoors": under one, ambient light turns warm.
var follow: Node3D
var _indoors := 0.0
var _ambient := Color.WHITE
var _ambient_energy := 0.3


func _ready() -> void:
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = MEADOW_SKY
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.03
	env.ssao_enabled = true
	env.ssao_radius = 2.2
	env.ssao_intensity = 2.4
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.35
	env.fog_enabled = true
	env.fog_density = 0.0015
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.12
	env.fog_sun_scatter = 0.10
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.06
	environment = env

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 115.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_sun.light_angular_distance = 0.4
	add_child(_sun)

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.shadow_enabled = false
	_moon.light_color = Color("9eb9ff")
	add_child(_moon)
	_apply_time()
	Graphics.applied.connect(_fit_picture)
	_fit_picture()


## As much light and shadow as the picture mode asks for.
func _fit_picture() -> void:
	var look: Dictionary = Graphics.detail()
	environment.ssao_enabled = look.ssao
	environment.glow_enabled = look.glow
	_sun.directional_shadow_max_distance = look.shade
	_sun.shadow_normal_bias = 1.2 if look.splits == 4 else 3.0   # coarser shadows would streak the ground
	_sun.directional_shadow_mode = {1: DirectionalLight3D.SHADOW_ORTHOGONAL, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[look.splits]


func _process(delta: float) -> void:
	var minute := int(Town.minutes)
	var below := follow != null and Hollow.within(follow.global_position)
	var beyond := follow != null and (Mirrormere.within(follow.global_position) or FarPlace.at(follow.global_position) != null)
	if minute != _last_minute or _borrowing or below != _below or beyond != _beyond or (below and environment.fog_light_color != Hollow.haze):
		_below = below
		_beyond = beyond
		_apply_time()
	if follow == null:
		return
	var from := follow.global_position + Vector3(0, 1.8, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 8, 0))
	ray.exclude = [follow.get_rid()] if follow is CollisionObject3D else []
	var hit := follow.get_world_3d().direct_space_state.intersect_ray(ray)
	var target := 1.0 if not hit.is_empty() and hit.collider.has_meta("piece_key") else 0.0
	if not is_equal_approx(target, _indoors):
		_indoors = move_toward(_indoors, target, delta * 1.5)
		_apply_indoors()


## The sky runs on to its best part, stays there for a while, and comes back.
func borrow_night(seconds := 50.0) -> void:
	if _borrowing:
		_borrowing.kill()
	_borrowing = create_tween()
	if _borrowed > 0.5:      # called again: that's enough of it
		seconds = 0.0
	else:
		_borrowing.tween_property(self, "_borrowed", 1.0, 4.0).set_trans(Tween.TRANS_SINE)
	_borrowing.tween_interval(maxf(seconds, 0.05))
	_borrowing.tween_property(self, "_borrowed", 0.0, 5.0).set_trans(Tween.TRANS_SINE)
	_borrowing.tween_callback(func():
		_borrowing = null
		_last_minute = -1)


func _apply_indoors() -> void:
	if _below:   # no day down there: what light there is comes from lanterns
		environment.ambient_light_color = Hollow.haze.lightened(0.55)
		environment.ambient_light_energy = 0.34
		environment.tonemap_exposure = 1.0
		return
	environment.ambient_light_color = _ambient.lerp(Color("ffcf9e"), _indoors * 0.7)
	environment.ambient_light_energy = lerpf(_ambient_energy, maxf(_ambient_energy, 0.42), _indoors)
	environment.tonemap_exposure = lerpf(0.88, 1.08, _indoors)


func _apply_time() -> void:
	_last_minute = int(Town.minutes)
	var above := follow != null and Cloudmere.up(follow.global_position)
	var hour := Town.hour()
	if _borrowed > 0.0 and hour > 5.0:
		hour = lerpf(hour, maxf(hour, 23.4), _borrowed)
	var phase := (hour - 6.0) / 24.0 * TAU
	var height := sin(phase)
	var daylight := smoothstep(-0.12, 0.25, height)
	var sunset := pow(1.0 - absf(height), 5.0) * smoothstep(-0.2, 0.05, height)

	_sun.rotation_degrees = Vector3(-maxf(4.0, height * 58.0), hour / 24.0 * 360.0 - 110.0, 0)
	_sun.light_energy = lerpf(0.0, 1.25, daylight)
	if above and RenderingServer.get_current_rendering_method() == "gl_compatibility":   # pale stone burns out there
		_sun.light_energy *= 0.42
	_sun.light_color = Color("ffbe88").lerp(Color("ffe2b8"), daylight).lerp(Color("ffae78"), sunset * 0.62)
	_sun.light_color = _sun.light_color.lerp(Season.about().sun, 0.5)
	_sun.visible = height > -0.18

	_moon.rotation_degrees = Vector3(-maxf(18.0, -height * 55.0), _sun.rotation_degrees.y + 180.0, 0)
	_moon.light_energy = lerpf(0.28, 0.0, daylight)
	_moon.visible = daylight < 0.95

	var horizon := Color("2d3b60").lerp(Color("add4e7"), daylight).lerp(Color("e9a68d"), sunset * 0.67)
	var gloom := Weather.amount("cloud")
	var mist := Weather.amount("mist")
	_sun.light_energy *= 1.0 - gloom * 0.62
	_sun.light_color = _sun.light_color.lerp(Color("dfe6f2"), gloom * 0.7)
	horizon = horizon.lerp(Color("28324a").lerp(Color("93a3b6"), daylight), gloom * 0.85)
	_sky_material.set_shader_parameter("overcast", gloom)
	_sky_material.set_shader_parameter("rainbow", Weather.rainbow())
	var away := -_sun.basis.z
	_sky_material.set_shader_parameter("rainbow_centre", Vector3(away.x, 0, away.z).normalized() + Vector3(0, -0.12, 0))
	_sky_material.set_shader_parameter("zenith", Color("101e43").lerp(Color("1d62b8") if above else Color("368ac8"), daylight).lerp(Color("1b2438").lerp(Color("6c7f97"), daylight), gloom * 0.85))
	_sky_material.set_shader_parameter("horizon", horizon)
	_sky_material.set_shader_parameter("ground", Color("131c30").lerp(Color("788d79"), daylight))
	_sky_material.set_shader_parameter("daylight", daylight)
	_sky_material.set_shader_parameter("moon_direction", _moon.basis.z.normalized())

	_ambient = Color("9cb9ff").lerp(Color("c0d5f2"), daylight)
	_ambient_energy = lerpf(0.20, 0.3, daylight) * (1.0 + gloom * 0.35 * daylight)
	if above and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_ambient_energy *= 0.55
	environment.fog_density = 0.0015 + gloom * 0.0012 + mist * 0.0075 if not above else 0.0005
	environment.adjustment_saturation = 1.2 - gloom * 0.12
	if _below or _beyond:
		_sun.visible = false
		_moon.visible = false
	_apply_indoors()
	var cloudy := 1.0 - gloom * 0.24 * daylight
	_sky_material.set_shader_parameter("cloud_light", Color("475978").lerp(Color("fff1da") * cloudy, daylight))
	_sky_material.set_shader_parameter("cloud_shadow", Color("263956").lerp(Color("92b1c9") * cloudy, daylight))
	environment.fog_light_color = Color("536795").lerp(Color("c4d5e4"), daylight).lerp(Color("9fb0c2"), gloom * 0.6 * daylight).lerp(horizon, sunset * 0.44)
	if _below:
		environment.fog_light_color = Hollow.haze
		environment.fog_density = 0.011
	if Mist.tint:
		Mist.tint.set_shader_parameter("light", Color("52648a").lerp(Color("fffaf2"), daylight).lerp(Color("ffd0b0"), sunset * 0.5))
		Mist.tint.set_shader_parameter("shade", Color("2f4163").lerp(Color("b4cbe0"), daylight).lerp(horizon, sunset * 0.4))
