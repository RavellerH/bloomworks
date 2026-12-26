class_name SchoolRooms
extends Node3D
## Inside the School of Practical Magic: the long gallery behind the great doors, the common room, the
## dormitory she slept in as a girl, the potions classroom and the kitchen. It stands by itself high over the
## court, so that its windows have the sky and the floor of cloud in them, and is only there while she is.
## Furniture from tools/blender/school_sites.py; who lives here is in SchoolFolk.

const MODELS := "res://assets/sites/%s.glb"
const HIGH := 3.6
const LIT := ShopInteriors.LAMPLIT
## room: [middle, half its size, wallpaper, panelling, floor]
const ROOMS := {
	"hall": [Vector3(0, 0, 0), Vector2(4, 6), "f1e7da::diamond:e3d3c6", "6a4f8e:0.08:planks:4a3568", "cbb49a:0.20:herringbone:8a6a54"],
	"common": [Vector3(-8, 0, -1), Vector2(4, 4), "ddd0f2::ogee:bda9e4", "7a5a4a:0.12:planks:523a30", "b98055:0.30:boards:73492f"],
	"dorm": [Vector3(-16, 0, -1), Vector2(4, 4), "f6e6ee::flowers:d9a6c6", "8f70b0:0.06:planks:6a4f8e", "c79a70:0.30:boards:80573c"],
	"class": [Vector3(8, 0, -1), Vector2(4, 5), "dbe8e2::diamond:a9c9bf", "4f6a66:0.10:planks:37504d", "b7a9b4:0.20:tiles:81737f"],
	"kitchen": [Vector3(0, 0, -10), Vector2(4, 4), "fbeedb::check:f0d2ae", "b8794f:0.10:planks:865233", "c2b3b8:0.16:tiles:8f7f88"],
}
## Walls: from, to, and what is cut into them: [how far along, "window" / "door" / "shut" / "great"].
const WALLS := [
	[Vector2(-4, 6), Vector2(4, 6), [[1.35, "window"], [4.0, "great"], [6.65, "window"]], "hall", ""],
	[Vector2(-4, -6), Vector2(4, -6), [[4.0, "door"]], "hall", "kitchen"],
	[Vector2(-4, -6), Vector2(-4, 6), [[5.0, "door"]], "hall", "common"],
	[Vector2(4, -6), Vector2(4, 6), [[5.0, "door"]], "hall", "class"],
	[Vector2(-12, -5), Vector2(-4, -5), [], "common", ""],
	[Vector2(-12, 3), Vector2(-4, 3), [[2.2, "window"], [5.8, "window"]], "common", ""],
	[Vector2(-12, -5), Vector2(-12, 3), [[4.0, "door"]], "dorm", "common"],
	[Vector2(-20, -5), Vector2(-12, -5), [], "dorm", ""],
	[Vector2(-20, 3), Vector2(-12, 3), [[2.0, "window"], [5.2, "window"]], "dorm", ""],
	[Vector2(-20, -5), Vector2(-20, 3), [[5.9, "window"]], "dorm", ""],
	[Vector2(4, -6), Vector2(12, -6), [], "class", ""],
	[Vector2(4, 4), Vector2(12, 4), [], "class", ""],
	[Vector2(12, -6), Vector2(12, 4), [[2.2, "window"], [5.0, "window"], [7.4, "window"]], "class", ""],
	[Vector2(-4, -14), Vector2(4, -14), [[2.0, "window"], [6.0, "window"]], "kitchen", ""],
	[Vector2(-4, -14), Vector2(-4, -6), [], "kitchen", ""],
	[Vector2(4, -14), Vector2(4, -6), [[5.6, "window"]], "kitchen", ""],
]
## What is cut out: how wide, from how high, to how high.
const HOLES := {"window": [1.70, 0.72, 3.32], "door": [1.90, 0.0, 2.90], "shut": [1.90, 0.0, 2.90], "great": [3.10, 0.0, 3.55]}
const PANEL := 0.95          # the panelling below the wallpaper
const THICK := 0.2
const BED := Vector3(-18.85, 0, -3.9)

var folk: SchoolFolk
var lesson: SchoolLesson
var _board: Node3D


