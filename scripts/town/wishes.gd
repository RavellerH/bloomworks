class_name Wishes
extends RefCounted
## Now and then Odile says a thing she would like to see somebody wear: not a dress, only a feeling. The
## witch goes and puts on whatever she thinks it is. There is no right answer, and Odile says what she
## sees. It is a present to be asked.

const HEARTS := 2
const EVERY := 4             # days from one answered wish to the next
## [what she asks for, what she calls it after].
const ALL := [
	["Do something for me. Put on whatever you'd wear for a misty morning with nowhere to be. I want to see what you think that looks like.", "A misty morning"],
	["I'm stuck on a sleeve. Help me. Go and dress like the last evening of summer, and then come back and stand there.", "The last evening of summer"],
	["Somebody asked me for 'brave' today. I hadn't an idea. What does brave look like on you?", "Brave"],
	["If you were a letter that somebody had waited a year for, what would you be wearing? Don't answer. Show me.", "A letter, a year late"],
	["I dreamed of a garden at two in the morning. I'd like to see it again. Would you mind being it?", "A garden at two in the morning"],
	["Wear something that nobody would ever expect of you. I shan't say why. I don't know why.", "Something unexpected"],
	["Dress for tea with the moon. She's not formal, I believe, but she notices.", "Tea with the moon"],
	["I'd like to see 'I'm perfectly all right on my own, thank you'. In whatever colour that is.", "All right on her own"],
	["Wear what you'd have worn at seven, if they had let you.", "Seven, and allowed"],
	["Come to me as the sound of rain on a roof when one needn't go out. I know. Do it anyway.", "Rain on the roof"],
]
## What she sees in the colours, and in the cut of it. The first that fits.
const COLOURS := {
	"dark": ["You've gone right down into the dark of it. One has to come close to see it's not black at all. That's a secret, worn on the outside.", "Night colours. And your face like the lamp in it. Yes."],
	"pale": ["So pale. As though it might not be there if I looked too hard. I'm looking very gently.", "Hardly any colour, and all of it meant. That takes nerve."],
	"rose": ["Pink, and not one bit sorry for it. Good. It has been apologising for itself for far too long.", "That rose is the inside of a shell. One holds one's breath."],
	"gold": ["You've put the lamps on. The whole shop's warmer.", "Honey and brass. I can practically hear it hum."],
	"green": ["Green, as if you'd been out there long enough for it to take you in.", "It's the green that you get under leaves. I've tried for years to dye that."],
	"blue": ["That blue goes on for miles. I'd like to be a small boat on it.", "Cool as a sheet on a line. I feel better for looking at you."],
	"violet": ["Violet. The hour when they've not yet lit the street. You've got it exactly.", "That's the colour of nearly saying something."],
}
const CUTS := {
	"trousers": ["And trousers, so that you could leave at any moment. Or stay, on purpose.", "And you can climb in it. A thing one can climb in is always telling the truth."],
	"grand": ["And all that skirt! It gets to the door before you, and it waits for you after.", "And the size of it. You're not taking up room. You're giving the room something to do."],
	"soft": ["And it moves when you breathe. I'd leave every stitch.", "And nothing about it is trying. I spend my life telling people not to try."],
	"wrapped": ["And you've wrapped yourself up as if you were a present. From you, to you.", "And something at the shoulders, to keep it all in. I always think that a cloak is a sort of a house."],
}
const LAST := ["Don't change a thing. I've got my sleeve.", "I'm writing it down before it goes. Take these. You've earned them by standing there.", "I couldn't have made it. I'd not have thought of it. That's the best thing I ever get to say."]
const GIVES := [{"moon_silk": 1}, {"moon_dye": 2}, {"cloud_cloth": 4}, {"cloud_thread": 6}]


## What Odile opens a talk with, if it is about this: {} or {say, gives}.
static func next(id: String, look: Dictionary) -> Dictionary:
	if id != "odile" or int(Town.friendship.get(id, 0)) < HEARTS:
		return {}
	var open := int(Remarks.heard.get("wish|open", 0))
	var many := int(Remarks.heard.get("wish|many", 0))
	if open == 0:
		if Town.day() < int(Remarks.heard.get("wish|day", -EVERY)) + EVERY:
			return {}
		Remarks.heard["wish|open"] = many % ALL.size() + 1
		Remarks.heard["wish|look"] = _mark(look)
		return {"say": ALL[many % ALL.size()][0]}
	if int(Remarks.heard.get("wish|look", 0)) == _mark(look):
		return {}
	Remarks.heard.erase("wish|open")
	Remarks.heard["wish|many"] = many + 1
	Remarks.heard["wish|day"] = Town.day()
	var gives: Dictionary = GIVES[many % GIVES.size()]
	for item: String in gives:
		Factory.add_items(item, gives[item])
	Town.warm("odile", 2)
	return {"say": sees(look, many), "gives": gives}


## The wish that is open, in a few words, or "".
static func open_now() -> String:
	var open := int(Remarks.heard.get("wish|open", 0))
	return ALL[open - 1][1] if open > 0 else ""


static func sees(look: Dictionary, turn: int) -> String:
	return "%s %s %s" % [COLOURS[colour_of(look)][turn % 2], CUTS[cut_of(look)][(turn / 2) % 2], LAST[turn % LAST.size()]]


## The skirt says most about the colour; a robe is all there is.
static func colour_of(look: Dictionary) -> String:
	var c := Color(look.top[1] if look.top[0] == "robe" else look.skirt[1])
	if c.v < 0.42:
		return "dark"
	if c.s < 0.17:
		return "pale"
	var h := c.h * 360.0
	if h < 22.0 or h >= 315.0:
		return "rose"
	if h < 66.0:
		return "gold"
	if h < 165.0:
		return "green"
	return "blue" if h < 245.0 else "violet"


static func cut_of(look: Dictionary) -> String:
	if look.top[0] != "robe" and look.skirt[0] in ["breeches", "wide", "balloon", "shorts"]:
		return "trousers"
	if look.back[0] in ["short", "stars", "leaves", "hood"]:
		return "wrapped"
	return "grand" if look.skirt[0] in ["gown", "train", "tiers", "bloom", "dusk", "fall", "leaf", "quince"] else "soft"


## A number small enough to go into a save and come out again as it was.
static func _mark(look: Dictionary) -> int:
	return absi(str(look).hash()) % 1000000007
