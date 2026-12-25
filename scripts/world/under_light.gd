class_name UnderLight
extends RefCounted
## The shaders of the green country in the west: its sky, with heaped cloud all round (`late` turns the
## afternoon to evening), the ground, stone that has been rained on for a very long time, the sea, water
## coming down, mist, and white-and-gold plate that nobody there knows how to make.

const SKY := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float late = 0.0;
LIGHTS
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 sunward = normalize(vec3(-0.60, mix(0.62, 0.12, late), 0.50));
	float near = max(dot(d, sunward), 0.0);
	vec3 day = mix(vec3(0.80, 0.90, 0.95), vec3(0.42, 0.68, 0.94), smoothstep(0.0, 0.26, up));
	day = mix(day, vec3(0.13, 0.36, 0.78), smoothstep(0.18, 0.95, up));
	vec3 eve = mix(vec3(1.0, 0.66, 0.46), vec3(0.88, 0.50, 0.60), smoothstep(0.0, 0.15, up));
	eve = mix(eve, vec3(0.30, 0.28, 0.62), smoothstep(0.10, 0.45, up));
	eve = mix(eve, vec3(0.06, 0.08, 0.28), smoothstep(0.36, 1.0, up));
	vec3 c = mix(day, eve, late);
	c += vec3(1.0, 0.86, 0.62) * (pow(near, 5.0) * 0.20 + pow(near, 70.0) * 0.45) + vec3(1.0, 0.95, 0.85) * smoothstep(0.9988, 0.9993, near) * 2.0;
	float turn = atan(d.x, d.z) / 6.2832;
	float big = texture(drift, vec2(turn * 3.0 + TIME * 0.0004, up * 1.5 + 0.2)).r * 0.58 + texture(drift, vec2(turn * 8.0 + TIME * 0.0007, up * 4.2)).g * 0.30 + texture(drift, vec2(turn * 23.0, up * 11.0)).r * 0.12;
	float edge = mix(0.40, 0.70, smoothstep(0.02, 0.44, up));
	float cloud = smoothstep(edge, edge + 0.10, big);
	float lit = clamp((big - edge) * 3.2 + 0.32 + (d.y - 0.12) * 0.6, 0.0, 1.0);
	vec3 white = mix(mix(vec3(0.66, 0.75, 0.86), vec3(1.0, 0.99, 0.96), lit), mix(vec3(0.44, 0.34, 0.56), vec3(1.0, 0.72, 0.58), lit), late);
	white += vec3(1.0, 0.8, 0.5) * pow(near, 8.0) * 0.25;
	c = mix(c, white, cloud * 0.94);
	float s = star(d, 90.0, 3.0) + star(d, 170.0, 9.0) * 0.8;
	c += vec3(1.0, 0.97, 0.92) * s * late * smoothstep(0.22, 0.6, up) * (1.0 - cloud);
	vec3 haze = mix(vec3(0.70, 0.84, 0.91), vec3(1.0, 0.67, 0.52), late);
	COLOR = mix(c, haze, smoothstep(0.045, -0.01, d.y) * 0.95);
}"""

const LAND := """shader_type spatial;
render_mode diffuse_burley;
#include "res://scripts/world/rock.gdshaderinc"
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	float a = texture(drift, p.xz * 0.011).r;
	float b = texture(drift, p.xz * 0.073).g;
	float fine = texture(drift, p.xz * 0.31).r;
	vec3 nn = normalize(n);
	vec3 w = stone_sides(nn);
	vec4 cut = nn.y < 0.93 ? stone_at(p * vec3(0.055, 0.036, 0.055), w) : vec4(0.0, 0.0, 0.0, 0.6);
	float face = b * 0.45 + cut.w * 0.5;
	float crack = cut.w * 0.75 + fine * 0.2 - 0.1;
	float band = sin(p.y * 0.62 + a * 7.0 + face * 4.0) * 0.5 + 0.5;
	vec3 rock = mix(vec3(0.20, 0.19, 0.17), vec3(0.47, 0.42, 0.34), clamp(face * 0.9 + band * 0.25 - 0.15, 0.0, 1.0));
	rock *= 0.55 + 0.75 * smoothstep(0.25, 0.65, crack);
	vec3 green = mix(vec3(0.060, 0.155, 0.030), vec3(0.20, 0.34, 0.060), clamp(a * 0.8 + b * 0.6 - 0.2, 0.0, 1.0));
	green = mix(green, vec3(0.32, 0.36, 0.10), smoothstep(0.62, 0.80, fine * 0.5 + b * 0.5) * 0.5);
	green *= 0.72 + fine * 0.5;
	vec3 moss = vec3(0.075, 0.17, 0.035) * (0.6 + crack * 0.9);
	rock = mix(rock, moss, smoothstep(0.42, 0.66, face * 0.5 + b * 0.5 + n.y * 0.30));
	float flat_ = smoothstep(0.56, 0.78, n.y + (b - 0.5) * 0.25);
	vec3 c = mix(rock, green, flat_);
	float shore = smoothstep(5.2, 2.4, p.y + (b - 0.5) * 3.0);
	vec3 sand = mix(vec3(0.62, 0.50, 0.33), vec3(0.80, 0.69, 0.48), fine);
	c = mix(c, sand, shore * smoothstep(0.45, 0.8, n.y));
	c *= mix(1.0, 0.55, smoothstep(1.0, 0.1, p.y));
	ALBEDO = c;
	nn = normalize(nn - cut.xyz * 1.7 * (1.0 - flat_));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = mix(0.95, 0.45, smoothstep(0.9, 0.1, p.y));
	SPECULAR = 0.2;
}"""

const STONE := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
#include "res://scripts/world/rock.gdshaderinc"
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float awake = 0.0;
uniform float green = 1.0;
varying vec3 p;
varying vec3 way;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = FRONT_FACING ? way : -way;
	vec3 side = abs(n);
	vec2 flat_at = vec2(p.x * side.z + p.z * side.x, p.y);
	float a = texture(drift, p.xz * 0.013 + p.y * 0.007).r;
	float run = texture(drift, vec2(flat_at.x * 0.16, p.y * 0.010)).g;
	vec4 cut = stone_near(p * 0.17, stone_sides(n));
	float fine = cut.w;
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (0.42 + 0.95 * smoothstep(0.2, 0.95, fine));
	c *= mix(1.0, 0.62, smoothstep(0.50, 0.74, run) * (1.0 - side.y));
	float moss = smoothstep(0.50, 0.72, a * 0.45 + run * 0.35 + fine * 0.2 + n.y * 0.42) * green;
	c = mix(c, mix(vec3(0.050, 0.115, 0.028), vec3(0.17, 0.27, 0.055), fine), moss * 0.92);
	ALBEDO = c;
	float vein = smoothstep(0.90, 1.0, sin(p.y * 2.1 + sin(p.x * 0.8) * 2.0 + sin(p.z * 0.7) * 2.0));
	EMISSION = vec3(0.45, 0.85, 1.0) * awake * (vein * 1.1 + 0.10) * (1.0 - moss * 0.6);
	n = normalize(n - cut.xyz * 0.9 * smoothstep(160.0, 40.0, -VERTEX.z));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}"""

