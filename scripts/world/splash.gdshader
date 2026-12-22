shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Where the rain lands: little rings that open and fade on the first solid thing under the sky.

uniform sampler2D roofs : filter_nearest, repeat_enable, hint_default_black;
uniform float amount = 1.0;
uniform vec4 tint : source_color = vec4(0.9, 0.96, 1.0, 0.5);
varying float age;
varying float shown;

float hash(uint n) {
	n = (n ^ 61u) ^ (n >> 16u);
	n *= 9u;
	n = n ^ (n >> 4u);
	n *= 668265261u;
	n = n ^ (n >> 15u);
	return float(n & 65535u) / 65535.0;
}

void vertex() {
	uint id = uint(INSTANCE_ID);
	float turn = TIME / 0.55 + hash(id * 3u);
	uint round_no = uint(floor(turn)) * 977u + id * 13u;
	age = fract(turn);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 at = vec2(hash(round_no), hash(round_no + 5u)) * 24.0;
	at = eye.xz + (fract((at - eye.xz) / 24.0) - 0.5) * 24.0;
	float y = texture(roofs, at / 24.0).r;
	shown = step(hash(id * 3u + 1u), amount) * step(abs(y - eye.y), 14.0) * smoothstep(12.0, 8.0, distance(at, eye.xz));
	float r = mix(0.03, 0.17, sqrt(age)) * shown;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at.x + VERTEX.x * r * 2.0, y + 0.03, at.y + VERTEX.y * r * 2.0, 1.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(1.0, 0.86, d) * smoothstep(0.55, 0.8, d) * (1.0 - age) * shown;
}
