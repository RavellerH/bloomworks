shader_type spatial;
// An eye with some depth to it: an iris of many fine rays set back behind a wet dome, a pupil that is a slit
// or round (`slit`), and a ring of shadow under the lid. It looks along its own -Z.

uniform vec3 iris : source_color = vec3(0.95, 0.66, 0.2);
uniform vec3 white : source_color = vec3(0.93, 0.86, 0.74);
uniform float wide = 0.66;         // how much of the ball the iris takes, as the sine of its half angle
uniform float slit = 1.0;

varying vec3 on;
varying vec3 eye;

float hash(float p) { return fract(sin(p * 127.1) * 43758.5453); }

float rays(float a) {
	float i = floor(a);
	float f = smoothstep(0.0, 1.0, fract(a));
	return mix(hash(i), hash(i + 1.0), f);
}

void vertex() {
	on = normalize(VERTEX);
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}

void fragment() {
	vec3 into = normalize(on - normalize(eye) * 0.20);   // set back: it slides under the dome
	vec2 p = into.xy / wide;
	float d = length(p);
	float a = atan(p.y, p.x);
	float inside = smoothstep(1.02, 0.95, d) * step(into.z, 0.0);
	float ray = rays((a + 3.1416) * 9.0) * 0.6 + rays((a + 3.1416) * 23.0 + 50.0) * 0.4;
	vec3 c = iris * mix(0.55, 1.35, ray) * mix(1.45, 0.62, smoothstep(0.25, 0.95, d));
	c = mix(c, iris * vec3(1.25, 1.1, 0.8) + 0.08, smoothstep(0.55, 0.30, d) * 0.5);
	float pupil = length(p * vec2(mix(1.0, 3.4, slit), mix(1.0, 1.15, slit)));
	c *= smoothstep(mix(0.50, 0.82, slit), mix(0.62, 1.0, slit), pupil) * 0.97 + 0.03;
	c *= 1.0 - 0.75 * smoothstep(0.80, 1.0, d);
	c = mix(white * mix(0.9, 0.55, smoothstep(0.9, 1.5, d)), c, inside);
	c *= mix(0.55, 1.0, smoothstep(0.75, 0.05, on.y));
	float glint = smoothstep(0.17, 0.11, length(on.xy - vec2(-0.22, 0.30) * wide * 1.3)) * step(on.z, 0.0);
	float second = smoothstep(0.08, 0.05, length(on.xy - vec2(0.20, -0.26) * wide * 1.3)) * step(on.z, 0.0);
	ALBEDO = c;
	EMISSION = c * inside * 0.30 + vec3(glint * 0.95 + second * 0.35);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
}
