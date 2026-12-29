class_name Errands
extends Node3D
## Small stories that begin with somebody asking for a few bottles: whose dress it is, who the crate goes to, what
## colour the star was, what the flowers are looking at, and who the thirty cups are for. What they're asked for is
## only how they begin. StoryState flags: "tale:<whose>:<what>".

## One step after another. "who" speaks (and `parts` says whether they're waiting for something first), "thing" is
## something to put a hand on, "each" is several people in any order, and "wait" goes by itself, by the next morning.
const TALES := {
	"odile_blue_hem": [
		{"done": "tale:odile:brought", "who": "odile", "parts": true, "clue": "Bring Odile the potions for her blue",
			"lines": ["You've brought them. Good. Roll your sleeves up. No, darling, further than that.",
				"It's the dress on the last stand, at the back. It's for a customer. I pour, and you take the hem and let it down into the blue. Slowly, please. As if you were putting somebody to bed.",
				"And don't look in the collar. There are pins."]},
		{"done": "tale:odile:dyed", "thing": "gown", "clue": "Take the hem of the white dress, at the back of Thimble & Thread", "hint": "E  Take the hem, and let it down into the blue"},
		{"done": "tale:odile:label", "thing": "gown", "clue": "There's something pinned inside the collar of the blue dress", "hint": "E  Straighten the collar",
			"page": ["Pinned inside the collar", "For a customer.\n\nShoulder, waist, wrist. All in Odile's small, neat hand.\n\nAnd at the bottom:\n\nLeft shoulder a finger's width lower than the right. (Pins.)\n\nYou know that shoulder. It's the one she carries her pincushion on."]},
		{"done": "tale:odile:own", "who": "odile", "clue": "Go and talk to Odile. She'll know that you've seen the label",
			"lines": ["You've looked in the collar. I did say that there were pins.",
				"Every spring I make it over again. A new sleeve, a better hem. And every spring I put it at the back, and tell people that it's for a customer. She's never come in for it.",
				"I can look at anybody in this town, once, and know what they'd wear if they dared. It's the only clever thing I do. And in the mornings I look in that glass, to see whether my collar's straight.",
				"I was brought up to be correct, you see. One can be correct for such a long time that one forgets to come in and be measured."],
			"choices": [
				["What would you tell a customer?", "I'd say, 'Madam, it has been ready for years. It's only been waiting for you to stop apologising for the time.' ...Oh. That's rather good. I'm really very good at this."],
				["She's come in for it now.", "Has she? ...She has a pin in her mouth, and ink on her cuff. Well. We've dressed worse. Mind the door for me, would you? Turn the sign round."],
				["(Hold the dress out to her)", "...You're holding it by the shoulders. That's right. That's how one holds it for somebody. Nobody's ever held one for me. I should have liked to have known that it feels like this."]],
			"thanks": "I'm shutting early. I have never once shut early. If anybody asks, I'm with a customer.", "scene": true},
	],
	"marlow_unsigned": [
		{"done": "tale:marlow:brought", "who": "marlow", "parts": true, "clue": "Bring Marlow five Moon Potions for the evening boat",
			"lines": ["Five! Good weight, good colour, and I'd have paid double, so don't tell anybody. Pop them in the crate for me, would you? By the stall. My hands are full.",
				"They're not full. I just don't like doing that bit. In they go, one in each dent, and I'll see to the lid."]},
		{"done": "tale:marlow:packed", "thing": "crate", "clue": "Pack the bottles into the crate beside Marlow's stall", "hint": "E  Pack the five bottles"},
		{"done": "tale:marlow:list", "thing": "crate", "clue": "There's a bit of paper down the side of the crate", "hint": "E  Pull the paper out of the straw",
			"page": ["In Marlow's hand, in pencil", "Saltmere Quay: the Tolley girls. (Grown up! One's got a baby.) Asked if the baker still sings.\n\nGannet Row: old Mr Appleby. Asked who's got his pew. Couldn't tell him.\n\nThe Ferry House: both sisters. Cried a bit. Bought nothing.\n\nThe cooper at Long Stairs. Asked if the light was on. Asked twice.\n\nThe one with the red door. Didn't ask. Just stood there and held the bottle.\n\nNo names on the parcels. No bill."]},
		{"done": "tale:marlow:told", "who": "marlow", "clue": "Ask Marlow about the people on his list",
			"lines": ["Ah. You've found the... that's trade, that is. That's a list of customers. ...It isn't, is it? No.",
				"Before I washed up here I sold buttons on every quay that there is. And on every one of them there'd be somebody who came from this town. They'd buy one button, and then they'd tell me about it for an hour. The bread. The bell. The light, on the water.",
				"So the night I lost the boat, and I was in the dark with one oar, I didn't row for the nearest place. I rowed for the one that they couldn't stop talking about.",
				"They still ask if the light's on. And I say, 'Oh, brighter than ever.' I've never got it out without looking at my boots. So I send a bottle. Then there's one thing in the house that's telling the truth.",
				"There's always a card goes in. I always leave it blank. What would you put?"],
			"choices": [
				["\"It's coming back on.\"", "It's coming... It is, too. I could look somebody in the eye and say that. I could say it with my boots on the other side of the room. Here. You've got the better hand. You write it."],
				["\"There's a chair here for you.\"", "...A chair. Not a house, not the old days. Just the one chair. A person could manage to come home to a chair. Give me that pencil. No, you do it. I'll only smudge it."],
				["(Draw the bridge, and one lit window)", "That's the bridge. And that's... who's window is that? Everybody's. Yes. Everybody'll think that it's theirs. Oh, that's clever, that is. That isn't even clever. It's just kind."]],
			"thanks": "It goes on the evening boat. And then we'll see. That's what my dad used to say, whenever he'd done something daft and was glad of it."},
		{"done": "tale:marlow:sent", "wait": true, "clue": "The crate goes on the evening boat. There might be word in the morning"},
		{"done": "tale:marlow:home", "who": "marlow", "clue": "Something came back on the morning boat. Marlow has it",
			"lines": ["There's post. It's not for me. It says, 'To whoever packs the crate'. Go on. I haven't looked. I've looked. I've looked nine times.",
				"It's from the red door. The one who never asks. It's a child's drawing of a bed, and a table, and a cat, and somebody's measured them all with a ruler. And under it there's just the one line, in grown-up writing.",
				"'Would these still fit?'"],
			"thanks": "I told them that they would. I didn't look at my boots once. ...You know, I've sold things to people all my life, and I don't think that I'd ever given one of them something before. It doesn't half make your chest go funny. Is it always like this? Is this what you do all day?", "scene": true},
	],
	"marlow_lost_goods": [
		{"done": "tale:sea:brought", "who": "marlow", "parts": true, "clue": "Bring Marlow his five lost crates, from the drowned town beside Pearlhaven",
			"lines": ["All five. And dry! Well, I never. Put them down. Anywhere. Not there. There.",
				"No, no, don't look at the lids. It's stock, that's all. Buttons and whatnot. It's all in the past.",
				"...They've still got the labels on, haven't they? I was rather hoping that the sea would've had the labels."]},
		{"done": "tale:sea:labels", "thing": "crates", "clue": "Read the labels on the crates beside Marlow's stall", "hint": "E  Read the labels",
			"page": ["On the lids, in Marlow's best writing", "MRS ORIEL, on the pier. Forty yards of bunting for the first day of the season. Paid.\n\nTHE SCHOOL. Chalks. Every colour there is. Paid.\n\nTHE GARDENERS. One rose dye, one gold, for pouring on the coral. Paid.\n\nTHE FERRYMAN. One hat that stays on. Paid.\n\nTHE HOUSE AT THE END. One very small bed, in pieces. They say there's no hurry. There is a bit of a hurry. Paid.\n\nAll for Pearlhaven."]},
		{"done": "tale:sea:asked", "who": "marlow", "clue": "Ask Marlow who the crates were for",
			"lines": ["They paid me in advance, you see. All of them. I had the money in this pocket. This one, here.",
				"I was a day's row off when the rain came. The boat went out from under me, and there was me, and one oar, and two ways to row. I could see where their lights had been. And I rowed the other way.",
				"I've been here for six years, and I've sold things to sailors every day of it. And I've never once asked any of them what happened to the people at Pearlhaven. I say, 'It's all in the past.' It's a very good thing to say. Everybody stops talking.",
				"Because as long as I don't ask, you see, they might all be all right."],
			"choices": [
				["\"You only had one oar, Marlow.\"", "...One oar. Yes. I leave that bit out, when I tell it to myself. I always give the fellow two."],
				["\"I'll go and look.\"", "Would you? I'd go. I've got my hat on, look. I've had my hat on for six years. ...You go. I'll stand here, and be busy."],
				["(Put the lid straight on the smallest one)", "That's the bed. It says 'this way up' on it, and you've... yes. You're holding it as if somebody was still waiting for it."]],
			"thanks": "Take them the rest of the way, would you? Only as far as the pier. I'd like it to say 'delivered', somewhere. Even if there's nobody there to sign."},
		{"done": "tale:sea:hung", "thing": "pier", "clue": "Take the crates to the pier at Pearlhaven, on the sandy island in the south-west", "hint": "E  Put the crates down, and hang up the bunting"},
		{"done": "tale:sea:slate", "thing": "slate", "clue": "There's writing on the slate by the door of the beach hut, beside the pier. Read it", "hint": "E  Read the slate",
			"page": ["In chalk, by the door of the hut", "NINE TRIPS TODAY.\n\n1st, the school, the teacher, and the school's hen.\n\n2nd and 3rd, the pier. Both sides.\n\n4th, Mrs Oriel. Wouldn't leave the piano. Left the piano.\n\n5th and 6th, the gardeners. Wet already.\n\n7th, the house at the end. All THREE of them!\n\n8th, went back for the cat. Cat had gone on the 2nd.\n\n9th, me.\n\nEverybody over to Long Stairs. Everybody dry, more or less.\n\nFinch still not in.\n\nFinch, if you read this: I hope you had the sense to turn round."]},
		{"done": "tale:sea:told", "who": "marlow", "clue": "Tell Marlow what it says on the slate",
			"lines": ["You've been. No, don't tell me. ...Tell me what the weather's like.",
				"Nine trips? In that tub? He could hardly get it round the bay on a... And the hen. He took the hen.",
				"Three of them. In the house on the end. So it came, then. In the middle of all that, it just went ahead and came.",
				"...He says what? About me? They were standing on that pier with the sea coming up through the boards, and they were worried about ME?",
				"'I hope that you had the sense to turn round.' Well, I did. I did have the sense. I've been ashamed of it for six years, and it's been written on a wall the whole time that it was the right thing to do."],
			"thanks": "Long Stairs. That's on the evening boat! I'll want a bigger bed. That one'll be six. ...Here, this was the gardeners'. Rose, and gold. They used to pour them on the coral by hand, down in the garden south of the pier, and people crossed three seas to look at it. I'd try it, if I were you. And I'm never saying that it's all in the past again. It isn't. It's at Long Stairs, with a hen.", "scene": true},
	],
	"wren_lost_colour": [
		{"done": "tale:wren:brought", "who": "wren", "parts": true, "clue": "Bring Wren the Sweet Elixir for her dye",
			"lines": ["You've GOT it! Stand back! Stand forward! In it goes, and... oh! Oh, look! Peach! It's the peachiest peach there's ever BEEN!",
				"...",
				"It's lovely. It isn't it.",
				"I was little when the star went out. It used to sit in the gap, over the mountain, and I'd look at it out of my cot. Everybody says that I can't possibly remember. And I've dyed forty ribbons, and not one of them's right, and I'm starting to think that everybody's right and I made it up.",
				"Could you ask them? Not from me. Don't say that it's from me. Just somebody who was big enough. What colour was it?"]},
		{"done": "tale:wren:asked", "clue": "Ask what colour the star was: %s", "each": {
			"orin": ["The colour? Blue. A very pale, cold blue, as if it had been washed too often. I've got it written down. I have it written down on every page.",
				"...That's odd. I was about to describe it to you, and I found that I was describing the ink.",
				"Take this, would you? It's my bookmark. I chose it to match, when I was ten. I'd trust it further than I'd trust me."],
			"barnaby": ["Yellow. Butter-yellow. Like a lamp that somebody's left on for you. Nell always said that. She'd say, 'There, they've left the light on, we can't be late.'",
				"Well. That's what Nell said. I don't know that I ever looked at it, lass. I was looking at Nell.",
				"That's off her apron. The string of it. I keep it in the till, with the good pennies. You have it. It's the right yellow. She'd have known."],
			"sorrel": ["Why? ...It isn't a trick question? Hm. People don't look at a thing that's always there. I had patients.",
				"Rose. It was rose. I used to come out on the step at two in the morning, when I'd done all that I could for somebody and it was only waiting. And there it'd be. It had a warm sort of edge.",
				"I never mentioned it. Here, it's the thread that I tie the jars with. I've always bought that one. I never asked myself why."]}},
		{"done": "tale:wren:plaited", "thing": "hat", "clue": "Take the three threads to the hat on Wren's counter", "hint": "E  Plait the three threads into one, and tie it round"},
		{"done": "tale:wren:home", "who": "wren", "clue": "Show Wren what the star looked like",
			"lines": ["What's that? That's blue. And that's yellow. And... they've all said something DIFFERENT? Nobody's got the same one?",
				"Orin's is cold. Barnaby's has got Nell in it. And that's Sorrel's? SORREL's got a pink one? She must never know that I know.",
				"...So nobody made it up. And nobody's got it wrong. It was just that everybody had a bit of it. And I've been trying to get the whole star out of one little ribbon, all by myself."],
			"choices": [
				["Yours isn't in it yet.", "Mine? But mine's only... I was in a COT! ...It goes in. It goes in, doesn't it? Shove up, you three. There. Peach. NOW look at it."],
				["You remembered it exactly right.", "I did! I DID, didn't I? For somebody who was looking through BARS! I'm putting the peach one in. Right in the middle. Where I was."],
				["(Put it on her head)", "Oh! ...It's warm. It isn't, it's a hat. But it is. Is my bit in? Wait. There. Now it's got everybody."]],
			"thanks": "I'm not selling it. It's going in the window, facing the gap. It's a lot, isn't it? It's FOUR COLOURS. Good. It was a lot of star.", "scene": true},
	],
	"juniper_facing": [
		{"done": "tale:juniper:planted", "thing": "bed", "parts": true, "clue": "Plant six Moonpetals along the front of Juniper's bed, facing the path", "hint": "E  Plant a Moonpetal, facing the path"},
		{"done": "tale:juniper:turned", "wait": true, "clue": "All six are in. Stand up, and brush the earth off your skirt"},
		{"done": "tale:juniper:sticks", "thing": "bed", "clue": "They were facing you a moment ago. Look closer", "hint": "E  Look at the little sticks beside them",
			"say": "A row of little sticks, with a scrap of rag on each. Somebody has been marking which way the flowers lean, year after year. Every one of them points the same way: north-east, at the mountain"},
		{"done": "tale:juniper:home", "who": "juniper", "clue": "Tell Juniper that they've turned round",
			"lines": ["You saw it. Good. ...I needed it to be somebody else's hands. I thought that it might be mine.",
				"I used to turn them back. Every morning, all of them. I thought that they weren't happy with me. And by the evening they'd be looking over my shoulder again.",
				"Flowers go to what's warm. It's all they know. There's no sun on that side. There's only the mountain.",
				"Your gran used to stand just there, with her shoes off. She never said what for. I put my hand on the ground sometimes, when it's quiet. I don't tell people what I think I feel. They'd ask me what it was."],
			"choices": [
				["I can feel it too.", "...Can you? You're not only being nice? No. You've gone quite still. That's what I do. Well, then. That's two of us. It's a good deal easier to be frightened of something in company."],
				["They aren't turning away from you.", "No? ...No. They'd have left, wouldn't they, if they minded. They grow. They're only looking at something. I do that, with people I like. I sit next to them, and look at something."],
				["(Take your shoes off, and stand beside her)", "...You'll get your feet cold. Oh. No. You won't, will you? It's the only bit of ground in Moonwell that never freezes. I've been wanting to show somebody that for so long."]],
			"thanks": "I shan't turn them round any more. They can look at whatever they like. If you ever find out what it is, tell me gently. And tell it that it's got six more.", "scene": true},
	],
	"garrick_lamps": [
		{"done": "tale:garrick:brought", "who": "garrick", "parts": true, "clue": "Bring Garrick the copper for his lamp",
			"lines": ["Good copper. That'll do nicely. ...Haven't got a pattern. Never drew one. I just did it, and he watched.",
				"There's one to copy, in town. Front of the tailor's. The crooked one. My dad held it up, and I was laughing.",
				"I'd fetch it myself. ...No. I wouldn't. I've had all morning. Lift it off, would you? It comes up, and then toward you."]},
		{"done": "tale:garrick:back", "thing": "bracket", "clue": "Lift the crooked copper lamp off its hook, on the front of Thimble & Thread", "hint": "E  Lift the crooked lamp off its hook",
			"page": ["Scratched on the back, where it goes against the wall", "Arm: me. Curl: the lad.\n\nIt does nothing. I have told him so.\n\nLEAVE IT ON."]},
		{"done": "tale:garrick:home", "who": "garrick", "clue": "Take the lamp up to Garrick, and show him the back of it",
			"lines": ["You got it down. Good. Hold that end, and I'll... What's on the back?",
				"...",
				"That's his hand. He'd only the one way of writing. As if it was for a crate.",
				"He said that curls don't hold weight. He said it all the way down the hill. And he'd put that on the back, first, before he ever hung it. And he never told me. He'd only have thought, 'Well, it's written down.'"],
			"choices": [
				["He liked it.", "He did, didn't he? ...All that time. He'd stop under it, going home. I thought he was looking to see if it was straight."],
				["You could write something on the new one.", "Could I? ...'Arm: me. Curl: me. Hand that held it: hers.' That's a long one, for me. I'll need to write small."],
				["(Hold the other end)", "...Aye. That's it. Up a bit. There's two ends to one of these. You forget that, when you've worked by yourself for a while. You start making everything short enough."]],
			"thanks": "There. It does nothing. It's nice. Hang it by your door, so I can see it from the road. The old one's going back up where it was. Crooked. I'll do that one myself."},
	],
	"fennick_music_box": [
		{"done": "tale:fennick:lens", "who": "fennick", "parts": true, "clue": "Bring Fennick a Singing Lens for his box",
			"lines": ["It's HERE! Give it here! No, you do it, I'm shaking! In it goes, and I hum at it, like THIS, and...",
				"...Nothing. It isn't doing anything. It's just sitting there with its ears open.",
				"Perhaps it's shy. I'll leave it on the bench tonight, with the lid up. I'll be working, but it won't mind. Will it? Come back in the morning! Bring a bucket!"]},
		{"done": "tale:fennick:night", "wait": true, "clue": "The box is on Fennick's bench, listening. It might have something to say in the morning"},
		{"done": "tale:fennick:home", "who": "fennick", "clue": "Hear what Fennick's box heard in the night",
			"lines": ["Shh! Come in! It's got something on it! And I didn't put it there! Listen. There's the hammer, that's me. There's me dropping the hammer. And then... there. Hear that?",
				"Somebody's humming. Ever so quietly. For HOURS. It's lovely, it goes along with the little ticking noises, as if it was keeping them company.",
				"There was nobody in here but me! I'd have noticed! I'm not quiet, I've never been quiet, my sister's little one puts his hands over his ears when I say good MORNING. So who IS it?"],
			"choices": [
				["It's you, Fennick.", "It isn't. It can't... play it again. ...That's my 'nearly got it'. I do say that. That's ME? I do that? Every night? And nobody ever TOLD me?"],
				["Listen first.", "That's what your gran used to... Listen first, Fennick, then hammer. I always thought she meant to the machines. ...Oh. That's my cough. That's me. I sound NICE."],
				["(Hold it up to his ear)", "...It's got the kettle in it. It's got my stool. Whoever it is, they're sitting on my... Oh. ...Oh. So that's what I'm like when there's nobody to be loud for."]],
			"thanks": "You have it. No, go on. I know where to find some more of that now. I've only got to stop, and it's THERE. Wind it up when it's dark. It doesn't mind the dark. Apparently I don't either."},
	],
	"odile_moonsilver": [
		{"done": "tale:odile:bars", "who": "odile", "parts": true, "clue": "Bring Odile two bars of Moonsilver",
			"lines": ["Lay them on the velvet. ...Look at that. It isn't shining, it's only paying attention.",
				"I've a drawing for it. I've several. And I have been sitting in front of you for some time, darling, and I'm afraid I have to tell you something that's never happened to me before. I can't see it.",
				"Anybody else, I look up once, and there they are, dressed. But I look at you, and I only see my friend. It's extremely inconvenient.",
				"So I shall do what I ought to have done with all of them. What would YOU like?"],
			"choices": [
				["Something that people notice.", "Good. Say it again, with your chin up. ...There. That's the pattern. I only had to draw round it."],
				["Something that only I know about.", "Then the best of it goes on the inside, against your hair, where there's nobody to have an opinion. I've always wanted to make one of those."],
				["I don't know yet.", "Thank you. That's the first honest measurement that anybody has ever given me. I'll leave it room. It can find out along with you."]]},
		{"done": "tale:odile:evening", "wait": true, "clue": "Odile has shut the door, and is having an evening without interruptions. Call in tomorrow"},
		{"done": "tale:odile:crowned", "who": "odile", "clue": "Odile has something to show you",
			"lines": ["Stand still. No, stand as you like. ...There.",
				"I wouldn't change a thing, and I've been trying to for a full minute.",
				"My mother dressed queens. She'd have asked where you meant to wear it, and to meet whom. I had that all ready to say. It's habit, it comes up like hiccups. And then I thought: she told me what she'd like, and I made it, and she likes it. There isn't any more to it than that. There never was."],
			"thanks": "It says something on the inside of the band, by the way. It's very small. It says, 'She was asked.' Wear it to something important. Wear it to buy bread."},
	],
	"wren_pearl_hat": [
		{"done": "tale:wren:pearls", "who": "wren", "parts": true, "clue": "Bring Wren the pearls and the silk",
			"lines": ["PEARLS! They're cold! They're so cold! And the silk, and I've got the wire, and I know just how it... goes...",
				"I don't, though. I don't know how it goes. In the dream I'm always at the bottom, looking up, and I wake up just before I see it.",
				"Can I tell you something? You're not to say it's sweet. I can't swim. I've never been in further than my ankles. I'm making a hat for the sea, and I've only ever seen the LID.",
				"You've been, though. You've been right down. What's it look like, if you look UP?"],
			"choices": [
				["Like a moon that's come undone.", "Undone! All in bits, and every bit still thinks that it's the moon! Don't say any more! Don't MOVE! Where's my pad?"],
				["Quiet. As if somebody had said 'shh', kindly.", "Quiet! I'd never have... I'd have put a BELL on it. ...I've never made a quiet hat. I didn't know that I was allowed one. Where's my pad?"],
				["(Take her hand, and make the light with your fingers)", "...Oh. It goes along you. It doesn't stay on anything. It just goes along, like it's looking for its place in a book. Do it again. Slower. Where's my pad?"]]},
		{"done": "tale:wren:slept", "wait": true, "clue": "Wren has put the lamp out, to see if she'll dream it. Look in tomorrow"},
		{"done": "tale:wren:crowned", "who": "wren", "clue": "See whether Wren had the dream",
			"lines": ["Don't look yet. Don't look. ...I had it again! I was at the bottom! And I looked up, and I didn't wake up, and it was YOU. You were on your way down with the lamp. You were WEARING it.",
				"So that's why I could never see it. I'd been trying to dream it on me.",
				"And this morning I went down to the water, before anybody was about. I went in up to my KNEES. I said, 'I've done your hat.' It went over my feet twice, and I think that means yes."],
			"thanks": "There! It isn't really a hat, is it? It's what the sea wears when it's going out. I kept nothing back, not one pearl. It's yours. It wouldn't look at anybody else."},
	],
	"fennick_cable_car": [
		{"done": "tale:cable:brought", "who": "fennick", "parts": true, "clue": "Bring Fennick what the cable car wants",
			"lines": ["Eight planks! And something to drink! One's for the wheel, and one's for the encourager. That's me.",
				"The floor's gone soft, that's all that's wrong, and the cable's hopped off, and the grease has turned to CHEESE. I could have done it any afternoon. I kept on meaning to.",
				"You have a look under the bench, would you, while I do the wheel? The lower station, up behind the fields. There's something wedged. It rattles. I don't like a rattle that I didn't make."]},
		{"done": "tale:cable:basket", "thing": "bench", "clue": "Look under the bench of the old cable car, up behind the fields, north of the town", "hint": "E  See what's wedged under the bench",
			"page": ["Tied to the handle of a basket", "SUNDAYS. For the abbey.\n\nBread. Onions. Lamp oil. Pie (Barnaby).\n\nBowls come back washed.\n\nFor nine.\n\nThe nine has been crossed out. Somebody has put eight. Then seven.\n\nIt goes on down the label, in different hands, each a little smaller.\n\nThe last one says:\n\n1"]},
		{"done": "tale:cable:home", "who": "fennick", "clue": "Tell Fennick what the rattle was",
			"lines": ["Got it? What was it? Was it a spanner? I'm missing a... It's a basket.",
				"...One.",
				"I thought that it was only a wheel. I walked past it, all those years, and I thought, 'Poor old thing, I'll do that when I've got an afternoon.' And there was somebody at the other end of it.",
				"It's not that anybody meant it. Everybody thought that somebody else was taking up the bread."],
			"choices": [
				["Then let's take up the bread.", "Yes. Yes! Today! It isn't even Sunday! It can be Sunday if we SAY so! Where's Barnaby? BARNABY! We want a PIE!"],
				["You're mending it now.", "I am, aren't I? ...I'm going to do it properly. No bangs. I want it to go up so quietly that the first thing they hear is somebody knocking."],
				["(Cross out the 1, and write 2)", "...That's you. You're going up to eat it with them. Is there room? Put a three. No, I'll do it, you've got the pencil, just... there. Three."]],
			"thanks": "Hold on to your hat! ...It MOVED! Up! AND down! In that order! Sit on the bench side, the other side's all view. And there's a hook under it now. For the basket.", "scene": true},
	],
}
## What Pim says when the Sweet Elixir comes, and there are thirty cups out.
const CUPS := {
	"lines": ["You came! And you brought it! Oh, sit down, sit down, you're the first one. You can have any cup you like, there's... there's quite a choice.",
		"It's thirty. I always put out thirty. That's how many used to come, when Gran had the counter. I know it's silly. It takes me ages to dry them, and they aren't even wet.",
		"It's only that if somebody did come back, and there wasn't one out for them... I couldn't bear that. So I put them out. The oven gets a bit tired. But I don't mind."],
	"choices": [
		["Can this one be mine?", "Yours? Like, always? With your own hook? ...Nobody's had their own hook since I was little. Yes. Yes! I'll paint a hat on it."],
		["I'll help you to put them out tomorrow.", "Oh. You don't have to... I always say that, don't I? I say it before anybody's finished asking. Yes, please. I'd like that. I do the big ones first."],
		["(Fill two, and give her one)", "That's for... for me? I've never had one. I've been pouring them for six years, and I've never sat down and had one. It's good! It's really good! Is that what it TASTES like?"]],
	"thanks": "There. That's five today, with you, and one of the others was a duck. I'm counting the duck. Come any morning. There'll be one out for you."}
