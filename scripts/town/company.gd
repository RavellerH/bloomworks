class_name Company
extends Node
## The townsfolk talking to one another. On most days a few of them meet somewhere for a while; when the
## witch comes near enough to hear, they talk, a line at a time over their heads. Afterwards, if she is
## still there and they know her, one of them asks what she thinks. There is nothing to get wrong.

const HEARD := 9.0           # metres
const LOST := 15.0
const ASKED := 6.0
const TOGETHER := 3.4        # as far apart as two people talking may stand
const EVERY := 3             # the round of days that `days` counts in
## who: two people. hours. days: which of EVERY. at: where each is, "" for where their own day has them
## (see place()). needs: a flag. talks: what they say, by whom (0 or 1); then who asks the witch what, and
## what she can say, with what the one who asked and then the other makes of it.
const MEETINGS := [
	{"who": ["pim", "odile"], "hours": [12.0, 13.0], "days": [0, 1], "at": ["", ""], "talks": [
		{"say": [[0, "You've got jam on your cuff."], [1, "I have never had jam on a cuff in my life."], [0, "It's plum."], [1, "...So it is. How long has it been there?"], [0, "Since Tuesday. I thought it was a style."]],
			"ask": [1, "You. Honestly, now. Jam on a cuff: disgrace, or decoration?"],
			"answers": [["Decoration.", "Then I shall put some on the other one, so that they match.", "I'll fetch the jar!"], ["You should lick it.", "I am a professional woman. ...It's rather good plum.", "She LICKED it! Nobody's ever going to believe me!"]]},
		{"say": [[1, "You haven't eaten your lunch."], [0, "I make lunch. If I eat it, it feels like stealing."], [1, "Open your mouth."], [0, "Odi- mmf."], [1, "There. Now you're an accomplice."]],
			"ask": [0, "Do you forget to eat as well? When you're making things?"],
			"answers": [["All the time.", "Right! I'm sending you a bun at noon. Every noon. It's a plan.", "She means it. You'll be found under a drift of buns."], ["Never. I love lunch.", "That's so sensible. I'm going to try and be more like you.", "Do. She had a pencil for breakfast."]]}]},
	{"who": ["odile", "wren"], "hours": [18.2, 20.0], "days": [0, 2], "at": ["meet:plaza.2:0", "meet:plaza.2:1"], "talks": [
		{"say": [[1, "What if it had WINGS?"], [0, "It's a bonnet."], [1, "Small ones!"], [0, "...Folded back? Along the brim?"], [1, "Yes! Like it's only just landed!"], [0, "I hate how good that is."]],
			"ask": [1, "Wings! On a bonnet! What sort? You pick!"],
			"answers": [["Moth wings, soft and grey.", "MOTH! Oh, it'll look like dusk! I'm going to cry on the felt!", "Moth. Yes. I have exactly the velvet."], ["A little dragon's.", "It could go to a WEDDING! It could go to a FIGHT!", "I'll need wire. And a drink of water."]]},
		{"say": [[0, "Somebody told a girl in my shop that she couldn't wear yellow."], [1, "WHO?"], [0, "Her aunt."], [1, "What did you do?"], [0, "I cut her eleven yards of yellow."]],
			"ask": [0, "Did anybody ever tell you that you couldn't wear a thing?"],
			"answers": [["Yes. I'd still like to.", "Then come by, any day at all. Bring nothing but the wish. We'll do the rest.", "And I'll do the HAT! It's going to be so much hat!"], ["No, and they'd better not.", "That's my girl. Stand up straight and say it again to the mirror.", "I'm going to embroider that on something!"]]}]},
	{"who": ["marlow", "barnaby"], "hours": [11.1, 12.0], "days": [0, 2], "at": ["", "by:stall.0"], "talks": [
		{"say": [[1, "It's your move."], [0, "I know that it's my move."], [1, "It's been your move since Thursday."], [0, "I'm letting you worry."], [1, "I'm not worried. I've brought a sandwich."]],
			"ask": [0, "Settle something. If a man's thinking for five days, is that losing?"],
			"answers": [["It's strategy.", "You hear that? Strategy. From a witch.", "Aye. He'll be a very strategic loser."], ["It's losing.", "And here I was, about to give you a pear.", "Give her the pear, Marlow."]]},
		{"say": [[0, "Do you ever think of closing for a day?"], [1, "The inn? What would I do?"], [0, "Fish."], [1, "I don't like fish."], [0, "You'd not catch any. I've seen you fish."]],
			"ask": [1, "If you had a whole day with nothing in it, what would you do with it?"],
			"answers": [["Sleep till noon.", "Now that's a guest I'd be proud of. I'd do the stairs in my socks.", "I'd charge people to tiptoe."], ["Walk somewhere new.", "Take a pie. I'll wrap you one. You can't go somewhere new on an empty stomach.", "And tell me what they're short of when you get there."]]}]},
	{"who": ["sorrel", "barnaby"], "hours": [13.1, 14.0], "days": [0, 2], "needs": "sup:home", "at": ["by:front.inn", ""], "talks": [
		{"say": [[0, "It was better on Sunday."], [1, "You put half the cellar in it."], [0, "I put in what it wanted."], [1, "Nell never once said that it wanted salt."], [0, "She said it to me. Every single week."], [1, "...She never!"]],
			"ask": [1, "Eleven years I've been under-salting it, and nobody told me. Would you have said?"],
			"answers": [["Straight away.", "I was being tactful. It's not a thing that I'm used to. I'll stop.", "Then you're a better friend than I've had, and I've had good ones."], ["Never. You looked so pleased.", "That's how it starts. And then it's four thousand bowls.", "There, you see? THAT'S manners."]]},
		{"say": [[0, "A duck walks into an apothecary's."], [1, "Oh, no."], [0, "She says, 'Have you got anything for my bill?'"], [1, "Sorrel."], [0, "'No,' I said. 'You'll have to pay it like everybody else.'"], [1, "...Heh. Heh heh. Oh, stop it."]],
			"ask": [0, "That's a professional joke. I'm trying it on the public. Well?"],
			"answers": [["(Laugh till you have to sit down)", "Good. That's a healthy pair of lungs.", "Don't encourage her! There's one about a goose!"], ["That is a terrible joke.", "Thank you. It was left to me by an expert.", "It's the worst one there is. Tell her the goose."]]}]},
	{"who": ["isolde", "bramble"], "hours": [18.3, 20.0], "days": [0], "at": ["meet:plaza.1:0", "meet:plaza.1:1"], "talks": [
		{"say": [[1, "You still owe me a skipping rope."], [0, "That was fifty-eight years ago, Bramble."], [1, "Fifty-nine."], [0, "I was going to give it back."], [1, "When?"], [0, "I was waiting for you to stop asking."]],
			"ask": [1, "You're young. How long's a person allowed to hold on to a rope?"],
			"answers": [["Until she uses it one last time.", "HA! In the square! The pair of us! Sorrel would have a fit.", "I'll bring the rope. ...I do still have it, you know."], ["Forever. It's a keepsake now.", "Hm. She can keep it, then. But I want it said out loud that it's mine.", "It's yours, dear. It always was."]]},
		{"say": [[0, "Do you remember being so young that a week was long?"], [1, "I remember you crying over a hat."], [0, "It was a very good hat."], [1, "It's in my loft. I fished it out of the lake after you'd gone home."], [0, "You never said!"], [1, "You never asked."]],
			"ask": [0, "She's had my hat for half a century! What would you do?"],
			"answers": [["Ask to see it.", "Yes. Yes, I should like that. After supper. Come, Bramble, find the ladder.", "Ladder's by the door. It's been there all week. I'd a feeling."], ["Laugh.", "I believe that I am laughing. Goodness. It's quite painful.", "Told you it was a good hat."]]}]},
	{"who": ["vesper", "rowan"], "hours": [14.2, 15.8], "days": [0, 2], "at": ["by:spot.gate_post", ""], "talks": [
		{"say": [[0, "The gate report, Captain?"], [1, "Nothing to report, sir."], [0, "It says here, 'one duck'."], [1, "I thought that you'd want to know."], [0, "...I did, as it happens. Which way was it going?"], [1, "In, sir."]],
			"ask": [0, "Perhaps you can advise us. Ought a duck to be entered under 'visitors' or 'residents'?"],
			"answers": [["Residents. It came in.", "Then it is entitled to vote. I shall see to the paperwork.", "I'll tell it, sir. It'll be pleased."], ["Ask the duck.", "That's the first sound procedure anyone has proposed this week.", "I did ask, sir. It was non-committal."]]},
		{"say": [[1, "May I ask you something that isn't about the gate, sir?"], [0, "By all means."], [1, "How do you stop? At the end of a day."], [0, "I was hoping that you knew."], [1, "Ah."], [0, "Quite."]],
			"ask": [1, "You seem to manage it. How do you know when you've done enough for one day?"],
			"answers": [["When I start being cross with spoons.", "I shouted at a hinge on Friday. That was it, then. That was the sign.", "I shall watch the cutlery more closely."], ["I don't. A friend tells me.", "Then I'll tell you, sir, and you can tell me.", "Agreed. It's nearly four, Captain. That's enough."]]}]},
	{"who": ["pippa", "tobin"], "hours": [10.2, 11.8], "days": [0, 2], "at": ["meet:spot.pools:0", "meet:spot.pools:1"], "talks": [
		{"say": [[0, "If you had to be a FISH, which fish?"], [1, "One at the bottom."], [0, "That's not a KIND!"], [1, "It's where the good stones are."], [0, "I'd be a SHARK!"], [1, "It's a pond, Pippa."]],
			"ask": [0, "What fish would YOU be? You can't say shark. I'm shark!"],
			"answers": [["The one that glows in the dark.", "Oh! That's the BEST one! I want to change! Can there be two?", "I'd come up to look at you. I wouldn't come up for a shark."], ["A frog.", "That's not a FISH! ...You can be a frog. You can be shark's frog!", "Frogs know a lot. It's a good answer."]]},
		{"say": [[1, "I found a door."], [0, "WHERE?"], [1, "In a tree. It's this big."], [0, "Did you KNOCK?"], [1, "They weren't in."], [0, "How do you KNOW?"], [1, "There was a very small note."]],
			"ask": [1, "I can't read the note. It's too little. What do you think it says?"],
			"answers": [["'Back soon. Mind the step.'", "I nearly stood on the step. I'm glad that I didn't.", "I'm making them a DOORMAT! Out of a LEAF!"], ["'Come in, if you're quiet.'", "Oh. ...I'm quiet.", "I can be quiet! I CAN! I'm going to practise RIGHT NOW!"]]}]},
	{"who": ["fennick", "orin"], "hours": [13.05, 14.0], "days": [1], "at": ["meet:spot.terrace:0", "meet:spot.terrace:1"], "talks": [
		{"say": [[0, "I've got it! We put the telescope on a SPRING!"], [1, "Why?"], [0, "So that it... I hadn't got to why!"], [1, "It would wobble."], [0, "All the stars would DANCE!"], [1, "...Only for one night. And we put it back."]],
			"ask": [1, "I seem to have said yes. Was that wise, do you think?"],
			"answers": [["Not at all. Can I come?", "I should be glad of you. Somebody ought to hold the bottom.", "She's COMING! I'm going to need a bigger spring!"], ["The stars won't mind.", "No. They're very good about that sort of thing.", "They'll LOVE it! Nobody ever asks them to dance!"]]},
		{"say": [[1, "You've singed your eyebrow."], [0, "Which one?"], [1, "I'm sorry to say that it's gone."], [0, "It was my favourite!"], [1, "It'll come back. Most things do, if one keeps looking."]],
			"ask": [0, "Tell me straight! Does it look bad?"],
			"answers": [["You look surprised on one side.", "I AM surprised on one side! It MATCHES!", "It's a very accurate face."], ["I could draw you a new one.", "Would you? Could it be a bit HAPPIER than the old one?", "I have a very fine pencil. It's for comets."]]}]},
	{"who": ["sorrel", "juniper"], "hours": [18.1, 19.8], "days": [1], "at": ["meet:spot.pools:0", "meet:spot.pools:1"], "talks": [
		{"say": [[0, "What's that in your hair?"], [1, "Which one?"], [0, "The caterpillar."], [1, "Oh, good. I'd wondered where he had got to."], [0, "I came out here to relax, Juniper."], [1, "So did he."]],
			"ask": [1, "He'll want somewhere to sleep. Would he like it at your house, do you think?"],
			"answers": [["I'll make up a leaf for him.", "He'd like that. He's no trouble. He snores a bit.", "Caterpillars do not snore. ...Bring him to me if he snores."], ["He looks happy where he is.", "I think so, too. I'll lie very still.", "You're both impossible. Goodnight, Gerald."]]},
		{"say": [[1, "You've been cross with your hands all day."], [0, "I broke a jar."], [1, "I break things. The garden goes on."], [0, "It was my teacher's jar."], [1, "Oh. Then come and be sad by the water. I'll be here."]],
			"ask": [0, "It's a silly thing, to mind about a jar. Isn't it?"],
			"answers": [["It isn't about the jar.", "No. ...No, it isn't. Thank you. I'd been waiting for somebody to say so.", "The reeds knew."], ["(Stand with them a while.)", "...Good. Nobody say anything. This is helping.", "Shh. Yes."]]}]},
	{"who": ["thessaly", "orin"], "hours": [18.1, 19.0], "days": [0, 2], "at": ["meet:spot.overlook:0", "meet:spot.overlook:1"], "talks": [
		{"say": [[0, "You've had that book since the spring, Orin."], [1, "I've been reading it slowly."], [0, "It has forty pages."], [1, "There's one that I keep going back to."], [0, "Which?"], [1, "The one with your note in the margin."]],
			"ask": [0, "I'm not supposed to write in them. You won't tell anybody, I hope?"],
			"answers": [["What did it say?", "It said, 'Yes, exactly.' I'd been so pleased to be agreed with.", "I wrote 'quite' underneath. In pencil."], ["I'd leave notes in all of them.", "How dreadful. How lovely. I'm going to pretend that I didn't hear.", "I could recommend some very empty margins."]]},
		{"say": [[1, "What do people do when it's cloudy?"], [0, "They read."], [1, "And when they've finished the book?"], [0, "They read another."], [1, "It sounds very like astronomy."], [0, "It's warmer."]],
			"ask": [1, "Which would you sooner have, if there were only one? All the stars, or all the stories?"],
			"answers": [["The stars. I'd make up the stories.", "I believe that's how it was done, to begin with.", "Somebody had better write them down, then. I'll sharpen something."], ["The stories. There'd be stars in them.", "...I hadn't thought of that. That's rather cunning.", "I'm giving you a bigger library card."]]}]},
	{"who": ["isolde", "moira"], "hours": [14.2, 16.5], "days": [0, 2], "needs": "chapter_8", "at": ["meet:spot.terrace:0", "meet:spot.terrace:1"], "talks": [
		{"say": [[1, "You've kept the ugly clock."], [0, "You gave me the ugly clock."], [1, "As a joke!"], [0, "I know that. I've wound it every night for forty years."], [1, "Oh, Isolde."], [0, "It's never once been right."]],
			"ask": [1, "She kept it! What do you do with a woman like that?"],
			"answers": [["Give her another one.", "Uglier! I know just the shop. Nettie's got one with a fish.", "I shall hang it next to the first. They can be wrong together."], ["Keep her.", "Yes. I'd worked that out. It only took me eleven years.", "I'm standing here, you know. I can hear the both of you."]]},
		{"say": [[0, "I used to practise what I'd say to you."], [1, "Was it rude?"], [0, "It was for the first year. Then it got shorter."], [1, "How short?"], [0, "By the end it was only, 'There you are.'"], [1, "...There I am."]],
			"ask": [0, "It's foolish, to rehearse. Did you do it, dear? For when you met her?"],
			"answers": [["Every night.", "Then we were rehearsing together, and neither of us knew.", "And I was up there practising 'sorry'. What a choir we'd have made."], ["I forgot it all when I saw her.", "So did I. One does. It's just as well.", "You said 'hello'. It was plenty, love."]]}]},
	{"who": ["nettie", "rowan"], "hours": [18.1, 19.0], "days": [1], "at": ["by:spot.gate_post", ""], "talks": [
		{"say": [[0, "Have you seen a child go past?"], [1, "Which one?"], [0, "The one who's under your cloak!"], [1, "I couldn't comment on that."], [0, "It's bedtime, cloak!"], [1, "The cloak says five more minutes."]],
			"ask": [0, "Tell the cloak that it's bedtime, pet! It won't listen to me!"],
			"answers": [["Five more minutes, cloak.", "You're as bad as he is! Five! I'm counting!", "The cloak's very grateful. The cloak is giggling."], ["I'll tell the cloak a story.", "Oh, you'll have it here all NIGHT! ...Go on, then. A short one.", "I'll stand very still. I'd like to hear it as well."]]},
		{"say": [[1, "I found this on the road. Is it one of yours?"], [0, "A left glove! With stars on!"], [1, "You always said that you'd the right one."], [0, "Six YEARS I've had the right one!"], [1, "I've been looking out for it. Every morning."]],
			"ask": [0, "He looked! For six years! For a GLOVE! What do I even SAY to him?"],
			"answers": [["You could say thank you.", "THANK YOU! I'm going to knit you something! It'll be terrible! You'll have to wear it!", "I'd be honoured. It can't be worse than the helmet."], ["Say nothing. Hold his arm.", "...There. You great soft lamp post.", "I... yes. Well. Nothing further to report."]]}]},
	{"who": ["pim", "bramble"], "hours": [19.1, 20.0], "days": [1], "at": ["meet:plaza.0:0", "meet:plaza.0:1"], "talks": [
		{"say": [[1, "That loaf was flat."], [0, "It was flatbread, Nan."], [1, "On purpose?"], [0, "Yes!"], [1, "Hm. Then it was very good. Why didn't you say so?"], [0, "I DID say so. I put a sign up."], [1, "I don't read signs. I read bread."]],
			"ask": [1, "You've had her flat one. Speak up. What did you think?"],
			"answers": [["Best thing I ate all week.", "Good. Somebody write that down for her. She'll only think that she dreamed it.", "Nan! She said ALL WEEK!"], ["It wanted butter.", "THERE. That's a palate. I'd have said butter.", "Butter. BUTTER! Why didn't I think of butter?"]]},
		{"say": [[0, "Nan? Were you ever frightened of it? The oven?"], [1, "Every morning for a year."], [0, "What did you do?"], [1, "Lit it."], [0, "That's all?"], [1, "That's all that there is, love. You light it frightened."]],
			"ask": [0, "Is it like that for you? With the magic?"],
			"answers": [["Every single time.", "Oh, GOOD. I mean, not good. I mean, me too.", "Then you're both doing it properly. Come on. Home."], ["Only before the first spark.", "The first bun! That's when it is! And then it's only buns.", "That's what I said. With more words."]]}]},
	{"who": ["wren", "fennick"], "hours": [18.2, 20.5], "days": [1], "at": ["meet:plaza.5:0", "meet:plaza.5:1"], "talks": [
		{"say": [[1, "It's a hat that tips ITSELF!"], [0, "SHOW ME!"], [1, "You just think something polite, and..."], [0, "Nothing's happening!"], [1, "Give it a second! It's shy!"], [0, "...It's gone over the ROOF!"], [1, "That was VERY polite!"]],
			"ask": [0, "Did you SEE it go? Should we make ANOTHER one?"],
			"answers": [["Yes. With a string on.", "A STRING! Like a kite! A polite KITE!", "I've got string! I've got a mile of it! I never knew what it was FOR!"], ["Let that one be free.", "Oh! It's got a whole LIFE now! I hope that it writes!", "I'll leave the skylight open. In case it comes home."]]},
		{"say": [[0, "Do you ever make a thing, and it's no good, and you're SO sad?"], [1, "On Mondays, mostly."], [0, "What do you do with it?"], [1, "I've got a shelf! For the brave ones!"], [0, "...Can I put a hat on it?"], [1, "I'd LOVE a hat on it!"]],
			"ask": [1, "Have you got one? A thing that didn't work? There's room on the shelf!"],
			"answers": [["A potion that only hums.", "It HUMS? That's not a failure! That's a FRIEND!", "It can sit next to the hat! They can hum TOGETHER!"], ["I've got a whole crate.", "Bring the crate! I'll build another shelf! It'll probably be crooked! It can go on ITSELF!", "I'm so happy that I might need to sit on the ground!"]]}]},
	{"who": ["kito", "rowan"], "hours": [15.2, 16.8], "days": [1], "at": ["by:spot.gate_post", ""], "talks": [
		{"say": [[1, "What's out there? Past the last hill."], [0, "Another hill."], [1, "And after that?"], [0, "You could come and look."], [1, "I've got the gate."], [0, "It's been open for a hundred years, Rowan. I don't think it'll shut if you blink."]],
			"ask": [1, "Would you go? If you could see the road from where you stood, every day?"],
			"answers": [["Yes, and I'd come back.", "Coming back. Yes. That's the part that I'm good at.", "I'll draw you a map with only one road on it. There and home."], ["Somebody has to leave a light on.", "That's how I see it. But it's nice to be asked.", "I steer by that light, you know. We all do."]]},
		{"say": [[0, "I've put you on the map."], [1, "The gate?"], [0, "No. You. There's a small man with a lantern."], [1, "You can't put a person on a map. What if I move?"], [0, "Have you ever?"], [1, "...I went to a wedding once."]],
			"ask": [0, "Look, that's him, there. Have I got the hat right?"],
			"answers": [["He looks kinder than that.", "You're right. I'll do the eyes again. I'd made him look like a gatepost.", "I'm sure that the eyes are perfectly... thank you."], ["Put a duck beside him.", "There's a DUCK? Nobody told me that there was a duck!", "It's a resident. I've got the form."]]}]},
]

