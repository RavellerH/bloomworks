class_name FieldCharm
extends Node3D
## The charm for laying out a field: hold and drag over the ground, and there's a fence with something growing in it.
## A field that's there already can be sown with something else, or taken away. What there is of them is in Fields.

const LIGHT := Color("ffe2a0")
const ROSE := Color("ff8f8f")

var build: Node3D
var way := 0
var side := -1                 # where the baskets go: -1 for wherever she stands

var _from := Vector2i.MAX
var _known := []               # [rectangle, side, why not]
var _band := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.no_depth_test = true
	_band.mesh = ImmediateMesh.new()
	_band.material_override = _paint
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)


func crop() -> String:
	return Fields.CROPS.keys()[way]


func _where() -> String:
	return "%s live here" % Fields.title(crop()) if Fields.CROPS[crop()].has("pen") else "%s grows here" % Factory.ITEMS[crop()].name


func let_go() -> void:
	_from = Vector2i.MAX


func _cell() -> Vector2i:
	return Factory.world_to_cell(build.aim_point)


func _rect() -> Rect2i:
	return Fields.between(_from if _from != Vector2i.MAX else _cell(), _cell(), Fields.least(crop()))


func _side(r: Rect2i) -> int:
	return side if side >= 0 else Fields.side_to(r, Vector2(build.player.global_position.x, build.player.global_position.z))


func _why_not() -> String:
	var p: Vector3 = build.aim_point
	if absf(p.y - Island.height(p.x, p.z)) > 1.3:
		return "Point it at the ground"
	var r := _rect()
	var s := _side(r)
	if _known.is_empty() or _known[0] != r or _known[1] != s:
		_known = [r, s, Fields.trouble(r, s)]
	if _known[2] != "":
		return _known[2]
	return _short(Fields.cost(r))


func _short(cost: Dictionary) -> String:
	var short := cost.keys().filter(func(item: String) -> bool: return int(Factory.totals.get(item, 0)) < int(cost[item]))
	return "" if short.is_empty() else "It takes %s" % ", ".join(cost.keys().map(func(item: String) -> String: return "%d %s" % [cost[item], Factory.ITEMS[item].name]))


