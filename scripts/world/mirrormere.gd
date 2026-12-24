class_name Mirrormere
extends Node3D
## The sea behind the looking glass: a finger of water as far as anybody can see, with the sky above it and
## the same sky below. What stands here stands on its own reflection, and where the witch's own reflection
## ought to be there walks somebody else (MirrorGirl). It lies high above everything, like the other places
## one can only get to by magic, and has a sky of its own that is worn by the camera while she is here.

signal said(text: String)

const AT := Vector3(-620, 640, -620)
const HIGH := 560.0
const LOW_TOP := 780.0
const WIDE := 620.0          # how far the water is drawn
const REACH := 190.0         # how far out one gets before finding oneself walking back
const RINGS := 14            # ripples there can be at once
const HUES := {"rose": Color("ff9cbc"), "honey": Color("ffd98a"), "mint": Color("9fe6c8"), "dress": Color("b79cf0")}

const SKY := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float tall = 2.4;
uniform float night = 0.0;
uniform vec4 woken = vec4(0.0);      // rose, honey, mint, and the colour of the dress
uniform vec3 dress : source_color = vec3(0.72, 0.61, 0.94);
uniform vec3 moon = vec3(0.32, 0.30, -0.90);

float star(vec3 d, float many, float seed) {
	vec2 at = vec2(atan(d.x, d.z) * many / 6.2832, d.y * many * 0.36);
	vec2 cell = floor(at);
	float luck = fract(sin(dot(cell, vec2(127.1, 311.7)) + seed) * 43758.5);
	vec2 where = 0.25 + 0.5 * vec2(fract(luck * 71.3), fract(luck * 193.7));
	vec2 off = fract(at) - where;
	float twinkle = 0.65 + 0.35 * sin(TIME * (0.8 + luck * 2.4) + luck * 40.0);
	float big = fract(luck * 17.0);
	vec2 a = abs(off) * vec2(1.0, 0.8);
	float glint = exp(-dot(off, off) * 900.0) + exp(-(a.x * 9.0 + a.y * 90.0)) * 0.5 * step(0.90, big) + exp(-(a.y * 9.0 + a.x * 90.0)) * 0.5 * step(0.90, big);
	return glint * step(0.55, luck) * twinkle * (0.35 + 0.85 * big * big);
}

