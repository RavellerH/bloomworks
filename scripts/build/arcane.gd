class_name Arcane
extends Node3D
## Her magic is a kind of engineering, and this is what it looks like: a circle of runes with the teeth of a gear
## draws itself on the ground, a halo goes up from it as the thing takes shape, and threads of light run from the
## wand to whatever is on its way. When it's done the circle closes with a flash, like a seal.

const GOLD := Color(1.0, 0.56, 0.10)
const ROSE := Color(1.0, 0.24, 0.42)
const DRAWS := 0.34            # until a circle is there
const LEAVES := 0.55           # and until it has gone, once it has closed
const MOST := 24               # at once
const THREADS := 12
const BENDS := 10

## Rings, runes, gear teeth and stars, for whatever is drawn with them.
const MARKS := "
float ring(float r, float at, float wide) {
	float soft = fwidth(r) + 0.0008;
	return 1.0 - smoothstep(wide, wide + soft, abs(r - at));
}
float stroke(vec2 p, vec2 a, vec2 b, float wide) {
	vec2 d = b - a;
	float off = length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
	return 1.0 - smoothstep(wide, wide + fwidth(off) + 0.0008, off);
}
float hash(float n) { return fract(sin(n * 91.345) * 47453.545); }
float star(vec2 p, float reach, int points, int over, float by, float upto) {
	float all = 0.0;
	for (int i = 0; i < points; i++) {
		if (float(i) / float(points) > upto) { break; }
		float a = by + 6.28318 * float(i) / float(points);
		float b = by + 6.28318 * float(i + over) / float(points);
		all = max(all, stroke(p, vec2(cos(a), sin(a)) * reach, mix(vec2(cos(a), sin(a)), vec2(cos(b), sin(b)), clamp(upto * float(points) - float(i), 0.0, 1.0)) * reach, 0.0045));
	}
	return all;
}
float teeth(float r, float a, float count, float at, float tall) {
	float w = abs(fract(a / 6.28318 * count) - 0.5);
	float soft = fwidth(r) + 0.0008;
	float edge = at + tall * smoothstep(0.30, 0.22, w);
	return 1.0 - smoothstep(0.006, 0.006 + soft, abs(r - edge) - 0.002);
}
float disc(vec2 p, vec2 at, float wide) {
	float off = length(p - at);
	return 1.0 - smoothstep(wide, wide + fwidth(off) + 0.0008, off);
}
float hoop(vec2 p, vec2 at, float wide, float w) { return disc(p, at, wide + w * 0.5) - disc(p, at, wide - w * 1.5); }
float runes(vec2 p, float r, float a, float count, float at, float tall) {
	float x = a / 6.28318 * count;
	float n = floor(x);
	vec2 q = vec2(fract(x), (r - at) / tall);
	if (q.y < 0.0 || q.y > 1.0) { return 0.0; }
	// letters of its own: moons, a star, a drop, a sprout; none of the old runes, which others have made ugly
	int k = int(floor(hash(mod(n, count) + 3.0) * 5.99));
	float w = 0.055;
	vec2 m = vec2(abs(q.x - 0.5), q.y);      // the same left and right
	float s;
	if (k == 0) { s = max(disc(q, vec2(0.45, 0.5), 0.36) - disc(q, vec2(0.63, 0.5), 0.30), disc(q, vec2(0.70, 0.5), 0.085)); }
	else if (k == 1) { s = max(max(stroke(m, vec2(0.0, 0.5), vec2(0.30, 0.68), w), stroke(m, vec2(0.0, 0.5), vec2(0.30, 0.32), w)), stroke(q, vec2(0.5, 0.12), vec2(0.5, 0.88), w)); }
	else if (k == 2) { s = max(hoop(q, vec2(0.5, 0.34), 0.21, w), stroke(m, vec2(0.17, 0.48), vec2(0.0, 0.92), w)); }
	else if (k == 3) { s = max(max(hoop(q, vec2(0.5, 0.70), 0.18, w), disc(q, vec2(0.5, 0.70), 0.06)), stroke(q, vec2(0.5, 0.08), vec2(0.5, 0.50), w)); }
	else if (k == 4) { s = max(hoop(q, vec2(0.5, 0.92), 0.36, w) * step(q.y, 0.92), max(stroke(q, vec2(0.5, 0.08), vec2(0.5, 0.56), w), disc(q, vec2(0.5, 0.82), 0.09))); }
	else { s = max(hoop(q, vec2(0.5, 0.5), 0.33, w), disc(q, vec2(0.5, 0.5), 0.10)); }
	return s;
}
"

