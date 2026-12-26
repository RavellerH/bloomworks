extends SceneTree
## What happens to the game on disk when an update goes well, and when it doesn't. Run by tools/test_update.py.

var home := OS.get_environment("BLOOM_HOME")
var packet := OS.get_environment("PACKET")
var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("ok    " if ok else "FAIL  ", what)


func put(path: String, text: String) -> void:
	FileAccess.open(home + path, FileAccess.WRITE).store_string(text)


func text(path: String) -> String:
	return FileAccess.get_file_as_string(home + path)


func now() -> String:
	return str(Mender.read_json(home + Mender.VERSION).get("version"))


func clean() -> bool:
	return Array(DirAccess.get_files_at(home + "game")).all(func(f: String) -> bool: return not (f.ends_with(".new") or f.ends_with(".old") or f == "pending.json"))


func _init() -> void:
	var pack := home + Mender.PACK
	var old := Mender.digest(pack)
	# A packet with a hole in it.
	var bytes := FileAccess.get_file_as_bytes(packet)
	put("broken.zip", "")
	FileAccess.open(home + "broken.zip", FileAccess.WRITE).store_buffer(bytes.slice(0, bytes.size() / 2))
	check(not Mender.new(home).mend(home + "broken.zip") and Mender.digest(pack) == old and clean() and now() == "0.1", "half a packet changes nothing")
	# Somebody has been at the game.
	var whole := FileAccess.get_file_as_bytes(pack)
	var other := whole.duplicate()
	for i in range(other.size() / 3, other.size() / 3 + 400):
		other[i] = 7
	FileAccess.open(pack, FileAccess.WRITE).store_buffer(other)
	var m := Mender.new(home)
	check(not m.mend(packet) and clean() and now() == "0.1" and m.trouble != "", "a game that is not itself is left alone (%s)" % m.trouble)
	FileAccess.open(pack, FileAccess.WRITE).store_buffer(whole)
	# The lights go out half way, at each step there is.
	FileAccess.open(pack + ".new", FileAccess.WRITE).store_string("half")
	check(Mender.new(home).settle() and Mender.digest(pack) == old and clean() and now() == "0.1", "stopped while writing: the old game")
	FileAccess.open(pack + ".new", FileAccess.WRITE).store_string("the new game")
	put("game/pending.json", JSON.stringify({"version": "0.2", "size": 12, "extra": []}))
	DirAccess.rename_absolute(pack, pack + ".old")
	check(Mender.new(home).settle() and text("game/Moonwell.pck") == "the new game" and clean() and now() == "0.2", "stopped between two names: the new game")
	put("game/pending.json", JSON.stringify({"version": "0.2", "size": 12, "extra": ["LICENSES.txt"]}))
	put("LICENSES.txt.new", "new words")
	FileAccess.open(pack + ".old", FileAccess.WRITE).store_string("old")
	check(Mender.new(home).settle() and text("LICENSES.txt") == "new words" and clean(), "stopped just before the end: finished")
	FileAccess.open(pack, FileAccess.WRITE).store_buffer(whole)
	put("game/version.json", JSON.stringify({"version": "0.1"}))
	put("LICENSES.txt", "words 0.1")
	# The game is still running.
	var held := FileAccess.open(pack, FileAccess.READ)
	check(not Mender.new(home).mend(packet) and Mender.digest(pack) == old and now() == "0.1" and not FileAccess.file_exists(pack + ".new"), "not while the game is open")
	held.close()
	# Nor half of it, when one of the other files is held.
	held = FileAccess.open(home + "LICENSES.txt", FileAccess.READ)
	check(not Mender.new(home).mend(packet) and Mender.digest(pack) == old and text("LICENSES.txt") == "words 0.1" and now() == "0.1" and clean(), "all of it or none")
	held.close()
	# And as it should go.
	m = Mender.new(home)
	check(m.mend(packet) and now() == "0.2" and clean(), "updated %s" % m.trouble)
	check(Mender.digest(pack) == OS.get_environment("WANT"), "the very same pack as the release")
	check(text("LICENSES.txt") == "words 0.2" and text("Bloomworks.pck") == "launcher 0.1" and text("Bloomworks.pck.new") == "launcher 0.2", "the launcher's own files wait")
	check(not Mender.new(home).mend(packet), "not twice")
	var l: Script = load("res://launcher.gd")
	check(l.newer("0.9.10", "0.9.9") and not l.newer("0.9.9", "0.9.10") and l.newer("1.0", "0.9.10") and not l.newer("0.9.9", "0.9.9") and l.newer("0.10.0", "0.9.12"), "0.9.10 comes after 0.9.9")
	print("PASS" if bad == 0 else "FAILED %d" % bad)
	quit(bad)
