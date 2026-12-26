class_name Painting
extends CanvasLayer
## Leaves out of an old picture book, over the whole of the view, for what nobody alive has seen. Each creeps
## along while it is told, and the next comes up through it. It hangs in the world, not beside the other
## layers: a scene puts those away.

const LEAF := """shader_type canvas_item;
uniform sampler2D picture : source_color, filter_linear;
uniform sampler2D last : source_color, filter_linear;
uniform vec3 seen = vec3(0.5, 0.5, 1.0);        // the middle of what is seen of it, and how much
uniform vec3 last_seen = vec3(0.5, 0.5, 1.0);
uniform float turned = 1.0;
uniform float shown = 0.0;
uniform vec2 size = vec2(1280.0, 720.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec2 place(vec2 uv, vec3 at) {
	vec2 span = vec2(min(size.x / size.y / (16.0 / 9.0), 1.0), min(size.y / size.x * (16.0 / 9.0), 1.0)) * at.z;
	return clamp(at.xy, span * 0.5, 1.0 - span * 0.5) + (uv - 0.5) * span;
}
void fragment() {
	vec2 p = UV * size;
	float wet = noise(UV * vec2(5.0, 3.0)) * 0.7 + noise(UV * 19.0) * 0.3;      // it soaks in, and not everywhere at once
	float on = smoothstep(wet - 0.22, wet + 0.22, turned * 1.44 - 0.22);
	vec3 c = mix(texture(last, place(UV, last_seen)).rgb, texture(picture, place(UV, seen)).rgb, on);
	c *= 0.975 + 0.05 * (noise(p * 0.55) * 0.6 + noise(p * 0.13) * 0.4);
	c *= mix(0.84, 1.0, smoothstep(1.2, 0.5, length(UV - 0.5) * 1.5));
	c *= mix(1.0, 0.56, smoothstep(0.66, 0.90, UV.y));       // for the words
	COLOR = vec4(c, smoothstep(0.0, 1.0, shown));
}"""

var _leaf := ColorRect.new()
var _paint := ShaderMaterial.new()
var _tween: Tween
var _seen := Vector3(0.5, 0.5, 1.0)


func _init() -> void:
	layer = 0
	visible = false
	_paint.shader = Shader.new()
	_paint.shader.code = LEAF
	_leaf.material = _paint
	_leaf.set_anchors_preset(Control.PRESET_FULL_RECT)
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_leaf)
	_leaf.resized.connect(func(): _paint.set_shader_parameter("size", _leaf.size))


## Turns to a picture of assets/story, and goes from one part of it to another: across, down, and how much of it.
func turn_to(which: String, from: Vector3, to: Vector3, time: float) -> void:
	var before: Texture2D = _paint.get_shader_parameter("picture")
	var picture: Texture2D = load("res://assets/story/%s.webp" % which)
	_paint.set_shader_parameter("last", before if visible else picture)
	_paint.set_shader_parameter("last_seen", _seen if visible else from)
	_paint.set_shader_parameter("picture", picture)
	Sound.play("page", -12.0)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_see(from)
	_tween.tween_method(_see, from, to, time + 1.4)
	if visible:
		_paint.set_shader_parameter("shown", 1.0)
		_paint.set_shader_parameter("turned", 0.0)
		_tween.tween_method(func(v: float): _paint.set_shader_parameter("turned", v), 0.0, 1.0, 1.4)
	else:
		_paint.set_shader_parameter("turned", 1.0)
		_tween.tween_method(func(v: float): _paint.set_shader_parameter("shown", v), 0.0, 1.0, 0.9)
	visible = true


func _see(at: Vector3) -> void:
	_seen = at
	_paint.set_shader_parameter("seen", at)


## A shot of a scene that is only this, with what is said over it.
func shot(which: String, text: String, from: Vector3, to: Vector3, time: float, eye: Dictionary) -> Dictionary:
	return {"from": eye.from, "to": eye.to, "look": eye.look, "fov": eye.fov, "time": time, "text": text, "at": 0.0, "act": turn_to.bind(which, from, to, time)}