const CIRCLE := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform vec3 tint = vec3(1.0, 0.8, 0.38);
instance uniform float drawn = 1.0;
instance uniform float fade = 1.0;
instance uniform float flash = 0.0;
instance uniform float turn = 0.0;
instance uniform float halo = 0.0;

" + MARKS + "
void fragment() {
	vec2 p = UV * 2.0 - 1.0 + vec2(0.0011, 0.0013);      // never quite in the middle, where an angle has no answer
	float r = length(p);
	float a = atan(p.y, p.x) + 3.14159265;
	float there = step(a / 6.28318, drawn * 1.02);
	float back = step(1.0 - a / 6.28318, drawn * 1.02);
	float line;
	float ground = 0.0;
	if (halo > 0.5) {
		line = max(ring(r, 0.93, 0.012), runes(p, r, mod(a + turn * 1.6, 6.28318), 30.0, 0.80, 0.09) * 0.8);
		line += smoothstep(0.70, 0.93, r) * (1.0 - smoothstep(0.93, 1.0, r)) * 0.22;
	} else {
		float at = mod(a + turn, 6.28318);
		float other = mod(a - turn * 1.5, 6.28318);
		line = teeth(r, at, 28.0, 0.925, 0.045) * there;
		line = max(line, ring(r, 0.885, 0.004) * back);
		line = max(line, ring(r, 0.755, 0.005) * there);
		line = max(line, runes(p, r, other, 32.0, 0.775, 0.09) * back);
		line = max(line, star(p, 0.745, 8, 3, -turn * 0.6, drawn));
		line = max(line, teeth(r, mod(a - turn * 2.4, 6.28318), 12.0, 0.27, 0.035) * there);
		line = max(line, ring(r, 0.225, 0.004) * back);
		line += exp(-abs(r - 0.755) * 16.0) * 0.16 * drawn;
		ground = (1.0 - smoothstep(0.86, 1.0, r)) * 0.66 * drawn;
	}
	line += flash * (1.0 - smoothstep(0.5, 1.0, r)) * 0.40;
	line = clamp(line, 0.0, 1.0);
	ALBEDO = mix(vec3(0.055, 0.018, 0.19), mix(tint, vec3(1.0, 0.9, 0.7), flash * 0.45) * (1.0 + flash * 0.35), clamp(line * 1.3, 0.0, 1.0));
	ALPHA = max(line, ground) * fade;
}
"
## What a part looks like while it is still more light than thing.
const BORN := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform vec3 tint = vec3(1.0, 0.8, 0.38);
instance uniform float light = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(tint, vec3(1.0, 0.92, 0.72), rim * 0.7);
	ALPHA = clamp(light * (0.62 + rim * 0.5), 0.0, 1.0);
}
"

static var _circle: ShaderMaterial
static var _born: ShaderMaterial
static var _flat: PlaneMesh

var player: CharacterBody3D
var _circles: Array[Dictionary] = []
var _threads := MeshInstance3D.new()
var _lines := ImmediateMesh.new()
var _ends: Array = []          # [where to, how strong, tint], for this frame


func _ready() -> void:
	_threads.mesh = _lines
	_threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_threads.custom_aabb = AABB(Vector3(-4000, -4000, -4000), Vector3(8000, 8000, 8000))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	_threads.material_override = mat
	add_child(_threads)


static func born() -> ShaderMaterial:
	if _born == null:
		_born = ShaderMaterial.new()
		_born.shader = Shader.new()
		_born.shader.code = BORN
	return _born


## A circle under something of this reach, that goes on for so long; `tall` is how far its halo goes up, or 0.
func open(at: Vector3, reach: float, tall: float, wait: float, long: float, tint := GOLD) -> void:
	if _circles.size() >= MOST:
		return
	var top := at.y                 # it lies on the ground, wherever that is highest
	for k in 12:
		var q := at + Vector3(reach * (0.95 if k % 2 else 0.55), 0, 0).rotated(Vector3.UP, k * TAU / 12.0)
		top = maxf(top, Island.height(q.x, q.z))
	if top < at.y + 1.6:
		at.y = top
	var one := {"t": -wait, "long": long, "tall": tall, "reach": reach, "at": at, "tint": tint, "spin": randf() * TAU, "disc": _disc(tint, false)}
	if tall > 0.0:
		one.halo = _disc(tint, true)
	_circles.append(one)


func _disc(tint: Color, halo: bool) -> MeshInstance3D:
	var mi := seal(tint, halo)
	mi.visible = false
	add_child(mi)
	return mi


