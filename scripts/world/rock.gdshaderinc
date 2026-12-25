// Broken stone from assets/textures/rock.png, laid on from three sides so that it never stretches.
uniform sampler2D stone_map : hint_default_white, filter_linear_mipmap, repeat_enable;

// How it leans (add it to a normal, taken away) in xyz, and how open it lies in w.
vec4 stone_at(vec3 p, vec3 w) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec4 sum = vec4(0.0);
	if (w.x > 0.0) {
		vec4 t = textureGrad(stone_map, p.zy, px.zy, py.zy);
		sum += w.x * vec4(0.0, t.b - 0.5, t.g - 0.5, t.a);
	}
	if (w.y > 0.0) {
		vec4 t = textureGrad(stone_map, p.xz, px.xz, py.xz);
		sum += w.y * vec4(t.g - 0.5, 0.0, t.b - 0.5, t.a);
	}
	if (w.z > 0.0) {
		vec4 t = textureGrad(stone_map, p.xy, px.xy, py.xy);
		sum += w.z * vec4(t.g - 0.5, t.b - 0.5, 0.0, t.a);
	}
	return sum;
}

vec3 stone_sides(vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	w = max(w / (w.x + w.y + w.z) - 0.02, 0.0);
	return w / (w.x + w.y + w.z);
}

// The same from the one side that it mostly faces: a third of the cost, for small grain.
vec4 stone_near(vec3 p, vec3 w) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	if (w.y > max(w.x, w.z)) {
		vec4 t = textureGrad(stone_map, p.xz, px.xz, py.xz);
		return vec4(t.g - 0.5, 0.0, t.b - 0.5, t.a);
	}
	if (w.x > w.z) {
		vec4 t = textureGrad(stone_map, p.zy, px.zy, py.zy);
		return vec4(0.0, t.b - 0.5, t.g - 0.5, t.a);
	}
	vec4 t = textureGrad(stone_map, p.xy, px.xy, py.xy);
	return vec4(t.g - 0.5, t.b - 0.5, 0.0, t.a);
}
