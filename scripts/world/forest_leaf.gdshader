shader_type spatial;
render_mode cull_disabled;
// The leaves of the trees on the hills (forest_meshes.gd): the spray of tools/make_leaves.py on the cards of the
// crown, no two trees quite the same green, light coming through where they're thin.
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.16, 0.30, 0.09);
uniform vec3 fresh : source_color = vec3(0.50, 0.66, 0.22);
uniform float sway = 0.0035;
uniform float top = 7.0;

varying vec3 kind;    // how yellow this tree is, how dark, how high up this is in it

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float luck = fract(sin(dot(floor(root.xz * 3.0), vec2(12.9898, 78.233))) * 43758.5453);
	kind = vec3(luck, fract(luck * 17.0), clamp(VERTEX.y / top, 0.0, 1.0));
	float still = 1.0 - smoothstep(60.0, 90.0, distance(root, CAMERA_POSITION_WORLD));
	if (still > 0.0) {
		float h = max(VERTEX.y, 0.0);
		float phase = TIME * 1.6 + root.x * 0.31 + root.z * 0.23;
		VERTEX.x += sin(phase) * sway * still * h * h;
		VERTEX.z += cos(phase * 0.83) * sway * 0.6 * still * h * h;
		VERTEX += NORMAL * 0.03 * still * sin(TIME * 2.4 + VERTEX.x * 3.0 + VERTEX.z * 4.0);
	}
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	if (leaf.a < 0.45) {
		discard;
	}
	float light = leaf.r * (0.55 + 0.55 * kind.z);
	vec3 c = mix(deep, fresh, clamp(light * 1.25 - 0.08, 0.0, 1.0));
	c = mix(c, c * vec3(1.45, 1.02, 0.55), clamp((leaf.g - 0.45) * 0.9 + (kind.x - 0.5) * 0.55, 0.0, 0.7));
	ALBEDO = c * (0.86 + 0.28 * kind.y);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * vec3(0.55, 0.60, 0.25) * (0.35 + leaf.b * 0.6);
}
