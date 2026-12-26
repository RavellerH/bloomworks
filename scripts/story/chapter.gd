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
	{"title": "Chapter Four", "name": "An Honest Light"},
	{"title": "Chapter Five", "name": "Share Evenly"},
	{"title": "Chapter Six", "name": "What Isolde Said"},
	{"title": "Chapter Seven", "name": "The Other Way Round"},
	{"title": "Chapter Eight", "name": "Good Evening"},
]
## What she still doesn't know while each chapter is being told, and who might (the journal's last lines).
const OPEN := [
	["Why Gran went, and why everybody changes the subject.", "Isolde. She answers a little too quickly. And Thessaly, who has been asked not to ask."],
	["Whatever it is that's warm down there.", "Fennick has been up to the old forge. He hammered on it. Nobody's tried listening."],
	["What was promised, and to whom.", "The ground, if I ask it nicely. Juniper talks to it. Sorrel would know if it's ill."],
	["Who else was never told, and what they've made of it since.", "Orin. He's still looking at the place where it was."],
	["What's at the other end of the tap.", "Somebody used to bake for it. Pim would know. And then I think that I have to ask Isolde."],
	["What they'll do, when they hear.", "Nobody can tell me that. Only Isolde can say it, and only they can answer."],
	["If it can be made to go the other way. And where Gran is.", "Fennick. He's got a drawing."],
	["What the dragon asked Gran to look after.", "Somebody's tapping, up on the smallest island. I could just go and see."],
]
## Steps in order. done: flag it sets. npc + lines, or object: how it is finished; or build:
## a machine to put up within `near` metres of a PEAK_SITES place (`site`), or pour: potions to give there. need: what a step
## takes from the bag. gives: what it puts there. chapter: which one it belongs to (default the first).
## calls: holds the Lantern Festival soon. festival: only while it is on. choices: what the witch can
## say at the end, and the answers.
const STEPS := [
	{"done": "fountain_fixed", "goal": "Find out why the plaza fountain is dry. Ask at the guild board, or go up to the fountain and listen"},
	{"done": "met_mayor", "npc": "isolde", "goal": "The mayor heard the fountain come back on. Talk to Isolde",
		"lines": [
			"So it was you who fixed the fountain. I heard it from my office. Eleven years, and I still knew that sound.",
			"When I was a girl this town was half empty, and there was no witch. Then your grandmother came home. She and I lit the lamps again, one by one, and people moved back.",
			"Lately they've been leaving again. It's the cold winters, I think. ...Where is she? Oh, travelling. Witches travel. Don't worry about it, dear.",
			"She kept a room at the Crescent Inn. Barnaby has never rented it to anyone else. Go and ask him about it.",
		]},
	{"done": "room_open", "npc": "barnaby", "goal": "Ask Barnaby about Moira's room at the Crescent Inn",
		"lines": [
			"Moira's room? Aye. She paid for ten years in advance. The money ran out last spring, but I didn't want to say anything.",
			"She told me one thing before she left: 'Open the room for the person who fixes the fountain.' I thought she was joking.",
			"Here's something I've never told anyone. That door is always warm. Every night, for eleven years.",
			"I've unlocked it for you. It's at the back, past the stairs. I'll wait out here, if you don't mind.",
		]},
	{"done": "journal_found", "object": "trunk", "goal": "Open the trunk in Moira's room, at the back of the Crescent Inn"},
	{"done": "pages_known", "npc": "thessaly", "goal": "Show the torn journal to Thessaly at Quill & Candle",
		"lines": [
			"This is Moira's handwriting. And look here: five pages have been cut out. Somebody cut a page out of my town ledger too, with the same knife.",
			"So she cut them out herself. Nobody stole them. She hid them, because she was afraid of who might read them.",
			"She left a clue to the first one: 'where the mountain keeps its only warmth.' That must be the hot springs, on the west side of Frostpeak.",
			"Then it says 'dawn, then noon, then night'. I think that's how you open whatever is there. Bring me the page when you find it. And be careful.",
		]},
	{"done": "springs_solved", "object": "stone", "goal": "Go to the hot springs on the west side of Frostpeak. Each of the three stones has a time of day carved on it. Set its crystal to the colour of the sky at that time"},
	{"done": "page_1", "object": "page", "goal": "Take the journal page from between the stones"},
	{"done": "chapter_1", "npc": "isolde", "goal": "Read the first page to Isolde",
		"lines": [
			"Put that away. Please. ...No, wait. Read it to me. I should hear it.",
			"The Moon Gate never broke. Your grandmother and I shut it down on purpose, the same night Orin's star went out. After that the lamps got weaker, and then the ovens. By spring, fourteen families had left.",
			"I told everyone it had broken by itself. I thought that was kinder. I've been lying to them for eleven years, and I've felt bad about it every day.",
			"You want to know where its power came from? Moira wrote that down in the other four pages. Find them first, dear. Then come back, and you can be as angry with me as you like.",
		]},
	{"chapter": 1, "done": "page_2_traced", "npc": "thessaly", "goal": "Four pages are still missing. Show the first one to Thessaly",
		"lines": [
			"'The first people here did not build doors. They built taps.' So the Moon Gate isn't a door at all. Something flows out of it.",
			"Turn the page over. She pressed so hard that the writing from the next page came through. Hold it near the candle... there.",
			"'The old forge breathes. Listen first.' There's an old forge on the edge of the Ember Crater. The second page must be there.",
			"'Listen first.' Fennick says that all the time. Ask him where he got it from.",
		]},
	{"chapter": 1, "done": "horn_asked", "npc": "fennick", "goal": "Ask Fennick at the Copper Kettle Lab about the words 'listen first'",
		"lines": [
			"'Listen first, Fennick, then hammer.' Your gran used to say that to me! She stood right there when she said it!",
			"I went to that forge once! There are four vents in the ground, and they puff out steam! I thought it was just noise, so I hit things with a hammer. Nothing happened!",
			"But what if the vents puff in a certain order? What if you have to copy it? You'd need to hear them properly. You'd need a listening horn!",
			"I can make one! Bring me two Moon Glass, two Clay Bricks and three Planks!",
		]},
	{"chapter": 1, "done": "horn_made", "npc": "fennick", "goal": "Bring Fennick 2 Moon Glass, 2 Clay Bricks and 3 Planks for a listening horn", "need": {"moon_glass": 2, "clay_brick": 2, "plank": 3},
		"lines": [
			"Glass to hear with, brick against the heat, wood for the handle. And... done! I wanted to put wheels on it, but I didn't!",
			"Here's what I think you do. Watch which vent puffs first, then second, and so on. Each vent has a bell. Ring the bells in the same order. And take your time! I never do!",
			"If you find out what's down there, will you come and tell me? Please? Whatever it is!",
		]},
	{"chapter": 1, "done": "forge_answered", "object": "vent", "goal": "Go to the old forge on the east edge of the Ember Crater. Watch the order the vents puff in, then ring the bells in the same order"},
	{"chapter": 1, "done": "page_2", "object": "page2", "goal": "The forge is open. Take the second page from inside"},
	{"chapter": 1, "done": "page_2_read", "npc": "fennick", "goal": "Read the second page to Fennick, as you promised",
		"lines": [
			"Read me the part about the cauldrons again.",
			"So that's why nobody ever found a fire down there. There isn't one! Something alive is keeping us warm! And I've spent years trying to build a better stove!",
			"Your gran tried to give some of the warmth back. But she only had her own two hands, so it wore her out. You've got a WORKSHOP! Your machines run on magic you put in yourself, and they keep working while you sleep! They don't take anything from down there! I checked!",
			"So let's give something back! Pour twelve Moon Potions into the basin at the forge. I don't think anyone but her has ever done that!",
		]},
	{"chapter": 1, "done": "chapter_2", "object": "basin", "goal": "Pour 12 Moon Potions into the basin at the old forge", "need": {"moon_potion": 12}, "gives": {"starmetal_ingot": 3}},
	{"chapter": 2, "done": "root_seen", "npc": "juniper", "goal": "Something strange is growing in Juniper's flower beds. Go and see her",
		"lines": [
			"Oh good, you're here. Careful, don't step on that. Look.",
			"This root came up last night, right through my flower bed. It isn't from anything I planted. And it's glowing.",
			"I followed it to the east wall. It goes on towards Mossveil. I think it comes from the Elder Tree, and that's half a mile away.",
			"But it's dry. It's cracked all along here. Could you ask Sorrel if she has something for a root that needs water badly?",
		]},
	{"chapter": 2, "done": "balm_asked", "npc": "sorrel", "goal": "Ask Sorrel at the Starlight Apothecary how to treat a dried-out root",
		"lines": [
			"A glowing root, under the town. And Juniper sent you to me for ointment. Of course she did.",
			"I can make a balm, but it won't last. Every medicine I make goes grey by evening. I've tried new jars and new water. I'm starting to think that it's me.",
			"Your potions don't go grey. I bought one from Marlow and watched it all night. It was still bright in the morning. I was very annoyed.",
			"So we'll make it together. Bring two Glowcap Salves and two Spring Water. You do the mixing, and I'll tell you what you're doing wrong.",
		]},
	{"chapter": 2, "done": "balm_made", "object": "counter", "cook": "root_balm", "goal": "Make the balm with Sorrel, at the counter in the Starlight Apothecary. Bring 2 Glowcap Salves and 2 Spring Water", "need": {"glowcap_salve": 2, "spring_water": 2},
		"lines": [
			"It's still green. I've held it for a whole minute, and it's still green. ...So it was never my hands. I'm keeping the lid of this one. Don't tell anybody.",
			"Rub it on the dry ends of the roots. Then leave them alone. They'll do the rest.",
			"By the Elder Tree the roots run through some round stones. The stones have been turned the wrong way. Turn them until the roots join up again.",
			"And if you can feel a pulse in there, count it and tell me. If it's slow, don't tell Juniper. She'll worry.",
		]},
	{"chapter": 2, "done": "roots_joined", "object": "root", "goal": "Go to the Elder Tree in Mossveil. Turn the stones in front of it until the light runs along the roots all the way to the tree"},
	{"chapter": 2, "done": "page_3", "object": "page3", "goal": "The tree has opened. Take the third page from the hollow"},
	{"chapter": 2, "done": "page_3_read", "npc": "thessaly", "goal": "Read the third page to Thessaly",
		"lines": [
			"The old books call the Waystones 'speakers'. I always thought that was a mistake. I was wrong!",
			"So people used them to talk to whatever is down there. Every night, 'as was promised'. But what did they promise? That's the page somebody cut out of the town ledger.",
			"And we only use them for travelling! It's like finding a letterbox and using it as a chair.",
			"You can build a Waystone in your workshop. Put one next to the Elder Tree, and then say good evening to it. I think nobody has for a very long time.",
		]},
	{"chapter": 2, "done": "chapter_3", "build": "waystone", "site": "elder", "near": 20.0, "goal": "Build a Waystone in the clearing by the Elder Tree. (Tab, then Move)", "gives": {"moon_silk": 2}},
	{"chapter": 3, "done": "blink_seen", "npc": "orin", "goal": "Orin saw a light on the Azure Coast. Ask him about it",
		"lines": [
			"Ah, good. I was just coming to find you. I'd got as far as one shoe.",
			"There's a lighthouse on the Azure Coast. Nobody lives there, and it has been dark for years. Last night it flashed, once.",
			"It went dark at almost the same time as my star. I don't think that's a coincidence.",
			"Marlow sailed past it on the night he first came here. Ask him how to get inside.",
		]},
	{"chapter": 3, "done": "oil_asked", "npc": "marlow", "goal": "Ask Marlow how to get into the lighthouse",
		"lines": [
			"The lighthouse! I looked for its light the night I first came here. There wasn't one. I nearly hit the rocks.",
			"There are nine lamps on the stones in front of the door. Light all nine, and the door opens.",
			"It's trickier than it sounds. When you touch one lamp, the lamps right next to it change too. The lit ones go out, and the dark ones light up.",
			"You'll need lamp oil that can stand the sea wind. Bring me three Elder Sap, from Mossveil, and three Glass Jars, and I'll make it.",
		]},
	{"chapter": 3, "done": "oil_made", "npc": "marlow", "goal": "Bring Marlow 3 Elder Sap and 3 Glass Jars for the lamp oil", "need": {"elder_sap": 3, "glass_jar": 3},
		"lines": [
			"There you are: lamp oil, and I'm not charging you for it. Somebody should write that down.",
			"Remember, nine lamps in three rows. You can start with any of them. If it goes wrong, just keep trying. You can't break it.",
			"And if you find the harbour book in there, don't look me up. I never paid my docking fee.",
		]},
	{"chapter": 3, "done": "lamps_lit", "object": "lamp", "goal": "Light all nine lamps in front of the lighthouse on the Azure Coast. Touching a lamp also changes the ones next to it"},
	{"chapter": 3, "done": "page_4", "object": "page4", "goal": "The lighthouse door is open. Take the fourth page from the step"},
	{"chapter": 3, "done": "page_4_read", "npc": "orin", "goal": "Read the fourth page to Orin",
		"lines": [
			"Read that again, please. The part about the boy.",
			"That boy was me. She knew. She even knew what I'd named it. I found that star when I was nine, and I looked at it every night until I was seventeen. Then it was gone, and I thought it was my fault. That I'd looked at it too much. It's silly, but I think I've believed it ever since.",
			"'We shall tell him nothing.' Who is 'we'? Who else knew? ...No, don't tell me. I'd rather not know yet.",
			"She says you could put a light back. Could you really? I know exactly where it was. I still point the telescope there every night.",
		]},
	{"chapter": 3, "done": "chapter_4", "object": "beacon", "goal": "Bring 3 Glowing Lanterns and 4 Star Ore to the lighthouse, and light its lamp", "need": {"glowing_lantern": 3, "star_ore": 4}, "gives": {"glass_lens": 3}},
	{"chapter": 4, "done": "box_open", "npc": "nettie", "goal": "Nettie at Odds & Ends has news about the box marked M. Go and see her",
		"lines": [
			"The box opened! The one marked M! It opened by itself, the night the star came back! I was eating my soup!",
			"There's a warm yellow stone in it. I'm keeping that. But this is for you: a little bamboo cup, and a note that says 'share it evenly'.",
			"It says 'Verdant Bamboo' on the bottom of the cup. And under that, in tiny letters, 'the last one'. The last page, maybe?",
			"There's an old shrine in the bamboo forest, with a red gate. Try there!",
		]},
	{"chapter": 4, "done": "cakes_asked", "npc": "pim", "goal": "Ask Pim what people used to bring to the shrine with the red gate",
		"lines": [
			"The red gate? My gran took cakes there every autumn! She'd never say who they were for. She only said, 'Someone who has had a very long day.'",
			"When she was little, the whole street used to go. Then fewer and fewer people went, and in the end it was only Gran. She said that somebody had made a promise, so somebody had to keep it.",
			"You should bring cakes too! I've still got her recipe. I have the honey. You bring three Sakura Blossoms and two Sweet Elixir. And we have to make them together! It says 'never by yourself' in the book. She underlined it!",
		]},
	{"chapter": 4, "done": "cakes_made", "object": "table", "cook": "gran_cakes", "goal": "Make the cakes with Pim, at the table in Nan's bakery. Bring 3 Sakura Blossoms and 2 Sweet Elixir", "need": {"blossom": 3, "sweet_elixir": 2},
		"lines": [
			"They smell just like Gran's! I haven't smelled that since she died. ...I'm all right! It's a nice kind of crying!",
			"I'll take them up to the shrine. You do the water. There's a table there with three cups. Pour from one cup to another until the two big cups have the same amount.",
			"Four in each, Gran always said. If one has more, then it isn't sharing. Take as long as you like!",
		]},
	{"chapter": 4, "done": "water_shared", "object": "cup", "goal": "Go to the red gate in the Verdant Bamboo. Pour the water between the cups until the two big ones hold 4 each"},
	{"chapter": 4, "done": "page_5", "object": "page5", "goal": "Take the last page from the altar"},
	{"chapter": 4, "done": "page_5_read", "npc": "isolde", "goal": "Read the last page to Isolde",
		"lines": [
			"The last one. Sit down with me, dear, and read it.",
			"...Yes. It's all true. There is a dragon under this island, she is holding us up, and she is very weak. Your grandmother told me eleven years ago. I've known the whole time.",
			"I was afraid that people would panic and run away. Or stay, and never sleep again. So I said that the Gate had broken. Some of them blamed the winters. Some of them blamed themselves. I saw that, and I still said nothing.",
			"Will you go up and see her? Don't take anything from her. Just tell her that Isolde is sorry, and that I'll come myself when I'm brave enough. And when I've found my walking stick.",
		]},
	{"chapter": 4, "done": "chapter_5", "object": "heart", "goal": "Go to the old bones on the east ridge of Frostpeak, and put your hand on the crystal"},
	{"chapter": 5, "done": "speech_asked", "npc": "isolde", "goal": "Isolde has made a decision. Go and see her",
		"lines": [
			"I found my stick. It was behind the door the whole time. I think I just wasn't looking very hard.",
			"I'm going to tell everybody the truth. Not in a letter, and not in a council meeting. To their faces, at the Lantern Festival.",
			"Sorrel thinks that her hands ruin the medicine. Orin thinks he wore out his star. Vesper thinks he let the fountain break. I could have told them any day that it wasn't their fault. And I only ever said good morning.",
			"They don't have to forgive me. But I want to tell them the truth while I'm still mayor.",
			"Ask Vesper how soon we can hold the festival. If he says it isn't in the calendar, remind him that he writes the calendar.",
		]},
	{"chapter": 5, "done": "lights_asked", "npc": "vesper", "goal": "Ask Vesper how soon the Lantern Festival can be held",
		"lines": [
			"She wants the Lantern Festival now? But it isn't in the calendar yet. ...Ah. She told you to say that I write the calendar.",
			"Is she going to tell us something important? No, don't answer. If I know, I have to write it down.",
			"We'll need light. Bring me six Glowing Lanterns for the front row. I'll find the rest, and I'll make sure that everyone comes.",
		]},
	{"chapter": 5, "done": "festival_called", "npc": "vesper", "goal": "Bring Vesper 6 Glowing Lanterns for the festival", "need": {"glowing_lantern": 6}, "calls": true,
		"lines": [
			"Six, and they all work. Thank you. Most workshops would have sent five and an excuse.",
			"I've told everyone. Five o'clock, by the fountain. Dress warmly, and stand where Isolde can see you.",
			"I've never seen her nervous before. Be kind to her, would you?",
		]},
	{"chapter": 5, "done": "chapter_6", "npc": "isolde", "goal": "Go to the Lantern Festival at five o'clock, and talk to Isolde by the fountain", "festival": true,
		"lines": [
			"There you are. Stay close, will you? They're all smiling at me. They like me so much. It makes this harder.",
			"I could still change my mind. I could just say it's been a good year, and we'd all go and dance. Nobody would ever find out.",
			"Say something to me, dear. Anything. Then I'll go up and tell them.",
		],
		"choices": [
			["You were frightened. So was Gran.", "...Yes. She was, wasn't she? I always thought it was only me. Thank you, dear. I'm ready."],
			["They should hear it from you.", "You don't make it easy. You're just like her. All right. Walk me to the step."],
			["(Take her hand)", "Oh. ...Thank you, dear. That helps more than anything you could say."],
		]},
	{"chapter": 6, "done": "drawing_seen", "npc": "fennick", "goal": "Fennick has a plan for the Moon Gate. Go and see his drawing",
		"lines": [
			"You came! Look! This is the Gate, this is the town, and this is the dragon! For three hundred years the power has only gone one way: from her to us!",
			"And look at the little drawings your gran left on her five pages! I put them on top of each other! They aren't five drawings, they're ONE MACHINE! It's a machine for giving back! She never finished it, because she didn't know how to build the middle! But WE do!",
			"We don't open the Gate again! We turn it ROUND, so that the power goes from us to her! It needs a lot, every day. Too much for any one witch. But not too much for a WORKSHOP!",
			"The Gate is on the green hill east of the meadow. It has three rings, with a moon on each, and three wheels. Every wheel turns two rings at once. That's the tricky part!",
			"Get all three moons to the top, under the gold star, and it unlocks! Don't worry, you can't break it!",
		]},
	{"chapter": 6, "done": "gate_turned", "object": "wheel", "goal": "Go to the Moon Gate, on the hill east of the meadow. Turn the wheels until all three moons are at the top"},
	{"chapter": 6, "done": "key_asked", "npc": "thessaly", "goal": "The Moon Gate has a keyhole. Ask Thessaly which key fits it",
		"lines": [
			"A keyhole. And knowing Moira, she threw the old key into the sea.",
			"But here's how to make a new one. You need a Wind Charm, a Moon Silk, a Glass Lens and two Moon Dew.",
			"Make it at an Enchanting Altar. In the old days it took a whole choir and a week without food. You only need your workshop.",
		]},
	{"chapter": 6, "done": "gate_open", "object": "keyhole", "goal": "Make a Moon Gate Key at an Enchanting Altar, then use it on the Moon Gate", "need": {"moon_gate_key": 1}},
	{"chapter": 6, "done": "bowl_set", "build": "giving_bowl", "site": "gate", "near": 22.0, "goal": "Build a Giving Bowl next to the Moon Gate. (Tab, then Move)"},
	{"chapter": 6, "done": "poured_back", "pour": 60, "site": "gate", "near": 22.0, "goal": "Send items into the Giving Bowl with a ribbon. Anything works, but things that take more steps to make count for more"},
	{"chapter": 6, "done": "chapter_7", "npc": "isolde", "goal": "The Moon Gate is full. Isolde helped to shut it down, so she should be there. Go and get her",
		"lines": [
			"It's full already? You did that with those ribbons I can see from my window? I thought you were making jam!",
			"People have been walking up that hill all morning, you know. Pim took a tray of buns. Garrick took a sack of coal. They're bringing things for her. I didn't ask them to. Nobody did.",
			"I still have the lantern I held that night, when we shut the Gate. It has been under my bed for eleven years. I'd like to hold it again, when we open it the right way. May I come with you?",
		]},
	{"chapter": 7, "done": "letter_found", "object": "letter", "goal": "Fly up to the smallest sky island, past the Ember Crater. Someone up there is tapping"},
	{"chapter": 7, "done": "nest_asked", "npc": "odile", "goal": "The letter says the egg is always cold. Ask Odile for a blanket",
		"lines": [
			"A dragon's EGG? And your grandmother has kept it warm for eleven years, with one shawl? One?",
			"I was going to make a huge blanket for the mother, but then she grew her own fur. Well! I still have the pattern. I'll make a tiny one instead.",
			"Bring me four Cloud Cloth, for the soft inside, and one Moon Silk, for the edge.",
		]},
	{"chapter": 7, "done": "nest_made", "npc": "odile", "goal": "Bring Odile 4 Cloud Cloth and 1 Moon Silk for the blanket", "need": {"cloud_cloth": 4, "moon_silk": 1},
		"lines": [
			"Done! I sewed the edge twice, darling, so it will never come loose.",
			"Put something warm around it as well. Not a fire, it's a baby! Six pieces of Ember Coal, tucked round the outside, will do.",
			"And when it hatches, tell me what colour it is. I'm already planning a scarf.",
		]},
	{"chapter": 7, "done": "nest_laid", "object": "nest", "goal": "Take the blanket and 6 Ember Coal up to the egg", "need": {"ember_coal": 6}},
	{"chapter": 7, "done": "egg_answered", "object": "egg", "goal": "The egg is knocking. Knock back the same number of times"},
	{"chapter": 7, "done": "chapter_8", "npc": "moira", "goal": "Someone is standing behind you. Turn round",
		"lines": [
			"Don't get up. No, do get up{, name}. Let me look at you.",
			"You've got soot on your nose. And you turned my Gate round! I felt it, all the way up here. For the first time in eleven years I wasn't doing this alone. I sat down on this bucket and cried.",
			"Did you understand my five locks? When to give, how fast, which way, with whom, and how much. I knew what a machine for giving back would have to do. I just didn't know how to build one. So I turned what I knew into locks, and hoped that whoever opened them was a builder. And it was you.",
			"The egg could never hatch, you see. Its mother was giving everything she had to the town, and there was nothing left over for her own child. Now there is. You did that. All of you.",
		],
		"choices": [
			["You could have written.", "I did. Five pages. And then I hid them all, because I was afraid you'd read them. ...Yes. I should have written to you. I'm sorry, my love. Come here. Look, it's moving."],
			["I kept the workshop going.", "I know you did. On quiet nights I could hear it from up here. It helped me sleep. Oh! Quick, give me your hand. It's moving."],
			["(Hug her)", "Oh, my love. Careful, my glasses. ...No, never mind the glasses. ...Do you feel that? That isn't me. It's moving."],
		]},
]

