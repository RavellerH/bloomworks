class_name Onward
extends RefCounted
## Where there is another story to be had: who has something to ask her now, and what the rest are waiting for.
## The page and the pointer take it from here once the main story is told, and in between.

## What people ask, in their own words, when she talks to them. In the order they are pointed out.
const ASKS := {
	"vesper_book": ["I have started a new book for the town. The first page is blank. I have been looking at it since Tuesday.", "A town grows when its makers do. I'd like you to go first. It's on the stand, outside the Guild Hall."],
	"odile_blue_hem": ["You've good hands. I noticed that before I noticed your hat. I need somebody to hold the other end of something.", "It's a blue. The blue that a white thing goes under a full moon. Two Moon Potions would do it, I think. It's for a customer."],
	"juniper_facing": ["You've got knees that work. I've got six gaps along the front bed, and a feeling about them.", "Six Moonpetals. I'd like you to put them in, not me. Facing the path. Do be sure that they're facing the path."],
	"marlow_unsigned": ["You couldn't spare me five Moon Potions, could you? For the evening boat. It's nothing. It's trade.", "I shan't be on it. I only wave. ...It goes out light, some nights, and I don't like to see that. That's all it is."],
	"wren_lost_colour": ["LOOK at my elbows! They're PINK! I've been dyeing since Tuesday! It's not even for a hat! It IS for a hat. It's complicated!", "Two Sweet Elixir would brighten it. Don't ask me what it's the colour of! I'll tell you when it's RIGHT!"],
	"sorrel_stillroom": ["There's a cold draught in my shop. It comes from the tall shelf by the side wall, the one with the good jars.", "Those jars were my teacher's, and I don't touch that shelf. I'd like somebody else to look behind it. ...You, if you're willing."],
	"odile_mirror": ["Tell me I'm being silly. One of my tall mirrors shows a room that isn't mine.", "I've turned it to the wall twice, and felt rude both times. Would you look into it? I think that it wants a witch."],
	"moira_star": ["Eleven years I sat up with her, my love, and she talked in her sleep. It was always the same place.", "You've seen that great chart, with every arrow pointing at nothing. I think it's pointing there. Somebody ought to ask her. I think it's you."],
	"orin_bell": ["Since your school bell was mended I've listened for it every evening. And nine seconds after it, from the north, something answers.", "There's only sea, to the north. I've hung up a little bell by the stargazing spot. I can't quite bring myself to ring it. Would you?"],
	"orin_song": ["There's a small star that I've watched for nineteen years. It twinkles. On the night you came home, it stopped.", "All at once, as you do when you think that you've heard your name. I'd so like to know what it's listening for."],
	"rowan_cloud": ["There's a cloud. Out over the west. Twelve evenings running, and it goes against the wind.", "It gets so far, and it stops, and it stands there. I can't leave the gate. You've got somebody who can fly."],
	"amabel_bird": ["Nine trunks, and eight of them are springs. I thought that I'd begin with something small. So that if it goes wrong, it goes wrong quietly.", "It's a bird. It doesn't do anything. ...You don't mind that it doesn't do anything? Then would you help me with it?"],
	"amabel_tram": ["Where I grew up, the trams have got a front and a back, and it matters a great deal which end you get in at.", "I drew one without, when I was twenty. And Oma Bramble's knees have never once been up to the overlook. So I had an idea."],
	"amabel_dock": ["I've asked the town for somewhere to moor something. I'd rather not say what, yet.", "I've pinned up some paper, with a question on it. I can't look. Would you read them first? By yourself, in case?"],
	"amabel_sky": ["I was twenty, and I drew a town. They asked me what it was for, and I said, 'It's so that people can see each other's roofs.' And they laughed.", "I've been unfolding it, a bit at a time, ever since I came. There's one part missing. I don't think it's one that I can make by myself."],
	"pippa_admiral": ["We're playing hide-and-seek with a FISH! He's called the Admiral, he's got a HAT, and he's been winning for SIX DAYS!", "He hides at the BOTTOM! We're not allowed at the bottom! Are YOU allowed at the bottom?"],
	"marlow_lost_goods": ["You've been down to my boat. No, no, it's all in the past. ...Five crates, there were.", "They drifted off toward Pearlhaven, south-west, into the drowned town. It's all in the past. But if you happened to be swimming by?"],
	"wren_pearl_hat": ["I've dreamt of a hat! Three nights running! And it's under the SEA, every single time!", "Three Moon Pearls and a length of Moon Silk would get it out of my head and onto yours. They lie at the bottom of the lake. Will you?"],
	"fennick_cable_car": ["The cable car! Up Frostpeak! It came off its wheel years ago, and everybody says it's broken. I say it's RESTING.", "Eight planks, something to drink, and some encouragement. I've got the encouragement. Can you do the rest?"],
	"garrick_lamps": ["I made a lamp bracket when I was sixteen. It had a curl on it that held no weight. I'd like to make it again.", "Four Copper Leaf. The copperbloom grows down in Hollowhearth, and an Ember Hearth beats it flat. No hurry."],
	"fennick_music_box": ["A box! That remembers TUNES! I've had the idea four times today, so it must be a good one!", "It needs a Singing Lens, from the Echo Crystal, by the still water in Hollowhearth. Would you? I'll hum at it!"],
	"odile_moonsilver": ["I've drawn a diadem that nobody could afford and nothing could be made from. And then somebody showed me Moonsilver.", "Two bars, and an evening without interruptions. I can manage the evening."],
}
const YES := "I'd love to help."
const NO := "Not just now."
const THANKS := "Oh, good. It's in your journal, if you'd like to look at it again."
const ANOTHER_DAY := "Of course. It'll keep."

