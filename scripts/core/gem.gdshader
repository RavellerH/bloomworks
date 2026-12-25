shader_type spatial;
// Grown crystal: clear at the point and milky at the root, with veils and cracks that lie inside it and
// shift as you walk round. Nothing is see-through, so it costs no more than stone does.

uniform vec3 tint : source_color = vec3(0.6, 0.9, 1.0);
uniform float glow = 0.6;

varying vec3 at;
varying vec3 eye;
varying flat float fine;      // small stones have small veils
varying float up;
varying flat float tone;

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

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX * size;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * size;
	fine = 0.8 / max(size.x, 0.02);
	up = UV.y;
	tone = COLOR.a;
}

void fragment() {
	float far = -VERTEX.z;
	vec3 into = normalize(at - eye);
	float veil = 0.5;
	float crack = 0.0;
	if (far < 40.0) {
		vec3 p = at * fine;
		veil = noise(p * 2.6 + into * 0.5) * 0.6 + noise(p * 5.3 + into * 1.7) * 0.4;
		vec3 q = p + into * 0.7;
		float sheet = q.y * 0.8 + q.x * 0.9 - q.z * 0.5 + noise(q * 1.8) * 1.3;
		crack = (1.0 - smoothstep(0.0, 0.07, abs(fract(sheet) - 0.5))) * smoothstep(0.35, 0.7, noise(q * 2.2 + 7.0));
		crack *= 1.0 - smoothstep(18.0, 40.0, far);
	}
	vec3 pale = mix(tint, vec3(1.0), 0.55);
	vec3 deep = tint * tint * 0.75;
	float clear = smoothstep(0.05, 0.75, up);
	vec3 c = mix(mix(pale, tint, 0.45), mix(deep, tint, 0.55), clear);
	c = mix(c, pale, smoothstep(0.52, 0.82, veil) * mix(0.55, 0.38, clear));
	c = mix(c, deep, smoothstep(0.45, 0.15, veil) * 0.5);
	c *= mix(0.78, 1.18, tone);
	c = mix(c, vec3(1.0), crack * 0.5);
	float b = min(COLOR.r, min(COLOR.g, COLOR.b));
	float edge = (1.0 - smoothstep(0.012, 0.03 + fwidth(b) * 1.2, b)) * (1.0 - smoothstep(14.0, 45.0, far));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(c, pale, edge * 0.6);
	EMISSION = c * glow * mix(0.35, 0.75, clear) + pale * (rim * 0.22 + edge * 0.16) * (0.35 + glow);
	ROUGHNESS = mix(0.32, 0.10, clear);
	SPECULAR = 0.7;
}
