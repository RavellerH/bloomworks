class_name Evenings
extends RefCounted
## What happens between two people after the first evening out: the second and the third time at each
## place, which are never the first time over again, and what is said over breakfast once they are
## married. The first evenings are in Hearts.DATES.

## The second time: what he says there, then what he asks, and what the witch can answer.
const SECOND := {
	"marlow": {
		"springs": ["I brought a towel this time. Two towels. I've become the sort of man who plans.", "I used to say that I'd stop when I'd made enough. I never did work out what enough was. How do you tell?", [["When you stop counting.", "I haven't counted a thing since we sat down. ...Well, there it is, then."], ["When somebody saves you a seat.", "You've been saving me one for weeks. And here's me, thinking it was a small bench."]]],
		"lighthouse": ["Six boats went by in the time it took to walk up. I didn't wish I was on one. I checked.", "If I'd gone, that first week. If the boat hadn't been late. Do you ever think about the things that nearly weren't?", [["I'm glad of the late boat.", "I wrote to the captain, you know. To say thank you. He thought that I was being sarcastic."], ["I think we'd have met anyway.", "On some quay. You'd have been buying string. I'd have given you a terrible price."]]],
		"stars": ["I've been practising. That's the Teapot. And that one's the, er. That's a lamp on the citadel.", "Go on, then. You could have anything up there. Which one shall I get you?", [["The little one by itself.", "That's what I'd have picked. It wants company. I'll see what I can do about the price."], ["I've got what I want.", "...Well. I've gone and lost my patter. Thirty years I've had that patter."]]],
		"cablecar": ["I carried a crate up here once, for a bet. I'd have carried two if I'd known who I'd be telling.", "I've always sold people what they wanted. Nobody's asked me what I want. Go on. Ask me.", [["What do you want, Marlow?", "This. Tuesday. More or less exactly this Tuesday, over and over. That's awful, isn't it? It's so cheap."], ["I think I know.", "You do, too. You've got it on your face. I must have it on mine."]]]},
	"fennick": {
		"springs": ["I brought a thermometer! And then I didn't use it! It's still in my pocket! I'm so proud!", "When you're all warm like this, does everything in your head stop shouting? Mine does. Is that normal?", [["That's called resting.", "RESTING! I've heard of it! It's excellent! Why does nobody advertise it?"], ["Mine does it when you're here.", "...Oh. Oh, that's the same as mine, then. We've got the same one."]]],
		"lighthouse": ["I came up on my own on Tuesday, and I asked the keeper about the lens for four hours. He's moved.", "If you were a machine, and I'm not saying that you are, what would you be for?", [["For making the light go further.", "You ARE! That's what you DO! I've got the drawings to prove it!"], ["For nothing. Only for fun.", "The best ones are! I've never built one of those that didn't work!"]]],
		"stars": ["I made us a blanket that heats itself up. It only caught fire a bit. It's a shorter blanket now.", "Do you mind it? That I'm a lot? People say I'm a lot.", [["I like a lot.", "I'm going to need that in writing. I'm going to frame it. I'm going to build the frame."], ["You're exactly enough.", "Nobody's ever measured me and got THAT. Do it again. No, don't. Don't change it."]]],
		"cablecar": ["I greased the big wheel. Just because we were coming. It purred. Did you hear it?", "I've only ever been good at things that you can take apart. What if I'm no good at this?", [["You're listening. That's most of it.", "Listen first. She said that! Your gran! She MEANT it! It wasn't about cauldrons at all!"], ["Then we'll learn it together.", "I'll bring the biscuits. I'm very good at the biscuits part."]]]},
	"orin": {
		"springs": ["I have brought no instruments whatever. I feel quite undressed without a notebook. I beg your pardon. You know what I mean.", "May I ask what you look at, when you can't see very far?", [["Whoever's closest.", "Ah. ...Then I've been going about it from the wrong end. All those years."], ["The steam. It makes shapes.", "So it does. That one's a goose. It's the first thing I've ever named that will be gone by supper."]]],
		"lighthouse": ["I timed it. The lamp comes round every eleven seconds. I found that I was waiting for it so as to see your face.", "If you were very far away, how would you like to be told that somebody was thinking of you?", [["With a light in a window.", "I have a window. It faces your road. I shall see to it tonight."], ["With a letter. A silly one.", "I've written four. They're all in my desk. They are extremely silly."]]],
		"stars": ["I've decided what to call the blue one. I've written it in the book in ink. I'll tell you when the wind drops.", "Everything up there is so old. Does it ever make you feel small?", [["Yes. And I like it.", "So do I. It's a great relief, being small. One can fit in beside somebody."], ["Not when I'm with you.", "I see. No, I... I see. I'm going to look at the ground for a moment."]]],
		"cablecar": ["I slept in the afternoon so as to be awake for this. I dreamed that I was awake for it. It was very like.", "I'm used to waiting for things that come round once in eighty years. Would you tell me if I'm being too slow?", [["You're not. I'm in no hurry.", "No. Nor am I. How very restful it is, to be in no hurry with somebody."], ["A little faster would be nice.", "Then I... yes. There. Is that... yes. Your hand's cold. Mine too. They'll do each other good."]]]},
	"rowan": {
		"springs": ["I left the gate to the duck for the evening. It's got the hat.", "What do you do with your hands, when there's nothing to hold?", [["Hold mine.", "...That's a very good system. I'll see that it's kept up."], ["Skip stones.", "I haven't done that since I was ten. Seven! Did you see? SEVEN! I beg your pardon. Seven."]]],
		"lighthouse": ["I thought about what you said, all week. I've been telling the keeper good night. He says it's the first time in nine years.", "I spend my days making sure that people get home. Where do you feel at home?", [["Where there's a light on.", "Then I'll light one. I'll light all of them. You'll be able to see it from the moon."], ["On the road, coming back.", "I'm at the other end of that road. Every evening. I thought that you ought to know who you're walking towards."]]],
		"stars": ["I counted the doors on the way up. I lost count at nine. I was thinking about something else. It was you.", "If there were nothing at all to guard, I don't know who I'd be. Do you?", [["You'd still be kind.", "Oh. I'd always thought that that was only part of the uniform."], ["You'd be mine.", "Yes. Ma'am. I mean... yes. I'd like that post. I'd like it for good."]]],
		"cablecar": ["You showed me the lake, last time. I went. On my day off. I took a sandwich and I sat there like a person.", "Where shall I go next? I'd like you to choose. I trust you with the map.", [["The bamboo, at sunrise.", "South-east. I tell everyone the way there. I've never once seen it. ...Would you come?"], ["Wherever I'm going.", "That's what I was hoping it would say."]]]},
	"vesper": {
		"springs": ["You'll observe that I've taken off my hat. I believe the last person to see that was my mother.", "I'm told that there are people who do nothing at all, on purpose, for a whole day. How does one begin?", [["By taking your watch off.", "...There. How peculiar. It's still evening, without it."], ["You've begun already.", "Have I? Good heavens. And nobody has come to tell me about a drain."]]],
		"lighthouse": ["I've walked round four of the nine. I've added a column to the list, for whether a thing is beautiful. They all are. It's a hopeless column.", "What's the most impractical thing you've ever been glad of?", [["This walk.", "Two hours, for no purpose. Yes. I should put it down as the best use of an evening this year."], ["A hat that sings.", "I should very much like to see it. I should like to see it in a budget meeting."]]],
		"stars": ["I've brought a flask, two cups, and nothing in writing. You may search me.", "I have always been the one who stays to put the chairs away. Would you think less of me if I left them?", [["I'd help you leave them.", "Together, then. Straight out of the door. We shan't look back at the chairs."], ["I'd think more of you.", "I'm not used to that. I shall have to find somewhere to keep it."]]],
		"cablecar": ["The town is still there. I looked, before I sat down. I only looked once.", "I'd like to ask you something that isn't on any agenda. Are you happy, my dear? With me?", [["Very.", "Then that's carried. Unanimously. I've never been so glad of a vote."], ["Ask me every week.", "I shall. Thursdays. No. Whenever I think of it. I expect that'll be most days."]]]},
	"garrick": {
		"springs": ["Brought soap. ...Not for you. For me. Been in a mine.", "You ever been somewhere so warm it frightened you?", [["Once. It was your mountain.", "Aye. Me too. Funny how you can be frightened of a kind thing."], ["No. I'd stay in it.", "That's you all over. You'd put the kettle on in a volcano."]]],
		"lighthouse": ["Counted the stairs. Hundred and twelve. Don't mind them. Said I wouldn't.", "My dad never said much. I used to think he'd nothing to tell me. You think people know? If you don't say?", [["Some do. Say it anyway.", "Right. ...I like it when you're here. There. That wasn't so bad."], ["I always know.", "Thought so. You've got good ears. You can hear a thing that isn't loud."]]],
		"stars": ["Made you a seat. Carried it up. It's stone, so it's stopping here.", "What's it like, flying? I've only ever gone down.", [["Like being let out of school.", "Ha. ...I'd have liked that. I'd have liked to see your face, the first time."], ["I'll take you, one day.", "On that broom? With my boots? ...Aye. All right. If you hold on. If I hold on."]]],
		"cablecar": ["It goes, now. You did that. Dad would've stood there and kicked it, to be polite.", "He told me to build it for somebody I loved. Took me a while to find out who it was. You mind that it was you?", [["I don't mind at all.", "Good. That's... good. I'll put some more bolts in."], ["You put in extra bolts for me.", "Forty. I've counted them since. Forty extra. Didn't know why. Knew your weight, though, somehow."]]]},
}

