class_name BrookView
extends Node3D
## Draws the pipes: glass with brass rings, open to whatever each one is joined to, and what runs in
## them. Pipes with the same openings share one mesh.

const RUN := 0.46          # how high over its cell's floor a pipe runs
const GLASS := 0.21
const CORE := 0.15
const BRASS := Color("d3936f")      # rose gold, pearl and glaze, like the machines
const PEARL := Color("ece4ea")
const GLAZE := Color("8f83cc")
const SPARK := Color("ffe08a")
const LIQUID := """shader_type spatial;
render_mode cull_back;
instance uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float bands = sin((at.x + at.z) * 5.0 - TIME * 4.0 + sin(at.y * 9.0) * 0.8);
	vec2 cell = floor(vec2(at.x + at.z - TIME * 0.7, at.y * 1.7 + (at.x - at.z)) * 6.0);
	vec2 in_cell = fract(vec2(at.x + at.z - TIME * 0.7, at.y * 1.7 + (at.x - at.z)) * 6.0) - 0.5;
	float bubble = step(0.72, fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5)) * smoothstep(0.32, 0.22, length(in_cell));
	vec3 c = pow(tint.rgb, vec3(1.35)) * (0.78 + 0.10 * bands);
	ALBEDO = mix(c, vec3(1.0), bubble * 0.55);
	EMISSION = ALBEDO * 0.10;
	ROUGHNESS = 0.25;
}"""

static var _meshes: Dictionary = {}     # what it opens to -> [solid mesh, liquid mesh]
static var _glass: StandardMaterial3D
static var _liquid: ShaderMaterial

var _pipes: Dictionary = {}    # cell -> its node
var _stale := false


func _ready() -> void:
	for sig: Signal in [Factory.machine_added, Factory.machine_removed, Factory.gate_turned]:
		sig.connect(func(_c: Vector2i): _stale = true)


func _process(_delta: float) -> void:
	if _stale:
		_stale = false
		_lay()
	for cell: Vector2i in _pipes:
		var core: MeshInstance3D = _pipes[cell].get_child(1)
		var brook := Factory.brook_at(cell)
		var wet := int(brook.get("amount", 0)) > 0
		core.visible = wet
		if wet:
			core.set_instance_shader_parameter("tint", Factory.ITEMS[brook.liquid].color)


func _lay() -> void:
	for cell: Vector2i in _pipes.keys():
		if not Factory.machines.get(cell, {}).has("fill"):
			_pipes[cell].queue_free()
			_pipes.erase(cell)
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		if not m.has("fill"):
			continue
		var arms := []
		for d in 4:
			arms.append(_arm(cell, d))
		var look := [m.type, m.dir if m.type != "brook_pipe" else 0, arms, m.get("shut", false)]
		if _pipes.has(cell):
			if _pipes[cell].get_meta("look") == look:
				continue
			_pipes[cell].free()
		var node := build(m.type, m.dir, arms, m.get("shut", false))
		node.set_meta("look", look)
		node.position = Factory.cell_to_world(cell) + Vector3(0, m.h, 0)
		add_child(node)
		_pipes[cell] = node


## What a pipe has on one side: null for a wall, else how much higher the other end is.
func _arm(cell: Vector2i, d: int) -> Variant:
	if not Factory.opens(cell, d):
		return null
	var other := Factory.beside(cell, d)
	if not Factory.machines.has(other):
		return null
	if Factory.machines[other].has("fill"):
		return snappedf(Factory.height_of(other) - Factory.height_of(cell), 0.05) if other in Factory.pipes_by(cell) else null
	return 0.0 if Factory._drinks(cell, other) or Factory.beside(other, Factory.machines[other].dir) == cell else null


## A pipe on its own, for the catalog and the ghost.
static func sample(type: String) -> Node3D:
	return build(type, 0, [null if type == "brook_burrow" else 0.0, null, 0.0, null], false)


static func build(type: String, dir: int, arms: Array, shut: bool) -> Node3D:
	var key := [type, dir if type != "brook_pipe" else 0, arms, shut]
	if not _meshes.has(key):
		_meshes[key] = _draw(type, dir, arms, shut)
	var root := Node3D.new()
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _meshes[key][i]
		if i == 1:
			mi.material_override = _liquid
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
		root.add_child(mi)
	return root


