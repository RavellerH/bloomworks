class_name FreshLauncher
extends RefCounted
## The launcher cannot replace its own files while it runs, so it leaves the new ones beside them and the
## game, once it is up and the launcher gone, puts them in place.

static func settle_in() -> void:
	var home := OS.get_executable_path().get_base_dir().get_base_dir()
	for file: String in ["Bloomworks.exe", "Bloomworks.pck"]:
		var fresh := home.path_join(file) + ".new"
		if FileAccess.file_exists(fresh) and DirAccess.remove_absolute(home.path_join(file)) == OK:
			DirAccess.rename_absolute(fresh, home.path_join(file))
