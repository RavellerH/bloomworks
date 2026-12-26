class_name Mender
extends RefCounted
## Turns the game on disk into the next one from a small packet: what stayed the same is copied out of
## the old pack, what changed comes from the packet, and the result has to match the real new pack to the
## last byte before it takes the old one's place. Until then nothing that works is touched, and whatever
## is cut short is put right the next time (see settle).

const PIECE := 1 << 20
const PACK := "game/Moonwell.pck"
const VERSION := "game/version.json"
const PENDING := "game/pending.json"
## All a packet may ever write, besides the pack. The launcher's own files are in use while it runs, so
## they wait as .new until the game has started (scripts/core/fresh_launcher.gd).
const MAY_WRITE := ["game/Moonwell.exe", "game/libterrain.windows.release.x86_64.dll", "Bloomworks.exe", "Bloomworks.pck", "LICENSES.txt", "BACA DULU.txt", "Bloomworks (DirectX 12).bat", "Bloomworks (ringan).bat"]
const IN_USE := ["Bloomworks.exe", "Bloomworks.pck"]

var home := ""               # the folder everything is in, with a slash at the end
var done := 0.0              # how far along, 0 to 1; read from the other thread
var trouble := ""


func _init(where: String) -> void:
	home = where


static func read_json(path: String) -> Dictionary:
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return read if read is Dictionary else {}


static func digest(path: String, tell := Callable()) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	while file.get_position() < file.get_length():
		hash.update(file.get_buffer(PIECE))
		if tell.is_valid():
			tell.call(float(file.get_position()) / file.get_length())
	return hash.finish().hex_encode()


## What is in a pack: md5 -> [where, how long].
static func contents(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_32() != 0x43504447:
		return {}
	file.seek(24)
	var base := file.get_64()
	file.seek(file.get_64())
	var out := {}
	for i in file.get_32():
		var name := file.get_32()
		file.seek(file.get_position() + name)
		var at := file.get_64()
		var size := file.get_64()
		out[file.get_buffer(16).hex_encode()] = [base + at, size]
		file.get_32()
	return out


## Puts the packet to work. True when the new version is in place.
func mend(packet: String) -> bool:
	var good := _mend(packet)
	if not good:
		_sweep()
	return good


func _mend(packet: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(packet) != OK:
		return _no("the packet does not open")
	var plan: Variant = JSON.parse_string(zip.read_file("plan.json").get_string_from_utf8())
	if not plan is Dictionary or str(plan.get("from")) != str(read_json(home + VERSION).get("version")):
		return _no("the packet is for another version")
	for extra: Dictionary in plan.extra:
		if not extra.path in MAY_WRITE:
			return _no("the packet wants to write %s" % extra.path)
	var old := FileAccess.open(home + PACK, FileAccess.READ)
	var known := contents(home + PACK)
	var fresh := FileAccess.open(home + PACK + ".new", FileAccess.WRITE)
	if old == null or fresh == null:
		return _no("the folder cannot be written to")
	fresh.store_buffer(zip.read_file("head.bin"))
	for entry: Array in plan.files:   # [where, how long, md5, which file of the packet, or -1 for the old pack]
		_pad(fresh, int(entry[0]))
		if int(entry[3]) >= 0:
			fresh.store_buffer(zip.read_file("f/%d" % int(entry[3])))
		else:
			if not known.has(entry[2]):
				return _no("the game on disk is not the one it should be")
			old.seek(known[entry[2]][0])
			var left := int(entry[1])
			while left > 0:
				fresh.store_buffer(old.get_buffer(mini(left, PIECE)))
				left -= PIECE
		done = 0.6 * fresh.get_position() / float(plan.size)
	_pad(fresh, int(plan.dir_at))
	fresh.store_buffer(zip.read_file("dir.bin"))
	if fresh.get_error() != OK:
		return _no("the disk is full")
	fresh.close()
	old.close()
	if digest(home + PACK + ".new", func(k: float) -> void: done = 0.6 + 0.4 * k) != plan.sha256:
		return _no("what came out is not whole")
	for extra: Dictionary in plan.extra:
		var file := FileAccess.open(home + extra.path + ".new", FileAccess.WRITE)
		if file == null:
			return _no("the folder cannot be written to")
		file.store_buffer(zip.read_file(extra.name))
		file.close()
		if digest(home + extra.path + ".new") != extra.sha256:
			return _no("what came out is not whole")
	if not _write(PENDING, {"version": plan.to, "size": plan.size, "extra": plan.extra.map(func(e: Dictionary) -> String: return e.path)}):
		DirAccess.remove_absolute(home + PENDING)
		return _no("the disk is full")
	if not settle():
		return _no("the game is still open")
	return true


## Finishes what was begun, or takes it back: all of it, or none. Also run each time the launcher opens.
func settle() -> bool:
	var pending := read_json(home + PENDING)
	if pending.is_empty():
		_sweep()
		return true
	var swapped: Array[String] = []
	for path: String in [PACK] + pending.extra.filter(func(p: String) -> bool: return p in MAY_WRITE and not p in IN_USE):
		if not FileAccess.file_exists(home + path + ".new"):
			if FileAccess.file_exists(home + path + ".old"):      # done the last time, before the lights went out
				swapped.append(path)
			continue
		if not _swap(path):
			for other in swapped:
				if FileAccess.file_exists(home + other + ".old"):
					DirAccess.remove_absolute(home + other)
					DirAccess.rename_absolute(home + other + ".old", home + other)
			DirAccess.remove_absolute(home + PENDING)
			_sweep()
			return false
		swapped.append(path)
	if not _write(VERSION, {"version": pending.version}):
		return false       # all in place but the number: again when the launcher next opens
	DirAccess.remove_absolute(home + PENDING)
	_sweep()
	return true


func _swap(path: String) -> bool:
	var at := home + path
	if FileAccess.file_exists(at):
		DirAccess.remove_absolute(at + ".old")
		if DirAccess.rename_absolute(at, at + ".old") != OK:
			return false
	if DirAccess.rename_absolute(at + ".new", at) != OK:
		DirAccess.rename_absolute(at + ".old", at)
		return false
	return true


func _sweep() -> void:
	for path: String in [PACK] + MAY_WRITE:
		if path in IN_USE:
			continue
		if FileAccess.file_exists(home + path + ".old"):
			if FileAccess.file_exists(home + path):
				DirAccess.remove_absolute(home + path + ".old")
			else:
				DirAccess.rename_absolute(home + path + ".old", home + path)
		DirAccess.remove_absolute(home + path + ".new")


func _pad(file: FileAccess, to: int) -> void:
	var gap := to - file.get_position()
	if gap > 0:
		var nothing := PackedByteArray()
		nothing.resize(gap)
		file.store_buffer(nothing)


func _write(path: String, what: Dictionary) -> bool:
	var file := FileAccess.open(home + path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(what))
	file.flush()
	return file.get_error() == OK


func _no(why: String) -> bool:
	trouble = why
	return false
