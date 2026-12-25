class_name Comfort
extends RefCounted
## Two things that friends are for. A hug, for anybody who knows her well, whenever she likes. And now and
## then one of them is having a bad day: she can ask, or sit with them, or hold on to them. Nothing is lost
## if she doesn't; the day passes. If she did, they say so afterwards.

const HUGS := 5              # hearts before somebody can be hugged
const KNOWS := 3             # hearts before somebody lets her see that it's a bad day
const EVERY := 4             # days from one bad day in town to the next

const HUG := {
	"pim": ["You're warm! Or I'm warm! One of us has been near an oven!", "I've got flour all down your back now. That's how people will know."],
	"odile": ["Mind the pins. ...Oh, never mind the pins.", "I don't, as a rule. You've been made an exception of."],
	"marlow": ["Well! That's gone and made my whole week, and it's only the start of it.", "No charge. No charge at all."],
	"vesper": ["Oh. I... yes. Thank you. I'm not certain where one puts one's arms. ...There. I see.", "I had a meeting at three. I find that it can wait."],
	"wren": ["SQUEEZE! Tighter! My hat's come off! Leave it!", "I've been hoping you'd do that since BREAKFAST!"],
	"juniper": ["You smell of outdoors. Stay a minute. We'll take root.", "The beans are looking. Let them. They could do with an example."],
	"isolde": ["Oh, my dear. Yes. Just like that. I'm not made of china.", "Forty years of shaking hands. This is a great deal better."],
	"barnaby": ["Come here, you. ...There. That's what I'd call a proper good evening.", "I give a fair hug. I've been told. It's all the barrels."],
	"sorrel": ["Twenty seconds is the correct dose. I'm counting. ...I've stopped counting.", "Good. Your shoulders have come down. So have mine."],
	"fennick": ["A HUG! I've got a spanner in this hand! Mind the spanner! I've dropped the spanner!", "You could run a whole TOWN on this!"],
	"thessaly": ["Goodness. ...I've read about these. They don't do it justice.", "One more line, please. Before you close it."],
	"orin": ["Oh. You're much nearer than I'm used to things being. No, don't go.", "It's quite dark in here, and very warm. I like it extremely."],
	"nettie": ["OOH, come here! I've had nobody to squash since the children got fast!", "I'm keeping this one! It's not for sale!"],
	"zahra": ["Among my people, whoever lets go first has to make the coffee. ...I'm in no hurry.", "Good. Now some of you comes along with us."],
	"kito": ["You're like a really good inn! You're like when you see the inn!", "I'll put a mark on the map. Just here. 'Hug.'"],
	"lumi": ["You've got a heartbeat! It's in THREE! You're a WALTZ!", "Shh, shh, stay, I'm learning it."],
	"amabel": ["Oh! I'm being... yes. Yes, all right. Mind the pencils.", "I've worked out what it's for. This. It's for holding things up."],
	"moira": ["There you are. There you are. There you are.", "I had eleven years of these saved up, you know. You'll have to let me get through them."],
	"bramble": ["Hmph. Come on, then. Properly. I shan't break.", "You need feeding. But you're doing better. I can feel it."],
	"garrick": ["...Aye.", "Don't let go yet. ...No reason."],
	"rowan": ["Oh. I'm on duty. ...I believe that I'm allowed. I believe that this is what it's for.", "All safe. Both of us. I'd like it logged."],
	"elowen": ["I'd forgotten how it goes. ...It comes back. Like swimming.", "You're the warmest thing that's been up here since the kettle."],
	"pippa": ["GOTCHA! I hugged you FIRST! I WIN!", "You're squashing Gerald! It's all right! He LIKES it!"],
	"tobin": ["...", "You can do that again. If you want to. I'll be here."],
}

