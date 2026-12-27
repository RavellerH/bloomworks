shader_type spatial;
render_mode diffuse_burley, cull_disabled;

// Tree crowns and bushes built by TreeKit: solid wood and inner foliage, wrapped in leaf cards cut
// from a cluster picture (UV2.x = 1 marks a card). Vertex colour as in foliage.gdshader: alpha 0
// takes the instance colour, scaled by the vertex brightness. Normals follow the whole crown, so
// it shades as one soft shape.
uniform sampler2D cluster : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;   // for the bark, as in craft.gdshader
uniform bool veined = false;     // the picture is leaves.png: green in it is how yellow, blue how thin
uniform float sway = 0.004;
uniform bool tint_leaves = true;
uniform float glow = 0.0;
uniform vec4 season = vec4(0.0);   // colour the whole crown turns to, and how far
uniform float calm = 1000.0;   // the wind dies down towards this distance; Foliage uses a still copy past it
uniform float lit = 0.0;    // light of the crown's own colour, for a tree in magic bloom

varying vec3 tint;
varying vec3 crown_normal;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float phase = TIME * 1.7 + root.x * 0.31 + root.z * 0.23;
	float gust = 0.6 + 0.4 * sin(TIME * 0.45 + root.x * 0.05);
	gust *= 1.0 - smoothstep(calm * 0.75, calm, distance(root, CAMERA_POSITION_WORLD));
	VERTEX.x += sin(phase) * sway * gust * h * h;
	VERTEX.z += cos(phase * 0.83) * sway * 0.6 * gust * h * h;
	// Each card also flutters a little on its own.
	float flutter = UV2.x * 0.035 * (1.0 - smoothstep(calm * 0.3, calm * 0.55, distance(root, CAMERA_POSITION_WORLD))) * sin(TIME * 2.6 + VERTEX.x * 3.0 + VERTEX.z * 4.0 + UV2.y * 20.0);
	VERTEX += NORMAL * flutter;
	tint = mix(INSTANCE_CUSTOM.rgb, season.rgb, season.a);
	crown_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float room = smoothstep(0.8, 2.4, length(VERTEX));   // leaves right in front of one's eyes thin out
	if (room < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= room) {
		discard;
	}
	float light = 1.0;
	float yellow = 0.0;
	float thin = 1.0;
	if (UV2.x > 0.5) {
		vec4 leaf = texture(cluster, UV);
		if (leaf.a < 0.45) {
			discard;
		}
		light = 0.78 + leaf.r * 0.34;
		if (veined) {
			light = 0.42 + leaf.r * 1.05;
			yellow = clamp((leaf.g - 0.4) * 0.8, 0.0, 0.5);
			thin = 0.6 + leaf.b;
		}
	}
	NORMAL = normalize(crown_normal + vec3(0.0, 0.0, 1e-4));   // with MSAA the edges can come out past the end
	if (UV2.x < 0.5 && UV2.y > 0.5) {   // the inside of a crown: more leaves, further back
		vec4 leaf = textureLod(cluster, fract(UV), clamp(log2(-VERTEX.z) - 1.0, 0.0, 6.0));
		light = mix(0.55, (veined ? 0.42 + leaf.r * 1.05 : 0.78 + leaf.r * 0.34), smoothstep(0.2, 0.6, leaf.a));
	}
	if (UV2.x < 0.5 && UV2.y < 0.5 && COLOR.a > 0.5) {   // furrows up the trunk
		vec4 g = texture(grain, UV * vec2(1.5, 0.45));
		vec4 rough = texture(grain, UV * 0.8 + 0.3);
		float deep = g.r * 0.7 + rough.g * 0.3;
		light = mix(0.42, 1.35, smoothstep(0.2, 0.85, deep));
		if (-VERTEX.z < 22.0) {   // and they stand out
			vec3 px = dFdx(VERTEX);
			vec3 py = dFdy(VERTEX);
			vec3 a = cross(py, NORMAL);
			vec3 b = cross(NORMAL, px);
			float det = dot(px, a);
			vec3 lean = sign(det) * (dFdx(deep) * a + dFdy(deep) * b);
			NORMAL = normalize(max(abs(det), 1e-7) * NORMAL - lean * 0.035);
		}
	}
	float petal = step(0.5, 1.0 - COLOR.a);
	vec3 dye = max(COLOR.rgb, vec3(0.0));
	vec3 plain = tint_leaves ? dye * tint : dye;
	ALBEDO = mix(plain, tint * dye, petal) * light;
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(1.35, 1.03, 0.6), yellow);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = ALBEDO * 0.25 * UV2.x * thin;
	EMISSION = tint * glow * petal * pow(max(light * COLOR.r, 0.0), 3.0) + COLOR.rgb * light * lit;
}
