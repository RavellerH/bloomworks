class_name FaceLook
extends RefCounted
## Skin, eyes and hair that take the light the way they do in a painting, instead of in two flat colours:
## laid over the toon shader (mtoon_common) that every body here came with. `much` says how far it goes, from
## 0 (as they came) through 1 (soft) to 2 (nearer to life). Places on a face are in 32nds of its picture, as in
## tools/make_faces.py: every face here is laid out the same way.

const TOON := preload("res://addons/Godot-MToon-Shader/mtoon_common.gdshaderinc")
const PEOPLE := 1 << 10        # the light that goes about with her after dark falls on people, and not on every leaf she passes
enum { MOUTH, IRIS, SHINE, SKIN, WHITE, BROW, LASH, LINE }
const TALLER := 0.118       # by how much the witch's shoulders are higher than the shader's own marks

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
varying vec3 rest;
uniform int _Kind = 0;
uniform float _Satin = 0.0;
uniform float _ByUv = 0.0;
uniform float _Pore = 420.0;
uniform float _Lips = 0.0;
uniform float _Rouge = 1.0;
uniform float _Wisp = 0.0;
uniform float _Fine = 0.0;
uniform float _Lift = 0.0;        // how much higher their shoulders are than those the numbers below were taken from
uniform float _Edged = 0.0;       // the mesh knows how far it is to the cloth's edge (ClothEdge)
uniform float _Band = 0.0;        // embroidered along it
uniform float _Folded = 0.0;      // its folds are modelled, and the shade in them painted into its points
uniform vec3 _Lace = vec3(0.0);  // lace: how often the flower comes along the strip, its width against its height, and whether the picture brings its own colour. A cord: minus its twists
uniform vec3 _Gilt : source_color = vec3(0.88, 0.64, 0.27);
varying float hem;
varying float _thread;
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
float _cloud3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = i.z * 57.31;
	vec4 lo = vec4(_speck(i.xy + a), _speck(i.xy + vec2(1.0, 0.0) + a), _speck(i.xy + vec2(0.0, 1.0) + a), _speck(i.xy + vec2(1.0, 1.0) + a));
	a += 57.31;
	vec4 hi = vec4(_speck(i.xy + a), _speck(i.xy + vec2(1.0, 0.0) + a), _speck(i.xy + vec2(0.0, 1.0) + a), _speck(i.xy + vec2(1.0, 1.0) + a));
	vec4 m = mix(lo, hi, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}
