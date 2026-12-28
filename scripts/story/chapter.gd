extends Node
## The main mystery as data, chapter by chapter. Each step is finished by talking to someone or by
## using a story object, and sets a StoryState flag. Pure state; the props are in story_props.gd and
## forge_props.gd, root_props.gd, beacon_props.gd, shrine_props.gd, gate_props.gd and nest_props.gd, the scenes in main.gd, the pages on the journal screen (J).

signal changed
signal rang(vent: int, right: bool)   # a forge bell was answered
signal knocked                        # the witch knocked on the egg
signal touched(object: String, right: bool, others: Array)   # part of a lock was moved, and what went with it
signal raised(done: String)           # a step was finished by building something

const CHAPTERS := [
	{"title": "Chapter One", "name": "The Dimming Town"},
	{"title": "Chapter Two", "name": "Borrowed Warmth"},
	{"title": "Chapter Three", "name": "What the Roots Remember"},
	{"title": "Chapter Four", "name": "A Light of Our Own"},
	{"title": "Chapter Five", "name": "A Fair Share"},
	{"title": "Chapter Six", "name": "What Isolde Said"},
	{"title": "Chapter Seven", "name": "The Other Way Round"},
	{"title": "Chapter Eight", "name": "Good Evening"},
]
## What she still doesn't know while each chapter is being told, and who might (the journal's last lines).
const OPEN := [
	["Why Gran left, and why nobody wants to talk about it.", "Isolde. She changes the subject too quickly. And Thessaly was asked to keep quiet about it."],
	["What the warm thing under the ground is.", "Fennick. He's been up to the old forge."],
	["What the first people promised, and to whom.", "Juniper and Sorrel. Something is wrong with the plants."],
	["Who else was never told the truth.", "Orin. He still looks at the place where his star used to be."],
	["Where all the warmth and the light really come from.", "Pim. Her gran used to bake for somebody. And after that, Isolde."],
	["What people will do when they hear the truth.", "Nobody knows yet. Isolde has to tell them first."],
	["Whether the Moon Gate can give light back. And where Gran is.", "Fennick. He has a drawing."],
	["What the dragon asked Gran to look after.", "Somebody is tapping, up on the smallest sky island. I should go and see."],
]
## Steps in order. done: flag it sets. npc + lines, or object: how it is finished; or build:
## a machine to put up within `near` metres of a PEAK_SITES place (`site`), or pour: potions to give there. need: what a step
## takes from the bag. gives: what it puts there. chapter: which one it belongs to (default the first).
## calls: holds the Lantern Festival soon. festival: only while it is on. choices: what the witch can
## say at the end, and the answers.
const STEPS := [
	{"done": "fountain_fixed", "goal": "Find out why the plaza fountain has gone dry. Check the guild board, or go to the fountain and listen for yourself"},
	{"done": "met_mayor", "npc": "isolde", "goal": "The mayor heard the fountain running again. Go and speak with Isolde",
		"lines": [
			"So it was you who fixed the fountain. I heard it from my office. Eleven years, and I still know that sound. When I was a girl, this town was half empty. Then your grandmother came home. She and I lit the lamps again, one by one. People started coming back.",
			"There was a time when you could see Moonwell from the coast. All those little lights against the dark. I thought we'd never lose them again.",
			"Lately, people have been leaving. The winters are colder, the harvests are poor. That's what people say, anyway. ...Your grandmother? Oh, she's travelling. Witches do that, don't they?",
			"She kept a room at the Crescent Inn. Barnaby has never let it to anyone else. If anyone knows something about her last days here, it would be him.",
		]},
	{"done": "room_open", "npc": "barnaby", "goal": "Ask Barnaby about Moira's old room at the Crescent Inn",
		"lines": [
			"Moira's room? Aye. She paid for ten years in advance. The money ran out last spring. I haven't had the heart to mention it. She was a funny one, your gran. Came in from the workshop with smoking sleeves, sat right there, and asked for soup. Never explained the smoke.",
			"Before she left, she gave me one instruction. 'When the fountain runs again, open the room for whoever fixed it.' I thought she was being fanciful.",
			"There's something else. That room has never been quite empty. The door stays warm. Every night, for eleven years.",
			"I've unlocked it for you. It's at the back, past the stairs. Take your time. I'll wait out here, if you don't mind.",
		]},
	{"done": "journal_found", "object": "trunk", "goal": "Open the old trunk in Moira's room, at the back of the Crescent Inn"},
	{"done": "pages_known", "npc": "thessaly", "goal": "Show the torn journal to Thessaly at Quill & Candle",
		"lines": [
			"Oh. That's Moira's handwriting. I would recognise those letters anywhere. She always pressed too hard with her pen.",
			"Five pages removed. And look here. A page has been cut from my town ledger, too. The cut is almost identical.",
			"Whoever removed them knew exactly what they were doing. But this? This is no ordinary missing record. She left you a trail.",
			"'Dawn, then noon, then night.' Three stones, each marked with a time. I suspect the crystals need to show the colour of the sky at each one. Take care when you go. And bring the page back when you find it. I'd very much like to know what she wrote.",
		]},
	{"done": "springs_solved", "object": "stone", "goal": "Travel to the hot springs on the west side of Frostpeak. Three stones are marked with the words Dawn, Noon, and Night. Set each crystal to match the colour of the sky at that time"},
	{"done": "page_1", "object": "page", "goal": "Take the hidden journal page from between the stones"},
	{"done": "chapter_1", "npc": "isolde", "goal": "Show the first journal page to Isolde",
		"lines": [
			"Put that away. Please. ...No. Wait. Let me see it.",
			"That's Moira's handwriting. I remember that night. I remember the lantern.",
			"The Moon Gate... It wasn't what people thought it was. Your grandmother understood that before the rest of us.",
			"I won't tell you this page is wrong. It isn't. But it is only one page. It doesn't tell you what we found, or what we were trying to protect. She left you the rest of the account. Find the other four pages, dear. Read everything she wanted you to know. Then come back. I'll answer you properly. I promise.",
		]},
	{"chapter": 1, "done": "page_2_traced", "npc": "thessaly", "goal": "Four pages are still missing. Show the first page to Thessaly at Quill & Candle",
		"lines": [
			"'The first people here did not build doors. They built taps.' That's an odd way to put it. But I think I understand. The Moon Gate lets something flow out.",
			"Turn the page over. Look at the indentation. She wrote something on the other side, and the pressure has left its mark.",
			"'The old forge breathes. Listen first.' There used to be a forge on the edge of Ember Crater. It hasn't been used in years.",
			"I remember Fennick mentioning something about the vents there. He said they sounded almost like someone trying to speak. You should ask him. If Moira left that instruction, she probably expected him to understand it.",
		]},
	{"chapter": 1, "done": "horn_asked", "npc": "fennick", "goal": "Ask Fennick at the Copper Kettle Lab about the words 'listen first'",
		"lines": [
			"'Listen first, Fennick, then hammer!' Your gran used to say that! Usually just before I hit something I shouldn't.",
			"I went to that old forge once. Four vents in the ground. They puff steam, one after another. I thought it was a pressure problem, so I hit the nearest pipe with a hammer. Nothing happened. Not even a little bang. Very disappointing.",
			"But what if the vents are doing it in a pattern? What if the forge is trying to tell us something? We'd need to hear it properly. A listening horn!",
			"I can build one. Bring me two Moon Glass, two Clay Bricks, and three Planks. And don't worry, this time I'll use fewer moving parts.",
		]},
	{"chapter": 1, "done": "horn_made", "npc": "fennick", "goal": "Bring Fennick 2 Moon Glass, 2 Clay Bricks, and 3 Planks for a listening horn", "need": {"moon_glass": 2, "clay_brick": 2, "plank": 3},
		"lines": [
			"Glass to catch the sound, brick to protect it from the heat, and wood for the handle. A little adjustment here... and there! Done!",
			"Watch the vents carefully. One puffs first, then another, then another. Use the horn to hear the order, and ring the bells to match it. No guessing! Well, not too much guessing.",
			"If you find out what's down there, come back and tell me. I've spent years wondering what keeps that forge warm. I'd quite like to know whether I've been arguing with a stove or something else.",
		]},
	{"chapter": 1, "done": "forge_answered", "object": "vent", "goal": "Go to the old forge on the east edge of Ember Crater. Listen to the four vents and watch the order in which they breathe. Then ring the bells in the same order"},
	{"chapter": 1, "done": "page_2", "object": "page2", "goal": "The forge has opened. Take the second page from inside"},
	{"chapter": 1, "done": "page_2_read", "npc": "fennick", "goal": "Read the second page to Fennick, as you promised",
		"lines": [
			"Read me the bit about the cauldrons again. Slowly, if you don't mind.",
			"Something alive? Under the whole island? And we've been using its warmth to boil soup, heat houses, and run every little furnace in town? Well, that explains why I could never find a proper fire down there. I've spent years trying to build a better stove. Turns out I've been looking in entirely the wrong place!",
			"Your gran tried to give some of that warmth back. But she was doing it by hand, one potion at a time. That's exhausting. Your workshop is different. It runs on your own magic, and you can keep a process going without standing over it all day.",
			"What if we use that? Not to take more, but to give something back. Let's fill the basin with twelve Moon Potions. If Moira managed to reach it with one, imagine what twelve might do!",
		]},
	{"chapter": 1, "done": "chapter_2", "object": "basin", "goal": "Bring 12 Moon Potions to the old forge and pour them into the basin", "need": {"moon_potion": 12}, "gives": {"starmetal_ingot": 3}},
	{"chapter": 2, "done": "root_seen", "npc": "juniper", "goal": "Something strange has appeared in Juniper's flower beds. Go and see what she has found",
		"lines": [
			"Oh, good. You're here. Mind your step. No, the other way. Look down.",
			"This root came up during the night. Straight through my flower bed. I didn't plant it, and it wasn't here yesterday. It's warm, too. Not sun-warm. More like... someone holding your hand.",
			"I followed it to the east wall. It disappears under the stones and carries on towards Mossveil. I think it comes from the Elder Tree.",
			"But look at it. It's all cracked and dry. Could you ask Sorrel if she has something to help it? I'd rather not experiment with my gardening shears.",
		]},
	{"chapter": 2, "done": "balm_asked", "npc": "sorrel", "goal": "Ask Sorrel at the Starlight Apothecary how to treat a dried-out root",
		"lines": [
			"A glowing root, you say? And Juniper sent you to me. Of course she did. She never asks for anything ordinary.",
			"I can make a balm for it. Though I can't promise how long it'll last. Everything I brew loses its colour by evening. I've changed the water, the jars, the ingredients. Nothing helps. I'm beginning to think it's my hands.",
			"Yours don't seem to have the same trouble. I bought one from Marlow, just to check, and it stayed bright for days. I was rather cross about it.",
			"Let's make this one together. Bring me two Glowcap Salves and two Spring Water. You do the mixing. I'll watch. Very closely.",
		]},
	{"chapter": 2, "done": "balm_made", "object": "counter", "cook": "root_balm", "goal": "Make the balm with Sorrel at the counter in the Starlight Apothecary. Bring 2 Glowcap Salves and 2 Spring Water", "need": {"glowcap_salve": 2, "spring_water": 2},
		"lines": [
			"It's still green. Look at that. I've been holding it for a whole minute, and it hasn't faded at all.",
			"...So it was never my hands. Well. That's a relief. I'm keeping this jar. Don't tell anybody.",
			"Take it to the Elder Tree. Rub a little into the dry ends of the roots. Don't force anything. Let the balm do its work.",
			"There's something else. Juniper says there are round stones where the roots meet the tree. Perhaps they've been turned out of place. See if you can join the roots up again.",
		]},
	{"chapter": 2, "done": "roots_joined", "object": "root", "goal": "Go to the Elder Tree in Mossveil. Turn the stones in front of it until the light runs along the roots all the way to the tree"},
	{"chapter": 2, "done": "page_3", "object": "page3", "goal": "The Elder Tree has opened. Take the third page from its hollow"},
	{"chapter": 2, "done": "page_3_read", "npc": "thessaly", "goal": "Show the third page to Thessaly at Quill & Candle",
		"lines": [
			"The old books call the Waystones 'speakers'. I always thought it was a mistranslation. I was wrong!",
			"They weren't just markers for travelling. They were how people spoke to the one beneath the island. 'As was promised.' That phrase is in my old records too, beside the evening entries, year after year. Then, quite suddenly, it stops. The page that would tell us why is the one somebody cut out.",
			"Imagine that. An entire town forgetting to say good evening to someone. And eventually forgetting that someone was there at all.",
			"You can build a Waystone in your workshop. Put it beside the Elder Tree. Moira asked for a greeting, not a grand ceremony. Perhaps that's all it needs to hear.",
		]},
	{"chapter": 2, "done": "stone_raised", "build": "waystone", "site": "elder", "near": 20.0, "goal": "Build a Waystone in the clearing by the Elder Tree. (Tab, then Move)"},
	{"chapter": 2, "done": "chapter_3", "object": "greeting", "goal": "Say good evening at the new Waystone", "gives": {"moon_silk": 2}},
	{"chapter": 3, "done": "blink_seen", "npc": "orin", "goal": "Orin saw a light on the Azure Coast. Ask him about it",
		"lines": [
			"Ah, good. I was just coming to find you. I'd got as far as one shoe.",
			"There's a lighthouse on the Azure Coast. Nobody lives there anymore. It's been dark for years. But last night, it flashed. Just once.",
			"It went dark at almost the same time as my star did. The one above the mountain. I don't think that's a coincidence.",
			"Marlow sailed past it the night he first came here. He might know how to get inside. Ask him, would you?",
		]},
	{"chapter": 3, "done": "oil_asked", "npc": "marlow", "goal": "Ask Marlow how to get into the lighthouse",
		"lines": [
			"The lighthouse! I remember that place. I looked for its light the night I first came here. There wasn't one. Nearly put my boat on the rocks.",
			"There are nine lamps set into the stones in front of the door. Light all nine, and the door opens.",
			"There's a trick to it, though. Touch one lamp and the ones beside it change too. Lit ones go dark, dark ones light up. Rather clever, if you ask me. Rather annoying, if you don't.",
			"You'll need oil that can survive the sea wind. Bring me three Elder Sap from Mossveil and three Glass Jars. I'll make you a batch.",
		]},
	{"chapter": 3, "done": "oil_made", "npc": "marlow", "goal": "Bring Marlow 3 Elder Sap and 3 Glass Jars for the lamp oil", "need": {"elder_sap": 3, "glass_jar": 3},
		"lines": [
			"There you are. Lamp oil, made fresh. And I'm not charging you for it. Somebody ought to write this day down.",
			"Nine lamps, three rows. Start wherever you like. If you get the pattern wrong, try again. You can't break it.",
			"And if you find the old harbour book in there, don't look me up. I never paid my docking fee.",
		]},
	{"chapter": 3, "done": "lamps_lit", "object": "lamp", "goal": "Light all nine lamps in front of the lighthouse on the Azure Coast. Touching a lamp also changes the lamps beside it"},
	{"chapter": 3, "done": "page_4", "object": "page4", "goal": "The lighthouse door is open. Take the fourth page from the step"},
	{"chapter": 3, "done": "page_4_read", "npc": "orin", "goal": "Read the fourth page to Orin",
		"lines": [
			"Read that again, please. The part about the boy.",
			"That boy was me. I found that star when I was nine. I named it after my mother, and I looked for it every night until I was seventeen. Then it disappeared. I thought I'd done something wrong. That perhaps I'd wished on it too often, or wanted too much from it. It's silly, isn't it? But I've carried that thought for years.",
			"And Isolde knew. She was there, too. Who decided I wasn't worth telling? No. I don't want you to answer for them. I've had enough of other people deciding what I should know.",
			"I'll speak to Isolde myself. Not today. I need a little time. But I won't pretend I never read this. She says a light can be made without taking it from anyone. Could you help me put one there? I still know exactly where my star used to be.",
		]},
	{"chapter": 3, "done": "chapter_4", "object": "beacon", "goal": "Bring 3 Glowing Lanterns and 4 Star Ore to the lighthouse, and light its lamp", "need": {"glowing_lantern": 3, "star_ore": 4}, "gives": {"glass_lens": 3}},
	{"chapter": 4, "done": "box_open", "npc": "nettie", "goal": "Nettie at Odds & Ends has news about the box marked M. Go and see her",
		"lines": [
			"The box opened! The one marked M! It opened by itself, the night the star came back. I was eating my soup!",
			"There was a warm yellow stone inside. I'm keeping that, obviously. But this is for you: a little bamboo cup, and a note that says, 'Share it evenly.'",
			"There's something engraved on the bottom. 'Verdant Bamboo.' And underneath, in very tiny letters, 'the last one.' I suppose that means the last page.",
			"There's an old shrine in the bamboo forest, behind a red gate. Pim's gran used to go there. Try looking there!",
		]},
	{"chapter": 4, "done": "cakes_asked", "npc": "pim", "goal": "Ask Pim what people used to bring to the shrine with the red gate",
		"lines": [
			"The red gate? My gran took cakes there every autumn! She never told me who they were for. She only said, 'Someone who's had a very long day.'",
			"When she was little, the whole street used to go. Then fewer and fewer people came. In the end, it was only Gran. She said somebody had made a promise, and somebody had to keep it.",
			"We should make the cakes, then! I've still got her recipe, and I've got the honey. You bring three Sakura Blossoms and two Sweet Elixir.",
			"And we have to make them together. Look! Gran underlined this bit: 'Never by yourself.' I wonder why she was so particular about that.",
		]},
	{"chapter": 4, "done": "cakes_made", "object": "table", "cook": "gran_cakes", "goal": "Make the cakes with Pim, at the table in Nan's bakery. Bring 3 Sakura Blossoms and 2 Sweet Elixir", "need": {"blossom": 3, "sweet_elixir": 2},
		"lines": [
			"They smell just like Gran's. I haven't smelled that since she died. Oh... I'm all right! It's a nice kind of crying.",
			"I'll take the cakes to the shrine. You do the water. There's a table there with three cups. Gran used to pour water between them, until the two big cups had the same amount.",
			"Four in each, she always said. If one has more, it isn't sharing. Take your time. There's no rush.",
		]},
	{"chapter": 4, "done": "water_shared", "object": "cup", "goal": "Go to the red gate in Verdant Bamboo. Pour the water between the cups until the two big cups hold 4 each"},
	{"chapter": 4, "done": "page_5", "object": "page5", "goal": "Take the last page from the altar"},
	{"chapter": 4, "done": "page_5_read", "npc": "isolde", "goal": "Read the last page to Isolde",
		"lines": [
			"The last page. I wondered when you would find it. Sit with me, dear. I owe you the truth.",
			"Moira told me everything, eleven years ago. I knew what lay beneath the island. I knew why she turned off the Gate. I knew that it might not be enough. And I told all of you that the Gate had broken.",
			"I told myself that silence would protect the town. I thought people would panic, and leave their homes, or lie awake every night waiting for the island to fall. But I was also afraid for myself. I was afraid of losing the town I'd spent my life trying to protect.",
			"Orin deserved to know about his star. The others deserved to know where their warmth came from. And you deserved to know what your grandmother was trying to do. I took that choice away from all of you. I'm sorry.",
			"Go up to the old bones on the east ridge, and put your hand on the crystal. Don't take anything, and don't expect to fix it with a spell. Just go and meet her. And when you come back, I will tell the town. No more stories about a broken Gate. They deserve to know what we're standing on.",
		]},
	{"chapter": 4, "done": "chapter_5", "object": "heart", "goal": "Go to the old bones on the east ridge of Frostpeak, and put your hand on the crystal"},
	{"chapter": 5, "done": "speech_asked", "npc": "isolde", "goal": "Isolde has made a decision. Go and see her",
		"lines": [
			"You've met her, then. I can see it in your face. ...I found my stick. It was behind the door the whole time. I think I just wasn't looking very hard.",
			"Orin came to see me. He asked about his star. I tried to explain, and I found that I had very little to say for myself.",
			"So I'm going to tell everybody the truth. Not in a letter, and not in a council meeting. To their faces, at the Lantern Festival.",
			"Sorrel thinks her hands are ruining the medicine. Orin thought he'd worn out his star. Vesper thinks he let the fountain fail. I let them blame themselves, because it was easier than telling them the truth. They may never forgive me. But they deserve to know, and they deserve to decide what happens next.",
			"Ask Vesper how soon we can hold the festival. If he says it isn't in the calendar, remind him that he writes the calendar.",
		]},
	{"chapter": 5, "done": "lights_asked", "npc": "vesper", "goal": "Ask Vesper how soon the Lantern Festival can be held",
		"lines": [
			"She wants the Lantern Festival now? But it isn't in the calendar yet. ...Ah. She told you to say that I write the calendar.",
			"Is she going to tell us something important? No, don't answer. If I know, I'll have to write it down. And I would rather hear it with everyone else.",
			"We'll need light. Bring me six Glowing Lanterns for the front row, and I'll find the rest. I'll make sure that everyone gets an invitation. Whatever this is, nobody should have to hear it second-hand.",
		]},
	{"chapter": 5, "done": "festival_called", "npc": "vesper", "goal": "Bring Vesper 6 Glowing Lanterns for the festival", "need": {"glowing_lantern": 6}, "calls": true,
		"lines": [
			"Six, and they all work. Thank you. Most workshops would have sent five and an excuse.",
			"I've told everyone. Five o'clock, by the fountain. Dress warmly. I don't know what Isolde is going to say, but I've known her a long time, and I don't think I've ever seen her this frightened.",
			"Stay near the fountain, would you? She'll want to see a familiar face when she starts.",
		]},
	{"chapter": 5, "done": "chapter_6", "npc": "isolde", "goal": "Go to the Lantern Festival at five o'clock, and talk to Isolde by the fountain", "festival": true,
		"lines": [
			"There you are. Stay close, will you? They're all smiling at me. They have no idea.",
			"I could still change my mind. I could say it's been a good year, and we'd all go and dance. Nobody would ever find out.",
			"But then tomorrow would come, and I'd have to wake up knowing that I'd done it again. Say something to me, dear. Anything. Then I'll go up and tell them.",
		],
		"choices": [
			["You were frightened. So was Gran.", "...Yes. She was, wasn't she? I always thought it was only me. Thank you, dear."],
			["They should hear it from you.", "You don't make it easy. You're just like her. All right. Walk me to the step."],
			["(Take her hand)", "Oh. ...Thank you. That helps more than anything you could say."],
		]},
	{"chapter": 6, "done": "drawing_seen", "npc": "fennick", "goal": "Fennick has a plan for the Moon Gate. Go and see his drawing",
		"lines": [
			"You came! Look at this! The Gate, the town, and the dragon. For three hundred years, the power has only travelled one way. From her to us!",
			"Remember the little drawings on your gran's five pages? I laid them on top of each other, and look! They're not five drawings. They're five parts of ONE MACHINE! And that old plan on the workbench in your house? That's the middle of it! She never finished it!",
			"She had the idea. She just couldn't keep it fed. It needs a little of everything, all day, every day, and she was one witch with two hands. But you've got a WORKSHOP! Things get made, and moved, and put together, even when you're asleep! And you've got a whole town that wants to help.",
			"So we don't open the Gate the old way. We turn it ROUND! No more taking from her. What we make goes back through it, to her. The workshop does the heavy part, and the town brings whatever a workshop can't make.",
			"The Gate is on the green hill east of the meadow. Three rings, three moons, three wheels, and every wheel turns two rings at once. Get all three moons to the top, under the gold star. Don't worry, you can't break it!",
		]},
	{"chapter": 6, "done": "gate_turned", "object": "wheel", "goal": "Go to the Moon Gate on the hill east of the meadow. Turn the wheels until all three moons are at the top"},
	{"chapter": 6, "done": "key_asked", "npc": "thessaly", "goal": "The Moon Gate has a keyhole. Ask Thessaly which key fits it",
		"lines": [
			"A keyhole. Of course there is. Knowing Moira, she probably threw the old key into the sea.",
			"But I know how to make another. A Wind Charm, Moon Silk, a Glass Lens, and two Moon Dew. Those should be enough.",
			"The old instructions ask for a whole choir, and a week without food. Honestly, some traditions are terribly impractical. Make it at an Enchanting Altar. Your workshop can manage it. That's rather the point of having one, isn't it?",
		]},
	{"chapter": 6, "done": "gate_open", "object": "keyhole", "goal": "Make a Moon Gate Key at an Enchanting Altar, then use it on the Moon Gate", "need": {"moon_gate_key": 1}},
	{"chapter": 6, "done": "bowl_set", "build": "giving_bowl", "site": "gate", "near": 22.0, "goal": "Build a Giving Bowl next to the Moon Gate. (Tab, then Move)"},
	{"chapter": 6, "done": "poured_back", "pour": 60, "site": "gate", "near": 22.0, "goal": "Give 60 things to the Moon Gate. Stand at a Giving Bowl and press E, or lead a ribbon into the bowl. Anything works, but things that take more work count for more"},
	{"chapter": 6, "done": "chapter_7", "npc": "isolde", "goal": "The Moon Gate is full. Isolde helped to shut it down, so she should be there. Go and get her",
		"lines": [
			"It's full already? You did all that with those ribbons I can see from my window? I thought you were making jam!",
			"People have been walking up that hill all morning. Pim brought a tray of buns. Garrick brought coal. Sorrel brought medicine. Even Nettie came, with a basket of things that she insists are not for sale. Nobody asked them. They heard what you were doing, and they wanted to help.",
			"I still have the lantern I held that night, when we shut the Gate. It's been under my bed for eleven years. I'd like to hold it again, this time when we open it the right way. May I come with you?",
		]},
	{"chapter": 7, "done": "letter_found", "object": "letter", "goal": "Fly up to the smallest sky island, past the Ember Crater. Someone up there is tapping"},
	{"chapter": 7, "done": "nest_asked", "npc": "odile", "goal": "The letter says the egg is always cold. Ask Odile for a blanket",
		"lines": [
			"A dragon's EGG? And your grandmother has kept it warm for eleven years, with just one shawl? Darling. One?",
			"I once planned a grand blanket for the mother. Then she went and grew a whole mane of her own. Typical! Well, I still have the pattern. I'll make a little one instead.",
			"Bring me four Cloud Cloth, for the soft inside, and one Moon Silk, for the edge.",
		]},
	{"chapter": 7, "done": "nest_made", "npc": "odile", "goal": "Bring Odile 4 Cloud Cloth and 1 Moon Silk for the blanket", "need": {"cloud_cloth": 4, "moon_silk": 1},
		"lines": [
			"Done! I sewed the edge twice, darling, so it will never come loose.",
			"Now, it needs a little extra warmth. Not a fire, it's a baby! Put six pieces of Ember Coal around the nest, tucked under the outside of the blanket. Not against the shell, mind you.",
			"And when it hatches, tell me what colour it is. I'm already planning a scarf.",
		]},
	{"chapter": 7, "done": "nest_laid", "object": "nest", "goal": "Take the blanket and 6 Ember Coal up to the egg", "need": {"ember_coal": 6}},
	{"chapter": 7, "done": "egg_answered", "object": "egg", "goal": "The egg is knocking. Count the knocks, then knock back (E) the same number of times"},
	{"chapter": 7, "done": "chapter_8", "npc": "moira", "goal": "Someone is standing behind you. Turn round",
		"lines": [
			"Don't get up. No, do get up{, name}. Let me look at you.",
			"Oh, look at you. You used to come up to my apron pocket. And you've still got soot on your nose. Some things never change.",
			"Wait, let me find my glasses. I want to see you properly. ...What? ...Oh. On my head.",
		],
		"choices": [
			["You could have written.", "I know. I should have. I told myself that the pages would explain everything. But a journal isn't a letter, is it? The truth is that I didn't know how to face you. I'm sorry, my love."],
			["I kept the workshop going.", "I know you did. On quiet nights I could hear it from up here. All the little clanks and whirs. It helped me sleep. I knew that you were there."],
			["(Hug her)", "Oh, my love. Careful, my glasses. ...No, never mind the glasses."],
		],
		"more": [
			{"lines": ["They told me that my roof fell in. Is the old workbench still there? The one with the burn on it? ...Good. That was my best mistake. So, what do you think of the place?"],
				"choices": [
					["It's wonderful.", "It is now. When I had it, it was mostly buckets."],
					["It's a bit of a mess.", "Good. I never trusted a tidy workshop. It means that nobody's had an idea."],
					["It isn't finished yet.", "No. It never is. That's the best thing about it."],
				]},
			{"lines": [
				"And you turned my Gate round! I felt it, all the way up here. For the first time in eleven years, I wasn't doing this alone. I sat down on this bucket and cried. Quite a lot, actually.",
				"Did you understand my five locks? When to give, how fast, which way, with whom, and how much. I knew what a machine for giving back would have to do. But knowing what to build, and knowing how to build it, are two different things.",
				"So I turned what I knew into locks, and I hoped that whoever opened them could do what I couldn't. I hoped it would be you. I'm very glad that it was.",
				"The egg couldn't hatch, you see. Its mother was giving everything she had to the town, and there was nothing left for her own little one. Now there is. You did that. All of you.",
				"Come here. Put your hands next to mine. It always was a job for two. ...Do you feel that? That isn't me. It's moving.",
			]},
		]},
]