static var engaged: Array = []       # who is in the middle of it, or was just now
static var asking := {}              # {"who": [ids], "ask", "answers"}: what they want to know from the witch

var main: Node
var _meeting: Dictionary = {}        # the one being overheard
var _talk: Dictionary = {}
var _line := 0
var _wait := 0.0
var _look := 0.0


## Where a meeting has somebody, or "" when they have none now: [place, activity] as in a schedule.
static func spot(id: String) -> Array:
	for m: Dictionary in MEETINGS:
		var i: int = m.who.find(id)
		if i >= 0 and m.at[i] != "" and on(m):
			return [m.at[i], "idle"]
	return []


static func on(m: Dictionary) -> bool:
	return (Town.day() % EVERY) in m.days and Town.hour() >= m.hours[0] and Town.hour() < m.hours[1] and (not m.has("needs") or StoryState.has_flag(m.needs)) and m.who.all(_free)


static func _free(id: String) -> bool:
	return not CountDay.is_open() and not Together.helping(id) and not Visits.guests.has(id) and not Stories.due(id) and not Devotion.helping(id) and (not Town.NPCS[id].get("caravan", false) or Caravan.here())


## "meet:<place>:<0 or 1>", two people face to face at a place; "by:<place>", in front of whoever is there.
## A place inside of one is written with a dot.
static func place(p: String) -> Array:
	var base := base_of(p)
	var there: Array = Town.place(base)
	var out: Vector3 = Vector3(there[1]).normalized()
	if p.begins_with("by:"):
		return [there[0] + out * (2.35 if base.begins_with("stall:") else 1.7), -out]
	var side := out.cross(Vector3.UP) * (0.85 if p.ends_with(":0") else -0.85)
	return [there[0] + side, -side.normalized()]


