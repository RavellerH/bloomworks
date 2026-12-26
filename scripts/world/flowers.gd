extends Node
## Wild flowers and what they mean. They grow in patches here and there, are picked by hand and are back
## the next morning; three of them make a bouquet, and a bouquet says something. Pure data;
## flowers_view.gd shows them.

signal changed

const SEED := 911
const A_PATCH := 3           # how many there are to pick in one
const PATCHES := 5           # of each, in its biome
const NEAR_HOME := {"poppy": 2, "sunflower": 2, "lavender": 2, "forget_me_not": 1}

## flower -> [the biome it grows in ("" for what a workshop grows), what it says in a word, what it says in a bouquet, what is written beside it].
const LANGUAGE := {
	"lavender": ["fields", "Rest", "Rest now. It's all right.", "Lavender says: put it down for a bit. It's for people who are tired and would never tell you."],
	"sunflower": ["desert", "Pride", "I'm so proud of you.", "A sunflower says: I saw what you did. It turns its whole face to look at you, so there's no use in being modest."],
	"rose": ["elder", "Dearness", "You're dear to me.", "A rose says: you're dear to me. To a sweetheart, to a grandmother, to a good friend. It only has the one word, and it means it every time."],
	"snowdrop": ["frost", "Hope", "It will get better.", "A snowdrop comes up through the snow. It says: not yet, but soon."],
	"sea_thrift": ["coast", "Staying", "I'm not going anywhere.", "Thrift grows on bare rock, in the wind, and holds on. It says: I'm staying."],
	"forget_me_not": ["marsh", "Remembering", "I remember. You don't have to say it again.", "Forget-me-nots are for people who miss somebody, and for people who are afraid of being missed out."],
	"poppy": ["ember", "Thanks", "Thank you. For all of it.", "A poppy says thank you. Properly. Not the kind you say when somebody holds a door."],
	"blossom": ["", "Beginning", "Let's start again from here.", "Sakura says: a new beginning. It falls after a week, so you'd better begin."],
	"moonpetal": ["", "Listening", "I'm listening.", "A moonpetal opens wider when someone hums. It says: go on, I'm listening."],
	"moonbloom": ["", "Trust", "Your secret's safe with me.", "A moonbloom only opens beside somebody it trusts. It's a very good way of saying that you'd never tell."],
}
## What each of them most needs to be told, and what they say when a bouquet tells them.
const LONGED_FOR := {
	"pim": ["sunflower", "Proud? Of ME? ...I'm going to put these by the oven. No, not by the oven, they'd wilt. I'm going to put ME by THEM."],
	"odile": ["sunflower", "Proud of me. In flowers. Out loud, in public, without so much as a warning. ...The colours are perfect. I'm perfectly all right. It's the pollen."],
	"marlow": ["sea_thrift", "Not going anywhere. That's my line, that is. I say that one to the road. Nobody's ever said it back."],
	"vesper": ["lavender", "Rest. I see. I shall put it in the diary. ...No. No, I shall sit down. Now. In this chair. Good heavens, there's a chair."],
	"wren": ["moonbloom", "Moonbloom! That's 'your secret's safe'! You KNEW I'd got one! Well, you've got to help me carry it, then, that's the rule!"],
	"juniper": ["moonpetal", "They're listening. You brought me flowers that listen. Everybody gives a gardener a trowel."],
	"isolde": ["forget_me_not", "Forget-me-nots. ...She used to press these in my library books. I'd be so cross. Would you put them where I can see them from the door?"],
	"barnaby": ["forget_me_not", "She carried these. When we were married. You couldn't have known that. ...I'll put them on the third stair."],
	"sorrel": ["lavender", "Rest. Lavender. That's my own prescription. I have written that on two hundred labels, and it has never once been handed back to me."],
	"fennick": ["moonpetal", "You're LISTENING! Everybody says 'mind out'! Nobody says 'go on'! ...I've forgotten what I was saying! It doesn't matter! You were LISTENING!"],
	"thessaly": ["poppy", "For all of it? ...Nobody thanks a librarian. They say 'shh' back. I shall press one. No, I shall press every one. I'll need a larger dictionary."],
	"orin": ["sea_thrift", "'I'm not going anywhere.' Do you know, stars say that. It's the only thing they say. It's a good deal nicer from nearby."],
	"nettie": ["poppy", "A thank-you! With NOTHING to sell back! I'm keeping it! I'm keeping the string! I'm keeping the bit of leaf!"],
	"zahra": ["sea_thrift", "Thrift. We pick it at the last cliff before the crossing. For luck, we say. It isn't for luck. It's so that something comes with us that knows how to stay."],
	"kito": ["blossom", "A beginning! I've got loads of middles! Do you know that I've never been given a beginning? I'm going to draw it before it falls off!"],
	"lumi": ["forget_me_not", "They're the same blue as the bell tower. Where my sister lives. ...You remembered that. I only told you once, and I was humming."],
	"amabel": ["blossom", "Starting again. That's... did you know that that's what I'm doing? I hadn't told anybody. I'd only told the flower press."],
	"moira": ["blossom", "Starting again. At my age. With my knees. ...Yes. Please. Let's."],
	"bramble": ["poppy", "Hm. Thanks, is it? Took somebody sixty years. ...Put them in water. Don't just stand there being nice."],
	"garrick": ["snowdrop", "Better, eh? ...Could be. There's one of these comes up by the mine door. I've been stepping round it."],
	"rowan": ["moonpetal", "Listening. I'm the one who listens. It's most of the job. ...I don't know where one puts it, when it comes the other way. May I hold on to it for a while?"],
	"elowen": ["snowdrop", "They come up by the third stone. I count them every year, and I tell each of them good morning. You've brought me the whole congregation."],
	"pippa": ["sunflower", "It's BIGGER THAN MY HEAD! It's PROUD OF ME! Tobin! TOBIN! There's a flower that's PROUD OF ME!"],
	"tobin": ["moonbloom", "It means you won't tell. I know. I looked it up. ...I wasn't going to ask you. But I'm glad."],
}
const KINDLY := ["Flowers. For me? They say '%s'. Well, now I've got to sit down.", "Look at those! '%s', is it? You do say things nicely.", "'%s'. I didn't know that I wanted to be told that.", "I'll put them in the window. '%s'. So that everybody can read it."]
## A rose, by who gets it.
const ROSES := {
	"sweetheart": ["A rose. In front of everybody. ...No, don't you dare take it back.", "I know what it says. I'd like you to say it anyway. ...Yes. Me, too.", "I'm going to be useless for the whole rest of the day. Thank you."],
	"candidate": ["That's a... you do know what those say? ...You do. I'll... I've got to go and stand over there for a minute.", "A rose. I'm going to pretend that it's a very friendly sort of rose. Until you tell me otherwise."],
	"friend": ["A rose! For a friend! Well, I'm honoured. I'm putting it where everybody has to walk past it.", "My grandmother used to say that you give a rose to whoever has been good to you. I'll try to deserve it."],
}