## Pages in Moira's journal: flag -> [title, text].
const PAGES := {
	"school_letter": ["From above the clouds", "Dear{ name},\n\nIt has come to my attention that you lit a fountain, and that you haven't written to tell me so. I heard about it from a goose.\n\nThe doors are open to you now, whenever you care to use them. The ring over your house knows the way. Your bed is where you left it. So, I'm afraid, is the stain.\n\nThe first-years would like to look at you. I've told them not to stare. They will stare.\n\nWear a scarf.\n\nCelandine, Headmistress"],
	"school_names": ["Cut into the board by the bed", "Everybody who has ever slept here:\n\nHERMIA, WHO WAS COLD\nAUGUSTA\nAUGUSTA AGAIN\nLIBBY P. (AND A FROG)\nM O I R A\nwee Jean\nNOBODY, HA HA\nand yours{, name}, a bit crooked. You did it with a hairpin.\n\nOne of them has a line through it. The line is newer than the name. It's Moira's."],
	"school_note": ["Behind the panel", "To whoever has the bed now,\n\nI'm too old to be up here, and the mattress remembers it. I've come to look at the bell.\n\nIt cracked tonight. You'd have to know it to notice. It used to carry all the way down to Moonwell, and now it stops at the clouds. I did that. I stopped something that oughtn't to have been stopped, and everything that was cast out of the same silver felt it.\n\nIt isn't silver from a mine. The mountain gave it. You can't take that kind; I've tried. You go down, as far as there is, with your hands empty, and you ask.\n\nYou'll want a light that can't be put out. We used to make them here, out of weather. Ask in the glasshouse.\n\nI haven't the face to go and ask it for anything. You might.\n\nMoira\n\nP.S. There's a good blanket. Make her give it to you."],
	"journal_found": ["The half journal", "If you are reading this, the fountain is singing, and you are the one I hoped for.\n\nI have cut five pages out of this book. I am sorry. They are true, and true things are dangerous in a small town that has only just got its lamps back.\n\nThe first is where the mountain keeps its only warmth. Three stones, as the steam drifts, from the sign to the snow: dawn, then noon, then night.\n\nMend what you like. Build what you like. But listen to the ground while you do it.\n\n— M."],
	"page_1": ["First page", "The Moon Gate is not broken. I put it to sleep with my own hands, and Isolde held the lantern.\n\nEveryone thinks it is a door. The first people here did not build doors. They built taps. It was kindly meant. It was only ever supposed to drip.\n\nThen somebody wanted a second lamp, and somebody wanted a fountain. In three hundred years nobody asked what was being poured out, or why there was a little less of it every year.\n\nI asked. Something answered. It was very tired."],
	"page_2": ["Second page", "I went where the ground is angriest and put my ear to it. It is not anger. It is a fever.\n\nEvery cauldron on this island is warm because something beneath us is warm. In three hundred years nobody asked whose fire we were cooking on.\n\nSo I poured one potion back. Only one, at the old forge, with everything I had in it. The whole crater sighed, and that night nobody in Moonwell had a bad dream. I slept for two days.\n\nOne was not enough, and I had only two hands. You, I hope, have built something better."],
	"page_3": ["Third page", "The old stones that travellers use were never made for travelling. The elder books call them speakers, and that is exactly what they were.\n\nThe first people here set one wherever the ground was listening, and said good evening to it, every night, 'as was promised'. Then there were markets to get to. When the last of them fell silent, the one below had nobody left to talk to.\n\nI sat under the Elder Tree for nine nights. On the ninth I said good evening, out loud, like an old fool. Every leaf on it turned round.\n\nIt is not angry with us. I think it is ill, and I think it is lonely. Set a stone here if you can. I never had one to spare."],
	"page_4": ["Fourth page", "There was a star over Moonwell that was never a star. It was the lamp of the Moon Gate, hung high, so that whoever was pouring could see what they were doing.\n\nTo put the Gate to sleep, I have to put out its lamp. A boy in the town found it when he was nine, and named it after his mother. I know that, and I am going to do it anyway. Isolde asked me what we should tell him. Neither of us could think of anything, so I am afraid we shall tell him nothing.\n\nA light is no trouble to the one below, if you feed it yourself. So I have come here every evening and kept this one burning with my own hands. I wanted there to be one honest light on this island.\n\nIf you have any to spare, put a light back in his sky."],
	"page_5": ["Last page", "You will have guessed by now. I only want it to have been said.\n\nThe bones on the east ridge are not bones. She is a dragon, and she is alive. When the flood came, she put her back under this island and lifted, right up into the light, and the water round it as well. She is holding it still. The first people promised that she should never have to do it alone.\n\nWe forgot. We remembered the tap, and we forgot the promise.\n\nShe was larger, once. In the oldest drawings the island lies on her like a hat. Everything that came out of the Gate came out of her, and she has got smaller by exactly that much. What's left of her is that top on the east side that is always in the clouds, and we call it a mountain.\n\nThere's hardly anything alive in her but the bones. If she goes out, we go down.\n\nWe shut the Gate so that she could get her breath, and it was not enough. She doesn't want leaving alone. She wants looking after.\n\nI have gone to mind the one thing she asked me to. Don't look for me yet. Look after her.\n\nShare evenly. — Your grandmother, who loves you."],
	"letter_found": ["A letter under a teacup", "My dear{ name},\n\nIf you have climbed all this way then she is awake, and you have had my five pages, and I needn't have been so mysterious about the key.\n\nThis is what she asked me to look after. It's hers. One day, not for a very long time, it will be big enough to take a turn, and she can put the island down and rest.\n\nIt can't keep itself warm yet, so it has been having mine. I carried it round the island for a season, in my shawl, while I hid my pages. It was only the size of a bun then. Now I can't leave it for longer than it takes to fill a bucket. I've kept a cloud over us, so that nobody should worry. And I can't finish it, not with two hands.\n\nThen Celandine wrote that somebody had sat down at the small desk, and taken the one subject that goes on giving when you've gone to bed. So I sent for you. I'd have wanted you if you had known nothing at all.\n\nI have gone down for water. I'm slow on the rocks these days. Do make yourself some tea. And if it knocks, be polite.\n\n— M."],
	"diary_1": ["The blue notebook", "This is the property of MOIRA, aged ten. KEEP OUT. This means you, Isolde.\n\n(I have read it. It is 'property', with two Rs. — I.)\n\nToday I exploded the scullery. It was an accident, but it was a beautiful one, and it was purple. Isolde told everybody that she did it, because she never gets into trouble and she wanted to see what it was like.\n\nShe didn't enjoy it. She says that she'd do it again.\n\nI have decided to have only one best friend, because it's less washing up."],
	"diary_2": ["The tea tray", "Aged twelve and a half.\n\nWe took the good tea tray up to the old bones on the ridge, and slid down them. Six times. Isolde steers and I scream.\n\nThey're warm, you know, the bones. Even in the snow. Isolde says that it's the sun. I said it's raining. She said, 'Then it was the sun yesterday.'\n\nI put my ear on one. I didn't tell her what I heard, because it wasn't anything. It was only like when you listen to a door, and there's somebody on the other side listening to you.\n\nThe tea tray will never be the same."],
	"diary_3": ["Two large onions", "Nineteen!\n\nIsolde made her first speech today. She has been practising it on me for a month. It was full of the word 'henceforth'.\n\nSo I swapped it for my soup recipe. She got as far as the onions.\n\nShe isn't speaking to me. She has come round three times today in order to not speak to me. The third time, she brought a chair.\n\nThe truth is that I didn't like how well she was going to do it. I thought, that's that, then, they'll keep her. I left the salt out of the recipe on purpose. She'll have to come back and complain."],
	"diary_4": ["Four o'clock", "Thirty-one, and I've got a chimney of my own.\n\nThey've made her the mayor. She cried in my pantry, where nobody could see. She said, 'What if I'm only good at looking as if I know?' I said, 'That's most of it.'\n\nWe've made a rule. Tea at four, every day, on the bench at the overlook, whatever else happens. She brings the town and I bring the biscuits.\n\nWe carved our names underneath the seat. She did hers first and she did it neatly. I did mine crooked, so that it would touch."],
	"diary_5": ["A Thursday", "I'm too old for a notebook. I've started it again anyway, because of you.\n\nYou were born on a Thursday, in a thunderstorm, and you shouted at the moon until it came out. Isolde held you first. I let her. She pretended that there was something in her eye, and there was: it was you.\n\nYou've got hold of my finger while I write this. That's why it's wobbly.\n\nI would like you to know that nobody has ever expected anything of you. We're only all so very curious."],
	"diary_6": ["Not at four", "I've found something out, and I can't unknow it.\n\nI tried to tell Isolde. I got as far as, 'The lamps are too bright.' She looked at me the way that you'd look at a stair that has moved. She has given half her life to those lamps.\n\nI said, 'You don't want to know.' She said, 'No. I don't. Tell me anyway.' So I did. All of it. And then she poured the tea, and she got it in both cups, but only just.\n\nShe says that we can't tell them. I don't think that she's wrong to be frightened. I only wish we could be it out loud.\n\nThere's one thing that I haven't told her, and that's where I'm going. She'd ask me to stay, and I would.\n\nI didn't go today, at four. I stood behind the wall and watched her put out two cups."],
	"diary_7": ["Flour", "It's tonight.\n\nI've seen everybody. I haven't said anything. I returned my books, except the one. I paid Barnaby. I went by the overlook, and she was there. She had flour on her sleeve, and she was laughing at something, all by herself.\n\nI'd got it all ready to say. It was a whole page. And I looked at her, and all I said was, 'Isolde, you've got flour on you.'\n\nShe'll be so cross.\n\nIf anybody finds this book, don't give it back to me. Give it to her. She always did read the end first.\n\nIt says: thank you for being my friend. For the bench, and the bones, and the soup. I'd have been a perfectly good witch without one. I wouldn't have been any fun."],
}

