class_name Remarks
extends Node
## What the town notices about the witch. Each thing she has done is mentioned once by whoever would
## care, the first time she stops to talk after it; how she looks right now, once a day. And people she
## walks past say a word over their shoulder.

const NEAR := 4.2
const SHOWN := 3.2           # seconds a passing word hangs in the air

## What has happened, newest news first: what they say about it.
const NEWS := {
	"fields:none": {
		"pim": "You've got all that grass outside your house, and nothing in it! You could grow wheat. Or keep hens! I'd buy the eggs. I'd buy ALL the eggs. The Field charm does the digging. You just draw a square, and pick what goes in it."},
	"tea:ruin": {
		"juniper": "Have you been east, to the Blooming Fields? There's an old floor out there, just the stones. It was a tea house once. Somebody could build it again, you know.",
		"bramble": "My mother used to walk out to the tea house in the Blooming Fields. There's only the floor left now. It was a good walk, with something warm at the end of it.",
		"marlow": "If you go by the Blooming Fields, look for a sign beside some old stones. It says what it'd take to build the place again. I read it every time I pass."},
	"place:tea:3": {
		"juniper": "People are picking petals in the Blooming Fields again! I showed two of them which ones to leave. They'll be better tomorrow.",
		"pim": "There's a basket outside my cafe! With PETALS in it! From YOUR tea house! I've made tea four times today and it isn't even lunch!",
		"bramble": "I walked out to the tea house. Took me all morning. I sat down, somebody brought me a cup, and I stayed until the lamps were lit.",
		"barnaby": "Two of my guests went to the tea house and came back late for supper. They weren't even sorry. I kept the soup warm.",
		"marlow": "I stop at the tea house on the way in now. The mule likes the shade. I like the bench."},
	"hut:ruin": {
		"elowen": "Next to the abbey there's an old floor, and a ring of black stones. People used to stop there to get warm. There's a sign. It'd be nice to have neighbours.",
		"garrick": "...Old hut, up on Frostpeak. By the top of the cable car. Just the floor now. Wouldn't take much."},
	"place:hut:3": {
		"elowen": "I can see the fire from my window. I went over with a pot of soup, and I didn't come home until it was dark.",
		"garrick": "...Went up. Sat down. Somebody gave me cocoa. ...Going again on Thursday.",
		"bramble": "That's proper firewood, that is. The oven's in a good mood. First time in a year that it hasn't smoked at me.",
		"kito": "I've put the hut on the map! I drew a little fire next to it. It's the best thing on the whole map.",
		"barnaby": "People ask me where to go for a good view. I used to say, 'Upstairs.' Now I say, 'The Fire Hut. Take a scarf.'"},
	"cap:ruin": {
		"sorrel": "I'm nearly out of mushrooms. There used to be a house in Moonlight Grove for the people who picked them. Only the stones are left. You'd find it by the sign.",
		"pippa": "There's a round floor in Moonlight Grove! I stood in the middle and turned round, and there's NO corners! Who lived in it?"},
	"place:cap:3": {
		"sorrel": "I found a basket by my door this morning, and it was full of mushrooms! They were still cold from the night. I've made three jars of salve already.",
		"pippa": "The new house has got a MUSHROOM for a roof! A real one! Well, it's wood. But it's got SPOTS!",
		"bramble": "I've had their mushroom soup. I asked what was in it, and they said, 'Mushrooms.' They wouldn't say what else. I like them.",
		"marlow": "I walked home past Moonlight Grove last night. There were little lanterns going about between the trees. I stood there far too long, and my feet got wet."},
	"bridge:ruin": {
		"tobin": "There's half a bridge in Mossveil. There are really two halves, one on each side, with nothing in the middle. There's a sign. If it was whole, it'd be the quickest way to the Elder Tree.",
		"garrick": "...Old bridge over the river, in Mossveil. Both ends are sound. Good stone. It only wants a middle."},
	"place:bridge:3": {
		"tobin": "You can walk right across to the Elder Tree now! We dropped sticks in the river. Mine lost. I've found a better stick.",
		"garrick": "...Went and stood on it. Jumped a bit. ...Good arch.",
		"elowen": "I read about that bridge in the abbey's books. It said, 'Mind the third stone.' I went and looked, and the third stone is perfectly all right now.",
		"juniper": "They've left the moss on the bridge! And there are ferns at both ends. I didn't even have to ask."},
	"salt:ruin": {
		"marlow": "Do you know the cove on the Azure Coast, north of the lighthouse? They used to make salt there. There's a sign now, that says what the old hut needs. I'd like to see it standing.",
		"bramble": "I'm paying too much for salt. There used to be a hut for it, down on the Azure Coast. Good salt. Pink, some of it. Somebody ought to do something about that."},
	"kiln:ruin": {
		"garrick": "...Good charcoal used to come from below the Crater. From a kiln, bricks. Bottom of it's still there. ...There's a sign.",
		"juniper": "There's half a ring of bricks on the way up to the Ember Crater, and a sign by it that says what's missing. I'd call that polite, for a ruin."},
	"place:kiln:3": {
		"garrick": "...Crater charcoal. Put some in my stove last night. Burned till morning. First time in years I've not woken up cold. ...Thank you.",
		"juniper": "There's a stone at the kiln that a bit of charcoal draws on by itself. I asked it for a map. I got a cat.",
		"pippa": "I had a potato from the ASHES! I dropped it four times! It was the best one ever!",
		"bramble": "I leaned on the kiln for a bit to warm my back. I've been told that there's a print of me on it now."},
	"weave:ruin": {
		"elowen": "The abbey's oldest lantern was woven in the Verdant Bamboo. There was a hall there, past the red gate, where you can see the sea. The stones must still be there. I believe there's a sign, too.",
		"pippa": "I found a floor in the bamboo! Just a floor! With a sign that says what it wants! What does a floor want?"},
	"place:weave:3": {
		"pippa": "If you RUN under the chimes, they go all at once! If you hop, it's nearly a song!",
		"elowen": "I wove a lantern at the Weaving Hall. It leans a little to the left. I've hung it over my desk, and now I lean a little to the left as well.",
		"garrick": "...They split a cane in one go, up there. One tap, whole length. ...I watched for an hour.",
		"sorrel": "There's a cane at the Weaving Hall that fills with water and goes knock. Best nap I've had in years."},
	"reed:ruin": {
		"tobin": "There's a sign in the Misty Marsh, by the river, and some old posts. People used to LIVE out there, on the water. On purpose! Can we build it again?",
		"juniper": "Have you seen the reeds in the Misty Marsh? Nobody cuts them any more. They used to thatch roofs with them. There are still some old posts in the river there, and a sign."},
	"place:reed:3": {
		"tobin": "I went on the raft! Nobody pushes it! I went across four times. And then back, four times. Obviously.",
		"juniper": "They leave half of the reeds standing at the Reed House, so that the birds have somewhere to go. I asked. They'd thought of it before I did.",
		"bramble": "Those reed baskets are the best I've had. The rolls stay crisp. I bought six. I needed two.",
		"orin": "I sat on the other bank of that river last night, on the log. The frogs, the fireflies, one lamp. I forgot to look up. That never happens."},
	"glass:ruin": {
		"sorrel": "I'm down to four jars, and one of them has a snail in it. There used to be glassblowers in the Sunspire Desert, on the side by the sea. The oven's a heap now. There's a sign that says what it needs.",
		"pippa": "Did you know you can make a window out of SAND? There used to be a place for it in the desert! It's all fallen down. I want to see how they do it!"},
	"place:glass:3": {
		"pippa": "I stood behind the coloured screen and I was GREEN! Then I took one step and I was pink! You have to try it!",
		"sorrel": "Twelve new jars. Not one of them has a snail in it. I gave the snail the old one. He was used to it.",
		"garrick": "...Went to look at the glass oven. Hot. Hotter than mine. ...They let me have a go. It came out like a boot. I've kept it.",
		"elowen": "I've put one of the blue bottles from the desert in the abbey window. Nothing in it. In the morning the whole table goes blue, and I have to read somewhere else for a bit."},
	"place:salt:3": {
		"bramble": "Two sacks of salt, this morning, from the coast. I've put it on the buns. On TOP of the buns. Have one before Pippa does.",
		"marlow": "I went down to the Salt Hut last night and sat on the log. You can see the lighthouse from there. I looked for that light a whole night, once. It's nice just to sit and look at it.",
		"pippa": "One of the salt pools is PINK! I put my foot in! Now I've got one salty foot!",
		"sorrel": "I've been putting that coast salt in the bath. Two handfuls. My knees have stopped complaining. I may start on the rest of me."},
	"boat:ruin": {
		"fennick": "I found an old jetty at Starfall Lake! Well, six posts of one. There's a sign that says what it needs. I measured it twice!",
		"tobin": "There's a lake, and there's NO BOAT. I've looked. There's just some posts and a sign. Could you build one? You could, couldn't you?"},
	"place:boat:3": {
		"tobin": "I went round the WHOLE LAKE! By myself! Well, the boat did it. I waved at everybody!",
		"pippa": "I ran round the lake and the boat went round the lake and I WON! It wasn't even trying!",
		"odile": "Somebody has put water lilies by the fountain. I walked past them three times before I bought the thread that I came for.",
		"fennick": "The oars move by THEMSELVES! I asked the boat how. It bumped the jetty. I'll take that as a no.",
		"orin": "Go out in the boat when it's dark, some time. There are as many stars under you as there are over you."},
	"fished": {
		"tobin": "You put it BACK? I'd have put it back. I'd have given it a name first, and then I'd have put it back.",
		"pippa": "I asked a fish what it was called. It said 'bloop'. So that's what it's called.",
		"barnaby": "Fishing without a hook. I've done it for years, mind you. Mine was because I kept losing them.",
		"sorrel": "Sitting still, and looking at water. I'd write it out as a prescription, if people would only take it."},
	"long_song": {
		"bramble": "I said it to the oven this morning, same as always. Something on the roof said it back. ...Flat. I felt quite at home.",
		"pim": "I sang with my mouth full! It was a bun! One of them came down and looked at the bun! So now I leave one on the sill, on the nights!",
		"isolde": "I have been told that I can be heard from the harbour. I intend to be heard from the harbour again.",
		"moira": "I used to be the one who knew how it ended. Do you know, I'd got it wrong? It doesn't. That's the whole point of the last line.",
		"marlow": "A song, for one copper, all those years ago. It's the best bargain that I ever made, and I'd got it down as a joke.",
		"garrick": "...Whole town knows it now. I don't have to whisper it going home. ...I still whisper it.",
		"elowen": "There's one that comes and sits on the abbey roof. I've stopped sweeping up there. It likes the leaves.",
		"barnaby": "Seven new guests, none of them paying, all of them on the chimney. I've turned the sign to 'Full'. I've never been so proud.",
		"tobin": "I counted seven. Then I counted them again, in case. I've given them all names, but I've only told them.",
		"pippa": "One of them RACED me! It was in the SKY! That's CHEATING! It waited for me at the end!",
		"vesper": "I've opened a page for them, under 'Residents'. In the column for 'occupation' I've put 'going round and round'."},
	"town:rank3": {
		"fennick": "We're a BOROUGH! With CLOCKS! I looked up at my own roof this morning and I didn't recognise it, and I was SO proud of whoever lived there!",
		"rowan": "Fifty-two doors. There were forty-one. I've had to get a second piece of chalk.",
		"nettie": "I sold a spoon! To a stranger! From ABROAD! She said that she'd come to see the roofs, and she went home with a spoon!",
		"thessaly": "I had to start a new volume. The old one ended at 'and then they fixed the fountain'. I've left a line, and written, 'And then'.",
		"garrick": "Saw the lights from up here. Whole town's lit like a hearth. ...Stood there a good while. Tea went cold."},
	"town:high": {
		"kito": "I asked Amabel for the height, for the map, and she said, 'On a good day?' I've had to invent a new sort of number.",
		"pim": "I can bake down here and hear Oma shouting at the oven up THERE. If the wind's right. It's lovely. It's like having two of her.",
		"rowan": "I go up when I'm off. I look down at the gate, and there's my own lamp. ...It's a good lamp. You don't see that, from under it.",
		"tobin": "I've been up FOUR times. You can see where everyone's hiding. ALL of them. It's not even fair.",
		"thessaly": "I have been asked to begin a second volume. I said, 'Of what?' And Vesper said, 'Of us.'",
		"marlow": "Somebody's asked me to deliver a wardrobe. UP. I've quoted for it. I've no idea what I've quoted.",
		"wren": "Hats blow off, up there! Did nobody THINK? I'm doing them with ribbons. I'm doing them all with ribbons!",
		"moira": "In my day we'd have pulled it up with the Bloomflow, and been so pleased with ourselves. And look. They only asked."},
	"under_home": {
		"kito": "There's an island WEST of the west? I've got the edge of the map there. I drew a whale on it. I'm going to have to move the whale.",
		"thessaly": "Thirty-one people, and a history that fits on a bowl. I've got twelve hundred books, and I'm not sure that they say much more. Would she lend me the bowl?",
		"marlow": "Forty boxes, with a name on every lid. I've carried cargo all my life, and I never once put it down as gently as that.",
		"orin": "I looked at that cloud through the telescope, last night. I won't tell you what I thought I saw. It had windows.",
		"wren": "Is that a real FEATHER? From a real... from a what? Nobody will tell me from a WHAT!",
		"moira": "Somebody up there laid a place for her all that time. Well. I know something about that, my love. I only had the eleven years."},
	"star_home": {
		"moira": "She's back on her ledge, and she's snoring. She hasn't snored since I've known her. That's what a long way and good company will do.",
		"orin": "Something with a wingspan went across my telescope. I wrote 'cloud'. I've crossed it out. I've written 'you two'.",
		"kito": "I had you down as 'town'. I had her down as 'mountain'. And then the pair of you went straight over my head. I've had to buy a rubber.",
		"wren": "You were wearing a WING on your BACK! Two of them! Do you know what I could do with a hat that MATCHED?",
		"fennick": "How does she stay UP? She's THIRTY METRES! I've done the sums! The sums say NO! It's WONDERFUL!"},
	"pearlhaven": {
		"marlow": "I rowed for that island for nine days, once. It was dark when I got near it, and I thought I'd missed it. ...It's lit now. You can see it from my stall. I've turned the stall round.",
		"barnaby": "The bell rang, so I rang ours. I don't know what came over me. It's a dinner bell. But something out there sounded as if it had been waiting for its dinner.",
		"isolde": "I stood on the overlook last night in my slippers, and there was a town of lights under the sea. My grandmother wasn't telling stories at all. She was only remembering.",
		"moira": "We took the warmth out of everything, you know. We never asked where the last of it had run to. All the way down there, and waiting so politely. Well done, my love.",
		"pippa": "There's a town UNDER THE SEA with LAMPS ON! Can we live there on Tuesdays?",
		"tobin": "I counted the lamps from the beach. Six. It's the right number.",
		"orin": "For the first time in my life I looked down instead of up, for a whole hour. I took notes.",
		"lumi": "The bell and the tide and your swimming all go in the same time now! I've got a verse! I've got TWO!"},
	"salt_gate": {
		"thessaly": "The Pearl Hall is OPEN? There's one drawing of the inside, by somebody who had never been. It has a great many cushions. Were there cushions?",
		"sorrel": "Three potions, poured out on a doorstep, and the salt simply left. That is the best result I've heard of all year. Write down the doses.",
		"isolde": "My grandmother said that the doors only ever opened for people who read slowly. I'm glad that somebody still does."},
	"dark_forest": {
		"tobin": "You found three in the dark and took them home. I'd have liked to be found like that.",
		"elowen": "A shy one, a bold one, and one that only wanted a lamp in the window. I think I've met all three. They came up here for soup.",
		"sorrel": "Kelp from the north lagoon had gone quite black. This morning's was green. I tasted it. Don't."},
	"tide_bells": {
		"lumi": "Seven bells under the sea, and somebody's tuned them! I heard it through my FEET!",
		"rowan": "The current's turned, off the south-west. The fishing boats come home by themselves now. I've logged it as 'convenient'.",
		"fennick": "You steered LIGHT? With BELLS? Under WATER? I'm going to need to sit down, and then I'm going to need seven bells.",
		"orin": "There's a line of light under the sea at night, with corners in it. I spent an hour looking for the star that had fallen in."},
	"white_garden": {
		"marlow": "I went out to the point last night, just to look. There's colour under the water, off Pearlhaven. I'd forgotten that I knew what it looked like.",
		"juniper": "You've been gardening under the SEA? And they came up? What did you say to them? No, tell me exactly. I'll write it down.",
		"odile": "A lagoon in five colours, they tell me, and mixed by hand. I've been holding up swatches all morning. I'm so jealous that I could hem something.",
		"isolde": "My grandmother was taken to see that garden once, on a boat with a striped sail. She described it to me so often that I believe I've been there. Thank you, dear.",
		"lumi": "There's a new note in the tide! No, there's an OLD note in the tide! It's come back!",
		"kito": "I had that lagoon down as white. I'll have to redraw it. I have never been so happy to waste ink."},
	"marlow_goods_done": {
		"nettie": "Marlow's whistling! I've known that man six years and I've never heard him whistle. What did you DO?",
		"vesper": "I signed for five crates today, salvaged, in good order. I've added a line in the ledger under 'things we thought were gone'. It's a short column. I like it.",
		"pippa": "Marlow gave me a shell from his crate! He said it was worth a small boat! I'm going to swap it for a boat!"},
	"bell_rung": {
		"barnaby": "Did you hear a bell last night? Out over the water? I got up and laid an extra place. I don't know why. It seemed polite.",
		"thessaly": "There is a bell in the old harbour songs that nobody has been able to place. It rang yesterday. I've had to move a whole shelf.",
		"rowan": "One bell, from seaward, late in the day. I've logged it as 'friendly'. I'd like to think so.",
		"tobin": "The bell counted to one. I waited for two. It's all right. One's a good number."},
	"reef_found": {
		"marlow": "Pearlhaven? You've been? ...I was a day's row from it when the rain came. It's still there, then. Good. That's good.",
		"kito": "There's an island on my south-western sheet with a question mark on it. You've a look of somebody who could take off the question mark.",
		"orin": "I see palm trees through the small telescope, on clear days. I had assumed it was the lens."},
	"boat_chest": {
		"marlow": "You've got sea-chest dust on your sleeve. No, no. I know that dust. I packed it. ...What was the weather like?"},
	"tide_soothed": {
		"rowan": "Something surfaced off the north shore at first light. Length, about a street. Bearing, clockwise. I have logged it as 'cheerful'.",
		"marlow": "I steered by that creature, once. Nobody believed me. You see a back like an island, with flowers on, and you follow it, and you get there. It's back? ...Then I wasn't making it up.",
		"pippa": "THERE'S A WHALE! WITH A GARDEN! ON ITS BACK! WHY IS NOBODY ELSE SHOUTING?",
		"kito": "I drew an island last month, and this month it has moved. You might have told me that it was a whale before I inked it.",
		"moira": "The Long Tide. My, my. We used to ring for it in spring, before there was a mayor to ask. You've your grandmother's way with large things, my love."},
	"admiral_done": {
		"tobin": "The Admiral told me that you were very polite about it. He doesn't say that about everybody. He doesn't say anything, mostly.",
		"nettie": "So THAT'S where the little tricorn went! I had a doll in the window with a cold head. No, no. It's gone to sea. That's a better home than mine.",
		"marlow": "A fish in a captain's hat outranks me, you know. I've started to salute the lake. It's only sensible."},
	"arches_lit": {
		"tobin": "There's three lights at the bottom of the lake now. I counted them from the bank. They're the same three I counted when I was little, only on.",
		"elowen": "From up here the lake used to be one dark thing. Now it has three small lights in it, like somebody sitting up late."},
	"grove_soothed": {
		"juniper": "The grove's snoring! Have you heard it? All the moonblooms go up and down with it!",
		"sorrel": "I put my hand on the ground in Moonlight Grove this morning, and it was warm. I have revised three remedies and thrown out a fourth.",
		"moira": "The Old Hush went off to sleep for you, did it? I sat with that creature two whole nights once, and sang. It asked me to stop.",
		"garrick": "Ground's quieter, west side. Didn't think there was quieter. There is."},
	"first_gloom": {
		"pippa": "You've got a GLOOMLING! Is it soft? Does it bite? Can it RACE?",
		"bramble": "There's a mushroom following you about. It wiped its feet. It can stay.",
		"thessaly": "The old ledgers call them 'the small lost'. I'd always read that as a spelling mistake."},
	"cable_fixed": {
		"elowen": "The cable car came up by itself this morning, with a loaf in it, still warm, and nobody. I waved. It would have been rude not to.",
		"rowan": "The cable's running. I've ridden it twice. For safety."},
	"wished": {
		"nettie": "You've got a wishing well at your place? Does it do refunds?",
		"lumi": "Your well hums in thirds! Most of them only do fifths!"},
	"all_secrets": {
		"thessaly": "Five of nine keepers, and you've read them all where they stood. I'd ask to see your notes. I'd ask very quietly, and with cake.",
		"elowen": "You found the five. Come up behind the abbey some evening. The other four like company."},
	"big_factory": {
		"fennick": "I counted your machines from the hill! I ran out of fingers and used Tobin's! It's BEAUTIFUL and it doesn't even RATTLE!",
		"vesper": "Your workshop now makes more in a day than the guild did in my first year. I'm not upset. I've had it framed.",
		"moira": "It's grown, my love. I stood at the gate and couldn't find the old cauldron for all the new ones. Then I heard it. It still sings flat."},
	"calling": {
		"fennick": "You did the one with the CIRCLES? At school? I wrote off for that, I was nine. They said there wasn't a class. There was a desk, they said. ...Was it a good desk?",
		"vesper": "I looked for your profession in the town's list of professions. It is not there. I have added a line. I used the good ink.",
		"barnaby": "Fellow at the bar asked me what you do. I said, she draws a ring on the ground, and things look after themselves. He says, what's that called? I said, manners.",
		"sorrel": "You ask it first, and then you light it. Most people do it backwards, and blame the pot. Who taught you that? ...One desk. Hm. It was a good desk.",
		"thessaly": "There are three books on your subject. Two of them are the same book. The third has been out for sixty years, and I should so like to know who has it.",
		"moira": "Thessaly's looking for a book, my love, and I've had it for sixty years. I never got past page nine. I kept it for whoever could.",
		"isolde": "Moira used to say that what this town wanted was a witch with more than two hands. And here you are, dear, with a whole meadow of them.",
		"pim": "They light up when they're thinking! Your kettles! Could the oven have one? Only so that I know it's listening.",
		"amabel": "I work out how much a thing can bear. You, um, ask it. I didn't know that there was a subject for that. I think I'd have liked to be asked.",
		"marlow": "Nineteen harbours I've been in, and I never met another one of you. That's rare goods. I'm not selling anything. I'm only saying.",
		"garrick": "Old rails have letters under them. Same as yours. Dad said it was somebody being polite.",
		"orin": "You draw it so that it goes on when you've left the room. I suppose that the sky is like that. Somebody set it going once, and it has never needed telling again.",
		"kito": "I asked at every port for another one of your sort, for the corner of the map where the signs go. I've had to draw you a sign to yourself.",
		"juniper": "You put your hand flat on the ground before you draw. I saw. I do that. I didn't know that it was a subject."},
	"factory": {
		"fennick": "Your place is up to twenty machines! TWENTY! Do they talk to each other? Mine argue.",
		"barnaby": "There's a hum from your meadow in the evenings now. The guests ask what it is. I tell them it's company."},
	"home": {
		"bramble": "I hear you've a bed of your own now. Good. Somebody who bakes should sleep near an oven. Somebody who doesn't should sleep near mine.",
		"pim": "You've been doing things to your house! I looked in at the window! Do you need another table? Everybody needs a table. Where else would the buns go?"},
	"married": {
		"isolde": "I signed the book myself, dear, and my hand hardly shook at all. Be very ordinary together. It's the best part.",
		"nettie": "Married! I've got you a present. I don't know what it is. It's wrapped, and I didn't wrap it."},
}