## The third time, and now and then after that: no questions, only being there.
const THIRD := {
	"marlow": {"springs": ["I had something clever to say. It's gone off in the steam.", "Let it go. I've got others. I don't need any of them just now."], "lighthouse": ["The keeper waved at us. He's got us down as regulars.", "I've never been a regular anywhere. I'm going to have a mug with my name on."],
		"stars": ["I've stopped pricing them.", "That's all. I only wanted to tell you I'd stopped."], "cablecar": ["There's your chimney. There's my stall. Look how close together they are.", "You could put your thumb over both of them. Go on. ...There. Got us."]},
	"fennick": {"springs": ["Shh. No, listen. It goes glup.", "...Glup. It's my favourite word that anything's ever said."], "lighthouse": ["I had an idea on the stairs, and I didn't write it down!", "I thought, I'll just have it. I'll just HAVE an idea. With you. And let it go out to sea."],
		"stars": ["I've worked it out. It isn't rivets. It's holes.", "Somebody pricked them, with a pin. So that we'd be able to breathe."], "cablecar": ["I'm not going to talk the whole way! I'm going to look out of the window like a normal...", "LOOK! A GOAT!"]},
	"orin": {"springs": ["I have an entry for this evening. It's one word.", "It says, 'Yes.' I'm not certain what the question was."], "lighthouse": ["There. And there it is again. Eleven seconds.", "I used to think that it was a long time to wait for a light."],
		"stars": ["You found that one before I did. You pointed. I hadn't even put my glasses on.", "I'm not the only one who looks up any more. I can't tell you what that's like."], "cablecar": ["I've brought the small telescope, so as to look at the town.", "Pim's feeding the pigeons. Somebody has left a lamp on for us. It's really a very good planet."]},
	"rowan": {"springs": ["Nothing to report.", "I've never been so pleased to say it."], "lighthouse": ["We could be keepers. You and me, and a lamp.", "I'd do the stairs. You'd do the light. I think that's how it is already."],
		"stars": ["Forty-one doors. All in.", "And you. You're forty-two. I've been meaning to tell you that there's a forty-two."], "cablecar": ["I used to stop at the wall, and look out.", "Now I go out, and look back. It's a very nice wall. I'd never seen the front of it."]},
	"vesper": {"springs": ["I believe that I fell asleep. In company. In the middle of a sentence.", "It wasn't an important one. I'd only got as far as 'I love'."], "lighthouse": ["I had a remark prepared. I find that I'd sooner hold your arm.", "The remark was about lamp oil. You haven't missed anything."],
		"stars": ["One. Two. ...No. I shan't.", "They'll manage without being counted. I expect that they always have."], "cablecar": ["I used to come up here to check on them all.", "Now I come up here to be somewhere that they can't check on me. You've been a dreadful influence, my dear."]},
	"garrick": {"springs": ["...", "...That was a good talk."], "lighthouse": ["Told the lads I was walking out with you. They said, 'We know, Garrick. You've been whistling.'", "Didn't know I whistled."],
		"stars": ["Seat's held up.", "So've we. Both of them are good and solid. You can put your weight on that."], "cablecar": ["Hear that? The wheel. That's my dad's sound.", "He'd have liked you. He'd have said, 'She'll do.' That was him shouting."]},
}

