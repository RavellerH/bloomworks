class_name DayNightEnvironment
extends WorldEnvironment
## Lightweight clock-driven lighting for the cozy pastel world. Uses one shadowed sun, a soft
## moon fill, subtle ambient occlusion, glow and distance fog—no expensive real-time GI.

const MEADOW_SKY := preload("res://scripts/world/meadow_sky.gdshader")
const OVERHEAD := [Vector2.ZERO, Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3)]
const DAWN := 5.4            # when the sun comes up, and when it goes
const DUSK := 18.9

var _sky_material: ShaderMaterial
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _last_minute := -1
var _again := false
var _exposure := 0.88
var _saturation := 1.12
var _contrast := 1.04
var _fog := 0.0015
var _by_her: OmniLight3D       # after dark there's always a little light on her face
var _borrowed := 0.0         # how much of a night she has called down (Nightfall)
var recall := -1.0:                  # an hour a scene remembers, whatever it is now; -1 for none
	set(value):
		recall = value
		_last_minute = -1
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
	environment = env

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 115.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_sun.light_angular_distance = 0.5
	add_child(_sun)

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.shadow_enabled = false
	_moon.light_color = Color("9eb9ff")
	add_child(_moon)
	_by_her = OmniLight3D.new()
	_by_her.light_color = Color("ffd9b4")
	_by_her.omni_range = 5.5
	_by_her.omni_attenuation = 0.7
	_by_her.light_specular = 0.0
	_by_her.light_cull_mask = FaceLook.PEOPLE
	add_child(_by_her)
	_apply_time()
	Graphics.applied.connect(_fit_picture)
	Settings.changed.connect(func():
		_fit_picture()
		_apply_time())
	_fit_picture()


## As much light and shadow as the picture mode asks for.
func _fit_picture() -> void:
	var look: Dictionary = Graphics.detail()
	environment.ssao_enabled = look.ssao
	environment.glow_enabled = look.glow
	_sun.directional_shadow_max_distance = look.shade
	var soft: int = Settings.values.shade if look.splits == 4 else mini(Settings.values.shade, 1)
	_sun.shadow_blur = [0.6, 1.5, 2.6][soft]
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][soft] if look.splits > 1 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	_sun.shadow_normal_bias = 1.2 if look.splits == 4 else 3.0   # coarser shadows would streak the ground
	_sun.directional_shadow_mode = {1: DirectionalLight3D.SHADOW_ORTHOGONAL, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[look.splits]


func _process(delta: float) -> void:
	var minute := int(Town.minutes)
	var below := follow != null and Hollow.within(follow.global_position)
	var beyond := follow != null and (Mirrormere.within(follow.global_position) or FarPlace.at(follow.global_position) != null)
	if minute != _last_minute or _again or _borrowing or below != _below or beyond != _beyond or (below and environment.fog_light_color != Hollow.haze):
		_again = absi(minute - _last_minute) > 3 and not _again      # after a night's sleep the sky's own light is a step behind
		_below = below
		_beyond = beyond
		_apply_time()
	if follow == null:
		return
	_by_her.global_position = follow.global_position + Vector3(0, 2.1, 0) + (get_viewport().get_camera_3d().global_position - follow.global_position).slide(Vector3.UP).limit_length(1.4)
	# Under a roof, not under a beam or an awning's edge: nearly all of what's overhead has to be covered.
	var covered := 0
	for off: Vector2 in OVERHEAD:
		var from := follow.global_position + Vector3(off.x, 1.8, off.y)
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 8, 0))
		ray.exclude = [follow.get_rid()] if follow is CollisionObject3D else []
		var hit := follow.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.collider.has_meta("piece_key"):
			covered += 1
	var target := 1.0 if covered >= (3 if _indoors > 0.5 else 4) else 0.0
	if not is_equal_approx(target, _indoors):
		_indoors = move_toward(_indoors, target, delta * 0.8)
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


## Every pane in the world is one material: by day it's sky, and after dark somebody's in.
func _light_windows(hour: float, daylight: float) -> void:
	var lit := 1.0 - smoothstep(0.25, 0.85, daylight)
	var late := smoothstep(23.0, 24.0, hour) if hour > 12.0 else 1.0 - smoothstep(4.0, 5.2, hour)
	var warm := Color("ffcb7e").lerp(Color("c98a5a"), late * 0.6)
	Night.pane().set_shader_parameter("night", lit)
	Night.pane().set_shader_parameter("lamp", Vector4(warm.r * 1.25, warm.g * 1.2, warm.b * 1.1, 0.92))
	var pane := Palette.toon(StructureView.GLASS, 0.45)
	pane.albedo_color = Color(StructureView.GLASS, 0.45).lerp(Color(warm.r * 1.25, warm.g * 1.2, warm.b * 1.1, 0.92), lit)