## What anybody can see just by looking: once a day each.
const LOOKS := {
	"wet": {
		"pim": "You're soaked! Come by the oven. Stand THERE. Turn round. Now the other side. You're a bun.",
		"odile": "You are dripping on a hem that took me nine days. I'm not cross. I'm wringing you out.",
		"marlow": "Been swimming? In this town? Without selling tickets?",
		"wren": "Your hat! Your poor hat! It's gone all thoughtful!",
		"juniper": "Oh, you're all wet. Stand by the beds a minute, would you? They'll take whatever falls off.",
		"isolde": "At your age I came home from the lake in just that state, and told my mother it had rained. On me, I said. Only on me.",
		"barnaby": "Towel's on the hook, soup's on the stove, and I'll not ask.",
		"sorrel": "Wet through. Tea, dry socks, and no standing in doorways. That will be nothing. Go.",
		"fennick": "You're wet! I've got a machine for that! It makes it worse! We're very close!",
		"thessaly": "Please. Please stop there. Exactly there. The books can smell you.",
		"nettie": "Is that lake water or sea water? I pay more for sea.",
		"bramble": "Wipe your feet. All of you is feet.",
		"rowan": "You're wet. Nothing to report otherwise? Then I'll put 'swimming'.",
		"pippa": "Did you go UNDER? Did you open your EYES? What was there? Was there a FISH?",
		"tobin": "You drip in threes. It's nice.",
		"moira": "You've been in the lake with your hat on. I could always tell when your mother had, too.",
		"zahra": "On the sand road we would follow you for a week, just for the smell of that.",
		"garrick": "Wet."},
	"gloomling": {
		"pippa": "Can I hold it? I'll be SO careful! I've only dropped four things today!",
		"odile": "Your small friend has excellent colouring. Whoever does its cap?",
		"wren": "It's wearing a HAT. It's BORN in a hat. I need to sit down.",
		"barnaby": "Table for two, then? I've a very low stool.",
		"isolde": "Good day to you. And good day to you, down there.",
		"tobin": "It hid behind you just now. It did it really well.",
		"moira": "Hello, little one. My, you've warmed up."},
	"cat": {
		"pim": "I've put a saucer out. It isn't for {cat}. If {cat} should happen to walk past it, that's nobody's business.",
		"odile": "{Cat} has just looked me up and down. I've never felt so badly dressed in my life.",
		"marlow": "I tried to sell {cat} a fish. I ended up giving away the fish, and I think that I've agreed to another one on Thursday.",
		"vesper": "I found {cat} on the guild ledger. I waited. It's the first break I've had since spring.",
		"wren": "I've measured {cat} for a hat! It took nine seconds! I've got scratches in the shape of a hat!",
		"juniper": "{Cat} sat in the left bed. The LEFT bed. And it let that happen.",
		"isolde": "Good afternoon, {cat}. Somebody has to say it first, and it's never going to be a cat.",
		"barnaby": "{Cat} went straight to the warm step. Two seconds in the door. That's a professional.",
		"thessaly": "{Cat} has been asleep on the poetry since noon. It's the most attention that it's had in years.",
		"orin": "{Cat} and I looked at the same star for quite some time. I don't think that either of us blinked.",
		"rowan": "I've put {cat} in the log. 'In, 9:04. Out, 9:05. In, 9:05.' I've asked for a bigger log.",
		"bramble": "That cat's too thin. ...It's got a bun now. Don't fuss.",
		"garrick": "Good mouser? No. Good company, though. Same as me.",
		"tobin": "{Cat} is the only one who always knows where I am. We don't mention it.",
		"pippa": "I raced {cat}! It won! And then it washed its foot like it wasn't even RACING!",
		"moira": "There was always a cat at that workshop. It never belonged to me, either."},
	"brushed": {
		"odile": "Somebody has given that hair a hundred strokes. It shows. It's catching the light on purpose.", "wren": "Your HAIR! It's all shiny! I almost don't want to put a hat on it! ALMOST!", "marlow": "There's a shine on you today. I'd have to charge people just to walk past.",
		"isolde": "Your hair looks beautiful, dear. I used to do mine by the window, too.", "orin": "Your hair has the light in it. I beg your pardon. It's a professional remark.", "pim": "You look all... combed! It's so nice! I've got dough in mine!",
		"rowan": "You look very nice. I've nothing to add to that. I only thought that it ought to be on record.", "lumi": "Your hair goes SWISH! In time!", "moira": "Oh, you've brushed it out. You had just that shine on it when you were three."},
	"scent": {
		"juniper": "You smell like a bed that's had a good year.", "marlow": "What is that? No, don't tell me. I'll be thinking about it all afternoon, and I'd like to.", "sorrel": "Good choice. It calms the wearer and everybody downwind.",
		"odile": "And a scent, too. Now you're finished. A person isn't dressed until she's a little bit in the air.", "thessaly": "You've made the whole of the poetry section smell wonderful. It's never been so popular.", "zahra": "On the road we say that a good scent arrives before you and leaves after you. Yours has manners.",
		"garrick": "Smells nice. You do. Like outdoors, only... kinder.", "vesper": "There's a very pleasant scent in this office. I have decided not to open the window.", "bramble": "You smell nice. Better than bread, and I don't say that."},
	"bathed": {
		"barnaby": "Now there's somebody who's had a proper hot bath. You're glowing like a kettle.", "sorrel": "Hot water, bubbles and nobody knocking. I couldn't have prescribed it better.", "fennick": "You look all new! Did you get REPLACED? You look great!",
		"nettie": "You're pink as a prawn, pet! Isn't it the best thing in the world?", "elowen": "You're warm all the way through. I can feel it from here.", "tobin": "You smell of bubbles. I like it."},
	"hat:frog": {
		"wren": "The frog! You're wearing the frog! It suits you! It would suit anyone! It's the smile!",
		"tobin": "Your hat is looking at me. I don't mind. It's got a kind face."},
	"hat:pearl": {
		"wren": "You're WEARING it! Turn round. Slowly. ...No, I'm not crying, there's a draught.",
		"marlow": "Pearlhaven ladies used to wear those on the first day of the season. I sold a hundred, all glass. That one isn't glass.",
		"odile": "Pearls. By day. With a broom. ...Yes. I withdraw everything that I was about to say.",
		"isolde": "Oh, my dear. My grandmother had a drawing of one just like that."},
	"hat:nightcap": {
		"barnaby": "Either you're up very late or up very early. Bed's free either way."},
	"hat:halo": {
		"orin": "You have seven stars round your head. I only mention it because three of them aren't on my chart."},
	"hat:acorn": {
		"juniper": "Oh, an acorn cap! Don't stand still too long in the good soil."},
}

