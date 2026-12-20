extends Node
## Story/world-state flags for MVP quests. Pure data/state, no visuals.

signal changed

const DEFAULT_FLAGS := {
	"intro_seen": false,
	"grimoire_read": false,
	"first_potion_brewed": false,
	"pim_delivery_done": false,
	"guild_request_taken": false,
	"fountain_fixed": false,
	"moon_gate_found": false,
	"sky_route_unlocked": false,
}

var flags: Dictionary = DEFAULT_FLAGS.duplicate(true)
var active_main_quest := "MQ-01"


func has_flag(id: String) -> bool:
	return bool(flags.get(id, false))


func set_flag(id: String, value: bool = true) -> void:
	if flags.get(id) == value:
		return
	flags[id] = value
	changed.emit()


func to_save() -> Dictionary:
	return {"flags": flags.duplicate(true), "active_main_quest": active_main_quest}


func from_save(data: Dictionary) -> void:
	flags = DEFAULT_FLAGS.duplicate(true)
	for k in data.get("flags", {}).keys():
		flags[k] = bool(data.flags[k])
	active_main_quest = str(data.get("active_main_quest", "MQ-01"))
	changed.emit()
