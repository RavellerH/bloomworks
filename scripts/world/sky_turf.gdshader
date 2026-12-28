shader_type spatial;
render_mode diffuse_burley;
// The top of a floating island: turf as in terrain.gdshader, worn to soil here and there and along the edge (COLOR.r).

uniform sampler2D ground_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 green : source_color = vec3(0.49, 0.60, 0.36);
uniform vec4 camp = vec4(0.0);      // where somebody has lived: middle x and z, how far, how bare

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = -VERTEX.z;
	vec2 p = at.xz;
	float wide = texture(ground_map, p * 0.011 + 0.3).a - 0.5;
	float thick = texture(ground_map, p * 0.047).a - 0.5;
	float thin = thick * 0.75 + wide * 0.65;
	vec3 near = texture(ground_map, p * 0.36).rgb - 0.5;
	float close = smoothstep(60.0, 24.0, far);
	vec3 look = green * (1.0 + thick * 0.50 + wide * 0.30);
	look *= mix(vec3(0.60, 0.76, 0.66), vec3(1.10, 0.93, 0.58), smoothstep(-0.30, 0.34, thin));
	float worn = smoothstep(0.80, 0.99, COLOR.r + near.r * 0.10 + thick * 0.16);
	worn = max(worn, camp.w * smoothstep(camp.z, camp.z * 0.35, distance(p, camp.xy) + thick * 2.6 + near.r * 0.8));
	float bare = max(worn, smoothstep(0.17, 0.27, thin - near.r * 0.45) * close);
	vec3 soil = mix(vec3(0.30, 0.205, 0.125), vec3(0.42, 0.31, 0.20), 0.5 + thick) * (1.0 + wide);
	look = mix(look, soil, bare * 0.88);
	float up = mix(near.r * 1.35, near.g * 1.25, bare);
	vec3 off = texture(ground_map, p * 0.36 - vec2(0.006, 0.004)).rgb - 0.5;
	look *= 1.0 + (up + (up - mix(off.r * 1.35, off.g * 1.25, bare)) * 0.9) * close;
	ALBEDO = look;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
