shader_type spatial;
// What is left of her before she is mended: the same rock and the same snow as the mountain round her, so that
// nobody would take it for anything else. `rock` and `snow` are the terrain's own pictures.

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 left_eye = vec3(0.0, -999.0, 0.0);
uniform vec3 right_eye = vec3(0.0, -999.0, 0.0);
uniform float hollow = 14.0;     // how wide her eyes were
uniform float chips = 2.6;       // metres

varying vec3 at;
varying vec3 way;
varying float deep;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float lumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float crag(vec3 p) {
	return abs(lumps(p * vec3(0.11, 0.045, 0.11)) - 0.5) * 2.0 + abs(lumps(p * vec3(0.26, 0.12, 0.26) + 7.0) - 0.5) * 0.9;
}

void vertex() {
	float eye = min(distance(VERTEX, left_eye), distance(VERTEX, right_eye));
	deep = 1.0 - smoothstep(hollow * 0.55, hollow, eye);
	VERTEX -= NORMAL * (crag(VERTEX) * chips * COLOR.a + deep * hollow * 0.55);
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	vec3 flat_way = normalize(cross(dFdy(at), dFdx(at)));
	vec3 n = normalize(mix(normalize(way), flat_way * sign(dot(flat_way, way) + 0.0001), 0.55));
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 stone = texture(rock, at.zy * vec2(0.09, 0.03)).rgb * w.x + texture(rock, at.xz * 0.09).rgb * w.y + texture(rock, at.xy * vec2(0.09, 0.03)).rgb * w.z;
	vec3 white = texture(snow, at.xz * 0.09).rgb;
	float lies = smoothstep(0.50, 0.58, n.y + (lumps(at * 0.16) - 0.5) * 0.55 + (lumps(at * 0.6) - 0.5) * 0.12) * COLOR.r;
	vec3 c = mix(stone, white, lies);
	c *= mix(1.0, 0.16, deep);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
}
