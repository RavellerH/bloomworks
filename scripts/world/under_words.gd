class_name UnderWords
extends RefCounted
## Everything that is said and written in the green country. Shots of scenes as in FarPlace.play.

## These go along with her: [from, to (both from where she is), seconds, lens, words].
const FIRST := [
	[Vector3(-20, 9, 30), Vector3(-12, 7, 26), 8.5, 56.0, "It wasn't on anybody's map. Kito would be beside himself. There was an island, and it had been a city, and then for a very long time nobody had told it to stop growing."],
	[Vector3(12, 6, 24), Vector3(6, 5, 28), 8.0, 60.0, "The old dragon folded her wings in and went up the river, between the trees, as you'd go along a hall in a house that you used to know."],
	[Vector3(10, 13, 34), Vector3(22, 24, 34), 8.5, 58.0, "Something lay across the gorge, from one side right to the other. It was white, under the moss, and there was gold on it. It hadn't been built there. It had arrived."],
]

const HELLO := [
	"Stay there, please. Both of you. ...No. She may lie down, if she'd like to. She's walked on nothing for a long way.",
	"You came down out of the sky. People don't. In all the time that we've been counting, nobody ever has. Bar one, and she's lying across my river.",
	"Maelis. I keep the tree, and the tree keeps the rest of us. They'll be along: they've all just remembered something that wants doing over here.",
	"You're looking at the ears. It's quite all right. We're looking at yours. They're very neat.",
	"We're what was left. When the water came up, there were some who had a way to leave, and they left. And there were some who stayed with the ones who couldn't. That's us. That's the whole of our history. It fits on a bowl.",
	"You'll want to know about the ship. Everybody would, I expect, if there were ever anybody. Ask Tavren. Ask Fenna. Then come and ask me, and you'll have three answers, and you can see what you make of them.",
]
const HELLO_AGAIN := ["Ask Tavren about the ship, and then Fenna. I'll go last. I generally do."]
const TAVREN := [
	"Mind the third plank. It isn't loose. I only like people to mind it.",
	"The ship? I build boats, so I'll tell you what a boatbuilder sees. There's no fire in her. There's no hole in her that the weather didn't make. Nobody shot her, and she didn't break.",
	"But look how she lies. Dead across, rim to rim, and not a yard to spare at either end. You'd need to be the unluckiest pilot who ever lived to come down like that by accident. So I say that somebody threw her. Somebody up there was finished with her.",
	"My gran learned to walk on that deck. So did I. It's the only road to the west side. ...You'd think that they'd have come back for it. It's a good ship.",
]
const TAVREN_AGAIN := ["West side's through the ship and out by the tail. Mind the third plank."]
const FENNA := [
	"Is that a DRAGON? Is she yours? Are you hers? Does she bite? Can I tell people that she does?",
	"I do the messages. All of them. There are only thirty-one of us, so mostly it's 'supper'.",
	"I know about the ship, there's a song! “Up went the proud ones, up in the blue, and one looked down, and the wind blew through.” It means that she got dizzy. From being proud. And she fell off the sky. It's a skipping song, so you have to be quick.",
	"There's a word on her side. We call her the Nevel, because that's what it says. But I measured, and there's room for more. The end's come off.",
	"Maelis says not to go in the front bit. It isn't forbidden. It's only that nobody's asked.",
]
const FENNA_AGAIN := ["“Up went the proud ones, up in the blue!” You have to jump on 'blue'."]
const ASKED := [
	"Thrown away, he says. Dizzy, says she. My mother told me that it was a warning, and her mother told her that it was a judgement. That's four, and I promised you three.",
	"I'll tell you what I know, instead of what I was told. There's a cloud up there. It's there every evening. The others go by. That one comes and stands.",
	"I've been afraid of it since I was smaller than Fenna. I think that it's looking at us. I've never once thought to ask it what for.",
	"The front of the ship has been shut since the day she came. Nobody's asked to go in. ...You were just about to. You've got just that sort of face.",
	"Go on, then. But look at her first, on your way there. The wheel, and the lamp, and the horn. We've told a great many stories about that ship, and I don't believe that one of us has ever looked at her.",
]
const WAITING := ["The wheel, and the lamp, and the horn. Then the door at the front. I'll be here. I've put some water on, so as to have something to look at."]
## On her deck, where anybody could have seen it.
const LOOKS := {
	"helm": ["the wheel", "It's turned as far over as it goes, and tied there, with strips of a blanket. Then it's been tied again. Somebody was steering her, right to the end"],
	"lamp": ["the lamp", "There isn't one crack in the glass. The candle has burned all the way down by itself. She can't have come down hard"],
	"horn": ["the horn", "You'd talk to somebody a long way off with this. It's the only thing on the deck that's broken. Whoever was here, they couldn't tell anybody what had happened"],
}
const THINK := "You've heard three stories, and you've seen three things. What do you think happened?"
const GUESSES := ["Somebody threw her away.", "She got dizzy, and she fell.", "Somebody landed her here, on purpose."]
const BUT := ["But somebody was steering. You don't tie a wheel twice in a ship that you're throwing away. Think again",
	"But the lamp isn't even cracked. If she'd fallen, it would be in pieces. Think again"]