const FLOWER_AT := Vector3(-40.0, 0, -113.0)
const MOUNTAIN := Vector2(88, -338)
const CUP_COUNT := 30
const USED := [4, 6, 8, 11, 14, 17, 21, 25, 30]      # of the thirty, after so many chapters

static var _place := {}          # where a thing stands, by name

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var _busy := false
var _game := 0                   # which game this is: what was begun in the one before doesn't end in this one
var _moves: Array[Tween] = []
var _look := 0.0
var _days := {}                  # since when something has been waited for
var _seen_away := 0.0
var _ears := {}
var _gown: Node3D
var _cloth: ShaderMaterial
var _vat: Node3D
var _hat: Node3D
var _plait: Node3D
var _hanks := {}
var _crate: Node3D
var _bottles: Array[Node3D] = []
var _petals: Array[Node3D] = []
var _bed_light: OmniLight3D
var _cups_up: MultiMeshInstance3D
var _cups_down: MultiMeshInstance3D
var _tea: MultiMeshInstance3D
var _gown_ticket: Node3D
var _hat_ticket: Node3D
var _pole: Node3D
var _bracket: Node3D
var _sea_crates: Array[Node3D] = []        # by the stall, and then on the pier
var _landed: Array[Node3D] = []
var _season: Node3D
var _on_show := {}               # what has gone to the window: "gown", "hat"


