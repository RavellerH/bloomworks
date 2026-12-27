class_name Baked
extends RefCounted
## Things the world works out the same way every time it is built (the town's joined meshes, where
## every plant stands, the painted patterns), worked out once by tools/bake_world.gd and read back
## by the released game so it starts sooner. The editor always works them out afresh, so a bake can
## never go stale while the game is being made; set BLOOM_BAKED=1 to try one there.

const PATH := "res://assets/baked/world.res"
const BODIES := "res://assets/baked/bodies/"

static var recording := false
static var made := {}
static var _parts := {}
static var _looked := false


static func wanted() -> bool:
	return not recording and (not OS.has_feature("editor") or OS.get_environment("BLOOM_BAKED") == "1") and ResourceLoader.exists(PATH)


## What was baked under this name, or null.
static func part(id: String) -> Variant:
	if not _looked:
		_looked = true
		if wanted():
			_parts = load(PATH).get_meta("parts")
	return _parts.get(id)


## A townsperson's model, with its pictures compressed in the released game.
static func body(who: String) -> PackedScene:
	return load(place_of(who))


static func place_of(who: String) -> String:
	var small := BODIES + who + ".scn"
	return small if wanted() and ResourceLoader.exists(small) or _still_good(small, who) else "res://assets/characters/npcs/%s.vrm" % who


## In the editor: whether a baked body is newer than all it was made from.
static func _still_good(small: String, who: String) -> bool:
	if recording or not OS.has_feature("editor") or not FileAccess.file_exists(small):
		return false
	var baked := FileAccess.get_modified_time(small)
	return ["res://assets/characters/npcs/%s.vrm" % who, "res://scripts/core/face_look.gd", "res://scripts/town/gait.gd", "res://tools/bake_world.gd"].all(func(from: String) -> bool:
		return FileAccess.get_modified_time(from) < baked)


## One of them, standing here, in the light everybody is in (see FaceLook), with nothing about them but `with`.
static func person(who: String, with := "") -> Node3D:
	var it: Node3D = body(who).instantiate()
	for spare in it.find_children("Spare*", "MeshInstance3D", true, false):
		if spare.name != "Spare" + with:
			spare.free()
	FaceLook.person(it, who in Gait.MEN)
	return it


static func keep(id: String, value: Variant) -> void:
	if recording:
		made[id] = value
