class_name Dishes
extends RefCounted
## What somebody would like to eat, and why. Nobody says so: one hears of it from somebody else, and it's made for
## them once, at Oma Bramble's table (Kitchen). StoryState flags: "dish:<id>:asked", ":onions", ":made", ":eaten",
## and how it came out: ":dark" and ":salt".

const ALL := {
	"speech_soup": {
		"name": "the Mayor's Speech", "for": "isolde", "after_story": 2,
		"ask": ["Isolde's been in, wanting a pan. The mayor! With a bit of paper that she'd found in a glove.",
			"'Citizens of Moonwell, take two large onions.' That's Moira's writing. I'd know it anywhere. She never could shut an O.",
			"So she went home and made it. By herself. And ate it, by herself. And she comes back and says that it was dreadful. Two bowls, she'd had.",
			"There's nothing the matter with the soup. That's what I think. It's only that nobody else was there.",
			"I'd take her some myself. But then I'd have to say why. You do it, my girl. You go and fetch her onions, from the roses, and I'll clear you a table."],
		"asked": "There are two onions in the municipal roses, in the citadel. Everybody knows. Nobody's told Isolde",
		"card": ["Citizens of Moonwell,", "take two large onions. Slice them.", "A spoon of honey. It's good for the voice.", "Go round and round, until they've forgotten that they were onions.", "Water. Don't measure it. You ALWAYS measure.", "(and here there's a gap)", "Ask it nicely to be warm.", "Toast, in a shape. Thank you all for listening."],
		"gold": "Gold all the way through. It's very quiet, for an onion",
		"dark": "Black at the edges, and sticky, and it smells like the end of a bonfire",
		"salt": "A pinch, and it's a different soup. There. Somebody had to",
		"no_salt": "Just as she wrote it. It does taste as if it's waiting for something",
		"after": "It's done. It's hot, and it weighs about as much as a kitten. Isolde ought to have it now",
		"again": "A bowl for whoever's hungry. Oma Bramble has already found her spoon",
		"eat": ["What have you got there, dear? ...Oh. You've brought me my speech."],
		"eat_salt": ["There's salt in it. Do you know, I have never once had it with the salt in? It's GOOD. All that time, it was perfectly good soup.",
			"She'd be so cross. One doesn't come round to complain about good soup. ...Come round anyway, dear. Come round about nothing."],
		"eat_plain": ["It needs salt. ...It DOES! It needs SALT! You left it out! You wicked girl, you left it out on purpose!",
			"I made this for myself, you know. I complained to a chair. It isn't the same at all. A chair just sits there."],
		"eat_gold": "And somebody stood over these onions. I can tell. Moira never stood over anything in her life. She'd be talking.",
		"eat_dark": "And you've let the onions catch! So did she, every time. She'd be talking.",
		"eat_on": ["Now sit down. No, properly. I'm not going to eat it at you as if you were the council.", "There are two spoons. I always bring two."],
		"eat_home": "And put a bowl by for her. I'll take it over there myself. I've years and years of complaining saved up.",
	},
}


static func flag(id: String, what: String) -> bool:
	return StoryState.has_flag("dish:%s:%s" % [id, what])


## What Oma Bramble has to tell her about, or "".
static func wants_asking() -> String:
	for id: String in ALL:
		if not flag(id, "asked") and int(Stories.met.get(ALL[id]["for"], 0)) >= ALL[id].after_story:
			return id
	return ""


static func ready_to_cook() -> String:
	for id: String in ALL:
		if flag(id, "onions") and not flag(id, "eaten"):
			return id if not flag(id, "made") else ""
	for id: String in ALL:      # for herself, whenever she likes
		if flag(id, "eaten"):
			return id
	return ""


static func made(id: String, how: float, salted: bool) -> void:
	if flag(id, "eaten"):
		return
	StoryState.set_flag("dish:%s:dark" % id, how > 0.92)
	StoryState.set_flag("dish:%s:salt" % id, salted)
	StoryState.set_flag("dish:%s:made" % id)


## A dish that's waiting to be given to this one, or "".
static func brings(who: String) -> String:
	for id: String in ALL:
		if ALL[id]["for"] == who and flag(id, "made") and not flag(id, "eaten"):
			return id
	return ""


static func eating(id: String) -> Array:
	var d: Dictionary = ALL[id]
	var out: Array = d.eat.duplicate()
	out.append_array(d.eat_salt if flag(id, "salt") else d.eat_plain)
	out.append(d.eat_dark if flag(id, "dark") else d.eat_gold)
	out.append_array(d.eat_on)
	if Town.here("moira"):
		out.append(d.eat_home)
	return out
