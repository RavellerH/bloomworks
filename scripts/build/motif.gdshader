shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// R = how much accent, G = shading. Walls and floors project in world space so the pattern runs
// on across neighbouring pieces; roofs (mode 1) follow their own slope; mode 2 uses the mesh UVs
// (smart roofs: u along the ridge, v down the slope, both in metres).
// Mode 0 also weathers upright faces near the ground; mode 3 is mode 0 without weathering.
uniform float mossy = 1.0;   // 0 where nothing grows, such as the crater
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_color : source_color;
uniform vec3 accent_color : source_color;
uniform float scale = 1.0;
uniform int mode = 0;
global uniform sampler2D ground_height : filter_linear, repeat_disable;
global uniform vec4 ground_rect;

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
	vec3 albedo = mix(base_color, accent_color, m.r) * m.g;
	if (mode == 0) {
		float ground = texture(ground_height, (world_pos.xz - ground_rect.xy) / ground_rect.zw).r;
		float wobble = sin(world_pos.x * 1.7 + world_pos.z * 0.6) * 0.12 + sin(world_pos.z * 2.3 - world_pos.x * 0.9) * 0.08;
		float above = world_pos.y - ground + wobble;
		float upright = 1.0 - smoothstep(0.5, 0.8, abs(world_normal.y));
		float dirt = (1.0 - smoothstep(0.0, 1.8, above)) * step(-1.5, above) * upright;
		float moss = (1.0 - smoothstep(0.0, 0.7, above + wobble * 2.0)) * step(-1.5, above) * upright;
		albedo = mix(albedo, albedo * vec3(0.5, 0.46, 0.4), dirt * dirt * 0.9);
		albedo = mix(albedo, vec3(0.3, 0.42, 0.18) * (0.75 + m.g * 0.35), moss * 0.7 * mossy);
	}
	ALBEDO = albedo;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
