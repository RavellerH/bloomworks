class_name Workings
extends Node3D
## Machines at work, for all to see: a ring of runes at the foot of each that lights up as the batch comes
## along, a halo that climbs it meanwhile, what goes in hopping off the ribbon, and what was made showing itself
## in a flash above. Rose-coloured runes mean that it's stuck. It only looks at the factory and changes nothing.

const WITHIN := 46.0
const MOST := 150              # the nearest ones
const AFLOAT := 48             # things hopping in and out at once
const LOOKS := 0.25            # how often it's asked which are near, and how they are
const REACH := 1.36
const HOP := 0.42
const SHOWN := 0.80

const DIAL := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
varying flat vec4 is;      // how far along, how plain to see, flash, 1 for the halo
varying flat vec4 tint;
" + Arcane.MARKS + "
void vertex() {
	is = INSTANCE_CUSTOM;
	tint = COLOR;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.x, -p.y) + 3.14159265;
	float lit = step(a / 6.28318, is.x);
	float line;
	float under = 0.0;
	float seen;
	if (is.w > 0.5) {
		line = ring(r, 0.90, 0.014) + smoothstep(0.72, 0.90, r) * (1.0 - smoothstep(0.90, 1.0, r)) * 0.25;
		line = max(line, runes(p, r, mod(a + TIME * 0.9, 6.28318), 20.0, 0.76, 0.10) * 0.8);
		seen = line;
	} else {
		line = teeth(r, mod(a + TIME * 0.25 * step(0.001, is.x), 6.28318), 24.0, 0.925, 0.05) * 0.8;
		float marks = runes(p, r, a, 24.0, 0.79, 0.105);
		line = max(line, marks * mix(0.28, 1.0, lit));
		line = max(line, ring(r, 0.765, 0.007) * mix(0.3, 1.0, lit));
		line += exp(-abs(a / 6.28318 - is.x) * 60.0) * smoothstep(0.74, 0.8, r) * (1.0 - smoothstep(0.88, 0.94, r)) * 0.8 * step(0.001, is.x);
		under = smoothstep(0.60, 0.80, r) * (1.0 - smoothstep(0.93, 1.0, r)) * 0.55;
		seen = max(line, under);
	}
	line = clamp(line + is.z * (1.0 - smoothstep(0.75, 1.0, r)) * 0.5, 0.0, 1.0);
	ALBEDO = mix(vec3(0.055, 0.018, 0.19), mix(tint.rgb, vec3(1.0, 0.92, 0.75), is.z * 0.5), line);
	ALPHA = clamp(max(seen, line), 0.0, 1.0) * is.y;
}
"

## The same ring by itself, for something that isn't a machine: turning slowly, with half its letters lit.
static func still(tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(DIAL.replace("is = INSTANCE_CUSTOM;", "is = vec4(0.5 + 0.5 * sin(TIME * 0.35), 1.0, 0.0, 0.0);").replace("tint = COLOR;", "tint = vec4(%f, %f, %f, 1.0);" % [tint.r, tint.g, tint.b]))
	return mat


var view: FactoryView
var hopping := {}              # item id -> [Transform3D, ...], for FactoryView to draw with what is on the ribbons
var _dials := MultiMesh.new()
var _near: Array[Vector2i] = []
var _of := {}                  # cell -> what is remembered of it
var _hops: Array[Dictionary] = []
var _look := 0.0


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(DIAL)
	flat.material = mat
	_dials.transform_format = MultiMesh.TRANSFORM_3D
	_dials.use_colors = true
	_dials.use_custom_data = true
	_dials.mesh = flat
	_dials.instance_count = MOST * 2
	_dials.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _dials
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 2000, 8000))
	add_child(mi)


