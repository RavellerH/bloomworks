shader_type canvas_item;

uniform float open = 1.0;
uniform vec2 size = vec2(1280.0, 720.0);

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * size / size.y;
	float r = length(p);
	float edge = 0.415 * mix(0.6, 1.0, open);
	float dark = smoothstep(edge - 0.045, edge, r);
	float ring = smoothstep(edge - 0.002, edge + 0.002, r) * (1.0 - smoothstep(edge + 0.014, edge + 0.018, r));
	vec3 brass = mix(vec3(0.45, 0.30, 0.14), vec3(0.95, 0.76, 0.42), 0.5 + 0.5 * sin(atan(p.y, p.x) * 2.0 + 0.8));
	COLOR = vec4(mix(vec3(0.055, 0.045, 0.12), brass, ring), max(dark, ring));
}
