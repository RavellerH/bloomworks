class_name EchoFigure
extends Node3D
## Somebody who was here once, as the air remembers them: their shape in moonlight, going on with what they
## were doing. Comes up from the feet and goes the same way. What they wear is drawn first, unseen, so that
## only the outside of them ever shows.

const GLOW := """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.70, 0.86, 1.0);
uniform float here = 0.0;
uniform float foot = 0.0;
varying float h;
void vertex() { h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - foot; }
void fragment() {
	float up = here * 2.3;
	float edge = smoothstep(up, up - 0.35, h);
	if (edge < 0.01) { discard; }
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.7);
	float drift = 0.86 + 0.14 * sin(h * 14.0 - TIME * 1.6);
	float seam = smoothstep(0.30, 0.0, abs(h - up + 0.2)) * step(0.01, 1.0 - here);
	ALBEDO = tint * (0.085 + rim * 0.95) * drift * edge + vec3(1.0, 0.95, 0.85) * seam * 0.8;
}"""

const FIRST := """shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform float here = 0.0;
uniform float foot = 0.0;
varying float h;
void vertex() { h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - foot; }
void fragment() {
	if (h > here * 2.3) { discard; }
	ALBEDO = vec3(0.02, 0.04, 0.12);
	ALPHA = 0.55 * smoothstep(here * 2.3, here * 2.3 - 0.35, h);
}"""

static var _shader: Shader
static var _under: Shader

var _anim: AnimationPlayer
var _paint: ShaderMaterial
var _shape: ShaderMaterial
var _body: Node3D


static func of(body: String, clip: String, tint := Color("b4dcff")) -> EchoFigure:
	var it := EchoFigure.new()
	it._body = Baked.body(body).instantiate()
	it._body.rotation.y = PI
	it.add_child(it._body)
	it._anim = it._body.get_node("AnimationPlayer")
	it._anim.add_animation_library(&"ual", Gait.clips(it._body.get_node("GeneralSkeleton"), body in Gait.MEN, true))
	it._paint = ShaderMaterial.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GLOW
		_under = Shader.new()
		_under.code = FIRST
	it._paint.shader = _shader
	it._paint.render_priority = 2
	it._shape = ShaderMaterial.new()
	it._shape.shader = _under
	it._shape.render_priority = -2
	it._shape.next_pass = it._paint
	it._paint.set_shader_parameter("tint", tint)
	for part: MeshInstance3D in it._body.find_children("*", "MeshInstance3D", true, false):
		part.material_override = it._shape
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for spring in it._body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	it._anim.play(StringName(clip))
	it._anim.seek(randf() * 2.0)
	if body in ["Linnet", "Posy", "Basil", "Pippa", "Tobin"]:
		it.scale = Vector3.ONE * 0.86
	if clip == "ual/Sitting_Idle":
		it._body.position.y = -0.38
	return it


func _show(k: float) -> void:
	_paint.set_shader_parameter("here", k)
	_shape.set_shader_parameter("here", k)


func come(seconds := 2.4) -> void:
	_paint.set_shader_parameter("foot", global_position.y)
	_shape.set_shader_parameter("foot", global_position.y)
	create_tween().tween_method(_show, 0.0, 1.0, seconds)


func go(seconds := 2.4) -> void:
	var tw := create_tween()
	tw.tween_method(_show, 1.0, 0.0, seconds)
	tw.tween_callback(queue_free)
