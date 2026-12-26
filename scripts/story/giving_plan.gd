class_name GivingPlan
extends Node3D
## What Moira's five locks were for. She knew what a thing that gives back would have to know, and not how to build
## it, so every lock teaches one part: when, how fast, which way, who with, and how much. Each of them draws its
## part in the air when it's open, and pencils it in the margin of the page; put one on top of the other, at the
## Moon Gate, they're the plan of the machine.

## The step that opens the lock: [its site, the word, what it teaches, the page the pencil is on].
const PARTS := {
	"springs_solved": ["springs", "When", "At dawn, at noon and at night. All round the clock, and not only when we think of it.", "page_1"],
	"forge_answered": ["forge", "How fast", "As fast as the ground breathes, and no faster. Listen first, and then keep time.", "page_2"],
	"roots_joined": ["elder", "Which way", "Back, to the one below. Everything we have ever built runs the other way.", "page_3"],
	"lamps_lit": ["beacon", "Who with", "Everybody. Whatever one of them does, the ones beside it feel.", "page_4"],
	"water_shared": ["bamboo", "How much", "The same for her as for us. Not all of it. All of it is how we got here.", "page_5"],
}
const BIG := 2.9
const WHOLE := 4.2
const FILLS := [1.0, 0.82, 0.70, 0.60, 0.31]     # how much of the whole each part takes up; alone, it is drawn larger
const TINTS := [Color(1.0, 0.50, 0.18), Color(1.0, 0.30, 0.16), Color(1.0, 0.66, 0.12), Color(0.36, 0.62, 1.0), Color(0.16, 0.80, 0.74)]

## One part to a bit of `parts`; `fresh` is the one that is being drawn, by `drawn`.
const PLAN := "
float dial(vec2 p, float r, float a, float upto) {
	float there = step(a / 6.28318, upto);
	float line = max(ring(r, 0.96, 0.005 * W), ring(r, 0.83, 0.004 * W)) * there;
	float w = abs(fract(a / 6.28318 * 24.0) - 0.5);
	line = max(line, step(0.44, w) * step(0.90, r) * step(r, 0.96) * there);
	line = max(line, max(hoop(p, vec2(-0.895, 0.0), 0.045, 0.010 * W), stroke(p, vec2(-0.96, -0.004 * W), vec2(-0.83, -0.004 * W), 0.004 * W)) * step(0.02, upto));
	line = max(line, disc(p, vec2(0.0, 0.895), 0.045) * step(0.4, upto));
	line = max(line, (disc(p, vec2(0.895, 0.0), 0.050) - disc(p, vec2(0.915, 0.012), 0.044)) * step(0.7, upto));
	return line;
}
float pace(float r, float a, float upto) {
	float x = a / 6.28318 * 3.0;
	float k = fract(x) * 7.5;
	float beat = k < 5.0 ? pow(abs(sin(k * 3.14159265)), 0.7) : 0.0;
	return ring(r, 0.70 + 0.085 * beat, 0.006 * W) * step(a / 6.28318, upto);
}
float way(vec2 p, float r, float a, float upto) {
	float line = 0.0;
	float bend = a + (0.66 - r) * 1.5;
	float w = abs(fract(bend / 6.28318 * 8.0) - 0.5) / 8.0 * 6.28318 * r;
	line = (1.0 - smoothstep(0.005, 0.005 + fwidth(w) + 0.0008, abs(0.5 / 8.0 * 6.28318 * r - w))) * step(r, 0.66) * step(0.66 - 0.36 * upto, r);
	float q = abs(fract(bend / 6.28318 * 8.0 + 0.5) - 0.5) / 8.0 * 6.28318 * r;
	line = max(line, (1.0 - smoothstep(0.004, 0.008, abs(q - (r - 0.33) * 0.8))) * step(0.33, r) * step(r, 0.375) * step(0.9, upto));
	return line;
}
float hands(vec2 p, float upto) {
	float line = 0.0;
	for (int i = 0; i < 9; i++) {
		if (float(i) / 9.0 > upto) { break; }
		float a = 6.28318 * float(i) / 9.0;
		float b = 6.28318 * float(i + 1) / 9.0;
		vec2 u = vec2(cos(a), sin(a)) * 0.505;
		vec2 v = vec2(cos(b), sin(b)) * 0.505;
		line = max(line, max(hoop(p, u, 0.052, 0.008 * W), disc(p, u, 0.020)));
		line = max(line, stroke(p, mix(u, v, 0.17), mix(u, v, 0.83), 0.004 * W));
	}
	return line;
}
float share(vec2 p, float r, float upto) {
	float line = ring(r, 0.265, 0.006 * W);
	line = max(line, stroke(p, vec2(0.0, -0.262), vec2(0.0, 0.262), 0.004 * W));
	vec2 m = vec2(abs(p.x), p.y);
	float full = step(m.y, -0.262 + 0.262 * upto) * step(r, 0.235) * step(0.022, m.x);
	line = max(line, full * 0.75);
	for (int i = 0; i < 4; i++) {
		line = max(line, stroke(m, vec2(0.03, 0.05 + float(i) * 0.045), vec2(0.075, 0.05 + float(i) * 0.045), 0.004 * W) * step(float(i) / 4.0, upto));
	}
	return line;
}
float part(int i, vec2 p, float upto) {
	float r = length(p);
	float a = atan(p.y, -p.x) + 3.14159265;
	a = mod(a, 6.28318);
	if (i == 0) { return dial(p, r, a, upto); }
	if (i == 1) { return pace(r, a, upto); }
	if (i == 2) { return way(p, r, a, upto); }
	if (i == 3) { return hands(p, upto); }
	return share(p, r, upto);
}
"
const IN_AIR := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tints[5];
instance uniform int parts = 0;
instance uniform int fresh = -1;
instance uniform float drawn = 1.0;
instance uniform float fade = 1.0;
instance uniform float flash = 0.0;
instance uniform float ground = 0.5;
instance uniform float fills = 1.0;
#define W 1.9
" + Arcane.MARKS + PLAN + "
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * 1.03;
	float r = length(p);
	p *= fills;
	vec3 col = vec3(0.0);
	float line = 0.0;
	for (int i = 0; i < 5; i++) {
		if ((parts & (1 << i)) == 0) { continue; }
		float one = clamp(part(i, p, i == fresh ? drawn : 1.0), 0.0, 1.0);
		col = mix(col, tints[i], one);
		line = max(line, one);
	}
	float dark = (1.0 - smoothstep(0.88, 1.0, r)) * ground;
	line = clamp(line + flash * (1.0 - smoothstep(0.4, 1.0, r)) * 0.5, 0.0, 1.0);
	ALBEDO = mix(mix(vec3(0.05, 0.02, 0.17), col, clamp(line * 1.3, 0.0, 1.0)), vec3(1.0, 0.92, 0.75), flash * 0.6);
	ALPHA = max(line, dark) * fade;
}
"
const ON_PAPER := "
shader_type canvas_item;
uniform int parts = 0;
uniform int fresh = -1;
uniform vec4 ink : source_color = vec4(0.42, 0.30, 0.34, 1.0);
#define W 1.0
" + Arcane.MARKS + PLAN + "
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * 1.03;
	float line = 0.0;
	float old = 0.0;
	for (int i = 0; i < 5; i++) {
		if ((parts & (1 << i)) == 0) { continue; }
		float one = clamp(part(i, p, 1.0), 0.0, 1.0);
		if (i == fresh || fresh < 0) { line = max(line, one); } else { old = max(old, one); }
	}
	float rough = 0.72 + 0.28 * hash(floor(p.x * 90.0) + floor(p.y * 90.0) * 57.0);
	COLOR = vec4(ink.rgb, max(line, old * 0.34) * rough * ink.a);
}
"

