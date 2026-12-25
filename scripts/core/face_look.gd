class_name FaceLook
extends RefCounted
## Skin, eyes and hair that take the light the way they do in a painting, instead of in two flat colours:
## laid over the toon shader (mtoon_common) that every body here came with. `much` says how far it goes, from
## 0 (as they came) through 1 (soft) to 2 (nearer to life). Places on a face are in 32nds of its picture, as in
## tools/make_faces.py: every face here is laid out the same way.

const TOON := preload("res://addons/Godot-MToon-Shader/mtoon_common.gdshaderinc")
enum { MOUTH, IRIS, SHINE, SKIN, WHITE, BROW, LASH, LINE }

const KNOBS := """
uniform float _Much = 1.0;
uniform float _Cast = 0.45;
uniform float _Blood = 1.0;
uniform float _Sheen = 1.0;
uniform float _Strand = 0.0;
uniform float _Edge = 0.35;
varying float _grain;
varying float _gloss;
varying vec2 _dent;
uniform float _Pore = 420.0;
uniform float _Lips = 0.0;
uniform float _Wisp = 0.0;
"""

## A soft turn from light to shade, with a little red in it where the light comes through, and a sheen.
## Skin close to: pores, and a colour that is never quite even. Gone from a few steps away.
const GRAIN := """
float _speck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float _cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_speck(i), _speck(i + vec2(1.0, 0.0)), f.x), mix(_speck(i + vec2(0.0, 1.0)), _speck(i + vec2(1.0, 1.0)), f.x), f.y);
}
// One strand in a row of them, as wide as its place at the root of the wisp, thinning away to nothing.
float _point(float x, float end, float row) {
	float which = floor(x);
	float reach = 0.55 + 0.45 * _speck(vec2(which, row));
	float half_wide = 0.70 * (1.0 - pow(min(end / reach, 1.0), 1.5));
	float off = abs(fract(x) - 0.5 - (_speck(vec2(which, row + 1.0)) - 0.5) * 0.5 * end);
	float soft = 0.10 + 0.22 * end + fwidth(x);     // seen edge on, a whole row blurs into one
	return smoothstep(-soft, soft, half_wide - off) * smoothstep(1.0, 0.45, end / reach);
}
float _pores(vec2 p) {
	return _cloud(p) * 0.6 + _cloud(p * 2.1 + 7.0) * 0.4;
}
"""
const SKINNED := """
	{
		vec2 at = mainUv * _Pore;
		float close = smoothstep(0.9, 0.35, max(length(dFdx(at)), length(dFdy(at))));
		float uneven = _cloud(mainUv * _Pore * 0.045) * 0.6 + _cloud(mainUv * _Pore * 0.11) * 0.4 - 0.5;
		mainTex.rgb *= vec3(1.0) + vec3(0.05, -0.10, -0.09) * uneven;
		float here = _pores(at);
		_dent = vec2(_pores(at + vec2(0.35, 0.0)) - here, _pores(at + vec2(0.0, 0.35)) - here) * close;
		mainTex.rgb *= 1.0 + (here - 0.5) * 0.035 * close;
	}
"""

