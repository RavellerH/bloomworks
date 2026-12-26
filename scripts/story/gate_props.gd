class_name GateProps
extends Node3D
## Chapter Seven at the Moon Gate, on the green hill between the meadow and the forest: three
## rings with a moon on each, three wheels that each drag two of them, the lock under the rings,
## and the light that runs from the Gate to the old dragon once it pours the other way.

const PIVOT := Vector3(0, 0, -4.0)
const MIDDLE := 8.7                    # height of the rings' centre
const RINGS := [6.3, 5.1, 3.9]
const STONE := Color("cfc8dc")
const DARK := Color("8d86a3")
const GOLD := Color("e6bd62")
const MOON := Color("ffe08c")
const WOOD := Color("9a6a45")
const WHEELS_AT := [Vector3(-4.2, 0, 6.0), Vector3(0, 0, 6.8), Vector3(4.2, 0, 6.0)]
const FILM := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float fill = 0.0;
uniform float flow = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = 0.5 + 0.5 * sin(a * 3.0 + r * 9.0 - TIME * (0.6 + flow * 2.2));
	float veil = 0.5 + 0.5 * sin(a * 5.0 - r * 14.0 + TIME * 0.9);
	float inside = (1.0 - smoothstep(fill - 0.12, fill, r)) * step(0.01, fill);
	vec3 c = mix(vec3(0.34, 0.48, 1.0), vec3(1.0, 0.78, 0.42), flow * (1.0 - r * 0.5));
	ALBEDO = c * inside * (0.22 + 0.30 * swirl + 0.14 * veil) * (0.8 + flow * 0.7);
}
"""
const RIVER := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float reach = 0.0;
uniform float bright = 1.0;
void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float wave = 0.55 + 0.45 * sin(UV.x * 90.0 - TIME * 5.0 + sin(UV.y * 12.566) * 1.4);
	float ends = smoothstep(0.0, 0.03, UV.x) * (1.0 - smoothstep(0.94, 1.0, UV.x));
	float run = 1.0 - smoothstep(reach - 0.04, reach, UV.x);
	vec3 c = mix(vec3(1.0, 0.76, 0.36), vec3(0.36, 0.56, 1.0), UV.x);
	ALBEDO = c * edge * wave * ends * run * bright;
}
"""

var _gate: Node3D                      # everything that turns round
var _yard: Node3D                      # what stands about it, square to the way it looked at the town
var _rings: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _wheel_turns: Array[float] = [0.0, 0.0, 0.0]
var _before: Array[int] = []
var _film: ShaderMaterial
var _river: ShaderMaterial
var _river_mesh: MeshInstance3D
var _glow: OmniLight3D
var _lock: StaticBody3D
var _key: Node3D
var _turning := false
var _flow := 0.0
var recalled := -1.0                   # how full it was, in a scene that remembers; -1 for none
var _shown := false                    # a scene is showing the river, whatever the hour


func _ready() -> void:
	var s: Array = Island.PEAK_SITES.gate
	position = Vector3(s[0].x, s[2], s[0].y)
	_yard = Node3D.new()
	var square := Basis(Vector3.UP, _yaw(false) + PI)
	_yard.transform = Transform3D(square, PIVOT - square * PIVOT)
	add_child(_yard)
	_ground()
	_build_gate()
	for i in 3:
		_wheel(i)
	_build_lock()
	_build_river()
	var warmth := GateWarmth.new()
	warmth.position = PIVOT
	_yard.add_child(warmth)
	_before = Chapter.rings.duplicate()
	Chapter.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for i in 3:
		var pair: Array = Chapter.WHEELS[i]
		if pair.all(func(r: int): return Chapter.rings[r] == (_before[r] + 1) % 8):
			_wheel_turns[i] += TAU / 4.0
	_before = Chapter.rings.duplicate()
	_lock.collision_layer = 2 if Chapter.current().get("object", "") == "keyhole" else 0
	_key.visible = StoryState.has_flag("gate_open")
	if not _turning:
		_gate.rotation.y = _yaw(StoryState.has_flag("gate_turned"))
	_flow = 1.0 if StoryState.has_flag("chapter_7") else 0.0


