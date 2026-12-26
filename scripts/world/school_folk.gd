class_name SchoolFolk
extends Node3D
## Who lives at Cloudmere, where they are at what hour, and what they have to say. They tell her one thing
## each time she visits, ask her something, and remember what she answered. Pure words above, bodies below.
## Told things are StoryState flags: "school:tansy:0", and "school:tansy:0:1" for the answer she gave.

## Who they are, and by the hour: [from, where, which way they look].
const WHO := {
	"tansy": {"name": "Tansy Applewhite", "role": "Housekeeper", "body": "Tansy", "voice": "isolde",
		"day": [[0, Vector3(-9.6, 0, 0.6), 2.3], [6, Vector3(0, 0, -11.2), 0.4], [9, Vector3(-16.4, 0, -0.6), 1.2], [14, Vector3(-1.7, 0, -3.2), 1.4], [19, Vector3(-9.6, 0, 0.6), 2.3]]},
	"osbert": {"name": "Osbert Crumb", "role": "Cook", "body": "Osbert", "voice": "garrick",
		"day": [[0, Vector3(1.4, 0, -11.4), -0.3]]},
	"hollis": {"name": "Hollis Reed", "role": "Broom-keeper and gardener", "body": "Hollis", "voice": "rowan",
		"day": [[0, Vector3(-2.7, 0, 3.6), 1.7]], "glass": [2.4, 0, 4.6, -0.5]},
	"linnet": {"name": "Linnet", "role": "First-year", "body": "Linnet", "voice": "pippa", "small": true,
		"day": [[0, Vector3(-10.4, 0, -2.2), 0.8], [8, Vector3(2.6, 0, 4.6), 0.0], [19, Vector3(-10.4, 0, -2.2), 0.8]]},
	"basil": {"name": "Basil", "role": "First-year", "body": "Basil", "voice": "tobin", "small": true,
		"day": [[0, Vector3(-5.9, 0, 0.3), -2.4], [8, Vector3(8.0, 0, 0.8), 3.0], [15, Vector3(1.6, 0, 1.0), -1.2], [19, Vector3(-5.9, 0, 0.3), -2.4]]},
	"hesper": {"name": "Hesper Yarrow", "role": "Apothecary, before", "body": "Hesper", "voice": "moira", "day": []},
	"ottoline": {"name": "Ottoline Vane", "role": "Headmistress of the night school", "body": "Ottoline", "voice": "odile", "day": []},
	"corwin": {"name": "Corwin Hale", "role": "Clockmaker", "body": "Corwin", "voice": "vesper", "day": []},
	"pell": {"name": "Alder Pell", "role": "Courier to Aurelune", "body": "Pell", "voice": "barnaby", "day": []},
	"mirelle": {"name": "Mirelle", "role": "Musician", "body": "Mirelle", "voice": "zahra", "day": []},
	"linnea": {"name": "Linnea Fairweather", "role": "Gardener, upwards", "body": "Linnea", "voice": "juniper", "day": []},
	"sunniva": {"name": "Sunniva", "role": "Net-mender", "body": "Sunniva", "voice": "odile", "day": []},
	"dot": {"name": "Dot", "role": "Or possibly Dash", "body": "Dot", "voice": "pippa", "small": true, "day": []},
	"dash": {"name": "Dash", "role": "Or possibly Dot", "body": "Dot", "voice": "pippa", "small": true, "face": "dot", "day": []},
	"maelis": {"name": "Maelis", "role": "Keeper of the tree", "body": "Maelis", "voice": "elowen", "day": []},
	"tavren": {"name": "Tavren", "role": "Boatbuilder", "body": "Tavren", "voice": "marlow", "day": []},
	"fenna": {"name": "Fenna", "role": "Does the messages", "body": "Fenna", "voice": "pippa", "small": true, "day": []},
	"garrick_below": {"name": "Garrick Slate", "role": "Miner", "body": "Garrick", "voice": "garrick", "face": "garrick", "day": []},
	"posy": {"name": "Posy", "role": "First-year", "body": "Posy", "voice": "pippa", "small": true,
		"day": [[0, Vector3(-8.0, 0, -0.9), 0.2], [8, Vector3(9.8, 0, -4.1), -2.7], [15, Vector3(-9.3, 0, 1.0), 0.9], [19, Vector3(-8.0, 0, -0.9), 0.2]]},
}
const BELOW := ["garrick_below", "hesper", "ottoline", "maelis", "tavren", "fenna", "corwin", "mirelle", "linnea", "sunniva", "dot", "dash", "pell"]   # not at the school: under the mountain, and further off
## In order: "needs" is a flag it waits for, "sets" one it leaves. choices: [what she says, the answer, what they come back to].
const TALKS := {
	"tansy": [
		{"lines": ["Well, now. Well! Look who's come in by the front. Shoes! ...No, no, leave them on. You're not a pupil. You may bring in all the cloud you like.",
			"Tansy. You'll remember my hands better than my face, I should think. Thirty-one years of sheets.",
			"Your bed's made. I never gave it to anybody. I told them the mattress was haunted. It isn't. I only like to be ready."],
			"choices": [["You kept it for me?", "I keep one for everyone who might come back. It's a great many beds. It's the best part of the job.", "I aired your pillow this morning. I'd a feeling. I always have a feeling. Now and then I'm right."],
				["Is it all right to miss a place?", "It's what they're for, dear. You can't take a place with you, so you leave a bit of yourself behind in it to keep an eye on things. That's all it is.", "I've been thinking of what you asked me. I miss it too, and I live here."]]},
		{"needs": "school_names", "sets": "school_asked", "lines": ["You've been reading the board by your bed. You've got the look. ...It's the one with a line through it.",
			"She slept there before you did. Long before. Moira. She put frogs in my linen cupboard. They were very clean frogs.",
			"Eleven years ago she came up here by herself, one night, very late. She asked if she could have her old bed. In the morning the name was crossed out, and she'd gone.",
			"She'd done it herself. She said, 'That's so that nobody waits for me, Tansy.' I said that I'd wait for whom I liked.",
			"There's a bit of panel behind your bed that has never sat straight since. I dust round it. I thought, that isn't for me."]},
		{"needs": "school_note", "lines": ["So that's what was in there. I did wonder. I'm not going to ask to read it. ...What does she say?",
			"The bell. Oh. You used to hear it all the way down in your Moonwell, did you know that? She'd ring it on a clear evening, and count, and somebody down there would ring one back.",
			"It stops at the clouds now. We all pretend that it's the wind."],
			"choices": [["I'm going to mend it.", "I know you are, dear. You had just the same face about the frogs. No, that was her. You see what you've done? I've mixed you up.", "I've polished the bell rope. It's no use yet. It's ready, that's all."],
				["Did she say anything about me?", "She said, 'There'll be another one in that bed, some day. Give her the good blanket.' So I did.", "The good blanket's on your bed. It was always on your bed. I thought that you ought to know who it was from."]]},
		{"needs": "bell_mended", "lines": ["I was in the linen room, and it rang. Properly. Right through the floor. I sat down on the clean sheets. I've never done that in my life.",
			"And then, dear, from a long way down, somebody rang one back."]},
	],
	"linnet": [
		{"lines": ["Are you HER? You're the one who set fire to the examiner! They've put up a sign!",
			"I'm Linnet. I'm not looking out of the window. I'm looking at the window. It's different.",
			"Everybody else can fly already. I get on, and my feet don't come off the ground. My feet are very sensible."],
			"choices": [["My feet were like that, too.", "Really? YOURS? ...What did you do?  ...You just did it anyway? With the feet? Oh.", "I told my feet about your feet. We went up as high as a chair! I was allowed to scream."],
				["You don't have to like it yet.", "...Nobody's said 'yet' before. They said 'don't worry', and I wasn't, and then I was.", "I've been saying 'yet' to things. I don't like beetroot, YET. It works on nearly everything."]]},
		{"needs": "school:linnet:0", "lines": ["I looked OUT of the window today! For a whole minute. There's a cloud down there that looks like a cow.",
			"Mister Reed says that the brooms are frightened too, the first time. He says that somebody has to be the brave one, and it might as well be the one with hands."]},
		{"needs": "bell_mended", "lines": ["I flew round the bell! ROUND it! When it rang! I didn't fall off, I only went a bit sideways!"]},
	],
	"basil": [
		{"lines": ["Is it true that there are GLOOMLINGS? Is it true that you just TALK to them? I'd talk to one. I'd talk to a big one.",
			"I'm Basil. I've been told not to touch anything until Thursday. It's because of Tuesday.",
			"I mixed the blue one with the other blue one. They weren't the same blue."],
			"choices": [["What colour did it go?", "Nobody's EVER asked that! They all asked about the ceiling! It went GOLD. It was brilliant. It was only for a second.", "I wrote it down! Which blues! So it wasn't an accident, it was a RESULT. Miss Celandine said that was cheeky. She was smiling."],
				["Did you listen to it first?", "Listen? To a potion? ...It was sort of growling. Oh. OH.", "I listened to one! It hummed! So I waited, and it stopped, and it was FINISHED! That's all you have to do?!"]]},
		{"needs": "school:basil:0", "lines": ["When I've passed I'm going to live under a mountain and be friends with something enormous.", "Miss Applewhite says that I've got to finish my peas first. I don't see what they've got to do with it."]},
		{"needs": "hollow_met", "lines": ["You've BEEN there? Under the mountain? With things made of STONE? And they were soft in the MIDDLE?", "I KNEW it. I've always said that. I've said it about the head cook."]},
		{"needs": "calling:desk", "lines": ["Is it TRUE that you did the one with the COGS? Nobody does the one with the cogs!", "Miss Celandine says that if I still want to on Thursday, I can have your desk. I still want to. I've washed my hands and EVERYTHING."],
			"choices": [["Ask it how it is, before you ask it to do anything.", "How it IS? ...I asked the desk. I think it's all right. I think it's been lonely.", "I made a circle and it HELD something! It was only a pea. It went round for a whole hour. I was so proud of that pea."],
				["You'll be the only one in the room. It's rather nice.", "I won't, though. You were there. So that's two of us.", "I'm never the only one in there. I can feel where you leaned. There's a dent."]]},
	],
	"posy": [
		{"lines": ["Hello. I collect questions. I've four hundred and twelve. I don't mind if there isn't an answer. Those are the good ones.",
			"Number nine is, 'What does a cloud do on its day off?' Number three hundred is, 'Who decided on Tuesday?'",
			"May I have one of yours?"],
			"choices": [["What do you do when you don't know what you want?", "Oh, that's a very good one. That's going in the front. ...I think you try one on. Like a hat. You can always give it back.", "I tried on your question. I've decided I want to be a lighthouse. Only on weekdays."],
				["Why does it smell of rain before it rains?", "Four hundred and thirteen! I think the rain sends somebody ahead to see if we're in.", "I asked the rain. It didn't say. But it was very polite about it, and it came back the next day."]]},
		{"needs": "school_names", "lines": ["Did you see the crossed-out one? It's number eighty-eight. 'If you cross your name out, where does it go?'", "I think that it stays underneath. You can feel it with your thumb."]},
	],
	"garrick_below": [
		{"lines": ["Mind your head. No. You're all right. I'm the one who minds his head.", "I made those brackets. The curly ones. Eleven years in the dark, and not a spot of rust. It's too warm for rust.",
			"There's things about that look like stones. They aren't. I used to step round them, and say good morning.", "They'll come at you, if you're new. They're not being nasty. It's the crust that's cross. Crack the crust, and there's somebody in there."],
			"choices": [["You're not afraid of them?", "...I was, once. Then one sat on my foot, all one winter. It was the warmest foot I ever had.", "That one that sat on my foot came by. Brought a friend. I've two warm feet."],
				["What's at the bottom?", "Don't know. I went as far as the wall, and I heard it, and I came up. Thought, that's not mine to go and look at. Might be yours.", "Been thinking about you going down there. I'm not worried. I put the kettle on a good deal. But I'm not worried."]]},
		{"needs": "rails_run", "lines": ["You got the cart up. By yourself. ...I've been looking at that cart for eleven years.", "They're tipping out up top, now. Beside the smithy. It sounds like it used to. My dad would whistle, when he heard the first one."]},
		{"needs": "hollow_gate", "lines": ["The round door. It opened. For you.", "We used to eat our bread in front of it. Dad and me. He said it was only shy."]},
		{"needs": "hollow_done", "lines": ["You put your hand on it. ...Aye. I can tell. You've gone quiet in the same place that I did.", "It gave you something? It never gave anybody anything. We always asked for what we could carry.",
			"I'm going to hang the lamps. All the way down. A rail, and some lamps, and a bench at the bottom. It won't be for digging. It'll be for sitting."]},
	],
	"osbert": [
		{"lines": ["Mm. Sit. You've come a long way, and it's cold in the wind.", "Osbert. I cook. There's nothing to it. You look at who's come in, and you make what they need. People think it's about food.",
			"You need soup. Everybody who comes back needs soup."],
			"choices": [["How can you tell?", "It's in the way they hold the door. You held it for the draught, so that it could go out first. That's soup. Soup with bread.", "You held the door differently today. That's pie. I've put one in."],
				["Is there anything that you need?", "...Well. Do you know, I've cooked for two hundred a day for seventeen years, and I've not been asked that. Somebody to say if there's too much pepper.", "It was too much pepper. You had some on your nose, and you said that it was lovely. I put in less. I've been smiling about it."]]},
		{"needs": "school:osbert:0", "lines": ["The little one with the feet eats when she's told that it's flying food. It's potatoes. I'm not proud of it.", "You can tell children nearly anything, so long as it's potatoes."]},
	],
	"hollis": [
		{"lines": ["Careful, that one's asleep. The third broom. It had a late night.", "Hollis Reed. I look after the brooms and the glasshouse. It's one job, really. They both want to be left alone, by somebody who's nearby.",
			"Yours was up on the end peg for two years, before you took it. It used to turn round when you went past. I never told you. I thought that you knew."],
			"choices": [["Does it still think of here?", "I should say so. It'll have told the others about you. There's a good deal of showing off goes on, after dark.", "Brought yours a new ribbon. Violet. It asked. Don't look like that. You learn to tell."],
				["What does the glasshouse grow?", "Weather, mostly. You'd best come and see it for yourself. It doesn't do to describe weather to people.", "It's been good weather in the glasshouse. I think it knows when you're about."]]},
		{"needs": "school_note", "sets": "glass_open", "lines": ["A light that can't be put out. ...Who's been talking to you? No. Don't tell me. I had a letter from her, too. It was mostly about compost.",
			"You'd want a Storm Lamp. We haven't made one since before my time. It takes lightning, once it's set, and the storm that sets it hasn't woken up in eleven years.",
			"It's the clouds. They've each gone and sat on the wrong pot, and they won't shift for me. I've no puff. You've puff.",
			"Come over to the glasshouse, on the garden island. I'll go on ahead. Stand behind a cloud, and give it a spark, and it'll take the hint."]},
		{"needs": "glass_done", "lines": ["Well, I'm blowed. ...That's a joke. We've only the one, in here, and we all take turns with it.",
			"That's Stormglass. Pick it while it hums. It grows back overnight, so long as nobody shouts at it.",
			"They'll be doing lamps in the potions room. Young Basil's put it on the board. God help us all."]},
	],
}
## When there is nothing new to tell.
const SMALL := {
	"tansy": ["If you've any mending, leave it on the chair. I don't sleep much. I like a sock.", "I found a hatpin of yours. From your second year. It was in the ceiling.", "Stay the night, dear. The moon comes right in at that window. You'll remember."],
	"linnet": ["Watch! ...Did you see? BOTH feet! A bit!", "I'm not frightened of the stairs any more. That's not flying. But it's UP."],
	"basil": ["I haven't touched anything. Ask anyone. Don't ask Posy.", "What's the biggest thing you've ever made friends with?"],
	"posy": ["Number four hundred and twenty. 'Do brooms know that they're brooms?'", "I've stopped counting the ones that made people laugh. They're a different sort."],
	"osbert": ["Take a bun for the road down.", "Too thin. No. Just right. Take a bun anyway."],
	"garrick_below": ["Listen. ...There. In. And out.", "Kettle's on, if you want it. It's always on.", "A lantern puts your lamp right. Stand by it a minute. Nobody's counting."],
	"hollis": ["Wind's from the east. The brooms like that. They'll be silly all evening.", "Mind the ivy. It's ticklish."],
}