const LIGHT := """void light() {
	vec3 n = normalize(viewNormal + vec3(_dent * 0.16, 0.0));
	float nl = dot(n, LIGHT);
	float got = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, _Cast) : ATTENUATION;
	float t = clamp((nl + 0.42) / 1.42, 0.0, 1.0);
	if (LIGHT_IS_DIRECTIONAL) {
		t *= got;
		float up = smoothstep(0.08, 0.70, t);
		vec3 c = mix(shade.rgb, lit.rgb, up);
		float edge = exp(-pow((t - 0.36) / 0.17, 2.0));
		c += lit.rgb * vec3(0.19, 0.030, 0.012) * edge * _Blood * _Much;
		vec3 l = LIGHT_COLOR / 3.14159;
		DIFFUSE_LIGHT += c * l / fragment_albedo_output;
		vec3 h = normalize(LIGHT + VIEW);
		SPECULAR_LIGHT += l * _Sheen * _Much * up * (pow(max(dot(n, h), 0.0), 18.0) * 0.070 + pow(max(dot(n, h), 0.0), 90.0) * 0.09);
		float behind = pow(1.0 - max(dot(n, VIEW), 0.0), 3.2) * smoothstep(-0.35, 0.65, dot(-VIEW, LIGHT));
		SPECULAR_LIGHT += l * lit.rgb * behind * _Edge * _Much;
		SPECULAR_LIGHT += l * _gloss * up * (pow(max(dot(n, h), 0.0), 40.0) * 0.16 + pow(max(dot(n, h), 0.0), 240.0) * 0.5);
		if (_Strand > 0.0) {
			vec3 down = (VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
			vec3 along = normalize(down - n * dot(down, n) + vec3(0.0001));
			vec3 a = normalize(along + n * (0.10 + _grain * 0.55));
			vec3 b = normalize(along + n * (-0.22 + _grain * 0.70));
			float ha = dot(a, h);
			float hb = dot(b, h);
			float narrow = pow(sqrt(max(1.0 - ha * ha, 0.0)), 150.0) * 0.17;
			float broad = pow(sqrt(max(1.0 - hb * hb, 0.0)), 26.0) * 0.15;
			SPECULAR_LIGHT += l * (mix(lit.rgb, vec3(1.0, 0.95, 0.92), 0.35) * narrow * 0.8 + lit.rgb * 1.5 * broad) * smoothstep(-0.2, 0.5, nl) * got * _Strand;
		}
	} else {
		DIFFUSE_LIGHT += lit.rgb * LIGHT_COLOR / 3.14159 * t * 0.5 * smoothstep(0.0, 0.10, ATTENUATION) * sqrt(ATTENUATION) / fragment_albedo_output;
	}
}
"""

## What a brush would put on a face before anything else: where the blood is near, and where it turns away.
const PAINT := """
	{
		vec2 at = mainUv * 32.0;
		vec2 m = vec2(16.0 - abs(at.x - 16.0), at.y);
		float k = _Much;
		vec3 c = mainTex.rgb;
		vec2 q = (m - vec2(10.5, 20.5)) / vec2(2.1, 1.15);
		c *= mix(vec3(1.0), vec3(1.0, 0.80, 0.78), exp(-dot(q, q)) * 0.42 * k);
		q = (m - vec2(11.0, 16.3)) / vec2(2.7, 1.35);
		c *= mix(vec3(1.0), vec3(0.97, 0.84, 0.84), exp(-dot(q, q)) * 0.30 * k);
		float over = 15.8 - 0.95 + pow(abs(m.x - 11.3) / 2.9, 2.0) * 1.15;
		c *= mix(vec3(1.0), vec3(0.74, 0.50, 0.48), exp(-pow((m.y - over) / 0.10, 2.0)) * smoothstep(3.0, 1.6, abs(m.x - 11.0)) * 0.40 * k);
		q = (m - vec2(12.9, 14.55)) / vec2(1.7, 0.85);
		c *= mix(vec3(1.0), vec3(0.86, 0.62, 0.60), exp(-dot(q, q)) * 0.34 * k);
		float under = 18.95 - pow(abs(m.x - 11.0) / 3.4, 2.0) * 0.8;
		c *= mix(vec3(1.0), vec3(0.96, 0.78, 0.78), exp(-pow((m.y - under) / 0.20, 2.0)) * smoothstep(2.6, 1.0, abs(m.x - 11.0)) * 0.35 * k);
		c *= 1.0 + 0.055 * k * exp(-pow((at.x - 16.0) / 0.30, 2.0)) * smoothstep(17.4, 18.6, at.y) * smoothstep(21.9, 21.0, at.y);
		q = (at - vec2(16.0, 21.4)) / vec2(0.75, 0.60);
		c *= mix(vec3(1.0), vec3(1.0, 0.83, 0.80), exp(-dot(q, q)) * 0.50 * k);
		q = (at - vec2(16.0, 22.05)) / vec2(0.62, 0.17);
		c *= mix(vec3(1.0), vec3(0.72, 0.48, 0.46), exp(-dot(q, q)) * 0.42 * k);
		q = (at - vec2(16.0, 24.05)) / (vec2(1.50, 0.46) * (1.0 + vec2(0.12, 0.40) * _Lips));
		float lip = exp(-pow(dot(q, q), 1.6));
		c = mix(c, c * mix(vec3(0.86, 0.40, 0.42), vec3(1.0, 0.56, 0.55), smoothstep(23.8, 24.4, at.y)), lip * (0.50 + 0.16 * _Lips) * k);
		q = (at - vec2(16.0, 24.42)) / vec2(0.55, 0.10);
		c += vec3(0.09, 0.07, 0.07) * exp(-dot(q, q)) * k;
		q = (at - vec2(16.0, 25.05)) / vec2(0.85, 0.22);
		c *= mix(vec3(1.0), vec3(0.88, 0.70, 0.68), exp(-dot(q, q)) * 0.38 * k);
		float ear = step(m.x, 7.2) * step(m.y, 5.2);          // the fold round an ear, the ridge in it, and the hollow
		float e = length((m - vec2(3.5, 0.3)) / vec2(3.3, 4.3));
		float fold = exp(-pow((e - 0.76) / 0.065, 2.0)) * smoothstep(6.3, 5.2, m.x);
		float hollow = smoothstep(0.50, 0.22, e) * smoothstep(0.0, 0.5, m.y);
		c *= mix(vec3(1.0), vec3(0.78, 0.50, 0.48), ear * clamp(fold * 0.75 + hollow * 0.85, 0.0, 1.0) * 0.5 * k);
		c *= mix(vec3(1.0), vec3(1.0, 0.86, 0.84), ear * 0.20 * k);
		c *= 1.0 + 0.05 * k * ear * (exp(-pow((e - 0.60) / 0.06, 2.0)) + exp(-pow((e - 0.92) / 0.07, 2.0)));
		c *= mix(vec3(1.0), vec3(0.84, 0.66, 0.68), smoothstep(14.6, 10.5, at.y) * 0.24 * k);
		mainTex.rgb = c;
		q = (at - vec2(16.0, 24.40)) / vec2(1.05, 0.26);
		_gloss = exp(-dot(q, q)) * k * 0.5;
		q = (at - vec2(16.0, 20.9)) / vec2(0.42, 0.42);
		_gloss += exp(-dot(q, q)) * k * 0.28;
	}
"""

