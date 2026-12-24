extends Node
## Stands in for the build menu in test_mere.gd.

var _hotbar := Control.new()


func _exit_tree() -> void:
	_hotbar.free()
