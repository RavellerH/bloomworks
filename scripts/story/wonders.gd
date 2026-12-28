class_name Wonders
extends RefCounted
## What she is wondering about. Every chapter and every request has one question, and whatever turns up on the
## way gives her a thought about it: often the wrong one first. Nothing here says more than she knows by then,
## and nothing here is ever about how anybody looks. She is a young woman, and it's her own voice: warm, quick to
## be moved, and minding how other people are.

## {"ask": the question, "notes": [[flag, the thought], ...]}, one for each chapter (Chapter.CHAPTERS).
const CHAPTERS := [
	{"ask": "Why did the fountain stop on the night Gran left?", "notes": [
		["fount:heard", "Everybody gives a different reason why the fountain is dry. But nobody has gone to look."],
		["fount:way", "The water turns north here, away from the fountain. Somebody made it do that, with magic."],
		["fount:gate", "This is Gran's writing! She put this stone to sleep herself, and tucked it in with a blanket."],
		["fountain_fixed", "So the fountain was never broken. Gran turned it off. Somebody in town must have known that."],
		["met_mayor", "Isolde said 'travelling' before I'd even asked where Gran is. I think she's hiding something."],
		["room_open", "Gran paid for ten years in advance. So she knew that she'd be gone for a long time."],
		["journal_found", "Five pages are missing, and they were cut out very neatly. A thief wouldn't take that much care."],
		["pages_known", "Gran cut the pages out herself. She wasn't hiding them from me. She hid them so that I'd find them."],
		["springs_solved", "Dawn, noon and night. Gran used to give me riddles just like this one when I was little."],
		["page_1", "The Moon Gate isn't a door. It's a tap. So what have we been taking out of it?"],
		["chapter_1", "Gran shut the Moon Gate, and Isolde helped her. Isolde has kept that secret for eleven years. Poor Isolde."],
	]},
	{"ask": "What is it that keeps the cauldrons warm?", "notes": [
		["page_2_traced", "There was a forge on the crater before there was a town. What did they need it for?"],
		["horn_asked", "Fennick hammered on the old forge, and it went quiet. Maybe it was frightened."],
		["horn_made", "People say that the crater is angry. I don't think anyone but Gran ever sat down and listened to it."],
		["forge_answered", "The vents blow out, and then they suck in. That's breathing. Something down there is alive!"],
		["page_2", "Gran says that the ground isn't angry. It has a fever. But only living things get a fever."],
		["page_2_read", "All our warmth comes from something alive under the ground. And nobody ever thanked it."],
		["chapter_2", "I poured the potions back, and the ground sighed. I think that it was hungry, and now it feels better."],
	]},
	{"ask": "Who is under the ground, and why did they stop talking to us?", "notes": [
		["root_seen", "The root came up right next to Juniper. I think it wants help, and it chose somebody kind."],
		["balm_asked", "Everything that Sorrel makes turns grey, but my potions don't. Something here is getting weaker."],
		["balm_made", "Sorrel said 'if it has a pulse'. I don't think she was joking. She thinks that the root is alive, too."],
		["roots_joined", "I thought the tree gave light to the town. It's the other way round: the light was going back to the tree."],
		["page_3", "The Waystones were made for saying good evening to it. We forgot, and we only use them for travelling."],
		["page_3_read", "It never stopped talking to us. We took away the stones it used to hear us with. That's so sad."],
		["stone_raised", "The stone is up. Now somebody has to say good evening, out loud. What if nobody answers?"],
		["chapter_3", "I put a stone back, and every leaf on the tree turned to me. It isn't angry. It's lonely."],
	]},
	{"ask": "Who put out Orin's star?", "notes": [
		["blink_seen", "The lighthouse is empty, but somebody made it blink at Orin. He ran all the way here to tell me."],
		["oil_asked", "'Whoever lit them is a friend.' So the lighthouse opens for a friend. Who lit the lamps last time?"],
		["oil_made", "Maybe Orin's star just burned out. But it went out on the same night that Gran left. That can't be chance."],
		["lamps_lit", "All nine lamps are lit, and the door opened. It only needed some patience."],
		["page_4", "Gran put out Orin's star. And she knew that he'd named it after his mother. Oh, Gran."],
		["page_4_read", "Orin was only a boy. All these years he thought that the star went out because of him."],
		["chapter_4", "I lit this lamp with things I made myself. So where does the light in all the other lamps come from?"],
	]},
	{"ask": "Where does all the light in Moonwell really come from?", "notes": [
		["box_open", "There's a little cup in the box, marked 'the last one'. Gran wanted me to share something with someone."],
		["cakes_asked", "Pim's gran took cakes to somebody every autumn. So she knew that there's somebody down there!"],
		["cakes_made", "It breathes, it sighs, and it likes cake. I should stop saying 'it'. I think it's a 'she'."],
		["water_shared", "Four in each cup. That's all she ever asked of us: to share evenly."],
		["page_5", "There's somebody under our island. Gran wouldn't say who. She only said to go and find her."],
		["page_5_read", "Isolde told me all of it, and her hands were shaking. She says that she'll tell the town. I think that she means it."],
		["chapter_5", "The old bones are a dragon, and she's alive! She holds up our island. She's so weak that I can see through her. I have to help her."],
	]},
	{"ask": "How can Isolde tell the whole town the truth?", "notes": [
		["speech_asked", "Isolde is going to tell the whole town. She's very frightened, and she's going to do it anyway."],
		["lights_asked", "Vesper has guessed the secret. He asked me not to tell anybody. I think it hurt him."],
		["festival_called", "What if people shout at Isolde? What if they all go home? I'm nervous, and it isn't even my speech."],
		["chapter_6", "Nobody shouted. They were hurt, but they stayed. Then Pim put out her lamp for the dragon, and I nearly cried."],
	]},
	{"ask": "Can the Moon Gate be turned round, so that it gives instead of takes?", "notes": [
		["drawing_seen", "Fennick wants to turn the Moon Gate round, so that we give light back. His plan mostly works!"],
		["gate_turned", "There's a keyhole in the Moon Gate. Of course: Gran always locked things twice."],
		["key_asked", "The key has to be made with moon silk and good manners, Thessaly says. I like whoever built this Gate."],
		["gate_open", "The Moon Gate is open, but nothing comes out. It's waiting for us to give something."],
		["bowl_set", "For three hundred years we only took. All it needed was a bowl, and somebody to fill it."],
		["poured_back", "It's working! What my workshop makes is going up to the dragon. So that's what I've been building it for."],
		["chapter_7", "Everybody came to see the dragon get better. Everybody but Gran. Where IS she?"],
	]},
	{"ask": "What did Gran go away to look after?", "notes": [
		["letter_found", "Gran has been looking after an egg! For eleven years! I'm going to hug her, and then I'm going to be cross."],
		["nest_asked", "The egg stays warm because Gran gives it her own warmth. That's why she could never come home."],
		["nest_made", "The blanket is ready, and it's so soft. The tea up there was still warm, so Gran must be close."],
		["nest_laid", "The egg knocked, and I said 'come in' without thinking. I'm so excited!"],
		["egg_answered", "It knocked back the same number of times. It can count, and it hasn't even hatched yet!"],
		["chapter_8", "I had so much to say to Gran after eleven years. In the end I just hugged her."],
	]},
]

