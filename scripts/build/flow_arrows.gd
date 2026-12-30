class_name FlowArrows
extends Node3D
## Which way things go, shown while she builds by little witch's hats that point (tools/make_arrow.py):
## gold where a machine hands things on, small and lilac where it takes them in, pink for leftovers.
## Those on what stands round about come up when she takes a tool or turns it, and fade again; the
## ones right by the cursor stay, faintly. With empty hands, the machine she looks at shows its own.
## One that is waiting for something shows as well where that can still come in, with a picture of it.

const NEAR := 7            # cells round the cursor
const OUT := Color("ffb52e")
const IN := Color("a78bff")
const SPARE := Color("ff6fbd")  # leftovers, out of the left side, or beside the way out of a large machine
const EDGE := Color("4a2e78")
const HIGH := 1.15
const STAYS := 2.5        # seconds the ones round about are there before they fade
const FADES := 2.0
const WAITS := 3           # cells: with a ribbon in hand, the waiting machines this near show their doors
const REST := 0.2          # seconds before it looks again when nothing seems to have changed

const PAINT := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled%s;
// It keeps its way but turns its flat side to the eye, and like a road sign it tips up when it
// points away from her and down when it points at her.
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 way = -normalize(MODEL_MATRIX[2].xyz);
	vec3 eye = CAMERA_POSITION_WORLD - at;
	vec3 level = normalize(vec3(eye.x, 0.0, eye.z) + vec3(0.0001, 0.0, 0.0));
	vec3 along = normalize(way - vec3(0.0, dot(way, level) * 1.1, 0.0));
	vec3 side = normalize(cross(along, eye));
	vec3 face = cross(side, along);
	vec3 to = at + size * (side * VERTEX.x + along * (0.09 * sin(TIME * 4.0) - VERTEX.z) + face * VERTEX.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(to, 1.0)).xyz;
}
uniform sampler2D hat : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 edge : source_color;
uniform float faint = 0.8;
void fragment() {
	vec4 t = texture(hat, UV);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 cloth = mix(mix(tint, vec3(1.0), 0.45), tint, smoothstep(0.0, 0.40, UV.y));
	vec3 bow = mix(vec3(1.0, 0.33, 0.62), vec3(1.0, 0.88, 0.66), COLOR.a);
	cloth = mix(mix(cloth, bow, t.b), vec3(1.0), t.g * 0.7);
	float twinkle = UV.y > 0.6 ? 0.65 + 0.35 * sin(TIME * 5.0 - UV.y * 22.0) : 1.0;   // the stars behind it
	ALBEDO = mix(edge.rgb, cloth, t.r);
	ALPHA = t.a * twinkle * faint * smoothstep(1.2, 3.0, length(VERTEX));   // none in her face
}
"""

var build: Node3D
var _there: MultiMesh      # on what stands round about
var _by: MultiMesh         # on what stands right by the cursor
var _here: MultiMesh       # on what is in her hand: seen through things
var _seen := []
var _wait := 0.0
var _shown := 0.0          # how long the ones round about have been there
var _for := []             # what they came up for
var _signs: Array[Sprite3D] = []
var _fading: ShaderMaterial


func _ready() -> void:
	_there = _layer("", 0.8)
	_fading = get_child(0).material_override
	_by = _layer("", 0.5)
	_here = _layer(", depth_test_disabled", 0.85)


func _layer(extra: String, faint: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _arrow()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(PAINT % extra)
	mat.set_shader_parameter("edge", EDGE)
	mat.set_shader_parameter("faint", faint)
	mat.set_shader_parameter("hat", load("res://assets/ui/flow_hat.png"))
	mat.render_priority = 5
	mi.material_override = mat
	mi.extra_cull_margin = 2.0
	add_child(mi)
	return mm


## A card for the hat, pointing north.
static func _arrow() -> QuadMesh:
	var card := QuadMesh.new()
	card.size = Vector2(0.80, 1.10)
	card.orientation = PlaneMesh.FACE_Y
	return card


## The sides a machine hands things on from.
static func outs(type: String, dir: int) -> Array:
	var def: Dictionary = Factory.MACHINES.get(type, {})
	if type == "ribbon_splitter" or def.has("sorts"):
		return [dir, (dir + 3) % 4, (dir + 1) % 4]
	if def.has("speed") or def.has("span") or def.has("gathers") or def.has("capacity") or def.get("role", "") == "processor":
		return [dir]
	return []


## The sides worth leading a ribbon to.
static func ins(type: String, dir: int) -> Array:
	var def: Dictionary = Factory.MACHINES.get(type, {})
	if spares(type):
		return [(dir + 2) % 4, (dir + 1) % 4]
	if type == "ribbon_merger" or def.has("capacity") or def.get("role", "") == "processor":
		return [(dir + 2) % 4, (dir + 3) % 4, (dir + 1) % 4]
	if def.has("speed") or def.has("span"):
		return [(dir + 2) % 4]
	return []


## Whether a machine can have something left over, which leaves by its left side.
static func spares(type: String) -> bool:
	return Factory.MACHINES.get(type, {}).get("role", "") == "processor" and Factory.recipes_for(type).any(func(rid: String) -> bool: return Factory.RECIPES[rid].has("byproduct") or Factory.RECIPES[rid].out.size() > 1)


## Every way in and out of a machine: [the square of it that has the way, the side, "out", "in" or "spare"].
static func ways(type: String, cell: Vector2i, dir: int, wide: bool) -> Array:
	var square := Factory.flat(cell)
	var all := []
	if Factory.machines.has(cell) and Factory.pile(cell)[0] != cell:      # the lowest of a pile does it for the others
		return all
	for d: int in outs(type, dir):
		all.append([square, d, "out"])
	if wide:
		for door in Factory.doors_of(type, cell, dir):
			all.append([door + Factory.DIRS[dir], (dir + 2) % 4, "in"])
	else:
		for d: int in ins(type, dir):
			all.append([square, d, "in"])
	if spares(type):
		var def: Dictionary = Factory.MACHINES[type]
		all.append([square + Factory.DIRS[(dir + 1) % 4] * (int(def.get("spare", 1)) - int(def.get("front", 0))), dir, "spare"] if wide else [square, (dir + 3) % 4, "spare"])
	return all


## The ways something can still be led in by.
static func open_ways(cell: Vector2i) -> Array:
	var m: Dictionary = Factory.machines[cell]
	if not m.get("wide", false):
		return open_sides(cell).map(func(d: int) -> Array: return [Factory.flat(cell), d, "in"])
	var fed := Factory.feeders(cell).map(func(from: Vector2i) -> Vector2i: return Factory.flat(from))
	return ways(m.type, cell, m.dir, true).filter(func(w: Array) -> bool: return w[2] == "in" and not w[0] + Factory.DIRS[w[1]] in fed)


## The sides something can still be led in at.
static func open_sides(cell: Vector2i) -> Array:
	var m: Dictionary = Factory.machines[cell]
	return ins(m.type, int(m.dir)).filter(func(d: int) -> bool:
		var by := Factory.feeder(cell, d)
		return not Factory.machines.has(by) or (Factory.beside(by, Factory.machines[by].dir) != cell and Factory.MACHINES[Factory.machines[by].type].has("speed")))


static func ribbons_into(cell: Vector2i) -> int:
	return range(4).filter(func(d: int) -> bool:
		var by := Factory.feeder(cell, d)
		return Factory.machines.has(by) and Factory.beside(by, Factory.machines[by].dir) == cell and Factory.MACHINES[Factory.machines[by].type].has("speed")).size()


## Where a waiting machine can still be given what it lacks: an arrow in, and what is wanted over it.
func _doors(cell: Vector2i, into: Array, signs: Array) -> void:
	if not Factory.machines.has(cell):
		return
	var m: Dictionary = Factory.machines[cell]
	if Factory.MACHINES[m.type].get("role", "") != "processor" or m.recipe != "" or m.output != "" or (m.selected_recipe == "" and m.in_items.is_empty()):
		return
	var lacks := Factory.still_needs(cell).keys()
	if lacks.is_empty():
		return
	var open := open_ways(cell)
	for i in open.size():
		var at := Factory.cell_to_world(open[i][0]) + Vector3(0, Factory.height_of(cell), 0)
		var side := Factory.DIRS[open[i][1]]
		_point(at, open[i][1], false, into)
		signs.append([at + Vector3(side.x, 0, side.y) * Factory.CELL * 0.72 + Vector3(0, HIGH + 0.75, 0), lacks[i % lacks.size()]])


func _put_signs(signs: Array) -> void:
	while _signs.size() < signs.size():
		var one := Sprite3D.new()
		one.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		one.pixel_size = 0.0028
		one.no_depth_test = true
		one.render_priority = 6
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		_signs.append(one)
	for i in _signs.size():
		_signs[i].visible = i < signs.size()
		if _signs[i].visible:
			_signs[i].global_position = signs[i][0]
			_signs[i].texture = UiKit.item_icon(signs[i][1])


func _process(delta: float) -> void:
	var why := [build.tool, build.dir, build.menu_open] if build.tool != "" else ["", build.aimed_cell, build.has_aim]
	if why != _for:
		_for = why
		_shown = 0.0
	_shown += delta
	_fading.set_shader_parameter("faint", 0.8 * (1.0 - smoothstep(STAYS, STAYS + FADES, _shown)))
	_wait -= delta
	var now := [build.tool, build.spot() if build.large() else build.aimed_cell, build.dir, build.has_aim, build.menu_open, build._lay.size(), Factory.machines.size()]
	if now == _seen and _wait > 0.0:
		return
	_seen = now
	_wait = REST
	var there := []
	var by := []
	var gone := _shown > STAYS + FADES
	var here := []
	var signs := []
	var holding: bool = Factory.MACHINES.has(build.tool)
	if build.has_aim and not build.menu_open and (holding or build.tool == ""):
		var at: Vector2i = build.aimed_cell
		if holding:
			var reach := 1 if gone else NEAR
			for x in range(at.x - reach, at.x + reach + 1):
				for y in range(at.y - reach, at.y + reach + 1):
					_mark(Vector2i(x, y), by if maxi(absi(x - at.x), absi(y - at.y)) <= 1 else there)
			if build._lay.size() > 1:
				for r: Array in build._lay:
					_point(Factory.cell_to_world(r[0]) + Vector3(0, r[2], 0), int(r[1]), true, here)
			elif build._ghost and not Factory.machines.has(at):
				for w: Array in ways(build.tool, Factory.world_to_cell(build._ghost.position), build.dir, build.large()):
					var from := Factory.cell_to_world(w[0]) + Vector3(0, build._ghost.position.y, 0)
					if w[2] == "spare":
						_point(from, w[1], true, here, 1.2, SPARE)
					else:
						_point(from, w[1], w[2] == "out", here)
			if Factory.MACHINES[build.tool].has("speed") or Factory.MACHINES[build.tool].has("span"):
				for x in range(at.x - WAITS, at.x + WAITS + 1):
					for y in range(at.y - WAITS, at.y + WAITS + 1):
						_doors(Vector2i(x, y), here, signs)
		elif build.aimed_object.begins_with("cell|"):
			if not gone:
				_mark(at, there)
			_doors(at, here, signs)
	_fill(_there, there)
	_fill(_by, by)
	_fill(_here, here)
	_put_signs(signs)


func _mark(cell: Vector2i, into: Array) -> void:
	if not Factory.machines.has(cell):
		return
	var m: Dictionary = Factory.machines[cell]
	if m.get("out_filter", "") == Factory.FILTER_NONE:   # a chest that keeps what it has
		return
	for w: Array in ways(m.type, cell, m.dir, m.get("wide", false)):
		var from := Factory.cell_to_world(w[0]) + Vector3(0, Factory.height_of(cell), 0)
		if w[2] == "out":
			_point(from, w[1], true, into, 0.72 if m.type in RibbonPath.BANDS else 1.3)
		elif w[2] == "spare":
			_point(from, w[1], true, into, 1.1, SPARE)


func _point(at: Vector3, d: int, out: bool, into: Array, big := 1.65, colour := OUT) -> void:
	var way := Vector3(Factory.DIRS[d].x, 0, Factory.DIRS[d].y)
	var yaw := FactoryView.dir_to_yaw(d if out else (d + 2) % 4)
	var size := big if out else 1.1
	into.append([Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at + way * Factory.CELL * (0.5 if out else 0.72) + Vector3(0, HIGH, 0)), colour if colour != OUT and out else Color(OUT, 0.0) if out else IN])


func _fill(mm: MultiMesh, all: Array) -> void:
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, all[i][0])
		mm.set_instance_color(i, all[i][1])