func _ready() -> void:
	for id: String in ROOMS:
		var r: Array = ROOMS[id]
		if ResourceLoader.exists(MODELS % ("school_" + id)):
			add_child(ShopInteriors.furnish((load(MODELS % ("school_" + id)) as PackedScene).instantiate(), Transform3D(Basis(), r[0]), LIT))
		_slab(Vector3(r[1].x * 2.0, 0.3, r[1].y * 2.0), r[0] + Vector3(0, -0.15, 0), StructureView.surface(r[4], id, Color.WHITE, 3))
		_slab(Vector3(r[1].x * 2.0 + THICK, 0.2, r[1].y * 2.0 + THICK), r[0] + Vector3(0, HIGH + 0.1, 0), Palette.toon(Color("f6efe6")), true)
		var soft := OmniLight3D.new()   # for people: the lamps would burn them out
		soft.position = r[0] + Vector3(0, 2.3, 0)
		soft.omni_range = maxf(r[1].x, r[1].y) * 1.8
		soft.light_energy = 0.30
		soft.light_color = Color("ffe6cc")
		soft.light_cull_mask = 1
		add_child(soft)
	for w: Array in WALLS:
		_side(w[0], w[1], w[2], w[3], w[4])
	touch("out", Vector3(2.7, 2.6, 0.7), Vector3(0, 1.3, 5.9))
	touch("names", Vector3(0.3, 1.1, 1.3), Vector3(-19.85, 1.62, -1.55))
	touch("panel", Vector3(0.3, 0.7, 0.8), Vector3(-19.85, 0.40, -3.35))
	touch("bed", Vector3(1.3, 0.8, 2.1), BED + Vector3(0, 0.4, 0))
	touch("slate", Vector3(3.6, 1.5, 0.3), Vector3(8, 1.85, -5.85))
	_small_desk(Vector3(4.52, 0, 2.3))
	touch("pins", Vector3(0.3, 1.3, 1.9), Vector3(3.85, 1.7, 1.7))
	lesson = SchoolLesson.new()
	add_child(lesson)
	for i in SchoolLesson.JARS.size():
		touch("ing:" + SchoolLesson.JARS[i], Vector3(0.26, 0.56, 0.95), SchoolLesson.DESK + Vector3(-0.42 + 0.28 * i, 0.14, 0.10))
	touch("brew", Vector3(1.0, 1.0, 1.0), SchoolLesson.POT + Vector3(0, 0.5, 0))
	folk = SchoolFolk.new()
	add_child(folk)


## By the wall of the big classroom: one desk, for a subject with one pupil. The ring on the lid still turns.
func _small_desk(at: Vector3) -> void:
	var desk := Node3D.new()
	desk.position = at
	desk.rotation.y = PI / 2.0
	add_child(desk)
	var wood := Color("8a5a48")
	var dark := Color("6a4238")
	var brass := Color("d9a94e")
	desk.add_child(Palette.box(Vector3(0.84, 0.05, 0.56), wood, Vector3(0, 0.70, 0)))
	desk.add_child(Palette.box(Vector3(0.76, 0.12, 0.48), dark, Vector3(0, 0.615, 0)))
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.21, 0.21]:
			desk.add_child(Palette.cyl(0.022, 0.032, 0.56, dark, Vector3(x, 0.28, z)))
	desk.add_child(Palette.cyl(0.17, 0.17, 0.05, Color("b9a0d8"), Vector3(0, 0.45, 0.58)))
	desk.add_child(Palette.cyl(0.03, 0.05, 0.43, dark, Vector3(0, 0.215, 0.58)))
	desk.add_child(Palette.cyl(0.19, 0.20, 0.025, brass, Vector3(-0.10, 0.737, 0.02)))
	desk.add_child(Palette.cyl(0.155, 0.155, 0.012, Color("2c1e50"), Vector3(-0.10, 0.755, 0.02)))
	for book: Array in [[Vector3(0.28, 0.745, -0.05), "7a5a9a", 0.12], [Vector3(0.275, 0.785, -0.045), "5a8a84", -0.10]]:
		var one := Palette.box(Vector3(0.19, 0.038, 0.26), Color(book[1]), book[0])
		one.rotation.y = book[2]
		desk.add_child(one)
	var ring := MeshInstance3D.new()
	ring.mesh = PlaneMesh.new()
	ring.mesh.size = Vector2(0.31, 0.31)
	ring.material_override = Workings.still(Arcane.GOLD)
	ring.position = Vector3(-0.10, 0.763, 0.02)
	desk.add_child(ring)
	touch("desk", Vector3(1.0, 0.9, 0.9), at + Vector3(0, 0.45, 0), PI / 2.0)