void sky() {
	vec3 d = EYEDIR;
	float under = step(d.y, 0.0);
	if (under > 0.5) {                 // the same sky, stirred a little by the water
		vec2 at = d.xz / max(-d.y, 0.02) * tall;
		float near = exp(-length(at) * 0.035);
		vec2 stir = texture(drift, at * 0.045 + TIME * 0.006).rg + texture(drift, at * 0.021 - TIME * 0.004).gr - 1.0;
		d = normalize(vec3(d.x + stir.x * 0.075 * near, -d.y, d.z + stir.y * 0.075 * near));
	}
	float up = clamp(d.y, 0.0, 1.0);
	vec3 pale = mix(vec3(0.90, 0.87, 0.92), vec3(0.52, 0.52, 0.66), pow(up, 0.55));
	vec3 awake = mix(mix(vec3(0.99, 0.94, 0.93), vec3(1.0, 0.74, 0.80), woken.x), mix(vec3(0.70, 0.71, 0.86), vec3(0.55, 0.62, 0.93), max(woken.x, woken.z)), pow(up, 0.5));
	awake = mix(awake, vec3(1.0, 0.87, 0.60), woken.y * exp(-up * 7.0) * 0.75);
	awake = mix(awake, vec3(0.58, 0.88, 0.80), woken.z * smoothstep(0.08, 0.30, up) * smoothstep(0.75, 0.30, up) * 0.42);
	vec3 c = mix(pale, awake, clamp(woken.x + woken.y + woken.z, 0.0, 1.0));
	// Long veils of cloud, drawn thin toward the edge of the world.
	vec2 flat_ = d.xz / (up + 0.16);
	float veil = texture(drift, flat_ * vec2(0.055, 0.085) + vec2(TIME * 0.0016, 0.0)).r * 0.62 + texture(drift, flat_ * vec2(0.13, 0.19) - vec2(TIME * 0.0024, 0.0)).g * 0.38;
	veil = smoothstep(0.46, 0.74, veil) * smoothstep(0.0, 0.12, up);
	vec3 lit = mix(vec3(1.0, 0.99, 0.99), vec3(1.0, 0.93, 0.92), woken.x);
	c = mix(c, lit, veil * 0.62);
	vec3 dark = mix(vec3(0.085, 0.060, 0.235), vec3(0.004, 0.006, 0.040), pow(up, 0.40));
	dark = mix(dark, dress * dress * 0.62, woken.w * exp(-up * 6.5) * 0.70);
	// A river of light from one side of the sky to the other.
	float bank = dot(d, normalize(vec3(0.62, 0.34, 0.70)));
	float cloudy = texture(drift, vec2(atan(d.x, d.z) * 0.62, d.y * 0.9)).r * 0.6 + texture(drift, vec2(atan(d.x, d.z) * 1.6, d.y * 2.3)).g * 0.4;
	float river = exp(-bank * bank * 16.0) * smoothstep(0.30, 0.78, cloudy) * smoothstep(0.0, 0.16, up);
	dark += mix(vec3(0.20, 0.20, 0.52), dress * dress, 0.45 * woken.w) * river * 0.42;
	dark += dress * dress * veil * 0.045 * (0.35 + woken.w);
	c = mix(c, dark, night);
	float moonward = dot(d, normalize(moon));
	c += mix(vec3(0.16, 0.14, 0.13), vec3(0.16, 0.15, 0.24), night) * (pow(max(moonward, 0.0), 60.0) + pow(max(moonward, 0.0), 10.0) * 0.22);
	c = max(c, vec3(1.0, 0.985, 0.95) * smoothstep(0.99700, 0.99745, moonward));
	c += (star(d, 80.0, 3.0) + star(d, 150.0, 9.0) * 0.8 + star(d, 260.0, 5.0) * 0.6 * (0.4 + 2.0 * river)) * night * smoothstep(0.0, 0.08, up);
	c = mix(c, mix(vec3(1.0, 0.985, 0.97), dress * dress * 0.75 + 0.06, night), exp(-up * mix(46.0, 90.0, night)) * 0.8);     // the seam
	COLOR = c * mix(1.0, 0.94, under);
}"""

const WATER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform vec4 rings[14];              // where in x and z, how old, how strong
uniform vec3 glint : source_color = vec3(1.0);
uniform vec3 tint : source_color = vec3(0.92, 0.91, 0.97);
uniform float veil = 0.10;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float line = 0.0;
	vec2 push = vec2(0.0);
	for (int i = 0; i < 14; i++) {
		if (rings[i].w <= 0.0) { continue; }
		vec2 off = at.xz - rings[i].xy;
		float far = length(off);
		float age = rings[i].z;
		for (int k = 0; k < 3; k++) {
			float r = age * 1.35 - float(k) * 0.30;
			if (r > 0.0) {
				float here = smoothstep(0.070 + r * 0.020, 0.0, abs(far - r)) * exp(-age * 1.15) * rings[i].w * (1.0 - float(k) * 0.28);
				line += here;
				push += off / max(far, 0.01) * here * sign(far - r);
			}
		}
	}
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	float away = distance(at.xz, CAMERA_POSITION_WORLD.xz);
	vec2 sway = texture(drift, at.xz * 0.16 + TIME * 0.020).rg + texture(drift, at.zx * 0.37 - TIME * 0.026).rg - 1.0;
	vec2 bend = (sway * 0.011 + push * 0.022) / (1.0 + away * 0.10);
	vec2 to = SCREEN_UV + bend;
	vec4 there = INV_PROJECTION_MATRIX * vec4(to * 2.0 - 1.0, textureLod(deep, to, 0.0).r, 1.0);
	if (-there.z / there.w < -VERTEX.z) { to = SCREEN_UV; }     // something stands in front of it
	vec3 below = textureLod(seen, to, 0.0).rgb;
	float flat_ = pow(1.0 - abs(look.y), 5.0);
	ALBEDO = mix(mix(below * mix(vec3(1.0), tint, 0.35), tint, veil * (0.35 + 0.65 * flat_)), glint, clamp(line * 0.55, 0.0, 0.8));
	ALPHA = smoothstep(300.0, 200.0, away);
}"""

var player: CharacterBody3D
var girl: MirrorGirl
var isles: MereIsles
var woken := {}                    # hue -> how far it has come back, 0 to 1
var night := 0.0
var _sky: ShaderMaterial
var _water: ShaderMaterial
var _world: Environment
var _light: DirectionalLight3D
var _under: DirectionalLight3D
var _rings: Array[Vector4] = []
var _next := 0
var _foot := false
var _step := Vector3.ZERO
var _made := false
var _far := 4000.0             # how far she usually sees
var _going := false


static func within(p: Vector3) -> bool:
	return p.y > HIGH and p.y < LOW_TOP


# ---- the place itself ----