## Pages in Moira's journal: flag -> [title, text].
const PAGES := {
	"school_letter": ["From Above the Clouds", "Dear{ name},\n\nIt has come to my attention that you have lit a fountain, and that you neglected to write and tell me about it.\n\nI heard from a goose.\n\nThe doors of Cloudmere are open to you again, whenever you care to use them. The ring above your house remembers the way. Your bed is just as you left it. So, I'm afraid, is the stain.\n\nThe first-years have heard about you. They would very much like to meet someone who has been involved in such unusual business. I've told them not to stare.\n\nThey will stare.\n\nYou may find the school a little different from how you remember it. Or perhaps not. Some things here are remarkably difficult to change.\n\nIn any case, there is always a place for you here.\n\nWear a scarf. The upper bridges are terribly windy.\n\nCelandine\nHeadmistress of Cloudmere"],
	"school_names": ["Cut into the Board by the Bed", "Everybody who has ever slept here:\n\nHERMIA, WHO WAS COLD\nAUGUSTA\nAUGUSTA AGAIN\nLIBBY P. (AND A FROG)\nM O I R A\nwee Jean\nNOBODY, HA HA\nand yours{, name}. A bit crooked. You used a hairpin.\n\nOne of the names has been crossed out.\n\nThe line is newer than the name.\n\nIt's Moira's."],
	"school_note": ["Behind the Panel", "To whoever sleeps in this bed now,\n\nI came back to look at the bell. It cracked tonight.\n\nYou would hardly notice. But once, its sound could be heard all the way down in Moonwell. Now it barely reaches beyond the clouds.\n\nThat is my fault. I stopped something, and everything made from the same silver felt it.\n\nThe silver doesn't come from a mine. The mountain gives it. You cannot take it. I tried. You have to go down as far as you can, with empty hands, and ask.\n\nYou will need a light that cannot go out. They used to make such things here. Ask in the glasshouse.\n\nI am too ashamed to ask the mountain for anything more. Perhaps you could ask in my place.\n\nMoira\n\nP.S. There is a perfectly good blanket here. Make her give it to you. She'll pretend she doesn't know what I'm talking about."],
	"journal_found": ["The Half Journal", "If you're reading this, you've got the fountain running again. I hoped it would be you.\n\nI've removed five pages from this book and hidden them around the island. Everything written on them is true. Some truths are best read when you're ready for them.\n\nThe first page is at the hot springs on Frostpeak. You'll find three stones there. Begin at the one beside the sign, then follow them towards the snow: dawn, noon, and night.\n\nBuild what you like. Make a home, if you wish. But listen to the ground while you do it.\n\n— Moira"],
	"page_1": ["First Page", "The Moon Gate is not broken. I turned it off myself. Isolde held the lantern while I did it.\n\nEveryone thinks it is a door. It isn't. It is a tap. The first people who settled here built it to draw a little warmth from beneath the ground. Only a little, they said. Just enough to carry us through the winter.\n\nThen we wanted more lamps. Then a fountain. Then brighter streets, warmer homes, longer harvests. For three hundred years, we took a little more each time. Nobody thought to ask where it all came from.\n\nI asked.\n\nSomething answered me.\n\nIt was very tired."],
	"page_2": ["Second Page", "I went to Ember Crater and put my ear against the ground.\n\nPeople say it is angry. It isn't. It has a fever.\n\nEvery cauldron on this island is warm because something beneath us is warm. We have been cooking on somebody else's fire.\n\nI found a basin at the old forge. I poured a potion into it, with every bit of strength I had. The ground shuddered, then let out a long, quiet breath.\n\nThat night, the town slept peacefully. Even the old pipes stopped rattling. I slept for two days afterwards.\n\nOne potion was not enough. I could only give what my own hands could make, and there was so much to give back.\n\nI hope you have found a better way."],
	"page_3": ["Third Page", "We use the old stones for travelling now. That is not what they were made for.\n\nThe first people here used them to speak to the one who lives beneath the island.\n\nEvery evening, they went to a stone and said good evening. Always the same words: 'As was promised.'\n\nIt was a small thing. A greeting before sleep. A way of letting the one below know that we were still here, and that it was not alone.\n\nThen people grew busy. The stones became roads. The greetings became stories. One by one, people stopped.\n\nAnd the one below had nobody to talk to.\n\nI sat beneath the Elder Tree for nine nights. On the ninth, I said good evening aloud. I felt rather foolish.\n\nThen every leaf on the tree turned towards me.\n\nIt isn't angry with us. I think it is ill. And I think it is lonely.\n\nPlease put a Waystone here, if you can. Let somebody say good evening again."],
	"page_4": ["Fourth Page", "There was a star over Moonwell that was not a star. It was the lamp of the Moon Gate, high above the island.\n\nTo turn the Gate off, I have to put out its lamp. A boy in town found that star when he was nine. He named it after his mother. I know that. I know how much he loves it. And I am going to put it out anyway.\n\nIsolde asked me what we should tell him. Neither of us knew. So we have told him nothing.\n\nI could not bear to leave every light on this island dark. A light does no harm when you make it yourself, rather than taking it from someone else.\n\nSo I have come to this lighthouse every evening. I have kept its lamp burning with my own work. It is a small thing, but it is mine to give.\n\nIf you can, put a light back in his sky."],
	"page_5": ["Last page", "I think you may have seen the old bones on the east ridge.\n\nThey are not what they seem.\n\nThe light, the warmth, the fountain, the fires in our homes. All of it came from the same place. We called it a blessing. We called it a gift. We forgot that a gift must be given willingly.\n\nThe first people made a promise: that the one who carried this island would never carry it alone. Every evening they brought food and water. They spoke to her. They shared what they had.\n\nThen we built the Gate. We found a way to take more than we gave. And, little by little, we forgot that there was someone beneath our feet.\n\nIsolde knows what happened. She was with me when I turned the Gate off. We thought that stopping the flow would be enough. We were wrong.\n\nThere is one thing I must look after before I can come home. Please don't look for me yet. Go up to the ridge, and find her first.\n\nAnd remember what the cups taught us. A burden shared is a burden made lighter."],
	"letter_found": ["A Letter Under a Teacup", "My dear{ name},\n\nIf you have come all this way, then the dragon is awake, and you have read my five pages.\n\nThis is the thing she asked me to look after. It's her egg. One day, a long time from now, the little one will be big enough to help hold up the island, and her mother will finally be able to rest.\n\nThe egg can't keep itself warm yet, so I have been giving it my own warmth. At first I could carry it around in my shawl, while I hid the pages. Now it's too big, and I can't leave it for longer than it takes to fetch water. I kept a cloud around us, so that nobody would worry. But I can't keep this up alone.\n\nThen Celandine wrote to tell me that you'd chosen arcane technology. She said that you build things which go on helping, even when you've gone to bed. I thought, that is exactly what I never could do. So I sent for you. And I would have wanted you here even if you had known nothing at all.\n\nI've gone down to fetch some water. These old knees aren't as fond of the rocks as they used to be. Please make yourself some tea. And if the egg knocks, be polite.\n\n— Moira"],
	"diary_1": ["The Blue Notebook", "This is the property of MOIRA, aged ten. KEEP OUT. This means you, Isolde.\n\n(I have read it. It is “property”, with two Rs. — I.)\n\nToday I exploded the scullery. It was an accident, but a beautiful one. And it was purple.\n\nIsolde told everyone she had done it, because she never gets into trouble and wanted to see what it felt like.\n\nShe didn't enjoy it.\n\nShe says she'd do it again.\n\nI have decided to have only one best friend. It means less washing up."],
	"diary_2": ["The Tea Tray", "Aged twelve and a half.\n\nWe took the good tea tray up to the old bones on the ridge and slid down them. Six times. Isolde steers. I scream.\n\nThey're warm, you know. The bones. Even in the snow.\n\nIsolde says it's the sun. I said it was raining. She said, “Then it was the sun yesterday.”\n\nI put my ear against one of them. I didn't tell her what I heard, because it wasn't really a sound. It was more like when you listen at a door, and someone on the other side is listening back.\n\nThe tea tray will never be the same."],
	"diary_3": ["Two Large Onions", "Nineteen!\n\nIsolde gave her first speech today. She's been practising it on me for a month. It was full of the word “henceforth”.\n\nSo I swapped it for my soup recipe.\n\nShe got as far as the onions.\n\nShe isn't speaking to me. She's come round three times today, specifically not to speak to me. The third time, she brought a chair.\n\nThe truth is, I didn't like how well she was going to do. I thought, well, that's that, then. They'll keep her. She'll be too busy for me.\n\nSo I left the salt out of the recipe on purpose.\n\nShe'll have to come back and complain."],
	"diary_4": ["Four O'Clock", "Thirty-one, and I've got a chimney of my own.\n\nThey've made her mayor. She cried in my pantry, where nobody could see. She said, “What if I'm only good at looking as if I know?”\n\nI said, “That's most of it.”\n\nWe've made a rule. Tea at four, every day, on the bench at the overlook, whatever else happens. She brings the town. I bring the biscuits.\n\nWe carved our names underneath the seat. She did hers first, and she did it neatly.\n\nI did mine crooked, so it would touch hers."],
	"diary_5": ["A Thursday", "I'm too old for a notebook. I've started one again anyway, because of you.\n\nYou were born on a Thursday, in a thunderstorm, and you shouted at the moon until it came out.\n\nIsolde held you first. I let her. She pretended there was something in her eye. There was. It was you.\n\nYou've got hold of my finger while I write this. That's why the writing is wobbly.\n\nI would like you to know that nobody has ever expected anything of you. We're only all so very curious."],
	"diary_6": ["Not at Four", "I've found something out, and I can't unknow it.\n\nI tried to tell Isolde. I got as far as, “The lamps are too bright.”\n\nShe looked at me the way you'd look at a stair that had moved. She's given half her life to those lamps.\n\nI said, “You don't want to know.”\n\nShe said, “No, I don't. Tell me anyway.”\n\nSo I did. All of it.\n\nThen she poured the tea. She got it into both cups, but only just.\n\nShe says we can't tell them. I don't think she's wrong to be frightened. I only wish we could say it out loud.\n\nThere's one thing I haven't told her. Where I'm going.\n\nShe'd ask me to stay, and I would.\n\nI didn't go today, at four. I stood behind the wall and watched her set out two cups."],
	"diary_7": ["Flour", "It's tonight.\n\nI've seen everybody. I haven't said anything.\n\nI returned my books, except the one. I paid Barnaby. I went by the overlook, and she was there. She had flour on her sleeve, and she was laughing at something all by herself.\n\nI'd prepared everything I wanted to say. It was a whole page.\n\nThen I looked at her, and all I managed was, “Isolde, you've got flour on you.”\n\nShe'll be so cross.\n\nIf anybody finds this book, don't give it back to me. Give it to her. She always did read the end first.\n\nIt says:\n\nThank you for being my friend. For the bench, and the bones, and the soup.\n\nI'd have been a perfectly good witch without you.\n\nI wouldn't have been any fun."],
}