static var _paint: ShaderMaterial
static var _paper: Shader
var player: Node3D
var gate: GateProps
var _rest := Transform3D()     # where it lies, once it is whole: on the top step, under the rings
var _whole: MeshInstance3D
var _busy := false


static func bits() -> int:
	var out := 0
	for i in PARTS.size():
		if StoryState.has_flag(PARTS.keys()[i]):
			out |= 1 << i
	return out


## The same drawing in pencil, for the margin of `page`; empty when that page has none.
static func pencil(page: String, wide: float) -> Control:
	var which := PARTS.values().map(func(part: Array) -> String: return part[3]).find(page)
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	if which < 0:
		return box
	if _paper == null:
		_paper = Shader.new()
		_paper.code = ON_PAPER
	var sheet := ColorRect.new()
	sheet.custom_minimum_size = Vector2(wide, wide)
	sheet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = _paper
	sheet.material.set_shader_parameter("parts", (1 << (which + 1)) - 1)
	sheet.material.set_shader_parameter("fresh", which)
	box.add_child(sheet)
	var part: Array = PARTS.values()[which]
	var words := Label.new()
	words.text = "In the margin, in pencil:\n%s. %s" % [part[1], part[2]]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_font_override("font", UiKit.hand_font())
	words.add_theme_font_size_override("font_size", 21)
	words.add_theme_color_override("font_color", Color("7a5a66"))
	box.add_child(words)
	return box


func _ready() -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = Shader.new()
		_paint.shader.code = IN_AIR
		_paint.set_shader_parameter("tints", TINTS.map(func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)))
	_whole = _disc(31, WHOLE)
	_whole.set_instance_shader_parameter("ground", 0.45)
	StoryState.changed.connect(_refresh)
	_refresh()


