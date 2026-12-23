class_name HeartTalks
extends RefCounted
## What the witch's friends tell her at two, five and eight hearts (the six she could marry are in
## hearts.gd), what they press into her hands after the last of these, and what the newer townsfolk
## think of gifts.

const TALKS := {
	"pim": {
		2: ["Taste this. Don't say anything. Your face is going to tell me.", "...Right. More salt. You've got a very honest face. I'm going to need it most mornings.", "Nan says you can't bake for strangers, only for people you haven't fed yet."],
		5: ["Can I tell you something that isn't about buns?", "The bakery isn't mine. It's Nan's. I only ever run the cafe, because at the cafe if it goes wrong it's a small wrong.", "I've had her recipe book under my bed for a year. I haven't opened it. What if it's all in there and I still can't?", "...You'd just open it, wouldn't you? You'd open it and set fire to something and be perfectly cheerful."],
		8: ["I opened it! The book! I opened it last night!", "There's one page of recipes. ONE. The rest is all names. Everybody she ever fed, and what day, and if they'd been sad.", "I'm the last name in it. 'Pim. Tuesday. Will do.'", "So I've started my own. You're the first one in it. I put down that you came in hungry and went out singing. Here, take these. I made too many, on purpose."],
	},
	"vesper": {
		2: ["Sit, if you like. The other chair is for people who are complaining.", "You haven't got a complaint? How restful. Nobody has used that chair for not complaining in years.", "I'm told I'm hard to read. I'm quite easy. I'm nearly always counting something."],
		5: ["I was not the guild's first choice. I was the only one who'd read the rules.", "When Moira left, half the machines stopped, and everyone looked at me, and I hadn't the faintest idea. So I made a list. It got us through that week. I've been making it ever since.", "It's a very long list now. Some nights I add things I've already done, so that I can cross them out.", "You may laugh. I'd rather somebody did."],
		8: ["I've something to show you. It's the list.", "Turn to the back. There. That's everything I was going to fix once there was time. The fountain. The lamps. The road. The gate.", "You've crossed off every one. I never told you about it. You simply went and did them.", "I don't know what I do on a day with nothing on it. I thought I might ask you. In the meantime the guild would like you to have this. So would I."],
	},
	"wren": {
		2: ["Stand still! Don't breathe! ...No, that's an awful hat on you. I'm SO pleased. I love finding out!", "Odile does it with a tape measure. I do it by putting things on people until they laugh.", "You laughed at the mushroom one. I'm writing that down."],
		5: ["Nobody knows this. I can't draw.", "Odile does those beautiful sketches, and I just sort of... grab at things. I keep a pad on my desk, for when customers come in. It's all circles. I draw circles until they've gone.", "I thought a proper milliner would have grown out of it.", "You're looking at the circles. You're looking at them as if they're good."],
		8: ["I showed Odile the circles! Out loud! With my MOUTH!", "And she went quiet for ages and she said, 'Wren, that's a sleeve.' And it WAS! She'd been stuck on it for a month!", "So now we've got a table. Hers has edges and mine's round. We pushed them together.", "I wouldn't have, if you hadn't looked at them first. This is for you. It isn't a hat! It's what's left when you've made a really, really good hat."],
	},
	"isolde": {
		2: ["Come and sit with an old woman. No, not there, that one bites. The other chair.", "I like how you listen. You put your whole face into it. She did that.", "People bring a mayor their troubles. Nobody ever thinks to bring her the gossip. Do sit down."],
		5: ["Shall I tell you what I was like at your age? Insufferable.", "I'd correct people's spelling on love letters. Moira used to hide the ink. She once swapped my speech for a recipe, and I'd got as far as the onions before I noticed.", "Everyone laughed for a week. I was so angry. I'd give this whole citadel to be that angry with her again.", "Don't be careful with your friends, dear. You can be careful with crockery."],
		8: ["I've written a letter to be opened when I'm gone. Don't pull that face, I'm in excellent health.", "It says who should have the chair. It said Vesper, for years. Then I crossed that out, because Vesper would do it perfectly and never go home.", "I've left it blank. I rather think this town doesn't need somebody in the chair any more. I think it needs a few people who turn up. You taught us that.", "Have this. It was on the first lantern I ever hung. I was four. Somebody very tall was holding me up."],
	},
	"barnaby": {
		2: ["That stool's yours now. No, it's done, I've told the stool.", "An innkeeper gets three questions with a stranger. Are you hungry, are you cold, are you running. You can stop at the first yes.", "You were a two-yes, the night you came. You don't mind me saying."],
		5: ["Do you know why the third stair squeaks? I could mend it in an hour.", "My wife used to come down it at five to light the range. Squeak, and I'd know the day had started. Eleven winters now, she's been gone.", "I still hear guests on it. Every time, just for a blink, I think the day's starting.", "So I tell people to mind the stair. And I leave it."],
		8: ["I mended the stair.", "I stood on it this morning with the hammer, and I thought, she'd have had something to say about eleven years of a squeaky stair, Barnaby Hollowell. She'd have had a LOT to say.", "Then it was so quiet I couldn't stand it. So I took one nail back out.", "It squeaks for everybody now. It isn't only hers. I think that's better. Here, this has been behind the good glasses waiting for the right person."],
	},
	"sorrel": {
		2: ["Tongue. Hm. Other tongue. That's a joke. I make one a week.", "You're well. You could sleep more. You won't. I'll write it down anyway, so that later I can be right.", "Most people come to me when something hurts. You came to ask how I was. I had to think about it."],
		5: ["There was a fever, the winter before Moira left. Eleven people in one week.", "I made the same draught I'd always made, and it did nothing. I thought I had done it wrong. I made it forty times. I stopped sleeping.", "It was the water, wasn't it? It was already going out of everything. I know that now. It wasn't my hands.", "I've known it for a month, and I still wake up and count the leaves. I'm told that's a symptom. I'm told you just wait."],
		8: ["I slept. All night. I woke at nine like a criminal.", "I had a dream that somebody else was brewing it, and it worked, and I was just in the garden, not being needed. It was the nicest dream I've had in ten years.", "So I'm taking an apprentice. She's nine. She's already told me that my shelves are wrong. She's right.", "This is the draught. That one, the forty-first. It works now. I'd like you to be the one who has it."],
	},
	"thessaly": {
		2: ["You may take that down. Most people ask before touching. You washed your hands first. I saw.", "I read faces badly and handwriting very well. Would you write me something one day? Anything. A shopping list.", "People think a library is quiet. It isn't. It's everybody talking, very politely, one at a time."],
		5: ["I said somebody cut five pages out of the ledger with 'a very sharp, very sorry knife'. That wasn't scholarship. That was a guess.", "I found the knife. In the returns box, wrapped in a handkerchief. It had been there for nine years. I am supposed to empty that box on Fridays.", "I hadn't looked, because on the Friday she left I'd been short with her about a late book.", "It was one day late. I was so very correct about it."],
		8: ["I have waived the fine.", "One book, eleven years, two months. I worked it out once. It came to four hundred and seven coins, and it kept me company for a long time, being owed.", "She brought it back to me on Tuesday. In person. She'd written in the margins. In INK. I read all of them, and I have shelved it with the good books.", "I should like you to have a card. It has no number on it and no date. You simply come in."],
	},
	"nettie": {
		2: ["Ooh, stand there! You're standing exactly where the elephant's foot goes! It's an umbrella stand. It isn't really a foot. I ASKED it.", "Everybody comes in and says, 'I'm only looking.' Looking's the whole point! I only sell things so that there's room for more looking!", "You pick things up as if they might be somebody's. They are! They all are!"],
		5: ["Do you want to know my actual secret? I know who all of it belongs to.", "All of it. When somebody goes, or gives up, or runs out of money, things get sold, and people are so ashamed about it. So I buy them, and I say 'ooh, I found this!'", "Then I put it in the window. And I wait. And sometimes, years later, they come in, and it's there, and I say 'only one coin, it's got a scratch'.", "That's why I can't sell you the blue lamp. It isn't for sale. It's just waiting for somebody to be all right."],
		8: ["He came! The blue lamp! He CAME! He stood there for an hour and he bought a spoon!", "And I said, 'you know, that lamp's been taking up ever such a lot of room', and he said, 'oh', and then he couldn't say anything, and I had to wrap it very slowly so we could both look at the string!", "I've never told anyone what the shop's for. You didn't even laugh. You just started bringing me odd things that needed keeping.", "So this one's yours. It isn't waiting for anybody. It was only ever waiting for you."],
	},
	"kito": {
		2: ["Which way's your house from here? No, don't look. Point. ...You're out by a chimney. That's fantastic.", "Most people point at the gate. You pointed at your bed.", "That's the first thing I ask anyone. It tells you if they've got one."],
		5: ["I don't, by the way. Have one. I'm meant to say that quickly and then make a joke.", "I was a baby in a map case. Honestly. Zahra found me at a crossroads, in an actual map case, with a bit of a map. It's just coast. It doesn't match anywhere. I've checked every coast there is.", "So I draw all of them. I always say it's because I love the work.", "I do love the work. It can be both."],
		8: ["I stopped looking for the coast. Sit down, I've got to tell it in the right order.", "I was drawing your island, the proper big one. I'd put in the lighthouse and the workshop and that ridiculous mushroom you like. And I noticed I'd drawn a little chair by the caravan camp. Just the one. I don't put chairs on maps.", "And I thought, oh. It isn't where I'm from. It's where I keep sitting down.", "I cut the coast in half. Zahra's got one bit. You have the other. If you ever get lost, it's completely useless. That's how you'll know it's from me."],
	},
	"lumi": {
		2: ["You hum when you carry things! Did you know? You're flat! It's lovely, don't you dare fix it!", "I collect hums. Barnaby's is two notes. Vesper's is a list.", "Yours goes up at the end. As if it's asking somebody."],
		5: ["I'm going to play you something, and it hasn't got an end. Don't clap.", "...That's it. That's where it stops. My sister and I made it up in the back of the wagon. She did the low bit.", "She stayed behind in a town with a bell tower, because she liked the bell. She was right. It's a wonderful bell. I just never worked out how to play the low bit and the high bit at the same time.", "So I leave a gap. People think that it's artistic."],
		8: ["Listen. LISTEN. Shh. I'll do the high part.", "...You did it. You hummed the low bit. You were carrying a crate and you didn't even NOTICE!", "You've had it in your head since the spring. You're flat, and it's in completely the wrong place, and it's got an ENDING now!", "I'm sending it to her. She can ring it on that bell. And this is for you, because a song's worth something, and somebody ought to pay you for once!"],
	},
	"moira": {
		2: ["You hold a spoon exactly like me. I do apologise.", "I've been told off by four people since breakfast for leaving. I've been hugged by all four of them straight after. It's very confusing, at my age.", "Tell me about the first thing you broke in there. Mine was the ceiling."],
		5: ["I wrote to you, you know. Every birthday. I'd got nowhere to post them, so I read them to the egg.", "It never hatched, and I used to think, well, it's bored. Year six is mostly about soup.", "I've still got them. I kept thinking that I'd hand them over all at once, and we'd have a good cry. But they're not very good. They all say the same thing.", "They say, 'I hope she's being let alone to get on with it.' And you were. And you did. I needn't have worried. I'm so glad I did."],
		8: ["I went in. To the workshop. You were asleep, and the door knows me.", "I was going to move the spoons. I'd been looking forward to it for weeks.", "And I stood there, with all of it humming, and everything was in the wrong place, and it was all exactly where you'd reach for it. I hadn't the heart. It isn't my kitchen any more. It's somebody's I'd like to visit.", "So I just left you this on the bench. It was my grandmother's. She couldn't find anything in my kitchen either."],
	},
	"bramble": {
		2: ["Closer. I can't see you, and I'm not wearing my glasses, because then I'd see everything.", "Hm. You've got her chin. You'd better have a bun.", "I taught your grandmother to knead. She taught me to swear. I'd say that we came out even."],
		5: ["Pim thinks I don't know the book's under the bed. I put it under the bed.", "You can't hand a person a thing like that. They'd only drop it. You leave it where they'll stub a toe on it.", "I was forty before I stopped baking exactly like my own mother. I made one loaf wrong, on a wet Thursday, and it was mine. I ate the whole thing standing up.", "Don't you tell Pim. Everyone's got to have their own wet Thursday."],
		8: ["Pim's made a loaf with an onion in it. A whole onion. In the middle, like a surprise.", "It's dreadful. I've never been so proud of anything in my life. I've asked to have the shop put in both our names.", "I'm going to sit in the window now and be rude about people's shoes. I've been waiting sixty years for it.", "Here. You brought your grandmother back, and that girl's found her hands. An old woman pays what she owes."],
	},
	"garrick": {
		2: ["Mind the edge. ...You minded it. Good. People don't.", "I don't talk much. There's a mountain in there that does. You get out of the way of it.", "You can stay. You don't fidget."],
		5: ["They say I shut the mine because it wasn't safe. It was the safest hole I ever dug.", "Then one night, a long way down, I put my hand on the wall, and it was warm, and it went out, and it came back in.", "I've swung a pick since I was twelve. I sat down on the floor and said sorry. Out loud. To a wall. Then I went up and locked the door and told everybody the roof was bad.", "You're the first one I've told who didn't ask what it was worth."],
		8: ["Went down again. First time in eleven years. Took a lamp and no pick.", "It's stronger. You can hear it from the second gallery now. In, and out. It's like minding a big dog that's asleep.", "I'm going to open her up. Not for ore. I'll put a rail in, and some lamps, and folk can come and stand in the dark and listen. Ought to be free.", "I made you this out of the last bit of metal I ever took. I've been sorry about it for years. It looks better on you."],
	},
	"rowan": {
		2: ["Name, business, and... oh. It's you. You don't have to stop. You always stop. Why do you stop?", "Nobody says good morning to a gate. You say good morning to it and then to me.", "I've logged it. 'Witch. Cheerful. No cargo.'"],
		5: ["I saw her go. Moira. I was the one on the gate that night. I was nineteen.", "I said, 'Bit late for a walk.' She said, 'It is, isn't it?' And I opened it for her. I even held the lantern.", "Everyone asked, after. I said I hadn't noticed anything. I've been a very good captain ever since. I notice everything. I've got eleven years of notes on who comes back through that gate.", "I've never written down that I let her out. You're the first person I've reported it to."],
		8: ["I told her. Moira. I marched up and I said it all at once, with my heels together.", "She said, 'You held the lantern so I could see the step. I'd have broken my neck.' She said she'd thought about it for eleven years. That somebody had held the lantern.", "I'd had it the wrong way round. All that time. I'd got it filed under the wrong thing.", "I'm taking an evening off. My first. I don't know what people do with one. Would you hold on to this for me? It's the key to the small door. It's so you never have to stop."],
	},
	"elowen": {
		2: ["You came up the hard way. There's soup. We don't talk until the bowl's empty. It isn't a rule. It's just nicer.", "...There. Good evening.", "Most visitors want to be told something. You wanted to see where the wind comes in. It's here, by the third stone."],
		5: ["There were nine of us, once. We looked after the bones. We dusted them. You'd be surprised how much dusting there is in a dragon.", "One by one, the others went down to the towns. They were kind about it. They asked me every time. And I'd say that somebody ought to stay, in case it woke up lonely.", "I've been saying it for so long that I'm not certain which of us I meant.", "The cable car used to come up on Sundays. I still lay a second bowl on Sundays. Today's Sunday, I think. I'd stopped checking."],
		8: ["It breathed out. Last night. The snow came off the whole roof at once.", "I'd planned for that all my life. I had a speech. I said, 'Oh, hello', and then I burst into tears, and it just went on breathing.", "It isn't lonely. I don't believe it ever was. It could hear all of you down there. It could hear the ovens, and the fountain, and that dreadful fiddle.", "I'm coming down on Sundays. I've asked Barnaby to lay a second bowl. Please take this. It fell from the ribs, in the spring, when you'd just come. It's warm, still."],
	},
	"pippa": {
		2: ["You're IT! No? All right. You can be it later. I've put you on the list.", "I'm the fastest in town. Tobin's the fastest at hiding, which doesn't count because nobody can see him do it.", "Grown-ups always find us straight away and then say 'where CAN they be'. You really couldn't find us! You were brilliant!"],
		5: ["Do you want to know a real one? A real secret? You can't tell. Spit. All right, you don't have to actually spit.", "I'm not scared of the marsh. I SAID I was. Tobin's scared of the marsh, and he was going to have to say it in front of everybody. So I said it first, really loudly.", "Now they all call me Puddles.", "I don't mind. It's quite a good name. It's a FAST name."],
		8: ["Tobin found out! About the marsh! He was so cross! He didn't talk to me for a WHOLE LUNCH!", "And then he stood up on the fountain and shouted, 'I'M scared of the marsh, and PUDDLES isn't scared of ANYTHING!' And then he fell in!", "So now he's Puddles as well. We're both Puddles. It's a gang. You can be in it, but you have to have fallen in something.", "...You HAVE? In a CAULDRON? Oh, you're the LEADER. You have to have the treasure, then. It's the rules."],
	},
	"tobin": {
		2: ["Shh. I'm hiding. No, nobody's looking. That's when it's best.", "I know where everything is. I don't tell people. They'd go there.", "You can sit here. You're quiet for somebody who explodes so much."],
		5: ["I found a thing and I've been trying to work out who to tell. Pippa would shout it.", "Everywhere's got something hidden in it. It isn't by accident. Somebody put them there, and they made it so that you'd have to be a bit slow and look at it properly.", "I think they were lonely. You only hide something that carefully if you want someone to find it.", "I found one, and I put it back. So it wouldn't be over."],
		8: ["I made one.", "A hidden thing. I made it really hard. It took nine days. I haven't told anyone it's there, and I'm not going to, and maybe nobody'll find it till I'm a hundred.", "And then somebody'll be a bit slow, and look properly, and they'll know that I was here. I thought I'd feel lonely. I don't. I feel like I've written to someone.", "This isn't it. This is just a present. But you can have the first clue, because it's you. It's: 'the third time you walk past'."],
	},
}