func _process(delta: float) -> void:
	var k := 1.0 - exp(-5.0 * delta)
	for i in 3:
		_rings[i].rotation.z = lerp_angle(_rings[i].rotation.z, -Chapter.rings[i] * TAU / 8.0, k)
		_wheels[i].rotation.y = lerpf(_wheels[i].rotation.y, _wheel_turns[i], k)
	var fill := 0.0
	if StoryState.has_flag("gate_open"):
		fill = 0.18 + 0.82 * clampf(Chapter.poured / 60.0, 0.0, 1.0)
	if recalled >= 0.0:
		fill = recalled
	_film.set_shader_parameter("fill", fill)
	_film.set_shader_parameter("flow", _flow)
	_glow.visible = fill > 0.0
	_glow.light_energy = fill * (1.4 + 1.8 * _flow)
	_glow.light_color = Color("a9bcff").lerp(Color("ffe2a6"), _flow)
	var hour := Town.hour()
	var night := smoothstep(17.8, 19.2, hour) + 1.0 - smoothstep(5.0, 6.2, hour)
	_river_mesh.visible = _flow > 0.0 and (night > 0.0 or _shown)
	_river.set_shader_parameter("reach", _flow * 1.05)
	_river.set_shader_parameter("bright", 0.85 if _shown else 0.45 * night)


## The way the Gate's mouth looks: at the town as it was found, or up at the ridge.
func _yaw(turned: bool) -> float:
	var to: Vector3 = Frostpeak.dragon_chest if turned else Town.PLAZA
	var d := to - (position + PIVOT)
	var yaw := atan2(d.x, d.z)
	return yaw + TAU if turned and yaw < 0.0 else yaw


## Turns the whole Gate round, the long way; at once, or over some seconds.
func turn(on: bool, seconds: float) -> void:
	if seconds <= 0.0:
		_gate.rotation.y = _yaw(on)
		return
	_turning = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_gate, "rotation:y", _yaw(on), seconds)
	tw.tween_callback(func(): _turning = false)


## Lets the light run up to the ridge; `shown` keeps it bright for a scene.
func flow(on: bool, seconds: float, shown := false) -> void:
	_shown = shown
	if seconds > 0.0:
		_flow = 0.0
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "_flow", 1.0 if on else 0.0, seconds)
	else:
		_flow = 1.0 if on else 0.0


## A place in the yard: x to the side, z away from the town.
func yard(at: Vector3) -> Vector3:
	return _yard.global_transform * at


## The old lantern, for the hand that held it once before.
static func lantern() -> Node3D:
	var l := Node3D.new()
	l.add_child(Palette.cyl(0.10, 0.12, 0.03, GOLD, Vector3(0, -0.40, 0)))
	l.add_child(Palette.cyl(0.075, 0.075, 0.20, Color("ffdf94"), Vector3(0, -0.29, 0), true))
	l.add_child(Palette.cyl(0.03, 0.12, 0.08, GOLD, Vector3(0, -0.15, 0)))
	l.add_child(Palette.cyl(0.008, 0.008, 0.12, DARK, Vector3(0, -0.06, 0)))
	var light := OmniLight3D.new()
	light.light_color = Color("ffd48a")
	light.light_energy = 1.3
	light.omni_range = 5.0
	light.position.y = -0.29
	l.add_child(light)
	return l


func middle() -> Vector3:
	return global_position + PIVOT + Vector3(0, MIDDLE, 0)