## What townsfolk say once, after a thing has happened: flag -> {npc: line}.
const NEWS := {
	"sup:home": {
		"pim": "Barnaby came in and bought a cake with 'Sunday' written on it. He asked me what day it was. It was a Tuesday. He said that he liked to be ready!",
		"juniper": "Sorrel asked me if I'd got a slip of an apple tree. For the inn, she said. She'd already chosen where.",
		"thessaly": "Sorrel has brought me a notebook to shelve. It's all pencil ticks. I asked what I should file it under. She said, 'Correspondence.'",
		"marlow": "The ground under the plaza benches is warm now! I bent down for a coin I'd dropped, and I stayed there for an hour. I never found the coin.",
		"orin": "For years I heard one knock on Sorrel's door at six o'clock. Last night I heard the door open.",
		"wren": "Fennick went past my window WALKING! Not running! With clean hands! I thought that he was ill!",
	},
	"fountain_fixed": {
		"pim": "The fountain! I cried into the bun dough. Nobody will notice. It needed salt.",
		"odile": "Everybody wants water-blue this week. That's because of you and your fountain.",
		"marlow": "Three people stopped at my stall just to say 'listen'. I sold nothing. Best morning in years. I'm moving the barrow closer.",
		"vesper": "The fountain has been on my list of unfinished work for eleven years. Today I got to cross it off. Thank you.",
		"wren": "I'm making a hat shaped like a splash. Don't argue with me.",
		"juniper": "The flowers by the plaza all opened overnight. Every one of them is facing the water.",
		"sorrel": "My medicines have been turning grey by the evening. Today they kept their colour until noon. That hasn't happened since spring. Strange.",
		"fennick": "I listened to the fountain. There's a beat in it, like a heart! Pumps don't do that! Who built this thing?",
		"nettie": "There's a box in my shop with an M on it. It rattled when the water came back! And it's warm. I've put it up on a higher shelf.",
		"orin": "When the fountain came on, all the lamps in town went dim for a second. I wrote down the time.",
		"kito": "Your town got louder since our last visit. I had to redraw it.",
		"lumi": "The sound of that water! It's just like the second verse of our song!",
	},
	"chapter_1": {
		"thessaly": "'A tap, not a door.' My oldest books call the travel stones 'speakers'. I always thought that it was a mistake. Now I'm not so sure.",
		"barnaby": "The door of your gran's room has gone cool, for the first time in eleven years. I think that it was waiting for you.",
		"orin": "There's a new light on Frostpeak, low down on the east ridge. It isn't a star. I've checked twelve times.",
		"vesper": "Isolde cancelled the council and spent the day on the overlook. She has never cancelled anything.",
		"zahra": "Last night our lanterns all pulled toward the mountain. They pulled so hard that the snails turned round.",
	},
	"page_2": {
		"barnaby": "Your gran could never find her glasses. She'd turn my whole inn upside down for them. They were on her head. They were always on her head.",
		"thessaly": "'A fever.' My old books have seven words for a volcano. One of them also means 'forehead'. So people used to know.",
		"sorrel": "If somebody has a fever, you don't warm your hands on them. And that's just what we've been doing.",
		"isolde": "Moira told me that she'd gone up to the crater for the view. I knew it wasn't true. I didn't ask.",
	},
	"chapter_2": {
		"fennick": "It said thank you! It did! It was more of a hum. I've written it down as 'mmm', with three m's.",
		"pim": "Every oven in the row came up perfect this morning. All by themselves. I said good morning to mine, just in case.",
		"sorrel": "My medicines kept their colour for two whole days. I haven't changed anything. I think that it was you.",
		"juniper": "Put your hand on the ground. Can you feel it? It's calmer. Like somebody who has finally sat down.",
		"orin": "That light on the east ridge is getting bigger. I can't explain it at all, and I'm enjoying that.",
		"barnaby": "Slept the night through, the whole inn did. First time I've had to wake people for breakfast.",
		"nettie": "The box marked M. stopped rattling. It purred. I don't stock things that purr. I'm keeping it.",
		"isolde": "You poured in twelve potions? Moira could only manage one. She cried all the way home. I should have told you that sooner.",
		"kito": "I've moved the crater on my map from 'avoid' to 'visit, politely'.",
		"lumi": "New verse! 'What was borrowed, pour again, and the mountain breathes like rain.' The snails nearly got it.",
	},
	"page_3": {
		"nettie": "Moira gave all her tools names, you know! She'd say good morning to the hammer! I bought a spoon from her once, and she asked me to be patient with it!",
		"juniper": "Nine nights! She told me she'd been away looking at orchids. I thought she smelled of moss.",
		"marlow": "I've sold three of those old stones as doorsteps. I really wish that I hadn't.",
		"orin": "Every leaf on the tree turned to look at her. I've waited all my life for one star to do that.",
	},
	"chapter_3": {
		"juniper": "The root's gone back down by itself. It left a flower. I've told all the others to be nice to it.",
		"thessaly": "I said good evening to our Waystone last night. Out loud. In the street. I regret nothing.",
		"sorrel": "I counted the pulse in that root. Sixty-one beats a minute. Before you came it was nine. So yes, it has a pulse.",
		"isolde": "There was a stone in the plaza when I was a girl. My father had it taken up. It was in the way of the market. ...I had forgotten that until this morning.",
		"vesper": "I've started a new page in my ledger: 'Things the town has said to us.' I don't know what to write yet.",
		"barnaby": "Every candle in the Crescent leaned the same way at supper. East. Then they straightened up, like they'd been caught listening.",
		"fennick": "So a Waystone is for TALKING! And the travelling is only the echo! I need to sit down!",
		"zahra": "The lanterns don't pull toward the mountain any more. Now they nod. In thirteen years I've never seen that.",
	},
	"page_4": {
		"isolde": "Orin didn't say good morning today. He looked at me as if he had a question, and then he went the other way round the fountain. ...He has every right to.",
		"orin": "I've written down what I want to ask Isolde. It's one line. I keep crossing it out and writing the same line again.",
		"thessaly": "I have three star charts with that star on them, and one without it. I thought that the fourth one was a mistake.",
		"barnaby": "So that's where your gran went in the evenings. She came back smelling of lamp oil, and told me that she'd been out walking.",
	},
	"chapter_4": {
		"barnaby": "Orin and Isolde both came in for soup last night. They sat at opposite ends of the room. I've never known a room so long.",
		"orin": "I haven't slept. I've been looking at my star all night. I gave it the same name as before.",
		"marlow": "Three boats came in past the point last night, and every one of them asked who the new keeper was. I said she was very good and very busy.",
		"wren": "I've made a hat with a star on it. It's subtle. The star is this big. It lights up.",
		"isolde": "I looked up last night. I stood in the middle of the plaza like a girl and looked up. Thank you, dear.",
		"odile": "Everyone wants midnight blue all of a sudden. With one single stitch of silver. Up here, by the collar.",
		"fennick": "It isn't bolted on! I checked! It just stays up there, because it's fed properly! Everything makes SENSE if you feed it properly!",
		"kito": "I steer by it already. Mapmakers aren't meant to have favourites. That one's my favourite.",
		"lumi": "The last verse has a star in it! We always sang 'stone' there, and it never rhymed!",
	},
	"page_5": {
		"thessaly": "You've found the last one. I can see it on you. No, don't read it to me. Read it to her first. I have waited eleven years for that page, and I find that I can wait until she's ready.",
		"fennick": "You've gone all quiet! Is it the last page? Is it a BIG thing? You don't have to say! I'll just stand here with the good stool, in case!",
		"pim": "The cakes are gone? Crumbs and all? She always SAID that somebody ate them. I thought that she meant the birds. Oh, Gran.",
	},
	"chapter_5": {
		"isolde": "They asked me why the ridge moved. I opened my mouth to say that it was melting snow, and I stopped. I said, 'Ask me at the festival.' It isn't the truth yet, dear. But it isn't a lie.",
		"pim": "It's SPRING! It came in one night! I've had the oven going since four, and I don't even know who it's for! It feels like it's somebody's birthday!",
		"sorrel": "That ridge turned over in the night. Rocks don't do that. I asked the mayor, and she went white, and said to ask her at the festival.",
		"juniper": "Everything I planted this week came up facing the mountain. Do you know why? You've gone pink, dear. Tell me when you're ready.",
		"vesper": "Twenty-two people have asked me what moved on the ridge. I sent them all to the mayor. She sent them all back again.",
		"barnaby": "I left your gran's room just as it was. But I've opened the window, now. It has a view of the ridge. I'd never noticed. I keep on thinking that I ought to wave.",
		"odile": "Now that the snow has gone, that ridge looks like a shoulder. I've made clothes for a great many shoulders, darling. I know one when I see it.",
		"orin": "There's a light on the ridge that goes on, and off, and on. I timed it. Nine to the minute. I had it down as a signal. I've crossed that out. I think it's a pulse.",
		"zahra": "The snails won't use the ridge path any more. They go round, on tiptoe. Have you ever seen a snail on tiptoe? Neither had I.",
		"kito": "I've drawn that ridge four times, and it keeps on moving. I've written 'Here is', and left the rest empty.",
		"lumi": "I sang all six verses last night, from the camp, up at the ridge. The snails did the low part. I think that something hummed. I'm not going to say it aloud again in case it isn't true.",
	},
	"chapter_6": {
		"isolde": "I slept until nine. I haven't done that since I was a girl. Orin won't talk to me yet, and he's right. I only wish he'd wear his scarf.",
		"barnaby": "People come in here and say that they half knew. They didn't. They only wish that they'd been kinder to her.",
		"vesper": "Isolde asked me if she ought to resign. I told her no. Then I went and sat by the fountain for a while.",
		"pim": "It's funny, but I'd got used to Gran's lamp. So I lit it again, with my own oil. It's smaller. It's MINE, though. I put it on the wall every night, with a bun, so she can see it.",
		"thessaly": "I've started a new ledger. The first page says, 'What we were told, and what was so.' She came in herself to write the first line.",
		"sorrel": "All that medicine I threw away because it was grey, and it wasn't my fault. I told Isolde that I'm angry. I also sent her something for her knees.",
		"fennick": "So we have to turn the Gate round! Not open it! Round! So it pours the OTHER WAY! I've got a drawing! It's mostly arrows!",
		"juniper": "Everyone's planting something. Even Marlow. He's planted a coin. I didn't have the heart.",
		"odile": "Half the town wants mending done all of a sudden. Old things. Things they'd stopped wearing. I think I understand it.",
		"orin": "Isolde used to bring me cocoa and ask what I was looking for. She knew what I was looking for. I'm not ready to forgive her yet. I will be.",
		"marlow": "I went and gave the harbour fee. Six years late. The box was quite surprised.",
		"nettie": "I gave back a spoon! Somebody's actual spoon! It felt terrible, and then it felt wonderful!",
		"wren": "She wore my hat. For the speech. She didn't say anything about it. She just wore it. I've had to sit down several times.",
		"zahra": "I've stood in a great many squares. I never saw one go so quiet, or get so warm afterwards.",
		"garrick": "So that's who it is, breathing down there. I'd told folk. They said that it was the pumps. ...I'll take her up some coal.",
	},
	"drawing_seen": {
		"barnaby": "Half my guests say we should never light another lamp. The other half want to know who's going to warm their bath. I just keep pouring tea.",
		"sorrel": "I made a tonic this morning, the way I used to, before I started changing everything. It was fine. It was always fine. I had to sit down for a bit.",
		"garrick": "I dig coal. Coal burns. Nobody has to get smaller for it. First time I've thought well of coal in years.",
		"vesper": "I have made two lists: what the town can live without, and what it can make for itself. The second one is longer. I checked it twice.",
		"orin": "I said good morning to Isolde today. It wasn't a very good one. But I said it.",
	},
	"gate_turned": {
		"nettie": "My whole shop turned round with it! The spoons all point at the mountain now! I'm leaving them!",
		"orin": "I watched the Gate through my telescope. It pointed at us for eleven years. Now it points at the mountain.",
		"isolde": "I felt the Gate turn. I felt it in my teeth, dear. And then it was over.",
	},
	"chapter_7": {
		"isolde": "I held the lantern alone when we shut the Gate. This time we held it together. That's a great deal lighter, dear.",
		"fennick": "It WORKS! It works BACKWARDS! That's the same as working! That's BETTER than working!",
		"thessaly": "I found the missing page! It was in an old cookery book. 'We will look after her as she looks after us.' With forty names under it.",
		"pim": "The ovens are a bit slower. I don't mind. The buns come out rounder. I think they like having the time.",
		"vesper": "Entry. 'Paid, first instalment.' I underlined it twice. I have never underlined anything twice.",
		"sorrel": "The dragon has a good colour and a good weight, and I can't see through her any more. She's getting better.",
		"orin": "I told Isolde that I was still cross. She said, 'I know, dear. Mind the step.' I've been round for cocoa since.",
		"odile": "I'd planned four hundred ells of blanket for that dragon, and then she went and grew a mane! It's a very good mane. I took notes.",
		"juniper": "Roses, dear. In the shade. In the wrong month. Every one of them facing north.",
		"barnaby": "I put a sign in the window. 'Room with a view of the dragon.' I've had to start a waiting list.",
		"marlow": "I've a stall full of souvenirs and I can't bring myself to charge for them. I'm not well.",
		"wren": "She has a crest! On her head! Like a HAT! She was one of us the whole time!",
		"nettie": "Something is knocking on the little sky island! I heard it from the roof. Tap, tap. Very politely.",
		"zahra": "Our lanterns have pointed at that mountain for thirteen years. Now they've stopped. I think that they were pointing at her.",
		"kito": "I had to draw a whole dragon. I ran out of page. I've glued on another page.",
		"lumi": "Our song doesn't have a last verse any more. It just starts again from the beginning!",
	},
	"letter_found": {
		"barnaby": "She's been up THERE? I've waved at that island! I wave at everything!",
		"isolde": "Up THERE? All this time? I thought that she'd gone somewhere far away, so that she needn't look at me. ...There has always been one cloud on that island that never went anywhere. I must have looked at it every day at four o'clock. It never crossed my mind that it was somebody.",
		"sorrel": "Eleven years on cold rock. With HER knees. Oh, I shall have words. I shall have ointment, and words.",
	},
	"chapter_8": {
		"moira": "It's your workshop, my love. I'm only here to admire it, and to get in the way.",
		"barnaby": "I took her up a tray. She'd made the bed. I'd made the bed. We'd both made the bed. Best morning of my life.",
		"isolde": "We stopped there until the lamps came on. I said all of it, dear. I'd thought that eleven years would take a great deal longer than one pot of tea.",
		"pim": "She likes buns! Both of them do! The big one had four dozen, and {little} fell asleep in the tray!",
		"thessaly": "She brought the book back. Eleven years overdue. I'd worked out the fine. I ate the piece of paper.",
		"orin": "Moira apologised about the star. I said there was a better one now. She said, 'I know. I steered by it.' I had to go outside.",
		"fennick": "She looked at my drawing! She said the arrows were VERY GOOD ARROWS!",
		"vesper": "Fourteen families went, that first winter. I've had four letters this week. They can see the light from the next island along. They ask if their houses are still here. I have written 'Yes' four times. I underlined it.",
		"sorrel": "Your grandmother has been giving herself away by the spoonful for eleven years. She's to have soup, and sleep, and nobody's to be brave at her. I give it a month. And I was right about the knees.",
		"juniper": "{Little} landed in the tulips. All of them. I didn't even mind. I've planted more tulips, to be landed in.",
		"nettie": "That box marked M! It was HERS! It had her spare glasses in it! And a sandwich! We don't talk about the sandwich!",
		"odile": "I'm making {little} a scarf. She'll have outgrown it by Thursday. I'm making seven.",
		"marlow": "She knew my name. I've never met the woman! She said, 'You're the one who rowed in with no light to steer by. I saw you, from up there. I'd have held one up, if I'd had a hand free.' ...I've had to go and sit in the boat for a bit.",
		"wren": "Your gran wore a hat of mine to supper, and {little} ATE it! It's the greatest review I've ever had!",
		"zahra": "She rode with us a season, with something in her shawl that she never once put down, and at every stop she got off with an envelope and came back without it. I never asked. I asked her today where she'd been going. She said, 'Up.'",
		"kito": "New map. No dragons on it that say 'was'. Two that say 'is'. I'm retiring that font.",
		"lumi": "She taught me the first verse! Nobody had the FIRST one! It's only two words! It's just 'good evening'!",
	},
}

