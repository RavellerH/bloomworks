class_name StarLight
extends RefCounted
## The shaders of the place where the stars came down: its sky, which is gold at the rim and night in the
## middle (`deep`), the floor of cloud, heaped cloud to fly through, land, water that falls upward, curtains
## of the northern lights, and the pale stuff that stars are made of.

const SKY := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float much = 0.8;
uniform float deep = 0.0;
uniform float wet = 0.0;
uniform float dawn = 0.0;
LIGHTS
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 sunward = normalize(vec3(-0.62, 0.13, -0.77));
	float near = max(dot(d, sunward), 0.0);
	vec3 gold = mix(vec3(1.0, 0.62, 0.42), vec3(0.82, 0.46, 0.60), smoothstep(0.0, 0.16, up));
	gold = mix(gold, vec3(0.30, 0.34, 0.74), smoothstep(0.10, 0.42, up));
	gold = mix(gold, vec3(0.07, 0.10, 0.36), smoothstep(0.38, 1.0, up));
	gold += vec3(1.0, 0.62, 0.30) * (pow(near, 6.0) * 0.32 + pow(near, 60.0) * 0.5) + vec3(1.0, 0.92, 0.72) * smoothstep(0.9988, 0.9992, near) * 1.5;
	float wisp = texture(drift, vec2(atan(d.x, d.z) * 0.8, up * 3.4 + 0.1)).r * 0.6 + texture(drift, vec2(atan(d.x, d.z) * 2.1, up * 8.0)).g * 0.4;
	gold = mix(gold, vec3(1.0, 0.74, 0.66), smoothstep(0.52, 0.78, wisp) * 0.6 * smoothstep(0.5, 0.08, up));
	float s = star(d, 90.0, 3.0) + star(d, 170.0, 9.0) * 0.8 + star(d, 300.0, 5.0) * 0.8;
	vec3 night = night_sky(vec3(d.x, abs(d.y), d.z), much) + vec3(0.10, 0.09, 0.30) * exp(-up * 5.0);
	night += vec3(1.0, 0.97, 0.92) * s * 1.2 * smoothstep(-0.02, 0.10, d.y);
	vec3 c = mix(gold + vec3(1.0, 0.95, 0.9) * s * smoothstep(0.35, 0.8, up) * 0.6, night, clamp(deep - dawn, 0.0, 1.0));
	c = mix(c, mix(vec3(1.0, 0.62, 0.42), vec3(0.15, 0.17, 0.42), deep), smoothstep(0.015, -0.02, d.y));
	COLOR = mix(c, vec3(0.20, 0.20, 0.34), wet);
}"""

const SEA := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float deep = 0.0;
uniform float wet = 0.0;
varying vec3 lies;
float heap(vec2 p) {
	float a = texture(drift, p * 0.0011 + TIME * 0.0004).r;
	float b = texture(drift, p * 0.0028 - TIME * 0.0006).g;
	float c = texture(drift, p * 0.0121 + TIME * 0.0008).r;
	return pow(a, 1.3) * 0.62 + b * 0.28 + c * 0.13;
}
void vertex() {
	lies = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = texture(drift, lies.xz * 0.0011 + TIME * 0.0004).r;
	float b = texture(drift, lies.xz * 0.0028 - TIME * 0.0006).g;
	VERTEX.y += (pow(a, 1.3) * 0.66 + b * 0.34 - 0.5) * 70.0 * smoothstep(1300.0, 600.0, length(VERTEX.xz));
}
void fragment() {
	float h = heap(lies.xz);
	float e = 9.0;
	vec3 n = normalize(vec3(heap(lies.xz - vec2(e, 0.0)) - heap(lies.xz + vec2(e, 0.0)), 0.15, heap(lies.xz - vec2(0.0, e)) - heap(lies.xz + vec2(0.0, e))));
	float lit = clamp(dot(n, normalize(vec3(-0.62, 0.38, -0.77))) * 0.62 + 0.44, 0.0, 1.0);
	lit = mix(lit, smoothstep(0.30, 0.72, lit), 0.6);
	vec3 gold = mix(vec3(0.46, 0.34, 0.62), vec3(1.0, 0.80, 0.68), lit) * (0.72 + 0.42 * smoothstep(0.35, 0.68, h));
	vec3 night = mix(vec3(0.035, 0.040, 0.15), vec3(0.17, 0.24, 0.52), lit) + vec3(0.10, 0.36, 0.34) * smoothstep(0.55, 0.85, h) * 0.45;
	vec3 c = mix(gold, night, deep);
	float away = distance(lies.xz, CAMERA_POSITION_WORLD.xz);
	vec3 rim = mix(vec3(1.0, 0.62, 0.42), vec3(0.15, 0.17, 0.42), deep);
	c = mix(c, rim, smoothstep(500.0, 1500.0, away));
	ALBEDO = mix(c, vec3(0.20, 0.20, 0.34), wet * smoothstep(10.0, 120.0, distance(lies, CAMERA_POSITION_WORLD)));
}"""