## A word in passing, by what there is to say it about.
const PASSING := {
	"wet": ["Goodness, you're soaked!", "Been in the lake?", "Mind the puddle. Oh, it's you"],
	"gloomling": ["Oh! There's two of you", "Hello, little one", "It waved at me!"],
	"rain": ["Lovely weather for moss", "In out of that, if I were you", "It'll blow over"],
	"morning": ["Morning!", "You're up early", "Good morning{, name}"],
	"day": ["Afternoon!", "Busy day?", "There you are", "Nice hat"],
	"evening": ["Evening!", "Home soon?", "Lamps are lit"],
	"dear": ["Oh, good, it's you{, name}", "I was just thinking of you", "Come and talk, if you've a minute"],
}

static var heard: Dictionary = {}       # "id|what" -> the day it was said (news: any day will do)

var main: Node
var _greeted: Dictionary = {}           # id -> day
var _timer := 0.0


## Everything that has happened so far, as keys of NEWS.
static func _happened(what: String) -> bool:
	match what:
		"fields:none":
			return StoryState.has_flag("chapter_1") and Fields.all.is_empty()
		"arches_lit":
			return range(Deep.ARCHES.size()).all(func(i: int) -> bool: return StoryState.has_flag("arch_%d" % i))
		"tea:ruin":
			return StoryState.has_flag("chapter_1") and Gathering.step("tea") == 0
		"bridge:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("bridge") == 0
		"salt:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("salt") == 0
		"kiln:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("kiln") == 0
		"weave:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("weave") == 0
		"reed:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("reed") == 0
		"glass:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("glass") == 0
		"cap:ruin":
			return StoryState.has_flag("chapter_2") and Gathering.step("cap") == 0
		"hut:ruin":
			return StoryState.has_flag("chapter_3") and Gathering.step("hut") == 0
		"boat:ruin":
			return StoryState.has_flag("chapter_1") and Gathering.step("boat") == 0
		"salt_gate":
			return SaltGate.open()
		"dark_forest":
			return DarkForest.done()
		"first_gloom":
			return not Gloomlings.small_friends().is_empty()
		"wished":
			return Shops.granted > 0
		"all_secrets":
			return Secrets.all_found()
		"big_factory":
			return Factory.machines.size() >= 80
		"calling":
			return Factory.machines.size() >= 6
		"factory":
			return Factory.machines.size() >= 20
		"home":
			return Decor.items.values().any(func(it: Dictionary) -> bool: return it.type == "bed") and (not StoryState.has_flag("welcome") or Decor.items.size() > Welcome.THINGS.size() + 2)
		"married":
			return Hearts.partner() != "" and Hearts.stage(Hearts.partner()) == "married"
	return StoryState.has_flag(what)