## The spring stones: colours each one steps through, and the answer (dawn, noon, night).
const STONE_COLORS := [Color("8fe0e8"), Color("ff9ab8"), Color("ffd24a"), Color("8a6cff")]
const STONE_ANSWER := [1, 2, 3]
const STONE_WORDS := ["pale blue", "rose", "gold", "violet"]
const STONE_CARVED := ["half a sun, coming up over a line", "a whole sun, high up", "a crescent moon"]
## The forge vents breathe in this order, a beat apart, then rest before they start over.
const BREATHS := [2, 0, 3, 1, 2]
const BEAT := 0.95
const REST := 2.4
## The turning stones before the Elder Tree, four to a row: which edges each one's root leaves by
## (1 north, 2 east, 4 south, 8 west) before it is turned. The light comes in from the west at the
## start of the middle row and has to leave east at its end.
const ROOTS := [3, 5, 3, 5, 3, 5, 5, 3, 5, 3, 3, 3]
const ROOTS_AT_FIRST := [3, 0, 0, 1, 1, 1, 1, 3, 1, 2, 2, 1]
const ROOT_IN := 4
## The tide lamps, three to a row, as they are found. Touching one turns it and those beside it,
## before it and behind it.
const LAMPS_AT_FIRST := [false, false, false, false, true, false, false, false, true]
## The three bamboo cups: how much each can hold, starts with, and holds once the water is shared.
const CUP_SIZES := [8, 5, 3]
const CUPS_AT_FIRST := [8, 0, 0]
const CUPS_SHARED := [4, 4, 0]
const ROOT_OUT := 7
## The Moon Gate's rings, outer to inner: eighths of a turn each moon starts from the top, and the
## two rings every wheel drags.
const RINGS_AT_FIRST := [3, 5, 4]
const WHEELS := [[0, 1], [1, 2], [2, 0]]
## How many times the egg knocks, each time it is answered.
const KNOCKS := [2, 3, 1, 4]