func _solid(size: Vector3, at: Vector3, story := "", layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("story" if story != "" else "piece_key", story if story != "" else "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	_yard.add_child(body)
	return body


## An upright hoop in the Gate's plane.
func _hoop(radius: float, thick: float, color: Color, parent: Node3D, glow := false) -> MeshInstance3D:
	var hoop := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius - thick
	ring.outer_radius = radius + thick
	ring.rings = 56 if radius > 2.0 else 20
	ring.ring_segments = 10 if radius > 2.0 else 6
	hoop.mesh = ring
	hoop.material_override = Palette.toon(color, 1.0, glow)
	hoop.rotation.x = PI / 2.0
	parent.add_child(hoop)
	return hoop


func _ball(radius: float, color: Color, at: Vector3, parent: Node3D, squash := Vector3.ONE, glow := false) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	ball.mesh = mesh
	ball.material_override = Palette.toon(color, 1.0, glow)
	ball.position = at
	ball.scale = squash
	parent.add_child(ball)


func _ground() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for part: Array in [[5.4, 5.8, 0.3, 0.12], [4.3, 4.6, 0.36, 0.4]]:
		var step := Palette.cyl(part[0], part[1], part[2], STONE, PIVOT + Vector3(0, part[3], 0), false, 40)
		step.material_override = Motifs.material("plaster", STONE, Color("a7b08a"))
		_yard.add_child(step)
	var base := StaticBody3D.new()
	base.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = 4.5
	drum.height = 0.6
	shape.shape = drum
	base.position = PIVOT + Vector3(0, 0.3, 0)
	base.add_child(shape)
	_yard.add_child(base)
	for i in 26:   # a ring of paving, and a walk in from the south
		var a := TAU * i / 20.0
		var at := PIVOT + Vector3(cos(a), 0, sin(a)) * 7.3 if i < 20 else Vector3(sin(i * 2.1) * 0.5, 0, 9.0 + (i - 20) * 1.5)
		var slab := Palette.cyl(rng.randf_range(0.7, 0.95), 1.0, 0.1, STONE.lightened(rng.randf() * 0.12), at + Vector3(0, 0.03, 0))
		slab.rotation.y = rng.randf() * TAU
		slab.scale.z = rng.randf_range(0.7, 1.0)
		_yard.add_child(slab)
	for i in 8:   # the drowsy years left moss on the lowest step
		var a := rng.randf() * TAU
		_yard.add_child(ShopInteriors.furnish((load("res://assets/sites/moss_clump.glb") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.4)), PIVOT + Vector3(cos(a) * 5.35, 0.23, sin(a) * 5.35)), 1, true))
	for x: float in [-9.5, 9.5]:   # standing stones, so the hill reads from far away
		for z: float in [-9.0, 3.0]:
			var tall := 2.6 + rng.randf() * 0.9
			var stone := Palette.box(Vector3(1.0, tall, 0.7), STONE.darkened(0.06), Vector3(x, tall / 2.0 - 0.1, z))
			stone.material_override = Motifs.material("plaster", STONE.darkened(0.06), Color("a7b08a"))
			stone.rotation = Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * 0.6, rng.randf_range(-0.07, 0.07))
			_yard.add_child(stone)
			_ball(0.2, MOON, Vector3(x, tall + 0.25, z), _yard, Vector3.ONE, true)
			_solid(Vector3(1.0, tall, 0.9), Vector3(x, tall / 2.0, z))