## If she'd worked it out for herself, before she read it.
const KNEW := "Fenna says that you knew before you'd opened the door. You'd looked at the wheel. ...We've walked past that wheel every day of our lives, and told each other stories about it."

## In the front of her, among the boxes.
const HOLD := [
	[Vector3(-4.6, 2.3, 0.0), Vector3(-3.4, 2.0, 0.0), Vector3(3, 0.8, 0), Vector3(3, 0.8, 0), 8.5, 62.0, "Forty boxes. Every one of them had been wrapped in a blanket, and tied, and then tied again by somebody who didn't trust the first knot."],
	[Vector3(-2.4, 1.6, 1.3), Vector3(-1.0, 1.5, 1.2), Vector3(-0.6, 0.8, -2.8), Vector3(0.8, 0.8, -2.8), 9.0, 40.0, "Seeds. Needles. Good soap. A child's shoes, in four sizes, as you'd bring them if you hadn't been told how old she was by now. And a name on every lid."],
	[Vector3(1.0, 1.7, 0.9), Vector3(1.8, 1.5, 0.7), Vector3(4.6, 0.8, 0), Vector3(4.6, 0.8, 0), 7.5, 44.0, "It isn't what you'd pack to be thrown away in."],
]
const LOG := ["The pilot's book", """The cloud-ship  N E V E L · · ·
out of· · · V E L L A,  the ninth landing
(it has been rained on, just there, both times)

They say that there's nobody left down there. They say it so kindly that they've stopped looking. I look. And there are lamps.

I've taken the old ship, and all that she'd carry, and put a name on everything: the ones who stayed. There's always somebody who's called after somebody.

Later. She won't go up again, and there's nowhere to put her. There are people on every flat bit, with their faces up. There's nobody in the gorge. If I bring her in slantwise, I believe that she'd just fit.

Later. She fits.

Her voice is broken. They'll think that I fell. I shouldn't like them to go on thinking it.

Ivelle"""]
const BOX_FOUND := "One of the lids says HALLA. There's a green leaf painted by the name. You've seen that leaf: it's on every door under the tree"
const TO_MAELIS := [
	"You've been a long time. ...What have you got there?",
	"That's our leaf. That's the leaf over my door. Halla was my grandmother's grandmother's... no, further. She's the first name that we've got. She stayed.",
	"“To my sister. I've brought your good comb. You left it on the step when you went back for the others. I've kept your place at the table. I ask them to lay it, and they do.”",
	"...",
	"I'm quite all right. I'm only sitting down.",
	"They were sisters. One of them went up, and one of them stayed, and somebody always told it as if we'd quarrelled.",
	"Come round the side of the house with me. There's something that hangs on the wall. It's always hung there. We call it Halla's sister's coat, and nobody's ever been able to say what sort of animal it was.",
]
const COAT := [
	[Vector3(2.6, 1.6, 3.4), Vector3(1.6, 1.5, 2.9), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 8.5, 44.0, "It was white. It hung from two pegs, as wide as the wall, and every feather in it was as long as your arm."],
	[Vector3(-1.8, 1.5, 2.6), Vector3(-1.1, 1.5, 2.3), Vector3(0, 1.6, 0), Vector3(0, 1.6, 0), 9.0, 38.0, "“She didn't fall,” said Maelis. “She got here. And then she came in, and hung them up, and stayed to supper.”"],
	[Vector3(0.4, 1.4, 3.4), Vector3(0.2, 1.6, 4.4), Vector3(0, 1.5, 0), Vector3(0, 1.7, 0), 8.5, 42.0, "She put her hand up to one of her own ears, as you do when you've just been told who you take after."],
]
const TOLD := [
	"So that's what it wants, up there. It isn't looking at us. It's looking for her.",
	"All this time. It comes every evening, and it stands there, and it doesn't like to shout.",
	"Well. Somebody ought to tell them that she got here.",
	"There were stones for it, once. The old people had them everywhere, to talk with. There are three round here that used to do for the sky: one's on the great flat tower, one's on the thin one beside it. And the ring in the river.",
	"I've never heard one of them say a word. But then, I don't believe that anybody's ever said good morning to one.",
]
const STONES_WAITING := ["Good morning to the stones, from me. On the flat tower, and on the thin one, and the ring in the river. The ring only listens if you go through it. That's what's written on it. I'd always thought that it was a proverb."]

