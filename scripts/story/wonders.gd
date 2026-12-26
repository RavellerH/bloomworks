class_name Wonders
extends RefCounted
## What she is wondering about. Every chapter and every request has one question, and whatever turns up on the
## way gives her a thought about it: often the wrong one first. Nothing here says more than she knows by then,
## and nothing here is ever about how anybody looks. She is a young woman, and it's her own voice: warm, quick to
## be moved, and minding how other people are.

## {"ask": the question, "notes": [[flag, the thought], ...]}, one for each chapter (Chapter.CHAPTERS).
const CHAPTERS := [
	{"ask": "What stopped, the night that Gran left?", "notes": [
		["fount:heard", "Everybody's got a reason ready, bless them. And not one of them has got wet shoes."],
		["fount:way", "It turns north. Water doesn't turn by itself. Somebody asked it to, and very gently, I think."],
		["fount:gate", "Oh, that's Gran's writing. She tucked it in. She tucked in a STONE, with a blanket, the way she used to do me."],
		["fountain_fixed", "My heart's still going. It was never broken. So somebody knew that, all this time, and couldn't bring herself to say."],
		["met_mayor", "'Travelling.' She had it ready before I'd asked. And her hands weren't happy, the whole time."],
		["room_open", "Paid for eleven years ahead. Oh, Gran. You don't do that if you mean to be home by Sunday."],
		["journal_found", "Five pages, cut out so neatly. A thief would've taken the book. This was somebody who loved it."],
		["pages_known", "It was her own knife. She wasn't hiding it from me. She was hiding it FOR me. I need to sit down a moment."],
		["springs_solved", "Dawn, noon, night. She used to plait my hair and make me guess things, just like this."],
		["page_1", "It isn't a door, it's a tap. I've gone quite cold. What's it a tap ON?"],
		["chapter_1", "Gran shut it herself, and Isolde held the lantern. Poor Isolde. All those years of smiling at people."],
	]},
	{"ask": "What is it that keeps the cauldrons warm?", "notes": [
		["page_2_traced", "A forge, up there, before there was even a town. Who were they keeping warm?"],
		["horn_asked", "He hammered on it, and it went quiet. Well, I'd have gone quiet as well, poor thing."],
		["horn_made", "They all call it the angry ground. I wonder if anybody but Gran's ever sat down beside it and asked."],
		["forge_answered", "It breathes out, and then it breathes IN. Oh. I had my hand on it. It was like a sleeping cat."],
		["page_2", "It isn't a temper. It's a fever. I know what I'd do for a fever. But rocks don't get them."],
		["page_2_read", "Every kettle, every bun, every warm bath I've ever had. Somebody's been giving us all that, and we never said thank you."],
		["chapter_2", "It sighed. I gave it something warm to drink, and it sighed. You only sigh like that if you've been hungry."],
	]},
	{"ask": "Who's down there, and why did they stop talking?", "notes": [
		["root_seen", "It came up by Juniper's bed. Of everybody in town, it found the one who'd kneel down and say hello."],
		["balm_asked", "Everything that Sorrel makes goes grey, and mine doesn't. It isn't my hands. Hers are far cleverer."],
		["balm_made", "'If it has a pulse.' She said that so softly. I don't think she was joking."],
		["roots_joined", "I thought that the tree was feeding the town. But the light ran the other way. It's only trying to get home."],
		["page_3", "They were for saying good evening. We've been stamping about on somebody's voice, in our boots."],
		["page_3_read", "It didn't stop talking to us. We took away everything that it could hear us with. I could cry."],
		["chapter_3", "Every leaf turned round, like a head at a window. It was never angry. It's been lonely."],
	]},
	{"ask": "Who put out Orin's star?", "notes": [
		["blink_seen", "A lighthouse with nobody in it, and it winked at Orin. And he came to tell me in one shoe."],
		["oil_asked", "'Whoever lit them is a friend.' What a lovely thing to build into a door. Who was the last friend?"],
		["oil_made", "Perhaps it just burned out. Stars must. ...On that very same night, though? My fingers have gone all prickly."],
		["lamps_lit", "All nine. It's so pretty that I forgot to go in. It only wanted somebody to be patient with it."],
		["page_4", "It was Gran. She put out Orin's star, and she knew that he'd named it after his mother. Oh, Gran."],
		["page_4_read", "He thought that he'd done it. A boy, sitting up there in his scarf, saying sorry to the sky. I had to look at my shoes."],
		["chapter_4", "There. One light, and I made it myself, with my own two hands. ...So whose were all the others?"],
	]},
	{"ask": "Whose light have we been burning?", "notes": [
		["box_open", "Such a dear little cup. 'The last one.' The last cup? Or the last person who shared?"],
		["cakes_asked", "Every autumn, Pim's gran took cakes to somebody who'd had a very long day. So SOMEBODY knew. And she baked."],
		["cakes_made", "It breathes. It sighs. It likes cake. ...I don't think that I ought to be calling her 'it'."],
		["water_shared", "Four, and four. It's such a small, kind thing to have asked us for."],
		["page_5", "The bones aren't bones. She's been lying there all this time, right in front of us, and we've been calling her a view."],
		["page_5_read", "She KNEW. All that tea, and that smile, and she knew. I was so cross. And then I saw her hands, and I wasn't, much."],
		["chapter_5", "She's so tired that I can see through her. And she's still holding us up. I put my cheek against her. She's warm."],
	]},
	{"ask": "How do you tell a whole town a thing like that?", "notes": [
		["speech_asked", "She was doing her buttons up while she told me, and she'd got them one out. She's so frightened. She's going to do it anyway."],
		["lights_asked", "Vesper's guessed. He's asked me not to say so. He straightened his cuffs, the way he does if he's upset."],
		["festival_called", "What if they're cruel to her? Or what if they all just go home? I've got butterflies, and it isn't even my speech."],
		["chapter_6", "Nobody shouted. They were only hurt. And then Pim blew her lamp out, and I couldn't see any more, and it wasn't the dark."],
	]},
	{"ask": "Can a tap be turned the other way?", "notes": [
		["drawing_seen", "It works in seven drawings out of nine. He was so happy. I hadn't the heart to ask about the two."],
		["gate_turned", "There's a keyhole. Of course there is. She never could shut a thing once, if she could shut it twice."],
		["key_asked", "'It is persuaded.' With silk, and good manners. I do like whoever made this."],
		["gate_open", "It's open, and nothing's coming out. It's listening. ...Oh. It's our turn."],
		["bowl_set", "Three hundred years of taking. And all it ever wanted was a bowl, and somebody who'd remember to fill it."],
		["poured_back", "It's going up. All those ribbons, all those evenings by myself. So that's what they were for. I'm not crying, it's the wind."],
		["chapter_7", "Nobody had called them, and they all came. Everybody but Gran. 'The one thing she asked me to.' Gran, where ARE you?"],
	]},
	{"ask": "What did Gran go away to look after?", "notes": [
		["letter_found", "An EGG. Eleven years, and she's been sitting on an egg. I'm going to hug her, and then I'm going to be so cross."],
		["nest_asked", "It's been living on her. That's why she never came. It wasn't ever that she didn't want to. I'm going to need a minute."],
		["nest_made", "I've had it against my cheek. It's the softest thing I've ever carried. And that tea was still warm. She isn't far."],
		["nest_laid", "It knocked. I said, 'Come in.' I don't know why I said, 'Come in.' I've gone all silly."],
		["egg_answered", "It can count, and it isn't even out yet. I'm going to be no use at all when it is. I'll only cry on it."],
		["chapter_8", "I had eleven years of things to say to her, and all I did was hold on."],
	]},
]