var stones: Array[int] = [0, 0, 0]
var answered: Array[int] = []   # bells rung right so far
var roots: Array[int] = []      # quarter turns of each stone
var lamps: Array[bool] = []     # which tide lamps burn
var cups: Array[int] = []       # measures of water in each cup
var rings: Array[int] = []      # eighths of a turn past the top for each moon
var knock_round := 0            # how many of the egg's knocks have been answered
var knocks := 0                 # the witch's own, so far, this time
var poured := 0                 # potions given back at the Gate
var lifted := -1                # the cup in the witch's hands
var _told: Dictionary = {}   # "flag|npc" -> true


func _ready() -> void:
	roots.assign(ROOTS_AT_FIRST)
	lamps.assign(LAMPS_AT_FIRST)
	cups.assign(CUPS_AT_FIRST)
	rings.assign(RINGS_AT_FIRST)
	Factory.given.connect(_on_given)
	StoryState.changed.connect(changed.emit)
	Factory.machine_added.connect(func(_cell): _look_for_build.call_deferred())
	StoryState.changed.connect(func(): _look_for_build.call_deferred())


## Finishes a step that waits for something to be built, once it stands in the right place.
func _look_for_build() -> void:
	var step := current()
	if step.has("build") and _built(step) != Vector3.INF:
		_finish(step)
		raised.emit(step.done)


