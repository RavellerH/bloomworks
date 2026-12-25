extends Node
## The main mystery as data, chapter by chapter. Each step is finished by talking to someone or by
## using a story object, and sets a StoryState flag. Pure state; the props are in story_props.gd and
## forge_props.gd, root_props.gd, beacon_props.gd, shrine_props.gd, gate_props.gd and nest_props.gd, the scenes in main.gd, the pages on the journal screen (J).

signal changed
signal rang(vent: int, right: bool)   # a forge bell was answered
signal knocked                        # the witch knocked on the egg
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
## Steps in order. done: flag it sets. npc + lines, or object: how it is finished; or build:
## a machine to put up within `near` metres of a PEAK_SITES place (`site`), or pour: potions to give there. need: what a step
## takes from the bag. gives: what it puts there. chapter: which one it belongs to (default the first).
## calls: holds the Lantern Festival soon. festival: only while it is on. choices: what the witch can
## say at the end, and the answers.
const STEPS := [
	{"done": "fountain_fixed", "goal": "Ask about the dry fountain at the guild board, or put an ear to it"},
	{"done": "met_mayor", "npc": "isolde", "goal": "The mayor saw the fountain wake. Talk to Isolde",
		"lines": [
			"So it was you. I heard it from the citadel. Forty years, and I still knew the sound at once.",
			"Your grandmother mended that fountain before you. Moira never could leave a thing asleep.",
			"Where she went? Oh, travelling. Witches travel. You mustn't fret over it, dear.",
			"She kept a room at the Crescent, you know. Barnaby never let it to anyone else. Sentimental man.",
		]},
	{"done": "room_open", "npc": "barnaby", "goal": "Ask Barnaby about Moira's room at the Crescent Inn",
		"lines": [
			"Moira's room? Aye. Eleven years paid ahead, in potions, and one instruction.",
			"'Open it for the one who wakes the fountain.' I thought she was being poetical.",
			"Every night I sweep in front of that door, and every night it's warm. Never told anyone that.",
			"Here. It's at the back, past the stairs. I've unlocked it. I'll... be out here, if it's all the same.",
		]},
	{"done": "journal_found", "object": "trunk", "goal": "Open the trunk in Moira's room at the back of the Crescent Inn"},
	{"done": "pages_known", "npc": "thessaly", "goal": "Show the torn journal to Thessaly at Quill & Candle",
		"lines": [
			"That hand. That is Moira's hand. And these stubs... five pages, cut. The same knife as my ledger.",
			"So she took them herself. She wasn't robbed. She was hiding something from anyone who'd look here first.",
			"Read this bit: 'where the mountain keeps its only warmth.' There are hot springs on the west side of Frostpeak.",
			"'Dawn, then noon, then night.' It sounds like a lock. Do bring it back. And do bring yourself back.",
		]},
	{"done": "springs_solved", "object": "stone", "goal": "Find the hot springs on the west side of Frostpeak. Three stones, each with an hour carved on it: give every crystal the colour of the sky at that hour"},
	{"done": "page_1", "object": "page", "goal": "Take what the stones were hiding"},
	{"done": "chapter_1", "npc": "isolde", "goal": "Ask Isolde what the page means",
		"lines": [
			"Put that away. Please. ...No. No, read it to me. I should hear it in her words.",
			"It was never broken. We put the Gate to sleep, she and I, the same night the star went out.",
			"I told the town it had failed by itself. It was kinder. I have been saying so for eleven years, and it has not once felt kind.",
			"There are four more pages. Find them, and then come and be angry with me properly.",
		]},
	{"chapter": 1, "done": "page_2_traced", "npc": "thessaly", "goal": "Four pages are still missing. Show the first one to Thessaly",
		"lines": [
			"'They did not build doors. They built taps.' I've read that line so often it has started reading me.",
			"Turn it over. She pressed so hard that the next page came through. Hold it to the candle... there.",
			"'Where the ground keeps its temper, the old forge breathes. Listen first.' That's the Ember Crater. There was a forge on its lip before there was a town.",
			"'Listen first.' I've only ever heard one other person say that. Ask Fennick whose words those are.",
		]},
	{"chapter": 1, "done": "horn_asked", "npc": "fennick", "goal": "Ask Fennick at the Copper Kettle Lab about 'listen first'",
		"lines": [
			"'Listen first, Fennick, then hammer.' That's HER! She said it right there, next to the good stool!",
			"I went up to that forge once. Four old vents, all puffing away. I thought it was noise. So I hammered on things. Nothing happened, very loudly.",
			"What if it wasn't noise? What if it was waiting for somebody to answer? You'd have to hear it properly. You'd need a listening horn!",
			"Two Moon Glass, two Clay Bricks and three Planks. Bring me those and I'll try to stop before it has wheels.",
		]},
	{"chapter": 1, "done": "horn_made", "npc": "fennick", "goal": "Bring Fennick the parts for a listening horn", "need": {"moon_glass": 2, "clay_brick": 2, "plank": 3},
		"lines": [
			"Glass for the ear, brick for the heat, wood so it doesn't scream when you pick it up. And... done! No wheels! I was very strong about it.",
			"If I'm right, the vents breathe in an order. There's a bell over each. Ring them back in the same one. Don't rush. I always rush.",
			"And if it says anything, will you tell me? Anything at all. Even if it's only 'stop hammering'.",
		]},
	{"chapter": 1, "done": "forge_answered", "object": "vent", "goal": "Find the old forge on the east lip of the Ember Crater. Watch the vents breathe, then ring the bells in the same order"},
	{"chapter": 1, "done": "page_2", "object": "page2", "goal": "The forge is open. Take what was kept in it"},
	{"chapter": 1, "done": "page_2_read", "npc": "fennick", "goal": "You promised to tell Fennick what it said",
		"lines": [
			"Read it again. The bit about the cauldrons.",
			"So there was never a firebox, because there was never a fire. It was warm because something let it be warm. And I've spent years trying to build a better match.",
			"'Something better than two hands.' She means your workshop! You've got ribbons carrying potions about while you're asleep!",
			"So don't take anything out this time. Put something back. Twelve Moon Potions, in the basin at the forge. I don't think anyone has ever given it anything.",
		]},
	{"chapter": 1, "done": "chapter_2", "object": "basin", "goal": "Pour Moon Potions into the basin at the old forge", "need": {"moon_potion": 12}, "gives": {"starmetal_ingot": 3}},
	{"chapter": 2, "done": "root_seen", "npc": "juniper", "goal": "Something has come up in Juniper's flower beds. Go and see",
		"lines": [
			"Oh good, you're here. Don't step there. Or there. Look.",
			"It came up in the night, right through the left bed. A root. But nothing I've planted has roots like that, and it's lit. From the inside.",
			"It runs east. I followed it as far as the wall, and past the wall there's only Mossveil. It's from the Elder Tree. It must be. That's half a mile.",
			"It's dry, though. Cracked all along here. Ask Sorrel what you put on a root that has been thirsty for a very long time.",
		]},
	{"chapter": 2, "done": "balm_asked", "npc": "sorrel", "goal": "Ask Sorrel at the Starlight Apothecary what helps a thirsty root",
		"lines": [
			"A root. Under the town. Lit from the inside. And Juniper sent you for ointment. Of course she did.",
			"I can make a balm. I can't make one that lasts. Everything I brew goes grey by evening. It has for years.",
			"Yours don't. I bought one of your potions off Marlow and sat up with it. Still bright at dawn. I was extremely annoyed.",
			"Four Glowcap Salves out of your own cauldron, and four Spring Water to thin them. Bring me that and I'll do the rest.",
		]},
	{"chapter": 2, "done": "balm_made", "npc": "sorrel", "goal": "Bring Sorrel what she needs for the balm", "need": {"glowcap_salve": 4, "spring_water": 4},
		"lines": [
			"There. That will hold. Rub it on the ends, where they've dried out, and then leave it be. Most patients are cured by being left alone.",
			"The roots before the old tree are set in turning stones. They've been knocked every which way since. Turn them so they meet, and whatever is in them can get home.",
			"And if it has a pulse, count it. Don't tell Juniper the number if it's low.",
		]},
	{"chapter": 2, "done": "roots_joined", "object": "root", "goal": "Find the Elder Tree in Mossveil. Turn the stones before it until the light runs through the roots to the tree"},
	{"chapter": 2, "done": "page_3", "object": "page3", "goal": "The hollow has opened. Take what the tree was holding"},
	{"chapter": 2, "done": "page_3_read", "npc": "thessaly", "goal": "Thessaly will want to hear about the speaking stones",
		"lines": [
			"'Speakers.' I KNEW it wasn't a mistake. I owe that book an apology.",
			"So there was one of those stones wherever the ground was listening. And they fell over, or went for doorsteps, and one by one it all went quiet.",
			"And we thought they were for getting about! It's as if someone found a letterbox and decided it was a chair.",
			"You can raise a Waystone. Your workshop has everything for it. Put one up beside the Elder Tree, and then, I suppose... say good evening.",
		]},
	{"chapter": 2, "done": "chapter_3", "build": "waystone", "site": "elder", "near": 20.0, "goal": "Raise a Waystone in the clearing by the Elder Tree. (Tab, then Move)", "gives": {"moon_silk": 2}},
	{"chapter": 3, "done": "blink_seen", "npc": "orin", "goal": "Orin has seen something over the Azure Coast. Find out what",
		"lines": [
			"Ah. Good. I was on my way to find you. I'd got as far as putting on one shoe.",
			"The lighthouse on the Azure Coast has been dark for years. Nobody lives there. Last night it blinked.",
			"It went dark within a week or two of my star. I don't care for coincidences. They are usually facts that haven't been introduced yet.",
			"Marlow came in past that point, the night he first rowed here. He'd know how one gets the door open.",
		]},
	{"chapter": 3, "done": "oil_asked", "npc": "marlow", "goal": "Ask Marlow how to get into the lighthouse",
		"lines": [
			"The lighthouse! I steered by it, the night I came in. Well. I steered by where it should have been.",
			"There are nine lamps on the stones in front. Old harbour trick. When all nine burn, the door opens, because whoever lit them is a friend and not a tax inspector.",
			"They're temperamental, mind. Touch one, and the ones right next to it change their minds as well. Very like a town council.",
			"You'll want oil that doesn't mind salt wind. Elder Sap, from Mossveil. Three measures, and three Glass Jars to carry it in.",
		]},
	{"chapter": 3, "done": "oil_made", "npc": "marlow", "goal": "Bring Marlow what he needs for the lamp oil", "need": {"elder_sap": 3, "glass_jar": 3},
		"lines": [
			"That's the stuff. Sealed, labelled, and I've charged you nothing, which I would like somebody to write down.",
			"Nine lamps, three rows. Start anywhere you like. If it looks wrong, it isn't wrong, it's only halfway.",
			"And if there's a keeper's ledger in there, don't read it to me. I left without paying the harbour fee.",
		]},
	{"chapter": 3, "done": "lamps_lit", "object": "lamp", "goal": "Light all nine lamps before the lighthouse on the Azure Coast. Touching one changes the lamps beside it"},
	{"chapter": 3, "done": "page_4", "object": "page4", "goal": "The keeper's door is open. Take what was left on the step"},
	{"chapter": 3, "done": "page_4_read", "npc": "orin", "goal": "Orin should hear this one from you",
		"lines": [
			"Read that line again. The one about the boy.",
			"She knew. She even knew its name. I was nine. I thought nobody else in the world had ever looked at it.",
			"No. No, I'm not angry. I've been sad about a star for eleven years, and it turns out somebody else was sad about it too. That is less lonely. It is a great deal less lonely.",
			"'Put a light back in his sky.' Could one? I could tell you where. I know exactly where. I have never stopped pointing the telescope at it.",
		]},
	{"chapter": 3, "done": "chapter_4", "object": "beacon", "goal": "Feed the lighthouse with light you made yourself", "need": {"glowing_lantern": 3, "star_ore": 4}, "gives": {"glass_lens": 3}},
	{"chapter": 4, "done": "box_open", "npc": "nettie", "goal": "Nettie at Odds & Ends is shouting about a box",
		"lines": [
			"It opened! The box marked M! By itself, the night the star came back! I was eating soup!",
			"There's a yellow stone in it, warm as a cat. That part's mine, don't ask. And there's this: a little bamboo cup, and a scrap of paper that says 'share it evenly'.",
			"I looked all over for a maker's mark. 'Verdant Bamboo', it says, on the bottom. And then, very small, 'the last one'.",
			"There's a red gate out there somewhere. I've never once been offered anything from it. That's how you know people leave a place alone.",
		]},
	{"chapter": 4, "done": "cakes_asked", "npc": "pim", "goal": "Ask Pim what one takes to a shrine",
		"lines": [
			"The red gate? My gran used to take cakes there, every autumn. She'd never tell me who for. 'Someone who's had a very long day,' she said.",
			"You can't go with empty hands. It isn't a rule. It's only manners.",
			"I've still got her recipe. Honey, sakura blossom, and a splash of something strong. Three, three, and two Sweet Elixirs. Bring me those and I'll light the oven.",
		]},
	{"chapter": 4, "done": "cakes_made", "npc": "pim", "goal": "Bring Pim what she needs for her gran's cakes", "need": {"honey": 3, "blossom": 3, "sweet_elixir": 2},
		"lines": [
			"There. Don't they smell like being forgiven? Gran said that. I never knew what she meant until about now.",
			"I'll have them sent up to the stone behind the gate. You do the water. There are three cups on the table there. Pour from one to another until two of them hold the same.",
			"Four and four, she always said. Or it isn't sharing, it's only giving. You can take as long as you like. Nobody's ever spilled any.",
		]},
	{"chapter": 4, "done": "water_shared", "object": "cup", "goal": "Find the red gate in the Verdant Bamboo. Pour the water from cup to cup until the two big ones hold four each"},
	{"chapter": 4, "done": "page_5", "object": "page5", "goal": "There is something on the altar now. Take it"},
	{"chapter": 4, "done": "page_5_read", "npc": "isolde", "goal": "Read the last page to Isolde",
		"lines": [
			"The last one. Sit with me, then. My knees would like it, and so would I.",
			"...So that is who it was. I asked her, that night, what it was we were putting to sleep. She said, 'You don't want to know, Isolde.' And I said, 'No. I don't.' I've had eleven years to be ashamed of that.",
			"The bones on the east ridge. We climbed on them, as girls. We used to slide down the... oh. Oh, dear.",
			"Go up and see her, would you? Take nothing. Only say that Isolde Quillfeather is sorry, and will come herself, as soon as she has found the courage and a stick.",
		]},
	{"chapter": 4, "done": "chapter_5", "object": "heart", "goal": "Go to the old bones on the east ridge of Frostpeak, and put your hand on the crystal"},
	{"chapter": 5, "done": "speech_asked", "npc": "isolde", "goal": "Isolde has found her stick. Go and see her",
		"lines": [
			"I have found the stick. It was behind the door the whole time. The courage was behind it.",
			"I won't put it in a letter. And I won't tell the council. They would minute it, and pass it, and forget it. I am going to tell everybody. At the Lantern Festival.",
			"Forty of those, I've stood up on that step and said what a good year it has been. I should like to say one true thing from it before I give it up.",
			"Ask Vesper how soon it can be. And don't let him tell you it isn't in the calendar. He writes the calendar.",
		]},
	{"chapter": 5, "done": "lights_asked", "npc": "vesper", "goal": "Ask Vesper how soon the Lantern Festival can be",
		"lines": [
			"She wants it early? The Lantern Festival? It isn't in the... ah. She told you to say that I write the calendar.",
			"Is this what I think it is? No. Don't tell me. A guildmaster who knows a thing has to write it down.",
			"People won't stand about in a dark square. Six Glowing Lanterns would do for the front row. I'll see to the others, and I'll see that everyone comes.",
		]},
	{"chapter": 5, "done": "festival_called", "npc": "vesper", "goal": "Bring Vesper lanterns for the front row", "need": {"glowing_lantern": 6}, "calls": true,
		"lines": [
			"Six, and every one of them steady. Most workshops would have sent me five and a letter.",
			"I've put the word about. Five o'clock, by the fountain. Come warm, and stand where she can see you.",
			"I have never once seen her nervous. Be kind to her, would you?",
		]},
	{"chapter": 5, "done": "chapter_6", "npc": "isolde", "goal": "Stand with Isolde at the Lantern Festival", "festival": true,
		"lines": [
			"There you are. Stay where I can find you, will you? I keep looking at their faces, and they're all so fond of me. It's dreadful.",
			"I could stop. That's the terrible part. I could say what a good year it has been, and we'd all go and dance, and nobody would ever know.",
			"Say something to me, dear. Anything at all. And then I'll go up.",
		],
		"choices": [
			["You were frightened. So was she.", "...Yes. She was, wasn't she? I'd always thought it was only me. Thank you, dear. Up I go."],
			["They should hear it from you.", "Straight as a rule. You are so very like her. Give me your arm as far as the step."],
			["(Take her hand)", "Oh. ...Yes. That will do nicely. That will do better than anything."],
		]},
	{"chapter": 6, "done": "drawing_seen", "npc": "fennick", "goal": "Fennick has a drawing. It is mostly arrows",
		"lines": [
			"You came! Look! LOOK! This is the Gate, this is the town, this is her. All the arrows go this way. Three hundred years of arrows!",
			"So we don't open it. We turn it ROUND. The same tap, the same pipe, only now we're the ones pouring! I've drawn it eleven times and it works in nine!",
			"It's on the green hill east of the meadow. Three rings, three moons, three wheels. Every wheel drags two of the rings, because whoever built it was a horrible person, or in a hurry.",
			"Get all three moons to the top, under the gold star, and the lock lets go. It can't break. It's been asleep. It'll only be grumpy.",
		]},
	{"chapter": 6, "done": "gate_turned", "object": "wheel", "goal": "Turn the wheels at the Moon Gate, on the hill east of the meadow, until all three moons stand at the top"},
	{"chapter": 6, "done": "key_asked", "npc": "thessaly", "goal": "There is a keyhole under the rings. Ask Thessaly what fits it",
		"lines": [
			"A keyhole. Well, of course there is. And Moira will have thrown the old key somewhere very deep, if I know her at all.",
			"Here. 'The Key is not forged. It is persuaded.' A Wind Charm, so that it turns. Moon Silk, so that it turns quietly. A lens, to see by. Two measures of Moon Dew, 'for manners'.",
			"An Enchanting Altar will do it. The old people needed a whole choir and a week of fasting. You have a workshop.",
		]},
	{"chapter": 6, "done": "gate_open", "object": "keyhole", "goal": "Make a Moon Gate Key at an Enchanting Altar and put it in the lock", "need": {"moon_gate_key": 1}},
	{"chapter": 6, "done": "bowl_set", "build": "giving_bowl", "site": "gate", "near": 22.0, "goal": "Build a Giving Bowl beside the Moon Gate. (Tab, then Move)"},
	{"chapter": 6, "done": "poured_back", "pour": 60, "site": "gate", "near": 22.0, "goal": "Lead a ribbon of potions into the Giving Bowl. Any potion will do"},
	{"chapter": 6, "done": "chapter_7", "npc": "isolde", "goal": "The Gate is full. Isolde held the lantern when it was put to sleep. Go and fetch her",
		"lines": [
			"Full? You filled it? With that little line of ribbons I can see from my window? I thought you were making jam.",
			"Three hundred years we took, dear, and never once did anyone think to send something up. It isn't that we were wicked. It simply never came up at a meeting.",
			"I've kept the lantern. The same one. It has been under my bed. I should like to hold it again, if you'll have me. I should like to be there when it goes the right way.",
		]},
	{"chapter": 7, "done": "letter_found", "object": "letter", "goal": "Fly up to the smallest sky island, past the Ember Crater. Someone up there is tapping"},
	{"chapter": 7, "done": "nest_asked", "npc": "odile", "goal": "The letter says the egg is always cold. Odile has been making blankets",
		"lines": [
			"An egg. Hers. And your grandmother has been keeping it warm with one shawl, for eleven years. One. Shawl.",
			"I was going to do four hundred ells for the mother and she went and grew her own coat. Well! I have the pattern. I'll simply make it smaller. Very much smaller.",
			"Four Cloud Cloth for the inside, so it's soft. One Moon Silk for the edge, so it knows somebody took trouble.",
		]},
	{"chapter": 7, "done": "nest_made", "npc": "odile", "goal": "Bring Odile what she needs for a very small blanket", "need": {"cloud_cloth": 4, "moon_silk": 1},
		"lines": [
			"Done. I did the hem twice. Nobody will ever see the hem. That's what makes it a good hem.",
			"Put something warm underneath. Not a fire, darling, it's a baby. A few pieces of Ember Coal, tucked round the outside, the way you'd warm a bed.",
			"And tell me what colour she is. I'll need to know what goes with her.",
		]},
	{"chapter": 7, "done": "nest_laid", "object": "nest", "goal": "Take the blanket up to the egg, with Ember Coal to tuck round it", "need": {"ember_coal": 6}},
	{"chapter": 7, "done": "egg_answered", "object": "egg", "goal": "It is knocking. Be polite: knock back as many times as it does"},
	{"chapter": 7, "done": "chapter_8", "npc": "moira", "goal": "Somebody has just put down a bucket behind you. Turn round",
		"lines": [
			"Don't get up. No. Do get up{, name}. Let me look at you.",
			"You've got taller. You've got soot on your nose. And you've turned my Gate round. I saw it from here. I sat down on this bucket and cried like a kettle.",
			"I ought to have told you. I ought to have told everybody. I thought a secret was a thing you could carry for people. It only gets heavier, and nobody knows to help you with the other end.",
		],
		"choices": [
			["You could have written.", "I did. Five pages. And then I cut every one of them out. ...Yes. I could have written. I'm sorry, my love. Come here. Look, it's moving."],
			["I kept the workshop going.", "I know you did. I could hear it, on still nights. I used to go to sleep to it. Oh! Oh, quick, give me your hand. It's moving."],
			["(Hug her)", "Oh. You great soft thing. Mind my glasses. ...No. Never mind the glasses. ...Do you feel that? That isn't me. It's moving."],
		]},
]

