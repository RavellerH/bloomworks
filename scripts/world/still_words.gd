class_name StillWords
extends RefCounted
## Everything that is said and written in the garden behind the stillroom. A shot of a scene is
## [camera from, to, looking at, and at the end, seconds, lens, words] (FarPlace.play).

## The herbs, by what each is for. says: what is written on its slate. woken: when it stands up.
const HERBS := {
	"rosemary": {"name": "Rosemary", "for": "remembering", "hint": "E  Tell it something you remember", "woken": "It uncurls slowly, the way one does at a name. The whole bed smells of a kitchen that you used to know"},
	"lavender": {"name": "Lavender", "for": "rest", "hint": "E  Sit down beside it", "woken": "It never minded the snow. It only wanted somebody else to stop as well"},
	"chamomile": {"name": "Chamomile", "for": "shy things", "hint": "It's blushing. It might manage, if nobody were looking", "woken": "All at once, behind your back, and then a great many small faces pretending that they'd always been there"},
	"mint": {"name": "Mint", "for": "high spirits", "hint": "E  Catch it", "woken": "Caught! It isn't a bit sorry. It's all over the path, and it's laughing"},
	"elder": {"name": "Elder", "for": "good manners", "hint": "An elder likes to be asked nicely.   G  Curtsy", "woken": "The old tree bends, just as far as you did, and comes up again covered in lace"},
	"sage": {"name": "Sage", "for": "mending", "hint": "E  Pour it something kind   (2 Glowcap Salve, 2 Dew Tonic)", "woken": "It drinks it down to the root. You can see each leaf get the news"},
	"thyme": {"name": "Thyme", "for": "time", "hint": "The dial has stopped. It might go round, if somebody went round with it", "woken": "The shadow comes round with you, and round, and catches up. Somewhere a clock that's been holding its breath lets go"},
	"mugwort": {"name": "Mugwort", "for": "dreams", "hint": "It's asleep, and dreaming in the dark. LMB sparks would light those three little lamps", "woken": "Silver, right to the top. It was awake the whole time, on the inside"},
	"rue": {"name": "Rue", "for": "being sorry", "hint": "E  Say good morning to it", "woken": ""},
}

const FIRST := [
	[Vector3(0, 1.7, 5.5), Vector3(0, 1.8, 3.4), Vector3(0, 1.4, -4), Vector3(0, 1.6, -20), 6.5, 46.0, "Behind the jars there was cold air. Behind the cold air there were twigs. Behind the twigs it was snowing, and it had stopped."],
	[Vector3(-7, 2.0, -6), Vector3(-11, 6.5, -14), Vector3(0, 3.0, -40), Vector3(0, 2.0, -62), 9.0, 52.0, "Every flake of it hung where it was, as if somebody had said, 'Wait.'"],
	[Vector3(5.5, 2.4, -46), Vector3(3.8, 1.9, -50), Vector3(0, 1.0, -62), Vector3(0, 1.1, -63), 8.0, 38.0, "And in the middle of the garden there was a table laid for twelve, with all the candles lit."],
]

