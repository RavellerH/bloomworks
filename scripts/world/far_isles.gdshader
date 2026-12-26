shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Islands a long way off: their own colours under a thick veil of air. Windows (alpha 0) are lit after dark.

uniform vec4 light : source_color = vec4(1.0, 0.98, 0.95, 1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.66, 0.82, 1.0);
uniform vec4 horizon : source_color = vec4(0.75, 0.85, 0.89, 1.0);
uniform vec3 sun = vec3(0.3, 0.6, 0.5);
uniform float night = 0.0;
uniform float clear = 0.0;
varying vec3 lie;
varying vec3 at;

void vertex() {
	lie = NORMAL;
	at = VERTEX;
}

void fragment() {
	float lit = smoothstep(-0.25, 0.75, dot(normalize(lie), normalize(sun)));
	vec3 col = COLOR.rgb * mix(shade.rgb, light.rgb, lit);
	float far = length(at - CAMERA_POSITION_WORLD);
	float veil = 1.0 - exp(-far / mix(1900.0, 3200.0, clear));
	veil = max(veil, smoothstep(40.0, -60.0, at.y) * 0.95);
	float lamp = (1.0 - COLOR.a) * night;
	ALBEDO = mix(mix(col, horizon.rgb, veil), vec3(1.9, 1.15, 0.5), lamp * mix(0.75, 1.0, clear));
}