## The same for what people ask of her. "quest:" is having taken it on.
const QUESTS := {
	"pim_sweet_delivery": {"ask": "Who's all this breakfast for?", "notes": [
		["pim_delivery_done", "She'd put out thirty cups. Four people came, and one of them was a duck. She waved to every one of them."],
	]},
	"barnaby_soup": {"ask": "Why does the soup stop at the step?", "notes": [
		["sup:bowl", "It's still hot, and there's parsley on it. Somebody took trouble over that. Why would you knock, and then go?"],
		["sup:asked", "He's got two good legs, and it's forty steps, and he couldn't look at me. Why doesn't he take it himself?"],
		["sup:step", "There was a clean bowl waiting, and she'd dried it. This isn't the first one. This isn't the first hundred."],
		["sup:ticks", "Somebody's been counting them. You don't count a thing like that unless it's keeping you company."],
		["sup:sorrel", "Angry? But he'd put the good parsley on. Nobody does that for somebody they're angry with. I'd bet my best ribbon on it."],
		["sup:barnaby", "She thinks that he's angry, and he thinks that she can't bear him. Oh, you two. Could you BOTH be wrong?"],
		["sup:fennick", "He didn't laugh. He always laughs first, in case. I wanted to put my arms round him."],
		["sup:box", "'Please don't laugh.' Oh, Fennick. It's eleven years old, and somebody's polished it this morning."],
		["sup:told", "Three of them, and each one's got just what another one needs. I've only got to carry it across the square. Carefully."],
		["sup:ask:sorrel", "She turned round to look for the salt, and she was a long time finding it. I looked at the jars, so that she could."],
		["sup:ask:fennick", "He's going to wash, and come in by the door. I'm so fond of him that it hurts a bit."],
		["sup:home", "I thought that it was going to be a sad one. It was only three kind people, being careful of each other. I'm so full. And not of soup."],
	]},
	"odile_blue_hem": {"ask": "Who is all that blue for?", "notes": [
		["quest:odile_blue_hem", "She said that it's for a customer. She said it with rather a lot of pins in her mouth, and she'd gone pink."],
		["tale:odile:dyed", "It went up the dress like an evening. I'd let go of the hem by then. I just wanted to see where it would stop."],
		["tale:odile:label", "One finger's width lower on the left. Oh, Odile. How many springs has it hung there?"],
		["odile_hem_done", "She didn't look in one single window. I keep thinking about that. I think I'll wear the thing at the back of my own wardrobe."],
	]},
	"marlow_unsigned": {"ask": "Where do Marlow's boats go?", "notes": [
		["quest:marlow_unsigned", "Five bottles, for a boat that he isn't going on. He's wrapped every one of them like a present."],
		["tale:marlow:list", "'Asked if the light's on. Asked twice.' He writes down everything that he couldn't answer."],
		["tale:marlow:told", "He rowed all night toward somewhere that he'd only ever heard people miss."],
		["marlow_crate_done", "Somebody measured the cat. With a ruler. So that they'd be sure. I'm not crying, it's windy."],
	]},
	"wren_lost_colour": {"ask": "What colour is she trying to get?", "notes": [
		["quest:wren_lost_colour", "It isn't pink. It isn't gold, either. There are forty ribbons on her floor, all of them lovely, and none of them's right."],
		["tale:wren:brought", "She stopped shouting. That's how I knew. I didn't know that she had a small voice."],
		["tale:wren:barnaby", "He couldn't tell me what colour the star was. He could tell me exactly what colour Nell was, looking at it."],
		["tale:wren:sorrel", "She's bought the same pink thread for years, and she's never wondered why. I didn't say a word. I only took it very carefully."],
		["wren_hat_done", "Four people looked at one star, and they all saw something of their own. I wonder what I'd have seen."],
	]},
	"juniper_facing": {"ask": "What are the flower beds leaning toward?", "notes": [
		["quest:juniper_facing", "She's put a little stick by each of them, to show which way they lean. She talks to them while she does it."],
		["tale:juniper:turned", "I planted them facing the path. By the time I'd brushed off my skirt, they'd all turned round."],
		["juniper_garden_done", "She'd been turning them back every morning, by herself, in case it was her. I wonder how many of us do that."],
	]},
	"marlow_lost_goods": {"ask": "Why does he keep on saying that it's in the past?", "notes": [
		["quest:marlow_lost_goods", "'It's all in the past,' he said. Twice. With such a big smile. I'd only asked how deep it was."],
		["marlow_goods_done", "He was on his way to a garden. And then it rained. And he's been selling other people umbrellas ever since."],
	]},
	"wren_pearl_hat": {"ask": "Who wears a hat under the sea?", "notes": [
		["quest:wren_pearl_hat", "Three nights running, the same dream. I'd want to know as well."],
		["tale:wren:pearls", "She can't swim. She's making it anyway. I don't think I've ever heard of anything braver, for a hat."],
		["pearl_hat", "It smells of salt, and it catches the light like the inside of a shell. She made it out of a DREAM. I'm never taking it off."],
	]},
	"pippa_admiral": {"ask": "How does a fish win at hide-and-seek?", "notes": [
		["quest:pippa_admiral", "Six days. Either he's very good at it, or they're being very sweet to him."],
		["admiral_1", "He looked straight at me before he went. He WAITED till I'd seen him. The little darling."],
		["admiral_3", "He isn't getting away. He's showing me round."],
		["admiral_5", "He likes being found. He just doesn't want it to be over. I was exactly the same at his age. Whatever his age is."],
	]},
	"garrick_below": {"ask": "Who's at the bottom of the mine?", "notes": [
		["quest:garrick_below", "Everybody else says that the roof was bad. He's the only one who was there. Did none of them ask him?"],
		["hollow_boulder", "It only wanted company. I'm beginning to think that goes for the whole mountain. And for Garrick."],
		["hollow_bridge", "Somebody hung all of these so that people would feel safe. You don't take that much care over a hole."],
		["hollow_gate", "The frogs knew the tune. So who's been singing to the frogs?"],
		["hollow_water", "They answer one another. It gave me goosebumps. An echo doesn't stop and think about it first."],
		["hollow_stubborn", "He wasn't guarding anything, the great soft lump. He'd dropped off."],
		["hollow_done", "It's her. It's the very same breath, I'd know it anywhere. I've only come at it from underneath."],
	]},
	"odile_mirror": {"ask": "Whose evening is it, in that glass?", "notes": [
		["quest:odile_mirror", "It's only an old mirror, she says. She's turned it to the wall twice, and each time she's told it that she was sorry."],
		["mere:seen", "That isn't this room. There's a lamp lit in there, and it's evening, and it looks as if somebody's waiting up."],
		["mere:ribbon", "You don't drop a ribbon like that. You fold it, and you put it down, and you try not to look back."],
		["mere:music", "It's a dance tune. My feet knew it before I did. And there's nobody dancing."],
		["mere:letters", "'Did I do something wrong?' Oh, sweetheart. No. All this time, and nobody ever wrote back."],
		["mere:dress", "'Not once,' she said. I'd have asked you. I'd have asked you every day."],
		["mere:sat", "Tea at four, and she puts the spoon down very straight. ...Oh. Oh, my dear. I KNOW her."],
		["mere:dance", "She'd thought that it was shame. It was only somebody being frightened for her. I wish that somebody had told them both sooner."],
	]},
	"orin_bell": {"ask": "Who's answering the bell?", "notes": [
		["quest:orin_bell", "It'll be an echo. ...Nine seconds late, though? He's gone quite pale. I'll go. I like a bell."],
		["ever:in", "Every one of these lamps has been trimmed. Somebody still does them, all by herself, every night."],
		["ever:hello", "She'd laid a place. Every night, for three hundred years, for whoever it was going to be. And it was me."],
		["ever:echo:hall", "Two sisters, and one bell cast in two. So it never was an echo. She's been answering her sister."],
		["ever:song", "It isn't a spell at all, it's a lullaby. I had it sung to me. What needs THAT much singing to sleep?"],
		["ever:beds", "I said good night to each of them. Eleven girls, in their good shoes, off to say sorry for somebody else."],
		["ever_home", "She'd have gone on laying that place for ever. I'm so glad that somebody rang."],
	]},
	"orin_song": {"ask": "What is that star listening for?", "notes": [
		["quest:orin_song", "Stars twinkle because of the air. He's the one who told me that. So why are we both holding our breath?"],
		["verse:cloudmere", "She didn't know that it was a verse. She thought it was only what you hum when you're folding things."],
		["verse:hollowhearth", "The miners had one. All those big men, in the dark, singing somebody to sleep."],
		["verse:pearlhaven", "Even under the sea. Everybody's got a bit of it, and they all think that theirs is all there is."],
		["song_whole", "It isn't a song about a star. It's a song TO one. I sang it through, and all the hair stood up on my arms."],
		["long_song", "They'd heard it the first time. They only wanted to be sure that we meant it. Oh, I did. I do."],
	]},
	"vesper_book": {"ask": "What would this town like to be?", "notes": [
		["quest:vesper_book", "He's ruled the first page, ever so straight, and he can't think what goes on it. He looked so hopeful."],
		["town:first", "Somebody stopped to look at it. That's all. They only stopped, and smiled, and I've been happy ever since."],
		["town:rank2", "There's a letter come. Somebody out there's been looking at us, and thinking that we're pretty."],
	]},
	"amabel_bird": {"ask": "What is she so afraid that we'll ask?", "notes": [
		["quest:amabel_bird", "It doesn't do anything, she says. That's four times now, poor love, and I hadn't asked."],
		["bird:made", "She's got a card up her sleeve, with writing on. She keeps on touching it, the way you'd touch a sore tooth."],
		["town:birds_told", "'What's it for?' That's all it was. Somebody asked her that, once, in that voice. I know that voice."],
	]},
	"amabel_tram": {"ask": "Which end is the good end?", "notes": [
		["quest:amabel_tram", "It hasn't got a front. I was going to ask how it knows where it's going. Then I saw her face, and I said that it was lovely."],
		["tram:tie1", "Oma Bramble's knees have never been up here. Everybody's known that for years. Amabel's the one who noticed."],
		["town:tram_told", "Ten years, she's been waiting for somebody to say that she'd got in at the wrong end. And they just budged up."],
	]},
	"amabel_dock": {"ask": "Which of the papers won't she let me read?", "notes": [
		["quest:amabel_dock", "She walks past her own question with her eyes shut. I used to do that, with letters."],
		["dock:paper2", "What would you take? Three sheets, and nobody's put down a single thing for themselves. I love this town."],
		["dock:hers", "It was folded up smaller than any of them. It generally is, the one that matters."],
	]},
	"amabel_sky": {"ask": "What was it that they laughed at?", "notes": [
		["quest:amabel_sky", "'So that people can see each other's roofs.' I've been looking for the joke in that. I think it's beautiful."],
		["sky:made", "She's unfolded the last bit. She watched my face the whole time. I hope that it said everything I meant it to."],
		["high:in", "There's washing up. In the sky. With pegs. Somebody's stockings. Oh, so THAT'S what it's for."],
	]},
	"rowan_cloud": {"ask": "What is that cloud looking for?", "notes": [
		["quest:rowan_cloud", "Every evening, and it always stops in the same place. He's put 'inconvenient'. I'd have put 'worried'."],
		["under:hello", "She's promised me three answers, and a chair. I like her. I don't think that any of them knows."],
		["under:tavren", "Thrown away? But it fits, so carefully, like a lid. Nobody throws a thing away that carefully."],
		["under:fenna", "It's got into a skipping song. I'll be humming it all day, and it isn't even true."],
		["under:hold", "Good soap, and a child's shoes in four sizes. Somebody packed this with her heart in her mouth."],
		["under:box", "She wasn't thrown, and she wasn't dizzy. She was bringing her sister her comb. I've got to sit down."],
		["under:stone:ring", "It hasn't been watching them. It's been waiting, all this time, for somebody to say that she got here safely."],
		["under_home", "It's only stopping by, now. I think that it just wanted to be asked in."],
	]},
	"moira_star": {"ask": "Where are all the arrows pointing?", "notes": [
		["quest:moira_star", "Somebody talking in her sleep for eleven years, and Gran says that it was only a dream. Gran always says 'only'."],
		["star:in", "There's a top to the sky, and it's morning up there. I've got it in my hair. Nobody ever tells you these things."],
		["star:song", "So that's how it starts. A girl, and a blanket, and somebody who couldn't sleep. It was only what she had with her."],
		["star:under", "Nobody caught her. She looked at them all saying goodbye, and she couldn't bear it, and she got her back under."],
		["star:empty", "Seven hollows, and grass in all of them. She didn't bring me here to find anybody. She brought me so that she'd have a hand to hold."],
		["star:letter", "They never knew that anybody had heard them. They went on singing anyway. I'll tell them. I'll find a way to tell them."],
		["star:lit", "It only says that somebody's in. It's all that anybody wants to know, on the way home."],
	]},
	"sorrel_stillroom": {"ask": "Where's that draught coming from?", "notes": [
		["quest:sorrel_stillroom", "She knows every jar in this shop with her eyes shut. She can't look at that shelf. I didn't ask. I only said I'd do it."],
		["still:in", "It's snowing in the cupboard. And it's STOPPED. Halfway down. I'm afraid to breathe on it."],
		["still:hello", "Twelve places, and all of them just coming, and the good spoons out. ...Oh. Nobody's coming, are they?"],
		["still:up", "There's nothing wrong with any of these. They've only been told to wait. Who by?"],
		["still:green", "'I'd sooner you left it, dear.' She patted my hand when she said it. That isn't how you talk about a plant."],
		["still:rue_told", "She knew. And she sent Sorrel out for flowers, so as not to say so. And Sorrel's blamed herself ever since."],
		["still:met", "'It isn't you, I'm only tired.' And it was true. She'd told her the truth, and it took fifteen years to get there."],
	]},
	"garrick_lamps": {"ask": "What's the curl for?", "notes": [
		["quest:garrick_lamps", "It doesn't hold any weight. He's told me so twice, and he's drawn it three times, and he went a bit red."],
		["tale:garrick:back", "'It does nothing. LEAVE IT ON.' He'd turned that side to the wall. Why do people do that, with the nicest thing they've got to say?"],
		["copper_lamp", "It isn't for anything. It's only pretty. I think he'd forgotten that he was allowed."],
	]},
	"fennick_music_box": {"ask": "What would you keep in a box that remembers?", "notes": [
		["quest:fennick_music_box", "He's had the same idea four times today. Every time, he was just as pleased to see it. I never want that to stop."],
		["tale:fennick:night", "It listened to him all night. I wonder what I sound like, when I think there's nobody in."],
		["music_box", "He gave it to me before he'd played with it himself. He never waits to find out if it's good. I'll tell him, then."],
	]},
	"odile_moonsilver": {"ask": "Who's it for, if nobody could ever afford it?", "notes": [
		["quest:odile_moonsilver", "She's got a whole drawer of these. Lovely things, that nobody asked for. She shut it rather quickly."],
		["tale:odile:bars", "'What would YOU like?' I nearly looked behind me, to see who she was asking."],
		["moonsilver_hat", "'Wear it to buy bread.' I'm going to. I'm going to wear it to buy bread, and stand up very straight."],
	]},
	"fennick_cable_car": {"ask": "Why has nobody mended the cable car?", "notes": [
		["quest:fennick_cable_car", "Everybody says that it's broken. Nobody's been up to look. I do seem to hear that a good deal, lately."],
		["tale:cable:basket", "A nine, and then an eight, and all the way down. And after the one, nobody came. I want to run up that mountain."],
		["cable_fixed", "All those years, just hanging there. It only wanted somebody to say, 'Go on, then. I'm watching.'"],
	]},
}


