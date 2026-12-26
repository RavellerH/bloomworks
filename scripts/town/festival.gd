extends Node
## The festivals: when each is, what the witch has done at it and what people say there. Pure data and
## state; what each one is like is in festivals.gd, festival_view.gd dresses the plaza,
## festival_panel.gd asks the one question.
##
## Every EVERY days the plaza fills, each festival in its turn. The Lantern Festival can also be called
## for a given day (the story does). Nothing at one can be missed for good: it comes round again.

signal changed

const FIRST := 7
const EVERY := 5
const HANGS := 8.0           # the plaza is dressed in the morning
const LINERS := 24           # places in the ring around the fountain

## What someone says after a dance.
const DANCED := {
	"odile": "You lead with your elbows. Don't ever change.", "marlow": "I stepped on you eleven times and you only sold me out twice.",
	"juniper": "I counted out loud, didn't I. I always count out loud.", "fennick": "No injuries! NO injuries! That's a personal best!",
	"amabel": "I'd worked out all the angles. And then you laughed, and I forgot every one, and it went much better.",
	"orin": "I watched my feet the whole time. Then I watched you, and my feet were fine.", "zahra": "You dance like someone who has always known the road. Again next time.",
}
const DANCED_ANYONE := ["Oh, I haven't laughed like that since spring!", "My knees will write to you about this in the morning.", "Again next festival? I'll practise. I won't, but I'll say I did."]

var called := 0              # a day the Lantern Festival was called for, besides the usual ones
var hung := 0                # things given at this one
var wished := false
var danced: Dictionary = {}  # id -> true
var bests: Dictionary = {}   # festival -> most caught in one round of its game, ever
var together: Dictionary = {}  # festival -> [the day it was last done together, how many times]
var still := false           # nobody dances while something is being handed round
var _gifts: Array = []       # what this one has already given, "hang|5", "wisp|12"
var _of := 0                 # the day `hung` and the rest belong to
var _was := ""


func _process(_delta: float) -> void:
	var now := "%s|%s|%s" % [Town.day(), today(), is_open()]
	if now != _was:
		_was = now
		if StoryState.has_flag("festival_called") and not StoryState.has_flag("chapter_6") and called < Town.day():
			called = Town.day()   # the story waits for lanterns, so they are lit again until she comes
		if today() and _of != Town.day():
			_of = Town.day()
			hung = 0
			wished = false
			danced = {}
			_gifts = []
		changed.emit()


func is_day(day: int) -> bool:
	return day == called or (day >= FIRST and (day - FIRST) % EVERY == 0)


## Which festival a day has.
func kind_on(day: int) -> String:
	if day == called or day < FIRST:
		return "lantern"
	return Festivals.ORDER[int((day - FIRST) / float(EVERY)) % Festivals.ORDER.size()]


func kind() -> String:
	return kind_on(Town.day())


## Everything about today's festival (see festivals.gd).
func about() -> Dictionary:
	return Festivals.ALL[kind()]


func today() -> bool:
	return is_day(Town.day())


## Lanterns are hanging, though it may not have begun.
func hanging() -> bool:
	return today() and Town.hour() >= HANGS


func is_open() -> bool:
	return today() and Town.hour() >= about().opens and Town.hour() < about().closes


func next_day(which := "") -> int:
	var day := Town.day()
	while not is_day(day) or (which != "" and kind_on(day) != which) or (day == Town.day() and Town.hour() >= Festivals.ALL[kind_on(day)].closes):
		day += 1
	return day


func lanterns_lit() -> bool:
	return is_open() and kind() == "lantern"


## Holds it on the first evening there is still time for.
func call_soon() -> void:
	called = Town.day() + (0 if Town.hour() < Festivals.ALL.lantern.opens + 1.0 else 1)
	changed.emit()


## Where someone stands in the ring, and what they do there.
func spot(id: String) -> Array:
	var i: int = Town.NPCS.keys().find(id)
	return ["fest:%d" % i, "idle" if still else ["dance", "talk", "dance", "idle"][i % 4]]


## What one gift at the stand takes from the bag.
func price() -> Dictionary:
	return {about().offer.item: int(about().offer.get("amount", 1))}


## Gives one of what this festival asks for. Returns what the town gives back, {} for nothing yet, and
## leaves the count alone when there isn't enough in the bag.
func hang() -> Dictionary:
	if not is_open() or not Factory.bag_missing(price()).is_empty():
		return {}
	Factory.spend(price())
	hung += 1
	changed.emit()
	return _reward("hang", hung, about().offer.gifts)


## The end of a round of the game.
func caught(count: int) -> Dictionary:
	bests[kind()] = maxi(best(), count)
	changed.emit()
	return _reward("wisp", count, about().game.gifts)


func best() -> int:
	return int(bests.get(kind(), 0))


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
	return about().choice.of[i][2]


func can_dance(id: String) -> bool:
	return is_open() and not danced.has(id)


func dance(id: String) -> String:
	danced[id] = true
	Town.warm(id, 3)
	changed.emit()
	return DANCED.get(id, DANCED_ANYONE[danced.size() % DANCED_ANYONE.size()])


func hint(stand: String) -> String:
	var now := about()
	if not is_open():
		return "%s opens at %d:00" % [now.name, int(now.opens)]
	match stand:
		"hang":
			return "%s%s (%d %s)" % ["E  " if Factory.bag_missing(price()).is_empty() else "", now.offer.hint if Factory.bag_missing(price()).is_empty() else now.offer.lack, hung, now.offer.count]
		"wish":
			return now.choice.after if wished else "E  " + now.choice.hint
		"wisps":
			return "E  " + now.game.hint + (" (best %d)" % best() if best() > 0 else "")
	return ""


func to_save() -> Dictionary:
	return {"called": called, "hung": hung, "wished": wished, "danced": danced.keys(), "best": bests.duplicate(), "together": together.duplicate(true), "gifts": _gifts.duplicate(), "of": _of}


func from_save(data: Dictionary) -> void:
	called = int(data.get("called", 0))
	hung = int(data.get("hung", 0))
	wished = bool(data.get("wished", false))
	var old = data.get("best", {})      # one number, while there was only the one festival
	bests = {"lantern": int(old)} if not old is Dictionary else {}
	if old is Dictionary:
		for which in old:
			bests[which] = int(old[which])
	together = data.get("together", {}).duplicate(true)
	_gifts = data.get("gifts", []).duplicate()
	_of = int(data.get("of", 0))
	danced = {}
	for id in data.get("danced", []):
		danced[id] = true
	_was = ""
	changed.emit()