## What each of the stones remembers: who was there, and what was seen.
const STONES := {
	"flat": {"who": [["Elowen", Vector3(-0.9, 0, -1.6), PI, "ual/Sitting_Idle", true], ["Juniper", Vector3(0.7, 0, -1.7), PI, "ual/Sitting_Idle", false]], "shots": [
		[Vector3(3.4, 1.3, 2.4), Vector3(2.4, 1.3, 2.0), Vector3(0, 0.8, -1.8), Vector3(-0.2, 0.9, -1.8), 8.5, 48.0, "They used to come up here in the evenings, with something hot, the pair of them. Ivelle did the looking. Halla did the soup."],
		[Vector3(0.2, 1.3, 2.8), Vector3(0.6, 1.8, 4.6), Vector3(-1.0, 1.7, -8), Vector3(-1.6, 2.8, -8), 9.0, 50.0, "“Do you want to go back?” “No,” said Ivelle. “I only want them to know that I'm not sorry.”"],
	], "line": "That's one awake. It says good morning. It says it rather loudly, it's out of practice"},
	"thin": {"who": [["Elowen", Vector3(0, 0, -0.9), PI, "ual/Idle", true]], "shots": [
		[Vector3(-3.4, 0.8, 2.6), Vector3(-2.8, 1.4, 2.2), Vector3(0, 1.4, -1), Vector3(0, 1.4, -1), 8.0, 46.0, "She tried it once. She was a good deal older by then. She put them on again, and stood just here, with her toes over the edge."],
		[Vector3(-1.6, 2.6, 3.0), Vector3(-1.0, 3.4, 2.6), Vector3(0, 1.2, -2), Vector3(0, -3, -9), 9.0, 46.0, "And somebody small called up, from ever so far down, that it was supper. And she laughed, and took them off, and went down by the stairs."],
	], "line": "That's another. There used to be stairs, it says. It's very sorry about the stairs"},
	"ring": {"who": [], "shots": [
		[Vector3(-46, 20, -66), Vector3(-34, 14, -84), Vector3(0, 6, 0), Vector3(0, 6, 0), 8.5, 54.0, "It isn't a door, and it never was one. It's an ear. It was only ever waiting for somebody to go by."],
	], "line": "And the ring. You can feel it in your teeth"},
}