## Everything for this frame, seen from `eye`.
func work(delta: float, t: float, eye: Vector3) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOKS
		_look_round(eye)
	var n := 0
	for cell in _near:
		if not Factory.machines.has(cell) or not view._machine_nodes.has(cell):
			continue
		var one: Dictionary = _of[cell]
		var m: Dictionary = Factory.machines[cell]
		_notice(cell, one, m)
		var goal := 0.0 if one.state == "" else 0.22 if one.state == "rest" else 0.85
		one.seen = move_toward(one.seen, goal, delta * 2.5)
		one.flash = maxf(one.flash - delta * 2.6, 0.0)
		_breathe(cell, one, t)
		if one.seen < 0.01:
			continue
		var node: Node3D = view._machine_nodes[cell]
		if not node.visible:       # still being put together
			continue
		var far := 1.0 - smoothstep(WITHIN * 0.6, WITHIN, node.position.distance_to(eye))
		var along: float = clampf(float(m.timer) / one.long, 0.0, 1.0) if one.state == "work" else 1.0 if one.state == "stuck" else 0.0
		var tint := Arcane.ROSE if one.state == "stuck" else Arcane.GOLD
		var middle := node.transform * (one.middle as Vector3)
		var wide: float = REACH * one.round * (1.0 + 0.10 * one.flash)
		_dials.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(wide, 1, wide)), middle + Vector3(0, 0.06, 0)))
		_dials.set_instance_color(n, tint)
		_dials.set_instance_custom_data(n, Color(along, one.seen * far, one.flash, 0.0))
		n += 1
		if one.state == "work" and far > 0.4:
			var up := smoothstep(0.0, 1.0, along)
			_dials.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(1.18 * one.round, 1, 1.18 * one.round)), middle + Vector3(0, 0.15 + one.tall * up, 0)))
			_dials.set_instance_color(n, tint)
			_dials.set_instance_custom_data(n, Color(1.0, one.seen * far * 0.75 * smoothstep(0.0, 0.1, along) * (1.0 - smoothstep(0.92, 1.0, along)), 0.0, 1.0))
			n += 1
	_dials.visible_instance_count = n
	_hop(delta)


func _look_round(eye: Vector3) -> void:
	var found := []
	for cell: Vector2i in view._labels:
		if not view._machine_nodes.has(cell) or not Factory.machines.has(cell):
			continue
		var def: Dictionary = Factory.MACHINES[Factory.machines[cell].type]
		if not def.has("gathers") and def.get("role", "") != "processor":
			continue
		var off: float = view._machine_nodes[cell].position.distance_squared_to(eye)
		if off < WITHIN * WITHIN:
			found.append([off, cell])
	if found.size() > MOST:
		found.sort()
		found.resize(MOST)
	var was := _of
	_of = {}
	_near.clear()
	for f: Array in found:
		var cell: Vector2i = f[1]
		var m: Dictionary = Factory.machines[cell]
		var def: Dictionary = Factory.MACHINES[m.type]
		var large: bool = m.get("wide", false)
		var stretch := FactoryView.spread(m.type, large)
		var one: Dictionary = was.get(cell, {"seen": 0.0, "flash": 0.0, "timer": m.timer, "held": _held(m), "had": m.in_items.duplicate(), "body": view._machine_nodes[cell].get_node_or_null("Joined"), "tall": FactoryView.badge_height(m.type, large) - 0.35 if def.has("label_y") else 1.25, "middle": FactoryView.middle(m.type, large), "round": (stretch.x + stretch.y) / Factory.CELL * 0.5, "making": "", "batch": m.recipe})
		was.erase(cell)
		var state := FactoryView.badge_of(cell)
		one.close = f[0] < 24.0 * 24.0
		one.state = "" if state.is_empty() else "work" if state[2] == FactoryView.WORKING else "stuck" if state[2] == FactoryView.BLOCKED else "rest"
		_of[cell] = one
		_near.append(cell)
	for cell: Vector2i in was:
		if is_instance_valid(was[cell].body):
			was[cell].body.scale = Vector3.ONE


static func _held(m: Dictionary) -> int:
	var all := 0
	for id: String in m.in_items:
		all += int(m.in_items[id])
	return all