static func known(flag: String) -> bool:
	if flag.begins_with("quest:"):
		var id := flag.trim_prefix("quest:")
		return Quests.accepted.has(id) or Quests.delivered.has(id)
	return StoryState.has_flag(flag)


## The subject that she took, and nobody else did (Calling).
const CALLING := {"ask": "What is it for, the one thing that only I was taught?", "notes": [
	["calling:first", "A circle, some letters, and ask it nicely. There was one desk for this at school, and it was mine. I wish they could see."],
	["calling:goes", "It's carrying on without me. That's my whole subject, really. A kindness that doesn't stop when you go to bed."],
	["calling:many", "Celandine said it was for patient people. I said I wasn't one. She said, 'No, dear. But you mind.'"],
	["calling:desk", "It's so small. I must have sat with my knees up by my ears. And I never once wanted to be in the other room."],
	["calling:tap", "A tap that runs for three hundred years, all by itself. That isn't potions. Oh dear. That's my subject."],
	["calling:gave", "Gran only had two hands, so she gave one potion back. Mine could do it while I'm asleep. ...Is that what I'm for?"],
	["calling:took", "Somebody as clever as anything made a machine that only takes. And then they stopped asking it how it was."],
	["calling:turned", "Same circles. Same letters. It only wanted turning round. I should like to tell that to a very small desk."],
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
