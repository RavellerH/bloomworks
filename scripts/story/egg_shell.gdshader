shader_type spatial;
// A shell with someone in it: mother-of-pearl, freckled in drifts of blue, rose and cream with fine specks
// over them, and warm where the light inside comes through.

uniform vec3 ground : source_color = vec3(0.81, 0.90, 0.95);
uniform float warm = 0.5;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// How far inside a freckle this is, and which one.
vec2 freckle(vec3 p) {
	vec3 cell = floor(p - 0.5);
	float best = 9.0;
	float who = 0.0;
	for (int x = 0; x <= 1; x++) for (int y = 0; y <= 1; y++) for (int z = 0; z <= 1; z++) {
		vec3 c = cell + vec3(float(x), float(y), float(z));
		vec3 o = 0.22 + 0.56 * vec3(hash(c), hash(c + 17.3), hash(c + 41.7));
		float d = length(p - c - o) - (0.04 + 0.32 * hash(c + 5.1));
		if (d < best) { best = d; who = hash(c + 91.0); }
	}
	return vec2(best, who);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float cloud = noise(at * 3.7);
	vec3 p = at + (noise(at * 9.0) - 0.5) * 0.10;
	vec2 big = freckle(p * 4.6);
	vec3 dye = big.y < 0.40 ? vec3(0.27, 0.44, 0.74) : (big.y < 0.74 ? vec3(0.94, 0.46, 0.62) : vec3(0.96, 0.80, 0.42));
	vec3 c = ground * (0.93 + 0.12 * cloud);
	float in_ = smoothstep(0.03, -0.05, big.x);
	c = mix(c, dye, in_ * 0.76);
	c = mix(c, dye * 0.75, smoothstep(0.045, 0.0, abs(big.x + 0.02)) * 0.35);
	c = mix(c, vec3(0.26, 0.26, 0.42), smoothstep(0.80, 0.87, noise(at * 30.0)) * 0.55);
	vec3 film = 0.5 + 0.5 * cos(6.283 * (ndv * 0.9 + cloud * 0.4 + vec3(0.0, 0.33, 0.62)));
	c = mix(c, c * (0.72 + 0.56 * film), 0.42 * (1.0 - in_ * 0.5));
	float pore = noise(at * 85.0);
	ALBEDO = c * (0.95 + 0.08 * pore);
	ROUGHNESS = 0.30 + 0.14 * pore;
	SPECULAR = 0.6;
	float heart = smoothstep(0.75, 0.0, length(at - vec3(0.0, 0.62, 0.0)) - 0.10 + 0.18 * cloud);
	EMISSION = vec3(1.0, 0.66, 0.36) * warm * (0.10 + 0.34 * heart) * (0.55 + 0.45 * ndv) + film * pow(1.0 - ndv, 3.0) * 0.20;
}
