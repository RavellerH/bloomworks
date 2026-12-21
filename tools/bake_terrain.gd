extends SceneTree
## Bakes the island terrain to res://terrain/ so it can be sculpted in the editor.
## Run: godot --headless --path . -s res://tools/bake_terrain.gd
## Re-baking overwrites any sculpting done since.


func _init() -> void:
	await process_frame
	var world := WorldTerrain.new()
	world.regenerate = true
	get_root().add_child(world)
	await process_frame
	world.bake()
	print("baked terrain to ", WorldTerrain.BAKED)
	quit()
