class_name MereRibbon
extends Node3D
## The way to the reel: rounds of lace in the air, three abreast. Some hold and some only look as if they do,
## and from above nobody could say which. The water can. What is whole down there is whole, however it looks
## up here; and on the last stretch there is nothing to be seen up here at all.

signal fell
signal arrived

const HIGH := 3.2
const PACE := 2.0
const START := 57.0
## Row by row, which rounds hold: [row, column].
const WAYS := [
	[[0, 0], [0, 1], [1, 1], [2, 1], [2, 0], [2, -1], [3, -1], [4, -1], [4, 0], [5, 0]],
	[[0, 0], [1, 0], [1, -1], [2, -1], [3, -1], [3, 0], [3, 1], [4, 1], [5, 1], [5, 0]],
	[[0, 0], [1, 0], [1, 1], [2, 1], [3, 1], [3, 0], [4, 0], [4, -1], [5, -1], [6, -1], [6, 0], [7, 0]],
]
const LACE := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float torn = 0.0;
uniform float gone = 0.0;
uniform vec3 thread : source_color = vec3(0.70, 0.62, 0.80);
uniform float sure = 0.0;            // the ones the water knows about, and those she has stood on
varying vec2 p;
void vertex() { p = VERTEX.xz / 1.3; }
float ring(float r, float at, float wide) { return smoothstep(wide, wide * 0.45, abs(r - at)); }
void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x);
	float scallop = 0.90 + 0.085 * abs(cos(a * 9.0));
	float petal = abs(cos(a * 6.0));
	float weave = ring(r, scallop - 0.03, 0.055) + ring(r, 0.72, 0.030) + ring(r, 0.40, 0.030) + ring(r, 0.10, 0.10);
	weave += ring(r, 0.42 + 0.27 * petal, 0.045) * step(0.40, r) * step(r, 0.74);
	weave += ring(r, 0.12 + 0.26 * abs(sin(a * 4.0)), 0.040) * step(r, 0.42);
	weave += smoothstep(0.075, 0.03, abs(sin(a * 18.0)) * r) * step(0.72, r) * step(r, scallop);
	vec2 net = abs(fract(p * 13.0) - 0.5);
	weave += smoothstep(0.40, 0.46, max(net.x, net.y)) * 0.55 * step(r, scallop - 0.02);
	float hole = sin(p.x * 5.3 + 1.0) * sin(p.y * 4.7 + 2.0) + 0.5 * sin(p.x * 11.0 - p.y * 9.0);
	weave *= mix(1.0, smoothstep(0.02, 0.10, hole), torn);
	weave *= smoothstep(0.0, 0.12, 0.62 + 0.5 * hole + 0.6 - gone * 2.0);
	ALBEDO = mix(mix(thread, vec3(1.0), 0.22 * petal), mix(vec3(1.0, 0.86, 0.55), vec3(1.0, 0.72, 0.80), petal), sure);
	ALPHA = clamp(weave, 0.0, 1.0) * step(r, 1.0) * 0.96;
}"""

var mere: Node3D
var stretch := 0                    # the last round of pearl she reached
var ended := false
var _cells := {}                    # [stretch, row, column] -> its lace up here
var _pads: Array[Vector3] = []
var _falling := false
var _wet := -1.0
static var _lace: Shader


func _ready() -> void:
	_lace = Shader.new()
	_lace.code = LACE
	var x := START
	_pad(Vector3(x, HIGH, 0))
	for k in WAYS.size():
		var rows: int = WAYS[k][-1][0] + 1
		x -= 2.5
		for row in rows:
			for col in [-1, 0, 1]:
				var holds: bool = [row, col] in WAYS[k]
				var at := Vector3(x - row * PACE, HIGH, col * PACE)
				if k < 2:
					_cells[[k, row, col]] = _round(at, 1.0 if k == 1 and holds else 0.0)
				elif holds:
					_cells[[k, row, col]] = _round(at, 0.0)
					_cells[[k, row, col]].material_override.set_shader_parameter("gone", 1.0)
				if holds:
					var under := _round(Vector3(at.x, -HIGH, at.z), 0.0)
					under.layers = MirrorGirl.BELOW
					under.material_override.set_shader_parameter("sure", 1.0)
					_hold(at)
		x -= (rows - 1) * PACE + 2.5
		_pad(Vector3(x, HIGH, 0))
	# A slope of silk up out of the water.
	var ramp := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	var from := Vector3(START + 9.5, -0.05, 0)
	var to := Vector3(START + 1.2, HIGH - 0.02, 0)
	shape.shape.size = Vector3(from.distance_to(to), 0.2, 2.4)
	shape.transform = Transform3D(Basis(Vector3.BACK, atan2(from.y - to.y, from.x - to.x)), (from + to) / 2.0 - Vector3(0, 0.1, 0))
	ramp.add_child(shape)
	add_child(ramp)
	var silk := MereIsles.silk([from + Vector3(1.0, 0, 0), from.lerp(to, 0.25), from.lerp(to, 0.5), from.lerp(to, 0.75), to], 2.4, Vector3.BACK)
	add_child(silk)
	MereIsles.under(silk, self)


func _pad(at: Vector3) -> void:
	_pads.append(at)
	mere.isles.isle = "ribbon"
	mere.isles.put("mere_pad", MereIsles.RIBBON + at)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 1.6
	shape.shape.height = 0.2
	shape.position = at - Vector3(0, 0.1, 0)
	body.add_child(shape)
	add_child(body)


func _round(at: Vector3, torn: float) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = PlaneMesh.new()
	it.mesh.size = Vector2(2.6, 2.6)
	var paint := ShaderMaterial.new()
	paint.shader = _lace
	paint.set_shader_parameter("torn", torn)
	it.material_override = paint
	it.position = at
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it)
	return it


func _hold(at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 1.22
	shape.shape.height = 0.16
	shape.position = at - Vector3(0, 0.08, 0)
	body.add_child(shape)
	add_child(body)


func _fade(cell: MeshInstance3D, to: float, seconds: float) -> void:
	create_tween().tween_method(func(v: float): cell.material_override.set_shader_parameter("gone", v), 1.0 - to, to, seconds)


## p: where she is, from the reel.
func mind(p: Vector3, delta: float) -> void:
	if ended:
		return
	for i in _pads.size():
		if absf(p.y - HIGH) < 0.5 and Vector2(p.x - _pads[i].x, p.z).length() < 1.6 and i > stretch:
			stretch = i
			Sound.play("note", -8.0, 0.9 + i * 0.12)
			if i == _pads.size() - 1:
				arrived.emit()
	if absf(p.y - HIGH) < 0.35:
		for key: Array in _cells:
			var cell: MeshInstance3D = _cells[key]
			if cell.has_meta("done") or Vector2(cell.position.x - p.x, cell.position.z - p.z).length() > 1.0:
				continue
			var holds: bool = [key[1], key[2]] in WAYS[key[0]]
			cell.set_meta("done", true)
			if holds:
				cell.material_override.set_shader_parameter("torn", 0.0)
				cell.material_override.set_shader_parameter("sure", 0.8)
				if key[0] == 2:
					_fade(cell, 0.0, 0.5)
				Sound.play("glass", -16.0, 1.2 + key[1] * 0.06)
			else:
				_fade(cell, 1.0, 0.5)
				Sound.play("cloth", -8.0)
				mere.petals(cell.global_position, 26)
	var over := p.x > 0.0 and p.x < START + 2.0 and absf(p.z) < 5.0
	if over and p.y < HIGH - 0.7 and p.y > 0.4 and not mere.player.is_on_floor():   # her skirt opens, and lets her down slowly
		mere.player.velocity.y = maxf(mere.player.velocity.y, -2.0)
		_falling = true
	if _falling and p.y < 0.3:
		_falling = false
		_wet = 1.5
		mere.ripple(mere.player.global_position, 1.6)
		fell.emit()
	if _wet > 0.0:
		_wet -= delta
		if _wet <= 0.0:
			for cell: MeshInstance3D in _cells.values():   # the ones that gave way are back, and as sure of themselves as ever
				if cell.has_meta("done"):
					var key: Array = _cells.find_key(cell)
					if not [key[1], key[2]] in WAYS[key[0]]:
						cell.remove_meta("done")
						_fade(cell, 0.0, 0.6)
			mere.petals(mere.player.global_position + Vector3(0, 0.6, 0), 20)
			mere._put(MereIsles.RIBBON + _pads[stretch] + Vector3(0, 0.15, 0), PI / 2.0)


## For whoever has already been: everything whole.
func finish() -> void:
	ended = true
	stretch = _pads.size() - 1
	for cell: MeshInstance3D in _cells.values():
		cell.material_override.set_shader_parameter("gone", 0.0)
		cell.material_override.set_shader_parameter("torn", 0.0)
	for key: Array in _cells:
		if not [key[1], key[2]] in WAYS[key[0]]:
			_hold(_cells[key].position)
