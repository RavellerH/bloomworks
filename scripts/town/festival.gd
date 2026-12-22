extends Node
## The Lantern Festival: when it is, what the witch has done at it and what people say there. Pure
## data and state; festival_view.gd hangs the lanterns, festival_panel.gd asks for a wish.
##
## Every EVERY days the plaza fills from OPENS to CLOSES. It can also be called for a given day (the
## story does). Nothing at it can be missed for good: the next one offers the same.

signal changed

const FIRST := 7
const EVERY := 10
const HANGS := 8.0           # the lanterns go up in the morning
const OPENS := 17.0
const CLOSES := 23.5
const LINERS := 17           # places in the ring around the fountain

## Glowing Lanterns hung on the witch's behalf, and what the town gives in return at each count.
const HANG_GIFTS := {2: {"moon_dye": 2}, 5: {"star_ore": 4}, 10: {"moon_silk": 3}}
## Wisps caught in one round, and the prize.
const WISP_TIME := 40.0
const WISP_GIFTS := {6: {"sweet_elixir": 2}, 12: {"aether_mote": 4}, 18: {"wind_charm": 1}}

const WISHES := [
	["For the town", "May the ovens stay warm and the roofs stay on.", "Your lantern joins the others, and for a moment nobody can tell which one is whose."],
	["For someone here", "May they have a good year. They'll never know it was me.", "Somebody across the plaza looks up, and smiles, and couldn't tell you why."],
	["For Moira", "Wherever you are, there's soup.", "The lantern goes up very straight, as if it knew the way."],
	["For the one under the mountain", "Sleep well. We've got it from here.", "Your lantern leans north, against the wind, and keeps going."],
]
const SAYS := {
	"pim": "I've made lantern buns! They don't glow. I tried. We don't talk about the ones that glowed.",
	"odile": "Everyone looks better by lantern light. I say that as a professional. I should charge less in the evenings.",
	"marlow": "No stall tonight. I just walked about with my hands in my pockets. It's terrifying. I love it.",
	"vesper": "Attendance: everyone. Incidents: one, a hat, on fire, briefly. I'm marking it a success.",
	"wren": "The hat that caught fire was a prototype! It was SUPPOSED to be warm!",
	"juniper": "The moonpetals stay open for this. They're not supposed to. I've stopped telling them what they're supposed to do.",
	"isolde": "I used to be lifted up to hang the top one. Then I did the lifting. Now I sit underneath and approve.",
	"barnaby": "I shut the inn for one night a year. This one. There's a sign. It says 'You know where we are'.",
	"sorrel": "Dancing is excellent for the circulation. I will be observing the circulation from over here.",
	"fennick": "They stay UP! By THEMSELVES! Nobody will tell me how! Vesper says I'm not allowed a ladder!",
	"thessaly": "The first festival is in the ledger. 'Lanterns, forty. Rain, none. Marriages, three.' Somebody drew a little heart by it.",
	"orin": "I can't see a single star for all this light. I came anyway. I even brought the good scarf.",
	"nettie": "Look what I found under a bench! I don't know either! Isn't it a wonderful night?",
	"zahra": "We time the whole road for this. Nine years. Tell nobody that the caravan has a favourite.",
	"kito": "I tried to draw it once, from the hill. It came out as one dot. I kept the dot.",
	"lumi": "They're clapping on the wrong beat! All of them! Together! It's the best sound in the world!",
	"moira": "I could see these from up there, you know. A little smudge of gold. I used to say good evening to it.",
}
## What someone says after a dance.
const DANCED := {
	"odile": "You lead with your elbows. Don't ever change.", "marlow": "I stepped on you eleven times and you only sold me out twice.",
	"juniper": "I counted out loud, didn't I. I always count out loud.", "fennick": "No injuries! NO injuries! That's a personal best!",
	"orin": "I watched my feet the whole time. Then I watched you, and my feet were fine.", "zahra": "You dance like someone who has always known the road. Again next time.",
}
const DANCED_ANYONE := ["Oh, I haven't laughed like that since spring!", "My knees will write to you about this in the morning.", "Again next festival? I'll practise. I won't, but I'll say I did."]

var called := 0              # a day it was called for, besides the usual ones
var hung := 0                # lanterns given at this one
var wished := false
var danced: Dictionary = {}  # id -> true
var best := 0                # most wisps caught, ever
var _gifts: Array = []       # what this one has already given, "hang|5", "wisp|12"
var _of := 0                 # the day `hung` and the rest belong to
var _was := ""