## What can be seen of her right now, as keys of LOOKS.
static func _showing(player: Node) -> Array[String]:
	var out: Array[String] = []
	if player.soaked > 0.45:
		out.append("wet")
	if Gloomlings.friends.values().has("with"):
		out.append("gloomling")
	if player.get_parent().build.cat.known and player.get_parent().build.cat.along:
		out.append("cat")
	for what: String in ["brushed", "scent", "bathed"]:
		if Rituals.shows(what):
			out.append(what)
	out.append("hat:" + str(player.wardrobe.look.hat[0]))
	return out


## The next thing this person has to say about her, or "". It counts as said.
static func next(id: String, player: Node) -> String:
	for what in _showing(player):
		var key := "%s|%s" % [id, what]
		if LOOKS.get(what, {}).has(id) and int(heard.get(key, 0)) != Town.day() and not (what == "cat" and heard.has(key)):
			heard[key] = Town.day()
			return LOOKS[what][id]
	for what: String in NEWS:
		var key := "%s|%s" % [id, what]
		if NEWS[what].has(id) and not heard.has(key) and _happened(what):
			heard[key] = Town.day()
			return NEWS[what][id]
	return Season.word(id)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or not main.playing or main.player.controls_locked or main.player.flying:
		return
	_timer = 0.4
	var here: Vector3 = main.player.global_position
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.global_position.distance_to(here) > NEAR or int(_greeted.get(npc.id, 0)) == Town.day() or not npc.is_visible_in_tree() or npc.busy() or npc.id in Company.engaged or Company.asks(npc.id):
			continue
		_greeted[npc.id] = Town.day()
		if int(Town.friendship.get(npc.id, 0)) > 0:
			npc.murmur(word(npc.id), SHOWN)
			_timer = 2.5
		return


func word(id: String) -> String:
	if Comfort.is_sad(id):
		return "...oh. Hello"
	var showing := _showing(main.player)
	var hour := Town.hour()
	var about := "morning" if hour < 11.0 else "day" if hour < 17.5 else "evening"
	if "wet" in showing:
		about = "wet"
	elif "gloomling" in showing:
		about = "gloomling"
	elif Weather.amount("rain") > 0.4:
		about = "rain"
	elif int(Town.friendship.get(id, 0)) >= 6:
		about = "dear"
	elif (hash(id) + Town.day()) % 3 == 0:
		var lines: Array = Season.PASSING[Season.now()]
		return StoryState.address(lines[absi(hash(id) + Town.day()) % lines.size()])
	return StoryState.address(PASSING[about][absi(hash(id) + Town.day()) % PASSING[about].size()])