static func base_of(p: String) -> String:
	return p.get_slice(":", 1).replace(".", ":")


## Whether this one would like to know what the witch thinks.
static func asks(id: String) -> bool:
	return not asking.is_empty() and id in asking.who


func _process(delta: float) -> void:
	if not main.playing:
		return
	if not _meeting.is_empty():
		_go_on(delta)
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	var here: Vector3 = main.player.global_position
	if asks_no_more(here):
		asking = {}
	if main.player.controls_locked or main.player.flying or Festival.is_open():
		return
	for m: Dictionary in MEETINGS:
		if on(m) and not _talked_today(m) and _together(m) and _person(m.who[0]).global_position.distance_to(here) < HEARD:
			_begin(m)
			return


## They ask only while she is about and they are still there.
func asks_no_more(here: Vector3) -> bool:
	return not asking.is_empty() and not main.player.controls_locked and (not on(asking.meeting) or _person(asking.who[0]).global_position.distance_to(here) > LOST)


func _person(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


static func _key(m: Dictionary, talk: int) -> String:
	return "%s+%s|%d" % [m.who[0], m.who[1], talk]


static func _talked_today(m: Dictionary) -> bool:
	return range(m.talks.size()).any(func(i: int) -> bool: return int(Remarks.heard.get(_key(m, i), 0)) == Town.day())


func _together(m: Dictionary) -> bool:
	var a := _person(m.who[0])
	var b := _person(m.who[1])
	return a and b and a.arrived() and b.arrived() and a.global_position.distance_to(b.global_position) < TOGETHER


func _begin(m: Dictionary) -> void:
	var which := 0
	for i in m.talks.size():
		if int(Remarks.heard.get(_key(m, i), 0)) < int(Remarks.heard.get(_key(m, which), 0)):
			which = i
	Remarks.heard[_key(m, which)] = Town.day()
	_meeting = m
	_talk = m.talks[which]
	_line = 0
	_wait = 0.6
	engaged = m.who


func _go_on(delta: float) -> void:
	_wait -= delta
	var here: Vector3 = main.player.global_position
	var far: float = _person(_meeting.who[0]).global_position.distance_to(here)
	if far > LOST or not _together(_meeting):
		_stop()
		return
	if _wait > 0.0:
		return
	if _line >= _talk.say.size():
		if far < ASKED and not main.player.controls_locked and _meeting.who.all(Town.met):
			asking = {"who": _meeting.who, "meeting": _meeting, "ask": _talk.ask, "answers": _talk.answers}
			var by := _person(_meeting.who[_talk.ask[0]])
			by.tell(StoryState.address(_talk.ask[1]), 7.0, here)
		_stop()
		return
	var said: Array = _talk.say[_line]
	var other := _person(_meeting.who[1 - said[0]])
	other.hush()
	_wait = maxf(2.0, 0.9 + said[1].length() * 0.052)
	_person(_meeting.who[said[0]]).tell(said[1], _wait + 0.5, other.global_position)
	_line += 1


func _stop() -> void:
	_meeting = {}
	engaged = []


## She has said what she thinks. Both of them like her the better for it.
static func answered() -> void:
	for id: String in asking.get("who", []):
		Town.warm(id, 1)
	asking = {}