const PUFF := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float deep = 0.0;
varying vec3 way;
varying vec3 lies;
varying vec4 kind;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = INSTANCE_CUSTOM;
	lies = at;
	float bump = texture(drift, vec2(at.x + at.z * 0.6, at.y * 1.3 + at.z * 0.5) * 0.0065 + INSTANCE_CUSTOM.g).r;
	VERTEX *= 0.72 + bump * 0.62;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float bump = texture(drift, vec2(lies.x + lies.z * 0.6, lies.y * 1.3 + lies.z * 0.5) * 0.0065 + kind.g).r * 0.6 + texture(drift, vec2(lies.x - lies.z, lies.y * 1.4 + lies.z) * 0.016).g * 0.4;
	vec3 n = normalize(way + vec3(0.0, (bump - 0.5) * 1.8, 0.0));
	float lit = smoothstep(-0.35, 0.85, dot(n, normalize(vec3(-0.45, 0.72, -0.52))) + (bump - 0.5) * 0.9);
	vec3 fair = mix(mix(vec3(0.62, 0.46, 0.70), vec3(1.0, 0.86, 0.76), lit), mix(vec3(0.07, 0.08, 0.24), vec3(0.30, 0.38, 0.68), lit), deep);
	vec3 foul = mix(mix(vec3(0.085, 0.085, 0.17), vec3(0.34, 0.33, 0.50), lit), mix(vec3(0.045, 0.055, 0.17), vec3(0.20, 0.25, 0.50), lit), deep);
	ALBEDO = mix(fair, foul, kind.r);
}"""

const LAND := """shader_type spatial;
render_mode diffuse_burley;
uniform float awake = 0.0;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float seam = sin(p.y * 1.9 + sin(p.x * 0.21 + p.z * 0.17) * 3.0) * 0.5 + 0.5;
	float cliff = 1.0 - smoothstep(0.35, 0.75, n.y);
	c *= 1.0 - 0.22 * seam * cliff;
	float patch = texture(drift, p.xz * 0.021).r * 0.65 + texture(drift, p.zx * 0.13 + 0.4).g * 0.35;
	float blades = texture(drift, p.xz * 0.83).r * 0.6 + texture(drift, p.zx * 1.7 + 0.3).g * 0.4;
	c = mix(c, c * mix(vec3(0.62, 0.70, 0.74), vec3(1.40, 1.36, 1.10), smoothstep(0.32, 0.68, patch)) * mix(1.0, mix(0.84, 1.14, smoothstep(0.3, 0.7, blades)), smoothstep(40.0, 6.0, -VERTEX.z)), 1.0 - cliff);
	float bed = texture(drift, vec2(p.x + p.z, p.y * 3.0) * 0.06).r;
	c *= mix(1.0, mix(0.72, 1.22, smoothstep(0.3, 0.7, bed)), cliff);
	vec3 cell = floor(p * 0.9);      // crystals in the rock: small round ones, wherever the face cuts through one
	float luck = fract(sin(dot(cell, vec3(127.1, 311.7, 74.7))) * 43758.5);
	vec3 mid = 0.3 + 0.4 * fract(luck * vec3(917.0, 1311.0, 573.0));
	float gem = step(0.80, luck) * smoothstep(0.24, 0.04, length(fract(p * 0.9) - mid)) * cliff * smoothstep(150.0, 60.0, -VERTEX.z);
	ALBEDO = c;
	EMISSION = vec3(0.55, 0.70, 1.0) * 0.8 * gem * (0.6 + 0.4 * sin(TIME + luck * 90.0)) + c * vec3(0.5, 0.75, 1.0) * awake * (1.0 - cliff) * 0.5;
	ROUGHNESS = 0.95;
}"""

const FALL := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float show = 1.0;
void fragment() {
	float a = texture(drift, vec2(UV.x * 0.9, UV.y * 1.4 - TIME * 0.22)).r;
	float b = texture(drift, vec2(UV.x * 2.1 + 0.3, UV.y * 2.6 - TIME * 0.38)).g;
	float line = smoothstep(0.42, 0.75, a * 0.55 + b * 0.55);
	float ends = smoothstep(0.0, 0.05, UV.y) * pow(max(1.0 - UV.y, 0.0), 0.8);
	float side = pow(max(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0), 1.2);
	vec2 cell = vec2(UV.x * 22.0, UV.y * 60.0 - TIME * 5.0);
	float luck = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5);
	float drop = smoothstep(0.30, 0.05, length(fract(cell) - 0.5)) * step(0.93, luck);
	ALBEDO = (vec3(0.30, 0.52, 0.86) * (0.16 + line * 0.55 + side * 0.22) + vec3(0.9, 0.95, 1.0) * drop * 0.9) * ends * show;
}"""