var only := ""               # "glass" for whoever is in the glasshouse
var _all := {}               # id -> SchoolPerson
static var _said := {}       # who has told her something this visit
static var _small := {}


static func _book(id: String) -> Array:
	return TALKS[id] if TALKS.has(id) else PellWords.TALKS[id] if PellWords.TALKS.has(id) else SettlerWords.TALKS[id]


static func _asides(id: String) -> Array:
	return SMALL[id] if SMALL.has(id) else PellWords.SMALL[id] if PellWords.SMALL.has(id) else SettlerWords.SMALL[id]


static func next(id: String) -> int:
	for i in _book(id).size():
		if not StoryState.has_flag("school:%s:%d" % [id, i]) and (not _book(id)[i].has("needs") or StoryState.has_flag(_book(id)[i].needs)):
			return i
	return -1


## What somebody says when she comes up to them: {"lines", and "talk" with its number if it is a new one}.
static func words(id: String) -> Dictionary:
	var i := next(id)
	if i >= 0 and (not _said.has(id) or _book(id)[i].get("needs", "") in ["school_names", "school_note", "glass_done", "rails_run", "hollow_gate", "hollow_done", "bell_mended"]):
		var lines: Array = []
		if not _said.has(id):
			lines.append_array(_remembers(id))
		lines.append_array(_book(id)[i].lines)
		return {"lines": lines, "talk": i}
	_small[id] = int(_small.get(id, -1)) + 1
	return {"lines": [_asides(id)[_small[id] % _asides(id).size()]]}


