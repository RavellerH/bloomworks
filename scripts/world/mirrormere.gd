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
	c = mix(c, dark, smoothstep(0.0, 0.72, night));
	float moonward = dot(d, normalize(moon));
	c += mix(vec3(0.16, 0.14, 0.13), vec3(0.16, 0.15, 0.24), night) * (pow(max(moonward, 0.0), 60.0) + pow(max(moonward, 0.0), 10.0) * 0.22);
	c = max(c, vec3(1.0, 0.985, 0.95) * smoothstep(0.99700, 0.99745, moonward));
	c += (star(d, 80.0, 3.0) + star(d, 150.0, 9.0) * 0.8 + star(d, 260.0, 5.0) * 0.6 * (0.4 + 2.0 * river)) * mix(0.0, 0.16, smoothstep(0.3, 0.62, night)) * smoothstep(0.0, 0.08, up);
	c += (star(d, 80.0, 3.0) + star(d, 150.0, 9.0) * 0.8 + star(d, 260.0, 5.0) * 0.6 * (0.4 + 2.0 * river)) * smoothstep(0.66, 1.0, night) * smoothstep(0.0, 0.08, up);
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
	float flat_ = pow(clamp(1.0 - abs(look.y), 0.0, 1.0), 5.0);
	ALBEDO = mix(mix(below * mix(vec3(1.0), tint, 0.16), tint, veil * (0.35 + 0.65 * flat_)), glint, clamp(line * 0.55, 0.0, 0.8));
	ALPHA = smoothstep(300.0, 200.0, away);
}"""

var player: CharacterBody3D
var build: Node
var scene: Cutscene
var dialogue: CanvasLayer
var pages: CanvasLayer
var story: MereStory
var dress := Color("b79cf0")        # the colour of the skirt, and of the last of the sky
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
var _mirror: StaticBody3D
var _shimmer: MeshInstance3D
var _stars: GPUParticles3D
var _motes: GPUParticles3D

const STAR := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float s = exp(-dot(p, p) * 22.0) + exp(-(p.x * 4.0 + p.y * 34.0)) * 0.6 + exp(-(p.y * 4.0 + p.x * 34.0)) * 0.6;
	ALBEDO = COLOR.rgb * s * COLOR.a * smoothstep(1.0, 0.7, max(p.x, p.y));
}"""
const EVENING := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform float mended = 0.0;
void fragment() {
	vec2 p = UV;
	float up = 1.0 - p.y;
	if (up > 0.80 && length((p - vec2(0.5, 0.20)) * vec2(1.0, 2.7) * vec2(1.0, 0.98)) > 0.5) { discard; }
	vec3 c = mix(vec3(0.95, 0.80, 0.82), vec3(0.42, 0.40, 0.70), smoothstep(0.35, 1.0, up));
	c = mix(c, vec3(0.80, 0.74, 0.86), smoothstep(0.36, 0.33, up));
	c += 0.10 * sin(p.y * 60.0 + TIME) * smoothstep(0.34, 0.0, up) * 0.5;
	c += vec3(1.0, 0.95, 0.85) * exp(-pow(length((p - vec2(0.66, 0.24)) * vec2(1.0, 2.7)) * 9.0, 2.0));
	float line = abs(p.x - 0.12 - p.y * 0.74 - 0.05 * sin(p.y * 23.0) - 0.03 * sin(p.y * 61.0));
	float twig = abs(p.y - 0.42 - (p.x - 0.42) * 0.5 - 0.03 * sin(p.x * 37.0)) + step(p.x, 0.42);
	float crack = smoothstep(0.012, 0.003, line) + smoothstep(0.010, 0.003, twig);
	c = mix(c, vec3(1.0), clamp(crack, 0.0, 1.0) * (1.0 - mended));
	ALBEDO = c * (0.92 + 0.08 * sin(TIME * 0.8));
}"""


static func within(p: Vector3) -> bool:
	return p.y > HIGH and p.y < LOW_TOP and p.x < 0.0 and p.z < 0.0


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
	shape.shape = BoxShape3D.new()        # not a boundary: that would have the whole island under it
	shape.shape.size = Vector3(WIDE, 1.0, WIDE)
	shape.position.y = -0.5
	floor_.add_child(shape)
	floor_.set_meta("mere", "water")
	add_child(floor_)
	isles = MereIsles.new()
	add_child(isles)
	_motes = _dust()
	girl = MirrorGirl.new()
	add_child(girl)
	girl.follow(player)
	story = MereStory.new()
	for part: String in ["player", "build", "scene", "dialogue", "pages"]:
		story.set(part, get(part))
	story.mere = self
	story.said.connect(func(text: String): said.emit(text))
	add_child(story)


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


# ---- the glass in the shop ----

static func open() -> bool:
	return Quests.is_active("odile_mirror") or Quests.is_completed("odile_mirror")


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("mere", "mirror")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.9, 1.9, 0.35)
	body.add_child(shape)
	_mirror = body
	_shimmer = MeshInstance3D.new()
	_shimmer.mesh = QuadMesh.new()
	_shimmer.mesh.size = Vector2(0.60, 1.62)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = EVENING
	_shimmer.material_override = paint
	_shimmer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shimmer.position = Vector3(0, 0, 0.0)
	body.add_child(_shimmer)
	place_mirror()
	get_parent().add_child.call_deferred(body)


## The tall glass on the right-hand wall of the tailor's.
func place_mirror() -> void:
	var at: Vector3 = Town._in_shop("tailor", 3.80, 1.85)
	var out: Vector3 = (Town._in_shop("tailor", 2.0, 1.85) - at).normalized()
	_mirror.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at + Vector3(0, 1.12, 0))


func hint(tag: String) -> String:
	if tag == "water":
		return ""
	if tag != "mirror":
		return story.hint(tag) if story else ""
	if not open():
		return "A tall glass, for turning round in front of"
	if not StoryState.has_flag("mere:mended"):
		return "E  Mend the crack   (2 Glass Lenses, 4 Moon Dew, 1 Moon Silk)" if StoryState.has_flag("mere:seen") else "E  Look into it"
	return "E  Step through"


func use(tag: String) -> void:
	if _going or scene.playing():
		return
	if tag != "mirror":
		if story:
			story.use(tag)
		return
	if not open():
		return
	if not StoryState.has_flag("mere:seen"):
		StoryState.set_flag("mere:seen")
		said.emit("It's evening in there, and it isn't evening here. There's a crack from corner to corner. It was made from the other side")
	elif not StoryState.has_flag("mere:mended"):
		var short := Factory.bag_missing(MereStory.MEND)
		if not short.is_empty():
			said.emit("Not yet. It still wants: %s" % ", ".join(short.keys().map(func(i: String) -> String: return Factory.ITEMS[i].name)))
			return
		Factory.spend(MereStory.MEND)
		StoryState.set_flag("mere:mended")
		Sound.play("crossing", -6.0)
		player.cast(_mirror.position, "trace", Color("dfe6ff"))
		said.emit("Glass, dew, and silk to hold it. The crack closes like an eye. Something is written backwards on the breath of it: 'Still here. It's all right'")
	else:
		Sound.play("whoosh", -8.0)
		veil(func():
			arrive()
			if not StoryState.has_flag("mere:in"):
				StoryState.set_flag("mere:in")
				_first_sight())


# ---- in and out ----

## White, as it is inside a pearl.
func veil(then: Callable) -> void:
	_going = true
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var shade := ColorRect.new()
	shade.color = Color(0.97, 0.95, 0.98, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	get_parent().add_child(layer)
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 1.0, 0.8)
	tw.tween_callback(func():
		player.controls_locked = false
		then.call())
	tw.tween_interval(0.6)
	tw.tween_property(shade, "color:a", 0.0, 1.6)
	tw.tween_callback(func():
		layer.queue_free()
		_going = false)


func arrive() -> void:
	_raise()
	_put(MereIsles.DOOR + Vector3(0, 0.1, -4.6), 0.0)
	_wear(true)
	story.came_back()


## Another game is being opened.
func forget() -> void:
	if within(player.global_position):
		_wear(false)
	if _going:
		player.controls_locked = false
	_mirror.queue_free()


func depart() -> void:
	_wear(false)
	var at := _mirror.transform
	player.set_flying(false)
	player.stand_up()
	player.global_position = at.origin + at.basis.z.normalized() * 1.3 - Vector3(0, 1.0, 0)
	player.velocity = Vector3.ZERO
	var out := at.basis.z
	player._model.rotation.y = atan2(-out.x, -out.z)
	player._yaw.rotation.y = player._model.rotation.y


## Isolde has seen the ribbon. It may be another day by now, so the place may have to be made again.
func bring_isolde() -> void:
	_raise()
	story.bring()


func _first_sight() -> void:
	var c := AT + MereIsles.DOOR
	scene.kept = "Behind the looking glass"
	scene.play([
		{"from": c + Vector3(-5.2, 1.1, -10.5), "to": c + Vector3(-3.4, 0.8, -9.4), "look": c + Vector3(0, 0.3, -4.6), "time": 7.0, "fov": 46.0, "text": "There was no floor. There was only the sky, and then the sky again."},
		{"from": c + Vector3(-7.0, 2.2, -14.0), "to": c + Vector3(-8.0, 7.5, -26.0), "look": c + Vector3(-9, 6.0, -128), "look_to": c + Vector3(-8, 7.0, -256), "time": 9.5, "fov": 46.0, "text": "And a long way off, as white as if nobody had ever been there, stood a dress as big as a hall."},
		{"from": c + Vector3(0.5, 0.9, -8.2), "to": c + Vector3(0.35, -1.25, -6.7), "look": c + Vector3(0, 0.6, -4.6), "look_to": c + Vector3(0, -1.22, -4.6), "roll": 0.0, "roll_to": 180.0, "time": 9.0, "fov": 40.0, "text": "Somebody was standing under your feet. It wasn't you."},
	])
	scene.environment = _world
	scene.ended.connect(func(): scene.environment = null, CONNECT_ONE_SHOT)


static var _leaf: ImageTexture

static func _petal() -> ImageTexture:
	if _leaf == null:
		var im := Image.create(48, 48, true, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var u := (x - 23.5) / 24.0
				var v := y / 47.0
				var wide := 0.78 * pow(sin(PI * clampf(v * 0.94 + 0.03, 0.0, 1.0)), 0.6) * (0.55 + 0.45 * v)
				var notch := 1.0 if v < 0.90 or absf(u) > (v - 0.90) * 1.6 else 0.0
				im.set_pixel(x, y, Color(1, 1, 1, clampf((wide - absf(u)) * 9.0, 0.0, 1.0) * notch).lerp(Color(1, 0.86, 0.92, clampf((wide - absf(u)) * 9.0, 0.0, 1.0) * notch), 1.0 - v))
		im.generate_mipmaps()
		_leaf = ImageTexture.create_from_image(im)
	return _leaf


## Petals, coming down round a place.
func petals(at: Vector3, many: int, on: Node = null) -> void:
	var p := CPUParticles3D.new()
	p.amount = many
	p.lifetime = 4.0
	p.one_shot = true
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5 + many * 0.018
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0.1, -0.7, 0)
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.13, 0.16)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.albedo_texture = _petal()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true  # or the ones not yet in the air hang there, black
	leaf.material = paint
	p.mesh = leaf
	var tints := Gradient.new()
	tints.colors = PackedColorArray([Color("ffc4d6"), Color("fff0f5"), Color("e7d6ff")])
	tints.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_initial_ramp = tints
	(on if on else get_parent()).add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(5.0).timeout.connect(p.queue_free)


## Something in the air that catches the light, slowly.
func _dust() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 130
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 24, 60))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(22, 4.5, 22)
	move.gravity = Vector3(0.02, 0.012, 0)
	move.initial_velocity_max = 0.12
	move.spread = 180.0
	move.scale_min = 0.35
	move.scale_max = 1.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.25
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 0.95, 0.9, 0.55), Color(0.95, 0.9, 1, 0.55), Color(1, 1, 1, 0)])
	move.color_ramp = fade
	p.process_material = move
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	quad.material = _sparkle()
	p.draw_pass_1 = quad
	add_child(p)
	return p


static func _sparkle() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = STAR
	return paint


## Lights coming up out of the water, for the last of it. They go on rising as long as she stays.
func stars_rise() -> void:
	if _stars:
		return
	_stars = GPUParticles3D.new()
	_stars.amount = 900
	_stars.lifetime = 26.0
	_stars.preprocess = 9.0
	_stars.visibility_aabb = AABB(Vector3(-160, -5, -190), Vector3(320, 90, 360))
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(130, 0.1, 150)
	move.direction = Vector3.UP
	move.spread = 8.0
	move.gravity = Vector3.ZERO
	move.initial_velocity_min = 0.7
	move.initial_velocity_max = 2.4
	move.scale_min = 0.5
	move.scale_max = 1.6
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.35
	move.turbulence_noise_scale = 6.0
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.06, 0.8, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 0.97, 0.88, 1), Color(0.93, 0.88, 1, 0.9), Color(1, 1, 1, 0)])
	move.color_ramp = fade
	_stars.process_material = move
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	quad.material = _sparkle()
	_stars.draw_pass_1 = quad
	add_child(_stars)


## The camera looks through this sky, and only while she is here.
func _wear(on: bool) -> void:
	player.camera.environment = _world if on else null
	player.camera.far = 420.0 if on else _far
	player.camera.attributes.dof_blur_far_enabled = not on and Graphics.detail().blur
	visible = on
	girl.awake(on)
	scene.far = 420.0 if on else 3000.0
	get_parent().get_node("BuildMenu")._hotbar.visible = not on
	for spot: Array in [[_shimmer, not on]]:
		spot[0].visible = spot[1]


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
		if _made and visible and not _going:
			_wear(false)
		return
	if not _made:   # a game that was saved here
		_raise()
	if not visible:
		_wear(true)
	if player.flying and not StoryState.has_flag("mere:dance"):
		player.set_flying(false)
		said.emit("The broom has a look at all that sky, and would rather not. Not yet")
	story.mind(_delta)
	var p := player.global_position - AT
	isles.pass_by(p)
	_motes.global_position = player.global_position + Vector3(0, 3.0, 0)
	var out := Vector2(p.x, p.z)
	if out.length() > REACH:   # there is no end to it, and yet here is the middle again
		out = out.normalized() * REACH
		player.global_position.x = AT.x + out.x
		player.global_position.z = AT.z + out.y
	if p.y > 105.0:
		player.global_position.y = AT.y + 105.0
	if p.y < -3.0:
		_put(Vector3(p.x, 0.1, p.z), player._model.rotation.y)
	if player.is_on_floor() and p.y < 0.2 and _step.distance_to(p) > 0.85:
		_step = p
		_foot = not _foot
		var side: Vector3 = player._model.global_basis.x * (0.10 if _foot else -0.10)
		ripple(player.global_position + side, 0.85)


func _process(delta: float) -> void:
	if not _made:
		_shimmer.visible = open()
		_shimmer.material_override.set_shader_parameter("mended", 1.0 if StoryState.has_flag("mere:mended") else 0.0)
		return
	story.hear(delta, visible)
	if not visible:
		return
	for i in RINGS:
		_rings[i].z += delta
		if _rings[i].z > 5.0:
			_rings[i].w = 0.0
	_water.set_shader_parameter("rings", _rings)
	_water.set_shader_parameter("tint", Color("ebe8f7").lerp(Color("4a4486"), night))
	var eye := get_viewport().get_camera_3d()
	_sky.set_shader_parameter("tall", maxf(eye.global_position.y - AT.y, 0.3) if eye else 2.4)
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("woken", Vector4(woken.get("rose", 0.0), woken.get("honey", 0.0), woken.get("mint", 0.0), woken.get("dress", 0.0)))
	_sky.set_shader_parameter("dress", dress)
	var edge := Color(0.95, 0.94, 0.955).lerp(Color(1.0, 0.92, 0.86), clampf(woken.get("rose", 0.0) * 0.5 + woken.get("honey", 0.0) * 0.5, 0.0, 1.0)).lerp(Color("4a3a86"), night)
	isles.colour({"ribbon": woken.get("rose", 0.0), "music": woken.get("honey", 0.0), "letters": woken.get("mint", 0.0), "dress": woken.get("dress", 0.0), "bloom": woken.get("dress", 0.0),
		"sea": (woken.get("rose", 0.0) + woken.get("honey", 0.0) + woken.get("mint", 0.0)) / 3.0}, night, edge)
	for sun: DirectionalLight3D in [_light, _under]:
		sun.light_energy = lerpf(0.75, 0.42, night)
		sun.light_color = Color("fff4ea").lerp(Color("b9c0ff"), night)
	_world.ambient_light_color = Color("dcd8f0").lerp(Color("8f86d8"), night)