## Over breakfast, at home: two things he says, what he asks, and the answers. They take turns.
const BREAKFAST := {
	"marlow": [["I made eggs. I haggled with the hen. She won.", "There's a letter from a man who wants to sell me a boat. I've used it to wedge the table."], "What's the plan for today, then, partner?", [["Something new.", "Good. Tell me about it at supper. Leave out the explosions, and then tell me those last."], ["Nothing. Stay here a bit.", "The stall opens when I open it. That's the beauty of a stall. Budge up."]]],
	"fennick": [["I made toast! It's a bit... it's toast ALL the way through! It's very thorough!", "I got up at four and I fixed the drawer! And then I unfixed it, because it'd stopped making the noise you like!"], "What did you dream? I dreamed that I was a teapot. I was a really good one!", [["I dreamed I could fly.", "You CAN fly! That's just remembering! You had a dream about TUESDAY!"], ["You were in it. You were pouring.", "I KNEW it! We had the SAME one! I hope I didn't spill!"]]],
	"orin": [["Good morning. I'm told that this is what it looks like. It's rather pink.", "I came in at five, and you'd left the lamp for me. I stood in the door and looked at it until it was quite light."], "Would you sit by the window? I've only ever seen you by the other sort of light.", [["(Sit in the sun.)", "Oh. ...No, don't move. I'm making an observation. I expect that it'll take all morning."], ["Come and sit in it with me.", "It's very warm. I see now why people are so fond of it. May I put my head on your shoulder? I've been up for a day and a half."]]],
	"rowan": [["I've checked the doors, the windows and the weather. All sound. I made porridge.", "I put honey in yours. A regulation spoonful. And then another one."], "I go on at eight. Is there anything that you'd like me to look after for you today?", [["Only yourself.", "I'll put it in the log. 'Look after self. By order.' I've never disobeyed an order."], ["My favourite cup's cracked.", "Give it here. I'll have it mended by tonight. I'll carry it in my hat."]]],
	"vesper": [["I have made the tea. I've made it at the wrong strength, in the wrong pot, and I didn't look at the clock. I'm having a wonderful time.", "There were nine letters under the door. I've put the fern on them."], "I've an hour before anybody needs me. How would you like to waste it?", [["Read me something.", "'Notice regarding gutters.' No? Then I shall make one up. 'Once upon a time there were some gutters.'"], ["Dance in the kitchen.", "In my slippers? ...Mind the chair. I'm told that I lead rather well. I do it all day."]]],
	"garrick": [["Bread. Cheese. Kettle's hot.", "You talk in your sleep. It was about ribbons. I said, 'Aye.' You seemed pleased."], "Sit a minute before you go. Got time?", [["Always.", "Good. ...Good. That's the best chair, that. I made it for this."], ["I've got till the kettle's cold.", "It's a big kettle. I got the biggest one they had."]]],
}
const HOME := {
	"marlow": ["I moved your boots nearer the fire. They were looking at me.", "I tell customers I've got to get home. I say it louder than I need to.", "I sold the good lamp, and then I bought it back. It lives here."],
	"fennick": ["I've labelled the red lever 'NO'. And underneath I've put 'please'. I think it's friendlier.", "I came home a different way so that I'd get to see the house from the front!", "I love you more than brass! I've been working up to that all day!"],
	"orin": ["I've moved the bed eleven inches. Now Venus comes in at the window.", "I find that I look for your light first now, and then the others.", "You put a blanket over me on the roof last night. I was only pretending to be asleep. I wanted to see what you would do."],
	"rowan": ["I straighten the mat when I come in. I like to think that it's straight for you.", "I used to have one hook for my coat. There are two now. I look at them quite a lot.", "Somebody asked me the way today, and I nearly gave them directions to here."],
	"vesper": ["I left the guild while people were still talking. I simply stood up. I recommend it.", "I found one of your hairpins in the ledger. I've left it there, to keep my place.", "The fern has moved in. I hope that you don't mind. It was lonely at the office. One of us was."],
	"garrick": ["Mended the gate. It wasn't broken. Wanted something to do till you got in.", "Folk ask how I am. I say, 'Married.' Seems to cover it.", "House is quiet when you're out. Not my sort of quiet. The other one."],
}


