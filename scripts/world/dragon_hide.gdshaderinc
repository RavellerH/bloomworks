// A dragon's hide. COLOR.a says which part of her it is: 1 scales, 0.75 the plates of her belly, 0.5 the
// sail of a wing, 0.25 horn and claw, 0 soft crest. UV counts scales round her and along her; on a sail it
// counts fingers across and goes 0 to 1 outward. UV2.x is how far along the whole of her it is, for `fill`.

#ifdef GROWING
uniform float fill = 0.0;
#endif
uniform float star = 0.0;
uniform float soft = 0.0;          // 1 is a very young one: hardly any scales yet

varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Shingles: every scale lies over the root of the one behind it. Height, and which scale it is.
vec2 scales(vec2 g) {
	float row = floor(g.y);
	float x = g.x + 0.5 * mod(row, 2.0);
	vec2 f = vec2(fract(x) - 0.5, g.y - row);
	float d = length(f * vec2(1.0, 0.76));
	if (d < 0.555) {
		float ridge = 1.0 - smoothstep(0.0, 0.16, abs(f.x));
		return vec2((0.42 + 0.50 * smoothstep(0.0, 0.70, f.y) + ridge * 0.10) * smoothstep(0.555, 0.47, d) + 0.12, hash(vec2(floor(x), row)));
	}
	row += 1.0;
	x = g.x + 0.5 * mod(row, 2.0);
	return vec2(0.10 + 0.32 * smoothstep(-0.30, 0.0, f.y - 1.0), hash(vec2(floor(x), row)));
}

float plates(vec2 g) {
	float f = fract(g.y * 0.55);
	return 0.25 + 0.75 * smoothstep(0.0, 0.10, f) * (1.0 - 0.45 * f) * smoothstep(1.0, 0.93, f);
}

float height(vec2 g, float belly) {
	return mix(scales(g).x * (1.0 - 0.65 * soft), plates(g), belly);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
#ifdef GROWING
	float edge = UV2.x * 0.86 + noise(at.xz * 0.9 + at.y * 0.7) * 0.12;
	if (edge > fill) {
		discard;
	}
#endif
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 n = NORMAL;
	float part = COLOR.a;
	float ndv = clamp(dot(n, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.6);
	vec3 shine = vec3(0.0);
	SPECULAR = 0.45;
	if (part > 0.62) {
		float belly = 1.0 - smoothstep(0.80, 0.90, part);
		vec2 g = UV;
		vec2 gx = dFdx(g);
		vec2 gy = dFdy(g);
		float near = 1.0 - smoothstep(0.22, 0.75, max(length(gx), length(gy)));
		vec2 s = scales(g);
		float h = mix(0.62, height(g, belly), near);
		float patch_ = noise(g * vec2(0.16, 0.11));
		c = mix(c, c * c * 0.85, smoothstep(0.45, 0.8, patch_) * 0.55 * (1.0 - belly));
		c = mix(c, c * mix(vec3(0.82, 0.88, 1.0), vec3(1.16, 1.08, 1.02), s.y), near * (1.0 - belly));
		c *= mix(0.55 + 0.25 * soft, 1.16 - 0.06 * soft, h);
		vec3 film = 0.5 + 0.5 * cos(6.283 * (ndv * 0.85 + s.y * 0.12 + vec3(0.62, 0.30, 0.02)));
		c += film * 0.045 * h * (1.0 - belly) * (1.0 - 0.5 * soft);
		float fleck = step(0.975, s.y) * smoothstep(0.84, 0.97, h) * near * (1.0 - belly) * (1.0 - soft);
		shine = vec3(1.0, 0.92, 0.70) * fleck * 0.55;
		if (near > 0.02) {   // the height itself, felt out from one pixel to the next
			float lift = 0.055 * near;
			vec3 dx = dFdx(VERTEX);
			vec3 dy = dFdy(VERTEX);
			float grain = length(dx) / max(length(gx), 0.0001) + length(dy) / max(length(gy), 0.0001);
			vec3 r1 = cross(dy, n);
			vec3 r2 = cross(n, dx);
			float det = dot(dx, r1);
			vec3 slope = sign(det) * ((height(g + gx, belly) - h) * r1 + (height(g + gy, belly) - h) * r2) * lift * grain;
			slope /= max(abs(det), 1e-9);
			n = normalize(n - slope * min(1.0, 0.75 / max(length(slope), 0.001)));
		}
		ROUGHNESS = mix(0.68, 0.40, h);
	} else if (part > 0.38) {
		float rib = abs(fract(UV.x) - 0.5) * 2.0;                       // 1 along a finger, 0 between two
		vec2 v = vec2(UV.x * 5.0, UV.y * 7.0);
		float vein = abs(noise(v + noise(v * 1.7) * 1.4) - 0.5) * 2.0;
		vein = 1.0 - smoothstep(0.03, 0.14, vein);
		c *= mix(1.10, 0.66, smoothstep(0.86, 1.0, rib));
		c = mix(c, c * vec3(0.72, 0.52, 0.66), vein * 0.40 * (1.0 - 0.6 * UV.y));
		c *= 0.90 + 0.18 * noise(UV * vec2(9.0, 5.0));
		vec2 q = UV * vec2(26.0, 16.0);
		shine = vec3(0.85, 0.90, 1.0) * smoothstep(0.16, 0.05, length(fract(q) - 0.5)) * step(0.90, hash(floor(q))) * 0.55 * (1.0 - soft);
		BACKLIGHT = c * 0.85 + vec3(0.10, 0.02, 0.05);
		ROUGHNESS = 0.58;
		SPECULAR = 0.35;
	} else if (part > 0.12) {
		float ring = noise(vec2(UV.y * 5.0, UV.x * 0.35));
		c *= 0.78 + 0.34 * ring;
		c = mix(c * vec3(0.72, 0.62, 0.58), c, smoothstep(0.0, 1.4, UV.y));   // darker where it grows from
		ROUGHNESS = 0.36;
		SPECULAR = 0.55;
	} else {
		float ray = noise(vec2(UV.x * 3.0, UV.y * 0.6));
		c *= 0.82 + 0.32 * ray;
		BACKLIGHT = c * 0.6;
		ROUGHNESS = 0.6;
	}
	NORMAL = n;
	ALBEDO = mix(c, vec3(1.0, 0.80, 0.52) * (0.55 + 0.45 * c.b), star * 0.75);
	EMISSION = shine + c * rim * 0.45 + vec3(0.45, 0.58, 0.9) * rim * 0.10 + vec3(1.0, 0.78, 0.46) * star * (0.10 + rim * 1.1);
#ifdef GROWING
	EMISSION += vec3(1.0, 0.86, 0.58) * (1.0 - smoothstep(0.0, 0.06, fill - edge)) * 2.2;
#endif
}