func _apply_indoors() -> void:
	if _below:   # no day down there: what light there is comes from lanterns
		environment.ambient_light_color = Hollow.haze.lightened(0.55)
		environment.ambient_light_energy = 0.34
		Taste.base(environment, 1.0, 1.06, _saturation, 0.42, _fog)
		return
	environment.ambient_light_color = _ambient.lerp(Color("ffcf9e"), _indoors * 0.7)
	environment.ambient_light_energy = lerpf(_ambient_energy, maxf(_ambient_energy, 0.42), _indoors)
	Taste.base(environment, lerpf(_exposure, 1.08, _indoors), lerpf(_contrast, 1.04, _indoors), _saturation, 0.38, _fog)


func _apply_time() -> void:
	_last_minute = int(Town.minutes)
	var above := follow != null and Cloudmere.up(follow.global_position)
	var hour := recall if recall >= 0.0 else Town.hour()
	if _borrowed > 0.0 and hour > 5.0:
		hour = lerpf(hour, maxf(hour, 23.4), _borrowed)
	# The day is longer than the night, and takes its time about going.
	var up := (hour - DAWN) / (DUSK - DAWN)
	var height := sin(up * PI) if up >= 0.0 and up <= 1.0 else -sin(fposmod(hour - DUSK, 24.0) / (24.0 - DUSK + DAWN) * PI)
	var daylight := smoothstep(-0.16, 0.30, height)
	var sunset := smoothstep(-0.30, 0.02, height) * (1.0 - smoothstep(0.10, 0.62, height))
	var golden := smoothstep(-0.02, 0.12, height) * (1.0 - smoothstep(0.22, 0.66, height))

	_sun.rotation_degrees = Vector3(-maxf(5.0, height * 56.0), hour / 24.0 * 360.0 - 110.0, 0)
	_sun.light_energy = lerpf(0.0, 1.02, smoothstep(-0.10, 0.24, height)) + golden * 0.42
	if above and RenderingServer.get_current_rendering_method() == "gl_compatibility":   # pale stone burns out there
		_sun.light_energy *= 0.42
	_sun.light_color = Color("ffe9c8").lerp(Season.about().sun, 0.4).lerp(Color("ff9d5c"), golden * 0.85).lerp(Color("ff7f56"), sunset * (1.0 - golden) * 0.7)
	_sun.visible = height > -0.18

	_moon.rotation_degrees = Vector3(-maxf(18.0, -height * 55.0), _sun.rotation_degrees.y + 180.0, 0)
	_moon.light_energy = lerpf(0.30, 0.0, daylight) * Taste.of("nights")
	_moon.visible = daylight < 0.95

	var horizon := Color("35406a").lerp(Color("b4d6e6"), daylight).lerp(Color("ffb48a"), sunset * 0.80)
	var gloom := Weather.amount("cloud")
	var mist := Weather.amount("mist")
	_sun.light_energy *= 1.0 - gloom * 0.62
	_sun.light_color = _sun.light_color.lerp(Color("dfe6f2"), gloom * 0.7)
	horizon = horizon.lerp(Color("28324a").lerp(Color("93a3b6"), daylight), gloom * 0.85)
	_sky_material.set_shader_parameter("overcast", gloom)
	_sky_material.set_shader_parameter("rainbow", Weather.rainbow())
	var away := -_sun.basis.z
	_sky_material.set_shader_parameter("rainbow_centre", Vector3(away.x, 0, away.z).normalized() + Vector3(0, -0.12, 0))
	_sky_material.set_shader_parameter("zenith", Color("111c40").lerp(Color("1d62b8") if above else Color("368ac8"), daylight).lerp(Color("7a6fb0"), sunset * 0.55).lerp(Color("1b2438").lerp(Color("6c7f97"), daylight), gloom * 0.85))
	_sky_material.set_shader_parameter("horizon", horizon)
	_sky_material.set_shader_parameter("ground", Color("131c30").lerp(Color("788d79"), daylight))
	_sky_material.set_shader_parameter("daylight", daylight)
	_sky_material.set_shader_parameter("sunset", sunset * (1.0 - gloom * 0.8))
	_sky_material.set_shader_parameter("sun_way", _sun.basis.z.normalized())
	_sky_material.set_shader_parameter("moon_direction", _moon.basis.z.normalized())

	_ambient = Color("a9b6e0").lerp(Color("c6d6ee"), daylight).lerp(Color("e8c4c8"), sunset * 0.55)
	_ambient_energy = lerpf(0.24 * Taste.of("nights"), 0.30, daylight) * (1.0 + gloom * 0.35 * daylight)
	if above and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_ambient_energy *= 0.55
	_fog = 0.0012 + gloom * 0.0004 + mist * 0.0042 + sunset * 0.0005 if not above else 0.0005
	if follow and not above:      # up in the air she sees a good deal further
		_fog *= lerpf(1.0, 0.5, smoothstep(30.0, 120.0, follow.global_position.y))
	environment.fog_sun_scatter = 0.10 + golden * 0.32
	# When the sun stands high the grass would glare: then it's a deeper green, and the shade is deeper too.
	var noon := smoothstep(0.15, 0.62, height) * (1.0 - gloom * 0.8)
	RenderingServer.global_shader_parameter_set("noon", noon)
	_ambient_energy *= lerpf(1.0, 0.82, noon)
	_sun.light_energy *= lerpf(1.0, 1.06, noon)
	_saturation = lerpf(0.98, 1.12, daylight) - gloom * 0.12 - noon * 0.06
	_exposure = lerpf(0.94, 0.86, daylight) - noon * 0.06
	_contrast = 1.04 + noon * 0.03
	_by_her.light_energy = 0.26 * (1.0 - daylight)
	_sun.shadow_normal_bias = (1.2 if Graphics.detail().splits == 4 else 3.0) * lerpf(2.4, 1.0, smoothstep(0.12, 0.5, height))   # low light finds every ridge in the ground
	_by_her.visible = daylight < 0.9
	_light_windows(hour, daylight)
	if _below or _beyond:
		_sun.visible = false
		_moon.visible = false
	_apply_indoors()
	var cloudy := 1.0 - gloom * 0.24 * daylight
	_sky_material.set_shader_parameter("cloud_light", Color("56658a").lerp(Color("fff1da") * cloudy, daylight).lerp(Color("ffc9a0"), sunset * 0.8 * (1.0 - gloom)))
	_sky_material.set_shader_parameter("cloud_shadow", Color("2a3a5c").lerp(Color("92b1c9") * cloudy, daylight).lerp(Color("b48ab4"), sunset * 0.7 * (1.0 - gloom)))
	environment.fog_light_color = Color("5a6794").lerp(Color("c4d5e4"), daylight).lerp(Color("9fb0c2"), gloom * 0.6 * daylight).lerp(horizon, sunset * 0.44)
	if _below:
		environment.fog_light_color = Hollow.haze
		_fog = 0.011
	_apply_indoors()
	if Mist.tint:
		Mist.tint.set_shader_parameter("light", Color("52648a").lerp(Color("fffaf2"), daylight).lerp(Color("ffd0b0"), sunset * 0.5))
		Mist.tint.set_shader_parameter("shade", Color("2f4163").lerp(Color("b4cbe0"), daylight).lerp(horizon, sunset * 0.4))
	if WorldRim.tone:
		var bright := Color("52648a").lerp(Color("fbf3ea") * lerpf(1.0, 0.86, gloom), daylight).lerp(Color("ffc9a4"), sunset * 0.6)
		var dim := Color("26345a").lerp(Color("b9c6e2"), daylight).lerp(Color("a986ae"), sunset * 0.5)
		for one: ShaderMaterial in [WorldRim.tone, WorldRim.isles, WorldRim.falls]:
			one.set_shader_parameter("light", bright)
			one.set_shader_parameter("shade", dim)
			one.set_shader_parameter("horizon", horizon)
			one.set_shader_parameter("sun", _sun.basis.z if _sun.visible else _moon.basis.z)
		WorldRim.tone.set_shader_parameter("blush", Color("3b4a78").lerp(Color("e9d3da"), daylight).lerp(Color("ec8f80"), sunset * 0.7))
		WorldRim.isles.set_shader_parameter("night", 1.0 - daylight)