## Something she can look at or use (see Cloudmere.use): it doesn't stand in her way.
func touch(tag: String, size: Vector3, at: Vector3, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("cloud", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	body.rotation.y = yaw
	add_child(body)
	return body


func _slab(size: Vector3, at: Vector3, paint: Material, plain := false) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = size
	box.material_override = paint
	box.layers = LIT if not plain else 1 | LIT
	box.position = at
	add_child(box)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	add_child(body)


## A wall with its holes, papered on either side as the room it looks into; "" is outdoors.
func _side(a: Vector2, b: Vector2, holes: Array, left: String, right: String) -> void:
	var along := (b - a).normalized()
	var long := a.distance_to(b)
	var inward := Vector2(ROOMS[left][0].x, ROOMS[left][0].z) - (a + b) / 2.0
	var side := Vector2(-along.y, along.x)
	if side.dot(inward) < 0.0:
		side = -side
	var runs := []   # [from, to, low, high]
	var x := -THICK / 2.0
	for h: Array in holes:
		var cut: Array = HOLES[h[1]]
		runs.append([x, h[0] - cut[0] / 2.0, 0.0, HIGH])
		if cut[1] > 0.0:
			runs.append([h[0] - cut[0] / 2.0, h[0] + cut[0] / 2.0, 0.0, cut[1]])
		runs.append([h[0] - cut[0] / 2.0, h[0] + cut[0] / 2.0, cut[2], HIGH])
		x = h[0] + cut[0] / 2.0
		var frame := ShopInteriors.furnish((load(MODELS % {"window": "school_window", "door": "school_door", "shut": "school_shut_door", "great": "school_great_door"}[h[1]]) as PackedScene).instantiate(),
			Transform3D(Basis(Vector3.UP, atan2(side.x, side.y)), Vector3(a.x + along.x * h[0], cut[1], a.y + along.y * h[0])), 1 | LIT, true)
		add_child(frame)
	runs.append([x, long + THICK / 2.0, 0.0, HIGH])
	for r: Array in runs:
		if r[1] - r[0] < 0.02 or r[3] - r[2] < 0.02:
			continue
		var mid: Vector2 = a + along * (r[0] + r[1]) / 2.0
		for face: Array in [[left, 1.0], [right, -1.0]]:
			for part: Array in [[r[2], minf(r[3], PANEL), 3], [maxf(r[2], PANEL), r[3], 2]]:
				if part[1] - part[0] < 0.01:
					continue
				var paint: Material = Palette.toon(Color("ecdccb")) if face[0] == "" else StructureView.surface(ROOMS[face[0]][part[2]], face[0], Color.WHITE, 3)
				var box := MeshInstance3D.new()
				box.mesh = BoxMesh.new()
				box.mesh.size = Vector3(r[1] - r[0], part[1] - part[0], THICK / 2.0 + (0.015 if part[2] == 3 else 0.0))
				box.material_override = paint
				box.layers = LIT
				var off: Vector2 = side * float(face[1]) * (THICK / 4.0)
				box.position = Vector3(mid.x + off.x, (part[0] + part[1]) / 2.0, mid.y + off.y)
				box.rotation.y = -atan2(along.y, along.x)
				add_child(box)
			if face[0] != "" and r[2] <= PANEL and r[3] >= PANEL:   # the rail between them
				var rail := Palette.box(Vector3(r[1] - r[0], 0.06, 0.05), Color("7a5238"), Vector3.ZERO)
				rail.layers = LIT
				rail.position = Vector3(mid.x + side.x * face[1] * 0.12, PANEL, mid.y + side.y * face[1] * 0.12)
				rail.rotation.y = -atan2(along.y, along.x)
				add_child(rail)
		var body := StaticBody3D.new()
		body.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(r[1] - r[0], r[3] - r[2], THICK)
		body.add_child(shape)
		body.position = Vector3(mid.x, (r[2] + r[3]) / 2.0, mid.y)
		body.rotation.y = -atan2(along.y, along.x)
		add_child(body)
	for h: Array in holes:   # glass and shut doors are not for walking through
		if h[1] == "door":
			continue
		var cut: Array = HOLES[h[1]]
		var pane := StaticBody3D.new()
		pane.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(cut[0], cut[2] - cut[1], 0.1)
		pane.add_child(shape)
		pane.position = Vector3(a.x + along.x * h[0], (cut[1] + cut[2]) / 2.0, a.y + along.y * h[0])
		pane.rotation.y = -atan2(along.y, along.x)
		add_child(pane)


## The board by the bench in the gallery: the newest pictures out of her scrapbook, if she likes.
func pin_up() -> void:
	if _board:
		_board.queue_free()
	_board = Node3D.new()
	_board.position = Vector3(3.80, 1.72, 1.7)
	_board.rotation.y = -PI / 2.0
	add_child(_board)
	var photos: Array = Memories.photos.slice(-3)
	for i in photos.size():
		var picture := Memories.picture(photos[i].file)
		if picture == null:
			continue
		var wide := 0.52
		var card := Palette.box(Vector3(wide + 0.05, wide * 0.62 + 0.09, 0.008), Color("fffaf0"), Vector3(-0.55 + 0.55 * i, 0.06 * (i % 2) - 0.02, 0.012 + 0.004 * i))
		card.rotation.z = [0.05, -0.04, 0.03][i]
		_board.add_child(card)
		var photo := MeshInstance3D.new()
		photo.mesh = QuadMesh.new()
		photo.mesh.size = Vector2(wide, wide * 0.62)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = picture
		paint.roughness = 0.9
		photo.material_override = paint
		photo.position = Vector3(0, 0.015, 0.006)
		card.add_child(photo)
