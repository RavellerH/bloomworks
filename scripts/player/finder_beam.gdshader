shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A column of light over a place that has been found: soft at its sides, gone at the top, with a slow rise in it.

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.0;

void fragment() {
	float side = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float up = UV.y * 2.0;
	float rise = 0.75 + 0.25 * sin(UV.y * 60.0 + TIME * 2.4);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.9), side * 0.55) * 1.3;
	ALPHA = side * pow(clamp(up, 0.0, 1.0), 1.3) * rise * strength * 0.72;
}