# ---- what is known ----

static func _has(flag: String) -> bool:
	return StoryState.has_flag(flag)


static func _done(step: Dictionary) -> bool:
	return _has(step.done)


## Where one of them has got to: the first step that isn't done, or {}.
static func step(id: String) -> Dictionary:
	if not Quests.is_active(id):
		return {}
	for one: Dictionary in TALES[id]:
		if not _done(one):
			return one
	return {}


static func _heard_flag(id: String, who: String) -> String:
	return "tale:%s:%s" % [Quests.QUESTS[id].giver, who]


## What is still to be handed over, now: {} when it has been.
static func need(id: String) -> Dictionary:
	var at := step(id)
	if not at.has("parts"):
		return {}
	var parts: Dictionary = Quests.QUESTS[id].parts
	if at.has("thing"):         # one at a time, with one's own hands
		var item: String = parts.keys()[0]
		return {item: int(parts[item]) - planted()}
	return parts


static func planted() -> int:
	var n := 0
	while _has("tale:juniper:petal%d" % (n + 1)):
		n += 1
	return n


## Which of them this one has something to say about, or "".
static func word(who: String) -> String:
	for id: String in TALES:
		var at := step(id)
		if at.get("who", "") == who and Factory.bag_missing(need(id)).is_empty():
			return id
		if at.has("each") and at.each.has(who) and not _has(_heard_flag(id, who)):
			return id
	return ""


