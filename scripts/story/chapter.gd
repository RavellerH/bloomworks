extends Node
## The main mystery as data: Chapter One, "The Dimming Town". Each step is finished by talking to
## someone or by using a story object, and sets a StoryState flag. Pure state; the props are in
## story_props.gd, the scenes in cutscene.gd, the pages on the journal screen (J).

signal changed

## Steps in order. done: flag it sets. npc + lines, or object: how it is finished.
const STEPS := [
	{"done": "fountain_fixed", "goal": "Take the fountain request from the guild board and help Vesper"},
	{"done": "met_mayor", "npc": "isolde", "goal": "The mayor saw the fountain wake. Talk to Isolde",
		"lines": [
			"So it was you. I heard it from the citadel. Forty years, and I still knew the sound at once.",
			"Your grandmother mended that fountain before you. Moira never could leave a thing asleep.",
			"Where she went? Oh, travelling. Witches travel. You mustn't fret over it, dear.",
			"She kept a room at the Crescent, you know. Barnaby never let it to anyone else. Sentimental man.",
		]},
	{"done": "room_open", "npc": "barnaby", "goal": "Ask Barnaby about Moira's room at the Crescent Inn",
		"lines": [
			"Moira's room? Aye. Eleven years paid ahead, in potions, and one instruction.",
			"'Open it for the one who wakes the fountain.' I thought she was being poetical.",
			"Every night I sweep in front of that door, and every night it's warm. Never told anyone that.",
			"Here. It's at the back, past the stairs. I've unlocked it. I'll... be out here, if it's all the same.",
		]},
	{"done": "journal_found", "object": "trunk", "goal": "Open the trunk in Moira's room at the back of the Crescent Inn"},
	{"done": "pages_known", "npc": "thessaly", "goal": "Show the torn journal to Thessaly at Quill & Candle",
		"lines": [
			"That hand. That is Moira's hand. And these stubs... five pages, cut. The same knife as my ledger.",
			"So she took them herself. She wasn't robbed. She was hiding something from anyone who'd look here first.",
			"Read this bit: 'where the mountain keeps its only warmth.' There are hot springs on the west side of Frostpeak.",
			"'Dawn, then noon, then night.' It sounds like a lock. Do bring it back. And do bring yourself back.",
		]},
	{"done": "springs_solved", "object": "stone", "goal": "Find the hot springs on the west side of Frostpeak. Dawn, then noon, then night"},
	{"done": "page_1", "object": "page", "goal": "Take what the stones were hiding"},
	{"done": "chapter_1", "npc": "isolde", "goal": "Ask Isolde what the page means",
		"lines": [
			"Put that away. Please. ...No. No, read it to me. I should hear it in her words.",
			"It was never broken. We put the Gate to sleep, she and I, the same night the star went out.",
			"I told the town it had failed by itself. It was kinder. I have been saying so for eleven years, and it has not once felt kind.",
			"There are four more pages. Find them, and then come and be angry with me properly.",
		]},
]

## Pages in Moira's journal: flag -> [title, text].
const PAGES := {
	"journal_found": ["The half journal", "If you are reading this, the fountain is singing, and you are the one I hoped for.\n\nI have cut five pages out of this book. I am sorry. They are true, and true things are dangerous in a small town that is proud of itself.\n\nThe first is where the mountain keeps its only warmth. Three stones, as the steam drifts, from the sign to the snow: dawn, then noon, then night.\n\nMend what you like. Build what you like. But listen to the ground while you do it.\n\n— M."],
	"page_1": ["First page", "The Moon Gate is not broken. I put it to sleep with my own hands, and Isolde held the lantern.\n\nEveryone thinks it is a door. The old people who raised this island above the flood did not build doors. They built taps.\n\nFor three hundred years Moonwell has been bright, and nobody asked what was being poured out.\n\nI asked. Something answered. It was very tired."],
}

