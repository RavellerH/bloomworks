class_name ShopInteriors
extends Node3D
## The insides of the town's shops. Each is one model (tools/blender/make_interiors.py) that is read
## in the background as you come near, and drawn only while you are close enough to see in.

const PATH := "res://assets/interiors/%s.glb"
const LOAD_RANGE := 48.0
const SEE_RANGE := 30.0
## Render layer the lamps light: rooms and walls. Toon-shaded people would burn out under them, so
## one soft lamp a room is for them.
const LAMPLIT := 2
## The wallpaper, the panelling below it and the floor of each shop (see StructureView.surface).
const ROOMS := {
	"cafe": ["f3e3c8::stripes:e6cfa6", "5f9a92:0.10:planks:4a7f78", "b9794a:0.35:boards:7a4e36"],
	"bakery": ["fde9d2::check:f8d8b8", "e9a58c:0.10:planks:c98468", "e0b48c:0.12:tiles:b98a66"],
	"tailor": ["f9dfe8::flowers:e58fb0", "fbf1f4:0.05:planks:dcb6c6", "c99a6b:0.25:herringbone:8a5f3e"],
	"hats": ["dccdf0::diamond:b8a3e3", "8a6aa8:0.08:planks:6a4a86", "d6a873:0.20:parquet:a87b4c"],
	"apothecary": ["dfe6c9::ogee:b4c692", "5a6a58:0.10:planks:3f4d40", "9aa58c:0.20:tiles:6f7a66"],
	"inn": ["f0cf9c::ogee:dda86a", "8a5a3c:0.15:planks:5a3a2c", "a86b45:0.35:boards:6b4230"],
	"store": ["cfe3e3::dots:7fa8b0", "c98b5a:0.20:planks:8a5a3c", "c49a6c:0.35:boards:7a5a3e"],
	"books": ["d9c9ea::ogee:b49bd6", "6a4a3e:0.12:planks:4a322a", "8a5a42:0.25:herringbone:5a3828"],
	"lab": ["d7e3e6::dashed:7a9aa6", "7a8a9a:0.10:planks:55636f", "a9b0ba:0.20:tiles:75808c"],
	"tower_e": ["e9dcf2::flowers:b79ad0", "6f5a86:0.12:planks:54406a", "a87a56:0.25:herringbone:7a523c"],
	"guild": ["d5cdea::diamond:9a8fc6", "5a4a6a:0.10:planks:3d3049", "c9c2d8:0.20:tiles:8f88a6"],
}
## Each shop's counter: metres to the side, back from the middle, and how long it is.
const DESKS := {"cafe": Vector3(1.35, 1.25, 3.7), "bakery": Vector3(2.42, 1.15, 1.75), "tailor": Vector3(1.55, 1.05, 2.6), "hats": Vector3(1.75, 1.15, 2.9), "apothecary": Vector3(1.5, 1.15, 3.4),
	"inn": Vector3(2.4, 0.45, 2.6), "store": Vector3(1.65, 1.2, 3.1), "books": Vector3(1.55, 1.15, 2.5), "lab": Vector3(1.6, 1.1, 3.1), "guild": Vector3(1.65, 3.4, 2.9), "tower_e": Vector3(1.95, -2.95, 1.9)}

static var _glow: StandardMaterial3D
static var _glass: StandardMaterial3D

var _rooms := {}     # shop -> its node, once built
var _asked := {}     # shop -> true while its model is being read
var _timer := 0.0


func _process(delta: float) -> void:
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _timer > 0.0 or cam == null:
		return
	_timer = 0.2
	for shop: String in ROOMS:
		var far := cam.global_position.distance_to(Town.center(shop) + Vector3(0, 1.5, 0))
		if _rooms.has(shop):
			_rooms[shop].visible = far < SEE_RANGE
		elif _asked.has(shop):
			if ResourceLoader.load_threaded_get_status(PATH % shop) == ResourceLoader.THREAD_LOAD_LOADED:
				_open(shop)
				return
		elif far < LOAD_RANGE:
			_asked[shop] = true
			ResourceLoader.load_threaded_request(PATH % shop)


