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
var cat_name := ""
var witch_name := ""             # what she is called; "" until she says
var moments := {}                # what has happened for the first time -> the day (Moments)
var moments_loaded := true       # what a save already has behind it is kept without any fuss
var little_name := ""            # what she calls the small dragon
var little_day := -9            # the day she hatched
var coat_day := -1               # the day the town began on her coat (CoatDay)


func has_flag(id: String) -> bool:
	return bool(flags.get(id, false))


func set_flag(id: String, value: bool = true) -> void:
	if flags.get(id) == value:
		return
	flags[id] = value
	changed.emit()


## What to call the cat in the middle of a sentence.
func cat() -> String:
	return cat_name if cat_name != "" else "the cat"


## Puts her name into what people say: "little witch" gives way to it, and "{, name}" is ", Luna" or nothing.
func address(text: String) -> String:
	text = text.replace("{cat}", cat()).replace("{Cat}", cat().capitalize() if cat_name == "" else cat_name)
	text = text.replace("{little}", little_name if little_name != "" else "the little one").replace("{Little}", little_name if little_name != "" else "The little one")
	if witch_name != "":
		text = text.replace("little witch", witch_name)
	text = text.replace("{, name,}", ", %s," % witch_name if witch_name != "" else "")
	return text.replace("{, name}", ", " + witch_name if witch_name != "" else "").replace("{ name}", " " + witch_name if witch_name != "" else "")


func to_save() -> Dictionary:
	return {"flags": flags.duplicate(true), "active_main_quest": active_main_quest, "witch_name": witch_name, "little_name": little_name, "little_day": little_day, "coat_day": coat_day, "moments": moments.duplicate()}


func from_save(data: Dictionary) -> void:
	flags = DEFAULT_FLAGS.duplicate(true)
	for k in data.get("flags", {}).keys():
		flags[k] = bool(data.flags[k])
	if has_flag("chapter_3"):       # from before good evening had a step of its own
		flags["stone_raised"] = true
	witch_name = str(data.get("witch_name", ""))
	moments = {}
	for id: String in data.get("moments", {}):
		moments[id] = int(data.moments[id])
	moments_loaded = true
	little_name = str(data.get("little_name", ""))
	little_day = int(data.get("little_day", -9))
	coat_day = int(data.get("coat_day", -1))
	active_main_quest = str(data.get("active_main_quest", "MQ-01"))
	changed.emit()
