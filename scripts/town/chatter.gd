class_name Chatter
extends RefCounted
## Everyday talk: what each of the townsfolk has to say on an ordinary day, by the hour, the weather,
## the season and how well they know the witch. Nobody says a thing twice until they have said
## everything that fits. Their first few lines are in Town.NPCS.

const FRIEND := 4            # hearts
const DEAR := 8
## Lines in Town.NPCS that stop being so: id -> {which: once this has happened}.
const OVER := {
	"isolde": {2: "chapter_6", 3: "chapter_6", 4: "chapter_6"}, "barnaby": {1: "room_open"}, "sorrel": {1: "chapter_6"}, "fennick": {2: "chapter_2", 4: "cable_fixed"},
	"thessaly": {1: "chapter_5", 3: "chapter_8", 4: "chapter_7"}, "orin": {2: "chapter_8"}, "zahra": {4: "chapter_8"}, "kito": {1: "chapter_5", 3: "chapter_5"},
	"lumi": {1: "chapter_7"}, "garrick": {0: "hollow_met"}, "elowen": {1: "chapter_7"},
}
## id -> {when: lines}. when: "any", "morning", "evening", a kind of weather (rain, mist, petals), a
## season, "friend", "dear", or "home" (Moira is back). New lines go at the end of their list: a save
## remembers them by their number.
const LINES := {
	"pim": {
		"any": ["I've named the sourdough. I'm not telling you what. You'd get attached.", "Barnaby takes six loaves and says four. Marlow takes one and says it's for a customer.", "I drop about one bun in ten. Pippa stands just there. I think she's worked it out.", "Is there flour on my face? No, don't tell me where. It'll only move.", "Vesper asked me for a receipt for a biscuit. I drew him a biscuit."],
		"morning": ["You're in time for the ugly ones. They taste the same. Better, if anything, they've had to try.", "The first batch is always for whoever's up. Today that's you and a pigeon."],
		"evening": ["All sold but the heel. I like the heel. Don't tell anybody, or I'll have to share it."],
		"rain": ["Rain's good for a cafe. Everybody comes in for one bun and stays for the weather.", "Listen to it on the awning. I leave the door open so the dough can hear."],
		"mist": ["I couldn't see the fountain this morning. I said good morning to it anyway, in case."],
		"petals": ["There's petals in the icing. I was going to pick them out, and then somebody asked for the petal one."],
		"lantern": ["I made lantern buns. You can't light them. Tobin asked."],
		"bloom": ["Juniper gave me violets to put in sugar. I've done forty. I've eaten thirteen."],
		"harvest": ["It's all apples. I've got apples in the bath. I'm washing at Barnaby's."],
		"stars": ["Cold hands make good pastry. I've never been so cold. I've never had such good pastry."],
		"friend": ["I save you the corner piece. It's got two crusts. I don't do that for the mayor.", "I had a bad batch, and I thought, I'll tell you about it, and then it was a funny batch."],
		"dear": ["You're in my morning now. Oven, lamp, apron, wonder if you've eaten. In that order."],
		"home": ["Your gran tells me the buns want salt. Nan tells her they don't. I just stand there with the salt."],
	},
	"odile": {
		"any": ["Two sorts of people come in here. Those who know what they want, and those who whisper it. I prefer to be whispered to.", "Pockets. If anybody ever asks you what matters in life, say pockets.", "Marlow has had that waistcoat let out twice. I said the wool had shrunk. One has a duty.", "I don't believe in 'flattering'. Do you like it? Then it's finished.", "Wren has stuck a feather on my dress form. I've left it. She's right, it was looking severe."],
		"morning": ["Morning light tells the truth about a colour. I never cut anything after four."],
		"evening": ["I've been squinting at black thread on black cloth for an hour. Talk to me about something yellow."],
		"rain": ["Wool in the rain smells of sheep and good sense. Do stand by the stove, you're dripping on a sleeve.", "Rain is only a very rude steam press."],
		"petals": ["A petal has landed on the grey silk, just off the shoulder. I've pinned it where it fell. I couldn't have placed it better."],
		"lantern": ["Everybody looks well by lantern light. It's the cheapest trick there is, and I use it shamelessly."],
		"bloom": ["Four people have asked for 'something with flowers'. One of them was Garrick. It's for the inside of a pocket."],
		"harvest": ["Rust, plum and moss. This is the only season that has taste without being told."],
		"stars": ["Layers, darling. And then one more, for the pleasure of taking it off by a fire."],
		"friend": ["I was asked who my best customer is. I said the one who always stops to feel the cloth. I didn't say your name. They knew.", "You may have the button drawer for as long as you like. I keep people out of it, as a rule. They tidy."],
		"dear": ["I cut a pattern in your measurements today, without looking them up. My hands have got them by heart. I thought you ought to know."],
		"home": ["Moira asked me to take in a cuff, and then she stayed for three hours. The cuff is still on the table. I've never minded less about a cuff."],
	},
	"marlow": {
		"any": ["Everybody asks what's cheapest. Ask me what's good. Go on. I've been waiting all day.", "I'm playing draughts with Barnaby. It's been the same game since the spring. I'm losing very slowly.", "Never trust a melon that's in a hurry.", "I had a parrot once. I taught it the prices. It undercut me.", "Vesper does my accounts, and he sighs. I've started putting in little jokes on the third page. He's found two."],
		"morning": ["First sale of the day's lucky, they say. I sold myself a pear.", "You ought to see the boats come in. Well, the boat."],
		"evening": ["This is the hour that kept me here. Look at it. You couldn't get that in a crate."],
		"rain": ["Umbrellas have gone up. I'm not proud of it. They'll go down again when it stops.", "Come in under the awning. It's free. Standing's always free."],
		"mist": ["I sold a turnip to a post just now. It was very polite about it."],
		"petals": ["I tried sweeping the petals off the stall, and sales dropped. I've put them back."],
		"lantern": ["I've sold every candle I had, and now I'm sitting in the dark. I didn't think it through."],
		"bloom": ["Somebody bought a bunch of flowers, went once round the fountain and gave it to somebody else. That's three times this week. I love this job."],
		"harvest": ["Pumpkins! You can't haggle over a pumpkin. It just looks at you."],
		"stars": ["Hot chestnuts. I burn half of them. People come for the smell and stay to console me."],
		"friend": ["I tell you what things cost me, now. I don't know when I started. It's dreadful business and I sleep like a baby.", "I keep a stool behind the stall for my bad leg. I haven't got a bad leg. It's for when you come by."],
		"dear": ["I unpacked that bag, under the counter. There was a map at the bottom, and two odd socks. I'd no idea where I'd thought I was going."],
		"home": ["Your grandmother haggled me down to nothing and then paid double. I've been in the trade for twenty years, and I don't know what happened."],
	},
	"vesper": {
		"any": ["I have a fern in the office. It has outlived three filing systems. I consult it.", "Fennick has applied to put a second door in the laboratory. Under 'reason' he has written 'the first one is on fire'.", "I walked to the south gate and back without a purpose. I'm told that it's called a stroll.", "Tobin was under my desk for the whole of the budget meeting. His were the only sensible questions.", "People suppose that I enjoy rules. I enjoy people not falling into holes. The rules are mostly about holes."],
		"morning": ["I like the square before anybody has asked it for something."],
		"evening": ["I am going home at a reasonable hour. If you see me turn round, you have my leave to say something."],
		"rain": ["The gutters on the lower terrace are holding. I went out to look. I'm not ashamed to say that I applauded.", "Rain. Nine complaints about it. I have replied to each of them that it's under review."],
		"petals": ["There's a petal on my hat, I believe. Please leave it. I have a meeting, and it will do them good."],
		"lantern": ["Ninety-six lanterns, and not one of them crooked. ...I went and tilted one. It's better."],
		"bloom": ["Somebody has left a flower in the suggestion box. There was no suggestion. I have accepted it."],
		"harvest": ["The stores are full. I stood in the doorway and looked at the shelves for some time. It is a very fine sight, an ordinary full shelf."],
		"stars": ["I've issued every household with a second blanket. Barnaby has asked for a third. He says that it's for a chair."],
		"friend": ["I took your advice, and left something undone overnight. In the morning it was still undone, and the town was still here. Remarkable.", "I have a drawer for things that made me laugh. It was quite empty for years. You are most of it."],
		"dear": ["I used to dread somebody knocking at the end of the day. Now I leave the lamp in the window, so that you'll know I'm in."],
		"home": ["I've returned the guild's spare key to Moira. She said, 'You did it better than I should have.' I had to go and water the fern."],
	},
	"wren": {
		"any": ["If a hat's wrong, you know in your ears! They go all serious!", "I made a hat out of a hat! You can't tell! That's how you know it worked!", "Rowan's got a helmet and he NEVER wears it! I offered to put a bow on it! He said he'd think about it! He's still thinking!", "I tried on forty hats yesterday, and then I couldn't remember which head was mine!", "There's a mouse in my box of felt! She's got the green end! I've left her the green end!"],
		"morning": ["I dreamed a hat! I drew it straight away, in the dark! It's a drawing of a pillow!"],
		"evening": ["My fingers have got a hundred tiny holes in them. It was a really good day!"],
		"rain": ["Rain makes felt go wobbly! I sold a top hat this morning and it came back a bowl!", "I LIKE it! Everybody's in my shop and nobody's buying anything and we're all just trying things on!"],
		"petals": ["Stand still! There's one on you! And one there! You're being trimmed! By the WIND!"],
		"lantern": ["Lantern hats! With a little one on top! They're not lit! I've been told about that!"],
		"bloom": ["Everybody wants flowers on! I said to Garrick, 'one daisy?', and he said, 'inside'. So it's INSIDE! Only we know!"],
		"harvest": ["I've got a hat with a whole pear on it. It'll be no good by Friday. It's a hat about TIME."],
		"stars": ["Ear flaps! Nobody ever thanks an ear flap! Thank you, ear flaps!"],
		"friend": ["You're the only person who's worn the one with the bell on all the way home. I heard you! I heard you the whole way!", "Sometimes I get to the end of a day and nobody's said that I'm too loud. It's mostly days with you in them."],
		"dear": ["I sat with Odile and neither of us said anything for an hour. ME! It was lovely! I've been bursting to tell you!"],
		"home": ["Your gran's got the best head I've ever seen on anybody! I told her! She said, 'It's only full of soup'!"],
	},
	"amabel": {
		"any": ["I counted the steps up to the citadel, and then I counted them down again, and there's one more going up. I'm not going to fix it. I like it.", "I asked Garrick how he knows when iron's ready. He said, 'It stops arguing.' It's the best lecture I've ever been to.", "Everybody waves here. I've worked out a way of waving without putting my pencil down."],
		"morning": ["I think best before the kettle. It's all angles, before the kettle. After it, it's mostly people."],
		"evening": ["This is when the brass goes pink. It's only for four minutes. I've stopped planning anything for those four minutes."],
		"rain": ["I'm testing whether it's watertight. The hat, I mean. It isn't. That's a result!"],
		"mist": ["I've put little bells on the prototypes, so that I can find them. One of them has moved. I hadn't given it legs."],
		"petals": ["They fall at exactly the speed that I'd choose. I've been trying to get a cog to do that for six years."],
		"lantern": ["Paper, and wire, and a candle. No moving parts whatever. I've been humbled by a lantern."],
		"bloom": ["I pressed one, and drew round it, and that's the new gear. I've put its name on the plans. It's called Gerald. It's one of Pim's."],
		"harvest": ["Somebody left a marrow on my drawing table. With a bow on it. I've no idea what it's for. I'm so happy."],
		"stars": ["My fingers are too cold for the small screws, so I'm having a day of only big ideas."],
		"friend": ["I used to draw with my arm round the page, so that nobody'd see. I noticed yesterday that I don't do it when it's you.", "I've made two of these. I always used to make one. It turns out that the second is much more fun."],
		"dear": ["I had a letter from the university. They've a chair for me, they say. I wrote back that I've got a stool, thank you, and that it's next to a friend."],
		"home": ["Your grandmother asked me to show her how it works, and then she showed me how it works. She'd never seen one before in her life."],
	},
	"juniper": {
		"any": ["That one's a weed. So is that one. They've been here longer than I have, so I've stopped mentioning it.", "I found a snail with a chipped shell. He's in a pot by my window. He's seen the whole street now, I think.", "Things grow at the speed they grow. I say that a good deal. It's mostly to myself.", "The beans have found the string. I never see it happen. I only ever see that it has.", "Vesper asked how much the garden makes in a year. I said, 'About this much', and held out a tomato."],
		"morning": ["Listen. That's the ground drinking. It's the only time of day you can hear it."],
		"evening": ["They're closing up. I go round and say good night. It takes about as long as it takes."],
		"rain": ["Oh, I'm not wet. This is only watering, and I happened to be standing in it.", "They've been asking for this since Tuesday. I told them that it wasn't up to me."],
		"mist": ["Look at the spider webs. All that work, every night, and it's only on mornings like this that anybody sees."],
		"petals": ["People say that it's sad when the petals come down. The tree isn't sad. It's making room."],
		"lantern": ["The moths are so pleased with everybody. I've left one corner dark for the ones who aren't."],
		"bloom": ["I've run out of names for pink. I've started using people. That one's an Odile."],
		"harvest": ["Take a marrow. Please. Take two. I've left some on doorsteps, and people have started leaving them back."],
		"stars": ["Nothing's dead, you know. It's all just under there with its eyes shut."],
		"friend": ["I used to have the garden to myself, and I thought that I liked it best that way. It turns out I'd only never tried it with you in it.", "The left bed's stopped sulking. I told it that you'd be by."],
		"dear": ["I've planted a row that comes up in three years' time. I never used to do that. I thought, well, she'll be here. We'll look at it together."],
		"home": ["Your grandmother sat in the garden all afternoon and didn't say anything. The roses have grown an inch."],
	},
	"isolde": {
		"any": ["I've been asked to open a cupboard. Officially. There's to be a ribbon. One doesn't stop being mayor for a cupboard.", "Do you know what a town is, dear? It's a great many people agreeing to use the same bridge.", "My stick is purely for pointing. Don't tell the stairs.", "Oma Bramble and I were at school together. She was sent out for talking. I was sent out for telling on her."],
		"morning": ["I take my tea on the overlook and count the chimneys as they start. When the bakery goes, I know it's safe to be cheerful."],
		"evening": ["Somebody down there is practising the fiddle. They've been practising since I was sixty. I believe they're getting nearer."],
		"rain": ["I had a dozen umbrellas once. I have lent them all, and I see them going about the square on other people. It's rather nice.", "Rain never cancelled anything worth having, dear. Except my hair."],
		"mist": ["On a morning like this I can't see the town at all. I have to take it on trust. It's good practice, for a mayor."],
		"petals": ["When I was a girl, you made a wish for each one you caught. I'd have caught more if I hadn't been keeping count."],
		"lantern": ["The first one I ever hung, I burned my thumb, and was very proud of it. Look, there. You can't see it now. I can."],
		"bloom": ["I've had flowers sent to my office. There's no card. The handwriting on the ribbon is Barnaby's, bless him."],
		"harvest": ["I judge the marrows every year. It has ended two friendships and begun a marriage."],
		"stars": ["The cold does make one feel all one's birthdays. And then somebody brings soup, and it's only the first thirty."],
		"friend": ["I had a tiresome letter this morning, and I thought, I'll keep it for her. She'll do the voices.", "People are always telling me that I look tired. You tell me what you had for breakfast. I can't say how much I prefer it."],
		"dear": ["If I had had a daughter... no. That's an old woman's sentence. I'll begin again. I'm very glad that it was you who came up that road."],
		"home": ["Moira and I walked round the lake. It used to take us an hour. It took us all day, and we didn't walk any slower."],
	},
	"barnaby": {
		"any": ["Fellow in room four's been here a week and hasn't said a word. He's had second helpings every night. That's a word.", "I'm winning at draughts. Marlow doesn't know yet. I'm waiting for a good moment to tell him.", "Two sorts of soup today. Yesterday's, and yesterday's with a carrot in."],
		"morning": ["Kettle's been on since five. It's never once been the wrong decision."],
		"evening": ["This is when they come in. You can tell how the day went by how they do the door."],
		"rain": ["I put a towel by the door when it's like this. Folk stand there and drip and tell you their whole life.", "Hear that on the roof? Best sound there is, from underneath."],
		"mist": ["I've put the big lamp out. Can't see your hand out there. Somebody might be wondering where the door is."],
		"petals": ["Swept the step twice. It's pink again. I'm beginning to think that I'm not meant to win this one."],
		"lantern": ["I hang one extra. For whoever's coming that I don't know about yet."],
		"bloom": ["Had a pair in last night who'd only just met at the fountain. I gave them the wobbly table. You've both got to hold it still, or the soup goes."],
		"harvest": ["I've done a new thing with apples. It's either very good, or I was very hungry. Come and give me a second opinion."],
		"stars": ["Nobody goes home in this. They say 'I'd better be off' and then they look at the fire. I've seen it take three hours."],
		"friend": ["I set your place without thinking last night. You weren't even in. I left it. It looked right.", "You've stopped knocking. I've been hoping you'd stop knocking."],
		"dear": ["My wife would have liked you. She'd have had you peeling potatoes in five minutes. She only did that with family."],
		"home": ["Moira's down for breakfast every day at seven. I've got two eggs on at ten to. All that time, and I never forgot how she has them."],
	},
	"sorrel": {
		"any": ["Vesper came in with a headache. I took his pen away. Cured.", "People ask me for something for their nerves. I say, 'What are your nerves asking for?' It's usually lunch.", "I've labelled everything twice. Once for what it is, and once for what Fennick will think it is."],
		"morning": ["I taste everything I sell. That's why I make this face in the morning. It isn't about you."],
		"evening": ["Feet up, lamp low, no letters. That goes for you as well. I'm going to do it myself, as soon as I've finished these letters."],
		"rain": ["Wet feet never gave anybody a cold. But if it gets you to sit down and take your boots off, then it's deadly. Sit down.", "Quiet day. Nobody's ill when it rains. They're all indoors being looked after."],
		"mist": ["Breathe that in. Slowly. It's the only thing I recommend that I can't put in a bottle."],
		"petals": ["Six sneezes since breakfast. Mine. I'm a professional, and I'm a disgrace."],
		"lantern": ["Burnt thumbs, all week. I have a queue of thumbs. They're all very happy about it."],
		"bloom": ["Lavender for sleep, mint for the stomach, roses for no reason. I sell more of the roses."],
		"harvest": ["I'm drying what I'll want in the cold. It smells of every summer I've had. I come in here just to stand."],
		"stars": ["Ginger. I'm not going to discuss it. Everybody's getting ginger."],
		"friend": ["I tell people to have one person they needn't be sensible with. I'd been saying it for years before I thought to do it.", "I've put a second cup by the scales. It isn't for measuring."],
		"dear": ["I don't worry about most people. I treat them, and I send them home. You I worry about. It's very unscientific, and I wouldn't be without it."],
		"home": ["Moira won't take the ointment. I've told her that it's jam. She's put it on her toast. We're all learning."],
	},
	"fennick": {
		"any": ["I've invented a thing that finds your glasses! You need your glasses to read the dial! I'm THIS close!", "Vesper says that I may have one explosion a week! I've been saving them up!", "The toaster and the clock have stopped speaking. I think it's about me."],
		"morning": ["I slept on the drawing board! I've got a whole gearbox on my face! Is it any good? Read it out!"],
		"evening": ["I said I'd stop when it got dark. It got dark ages ago. I didn't say WHICH dark."],
		"rain": ["Forty-one drips! And I've got a bucket under every one, and every bucket plays a different note! I'm never fixing that roof!", "I built an umbrella with a motor. It's over there. No, higher. Higher. That's it, the dot."],
		"petals": ["The petals got into the big engine! It runs BETTER! It smells wonderful! I don't understand ANYTHING!"],
		"lantern": ["Mine's the one that goes up and down! It isn't meant to! Everybody's being so nice about it!"],
		"bloom": ["I made a machine that gives you a flower! It only throws it a bit hard!"],
		"harvest": ["I built an apple picker! It picks! It doesn't put them down! It's still holding the apple! It won't give it to anybody!"],
		"stars": ["There's ice in the pipes, and they SING! I've stood out there for an hour! I can't feel my feet! It's so good!"],
		"friend": ["When something goes wrong I go 'ha!', and I look round to see if you saw. You're not even there, mostly. I still look.", "I've got a list of people who can touch the red lever. It's you. It's a very short list, and you're all of it."],
		"dear": ["I finished something! Properly! It just sits there and works! I didn't know what to do, so I came to find you, and I ran!"],
		"home": ["Moira comes in and sits on the good stool and listens to things. She put her hand on the kettle and said, 'There.' And it's never rattled since!"],
	},
	"thessaly": {
		"any": ["Somebody has returned a cookery book with a slice of ham in it, by way of a bookmark. Page forty. I've made a note of the page.", "Pippa has asked for a book with 'more falling off things'. I found her four. She's quite right, it improves them.", "I don't mind people folding the corners. I mind them being sorry about it."],
		"morning": ["I open the shutters one at a time. Books don't care to be startled."],
		"evening": ["One more chapter, I said. That was three chapters ago. I'm not to be trusted with a lamp."],
		"rain": ["This is reading weather. I believe that rain was invented by somebody with a very long novel.", "Do dry your hands. Then come in, and stay for as long as it lasts. I shall hope for a storm."],
		"petals": ["I left the window open, and there's a petal in the atlas. It has settled on a sea with nothing in it. I've shut the book on it, gently."],
		"lantern": ["I read by the paper lantern last night. All the villains looked quite kind."],
		"bloom": ["Nine people have asked for love poems, and all of them say that it's for a friend. The friend must be exhausted."],
		"harvest": ["I'm rereading the ones I loved when I was twelve. I had been worried about them. They've kept very well."],
		"stars": ["There's nobody on the street, a fire in the grate, and a book I've been saving. If I seem unfriendly, it's happiness."],
		"friend": ["There's a book I don't lend out, because I can't bear to be told that somebody didn't care for it. It's on the end of the shelf. You may take it.", "I read you something in my head this morning. It was a funny bit. I must remember to do it aloud."],
		"dear": ["I've always been better with people once they were written down. You're the first that I've wanted to know in the present tense."],
		"home": ["Moira reads in the window seat and laughs out loud. I have a sign about that. I've turned it to the wall."],
	},
	"orin": {
		"any": ["Somebody asked me what the stars are for. I've been thinking about it since Wednesday. I hope that they weren't waiting.", "I tried a bun at midday. I'm told that it's what the bun was designed for.", "I've lost my hat on the roof again. It isn't lost, precisely. I know its position to within a yard."],
		"morning": ["Ah. The bright one. I don't study that. It's much too close, and it never lets you finish."],
		"evening": ["The first one's always over the citadel. I say good evening to it. One wouldn't want to seem distant."],
		"rain": ["The dome leaks on precisely one spot. It's my chair. I've moved the chair. So has the leak.", "It's still all there, on the other side. I find that very restful, about rain."],
		"petals": ["I saw a small pink object cross the face of the moon last night. I was extremely excited for about four seconds."],
		"lantern": ["The lanterns drown out the faint stars. I ought to mind. But it's as though the town were trying to answer."],
		"bloom": ["Pollen on the lens. I've had a yellow nebula for three nights running. I'd become quite fond of it."],
		"harvest": ["The harvest moon isn't any larger. It only looks so because it's next to things that you know. I think that's true of most things."],
		"stars": ["The best sky of the whole year, and I've brought a blanket, a flask, and the wrong gloves. Everything is perfect."],
		"friend": ["I've begun to leave the roof door on the latch. In principle, anybody might come up. In practice, I listen for you.", "I found a small cluster last night that nobody has written down. I didn't write it down either. I wanted to tell somebody first."],
		"dear": ["I used to think that being looked for was something that only happened to stars. And then you came up all those stairs, with soup."],
		"home": ["Your grandmother came up to use the telescope. She held it quite steady. She's looked after something for eleven years. It shows in the hands."],
	},
	"nettie": {
		"any": ["I've got a clock that only goes backwards! It's right twice a day, same as the others! And it's more surprised!", "Somebody came in for a nail and went out with a birdcage! He was singing! The man, not the cage!", "The children hid in the wardrobe, and I sold the wardrobe. They had a lovely afternoon at Barnaby's."],
		"morning": ["I turn everything on the shelf round one notch in the morning! So that they've all got a new view!"],
		"evening": ["I count the children before I lock up. One, two. I count them again. It isn't in case. I just like the number."],
		"rain": ["In you come! Pick a puddle! They're all free! That one's been there since the spring!", "I've put out all the teapots for the drips! There's tea in some of them! I've lost track of which!"],
		"mist": ["I couldn't see the sign, so people came in thinking I was the bakery! I sold them a bread bin!"],
		"petals": ["Petals! I've started a jar! You never know when somebody'll need a bit of a nice day!"],
		"lantern": ["I've put a lantern in every odd thing I've got! There's one in a boot! It's the best-looking boot in town!"],
		"bloom": ["I had a vase that nobody wanted, for six years! And then somebody put ONE tulip in it! It was only waiting to be asked!"],
		"harvest": ["Marlow's paying me in pumpkins! I've put hats on them! They look like a committee!"],
		"stars": ["I found a sledge! It's got somebody's name scratched on it from sixty years ago! It says 'I. Quillfeather, KEEP OFF'!"],
		"friend": ["I found a button this morning, and I thought, that's hers. It isn't, is it? Take it anyway. It ought to be.", "You always ask where a thing's been! Everybody else asks what it's worth!"],
		"dear": ["The children say good night to a list of people, pet. You're on it. Between the dog that they haven't got and the moon."],
		"home": ["Moira came in and bought a spoon! I GAVE her a spoon! I said, 'You've left a warm one of these on every shelf I own', and she said she'd been hoping somebody would find them!"],
	},
	"zahra": {
		"any": ["A good trade is when both of you walk away feeling a little guilty.", "Kito says that we're lost. We're never lost. Sometimes we're early for a place we didn't know about.", "Never pack for the weather. Pack for the person you'd like to be when you arrive."],
		"morning": ["The coffee is worse than yesterday. I'm proud of it. That takes work."],
		"evening": ["When the fire's lit, we're home. When it's out, we're travelling. It's a very simple house to keep."],
		"rain": ["The snails are happy, so nobody else is allowed to complain.", "Rain on canvas. I was born to that sound. I still can't sleep properly under tiles."],
		"petals": ["In the east they say a petal on your sleeve means news. In the west they say it means a tree."],
		"lantern": ["Your town hangs up lanterns for one season. We've had ours lit for thirteen years. I like to think that you caught it from us."],
		"bloom": ["We carried a cherry branch over two mountains, for a woman who missed them. It had one flower left. She said it was plenty."],
		"harvest": ["This is when people trade like kings. Full shelves make generous hands. Remember that when you're choosing whom to envy."],
		"stars": ["The cold roads are the loud ones. We all sing. It's either that, or listen to our teeth."],
		"friend": ["I tell my people that we stop here for the potions. They let me say it.", "There's a cup on the third hook that nobody else uses. I haven't told them why. They haven't asked."],
		"dear": ["I've been asked where I'm from in forty towns, and I always point behind me. Last week I pointed at your chimney. I didn't mean to."],
		"home": ["So she sits by my fire again, your grandmother, and drinks the bad coffee, and says that it's worse. After all this time! Worse! I could have kissed her."],
	},
	"kito": {
		"any": ["I put one mistake in every map on purpose. It keeps you looking at the ground instead of the paper.", "I asked the snail for its opinion on the short cut. We're still waiting. That's the opinion.", "Rivers are the worst. You draw one, you turn round, and it's had an idea."],
		"morning": ["Best light for coastlines. Nobody's told the sea what it's meant to look like yet."],
		"evening": ["I've got ink on my nose, haven't I? I can always tell by how kindly people look at me."],
		"rain": ["Three days' work, and it's run. It's a much better swamp now, though.", "I'm drawing puddles. They're only very quick lakes."],
		"petals": ["There's a petal stuck to the wet ink, right on the pass. I've labelled it. 'Petal.'"],
		"lantern": ["From the hill you can draw the whole town with nothing but dots. I did it last night. I didn't need any lines."],
		"bloom": ["I had to add a colour for this valley. I've only got a thimble of it. I'm using it all here."],
		"harvest": ["All the paths have gone under the leaves. So nobody's got one! You just have to pick a way and be brave!"],
		"stars": ["Snow's a clean page. I always feel a bit rude, walking on it."],
		"friend": ["I drew the road from the camp to your door from memory. I got the gatepost wrong, and I went back out in the dark to look at it.", "Zahra says I talk about this island too much. I said, 'Which island?' and she threw a boot."],
		"dear": ["People ask me which is the best place I've ever been. I used to have to think about it."],
		"home": ["Your gran showed me how she used to mark a path, with a twist of grass. It's better than mine. You don't even need to be able to read."],
	},
	"lumi": {
		"any": ["Biscuit's got a favourite song! It's any song! Also Biscuit only likes the bits in between!", "I wrote a song about a door! It was going to be about love, but there was this really good door!", "Fennick's roof leaks in forty-one different notes! I went and played along! We did an ENCORE!"],
		"morning": ["I can't sing before breakfast! I can only do THIS! ...That was it! That was the noise!"],
		"evening": ["The first lamp is an A! It is! Listen to it!"],
		"rain": ["Everything's joining in! The tent's doing the drum, and the snails are... being snails, very well!", "I lost a whole tune in that puddle. It'll come up again. They do."],
		"petals": ["You can't write that down! I tried! It's just the word 'oh', forty times!"],
		"lantern": ["If you walk down the lane at just the right speed the lanterns go in four-four! If you run, it's a JIG!"],
		"bloom": ["Everybody's humming! They don't know it! I walked behind Vesper for ten whole minutes! He's in three parts!"],
		"harvest": ["I played for the apples! The people were picking, but I was playing for the apples!"],
		"stars": ["It's so quiet that I can hear my own buttons! I'm going to put it in something!"],
		"friend": ["I always play a bit better when you're there. I play a bit louder as well. Sorry about the louder.", "I had a sad one stuck in my head all day. Then you walked past, and it changed key!"],
		"dear": ["My sister wrote back! She wants to know who the low hum is! I said, 'That's my friend!' I wrote it really big!"],
		"home": ["Your gran knows the tune the old way round! With the wrong bit in! It's the RIGHT bit! We'd ALL had it wrong!"],
	},
	"moira": {
		"any": ["I keep putting my hand out for a lamp that isn't there. I had it on the left, on the island. It'll wear off.", "Everybody has got older except Oma Bramble, who has merely got more so.", "I found my own handwriting on a jar at Sorrel's. It said 'probably fine'. I'd like that on a cushion."],
		"morning": ["I still wake at four to turn the egg. Then I lie there, and I listen to a whole town not needing me to. It's glorious."],
		"evening": ["Go home, love. Whatever it is will still be broken in the morning. I learned that at sixty. I'd like you to have it early."],
		"rain": ["I'd forgotten that rain could land on something. Up there it only ever went past.", "Your grandfather proposed in rain like this. He'd got the words in his hat, and the ink ran. He read it out anyway. I believe I agreed to a fish."],
		"petals": ["You used to sit in these and post them through the letter box. We had a hall full of them till the autumn."],
		"lantern": ["I could see these, you know. From up there. On the right sort of night the whole town was one small gold smudge. I used to say good night to it."],
		"bloom": ["I planted that tree by the steps when it was a stick. People laughed. I'm not a vindictive woman, but do look at it."],
		"harvest": ["Apples, onions, one good cheese, and somebody to complain to. I don't know what else people want."],
		"stars": ["It's never felt cold down here, after up there. I'm walking about in my cardigan, and they all look at me as if I were a hero."],
		"friend": ["You don't have to be good at it all the time, you know. I was dreadful, some weeks. I just did it with the door shut.", "I like to hear you coming up the path. You've got my feet and your mother's hurry."],
		"dear": ["I missed all of your growing up. I shan't pretend that I didn't. But I got the best bit. I got to meet you."],
	},
	"bramble": {
		"any": ["I don't gossip. I say things in a loud voice, and people happen to be standing there.", "That Fennick wanted to put a motor on my rolling pin. I put the rolling pin on Fennick. Gently.", "You want to know if a man's any good, watch him carry a tray."],
		"morning": ["You're up. Good. Half the world's trouble is made by people who've had no breakfast."],
		"evening": ["My feet have gone home already. The rest of me's only being polite."],
		"rain": ["Wet dough, wet washing, wet cat. I've known worse. Come here, your collar's down.", "It's only water. We're only bread. Get in here."],
		"petals": ["Lovely. Very pretty. Who's sweeping that? Not me. I'm retired."],
		"lantern": ["Isolde burned her thumb on her first one, and she's told that story for sixty years. I was the one holding the ladder."],
		"bloom": ["I had a hat with cherries on it, the year I met my husband. He said, 'Are those real?' I said, 'Try one.' Forty-four years."],
		"harvest": ["Plum cake. No, I don't give out how it's done. You put plums in it. That's all you're getting."],
		"stars": ["You stand by that oven till I tell you to move. I've seen better colour on flour."],
		"friend": ["You sit up straighter than you did. Good. That's what a proper dinner does.", "I say 'that one' about most people. I say your name. You might not have noticed."],
		"dear": ["I've got a good shawl put by for you. Not yet. I'm still using it. You'll get it when I'm finished, and not a day before, so don't look like that."],
		"home": ["She walked in here and put an apron on, Moira did, and picked up where she'd left off. Even the same argument."],
	},
	"garrick": {
		"any": ["Found a fossil. Little shell. This was all sea, once. Puts a Monday in its place.", "Vesper sent a form. I sent it back with a stone on it. He seemed to know what I meant.", "That's not rust. That's just iron getting on with its life."],
		"morning": ["Morning. Kettle's there. So's the view."],
		"evening": ["Tools down. You've got to know when. Hardest bit of the job, that."],
		"rain": ["Rain. ...Aye.", "Sounds different on rock. Listen. It's in no rush to get anywhere, is it?"],
		"mist": ["Sat here once in mist like this, and a goat walked out of it. We looked at each other. Good morning, that was."],
		"petals": ["They come up this far, sometimes. Pink ones. All that way. I don't sweep them off."],
		"lantern": ["Hung one up. Nobody'd see it from the road. Still. It's up."],
		"bloom": ["There's a flower comes up through the slag heap. Same spot every year. I walk round."],
		"harvest": ["Oma Bramble sent a pie up. By courier. For me. Had to sit down."],
		"stars": ["Good fire, thick wall, snow against the door. You could stop a while. If you wanted."],
		"friend": ["Made a second cup. Tin. It's not much. It's got a handle that fits you, though. I guessed.", "Don't get many up here. Used to be glad of it. ...I look down the road, now. Just now and then."],
		"dear": ["Folk think quiet's the same as having nothing to say. You never thought that. That's a rare thing. Rarer than what's down there."],
		"home": ["Moira came up. Put her hand on the rock a good long time. Said, 'You heard it too.' I said, 'Aye.' That was all that wanted saying."],
	},
	"rowan": {
		"any": ["A fox came through at four this morning. No cargo. I let it pass.", "Pippa has challenged me to a race. I've asked for it in writing. She has drawn it.", "I oil the hinges on Mondays. They don't need it. It's more by way of a chat."],
		"morning": ["Early start? Bootlaces, water, and something to eat. That's not regulations. That's only me."],
		"evening": ["I do the round at dusk. Forty-one doors. It isn't to see if they're locked. It's to see if the lamps are lit."],
		"rain": ["Slippery on the south steps. I've put sand down. I've also put a sign up about the sand.", "I don't mind it. If I'm out in it, then I know exactly who else is."],
		"mist": ["I can't see the bend in the road. I've lit the second lantern, and I'm whistling, so that people have something to walk towards."],
		"petals": ["I'm meant to keep the gateway clear. I've decided that petals count as visitors."],
		"lantern": ["One of the lanterns went out on the east lane. I'd relit it before anybody noticed. I'm telling you because I was rather pleased."],
		"bloom": ["Somebody has put a flower in the lock. I'm going to have to leave the gate open. It was open anyway. But now it's official."],
		"harvest": ["Carts all day. I've been given two cabbages and a kitten. I gave back the kitten. I've been wondering about it ever since."],
		"stars": ["I can hear people coming from half a mile off in this. Crunch, crunch. Yours are quick, with a skip every so often."],
		"friend": ["I used to stand facing the road. I've moved the post round a bit. You can see the road and the town from here. It's better.", "If I look stern, that's just how my face stands. I was actually having a nice time."],
		"dear": ["I've written 'all well' in the log every night for years. It's only lately that I've stopped to check whether it was. It is."],
		"home": ["Moira goes out through the gate of an evening, just as far as the first tree, and comes back in. She says good night to me on the way. I think that she does it for me."],
	},
	"elowen": {
		"any": ["I swept the steps this morning, and the wind swept them back. We're very evenly matched.", "A bird has taken up the hood of my second-best robe. I've three left. She's only got the one egg.", "I talk to the kettle. It's a very good listener, up until the end."],
		"morning": ["The sun gets here before it gets to you. I always feel that I ought to send it on with a note."],
		"evening": ["That's the light going off the ridge. If you say nothing at all, it takes a little longer."],
		"rain": ["It's raining, down in the valley. Up here we get to see the top of it. It looks like wool.", "I've put the bowls out. In an hour I'll have tea made out of cloud."],
		"mist": ["We're an island this morning. You must have walked up out of the sea."],
		"petals": ["One petal came in under the door. It's a very long way for something with no legs. I've given it a saucer."],
		"lantern": ["When you light them all, down there, I put one candle on the wall. I don't know if you can see it. I like to join in."],
		"bloom": ["Spring gets up here last, and tired, like a guest who's been to all the other houses first. I keep some supper by."],
		"harvest": ["Barnaby sends up a sack of apples, and every year there's a joke in the bottom, written on a leaf. This year's was very poor. I've kept it."],
		"stars": ["It's so cold that the bell has a different voice. I rang it twice. Only to hear."],
		"friend": ["I've stopped saying 'visitor' when I see you on the path. I say, 'Oh, there she is.' Out loud. The kettle's quite used to it.", "You left a glove here. I haven't sent it down. If I'm honest, I thought that you might come back for it."],
		"dear": ["All my life I've been good at staying. You're good at coming back. I hadn't known that it took two."],
		"home": ["Moira told me the names of the other islands. She'd had nobody to tell. I'd had nobody to ask. We got through four pots."],
	},
	"pippa": {
		"any": ["I can hop from the fountain to the cafe! It's a hundred and nine! Tobin counted! He's got a FACE when he counts!", "If I was a witch I'd turn into a horse, and then I'd win, and then I'd turn back and be MODEST about it!", "Rowan said that I could guard the gate! For a WHOLE MINUTE! Nobody got past! Nobody came!"],
		"morning": ["I've been up for HOURS! I've had two breakfasts! One was Tobin's! He knows!"],
		"evening": ["I'm not tired. I'm NOT. I'm just lying down to look at the sky. With my eyes shut."],
		"rain": ["PUDDLES! That one's the deepest! I've been in all of them! I'm doing it again in case it's changed!", "Aunt Nettie says I've got to come in when it's wet. I said, 'but I'm ALREADY wet'. That's LOGIC!"],
		"petals": ["I caught NINETEEN! Tobin caught one! He's been holding it for an hour! He's named it!"],
		"lantern": ["I'm allowed to stay up! Until the big one goes out! And I know where they keep the CANDLES!"],
		"bloom": ["I made you a crown! It fell apart! So now it's a LEAD! For an invisible dog! He's called Gerald!"],
		"harvest": ["I'm in the leaf pile! You can't see me! I'm winning at Tobin's own GAME!"],
		"stars": ["I slid ALL the way from the citadel! On a TRAY! It was Oma Bramble's tray! You didn't see me!"],
		"friend": ["When I'm grown up I'm going to live in your house. I'll have the bit under the stairs. I've already put a biscuit there.", "I let you win that time. I DID. I only do that with people I like, and it's only you."],
		"dear": ["I drew all of us! That's Aunt Nettie, and that's Tobin, and that's me. I'm the big one. And you're there. No, THERE, holding my hand, look!"],
		"home": ["Your gran can whistle with TWO fingers! She's teaching me! Everybody's asked her to stop! She WON'T!"],
	},
	"tobin": {
		"any": ["Ants go the long way round my shoe. I've tried to tell them that I'd move.", "I'm making a list of good hiding places for other people. Each one's got a cushion score.", "Vesper lets me sit under his desk. He passes me down the boring ones to draw on."],
		"morning": ["If you get up before Pippa, it's a different town. It whispers."],
		"evening": ["Thessaly's window is always lit last. She turns a page every minute and a half. I like to know that she's still going."],
		"rain": ["Snails. Seven. That one's got a stripe. I've put a leaf up for them.", "I know a dry place. There's room for one more, if they're not very loud."],
		"petals": ["I caught one. It took ages. You have to stop wanting to."],
		"lantern": ["There's one behind the bakery that nobody's looked at. So I went and looked at it."],
		"bloom": ["The bee goes to the blue ones first. Then the white. Then he has a sit down. I've got it written down."],
		"harvest": ["Pippa was in the leaves for half an hour. I could see her boot. I kept looking for her. She was so happy."],
		"stars": ["If you stand really still, the snow lands on you, and then it thinks that you're a place."],
		"friend": ["You can know one of my spots. It's behind the third barrel. You don't have to use it. It's just so that you know it.", "I don't mind when you find me. I leave a foot out, sometimes."],
		"dear": ["I told you something the other day, and you didn't tell anybody. I checked. I waited a whole week. So now you're the person I tell."],
		"home": ["Your gran's good at being quiet. We sat on the wall. She said, 'Eleven years.' I said, 'That's a really good hiding place.' She laughed so much."],
	},
}