static func lines(who: String) -> Array:
	var at := step(word(who))
	if at.has("each"):
		return at.each[who]
	return at.lines + [at.thanks] if at.has("thanks") and not at.has("choices") else at.lines


static func choices(who: String) -> Array:
	return step(word(who)).get("choices", [])


static func clue(id: String) -> String:
	var at := step(id)
	if at.has("each"):
		var left: Array = at.each.keys().filter(func(who: String) -> bool: return not _has(_heard_flag(id, who))).map(func(who: String) -> String: return Onward.first_name(who))
		return at.clue % (" or ".join(left) if left.size() < 3 else "Orin, Barnaby or Sorrel")
	var parts := need(id)
	var got: Array = parts.keys().map(func(item: String) -> String: return "%d/%d %s" % [mini(Factory.totals.get(item, 0), parts[item]), parts[item], Factory.ITEMS[item].name])
	return at.get("clue", "") + (": " + ", ".join(got) if not got.is_empty() else "")


static func target(id: String, from: Vector3) -> Vector3:
	var at := step(id)
	if at.has("thing"):
		return _place.get(at.thing, Vector3.INF)
	var who: Array = [at.who] if at.has("who") else at.get("each", {}).keys().filter(func(one: String) -> bool: return not _has(_heard_flag(id, one)))
	var best := Vector3.INF
	for one: String in who:
		var there: Vector3 = Town.place(Town.scheduled(one)[0])[0]
		if there.distance_to(from) < best.distance_to(from):
			best = there
	return best


## They have said it, and she has answered with the `n`th of the choices, or with none of them.
func heard(who: String, n := -1) -> void:
	var id := word(who)
	var at := step(id)
	Town.spoke(who)
	if at.has("each"):
		StoryState.set_flag(_heard_flag(id, who))
		if at.each.keys().all(func(one: String) -> bool: return _has(_heard_flag(id, one))):
			StoryState.set_flag(at.done)
		_refresh()
		return
	if at.has("parts"):
		Factory.spend(need(id))
	if n >= 0:
		StoryState.set_flag("%s:%d" % [at.done, n])
	StoryState.set_flag(at.done)
	if step(id).is_empty():
		Quests.deliver(id)
	if at.has("scene"):
		talks._after = _show.bind(id)
	_refresh()


# ---- what E does ----

func hint(what: String) -> String:
	if what == "cups":
		return "E  Look at the cups"
	for id: String in TALES:
		var at := step(id)
		if at.get("thing", "") == what:
			if Factory.bag_missing(need(id)).has("moonpetal") and int(Factory.totals.get("moonpetal", 0)) == 0:
				return "It wants a Moonpetal here. They grow in the meadow"
			return at.hint
	return {"gown": "Odile's. It isn't for sale" if _on_show.has("gown") else "A white dress, on the last stand. It has never been sold", "hat": "Four colours, in one ribbon. It isn't for sale" if _on_show.has("hat") else "A hat with no ribbon yet",
		"crate": "A crate, with five dents in the straw", "slate": "NINE TRIPS TODAY, it says. All the way down, in chalk", "bed": "Six Moonpetals, all looking at the mountain", "bracket": "A copper lamp with a curl on it. It's crooked. Somebody was laughing"}.get(what, "")


func use(what: String) -> void:
	if _busy:
		return
	if what == "cups":
		StoryState.set_flag("tale:pim:cups")
		var n := used()
		build.say("Thirty cups, washed and dried. %s" % ("Every single one of them has been used this morning" if n >= CUP_COUNT else "%d of them have been used this morning" % n))
		return
	for id: String in TALES:
		var at := step(id)
		if at.get("thing", "") != what:
			continue
		if at.has("page"):
			StoryState.set_flag(at.done)
			main._page_panel.open(at.page)
		elif at.has("say"):
			StoryState.set_flag(at.done)
			build.say(at.say)
			build._message_timer = 12.0
		else:
			call({"gown": "_dye", "crate": "_pack", "hat": "_tie", "bed": "_plant", "pier": "_hang"}[what])
		_refresh()
		return


## Another game has been opened. What was in the middle of happening isn't, there.
func start_over() -> void:
	_game += 1
	for tw in _moves:
		tw.kill()
	_moves.clear()
	_busy = false
	_days.clear()
	_seen_away = 0.0
	_vat.visible = false
	for one in _petals:
		one.remove_meta("turned")
	if planted() >= _petals.size():
		StoryState.set_flag("tale:juniper:planted")
	_refresh()


