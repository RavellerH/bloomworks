class_name DecorView
extends Node3D
## Draws Decor items from assets/furniture/<type>.glb (tools/blender/make_furniture.py), with the
## blocky code-built version as a fallback. Each gets one box collider (its size) tagged with its id so the build ray
## can aim at it, stack on it, pick it up or paint it.

const MODELS := "res://assets/furniture/%s.glb"
const WOOD := Color("b98552")
const DARK_WOOD := Color("8a5a3c")
const CREAM := Color("fff4e0")
const PINK := Color("f4b6cf")
const LILAC := Color("b8a3e3")
const LEAF := Color("7fae63")
const GOLD := Color("e8c060")
const NAVY := Color("3d3350")
const CLAY := Color("c46a4f")

## Only this many decor lights shine at once: the ones nearest the camera.
const LIGHT_BUDGET := 16

static var _made := {}   # [type, paint] -> its joined meshes

var _nodes := {}
var _growing := {}   # planted things not yet in flower
var _light_timer := 0.0


func _ready() -> void:
	Decor.item_added.connect(_on_added)
	Decor.item_removed.connect(_on_removed)
	Decor.item_changed.connect(_on_changed)
	Decor.charmed.connect(_hop)


## The meshes of a piece of furniture in a paint: node name -> [mesh, where it stands]. All its boards
## are one mesh; only what grows is apart.
static func _skins(type: String, paint := "") -> Dictionary:
	var key := [type, paint]
	if not _made.has(key):
		var whole: Node3D = load(MODELS % type).instantiate()
		if paint != "":
			FactoryView._tint(whole, Color(paint))
		var parts := {}
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			var top: Node = mi
			while top.get_parent() != whole:
				top = top.get_parent()
			parts.get_or_add(top if top.name.begins_with("Grow") else whole, []).append(mi)
		var out := {}
		for onto: Node3D in parts:
			out["Whole" if onto == whole else String(onto.name)] = [FactoryView._join(parts[onto], onto, true), Transform3D() if onto == whole else onto.transform]
		whole.free()
		_made[key] = out
	return _made[key]


static func model(type: String) -> Node3D:
	var root := Node3D.new()
	var skins := _skins(type)
	for name: String in skins:
		var mi := MeshInstance3D.new()
		mi.name = name
		mi.mesh = skins[name][0]
		mi.transform = skins[name][1]
		mi.set_meta("skin", true)
		root.add_child(mi)
	return root


