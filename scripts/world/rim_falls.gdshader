shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The sea, going over the rim: long threads of white in green water, and all white further down.

uniform vec4 light : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec4 water : source_color = vec4(0.22, 0.55, 0.62, 1.0);
uniform vec4 horizon : source_color = vec4(0.75, 0.85, 0.89, 1.0);
varying float away;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p + 8192.0));
	uint n = cell.x * 1597334677u + cell.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	away = length((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
}

void fragment() {
	vec2 p = vec2(UV.x * 5150.0, sqrt(UV.y) * 9.0 - TIME * 0.9);
	float thread = noise(p * vec2(0.55, 0.8)) * 0.5 + noise(p * vec2(1.7, 0.5)) * 0.3 + noise(p * vec2(0.09, 0.6)) * 0.4;
	float white = smoothstep(0.42, 0.78, thread + UV.y * 0.75);
	vec3 col = mix(water.rgb * light.rgb, light.rgb, mix(white, 0.55 + UV.y * 0.4, smoothstep(250.0, 900.0, away)));
	ALBEDO = mix(col, horizon.rgb, smoothstep(300.0, 1900.0, away) * 0.75);
}