## The hem goes down into the blue, and the blue comes up it.
func _dye() -> void:
	_busy = true
	player.cast(_place.gown, "gather")
	_vat.visible = true
	Sound.at("pour", _place.gown, -6.0)
	build.say("Down it goes. For a moment nothing happens at all")
	var tw := create_tween()
	_moves = [tw]
	tw.tween_property(_vat, "scale", Vector3.ONE, 0.8).from(Vector3(0.05, 1, 0.05)).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		Sound.at("swell", _place.gown, -10.0)
		build.say("And then the blue goes up it by itself, fold after fold, as if it had been wanting to"))
	tw.tween_method(func(v: float) -> void: _cloth.set_shader_parameter("up", v), -0.15, 1.6, 5.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		Sound.at("made", _place.gown, -10.0)
		player._light._burst(_place.gown + Vector3(0, 0.6, 0), Color("a9c4ff"), 26, 0.5, 1.6, Vector3(0, 0.25, 0), 0.05))
	tw.tween_property(_vat, "scale", Vector3(0.05, 1, 0.05), 0.8)
	tw.tween_callback(func() -> void:
		_busy = false
		StoryState.set_flag("tale:odile:dyed")
		build.say("It's the colour that a white thing goes under a full moon. And there's a corner of paper sticking out of the collar")
		_refresh())


