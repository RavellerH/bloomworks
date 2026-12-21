shader_type spatial;
render_mode diffuse_burley;

varying vec2 path_position;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p));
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
	path_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float soil = noise(path_position * 0.86) * 0.62 + noise(path_position * 6.1) * 0.38;
	vec3 color = mix(vec3(0.30, 0.193, 0.120), vec3(0.50, 0.363, 0.218), soil);
	float edge = abs(path_position.x) + (noise(path_position * 2.7) - 0.5) * 0.62;
	if (edge > 2.41 || path_position.y > 1.85 + soil * 0.30) {
		discard;
	}
	vec2 grid = path_position * 6.7;
	vec2 cell = floor(grid);
	float seed = hash(cell);
	vec2 local = fract(grid) - vec2(0.26 + seed * 0.41, 0.26 + hash(cell + 14.0) * 0.41);
	float stone = (1.0 - smoothstep(0.085, 0.135, length(local * vec2(1.0, 1.6)))) * step(0.79, seed);
	color = mix(color, vec3(0.42, 0.39, 0.32), stone * 0.68);
	ALBEDO = mix(color, vec3(0.20, 0.315, 0.107), smoothstep(1.93, 2.41, edge) * 0.84);
	ROUGHNESS = 0.95;
}