const BEAM := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.7);
uniform float show = 1.0;
void fragment() {
	float core = pow(abs(dot(normalize(NORMAL), VIEW)), 2.0);
	float run = 0.75 + 0.25 * sin(UV.y * 40.0 - TIME * 2.0);
	ALBEDO = tint * core * run * pow(1.0 - UV.y, 1.4) * smoothstep(0.0, 0.02, UV.y) * 0.75 * show;
}"""

const RIBBON := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float show = 1.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = texture(drift, vec2(UV.x * 1.5 + TIME * 0.01, 0.3)).r - 0.5;
	VERTEX += vec3(NORMAL.x, 0.0, NORMAL.z) * sway * 26.0;
}
void fragment() {
	float fold = texture(drift, vec2(UV.x * 5.0 + TIME * 0.012, 0.2)).g;
	float ray = texture(drift, vec2(UV.x * 24.0, TIME * 0.02)).r;
	float t = UV.y;
	float c = smoothstep(0.0, 0.07, t) * exp(-t * 3.2) * smoothstep(0.25, 0.62, fold) * (0.35 + ray);
	c *= smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	ALBEDO = mix(vec3(0.16, 0.95, 0.60), vec3(0.80, 0.32, 0.95), clamp(t * 1.7, 0.0, 1.0)) * c * 1.15 * show * smoothstep(3.0, 22.0, distance(at, CAMERA_POSITION_WORLD));
}"""

## What is left when a star has finished being one.
const PALE := """shader_type spatial;
render_mode diffuse_burley;
uniform float awake = 0.0;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float vein = smoothstep(0.86, 1.0, sin(p.x * 1.3 + sin(p.y * 1.7) * 1.5 + sin(p.z * 1.1) * 2.0));
	float hue = sin(p.y * 0.5 + p.x * 0.23 + dot(NORMAL, VIEW) * 4.0) * 0.5 + 0.5;
	ALBEDO = c * mix(vec3(0.90, 0.92, 1.0), vec3(1.0, 0.90, 0.95), hue);
	EMISSION = mix(vec3(0.42, 0.62, 1.0), vec3(1.0, 0.62, 0.84), hue) * (rim * (0.30 + 0.5 * awake) + vein * (0.10 + 0.6 * awake)) + c * (0.05 + 0.12 * awake);
	ROUGHNESS = 0.35;
	SPECULAR = 0.5;
}"""


static func paint(code: String, noise: Texture2D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(code.replace("LIGHTS", EverLight.LIGHTS))
	if "sampler2D drift" in code:
		mat.set_shader_parameter("drift", noise)
	return mat
