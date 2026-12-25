class_name StoryLines
extends RefCounted
## The townsfolk's own stories: what the witch can answer when somebody has told her something that
## matters, and the times they ask her to come and meet them. Whatever she says is right; it is only
## remembered. An answer is [what she says, what they say to it, what they come back to days later].

## After the five-heart talk of everybody who has no meetings below, and of Garrick.
const ANSWERS := {
	"juniper": [
		["Then we'll listen together.", "Every morning? You'd have to be quiet for ages. ...You would, wouldn't you? All right. I'll bring a second mat.", "I still put the second mat out. Even on the days you're busy. The soil likes the company, and so do I."],
		["You made it pretty enough. It stayed.", "Oh. ...I hadn't looked at it from that end. I'm going to need a minute. Talk to the glowcaps.", "I told the left bed what you said. That it stayed because of us. It's put out four new leaves, the big show-off."]],
	"amabel": [
		["May I see the bird?", "You'd... yes. Not today. I'd want to dust it. But yes. I'd want you to be the one who's in the room.", "I've dusted it. I've dusted it every day since you asked. It's never been so clean. I'm nearly there."],
		["I'd have given you the medal for the bird.", "...Say that again? No, don't, I'll drop something. I heard. I heard you.", "I've scratched out what's on the back of that medal. I've put 'for the bird'. It's crooked. I don't mind."]],
	"barnaby": [
		["Leave it squeaking.", "Aye. That's what I thought. Thirty guests have told me how to mend it. You're the first who's told me not to.", "Somebody offered to see to that stair again. I said, I've a friend who understands about it. It was nice, saying that."],
		["What was she like?", "...Loud. Laughed like a dropped tray. Do you know, nobody asks? They say they're sorry, and they look at their soup.", "I've been telling people about her, since you asked. There was a whole table laughing last night, and it was her they were laughing at. She'd have loved it."]],
	"sorrel": [
		["It was never your hands.", "Say it again. ...No, that's sufficient. I'll take it twice a day, with food.", "I counted the leaves this morning and stopped at six. I heard you say it. 'It was never your hands.' Effective remedy. No side effects."],
		["Forty times? You didn't give up on them.", "I had it down as failing forty times. You're proposing to file it under something else. Hm. I'll consider it.", "I have moved those forty notes. They were in the drawer marked 'errors'. They're on the wall now."]],
	"thessaly": [
		["She knew you were fond of her.", "On what evidence? ...The handkerchief. It was ironed. One doesn't iron a handkerchief for somebody one is cross with. Oh, you clever thing.", "I've looked at that handkerchief every evening since. Ironed twice, I think. I have revised the entry."],
		["Correct people can be sorry too.", "Can they? There's no form for it. I suppose one simply says it. I shall practise on the poetry.", "I apologised to somebody yesterday, for no reason, to keep my hand in. Marlow was most alarmed."]],
	"nettie": [
		["I'll keep your secret.", "You will, won't you? You've got a face like a locked drawer! A NICE drawer! With lavender in it!", "You never told anyone about the shop! I know, because nobody's been any nicer to me! Thank you!"],
		["Who keeps something for you?", "For... me? Oh. Well, nobody's ever... I don't think I've lost anything. ...I'd have to think about when I last looked.", "I've thought about it! What I lost! It was a red kite! I was seven! It doesn't matter in the least and I've thought about it every day!"]],
	"zahra": [
		["Did she ever say she missed me?", "She counted your birthdays on the wagon rail, with a nail. I never sanded it off. Come and put your thumb on it some time.", "I showed the nail marks to the new driver. I said, leave that rail alone, it's somebody's birthdays."],
		["I'm glad it stopped being a favour.", "So am I. Favours have to be paid back. This one I'd rather simply owe.", "Kito asked why we always come round this way first. I said the road was better. The road's terrible. You've heard me complain about it."]],
	"kito": [
		["You could have one here.", "A... no, hang on. You can't just hand somebody a 'here'. ...Can you? You said it as if it was a biscuit.", "I've been drawing your island with the door open. It's not a thing maps do. I blame you."],
		["It can be both.", "It can! Thank you! Everyone wants me to pick! Sad orphan or happy mapmaker! I've got two hands!", "Somebody asked where I'm from, and I said 'a map case, and it's a great story'. I didn't even do the joke. It was just true."]],
	"lumi": [
		["Leave the gap. It's hers.", "...Nobody's ever said that. They all want to help me fill it. Yes. It's a chair at the table, that's what it is.", "I played it last night with the gap in. I bowed to the gap. Some people clapped for it. It was lovely."],
		["What does the low bit sound like?", "It goes... it's sort of... no, you do it. No? You're doing it with your eyebrows! That's VERY close!", "I wrote the low bit down. I'd never written it down. I was afraid it would look small. It's enormous!"]],
	"moira": [
		["I'd like to hear them. All of them.", "Even year six? It's nothing but soup. ...Well. Bring a cushion. I do the voices.", "We've got as far as year three. You laughed at the bit with the goat. I'd waited such a time to see if you would."],
		["I did need you, sometimes.", "Yes. Of course you did. I made up a story where you hadn't, because it was easier to sit with. Thank you for not letting me keep it.", "I've been thinking of what you said. That you needed me, sometimes. I'm here every day now, but I'd like you to have Tuesdays for certain."]],
	"bramble": [
		["What was wrong with the loaf?", "Walnuts. My mother couldn't abide a walnut. I put in two fistfuls. Tasted like slamming a door. Best thing I ever ate.", "I made the walnut one again. First time in thirty years. Ate it standing up. You'd have had some, if you'd been quicker."],
		["I'll leave the book where it is.", "Good. You've got sense. Get that from the other side of the family, I expect.", "She keeps looking at that bed as if it's going to bite. Give her time. Not a word from you, and not a word from me."]],
	"garrick": [
		["What did you say to it?", "Said, 'Sorry, missus.' Don't know why missus. Seemed right.", "Told it about you. Down the shaft. Said you'd asked what I said. It did the breath. Could be nothing."],
		["(Sit down beside him)", "...Aye. That'll do.", "Put a second bucket out. For sitting. It's not for anyone. It's for you."]],
	"elowen": [
		["I'll come up on Sundays.", "You mustn't promise. The snow hears promises. ...But I'll lay the bowl facing the door, instead of the wall.", "The second bowl faces the door now. It's a small change. It has altered the whole room."],
		["You could come down, too.", "I could. It's a strange thing. I've got the boots. I look at them the way other people look at the summit.", "I walked down as far as the bridge. Then I walked back. It was a very good bridge."]],
	"pippa": [
		["That was very brave.", "It wasn't! I wasn't even scared! ...Is it brave if you're not scared of the THING, but you're a bit scared of the laughing?", "I did another one! A brave one! I said I didn't know what 'reservoir' means! In front of EVERYBODY!"],
		["Puddles is a fast name.", "It IS! It's got a SPLASH in it! You can't even say it slowly! Puuuddles. See? That's silly!", "I beat everybody to the well! And they all shouted PUDDLES! And it sounded like winning!"]],
	"tobin": [
		["I found one, too. I was slow.", "...What was it like? No, don't say where. Just say what it was like.", "I think I know which one you found. I didn't look. I only waved at it."],
		["Maybe they're still waiting.", "I thought that. So I left a note. It says 'found it, thank you, it was good'. I didn't sign it.", "My note's gone. It might be the wind. Or somebody read it. I'm going to think it's the second one."]],
}