## Where what `step` asked for stands, or INF.
func _built(step: Dictionary) -> Vector3:
	var s: Array = Island.PEAK_SITES[step.site]
	for cell: Vector2i in Factory.machines:
		var at := Factory.cell_to_world(cell)
		if Factory.machines[cell].type == step.build and Vector2(at.x - s[0].x, at.z - s[0].y).length() < step.near:
			return at + Vector3.UP * Factory.height_of(cell)
	return Vector3.INF


## The stone by the Elder Tree that good evening is said to, or INF if it has been taken away again.
func speaker() -> Vector3:
	return _built(STEPS.filter(func(s: Dictionary) -> bool: return s.done == "stone_raised")[0])


func _on_given(cell: Vector2i, count: int) -> void:
	var step := current()
	if not step.has("pour"):
		return
	var at := Factory.cell_to_world(cell)
	var to := target()
	if Vector2(at.x - to.x, at.z - to.z).length() >= step.near and not Warmth.at_gate(cell):
		return
	poured += count
	if poured >= step.pour:
		_finish(step)
		raised.emit(step.done)


## The witch has stopped knocking: was it as many as the egg did?
func answer() -> bool:
	var right: bool = knocks == KNOCKS[knock_round]
	knocks = 0
	if right:
		knock_round += 1
		if knock_round == KNOCKS.size():
			knock_round = 0
			_finish(current())
			raised.emit("egg_answered")
	return right