## What is wrong: two things they say. Then what they say when she asks, and when she sits with them (a hug
## has its own words), and what they say another day.
const BAD := {
	"pim": [["Everything's stuck to the tin today. All of it. I've been cheerful since six o'clock and I've run out.", "I'm fine! I'm... no. I'm not, very."], "It's only bread. It's not the bread. It's that I couldn't ask anybody, because I'm the one who's always all right.", "...You're not even going to say something nice. That's so nice.", "I burned a whole tray yesterday, and I laughed. I thought you'd like to know that it's gone."],
	"odile": [["I've unpicked the same seam four times. It's a perfectly good seam.", "Don't look at the dress. Don't look at me, either. Look at the wall."], "I had a teacher who said I'd never have hands for it. She's been gone for twenty years, and today she was standing just behind me.", "Hm. She's gone quiet. She never could bear an audience.", "I finished the seam. First try. I said, 'There,' out loud, to nobody."],
	"marlow": [["No patter today. I went to the cupboard, and there was none in it.", "Have a pear. I can't seem to sell them. I can't seem to want to."], "It's my brother's birthday. He's three islands off, and I've not written. It gets harder every year that you don't.", "You're a very restful customer. You've bought nothing at all for ten minutes.", "I wrote it. One page. I said, 'I'm sorry it's late. Come and see the sunset.' And I posted it before I could price it."],
	"vesper": [["I have read this line eleven times. It's the date.", "Do sit down. I'm afraid that I'm not very good company. I'm hardly any company at all."], "I made a mistake, in the accounts. It's a small one. Nobody was hurt. I can't seem to put it down.", "You've moved the inkwell a little to the left. It's better there. It's all a little better.", "I told them about the error. They said, 'Oh, is that all?' I have been carrying it about like a piano."],
	"wren": [["I'm not doing exclamation marks today.", "I made a hat, and it's just a hat. It hasn't got anything in it."], "Somebody laughed. Not the nice sort. It's silly. I'm loud, so people think that it doesn't go in.", "...You can hold the other end of the ribbon. There. That's nice. Don't pull.", "They're BACK! The exclamation marks! I found them! They were under YOU!"],
	"juniper": [["The little pear tree didn't come back. I kept thinking it was only late.", "I've been telling it good morning. I think I knew. I think I was only being polite."], "I planted it the week I came here. I thought, if it stays then so shall I. I know I'm not a tree. I know that.", "Put your hand on the bark. ...Yes. It was a good one, wasn't it?", "There's a shoot. Not on the tree. Next to it. It must have been leaning on it all along."],
	"isolde": [["Forgive me, dear. I was somewhere else. I was a good way back.", "It's one of those days when all the chairs are the ones that people used to sit in."], "I went to tell somebody a joke, and I'd got my hand on the door before I remembered that he's been gone nine years. It was such a good joke.", "You needn't find something to say. I've had a lifetime of people finding something to say.", "I told the joke to Barnaby. He didn't understand it at all. It was perfect."],
	"barnaby": [["Quiet in there today. I've wiped the same table three times.", "Soup's on. I don't know that I fancy it, myself."], "She'd have been sixty, today. My wife. I made the cake. Then I didn't know who to cut it for.", "Aye. Sit. That's her side, that. She'd not mind. She'd want to know why I've not given you a plate.", "We ate that cake, the whole inn did. Everybody had to say one true thing about her. I've not laughed so much in years."],
	"sorrel": [["I've run out of something. I can't work out what. It isn't on the list.", "If you're ill, I'll see to you. If you aren't, I might just stand here."], "I sat up all night with a fever. The child's well. He's eating toast. And I went home, and I shook. That's always when it comes. After.", "Mm. That's helping. I don't know what it is that you're doing. Don't tell me the dose.", "I slept for ten hours. I've written it up as a treatment. 'Somebody came and stood there.'"],
	"fennick": [["I've turned them all off.", "I had an idea and it was the same idea as last week. I think there might only have been the one."], "It's just that everybody laughs when it blows up. And I do as well! And some days I wanted it to WORK.", "You're looking at the drawing. The actual drawing. Nobody ever... it's that bit there. That's the bit I like as well.", "It WORKED! It didn't do anything it was meant to! But it did something! And it did it all DAY!"],
	"thessaly": [["I closed early. There's a sign. It says, 'Closed early.' I couldn't think of a better one.", "I've had a book open since this morning, and I haven't gone in."], "I wrote something of my own once. I found it today at the back of a drawer. It's good. That's what is so sad. It was good, and I put it in a drawer.", "People will tell you to turn over a new leaf. One is allowed to sit on the old one for a while.", "I've read it to somebody. Orin. He didn't say a word until the end, and then he asked if there was any more."],
	"orin": [["Seven nights of cloud. I've begun to forget where I'd put everything.", "I went up all the same. I sat there. I felt rather foolish."], "I've looked for something new for thirty years, and it struck me last night that nobody's waiting for it. I'd only assumed that somebody was.", "Ah. ...No, I see. There's somebody here. That's a different matter.", "It cleared, at four in the morning, for eleven minutes. I thought of you before I thought of the telescope."],
	"nettie": [["I sold the music box. The one with the bird. I didn't mean to! She had the money, and I'd my mouth open to say no...", "I'm being daft, pet. It's a box."], "It's just that I like things to stay! Everything comes in at that door, and I love it, and then it goes out of it!", "You're not buying anything! You're not even looking at anything! You just came in to see me! Oh, pet!", "She brought it back! The bird was stuck! And I mended it, and I let her have it again! And I didn't mind! I'd had another go of it!"],
	"zahra": [["The fire's slow today. Everything's slow. Even I'm slow.", "Sit if you like. I've no stories in me. I looked."], "There was a girl who used to ride at the back. She's married now, in the east, and she's happy. I counted heads this morning, and I got to her place, and I stopped.", "This is how we do it on the road. Someone sits down beside you, and nobody asks when you're getting up.", "I had word from her. It's a boy. She's named him after the snail."],
	"kito": [["I got the coast wrong. A whole headland. It's been wrong on every copy for two years.", "I keep looking at it. It just sits there, being somewhere else."], "Somebody followed it. They were fine! They only got wet! But they trusted it. They trusted ME, and there was a sea there.", "Thanks. You're a very good landmark. You're where I left you.", "I went back and walked the headland. All of it. It's right now. I put a tiny figure on it, sitting down. That's us."],
	"lumi": [["I haven't got one today. A song. There isn't one.", "It's gone all flat, like when you put your hand on the strings."], "I heard my sister's bit in my head and I couldn't remember her actual voice. Just for a second. I couldn't get it.", "...You're humming. You don't know that you're humming. Keep... don't stop, keep going.", "I've got it back! Her voice! It's a bit croaky! I'd been trying to remember it NICE!"],
	"amabel": [["I've been drawing the same line since breakfast. It's a very good line. It isn't going anywhere.", "I'm perfectly well! I only keep taking things apart. I can't seem to want to put them back."], "I had a letter from home. It's all very kind. They ask if I've done anything useful yet. ...I read it standing up, and then I found that I'd sat down.", "You haven't said that it's useful anyway. Everybody always says that it's useful anyway. Thank you.", "I wrote back! I drew them the bird. I put, 'This is what I've been doing.' I didn't put what it's for."],
	"moira": [["I'm all right, love. I'm only having a look at the lake.", "Some days it catches up with me. Eleven years is a good deal of Tuesdays."], "I missed your mother's fortieth. I missed the winter that Barnaby had. I'd do it again. That's what is so hard to carry, that I'd do it again.", "You don't have to be anybody's reason. You can just sit here and be somebody's elbow.", "Your mother wrote. Four pages, and three of them are cross. I've never been so glad of anything."],
	"bramble": [["My hands won't close. It's the damp. Don't you start fussing.", "Pim did the kneading. She did it well. I stood there like a coat stand."], "Seventy years, I've got up and done it. If I can't do it, then what am I? Eh? Go on. You're clever.", "...You've got nice hands. Warm. Leave them there. If anybody asks, I'm inspecting them.", "Hands are back. For now. I've shown Pim the plait, though, the one I said I'd never show anybody. It's hers. It was time."],
	"garrick": [["Not much of a day.", "You can stop. I'll not be much good, mind."], "Roof came down, when I was a lad. Three of us got out. It's today, that. ...It's always today, once a year.", "...", "Went down and lit three lamps. Sat with them. It was all right. It was better than not going."],
	"rowan": [["All's well. ...That's what I say. It's what's on the form.", "I didn't sleep. I kept getting up to look at the road."], "Somebody was late last night. Only by an hour. They'd stopped to pick blackberries. I'd got as far as thinking what I'd say to their mother.", "You're standing on the side that I usually watch. ...I'll leave it to you, then, for a minute.", "I slept. I told Vesper about the blackberries. He said that he does it, too. The whole town, every night. We've agreed to take turns."],
	"elowen": [["The fire went out, and I didn't get up for it. I'm not certain how long ago.", "You shouldn't have come all this way. ...I'm so glad that you came all this way."], "I tried to remember all nine of their names in order. I had to stop at seven. I had to stop, and go and look at the wall.", "Your coat's still cold from the climb. It smells of down there. Don't take it off yet.", "I've written them on the lintel, all nine. There was some room at the end. I hope that you don't mind. I put you."],
	"pippa": [["I don't WANT to race.", "I lost my tooth. Not out of my mouth. I lost it AFTER. It was in my pocket and I ran."], "It was going to be for the box. With the others. Aunt Nettie's got a box. And now there'll be a GAP.", "...You can sit here. You can be on my team. We're not doing anything. We're the not-doing-anything team.", "TOBIN found it! He looked for a whole DAY! He didn't even tell me he was looking! He just LEFT it on my PILLOW!"],
	"tobin": [["I'm not hiding. I'm just here.", "You can go and see Pippa. She's nicer today."], "They were picking teams. They weren't being mean. They just forgot I was there. I'm too good at it.", "...You didn't say 'cheer up'. That's good. I hate it when they say 'cheer up'.", "They picked me first today. Rowan told them that I see everything. I do see everything."],
}


