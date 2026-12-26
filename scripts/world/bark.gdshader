shader_type spatial;
render_mode cull_disabled;
// Bark: the broken stone of rock.png drawn out long, so that it runs in plates and furrows up whatever
// wears it. Its colour comes with the mesh; moss sits where the rain does.

#include "res://scripts/world/rock.gdshaderinc"

uniform float size = 0.16;
uniform float along = 0.22;      // how much longer than wide its plates are: less is longer
uniform float rough = 1.2;
uniform float moss = 0.5;
uniform vec4 dye : source_color = vec4(0.0);   // for wood whose mesh has no colour of its own

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	vec3 n = normalize(way) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w = stone_sides(n * vec3(1.0, 0.7, 1.0));
	float far = -VERTEX.z;
	vec4 big = stone_at(at * vec3(size, size * along, size), w);
	float near = smoothstep(40.0, 12.0, far);
	vec4 fine = near > 0.0 ? stone_near(at * vec3(size, size * along, size) * 3.3 + 0.21, w) : vec4(0.0, 0.0, 0.0, 0.6);
	vec3 lean = big.xyz * vec3(1.0, along * 1.6, 1.0) + fine.xyz * vec3(1.0, along * 1.6, 1.0) * 0.6 * near;
	n = normalize(n - lean * rough);
	float open = big.w * 0.62 + fine.w * 0.38;
	vec3 told = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 c = mix(pow((told + 0.055) / 1.055, vec3(2.4)), dye.rgb, dye.a);
	c *= mix(0.34, 1.45, smoothstep(0.25, 0.85, open));
	float wet = moss * smoothstep(0.35, 0.95, n.y + (big.w - 0.6) * 0.9);
	c = mix(c, mix(vec3(0.045, 0.10, 0.022), vec3(0.16, 0.25, 0.05), fine.w), wet);
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz) ;
}