## `id` < 0 builds a ghost: no collider.
static func build_item(type: String, id := -1, scaled := 1.0) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = Decor.ITEMS[type].size * Decor.stretch(type, scaled)
	if ResourceLoader.exists(MODELS % type):
		root.add_child(model(type))
	elif type == "fish_pond":
		root.add_child(FishPond.build(id))
	elif type == "aquarium":
		root.add_child(Aquarium.build(id))
	elif type == "moira_bench":
		root.add_child(Workbench.build())
	elif Keepsakes.SETS.has(type):
		root.add_child(Keepsakes.build(type))
	else:
		match type:
			"table":
				root.add_child(Palette.plain_box(Vector3(1.5, 0.08, 0.9), WOOD, Vector3(0, 0.74, 0)))
				root.add_child(Palette.plain_box(Vector3(1.38, 0.08, 0.78), DARK_WOOD, Vector3(0, 0.66, 0)))
				for c in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
					root.add_child(Palette.plain_box(Vector3(0.09, 0.7, 0.09), DARK_WOOD, Vector3(c.x * 0.64, 0.35, c.y * 0.36)))
			"chair":
				root.add_child(Palette.plain_box(Vector3(0.48, 0.06, 0.48), WOOD, Vector3(0, 0.45, 0)))
				root.add_child(Palette.plain_box(Vector3(0.42, 0.06, 0.42), PINK, Vector3(0, 0.5, 0.01)))
				for c in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
					root.add_child(Palette.plain_box(Vector3(0.06, 0.45, 0.06), DARK_WOOD, Vector3(c.x * 0.2, 0.225, c.y * 0.2)))
				root.add_child(Palette.plain_box(Vector3(0.48, 0.5, 0.06), WOOD, Vector3(0, 0.73, -0.21)))
				root.add_child(Palette.plain_box(Vector3(0.3, 0.06, 0.07), DARK_WOOD, Vector3(0, 0.9, -0.21)))
			"stool":
				root.add_child(Palette.plain_cyl(0.21, 0.21, 0.07, WOOD, Vector3(0, 0.465, 0)))
				root.add_child(Palette.plain_cyl(0.17, 0.17, 0.03, LILAC, Vector3(0, 0.51, 0)))
				for i in 3:
					var a := i * TAU / 3.0
					root.add_child(Palette.plain_box(Vector3(0.05, 0.44, 0.05), DARK_WOOD, Vector3(cos(a) * 0.13, 0.22, sin(a) * 0.13)))
			"counter":
				root.add_child(Palette.plain_box(Vector3(1.0, 0.84, 0.6), CREAM, Vector3(0, 0.42, 0)))
				root.add_child(Palette.plain_box(Vector3(1.04, 0.06, 0.64), WOOD, Vector3(0, 0.87, 0)))
				root.add_child(Palette.plain_box(Vector3(0.98, 0.08, 0.58), DARK_WOOD, Vector3(0, 0.04, 0)))
				for x in [-0.25, 0.25]:
					root.add_child(Palette.plain_box(Vector3(0.44, 0.3, 0.02), CREAM.darkened(0.06), Vector3(x, 0.62, 0.305)))
					root.add_child(Palette.plain_box(Vector3(0.44, 0.38, 0.02), CREAM.darkened(0.06), Vector3(x, 0.27, 0.305)))
					root.add_child(Palette.plain_box(Vector3(0.12, 0.03, 0.03), GOLD, Vector3(x, 0.66, 0.32)))
			"bookshelf":
				for x in [-0.48, 0.48]:
					root.add_child(Palette.plain_box(Vector3(0.04, 1.9, 0.4), WOOD, Vector3(x, 0.95, 0)))
				root.add_child(Palette.plain_box(Vector3(1.0, 1.9, 0.03), DARK_WOOD, Vector3(0, 0.95, -0.185)))
				var spines := [PINK, LILAC, Color("9ccfee"), Color("8fb98a"), GOLD, Color("d9708f"), CREAM]
				for shelf in 5:
					var y := 0.04 + shelf * 0.46
					root.add_child(Palette.plain_box(Vector3(0.96, 0.04, 0.38), WOOD, Vector3(0, y, 0)))
					if shelf < 4:
						var x := -0.42
						var n := 0
						while x < 0.38:
							var w := 0.05 + 0.03 * ((shelf * 7 + n * 3) % 3)
							var h := 0.26 + 0.04 * ((shelf + n * 5) % 4)
							root.add_child(Palette.plain_box(Vector3(w, h, 0.26), spines[(shelf * 3 + n) % spines.size()], Vector3(x + w / 2, y + 0.02 + h / 2, 0.02)))
							x += w + 0.01
							n += 1
			"bed":
				root.add_child(Palette.plain_box(Vector3(1.1, 0.3, 2.1), WOOD, Vector3(0, 0.15, 0)))
				root.add_child(Palette.plain_box(Vector3(1.0, 0.18, 2.0), CREAM, Vector3(0, 0.39, 0)))
				root.add_child(Palette.plain_box(Vector3(1.04, 0.07, 1.3), LILAC, Vector3(0, 0.5, 0.36)))
				root.add_child(Palette.plain_box(Vector3(1.04, 0.1, 0.16), LILAC.darkened(0.1), Vector3(0, 0.5, -0.26)))
				root.add_child(Palette.plain_box(Vector3(0.7, 0.13, 0.32), Color.WHITE, Vector3(0, 0.54, -0.76)))
				root.add_child(Palette.plain_box(Vector3(1.14, 0.95, 0.08), DARK_WOOD, Vector3(0, 0.475, -1.03)))
				root.add_child(Palette.plain_box(Vector3(0.9, 0.08, 0.1), PINK, Vector3(0, 0.88, -1.03)))
			"rug":
				root.add_child(Palette.plain_cyl(1.0, 1.0, 0.02, PINK, Vector3(0, 0.01, 0)))
				root.add_child(Palette.plain_cyl(0.78, 0.78, 0.024, CREAM, Vector3(0, 0.012, 0)))
				root.add_child(Palette.plain_cyl(0.5, 0.5, 0.028, LILAC, Vector3(0, 0.014, 0)))
			"plant":
				root.add_child(Palette.plain_cyl(0.15, 0.11, 0.26, CLAY, Vector3(0, 0.13, 0)))
				root.add_child(Palette.plain_cyl(0.13, 0.13, 0.02, DARK_WOOD, Vector3(0, 0.25, 0)))
				for i in 5:
					var a := i * TAU / 5.0
					root.add_child(_ball(0.1, LEAF.lightened(0.05 * (i % 3)), Vector3(cos(a) * 0.07, 0.38 + 0.05 * (i % 2), sin(a) * 0.07)))
				root.add_child(_ball(0.1, LEAF, Vector3(0, 0.5, 0)))
			"books":
				var colors := [LILAC, PINK, Color("9ccfee")]
				for i in 3:
					var book := Palette.plain_box(Vector3(0.28 - i * 0.03, 0.06, 0.2 - i * 0.02), colors[i], Vector3(0, 0.03 + i * 0.065, 0))
					book.rotation.y = 0.2 * (i - 1)
					root.add_child(book)
			"bread":
				root.add_child(Palette.plain_cyl(0.2, 0.15, 0.1, DARK_WOOD.lightened(0.15), Vector3(0, 0.05, 0)))
				for i in 3:
					var loaf := _ball(0.09, Color("e3a85e"), Vector3(-0.08 + i * 0.08, 0.12, 0.02 * (i % 2)))
					loaf.scale = Vector3(1.3, 0.8, 0.9)
					root.add_child(loaf)
			"candle":
				root.add_child(Palette.plain_cyl(0.06, 0.07, 0.03, GOLD, Vector3(0, 0.015, 0)))
				root.add_child(Palette.plain_cyl(0.035, 0.035, 0.2, CREAM, Vector3(0, 0.13, 0)))
				root.add_child(_ball(0.025, Color("ffc977"), Vector3(0, 0.26, 0), true))
			"shelf":
				root.add_child(Palette.plain_box(Vector3(1.0, 0.05, 0.28), WOOD, Vector3(0, 0, 0.14)))
				for x in [-0.36, 0.36]:
					root.add_child(Palette.plain_box(Vector3(0.04, 0.2, 0.2), DARK_WOOD, Vector3(x, -0.12, 0.1)))
			"painting":
				root.add_child(Palette.plain_box(Vector3(0.8, 0.6, 0.04), GOLD.darkened(0.15), Vector3(0, 0, 0.02)))
				root.add_child(Palette.plain_box(Vector3(0.68, 0.26, 0.02), Color("bfe6ff"), Vector3(0, 0.1, 0.045)))
				root.add_child(Palette.plain_box(Vector3(0.68, 0.22, 0.02), LEAF, Vector3(0, -0.13, 0.045)))
				var sun := Palette.plain_cyl(0.07, 0.07, 0.01, PINK, Vector3(0.18, 0.12, 0.057))
				sun.rotation.x = PI / 2
				root.add_child(sun)
			"clock":
				var face := Palette.plain_cyl(0.23, 0.23, 0.05, NAVY, Vector3(0, 0, 0.025))
				face.rotation.x = PI / 2
				root.add_child(face)
				var moon := Palette.plain_cyl(0.13, 0.13, 0.02, GOLD, Vector3(-0.03, 0.02, 0.055))
				moon.rotation.x = PI / 2
				root.add_child(moon)
				var bite := Palette.plain_cyl(0.11, 0.11, 0.022, NAVY, Vector3(0.03, 0.05, 0.058))
				bite.rotation.x = PI / 2
				root.add_child(bite)
				var hand := Palette.plain_box(Vector3(0.02, 0.15, 0.01), CREAM, Vector3(0, 0.06, 0.072))
				root.add_child(hand)
				var hand2 := Palette.plain_box(Vector3(0.1, 0.02, 0.01), CREAM, Vector3(0.04, 0, 0.074))
				root.add_child(hand2)
			"pendant":
				root.add_child(Palette.plain_box(Vector3(0.02, 0.45, 0.02), NAVY, Vector3(0, -0.225, 0)))
				root.add_child(Palette.plain_cyl(0.06, 0.21, 0.22, CREAM, Vector3(0, -0.56, 0)))
				root.add_child(_ball(0.07, Color("ffe7b8"), Vector3(0, -0.67, 0), true))
			"hanging_plant":
				for i in 3:
					var a := i * TAU / 3.0
					var cord := Palette.plain_box(Vector3(0.015, 0.5, 0.015), CREAM, Vector3(cos(a) * 0.07, -0.25, sin(a) * 0.07))
					root.add_child(cord)
				root.add_child(Palette.plain_cyl(0.16, 0.11, 0.18, CLAY, Vector3(0, -0.58, 0)))
				for i in 6:
					var a := i * TAU / 6.0
					root.add_child(_ball(0.08, LEAF.lightened(0.04 * (i % 3)), Vector3(cos(a) * 0.12, -0.48, sin(a) * 0.12)))
					if i % 2 == 0:
						root.add_child(Palette.plain_box(Vector3(0.03, 0.3, 0.03), LEAF.darkened(0.1), Vector3(cos(a) * 0.17, -0.65, sin(a) * 0.17)))
	if Decor.ITEMS[type].has("light"):
		var l: Array = Decor.ITEMS[type].light
		var light := _light(l[0], l[1], l[2], l[3])
		light.set_meta("energy", l[3])
		light.set_meta("flicker", Decor.ITEMS[type].get("flicker", false))
		light.add_to_group("decor_light")
		root.add_child(light)
	if scaled != 1.0:
		var looks := root      # the collider stays outside: a stretched one is unreliable
		looks.scale = Decor.stretch(type, scaled)
		root = Node3D.new()
		root.add_child(looks)
	if id >= 0:
		var body := StaticBody3D.new()
		body.set_meta("decor_id", id)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		match Decor.ITEMS[type].mount:
			"floor":
				cs.position = Vector3(0, size.y / 2, 0)
			"wall":
				cs.position = Vector3(0, 0, size.z / 2)
			"ceiling":
				cs.position = Vector3(0, -size.y / 2, 0)
		body.add_child(cs)
		root.add_child(body)
	return root