## What has to happen before somebody asks: [who knows about it, what they say of it].
const OPENS := {
	"hollow_met": ["garrick", "keeps the key to the old mine. He won't let you in without a Storm Lamp. You can learn to make one at Cloudmere: fly up through the ring over the workshop"],
	"bell_mended": ["orin", "listens for the old school bell. It wants a small piece of silver, from the very bottom of the old mine"],
	"ever_home": ["moira", "will have something to ask you about the stars, once you've helped Orin with the bell in the north"],
	"star_home": ["orin", "is watching one small star. He'll ask for your help once you've helped Moira with her drawings"],
	"town:amabel": ["vesper", "thinks that somebody might write to us from far away, once the town's book has been begun"],
	"town:rank3": ["amabel", "has another drawing to show you, once the town has grown a little. See Vesper's book, outside the Guild Hall"],
	"town:rank4": ["amabel", "has something to ask you, once the town has grown a little more. See Vesper's book, outside the Guild Hall"],
	"town:ready": ["amabel", "has one drawing left, and it's a big one. She's waiting for the town to be ready: Vesper's book, outside the Guild Hall"],
	"boat_chest": ["marlow", "lost a boat once. It's lying on the sea bed to the south-west, on the way to Pearlhaven"],
	"reef_found": ["wren", "keeps dreaming of the sea. She might know why, if somebody had been out to the reef, south-west over the water"],
}

static var put_off := {}      # request -> the day she said not just now
static var picked := ""       # the one she has asked the journal to show her the way to


## The story somebody would tell her if she spoke to them now, or "".
static func offer(who: String) -> String:
	for id: String in ASKS:
		if Quests.QUESTS[id].giver == who and _open(id) and int(put_off.get(id, -1)) != Town.day():
			return id
	return ""


static func _open(id: String) -> bool:
	return not Quests.accepted.has(id) and not Quests.is_completed(id) and Quests.prereqs_met(id) and Town.here(Quests.QUESTS[id].giver)


## Everything that can be begun now: [{"id", "who", "say"}], the one to be pointed at first.
static func ready() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	if Supper.word("barnaby") == "ask":
		out.append({"id": Supper.ID, "who": "barnaby", "say": "Barnaby has something on his mind"})
	if StoryState.has_flag("storm_lamp") and not StoryState.has_flag("hollow_met"):
		out.append({"id": "garrick_below", "who": "garrick", "say": "Garrick has the key to the old mine, and you've got the lamp"})
	if CoatDay.word("odile") == "come":
		out.append({"id": "coat", "who": "odile", "say": "Odile has something to show you"})
	for id: String in ASKS:
		if _open(id):
			var who: String = Quests.QUESTS[id].giver
			(later if int(put_off.get(id, -1)) == Town.day() else out).append({"id": id, "who": who, "say": "%s has something to ask you" % first_name(who)})
	for who: String in StoryLines.MEETINGS:
		if not Stories.waiting(who).is_empty():
			out.append({"id": "meet:" + who, "who": who, "say": Stories.waiting(who).goal})
		elif not Stories.to_ask(who).is_empty() and Town.here(who):
			out.append({"id": "ask:" + who, "who": who, "say": "%s would like to ask you along to something" % first_name(who)})
	return out + later


## What isn't open yet, and what it is waiting for: [{"who", "say"}]. No names of stories, only the way in.
static func later() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var told := {}
	var home := StoryState.has_flag("chapter_8")
	for id: String in ["garrick_below"] + ASKS.keys():
		if Quests.accepted.has(id) or Quests.is_completed(id):
			continue
		for flag: String in Quests.QUESTS[id].get("prereq", []):
			if StoryState.has_flag(flag):
				continue
			if not home and flag in ["ever_home", "star_home", "town:amabel"]:      # these would give the end away
				break
			if OPENS.has(flag) and not told.has(flag) and not (flag == "hollow_met" and StoryState.has_flag("storm_lamp")) and Town.here(OPENS[flag][0]):
				told[flag] = true
				out.append({"who": OPENS[flag][0], "say": "%s %s" % [first_name(OPENS[flag][0]), OPENS[flag][1]]})
			break
	for who: String in StoryLines.MEETINGS:
		var n := int(Stories.asked.get(who, 0))
		var all: Array = StoryLines.MEETINGS[who]
		if n < all.size() and Stories.waiting(who).is_empty() and int(Town.friendship.get(who, 0)) < int(all[n].hearts):
			out.append({"who": who, "say": "%s has a story of %s own, for when you know each other better: %d hearts" % [first_name(who), "his" if Hearts.CANDIDATES.has(who) else "her", int(all[n].hearts)]})
	return out


## The one to point at: what she has picked, or the first there is. {} if there's nothing left to begin.
static func next() -> Dictionary:
	var all := ready()
	for story in all:
		if story.id == picked:
			return story
	picked = ""
	return all[0] if not all.is_empty() else {}


static func first_name(who: String) -> String:
	return Town.NPCS[who].name.get_slice(" ", 0)