static var heard: Dictionary = {}   # id -> {"when:number": which of all their words that was}


## Whether it is the time for it.
static func _fits(when: String, id: String) -> bool:
	match when:
		"any":
			return true
		"morning":
			return Town.hour() >= 4.0 and Town.hour() < 11.0
		"evening":
			return Town.hour() >= 18.0
		"rain", "mist", "petals":
			return Weather.amount(when) > 0.5
		"friend":
			return int(Town.friendship.get(id, 0)) >= FRIEND
		"dear":
			return int(Town.friendship.get(id, 0)) >= DEAR
		"home":
			return StoryState.has_flag("chapter_8")
	return Season.now() == when


## Everything they could say right now: key -> words.
static func now(id: String) -> Dictionary:
	var out := {}
	var first: Array = Town.NPCS[id].lines
	var over: Dictionary = OVER.get(id, {})
	for i in first.size():
		if not (over.has(i) and StoryState.has_flag(over[i])):
			out["first:%d" % i] = first[i]
	for when: String in LINES[id]:
		if _fits(when, id):
			for i in LINES[id][when].size():
				out["%s:%d" % [when, i]] = LINES[id][when][i]
	return out


## The next thing they say. What belongs to this very moment and what could be said any day take turns;
## once all of it has been heard, whatever was said longest ago comes round again.
static func next(id: String) -> String:
	var said: Dictionary = heard.get_or_add(id, {})
	var could := now(id)
	var special := said.size() % 2 == 0
	var best := ""
	var least := INF
	for key: String in could:
		var plain := key.begins_with("first:") or key.begins_with("any:")
		var score := float(said[key]) if said.has(key) else (-2.0 if plain != special else -1.0)
		if score < least:
			least = score
			best = key
	said[best] = 1 if said.is_empty() else int(said.values().max()) + 1
	return could[best]