## An iris with some depth: dark under the lid, light pooled at the bottom, threads, a rim, and two lights.
const DEPTH := """
	{
		vec4 where = mainUv.x < 0.5 ? iris_a : iris_b;
		vec2 q = (mainUv - where.xy) / where.zw;
		float r = length(q);
		float turn = atan(q.y, q.x);
		float k = _Much * 0.5 + 0.35;
		vec3 c = mainTex.rgb;
		vec3 own = c;
		c *= mix(1.0, mix(0.34, 1.32, smoothstep(-0.95, 0.75, q.y)), k);
		float threads = 0.5 + 0.5 * sin(turn * 31.0 + sin(turn * 7.0) * 3.0);
		c *= 1.0 + (threads - 0.5) * 0.34 * k * smoothstep(0.25, 0.5, r) * smoothstep(0.98, 0.7, r);
		c += (own * 1.5 + 0.05) * exp(-pow((r - 0.60) / 0.21, 2.0)) * smoothstep(0.05, 0.85, q.y) * 0.75 * k;
		c *= mix(1.0, 0.36, smoothstep(0.80, 1.0, r) * k);
		mainTex.rgb = mix(c, vec3(1.0), 0.8 * smoothstep(0.13, 0.06, length(q - vec2(0.33, 0.38))) * min(k * 1.2, 1.0));
	}
"""
## The white of an eye is never white, and least of all under the lid.
const LID := """
	{
		vec4 where = mainUv.x < 0.5 ? iris_a : iris_b;
		float y = (mainUv.y - where.y) / where.w;
		mainTex.rgb *= mix(vec3(1.0), mix(vec3(0.62, 0.54, 0.62), vec3(1.0, 0.985, 0.98), smoothstep(-1.05, 0.10, y)), min(_Much * 0.5 + 0.3, 1.0));
	}
"""

