extends Node
## Where the witch stands in each person's own story: who has asked to meet her, what has been said, and
## what she answered (words in story_lines.gd). There is no hurry: an invitation stays open.

signal changed

const LATER := 2             # days before somebody comes back to what she said

var asked: Dictionary = {}   # id -> how many times they have asked her to come
var met: Dictionary = {}     # id -> how many of those she went to
var said: Dictionary = {}    # "id|beat" -> [which answer, the day]
var recalled: Dictionary = {}   # "id|beat" -> true, once they have come back to it


## The meeting somebody is ready to ask for, or {}.
func to_ask(id: String) -> Dictionary:
	var n := int(asked.get(id, 0))
	var all: Array = StoryLines.MEETINGS.get(id, [])
	if n != int(met.get(id, 0)) or n >= all.size() or int(Town.friendship.get(id, 0)) < int(all[n].hearts):
		return {}
	return all[n] if not all[n].has("flag") or StoryState.has_flag(all[n].flag) else {}


func ask(id: String) -> void:
	asked[id] = int(asked.get(id, 0)) + 1
	changed.emit()


## The meeting that is still to come, or {}.
func waiting(id: String) -> Dictionary:
	return StoryLines.MEETINGS[id][int(met.get(id, 0))] if int(asked.get(id, 0)) > int(met.get(id, 0)) else {}


## Whether it is the hour for it.
func due(id: String) -> bool:
	var meeting := waiting(id)
	return not meeting.is_empty() and Town.hour() >= meeting.hours[0] and Town.hour() < meeting.hours[1] and not Festival.is_open()


func finish(id: String) -> void:
	met[id] = int(met.get(id, 0)) + 1
	Town.befriend(id)
	changed.emit()


func answer(id: String, beat: String, which: int) -> void:
	said["%s|%s" % [id, beat]] = [which, Town.day()]
	changed.emit()


## Something she said that they have been thinking about, or "". It counts as said.
func recall(id: String) -> String:
	for key: String in said:
		if key.get_slice("|", 0) == id and not recalled.has(key) and Town.day() >= int(said[key][1]) + LATER:
			recalled[key] = true
			return StoryLines.answers(id, key.get_slice("|", 1))[int(said[key][0])][2]
	return ""


func to_save() -> Dictionary:
	return {"asked": asked.duplicate(), "met": met.duplicate(), "said": said.duplicate(true), "recalled": recalled.keys()}


func from_save(data: Dictionary) -> void:
	asked = {}
	met = {}
	said = {}
	recalled = {}
	for id: String in StoryLines.MEETINGS:
		var all: int = StoryLines.MEETINGS[id].size()
		met[id] = mini(int(data.get("met", {}).get(id, 0)), all)
		asked[id] = clampi(int(data.get("asked", {}).get(id, 0)), met[id], mini(met[id] + 1, all))
	for key: String in data.get("said", {}):
		said[key] = [int(data.said[key][0]), int(data.said[key][1])]
	for key in data.get("recalled", []):
		recalled[key] = true
	changed.emit()