const HELLO := [
	"Oh! You've let the... no. No, you haven't. It doesn't get in here, does it, the draught. I forget. Come and sit. There's soup.",
	"Hesper Yarrow. I had the shop, before. This is my stillroom garden. Every apothecary has one behind the good jars. They don't generally tell people.",
	"It's supper. It's been supper for a little while. They're all just coming. I've only got to keep it warm.",
	"The herbs have gone to sleep on me. I don't like to bother you, dear, only you've got the hands for it. They each want something different. They always did.",
	"And say good morning to the ground, while you're out there. Like this, look. From the feet. It's the first thing I ever taught anybody.",
]
## How she takes it, by how many of the herbs are up.
const WAITING := {
	0: ["They'll be here in a minute. I've put the good spoons out.", "There's nothing to it, dear. You only find out what they're for, and then be a bit of that."],
	1: ["I can smell rosemary. No, whichever it was. It's gone right through me. ...Have some soup.", "Was that a bird? It can't have been. It's evening."],
	3: ["It's getting to be quite green out there. I'll have to move the coats.", "I had a girl who worked for me. She'd have been out there with you, with no hat on. Clever hands. She was always certain that it was her fault."],
	5: ["I've counted the bowls. It's always twelve. I count them so that I shan't count anything else.", "I sent her out for something, that evening. For snowdrops, I think. I said, 'Take your time.' I did say that."],
	7: ["The candles are getting low. They've never done that.", "You've done nearly all of them. ...You might leave me the last one, dear. If it's all the same to you."],
}
const RUE := [
	[Vector3(4.2, 1.5, 4.6), Vector3(3.0, 1.35, 3.6), Vector3(0, 0.5, 0), Vector3(0, 0.6, 0), 6.0, 42.0, "Everything else was up. It stood in the last of the snow with its back to you."],
	[Vector3(-1.6, 1.6, 2.4), Vector3(-1.4, 1.55, 2.1), Vector3(1.5, 1.35, 0.4), Vector3(1.5, 1.38, 0.4), 8.0, 34.0, "“That one's mine,” said Hesper. “I'd sooner you left it, dear. If that one wakes up then it's morning.”"],
	[Vector3(3.3, 1.5, 2.2), Vector3(3.0, 1.48, 1.9), Vector3(1.5, 1.42, 0.4), Vector3(1.5, 1.42, 0.4), 9.5, 30.0, "“I was ill, you see. I knew what it was. I'm good at knowing what it is. And they were all coming to supper, and it was so pretty out, and I thought, I won't say. Not tonight.”"],
	[Vector3(0.4, 1.5, 2.6), Vector3(0.6, 1.5, 2.2), Vector3(1.5, 1.42, 0.4), Vector3(1.5, 1.40, 0.4), 9.5, 30.0, "“So I sent her out of the room, and I asked the garden to stay just as it was. Only until I'd thought how to tell her.”"],
	[Vector3(6.0, 3.4, 8.0), Vector3(9.0, 6.4, 12.0), Vector3(0.8, 0.8, 0.2), Vector3(0.8, 0.6, 0.2), 7.5, 46.0, "“I've got the soup to see to,” she said. And she went back to the table, and stood there."],
]

