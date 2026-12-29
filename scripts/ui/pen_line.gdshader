shader_type canvas_item;
// Words written by a pen (tools/make_handwriting.py): red is when a place is reached, green is the ink.
uniform float now = 0.0;
uniform float shine = -1.0;
uniform vec3 top : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 foot : source_color = vec3(1.0, 0.76, 0.84);

float inked(sampler2D tex, vec2 uv, vec2 px) {
	float when = texelFetch(tex, ivec2(clamp(uv, vec2(0.0), vec2(0.999)) / px), 0).r;
	return texture(tex, uv).g * smoothstep(when - 0.002, when + 0.012, now);
}

void fragment() {
	float ink = inked(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
	float when = texelFetch(TEXTURE, ivec2(UV / TEXTURE_PIXEL_SIZE), 0).r;
	float dark = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.618;
		float r = 2.0 + float(i) * 0.55;
		dark += inked(TEXTURE, UV + (vec2(cos(a), sin(a)) * r - vec2(0.5, 2.0)) * TEXTURE_PIXEL_SIZE, TEXTURE_PIXEL_SIZE);
	}
	dark = clamp(dark / 5.0, 0.0, 1.0) * 0.72;
	vec3 tone = mix(top, foot, smoothstep(0.25, 0.80, UV.y));
	float wet = exp(-max(now - when, 0.0) * 16.0) * step(now, 1.2);
	float band = exp(-pow((UV.x + UV.y * 0.25 - shine) / 0.05, 2.0));
	tone = mix(tone, vec3(1.0, 0.86, 0.50), clamp(wet + band * 0.8, 0.0, 1.0));
	tone += band * 0.25;
	COLOR = vec4(mix(vec3(0.16, 0.08, 0.22), tone, ink), max(ink, dark) * COLOR.a);
}
