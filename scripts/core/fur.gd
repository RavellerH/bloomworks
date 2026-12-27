class_name Fur
extends RefCounted
## Fur over a model that has none: the same mesh again and again, each a little further out, with only the
## strands of it left. One draw call each, and gone again a few steps away. What is dark, pink or grey (eyes,
## noses, ears, whiskers) stays bare.

const LAYERS := 14
const SHELL := """shader_type spatial;
render_mode cull_back;
%s
uniform float len;
uniform float fine;          // strands to the metre
varying vec3 at;
varying vec3 out_of;
varying float high;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void vertex() {
	high = (float(INSTANCE_ID) + 1.0) / %d.0;
	at = VERTEX;
	out_of = NORMAL;
	vec3 k = COLOR.rgb;
	float light = max(k.r, max(k.g, k.b));
	bool bare = light < 0.42 || (k.r - k.g > 0.24 && k.b < 0.85) %s;
	float wave = sin(at.x * fine * 0.13 + at.z * fine * 0.09) * 0.35;
	VERTEX = bare ? vec3(0.0) : VERTEX + (NORMAL + vec3(wave, -0.55, wave * 0.6 - 0.25) * high * high) * len * high;
}
void fragment() {
	vec3 p = at * fine;
	vec3 cell = floor(p);
	vec3 n = normalize(out_of);
	float strand = hash(cell);
	vec3 d = p - cell - 0.28 - 0.44 * vec3(hash(cell + 7.1), hash(cell + 19.7), hash(cell + 41.3));
	d -= n * dot(d, n);
	if (high > 0.45 + 0.55 * strand || length(d) > 0.62 * (1.0 - high * 0.72)) {
		discard;
	}
	vec3 c = colour(COLOR.rgb);
	ALBEDO = c * mix(0.62, 1.12, high) * (0.88 + 0.24 * strand);
	EMISSION = shine(COLOR.rgb) * mix(0.4, 1.0, high);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}"""
## Its own colours, straight from the corners.
const PLAIN := """vec3 colour(vec3 k) { return mix(k / 12.92, pow((k + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), k)); }
vec3 shine(vec3 k) { return vec3(0.0); }"""

static var _known := {}


## Puts a coat on every "Paint" in it. `colour` is shader code for colour(k) and shine(k) (what the corners' colours
## come to), `bare` more that has to stay bald ("|| ...").
static func grow(on: Node3D, length: float, fine: float, far: float, colour := PLAIN, bare := "") -> void:
	for mi: MeshInstance3D in on.find_children("Paint", "MeshInstance3D", true, false):
		var key := [mi.mesh, length, fine, colour, bare]
		if not _known.has(key):
			var mat := ShaderMaterial.new()
			mat.shader = Shade.of(SHELL % [colour, LAYERS, bare])
			mat.set_shader_parameter("len", length)
			mat.set_shader_parameter("fine", fine)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mi.mesh
			many.instance_count = LAYERS
			for i in LAYERS:
				many.set_instance_transform(i, Transform3D())
			many.custom_aabb = mi.mesh.get_aabb().grow(length * 1.5)
			_known[key] = [many, mat]
		var coat := MultiMeshInstance3D.new()
		coat.name = "Fur"
		coat.multimesh = _known[key][0]
		coat.material_override = _known[key][1]
		coat.layers = mi.layers
		coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coat.visibility_range_end = far
		mi.add_child(coat)
