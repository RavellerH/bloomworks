class_name EverLight
extends RefCounted
## The shaders of the night school: its sky of moving lights, the sea that shows it again, stone with the
## lights in it, windows, cloth woven out of them, and a floor to dance on.

const LIGHTS := """
float star(vec3 d, float many, float seed) {
	vec2 at = vec2(atan(d.x, d.z) * many / 6.2832, d.y * many * 0.36);
	vec2 cell = floor(at);
	float luck = fract(sin(dot(cell, vec2(127.1, 311.7)) + seed) * 43758.5);
	vec2 off = fract(at) - (0.25 + 0.5 * vec2(fract(luck * 71.3), fract(luck * 193.7)));
	float big = fract(luck * 17.0);
	vec2 a = abs(off);
	float glint = exp(-dot(off, off) * 800.0) + (exp(-(a.x * 9.0 + a.y * 90.0)) + exp(-(a.y * 9.0 + a.x * 90.0))) * 0.45 * step(0.93, big);
	return glint * step(0.52, luck) * (0.65 + 0.35 * sin(TIME * (0.7 + luck * 2.2) + luck * 40.0)) * (0.35 + 0.8 * big * big);
}
vec3 northern(vec3 d, float bright) {
	float up = max(d.y, 0.0);
	vec3 c = vec3(0.0);
	float turn = atan(d.x, -d.z);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float sway = texture(drift, vec2(turn * 0.10 + f * 0.37 + TIME * 0.0035, f * 0.31 + TIME * 0.0022)).r - 0.5;
		float foot = 0.16 + f * 0.13 + sway * 0.55;
		float t = (up - foot) / (0.34 + f * 0.05);
		float curtain = smoothstep(0.0, 0.05, t) * exp(-max(t, 0.0) * 2.6);
		float fold = texture(drift, vec2(turn * 1.15 + sway * 2.4 + f * 0.5, 0.2 + f * 0.3 + TIME * 0.008)).g;
		float ray = texture(drift, vec2(turn * 4.6 + sway * 5.0, f * 0.7 + TIME * 0.015)).r;
		curtain *= smoothstep(0.32, 0.66, fold) * (0.45 + 0.9 * ray);
		vec3 low = mix(vec3(0.20, 1.0, 0.62), vec3(0.18, 0.82, 0.95), f * 0.5);
		vec3 high = mix(vec3(0.72, 0.34, 1.0), vec3(1.0, 0.42, 0.74), f * 0.5);
		c += mix(low, high, clamp(t * 1.5, 0.0, 1.0)) * curtain * (1.0 - f * 0.18);
	}
	return c * bright;
}
vec3 night_sky(vec3 d, float bright) {
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.035, 0.060, 0.165), vec3(0.004, 0.005, 0.034), pow(up, 0.42));
	float bank = dot(d, normalize(vec3(0.70, 0.30, 0.55)));
	float cloudy = texture(drift, vec2(atan(d.x, d.z) * 0.62, d.y * 0.9)).r * 0.6 + texture(drift, vec2(atan(d.x, d.z) * 1.6, d.y * 2.3)).g * 0.4;
	c += vec3(0.20, 0.22, 0.50) * exp(-bank * bank * 14.0) * smoothstep(0.32, 0.78, cloudy) * 0.55;
	return c + northern(d, bright) * 0.95;
}
"""
const SKY := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float much = 0.7;
uniform float dark = 0.0;
LIGHTS
void sky() {
	vec3 d = EYEDIR;
	d.y = abs(d.y);
	vec3 c = night_sky(d, much);
	float s = star(d, 90.0, 3.0) + star(d, 170.0, 9.0) * 0.8 + star(d, 300.0, 5.0) * (0.4 + dark);
	c += vec3(1.0, 0.97, 0.92) * s * (0.8 + 0.7 * dark) * smoothstep(0.0, 0.10, d.y);
	float moonward = dot(d, normalize(vec3(-0.55, 0.42, -0.72)));
	c += vec3(0.22, 0.26, 0.42) * pow(max(moonward, 0.0), 50.0) + vec3(0.95, 0.97, 1.0) * smoothstep(0.99885, 0.99915, moonward) * (1.0 - smoothstep(0.9990, 0.9996, dot(d, normalize(vec3(-0.515, 0.435, -0.735)))));
	COLOR = c;
}"""
const WATER := """shader_type spatial;
render_mode unshaded, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float much = 0.7;
varying vec3 lies;
LIGHTS
void vertex() { lies = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 look = normalize(lies - CAMERA_POSITION_WORLD);
	float away = distance(lies.xz, CAMERA_POSITION_WORLD.xz);
	vec2 stir = texture(drift, lies.xz * 0.045 + TIME * 0.010).rg + texture(drift, lies.zx * 0.13 - TIME * 0.016).gr - 1.0;
	stir *= 0.30 / (1.0 + away * 0.012);
	vec3 d = reflect(look, normalize(vec3(stir.x, 1.0, stir.y)));
	d.y = abs(d.y) + 0.004;
	d = normalize(d);
	float s = star(d, 90.0, 3.0) + star(d, 170.0, 9.0) * 0.8;
	float face = clamp(1.0 - abs(look.y), 0.0, 1.0);
	ALBEDO = night_sky(d, much) * mix(0.45, 0.98, pow(face, 2.5)) + vec3(1.0, 0.97, 0.92) * s * 0.5 + vec3(0.004, 0.020, 0.045);
}"""
## Pale stone that has the lights of the sky moving in it.
const STONE := """shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float much = 0.7;
varying vec3 at;
varying vec3 way;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float vein = texture(drift, vec2(at.x + at.y * 0.7, at.z - at.y * 0.4) * 0.11).r;
	float line = smoothstep(0.022, 0.0, abs(vein - 0.5)) * 0.6;
	float cloud = texture(drift, at.xz * 0.05 + at.y * 0.02).g;
	ALBEDO = c * (0.84 + 0.30 * cloud) + vec3(0.30, 0.34, 0.44) * line * 0.4;
	float sweep = texture(drift, vec2(at.x * 0.012 + TIME * 0.006, at.z * 0.012 - TIME * 0.004)).r;
	vec3 glow = mix(vec3(0.16, 0.90, 0.62), vec3(0.66, 0.34, 1.0), smoothstep(0.35, 0.65, sweep));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = glow * much * (0.035 + 0.10 * max(way.y, 0.0) * smoothstep(0.4, 0.7, sweep) + rim * 0.16) + vec3(0.6, 0.8, 1.0) * line * 0.05;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}"""
const PANES := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float lit = 0.35;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 spot(vec2 c) { return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5); }
void fragment() {
	vec2 q = vec2(UV.x * 5.0, UV.y * 13.0);
	vec2 cell = floor(q);
	vec2 near = vec2(9.0);
	vec2 who = vec2(0.0);
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 c = cell + vec2(float(x), float(y));
		float d = length(c + 0.2 + 0.6 * spot(c) - q);
		if (d < near.x) { near.y = near.x; near.x = d; who = c; } else if (d < near.y) { near.y = d; }
	} }
	float luck = spot(who + 7.0).x;
	float lead = smoothstep(0.05, 0.10, near.y - near.x);
	vec2 m = (UV - vec2(0.5, 0.30)) * vec2(1.0, 1.6);
	float moon = smoothstep(0.30, 0.285, length(m)) * smoothstep(0.235, 0.25, length(m - vec2(0.10, -0.04)));
	vec3 c = mix(mix(vec3(0.10, 0.16, 0.52), vec3(0.36, 0.20, 0.72), luck), mix(vec3(0.10, 0.62, 0.66), vec3(0.92, 0.46, 0.76), luck), smoothstep(0.35, 1.0, UV.y + (luck - 0.5) * 0.7));
	c = mix(c, vec3(1.0, 0.93, 0.72), moon);
	float breath = 0.85 + 0.15 * sin(TIME * 0.7 + at.x * 0.4 + luck * 6.0);
	ALBEDO = mix(vec3(0.02, 0.02, 0.05), c * (0.30 + lit * 1.5) * breath, lead);
	ALPHA = 0.90;
}"""
const CLOTH := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float shift = 0.0;
uniform float hang = 0.0;
uniform float come = 1.0;
void vertex() {
	float loose = mix(0.10, 0.75 * UV.y + 0.15, hang);
	VERTEX += NORMAL * sin(TIME * 1.1 + VERTEX.y * 0.55 + shift * 9.0) * loose + vec3(cos(TIME * 0.8 + VERTEX.y * 0.4 + shift * 5.0) * 0.5 * hang * UV.y, 0.0, 0.0);
}
void fragment() {
	float ray = texture(drift, vec2(UV.x * 0.9 + shift + sin(UV.y * 3.0 + TIME * 0.2) * 0.1, TIME * 0.02 + shift)).r;
	float fold = texture(drift, vec2(UV.x * 0.4 + shift, UV.y * 0.3 - TIME * 0.03)).g;
	vec3 c = mix(vec3(0.22, 1.0, 0.66), vec3(0.76, 0.40, 1.0), clamp(1.15 - UV.y + (fold - 0.5) * 0.8 + sin(shift * 9.0) * 0.2, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.55, 0.80), smoothstep(0.6, 0.9, fold));
	float edge = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	float top = mix(1.0, smoothstep(0.0, 0.35, UV.y), hang);
	ALBEDO = c * (0.25 + 1.9 * ray * ray) * edge * top * come;
}"""
const FLOOR := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float awake = 0.15;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float r = length(at.xz);
	float a = atan(at.z, at.x);
	float petals = abs(cos(a * 8.0 + sin(r * 0.6 - TIME * 0.15) * 0.6));
	float rose = smoothstep(0.05, 0.0, abs(r - 5.0 - petals * 5.4)) + smoothstep(0.05, 0.0, abs(r - 2.0 - abs(cos(a * 5.0)) * 2.2));
	float rings = smoothstep(0.05, 0.0, abs(r - 12.9)) + smoothstep(0.04, 0.0, abs(r - 12.4)) + smoothstep(0.04, 0.0, abs(r - 4.6));
	float deep = texture(drift, at.xz * 0.035 + TIME * 0.006).r;
	vec3 glow = mix(vec3(0.14, 0.82, 0.62), vec3(0.62, 0.34, 1.0), smoothstep(0.22, 0.78, deep));
	vec3 c = vec3(0.010, 0.018, 0.060) + glow * (0.02 + awake * 0.22) * smoothstep(0.25, 0.85, deep);
	c += mix(vec3(0.55, 0.65, 1.0), vec3(1.0, 0.88, 0.70), 0.5 + 0.5 * sin(a * 3.0 + TIME * 0.3)) * (rose + rings) * (0.12 + 0.85 * awake);
	vec2 q = at.xz * 2.4;
	float luck = fract(sin(dot(floor(q), vec2(127.1, 311.7))) * 43758.5);
	c += vec3(1.0, 0.95, 0.85) * smoothstep(0.09, 0.0, length(fract(q) - 0.5)) * step(0.90, luck) * (0.4 + 0.6 * sin(TIME * (1.0 + luck) + luck * 40.0)) * (0.3 + awake);
	ALBEDO = c + glow * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.18;
}"""
const CHART := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at.xz / 5.4;
	vec3 c = mix(vec3(0.05, 0.07, 0.22), vec3(0.10, 0.13, 0.34), texture(drift, p * 0.6).r);
	float r = length(p);
	c += vec3(0.6, 0.7, 1.0) * (smoothstep(0.008, 0.0, abs(r - 0.95)) + smoothstep(0.006, 0.0, abs(r - 0.6)) + smoothstep(0.006, 0.0, abs(r - 0.3))) * 0.5;
	vec2 aim = vec2(0.12, -0.10);
	for (int i = 0; i < 9; i++) {
		float a = float(i) * 0.698 + 0.3;
		vec2 isle = vec2(cos(a), sin(a)) * (0.52 + 0.26 * fract(sin(float(i) * 12.9) * 43.7));
		vec2 d = p - isle;
		c = mix(c, vec3(0.72, 0.88, 0.80), smoothstep(0.052, 0.044, length(d * vec2(1.0, 1.3))));
		vec2 to = normalize(aim - isle);
		float along = dot(d, to);
		float off = abs(dot(d, vec2(-to.y, to.x)));
		float run = fract(along * 6.0 - TIME * 0.35);
		c += vec3(1.0, 0.82, 0.48) * smoothstep(0.008, 0.002, off) * step(0.06, along) * step(along, length(aim - isle) - 0.05) * (0.25 + 0.9 * smoothstep(0.7, 1.0, run));
	}
	float hole = length(p - aim);
	c = mix(c, vec3(0.42, 0.44, 0.58), smoothstep(0.060, 0.050, hole));
	c += vec3(1.0, 0.9, 0.7) * smoothstep(0.012, 0.0, abs(hole - 0.056)) * (0.6 + 0.4 * sin(TIME * 1.4));
	ALBEDO = c;
}"""
const SHAPE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.5)) * vec2(1.5, 2.3);
	float head = length(p - vec2(0.0, -0.62)) - 0.16;
	float body = max(abs(p.x) - 0.10 - 0.34 * smoothstep(-0.5, 1.0, p.y), max(-0.42 - p.y, p.y - 0.95));
	float d = min(head, body);
	float line = exp(-abs(d) * 34.0) + 0.22 * smoothstep(0.02, -0.08, d);
	ALBEDO = vec3(0.66, 0.86, 1.0) * line * (0.6 + 0.4 * sin(UV.y * 22.0 - TIME * 2.0)) * 0.75;
}"""


static func paint(code: String, noise: Texture2D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code.replace("LIGHTS", LIGHTS)
	mat.set_shader_parameter("drift", noise)
	return mat
