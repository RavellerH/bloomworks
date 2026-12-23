extends Node3D
## The yard at the old mine, up top. Once the cart below is on its rails again, Copperbloom and Moonsilver tip
## out beside the smithy, and a Crystal Chipper can work there like at any other source.

const PATCH := preload("res://scripts/world/resource_patch.gd")
const CELLS := {"copperbloom": [Vector2i(23, -92), Vector2i(23, -91), Vector2i(22, -92)], "moonsilver": [Vector2i(26, -92), Vector2i(26, -91), Vector2i(25, -91)]}

var _open := false


func _ready() -> void:
	StoryState.changed.connect(_look)
	_look()


func _look() -> void:
	var on := StoryState.has_flag("rails_run")
	if on == _open:
		return
	_open = on
	for item: String in CELLS:
		for cell: Vector2i in CELLS[item]:
			if on:
				Factory.source_nodes[cell] = item
			else:
				Factory.source_nodes.erase(cell)
	for child in get_children():
		child.queue_free()
	if not on:
		return
	for item: String in CELLS:
		for i in 3:
			var at := Factory.cell_to_world(CELLS[item][i])
			var heap := PATCH.make(item, [Vector2(0.2, -0.1), Vector2(-0.3, 0.2), Vector2(0.1, 0.4)] as Array[Vector2], i * 1.7)
			heap.position = Vector3(at.x, Island.height(at.x, at.z), at.z)
			add_child(heap)
	for spot: Array in [[Vector2(48.4, -186.6), 0.5], [Vector2(54.6, -185.8), -0.4]]:
		var cart := ShopInteriors.furnish((load("res://assets/sites/mine_cart.glb") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, spot[1]), Vector3(spot[0].x, Island.height(spot[0].x, spot[0].y), spot[0].y)), 1, true)
		cart.add_child(ShopInteriors.furnish((load("res://assets/sites/cart_load.glb") as PackedScene).instantiate(), Transform3D(), 1, true))
		add_child(cart)
