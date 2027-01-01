extends SceneTree
## Renders an icon for every machine, item, building piece and furnishing from its own model into
## assets/ui/icons/<id>.png, for the hotbar, catalog and recipes. Needs a window (not --headless).
## Run: godot --path . -s res://tools/render_icons.gd   then re-import. Pass ids after -- for a few.

const OUT := "res://assets/ui/icons/"
const SIZE := 160


func _init() -> void:
	await process_frame
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e6dcf5")
	env.environment.ambient_light_energy = 0.62
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 1.05
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 200.0
	view.add_child(cam)
	cam.make_current()
	var only := OS.get_cmdline_user_args()
	var factory: Node = root.get_node("Factory")
	var structures: Node = root.get_node("Structures")
	var decor: Node = root.get_node("Decor")
	var factory_view: Script = load("res://scripts/factory/factory_view.gd")
	var structure_view: Script = load("res://scripts/build/structure_view.gd")
	var decor_view: Script = load("res://scripts/build/decor_view.gd")
	var cargo: Script = load("res://scripts/factory/cargo_mesh.gd")
	var jobs: Array = []
	for id in factory.MACHINES:
		jobs.append([id, func() -> Node3D: return _soaring(factory_view) if id.begins_with("ribbon_arc") else (_near(factory_view._made(factory_view.look(id, true))) if not factory.MACHINES[id].has("brook") else factory_view.build_machine_mesh(id))])
	jobs.append(["copy", _glass])
	jobs.append(["land", _hill])
	jobs.append(["line", _fence])
	jobs.append(["garden", _pond])
	jobs.append(["tower", _round_tower])
	jobs.append(["field", _field])
	jobs.append(["room", _ready_room])
	for kind: String in ["dormer", "skylight"]:
		jobs.append([kind, func() -> Node3D: return structure_view.build_piece("roof_auto", "cottage", "", {"roof_tiles": {Vector2i(0, 0): true, Vector2i(0, 1): true, Vector2i(1, 0): true, Vector2i(1, 1): true, Vector2i(-1, 0): true, Vector2i(-1, 1): true}, "tile": Vector2i(0, 1), "window": kind, "dir": 2, "pitch": 1})])
	jobs.append(["house", func() -> Node3D: return _house(structures, structure_view)])
	for id in structures.PIECES:
		jobs.append([id, func() -> Node3D: return structure_view.build_piece(id, "timber")])
	for id in decor.ITEMS:
		jobs.append(["decor_" + id, func() -> Node3D: return decor_view.build_item(id)])
	for id in factory.ITEMS:
		jobs.append(["item_" + id, func() -> Node3D: return _cargo(cargo, id, factory.ITEMS[id].color) if factory.ITEMS[id].kind != "flower" else load("res://scripts/world/flowers_view.gd").figure(id)])
	for id: String in root.get_node("Gloomlings").everyone():
		jobs.append(["gloom_" + id, func() -> Node3D: return load("res://scripts/world/gloomling_view.gd").figure(id).root])
	for id: String in root.get_node("Fishing").KINDS:
		jobs.append(["fish_" + id, func() -> Node3D: return load("res://scripts/world/fish_kit.gd").fish(id, 0.0)])
	for id: String in load("res://scripts/world/old_things.gd").ALL:
		jobs.append(["old_" + id, func() -> Node3D: return load("res://assets/sites/old_%s.glb" % id).instantiate()])
	for job: Array in jobs:
		if not only.is_empty() and not job[0] in only:
			continue
		var model: Node3D = job[1].call()
		if factory.MACHINES.has(job[0]):   # its front to the camera, where things come out
			model.rotation.y = PI
		if job[0].begins_with("fish_"):      # its side to the camera, and its eye
			model.rotation.y = 0.75
		view.add_child(model)
		await process_frame
		var box := AABB()
		var first := true
		for mi in model.find_children("*", "VisualInstance3D", true, false) + ([model] if model is VisualInstance3D else []):
			if mi is Light3D or mi is GPUParticles3D or not mi.is_visible_in_tree():
				continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var mid := box.get_center()
		var reach := box.size.length() * 0.5
		var from := Vector3(0.75, 0.62, 1.0).normalized()
		cam.look_at_from_position(mid + from * (reach + 20.0), mid)
		var half := 0.0
		for k in 8:
			var c := cam.global_transform.affine_inverse() * box.get_endpoint(k)
			half = maxf(half, maxf(absf(c.x), absf(c.y)))
		cam.size = maxf(half * 2.0 * 1.06, 0.05)
		for f in 3:
			await process_frame
		var img := view.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var used := img.get_used_rect()
		if used.size.x > 4 and used.size.y > 4:
			var side := maxi(used.size.x, used.size.y)
			var crop := Image.create(side, side, false, Image.FORMAT_RGBA8)
			crop.blit_rect(img, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
			crop.resize(112, 112, Image.INTERPOLATE_LANCZOS)
			crop.save_png(OUT + job[0] + ".png")
		else:
			print("EMPTY ", job[0])
		model.queue_free()
		await process_frame
	print("icons: ", jobs.size())
	quit()


func _cargo(cargo: Script, id: String, color: Color) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = cargo.for_item(id, color)
	return mi


## A Soaring Ribbon going up over nothing in particular.
static func _near(node: Node3D) -> Node3D:
	if node.has_node("Fine"):
		node.get_node("Fine").visibility_range_end = 0.0
	return node


func _soaring(factory_view: Script) -> Node3D:
	var all := Node3D.new()
	all.add_child(load("res://scripts/factory/mana_stream.gd").high(load("res://scripts/factory/arc_path.gd").points(Vector3(-2.6, 0, 1.2), Vector2i(1, 0), Vector3(2.8, 0, -1.4), Vector2i(1, 0), 2.2)))
	for at: Vector3 in [Vector3(-2.6, 0, 1.2), Vector3(2.8, 0, -1.4)]:
		var post: Node3D = factory_view.build_machine_mesh("ribbon_arc")
		post.position = at
		post.rotation.y = -PI / 2.0
		all.add_child(post)
	return all


## The Copying Glass: a lens over a little house, and the same house again.
func _round_tower() -> Node3D:
	return load("res://scripts/build/drawn_view.gd").tower({"points": [[0.0, 0.0]], "r": 3.6, "floors": 2, "look": 0, "front": 0.5, "level": 0.0})


## A little pond with stones round it, and flowers.
func _pond() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	all.add_child(palette.cyl(1.55, 1.65, 0.16, Color("8bbf6a"), Vector3(0, -0.08, 0)))
	all.add_child(palette.cyl(0.85, 0.85, 0.05, Color("6fb7cf"), Vector3(0.1, 0.03, 0.2)))
	for i in 11:
		var a := TAU * i / 11.0
		all.add_child(palette.cyl(0.17, 0.21, 0.17, Color("cfc4b4") if i % 2 else Color("b9aea2"), Vector3(0.1 + cos(a) * 0.95, 0.08, 0.2 + sin(a) * 0.95)))
	all.add_child(palette.cyl(0.2, 0.2, 0.03, Color("7fae62"), Vector3(0.3, 0.07, 0.35)))
	for bloom: Array in [[-1.05, -0.75, 0.62, "f3a8c0"], [-0.6, -1.1, 0.75, "b49be0"], [0.05, -1.2, 0.6, "fff0d8"], [0.7, -1.05, 0.7, "ee8f8a"]]:
		all.add_child(palette.cyl(0.03, 0.03, bloom[2], Color("6f9c50"), Vector3(bloom[0], bloom[2] / 2.0, bloom[1])))
		for k in 5:
			var a := TAU * k / 5.0
			all.add_child(palette.cyl(0.11, 0.11, 0.05, Color(bloom[3]), Vector3(bloom[0] + cos(a) * 0.13, bloom[2], bloom[1] + sin(a) * 0.13)))
		all.add_child(palette.cyl(0.08, 0.08, 0.09, Color("ffd76a"), Vector3(bloom[0], bloom[2] + 0.02, bloom[1])))
	return all


## A bit of fence that bends, with stepping stones going past it.
func _field() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	all.add_child(palette.cyl(1.55, 1.65, 0.16, Color("8bbf6a"), Vector3(0, -0.08, 0)))
	var wheat: Node3D = load("res://assets/sites/wheat.glb").instantiate()
	for x in 5:
		for z in 4:
			var one: MeshInstance3D = wheat.get_child(0).duplicate()
			one.material_override = palette.paint_of(one.mesh)
			one.transform = Transform3D(Basis(Vector3.UP, x * 2.1 + z * 1.3).scaled(Vector3.ONE * 0.8), Vector3(-0.85 + x * 0.40, 0, -0.85 + z * 0.36))
			all.add_child(one)
	wheat.free()
	var basket: Node3D = load("res://scripts/town/plaza_life.gd").model("basket", "field")
	basket.transform = Transform3D(Basis().scaled(Vector3.ONE * 1.1), Vector3(0.45, 0.05, 0.85))
	all.add_child(basket)
	return all


## A corner of a room, with a bit of everything in it.
func _ready_room() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	all.add_child(palette.box(Vector3(3.3, 0.12, 2.7), Color("b98552"), Vector3(0, -0.06, 0)))
	all.add_child(palette.box(Vector3(3.3, 2.5, 0.12), Color("f5ead6"), Vector3(0, 1.25, -1.35)))
	all.add_child(palette.box(Vector3(0.12, 2.5, 2.7), Color("f5ead6"), Vector3(-1.65, 1.25, 0)))
	for t: Array in [["rug", 0.1, 0.0, 0.3, 0], ["armchair", -0.95, 0.0, -0.75, 35], ["bookshelf", 0.1, 0.0, -1.08, 0], ["floor_lamp", 1.05, 0.0, -0.95, 0], ["coffee_table", 0.3, 0.0, 0.35, 0], ["books", 0.4, 0.45, 0.35, 15], ["painting", -1.58, 1.5, 0.4, 90]]:
		var one: Node3D = load("res://scripts/build/decor_view.gd").build_item(t[0])
		one.position = Vector3(t[1], t[2], t[3])
		one.rotation.y = deg_to_rad(t[4])
		all.add_child(one)
	return all


func _fence() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	all.add_child(palette.cyl(1.55, 1.65, 0.16, Color("8bbf6a"), Vector3(0, -0.08, 0)))
	var posts: Array[Vector3] = [Vector3(-1.3, 0, 0.35), Vector3(-0.65, 0, -0.45), Vector3(0.25, 0, -0.75), Vector3(1.15, 0, -0.45)]
	for i in posts.size():
		all.add_child(palette.box(Vector3(0.17, 1.0, 0.17), Color("a67c52"), posts[i] + Vector3(0, 0.5, 0)))
		if i == 0:
			continue
		for y: float in [0.4, 0.75]:
			var long := posts[i] - posts[i - 1]
			var rail: MeshInstance3D = palette.box(Vector3(long.length(), 0.12, 0.08), Color("c49a6c"), (posts[i] + posts[i - 1]) * 0.5 + Vector3(0, y, 0))
			rail.rotation.y = atan2(-long.z, long.x)
			all.add_child(rail)
	for at: Vector3 in [Vector3(-0.55, 0.04, 0.95), Vector3(0.1, 0.04, 0.5), Vector3(0.8, 0.04, 0.25)]:
		all.add_child(palette.cyl(0.27, 0.3, 0.09, Color("cfc4b4"), at))
	return all


## A green hill with a ring of light round it.
func _house(structures: Node, view: Script) -> Node3D:
	var all := Node3D.new()
	var plan: Script = load("res://scripts/build/house_plan.gd")
	var pieces: Dictionary = plan.pieces(Rect2i(0, 0, 2, 2), 0, 2, Vector2(4, 20))
	structures.pieces.merge(pieces)
	for key: String in pieces:
		var piece: Node3D = view.build_piece(pieces[key].type, "cottage", key, pieces[key])
		piece.transform = structures.piece_transform(key, pieces[key].dir)
		if pieces[key].type == "roof_auto":
			piece.basis = Basis()
		all.add_child(piece)
	for key: String in pieces:
		structures.pieces.erase(key)
	return all


func _hill() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	for part: Array in [[Vector3(-0.35, 0.0, 0), 0.95, 1.5, "8bbf6a"], [Vector3(0.65, 0.0, 0.3), 0.7, 0.8, "a5d27f"]]:
		var hill := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.is_hemisphere = true
		dome.radius = part[1]
		dome.height = part[2]
		hill.mesh = dome
		hill.material_override = palette.toon(Color(part[3]))
		hill.position = part[0]
		all.add_child(hill)
	all.add_child(palette.cyl(1.45, 1.55, 0.16, Color("b08a68"), Vector3(0, -0.08, 0)))
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 1.42
	ring.mesh.outer_radius = 1.6
	ring.material_override = palette.toon(Color("ffd56b"))
	ring.position.y = 0.12
	all.add_child(ring)
	return all


func _glass() -> Node3D:
	var palette: Script = load("res://scripts/core/palette.gd")
	var all := Node3D.new()
	for x: float in [-0.75, 0.55]:
		var tint := Color("f4d9b0") if x < 0.0 else Color("b8e6ff")
		all.add_child(palette.box(Vector3(0.8, 0.6, 0.7), tint, Vector3(x, 0.3, x * 0.4)))
		var roof: MeshInstance3D = palette.cyl(0.0, 0.68, 0.5, Color("c0654a") if x < 0.0 else Color("7fb6e0"), Vector3(x, 0.85, x * 0.4), false, 4)
		roof.rotation.y = PI / 4.0
		all.add_child(roof)
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 0.62
	ring.mesh.outer_radius = 0.78
	ring.material_override = palette.toon(Color("e8bd62"))
	ring.position = Vector3(-0.2, 1.0, 1.0)
	ring.rotation = Vector3(1.1, 0, 0.2)
	all.add_child(ring)
	var stick: MeshInstance3D = palette.cyl(0.08, 0.10, 0.95, Color("8a5a3c"), Vector3(0.62, 0.55, 1.62))
	stick.rotation = Vector3(0.75, 0, 0.75)
	all.add_child(stick)
	return all