## What a friend gives after the last of these.
const PARTING := {
	"odile": {"cloud_cloth": 6}, "juniper": {"moonbloom": 6}, "zahra": {"sunstone": 6},
	"pim": {"sweet_elixir": 4}, "vesper": {"starmetal_ingot": 2}, "wren": {"moon_silk": 2}, "isolde": {"glowing_lantern": 5}, "barnaby": {"faerie_cordial": 4},
	"sorrel": {"glowcap_salve": 5}, "thessaly": {"moon_dye": 4}, "nettie": {"aether_foam": 3}, "kito": {"wind_charm": 1}, "lumi": {"starlight_tonic": 3},
	"moira": {"astral_elixir": 2}, "bramble": {"honey": 12}, "garrick": {"starmetal_ingot": 3}, "rowan": {"timber_frame": 4},
	"elowen": {"frost_crystal": 10}, "pippa": {"star_ore": 3}, "tobin": {"aether_mote": 5},
}

## What the newer townsfolk think of gifts, as in Hearts.TASTES.
const TASTES := {
	"bramble": {"loved": ["honey", "elder_sap"], "liked": ["sea_salt", "blossom", "wood", "sweet_elixir"], "unwanted": ["aether_foam"],
		"say": ["Now, THAT'S from somebody who was brought up properly.", "That'll keep the ovens happy.", "You're a good girl. Put it over there.", "I'm too old to find out what that is."]},
	"garrick": {"loved": ["ember_coal", "starmetal_ingot"], "liked": ["stone", "sunstone", "clay_brick", "timber_frame"], "unwanted": ["petal_residue", "blossom"],
		"say": ["...Good. That's good. That's very good.", "Solid. Ta.", "Right.", "It'll wilt. It's a forge."]},
	"rowan": {"loved": ["moonberry_bun", "glowing_lantern", "timber_frame"], "liked": ["dew_tonic", "honey", "plank", "starlight_tonic"], "unwanted": ["aether_foam"],
		"say": ["A light for the gatehouse. I'll log it. I'll log it twice.", "That's thoughtful. Received with thanks.", "Noted. Thank you.", "Is it... licensed?"]},
	"elowen": {"loved": ["frost_crystal", "moon_dew"], "liked": ["glowing_lantern", "spring_water", "cloud_cloth", "aether_mote"], "unwanted": ["ember_coal"],
		"say": ["It's cold the way a clear morning is. Thank you. I shall put it by the third stone.", "How kind, to have carried it so far up.", "Thank you. Sit a moment.", "The snow wouldn't care for it, I'm afraid."]},
	"pippa": {"loved": ["honey_cake", "honey", "star_ore"], "liked": ["sugar_crystal", "blossom", "wind_charm", "glass_jar"], "unwanted": ["glowcap_salve"],
		"say": ["FOR ME? For KEEPS? TOBIN! TOBIN, LOOK!", "Swap you for a good stick! No? You're just GIVING it?", "Thanks! I'll put it in the den!", "That's MEDICINE. That's a trick present."]},
	"tobin": {"loved": ["star_biscuit", "aether_mote", "glass_lens"], "liked": ["quartz", "glowcap", "sugar_crystal", "wood"], "unwanted": ["sea_salt"],
		"say": ["It's looking at me. I'm going to look back. This might take all day.", "I know just where to hide that.", "Thank you. I'll keep it somewhere.", "I licked it. I shouldn't have licked it."]},
}