const TOLD := [
	"You've been in my cupboard for a while. Did you find the jar? ...What's that in your hair? That's a snowdrop. It's the wrong time of year for a snowdrop.",
	"Say that again. ...No. Don't. I heard you. Hesper Yarrow. With soup.",
	"I went out for snowdrops, and when I came back there was a wall where the door had been. Nineteen years. I thought I'd made it too strong. The draught. I've never told anybody what I thought.",
	"She said, 'It isn't you, Sorrel, I'm only tired.' And I wrote down the dose. I've still got the paper. I look at it when I'm feeling too pleased with myself.",
	"She KNEW? ...Get my bag. No. Leave the bag. Get the basin. The blue one, and the kettle, and the hairbrush. I know exactly what she needs. I've known it for nineteen years.",
]
const MEET := [
	[Vector3(3.4, 1.7, 2.4), Vector3(2.7, 1.6, 2.0), Vector3(0, 1.3, 0.3), Vector3(0, 1.35, 0.3), 6.0, 42.0, "“You're late,” said Hesper, without turning round. “I've kept it warm. Did you find any...”"],
	[Vector3(1.5, 1.55, -1.3), Vector3(1.25, 1.52, -1.05), Vector3(-0.35, 1.42, 0.9), Vector3(-0.35, 1.42, 0.9), 7.5, 32.0, "“They were all out of snowdrops,” said Sorrel. “It took me a while.”"],
	[Vector3(-1.9, 1.5, 1.3), Vector3(-1.6, 1.48, 1.1), Vector3(0.35, 1.40, -0.1), Vector3(0.35, 1.38, -0.1), 8.0, 30.0, "“You've gone grey,” said Hesper. “Just there. Oh, my girl. How long have I been stirring this?”"],
	[Vector3(-1.5, 1.52, -0.7), Vector3(-1.25, 1.50, -0.5), Vector3(-0.35, 1.42, 0.9), Vector3(-0.35, 1.42, 0.9), 9.0, 30.0, "“You taught me to ask everybody where it hurts,” said Sorrel. “And I never asked you. Sit down. No. Not to serve. SIT DOWN.”"],
	[Vector3(-3.4, 1.8, 3.4), Vector3(-3.8, 1.9, 4.0), Vector3(0, 1.0, 0.3), Vector3(0, 0.9, 0.3), 6.5, 40.0, "Nobody had ever pulled out a chair at that table for Hesper Yarrow. She looked at it as if it might be for somebody else."],
]
## Three things to be done for her: what one touches, and what comes of it.
const CARES := {
	"kettle": ["E  Put the kettle on", "“I can do that,” she said. “I know you can,” said Sorrel. “Sit still”"],
	"basin": ["E  Fill the blue basin", "Hot water, and a fistful of your lavender. She put her feet in, and said a word that isn't in any herbal"],
	"brush": ["E  Brush her hair", "It took a long time. There were nineteen years in it, and a good many twigs. About halfway through, her shoulders came down"],
}
const MORNING := [
	[Vector3(1.6, 1.4, -2.5), Vector3(1.15, 1.32, -1.95), Vector3(-0.1, 0.98, 0), Vector3(-0.05, 1.02, 0), 8.5, 36.0, "“It hurts,” said Hesper Yarrow. “Here. It has for ages.” It was the first time that she'd ever said it to anybody."],
	[Vector3(1.1, 1.5, 0.75), Vector3(0.85, 1.46, 0.55), Vector3(-0.85, 1.38, -0.55), Vector3(-0.85, 1.38, -0.55), 8.0, 32.0, "“I know,” said Sorrel. “I've got something for that. I've had nineteen years to get it right.”"],
	[Vector3(9.0, 2.6, 1.6), Vector3(10.4, 2.3, 0.2), Vector3(17.6, 0.9, -5.7), Vector3(17.6, 2.6, -5.7), 7.0, 40.0, "And over by the wall, with nobody asking it to, the last one lifted its head."],
	[Vector3(-14, 3.0, 26), Vector3(-20, 13.0, 40), Vector3(0, 3.0, -10), Vector3(0, 12.0, -60), 11.0, 60.0, "It was morning. It had been trying to be morning for nineteen years."],
	[Vector3(9, 2.4, 12), Vector3(12, 3.6, 16), Vector3(0, 1.2, 0), Vector3(0, 1.4, 0), 8.0, 48.0, "The snow let go, all of it at once. And it wasn't snow."],
]
const AFTER := {
	"hesper": ["I've been told to sit until noon. I've been given a book. I've read the same line four times, and it's a lovely line.", "I'm not mended, dear. I'm looked after. It turns out that's the bigger half.",
		"She comes on Sundays. She says it's to check on me. She brings her washing.", "Nobody's hungry, nobody's late, and the sun's on my feet. I didn't know that I was allowed."],
	"sorrel": "I made the forty-second draught today. For somebody I've got the address of. I've had the paper framed, with the dose on it. It was right. It was right the whole time.",
}
const WAKE_STAG := [
	[Vector3(9, 2.0, 11), Vector3(6.5, 1.8, 9.0), Vector3(0, 1.6, 0), Vector3(0, 2.2, 0), 5.5, 46.0, "There was a drift by the north wall that was a good deal too tidy. It breathed out."],
	[Vector3(-5.2, 1.2, 6.2), Vector3(-6.4, 1.8, 7.4), Vector3(0, 1.6, 0), Vector3(0, 3.0, 0), 6.5, 48.0, "It got up a leg at a time, the way that old gentlemen do, and shook off the winter."],
	[Vector3(2.6, 2.6, 5.4), Vector3(1.9, 2.6, 4.6), Vector3(0, 2.9, 0), Vector3(0, 3.0, 0), 6.5, 40.0, "Then it put down its head, with an orchard on it, and waited for you to get on."],
]
