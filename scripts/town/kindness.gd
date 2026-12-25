class_name Kindness
extends RefCounted
## The small things friends do: they notice when she has dressed up, ask how her day was and remember
## what she said, and now and then put something by for her. One of these at most opens a talk, and none
## of them asks for anything back.

const NOTICES := 2           # hearts before somebody says a word about how she looks
const ASKS := 3              # hearts before somebody asks how she is
const GIVES := 5             # hearts before somebody puts things by for her
const EVERY := 4             # days between two of the same kind from one person
const A_DAY := 2             # people who have something for her on one day

## What she can answer when somebody asks how she is.
const MOODS := ["It was a lovely day.", "I'm a bit tired today.", "(Just stand here together a while)"]

## gives: [what, how many, two ways of handing it over]. dress: about something new she has on.
## ask: the question, what they say to each of MOODS, and what they say another day if she was tired.
const FRIENDS := {
	"pim": {"gives": ["moonberry_bun", 2, "I made one too many. I didn't. I made exactly the right number and two of them are you.", "Don't open it here. Open it when you're sitting down. It's still warm in the middle."],
		"dress": "You look so NICE! Turn round! I've got flour on my hands or I'd hug you!",
		"ask": ["How was today? Really, I mean. Not the polite one.", "Oh, good! Tell me the best bit twice!", "Then sit. You don't have to talk. I'll do the talking, and you do the bun.", "...It's nice, isn't it? When the oven ticks. I like it when you're here for the ticking.", "Did you sleep? You look better. I saved you a corner piece, just in case."]},
	"odile": {"gives": ["cloud_cloth", 3, "An end of a roll. Too good to waste and too short to sell. Rather like most compliments.", "This colour was sulking on the shelf until I thought of you."],
		"dress": "New. Don't tell me, let me look. ...Yes. You chose that for yourself and not for anybody else, and it shows.",
		"ask": ["Darling, sit. How are you, under the hat?", "I thought so. You're standing differently. Never apologise for it.", "Then today you need do nothing well. Sit there and be admired. It's harder than it looks, and you're good at it.", "Mm. I do some of my best talking like this.", "Better? Good. I moved the good chair nearer to the window for you. It's staying there."]},
	"marlow": {"gives": ["sugar_crystal", 6, "These fell off the stall. In your direction. Funny, that.", "A customer paid me in these, and I thought, I know who'd like a pocketful."],
		"dress": "Well, now. I had a line ready about the weather, and I've forgotten it. You look lovely.",
		"ask": ["Before you go. Good day, was it?", "That's the best thing I've heard all day, and I've heard three offers on the big melon.", "Then put that bag down a minute. I'll mind it. Nobody gets past me, I'm all elbows.", "...Quiet, isn't it? I'm usually no good at quiet. Seems to be all right with you.", "You were done in the other day. I've been wondering. All right now?"]},
	"vesper": {"gives": ["plank", 20, "The guild has twenty planks over. I counted them twice, and they were still yours.", "I have put aside some timber. There is no form. I checked, and then I decided there needn't be one."],
		"dress": "You've something new. I'm told that one says so. It suits you extremely well.",
		"ask": ["I make a point of asking one person a day. I should like it to be you. How are you?", "I'm very glad. I shall write it down under 'good news'. It's my favourite column.", "Then the guild can wait, and so can everybody else. That's an official ruling.", "I find that I can stand still next to you. It's quite new.", "You were tired when we last spoke. I moved two requests to next week. Nobody noticed. They never do."]},
	"wren": {"gives": ["cloud_thread", 4, "I found thread the colour of you! I didn't know you had a colour! You do!", "Leftovers! The good sort! The sort you do on purpose!"],
		"dress": "OH! Stop! Stand there! That's NEW! It's got a whole feeling to it! I want to make it a hat!",
		"ask": ["How are you? Out of ten hats?", "TEN HATS! I knew it! You had a ten-hat walk!", "Two hats. That's all right. You can have two hats today. Come and hide behind the ribbons with me.", "...I'm being so quiet. Can you tell? I'm doing it for you.", "How many hats today? More than last time? Oh, good, good, good."]},
	"juniper": {"gives": ["blossom", 5, "These came down by themselves. I asked the tree who they were for.", "I kept the best ones in water for you. They've been leaning toward the gate."],
		"dress": "You've got new petals on. That's how I'd put it. The whole bed turned round.",
		"ask": ["You've got a bit of weather about you. Good weather?", "I thought so. The glowcaps came up early.", "Even the good soil has to lie bare a while. Nobody calls it lazy. Come and lie bare next to the beans.", "Shh. There. That's them, saying hello.", "You're standing straighter. Whatever you did, do it again. I expect it was sleep."]},
	"isolde": {"gives": ["glowing_lantern", 2, "The council ordered two more lanterns than there are hooks. I may have done the sum wrong on purpose.", "For your windows, dear. I like to be able to pick out which one is you."],
		"dress": "Oh, don't you look a picture! I shall stand next to you and feel seventeen.",
		"ask": ["Come here, dear. Have you been happy today?", "Then so have I. It's very catching, at my age.", "You needn't be brave with me. I have been brave for forty years, and it's overrated. Have a peppermint.", "There. I do like company that doesn't need entertaining.", "You had shadows under your eyes last time. They've gone. I looked specially."]},
	"barnaby": {"gives": ["honey", 4, "Jar of honey. Bees sent it. Told them it was for you, and they put a bit extra in.", "Here, lass. Somebody ought to see that you've something in the cupboard."],
		"dress": "Well, look at you! I'd give you the window table, only then nobody'd look at the soup.",
		"ask": ["Sit, sit. How's the day treated you?", "That's what I like to hear. It's as good as a full house.", "Then here's how it goes. You sit, I bring soup, nobody asks you anything. That's the whole inn, that is.", "Aye. Fire does all the talking that's needed.", "I kept thinking about you being so worn out. There's a bed here any night. No charge, no questions."]},
	"sorrel": {"gives": ["glowcap_salve", 2, "For your hands. You use them all day, and I doubt that you've once said thank you to them.", "Two pots. One for you. One for you to forget where you put it."],
		"dress": "That's new, and it's good for you. I can see it from here. Repeat as needed.",
		"ask": ["Quick examination. How are you?", "Pulse of a person who's laughed recently. Excellent. Don't change anything.", "I prescribe an early night, something warm, and nobody asking you for anything. Take the whole course.", "Mm. Standing about with a friend. Very old remedy. No side effects.", "Follow-up visit. Did you rest? ...Good. I don't say this often. I was worried."]},
	"fennick": {"gives": ["glass_lens", 1, "I made you a thing! It's only a lens! But I listened to it first!", "This one came out PERFECT and I shouted your name! I don't know why! Here!"],
		"dress": "You look... hang on, I had a word. It's gone. It was a really good word! You look like THAT!",
		"ask": ["How are you? I'm asking quietly! Did you hear how quietly?", "YES! Sorry! Yes. That's so good. I'm going to be happy about it for hours.", "Oh. Then I'm turning everything off. Listen. There. That's the quietest it's been in here for years.", "...I'm not even fidgeting. Look at my hands. That's you, that is.", "You were tired! I invented you a pillow! It exploded! Then I bought you one! It's normal!"]},
	"thessaly": {"gives": ["moon_dye", 1, "A bottle that has been waiting on my shelf for the right person. I looked it up. It's you.", "I found this pressed behind the poetry. Things that hide behind poetry ought to go to someone kind."],
		"dress": "How very becoming. I looked for a better word, and I do have eleven dictionaries.",
		"ask": ["Tell me about your day, if you'd like to. I'm good at beginnings.", "I should like to keep that. Not in a book. Just keep it.", "Then we'll call this the end of a chapter. One is allowed to put the book down.", "People think that a library is for reading. It's for this.", "You sounded worn thin the last time. I've left a cushion in the window seat. It has your name on it. Lightly, in pencil."]},
	"orin": {"gives": ["star_ore", 2, "Two pieces came down on the roof last night. They were quite near each other. I thought that was nice.", "I had been saving this for a special occasion. Then I thought, why should it wait?"],
		"dress": "You've changed something. Forgive me, I notice small changes in bright things. It's my work.",
		"ask": ["How was your day, down here where the days are?", "I'll make a note. 'Clear. Very clear.'", "The stars are always there in the daytime too, you know. They simply don't have to shine. Nor do you.", "I'm told that silence is awkward. I've never once found it so with you.", "I thought of you last night. I hoped that you were asleep. It's an odd thing to hope, for an astronomer."]},
	"nettie": {"gives": ["glass_jar", 5, "Somebody lost these! It was me! I lost them so that I could find them for you!", "Five jars! You've always got something to put in something!"],
		"dress": "Is that NEW? It looks as if it's always been yours! That's how you tell a good find!",
		"ask": ["How are you, pet? Lost anything today? Found anything?", "Then hang on to it! Good days roll under things!", "Oh, pet. Come behind the counter. It's all cushions back here, and nobody knows.", "I never stop talking! I've stopped! Look at that! You found my off switch!", "You found your sparkle! I had a look for it as well, you know. Under the shelves."]},
	"zahra": {"gives": ["sunstone", 2, "From the sand road. It keeps the day's warmth till morning. Put it by your bed.", "My people give these to someone who travels alone. So that she isn't."],
		"dress": "Ah. You dressed like a woman who knows where she's going. Good. Let them see it.",
		"ask": ["Sit by me. How has the road been today?", "Then we'll sit a little longer, so that it knows we liked it.", "Even the snails stop at noon. Nobody has ever called a snail weak. Rest.", "This is the good part of any journey. The part where nobody is going anywhere.", "You carried something heavy when we last spoke. I see that you've set it down. Well done."]},
	"kito": {"gives": ["wind_charm", 1, "Picked it up three islands ago! I've been carrying it round, going, who's this for, who's this for?", "It points to wherever you're wanted. It's been pointing at Moonwell all week."],
		"dress": "Hey! Look at you! I'd put you on the map just like that. In colour.",
		"ask": ["How's today been? On a scale from 'lost' to 'home'?", "Home! I'm writing that down! I've got a little sign for it!", "Then you're allowed to be off the map for a bit. I'll tell them there's only sea there.", "I walk for a living, and this is my favourite place to stand.", "You looked a long way off, last time. You're back! Hello!"]},
	"lumi": {"gives": ["starlight_tonic", 1, "Somebody threw this in my hat after a song! It was your song! So it's yours!", "It tastes like the end of a good evening. Have it on a Tuesday."],
		"dress": "Ooh! You look like a CHORUS! Wait, stay there, what rhymes with you?",
		"ask": ["What key is today in?", "I KNEW it! You were humming it! It went up at the end!", "Then I'll play you a little slow one. No words. Words are such hard work when you're tired.", "...That's a rest. In music, I mean. It's a real part of the tune.", "You're humming again! I missed it! I'd left a gap for it!"]},
	"moira": {"gives": ["sweet_elixir", 2, "I made it the way I used to make it for your mother. Too sweet. She never complained either.", "Eat something with it. I'm eleven years behind on telling you that."],
		"dress": "Oh, my love. Look at you. No, let me look. I've such a lot of looking to catch up on.",
		"ask": ["Come and tell me about your day. All of it. I've missed so many.", "I'd have crossed any mountain for that. I'm so glad I only had to cross the street.", "Come here. Put your head down a minute. There. I've got you.", "We don't have to say anything. I only want to be where you are.", "Did you rest, my love? I came by and your light was out. I was so pleased. I tiptoed home."]},
	"amabel": {"gives": ["copper_leaf", 1, "It's an offcut. It came out looking like a leaf by itself. I thought that it ought to go to somebody who'd notice.", "I've filed the edges. Twice. And then I breathed on it, and rubbed it with my sleeve. I hope that's all right."],
		"dress": "Oh, that's... the way that hangs! That's gravity, that is, but it's being so nice about it!",
		"ask": ["May I ask a question that isn't about engineering? How are you?", "Oh, good! I'd got a second question, in case you weren't. I'll save it.", "Then sit here. This stool's got a spring in it. It's not for anything. It only goes 'boing', very softly.", "This is a load-bearing silence. Lean on it as much as you like.", "You were tired, before. I made the stool a bit softer. In case. Did you... are you better?"]},
	"bramble": {"gives": ["honey", 3, "Take it. Don't thank me. If you thank me, I'll have to be nice, and I've got my reputation.", "There's bread in that as well. Eat the bread first. I'll know."],
		"dress": "Hm. That's a good colour on you. Don't let it go to your head. ...Let it go to your head a bit.",
		"ask": ["You. Come here. Are you all right?", "Good. Somebody ought to be. Have a bun.", "Tired is what you are when you've done something. Sit. I'll glare at anybody who comes near.", "Hmph. You can stay. You don't slurp.", "You look less like a wet dishcloth than you did. I was going to come round."]},
	"garrick": {"gives": ["starmetal_ingot", 1, "Had a bit over. Thought, she'd do something good with that.", "Made it smooth on the edges. So it doesn't catch your sleeve."],
		"dress": "That's new. ...Looks nice. You look nice. That's all. That's what I wanted to say.",
		"ask": ["All right?", "Good. ...That's good. That's cheered me up, that has.", "Sit down, then. There's a bucket. I'll keep the hammer quiet.", "...Aye. This'll do.", "You were done in. Put another log by your door. Didn't knock. Didn't want to wake you."]},
	"rowan": {"gives": ["timber_frame", 1, "This was going spare at the gate. I signed it out. The reason given was 'she'll like it'.", "I noticed that you were short of these. I notice things. I'm glad it's some use at last."],
		"dress": "You're dressed differently. I'm supposed to notice that. I mean, professionally. You look wonderful. That part isn't professional.",
		"ask": ["You're later than usual. That isn't a complaint. Was it a good day?", "Good. That's the best thing in the log today. I'll put a star next to it.", "Then I'll walk with you as far as you like, and I'll carry that. You don't have to talk.", "All quiet. I say that every night. It's never been quite as true as this.", "I looked for your lamp the other night. It went out early. I was so relieved. Are you better?"]},
	"elowen": {"gives": ["frost_crystal", 4, "These grew on the north sill, facing your chimney. It would have been odd to give them to anyone else.", "Carry them in wool. They like to be kept, but not held too tightly. Most of us do."],
		"dress": "You brought a colour up here that the mountain hasn't got. It's looking at you. So am I.",
		"ask": ["Before the soup, or after it: how is your heart today?", "Then we'll leave the door open a little, so that some of it gets out over the snow.", "Then be tired. It's allowed up here. There is nobody to be anything for.", "Nine of us used to sit like this. It's good to remember how it goes.", "I lit a small lamp for you, the last time. It has burned down by itself. That's a good sign."]},
	"pippa": {"gives": ["sugar_crystal", 3, "I found THREE and I only licked ONE! You can have the other TWO! And that one!", "It's for you! It's my second best! My best is a snail!"],
		"dress": "You look like a PRINCESS! A FAST one!",
		"ask": ["Are you happy? Yes or yes?", "YES! I KNEW it! I can tell because you've got a face!", "Do you want to borrow my blanket? It's got a hole in, but it's a GOOD hole.", "...I can be quiet for TEN whole... I did four!", "Are you still tired? I told everybody to SHUSH! I told them really LOUDLY!"]},
	"tobin": {"gives": ["aether_mote", 1, "It was under a leaf. I think it wanted to be with somebody.", "I kept it in my pocket till I saw you. It hummed."],
		"dress": "You look nice. I saw you before you saw me. You looked nice then, too.",
		"ask": ["Are you all right? You can whisper it.", "That's good. I'll remember it for you, in case you need it later.", "I know a place to be tired in. It's behind the big barrel. You fit. I checked.", "...", "I left a good stone on your step. It's for if you're tired again. You just hold it."]},
}

