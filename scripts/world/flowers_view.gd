class_name FlowersView
extends Node3D
## Shows the patches of wild flowers in bloom near her. Models from tools/blender/make_sites.py.

const SEEN := 90.0

var _patches: Dictionary = {}
var _timer := 0.0


func _ready() -> void:
	Flowers.changed.connect(func(): _timer = 0.0)
	var spots: Dictionary = Flowers.spots()
	for patch: String in spots:
		var node := Node3D.new()
		node.position = spots[patch]
		add_child(node)
		for k in 5:
			var a := k * TAU / 5.0 + hash(patch) % 60 * 0.1
			var tuft := figure(Flowers.flower_of(patch))
			var p := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.42 + 0.12 * (k % 2))
			tuft.position = p + Vector3(0, Island.height(node.position.x + p.x, node.position.z + p.z) - node.position.y, 0)
			tuft.rotation.y = a * 1.7
			tuft.scale = Vector3.ONE * (1.0 + 0.16 * (k % 3))
			node.add_child(tuft)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.set_meta("bloom", patch)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.5, 0.9, 1.5)
		shape.position.y = 0.45
		body.add_child(shape)
		node.add_child(body)
		_patches[patch] = [node, body]


static func figure(flower: String) -> Node3D:
	return ShopInteriors.furnish((load("res://assets/sites/flower_%s.glb" % flower) as PackedScene).instantiate(), Transform3D(), 1, true)


func _process(delta: float) -> void:
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _timer > 0.0 or cam == null:
		return
	_timer = 0.5
	for patch: String in _patches:
		var bloom: bool = Flowers.in_bloom(patch)
		_patches[patch][0].visible = bloom and cam.global_position.distance_to(_patches[patch][0].position) < SEEN
		_patches[patch][1].collision_layer = 2 if bloom else 0