func _build_gate() -> void:
	_gate = Node3D.new()
	_gate.position = PIVOT + Vector3(0, MIDDLE, 0)
	add_child(_gate)
	_hoop(7.5, 0.46, STONE, _gate)
	for i in range(1, 8):   # one mark for every eighth of a turn; the topmost is a star
		var a := TAU * i / 8.0
		var mark := Palette.box(Vector3(0.5, 0.9, 1.15), DARK if i % 2 else GOLD, Vector3(sin(a), cos(a), 0) * 7.5)
		mark.rotation.z = -a
		_gate.add_child(mark)
	for k in 5:
		var ray := MeshInstance3D.new()
		var tip := PrismMesh.new()
		tip.size = Vector3(0.62, 1.15, 0.5)
		ray.mesh = tip
		ray.material_override = Palette.toon(Color("ffd873"), 1.0, true)
		var a := TAU * k / 5.0
		ray.rotation.z = -a
		ray.position = Vector3(0, 8.6, 0) + Vector3(sin(a), cos(a), 0) * 0.55
		_gate.add_child(ray)
	_gate.add_child(Palette.cyl(1.5, 2.3, 0.9, STONE.darkened(0.08), Vector3(0, 0.95 - MIDDLE, 0)))
	_crescent()
	for i in 3:
		var ring := Node3D.new()
		_gate.add_child(ring)
		_rings.append(ring)
		var tone: Color = [Color("bcb2dc"), Color("b4c6e6"), Color("dccfe0")][i]
		_hoop(RINGS[i], 0.34, tone, ring)
		_ball(0.66, MOON, Vector3(0, RINGS[i], 0), ring, Vector3.ONE, true)
		_hoop(0.78, 0.07, GOLD, ring).position = Vector3(0, RINGS[i], 0)
		for k in range(1, 8):
			var a := TAU * k / 8.0
			var stud := Palette.box(Vector3(0.24, 0.5, 0.78), tone.darkened(0.28), Vector3(sin(a), cos(a), 0) * RINGS[i])
			stud.rotation.z = -a
			ring.add_child(stud)
		ring.rotation.z = -Chapter.rings[i] * TAU / 8.0
	var film := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 7.2
	film.mesh = sheet
	_film = ShaderMaterial.new()
	_film.shader = Shade.of(FILM)
	film.material_override = _film
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate.add_child(film)
	_glow = OmniLight3D.new()
	_glow.omni_range = 17.0
	_gate.add_child(_glow)


## The Gate's mouth: a gold crescent cradling the rings on the side it pours from.
func _crescent() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 48
	var rows := []
	for i in steps + 1:
		var u := float(i) / steps
		var a := lerpf(-0.80 * PI, 0.80 * PI, u)
		var wide := 1.5 * pow(sin(u * PI), 0.75)
		var out := Vector3(sin(a), -cos(a), 0)
		rows.append([out * 7.55, out * (7.55 + wide * 0.5) + Vector3(0, 0, 0.55 * sin(u * PI)), out * (7.55 + wide)])
	for i in steps:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for k in 2:
			for v: Vector3 in [a[k], b[k + 1], b[k], a[k], a[k + 1], b[k + 1]]:
				st.add_vertex(v)
		for v: Vector3 in [a[0], b[0], b[2], a[0], b[2], a[2]]:
			st.add_vertex(v)
	st.generate_normals()
	var horn := MeshInstance3D.new()
	horn.mesh = st.commit()
	var gold := Palette.toon(GOLD).duplicate() as StandardMaterial3D
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	horn.material_override = gold
	horn.position.z = 0.55
	_gate.add_child(horn)


## A capstan on a pedestal, with a little plaque that shows which rings it drags, in gold.
func _wheel(i: int) -> void:
	var at: Vector3 = WHEELS_AT[i]
	_yard.add_child(Palette.cyl(0.75, 0.9, 0.2, STONE.darkened(0.1), at + Vector3(0, 0.1, 0)))
	_yard.add_child(Palette.cyl(0.34, 0.48, 0.9, STONE, at + Vector3(0, 0.6, 0)))
	var wheel := Node3D.new()
	wheel.position = at + Vector3(0, 1.12, 0)
	_yard.add_child(wheel)
	_wheels.append(wheel)
	_hoop(0.74, 0.07, WOOD, wheel).rotation = Vector3.ZERO
	wheel.add_child(Palette.cyl(0.17, 0.2, 0.2, GOLD, Vector3.ZERO))
	wheel.add_child(Palette.box(Vector3(1.5, 0.07, 0.09), WOOD, Vector3.ZERO))
	wheel.add_child(Palette.box(Vector3(0.09, 0.07, 1.5), WOOD, Vector3.ZERO))
	for k in 4:
		var a := TAU * k / 4.0
		wheel.add_child(Palette.cyl(0.055, 0.07, 0.3, Color("c98b5a"), Vector3(cos(a) * 0.74, 0.16, sin(a) * 0.74)))
	_yard.add_child(Palette.cyl(0.07, 0.09, 1.6, DARK, at + Vector3(0, 0.8, -1.0)))
	var plaque := Node3D.new()
	plaque.position = at + Vector3(0, 2.05, -0.95)
	plaque.rotation.x = -0.12
	_yard.add_child(plaque)
	var disc := Palette.cyl(0.66, 0.66, 0.1, Color("4c4668"), Vector3.ZERO)
	disc.rotation.x = PI / 2.0
	plaque.add_child(disc)
	for k in 3:
		var driven: bool = k in Chapter.WHEELS[i]
		_hoop([0.52, 0.36, 0.2][k], 0.045 if driven else 0.022, Color("ffd873") if driven else Color("8580a4"), plaque, driven).position.z = 0.06
	_solid(Vector3(1.7, 2.7, 1.9), at + Vector3(0, 1.35, -0.3), "wheel:%d" % i)