## The same for what people ask of her. "quest:" is having taken it on.
const QUESTS := {
	"pim_sweet_delivery": {"ask": "Who is Pim making all this breakfast for?", "notes": [
		["pim_delivery_done", "Pim put out thirty cups, and only four people came. She's cooking for all the people who moved away."],
	]},
	"barnaby_soup": {"ask": "Why does Barnaby leave soup on Sorrel's step and walk away?", "notes": [
		["sup:bowl", "The soup is still hot, and it has parsley on it. Somebody made it with care. Why did they leave it and go?"],
		["sup:asked", "It's only forty steps to Sorrel's door. Why doesn't Barnaby take the soup in himself?"],
		["sup:step", "Sorrel washed the last bowl and put it out for him. So they've been doing this for a long time."],
		["sup:ticks", "Sorrel has counted every bowl of soup. She wouldn't do that if she didn't care."],
		["sup:sorrel", "Sorrel thinks that Barnaby is angry with her. But he puts his best parsley on her soup. He isn't angry."],
		["sup:barnaby", "Barnaby thinks that Sorrel can't stand him. And she thinks that he's angry. They're both wrong!"],
		["sup:fennick", "Fennick always laughs, but this time he didn't. He misses them, too."],
		["sup:box", "Fennick made this eleven years ago, and he polished it this morning. He never dared to show them."],
		["sup:told", "Three friends, and each of them can fix what's wrong for another one. I just have to carry the message."],
		["sup:ask:sorrel", "Sorrel said yes. She turned away for a while, so I looked at the jars until she was ready."],
		["sup:ask:fennick", "Fennick is coming, too. He's going to wash his hands first, and use the door."],
		["sup:home", "Nobody was ever angry. They were three kind people, each afraid of upsetting the others."],
	]},
	"odile_blue_hem": {"ask": "Who is Odile's blue dress for?", "notes": [
		["quest:odile_blue_hem", "Odile says that the blue dress is for a customer. But she blushed. I don't think there is a customer."],
		["tale:odile:dyed", "The blue went up the dress like an evening sky. It's beautiful."],
		["tale:odile:label", "The label has Odile's own measurements on it. She made this dress for herself, and she's never worn it."],
		["odile_hem_done", "Odile wore it, and she didn't check a single window to see how she looked. I'll wear my favourite, too."],
	]},
	"marlow_unsigned": {"ask": "Where do Marlow's boats go?", "notes": [
		["quest:marlow_unsigned", "Marlow is sending five bottles away on a boat, wrapped like presents. But he isn't going with them."],
		["tale:marlow:list", "Marlow writes down every question that he couldn't answer. This one says, 'Asked if the light's on. Twice.'"],
		["tale:marlow:told", "The night his boat sank, Marlow rowed to Moonwell. He only knew it from people who missed it."],
		["marlow_crate_done", "A family sent a drawing of their bed, their table and their cat, with sizes: 'Would these still fit?' They want to come home!"],
	]},
	"wren_lost_colour": {"ask": "What colour is Wren looking for?", "notes": [
		["quest:wren_lost_colour", "Wren has tried forty ribbons, and none of them is the right colour. She can't say what's wrong with them."],
		["tale:wren:brought", "Wren stopped shouting and spoke very quietly. This colour really matters to her."],
		["tale:wren:barnaby", "Barnaby couldn't remember the colour of the star. He only remembered Nell's face, looking at it."],
		["tale:wren:sorrel", "Sorrel always buys the same pink thread, and she never knew why. It's the colour of the star!"],
		["wren_hat_done", "Four people saw the same star, and each of them remembers a different colour. They're all right."],
	]},
	"juniper_facing": {"ask": "Why do Juniper's flowers all lean the same way?", "notes": [
		["quest:juniper_facing", "Juniper has put a little stick by each flower, to show which way it leans. They all lean the same way."],
		["tale:juniper:turned", "I planted them facing the path, and a minute later they'd all turned round by themselves!"],
		["juniper_garden_done", "Juniper turned her flowers back every morning. She thought that she was doing something wrong. She wasn't."],
	]},
	"marlow_lost_goods": {"ask": "Why does Marlow keep saying that it's all in the past?", "notes": [
		["quest:marlow_lost_goods", "Marlow said twice that it's all in the past. I only asked how deep the water is. Something happened there."],
		["tale:sea:labels", "Everything in the crates had been paid for, by people at Pearlhaven. And Marlow rowed the other way."],
		["tale:sea:asked", "He's never asked anybody what happened to them. He's afraid of the answer. I'm going to look."],
		["tale:sea:slate", "They got away! All of them, in nine trips. And they were worried about HIM."],
		["marlow_goods_done", "He did the right thing that night, and it took him six years to find out. I'm glad that somebody wrote it down."],
	]},
	"wren_pearl_hat": {"ask": "Who is the girl with the hat in Wren's dream?", "notes": [
		["quest:wren_pearl_hat", "Wren has had the same dream three nights in a row. I'd want to know what it means, too."],
		["tale:wren:pearls", "Wren can't swim, but she's making a hat for the sea anyway. That's brave."],
		["pearl_hat", "The hat smells of salt and shines like the inside of a shell. She made it out of a dream, and it's mine!"],
	]},
	"pippa_admiral": {"ask": "Where does the Admiral keep hiding?", "notes": [
		["quest:pippa_admiral", "They've looked for this fish for six days. Either he's very good at hiding, or they're letting him win."],
		["admiral_1", "He looked straight at me before he swam off. He waited until I'd seen him!"],
		["admiral_3", "He isn't running away from me. He's showing me around."],
		["admiral_5", "He likes being found. He just doesn't want the game to end."],
	]},
	"garrick_below": {"ask": "Who's at the bottom of the mine?", "notes": [
		["quest:garrick_below", "Everybody says that the mine closed because of a bad roof. Garrick was there. Did nobody ask him?"],
		["hollow_boulder", "The boulder moved when I sat with it. It was only lonely. Maybe Garrick is, too."],
		["hollow_bridge", "Somebody hung all these lamps so that people would feel safe. They loved this place."],
		["hollow_gate", "The frogs knew the tune already. So who's been singing to the frogs?"],
		["hollow_water", "The voices answer each other. An echo can't do that. Somebody is down here."],
		["hollow_stubborn", "He wasn't guarding the way. The big soft thing had just fallen asleep there!"],
		["hollow_done", "It's the dragon! I know that breathing. The mine goes down right underneath her."],
	]},
	"odile_mirror": {"ask": "Whose room is that in Odile's mirror?", "notes": [
		["quest:odile_mirror", "Odile says that it's only an old mirror. But she's turned it to the wall twice. It upsets her."],
		["mere:seen", "The room in the mirror isn't Odile's shop. It's evening in there, and it looks as if somebody is waiting."],
		["mere:ribbon", "This ribbon wasn't dropped. Somebody folded it and put it down on purpose, when they said goodbye."],
		["mere:music", "It's a dance tune. But there's nobody dancing."],
		["mere:letters", "'Did I do something wrong?' She wrote so many letters, and nobody ever answered her."],
		["mere:dress", "She'd have loved to dance, but nobody ever asked her. Not once. I would have asked her every day."],
		["mere:sat", "She has tea at four, and puts her spoon down very straight. I know who does that. I KNOW her!"],
		["mere:dance", "She thought that her father was ashamed of her. He was only afraid that people would laugh at her."],
	]},
	"orin_bell": {"ask": "Who rings back when Orin rings his bell?", "notes": [
		["quest:orin_bell", "Orin rings his bell, and nine seconds later another bell rings back. That's too late for an echo."],
		["ever:in", "All these lamps are clean and lit. So somebody still lives here, and looks after them every night."],
		["ever:hello", "She's put out a cup for a guest every night, for three hundred years. And today the guest is me."],
		["ever:echo:hall", "It was never an echo. Two sisters had two bells, and she's been answering her sister's."],
		["ever:song", "It isn't a spell. It's a lullaby, and Gran used to sing it to me. Who needs that much singing to sleep?"],
		["ever:beds", "Eleven girls left here to say sorry for something that they hadn't done. I said good night to each of them."],
		["ever_home", "She would have gone on waiting for ever. I'm so glad that Orin rang his bell."],
	]},
	"orin_song": {"ask": "Why has Orin's star stopped twinkling?", "notes": [
		["quest:orin_song", "Stars twinkle because of the air. This one has stopped. It looks as if it's listening."],
		["verse:cloudmere", "At school they hum this tune when they fold the sheets. They didn't know that it's part of a song."],
		["verse:hollowhearth", "The miners knew a verse, too. They used to sing somebody to sleep down there."],
		["verse:pearlhaven", "Even Pearlhaven had a verse. Everybody has one part, and thinks that it's the whole song."],
		["song_whole", "It isn't a song about a star. You sing it TO a star. I sang all of it, and I got goosebumps."],
		["long_song", "They heard us the first time. They only wanted to be sure that we meant it. I did."],
	]},
	"vesper_book": {"ask": "What would this town like to be?", "notes": [
		["quest:vesper_book", "Vesper has a new book for the town's plans, and the first page is empty. He's hoping that I'll have ideas."],
		["town:first", "I built something, and somebody stopped to look at it and smiled. That made my day."],
		["town:rank2", "A letter came for us. People in other places are starting to notice Moonwell."],
	]},
	"amabel_bird": {"ask": "What question is Amabel so afraid of?", "notes": [
		["quest:amabel_bird", "Amabel has told me four times that her bird 'doesn't do anything'. I never asked. Somebody else must have."],
		["bird:made", "Amabel keeps a card up her sleeve, and she touches it when she's nervous. What does it say?"],
		["town:birds_told", "Somebody once laughed at her and asked, 'What's it for?' She's been afraid of that question ever since."],
	]},
	"amabel_tram": {"ask": "Why does Amabel's tram have no front and no back?", "notes": [
		["quest:amabel_tram", "The tram looks the same at both ends. I nearly asked why, but she looked so worried. I said that it's lovely."],
		["tram:tie1", "Oma Bramble can't walk this far with her knees. Everybody knew. Only Amabel did something about it."],
		["town:tram_told", "For ten years Amabel was afraid that somebody would laugh at her tram. They just got in, and made room for her."],
	]},
	"amabel_dock": {"ask": "Which paper doesn't Amabel want me to read?", "notes": [
		["quest:amabel_dock", "Amabel hurried past one of the questions on the wall. I think that it's her own."],
		["dock:paper2", "'What would you take with you?' Everybody wrote down something for somebody else. I love this town."],
		["dock:hers", "Amabel's paper was folded up the smallest. That's how I knew that it was the important one."],
	]},
	"amabel_sky": {"ask": "Why did people laugh at Amabel's plan?", "notes": [
		["quest:amabel_sky", "A town in the sky, 'so that people can see each other's roofs'. People laughed at that. I think it's lovely."],
		["sky:made", "Amabel showed me the last part of her plan, and she watched my face. I hope she saw how much I like it."],
		["high:in", "People live up here now! There's even washing on a line. That's what she wanted it for."],
	]},
	"rowan_cloud": {"ask": "Why does that cloud stop in the same place every evening?", "notes": [
		["quest:rowan_cloud", "The same cloud stops at the same place every evening. Rowan calls it 'inconvenient'. I think it's looking for something."],
		["under:hello", "She has three different answers for me. I like her, but I don't think that anybody here knows the truth."],
		["under:tavren", "Tavren says that the ship was thrown away. But it fits its place exactly. You don't throw something so carefully."],
		["under:fenna", "The children even have a skipping song about the ship. It's a good song, but it isn't true."],
		["under:hold", "Soap, and children's shoes in four sizes. Somebody packed this ship to look after people."],
		["under:box", "She wasn't thrown out, and she wasn't dizzy. She came down to help, and she was bringing her sister's comb back."],
		["under:stone:ring", "The cloud isn't watching them. It's waiting for somebody to say that she got here safely."],
		["under_home", "The cloud still comes by, but it doesn't look worried any more. It only wanted to be invited in."],
	]},
	"moira_star": {"ask": "Where do the arrows in Moira's drawings lead?", "notes": [
		["quest:moira_star", "Gran has been talking in her sleep for eleven years. She says that it's only a dream. I don't believe her."],
		["star:in", "There's another place above the sky, and it's morning there! Nobody told me!"],
		["star:song", "So this is how the lullaby began: a girl with a blanket sang it to somebody who couldn't sleep."],
		["star:under", "It wasn't only our island. She lifted ALL of them! And they promised to say good evening to her, every night. That was the promise."],
		["star:empty", "Seven dragons used to sleep here, and they're all gone. She only wanted somebody with her when she came to see."],
		["star:letter", "They sang, and they never knew that anybody heard them. I want to find a way to tell them."],
		["star:lit", "The light only says that somebody is home. That's all you want to know on the way back."],
	]},
	"sorrel_stillroom": {"ask": "Why is there a cold wind coming out of Sorrel's cupboard?", "notes": [
		["quest:sorrel_stillroom", "Sorrel knows every jar in her shop, but she won't look at that shelf. I didn't ask why. I said I'd do it."],
		["still:in", "It's snowing inside the cupboard, and the snow has stopped in the air! Time stands still in here."],
		["still:hello", "Hesper has set the table for twelve, but nobody is coming. I don't think that she knows how long it's been."],
		["still:up", "Nothing is wrong with these herbs. Somebody told them to sleep. Who?"],
		["still:green", "Hesper asked me not to wake the last plant. If it wakes up, then it's morning. She's afraid of the morning."],
		["still:rue_told", "Hesper was ill, and she knew it. She sent Sorrel out so as not to tell her. Sorrel has blamed herself ever since."],
		["still:met", "'It isn't you, I'm only tired.' Hesper had told the truth. Sorrel couldn't believe it for fifteen years."],
	]},
	"garrick_lamps": {"ask": "Why does Garrick put a curl on his lamps?", "notes": [
		["quest:garrick_lamps", "Garrick told me twice that the curl on the lamp has no use. But he drew it three times. He likes it!"],
		["tale:garrick:back", "He wrote 'It does nothing. LEAVE IT ON', and turned that side to the wall. Why is he shy about it?"],
		["copper_lamp", "The curl is there because it's pretty. That's enough of a reason. I think he'd forgotten that."],
	]},
	"fennick_music_box": {"ask": "What can Fennick's music box remember?", "notes": [
		["quest:fennick_music_box", "Fennick has had the same idea four times today, and he was happy about it every time."],
		["tale:fennick:night", "The box listened to Fennick all night. I wonder what I sound like when I think I'm alone."],
		["music_box", "He gave me the box before he'd even tried it himself. I'll tell him how good it is."],
	]},
	"odile_moonsilver": {"ask": "Who is Odile's moonsilver hat for?", "notes": [
		["quest:odile_moonsilver", "Odile has a drawer full of lovely things that nobody ordered. She shut it quickly when I looked."],
		["tale:odile:bars", "'What would YOU like?' Nobody asks me that very often. I had to think about it."],
		["moonsilver_hat", "'Wear it to buy bread,' she said. So fine things aren't only for special days. I'm going to!"],
	]},
	"fennick_cable_car": {"ask": "Why has nobody mended the cable car?", "notes": [
		["quest:fennick_cable_car", "Everybody says that the cable car is broken. But nobody has gone up to check."],
		["tale:cable:basket", "The basket was for bread, for nine people at the abbey. Then eight, then seven... and now one. Somebody is up there alone!"],
		["cable_fixed", "The cable car was easy to mend. Everybody just thought that somebody else was looking after the abbey."],
	]},
}