func lay(at: GateProps) -> void:
	gate = at
	_rest = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * WHOLE), gate.yard(GateProps.PIVOT + Vector3(0, 0.61, 0)))
	_whole.transform = _rest


func _refresh() -> void:
	_whole.visible = StoryState.has_flag("bowl_set") and not _busy


func _disc(parts: int, wide: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2(2, 2)
	mi.material_override = _paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("parts", parts)
	mi.scale = Vector3.ONE * wide
	add_child(mi)
	return mi


func _say(mi: MeshInstance3D, what: String, from: float, to: float, tween: Tween, seconds: float) -> void:
	tween.tween_method(func(k: float): mi.set_instance_shader_parameter(what, k), from, to, seconds)


## The lock is open: its part writes itself in the air before her, and goes into the journal.
func teach(flag: String) -> void:
	var i := PARTS.keys().find(flag)
	if i < 0:
		return
	var s: Array = Island.PEAK_SITES[PARTS[flag][0]]
	var way := Vector3(s[0].x, 0, s[0].y) - player.global_position * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 1.0 else Vector3.FORWARD
	var mi := _disc(1 << i, BIG)
	mi.global_position = player.global_position + way * 5.5 + Vector3(0, 3.7, 0)
	mi.look_at(player.global_position + Vector3(0, 1.4, 0), Vector3.UP, true)
	mi.set_instance_shader_parameter("fresh", i)
	mi.set_instance_shader_parameter("drawn", 0.0)
	mi.set_instance_shader_parameter("ground", 0.72)
	mi.set_instance_shader_parameter("fills", FILLS[i])
	Sound.play("found", -9.0)
	var tween := mi.create_tween()
	_say(mi, "drawn", 0.0, 1.0, tween, 1.7)
	_say(mi, "flash", 0.0, 0.8, tween, 0.12)
	_say(mi, "flash", 0.8, 0.0, tween, 0.7)
	tween.tween_interval(3.2)
	var from := mi.global_position
	tween.tween_method(func(k: float):
		mi.global_position = from.lerp(player.global_position + Vector3(0, 1.1, 0), k * k)
		mi.scale = Vector3.ONE * lerpf(BIG, 0.05, k * k), 0.0, 1.0, 0.8)
	tween.tween_callback(func():
		Sound.play("page", -10.0)
		mi.queue_free())


## All five, one after another, before the Gate; they close into the whole of it, which lies down round the yard.
func close_up() -> void:
	_busy = true
	_refresh()
	var up := gate.yard(Vector3(0, 6.2, 3.5))
	var eye := player.global_position + Vector3(0, 1.5, 0)
	var face := Transform3D(Basis(), up).looking_at(eye, Vector3.UP, true).basis
	var side := face.x
	for i in 5:
		var mi := _disc(1 << i, 2.1)
		var from := up + side * (i - 2) * 4.7 + Vector3(0, 1.4 - absf(i - 2) * 0.7, 0)
		mi.set_instance_shader_parameter("fresh", i)
		mi.set_instance_shader_parameter("drawn", 0.0)
		mi.set_instance_shader_parameter("ground", 0.6)
		mi.set_instance_shader_parameter("fills", FILLS[i])
		mi.transform = Transform3D(face.scaled(Vector3.ONE * 2.1), from)
		var tween := mi.create_tween()
		tween.tween_interval(0.25 + i * 0.45)
		tween.tween_callback(Sound.play.bind("ding", -13.0))
		_say(mi, "drawn", 0.0, 1.0, tween, 0.8)
		tween.tween_interval(1.9 - i * 0.10)
		tween.tween_method(func(k: float):
			mi.set_instance_shader_parameter("fills", lerpf(FILLS[i], 1.0, k))
			mi.transform = Transform3D(face.scaled(Vector3.ONE * lerpf(2.1, WHOLE, k)), from.lerp(up + face.z * i * 0.02, smoothstep(0.0, 1.0, k))), 0.0, 1.0, 0.7)
		tween.tween_interval(3.0 - i * 0.35)
		tween.tween_callback(mi.queue_free)
	var all := create_tween()
	all.tween_interval(5.65)
	all.tween_callback(func():
		_busy = false
		_refresh()
		Sound.play("found", -7.0)
		_whole.transform = Transform3D(face.scaled(Vector3.ONE * WHOLE), up))
	_say(_whole, "flash", 1.0, 0.0, all, 1.2)
	all.tween_interval(1.6)
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	all.tween_method(func(k: float):
		var t := smoothstep(0.0, 1.0, k)
		_whole.transform = Transform3D(Basis(face.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), t)).scaled(Vector3.ONE * WHOLE), up.lerp(_rest.origin, t)), 0.0, 1.0, 1.6)