func _build_lock() -> void:
	var at := PIVOT + Vector3(0, 0.58, 3.3)
	_yard.add_child(Palette.box(Vector3(1.3, 1.5, 0.7), STONE.darkened(0.06), at + Vector3(0, 0.75, 0)))
	_yard.add_child(Palette.box(Vector3(1.5, 0.16, 0.9), GOLD, at + Vector3(0, 1.56, 0)))
	var plate := Palette.cyl(0.42, 0.42, 0.06, GOLD, at + Vector3(0, 0.9, 0.37))
	plate.rotation.x = PI / 2.0
	_yard.add_child(plate)
	var hole := Palette.cyl(0.13, 0.13, 0.07, Color("2a2438"), at + Vector3(0, 0.98, 0.39))
	hole.rotation.x = PI / 2.0
	_yard.add_child(hole)
	_yard.add_child(Palette.box(Vector3(0.12, 0.3, 0.07), Color("2a2438"), at + Vector3(0, 0.8, 0.39)))
	_key = Node3D.new()
	_key.position = at + Vector3(0, 0.96, 0.75)
	_yard.add_child(_key)
	var shank := Palette.cyl(0.045, 0.045, 0.6, Color("ffe08a"), Vector3(0, 0, -0.1), true)
	shank.rotation.x = PI / 2.0
	_key.add_child(shank)
	_hoop(0.2, 0.05, Color("ffe08a"), _key, true).position.z = 0.3
	_solid(Vector3(1.4, 1.6, 0.8), at + Vector3(0, 0.8, 0))
	_lock = _solid(Vector3(2.0, 2.4, 1.2), at + Vector3(0, 1.0, 0.3), "keyhole", 2)


## The river of light: a long tube arching from the rings to the dragon's side.
func _build_river() -> void:
	var a := PIVOT + Vector3(0, MIDDLE, 0)
	var b := Frostpeak.dragon_chest + Vector3(0, 4.0, 0) - position
	var top := (a + b) / 2.0 + Vector3(0, 110.0, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 72
	var around := 12
	for i in steps + 1:
		var u := float(i) / steps
		var at := a.lerp(top, u).lerp(top.lerp(b, u), u)
		var ahead := (top - a).lerp(b - top, u).normalized()
		var side := ahead.cross(Vector3.UP).normalized()
		var up := side.cross(ahead)
		var r := lerpf(2.6, 1.7, u) * (1.0 + 0.15 * sin(u * 40.0))
		for k in around + 1:
			var t := TAU * k / around
			var out := side * cos(t) + up * sin(t)
			st.set_normal(out)
			st.set_uv(Vector2(u, float(k) / around))
			st.add_vertex(at + out * r)
	for i in steps:
		for k in around:
			var c := i * (around + 1) + k
			for v: int in [c, c + around + 1, c + 1, c + 1, c + around + 1, c + around + 2]:
				st.add_index(v)
	_river_mesh = MeshInstance3D.new()
	_river_mesh.mesh = st.commit()
	_river = ShaderMaterial.new()
	_river.shader = Shade.of(RIVER)
	_river_mesh.material_override = _river
	_river_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_river_mesh)