## The times somebody asks her to come and meet them, in order: once they have this many `hearts` (or she
## has the `flag`), they say `ask`; from then on, on any day at all, between these `hours`, they are at `place`.
const MEETINGS := {
	"pim": [
		{"hearts": 3, "place": "front:bakery", "hours": [4.0, 8.0], "act": "idle", "goal": "Pim would like company before the town is up: outside Nan's bakery, between 4 and 8 in the morning",
			"ask": ["Are you ever up early? I mean silly early. Four o'clock early.", "I've got a thing I do before anybody's awake, and I'd rather not do it by myself any more. Outside Nan's bakery. Any morning. Bring your honest face."],
			"lines": ["You came! Shh. Nan sleeps like a cat. This is it. This is the thing.", "Every morning I light the big oven, and I put one loaf in, and I take it round the back and give it to the birds. Nobody knows. Nobody's ever tasted it.", "It's not bad. I don't THINK it's bad. The birds have never complained. But a bird would eat a boot.", "So here. It's today's. You're the first person."],
			"choices": [
				["(Eat the whole slice)", "...You had the crust. People leave the crust if they're being polite. You HAD the CRUST. Oh, the birds are going to be furious.", "I kept back another loaf from the birds. Then I ate it. I had the crust. You were right about the crust."],
				["It needs more salt.", "It DOES! I KNEW it did! Nobody ever tells me! Do you know how lonely it is, being told that everything's lovely?", "More salt! You said so, and I did it, and Nan walked through the kitchen and STOPPED. She only stopped for a second. But she stopped."],
				["Why do the birds get it?", "Because birds can't be disappointed in me. ...Huh. That sounded much more sensible inside my head.", "I gave one of the loaves to Barnaby instead of the birds. He wasn't disappointed. He asked if there was jam."]]},
		{"hearts": 6, "place": "spot:pools_edge", "hours": [18.0, 23.0], "act": "idle", "goal": "Pim has something to show you by the pools, any evening after 6",
			"ask": ["Come and find me by the pools this evening. Or tomorrow's. I'm there most nights now.", "I'm not upset. I'm the other thing. I don't know what it's called. Just come."],
			"lines": ["Careful, it's damp. Look. I brought two. This one's Nan's bun, exactly how she does it. And this one's got orange peel in it.", "Nobody's ever put orange peel in it. I've been here for an hour with one in each hand, as if one of them's going to tell on me.", "What if it's better? I never thought of that before. I've always been scared of it being worse. What do I do if it's better?"],
			"choices": [
				["Then there are two good buns.", "...Two. You can have two. It isn't a competition, it's a TRAY. Why did nobody ever say that to me? Here. Orange first.", "Two good buns! I say it when I'm rolling out. It's a very good thing to roll out to."],
				["Nan would want it to be better.", "She'd never say so. She'd say 'hm'. She's got about nine different 'hm's. I think there's one I haven't heard yet. I'd like to hear that one.", "I got it. The 'hm'. The tenth one. I'm not going to do it for you, you'd have to have been there."]]},
	],
	"wren": [
		{"hearts": 3, "place": "spot:terrace", "hours": [18.0, 23.0], "act": "idle", "goal": "Wren is trying something out on the middle terrace, any evening after 6",
			"ask": ["Do you want to do something ridiculous? Say yes. You've got a yes sort of face.", "The middle terrace, in the evening! I can't tell you what it is, because then I'd hear how it sounds!"],
			"lines": ["You came! All right. Hold this. Now shut one eye, and lift it up. Higher. There!", "The moon's wearing it! I've done the moon a hat! It took me nine goes to get the size right! It keeps CHANGING!", "I come up here when somebody's sent a hat back. Somebody did, today. She said it was 'a lot'.", "The moon never sends them back."],
			"choices": [
				["You're allowed to be a lot.", "...Am I? I always think there's a form you have to fill in. You're a lot as well, you know. You're just quieter about it.", "I made a hat today that was EVEN MORE. I put a bell in it. I thought, my friend says I'm allowed."],
				["The moon has excellent taste.", "It DOES! It's worn everything I've ever made! It's my best customer! It never pays!", "The moon was in the paper boat hat last night. It suited it. I left the window open in case it wanted to say so."]]},
		{"hearts": 6, "place": "plaza:1", "hours": [19.0, 24.0], "act": "idle", "goal": "Wren needs somebody to stand next to, by the fountain, any evening after 7",
			"ask": ["Are you busy this evening? It's not an emergency. It's a sort of slow emergency.", "I'll be by the fountain. I only need somebody to stand next to."],
			"lines": ["That's Odile's shop, up there. She'll still be cutting something. She always bites her lip when she cuts.", "I've got the pad under my coat. The one with the circles. I got as far as her door on Monday. And on Tuesday. And I had a bun, and came home.", "She's my best friend, and she's so good at it. It's like standing beside a cathedral with a paper hat on. I don't want her to be kind about it. That'd be the worst thing. Kind."],
			"choices": [
				["She might need circles.", "Need them? Odile? ...She did say that the sleeve on the blue one had been 'sulking'. Circles don't sulk. Hm. HM.", "I keep thinking about it. That she might NEED them. I walked past her door and I didn't even have a bun!"],
				["I'll walk you to the door.", "And if I run? ...You'd let me run, wouldn't you? You'd just run with me. All right. Not tonight. But I know who's coming.", "I practised. Walking to her door. I did it eleven times and I waved at you every time. You weren't there. It still worked."]]},
	],
	"vesper": [
		{"hearts": 3, "place": "plaza:4", "hours": [20.0, 24.0], "act": "idle", "goal": "Vesper counts the lamps by the fountain, any evening after 8. You may join in",
			"ask": ["You asked what I do with my evenings. You didn't, in fact. People don't. I had an answer ready.", "I count the lamps, from the fountain. After eight. It isn't a secret. It's merely dull. You would be welcome."],
			"lines": ["Forty-one. ...Good evening. Forty-two, over the tailor's. Somebody's working late.", "I began when half of them had failed. I'd stand here and count the dark ones, so I'd know what to put on the list.", "Then one evening I noticed that I had started counting the lit ones instead. I couldn't tell you which evening. I ought to have written it down.", "There are more every month. I believe that some of them are yours."],
			"choices": [
				["Count one for yourself.", "Mine? It's the one with no curtain, over the guild. I had left it out. ...Forty-three.", "Forty-three. I count it every night now. It turns out to have been on the whole time."],
				["(Count them together)", "You're counting the reflections in the fountain. ...No. No, leave them in. It's a better number.", "Eighty-six, with the reflections. I have adopted your method. The council was not informed."]]},
		{"hearts": 6, "place": "spot:overlook_b", "hours": [5.0, 9.0], "act": "idle", "goal": "Vesper will be on the citadel overlook at sunrise, any morning from 5 to 9, without the list",
			"ask": ["I have been advised to take a morning off. By Sorrel. In writing.", "I thought of the overlook, at sunrise. I am not going to bring the list. I should like a witness."],
			"lines": ["I've been here for twenty minutes, and I have thought of eleven things. I can feel them queueing.", "I was nine when the clock tower stopped. Everyone stood about, waiting for someone to do something. I remember thinking, that will be me. I'll be the one who does it.", "And I have been. I've been the one who does it, every day, ever since. I am very tired, and I'd be frightened to death if anybody else tried."],
			"choices": [
				["What if I took one of the eleven?", "Which? They're all... the drain. Would you take the drain? I've just felt it leave. How extraordinary. There are ten.", "The drain is done, and I didn't do it. It isn't how I'd have done it. I have gone back to look at it four times. It's fine. It's still fine."],
				["Tell me what you like, not what you do.", "Like? I like... pears. And the sound of a door that has been hung properly. And this. I like this. I didn't know the light did that.", "Pears, a door that's hung properly, sunrise. I have had to start a second list. This one's much more pleasant."]]},
	],
	"garrick": [
		{"hearts": 3, "place": "spot:mine_anvil", "hours": [19.0, 24.0], "act": "idle", "goal": "Garrick has the forge lit after hours, by the old mine, any evening after 7. Bring nothing",
			"ask": ["You ever hit anything? With a hammer. On purpose.", "Forge stays warm after seven. Could show you. If you want. If you don't, it's warm anyway."],
			"lines": ["You came. Stand there. Sparks go the other way. I checked.", "That's a hinge, that is. For the bakery. They don't know it's coming. Theirs squeaks, and the old lady gets up in the dark to it.", "I do a few. Hinges. Hooks. That rail on the bookshop steps. Leave them on the doorstep and go before it's light.", "Folk think the town mends itself. ...I like that they think it."],
			"choices": [
				["(Take the hammer)", "Both hands. Don't fight it. Let it fall, and just say where. ...There. That's a hinge. You made that. Look at it.", "Your hinge is up. On the bakery. Doesn't squeak. Went by at five and listened to it not squeak."],
				["Somebody ought to thank you.", "No. ...No. But you know, now. That's different. That's one person. One's about right.", "Didn't sign the last one. Nearly did, though. Thought of you, and nearly did."]]},
		{"hearts": 6, "place": "spot:overlook", "hours": [19.0, 24.0], "act": "idle", "goal": "Garrick has come down to the citadel overlook to see the town, any evening after 7. He'd like not to stand there by himself",
			"ask": ["Haven't been down of an evening in eleven years. Bar festivals. Thought I might.", "The overlook. After seven. I'll be the one looking as if he's leaving."],
			"lines": ["Still here. Been about to go for an hour.", "Every lamp down there hangs off a bracket. I made those. Me and my dad. I was sixteen. I did the curly bit on the ends. He said curls don't hold weight. I said no, they don't, they're just nice.", "He's been gone a good while. I shut the mine, and I stopped coming down, and I told myself I was guarding it.", "Think I only didn't want to walk under all those curls by myself."],
			"choices": [
				["Show me your favourite one.", "...The tailor's. Third along. It's crooked. He held the lamp, and I was laughing. Come on. Mind the step, take my arm. I'll show you.", "Went by the crooked one again. On my own. It was all right. It was good, in fact. Told him about you."],
				["Walk under them with me.", "Now? Both of us? ...Aye. Slowly, though. There's forty-odd. I'd like to do them all.", "I come down Tuesdays now. Walk the lot. Thought you'd want to know it stuck."]]},
	],
	"odile": [
		{"hearts": 3, "place": "plaza:2", "hours": [19.0, 24.0], "act": "idle", "goal": "Odile is people-watching by the fountain, any evening after 7. She has saved you a place",
			"ask": ["You work too hard, and it shows in your shoulders. Come and stand about with me instead.", "By the fountain, of an evening. I watch how people walk. It's the best show in town, and nobody knows they're in it."],
			"lines": ["There. He's bought new shoes, and he wants somebody to notice. Good evening! Lovely shoes! ...Did you see? He grew an inch.", "That's all it is, you know. The whole trade. You notice somebody, out loud.", "My mother dressed queens. She never once told me that I looked nice. She said that I looked 'correct'. I was correct for nineteen years.", "Then I got on a boat."],
			"choices": [
				["You look nice.", "...Well. I walked straight into that. No, don't take it back. I'm going to stand here and have it for a moment.", "I caught myself in the shop glass this morning, and I thought, she looks nice. In your voice, I might add. Very presumptuous of you."],
				["I like you better incorrect.", "Darling, so do I. There's a button on this coat that doesn't match. I sewed it on the day I landed. It's my favourite thing I own.", "I've sold eleven coats this month with one wrong button. They think it's a fashion. It's a flag."]]},
		{"hearts": 6, "place": "spot:overlook_b", "hours": [17.0, 23.0], "act": "idle", "goal": "Odile has had a letter, and would like to not open it with you, on the citadel overlook, any evening after 5",
			"ask": ["I've had a letter. From home. Don't make that face, nobody's died. I'd recognise the paper.", "I'm going up to the overlook to not open it. You could come and help me to not open it."],
			"lines": ["It's her hand. You could rule lines with it.", "Twenty-two years. She'll have heard about the shop. She'll have found something wrong with the shop.", "Or she hasn't. That's the one that keeps me up. What if it only says that she's proud? What on earth would I do with that? I've built a whole person out of her not saying it."],
			"choices": [
				["You needn't open it today.", "No. I needn't, need I? It has waited for twenty-two years. It can wait until I've had my supper.", "I opened it. It says, 'I have seen one of your coats. There is a button that does not match. Leave it.' I've read it forty times. 'Leave it.'"],
				["The person you built is wonderful.", "...I'm going to need you to look at the view, please. Straight ahead. Thank you. The wind up here is dreadful for the eyes.", "I opened it. She wants a coat. My mother wants a coat, from ME. I'm making it perfect, and then I'm putting one wrong button on."]]},
	],
	"isolde": [
		{"hearts": 3, "place": "spot:overlook_c", "hours": [16.0, 22.0], "act": "idle", "goal": "Isolde takes the air on the citadel overlook, any day from 4 in the afternoon",
			"ask": ["Do you know the overlook, dear? One can see everybody's washing.", "I'm generally there from four o'clock. I'm supposed to be thinking about the drains. Come and rescue me."],
			"lines": ["Here you are. I do like to look at them all, down there. One chimney's supper. One's an argument. One's somebody burning a letter.", "There used to be a bench on this spot. Two girls carved their names underneath it, where nobody would see. I had it taken away. I said that it was rotten.", "It wasn't rotten. It was perfectly sound. I simply couldn't go on walking past it."],
			"choices": [
				["Where's the bench now?", "In the cellar. Under a sheet. I could tell people that I threw it out, but I couldn't actually do it. That's rather the story of my whole career.", "I went down to the cellar and took the sheet off. I sat on it. In the dark, with the turnips. It's still a very good bench."],
				["You were very fond of her.", "Every day at four, we used to have tea. You'd think that a person would get used to four o'clock.", "It was four o'clock, and I put out two cups without thinking. And then I thought, well, why not? You'd better drink it, dear. It's getting cold."]]},
		{"hearts": 6, "place": "spot:roses", "hours": [6.0, 10.0], "act": "idle", "goal": "Isolde is up to something in the flower beds, any morning between 6 and 10",
			"ask": ["Can you keep a secret from the whole council? It's a small one, and it's muddy.", "The flower beds, before ten. Don't bring Vesper."],
			"lines": ["Shh. Keep a look-out. I am planting an onion in the municipal roses.", "Moira swapped my very first speech for a recipe, you know. 'Citizens of Moonwell, take two large onions.' I didn't speak to her for a week.", "I found the recipe last night, in an old glove. So I thought, it's a silly thing for a mayor to do. And then I thought that it's been a very long time since I did one."],
			"choices": [
				["(Plant one next to it)", "Oh, you wicked thing. There. Two large onions. Now it's a conspiracy, and we shall both have to deny it.", "They've come up! The onions! Juniper has put a little sign on them. It says, 'We don't know.' I have never been so happy."],
				["What was the recipe like?", "It was soup. It was dreadful soup. She'd left out the salt so that I would have to come round and complain. I only worked that out last night.", "I made the soup. It does need salt. I stood there and complained out loud to an empty chair, and I enjoyed it enormously."]]},
		{"hearts": 0, "flag": "diary_7", "place": "spot:overlook_c", "hours": [16.0, 22.0], "act": "idle", "goal": "Bring the blue notebook to Isolde on the citadel overlook, any day from 4 in the afternoon",
			"ask": ["What have you got there, dear? It's blue. It's... where did you find that?", "Not here. Not in the street. Bring it up to the overlook, will you? I should like to have something to hold on to."],
			"lines": ["That's her spelling. That's MY spelling, in the margin. Oh, I was a horrid child.", "...'She had flour on her sleeve, and she was laughing.' I remember that. I'd been making her a pie. I was cross that she didn't stay for it.", "She knew. She stood there and looked at me, and she knew that it was the last time, and all she said was, 'Isolde, you've got flour on you.'", "Eleven years, I've thought that she didn't say goodbye."],
			"choices": [
				["That was the goodbye.", "Yes. It was, wasn't it? It was a very good one. It was so like her that I missed it altogether. ...Would you read me the tea tray again?", "I've put the notebook with the good silver. Under it, in fact, where nobody would look. I read one page every day, at four o'clock."],
				["There's room at the end.", "So there is. Half a page. Lend me your pencil. 'It was a rhubarb pie, you dreadful woman. I kept you a slice.' There. Now it's finished.", "I've filled that last half page, and the inside of the cover, and I've started on the back. It turns out that I had rather a lot to say."]]},
	],
	"rowan": [
		{"hearts": 3, "place": "spot:gate_walk", "hours": [19.0, 24.0], "act": "idle", "goal": "Rowan walks the evening round inside the south gate, after 7. There's a second lantern",
			"ask": ["There's an evening round. Inside the wall. I do it every night. I'm not asking for assistance. The regulations don't allow for assistance.", "They don't say anything about company. I looked. There's a second lantern, that's all. After seven."],
			"lines": ["You came. Good. That's yours. Hold it a bit away from you, or you'll only see the lantern.", "I check forty doors. I don't try the handles. I just look to see if they've got a light in. If they have, that's a tick. I like the ones with music.", "I haven't got one of my own. A lit one. There's a cot in the gatehouse. When I get back, it's always dark, because I'm the one who'd have lit it."],
			"choices": [
				["I'll put a tick on yours.", "You can't put a tick on a... it isn't on the... ...All right. Yes. Would you? It's the one with the horseshoe.", "That tick on my door. In chalk. It's rained twice since then, and I've gone over it both times. For the record."],
				["Leave a lantern lit when you go out.", "That's against... no. No, it isn't. I've just always assumed that it was. It would be there, wouldn't it? When I came round the corner.", "I leave it lit now. The lantern. It's only a cot and a kettle in there. But I come round the corner, and I think, oh, somebody's in."]]},
		{"hearts": 6, "place": "spot:pools_far", "hours": [18.0, 23.0], "act": "idle", "goal": "Rowan is off duty by the pools, any evening after 6, and doesn't know what one does",
			"ask": ["I've been told to try standing somewhere that isn't the gate. For an hour. The mayor was laughing when she said it, but it's still an order.", "I thought I'd go to the pools. I don't know what people do there. If you were passing, you could tell me if I was doing it wrong."],
			"lines": ["I've looked at the water. I've been here for an hour, and nothing's happened. Is that right? Is that how it goes?", "I keep turning round to look for the gate. I've picked the only spot by the pools where you can nearly see it.", "It's funny. I know when every person in this town comes home. I know their footsteps. I could tell you yours in the dark. ...I didn't mean to say that one aloud."],
			"choices": [
				["What do mine sound like?", "Quick. Then you stop, because you've seen something. Then quick again. I always know that I've got time to straighten my collar.", "Quick, stop, quick. That was you, just now. I had my collar straight before you'd got to the corner."],
				["(Turn him round to face the hills)", "You can't just... oh. Oh, there's a whole hill on this side. Has that been there the entire time?", "I went back to the pools. I stood facing the hill. For eleven minutes, on purpose. I might be getting good at this."]]},
	],
	"marlow": [
		{"hearts": 3, "place": "spot:gate", "hours": [5.0, 9.0], "act": "idle", "goal": "Marlow is at the south gate at dawn, any morning before 9. No customers",
			"ask": ["You're an early sort of person, aren't you? I can tell. You've got straw on you.", "I go down to the south gate before opening. No stock, no patter. Come and see what I look like with my mouth shut."],
			"lines": ["Morning. ...See? I can do it. Eleven whole seconds.", "I stand here and look at the road. I did it every day of my first year. I'd have my bag on my shoulder, and I'd say, right then, off you go, Marlow. And I'd think of one more thing to sell.", "These days I don't bring the bag. I just come to check that I'm still not going."],
			"choices": [
				["And are you?", "Still not going. Ask me tomorrow. ...No, honestly, do ask me. I'd like to be asked.", "Still not going! I'd have told you at the gate, but you weren't there, so I told a goat. It took it very well."],
				["I'd miss you, if you did.", "That's... you can't just SAY that to a man before breakfast. There's supposed to be some haggling first.", "You said that you'd miss me. I've been trying to put a price on it, out of habit. I keep running out of noughts."]]},
		{"hearts": 6, "place": "stall:0", "hours": [20.0, 24.0], "act": "idle", "goal": "Marlow is at his stall after hours, any evening after 8, with something that isn't for sale",
			"ask": ["Come by the stall after I've shut. After eight. I want to show you something, and I don't want anybody making me an offer.", "It isn't worth anything. That's why I'm nervous."],
			"lines": ["Here. Mind, it's old. It's a button.", "My dad had a barrow. He sold buttons. He could talk a button into being a whole coat. He sold his own coat one winter to buy my boat, and he told me he'd got too warm.", "I send money. He sends it back, with a button in it. This is the last one. It came in the spring. There hasn't been one since. I haven't asked. As long as I don't ask, it's only that the post is slow."],
			"choices": [
				["Write to him tonight. I'll wait.", "Now? I haven't got a... you've brought a pencil. Of course you have. 'Dear Dad. There's somebody here who won't sell me any more excuses.'", "The post came. It was slow. That's all it was! He's got a bad knee and a new cat! And he sent TWO buttons. He says that the other one's for you."],
				["(Hold the button carefully)", "...You're holding it the way he does. As if it's already a coat. Give it here before I make a fool of myself. No. No, hang on to it another minute.", "I wrote to my dad. I thought of you holding that button, and I just sat down and wrote. He's got a cat! He's fine! He's got a CAT!"]]},
	],
	"fennick": [
		{"hearts": 3, "place": "front:lab", "hours": [19.0, 24.0], "act": "kneel", "goal": "Fennick is testing something outside the Copper Kettle Lab, any evening after 7. Stand behind the bucket",
			"ask": ["Are you free this evening? Or any evening? Are you fond of your eyebrows?", "Outside the lab, after seven! It's completely safe! There's a bucket!"],
			"lines": ["You came! Behind the bucket! Right! Watch! ...Any second. ...Now! ...NOW!", "It isn't doing anything. It's meant to play a tune. It's a music box, only bigger, and I've put a kettle in it.", "It's for my sister's little one. He doesn't like loud things. He puts his hands over his ears when I come in. I'm a loud thing. So I'm trying to make him something quiet, and I don't know HOW."],
			"choices": [
				["Take the kettle out.", "But then it's only a music... box. Just a small, plain, ordinary... oh. OH. It doesn't need me in it. It needs him in it!", "He kept it! The music box! He held it up to his ear for the whole afternoon! And then he held it up to MINE!"],
				["Try saying hello quietly.", "Like this? ...Hello. ...That felt very strange. There was such a lot of room round it.", "I did a quiet hello! He took one hand down! ONE HAND! He's got a whole other ear to go!"]]},
		{"hearts": 6, "place": "spot:terrace", "hours": [5.0, 10.0], "act": "idle", "goal": "Fennick hasn't been to bed, and is on the middle terrace, any morning between 5 and 10",
			"ask": ["I've had an idea and I haven't been to bed! They're connected!", "I'm going to be on the terrace in the morning, looking calm! Come and see if it's working!"],
			"lines": ["Morning! I'm calm! This is me calm! I've only got one screwdriver!", "They wrote to me from the big school over the water. The one with the towers. They'd like me to come and teach. They'd give me a room with a real chimney. One that goes up and OUT.", "I always thought that if somebody important ever said I was good, it'd be like a bell going off. And I read it, and I thought, who'd tell the good stool?"],
			"choices": [
				["You'd be marvellous at it.", "I would, wouldn't I? I'd be HORRIBLY marvellous. ...I like it that you didn't say 'don't go'. Now I can decide it properly.", "I wrote back to the school! I said no thank you, but they can send me the ones who explode! There's two coming in the spring!"],
				["Selfishly? Stay.", "Say it again! Without the 'selfishly'! ...I've gone all quiet. Can you hear that? That's never happened out of doors.", "I didn't go. To the towers. I've put the letter under the short leg of the good stool. It's never been so level!"]]},
	],
	"orin": [
		{"hearts": 3, "place": "spot:stargazing", "hours": [20.0, 24.0], "act": "idle", "goal": "Orin would like to show you the Teapot from the stargazing spot, any evening after 8",
			"ask": ["Are you at all... it's a small thing. I wondered if you'd care to know what the Teapot is pouring.", "If you came to the stargazing spot, after eight, I could show you. There's no rush. It will be there for four billion years. But I'd be there on whichever night you came."],
			"lines": ["You're here. I'd prepared some remarks. They've gone.", "There. Follow my hand. The spout, the lid, that's the handle. And down there, those faint ones? That's the tea. Nobody else counts those. They say that it's only a smudge.", "I was a very quiet child. My mother used to sit out with me, and ask, 'Who's up tonight?' As if they were people coming to supper. I still ask it. Just not out loud."],
			"choices": [
				["Who's up tonight?", "...Oh. ...The Teapot. Both the Geese. The Unpaid Bill, I'm afraid. And you. You're up tonight.", "I've started to ask it aloud again. 'Who's up tonight?' It's surprising how many of them were waiting to be asked."],
				["I can see the tea.", "You can? Truly? It isn't a kindness? No. You're squinting. Nobody squints out of kindness. I must write this down. 'Tea confirmed.'", "I've written to three observatories. 'The tea has been independently confirmed.' One of them has asked for your credentials. I said that you squinted."]]},
		{"hearts": 6, "place": "front:observatory", "hours": [5.0, 9.0], "act": "idle", "goal": "Orin means to look at a sunrise on purpose, outside the observatory, any morning before 9",
			"ask": ["It has been put to me that I've never seen a sunrise. I've seen a great many. I had always taken them for the end of something.", "I thought that I might try looking at one on purpose. Outside the observatory. I don't entirely trust myself not to go to bed."],
			"lines": ["It's very bright. Is it always as bright as this? It has rather drowned out everybody I know.", "I've been thinking that I hide up here. It's a good hiding place. You're allowed to be alone if you say it's for science.", "My chart has four thousand names on it. Yesterday I tried to write down the people whose birthdays I know. I got as far as three. One of them is yours. I asked Barnaby. I hope that wasn't forward."],
			"choices": [
				["Come to supper. Pick a day.", "A day. Thursday? Is Thursday a day that people have supper? ...I'd have to talk. I could bring a small telescope, in case.", "I've been to supper with four different people since you said it. Four! Barnaby asked me about Saturn. I'm told I went on until midnight, and that nobody minded."],
				["(Stay until it's fully up)", "You didn't say anything. For the whole of it. Do you know how rare that is? Most people narrate.", "I stayed up for another one. A sunrise. I kept the place beside me clear. It's a habit you learn with telescopes. You always leave room."]]},
	],
}


## Everything the witch can answer to somebody at `beat`: "talk" or the number of a meeting.
static func answers(id: String, beat: String) -> Array:
	return ANSWERS.get(id, []) if beat == "talk" else MEETINGS[id][beat.to_int()].choices
