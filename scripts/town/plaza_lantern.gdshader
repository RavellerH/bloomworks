shader_type spatial;
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.88, 0.69);
uniform float lit = 0.0;
uniform float phase = 0.0;
varying float paper;
varying float up;

void vertex() {
	float s = sin(TIME * 0.9 + phase) * 0.05 + sin(TIME * 1.7 + phase * 2.0) * 0.02;
	VERTEX.x += VERTEX.y * s;
	VERTEX.z += VERTEX.y * s * 0.6;
	paper = COLOR.r;
	up = clamp((VERTEX.y + 0.495) / 0.36, 0.0, 1.0);
}

void fragment() {
	float rib = 0.90 + 0.10 * smoothstep(0.2, 0.6, abs(fract(up * 6.0) - 0.5) * 2.0);
	vec3 brass = vec3(0.72, 0.49, 0.22);
	ALBEDO = mix(brass, tint * tint * rib, paper);
	METALLIC = mix(0.75, 0.0, paper);
	ROUGHNESS = mix(0.38, 0.85, paper);
	float flame = 1.0 - 0.55 * smoothstep(0.0, 0.62, abs(up - 0.42));
	float shimmer = 0.96 + 0.04 * sin(TIME * 5.0 + phase * 3.0);
	EMISSION = paper * lit * tint * tint * vec3(1.0, 0.74, 0.46) * flame * rib * shimmer * 1.15;
	BACKLIGHT = tint * paper * 0.35;
}
