shader_type spatial;
// A coal that's still alive under its ash.
varying vec3 at;
float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { at = VERTEX; }
void fragment() {
	float n = noise(at * 26.0) * 0.6 + noise(at * 60.0) * 0.4;
	float crack = 1.0 - smoothstep(0.0, 0.07, abs(n - 0.5));
	float breath = 0.72 + 0.28 * sin(TIME * 1.3 + at.x * 5.0 + at.z * 7.0);
	ALBEDO = mix(vec3(0.035, 0.025, 0.03), vec3(0.16, 0.13, 0.13), smoothstep(0.58, 0.85, n));
	EMISSION = (vec3(1.0, 0.34, 0.09) * crack * 1.6 + vec3(0.9, 0.16, 0.03) * 0.16) * breath;
	ROUGHNESS = 0.95;
}