static func _draw(type: String, dir: int, arms: Array, shut: bool) -> Array:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.80, 0.94, 1.0, 0.22)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.08
		_glass.rim_enabled = true
		_glass.rim = 0.7
		_liquid = ShaderMaterial.new()
		_liquid.shader = Shade.of(LIQUID)
	var solid := []
	var glass := []
	var core := []
	var mid := Vector3(0, RUN, 0)
	_ball(glass, mid, GLASS * 1.12)
	_ball(core, mid, CORE)
	var any := false
	for d in 4:
		if arms[d] == null:
			continue
		any = true
		var out := Vector3(Factory.DIRS[d].x, 0, Factory.DIRS[d].y)
		var edge := mid + out
		_tube(glass, mid + out * 0.1, edge, GLASS)
		_tube(core, mid, edge, CORE)
		_ring(solid, mid + out * 0.96, out, GLASS + 0.045)
		_ring(solid, mid + out * 0.86, out, GLASS + 0.030, PEARL)
		_ring(solid, mid + out * 0.42, out, GLASS + 0.015, GLAZE)
		if arms[d] < -0.02:   # the higher end drops down to the lower
			var drop := edge - out * 0.06
			_ball(glass, drop, GLASS * 1.05)
			_tube(glass, drop, drop + Vector3(0, arms[d], 0), GLASS)
			_tube(core, drop, drop + Vector3(0, arms[d], 0), CORE)
			_ball(glass, drop + Vector3(0, arms[d], 0), GLASS * 1.05)
			_ring(solid, drop + Vector3(0, arms[d] * 0.5, 0), Vector3.UP, GLASS + 0.035)
	for side: float in [-1.0, 1.0] if type != "brook_burrow" else []:   # two little feet
		var foot: Vector3 = Vector3(0.13 * side, 0, 0) if arms[1] == null and arms[3] == null else Vector3(0, 0, 0.13 * side)
		_tube(solid, foot * 1.6, foot + Vector3(0, RUN - GLASS * 0.8, 0), 0.042, PEARL)
		_tube(solid, foot * 1.6 + Vector3(0, 0.0, 0), foot * 1.6 + Vector3(0, 0.04, 0), 0.095, BRASS)
	if type == "brook_burrow":
		var out := Vector3(Factory.DIRS[dir].x, 0, Factory.DIRS[dir].y)
		for i in 10:   # a flower round the hole
			var a := i * TAU / 10.0
			var way := Vector3(cos(a), 0, sin(a))
			_petal(solid, out * 0.42 + way * 0.41 + Vector3(0, 0.09, 0), way, PEARL if i % 2 else GLAZE)
		_ring(solid, out * 0.42 + Vector3(0, 0.10, 0), Vector3.UP, 0.34)
		_tube(solid, out * 0.42 + Vector3(0, 0.02, 0), out * 0.42 + Vector3(0, 0.05, 0), 0.33, Color("2f2f66"))
		_tube(glass, mid, mid + out * 0.42, GLASS)
		_tube(core, mid, mid + out * 0.42, CORE)
		_ball(glass, mid + out * 0.42, GLASS * 1.1)
		_tube(glass, mid + out * 0.42, out * 0.42, GLASS)
		_tube(core, mid + out * 0.42, out * 0.42, CORE)
		_ring(solid, out * 0.42 + Vector3(0, 0.16, 0), Vector3.UP, GLASS + 0.05)
	elif type == "brook_gate":
		_tube(solid, mid + Vector3(0, GLASS - 0.02, 0), mid + Vector3(0, GLASS + 0.10, 0), 0.12, PEARL)
		_ring(solid, mid + Vector3(0, GLASS + 0.10, 0), Vector3.UP, 0.12)
		_tube(solid, mid, mid + Vector3(0, 0.42, 0), 0.05, PEARL)
		var top := mid + Vector3(0, 0.44, 0)
		var lean := Vector3.UP if not shut else Vector3(0.75, 0.65, 0).normalized()
		_ring(solid, top, lean, 0.24, Color("e0607a") if shut else Color("7fd9b8"))
		for i in 4:
			var a := i * TAU / 4.0
			var side := Basis(Quaternion(Vector3.UP, lean)) * Vector3(cos(a), 0, sin(a))
			_tube(solid, top, top + side * 0.23, 0.022, BRASS)
		_ball(solid, top, 0.075, SPARK if not shut else GLAZE)
		_ring(solid, mid + Vector3(0, 0.0, 0), Vector3.UP, GLASS + 0.06)
	if not any and type == "brook_pipe":
		_ring(solid, mid, Vector3.UP, GLASS + 0.05)
	var body := ArrayMesh.new()
	Palette.add_plain_surface(body, solid)
	var st := SurfaceTool.new()
	for part: Array in glass:
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part[0])
		st.append_from(one, 0, Transform3D())
	st.set_material(_glass)
	st.commit(body)
	var inner := SurfaceTool.new()
	for part: Array in core:
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part[0])
		inner.append_from(one, 0, Transform3D())
	return [body, inner.commit()]


static func _add(into: Array, mesh: PrimitiveMesh, at: Transform3D, color: Color) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = at * v[i]
		n[i] = (at.basis * n[i]).normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	into.append([out, color])


static func _facing(way: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)


static func _tube(into: Array, a: Vector3, b: Vector3, r: float, color := BRASS) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 14
	mesh.rings = 0
	_add(into, mesh, Transform3D(_facing(b - a), (a + b) / 2.0), color)


static func _ball(into: Array, at: Vector3, r: float, color := BRASS) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	_add(into, mesh, Transform3D(Basis(), at), color)


static func _petal(into: Array, at: Vector3, way: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 5
	var up := (Vector3.UP - way * 0.35).normalized()
	_add(into, mesh, Transform3D(Basis(up.cross(way).normalized() * 0.27, up * 0.11, way * 0.36), at), color)


static func _ring(into: Array, at: Vector3, way: Vector3, r: float, color := BRASS) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = r - 0.035
	mesh.outer_radius = r + 0.02
	mesh.rings = 18
	mesh.ring_segments = 6
	_add(into, mesh, Transform3D(_facing(way), at), color)
