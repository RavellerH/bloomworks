shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx, diffuse_burley;
// The sea, the lake and the rivers: one sheet that goes with the eye. It swells a little, clears toward the
// shore, draws foam where it meets anything, and takes its light from the sun, the moon and the sky.

uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 shallow : source_color = vec4(0.30, 0.74, 0.70, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.29, 0.44, 1.0);
global uniform float wet;

varying vec3 at;
varying float away;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p + 8192.0));
	uint n = cell.x * 1597334677u + cell.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float swell(vec2 p) {
	return 0.034 * sin(dot(p, vec2(0.42, 0.31)) + TIME * 1.05) + 0.026 * sin(dot(p, vec2(-0.55, 0.62)) + TIME * 1.35) + 0.014 * sin(dot(p, vec2(1.25, -0.7)) - TIME * 1.9);
}

float ripple(vec2 p) {
	return noise(p * 0.85 + vec2(TIME * 0.32, TIME * 0.17)) * 0.62 + noise(p * 2.1 - vec2(TIME * 0.41, TIME * -0.29)) * 0.38;
}

// The rim, where it all runs over: the same line as WorldRim.reach.
float rim(vec2 p) {
	float a = atan(p.y, p.x);
	return 820.0 + 24.0 * sin(3.0 * a + 1.0) + 13.0 * sin(7.0 * a + 2.0) + 6.0 * sin(17.0 * a) + 2.5 * sin(41.0 * a + 0.6);
}

void vertex() {
	vec2 here = floor(CAMERA_POSITION_WORLD.xz);
	at = vec3(VERTEX.x + here.x, MODEL_MATRIX[3].y, VERTEX.z + here.y);
	away = length(VERTEX.xz);
	at.y += swell(at.xz) * smoothstep(95.0, 25.0, away);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float brink = 1000.0;
	if (dot(at.xz, at.xz) > 540000.0) {
		brink = rim(at.xz) - length(at.xz);
		if (brink < 0.0) {
			discard;
		}
	}
	float d = texture(depths, SCREEN_UV).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 0.0000001), 1.0);
	vec3 bed = (INV_VIEW_MATRIX * vec4(back.xyz / back.w, 1.0)).xyz;
	float under = max(at.y - bed.y, 0.0);          // how deep it is straight down, about
	float far = length(at - CAMERA_POSITION_WORLD);

	vec2 p = at.xz;
	float calm = exp(-far * 0.012);
	float e = 0.12 + far * 0.004;
	float h = ripple(p);
	vec2 slope = vec2(ripple(p + vec2(e, 0.0)) - h, ripple(p + vec2(0.0, e)) - h) / e;
	slope = slope * 0.115 * mix(0.35, 1.0, calm) * (1.0 + wet) + vec2(swell(p + vec2(0.4, 0.0)) - swell(p), swell(p + vec2(0.0, 0.4)) - swell(p)) * 2.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);

	float depth = 1.0 - exp(-under * 0.36);
	vec3 col = mix(shallow.rgb, deep.rgb, depth);
	col *= 0.90 + 0.22 * smoothstep(0.35, 0.75, h) * calm;
	float glint = smoothstep(0.675, 0.70, h) * smoothstep(0.755, 0.72, h) * calm;     // the drawn little crescents
	col = mix(col, vec3(0.86, 0.97, 0.96), glint * 0.24);

	float torn = noise(p * 1.6 + TIME * 0.22) * 0.6 + noise(p * 4.3 - TIME * 0.31) * 0.4;
	float wash = 0.26 + 0.16 * sin(TIME * 0.75 + noise(p * 0.07) * 9.0);              // in and out over the sand
	float foam = smoothstep(wash, wash * 0.45, under + (torn - 0.5) * 0.30);
	float line = fract(under * 0.85 - TIME * 0.085 + torn * 0.30);
	foam = max(foam, smoothstep(0.10, 0.03, abs(line - 0.5)) * smoothstep(1.5, 0.35, under) * smoothstep(0.35, 0.62, torn) * 0.75);
	foam *= smoothstep(260.0, 90.0, far);
	foam = max(foam, smoothstep(26.0, 0.0, brink + (noise(p * 0.07 + TIME * 0.05) - 0.5) * 26.0) * 0.85);

	ALBEDO = mix(col, vec3(0.95, 0.99, 0.98), foam);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float body = mix(0.30, 0.90, depth);
	ALPHA = clamp(max(mix(body, 0.97, pow(1.0 - facing, 3.0)), foam * 0.92), 0.0, 1.0) * smoothstep(0.0, 0.035, under);
	ROUGHNESS = mix(0.10 + 0.10 * wet, 0.85, foam) + smoothstep(60.0, 500.0, far) * 0.14;
	SPECULAR = 0.55 * (1.0 - foam);
	METALLIC = 0.0;
}
