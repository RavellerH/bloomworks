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
uniform float sunset : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_way = vec3(1.0, 0.1, 0.0);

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
	// Toward where the sun is going it's gold, and rose above that; the other way it's lilac.
	float toward = dot(normalize(vec3(EYEDIR.x, 0.0001, EYEDIR.z)), normalize(vec3(sun_way.x, 0.0001, sun_way.z))) * 0.5 + 0.5;
	toward = clamp(toward, 0.0, 1.0);   // a hair below nothing, to a power, is not a number, and it spoils all the light there is
	float low = exp(-max(altitude, 0.0) * 5.5);
	vec3 evening = mix(vec3(0.62, 0.42, 0.62), vec3(1.0, 0.55, 0.24), pow(toward, 1.6));
	evening = mix(evening, vec3(0.92, 0.46, 0.50), smoothstep(0.05, 0.34, altitude));
	sky_color = mix(sky_color, evening, sunset * low * mix(0.35, 0.92, toward));
	sky_color = mix(sky_color, ground.rgb, smoothstep(0.0, 0.24, -altitude));
	if (!AT_CUBEMAP_PASS && daylight < 0.75 && altitude > 0.0) {
		float seen = (1.0 - smoothstep(0.15, 0.75, daylight)) * (1.0 - overcast) * smoothstep(0.02, 0.22, altitude);
		vec3 way = EYEDIR / (abs(EYEDIR.x) + abs(EYEDIR.y) + abs(EYEDIR.z));
		for (int k = 0; k < 2; k++) {
			vec2 g = way.xz * (46.0 + 44.0 * float(k)) + float(k) * 17.0;
			vec2 c = floor(g);
			float luck = hash(c + 3.0);
			if (luck > 0.72) {
				vec2 at = vec2(hash(c + 11.0), hash(c + 29.0)) * 0.7 + 0.15;
				float size = mix(0.045, 0.13, pow(hash(c + 41.0), 5.0));
				float star = smoothstep(size, size * 0.15, length(fract(g) - at));
				float beat = 0.72 + 0.28 * sin(TIME * (0.8 + 2.4 * hash(c + 53.0)) + luck * 60.0);
				sky_color += mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.68), hash(c + 67.0)) * star * beat * seen * (0.55 + size * 5.0);
			}
		}
		float band = exp(-pow(abs(dot(EYEDIR, normalize(vec3(0.55, 0.42, -0.72)))) * 4.2, 2.0));
		float milk = noise(way.xz * 13.0) * 0.45 + noise(way.xz * 31.0) * 0.33 + noise(way.xz * 67.0) * 0.22;
		sky_color += vec3(0.075, 0.070, 0.135) * band * smoothstep(0.34, 0.80, milk) * seen;
	}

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