const PLATE := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float awake = 0.0;
varying vec3 p;
varying vec3 at;
varying vec3 way;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; at = VERTEX; way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	float gold = step(dye.b * 1.9, dye.r);
	float a = texture(drift, p.xz * 0.021 + p.y * 0.013).r;
	float fine = texture(drift, vec2(at.x * 0.09, at.y * 0.16 + at.z * 0.12)).g;
	float run = texture(drift, vec2((p.x + p.z) * 0.12, p.y * 0.012)).r;
	vec3 face = FRONT_FACING ? way : -way;
	vec3 c = dye * (0.78 + 0.34 * fine);
	c = mix(c, mix(c * vec3(0.60, 0.62, 0.78), vec3(0.10, 0.20, 0.16), smoothstep(0.52, 0.72, a * 0.5 + run * 0.5)), gold * (0.45 + 0.4 * fine));
	c = mix(c, c * vec3(0.52, 0.45, 0.36), smoothstep(0.50, 0.72, run) * 0.75);
	float seam = smoothstep(0.955, 0.985, abs(fract(at.x * 0.25) * 2.0 - 1.0));
	c *= 1.0 - seam * 0.45 * (1.0 - gold);
	float moss = smoothstep(0.52, 0.70, a * 0.42 + fine * 0.30 + max(face.y, -0.2) * 0.48);
	c = mix(c, mix(vec3(0.055, 0.12, 0.028), vec3(0.19, 0.29, 0.06), fine), moss * 0.95);
	if (!FRONT_FACING) { c *= vec3(0.50, 0.46, 0.44); }
	ALBEDO = c;
	METALLIC = 0.35 * gold * (1.0 - moss);
	ROUGHNESS = mix(0.42, 0.95, max(moss, 1.0 - fine));
	EMISSION = vec3(1.0, 0.80, 0.48) * awake * (gold * 0.35 + seam * 0.9) * (1.0 - moss);
}"""

const SEA := """shader_type spatial;
render_mode diffuse_burley, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform sampler2D bed : filter_linear, repeat_disable;
uniform float across = 1400.0;
uniform float late = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = p.xz / across + 0.5;
	float deep = (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) ? -texture(bed, uv).r : 14.0;
	float w1 = texture(drift, p.xz * 0.021 + vec2(TIME * 0.006, TIME * 0.004)).r;
	float w2 = texture(drift, p.xz * 0.067 - vec2(TIME * 0.010, -TIME * 0.007)).g;
	float w3 = texture(drift, p.xz * 0.0045 + TIME * 0.001).r;
	float e = 0.35;
	float hx = texture(drift, (p.xz + vec2(e, 0.0)) * 0.067 - vec2(TIME * 0.010, -TIME * 0.007)).g - w2;
	float hz = texture(drift, (p.xz + vec2(0.0, e)) * 0.067 - vec2(TIME * 0.010, -TIME * 0.007)).g - w2;
	float away = length(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(p, 1.0)).xyz);
	vec3 nw = normalize(vec3(-hx * 2.4, 1.0, -hz * 2.4));
	nw = normalize(mix(nw, vec3(0.0, 1.0, 0.0), smoothstep(60.0, 420.0, away)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 c = mix(vec3(0.17, 0.62, 0.56), vec3(0.020, 0.27, 0.34), smoothstep(0.3, 6.0, deep));
	c = mix(c, vec3(0.012, 0.105, 0.21), smoothstep(5.0, 13.5, deep));
	c *= 0.80 + 0.40 * w3;
	c = mix(c, c * vec3(0.95, 0.62, 0.72), late * 0.6);
	float foam = smoothstep(0.55, 0.0, abs(deep - 0.55 - 0.5 * sin(TIME * 0.5 + w3 * 9.0)) - w1 * 0.4) * step(0.02, deep);
	foam = max(foam, smoothstep(0.71, 0.78, w1 * 0.5 + w2 * 0.5) * 0.35);
	ALBEDO = mix(c, vec3(0.92, 0.97, 0.97), clamp(foam, 0.0, 1.0) * 0.8);
	ROUGHNESS = mix(0.10, 0.6, foam);
	SPECULAR = 0.55;
	float gone = smoothstep(250.0, 2300.0, away);
	ALBEDO *= 1.0 - gone;
	SPECULAR *= 1.0 - gone;
	vec3 haze = mix(vec3(0.62, 0.79, 0.88), vec3(1.0, 0.66, 0.52), late);
	EMISSION = c * 0.12 + haze * gone;
}"""

const FALL := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float late = 0.0;
void fragment() {
	float a = texture(drift, vec2(UV.x * 0.55 + UV2.x, UV.y * 0.030 - TIME * 0.16)).r;
	float b = texture(drift, vec2(UV.x * 1.60 + 0.3 + UV2.x, UV.y * 0.055 - TIME * 0.27)).g;
	float line = a * 0.55 + b * 0.55;
	float side = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	vec3 c = mix(vec3(0.46, 0.68, 0.76), vec3(0.97, 0.99, 1.0), smoothstep(0.38, 0.66, line));
	ALBEDO = mix(c, c * vec3(1.0, 0.76, 0.72), late);
	ALPHA = clamp(smoothstep(0.26, 0.52, line + side * 0.24 - 0.10) * side, 0.0, 0.95);
}"""

## A soft bank of it, always turned to whoever looks. Custom: how solid, luck.
const MIST := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform float late = 0.0;
uniform float much = 1.0;
varying flat vec4 kind;
varying float away;
void vertex() {
	kind = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 big = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 to = normalize(vec3(CAMERA_POSITION_WORLD.x - at.x, 0.0, CAMERA_POSITION_WORLD.z - at.z) + vec3(0.001));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	vec3 seen = at + right * VERTEX.x * big.x + vec3(0.0, 1.0, 0.0) * VERTEX.y * big.y;
	vec4 view = VIEW_MATRIX * vec4(seen, 1.0);
	away = -view.z;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float cloud = texture(drift, UV * vec2(0.7, 0.35) + vec2(kind.g * 3.0 + TIME * 0.004, kind.g)).r * 0.65 + texture(drift, UV * vec2(1.7, 0.8) - vec2(TIME * 0.006, kind.g * 5.0)).g * 0.35;
	float a = smoothstep(1.0, 0.15, length(q * vec2(1.0, 1.05))) * smoothstep(0.22, 0.70, cloud);
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float behind = -view.z / view.w;
	a *= smoothstep(0.0, 26.0, behind - away) * smoothstep(12.0, 70.0, away);
	ALBEDO = mix(vec3(0.80, 0.90, 0.95), vec3(1.0, 0.70, 0.60), late);
	ALPHA = a * kind.r * much;
}"""

## The cloud that doesn't go where the others go. Custom: nothing, luck.
const HEAP := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float late = 0.0;
uniform float lamps = 0.0;
varying vec3 way;
varying vec3 lies;
varying vec4 kind;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = INSTANCE_CUSTOM;
	lies = at;
	VERTEX *= 0.76 + texture(drift, vec2(at.x + at.z * 0.6, at.y * 1.3 + at.z * 0.5) * 0.0050 + kind.g).r * 0.55;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float bump = texture(drift, vec2(lies.x + lies.z * 0.6, lies.y * 1.3) * 0.0060 + kind.g).r * 0.6 + texture(drift, vec2(lies.x - lies.z, lies.y * 1.4) * 0.017).g * 0.4;
	vec3 nn = normalize(way + vec3(0.0, (bump - 0.5) * 1.8, 0.0));
	float lit = smoothstep(-0.4, 0.8, dot(nn, normalize(vec3(-0.45, 0.66, 0.30))) + (bump - 0.5) * 0.9);
	vec3 day = mix(vec3(0.66, 0.76, 0.87), vec3(1.0, 0.99, 0.95), lit);
	vec3 eve = mix(vec3(0.42, 0.34, 0.58), vec3(1.0, 0.74, 0.62), lit);
	ALBEDO = mix(day, eve, late) * (1.0 - 0.34 * lamps * late) + vec3(1.0, 0.60, 0.26) * lamps * (1.0 - lit) * 0.22;
}"""

## Somebody's lamp, in a window that one can't see. Custom: when it's lit.
const LAMP := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float lamps = 0.0;
varying float on;
void vertex() {
	on = smoothstep(INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.r + 0.04, lamps * 1.05);
	VERTEX *= on;
}
void fragment() { ALBEDO = vec3(1.0, 0.70, 0.28) * 1.35 * on; }"""

const SPIRE := """shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform float late = 0.0;
uniform float lamps = 0.0;
varying vec3 at;
varying vec3 n;
void vertex() { at = VERTEX; n = NORMAL; }
void fragment() {
	float lit = smoothstep(-0.5, 0.9, dot(n, normalize(vec3(-0.45, 0.5, 0.5))));
	vec3 day = mix(vec3(0.70, 0.79, 0.88), COLOR.rgb, 0.35 + lit * 0.5);
	vec3 eve = mix(vec3(0.52, 0.40, 0.60), COLOR.rgb * vec3(1.0, 0.80, 0.70), 0.25 + lit * 0.5);
	vec2 cell = vec2(atan(n.x, n.z) * 2.6, at.y * 0.13);
	float luck = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5);
	vec2 q = fract(cell) - 0.5;
	float pane = step(abs(q.x), 0.16) * step(abs(q.y), 0.26) * step(luck, lamps * 0.8) * step(abs(n.y), 0.6);
	ALBEDO = mix(day, eve, late) + vec3(1.0, 0.78, 0.42) * pane * 1.6;
}"""


static func paint(code: String, noise: Texture2D) -> ShaderMaterial:
	return StarLight.paint(code, noise)