## Who is having a bad day, or "": the same person all day, somebody the witch knows, and never on a day
## that is taken up with something else.
static func sad_today() -> String:
	var day := Town.day()
	if day < 4 or day % EVERY != 2 or Festival.is_day(day):
		return ""
	var known: Array = Town.NPCS.keys().filter(func(id: String) -> bool:
		return int(Town.friendship.get(id, 0)) >= KNOWS and (not Town.NPCS[id].get("caravan", false) or Caravan.here()) and (id != "moira" or StoryState.has_flag("chapter_8")))
	if known.is_empty():
		return ""
	var been := known.filter(func(id: String) -> bool: return not Remarks.heard.has("sad|" + id))
	if Remarks.heard.has("sad|day") and int(Remarks.heard["sad|day"]) == day:   # whoever it was when the witch first came by
		for id: String in known:
			if int(Remarks.heard.get("sad|" + id, 0)) == day:
				return id
	var from: Array = known if been.is_empty() else been
	return from[(day / EVERY) % from.size()]


static func is_sad(id: String) -> bool:
	return sad_today() == id and int(Remarks.heard.get("sad|" + id, 0)) != Town.day()


## Whether they have something to say about the last time.
static func after(id: String) -> String:
	var when := int(Remarks.heard.get("sad|" + id, 0))
	if when == 0 or when >= Town.day() or int(Remarks.heard.get("sad|%s|said" % id, 0)) == when:
		return ""
	Remarks.heard["sad|%s|said" % id] = when
	return BAD[id][3]


## What the witch can do about it: [what she does, what they say], the third a hug.
static func answers(id: String) -> Array:
	var out := [["“What is it?”", BAD[id][1]], ["(Sit with them a while.)", BAD[id][2]]]
	if can_hug(id):
		out.append(["(Hold on to them.)", HUG[id][0]])
	return out


static func comforted(id: String) -> void:
	Remarks.heard["sad|" + id] = Town.day()
	Remarks.heard["sad|day"] = Town.day()
	Town.warm(id, 3)


static func can_hug(id: String) -> bool:
	return int(Town.friendship.get(id, 0)) >= HUGS


## What they say to a hug. The first in a day warms them; there may be as many as she likes.
static func hugged(id: String) -> String:
	var many := int(Remarks.heard.get("hug|" + id, 0))
	Remarks.heard["hug|" + id] = many + 1
	if int(Remarks.heard.get("hug|%s|day" % id, 0)) != Town.day():
		Remarks.heard["hug|%s|day" % id] = Town.day()
		Town.warm(id, 1)
	return HUG[id][many % 2]