static func _ball(radius: float, color: Color, at: Vector3, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = Palette.toon(color, 1.0, glow)
	mi.mesh = sm
	mi.position = at
	return mi


static func _light(at: Vector3, color: Color, reach: float, energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.omni_range = reach
	light.light_energy = energy
	return light


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var lights := get_tree().get_nodes_in_group("decor_light")
	for light: OmniLight3D in lights:
		if light.get_meta("flicker") and light.visible:
			var seed := light.get_instance_id() % 97
			light.light_energy = light.get_meta("energy") * (0.85 + 0.1 * sin(t * 9.0 + seed) + 0.05 * sin(t * 23.0 + seed * 2.0))
	_light_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _light_timer > 0.0 or cam == null:
		return
	_light_timer = 0.3
	for id: int in _growing.keys():
		_grow(id)
	var eye := cam.global_position
	var hour: float = Town.hour()
	if (hour > 7.0 and hour < 17.5) or (Festival.is_open() and Festival.kind() == "stars"):   # that night the street lamps are out
		for light: Node3D in lights.filter(func(l: Node3D) -> bool: return l.has_meta("street")):
			light.visible = false
		lights = lights.filter(func(l: Node3D) -> bool: return not l.has_meta("street"))
	lights.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	for i in lights.size():
		lights[i].visible = i < LIGHT_BUDGET and not lights[i].has_meta("out")


func _on_added(id: int) -> void:
	var it: Dictionary = Decor.items[id]
	var node := build_item(it.type, id, it.get("size", 1.0))
	node.position = it.pos
	node.rotation.y = it.yaw
	add_child(node)
	_nodes[id] = node
	_on_changed(id)
	if Decor.ITEMS[it.type].has("grows"):
		_grow(id)


func _grow(id: int) -> void:
	var up := Decor.grown(id)
	for plant: Node3D in _nodes[id].find_children("Grow*", "Node3D", true, false):
		plant.scale = Vector3.ONE * lerpf(0.12, 1.0, up)
	if up < 1.0:
		_growing[id] = true
	else:
		_growing.erase(id)


func _on_removed(id: int) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)
		_growing.erase(id)


func _on_changed(id: int) -> void:
	var made: Variant = {"fish_pond": FishPond, "aquarium": Aquarium, "moira_bench": Workbench}.get(Decor.items[id].type)
	if made:
		var rim: MeshInstance3D = _nodes[id].find_child("Rim", true, false)
		var paint: String = Decor.items[id].paint.get_slice(":", 0)
		rim.mesh = Palette.only_mesh(made.rim(paint))
		return
	var skins := _skins(Decor.items[id].type, Decor.items[id].paint.get_slice(":", 0))
	for mi: MeshInstance3D in _nodes[id].find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("skin"):
			mi.mesh = skins[String(mi.name)][0]
			for i in mi.mesh.get_surface_count():   # what was put out
				mi.set_surface_override_material(i, null)
	_put_out(_nodes[id], Decor.items[id].get("out", false))


## A lamp or a fire that has been put out: no light, and what glowed goes dull.
static func _put_out(node: Node3D, out: bool) -> void:
	for light: OmniLight3D in node.find_children("*", "OmniLight3D", true, false):
		if out:
			light.set_meta("out", true)
		else:
			light.remove_meta("out")
		light.visible = not out
	if not out:
		return
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var lit := part.get_active_material(i) as BaseMaterial3D
			if lit and (lit.emission_enabled or lit.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED) and lit.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var dull := lit.duplicate() as BaseMaterial3D
				dull.emission_enabled = false
				dull.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				dull.albedo_color = lit.albedo_color.darkened(0.5)
				part.set_surface_override_material(i, dull)


## A skip and a shake, and a few glints.
func _hop(id: int) -> void:
	if not _nodes.has(id):
		return
	var node: Node3D = _nodes[id]
	var home: Vector3 = Decor.items[id].pos
	var floor_bound: bool = Decor.ITEMS[Decor.items[id].type].mount == "floor"
	var wait := randf() * 0.35 + 0.3
	var tw := node.create_tween()
	tw.tween_interval(wait)
	tw.tween_property(node, "scale", Vector3(1.07, 0.90, 1.07), 0.09)
	tw.tween_property(node, "scale", Vector3(0.95, 1.10, 0.95), 0.12)
	if floor_bound:
		tw.parallel().tween_property(node, "position", home + Vector3(0, 0.16, 0), 0.12)
		tw.tween_property(node, "position", home, 0.12)
	tw.tween_property(node, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
