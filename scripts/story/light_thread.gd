class_name LightThread
extends MeshInstance3D
## A thread of light that runs from one thing to another, and is gone: how Moira's locks show what has to do
## with what. The ribbons in the workshop are the same idea, made of something that lasts.

const PAINT := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform vec3 tint = vec3(1.0, 0.7, 0.3);
instance uniform float head = 0.0;
void fragment() {
	float tail = smoothstep(head - 0.75, head, UV.x) * step(UV.x, head);
	float core = pow(1.0 - abs(UV.y * 2.0 - 1.0), 2.0);
	float spark = smoothstep(0.06, 0.0, abs(UV.x - head)) * 1.6;
	ALBEDO = mix(tint, vec3(1.0, 0.95, 0.85), core * 0.5);
	ALPHA = clamp((tail * 0.85 + spark) * core * smoothstep(0.0, 0.03, UV.x) * smoothstep(1.75, 1.2, head), 0.0, 1.0);
}
"
const STEPS := 20
static var _paint: ShaderMaterial


## Both ends as they are in the world; it bows upward by `lift`, and is there after `seconds`.
static func run(from: Node, a: Vector3, b: Vector3, tint: Color, seconds := 0.7, lift := 0.6, wide := 0.05, wait := 0.0) -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = Shader.new()
		_paint.shader.code = PAINT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
	for way: Vector3 in [side, side.cross(along)]:
		for k in STEPS:
			var ends := []
			for i in 2:
				var t := float(k + i) / STEPS
				var p := (b - a) * t + Vector3(0, lift * sin(PI * t), 0)
				ends.append([p - way * wide, Vector2(t, 0)])
				ends.append([p + way * wide, Vector2(t, 1)])
			for i: int in [0, 1, 2, 1, 3, 2]:
				st.set_uv(ends[i][1])
				st.add_vertex(ends[i][0])
	var thread := LightThread.new()
	thread.mesh = st.commit()
	thread.material_override = _paint
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thread.set_instance_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	from.add_child(thread)
	thread.global_position = a
	var tween := thread.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.tween_method(func(k: float): thread.set_instance_shader_parameter("head", k), 0.0, 1.8, seconds * 1.8)
	tween.tween_callback(thread.queue_free)
