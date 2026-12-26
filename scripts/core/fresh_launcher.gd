class_name FreshLauncher
extends RefCounted
## The launcher cannot replace its own files while it runs, so it leaves the new ones beside them and the
## game, once it is up and the launcher gone, puts them in place.

static func settle_in() -> void:
	var home := OS.get_executable_path().get_base_dir().get_base_dir()
	for file: String in ["Bloomworks.exe", "Bloomworks.pck"]:
		var fresh := home.path_join(file) + ".new"
		var now := home.path_join(file)
		if not FileAccess.file_exists(fresh):
			continue
		DirAccess.remove_absolute(now + ".old")
		if FileAccess.file_exists(now) and DirAccess.rename_absolute(now, now + ".old") != OK:
			continue      # still open: another time
		if DirAccess.rename_absolute(fresh, now) == OK:
			DirAccess.remove_absolute(now + ".old")
		else:
			DirAccess.rename_absolute(now + ".old", now)