## What has happened to it since the last frame: something went in, or a batch was finished.
func _notice(cell: Vector2i, one: Dictionary, m: Dictionary) -> void:
	var def: Dictionary = Factory.MACHINES[m.type]
	var front := view._machine_nodes[cell].position as Vector3
	var at := view._machine_nodes[cell].transform * (one.middle as Vector3) as Vector3
	if def.has("gathers"):
		one.long = float(def.interval)
	elif Factory.RECIPES.has(m.recipe):
		one.long = float(Factory.RECIPES[m.recipe].time)
	else:
		one.long = maxf(one.get("long", 1.0), 0.1)
	var began: bool = Factory.RECIPES.has(m.recipe) and (one.batch == "" or float(m.timer) < float(one.timer))
	one.batch = m.recipe
	if float(m.timer) < float(one.timer) - 0.05 and float(one.timer) > one.long * 0.6:
		one.flash = 1.0
		if one.close and one.making != "":
			_send(one.making, at + Vector3(0, one.tall * 0.7, 0), front + Vector3(Factory.DIRS[m.dir].x, 0.28, Factory.DIRS[m.dir].y) * Factory.CELL, SHOWN, true)
	one.timer = m.timer
	one.making = m.output if m.output != "" else Factory.RECIPES[m.recipe].out.keys()[0] if Factory.RECIPES.has(m.recipe) else Factory.source_at(cell) if def.has("gathers") and one.making == "" else one.making
	if def.has("gathers"):
		return
	var held := _held(m)
	if held == int(one.held) and not began:
		return
	if one.close:
		var side := Vector3.INF
		for from in Factory.feeders(cell):
			var belt: Dictionary = Factory.machines[from]
			if Factory.MACHINES[belt.type].has("speed"):
				side = Factory.cell_to_world(from) + Vector3(Factory.DIRS[belt.dir].x, 0, Factory.DIRS[belt.dir].y) * Factory.CELL * 0.5 + Vector3(0, front.y, 0)
				if belt.item in m.in_items or belt.item == "":
					break
		if side != Vector3.INF:
			# what the batch took as it began went in as well
			var took: Dictionary = Factory.RECIPES[m.recipe]["in"] if began else {}
			for id: String in m.in_items.merged(took):
				if int(m.in_items.get(id, 0)) + int(took.get(id, 0)) > int(one.had.get(id, 0)):
					_send(id, side + Vector3(0, 0.52, 0), at + Vector3(0, one.tall * 0.62, 0), HOP, false)
	one.held = held
	one.had = m.in_items.duplicate()


func _send(id: String, from: Vector3, to: Vector3, long: float, made: bool) -> void:
	if _hops.size() < AFLOAT and Factory.ITEMS.has(id):
		_hops.append({"id": id, "from": from, "to": to, "long": long, "made": made, "t": 0.0})


func _hop(delta: float) -> void:
	hopping.clear()
	for i in range(_hops.size() - 1, -1, -1):
		var h: Dictionary = _hops[i]
		h.t += delta
		var k: float = h.t / h.long
		if k >= 1.0:
			_hops.remove_at(i)
			continue
		var size: float
		var at: Vector3
		if h.made:      # up out of it with a turn, to be looked at, and over to where it's bound
			at = h.from.lerp(h.to, k * k) + Vector3(0, 0.95 * sin(PI * k), 0)
			size = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.85, 1.0, k)) * 1.3
		else:
			at = h.from.lerp(h.to, k) + Vector3(0, 0.75 * sin(PI * k), 0)
			size = 1.0 - smoothstep(0.6, 1.0, k)
		if not hopping.has(h.id):
			hopping[h.id] = []
		hopping[h.id].append(Transform3D(Basis(Vector3.UP, h.t * 5.0).scaled(Vector3.ONE * maxf(size, 0.01)), at))


## In and out, while there's work in it; and a start when it's done.
func _breathe(cell: Vector2i, one: Dictionary, t: float) -> void:
	if not is_instance_valid(one.body):
		return
	var much: float = 0.0 if one.state != "work" or not one.close else 0.013 * sin(t * 5.2 + cell.x * 1.7 + cell.y)
	much += 0.055 * one.flash * sin(one.flash * PI)
	if much != one.get("much", 0.0):
		one.much = much
		one.body.scale = Vector3(1.0 - much * 0.6, 1.0 + much, 1.0 - much * 0.6)
