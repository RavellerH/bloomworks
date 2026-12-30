shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A ring of light that runs out over whatever it meets, the ground first of all. Drawn on a ball round the camera.

uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 middle;
uniform float reach = 0.0;      // how far out the front is
uniform float strength = 1.0;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.6, 1.0);

void fragment() {
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(q.xyz / q.w, 1.0)).xyz - middle;
	float far = length(at.xz);
	float behind = reach - far;
	float front = smoothstep(-0.35, 0.0, behind) * (1.0 - smoothstep(0.0, 0.9, behind));
	float trail = smoothstep(-0.2, 0.2, behind) * exp(-max(behind, 0.0) * 0.12) * 0.42;
	float turn = atan(at.z, at.x);
	// Two finer rings follow, and short strokes between them, as on a drawn circle.
	float lines = 1.0 - smoothstep(0.05, 0.14, abs(behind - 3.0));
	lines += 1.0 - smoothstep(0.05, 0.14, abs(behind - 4.6));
	float strokes = step(0.82, abs(fract(turn * 36.0 / 6.2831853) * 2.0 - 1.0)) * step(3.0, behind) * step(behind, 4.6);
	float high = 1.0 - smoothstep(8.0, 26.0, abs(at.y));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.9), clamp(front, 0.0, 1.0) * 0.7) * 1.25;
	ALPHA = clamp(front + trail + lines * 0.6 + strokes * 0.5, 0.0, 1.0) * strength * high * smoothstep(0.5, 3.0, far);
}