func _pack() -> void:
	_busy = true
	_moves.clear()
	player.cast(_place.crate, "gather")
	for k in _bottles.size():
		var b := _bottles[k]
		var home: Vector3 = b.get_meta("home")
		b.visible = true
		b.position = home + Vector3(0, 0.55, 0)
		b.scale = Vector3.ONE * 0.01
		var tw := b.create_tween()
		_moves.append(tw)
		tw.tween_interval(0.35 * k)
		tw.tween_property(b, "scale", Vector3.ONE, 0.2)
		tw.tween_property(b, "position", home, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(Sound.at.bind("glass", _place.crate, -16.0))
	var game := _game
	await get_tree().create_timer(2.6).timeout
	if game != _game:
		return
	_busy = false
	StoryState.set_flag("tale:marlow:packed")
	build.say("They fit as if they'd been there before. The dents are old. And there's a bit of paper down the side, in the straw")
	_refresh()


## One after another out of her bag, and then the first of them opens, and the season comes up along the posts.
func _hang() -> void:
	_busy = true
	_moves.clear()
	player.cast(_place.pier, "gather")
	for k in _landed.size():
		var one := _landed[k]
		one.visible = true
		one.scale = Vector3.ONE * 0.01
		var tw := one.create_tween()
		_moves.append(tw)
		tw.tween_interval(0.32 * k)
		tw.tween_property(one, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(Sound.at.bind("step_wood_1", _place.pier, -8.0))
	var game := _game
	await get_tree().create_timer(2.4).timeout
	if game != _game:
		return
	var cloth: Node3D = _season.get_child(0)
	cloth.visible = true
	cloth.scale = Vector3(1, 0.02, 1)
	var up := cloth.create_tween()
	_moves.append(up)
	up.tween_property(cloth, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.at("silk", _place.pier, -4.0)
	player._light._burst(_place.pier + Vector3(0, 1.6, 0), Color("ffe0b0"), 30, 2.4, 1.8, Vector3(0, 0.3, 0), 0.05)
	build.say("Forty yards, up one side and down the other. The wind has a look at it, and likes it")
	await get_tree().create_timer(2.2).timeout
	if game != _game:
		return
	_busy = false
	StoryState.set_flag("tale:sea:hung")
	build.say("There's a slate by the door of the hut, with writing on it")
	_refresh()


func _tie() -> void:
	_busy = true
	_moves.clear()
	player.cast(_place.hat, "gather")
	Sound.at("silk", _place.hat, -8.0)
	build.say("Over, and under. The blue, and the yellow, and the rose")
	var over: Vector3 = _place.hat + Vector3(0, 0.34, 0)
	for who: String in _hanks:
		var h: Node3D = _hanks[who]
		var from := h.global_position
		var tw := h.create_tween()
		_moves.append(tw)
		tw.tween_method(func(t: float) -> void:
			var a := t * TAU * 2.0 + _hanks.keys().find(who) * TAU / 3.0
			h.global_position = from.lerp(over + Vector3(cos(a), 0, sin(a)) * 0.16 * (1.0 - t * 0.6), smoothstep(0.0, 0.35, t))
			h.scale = Vector3.ONE * (1.0 - smoothstep(0.75, 1.0, t) * 0.99), 0.0, 1.0, 3.2)
	var game := _game
	await get_tree().create_timer(3.0).timeout
	if game != _game:
		return
	_plait.visible = true
	_plait.scale = Vector3.ONE * 1.25
	_plait.create_tween().tween_property(_plait, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.at("made", _place.hat, -8.0)
	player._light._burst(over - Vector3(0, 0.15, 0), Color("ffd9b0"), 22, 0.3, 1.4, Vector3(0, 0.2, 0), 0.04)
	await get_tree().create_timer(0.7).timeout
	if game != _game:
		return
	_busy = false
	StoryState.set_flag("tale:wren:plaited")
	build.say("None of them is the right colour. All of them together, with your eyes half shut, is a star")
	_refresh()


func _plant() -> void:
	if int(Factory.totals.get("moonpetal", 0)) < 1 or planted() >= _petals.size():
		return
	_busy = true
	Factory.spend({"moonpetal": 1})
	var n := planted()
	var one := _petals[n]
	player.cast(one.global_position, "gather")
	one.rotation.y = 0.0
	one.visible = true
	one.scale = Vector3(1, 0.02, 1)
	one.create_tween().tween_property(one, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.at("rustle", one.global_position, -6.0)
	StoryState.set_flag("tale:juniper:petal%d" % (n + 1))
	if n + 1 >= _petals.size():      # both at once: she may save and quit before the flower is up
		StoryState.set_flag("tale:juniper:planted")
	var game := _game
	await get_tree().create_timer(0.8).timeout
	if game != _game:
		return
	_busy = false
	if n + 1 >= _petals.size():
		_seen_away = 0.0
		build.say("Six, in a row, all looking at you. You've got earth on your skirt")
	_refresh()


## Nobody sees them do it. She looks away, and looks back.
func _turn(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or player.global_position.distance_to(_place.bed) > 60.0:
		return
	var seen := cam.is_position_in_frustum(_petals[2].global_position) or cam.is_position_in_frustum(_petals[4].global_position)
	if _petals[0].get_meta("turned", false):
		if seen:
			StoryState.set_flag("tale:juniper:turned")
			Sound.at("breath", _place.bed, -8.0)
			build.say("They've turned round. All six of them. You only looked away for a moment")
			_refresh()
		return
	_seen_away += delta if not seen else delta * 0.12      # they don't wait for ever, if she won't look away
	if _seen_away > 0.7:
		for one in _petals:
			one.set_meta("turned", true)
			if seen:
				one.create_tween().tween_property(one, "rotation:y", _toward(one), 2.4).set_trans(Tween.TRANS_SINE)
			else:
				one.rotation.y = _toward(one)


## A model looks along +Z here (-Y in Blender): turned to the mountain, or to wherever it pleases once the story is told.
func _toward(one: Node3D) -> float:
	if _has("chapter_8"):
		return _petals.find(one) * 2.4 + 0.4
	var to := MOUNTAIN - Vector2(one.global_position.x, one.global_position.z)
	return atan2(to.x, to.y) + 0.05 * sin(_petals.find(one) * 2.0)


# ---- what's seen of it, once it's told ----

func _show(id: String) -> void:
	main._scene.kept = ""
	main._scene.score = "cine_tender"
	_busy = true
	main._scene.ended.connect(func() -> void:
		_busy = false
		_refresh(), CONNECT_ONE_SHOT)
	main._scene.play(shots(id))


func shots(id: String) -> Array:
	match id:
		"odile_blue_hem":
			var old: Vector3 = _in("tailor", BACK, 0.0)
			var out: Vector3 = Town.door("tailor")[1]
			var side := out.cross(Vector3.UP)
			var street: Vector3 = Town.door("tailor")[0] + out * 5.0
			var glass: Vector3 = _in("tailor", WINDOW, 0.0)
			var plaza := Town.PLAZA
			return [
				{"from": old + out * 1.9 + side * 0.5 + Vector3(0, 1.45, 0), "to": old + out * 1.5 + side * 0.3 + Vector3(0, 1.40, 0), "look": old + Vector3(0, 1.0, 0), "time": 6.0, "fov": 44.0,
					"text": "She turned the sign round. It took her three goes to find the word 'Closed'. She'd never needed it.", "at": 4.9, "act": func() -> void: _gown.visible = false},
				{"from": old + out * 1.5 + side * 0.3 + Vector3(0, 1.40, 0), "to": old + out * 1.35 + side * 0.25 + Vector3(0, 1.38, 0), "look": old + Vector3(0, 1.0, 0), "time": 6.5, "fov": 42.0,
					"text": "And then the last stand at the back had nothing on it, for the first time since anybody could remember."},
				{"from": street + Vector3(0, 2.0, 0) + side * 2.5, "to": street + Vector3(0, 2.3, 0) + side * 3.5 + out * 1.5, "look": Town.door("tailor")[0] + Vector3(0, 1.6, 0), "time": 8.0, "fov": 46.0, "at": 0.2,
					"act": func() -> void: Sound.at("shop_bell", Town.door("tailor")[0] + Vector3(0, 2.2, 0), -10.0),
					"text": "She went home the long way round, past everybody's windows, in the blue. She didn't look in one of them to see if it was straight."},
				{"from": plaza + Vector3(9, 5.6, 9), "to": plaza + Vector3(6.5, 5.0, 10), "look": plaza + Vector3(0, 1.4, 0), "time": 5.6, "fov": 50.0,
					"text": "Barnaby stood up. He didn't know why. He said that it just seemed like the thing to do."},
				{"from": glass - out * 2.7 + side * 1.2 + Vector3(0, 1.45, 0), "to": glass - out * 2.1 + side * 0.9 + Vector3(0, 1.35, 0), "look": glass + Vector3(0, 0.90, 0), "time": 6.4, "fov": 40.0, "at": 0.0, "act": _put_on_show.bind("gown"),
					"text": "In the daytime it stands in the front window. The ticket says, 'Not for sale. Mine.'"},
			]
		"marlow_unsigned":
			var stall: Vector3 = Town.place("stall:0")[0]
			var look: Vector3 = Town.place("stall:0")[1]
			var side := look.cross(Vector3.UP)
			return [
				{"from": stall + look * 3.4 + side * 1.2 + Vector3(0, 1.6, 0), "to": stall + look * 2.7 + side * 0.8 + Vector3(0, 1.5, 0), "look": stall + Vector3(0, 1.3, 0), "time": 7.5, "fov": 42.0,
					"text": "Marlow Finch had a queue that morning. He kept it waiting while he wrote a letter, and he didn't charge anybody for the time."},
				{"from": _place.crate + look * 1.5 + side * 0.5 + Vector3(0, 1.15, 0), "to": _place.crate + look * 1.1 + side * 0.3 + Vector3(0, 0.95, 0), "look": _place.crate + Vector3(0, 0.12, 0), "time": 7.0, "fov": 38.0,
					"text": "There's a new list in the crate now. It's got the names on it. Somebody has drawn a small chair beside each of them."},
			]
		"marlow_lost_goods":
			var stall: Vector3 = Town.place("stall:0")[0]
			var look: Vector3 = Town.place("stall:0")[1]
			var side := look.cross(Vector3.UP)
			var pier: Transform3D = pier_at()
			return [
				{"from": stall + look * 3.4 - side * 1.0 + Vector3(0, 1.6, 0), "to": stall + look * 2.8 - side * 0.7 + Vector3(0, 1.5, 0), "look": stall + Vector3(0, 1.3, 0), "time": 8.0, "fov": 42.0,
					"text": "Four crates went on the evening boat. On the smallest one he wrote, 'Sorry I'm late. You'll have grown out of this. Tell me how tall.'"},
				{"from": pier * Vector3(5.5, 2.6, 17.0), "to": pier * Vector3(4.0, 2.2, 15.5), "look": pier * Vector3(0, 1.6, 5.0), "time": 9.5, "fov": 48.0, "at": 0.2, "act": func() -> void: Sound.play("sea_bell", -16.0),
					"text": "And at Pearlhaven, on a pier with nobody on it, forty yards of bunting went up and down in the wind. It was six years late for the first day of the season."},
				{"from": pier * Vector3(2.6, 1.7, 1.5), "to": pier * Vector3(1.6, 1.8, 1.0), "look": pier * Vector3(0, 1.9, 12.0), "time": 6.0, "fov": 50.0,
					"text": "Somebody had better be there for the next one."},
			]
		"wren_lost_colour":
			var out: Vector3 = Town.door("hats")[1]
			var side := out.cross(Vector3.UP)
			var glass := _in("hats", HAT_WINDOW, 0.0)
			var gap := Vector3(20, 128, -330)
			return [
				{"from": glass - out * 0.75 - side * 1.7 + Vector3(0, 1.72, 0), "to": glass - out * 0.55 - side * 1.25 + Vector3(0, 1.60, 0), "look": glass + Vector3(0, 1.32, 0), "time": 6.0, "fov": 38.0, "at": 0.0, "act": _put_on_show.bind("hat"),
					"text": "She put it in the window, and turned it until it faced the gap over the mountain."},
				{"from": Town.PLAZA + Vector3(2, 6.0, 16), "to": Town.PLAZA + Vector3(1, 7.0, 13), "look": gap, "time": 7.5, "fov": 44.0,
					"text": "Orin came by, and stopped. Then Barnaby did. They didn't say anything to one another. They both had their heads on one side."},
				{"from": glass - out * 0.5 + side * 1.2 + Vector3(0, 1.62, 0), "to": glass - out * 0.45 + side * 0.9 + Vector3(0, 1.55, 0), "look": glass + Vector3(0, 1.34, 0), "time": 5.8, "fov": 36.0,
					"text": "Sorrel only walked past. But she walked past four times."},
			]
		"fennick_cable_car":
			var low: Vector3 = _place.bench
			var way := (Vector3(CableCar.HIGH.x, 0, CableCar.HIGH.z) - Vector3(low.x, 0, low.z)).normalized()
			var side := way.cross(Vector3.UP)
			var top := CableCar.HIGH
			return [
				{"from": low - way * 7.0 + side * 4.0 + Vector3(0, 2.2, 0), "to": low - way * 8.5 + side * 4.5 + Vector3(0, 2.6, 0), "look": low + Vector3(0, 2.6, 0), "time": 6.0, "fov": 50.0,
					"text": "It was a Tuesday. They put a loaf in the basket, and a pie, and Barnaby wrote 'Sunday' on it himself."},
				{"from": top - way * 13.0 + side * 6.0 + Vector3(0, 3.0, 0), "to": top - way * 11.0 + side * 5.0 + Vector3(0, 2.4, 0), "look": top + Vector3(0, 2.0, 0), "time": 6.2, "fov": 48.0, "at": 0.6, "act": func() -> void: Sound.play("hand_bell", -16.0),
					"text": "And a long way up, where the snow is, somebody who had stopped listening for it heard a bell."},
			]
	var bed: Vector3 = _place.bed
	var hill := Vector3(MOUNTAIN.x, 110.0, MOUNTAIN.y)
	var way := (Vector3(hill.x, 0, hill.z) - Vector3(bed.x, 0, bed.z)).normalized()
	return [
		{"from": bed - way * 1.9 + Vector3(0, 1.0, 0), "to": bed - way * 1.5 + Vector3(0, 0.75, 0), "look": bed + Vector3(0, 0.3, 0), "time": 5.6, "fov": 44.0,
			"text": "Juniper pulled up all the little sticks, that evening, and made a very small fire of them."},
		{"from": bed - way * 1.5 + Vector3(0, 0.55, 0), "to": bed - way * 1.7 + Vector3(0, 0.70, 0), "look": bed + way * 30.0 + Vector3(0, 7.5, 0), "time": 7.5, "fov": 56.0, "at": 0.4, "act": func() -> void: Sound.play("breath", -14.0),
			"text": "She said good night to every flower by its name. And then, because it would have been rude not to, she said it to the mountain."},
	]


func _put_on_show(what: String) -> void:
	_on_show[what] = true
	_gown.visible = true
	_dress()


# ---- what there is to see ----

const BACK := Vector2(-0.55, 2.55)           # metres to the side and back from the middle, as Town._in_shop has it
const WINDOW := Vector2(2.0, -3.05)
const HAT_ON := Vector2(2.18, 1.05)
const HAT_WINDOW := Vector2(2.0, -3.25)


func _in(shop: String, at: Vector2, up: float) -> Vector3:
	return Town._in_shop(shop, at.x, at.y) + Vector3(0, up, 0)


func _ready() -> void:
	var out: Vector3 = Town.door("tailor")[1]
	_gown = _group(_in("tailor", BACK, 0.03), atan2(out.x, out.z))
	_model("tale_stand", _gown, ShopInteriors.LAMPLIT)
	_model("tale_sash", _gown, ShopInteriors.LAMPLIT)
	_cloth = _dye_cloth()
	var gown := _model("tale_gown", _gown, ShopInteriors.LAMPLIT)
	for mi: MeshInstance3D in gown.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _cloth
	Solid.wrap(_gown)
	_vat = Palette.cyl(0.62, 0.62, 0.02, Color("6f8fe6"), Vector3(0, 0.02, 0), true, 48)
	(_vat as MeshInstance3D).layers = ShopInteriors.LAMPLIT
	_vat.visible = false
	_gown.add_child(_vat)
	_gown_ticket = _ticket(_gown, Vector3(0.30, 0.0, -0.52), "Not for sale.\nMine.")
	_ears.gown = _ear("gown", _gown, Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 0.9))

	var hats: Vector3 = Town.door("hats")[1]
	_hat = _group(_in("hats", HAT_ON, 0.985), atan2(hats.x, hats.z))
	_model("tale_hat", _hat, ShopInteriors.LAMPLIT)
	_plait = _model("tale_plait", _hat, ShopInteriors.LAMPLIT)
	_pole = _model("tale_pole", _hat, ShopInteriors.LAMPLIT)
	_pole.position.y = -1.16
	_hat_ticket = _ticket(_hat, Vector3(0.0, -0.36, -0.03), "The star.\n(everybody's)")
	var n := 0
	for who: String in {"orin": 0, "barnaby": 0, "sorrel": 0}:
		var h := _group(_hat.position + _hat.basis * Vector3(-0.30 - 0.105 * n, 0, 0.02 + 0.03 * (n % 2)), n * 1.3)
		_model("tale_hank_" + ["blue", "butter", "rose"][n], h, ShopInteriors.LAMPLIT)
		_hanks[who] = h
		n += 1
	_ears.hat = _ear("hat", _hat, Vector3(-0.12, 0.12, 0), Vector3(0.95, 0.35, 0.6))

	var front: Array = Town.door("tailor")
	_bracket = DecorView.model("copper_lamp")
	add_child(_bracket)
	_bracket.position = _in("tailor", Vector2(0.35, -4.12), 2.05)
	_bracket.rotation = Vector3(0, atan2(front[1].x, front[1].z), 0.13)
	_ears.bracket = _ear("bracket", _bracket, Vector3(0, 0, 0.15), Vector3(0.5, 0.8, 0.5))
	var low := Vector3(CableCar.LOW.x, Island.height(CableCar.LOW.x, CableCar.LOW.y) + 0.1, CableCar.LOW.y)
	var bench := _group(low, atan2(CableCar.LOW.x - CableCar.HIGH.x, CableCar.LOW.y - CableCar.HIGH.z))
	_ears.bench = _ear("bench", bench, Vector3(0.62, 0.35, 0), Vector3(0.75, 0.75, 2.4))

	var stall: Array = Town.place("stall:0")
	var beside: Vector3 = stall[0] + stall[1].cross(Vector3.UP) * 2.25
	beside = Town._with_surface(beside)
	_crate = _group(beside, atan2(stall[1].x, stall[1].z) + 0.18)
	_model("tale_crate", _crate, 1, true)
	for at: Vector2 in [Vector2(-0.16, -0.055), Vector2(0.0, -0.065), Vector2(0.16, -0.05), Vector2(-0.085, 0.065), Vector2(0.085, 0.07)]:
		var b := Node3D.new()
		_crate.add_child(b)
		b.position = Vector3(at.x, 0.082, -at.y)
		b.set_meta("home", b.position)
		_model("tale_bottle", b, 1)
		_bottles.append(b)
	_ears.crate = _ear("crate", _crate, Vector3(0, 0.2, 0), Vector3(0.75, 0.5, 0.6))

	var left: Vector3 = Town._with_surface(stall[0] - stall[1].cross(Vector3.UP) * 2.75)
	var pile := _group(left, atan2(stall[1].x, stall[1].z) - 0.12)
	var pier := pier_at()
	_season = _group(pier.origin, pier.basis.get_euler().y)
	_model("tale_season", _season, 1, true)
	for k in 5:
		for on: Array in [[pile, _sea_crates, Transform3D(Basis(Vector3.UP, [0.05, -0.09, 0.12, 0.02, -0.2][k]), Vector3([-0.33, 0.33, -0.30, 0.34, 0.02][k], [0.0, 0.0, 0.0, 0.0, 0.42][k], [0.24, 0.26, -0.24, -0.22, 0.02][k]))],
				[_season, _landed, Transform3D(Basis(Vector3.UP, [0.1, 1.5, -0.15, 0.2, 0.0][k]), Vector3([-0.52, -0.50, 0.55, -0.50, -0.5][k], [0.0, 0.0, 0.0, 0.42, 0.0][k], [11.2, 10.5, 11.5, 11.2, 9.8][k]))]]:
			var one := Node3D.new()
			on[0].add_child(one)
			one.transform = on[2]
			_model("tale_sea_crate", one, 1, true)
			on[1].append(one)
	for under: Node3D in [pile, _season]:
		Solid.each(under, func(_x: float, _z: float) -> float: return 0.0)
	_ears.crates = _ear("crates", pile, Vector3(0, 0.4, 0), Vector3(1.5, 0.9, 1.0))
	_ears.pier = _ear("pier", _group(pier * Vector3(0, 0, 9.0), pier.basis.get_euler().y), Vector3(0, 0.9, 0), Vector3(1.7, 1.8, 5.5))
	var hut := hut_at()
	var slate := _group(hut * Vector3(-1.36, 1.98, 1.09), hut.basis.get_euler().y)
	_model("tale_slate", slate, 1, true)
	for line: Array in [["NINE TRIPS TODAY.", 0.235, 0.00105], ["1  school + hen\n2, 3  pier\n4  Mrs O. (no piano)\n5, 6  gardeners\n7  end house. THREE!\n8  cat\n9  me", 0.03, 0.00072], ["Finch still not in.", -0.245, 0.00092]]:
		var chalk := Label3D.new()
		chalk.text = line[0]
		chalk.font = UiKit.hand_font()
		chalk.font_size = 52
		chalk.pixel_size = line[2]
		chalk.outline_size = 0
		chalk.modulate = Color(0.94, 0.92, 0.86, 0.88)
		chalk.position = Vector3(-0.02, line[1], 0.0135)
		chalk.visibility_range_end = 14.0
		slate.add_child(chalk)
	_ears.slate = _ear("slate", slate, Vector3(0, 0, 0.1), Vector3(1.1, 0.9, 0.4))

	for k in CUP_COUNT / 5:
		var p := FLOWER_AT + Vector3(-1.25 + k * 0.5, 0, 0.86 + 0.05 * sin(k * 2.0))
		p = Town._with_surface(p)
		var stick := _group(p + Vector3(0.10, 0, -0.10), atan2(MOUNTAIN.x - p.x, MOUNTAIN.y - p.z) + 0.08 * sin(k * 3.0))
		_model("tale_stick", stick, 1)
		stick.add_to_group("tale_stick")
		var one := _group(p, 0.0)
		_model("tale_petal", one, 1, true)
		_petals.append(one)
	_bed_light = OmniLight3D.new()
	_bed_light.light_color = Color("d9c4ff")
	_bed_light.omni_range = 3.2
	add_child(_bed_light)
	_bed_light.position = FLOWER_AT + Vector3(0, 0.7, 1.1)
	var bed := _group(Town._with_surface(FLOWER_AT + Vector3(0, 0, 0.9)), 0.0)
	_ears.bed = _ear("bed", bed, Vector3(0, 0.3, 0), Vector3(3.2, 0.7, 0.7))
	_place = {"gown": _gown.global_position, "hat": _hat.global_position, "crate": _crate.global_position, "bed": bed.global_position, "bracket": _bracket.global_position, "bench": low, "crates": pile.global_position, "pier": pier * Vector3(0, 0.2, 9.0), "slate": slate.global_position}
	_lay_cups()
	StoryState.changed.connect(_refresh)
	Quests.changed.connect(_refresh)
	_refresh()


## The pier and the hut at Pearlhaven, as Reef._beach puts them down.
static func pier_at() -> Transform3D:
	var foot := Reef.shore(Reef.HUT, 0.25)
	return Transform3D(Reef._facing(Vector2.from_angle(Reef.HUT)), Vector3(foot.x, 0.35, foot.y))


static func hut_at() -> Transform3D:
	var out := Vector2.from_angle(Reef.HUT)
	return Transform3D(Reef._facing(out), Reef.on_ground(Reef.shore(Reef.HUT + 0.24, 1.7) - out * 2.5) + Vector3(0, -0.15, 0))


func _group(at: Vector3, yaw: float) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	return node


func _model(model: String, under: Node3D, layer: int, shadows := false) -> Node3D:
	var node := ShopInteriors.furnish((load("res://assets/sites/%s.glb" % model) as PackedScene).instantiate(), Transform3D(), layer, shadows)
	under.add_child(node)
	return node


func _ear(what: String, under: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "tale:" + what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	under.add_child(body)
	return body


func _ticket(under: Node3D, at: Vector3, text: String) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = PI          # to be read from inside
	under.add_child(node)
	_model("tale_ticket", node, ShopInteriors.LAMPLIT)
	var words := Label3D.new()
	words.text = text
	words.font = UiKit.hand_font()
	words.font_size = 48
	words.pixel_size = 0.00062
	words.outline_size = 0
	words.modulate = Color("5a4632")
	words.position = Vector3(0, 0.046, 0.0035)
	words.rotation.x = -deg_to_rad(14.0)
	node.add_child(words)
	return node


## White, and then the blue that comes up it from the hem.
func _dye_cloth() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("
shader_type spatial;
render_mode cull_back;
uniform float up = -0.15;
varying vec3 at;
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	float wave = 0.035 * sin(atan(at.z, at.x) * 13.0) + 0.02 * sin(atan(at.z, at.x) * 5.0 + 1.0);
	float dyed = 1.0 - smoothstep(up - 0.10, up + 0.02, at.y + wave);
	float edge = dyed * (1.0 - dyed) * 4.0;
	vec3 white = vec3(0.90, 0.87, 0.83);
	vec3 blue = mix(vec3(0.10, 0.16, 0.42), vec3(0.42, 0.55, 0.86), smoothstep(0.0, 1.25, at.y));
	vec2 weave = vec2(atan(at.z, at.x) * 90.0, at.y * 260.0);
	float thread = 0.965 + 0.035 * sin(weave.x * 2.0) * sin(weave.y * 2.0);
	ALBEDO = mix(white, blue, dyed) * thread;
	float speck = step(0.985, grain(vec2(atan(at.z, at.x) * 70.0, at.y * 130.0))) * smoothstep(0.75, 0.05, at.y) * dyed;
	EMISSION = vec3(0.55, 0.68, 1.0) * (edge * 0.45 + speck * 0.55);
	ROUGHNESS = 0.72;
	SPECULAR = 0.35;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
")
	return mat


## Pim's thirty, on a trestle by the cafe: the ones that have been used stand the right way up, with something in them.
func _lay_cups() -> void:
	var d: Array = Town.door("cafe")
	var side: Vector3 = d[1].cross(Vector3.UP)
	var at: Vector3 = d[0] + d[1] * 1.15 + side * CUPS_ASIDE
	at = Town._with_surface(at)
	var table := _group(at, atan2(d[1].x, d[1].z))
	_model("tale_trestle", table, 1, true)
	var model := (load("res://assets/sites/tale_cup.glb") as PackedScene).instantiate()
	var cup: Mesh = (model.get_child(0) as MeshInstance3D).mesh
	model.free()
	_cups_up = _many(cup, Palette.paint_of(cup), table)
	_cups_down = _many(cup, Palette.paint_of(cup), table)
	var tea := CylinderMesh.new()
	tea.top_radius = 0.036
	tea.bottom_radius = 0.030
	tea.height = 0.004
	tea.radial_segments = 18
	tea.rings = 1
	_tea = _many(tea, Palette.toon(Color("b06a34")), table)
	_ears.cups = _ear("cups", table, Vector3(0, 0.8, 0), Vector3(2.3, 0.5, 0.6))
	_place.cups = table.global_position


const CUPS_ASIDE := 3.1


func _many(mesh: Mesh, mat: Material, under: Node3D) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = CUP_COUNT
	node.material_override = mat
	node.visibility_range_end = 45.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


static func used() -> int:
	var told := 0
	while told < 8 and _has("chapter_%d" % (told + 1)):
		told += 1
	return USED[told] + (1 if told == 0 and _has("pim_delivery_done") else 0)


func _set_cups() -> void:
	var n := used()
	_cups_up.multimesh.visible_instance_count = n
	_tea.multimesh.visible_instance_count = n
	_cups_down.multimesh.visible_instance_count = CUP_COUNT - n
	for k in CUP_COUNT:
		var i := (k * 7) % CUP_COUNT       # they aren't used in order
		var at := Vector3(-0.99 + (i % 10) * 0.22, 0.765, -0.17 + (i / 10) * 0.17)
		var turn := Basis(Vector3.UP, i * 2.4)
		if k < n:
			_cups_up.multimesh.set_instance_transform(k, Transform3D(turn, at))
			_tea.multimesh.set_instance_transform(k, Transform3D(turn, at + Vector3(0, 0.044, 0)))
		else:
			_cups_down.multimesh.set_instance_transform(k - n, Transform3D(turn * Basis(Vector3.RIGHT, PI), at + Vector3(0, 0.0645, 0)))


func _process(delta: float) -> void:
	if step("juniper_facing").get("done", "") == "tale:juniper:turned" and not _busy:
		_turn(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	for id: String in TALES:
		var at := step(id)
		if not at.has("wait") or at.done == "tale:juniper:turned":
			_days.erase(id)
		elif not _days.has(id):
			_days[id] = Town.day()
		elif Town.day() != _days[id]:
			_days.erase(id)
			StoryState.set_flag(at.done)
	_bed_light.light_energy = (0.35 + 0.08 * sin(Time.get_ticks_msec() * 0.0013)) if planted() > 0 and (Town.hour() > 18.5 or Town.hour() < 6.0) else 0.0
	_bed_light.visible = _bed_light.light_energy > 0.0


func _refresh() -> void:
	if _busy:
		return
	if Quests.is_completed("odile_blue_hem"):
		_on_show.gown = true
	else:
		_on_show.erase("gown")
	if Quests.is_completed("wren_lost_colour"):
		_on_show.hat = true
	else:
		_on_show.erase("hat")
	_bracket.visible = not (_has("tale:garrick:back") and Quests.is_active("garrick_lamps"))
	_ears.bench.collision_layer = 2 if step("fennick_cable_car").get("thing", "") == "bench" else 0
	_dress()
	_gown.visible = true
	_cloth.set_shader_parameter("up", 1.6 if _has("tale:odile:dyed") else -0.15)
	_plait.visible = _has("tale:wren:plaited")
	for who: String in _hanks:
		_hanks[who].visible = _has("tale:wren:" + who) and not _has("tale:wren:plaited")
		_hanks[who].scale = Vector3.ONE
	_hat.visible = Quests.is_active("wren_lost_colour") or _on_show.has("hat")
	var out := _has("tale:marlow:told") and not _has("tale:marlow:sent")
	_crate.visible = not out
	for b in _bottles:
		b.visible = _has("tale:marlow:packed") and not _has("tale:marlow:sent")
		b.position = b.get_meta("home")
		b.scale = Vector3.ONE
	var n := planted()
	for k in _petals.size():
		_petals[k].visible = k < n
		_petals[k].scale = Vector3.ONE
		if _has("tale:juniper:turned"):
			_petals[k].rotation.y = _toward(_petals[k])
		elif not _petals[k].get_meta("turned", false):
			_petals[k].rotation.y = 0.0
	for stick: Node3D in get_tree().get_nodes_in_group("tale_stick"):
		stick.visible = Quests.is_active("juniper_facing")
	for one in _sea_crates:
		one.visible = _has("tale:sea:brought") and not _has("tale:sea:asked")
	for k in _landed.size():
		_landed[k].visible = _has("tale:sea:hung") and (k == 2 or not _has("tale:sea:told"))
		_landed[k].scale = Vector3.ONE
	_season.get_child(0).visible = _has("tale:sea:hung")
	_season.get_child(0).scale = Vector3.ONE
	for what: String in ["crates", "pier", "slate"]:
		_ears[what].collision_layer = 2 if step("marlow_lost_goods").get("thing", "") == what else 0
	_ears.slate.collision_layer = 2
	for what: String in ["gown", "hat", "crate", "bed"]:
		var due: bool = TALES.keys().any(func(id: String) -> bool: return step(id).get("thing", "") == what)
		var there := {"gown": true, "hat": _hat.visible, "crate": _crate.visible, "bed": n > 0}
		_ears[what].collision_layer = 2 if due or there[what] else 0
	_set_cups()


## Where they stand: at the back, or in the window.
func _dress() -> void:
	_gown.position = _in("tailor", WINDOW if _on_show.has("gown") else BACK, 0.03)
	_gown_ticket.visible = _on_show.has("gown")
	_hat.position = _in("hats", HAT_WINDOW, 1.19) if _on_show.has("hat") else _in("hats", HAT_ON, 0.985)
	_hat_ticket.visible = _on_show.has("hat")
	_pole.visible = _on_show.has("hat")
