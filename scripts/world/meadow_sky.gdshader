shader_type sky;

uniform vec4 zenith : source_color = vec4(0.22, 0.57, 0.86, 1.0);
uniform vec4 horizon : source_color = vec4(0.75, 0.85, 0.89, 1.0);
uniform vec4 ground : source_color = vec4(0.39, 0.47, 0.45, 1.0);
uniform vec4 cloud_light : source_color = vec4(0.98, 0.97, 0.91, 1.0);
uniform vec4 cloud_shadow : source_color = vec4(0.54, 0.67, 0.78, 1.0);
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform vec3 moon_direction = vec3(0.25, 0.55, 0.8);
uniform float overcast : hint_range(0.0, 1.0) = 0.0;
uniform float rainbow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rainbow_centre = vec3(0.0, -0.1, 1.0);

float hash(vec2 cell) {
	uvec2 coords = uvec2(ivec2(cell));
	uint n = coords.x * 1597334677u + coords.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float altitude = EYEDIR.y;
	vec3 sky_color = mix(horizon.rgb, zenith.rgb, pow(clamp(altitude, 0.0, 1.0), 0.48));
	sky_color = mix(sky_color, ground.rgb, smoothstep(0.0, 0.24, -altitude));

	if (!AT_CUBEMAP_PASS && altitude > 0.012) {
		vec2 cloud_uv = EYEDIR.xz / (altitude + 0.39) * 2.7 + vec2(4.2, -9.1);
		mat2 swirl = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec2 warped = cloud_uv + vec2(noise(cloud_uv * 1.3), noise(cloud_uv * 1.3 + 8.0)) * 0.75;
		float density = noise(warped) * 0.57 + noise(swirl * warped * 2.1) * 0.27
			+ noise(swirl * warped * 4.6) * 0.12 + noise(warped * 9.3) * 0.04;
		density += overcast * 0.34;
		float cloud = smoothstep(0.52, 0.71, density) * smoothstep(0.012, 0.15, altitude);
		vec3 cloud_color = mix(cloud_shadow.rgb, cloud_light.rgb,
			smoothstep(0.46, 0.76, density + altitude * 0.11 - overcast * 0.40) * (1.0 - overcast * 0.62));
		sky_color = mix(sky_color, cloud_color, cloud * (0.22 + 0.71 * daylight));

		if (LIGHT0_ENABLED) {
			float alignment = dot(EYEDIR, LIGHT0_DIRECTION);
			sky_color += LIGHT0_COLOR * daylight * (pow(max(alignment, 0.0), 72.0) * 0.08
				+ smoothstep(0.9996, 0.99993, alignment) * 0.95) * (1.0 - cloud * mix(0.73, 1.0, overcast));
		}
		float moon = smoothstep(0.9991, 0.99928, dot(EYEDIR, moon_direction));
		sky_color += vec3(0.68, 0.79, 1.0) * moon * (1.0 - daylight) * (1.0 - cloud * 0.45);
	}
	if (!AT_CUBEMAP_PASS && rainbow > 0.0) {
		float across = (acos(clamp(dot(EYEDIR, normalize(rainbow_centre)), -1.0, 1.0)) - 0.66) / 0.075;
		if (across > 0.0 && across < 1.0) {
			vec3 band = clamp(abs(fract(mix(0.80, 0.0, across) + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
			sky_color = mix(sky_color, sky_color * 0.75 + band * 0.45, rainbow * 0.55 * smoothstep(0.0, 0.25, across) * smoothstep(1.0, 0.75, across) * smoothstep(0.0, 0.1, altitude));
		}
	}
	COLOR = sky_color;
}
