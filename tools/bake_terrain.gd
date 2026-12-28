extends SceneTree
## Bakes the island terrain to res://terrain/ so it can be sculpted in the editor.
## Run: godot --headless --path . -s res://tools/bake_terrain.gd
## Re-baking overwrites any sculpting done since.


func _init() -> void:
	await process_frame
	var world: Node = load("res://scripts/world/world_terrain.gd").new()    # not by its class name: that would compile it before the autoloads are there
	world.regenerate = true
	get_root().add_child(world)
	await process_frame
	world.bake()
	print("baked terrain to ", world.BAKED)
	quit()
