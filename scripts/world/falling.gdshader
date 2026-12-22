shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Rain, snow and petals: every one works out where it is from its own number and the time, in a box
// that goes along with the camera. Nothing falls through what `roofs` knows about: the height of the
// first solid thing under the sky, in half-metre squares round the camera (weather_view.gd).

uniform sampler2D roofs : filter_nearest, repeat_enable, hint_default_black;
uniform bool sheltered = true;
uniform vec3 box = vec3(24.0, 18.0, 24.0);
uniform vec3 drift = vec3(-0.6, -13.0, 0.3);
uniform vec2 size = vec2(0.012, 0.55);
uniform float sway = 0.0;
uniform float amount = 1.0;
uniform float hole = 0.0;
uniform bool flake = false;
uniform bool petal = false;
uniform vec4 tint : source_color = vec4(0.8, 0.9, 1.0, 0.4);
uniform vec4 tint_b : source_color = vec4(0.8, 0.9, 1.0, 0.4);

varying float fade;
varying float mixed;

float hash(uint n) {
	n = (n ^ 61u) ^ (n >> 16u);
	n *= 9u;
	n = n ^ (n >> 4u);
	n *= 668265261u;
	n = n ^ (n >> 15u);
	return float(n & 65535u) / 65535.0;
}

void vertex() {
	uint id = uint(INSTANCE_ID) * 7u;
	vec3 seed = vec3(hash(id), hash(id + 1u), hash(id + 2u));
	float own = hash(id + 3u);
	mixed = hash(id + 4u);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 fall = drift * mix(0.8, 1.2, own);
	vec3 at = seed * box + fall * TIME;
	at.xz += sway * vec2(sin(TIME * (0.7 + own) + own * 40.0), cos(TIME * (0.6 + mixed) + mixed * 40.0));
	at = eye + (fract((at - eye) / box) - 0.5) * box;
	vec3 to_eye = eye - at;
	float far = length(to_eye);
	fade = smoothstep(0.5, 0.36, abs(at.x - eye.x) / box.x) * smoothstep(0.5, 0.36, abs(at.z - eye.z) / box.z) * smoothstep(hole, hole + 1.2, far) * smoothstep(0.0, 0.1, amount - hash(id + 5u) * 0.9);
	if (sheltered && at.y < texture(roofs, at.xz / 24.0).r) {
		fade = 0.0;
	}
	vec3 along = petal ? normalize(vec3(sin(TIME * 2.0 * own + own * 30.0), cos(TIME * 1.7 + mixed * 30.0), sin(TIME * 1.3 + own * 9.0))) : (flake ? INV_VIEW_MATRIX[1].xyz : normalize(-fall));
	vec3 across = normalize(cross(along, normalize(to_eye + vec3(0.001))));
	float big = fade > 0.0 ? mix(0.7, 1.3, mixed) : 0.0;
	at += across * VERTEX.x * size.x * big + along * VERTEX.y * size.y * big;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec4 col = mix(tint, tint_b, mixed);
	float shape = 1.0;
	vec2 p = UV * 2.0 - 1.0;
	if (flake) {
		shape = smoothstep(1.0, 0.35, length(p));
	} else if (petal) {
		shape = step(length(vec2(p.x * (1.15 + p.y * 0.35), p.y)), 0.95);
	} else {
		shape = (1.0 - abs(p.x)) * smoothstep(1.0, -0.6, p.y);
	}
	ALBEDO = col.rgb;
	ALPHA = col.a * shape * fade;
}