## A circle by itself, for whoever wants one: flat, a metre round its middle (see _say for how far it's drawn).
static func seal(tint: Color, halo := false) -> MeshInstance3D:
	if _circle == null:
		_circle = ShaderMaterial.new()
		_circle.shader = Shader.new()
		_circle.shader.code = CIRCLE
		_flat = PlaneMesh.new()
		_flat.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = _flat
	mi.material_override = _circle
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mi.set_instance_shader_parameter("halo", 1.0 if halo else 0.0)
	return mi


## A thread to something on its way, for as long as this is asked every frame.
func thread(to: Vector3, strong: float, tint: Color) -> void:
	if _ends.size() < THREADS:
		_ends.append([to, strong, tint])


func _process(delta: float) -> void:
	for i in range(_circles.size() - 1, -1, -1):
		var c: Dictionary = _circles[i]
		c.t += delta
		if c.t < 0.0:
			continue
		var after: float = c.t - c.long
		var drawn := smoothstep(0.0, 1.0, c.t / DRAWS)
		if after >= 0.0 and not c.has("shut"):
			c.shut = true
			Sound.at("ding", c.at, -19.0, 0.05, 120)
		var gone := clampf(after / LEAVES, 0.0, 1.0)
		if gone >= 1.0:
			c.disc.queue_free()
			if c.has("halo"):
				c.halo.queue_free()
			_circles.remove_at(i)
			continue
		var flash := maxf(1.0 - absf(after) / 0.16, 0.0) if after < 0.0 else pow(1.0 - gone, 3.0)
		var turn: float = c.spin + c.t * 0.9 + pow(maxf(after, 0.0), 2.0) * 6.0
		var wide: float = c.reach * (0.86 + 0.14 * drawn + 0.22 * (1.0 - pow(1.0 - gone, 2.0)))
		c.disc.visible = true
		c.disc.transform = Transform3D(Basis().scaled(Vector3(wide, 1, wide)), c.at + Vector3(0, 0.07, 0))
		_say(c.disc, drawn, 1.0 - gone, flash, turn)
		if c.has("halo"):
			var up := clampf((c.t - DRAWS * 0.5) / maxf(c.long - DRAWS * 0.5, 0.1), 0.0, 1.0)
			c.halo.visible = up > 0.0
			var close: float = c.reach * (0.80 - 0.10 * up + 0.5 * gone)
			c.halo.transform = Transform3D(Basis().scaled(Vector3(close, 1, close)), c.at + Vector3(0, 0.1 + c.tall * smoothstep(0.0, 1.0, up), 0))
			_say(c.halo, 1.0, smoothstep(0.0, 0.15, up) * (1.0 - gone) * 0.9, flash * 0.35, -turn * 1.3)
	_draw_threads()


static func _say(mi: MeshInstance3D, drawn: float, fade: float, flash: float, turn: float) -> void:
	mi.set_instance_shader_parameter("drawn", drawn)
	mi.set_instance_shader_parameter("fade", fade)
	mi.set_instance_shader_parameter("flash", flash)
	mi.set_instance_shader_parameter("turn", turn)


func _draw_threads() -> void:
	_lines.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if _ends.is_empty() or cam == null or player == null:
		_ends.clear()
		return
	var from: Vector3 = player.wand_tip()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _ends.size():
		var to: Vector3 = _ends[n][0]
		var off := to - from
		var lift := Vector3(0, off.length() * 0.22, 0) + off.cross(Vector3.UP).normalized() * off.length() * 0.12 * (float(n % 5) - 2.0) * 0.5
		var last := from
		var side := (cam.global_position - from).cross(off).normalized()
		for k in BENDS:
			var a := float(k) / BENDS
			var b := float(k + 1) / BENDS
			var next := from.lerp(to, b) + lift * sin(PI * b)
			var wa := lerpf(0.020, 0.007, a)
			var wb := lerpf(0.020, 0.007, b)
			var ca := Color(_ends[n][2].lerp(Color.WHITE, 0.25), _ends[n][1] * (0.30 + 0.70 * a))
			var cb := Color(_ends[n][2].lerp(Color.WHITE, 0.25), _ends[n][1] * (0.30 + 0.70 * b))
			for v: Array in [[last - side * wa, ca], [last + side * wa, ca], [next + side * wb, cb], [last - side * wa, ca], [next + side * wb, cb], [next - side * wb, cb]]:
				_lines.surface_set_color(v[1])
				_lines.surface_add_vertex(v[0])
			last = next
	_lines.surface_end()
	_ends.clear()