func _open(shop: String) -> void:
	var out: Vector3 = Town.door(shop)[1]
	var at := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Town.center(shop))
	var room := furnish((ResourceLoader.load_threaded_get(PATH % shop) as PackedScene).instantiate(), at, LAMPLIT)
	room.name = shop
	for lamp: Node in room.find_children("*", "OmniLight3D", true, false):
		lamp.set_meta("house", shop)
		lamp.add_to_group("house_lamp")
	var size: Vector2i = Town.BUILDINGS[shop].size
	var deep: float = (size.y if out.z != 0 else size.x) * Town.TILE
	var ground := MeshInstance3D.new()     # its own floor, a hair over the street's paving
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(7.8, deep - 0.2)
	ground.material_override = StructureView.surface(ROOMS[shop][2], shop, Color.WHITE, 3)
	ground.position.y = 0.036
	ground.layers = LAMPLIT
	room.add_child(ground)
	var soft := OmniLight3D.new()
	soft.position = Vector3(0, 2.2, 0)
	soft.omni_range = deep
	soft.light_energy = 0.18
	soft.light_color = Color("ffe2c0")
	soft.light_cull_mask = 1
	room.add_child(soft)
	add_child(room)
	_rooms[shop] = room
	var desk: Vector3 = DESKS[shop]     # what the crosshair finds; the counter itself is what stops her
	var touch := StaticBody3D.new()
	touch.collision_layer = 2
	touch.collision_mask = 0
	if shop == "tower_e":
		touch.set_meta("story", "desk")
	else:
		touch.set_meta("shop", shop)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(desk.z + 0.1, 1.06, 1.14 if shop == "tailor" else 0.8)   # hers is a cutting table
	touch.add_child(shape)
	add_child(touch)
	touch.global_transform = Transform3D(at.basis, Town._in_shop(shop, desk.x, desk.y) + Vector3(0, 0.53, 0))


## Makes a place of a model from tools/blender/make_interiors.py or make_festivals.py: its three
## materials, its solid things and seats, and its lamps, which light only `layer`.
## A lit lantern that hangs from `at`.
static func lantern(at: Vector3, big := 1.0) -> Node3D:
	return furnish((load("res://assets/sites/caravan_lantern.glb") as PackedScene).instantiate(), Transform3D(Basis.from_scale(Vector3.ONE * big), at), 1)


static func furnish(model: Node3D, at: Transform3D, layer: int, shadows := false) -> Node3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.albedo_color = Color(1.15, 1.15, 1.15)
		_glass = _glow.duplicate()
		_glass.albedo_color = Color(1, 1, 1, 0.22)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var room := Node3D.new()
	room.transform = at
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	room.add_child(body)
	for node: Node3D in model.get_children():
		if node is MeshInstance3D:
			node.material_override = {"Paint": Palette.paint_of(node.mesh), "Glow": _glow, "Glass": _glass}[String(node.name)]
			node.layers = layer
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and node.name == "Paint" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif node.name.begins_with("Solid"):
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = node.scale.abs()
			shape.transform = Transform3D(node.basis.orthonormalized(), node.position)
			var tag := String(node.name).split("_")   # Solid, number, then for a seat how high and how far forward
			if tag.size() < 4:
				body.add_child(shape)
				continue
			var chair := StaticBody3D.new()
			chair.add_child(shape)
			room.add_child(chair)
			var foot := Vector3(node.position.x, 0.03, node.position.z)
			chair.set_meta("seat", [foot, node.basis.orthonormalized().get_euler().y, Vector3(0, float(tag[2]) / 100.0, float(tag[3]) / 100.0)])
		elif node.name.begins_with("Light"):
			var tag := String(node.name).split("_")   # Light, colour, reach, energy, flicker
			var lamp := OmniLight3D.new()
			lamp.position = node.position
			lamp.light_color = Color(tag[1])
			lamp.omni_range = float(tag[2]) / 10.0
			lamp.light_energy = float(tag[3]) / 10.0
			lamp.light_cull_mask = layer
			lamp.set_meta("energy", lamp.light_energy)
			lamp.set_meta("flicker", tag[4] == "1")
			lamp.add_to_group("decor_light")
			room.add_child(lamp)
	room.add_child(model)
	return room


## Where a chair stands in the world, wherever its room has been put: [foot, yaw, hips].
static func seat(chair: Node3D) -> Array:
	var own: Array = chair.get_meta("seat")
	var room := chair.global_transform
	return [room * (own[0] as Vector3), room.basis.orthonormalized().get_euler().y + float(own[1]), own[2]]