var picked: Dictionary = {}        # patch -> the day it was picked
var bouquets := 0
var _spots: Dictionary = {}


## Every patch: "flower:n" -> its place.
func spots() -> Dictionary:
	if not _spots.is_empty():
		return _spots
	var rng := RandomNumberGenerator.new()
	for flower: String in LANGUAGE:
		if LANGUAGE[flower][0] == "":
			continue
		for k in PATCHES:
			rng.seed = hash("%s%d" % [flower, k]) + SEED
			var at: Vector3 = Finds._somewhere(LANGUAGE[flower][0], rng)
			if at != Vector3.INF:
				_spots["%s:%d" % [flower, k]] = at
		for k: int in NEAR_HOME.get(flower, 0):
			rng.seed = hash("%s home %d" % [flower, k]) + SEED
			var at := _near_home(rng)
			if at != Vector3.INF:
				_spots["%s:%d" % [flower, PATCHES + k]] = at
	return _spots


## Out in the meadow, away from where she builds.
func _near_home(rng: RandomNumberGenerator) -> Vector3:
	for i in 400:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(48.0, 125.0)
		var y := Island.height(p.x, p.y)
		if y < Island.SEA_LEVEL + 0.8 or Island.flat_distance(p.x, p.y) < 7.0 or Biomes.river_distance(p.x, p.y) < 9.0 or Countryside.taken(p, 3.0) or WeaversLane.keeps(p) or Biomes.dominant(p.x, p.y) != "":
			continue
		if absf(Island.height(p.x + 1.2, p.y) - y) > 0.4 or absf(Island.height(p.x, p.y + 1.2) - y) > 0.4:
			continue
		if _spots.values().any(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(p) < 22.0):
			continue
		return Vector3(p.x, y, p.y)
	return Vector3.INF


static func flower_of(patch: String) -> String:
	return patch.get_slice(":", 0)


func in_bloom(patch: String) -> bool:
	return int(picked.get(patch, 0)) != Town.day()


func pick(patch: String) -> bool:
	if not spots().has(patch) or not in_bloom(patch):
		return false
	picked[patch] = Town.day()
	Factory.add_items(flower_of(patch), A_PATCH)
	changed.emit()
	return true


## What a bouquet of these says.
static func message(stems: Array) -> String:
	var said: Array[String] = []
	for flower: String in stems:
		if not LANGUAGE[flower][2] in said:
			said.append(LANGUAGE[flower][2])
	return " ".join(said)


## Hands three stems over as the day's gift, and returns what they say to it; "" if it can't be given.
func give(id: String, stems: Array) -> String:
	var need := {}
	for flower: String in stems:
		need[flower] = int(need.get(flower, 0)) + 1
	if stems.size() != 3 or not Hearts.can_gift(id) or not Factory.bag_missing(need).is_empty():
		return ""
	Factory.spend(need)
	Hearts.gave(id)
	bouquets += 1
	var longed: bool = LONGED_FOR[id][0] in stems
	Town.warm(id, (6 if longed else 3) + (1 if need.size() == 3 else 0))
	changed.emit()
	if longed:
		return LONGED_FOR[id][1]
	if "rose" in stems:
		var lines: Array = ROSES["sweetheart" if Hearts.stage(id) != "" else "candidate" if id in Hearts.CANDIDATES and Hearts.partner() == "" else "friend"]
		return lines[bouquets % lines.size()]
	return KINDLY[bouquets % KINDLY.size()] % LANGUAGE[stems[0]][2].trim_suffix(".")


func to_save() -> Dictionary:
	return {"picked": picked.duplicate(), "bouquets": bouquets}


func from_save(data: Dictionary) -> void:
	picked = {}
	for patch: String in data.get("picked", {}):
		picked[patch] = int(data.picked[patch])
	bouquets = int(data.get("bouquets", 0))
	changed.emit()
