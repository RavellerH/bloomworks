class_name LightWings
extends Node3D
## The spell of Wing: two wings of light on her own back. They open by themselves when there's nothing under
## her feet, and let her down slowly wherever she looks; Space beats them, a few times, till she has stood on
## something again. Where something is blowing or falling upward (`lift`), they take her up with it.

const PACE := 10.5
const SINK := -1.5
const BEATS := 3
const PLUMES := 9

var player: CharacterBody3D
var lift := 0.0              # how fast the air is going up, where she is
var proud := 0.0             # seconds that she holds them out to be looked at
var _beats := BEATS
var _open := 0.0
var _flap := 0.0
var _hinges: Array[Node3D] = []
var _paint: ShaderMaterial


static func give(to: CharacterBody3D) -> LightWings:
	var it := LightWings.new()
	it.player = to
	var on := BoneAttachment3D.new()
	on.name = "Wings"
	on.bone_name = "UpperChest"
	to._skeleton.add_child(on)
	on.add_child(it)
	to.wings = it
	return it


func put_away() -> void:
	player.wings = null
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(get_parent().queue_free)


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float open = 0.0;
varying vec2 at;
void vertex() { at = UV; }
void fragment() {
	float edge = 1.0 - abs(at.x * 2.0 - 1.0);
	float quill = smoothstep(0.90, 1.0, edge);
	vec3 c = mix(vec3(0.56, 0.72, 1.0), vec3(1.0, 0.60, 0.84), at.y);
	float fleck = step(0.93, fract(sin(dot(floor(at * vec2(5.0, 22.0)), vec2(12.99, 78.23)) + COLOR.r * 9.0) * 43758.5));
	float glint = 0.6 + 0.4 * sin(TIME * 3.0 + at.y * 20.0 + COLOR.r * 30.0);
	ALBEDO = c * (0.16 + 0.34 * pow(edge, 0.6) * (1.0 - at.y * 0.4) + quill * 0.5) + vec3(1.0, 0.95, 0.8) * fleck * glint * 0.7;
	ALBEDO *= open * 0.8;
}"""
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(0.05 * s, 0.08, 0)
		add_child(hinge)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in PLUMES:
			var k := i / float(PLUMES - 1)
			_plume(st, s, lerpf(1.15, -0.95, k), lerpf(1.28, 0.62, pow(k, 0.8)), 0.17 - 0.03 * k, k)
			if i < PLUMES - 1:
				_plume(st, s, lerpf(1.0, -0.8, k), lerpf(0.74, 0.40, k), 0.13, k + 0.37)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _paint
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(mi)
		_hinges.append(hinge)


func _plume(st: SurfaceTool, s: float, a: float, long: float, wide: float, luck: float) -> void:
	var out := Vector3(cos(a) * s, sin(a), 0)
	var across := Vector3(-sin(a) * s, cos(a), 0)
	var rows := 9
	var pts := []
	for i in rows + 1:
		var t := i / float(rows)
		var w := wide * sin(PI * pow(t, 0.55)) * 0.5 + 0.004
		var c := out * (0.10 + long * t) + Vector3(0, -0.22 * t * t * long, 0)
		pts.append([c - across * w, c + across * w, t])
	st.set_color(Color(fmod(luck, 1.0), 0, 0))
	for i in rows:
		for q: Array in [[i, 0], [i + 1, 0], [i, 1], [i, 1], [i + 1, 0], [i + 1, 1]]:
			st.set_uv(Vector2(q[1], pts[q[0]][2]))
			st.add_vertex(pts[q[0]][q[1]])


## Called by her own legs, each tick that they've nothing to stand on.
func bear(who: CharacterBody3D, delta: float) -> void:
	if lift > 0.0:
		who.velocity.y = move_toward(who.velocity.y, lift, 30.0 * delta)
	elif who.velocity.y < SINK:
		who.velocity.y = move_toward(who.velocity.y, SINK, 34.0 * delta)
	if _beats > 0 and Input.is_action_just_pressed("jump") and not who.controls_locked:
		_beats -= 1
		_flap = 1.0
		who.velocity.y = 7.0
		Sound.play("wingbeat", -10.0, 1.5)


func _process(delta: float) -> void:
	# Behind her, and as she is turned, whatever her shoulders are doing.
	var back: Vector3 = player._model.global_basis.z.normalized()
	global_basis = player._model.global_basis.orthonormalized()
	global_position = get_parent().global_position + back * 0.10
	var up: bool = not player.is_on_floor() and player.resting == "" and not player.flying and not player.swimming
	if player.is_on_floor():
		_beats = BEATS
	proud = maxf(proud - delta, 0.0)
	_open = lerpf(_open, 1.0 if up or proud > 0.0 else 0.0, 1.0 - exp(-6.0 * delta))
	_flap = move_toward(_flap, 0.0, delta * 2.2)
	visible = not player.first_person and player._model.visible
	_paint.set_shader_parameter("open", lerpf(0.55, 1.0, _open))
	var t := Time.get_ticks_msec() * 0.001
	var swing := sin(_flap * PI) * 0.75 - sin(t * 2.2) * 0.07
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_hinges[i].rotation = Vector3(0, s * lerpf(-1.22, -0.30 - swing, _open), s * lerpf(-0.55, 0.0, _open))
		_hinges[i].scale = Vector3.ONE * lerpf(0.55, 1.12, _open)
