class_name EverydayMagic
extends RefCounted
## Small spells for the house and the garden, cast with an empty hand at whatever is there: water for
## what grows, light for lamps and fires, and a word to a room so that it straightens itself.

const REACH := 9.0
const TIDY := 5.0            # metres round the bed or the broom that hear it
const SPURT := 6.0           # hours a watered plant gets ahead, once a day
const WATER := Color("5fc8ff")
const FLAME := Color("ffc45c")
const TIDINESS := Color("d9b3ff")
const DONE := {
	"tidy": ["Cushions plump, corners square. The room looks pleased with itself", "Everything hops once, and lands where it likes to be", "The bed makes itself. It even does the corners"],
	"water": ["It drinks, and stretches, and comes up a bit", "A small rain, for one", "The soil goes dark and smells of evening"],
	"flower": ["The petals shake themselves, and shine", "They didn't need it. They liked it"],
	"town": "Juniper's beds have had a drink. She'll know that it was you",
}


## What the wand would do to the thing aimed at: "water", "light", "tidy", "town" or "".
static func on(build: Node) -> String:
	if not build.has_aim or build.tool != "" or build.player == null or build.aim_point.distance_to(build.player.global_position) > REACH:
		return ""
	if build.aimed_object.begins_with("decor|"):
		var def: Dictionary = Decor.ITEMS[Decor.items[_id(build)].type]
		return "water" if def.has("grows") else "light" if def.has("light") else "tidy" if def.get("use", "") == "sleep" else ""
	for bed: Vector3 in Town.FLOWER_BEDS:
		if Vector2(bed.x - build.aim_point.x, bed.z - build.aim_point.z).length() < 1.9:
			return "town"
	return ""


static func hint(build: Node) -> String:
	match on(build):
		"water", "town":
			return "LMB  Water it"
		"light":
			return "LMB  Light it" if Decor.items[_id(build)].get("out", false) else "LMB  Put it out"
		"tidy":
			return "LMB  Tidy the room"
	return ""


## Casts it. False when there is nothing here for it.
static func cast(build: Node) -> bool:
	var what := on(build)
	if what == "":
		return false
	var at: Vector3 = build.aim_point
	match what:
		"light":
			build._cast("trace", FLAME)
			var id := _id(build)
			Decor.items[id].out = not Decor.items[id].get("out", false)
			Decor.item_changed.emit(id)
		"water":
			build._cast("trace", WATER)
			_rain(build, at)
			var id := _id(build)
			var up: float = Decor.grown(id)
			if up < 1.0 and int(Decor.items[id].get("wet", 0)) != Town.day():
				Decor.items[id].wet = Town.day()
				Decor.items[id].born -= SPURT * 60.0
			Decor.charmed.emit(id)
			build.say(_one(DONE.water if up < 1.0 else DONE.flower))
		"town":
			build._cast("trace", WATER)
			_rain(build, at)
			if int(Remarks.heard.get("juniper|watered", 0)) != Town.day():
				Remarks.heard["juniper|watered"] = Town.day()
				Town.warm("juniper", 1)
			build.say(DONE.town)
		"tidy":
			build._cast("trace", TIDINESS)
			var middle: Vector3 = Decor.items[_id(build)].pos
			for id: int in Decor.items:
				if Decor.items[id].pos.distance_to(middle) < TIDY and Decor.items[id].parent < 0:
					Decor.charmed.emit(id)
			build.say(_one(DONE.tidy))
	return true


static func _id(build: Node) -> int:
	return build.aimed_object.trim_prefix("decor|").to_int()


static func _one(lines: Array) -> String:
	return lines[randi() % lines.size()]


static func _rain(build: Node, at: Vector3) -> void:
	build.get_tree().create_timer(0.45).timeout.connect(func():
		build.player._light._burst(at + Vector3(0, 1.1, 0), WATER, 34, 0.1, 0.7, Vector3(0, -6.0, 0), 0.06)
		Sound.at("drip", at, -4.0, 0.12))
