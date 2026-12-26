shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The floor of cloud under Cloudmere: round heaps out of one tiling picture of bumps, read at three sizes.
// Where `gap` is, the cloud thins out and Moonwell can be seen through it.

uniform sampler2D bumps : repeat_enable, filter_linear_mipmap;
uniform vec4 light : source_color = vec4(1.0, 0.95, 0.90, 1.0);
uniform vec4 shade : source_color = vec4(0.72, 0.66, 0.82, 1.0);
uniform vec4 blush : source_color = vec4(1.0, 0.78, 0.76, 1.0);
uniform vec4 horizon : source_color = vec4(0.75, 0.85, 0.89, 1.0);
uniform vec3 sun = vec3(0.3, 0.6, 0.5);
uniform vec4 gap = vec4(0.0, 0.0, 55.0, 26.0);   // middle, half its length and half its width
uniform vec2 gap_way = vec2(0.0, 1.0);
uniform float tall = 34.0;
uniform float broad = 1.0;                       // how large the heaps are
uniform float bowl = 0.0;                        // how much higher it lies far out
uniform vec2 melt = vec2(260.0, 1500.0);         // where it begins to go over into the sky, and where it has
varying vec3 at;

float puff(vec2 p) {
	float d = texture(bumps, p).r;
	return sqrt(max(1.0 - d * d * 1.25, 0.0));
}

float heap(vec2 q) {
	vec2 p = q / broad;
	float wide = puff(p / 460.0 + TIME * 0.0003);
	float mid = puff(p / 150.0 + vec2(0.37, 0.11) - TIME * 0.0005);
	return wide * 0.60 + mid * 0.29 + puff(p / 52.0 + vec2(0.71, 0.53) + TIME * 0.0009) * 0.11;
}

float open_at(vec2 p) {
	vec2 d = p - gap.xy;
	vec2 q = vec2(dot(d, gap_way) / gap.z, dot(d, vec2(-gap_way.y, gap_way.x)) / gap.w);
	return 1.0 - smoothstep(0.72, 1.35, length(q));
}

void vertex() {
	at = VERTEX;
	at.y = heap(VERTEX.xz) * tall - open_at(VERTEX.xz) * 13.0 + bowl * smoothstep(900.0, 3000.0, length(VERTEX.xz));
	VERTEX = at;
}

void fragment() {
	float far = length(at.xz);
	float e = 1.4 + far * 0.012;
	float h = heap(at.xz);
	vec3 n = normalize(vec3((h - heap(at.xz + vec2(e, 0.0))) * tall, e, (h - heap(at.xz + vec2(0.0, e))) * tall));
	float fine = puff(at.xz / 24.0 - TIME * 0.002);
	float hole = open_at(at.xz);
	if (hole > 0.15 + h * 0.75 + fine * 0.25) {
		discard;
	}
	float lit = clamp(dot(n, normalize(sun)) * 0.58 + 0.08 + (h - 0.66) * 1.35 + (fine - 0.7) * 0.18, 0.0, 1.0);
	vec3 col = mix(shade.rgb, light.rgb, smoothstep(0.02, 0.92, lit));
	col = mix(col, blush.rgb * max(light.r, light.g), smoothstep(0.8, 0.35, h) * smoothstep(0.1, 0.45, lit) * 0.55);
	ALBEDO = mix(col, horizon.rgb, smoothstep(melt.x, melt.y, far) * 0.9);
}