## Lashes and the line of the lid, darker than they came.
const DARK := "	mainTex.rgb *= mix(1.0, 0.45, min(_Much * 0.5, 1.0));\n"
## Hair, a strand at a time: fine lines along it, no two as light, that come to a point at the ends (_Wisp).
const STRANDS := """
	_grain = (dot(mainTex.rgb, vec3(0.34)) - 0.45) * 0.6;
	if (_Strand > 0.0) {
		float x = mainUv.x + 0.0035 * sin(mainUv.y * 9.0 + mainUv.x * 40.0);
		float wide = fwidth(mainUv.x);
		float lock = _cloud(vec2(x * 40.0, mainUv.y * 1.3)) - 0.5;
		float mid = (_cloud(vec2(x * 130.0, mainUv.y * 2.2 + 3.0)) - 0.5) * smoothstep(0.55, 0.18, wide * 130.0);
		float fine = (_cloud(vec2(x * 380.0, mainUv.y * 3.0 + 9.0)) - 0.5) * smoothstep(0.55, 0.18, wide * 380.0);
		float strand = lock * 0.9 + mid * 0.8 + fine * 0.8;
		mainTex.rgb *= 1.0 + strand * 0.25;
		_grain += strand * 0.34;
		_dent = vec2(mid + fine, 0.0) * 0.45;
		if (_Wisp > 0.0) {
			float end = clamp((mainUv.y - 1.0 + _Wisp) / _Wisp, 0.0, 1.0);
			float bare = (1.0 - _point(x * 22.0, end, 0.0)) * (1.0 - _point(x * 41.0, end, 3.0)) * (1.0 - _point(x * 77.0, end, 7.0));
			mainTex.a *= 1.0 - bare * smoothstep(0.0, 0.12, end);
		}
	}
"""
const WHERE := "uniform vec4 iris_a;\nuniform vec4 iris_b;\n"
const EXTRA := {SKIN: SKINNED + PAINT, IRIS: DEPTH, WHITE: LID, LASH: DARK, LINE: DARK}
const MUCH := 2.0

static var _made := {}
static var _shaped := {}


## Any toon shader's code, with our light in it, and `extra` done to the picture first.
static func over(code: String, extra := "", more := "") -> String:
	var i := code.find("void light() {")
	code = code.substr(0, i) + LIGHT
	if extra != "" and extra != STRANDS:
		code = code.replace("shade = texture(_ShadeTexture, mainUv);", "shade = mainTex;")
	extra = "	_grain = 0.0;\n	_gloss = 0.0;\n	_dent = vec2(0.0);\n" + extra
	code = code.replace("uniform vec4 _ShadeColor", KNOBS + GRAIN + more + "uniform vec4 _ShadeColor")
	return code.replace("	// alpha\n	float alpha = _Color.a * mainTex.a;", extra + "	// alpha\n	float alpha = _Color.a * mainTex.a;")


## The thin ends of hair, that light comes through: drawn over the solid part of it (see Wardrobe._dyed).
static func veil(code: String) -> String:
	return code.replace("render_mode cull_disabled;", "render_mode cull_disabled, depth_draw_never;").replace("	if (_AlphaCutoutEnable > 0.5 && alpha < _Cutoff) { discard; }", "	if (alpha < 0.01 || alpha > 0.985) { discard; }\n	ALPHA = alpha;")


## The same material, in the new light.
static func redo(mat: ShaderMaterial, extra := "", more := "") -> ShaderMaterial:
	var code: String = mat.shader.code
	if "#include" in code:
		var head := code.substr(0, code.find("#include"))
		code = head + TOON.code
	if "_Blood" in code:
		return mat
	var key := str(hash(code + extra))
	if not _made.has(key):
		var shader := Shader.new()
		shader.code = over(code, extra, more)
		_made[key] = shader
	var out: ShaderMaterial = mat.duplicate()
	out.shader = _made[key]
	return out


## Where each iris lies on its picture: [middle x, middle y, half width, half height] for either eye.
static func irises(mesh: Mesh) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var uv: PackedVector2Array = mesh.surface_get_arrays(IRIS)[Mesh.ARRAY_TEX_UV]
	for side in 2:
		var box := Rect2()
		var first := true
		for p in uv:
			if (p.x < 0.5) == (side == 0):
				box = Rect2(p, Vector2.ZERO) if first else box.expand(p)
				first = false
		out.append(Vector4(box.get_center().x, box.get_center().y, maxf(box.size.x / 2.0, 0.001), maxf(box.size.y / 2.0, 0.001)))
	return out


## One part of a face, in the new light. `at` is where its irises are.
static func part(mat: ShaderMaterial, s: int, at: Array[Vector4]) -> ShaderMaterial:
	mat = redo(mat, EXTRA.get(s, ""), WHERE)
	mat.next_pass = null
	mat.set_shader_parameter("iris_a", at[0])
	mat.set_shader_parameter("iris_b", at[1])
	mat.set_shader_parameter("_Much", MUCH)
	if s != SKIN:
		mat.set_shader_parameter("_Cast", 0.15 if s == IRIS else 0.3)
		mat.set_shader_parameter("_Blood", 0.0)
		mat.set_shader_parameter("_Sheen", 0.0)
		mat.set_shader_parameter("_Edge", 0.0)
	return mat


