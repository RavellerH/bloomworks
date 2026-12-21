shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// R = how much accent, G = shading. Walls and floors project in world space so the pattern runs
// on across neighbouring pieces; roofs (mode 1) follow their own slope; mode 2 uses the mesh UVs
// (smart roofs: u along the ridge, v down the slope, both in metres).
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_color : source_color;
uniform vec3 accent_color : source_color;
uniform float scale = 1.0;
uniform int mode = 0;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_pos = VERTEX;
}

void fragment() {
	vec2 m;
	if (mode == 2) {
		m = texture(mask, UV * scale).rg;
	} else if (mode == 1) {
		m = texture(mask, vec2(local_pos.z, -(local_pos.x + local_pos.y) * 0.7071) * scale).rg;
	} else {
		vec3 w = pow(abs(world_normal), vec3(6.0));
		w /= w.x + w.y + w.z;
		vec3 p = world_pos * scale;
		m = texture(mask, vec2(p.z, -p.y)).rg * w.x
			+ texture(mask, vec2(p.x, p.z)).rg * w.y
			+ texture(mask, vec2(p.x, -p.y)).rg * w.z;
	}
	ALBEDO = mix(base_color, accent_color, m.r) * m.g;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
