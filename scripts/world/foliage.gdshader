shader_type spatial;
render_mode diffuse_burley, cull_disabled;

// Vertex colour = leaf/stem colour; alpha 0 marks petals, which take the instance colour instead.
// Leaves are tinted by the instance colour when tint_leaves is on. Taller vertices sway more.
uniform float sway = 0.12;
uniform bool tint_leaves = true;
uniform bool flat_normals = false;
uniform float glow = 0.0;
uniform bool on_land = false;   // grows out of the island's own ground, and is as deep a green (terrain.gdshader)
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;   // as in craft.gdshader
uniform int skin = 0;   // 1 is bark, 3 is stone
uniform float calm = 1000.0;   // the wind dies down towards this distance; Foliage uses a still copy past it

global uniform float noon;   // how much the sun is up there (day_night.gd)
global uniform vec4 witch_at;   // where she stands; small growth leans out of her way
varying vec3 tint;
varying float petal;
varying vec3 spot;
varying vec3 faces;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float phase = TIME * 1.7 + root.x * 0.31 + root.z * 0.23;
	float gust = 0.6 + 0.4 * sin(TIME * 0.45 + root.x * 0.05);
	gust *= 1.0 - smoothstep(calm * 0.75, calm, distance(root, CAMERA_POSITION_WORLD));
	VERTEX.x += sin(phase) * sway * gust * h * h;
	VERTEX.z += cos(phase * 0.83) * sway * 0.6 * gust * h * h;
	vec2 off = root.xz - witch_at.xz;
	if (sway > 0.02 && witch_at.w > 0.5 && dot(off, off) < 1.3 && abs(root.y - witch_at.y) < 1.4) {
		float push = smoothstep(1.14, 0.2, length(off)) * min(h, 1.0);
		vec3 lean = vec3(normalize(off + vec2(0.001)) * push * 0.75, -push * 0.42).xzy;
		mat3 turn = mat3(MODEL_MATRIX);
		VERTEX += transpose(turn) * lean / dot(turn[0], turn[0]);
	}
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MAIN_CAM_INV_VIEW_MATRIX[3].xyz;   // and none of it grows into one's eyes
	float room = length(at);
	if (room < 1.1) {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(MAIN_CAM_INV_VIEW_MATRIX[3].xyz + at / max(room, 0.01) * 1.1, 1.0)).xyz;
	}
	if (flat_normals) {
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	tint = INSTANCE_CUSTOM.rgb;
	petal = 1.0 - COLOR.a;
	spot = VERTEX;
	faces = NORMAL;
}

void fragment() {
	vec3 dye = max(COLOR.rgb, vec3(0.0));   // with MSAA the edges can come out past the end
	vec3 leaf = tint_leaves ? dye * tint : dye;
	if (flat_normals) {
		leaf = pow(leaf, vec3(2.2));   // the colours are written down as they look
		if (on_land) {
			leaf *= mix(vec3(1.0), mix(vec3(0.88), vec3(0.48, 0.50, 0.525), smoothstep(0.20, 0.38, dot(leaf, vec3(0.2126, 0.7152, 0.0722)))), noon);
		}
	}
	if (skin == 3) {   // laid on from three sides
		vec3 w = pow(abs(normalize(faces)), vec3(4.0));
		w /= w.x + w.y + w.z;
		float g = texture(grain, spot.zy * 0.9).g * w.x + texture(grain, spot.xz * 0.9).g * w.y + texture(grain, spot.xy * 0.9).g * w.z;
		leaf *= mix(0.66, 1.2, g);
	} else if (skin == 1) {
		leaf *= mix(0.80, 1.10, texture(grain, vec2((spot.x + spot.z) * 2.2, spot.y * 0.3)).r);
	}
	ALBEDO = mix(leaf, tint * dye, step(0.5, petal));
	if (flat_normals) {   // a blade is lit the same from either side, and the light comes through it
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		BACKLIGHT = leaf * 0.25;
	}
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = tint * dye * glow * step(0.5, petal);
}
