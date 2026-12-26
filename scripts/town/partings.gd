class_name Partings
extends RefCounted
## How the townsfolk begin and end a talk: what they say when she comes straight back, or after some days,
## and what they say when she goes. Nobody ever minds that she was away.

const SOON := 45.0           # game minutes in which she has "come straight back"
const LONG := 3              # days without a word between them

## Said as she goes, the first time that day; after that they only wave or nod.
const BYE := {
	"barnaby": ["Mind the step. It's the third one that sticks.", "Aye, off you go. There's always a fire in.", "Take your time coming back. Just come back.", "If you get hungry, you know which door.", "Go easy, lass. The day's got plenty in it."],
	"pim": ["Take a bun! No? Next time, then.", "Come back when it's warm! The bread, I mean.", "Bye! Mind the flour!"],
	"odile": ["Shoulders back, darling. There.", "Do come and touch things again.", "Go on. Be seen."],
	"marlow": ["Off already? And I was about to be charming.", "Go well. No charge.", "If you find anything odd, I'm buying."],
	"vesper": ["Thank you. That was not on my list, and I enjoyed it.", "Good day. I have eleven letters. It can be twelve.", "Do go carefully. I say that to everybody. I mean it."],
	"wren": ["BYE! Hold on to your hat! I MEAN it!", "Come back and I'll have finished it! Probably!", "Wait! No. Nothing! BYE!"],
	"juniper": ["Mind the seedlings on your way.", "Go gently.", "I'll tell the beans that you came by."],
	"isolde": ["Off you go, dear. Take a peppermint.", "Lovely to see you, dear. It always is.", "Go the pretty way. It's no longer, really."],
	"sorrel": ["Go on, then. Drink some water.", "Shut the gate. The mint gets ideas.", "Good. I've a pot on. Come again when I haven't."],
	"fennick": ["Right! Yes. I'd just... where did I put... oh. Bye!", "Come back at four. Or not at four. Four might be loud.", "Mind the... no, it's cooled down. Mostly."],
	"thessaly": ["Goodbye. No. Until next time.", "I shall keep your page.", "Quietly, on the stairs. They creak in F."],
	"orin": ["Good night. Morning. Whichever it is.", "Do look up now and then.", "Oh, are you going? Yes. I suppose that's how it's done."],
	"nettie": ["Bye, pet! Have you got everything? What was everything?", "Mind the elephant! Not you, pet, the teapot. Bye!", "Come and see what's come in tomorrow! I don't know either!"],
	"zahra": ["Good road.", "Go lightly. Come back the same way.", "The kettle stays on until the last one's in."],
	"kito": ["If you get lost, that's a new bit of map. Tell me.", "It's left at the fountain. It's always left at the fountain.", "Go on. I'll draw you getting smaller."],
	"lumi": ["Shh. There. That's your goodbye. It's two notes.", "Bye! You walk in three-four, did you know?", "Hum something on the way!"],
	"moira": ["Off you go, my love. I'll be here. I do that now.", "Have you eaten? Don't answer. Go on.", "Mind how you go, my love."],
	"amabel": ["Oh, yes, of course. Goodbye. Um. Thank you for stopping.", "It's nine steps down. Ten. Sorry, nine.", "Goodbye! I'll tell you if it turns."],
	"bramble": ["Hm. Go on, before it gets cold.", "Hm. Sit down longer next time.", "Take a coat. I don't care what it's doing out there."],
	"garrick": ["Aye. Go careful.", "Mind your head.", "...Good, that. Bye."],
	"rowan": ["The gate's open. It always is.", "One out. I'll mark you down as coming back.", "Safe round, then. That's not an order."],
	"elowen": ["The door's on the latch.", "Go slowly. The path likes it.", "Peace on your road."],
	"pippa": ["RACE YOU! ...To wherever you're going!", "Bye! I bet you can't get there in TEN!", "I'm going too! I'm just going FASTER!"],
	"tobin": ["You didn't see me.", "Bye. I'll be about.", "Third barrel. If you need me."],
}
## She has only just gone, and here she is again.
const AGAIN := {
	"barnaby": ["That was quick. I'd not even wiped the table.", "Back already? Good. I'd just thought of the end of that story. ...It's gone again."],
	"pim": ["You're back! Did you forget a bun? You did, didn't you?"],
	"odile": ["Back again. I knew that you were thinking about the green."],
	"marlow": ["Ah, they always come back. It's the waistcoat."],
	"vesper": ["Again? I had only just finished being pleased about the last time."],
	"wren": ["You came BACK! I had another thing to tell you! It's gone! Stay till it comes!"],
	"juniper": ["Oh, good. I'd saved you a bit of the quiet."],
	"isolde": ["Twice in a day, dear. People will say that I'm interesting."],
	"sorrel": ["What have you forgotten? ...Nothing? Hm. Stand there, then, and hold this."],
	"fennick": ["Oh! I was just talking to you. You'd gone. I'd got to a good bit."],
	"thessaly": ["You again. That sounded wrong. You, again. Better."],
	"orin": ["Was that a day? It felt short. ...Oh. It was a minute."],
	"nettie": ["There you are, pet! I was just telling the teapot about you!"],
	"zahra": ["The shortest road is the one back. Sit."],
	"kito": ["Round in a circle, eh? That's how I found most of the coast."],
	"lumi": ["Your steps came back! Same tune, other way round!"],
	"moira": ["Back so soon? I'm not going anywhere, my love. But do keep checking. I like it."],
	"amabel": ["Oh! Hello again. I'd just thought of what I should have said. It was 'hello'."],
	"bramble": ["Hm. Forgot your biscuit. I didn't."],
	"garrick": ["Twice. ...All right."],
	"rowan": ["Back already. That's the best kind of patrol."],
	"elowen": ["The latch hadn't even settled. Come in."],
	"pippa": ["You came back! That means I WON!"],
	"tobin": ["You found me again. That's two."],
}
## Some days have gone by.
const WHILE := {
	"barnaby": ["There she is. I've kept your chair from getting cold. Mostly by sitting in it.", "Well, now. Sit, sit. Tell me all of it, or none of it. The soup's the same either way."],
	"pim": ["Oh, it's you! I've made eleven new things since! Nine of them are nice!"],
	"odile": ["Darling. Turn round. Yes. Wherever you've been, it agreed with you."],
	"marlow": ["Look who the tide brought in. I've three stories saved up, and one of them's true."],
	"vesper": ["You have been busy with something you like. One can tell. I am glad of it."],
	"wren": ["You're HERE! I've got four hats to show you! Five! One's a mistake! It's the best one!"],
	"juniper": ["Everything's a bit taller than when you saw it last. Come and look."],
	"isolde": ["There you are, dear. The town has been behaving itself. It wanted to tell you so."],
	"sorrel": ["You look rested. Good. That's worth three of my bottles."],
	"fennick": ["You won't believe... no, wait, you've not seen the... no. Start again. Hello!"],
	"thessaly": ["Hello. I've been saving a word for you. It's 'gallivant'."],
	"orin": ["Hello. Jupiter has moved a little since you were here. I haven't."],
	"nettie": ["Pet! Come in! What have you seen? Was it big? Did it have a handle?"],
	"zahra": ["A traveller comes when the road is done with her. Welcome to the fire."],
	"kito": ["I had you on the map with a question mark. Hold still, I'll rub it out."],
	"lumi": ["There's that step! I've had a rest in the music just your size!"],
	"moira": ["Hello, my love. I hope it was somewhere lovely. You're allowed, you know."],
	"amabel": ["Hello! It's working now. The thing. You haven't seen the thing. I'm so glad, I get to show you."],
	"bramble": ["Hm. There you are. Sit. Eat first, talk after."],
	"garrick": ["Good to see you. ...That's all. Good to see you."],
	"rowan": ["In, and well. That's the best line that I'll write today."],
	"elowen": ["I've thought of you kindly now and then. It does no harm. Come and sit."],
	"pippa": ["I've got FASTER since! Look! You missed it! LOOK!"],
	"tobin": ["I've got a new place. I'll show you. Only you."],
}
## Who lifts a hand, and who only nods.
const NODS := ["garrick", "vesper", "bramble", "sorrel", "rowan", "tobin", "thessaly", "elowen"]

static var left: Dictionary = {}     # id -> the game minute at which they parted; not kept in the save


static func _pick(lines: Array, id: String) -> String:
	return lines[absi(hash(id) + Town.day()) % lines.size()]


## The first thing said to her, when she has only just gone or has been gone for days; "" otherwise.
## To be asked before Town.spoke(), which forgets how long it was.
static func opener(id: String) -> String:
	if not Town.met(id):
		return ""
	if Town.day() - int(Town._last_talk_day.get(id, Town.day())) >= LONG:
		return _pick(WHILE[id], id)
	var key := "%s|again" % id
	if Town.minutes - float(left.get(id, -1e9)) < SOON and Town.minutes >= float(left[id]) and int(Remarks.heard.get(key, 0)) != Town.day():
		Remarks.heard[key] = Town.day()
		return _pick(AGAIN[id], id)
	return ""


## What they say as she goes, or "" for only a wave. It counts as said.
static func bye(id: String) -> String:
	left[id] = Town.minutes
	var key := "%s|bye" % id
	if int(Remarks.heard.get(key, 0)) == Town.day():
		return ""
	Remarks.heard[key] = Town.day()
	return _pick(BYE[id], id)


static func gesture(id: String) -> String:
	return "nod" if NODS.has(id) else "wave"