## The stones the light reaches, following the roots from where it comes in.
func root_flow() -> Array[int]:
	var lit: Array[int] = []
	var next := [ROOT_IN] if _root_edges(ROOT_IN) & 8 else []
	while not next.is_empty():
		var i: int = next.pop_back()
		if i in lit:
			continue
		lit.append(i)
		for way: Array in [[1, 4, 0, -1], [2, 8, 1, 0], [4, 1, 0, 1], [8, 2, -1, 0]]:
			var x: int = i % 4 + way[2]
			var y: int = i / 4 + way[3]
			if _root_edges(i) & way[0] and x >= 0 and x < 4 and y >= 0 and y < 3 and _root_edges(y * 4 + x) & way[1]:
				next.append(y * 4 + x)
	return lit


func _root_edges(i: int) -> int:
	return ((ROOTS[i] << roots[i]) | (ROOTS[i] >> (4 - roots[i]))) & 15


## The step the story is waiting on, or {} before it starts and after it ends.
func current() -> Dictionary:
	if not StoryState.has_flag("pim_delivery_done"):
		return {}
	for step: Dictionary in STEPS:
		if not StoryState.has_flag(step.done):
			return step
	return {}


## What someone has to say for the story right now, or [].
func lines_for(npc: String) -> Array:
	var step := current()
	return step.lines if step.get("npc", "") == npc and _paid(step) and (Festival.lanterns_lit() or not step.has("festival")) else []


func _paid(step: Dictionary) -> bool:
	return Factory.bag_missing(step.get("need", {})).is_empty()


func _finish(step: Dictionary) -> void:
	if step.has("calls"):
		Festival.call_soon()
	if step.has("need"):
		Factory.spend(step.need)
	for item in step.get("gives", {}):
		Factory.add_items(item, step.gives[item])
	StoryState.set_flag(step.done)


## The chapter being told: the current step's, or the last one that was.
func chapter() -> int:
	if not current().is_empty():
		return current().get("chapter", 0)
	return STEPS[-1].chapter if StoryState.has_flag(STEPS[-1].done) else 0


func title() -> String:
	return CHAPTERS[chapter()].title


## Which vent is breathing `t` seconds in, or -1.
static func breath(t: float) -> int:
	var at := fmod(t, BREATHS.size() * BEAT + REST)
	return BREATHS[int(at / BEAT)] if at < BREATHS.size() * BEAT and fmod(at, BEAT) < BEAT * 0.6 else -1


## What was to be made with somebody has been made.
func cooked(id: String) -> void:
	if current().get("cook", "") == id and _paid(current()):
		_finish(current())


func finish_talk(npc: String) -> void:
	var step := current()
	if step.get("npc", "") == npc and _paid(step):
		_finish(step)


## A line about recent events, said once by each person, or "".
func news(npc: String) -> String:
	for flag: String in NEWS:
		var key := "%s|%s" % [flag, npc]
		if StoryState.has_flag(flag) and NEWS[flag].has(npc) and not _told.has(key):
			_told[key] = true
			return NEWS[flag][npc]
	return ""


