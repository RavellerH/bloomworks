shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec4 shallow : source_color = vec4(0.66, 0.91, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.38, 0.64, 0.88, 1.0);
uniform float fall = 0.0;
uniform float foam = 0.55;

varying vec3 world_position;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p + 4096.0));
	uint n = cell.x * 1597334677u + cell.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fall > 0.5) {
		float s = noise(vec2(UV.x * 48.0, UV.y * 4.0 - TIME * 3.0)) * 0.6 + noise(vec2(UV.x * 96.0 + 7.0, UV.y * 7.0 - TIME * 4.4)) * 0.4;
		float streak = smoothstep(0.42, 0.8, s);
		ALBEDO = mix(shallow.rgb, vec3(0.97, 1.0, 1.0), streak);
		ALPHA = (0.22 + streak * 0.6) * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.85, UV.y);
		EMISSION = vec3(0.12) * streak;
	} else {
		vec2 p = world_position.xz;
		float n = noise(p * 1.7 + vec2(TIME * 0.35, TIME * 0.2)) * 0.6 + noise(p * 4.4 - vec2(TIME * 0.5, -TIME * 0.3)) * 0.4;
		float ripple = smoothstep(0.6, 0.66, n) - smoothstep(0.7, 0.78, n);
		ALBEDO = mix(mix(deep.rgb, shallow.rgb, n), vec3(1.0), ripple * foam);
		ALPHA = 0.84;
		ROUGHNESS = 0.1;
		SPECULAR = 0.6;
		EMISSION = shallow.rgb * 0.06;
	}
}
