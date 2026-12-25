shader_type spatial;
// The rock of the mountain: chipped faces, beds that run through it, damp in the hollows, and a grain of
// something bright here and there. Its colour comes with the mesh.

#include "res://scripts/world/rock.gdshaderinc"

uniform float size = 0.22;       // how often the picture comes round in a metre
uniform float rough = 1.5;       // how deep the chips are
uniform float damp = 0.6;
uniform vec3 bright : source_color = vec3(0.8, 0.85, 1.0);

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	vec3 n = normalize(way);
	vec3 w = stone_sides(n);
	float far = -VERTEX.z;
	vec4 big = stone_at(at * size, w);
	float near = smoothstep(18.0, 7.0, far);
	vec4 fine = near > 0.0 ? stone_near(at * size * 3.7 + 0.37, w) : vec4(0.0);
	n = normalize(n - (big.xyz * rough + fine.xyz * rough * 0.55 * near) * mix(1.0, 0.62, w.y * step(0.0, n.y)));
	float open = mix(big.w, big.w * 0.6 + fine.w * 0.4, near);
	vec3 told = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 c = mix(told / 12.92, pow((told + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), told));
	float bed = at.y + big.w * 0.5 + sin(at.x * 0.31 + at.z * 0.17) * 0.5;
	float bands = sin(bed * 5.3) * 0.5 + sin(bed * 13.7 + 1.3) * 0.3 + sin(bed * 2.1) * 0.4;
	c *= 1.0 + bands * 0.16 * (1.0 - w.y);
	c *= mix(0.42, 1.36, smoothstep(0.22, 0.92, open));
	float wet = damp * smoothstep(0.62, 0.38, open);
	c = mix(c, c * 0.72, wet);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.38, wet);
	SPECULAR = mix(0.25, 0.5, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz);
	if (far < 9.0) {
		vec3 cell = floor(at * 60.0);
		float luck = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float turn = fract(luck * 917.0 + dot(VIEW, vec3(3.1, 2.3, 1.7)) * 1.5);
		EMISSION = bright * step(0.9975, luck) * smoothstep(0.75, 1.0, turn) * smoothstep(9.0, 4.0, far) * 0.35;
	}
}