func _raise() -> void:
	if _made:
		return
	_made = true
	_far = player.camera.far
	position = AT
	var noise := FastNoiseLite.new()
	noise.frequency = 0.011
	noise.fractal_octaves = 4
	var other: FastNoiseLite = noise.duplicate()
	other.seed = 7
	var a := noise.get_seamless_image(256, 256)
	var b := other.get_seamless_image(256, 256)
	var both := Image.create(256, 256, true, Image.FORMAT_RG8)
	for y in 256:
		for x in 256:
			both.set_pixel(x, y, Color(a.get_pixel(x, y).r, b.get_pixel(x, y).r, 0))
	both.generate_mipmaps()
	_sky = ShaderMaterial.new()
	_sky.shader = Shader.new()
	_sky.shader.code = SKY
	_sky.set_shader_parameter("drift", ImageTexture.create_from_image(both))
	_world = Environment.new()
	_world.background_mode = Environment.BG_SKY
	_world.sky = Sky.new()
	_world.sky.sky_material = _sky
	_world.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_world.sky.radiance_size = Sky.RADIANCE_SIZE_256
	_world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_world.ambient_light_color = Color("dcd8f0")
	_world.ambient_light_energy = 0.55
	_world.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_world.glow_enabled = true
	_world.glow_intensity = 0.35
	_world.glow_bloom = 0.04
	_world.adjustment_enabled = true
	_world.adjustment_saturation = 1.05
	_light = _sun(-1.0)
	_under = _sun(1.0)
	var sheet := MeshInstance3D.new()
	sheet.mesh = PlaneMesh.new()
	sheet.mesh.size = Vector2(WIDE, WIDE)
	_water = ShaderMaterial.new()
	_water.shader = Shader.new()
	_water.shader.code = WATER
	_water.set_shader_parameter("drift", _sky.get_shader_parameter("drift"))
	sheet.material_override = _water
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	for i in RINGS:
		_rings.append(Vector4.ZERO)
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_.add_child(shape)
	floor_.set_meta("mere", "water")
	add_child(floor_)
	isles = MereIsles.new()
	add_child(isles)
	girl = MirrorGirl.new()
	add_child(girl)
	girl.follow(player)


## Light from over the water for what stands on it, and the same from below for what hangs under it.
func _sun(side: float) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff4ea")
	sun.light_energy = 0.75
	sun.rotation = Vector3(side * deg_to_rad(52.0), deg_to_rad(30.0), 0.0)
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.light_cull_mask = 1 if side < 0.0 else MirrorGirl.BELOW
	add_child(sun)
	return sun


func enter() -> void:
	_raise()
	_put(MereIsles.DOOR + Vector3(0, 0.3, -2.4), 0.0)
	_wear(true)


func leave(to: Vector3) -> void:
	_wear(false)
	player.global_position = to
	player.velocity = Vector3.ZERO


## The camera looks through this sky, and only while she is here.
func _wear(on: bool) -> void:
	player.camera.environment = _world if on else null
	player.camera.far = 420.0 if on else _far
	visible = on
	girl.awake(on)


func _put(at: Vector3, yaw: float) -> void:
	player.set_flying(false)
	player.stand_up()
	player.global_position = AT + at
	player.velocity = Vector3.ZERO
	player._model.rotation.y = yaw
	player._yaw.rotation.y = yaw


## A ripple, from a foot or anything else that touches the water.
func ripple(at: Vector3, much := 1.0) -> void:
	_rings[_next] = Vector4(at.x, at.z, 0.0, much)
	_next = (_next + 1) % RINGS


func _physics_process(_delta: float) -> void:
	if not within(player.global_position):
		if _made and visible:
			_wear(false)
		return
	if not _made:   # a game that was saved here
		_raise()
	if not visible:
		_wear(true)
	if player.flying and night < 0.5:
		player.set_flying(false)
	var p := player.global_position - AT
	if p.y < -3.0:
		_put(Vector3(p.x, 0.1, p.z), player._model.rotation.y)
	if player.is_on_floor() and p.y < 0.2 and _step.distance_to(p) > 0.85:
		_step = p
		_foot = not _foot
		var side: Vector3 = player._model.global_basis.x * (0.10 if _foot else -0.10)
		ripple(player.global_position + side, 0.85)


func _process(delta: float) -> void:
	if not _made or not visible:
		return
	for i in RINGS:
		_rings[i].z += delta
		if _rings[i].z > 5.0:
			_rings[i].w = 0.0
	_water.set_shader_parameter("rings", _rings)
	_water.set_shader_parameter("tint", Color("ebe8f7").lerp(Color("4a4486"), night))
	_sky.set_shader_parameter("tall", maxf(player.camera.global_position.y - AT.y, 0.3))
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("woken", Vector4(woken.get("rose", 0.0), woken.get("honey", 0.0), woken.get("mint", 0.0), woken.get("dress", 0.0)))
	_sky.set_shader_parameter("dress", HUES.dress)
	var edge := Color(0.95, 0.94, 0.955).lerp(Color(1.0, 0.92, 0.86), clampf(woken.get("rose", 0.0) * 0.5 + woken.get("honey", 0.0) * 0.5, 0.0, 1.0)).lerp(Color("4a3a86"), night)
	isles.colour({"ribbon": woken.get("rose", 0.0), "music": woken.get("honey", 0.0), "letters": woken.get("mint", 0.0), "dress": woken.get("dress", 0.0), "bloom": woken.get("dress", 0.0),
		"sea": (woken.get("rose", 0.0) + woken.get("honey", 0.0) + woken.get("mint", 0.0)) / 3.0}, night, edge)
	for sun: DirectionalLight3D in [_light, _under]:
		sun.light_energy = lerpf(0.75, 0.42, night)
		sun.light_color = Color("fff4ea").lerp(Color("b9c0ff"), night)
	_world.ambient_light_color = Color("dcd8f0").lerp(Color("8f86d8"), night)
