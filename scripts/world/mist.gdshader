shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Soft camera-facing cloud puffs: drift slowly, melt into the ground they touch, and thin out
// near the camera so flying through one never hides the view.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 light : source_color = vec4(1.0, 0.97, 0.93, 1.0);
uniform vec4 shade : source_color = vec4(0.68, 0.78, 0.88, 1.0);
uniform float thin = 1.0;
varying float seed;
varying float strength;
varying float stays;      // 1: a cloud that never leaves its place, and is thick from close by, too

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 4096) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	strength = INSTANCE_CUSTOM.y;
	stays = INSTANCE_CUSTOM.z;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec4 centre = MODEL_MATRIX[3];
	centre.x += sin(TIME * 0.025 + seed * 40.0) * mix(14.0, 0.6, stays);
	centre.y += sin(TIME * 0.06 + seed * 17.0) * mix(1.2, 0.2, stays);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], centre);
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (dot(p, p) > 1.0) {
		discard;
	}
	vec2 q = UV * vec2(5.0, 2.6) + seed * 50.0 + vec2(TIME * 0.02, 0.0);
	float n = noise(q) * 0.65 + noise(q * 2.7) * 0.35;
	float a = smoothstep(0.05, 0.75, 1.0 - length(p) + (n - 0.5) * 0.9) * smoothstep(1.0, 0.7, length(p));
	float depth = texture(depth_tex, SCREEN_UV).x;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	a *= smoothstep(0.0, mix(14.0, 0.7, stays), gap) * smoothstep(mix(12.0, 1.0, stays), mix(60.0, 6.0, stays), -VERTEX.z);
	ALBEDO = mix(shade.rgb, light.rgb, smoothstep(0.85, 0.2, UV.y + (0.5 - n) * 0.5));
	ALPHA = a * strength * thin;
}