func _process(_delta: float) -> void:
	var now := "%s|%s|%s" % [Town.day(), today(), is_open()]
	if now != _was:
		_was = now
		if today() and _of != Town.day():
			_of = Town.day()
			hung = 0
			wished = false
			danced = {}
			_gifts = []
		changed.emit()


func is_day(day: int) -> bool:
	return day == called or (day >= FIRST and (day - FIRST) % EVERY == 0)


func today() -> bool:
	return is_day(Town.day())


## Lanterns are hanging, though it may not have begun.
func hanging() -> bool:
	return today() and Town.hour() >= HANGS


func is_open() -> bool:
	return today() and Town.hour() >= OPENS and Town.hour() < CLOSES


func next_day() -> int:
	var day := Town.day() + (1 if Town.hour() >= CLOSES else 0)
	while not is_day(day):
		day += 1
	return day


## Holds it on the first evening there is still time for.
func call_soon() -> void:
	called = Town.day() + (0 if Town.hour() < OPENS + 1.0 else 1)
	changed.emit()


## Where someone stands in the ring, and what they do there.
func spot(id: String) -> Array:
	var i: int = Town.NPCS.keys().find(id)
	return ["fest:%d" % i, ["dance", "talk", "dance", "idle"][i % 4]]


## Hangs one of the witch's own lanterns. Returns what the town gives back, {} for nothing yet, and
## leaves the count alone when there is none in the bag.
func hang() -> Dictionary:
	if not is_open() or not Factory.bag_missing({"glowing_lantern": 1}).is_empty():
		return {}
	Factory.spend({"glowing_lantern": 1})
	hung += 1
	changed.emit()
	return _reward("hang", hung, HANG_GIFTS)


## The end of a round with the wisps.
func caught(count: int) -> Dictionary:
	best = maxi(best, count)
	changed.emit()
	return _reward("wisp", count, WISP_GIFTS)


## Everything newly earned at `count`, put in the bag.
func _reward(kind: String, count: int, gifts: Dictionary) -> Dictionary:
	var got := {}
	for at: int in gifts:
		var key := "%s|%d" % [kind, at]
		if count >= at and not key in _gifts:
			_gifts.append(key)
			for item in gifts[at]:
				got[item] = int(got.get(item, 0)) + int(gifts[at][item])
				Factory.add_items(item, gifts[at][item])
	return got


func wish(i: int) -> String:
	if not is_open() or wished:
		return ""
	wished = true
	if i == 1:   # the witch's partner, or whoever she is closest to
		var dear := Hearts.partner()
		for id in Town.friendship:
			if Hearts.partner() == "" and (dear == "" or Town.friendship[id] > Town.friendship.get(dear, 0)):
				dear = id
		if dear != "":
			Town.warm(dear, 3)
	changed.emit()
	return WISHES[i][2]


func can_dance(id: String) -> bool:
	return is_open() and not danced.has(id)


func dance(id: String) -> String:
	danced[id] = true
	Town.warm(id, 3)
	changed.emit()
	return DANCED.get(id, DANCED_ANYONE[danced.size() % DANCED_ANYONE.size()])


func hint(kind: String) -> String:
	if not is_open():
		return "The Lantern Festival opens at %d:00" % int(OPENS)
	match kind:
		"hang":
			var have := int(Factory.totals.get("glowing_lantern", 0))
			return "E  Hang a Glowing Lantern (%d hung)" % hung if have > 0 else "Bring Glowing Lanterns to hang (%d hung)" % hung
		"wish":
			return "Your wish is on its way up" if wished else "E  Let a wish lantern go"
		"wisps":
			return "E  Open the wisp jar" + (" (best %d)" % best if best > 0 else "")
	return ""


func to_save() -> Dictionary:
	return {"called": called, "hung": hung, "wished": wished, "danced": danced.keys(), "best": best, "gifts": _gifts.duplicate(), "of": _of}


func from_save(data: Dictionary) -> void:
	called = int(data.get("called", 0))
	hung = int(data.get("hung", 0))
	wished = bool(data.get("wished", false))
	best = int(data.get("best", 0))
	_gifts = data.get("gifts", []).duplicate()
	_of = int(data.get("of", 0))
	danced = {}
	for id in data.get("danced", []):
		danced[id] = true
	_was = ""
	changed.emit()