# ---- the shape of it ----

const EYES := 1.444            # how high her eyes are, and how far from the middle
const APART := 0.036


## How far a point of the face comes forward: a bridge to the nose, and lips, and a brow; and eyes
## that lie a little way in under it.
static func _forward(x: float, y: float) -> float:
	var down := (EYES - y) / (APART * 2.0)
	var nose := exp(-pow(x / 0.0078, 2.0)) * smoothstep(-0.12, 0.34, down) * (1.0 - smoothstep(0.40, 0.55, down)) * 0.0046
	var lips := exp(-pow(x / 0.017, 2.0)) * (exp(-pow((down - 0.70) / 0.055, 2.0)) * 0.0014 + exp(-pow((down - 0.80) / 0.055, 2.0)) * 0.0020)
	var root := exp(-pow(x / 0.0085, 2.0)) * smoothstep(-0.62, -0.30, down) * (1.0 - smoothstep(-0.12, 0.34, down)) * 0.0026
	var ridge := exp(-pow((absf(x) - 0.034) / 0.026, 2.0)) * exp(-pow((y - 1.4775) / 0.0085, 2.0)) * 0.0022
	var set_in := (1.0 - smoothstep(0.55, 1.45, Vector2((absf(x) - APART) / 0.030, (y - EYES - 0.003) / 0.022).length())) * 0.0055
	return nose + lips + root + ridge - set_in


static func _moved(v: Vector3, k: float, s: int) -> Vector3:
	var ear := maxf(absf(v.x) - 0.084, 0.0) * smoothstep(-0.004, -0.020, v.z) * 0.35 * k   # ears lie closer
	v.x -= ear * signf(v.x)
	if v.z < -0.02:
		return v
	var front := smoothstep(-0.02, 0.03, v.z)
	var down := (EYES - v.y) / (APART * 2.0)
	var out := v
	# As slender a jaw as she had, with only the very point of the chin taken off.
	out.x *= 1.0 - 0.055 * smoothstep(0.35, 0.95, down) * k * front
	out.y += 0.0022 * exp(-pow(v.x / 0.009, 2.0)) * smoothstep(1.05, 1.25, down) * k * front
	out.z += _forward(v.x, v.y) * k * front
	var eye := Vector2(APART * signf(v.x), EYES)
	var off := Vector2(v.x, v.y) - eye
	var near := 1.0 - smoothstep(0.026, 0.046, off.length())
	out.x -= off.x * 0.11 * near * k
	out.y -= off.y * 0.15 * near * k
	if s == IRIS:
		out.x += off.x * 0.12 * k
		out.y += off.y * 0.10 * k
	elif s in [LASH, LINE]:
		out.z += 0.0008 * k
	elif s == SHINE:                                        # the light in them is smaller, and further up
		out.x -= (off.x + 0.004) * 0.42 * k
		out.y -= (off.y - 0.009) * 0.42 * k
	return out


## What a player may change about the shape of her own: each is a shape of the mesh, from -1 to 1.
const FORMS := ["eye_size", "eye_high", "eye_apart", "eye_tilt", "nose", "mouth", "jaw", "chin", "ears"]