## What townsfolk say once, after a thing has happened: flag -> {npc: line}.
const NEWS := {
	"fountain_fixed": {
		"pim": "The fountain! I cried into the bun dough. Nobody will notice. It needed salt.",
		"odile": "I'm hemming everything in water-blue this week. You did that.",
		"marlow": "Three people stopped at my stall just to say 'listen'. I sold nothing. Best morning in years.",
		"vesper": "The guild ledger has a column for 'finished'. I'd forgotten what it looked like with ink in it.",
		"wren": "I'm making a hat shaped like a splash. Don't argue with me.",
		"juniper": "The beds by the plaza opened overnight. All of them. Facing the water.",
		"sorrel": "My tinctures held their colour till noon today. First time since spring. Curious.",
		"fennick": "I put my ear to the basin. There's a beat in it. Pumps don't have a beat. Who built this thing?",
		"nettie": "The box marked M. rattled when the water came on. I've put it on a higher shelf. It's still warm.",
		"orin": "The lamps dimmed for a breath when the fountain woke. Only a breath. I wrote down the time.",
		"kito": "Your town got louder since our last visit. I had to redraw it.",
		"lumi": "Oh! That's the second verse. The water's humming the second verse.",
	},
	"chapter_1": {
		"thessaly": "'They built taps.' There's an old word for travel stones in the elder books: 'speakers'. I'd always read it as a mistake.",
		"barnaby": "The door's gone cool. First time in eleven years. I think that's good. I think it was waiting.",
		"orin": "A new light on Frostpeak, low on the east ridge. Not a star. I've checked my lens twelve times now.",
		"vesper": "Isolde cancelled the council and spent the day on the overlook. She has never cancelled anything.",
		"zahra": "The lanterns pulled so hard toward the mountain last night, the snails turned round by themselves.",
	},
}

## The spring stones: colours each one steps through, and the answer (dawn, noon, night).
const STONE_COLORS := [Color("8fe0e8"), Color("ff9ab8"), Color("ffd24a"), Color("8a6cff")]
const STONE_ANSWER := [1, 2, 3]

var stones: Array[int] = [0, 0, 0]
var _told: Dictionary = {}   # "flag|npc" -> true


func _ready() -> void:
	StoryState.changed.connect(changed.emit)


## The step the story is waiting on, or {} before it starts and after it ends.
func current() -> Dictionary:
	if not StoryState.has_flag("pim_delivery_done"):
		return {}
	for step: Dictionary in STEPS:
		if not StoryState.has_flag(step.done):
			return step
	return {}


## What someone has to say for the story right now, or [].
func lines_for(npc: String) -> Array:
	var step := current()
	return step.lines if step.get("npc", "") == npc else []


func finish_talk(npc: String) -> void:
	var step := current()
	if step.get("npc", "") == npc:
		StoryState.set_flag(step.done)


## A line about recent events, said once by each person, or "".
func news(npc: String) -> String:
	for flag: String in NEWS:
		var key := "%s|%s" % [flag, npc]
		if StoryState.has_flag(flag) and NEWS[flag].has(npc) and not _told.has(key):
			_told[key] = true
			return NEWS[flag][npc]
	return ""


## The prompt for a story object, or "" while it has nothing to offer.
func hint(object: String) -> String:
	var kind := object.get_slice(":", 0)
	if current().get("object", "") != kind:
		return ""
	return {"trunk": "E  Open the trunk", "stone": "E  Turn the crystal", "page": "E  Take the page"}[kind]


## Uses a story object. True when that finished a step.
func use(object: String) -> bool:
	if hint(object) == "":
		return false
	if object.begins_with("stone"):
		var i := object.get_slice(":", 1).to_int()
		stones[i] = (stones[i] + 1) % STONE_COLORS.size()
		if stones != STONE_ANSWER:
			changed.emit()
			return false
	StoryState.set_flag(current().done)
	return true


## Where the story points: a world position, or INF when it isn't a place.
func target() -> Vector3:
	var step := current()
	if step.has("npc"):
		return Town.place(Town.scheduled(step.npc)[0])[0]
	match step.get("object", ""):
		"trunk":
			return Town.center("inn")
		"stone", "page":
			var s: Array = Island.PEAK_SITES.springs
			return Vector3(s[0].x, s[2], s[0].y)
	return Town.door("guild")[0] if step.get("done", "") == "fountain_fixed" else Vector3.INF


## What the current step asks for, or "".
func goal() -> String:
	var step := current()
	if step.get("done", "") == "fountain_fixed" and Quests.is_active("vesper_fountain"):
		return "Bring %s to Vesper for the fountain" % Quests.progress_text("vesper_fountain")
	return step.get("goal", "")


func objective(from: Vector3) -> String:
	if current().is_empty():
		return ""
	var to := target() - from
	var way: String = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(atan2(to.z, to.x) / (PI / 4.0)), 8)]
	return "Chapter One: %s (%d m %s)" % [goal(), int(Vector2(to.x, to.z).length()), way]


func pages() -> Array:
	var out := []
	for flag in PAGES:
		if StoryState.has_flag(flag):
			out.append(PAGES[flag])
	return out


func to_save() -> Dictionary:
	return {"stones": stones.duplicate(), "told": _told.keys()}


func from_save(data: Dictionary) -> void:
	stones = [0, 0, 0]
	var kept: Array = data.get("stones", [])
	for i in mini(kept.size(), 3):
		stones[i] = clampi(int(kept[i]), 0, STONE_COLORS.size() - 1)
	_told = {}
	for key in data.get("told", []):
		_told[key] = true
	changed.emit()