static func known(flag: String) -> bool:
	if flag.begins_with("quest:"):
		var id := flag.trim_prefix("quest:")
		return Quests.accepted.has(id) or Quests.delivered.has(id)
	return StoryState.has_flag(flag)


## The subject that she took, and nobody else did (Calling).
const CALLING := {"ask": "I'm the only one who studied arcane technology. What is it good for?", "notes": [
	["calling:first", "I drew a circle, and it works! At school I was the only one who took this subject. I wish they could see."],
	["calling:goes", "The machine goes on working without me. That's what arcane technology is: help that doesn't stop when I sleep."],
	["calling:many", "Celandine said that this subject is for patient people. I'm not patient. She said that I care, and that's enough."],
	["calling:desk", "My old desk is so small! I was alone in this class, and I never once wanted another one."],
	["calling:tap", "The Moon Gate has run by itself for three hundred years. That isn't potion magic. It's MY subject!"],
	["calling:gave", "Gran could only give one potion back, by hand. My machines can do it all night. Maybe that's why I'm here."],
	["calling:took", "Somebody very clever built a machine that only takes. And then nobody checked who was paying for it."],
	["calling:turned", "The circles and the letters are the same as before. We only had to turn the Moon Gate round."],
]}


static func all() -> Array:
	return CHAPTERS + QUESTS.values() + [CALLING]


## The question of the chapter she is in, or "" once it's all told.
static func question() -> String:
	return "" if Chapter.current().is_empty() else CHAPTERS[Chapter.chapter()].ask


static func about(quest: String) -> String:
	return QUESTS[quest].ask if QUESTS.has(quest) else (CHAPTERS[0].ask if quest == "vesper_fountain" else "")


## What she has made of it so far, the newest last.
static func thoughts(wonder: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for note: Array in wonder.notes:
		if known(note[0]):
			out.append(note[1])
	return out