## Pages in Moira's journal: flag -> [title, text].
const PAGES := {
	"school_letter": ["From above the clouds", "Dear{ name},\n\nIt has come to my attention that you lit a fountain, and that you haven't written to tell me so. I heard about it from a goose.\n\nThe doors are open to you now, whenever you care to use them. The ring over your house knows the way. Your bed is where you left it. So, I'm afraid, is the stain.\n\nThe first-years would like to look at you. I've told them not to stare. They will stare.\n\nWear a scarf.\n\nCelandine, Headmistress"],
	"school_names": ["Cut into the board by the bed", "Everybody who has ever slept here:\n\nHERMIA, WHO WAS COLD\nAUGUSTA\nAUGUSTA AGAIN\nLIBBY P. (AND A FROG)\nM O I R A\nwee Jean\nNOBODY, HA HA\nand yours{, name}, a bit crooked. You did it with a hairpin.\n\nOne of them has a line through it. The line is newer than the name. It's Moira's."],
	"school_note": ["Behind the panel", "To whoever has the bed now,\n\nI'm too old to be up here, and the mattress remembers it. I've come to look at the bell.\n\nIt cracked tonight. You'd have to know it to notice. It used to carry all the way down to Moonwell, and now it stops at the clouds. I did that. I stopped something that oughtn't to have been stopped, and everything that was cast out of the same silver felt it.\n\nIt isn't silver from a mine. The mountain gave it. You can't take that kind; I've tried. You go down, as far as there is, with your hands empty, and you ask.\n\nYou'll want a light that can't be put out. We used to make them here, out of weather. Ask in the glasshouse.\n\nI haven't the face to go and ask it for anything. You might.\n\nMoira\n\nP.S. There's a good blanket. Make her give it to you."],
	"journal_found": ["The half journal", "If you are reading this, the fountain is singing, and you are the one I hoped for.\n\nI have cut five pages out of this book. I am sorry. They are true, and true things are dangerous in a small town that is proud of itself.\n\nThe first is where the mountain keeps its only warmth. Three stones, as the steam drifts, from the sign to the snow: dawn, then noon, then night.\n\nMend what you like. Build what you like. But listen to the ground while you do it.\n\n— M."],
	"page_1": ["First page", "The Moon Gate is not broken. I put it to sleep with my own hands, and Isolde held the lantern.\n\nEveryone thinks it is a door. The old people who raised this island above the flood did not build doors. They built taps.\n\nFor three hundred years Moonwell has been bright, and nobody asked what was being poured out.\n\nI asked. Something answered. It was very tired."],
	"page_2": ["Second page", "I went where the ground is angriest and put my ear to it. It is not anger. It is a fever.\n\nEvery cauldron on this island is warm because something beneath us is warm. In three hundred years nobody asked whose fire we were cooking on.\n\nSo I poured one potion back. Only one, at the old forge. The whole crater sighed, and that night nobody in Moonwell had a bad dream.\n\nOne was not enough, and I had only two hands. You, I hope, have built something better."],
	"page_3": ["Third page", "The old stones that travellers use were never made for travelling. The elder books call them speakers, and that is exactly what they were.\n\nWhoever raised this island set one wherever the ground was listening. When the last of them fell silent, the one below had nobody left to talk to.\n\nI sat under the Elder Tree for nine nights. On the ninth I said good evening, out loud, like an old fool. Every leaf on it turned round.\n\nIt is not angry with us. I think it is lonely. Set a stone here if you can. I never had one to spare."],
	"page_4": ["Fourth page", "There was a star over Moonwell that was never a star. It was the lamp of the Moon Gate, hung high, so that whoever was pouring could see what they were doing.\n\nWhen we put the Gate to sleep, I had to put out its lamp. A boy in the town had named it after his mother. I knew that, and I did it anyway.\n\nA light is no trouble to the one below, if you feed it yourself. So I came here and kept this one burning with my own hands until I left. I wanted there to be one honest light on this island.\n\nIf you have any to spare, put a light back in his sky."],
	"page_5": ["Last page", "You will have guessed by now. I only want it to have been said.\n\nThe bones on the east ridge are not bones. She is a dragon, and she is not dead. When the old people lifted this island out of the flood, it was with her breath they lifted it, and it rests on her back still.\n\nWe thanked her by building a tap.\n\nThree hundred years of lamps and ovens and pretty fountains, and all of it was hers. She has grown so tired that you can see through her.\n\nI have gone to look after the one thing she asked me to. Don't look for me yet. Look after her.\n\nShare evenly. — Your grandmother, who loves you."],
	"letter_found": ["A letter under a teacup", "My dear{ name},\n\nIf you have climbed all this way then she is awake, and you know everything, and I needn't have been so mysterious about it.\n\nThis is the thing she asked me to look after. She laid it the year they built the Gate, and it has been waiting ever since for the world to be warm enough. It won't hatch for somebody who only takes. I did try to explain that I was only sitting.\n\nIt knocks, now and then. I knock back. We have become great friends. But it is always cold, and I have the one shawl.\n\nI have gone down for water. I'm slow on the rocks these days. Do make yourself some tea.\n\nAnd if it knocks, be polite.\n\n— M."],
	"diary_1": ["The blue notebook", "This is the property of MOIRA, aged eleven. KEEP OUT. This means you, Isolde.\n\n(I have read it. It is 'property', with two Rs. — I.)\n\nToday I exploded the scullery. It was an accident, but it was a beautiful one, and it was purple. Isolde told everybody that she did it, because she never gets into trouble and she wanted to see what it was like.\n\nShe didn't enjoy it. She says that she'd do it again.\n\nI have decided to have only one best friend, because it's less washing up."],
	"diary_2": ["The tea tray", "Aged twelve and a half.\n\nWe took the good tea tray up to the old bones on the ridge, and slid down them. Eleven times. Isolde steers and I scream.\n\nThey're warm, you know, the bones. Even in the snow. Isolde says that it's the sun. I said it's raining. She said, 'Then it was the sun yesterday.'\n\nI put my ear on one. I didn't tell her what I heard, because it wasn't anything. It was only like when you listen to a door, and there's somebody on the other side listening to you.\n\nThe tea tray will never be the same."],
	"diary_3": ["Two large onions", "Nineteen!\n\nIsolde made her first speech today. She has been practising it on me for a month. It was full of the word 'henceforth'.\n\nSo I swapped it for my soup recipe. She got as far as the onions.\n\nShe isn't speaking to me. She has come round three times today in order to not speak to me. The third time, she brought a chair.\n\nThe truth is that I didn't like how well she was going to do it. I thought, that's that, then, they'll keep her. I left the salt out of the recipe on purpose. She'll have to come back and complain."],
	"diary_4": ["Four o'clock", "Thirty-one, and I've got a chimney of my own.\n\nThey've made her the mayor. She cried in my pantry, where nobody could see. She said, 'What if I'm only good at looking as if I know?' I said, 'That's most of it.'\n\nWe've made a rule. Tea at four, every day, on the bench at the overlook, whatever else happens. She brings the town and I bring the biscuits.\n\nWe carved our names underneath the seat. She did hers first and she did it neatly. I did mine crooked, so that it would touch."],
	"diary_5": ["A Thursday", "I'm too old for a notebook. I've started it again anyway, because of you.\n\nYou were born on a Thursday, in a thunderstorm, and you shouted at the moon until it came out. Isolde held you first. I let her. She pretended that there was something in her eye, and there was: it was you.\n\nYou've got hold of my finger while I write this. That's why it's wobbly.\n\nI would like you to know that nobody has ever expected anything of you. We're only all so very curious."],
	"diary_6": ["Not at four", "I've found something out, and I can't unknow it.\n\nI tried to tell Isolde. I got as far as, 'The lamps are too bright.' She looked at me the way that you'd look at a stair that has moved. She has given forty years to those lamps.\n\nI said, 'You don't want to know.' She said, 'No. I don't.' And we drank our tea. It was the most frightened I've ever seen either of us, and we talked about the drains.\n\nI don't think that she's wrong to be frightened. I only wish we'd been it out loud.\n\nI didn't go today, at four. I stood behind the wall and watched her put out two cups."],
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
		"vesper": "The guild ledger has a column for 'finished'. I'd forgotten what it looked like with ink in it.",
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
		"thessaly": "'A fever.' There are eleven words for 'volcano' in the elder books. One of them is also the word for 'forehead'.",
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
		"zahra": "The lanterns have stopped pulling. Now they nod. Nine years, and I've never seen them nod.",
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
		"thessaly": "'You can see through her.' I have read every founding story we own, and every one of them thanks 'the breath of the island'. We thought we were being poetic.",
		"fennick": "So it was never a machine. None of it. It was somebody being KIND to us. I need to go and apologise to a kettle.",
		"pim": "Someone who's had a very long day. Oh, Gran.",
	},
	"chapter_5": {
		"isolde": "I've found the stick. I'm still looking for the courage. Vesper says he'll carry one if I bring the other.",
		"pim": "I've made four dozen. Do you think she'd like four dozen? How big is her mouth?",
		"sorrel": "Three hundred years without a rest and still a steady pulse. I should like to shake her hand. Claw. I should like to be introduced.",
		"juniper": "Everything I planted this week came up facing the mountain. I didn't tell them. They just know who to thank.",
		"vesper": "New entry. 'Creditors: one. Amount owing: everything. Terms: she hasn't asked.' I've never had to write that before.",
		"barnaby": "I left your gran's room just as it was. But I've opened the window, now. It has a view of the ridge. I'd never noticed.",
		"odile": "I've measured the ridge from here with my thumb. It'll take four hundred ells. She is having a blanket and I won't be argued with.",
		"orin": "Two of them up there now, looking at each other. I've turned the telescope the other way. One ought to give people their privacy.",
		"zahra": "So that's who the lanterns were leaning toward. Nine years we've been walking round someone's bedroom.",
		"kito": "I've redrawn the ridge. It used to say 'here was one'. I've crossed out 'was'.",
		"lumi": "I sang her all six verses last night, from the camp. The snails did the low part. I think she hummed. I'm not going to say it aloud again in case it isn't true.",
	},
	"chapter_6": {
		"isolde": "I slept until nine. Nine! I haven't slept until nine since I was a girl. I believe I've been holding my breath as well.",
		"barnaby": "People keep coming in to say they'd half known. Nobody had half known. They only want to have been kind sooner.",
		"vesper": "I asked her if she meant to resign. She said she'd thought about it. I said it wasn't in the calendar.",
		"pim": "I put a tray out every night now, on the wall, facing the mountain. It's always empty in the morning. It might be the birds. I don't think it's the birds.",
		"thessaly": "I've started a new ledger. The first page says, 'What we were told, and what was so.' She came in herself to write the first line.",
		"sorrel": "Guilt is very bad for the knees. She took the stairs two at a time this morning. I've made a note.",
		"fennick": "So we have to turn the Gate round! Not open it! Round! So it pours the OTHER WAY! I've got a drawing! It's mostly arrows!",
		"juniper": "Everyone's planting something. Even Marlow. He's planted a coin. I didn't have the heart.",
		"odile": "Half the town wants mending done all of a sudden. Old things. Things they'd stopped wearing. I think I understand it.",
		"orin": "It was the bravest thing I ever saw anyone do standing still.",
		"marlow": "I went and gave the harbour fee. Six years late. The box was quite surprised.",
		"nettie": "I gave back a spoon! Somebody's actual spoon! It felt terrible, and then it felt wonderful!",
		"wren": "She wore my hat. For the speech. She didn't say anything about it. She just wore it. I've had to sit down several times.",
		"zahra": "I've stood in a great many squares. I never saw one go so quiet, or get so warm afterwards.",
	},
	"gate_turned": {
		"nettie": "My whole shop turned round with it! The spoons all point at the mountain now! I'm leaving them!",
		"orin": "I had the telescope on it. Eleven years it has looked at us. I don't think I'd understood how much it was staring.",
		"isolde": "I felt it go round. In my teeth, dear. It was a very old feeling, and then it was gone.",
	},
	"chapter_7": {
		"isolde": "I held the lantern when it was shut, and I held it when it was opened. I think I may put it down now.",
		"fennick": "It WORKS! It works BACKWARDS! That's the same as working! That's BETTER than working!",
		"thessaly": "I've crossed out 'gate' in the index and written 'tap'. Then I crossed out 'tap' and wrote 'gift'. I ought to use pencil.",
		"pim": "The ovens are a bit slower. I don't mind. The buns come out rounder. I think they like having the time.",
		"vesper": "Entry. 'Paid, first instalment.' I underlined it twice. I have never underlined anything twice.",
		"sorrel": "Good colour. Good weight. Nobody can see through her at all. I've discharged her, and she isn't even my patient.",
		"orin": "There's a river in the sky at night, going the right way. I've given up on sleep entirely. It's wonderful.",
		"odile": "Four hundred ells of blanket, and then she goes and grows her own coat. It's a very good coat. I've taken notes.",
		"juniper": "Roses, dear. In the shade. In the wrong month. Every one of them facing north.",
		"barnaby": "I put a sign in the window. 'Room with a view of the dragon.' I've had to start a waiting list.",
		"marlow": "I've a stall full of souvenirs and I can't bring myself to charge for them. I'm not well.",
		"wren": "She has a crest! On her head! Like a HAT! She was one of us the whole time!",
		"nettie": "Something on the little sky island's knocking. I heard it from the roof. Tap tap. Very polite.",
		"zahra": "All the lanterns have gone still. Nine years they've been pointing at something. I think they've arrived.",
		"kito": "I had to draw a whole dragon. I ran out of page. I've glued on another page.",
		"lumi": "There isn't a last verse any more. It just goes round. I should have known it would go round.",
	},
	"letter_found": {
		"barnaby": "She's been up THERE? I've waved at that island! I wave at everything!",
		"isolde": "Eleven years, and I could have seen her tent with the good telescope. I never asked to borrow it. I think I knew what I'd be looking for.",
		"sorrel": "Eleven years on cold rock. With HER knees. Oh, I shall have words. I shall have ointment, and words.",
	},
	"chapter_8": {
		"barnaby": "I took her up a tray. She'd made the bed. I'd made the bed. We'd both made the bed. Best morning of my life.",
		"isolde": "She was late. I said so. She said she knew. I had a whole speech, dear, and I find I don't want it.",
		"pim": "She likes buns! Both of them do! The big one had four dozen and the little one fell asleep in the tray!",
		"thessaly": "She brought the book back. Eleven years overdue. I'd worked out the fine. I ate the piece of paper.",
		"orin": "Moira apologised about the star. I said there was a better one now. She said, 'I know. I steered by it.' I had to go outside.",
		"fennick": "She looked at my drawing! She said the arrows were VERY GOOD ARROWS!",
		"vesper": "New entry. 'Balance: settled.' I've put the pen down. I don't quite know what one does next. Lunch, I believe.",
		"sorrel": "I've seen her knees. I was right about the knees. I've never been so happy to be right about anything.",
		"juniper": "The little one landed in the tulips. All of them. I didn't even mind. I've planted more tulips, for her to land in.",
		"nettie": "That box marked M! It was HERS! It had her spare glasses in it! And a sandwich! We don't talk about the sandwich!",
		"odile": "I'm making the small one a scarf. She'll have outgrown it by Thursday. I'm making seven.",
		"marlow": "She remembered my name. She said, 'Marlow Finch, you still owe me for a kettle.' I've never paid a debt so fast.",
		"wren": "She wore a hat of mine to supper and the baby ate it! It's the greatest review I've ever had!",
		"zahra": "She rode with us a season and never said where she was going. I asked her today. She said, 'Up.'",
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
	if current().get("object", "") != kind:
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
		for k in 9:
			if absi(k % 3 - i % 3) + absi(k / 3 - i / 3) <= 1:
				lamps[k] = not lamps[k]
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