## What townsfolk say once, after a thing has happened: flag -> {npc: line}.
const NEWS := {
	"sup:home": {
		"pim": "Barnaby came in and bought a cake with 'Sunday' written on it. He asked me what day it was. It was a Tuesday. He said that he liked to be ready!",
		"juniper": "Sorrel asked me if I'd got a slip of an apple tree. For the inn, she said. She'd already chosen where.",
		"thessaly": "Sorrel has brought me a notebook to shelve. It's all pencil ticks. I asked what I should file it under. She said, 'Correspondence.'",
		"marlow": "There's something warm under the plaza benches! I put my hand down for a dropped coin and I sat there for an hour. I didn't even find the coin.",
		"orin": "I'd got used to hearing one knock on that door, at six. Last night I heard it open.",
		"wren": "Fennick went past my window WALKING! Not running! With clean hands! I thought that he was ill!",
	},
	"fountain_fixed": {
		"pim": "The fountain! I cried into the bun dough. Nobody will notice. It needed salt.",
		"odile": "I'm hemming everything in water-blue this week. You did that.",
		"marlow": "Three people stopped at my stall just to say 'listen'. I sold nothing. Best morning in years. I'm moving the barrow closer.",
		"vesper": "I had that down as my own neglect, you know. Eleven years of it. The guild ledger has a column for 'finished'. I'd forgotten what it looked like with ink in it.",
		"wren": "I'm making a hat shaped like a splash. Don't argue with me.",
		"juniper": "The beds by the plaza opened overnight. All of them. Facing the water.",
		"sorrel": "My tinctures held their colour till noon today. First time since spring. Curious.",
		"fennick": "I put my ear to the basin. There's a beat in it. Pumps don't have a beat. Who built this thing?",
		"nettie": "The box marked M. rattled when the water came on. I've put it on a higher shelf. It's still warm.",
		"orin": "The lamps dimmed for a breath when the fountain woke. Only a breath. I wrote down the time.",
		"kito": "Your town got louder since our last visit. I had to redraw it.",
		"lumi": "Oh! That's the second verse. The water's humming the second verse.",
	},
	"chapter_1": {
		"thessaly": "'They built taps.' There's an old word for travel stones in the elder books: 'speakers'. I'd always read it as a mistake.",
		"barnaby": "The door's gone cool. First time in eleven years. I think that's good. I think it was waiting.",
		"orin": "A new light on Frostpeak, low on the east ridge. Not a star. I've checked my lens twelve times now.",
		"vesper": "Isolde cancelled the council and spent the day on the overlook. She has never cancelled anything.",
		"zahra": "The lanterns pulled so hard toward the mountain last night, the snails turned round by themselves.",
	},
	"page_2": {
		"thessaly": "'A fever.' There are seven words for 'volcano' in the elder books. One of them is also the word for 'forehead'.",
		"sorrel": "You don't treat a fever by standing closer to it to warm your hands. Which is, I'm told, what we've been doing.",
		"isolde": "She told me she'd gone up there. She said it was for the view. We neither of us laughed.",
	},
	"chapter_2": {
		"fennick": "It said thank you! It did! It was more of a hum. I've written it down as 'mmm', with three m's.",
		"pim": "Every oven in the row came up perfect this morning. All by themselves. I said good morning to mine, just in case.",
		"sorrel": "My tinctures held their colour for two whole days. I haven't changed a thing. You have, I think.",
		"juniper": "Put your hand on the soil. It's slower. It's not weaker, it's slower. Like when someone finally sits down.",
		"orin": "That light on the east ridge has grown a second face. I have run out of clever explanations and am enjoying it.",
		"barnaby": "Slept the night through, the whole inn did. First time I've had to wake people for breakfast.",
		"nettie": "The box marked M. stopped rattling. It purred. I don't stock things that purr. I'm keeping it.",
		"isolde": "Twelve, was it? She only ever managed the one. She cried all the way home. I should have told you that sooner.",
		"kito": "I've moved the crater on my map from 'avoid' to 'visit, politely'.",
		"lumi": "New verse! 'What was borrowed, pour again, and the mountain breathes like rain.' The snails nearly got it.",
	},
	"page_3": {
		"juniper": "Nine nights! She told me she'd been away looking at orchids. I thought she smelled of moss.",
		"marlow": "I've sold three doorsteps in my time with writing on them. I'd like very much to have not done that.",
		"orin": "'Every leaf turned round.' I have spent my life hoping for one star to do that.",
	},
	"chapter_3": {
		"juniper": "The root's gone back down by itself. It left a flower. I've told all the others to be nice to it.",
		"thessaly": "I said good evening to our Waystone last night. Out loud. In the street. I regret nothing.",
		"sorrel": "Sixty-one, resting. Before you came I'd have guessed nine. Never mind sixty-one what.",
		"isolde": "There was a stone in the plaza when I was a girl. My father had it taken up. It was in the way of the market. ...I had forgotten that until this morning.",
		"vesper": "I've opened a new page in the ledger. 'Town, conversations with.' I'm not sure which column it goes in.",
		"barnaby": "Every candle in the Crescent leaned the same way at supper. East. Then they straightened up, like they'd been caught listening.",
		"fennick": "So a Waystone's half of a conversation! And the going-about is just... the echo! I need to sit down. On the good stool.",
		"zahra": "The lanterns have stopped pulling. Now they nod. Thirteen years, and I've never seen them nod.",
	},
	"page_4": {
		"isolde": "I held the lantern while she did it. I looked up afterwards and there was a hole. I have not looked up very often since.",
		"thessaly": "I have three charts that show that star and one that doesn't. I'd filed the one that doesn't under 'errors'.",
		"barnaby": "So that's where she went, those last evenings. She came in smelling of lamp oil and said she'd been out walking.",
	},
	"chapter_4": {
		"orin": "I haven't slept. I've been introducing myself to it. I've named it again. The same name. It seemed only polite.",
		"marlow": "Three boats came in past the point last night, and every one of them asked who the new keeper was. I said she was very good and very busy.",
		"wren": "I've made a hat with a star on it. It's subtle. The star is this big. It lights up.",
		"isolde": "I looked up last night. I stood in the middle of the plaza like a girl and looked up. Thank you, dear.",
		"odile": "Everyone wants midnight blue all of a sudden. With one single stitch of silver. Up here, by the collar.",
		"fennick": "It isn't bolted on! I checked! It just stays up there, because it's fed properly! Everything makes SENSE if you feed it properly!",
		"kito": "I steer by it already. Mapmakers aren't meant to have favourites. That one's my favourite.",
		"lumi": "The last verse has a star in it! We'd always sung 'stone'. It never did rhyme.",
	},
	"page_5": {
		"thessaly": "You've found the last one. I can see it on you. No, don't read it to me. Read it to her first. I have waited eleven years for that page, and I find that I can wait until she's ready.",
		"fennick": "You've gone all quiet! Is it the last page? Is it a BIG thing? You don't have to say! I'll just stand here with the good stool, in case!",
		"pim": "The cakes are gone? Crumbs and all? She always SAID that somebody ate them. I thought that she meant the birds. Oh, Gran.",
	},
	"chapter_5": {
		"isolde": "I've found the stick. I'm still looking for the courage. Everybody keeps asking me what has happened to the ridge. I said that it was the thaw. I heard myself say it.",
		"pim": "It's SPRING! It came in one night! I've had the oven going since four, and I don't even know who it's for! It feels like it's somebody's birthday!",
		"sorrel": "That ridge has turned over. Rocks don't turn over. Patients do. I asked the mayor about it, and I was told that it was the thaw.",
		"juniper": "Everything I planted this week came up facing the mountain. I was hoping that you'd tell me why. No? You've gone pink, dear. I'll wait.",
		"vesper": "Twenty-two people have asked me what moved on the ridge. I have opened a page for it. It says, 'See mayor.' The mayor says, 'See thaw.'",
		"barnaby": "I left your gran's room just as it was. But I've opened the window, now. It has a view of the ridge. I'd never noticed. I keep on thinking that I ought to wave.",
		"odile": "There's a line to that ridge, now that the snow's off it. A shoulder. I have dressed a great many shoulders, darling, and I know one when I see one.",
		"orin": "There's a light on the ridge that goes on, and off, and on. I timed it. Nine to the minute. I had it down as a signal. I've crossed that out. I think it's a pulse.",
		"zahra": "The snails won't use the ridge path any more. They go round, on tiptoe. Have you ever seen a snail on tiptoe? Neither had I.",
		"kito": "I've drawn that ridge four times, and it won't hold still. I've written 'Here is', and I've left a gap.",
		"lumi": "I sang all six verses last night, from the camp, up at the ridge. The snails did the low part. I think that something hummed. I'm not going to say it aloud again in case it isn't true.",
	},
	"chapter_6": {
		"isolde": "I slept until nine. I haven't done that since I was a girl. Orin crossed the square this morning so as not to meet me. He's quite right, dear. I only wish that he'd wear his scarf.",
		"barnaby": "People keep coming in to say they'd half known. Nobody had half known. They only want to have been kind sooner.",
		"vesper": "I've crossed out 'neglect'. She asked me if she ought to resign. I said that it wasn't in the calendar. Then I went and sat by the fountain for a bit.",
		"pim": "It's funny, but I'd got used to Gran's lamp. So I lit it again, with my own oil. It's smaller. It's MINE, though. I put it on the wall every night, with a bun, so she can see it.",
		"thessaly": "I've started a new ledger. The first page says, 'What we were told, and what was so.' She came in herself to write the first line.",
		"sorrel": "I worked it out. Four thousand bottles, down that drain, and I said sorry to every one. I've told her that I'm angry. I've also sent her something for her knees. Both of those are true.",
		"fennick": "So we have to turn the Gate round! Not open it! Round! So it pours the OTHER WAY! I've got a drawing! It's mostly arrows!",
		"juniper": "Everyone's planting something. Even Marlow. He's planted a coin. I didn't have the heart.",
		"odile": "Half the town wants mending done all of a sudden. Old things. Things they'd stopped wearing. I think I understand it.",
		"orin": "She used to bring me cocoa, up there. She'd ask me what I was looking for. She knew what I was looking for. ...I'm not ready to be fair about it yet. I expect I shall be. I'd like it to take as long as it takes.",
		"marlow": "I went and gave the harbour fee. Six years late. The box was quite surprised.",
		"nettie": "I gave back a spoon! Somebody's actual spoon! It felt terrible, and then it felt wonderful!",
		"wren": "She wore my hat. For the speech. She didn't say anything about it. She just wore it. I've had to sit down several times.",
		"zahra": "I've stood in a great many squares. I never saw one go so quiet, or get so warm afterwards.",
		"garrick": "So that's who it is, breathing down there. I'd told folk. They said that it was the pumps. ...I'll take her up some coal.",
	},
	"gate_turned": {
		"nettie": "My whole shop turned round with it! The spoons all point at the mountain now! I'm leaving them!",
		"orin": "I had the telescope on it. Eleven years it has looked at us. I don't think I'd understood how much it was staring.",
		"isolde": "I felt it go round. In my teeth, dear. It was a very old feeling, and then it was gone.",
	},
	"chapter_7": {
		"isolde": "I held the lantern when it was shut, and I held half of it when it was opened. Half is a great deal lighter, dear. I'd no idea.",
		"fennick": "It WORKS! It works BACKWARDS! That's the same as working! That's BETTER than working!",
		"thessaly": "I found what was on the stub. It was in Pim's gran's cookery book, for a bookmark. 'We will look after her as she looks after us.' It's got forty names under it. I've left some room.",
		"pim": "The ovens are a bit slower. I don't mind. The buns come out rounder. I think they like having the time.",
		"vesper": "Entry. 'Paid, first instalment.' I underlined it twice. I have never underlined anything twice.",
		"sorrel": "Good colour. Good weight. Nobody can see through her at all. I've discharged her, and she isn't even my patient.",
		"orin": "I said that I was still cross. She said, 'I know, dear. Mind the step.' We carried it all the way home like that. I've been round for cocoa.",
		"odile": "Four hundred ells of blanket, and then she goes and grows her own coat. It's a very good coat. I've taken notes.",
		"juniper": "Roses, dear. In the shade. In the wrong month. Every one of them facing north.",
		"barnaby": "I put a sign in the window. 'Room with a view of the dragon.' I've had to start a waiting list.",
		"marlow": "I've a stall full of souvenirs and I can't bring myself to charge for them. I'm not well.",
		"wren": "She has a crest! On her head! Like a HAT! She was one of us the whole time!",
		"nettie": "Something on the little sky island's knocking. I heard it from the roof. Tap tap. Very polite.",
		"zahra": "All the lanterns have gone still. Thirteen years they've been pointing at something. I think they've arrived.",
		"kito": "I had to draw a whole dragon. I ran out of page. I've glued on another page.",
		"lumi": "There isn't a last verse any more. It just goes round. I should have known it would go round.",
	},
	"letter_found": {
		"barnaby": "She's been up THERE? I've waved at that island! I wave at everything!",
		"isolde": "Up THERE? All this time? I thought that she'd gone somewhere far away, so that she needn't look at me. ...There has always been one cloud on that island that never went anywhere. I must have looked at it every day at four o'clock. It never crossed my mind that it was somebody.",
		"sorrel": "Eleven years on cold rock. With HER knees. Oh, I shall have words. I shall have ointment, and words.",
	},
	"chapter_8": {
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
	if not step.has("build"):
		return
	var to := target()
	for cell: Vector2i in Factory.machines:
		var at := Factory.cell_to_world(cell)
		if Factory.machines[cell].type == step.build and Vector2(at.x - to.x, at.z - to.z).length() < step.near:
			_finish(step)
			raised.emit(step.done)
			return


func _on_given(cell: Vector2i, count: int) -> void:
	var step := current()
	if not step.has("pour"):
		return
	var at := Factory.cell_to_world(cell)
	var to := target()
	if Vector2(at.x - to.x, at.z - to.z).length() >= step.near:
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
		"page5": "E  Take the page", "heart": "E  Put your hand on it"}[kind]


## Uses a story object. True when that finished a step.
func use(object: String) -> bool:
	if hint(object) == "" or not _paid(current()):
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
		"lamp", "page4", "beacon":
			var s: Array = Island.PEAK_SITES.beacon
			return Vector3(s[0].x, s[2], s[0].y)
		"cup", "page5":
			var s: Array = Island.PEAK_SITES.bamboo
			return Vector3(s[0].x, s[2], s[0].y)
		"letter", "nest", "egg":
			var isle: Dictionary = SkyIslands.LIST.sky_west
			return Vector3(isle.center.x - 3.0, isle.y, isle.center.y)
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
	if step.has("pour"):
		return "%s: %d/%d given" % [step.goal, poured, step.pour]
	if step.has("festival") and not Festival.lanterns_lit():
		var day := Festival.next_day("lantern")
		return "%s. It opens %s at %d:00, on the plaza" % [step.goal, "today" if day == Town.day() else "on day %d" % day, int(Festivals.ALL.lantern.opens)]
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