float _pores(vec2 p) {
	return _cloud(p) * 0.6 + _cloud(p * 2.1 + 7.0) * 0.4;
}
"""
## Where a body bends: knees, elbows, knuckles, and the blood near the ends of the fingers. `rest` is where a place
## lies when she stands with her arms out, and the joints are the ones on her left.
const BENDS := """
uniform vec3 _Knee;
uniform vec3 _Elbow;
uniform vec3 _Wrist;
uniform vec3 _Ankle;
uniform vec3 _Knuckles[9];
vec3 _bent(vec3 c) {
	vec3 m = vec3(abs(rest.x), rest.yz);
	vec3 rose = vec3(1.0, 0.66, 0.62);
	vec3 deep = vec3(0.70, 0.42, 0.40);
	vec3 d = m - _Knee;
	float leg = step(m.y, _Knee.y + 0.25) * step(m.x, _Elbow.x * 0.8);
	float front = smoothstep(-0.010, 0.030, d.z) * leg;
	vec2 q = vec2(d.x, d.y - 0.004) / vec2(0.032, 0.040);
	float cap = exp(-pow(dot(q, q), 1.4)) * front;
	c *= mix(vec3(1.0), rose, cap * 0.72);
	c *= 1.0 + 0.08 * exp(-dot(q, q) * 5.0) * front;
	float under = d.y + 0.050 - d.x * d.x * 9.0;
	c *= mix(vec3(1.0), deep, exp(-pow(under / 0.011, 2.0)) * smoothstep(0.045, 0.015, abs(d.x)) * front * 0.50);
	float over = d.y - 0.052 + d.x * d.x * 9.0;
	c *= mix(vec3(1.0), deep, exp(-pow(over / 0.013, 2.0)) * smoothstep(0.045, 0.015, abs(d.x)) * front * 0.28);
	c *= mix(vec3(1.0), deep, exp(-pow((abs(d.x) - 0.040) / 0.011, 2.0)) * exp(-pow(d.y / 0.045, 2.0)) * front * 0.42);
	float back = smoothstep(0.005, -0.030, d.z) * leg;
	c *= mix(vec3(1.0), deep, (exp(-pow((d.y - 0.006 - d.x * d.x * 4.0) / 0.0045, 2.0)) * smoothstep(0.050, 0.010, abs(d.x)) * 0.26 + exp(-pow(d.y / 0.030, 2.0)) * 0.22) * back);
	c *= 1.0 + 0.08 * exp(-pow(d.x / 0.013, 2.0)) * front * smoothstep(-0.07, -0.12, d.y) * smoothstep(_Ankle.y, _Ankle.y + 0.08, m.y);
	d = (m - _Ankle) / vec3(0.045, 0.030, 0.050);
	c *= mix(vec3(1.0), rose, exp(-dot(d, d)) * leg * 0.4);
	d = m - _Elbow;
	float bend = exp(-pow(d.x / 0.030, 2.0));
	c *= mix(vec3(1.0), rose, bend * smoothstep(0.004, -0.022, d.z) * 0.60);
	c *= mix(vec3(1.0), deep, exp(-pow(d.x / 0.005, 2.0)) * smoothstep(0.004, 0.022, d.z) * 0.32);
	d = m - _Wrist;
	c *= mix(vec3(1.0), deep, (exp(-pow((d.x - 0.004) / 0.0030, 2.0)) + 0.6 * exp(-pow((d.x + 0.007) / 0.0026, 2.0))) * smoothstep(0.004, -0.010, d.y) * 0.26);
	for (int i = 0; i < 9; i++) {
		vec3 k = (m - _Knuckles[i] - vec3(0.0, 0.004, 0.0)) / 0.0095;
		c *= mix(vec3(1.0), rose, exp(-dot(k, k)) * 0.62);
	}
	c *= mix(vec3(1.0), vec3(1.0, 0.80, 0.79), smoothstep(0.125, 0.185, d.x) * 0.60);
	c *= mix(vec3(1.0), vec3(0.72, 0.54, 0.56), smoothstep(-0.001, 0.069, rest.y - _Elbow.y) * step(m.x, 0.07) * 0.62 * _Fine);     // under her chin
	return c;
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
		float plane = smoothstep(0.03, 1.04, t);
		up = mix(up, plane, _Fine);
		vec3 c = mix(shade.rgb * mix(1.0, _Strand > 0.0 ? 0.62 : 0.80, _Fine), lit.rgb * mix(1.0, 0.92, _Fine), up);
		float edge = exp(-pow((t - 0.36) / 0.17, 2.0));
		c += lit.rgb * vec3(0.19, 0.030, 0.012) * edge * _Blood * _Much * mix(1.0, 0.55, _Fine);
		c += vec3(0.013, 0.012, 0.016) * _Edged * _Fine * up;     // even black cloth shows its folds
		c = mix(c, _Gilt * mix(0.34, 1.0, up), _thread);
		if (_Kind == 7) {     // metal shows what is about it: the ground dark, the sky light, and a bright line between
			float at = dot(reflect(-VIEW, n), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
			c *= mix(0.46, 1.22, smoothstep(-0.55, 0.60, at)) + 0.75 * exp(-pow((at - 0.10) / 0.15, 2.0)) * up;
		}
		vec3 l = LIGHT_COLOR / 3.14159;
		l = mix(l, vec3(dot(l, vec3(0.30, 0.59, 0.11))), 0.55 * _Fine);     // an evening sun lies on people, and doesn't dye them
		DIFFUSE_LIGHT += c * l / fragment_albedo_output;
		vec3 h = normalize(LIGHT + VIEW);
		SPECULAR_LIGHT += l * _Sheen * _Much * up * (pow(max(dot(n, h), 0.0), 18.0) * 0.070 + pow(max(dot(n, h), 0.0), 90.0) * 0.09);
		float behind = pow(1.0 - max(dot(n, VIEW), 0.0), 3.2) * smoothstep(-0.35, 0.65, dot(-VIEW, LIGHT));
		SPECULAR_LIGHT += l * lit.rgb * behind * _Edge * _Much;
		SPECULAR_LIGHT += l * _gloss * up * (pow(max(dot(n, h), 0.0), 40.0) * 0.16 + pow(max(dot(n, h), 0.0), 240.0) * 0.5);
		SPECULAR_LIGHT += l * _thread * _Gilt * up * pow(max(dot(n, h), 0.0), 14.0) * 0.55;
		if (_Satin > 0.0) {      // a wide shine of the cloth's own colour, and a narrow one
			float nh = max(dot(n, h), 0.0);
			SPECULAR_LIGHT += l * _Satin * up * (lit.rgb * 2.2 * pow(nh, 9.0) * 0.16 + vec3(1.0, 0.97, 0.94) * pow(nh, 55.0) * 0.10);
		}
		if (_Strand > 0.0) {
			vec3 down = (VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
			vec3 along = normalize(down - n * dot(down, n) + vec3(0.0001));
			vec3 a = normalize(along + n * (0.10 + _grain * 0.55));
			vec3 b = normalize(along + n * (-0.22 + _grain * 0.70));
			float ha = dot(a, h);
			float hb = dot(b, h);
			float narrow = pow(sqrt(max(1.0 - ha * ha, 0.0)), 150.0) * 0.17;
			float broad = pow(sqrt(max(1.0 - hb * hb, 0.0)), 26.0) * 0.15;
			narrow *= 1.0 + _Fine * (0.5 + 2.4 * _grain);
			broad *= 1.0 + _Fine * 0.7;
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
		c *= mix(vec3(1.0), vec3(1.0, 0.80, 0.78), exp(-dot(q, q)) * 0.42 * k * _Rouge);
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
		c = mix(c, c * mix(vec3(0.86, 0.40, 0.42), vec3(1.0, 0.56, 0.55), smoothstep(23.8, 24.4, at.y)), lip * (0.50 + 0.16 * _Lips) * k * _Rouge);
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
		if (_Fine > 0.0) {           // the sides of the nose, the hollow under a cheekbone, the line where lips meet, the shadow under the hair
			float flank = exp(-pow((abs(at.x - 16.0) - 0.72) / 0.30, 2.0)) * smoothstep(15.6, 17.6, at.y) * smoothstep(21.6, 20.6, at.y);
			c *= mix(vec3(1.0), vec3(0.80, 0.58, 0.55), flank * 0.42 * _Fine);
			q = (at - vec2(16.0, 21.75)) / vec2(1.15, 0.34);
			c *= mix(vec3(1.0), vec3(0.74, 0.50, 0.48), exp(-dot(q, q)) * 0.45 * _Fine);
			q = (m - vec2(8.7, 23.0)) / vec2(1.7, 2.3);
			c *= mix(vec3(1.0), vec3(0.86, 0.68, 0.66), exp(-dot(q, q)) * 0.42 * _Fine);
			q = (m - vec2(10.2, 19.2)) / vec2(1.9, 0.75);
			c *= 1.0 + 0.05 * exp(-dot(q, q)) * _Fine;
			float meet = 24.02 + 0.10 * cos((at.x - 16.0) * 2.6);
			float mouth = smoothstep(1.62, 0.9, abs(at.x - 16.0));
			c *= mix(vec3(1.0), vec3(0.50, 0.24, 0.26), exp(-pow((at.y - meet) / 0.085, 2.0)) * mouth * 0.40 * _Fine);
			q = (at - vec2(16.0, 23.72)) / vec2(1.15, 0.24);
			c *= mix(vec3(1.0), mix(vec3(0.86, 0.62, 0.60), vec3(0.84, 0.42, 0.44), _Rouge), exp(-dot(q, q)) * 0.50 * _Fine);
			q = (at - vec2(16.0, 24.36)) / vec2(1.05, 0.30);
			c *= mix(vec3(1.0), mix(vec3(0.92, 0.70, 0.68), vec3(0.96, 0.50, 0.52), _Rouge), exp(-dot(q, q)) * 0.46 * _Fine);
			c *= mix(vec3(1.0), vec3(0.78, 0.60, 0.62), smoothstep(14.8, 11.0, at.y) * 0.36 * _Fine);
		}
		mainTex.rgb = c;
		q = (at - vec2(16.0, 24.40)) / vec2(1.05, 0.26);
		_gloss = exp(-dot(q, q)) * k * 0.5 * _Rouge;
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
## What a thing is made of (_Kind): cotton, wool, satin, leather, velvet, fur, gold. Threads are measured on the
## body itself, so they're as fine on a sleeve as on a hem, and are gone before they could shimmer.
enum { PLAIN, COTTON, WOOL, SATIN, LEATHER, VELVET, FUR, METAL }
const THREADS := """
	if (_Kind > 0) {
		// Threads go round her and down her, along the sleeves and round those.
		vec3 here = _ByUv > 0.5 ? vec3(mainUv * 0.25, 0.0) : rest;
		vec2 at = _ByUv > 0.5 ? here.xy : abs(rest.x) > 0.175 && rest.y > 1.10 + _Lift ? vec2(rest.x, atan(rest.z, rest.y - 1.26 - _Lift) * 0.052) : vec2(atan(rest.x, rest.z) * (rest.y > 0.92 ? 0.13 : 0.26), rest.y);
		float wide = max(length(dFdx(here)), length(dFdy(here))) + 0.00001;
		// Cloth is never quite flat: soft creases, a hand's breadth apart.
		vec3 c = here * vec3(24.0, 11.0, 24.0);
		float crease = _cloud3(c + _cloud3(c * 0.6 + 5.0) * 1.8);
		float deep = _Kind == 3 ? 0.0042 : _Kind == 4 ? 0.0016 : _Kind == 7 ? 0.0 : 0.0032;
		_dent += clamp(vec2(-dFdx(crease), dFdy(crease)) * deep / wide, vec2(-0.5), vec2(0.5)) * smoothstep(0.012, 0.004, wide) / 0.16;
		mainTex.rgb *= 1.0 + (crease - 0.5) * 0.09 * step(0.0001, deep);
		mainTex.rgb *= mix(vec3(1.0), mix(vec3(0.42, 0.36, 0.46), vec3(1.04), smoothstep(0.30, 0.96, COLOR.r)), _Folded);
		if (_Fine > 0.0 && _Edged > 0.5 && _Kind != 7 && _Lace.x == 0.0) {
			// Folds that hang: long ones down a skirt and a leg, slanting ones across a body.
			vec3 f = here.y < 0.98 ? here * vec3(30.0, 3.2, 30.0) : vec3(here.x * 17.0 + here.y * 9.0, here.y * 15.0 - abs(here.x) * 12.0, here.z * 17.0);
			float fold = _cloud3(f + _cloud3(f * 0.5 + 3.0) * 0.9);
			_dent += clamp(vec2(-dFdx(fold), dFdy(fold)) * 0.013 / wide, vec2(-1.6), vec2(1.6)) * smoothstep(0.012, 0.004, wide) * (_Kind == 4 ? 0.4 : 1.0) / 0.16 * mix(0.5, 0.22, _Folded);
			mainTex.rgb *= mix(mix(0.74, 0.93, _Folded), mix(1.12, 1.03, _Folded), smoothstep(0.22, 0.70, fold));
			// The edge turned in and sewn down.
			float along = at.x + at.y;
			float soft = max(fwidth(hem), 0.0002);
			float seen = smoothstep(0.0040, 0.0012, soft);
			mainTex.rgb *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.0035 + soft, hem)) - 0.16 * exp(-pow((hem - 0.0105) / 0.0022, 2.0)) * seen;
			float sewn = smoothstep(0.0011 + soft, 0.0011, abs(hem - 0.0085)) * smoothstep(0.30, 0.42, abs(fract(along * 105.0) - 0.5) + 0.12) * seen;
			_thread = sewn * 0.55;
			// It is as thick as the cloth: it rounds away at the very edge, and steps down where the turned part ends.
			vec2 out_ = vec2(-dFdx(hem), dFdy(hem)) / soft * seen;
			_dent += out_ * (4.5 * (1.0 - smoothstep(0.0004, 0.0042, hem)) - 1.8 * exp(-pow((hem - 0.0128) / 0.0016, 2.0)));
			if (!FRONT_FACING) {
				mainTex.rgb *= vec3(0.66, 0.63, 0.70);
			}
			if (_Band > 0.0 && here.y < 0.80) {      // two lines, and between them a row of small moons and seeds
				vec2 b = vec2(fract(along / 0.046) - 0.5, (hem - 0.0300) / 0.0125);
				vec2 p = vec2(b.x * 3.68, b.y);
				float px = soft / 0.0125 + 0.04;
				float moon = smoothstep(px, 0.0, length(p) - 0.62) * smoothstep(-px, 0.0, length(p - vec2(0.26, 0.10)) - 0.54);
				vec2 q = vec2((abs(b.x) - 0.5) * 3.68, b.y);
				float seed = smoothstep(px, 0.0, abs(q.x) * 1.9 + abs(q.y) * 0.95 - 0.42);
				float lines = smoothstep(px, 0.0, abs(abs(b.y) - 1.05) - 0.09);
				float stitch = 0.72 + 0.28 * sin((hem * 1.0 + along) * 2600.0) * smoothstep(0.0012, 0.0004, soft);
				_thread = max(_thread, max(max(moon, seed), lines) * stitch * _Band * smoothstep(0.0075, 0.0025, soft));
			}
		}
		if (_Kind == 1 || _Kind == 2 || _Kind == 6) {
			float f = _Kind == 2 ? 300.0 : _Kind == 6 ? 150.0 : 420.0;
			float near = smoothstep(0.42, 0.14, wide * f);
			vec2 p = at * f;
			float thread;
			vec2 tilt;
			if (_Kind == 2) {      // a twill: ribs that run aslant
				float s = p.x + p.y;
				thread = 0.5 + 0.5 * sin(s * 6.2832);
				tilt = vec2(cos(s * 6.2832)) * 0.5;
			} else if (_Kind == 6) {
				thread = _pores(p);
				tilt = vec2(_pores(p + vec2(0.4, 0.0)) - thread, _pores(p + vec2(0.0, 0.4)) - thread) * 4.0;
			} else {               // over one and under the next
				float over = step(0.5, fract((floor(p.x) + floor(p.y)) * 0.5));
				vec2 q = fract(p) - 0.5;
				thread = over > 0.25 ? cos(q.x * 3.1416) : cos(q.y * 3.1416);
				tilt = over > 0.25 ? vec2(q.x, 0.0) : vec2(0.0, q.y);
			}
			mainTex.rgb *= 1.0 + (thread - 0.62) * (_Kind == 6 ? 0.55 : 0.24) * near;
			_dent += tilt * 1.4 * near;
		} else if (_Kind == 4) {   // leather: a fine pebble, worn paler where it bends
			float near = smoothstep(0.9, 0.3, wide * 240.0);
			float grain = _cloud3(here * 240.0) * 0.6 + _cloud3(here * 510.0) * 0.4;
			_dent += clamp(vec2(-dFdx(grain), dFdy(grain)) * 0.0007 / wide, vec2(-0.6), vec2(0.6)) * near / 0.16;
			mainTex.rgb *= 1.0 + (grain - 0.5) * 0.15 * near + (crease - 0.5) * 0.16;
		}
	}
"""
## Lace: a net with a flower in it again and again, a row of eyelets above and scallops below. And cord, twisted.
const LACE := """
	if (_Lace.z > 0.5) {
		mainTex.rgb = texture(_MainTex, vec2(0.5)).rgb;
	}
	if (_Lace.x > 0.0) {
		vec2 q = vec2(fract(mainUv.x * _Lace.x) - 0.5, mainUv.y);
		vec2 p = vec2(q.x * _Lace.y, q.y);
		float px = max(fwidth(mainUv.y), fwidth(mainUv.x) * _Lace.x * _Lace.y) + 0.004;
		float low = 0.80 + 0.19 * sqrt(max(1.0 - 4.0 * q.x * q.x, 0.0)) - q.y;
		vec2 c = p - vec2(0.0, 0.50);
		float r = length(c);
		float petal = 0.25 * (0.70 + 0.30 * cos(atan(c.y, c.x) * 6.0 + 3.1416)) - r;
		float solid = max(max(smoothstep(-px, px, petal), smoothstep(px, -px, q.y - 0.17)), smoothstep(px, -px, low - 0.10));
		vec2 g = abs(fract(vec2(p.x + p.y, p.x - p.y) * 5.6) - 0.5);
		float hole = smoothstep(-px, px, (0.36 - max(g.x, g.y)) / 5.6) * (1.0 - solid);
		float dot_ = min(length(vec2((abs(q.x) - 0.25) * _Lace.y, q.y - 0.085)) - 0.045, r - 0.045);
		hole = max(hole, smoothstep(px, -px, dot_));
		float near = smoothstep(0.11, 0.04, px);
		if (low < 0.0 || hole * near > 0.5) {
			discard;
		}
		mainTex.rgb *= mix(1.0, mix(0.80, 1.04, solid) - 0.20 * smoothstep(0.035, 0.0, abs(petal)) * near, 0.35 + 0.65 * near);
		_dent += clamp(vec2(-dFdx(petal), dFdy(petal)) / px, vec2(-1.0), vec2(1.0)) * smoothstep(0.05, 0.0, abs(petal)) * 3.0 * near;
	} else if (_Lace.x < 0.0) {
		float t = mainUv.y * -_Lace.x + mainUv.x;
		float near = smoothstep(0.55, 0.20, fwidth(t));
		float ply = abs(sin(t * 3.1416));
		mainTex.rgb *= mix(0.92, mix(0.58, 1.08, sqrt(ply)), near);
		_dent += vec2(cos(t * 3.1416) * sign(sin(t * 3.1416))) * 1.6 * near;
	}
"""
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
		mainTex.rgb *= 1.0 + strand * mix(0.25, 0.62, _Fine);
		mainTex.rgb *= mix(vec3(1.0), mix(vec3(0.58, 0.50, 0.62), vec3(1.06), smoothstep(0.0, 0.42, mainUv.y)), _Fine);     // dark at the root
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
const BLUNT := [19436, 16216, 6680, 3660, 13236, 1368]   # hair cut straight across, by its number of triangles: the townsfolk share a few heads of it
const ROLES := {"FaceMouth": MOUTH, "EyeIris": IRIS, "EyeHighlight": SHINE, "Face_00_SKIN": SKIN, "EyeWhite": WHITE, "FaceBrow": BROW, "FaceEyelash": LASH, "FaceEyeline": LINE}

static var _made := {}
static var _shaped := {}


## Any toon shader's code, with our light in it, and `extra` done to the picture first.
static func over(code: String, extra := "", more := "") -> String:
	if more == BENDS:
		code = code.replace("void vertex() {", "void vertex() {\n	rest = CUSTOM0.yxz;\n	hem = CUSTOM0.w;")
	else:
		code = code.replace("void vertex() {", "void vertex() {\n	rest = _Edged > 0.5 ? CUSTOM0.yxz : vec3(0.0);\n	hem = CUSTOM0.w;")
	var i := code.find("void light() {")
	code = code.substr(0, i) + LIGHT
	if extra != "" and extra != STRANDS:
		code = code.replace("shade = texture(_ShadeTexture, mainUv);", "shade = mainTex;")
	extra = "	_grain = 0.0;\n	_thread = 0.0;\n	_gloss = 0.0;\n	_dent = vec2(0.0);\n" + extra
	code = code.replace("uniform vec4 _ShadeColor", KNOBS + GRAIN + more + "uniform vec4 _ShadeColor")
	code = code.replace("uniform float _Lift = 0.0;", "uniform float _Lift = %.3f;" % TALLER)
	code = code.replace("uniform float _Fine = 0.0;", "uniform float _Fine = 1.0;")
	return code.replace("	// alpha\n	float alpha = _Color.a * mainTex.a;", extra + "	// alpha\n	float alpha = _Color.a * mainTex.a;")


## Something worn under something else (_Under, in metres): it keeps its place on the screen and goes a little further
## off. `only`: which of it.
static func tucked(code: String, only := "1.0") -> String:
	var start := code.find("void vertex() {")
	var end := start
	var depth := 0
	for i in range(start, code.length()):
		depth += 1 if code[i] == "{" else -1 if code[i] == "}" else 0
		if code[i] == "}" and depth == 0:
			end = i
			break
	code = code.insert(end, "	float off_ground = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;   // or the ground would have her shoes\n	POSITION = PROJECTION_MATRIX * vec4(VERTEX * (1.0 + _Under * %s * smoothstep(0.02, 0.13, off_ground) / max(length(VERTEX), 0.1)), 1.0);\n" % only)
	return code.insert(start, "uniform float _Under = 0.0;\n")


## The thin ends of hair, that light comes through: drawn over the solid part of it (see Wardrobe._dyed).
static func veil(code: String) -> String:
	return code.replace("render_mode cull_disabled;", "render_mode cull_disabled, depth_draw_never;").replace("	if (_AlphaCutoutEnable > 0.5 && alpha < _Cutoff) { discard; }", "	if (alpha < 0.01 || alpha > 0.985) { discard; }\n	ALPHA = alpha;")


## The same material, in the new light.
static func redo(mat: ShaderMaterial, extra := "", more := "") -> ShaderMaterial:
	var out: ShaderMaterial = mat.duplicate()
	_recode(out, extra, more)
	return out


static func _recode(mat: ShaderMaterial, extra := "", more := "") -> void:
	var code: String = mat.shader.code
	if "#include" in code:
		code = code.substr(0, code.find("#include")) + TOON.code
	if "_Blood" in code:
		return
	var key := str(hash(code + extra))
	if not _made.has(key):
		var shader := Shader.new()
		shader.code = over(code, extra, more)
		_made[key] = shader
	mat.shader = _made[key]


## Which part of a face each surface is, by the name of its material: they come in any order.
static func roles(mesh: Mesh) -> Dictionary:
	var out := {}
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s)
		for word: String in ROLES:
			if mat and word in mat.resource_name:
				out[s] = ROLES[word]
	return out


## Where each iris lies on its picture: [middle x, middle y, half width, half height] for either eye.
static func irises(mesh: Mesh) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var uv: PackedVector2Array = mesh.surface_get_arrays(roles(mesh).find_key(IRIS))[Mesh.ARRAY_TEX_UV]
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
	_set_part(mat, s, at)
	return mat


static func _set_part(mat: ShaderMaterial, s: int, at: Array[Vector4]) -> void:
	mat.next_pass = null
	mat.set_shader_parameter("iris_a", at[0])
	mat.set_shader_parameter("iris_b", at[1])
	mat.set_shader_parameter("_Much", MUCH)
	if s != SKIN:
		mat.set_shader_parameter("_Cast", 0.15 if s == IRIS else 0.3)
		mat.set_shader_parameter("_Blood", 0.0)
		mat.set_shader_parameter("_Sheen", 0.0)
		mat.set_shader_parameter("_Edge", 0.0)


# ---- the shape of it ----

const EYES := 1.444            # how high her eyes are, and how far from the middle
const APART := 0.036
# Where hers are, to measure other faces by: eyes, the middle of the mouth, the point of the chin, how far apart, how far forward.
const HERS := [1.4440, 1.3916, 1.3542, 0.0416, 0.0609]

# How far each thing goes for the face in hand: a man keeps his jaw, and a child all of it.
static var _jaw := 1.0
static var _eyes := 1.0
static var _nose := 1.0


## How far a point of the face comes forward: a bridge to the nose, and lips, and a brow; and eyes
## that lie a little way in under it.
static func _forward(x: float, y: float) -> float:
	var down := (EYES - y) / (APART * 2.0)
	var nose := exp(-pow(x / 0.0078, 2.0)) * smoothstep(-0.12, 0.34, down) * (1.0 - smoothstep(0.40, 0.55, down)) * 0.0046
	var lips := exp(-pow(x / 0.017, 2.0)) * (exp(-pow((down - 0.70) / 0.055, 2.0)) * 0.0014 + exp(-pow((down - 0.80) / 0.055, 2.0)) * 0.0020)
	var root := exp(-pow(x / 0.0085, 2.0)) * smoothstep(-0.62, -0.30, down) * (1.0 - smoothstep(-0.12, 0.34, down)) * 0.0026
	var ridge := exp(-pow((absf(x) - 0.034) / 0.026, 2.0)) * exp(-pow((y - 1.4775) / 0.0085, 2.0)) * 0.0022
	var set_in := (1.0 - smoothstep(0.55, 1.45, Vector2((absf(x) - APART) / 0.030, (y - EYES - 0.003) / 0.022).length())) * 0.0055
	nose *= 1.2
	lips *= 1.7
	return (nose + root) * _nose + lips * _jaw + (ridge - set_in) * (0.5 + 0.5 * _eyes)


static func _moved(v: Vector3, k: float, s: int) -> Vector3:
	var ear := maxf(absf(v.x) - 0.084, 0.0) * smoothstep(-0.004, -0.020, v.z) * 0.35 * k   # ears lie closer
	v.x -= ear * signf(v.x)
	if v.z < -0.02:
		return v
	var front := smoothstep(-0.02, 0.03, v.z)
	var down := (EYES - v.y) / (APART * 2.0)
	var out := v
	# As slender a jaw as she had, with only the very point of the chin taken off.
	out.x *= 1.0 - 0.055 * smoothstep(0.35, 0.95, down) * k * front * _jaw
	out.y += 0.0022 * exp(-pow(v.x / 0.009, 2.0)) * smoothstep(1.05, 1.25, down) * k * front * _jaw
	out.z += _forward(v.x, v.y) * k * front
	var eye := Vector2(APART * signf(v.x), EYES)
	var off := Vector2(v.x, v.y) - eye
	var near := 1.0 - smoothstep(0.026, 0.046, off.length())
	out.x -= off.x * 0.11 * near * k * _eyes
	out.y -= off.y * 0.15 * near * k * _eyes
	if s == IRIS:
		out.x += off.x * 0.12 * k * _eyes
		out.y += off.y * 0.10 * k * _eyes
	elif s in [LASH, LINE]:
		out.z += 0.0008 * k
	elif s == BROW and _jaw == 0.0 and _nose > 1.0:      # a man's are heavier
		out.y += (v.y - 1.4775) * 0.45 * k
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
## expression it knows comes along. `forms` adds shapes to it, for a player to change.
static func reshape(mesh: ArrayMesh, k := 1.0, forms := []) -> ArrayMesh:
	if mesh.has_meta("shaped"):
		return mesh
	if _shaped.has(mesh):
		return _shaped[mesh]
	var out := ArrayMesh.new()
	out.set_meta("shaped", true)
	out.blend_shape_mode = mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count():
		out.add_blend_shape(mesh.get_blend_shape_name(i))
	for form: String in forms:
		out.add_blend_shape("Form_" + form)
	var role := roles(mesh)
	var own := measure(mesh, role)
	var far_off := ClothEdge.plainer(mesh)
	for s in mesh.get_surface_count():
		var part: int = role.get(s, -1)
		var base := mesh.surface_get_arrays(s)
		var shapes := mesh.surface_get_blend_shape_arrays(s)
		var first: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
		var first_facing: PackedVector3Array = base[Mesh.ARRAY_NORMAL]
		var at := first.duplicate()
		var facing := first_facing.duplicate()
		for i in at.size():
			at[i] = _placed(first[i], k, part, own)
			facing[i] = _faced(first[i], first_facing[i], k, part, own)
		for arrays: Array in shapes:
			var to: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var turned: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in to.size():
				if to[i].is_equal_approx(first[i]):
					to[i] = at[i]
					turned[i] = facing[i]
				else:
					turned[i] = _faced(to[i], turned[i], k, part, own)
					to[i] = _placed(to[i], k, part, own)
			arrays[Mesh.ARRAY_VERTEX] = to
			arrays[Mesh.ARRAY_NORMAL] = turned
		base[Mesh.ARRAY_VERTEX] = at
		base[Mesh.ARRAY_NORMAL] = facing
		for form: String in forms:
			var with: Array = shapes[0].duplicate()
			var to := at.duplicate()
			for i in to.size():
				to[i] = _formed(to[i], form, part)
			with[Mesh.ARRAY_VERTEX] = to
			with[Mesh.ARRAY_NORMAL] = facing
			with[Mesh.ARRAY_TANGENT] = base[Mesh.ARRAY_TANGENT]
			shapes.append(with)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base, shapes, far_off[s], Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if base[Mesh.ARRAY_BONES].size() / first.size() == 8 else 0)
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	_shaped[mesh] = out
	return out


## The same five places as in HERS, on this face.
static func measure(mesh: Mesh, role: Dictionary) -> Array:
	var boxes := {}
	var apart := 0.0
	for s: int in role:
		if role[s] in [MOUTH, IRIS, SKIN]:
			var at: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var box := AABB(at[0], Vector3.ZERO)
			for v in at:
				box = box.expand(v)
				if role[s] == IRIS:
					apart += absf(v.x) / at.size()
			boxes[role[s]] = box
	return [boxes[IRIS].get_center().y, boxes[MOUTH].get_center().y, boxes[SKIN].position.y, apart, boxes[IRIS].end.z]


## A place on this face, on hers.
static func _hers(v: Vector3, own: Array) -> Vector3:
	var wide: float = HERS[3] / own[3]
	var y: float
	if v.y > own[0]:
		y = HERS[0] + (v.y - own[0]) * (HERS[0] - HERS[2]) / (own[0] - own[2])
	elif v.y > own[1]:
		y = HERS[1] + (v.y - own[1]) * (HERS[0] - HERS[1]) / (own[0] - own[1])
	else:
		y = HERS[2] + (v.y - own[2]) * (HERS[1] - HERS[2]) / (own[1] - own[2])
	return Vector3(v.x * wide, y, HERS[4] + (v.z - own[4]) * wide)


static func _placed(v: Vector3, k: float, part: int, own: Array) -> Vector3:
	var there := _hers(v, own)
	return v + (_moved(there, k, part) - there) * float(own[3]) / HERS[3]


static func _faced(v: Vector3, n: Vector3, k: float, part: int, own: Array) -> Vector3:
	if part not in [SKIN, MOUTH]:
		return n
	var p := _hers(v, own)
	if p.z < 0.0:
		return n
	const E := 0.0008
	return (n - Vector3(_forward(p.x + E, p.y) - _forward(p.x - E, p.y), _forward(p.x, p.y + E) - _forward(p.x, p.y - E), 0.0) / (2.0 * E) * k * 0.8).normalized()


## The face of somebody from the town, shaped. The released game has these ready (see tools/bake_world.gd).
static func fitted(mesh: ArrayMesh, man: bool) -> ArrayMesh:
	if mesh.has_meta("shaped"):
		return mesh
	var child: bool = measure(mesh, roles(mesh))[0] < 1.3
	_jaw = 0.0 if man or child else 1.0
	_eyes = 0.45 if man or child else 1.0
	_nose = 0.45 if child else 1.15 if man else 1.0
	var out := reshape(mesh)
	_jaw = 1.0
	_eyes = 1.0
	_nose = 1.0
	return out


## Somebody from the town, in the same light as the witch: face, skin, hair and clothes. A man keeps the jaw he
## came with and wears no rouge, and a child's face is left as round as it is.
static func person(body: Node3D, man: bool, sewn := false) -> void:
	var bones := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var lift := bones.get_bone_global_rest(bones.find_bone("LeftUpperArm")).origin.y - 1.276 if sewn else 0.0
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.layers |= PEOPLE
		var role := roles(mi.mesh)
		if role.values().has(IRIS):
			mi.mesh = fitted(mi.mesh, man)
		elif sewn and mi.mesh.get_blend_shape_count() == 0 and _sewn(mi.mesh):
			mi.mesh = ClothEdge.measured(mi.mesh)
		if mi.mesh.has_meta("lit"):
			continue
		mi.mesh.set_meta("lit", true)
		var where: Array[Vector4] = []
		if role.values().has(IRIS):
			where = irises(mi.mesh)
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as ShaderMaterial
			if mat == null or not "_ShadeColor" in mat.shader.code + TOON.code or mat.has_meta("lit"):
				continue
			mat.set_meta("lit", true)
			var name := mat.resource_name
			if role.has(s) and not where.is_empty():
				_recode(mat, EXTRA.get(role[s], ""), WHERE)
				_set_part(mat, role[s], where)
				mat.set_shader_parameter("_Rouge", 0.22 if man else 0.8)
				if role[s] == SKIN:
					_rosy(mat)
			elif "SKIN" in name:
				_recode(mat, SKINNED)
				mat.set_shader_parameter("_Pore", 700.0)
				mat.next_pass = null
				mat.set_shader_parameter("_Much", MUCH)
				mat.set_shader_parameter("_Cast", 0.8)
				_rosy(mat)
				if sewn:
					mat.set_shader_parameter("_Sheen", 0.30)
					mat.set_shader_parameter("_Edge", 0.12)
			elif "HAIR" in name:
				_recode(mat, STRANDS)
				mat.next_pass = null
				cloth(mat, true)
				mat.set_shader_parameter("_Strand", 0.9)
				if mi.mesh.surface_get_array_index_len(s) / 3 in BLUNT:
					mat.set_shader_parameter("_Wisp", 0.34)
					mat.set_shader_parameter("_Cutoff", 0.96)
					var ends: ShaderMaterial = mat.duplicate()
					var key := "veil" + str(hash(mat.shader.code))
					if not _made.has(key):
						_made[key] = Shade.of(veil(mat.shader.code))
					ends.shader = _made[key]
					mat.next_pass = ends
			elif name.begins_with("Gear_") and not "glow" in name:
				_recode(mat, THREADS)
				mat.next_pass = null
				var known := bool(mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0)
				mat.set_shader_parameter("_ByUv", 0.0 if known else 1.0)
				mat.set_shader_parameter("_Edged", 1.0 if known else 0.0)
				mat.set_shader_parameter("_Lift", lift)
				var tint := name.substr(5, 6)
				cloth(mat, false, METAL if tint in ["e8b84a", "f2c75c", "c8d4f0", "dfe6ff"] else LEATHER if tint in ["4a2f22", "8a5a3c", "8a6a42", "9a6a42", "a8764a", "b9753c", "b98a80"] else COTTON)
			elif "CLOTH" in name or name.begins_with("Wear"):
				_recode(mat, (LACE if "_lace_" in name else "") + THREADS)
				mat.next_pass = null
				mat.set_shader_parameter("_ByUv", 0.0 if mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0 else 1.0)
				mat.set_shader_parameter("_Edged", 1.0 if mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0 and name.begins_with("Wear") else 0.0)
				if "_lace_" in name:
					mat.set_shader_parameter("_Lace", lace(mi.mesh, s) + Vector3(0, 0, 1))
				cloth(mat, false, _made_of(name))
				mat.set_shader_parameter("_Lift", lift)
				mat.set_shader_parameter("_Folded", 1.0 if mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR and name.begins_with("Wear") else 0.0)


## How this strip of lace is laid out (_Lace), from how far its picture is stretched along it and across it.
static func lace(mesh: Mesh, s: int) -> Vector3:
	var arrays := mesh.surface_get_arrays(s)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var along: Array[float] = []
	var across: Array[float] = []
	for t in range(0, index.size() - 2, 3 * maxi(index.size() / 1200, 1)):
		var a := at[index[t + 1]] - at[index[t]]
		var b := at[index[t + 2]] - at[index[t]]
		var c := uv[index[t + 1]] - uv[index[t]]
		var d := uv[index[t + 2]] - uv[index[t]]
		var turn := c.cross(d)
		if absf(turn) > 0.0000001:
			along.append(((a * d.y - b * c.y) / turn).length())
			across.append(((b * c.x - a * d.x) / turn).length())
	if along.is_empty():
		return Vector3.ZERO
	along.sort()
	across.sort()
	var u := along[along.size() / 2]
	var v := across[across.size() / 2]
	if v > 0.2:
		return Vector3(-roundf(v / 0.0055), 0, 0)
	var times := maxf(roundf(u / v), 1.0)
	return Vector3(times, u / times / v, 0)


static func _sewn(mesh: Mesh) -> bool:
	return range(mesh.get_surface_count()).any(func(s: int) -> bool: return mesh.surface_get_material(s) and (mesh.surface_get_material(s).resource_name.begins_with("Wear") or "_own_dress_" in mesh.surface_get_material(s).resource_name))


## The townsfolk's clothes, by the name of the cloth: Wear_<role>_<picture>_<colour>_<colour>.
static func _made_of(name: String) -> int:
	if "Shoes" in name:
		return LEATHER
	var part := name.split("_")
	if part.size() < 3:
		return COTTON
	match part[1]:
		"gold":
			return METAL
		"cotton":
			return COTTON
	return FUR if part[2] == "fur" else SATIN if part[2] in ["petal", "stars"] else WOOL if part[2] in ["own", "vines", "folds"] else COTTON


## Shade on skin that is the skin's own colour with a little red in it, not pink.
static func _rosy(mat: ShaderMaterial) -> void:
	var own: Color = mat.get_shader_parameter("_Color")
	mat.set_shader_parameter("_ShadeColor", (mat.get_shader_parameter("_ShadeColor") as Color).lerp(Color(own.r * 0.90, own.g * 0.76, own.b * 0.77), 0.7))


## The skin of a body, to go with the face.
static func skin(mat: ShaderMaterial) -> ShaderMaterial:
	mat = redo(mat, SKINNED + "	mainTex.rgb = _bent(mainTex.rgb);\n", BENDS)
	if not "_Under" in mat.shader.code:
		mat.shader.code = tucked(mat.shader.code, "step(rest.y, 1.973 * _Knee.y) * step(abs(rest.x), 0.30)")   # her thighs, under a skirt
	mat.next_pass = null
	bare(mat)
	return mat


static func bare(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("_Pore", 700.0)
	mat.set_shader_parameter("_Much", MUCH)
	mat.set_shader_parameter("_Cast", 0.8)
	mat.set_shader_parameter("_Blood", 1.0)
	mat.set_shader_parameter("_Sheen", 1.0)
	mat.set_shader_parameter("_Edge", 0.35)
	if mat.get_shader_parameter("_Mode") == 5:
		mat.set_shader_parameter("_ShadeColor", Color(0.90, 0.76, 0.77))


## Tells a skin where this body bends.
static func bends(mat: ShaderMaterial, bones: Skeleton3D) -> void:
	var at := func(bone: String) -> Vector3:
		var p := bones.get_bone_global_rest(bones.find_bone(bone)).origin
		return Vector3(absf(p.x), p.y, p.z)
	mat.set_shader_parameter("_Knee", at.call("LeftLowerLeg"))
	mat.set_shader_parameter("_Elbow", at.call("LeftLowerArm"))
	mat.set_shader_parameter("_Wrist", at.call("LeftHand"))
	mat.set_shader_parameter("_Ankle", at.call("LeftFoot"))
	var knuckles := PackedVector3Array()
	for finger: String in ["Index", "Middle", "Ring", "Little"]:
		knuckles.append(at.call("Left%sProximal" % finger))
		knuckles.append(at.call("Left%sIntermediate" % finger))
	knuckles.append(at.call("LeftThumbDistal"))
	mat.set_shader_parameter("_Knuckles", knuckles)


## What cloth and hair ask of the light, by what they are made of.
static func cloth(mat: ShaderMaterial, hair := false, kind := PLAIN) -> void:
	mat.set_shader_parameter("_Kind", kind)
	mat.set_shader_parameter("_Satin", {SATIN: 1.0, LEATHER: 0.55, METAL: 2.6, VELVET: 0.12}.get(kind, 0.0))
	mat.set_shader_parameter("_Much", 1.2)
	mat.set_shader_parameter("_Cast", 0.75 if hair else 0.85)
	mat.set_shader_parameter("_Blood", 0.0)
	mat.set_shader_parameter("_Sheen", 0.0 if hair else 0.12)
	mat.set_shader_parameter("_Strand", 1.5 if hair else 0.0)
	mat.set_shader_parameter("_Edge", 0.75 if hair else {VELVET: 1.6, FUR: 0.9, WOOL: 0.55}.get(kind, 0.4))