## The prompt for a story object, or "" while it has nothing to offer.
func hint(object: String) -> String:
	var kind := object.get_slice(":", 0)
	if current().get("object", "") != kind or current().has("cook"):
		return ""
	if kind == "basin":
		var potions: int = current().need.moon_potion
		return "E  Pour in %d Moon Potions" % potions if _paid(current()) else "It takes %d Moon Potions. You have %d" % [potions, Factory.totals.get("moon_potion", 0)]
	if kind == "cup":
		var i := object.get_slice(":", 1).to_int()
		if lifted < 0:
			return "E  Lift the cup" if cups[i] > 0 else "This cup is empty"
		return "E  Put it back" if lifted == i else ("E  Pour into this one" if cups[i] < CUP_SIZES[i] else "This cup is full")
	if kind == "stone":
		var which := object.get_slice(":", 1).to_int()
		return "E  Turn the crystal · Carved: %s · Crystal: %s%s" % [STONE_CARVED[which], STONE_WORDS[stones[which]], ". The stone hums" if stones[which] == STONE_ANSWER[which] else ""]
	if kind == "beacon":
		return "E  Feed the lamp" if _paid(current()) else "It wants 3 Glowing Lanterns and 4 Star Ore"
	if kind == "keyhole":
		return "E  Turn the key" if _paid(current()) else "It wants a Moon Gate Key"
	if kind == "nest":
		return "E  Tuck the egg in" if _paid(current()) else "It wants 6 Ember Coal to keep it warm. You have %d" % Factory.totals.get("ember_coal", 0)
	return {"letter": "E  Read the letter", "egg": "E  Knock", "wheel": "E  Turn the wheel", "trunk": "E  Open the trunk", "stone": "E  Turn the crystal", "page": "E  Take the page", "vent": "E  Ring the bell", "page2": "E  Take the page",
		"root": "E  Turn the stone", "page3": "E  Take the page", "lamp": "E  Touch the lamp", "page4": "E  Take the page",
		"page5": "E  Take the page", "heart": "E  Put your hand on it", "greeting": "E  Say good evening"}[kind]


## Uses a story object. True when that finished a step.
func use(object: String) -> bool:
	if hint(object) == "" or object == "greeting" and speaker() == Vector3.INF or not _paid(current()):
		return false
	if object.begins_with("stone"):
		var i := object.get_slice(":", 1).to_int()
		stones[i] = (stones[i] + 1) % STONE_COLORS.size()
		touched.emit("stone:%d" % i, stones[i] == STONE_ANSWER[i], [])
		if stones != STONE_ANSWER:
			changed.emit()
			return false
	elif object.begins_with("vent"):
		var i := object.get_slice(":", 1).to_int()
		var right: bool = BREATHS[answered.size()] == i
		if right:
			answered.append(i)
		else:
			answered.clear()
		rang.emit(i, right)
		if answered.size() < BREATHS.size():
			changed.emit()
			return false
	elif object.begins_with("root"):
		var i := object.get_slice(":", 1).to_int()
		roots[i] = (roots[i] + 1) % 4
		if not ROOT_OUT in root_flow() or not _root_edges(ROOT_OUT) & 2:
			changed.emit()
			return false
	elif object.begins_with("lamp"):
		var i := object.get_slice(":", 1).to_int()
		var others := []
		for k in 9:
			if absi(k % 3 - i % 3) + absi(k / 3 - i / 3) <= 1:
				lamps[k] = not lamps[k]
				if k != i:
					others.append(k)
		touched.emit(object, lamps[i], others)
		if false in lamps:
			changed.emit()
			return false
	elif object.begins_with("cup"):
		var i := object.get_slice(":", 1).to_int()
		if lifted < 0:
			lifted = i if cups[i] > 0 else -1
		else:
			var n := mini(cups[lifted], CUP_SIZES[i] - cups[i]) if lifted != i else 0
			cups[lifted] -= n
			cups[i] += n
			if n > 0:
				touched.emit(object, cups[i] == 4, [lifted, n])
			lifted = -1
		if cups != CUPS_SHARED:
			changed.emit()
			return false
	elif object == "egg":
		knocks += 1
		knocked.emit()
		return false
	elif object.begins_with("wheel"):
		for ring: int in WHEELS[object.get_slice(":", 1).to_int()]:
			rings[ring] = (rings[ring] + 1) % 8
		if rings != [0, 0, 0]:
			changed.emit()
			return false
	_finish(current())
	return true


## Where the story points: a world position, or INF when it isn't a place.
func target() -> Vector3:
	var step := current()
	if step.has("site"):
		var s: Array = Island.PEAK_SITES[step.site]
		return Vector3(s[0].x, s[2], s[0].y)
	if step.has("festival") and not Festival.lanterns_lit():
		return Town.PLAZA
	if step.has("npc"):
		return Town.place(Town.scheduled(step.npc)[0])[0]
	match step.get("object", ""):
		"trunk":
			return Town.center("inn")
		"table", "counter":
			return Beside.spot(step.cook)
		"stone", "page":
			var s: Array = Island.PEAK_SITES.springs
			return Vector3(s[0].x, s[2], s[0].y)
		"vent", "page2", "basin":
			var s: Array = Island.PEAK_SITES.forge
			return Vector3(s[0].x, s[2], s[0].y)
		"root", "page3":
			var s: Array = Island.PEAK_SITES.elder
			return Vector3(s[0].x, s[2], s[0].y)
		"greeting":
			var s: Array = Island.PEAK_SITES.elder
			return speaker() if speaker() != Vector3.INF else Vector3(s[0].x, s[2], s[0].y)
		"lamp", "page4", "beacon":
			var s: Array = Island.PEAK_SITES.beacon
			return Vector3(s[0].x, s[2], s[0].y)
		"cup", "page5":
			var s: Array = Island.PEAK_SITES.bamboo
			return Vector3(s[0].x, s[2], s[0].y)
		"letter", "nest", "egg":
			var isle: Dictionary = SkyIslands.LIST.sky_west
			return Vector3(isle.center.x, isle.y, isle.center.y) + (NestProps.CRATE if step.object == "letter" else NestProps.EGG)
		"wheel", "keyhole":
			var s: Array = Island.PEAK_SITES.gate
			return Vector3(s[0].x, s[2], s[0].y)
		"heart":
			var s: Array = Island.PEAK_SITES.dragon
			return Vector3(s[0].x + 2.0, s[2], s[0].y + 8.5)
	if step.get("done", "") == "fountain_fixed":
		return Waterway.target() if Quests.is_active("vesper_fountain") else Town.door("guild")[0]
	return Vector3.INF


## What the current step asks for, or "".
func goal() -> String:
	var step := current()
	if step.get("done", "") == "fountain_fixed" and Quests.is_active("vesper_fountain"):
		return Quests.clue("vesper_fountain")
	if step.has("need"):
		var parts := []
		for item in step.need:
			parts.append("%d/%d %s" % [mini(Factory.totals.get(item, 0), step.need[item]), step.need[item], Factory.ITEMS[item].name])
		return "%s: %s" % [step.goal, ", ".join(parts)]
	if step.get("object", "") == "greeting" and speaker() == Vector3.INF:
		return STEPS.filter(func(s: Dictionary) -> bool: return s.done == "stone_raised")[0].goal
	if step.has("pour"):
		return "%s: %d/%d given" % [step.goal, poured, step.pour]
	if step.has("festival") and not Festival.lanterns_lit():
		var day := Festival.next_day("lantern")
		return "%s. It's on for one evening: %s, from %d:00 to 23:30, on the plaza" % [step.goal, "today" if day == Town.day() else "day %d" % day, int(Festivals.ALL.lantern.opens)]
	return step.get("goal", "")


func objective(from: Vector3) -> String:
	if current().is_empty():
		return ""
	var to := target() - from
	var way: String = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(atan2(to.z, to.x) / (PI / 4.0)), 8)]
	return "%s: %s (%d m %s)" % [title(), goal(), int(Vector2(to.x, to.z).length()), way]


func pages() -> Array:
	var out := []
	for flag in PAGES:
		if StoryState.has_flag(flag):
			out.append(PAGES[flag].map(StoryState.address))
	return out


func to_save() -> Dictionary:
	return {"stones": stones.duplicate(), "answered": answered.duplicate(), "roots": roots.duplicate(), "lamps": lamps.duplicate(), "cups": cups.duplicate(), "rings": rings.duplicate(), "poured": poured, "knock_round": knock_round, "told": _told.keys()}


func from_save(data: Dictionary) -> void:
	stones = [0, 0, 0]
	var kept: Array = data.get("stones", [])
	for i in mini(kept.size(), 3):
		stones[i] = clampi(int(kept[i]), 0, STONE_COLORS.size() - 1)
	lifted = -1
	cups.assign(CUPS_AT_FIRST)
	var held: Array = data.get("cups", [])
	if held.size() == 3:
		cups.assign(held.map(func(n): return int(n)))
	lamps.assign(LAMPS_AT_FIRST)
	var burning: Array = data.get("lamps", [])
	for i in mini(burning.size(), 9):
		lamps[i] = bool(burning[i])
	poured = int(data.get("poured", 0))
	knock_round = clampi(int(data.get("knock_round", 0)), 0, KNOCKS.size() - 1)
	knocks = 0
	rings.assign(RINGS_AT_FIRST)
	var moons: Array = data.get("rings", [])
	for i in mini(moons.size(), 3):
		rings[i] = posmod(int(moons[i]), 8)
	roots.assign(ROOTS_AT_FIRST)
	var turned: Array = data.get("roots", [])
	for i in mini(turned.size(), roots.size()):
		roots[i] = posmod(int(turned[i]), 4)
	answered.clear()
	for vent in data.get("answered", []):
		answered.append(int(vent))
	_told = {}
	for key in data.get("told", []):
		_told[key] = true
	changed.emit()