## The last answer she gave them, if they haven't come back to it yet.
static func _remembers(id: String) -> Array:
	for i in _book(id).size():
		for k in _book(id)[i].get("choices", []).size():
			var flag := "school:%s:%d:%d" % [id, i, k]
			if StoryState.has_flag(flag) and not StoryState.has_flag(flag + ":back"):
				StoryState.set_flag(flag + ":back")
				return [_book(id)[i].choices[k][2]]
	return []


static func told(id: String, i: int) -> void:
	_said[id] = true
	StoryState.set_flag("school:%s:%d" % [id, i])
	if _book(id)[i].has("sets"):
		StoryState.set_flag(_book(id)[i].sets)


static func answered(id: String, i: int, k: int) -> void:
	StoryState.set_flag("school:%s:%d:%d" % [id, i, k])


## She has just come: everybody has something to tell again.
func arrive() -> void:
	_said = {}
	for id: String in WHO:
		if id in BELOW:
			continue
		var out: bool = WHO[id].has("glass") and StoryState.has_flag("glass_open")   # over there, then
		if out != (only == "glass"):
			if _all.has(id):
				_all[id].queue_free()
				_all.erase(id)
			continue
		if not _all.has(id):
			var one := SchoolPerson.new()
			one.id = id
			add_child(one)
			_all[id] = one
		var at := place(id, Town.hour()) if not out else [0, Vector3(WHO[id].glass[0], 0, WHO[id].glass[2]), WHO[id].glass[3]]
		_all[id].position = at[1]
		_all[id].look(at[2])


static func place(id: String, hour: float) -> Array:
	var out: Array = WHO[id].day[0]
	for stop: Array in WHO[id].day:
		if hour >= stop[0]:
			out = stop
	return out


func person(id: String) -> SchoolPerson:
	return _all.get(id)
