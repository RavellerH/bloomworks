shader_type spatial;
render_mode diffuse_burley, cull_disabled;

// Vertex colour = leaf/stem colour; alpha 0 marks petals, which take the instance colour instead.
// Leaves are tinted by the instance colour when tint_leaves is on. Taller vertices sway more.
uniform float sway = 0.12;
uniform bool tint_leaves = true;
uniform bool flat_normals = false;
uniform float glow = 0.0;
uniform float calm = 1000.0;   // the wind dies down towards this distance; Foliage uses a still copy past it

varying vec3 tint;
varying float petal;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float phase = TIME * 1.7 + root.x * 0.31 + root.z * 0.23;
	float gust = 0.6 + 0.4 * sin(TIME * 0.45 + root.x * 0.05);
	gust *= 1.0 - smoothstep(calm * 0.75, calm, distance(root, CAMERA_POSITION_WORLD));
	VERTEX.x += sin(phase) * sway * gust * h * h;
	VERTEX.z += cos(phase * 0.83) * sway * 0.6 * gust * h * h;
	if (flat_normals) {
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	tint = INSTANCE_CUSTOM.rgb;
	petal = 1.0 - COLOR.a;
}

void fragment() {
	vec3 leaf = tint_leaves ? COLOR.rgb * tint : COLOR.rgb;
	ALBEDO = mix(leaf, tint, step(0.5, petal));
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = tint * glow * step(0.5, petal);
}