static func _formed(v: Vector3, form: String, s: int) -> Vector3:
	var side := signf(v.x)
	var ax := absf(v.x)
	var down := (EYES - v.y) / (APART * 2.0)
	var front := smoothstep(-0.02, 0.03, v.z)
	var out := v
	if form.begins_with("eye"):
		var off := Vector2(ax - APART, v.y - EYES)
		var near := (1.0 - smoothstep(1.0, 1.9, Vector2(off.x / 0.040, off.y / 0.026).length())) * smoothstep(0.0, 0.014, ax) * front
		match form:
			"eye_size":
				out += Vector3(off.x * side * 0.17, off.y * 0.20, 0.0) * near
			"eye_high":
				out.y += 0.0045 * near
			"eye_apart":
				out.x += 0.0032 * side * near
			"eye_tilt":
				out.y += off.x * 0.16 * near
		return out
	match form:
		"nose":
			var here := exp(-pow(v.x / 0.012, 2.0)) * smoothstep(0.02, 0.36, down) * (1.0 - smoothstep(0.42, 0.60, down)) * front
			out.z += 0.0042 * here
			out.x *= 1.0 + 0.22 * here
		"mouth":
			var off := Vector2(v.x, v.y - 1.3905)
			var near := 1.0 if s == MOUTH else (1.0 - smoothstep(1.0, 2.0, Vector2(off.x / 0.024, off.y / 0.010).length())) * front
			out += Vector3(off.x * 0.24, off.y * 0.12, 0.0) * near
		"jaw":
			if s == SKIN:
				out.x *= 1.0 + 0.11 * smoothstep(0.30, 0.85, down) * front
		"chin":
			if s == SKIN:
				out.y += 0.0042 * exp(-pow(v.x / 0.014, 2.0)) * smoothstep(0.98, 1.25, down) * front
				out.x *= 1.0 + 0.10 * exp(-pow((down - 1.12) / 0.11, 2.0)) * front
		"ears":
			if s == SKIN:
				var held := smoothstep(0.083, 0.094, ax) * smoothstep(0.0, -0.012, v.z) * smoothstep(1.395, 1.41, v.y) * smoothstep(1.485, 1.47, v.y)
				out += Vector3((ax - 0.083) * side * 0.35, (v.y - 1.442) * 0.24, (v.z + 0.02) * 0.20) * held
	return out


## The same face, a little less like a drawing: with a bridge to its nose, and lips, and a softer point to the chin, and deeper eyes. Every
## expression it knows comes along.
static func reshape(mesh: ArrayMesh, k := 1.0, forms := []) -> ArrayMesh:
	if _shaped.has(mesh):
		return _shaped[mesh]
	var out := ArrayMesh.new()
	out.blend_shape_mode = mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count():
		out.add_blend_shape(mesh.get_blend_shape_name(i))
	for form: String in forms:
		out.add_blend_shape("Form_" + form)
	for s in mesh.get_surface_count():
		var base := mesh.surface_get_arrays(s)
		var shapes := mesh.surface_get_blend_shape_arrays(s)
		for arrays: Array in [base] + shapes:
			var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in at.size():
				var v := at[i]
				if s in [SKIN, MOUTH] and v.z > 0.0:
					var e := 0.0008
					facing[i] = (facing[i] - Vector3(_forward(v.x + e, v.y) - _forward(v.x - e, v.y), _forward(v.x, v.y + e) - _forward(v.x, v.y - e), 0.0) / (2.0 * e) * k * 0.8).normalized()
				at[i] = _moved(v, k, s)
			arrays[Mesh.ARRAY_VERTEX] = at
			arrays[Mesh.ARRAY_NORMAL] = facing
		for form: String in forms:
			var with: Array = shapes[0].duplicate()
			var to: PackedVector3Array = base[Mesh.ARRAY_VERTEX].duplicate()
			for i in to.size():
				to[i] = _formed(to[i], form, s)
			with[Mesh.ARRAY_VERTEX] = to
			with[Mesh.ARRAY_NORMAL] = base[Mesh.ARRAY_NORMAL]
			with[Mesh.ARRAY_TANGENT] = base[Mesh.ARRAY_TANGENT]
			shapes.append(with)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base, shapes, {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if base[Mesh.ARRAY_BONES].size() / base[Mesh.ARRAY_VERTEX].size() == 8 else 0)
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	_shaped[mesh] = out
	return out


## The skin of a body, to go with the face.
static func skin(mat: ShaderMaterial) -> ShaderMaterial:
	mat = redo(mat, SKINNED)
	mat.set_shader_parameter("_Pore", 700.0)
	mat.next_pass = null
	mat.set_shader_parameter("_Much", MUCH)
	mat.set_shader_parameter("_Cast", 0.8)
	return mat


## What cloth and hair ask of the light.
static func cloth(mat: ShaderMaterial, hair := false) -> void:
	mat.set_shader_parameter("_Much", 1.2)
	mat.set_shader_parameter("_Cast", 0.75 if hair else 0.85)
	mat.set_shader_parameter("_Blood", 0.0)
	mat.set_shader_parameter("_Sheen", 0.0 if hair else 0.12)
	mat.set_shader_parameter("_Strand", 1.5 if hair else 0.0)
	mat.set_shader_parameter("_Edge", 0.75 if hair else 0.4)
