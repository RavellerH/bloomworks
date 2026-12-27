shader_type spatial;
render_mode cull_disabled;
// Moonwell's blue cloth: a gold hem, a star in a crescent sewn on it, and a little wind.
// UV is in metres: from the middle and down from the rod; for a pennant, out from its pole and down.

uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool pennant = false;
uniform vec3 blue : source_color = vec3(0.16, 0.235, 0.52);
uniform vec3 gold : source_color = vec3(0.82, 0.62, 0.27);

varying float fold;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float free = pennant ? UV.x : UV.y / 2.7;
	float along = pennant ? UV.x * 5.0 : UV.y * 1.7 + UV.x * 1.3;
	float t = TIME * (pennant ? 3.1 : 1.25) + at.x * 0.7 + at.z * 0.5 - along;
	float push = (sin(t) + 0.45 * sin(t * 1.9 + 1.0)) * free * (pennant ? 0.10 : 0.055);
	VERTEX += NORMAL * push;
	fold = cos(t) * free;
}

float star(vec2 p, float big, float small, float points) {
	float a = atan(p.x, p.y);
	float step_a = PI / points;
	float k = abs(mod(a + step_a, 2.0 * step_a) - step_a);
	vec2 q = length(p) * vec2(sin(k), cos(k));
	vec2 tip = vec2(0.0, big);
	vec2 dip = small * vec2(sin(step_a), cos(step_a));
	vec2 e = dip - tip;
	return ((q.x - tip.x) * e.y - (q.y - tip.y) * e.x) / length(e);
}

void fragment() {
	float w = max(fwidth(UV.x), fwidth(UV.y)) + 0.0015;
	float sewn = 0.0;
	if (pennant) {
		float edge = min(UV.y, 0.5 - UV.y) - UV.x * 0.02;
		sewn = 1.0 - smoothstep(0.045 - w, 0.045 + w, edge);
	} else {
		vec2 p = vec2(UV.x, UV.y - 1.02);
		float tip = (2.72 - UV.y) * 0.77 - abs(UV.x) * 0.64;
		float edge = min(min(0.6 - abs(UV.x), tip), UV.y);
		float hem = max(smoothstep(0.035 - w, 0.035 + w, edge) * (1.0 - smoothstep(0.085 - w, 0.085 + w, edge)), smoothstep(0.112 - w, 0.112 + w, edge) * (1.0 - smoothstep(0.124 - w, 0.124 + w, edge)));
		float rays = max(star(p + vec2(0.0, 0.04), 0.25, 0.085, 4.0), star(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (p + vec2(0.0, 0.04)), 0.165, 0.085, 4.0));
		float moon = min(0.36 - length(p), length(p + vec2(0.0, 0.115)) - 0.315);
		float drop = max(star(vec2(p.x, p.y - 0.72), 0.10, 0.035, 4.0), max(star(vec2(abs(p.x) - 0.24, p.y - 0.60), 0.055, 0.02, 4.0), star(vec2(abs(p.x) - 0.36, p.y + 0.62), 0.055, 0.02, 4.0)));
		sewn = max(hem, smoothstep(-w, w, max(max(rays, moon), drop)));
	}
	vec4 g = texture(grain, UV * 2.2);
	float thread = 0.88 + 0.12 * sin((UV.x + UV.y) * 260.0) * (1.0 - smoothstep(0.002, 0.010, w));
	vec3 cloth = blue * mix(0.78, 1.18, g.a);
	ALBEDO = mix(cloth, gold * thread * mix(0.85, 1.1, g.a), sewn) * (1.0 + 0.16 * fold);
	ROUGHNESS = mix(0.95, 0.5, sewn);
	SPECULAR = mix(0.12, 0.5, sewn);
	METALLIC = 0.25 * sewn;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