const READY := [
	"Did you hear it? All the cups rang, on the shelf. Fenna's run round to everybody and told them it was her.",
	"It's a pity to do it by daylight. One ought to do that kind of thing with a lamp. Will you stay till the evening? We're all going to stand on the ship. We've stood on her all our lives. I thought that we might do it on purpose.",
]
const EVENING := [
	[Vector3(19, 3.6, -0.5), Vector3(13, 2.7, 0.8), Vector3(-2, 1.3, 0), Vector3(-2, 1.3, 0), 9.5, 56.0, "They all came. Thirty-one of them, and every one had brought a lamp, and most of them had brought a second one in case somebody had forgotten."],
	[Vector3(5.0, 1.9, 3.6), Vector3(3.6, 1.8, 3.0), Vector3(-1.2, 1.4, -0.6), Vector3(-1.2, 1.4, -0.6), 8.5, 40.0, "“What does one say?” said Maelis. “After all that. We've had three hundred years to think of it, between us, and I've gone quite blank.”"],
]
const SAY := ["“She got here.”", "“We're all right. Are you?”", "“Supper's at six.”"]
const SAID := [
	"So that's what you sent. It was what she'd wanted to say. It was only rather late, and it's never as late as you think.",
	"So that's what you sent. Nobody had asked them that, up there. Not ever. It's the sort of thing that people don't, if you live in a very grand house.",
	"So that's what you sent. Maelis said that it was exactly right, and that they'd have to see about more bowls.",
]
const SENT := [
	[Vector3(-70, 30, 96), Vector3(-90, 44, 120), Vector3(0, 6, 0), Vector3(0, 30, -20), 9.0, 56.0, ""],
	[Vector3(40, 46, 40), Vector3(39, 47, 34), Vector3(-58, 122, -260), Vector3(-58, 126, -260), 10.0, 40.0, "The cloud stopped. You wouldn't have thought that a cloud could be taken aback. For quite a long time there was only the river."],
	[Vector3(39, 47, 34), Vector3(38, 48, 28), Vector3(-58, 126, -260), Vector3(-58, 128, -260), 11.0, 24.0, "And then, right up in the white of it, where there wasn't anything, somebody lit a lamp. And somebody else did. And then they all did."],
	[Vector3(2.2, 1.7, 3.0), Vector3(1.6, 1.6, 2.5), Vector3(-0.6, 1.45, -0.4), Vector3(-0.6, 1.45, -0.4), 9.5, 38.0, "It didn't come any nearer. It's a long way, and it had been a long time, and I expect that they'd all sat down. But something was coming down through the evening, turning over and over: one white feather. Fenna caught it. She'd like that written down."],
]
const HOMEWARD := "They've made you something out of the tree, and there's a feather in it. And that cloud isn't going against the wind any more. It's only stopping by"

## Afterwards: what they come out with, by the day.
const AFTER := {
	"maelis": ["It was here again last night. It stayed till the lamps went out. I waved. I've never felt so foolish, or so well.", "I've had the coat down, and brushed it. It smells of cold air and soup.", "We lay two more places, now. One for up there, and one for you. You needn't come. It's only so that you know.", "I've been thinking about 'the ones who left'. I've told Fenna to find another word for the song. She's got 'the ones upstairs'."],
	"tavren": ["I had her down as thrown away. I've said sorry to her. Out loud. On the third plank.", "“If I bring her in slantwise.” Slantwise! With no lift, and a river wind! I'd have liked to shake that woman by the hand.", "I'm building something. It isn't a boat. It's got too much sail on it to be a boat. Don't tell Maelis.", "I've cleaned the name off, as far as it goes. I still can't tell you how it ends. I'd sooner that somebody came and told me."],
	"fenna": ["I'm doing messages for the SKY now! There's only been one, and it was a feather! I've got it safe!", "“Up went the first ones, up in the blue, and one came down, and she brought us shoes!” It's better! You can jump on 'shoes'!", "Your dragon let me sit on her foot. She said that I could. Well, she didn't say that I couldn't.", "I've told everybody that she bites. She doesn't mind. I asked."],
}
const COAT_AGAIN := "Halla's sister's coat. It's been brushed"
const BOXES_AGAIN := "Thirty-nine boxes. They're opening one a night, all of them together, and reading out the lid"
