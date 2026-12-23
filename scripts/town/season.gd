class_name Season
extends RefCounted
## The town's four seasons. Each one leads up to its festival and ends with it, so the calendar in
## festival.gd is all there is to know. Nothing about the factory or what grows depends on them.
## season_view.gd dresses the town; the light, the air and people's clothes follow along.

const ALL := {
	"lantern": {"name": "Lantern Season", "begins": "Lantern Season. There's a paper lantern by every door",
		"crown": Color(1, 1, 1, 0), "sun": Color("ffcf94"), "falls": [Color("ffc4dc"), Color("fff0f4")], "much": 0.16,
		"cloth": [Color("ffd1e6"), Color("ffe3a3"), Color("f4a6a6"), Color("c9b6ff"), Color("ffb38a"), Color("a7a1c8")], "hats": ["", "", "", "beret", "straw_hat"]},
	"bloom": {"name": "Blossom Season", "begins": "Blossom Season. Everybody has flowers in their hair",
		"crown": Color(1.0, 0.72, 0.84, 0.45), "sun": Color("ffe9ef"), "falls": [Color("ff9cc4"), Color("ffe3ee")], "much": 0.75,
		"cloth": [Color("ffd1e6"), Color("fff0f4"), Color("c9b6ff"), Color("b8e6a0"), Color("9fd8ff"), Color("ffe3a3")], "hats": ["flower_crown", "flower_crown", "straw_hat", ""]},
	"harvest": {"name": "Harvest Season", "begins": "Harvest Season. The trees have turned, and it smells of apples",
		"crown": Color(0.93, 0.50, 0.20, 0.88), "sun": Color("ffb765"), "falls": [Color("e8893c"), Color("d9b04a")], "much": 0.55,
		"cloth": [Color("c98a6a"), Color("d9a441"), Color("a8574a"), Color("8fae7a"), Color("b98552"), Color("7f6a9f")], "hats": ["straw_hat", "beret", "beret", ""]},
	"stars": {"name": "Starlight Season", "begins": "Starlight Season. There's frost on the trees, and a star on every step",
		"crown": Color(0.80, 0.88, 1.0, 0.86), "sun": Color("cfe0ff"), "falls": [Color("ffffff"), Color("dfeaff")], "much": 0.60,
		"cloth": [Color("7f9fc4"), Color("dfe6f4"), Color("a7a1c8"), Color("6f8fb0"), Color("c9b6ff"), Color("b0607a")], "hats": ["beret", "beret", "", ""]},
}
## A word in passing about the time of year.
const PASSING := {
	"lantern": ["I've hung ours crooked. On purpose", "Doesn't it look warm?", "Mind the lantern!"],
	"bloom": ["You've got petals on your hat", "Everything's out at once!", "Smell that!"],
	"harvest": ["Crunch, crunch", "There's pie later", "Have an apple"],
	"stars": ["Cold nose, warm soup", "Look, your breath!", "Mittens, dear"],
}
## What some of them say when it has turned, once each time it comes round.
const SAYS := {
	"lantern": {"pim": "I light ours before the oven now. It's the first nice thing I do every day. The oven's the second.", "isolde": "I walk home the long way in Lantern Season. You'd be surprised how many people do, once it's pretty.",
		"rowan": "Forty lit doors, and forty lanterns. I've had to start counting in pairs.", "barnaby": "Come in, come in. No, stay out there a minute first, and look at it. Then come in.", "wren": "They're all little hats for lights! Nobody else sees it!"},
	"bloom": {"juniper": "They all woke up in the same night. I didn't sleep. I didn't want to.", "odile": "Wear the pale one tomorrow. The one you think is too much. Nothing is too much in Blossom Season.",
		"sorrel": "Sneezing, sighing and falling in love. I've a shelf for each. Which one have you got?", "lumi": "I've put a flower in the fiddle! It sounds exactly the same! It FEELS different!", "vesper": "Four hundred petals on my desk. I have filed them under 'correspondence'."},
	"harvest": {"bramble": "Now we're getting somewhere. Proper weather for an oven. Bring me apples.", "marlow": "Everything's the colour of a good coat. I sell twice as much and I don't know why.",
		"garrick": "Good time of year. Ground's still warm. Air isn't. You want a scarf.", "thessaly": "I've been using leaves as bookmarks. I now have rather more leaves than books.", "moira": "Your mother used to jump in every single heap. I used to rake them up again. I'd give a great deal to be cross about it."},
	"stars": {"orin": "The nights are at their longest. I know that one isn't supposed to be pleased about it.", "fennick": "I heated the bench! All of it! You can sit on it for EIGHT SECONDS!",
		"nettie": "Mittens, pet! I've got forty! None of them match! That means that they all do!", "elowen": "The whole valley has come up to my weather. I feel that I ought to have baked something.", "barnaby": "There's a chair by the fire with your shape in it. Go on. The world can wait till you've thawed."},
}


static func on_day(day: int) -> String:
	if day <= Festival.FIRST:
		return "lantern"
	return Festivals.ORDER[ceili((day - Festival.FIRST) / float(Festival.EVERY)) % Festivals.ORDER.size()]


static func now() -> String:
	return on_day(Town.day())


static func about() -> Dictionary:
	return ALL[now()]


## How many seasons there have been before this one.
static func count() -> int:
	return maxi(ceili((Town.day() - Festival.FIRST) / float(Festival.EVERY)), 0)


## What `id` has to say about the turn of the year, or "". It counts as said.
static func word(id: String) -> String:
	var line: String = SAYS[now()].get(id, "")
	var key := "%s|season" % id
	if line == "" or int(Remarks.heard.get(key, -1)) == count():
		return ""
	Remarks.heard[key] = count()
	return line
