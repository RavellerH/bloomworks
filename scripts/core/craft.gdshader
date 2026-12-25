shader_type spatial;
// What the machines are made of, drawn from one picture of four heights (wood, stone, beaten metal,
// weave) by what tools/blender/craft.py says of each part: COLOR.a tells which.

uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying flat float kind;

void vertex() {
	kind = COLOR.a * 15.0;
}

void fragment() {
	int k = int(kind + 0.5);
	vec3 told = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 tint = mix(told / 12.92, pow((told + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), told));
	float size = k == 3 ? 0.9 : (k == 4 ? 2.6 : (k == 2 ? 1.6 : 1.15));
	vec4 t = texture(grain, UV * size);
	float h = 0.5;
	float bump = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (k == 1) {          // wood
		h = t.r;
		tint *= mix(0.76, 1.2, h);
		ROUGHNESS = mix(0.82, 0.62, h);
		bump = 0.0035;
	} else if (k == 2) {   // metal
		h = t.b;
		tint *= mix(0.86, 1.2, h);
		METALLIC = 0.3;
		SPECULAR = 0.6;
		ROUGHNESS = mix(0.5, 0.3, h);
		bump = 0.004;
	} else if (k == 3) {   // stone
		h = t.g;
		tint *= mix(0.7, 1.22, h);
		ROUGHNESS = 0.93;
		bump = 0.008;
	} else if (k == 4) {   // cloth
		h = t.a;
		tint *= mix(0.8, 1.12, h);
		ROUGHNESS = 1.0;
		SPECULAR = 0.12;
		bump = 0.002;
	} else if (k == 5) {   // glaze
		h = t.g;
		tint *= mix(0.94, 1.05, h);
		ROUGHNESS = 0.24;
		SPECULAR = 0.5;
	} else if (k == 6) {   // leaf
		h = t.g;
		tint *= mix(0.86, 1.12, h);
	} else if (k == 7) {   // glows
		tint *= mix(0.9, 1.08, t.g);
		EMISSION = tint * 0.4;
		ROUGHNESS = 0.35;
	} else if (k == 8) {   // no grain at all
		ROUGHNESS = 0.82;
	} else {               // plaster, lime wash
		h = t.g;
		tint *= mix(0.88, 1.08, h);
		bump = 0.003;
	}
	ALBEDO = tint;
	if (bump > 0.0) {      // the height itself, felt out from one pixel to the next
		float near = smoothstep(16.0, 5.0, -VERTEX.z);
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 slope = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * bump * near;
		float area = max(abs(det), 1e-9);
		slope /= area;
		NORMAL = normalize(NORMAL - slope * min(1.0, 0.7 / max(length(slope), 0.001)));
	}
}
