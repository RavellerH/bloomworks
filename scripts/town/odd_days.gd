class_name OddDays
extends RefCounted
## Days that go a little differently: a shop that opens late, somebody who works into the night, a council meeting by
## the fountain. They say why when they're asked, and leave a note on the counter, so that nobody waits for anything.

const FIRST := 4                       # the days before this one go as they should: there's a town to get to know
const MANY := [1, 2, 1, 0, 2]          # how many a day
## people: [who, from, till, place, activity]. says: what they tell the witch about it. note: what lies on their counter.
const ALL := {
	"chapter": {"people": [["thessaly", 8.0, 10.5, "seat:1", "sit"]],
		"says": {"thessaly": "One more chapter, I said, and that was three chapters ago. The shop opens late today. It's a bookshop. It understands."},
		"note": {"thessaly": "I'm at the cafe, finishing a chapter. Take what you need and leave the coins"}},
	"flour": {"people": [["pim", 6.0, 8.5, "front:bakery", "talk"]],
		"says": {"pim": "We've run out of flour. A cafe! Bramble's lending me a sack, and I'm going to hear about it for weeks."},
		"note": {"pim": "Gone next door but three to borrow flour. Back soon! Help yourself"}},
	"feather": {"people": [["wren", 8.0, 10.0, "spot:pools", "idle"]],
		"says": {"wren": "There was a feather! A blue one, THIS long, and it blew this way. The hats can wait. That feather can't."},
		"note": {"wren": "Chasing a feather!! Back when I've got it"}},
	"buttonholes": {"people": [["odile", 18.0, 22.3, "counter:tailor", "idle"]],
		"says": {"odile": "Forty buttonholes by tomorrow morning. Don't tell me it's late. I know exactly how late it is."}},
	"coughs": {"people": [["sorrel", 18.0, 20.8, "counter:apothecary", "idle"]],
		"says": {"sorrel": "Half the town has a cough, so I'm making the syrup by the bucket. I'll be here until it's done."}},
	"sums": {"people": [["vesper", 20.0, 23.0, "counter:guild", "idle"]],
		"says": {"vesper": "I'm adding up the town's money. It came out different twice, so now I'm doing it a third time."}},
	"dark": {"people": [["fennick", 21.0, 24.0, "front:lab", "kneel"]],
		"says": {"fennick": "It only goes wrong in the dark. So I have to mend it in the dark. You see my problem."}},
	"sold_out": {"needs": "fountain_fixed", "people": [["bramble", 14.0, 17.0, "bench:2", "sit"]],
		"says": {"bramble": "Nearly everything was gone by two o'clock. So I'm sitting down. I'd forgotten how nice that is."},
		"note": {"bramble": "By the fountain, sitting down. Take what's left and leave the coins"}},
	"night_flowers": {"people": [["juniper", 20.0, 22.0, "garden:0", "kneel"]],
		"says": {"juniper": "These open after dark, and only for an hour. I couldn't go to bed and miss that, could I?"}},
	"day_off": {"people": [["barnaby", 13.0, 16.0, "seat:1", "sit"]],
		"says": {"barnaby": "All the rooms are clean and nobody's arriving. So today somebody can bring ME a cup of tea."},
		"note": {"barnaby": "Out for a cup of tea. The keys are on the hook"}},
	"shoe": {"people": [["nettie", 7.0, 9.5, "meet:spot.pools:0", "idle"], ["pippa", 7.4, 9.5, "meet:spot.pools:1", "idle"]],
		"says": {"nettie": "We're looking for a shoe. It's Pippa's. It's always Pippa's.", "pippa": "I took it off to run faster, and then I ran so fast that I don't know where it is!"},
		"note": {"nettie": "Looking for a shoe. Again. Take what you need, love"}},
	"council": {"people": [["isolde", 10.0, 12.0, "meet:plaza.2:0", "talk"], ["vesper", 10.0, 12.0, "meet:plaza.2:1", "talk"]],
		"says": {"isolde": "We're having the council meeting out here today. Vesper brought the papers and I brought the biscuits.", "vesper": "This is a proper council meeting. It's only that the hall was stuffy, and there are biscuits."},
		"note": {"vesper": "The council is meeting by the fountain today. Please come and say what you think"}},
	"spout": {"needs": "fountain_fixed", "people": [["fennick", 9.0, 11.0, "meet:plaza.5:0", "talk"], ["amabel", 9.0, 11.0, "meet:plaza.5:1", "talk"]],
		"says": {"fennick": "Amabel says the spout is two fingers off. I say it's one. So we came out to measure it.", "amabel": "It's two fingers off. I've measured it twice. Fennick has very wide fingers."},
		"note": {"fennick": "At the fountain, being right about something. Don't touch the green one"}},
	"daylight": {"needs": "fountain_fixed", "people": [["orin", 12.0, 15.0, "bench:3", "sit"]],
		"says": {"orin": "I thought I'd see what everybody does all day. It's very bright, isn't it? Is it always like this?"}},
	"barrow": {"needs": "fountain_fixed", "people": [["marlow", 12.0, 15.0, "bench:1", "sit"]],
		"says": {"marlow": "I've left the barrow on its own for once. Nobody in this town steals. I can't get used to it."},
		"note": {"marlow": "Sitting down for a bit. Leave the coins under the blue cup"}},
}

static var _day := -1
static var _about: Array = []


## What's different on a day. Nobody is in two of them, or in one while they've somebody to meet.
static func today(day: int) -> Array:
	if day < FIRST:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 6151 + 17
	var ids := ALL.keys()
	for k in range(ids.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var was: String = ids[k]
		ids[k] = ids[j]
		ids[j] = was
	var out := []
	var busy := {}
	for id: String in ids:
		if out.size() >= MANY[day % MANY.size()]:
			break
		if ALL[id].has("needs") and not StoryState.has_flag(ALL[id].needs):
			continue
		if ALL[id].people.any(func(p: Array) -> bool: return busy.has(p[0]) or not Town.here(p[0]) or _meets(p, day)):
			continue
		out.append(id)
		for p: Array in ALL[id].people:
			busy[p[0]] = true
	return out


static func _meets(p: Array, day: int) -> bool:
	return Company.MEETINGS.any(func(m: Dictionary) -> bool: return p[0] in m.who and (day % Company.EVERY) in m.days and m.hours[0] < p[2] and m.hours[1] > p[1])


## The one that somebody is in at the moment, or "". Whoever the story is waiting for keeps to their usual day.
static func of(who: String) -> String:
	if _day != Town.day():
		_day = Town.day()
		_about = today(_day)
	var h := Town.hour()
	for id: String in _about:
		for p: Array in ALL[id].people:
			if p[0] == who and h >= p[1] and h < p[2] and not _wanted(id):
				return id
	return ""


static func _wanted(id: String) -> bool:
	var step := Chapter.current()
	return ALL[id].people.any(func(p: Array) -> bool: return step.get("npc", "") == p[0] or Stories.due(p[0]))


static func spot(who: String) -> Array:
	var id := of(who)
	if id == "":
		return []
	for p: Array in ALL[id].people:
		if p[0] == who:
			return [p[3], p[4]]
	return []


## Why they're there, the first time she asks that day.
static func says(who: String) -> String:
	var id := of(who)
	var key := "odd:%s|%s" % [id, who]
	if id == "" or Remarks.heard.get(key, -1) == Town.day():
		return ""
	Remarks.heard[key] = Town.day()
	return ALL[id].says[who]


static func note(who: String) -> String:
	var id := of(who)
	return "" if id == "" else ALL[id].get("note", {}).get(who, "")