## Whether this key was meant for it.
func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_material"):
		way = (way + 1) % Fields.CROPS.size()
		return true
	if event.is_action_pressed("rotate_build"):
		side = (_side(_rect()) + 1) % 4
		return true
	if event.is_action_pressed("place"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not build.has_aim:
			return true
		if Fields.at(_cell()) >= 0:
			sow(Fields.at(_cell()))
			return true
		_known.clear()
		_from = _cell()
		return true
	if event.is_action_pressed("remove"):
		if _from != Vector2i.MAX:
			let_go()
		elif build.has_aim and Fields.at(_cell()) >= 0:
			take_away(Fields.at(_cell()))
		return true
	if event.is_action_released("place"):
		if _from != Vector2i.MAX and build.has_aim:
			var no := _why_not()
			if no != "":
				build.say(no)
			else:
				lay(_rect(), _side(_rect()))
		let_go()
		return true
	return false


func lay(r: Rect2i, s: int) -> int:
	var id := Fields.new_id()
	Fields.view.grow()
	if not Fields.swap(id, Fields.made(r, s, crop())):
		return -1
	build.edits.note([["field", id, {}, Edits.state_of("field", id)]])
	_known.clear()
	build._cast("place", LIGHT)
	StoryState.set_flag("knack:field")
	build.say("%s now. E at a basket, or put a gatherer on the round stone" % _where())
	return id


## Something else in the same ground. What lay in the baskets goes into her bag.
func sow(id: int) -> void:
	if Fields.all[id].crop == crop():
		build.say("%s already. T chooses something else" % _where())
		return
	var size := Fields.rect(Fields.all[id]).size
	if mini(size.x, size.y) < Fields.least(crop()):
		build.say("It's too small. %s want %s squares each way, with a roof to sleep under" % [Fields.title(crop()), {3: "three", 4: "four", 5: "five"}[Fields.least(crop())]])
		return
	for k in Fields.all[id].picked.size():
		Fields.pick(id, k)
	var f: Dictionary = Edits.state_of("field", id)
	var new: Dictionary = Fields.all[id].duplicate(true)
	new.crop = crop()
	new.erase("names")
	Fields.view.grow()
	Fields.put(id, new)
	build.edits.note([["field", id, f, new]])
	build._cast("place", LIGHT)


func take_away(id: int) -> void:
	for k in Fields.all[id].picked.size():
		Fields.pick(id, k)
	var keys := [["field", id]]
	for cell in Fields.points_of(Fields.all[id]):
		if Factory.machines.has(cell):
			keys.append(["machine", cell])
	build.edits.change(keys, Fields.swap.bind(id, {}))
	_known.clear()
	build._cast("remove", ROSE)


func hint() -> String:
	if not build.has_aim:
		return "Point it at the ground   ·   Q  Put it away"
	var name := Fields.title(crop())
	var pen: bool = Fields.CROPS[crop()].has("pen")
	var here := Fields.at(_cell())
	if _from == Vector2i.MAX and here >= 0:
		var f: Dictionary = Fields.all[here]
		var on := Fields.points_of(f).filter(func(cell: Vector2i) -> bool: return Factory.machines.has(cell)).size()
		return "%s   ·   T  Something else   ·   RMB  Take the field away%s" % [("LMB  Keep %s here instead" % name.to_lower() if pen else "LMB  Grow %s here instead" % name) if f.crop != crop() else name, "" if on == 0 else ", and what gathers from it goes into your bag"]
	var no := _why_not()
	if _from == Vector2i.MAX:
		return no if no != "" else "LMB  Hold and drag: %s   ·   T  Something else   ·   R  Which side the baskets are" % ("a pen with %s" % name.to_lower() if pen else "a field of %s" % name)
	var r := _rect()
	return no if no != "" else "Let go: %d by %d, %d basket%s   ·   R  Which side   ·   RMB  Never mind" % [r.size.x, r.size.y, Fields.points(r, _side(r)).size(), "" if Fields.points(r, _side(r)).size() == 1 else "s"]


func _process(_delta: float) -> void:
	_band.visible = build.tool == build.FIELD and build.has_aim
	if not _band.visible:
		return
	var here := Fields.at(_cell()) if _from == Vector2i.MAX else -1
	var r := Fields.rect(Fields.all[here]) if here >= 0 else _rect()
	var s := int(Fields.all[here].side) if here >= 0 else _side(r)
	_paint.albedo_color = Color(LIGHT if here >= 0 or _why_not() == "" else ROSE, 0.6)
	var mesh: ImmediateMesh = _band.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector2(r.position) * Factory.CELL
	var b := Vector2(r.end) * Factory.CELL
	var ring := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	for i in 4:
		_strip(mesh, ring[i], ring[(i + 1) % 4])
	for cell in Fields.points(r, s):
		var p := (Vector2(cell) + Vector2.ONE * 0.5) * Factory.CELL
		for k in 16:
			_strip(mesh, p + Vector2.from_angle(TAU * k / 16.0) * 0.72, p + Vector2.from_angle(TAU * (k + 1) / 16.0) * 0.72)
	mesh.surface_end()


## A narrow band along the ground.
func _strip(mesh: ImmediateMesh, a: Vector2, b: Vector2) -> void:
	var side_ := (b - a).normalized().orthogonal() * 0.06
	var n := maxi(ceili(a.distance_to(b)), 1)
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var q := a.lerp(b, float(k + 1) / n)
		var c := [p - side_, p + side_, q - side_, p + side_, q + side_, q - side_]
		for one: Vector2 in c:
			mesh.surface_add_vertex(Vector3(one.x, Island.height(one.x, one.y) + 0.08, one.y))
