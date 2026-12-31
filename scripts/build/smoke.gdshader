shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A puff of chimney smoke: a soft card that turns to the eye, eaten into by drifting noise, light by day
// and hardly more than a shade by night.
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform float noon;   // how much the sun is up there (day_night.gd)
varying float luck;

void vertex() {
	luck = fract(float(INSTANCE_ID) * 0.618);
	float turn = luck * 6.283 + TIME * 0.12 * (luck - 0.5);
	float size = length(MODEL_MATRIX[0].xyz);
	vec2 card = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * card.x + INV_VIEW_MATRIX[1].xyz * card.y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float round_ = 1.0 - smoothstep(0.1, 1.0, length(p));
	float cloud = texture(grain, UV * 0.55 + vec2(luck * 7.0, luck * 3.0 - TIME * 0.02)).r;
	ALBEDO = mix(vec3(0.13, 0.13, 0.22), vec3(0.80, 0.78, 0.82), clamp(noon * 1.5, 0.0, 1.0)) * mix(0.85, 1.1, UV.y < 0.5 ? 1.0 - UV.y : 0.5);
	ALPHA = COLOR.a * round_ * smoothstep(0.15, 0.75, round_ * 0.6 + cloud * 0.55);
}
