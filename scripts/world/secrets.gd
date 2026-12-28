extends Node
## The keepers' secrets: five things hidden about the island by the people who first heard it breathe,
## each opened by going slowly. Pure data and state; secret_sites.gd builds and plays them.

signal changed

## id -> where it is, how much room it wants, what it is called once found, what lies in it and what
## is written on the tablet.
const ALL := {
	"grove": {"name": "The mushrooms that remember", "at": Vector2(-257, -123), "radius": 9.0, "gives": {"moonbloom": 10, "aether_mote": 5},
		"note": ["The First Keeper", "To whoever was slow enough,\n\nI was told to leave gold. I've left you some flowers instead. They were what I liked.\n\nThere were nine of us. We came for the ore. Then, one night, with the lamps out, we heard the mountain breathe.\n\nNone of us said a word. We simply stopped digging there.\n\nMushrooms never forget what you play for them. That's why I asked them to keep this. They'll only give it up to someone who listens before they step.\n\nThere are four more."]},
	"desert": {"name": "The dial with no sun", "at": Vector2(-337, 54), "radius": 11.0, "gives": {"sunstone": 10, "glass_lens": 3},
		"note": ["The Second Keeper", "To whoever was slow enough,\n\nI hate waiting. The others thought it was very funny that I got the desert.\n\nSo I built a clock that doesn't work. You can stand in front of it for as long as you like, and it will never tell you that you're late.\n\nLight is much like people. It'll go anywhere, if someone turns to face the next one.\n\nIt took me two years to get the angles right. I've never been so happy.\n\nThe mountain doesn't know what an hour is. Try it for an afternoon."]},
	"lake": {"name": "The stones that come if you wait", "at": Vector2(-108, 45), "radius": 0.0, "gives": {"star_ore": 6, "moon_dew": 4},
		"note": ["The Fifth Keeper", "To whoever was slow enough,\n\nYou came over on the stones! I did wonder if you would. Everybody else will have flown.\n\nI couldn't swim. The others only found out after I'd asked for the lake.\n\nSo I learned to stand still in the middle of it, and the lake grew curious. It came up to see what I was.\n\nI think that's all we did, really, the nine of us. We stood still near something enormous until it stopped being afraid of us.\n\nMind the fourth one on the way back. It's ticklish."]},
	"fields": {"name": "The ring that opens for the quiet", "at": Vector2(288, 105), "radius": 9.0, "gives": {"blossom": 20, "moon_silk": 2},
		"note": ["The Seventh Keeper", "To whoever was slow enough,\n\nYou sat down! You actually sat down. I could kiss you.\n\nPeople run through these fields. I don't mind. It's a good place to run. But I wanted there to be one little bit of it that you could only have by stopping.\n\nI had a baby the year we came. She wouldn't sleep. I'd bring her here, sit very quietly, and the whole hill would lean in to help.\n\nShe talks to the flower beds in town now. They say she hums.\n\nI hope somebody's told her that the flowers hum it back."]},
	"marsh": {"name": "The frogs that sing it in order", "at": Vector2(-60, 219.7), "radius": 9.0, "gives": {"elder_sap": 8, "moon_dye": 3},
		"note": ["The Ninth Keeper", "To whoever was slow enough,\n\nI'm the last. I've been the last for eleven years.\n\nI taught the frogs our song, so someone would remember it. Nine of us, nine notes. Then there were eight, and then seven, and so on.\n\nThe frogs have never managed more than five. I think that's about right. You don't need to remember all of a thing.\n\nI thought I'd be sad, writing this. Instead, I keep laughing.\n\nThe big one's looking at me.\n\nWe asked it once what it wanted. It took a year to answer.\n\nIt said: company.\n\n— E."]},
}
## When all five have been found.
const LAST_GIFT := {"astral_elixir": 3, "starmetal_ingot": 3}
const LAST_NOTE := ["On the Back of the Last One", "You've found all five.\n\nThe other four of us didn't hide anything. They said they'd just be sitting somewhere in the grass if anybody wanted to find them. That was meant to be a sort of joke.\n\nThey're up behind the abbey. It's a lovely spot.\n\nIf you've got this far, then you've waited for a mushroom, a mirror, a stone, a flower, and a frog. You know how it's done.\n\nThere isn't any more to being a keeper than that. We never thought there was.\n\nSo that's ten of us."]

var solved: Dictionary = {}   # id -> true, once its egg stands open
var taken: Dictionary = {}    # id -> true, once the tablet has been read


func solve(id: String) -> void:
	if not solved.has(id):
		solved[id] = true
		changed.emit()


## Reads the tablet: its page, and what came with it (now in the bag). The fifth has more on its back.
func take(id: String) -> Array:
	if not solved.has(id):
		return []
	var page: Array = ALL[id].note.duplicate()
	page.append({})
	if not taken.has(id):
		taken[id] = true
		page[2] = ALL[id].gives.duplicate()
		if taken.size() == ALL.size():
			for item in LAST_GIFT:
				page[2][item] = int(page[2].get(item, 0)) + LAST_GIFT[item]
		for item in page[2]:
			Factory.add_items(item, page[2][item])
		changed.emit()
	return page


func all_found() -> bool:
	return taken.size() == ALL.size()


func to_save() -> Dictionary:
	return {"solved": solved.keys(), "taken": taken.keys()}


func from_save(data: Dictionary) -> void:
	solved = {}
	taken = {}
	for id in data.get("solved", []):
		if ALL.has(id):
			solved[id] = true
	for id in data.get("taken", []):
		if ALL.has(id):
			taken[id] = true
	changed.emit()