static var _gave: Dictionary = {}       # id -> the last day they gave her something
static var _asked: Dictionary = {}      # id -> the last day they asked how she was
static var _saw: Dictionary = {}        # id -> what she had on when they last looked
static var _worn_out: Dictionary = {}   # id -> the day she told them that she was tired
static var _day := 0                    # the day the next two count for
static var _givers := 0
static var _somebody_asked := false


## What opens a talk with `id`, if they have something on their mind: {} or {say, gives: {item: n} already
## in the bag, asks: true when she is to answer}.
static func next(id: String, look: Dictionary) -> Dictionary:
	var hearts := int(Town.friendship.get(id, 0))
	var today := Town.day()
	var friend: Dictionary = FRIENDS.get(id, {})
	if friend.is_empty():
		return {}
	if _day != today:
		_day = today
		_givers = 0
		_somebody_asked = false
	var wearing := str(look.hash())
	var before: String = _saw.get(id, "")
	_saw[id] = wearing
	if hearts >= NOTICES and before != "" and before != wearing:
		return {"say": friend.dress}
	if _worn_out.has(id) and today > int(_worn_out[id]):
		_worn_out.erase(id)
		return {"say": friend.ask[4]}
	if hearts >= GIVES and _givers < A_DAY and today >= int(_gave.get(id, -EVERY)) + EVERY:
		_givers += 1
		var turn := int(_gave.get(id, 0)) % 2
		_gave[id] = today
		Factory.add_items(friend.gives[0], friend.gives[1])
		return {"say": friend.gives[2 + turn], "gives": {friend.gives[0]: friend.gives[1]}}
	if hearts >= ASKS and not _somebody_asked and today >= int(_asked.get(id, -EVERY)) + EVERY:
		_somebody_asked = true
		_asked[id] = today
		return {"say": friend.ask[0], "asks": true}
	return {}


## She has told them how she is: MOODS[which].
static func told(id: String, which: int) -> void:
	if which == 1:
		_worn_out[id] = Town.day()
	Town.warm(id, 1)


## [what she can say, what they say to it], for Talks.
static func answers(id: String) -> Array:
	return range(MOODS.size()).map(func(i: int) -> Array: return [MOODS[i], FRIENDS[id].ask[1 + i]])


static func to_save() -> Dictionary:
	return {"gave": _gave.duplicate(), "asked": _asked.duplicate(), "saw": _saw.duplicate(), "worn_out": _worn_out.duplicate(), "day": _day, "givers": _givers, "somebody_asked": _somebody_asked}


static func from_save(data: Dictionary) -> void:
	_gave = _days(data.get("gave", {}))
	_asked = _days(data.get("asked", {}))
	_worn_out = _days(data.get("worn_out", {}))
	_saw = {}
	for id: String in data.get("saw", {}):
		_saw[id] = str(data.saw[id])
	_day = int(data.get("day", 0))
	_givers = int(data.get("givers", 0))
	_somebody_asked = bool(data.get("somebody_asked", false))


static func _days(from: Dictionary) -> Dictionary:
	var out := {}
	for id: String in from:
		out[id] = int(from[id])
	return out