## Which evening at a place this is for them: 1, 2 or 3. After the third they take turns.
static func which(id: String, place: String) -> int:
	var been := int(Remarks.heard.get("date|%s|%s" % [id, place], 0))
	return been + 1 if been < 3 else 1 + been % 3


static func went(id: String, place: String) -> void:
	var key := "date|%s|%s" % [id, place]
	Remarks.heard[key] = int(Remarks.heard.get(key, 0)) + 1


## The two things he says at a place on the `n`th evening there.
static func words(id: String, place: String, n: int) -> Array:
	match n:
		2:
			return [SECOND[id][place][0], SECOND[id][place][1]]
		3:
			return THIRD[id][place]
	return Hearts.DATES[place][id]


## What the witch can answer that evening, or [].
static func answers(id: String, place: String, n: int) -> Array:
	return SECOND[id][place][2] if n == 2 else []


## Whether there is breakfast to be had: at home, in the morning, with him there. Once a day.
static func breakfast(id: String) -> bool:
	return Hearts.stage(id) == "married" and Town.hour() >= 5.0 and Town.hour() < Town.BREAKFAST_TILL and Town.scheduled(id)[0].begins_with("yours:") and int(Remarks.heard.get("breakfast|" + id, 0)) != Town.day()


static func had_breakfast(id: String) -> void:
	Remarks.heard["breakfast|" + id] = Town.day()
