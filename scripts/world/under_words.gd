class_name UnderWords
extends RefCounted
## Everything that is said and written in the green country. Shots of scenes as in FarPlace.play.

## These go along with her: [from, to (both from where she is), seconds, lens, words].
const FIRST := [
	[Vector3(-20, 9, 30), Vector3(-12, 7, 26), 8.5, 56.0, "This island wasn't on any map. Once it had been a city. Then the forest had grown over it for three hundred years."],
	[Vector3(12, 6, 24), Vector3(6, 5, 28), 8.0, 60.0, "The old dragon flew up the river, between the trees. She knew the way."],
	[Vector3(10, 13, 34), Vector3(22, 24, 34), 8.5, 58.0, "Something huge lay across the gorge, white and gold under the moss. Nobody had built it there. It had fallen from the sky."],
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
	"We always put out one bowl too many at supper. It's a rule. Halla made it, and she was the very first of us. Nobody knows who it's for. I asked.",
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
	[Vector3(-4.6, 2.3, 0.0), Vector3(-3.4, 2.0, 0.0), Vector3(3, 0.8, 0), Vector3(3, 0.8, 0), 8.5, 62.0, "There were forty boxes inside. Somebody had wrapped every one in a blanket, and tied it twice."],
	[Vector3(-3.2, 1.45, -0.5), Vector3(-1.7, 1.45, -0.5), Vector3(-3.0, 1.0, -2.8), Vector3(-1.5, 1.0, -2.8), 7.5, 44.0, "There was a name on every lid. TAM. OLD BETH. PERRIN, WHO WHISTLES."],
	[Vector3(0.3, 2.0, -1.2), Vector3(0.55, 1.9, -1.3), Vector3(0.68, 0.95, -2.65), Vector3(0.72, 0.95, -2.65), 5.5, 40.0, "Seeds. Needles. Good soap."],
	[Vector3(1.3, 1.95, -0.9), Vector3(1.6, 1.85, -1.0), Vector3(1.62, 1.12, -2.3), Vector3(1.68, 1.12, -2.3), 7.5, 42.0, "And a child's shoes, in four sizes. Somebody hadn't known how much the child would have grown."],
	[Vector3(1.6, 1.85, -1.0), Vector3(1.64, 1.8, -1.1), Vector3(1.68, 1.12, -2.3), Vector3(1.68, 1.12, -2.3), 3.0, 42.0, ""],
	[Vector3(1.0, 1.7, 0.9), Vector3(1.8, 1.5, 0.7), Vector3(4.6, 0.8, 0), Vector3(4.6, 0.8, 0), 7.5, 44.0, "These were presents. The ship hadn't been thrown away. It had been on its way to visit somebody."],
]
## Whose they are. Some of the names go round again: somebody's always called after somebody.
const LIDS := ["OLD BETH", "TAM", "WILLA", "PERRIN, WHO WHISTLES", "JORY", "THE TWINS", "NELL", "MARTA", "HOB AND HIS DOG", "LITTLE NELL", "WHOEVER MENDS THE BOATS", "ROSE", "OTTO", "THE BAKER", "SENN", "BRAN", "AUNT IDA", "FINN", "THE ONE WHO SINGS"]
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
	[Vector3(2.6, 1.6, 3.4), Vector3(1.6, 1.5, 2.9), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 8.5, 44.0, "A pair of white wings hung on the wall. Every feather was as long as your arm."],
	[Vector3(-1.8, 1.5, 2.6), Vector3(-1.1, 1.5, 2.3), Vector3(0, 1.6, 0), Vector3(0, 1.6, 0), 9.0, 38.0, "“They were Ivelle's,” said Maelis. “She didn't fall. She flew here. She hung up her wings, and stayed for supper, and never left.”"],
	[Vector3(0.4, 1.4, 3.4), Vector3(0.2, 1.6, 4.4), Vector3(0, 1.5, 0), Vector3(0, 1.7, 0), 8.5, 42.0, "Maelis touched one of her own pointed ears. So that was where her family got them."],
]
const TOLD := [
	"So that's who the bowl was for. She came, and she sat down to it. And they went on putting one out, in case anybody else did.",
	"So that's what it wants, up there. It isn't looking at us. It's looking for her.",
	"All this time. It comes every evening, and it stands there, and it doesn't like to shout.",
	"Well. Somebody ought to tell them that she got here.",
	"There were stones for it, once. The old people had them everywhere, to talk with. There are three here, and they work together. The one on the flat tower listens to you. The one on the thin tower lifts your voice above the trees. And the ring in the river sends it up to the cloud.",
	"You have to wake all three. Say good morning to the two stones. The ring is different. You have to go through it, because it carries whatever passes through.",
	"I've never heard one of them say a word. But then, I don't believe that anybody's ever said good morning to one.",
]
const STONES_WAITING := ["Good morning to the stones, from me. On the flat tower, and on the thin one, and the ring in the river. The ring only listens if you go through it. That's what's written on it. I'd always thought that it was a proverb."]

## What each of the stones remembers: who was there, and what was seen.
const STONES := {
	"flat": {"who": [["Elowen", Vector3(-0.9, 0, -1.6), PI, "ual/Sitting_Idle", true], ["Juniper", Vector3(0.7, 0, -1.7), PI, "ual/Sitting_Idle", false]], "shots": [
		[Vector3(3.4, 1.3, 2.4), Vector3(2.4, 1.3, 2.0), Vector3(0, 0.8, -1.8), Vector3(-0.2, 0.9, -1.8), 8.5, 48.0, "The two sisters, Ivelle and Halla, used to come up here in the evenings. Halla brought soup. Ivelle looked at the sky."],
		[Vector3(0.2, 1.3, 2.8), Vector3(0.6, 1.8, 4.6), Vector3(-1.0, 1.7, -8), Vector3(-1.6, 2.8, -8), 9.0, 50.0, "“Do you want to go back?” “No,” said Ivelle. “I only want them to know that I'm happy here.”"],
	], "line": "That's one awake. It says good morning. It says it rather loudly, it's out of practice"},
	"thin": {"who": [["Elowen", Vector3(0, 0, -0.9), PI, "ual/Idle", true]], "shots": [
		[Vector3(-3.4, 0.8, 2.6), Vector3(-2.8, 1.4, 2.2), Vector3(0, 1.4, -1), Vector3(0, 1.4, -1), 8.0, 46.0, "Once, when she was much older, Ivelle put her wings on again and stood here, right at the edge."],
		[Vector3(-1.6, 2.6, 3.0), Vector3(-1.0, 3.4, 2.6), Vector3(0, 1.2, -2), Vector3(0, -3, -9), 9.0, 46.0, "Then a child called from below that supper was ready. Ivelle laughed, took off her wings, and went down by the stairs."],
	], "line": "That's another. There used to be stairs, it says. It's very sorry about the stairs"},
	"ring": {"who": [], "shots": [
		[Vector3(-46, 20, -66), Vector3(-34, 14, -84), Vector3(0, 6, 0), Vector3(0, 6, 0), 8.5, 54.0, "It isn't a door. It's an ear. It carries voices up to the cloud city, and it had been waiting for somebody to speak."],
	], "line": "And the ring. You can feel it in your teeth"},
}

const READY := [
	"Did you hear it? All the cups rang, on the shelf. Fenna's run round to everybody and told them it was her.",
	"It's a pity to do it by daylight. One ought to do that kind of thing with a lamp. Will you stay till the evening? We're all going to stand on the ship. We've stood on her all our lives. I thought that we might do it on purpose.",
]
const EVENING := [
	[Vector3(19, 3.6, -0.5), Vector3(13, 2.7, 0.8), Vector3(-2, 1.3, 0), Vector3(-2, 1.3, 0), 9.5, 56.0, "All thirty-one of them came. Everybody brought a lamp, and most brought a spare, in case somebody had forgotten."],
	[Vector3(5.0, 1.9, 3.6), Vector3(3.6, 1.8, 3.0), Vector3(-1.2, 1.4, -0.6), Vector3(-1.2, 1.4, -0.6), 8.5, 40.0, "“What do we say to them?” said Maelis. “We've had three hundred years to think about it, and I can't think of anything.”"],
]
const SAY := ["“She got here.”", "“We're all right. Are you?”", "“Supper's at six.”"]
const SAID := [
	"So that's what you sent. It was what she'd wanted to say. It was only rather late, and it's never as late as you think.",
	"So that was the question you sent. Nobody had ever asked it of the people up there before.",
	"So that's what you sent. Maelis said that it was exactly right, and that they'd have to see about more bowls.",
]
const SENT := [
	[Vector3(-70, 30, 96), Vector3(-90, 44, 120), Vector3(0, 6, 0), Vector3(0, 30, -20), 9.0, 56.0, ""],
	[Vector3(40, 46, 40), Vector3(39, 47, 34), Vector3(-58, 122, -260), Vector3(-58, 126, -260), 10.0, 40.0, "The cloud stopped moving. For a long time nothing happened."],
	[Vector3(39, 47, 34), Vector3(38, 48, 28), Vector3(-58, 126, -260), Vector3(-58, 128, -260), 11.0, 24.0, "Then, high up in the cloud, somebody lit a lamp. Then somebody else did. Then all of them did."],
	[Vector3(2.2, 1.7, 3.0), Vector3(1.6, 1.6, 2.5), Vector3(-0.6, 1.45, -0.4), Vector3(-0.6, 1.45, -0.4), 9.5, 38.0, "The cloud didn't come any nearer. Not yet. But one white feather came floating down from it, and Fenna caught it."],
]
const HOMEWARD := "They've made you something out of the tree, and there's a feather in it. And that cloud isn't going against the wind any more. It's only stopping by"

## Afterwards: what they come out with, by the day.
const AFTER := {
	"maelis": ["It was here again last night. It stayed till the lamps went out. I waved. I've never felt so foolish, or so well.", "I've had the coat down, and brushed it. It smells of cold air and soup.", "We lay two more places, now. One for up there, and one for you. You needn't come. It's only so that you know.", "I've been thinking about 'the ones who left'. I've told Fenna to find another word for the song. She's got 'the ones upstairs'."],
	"tavren": ["I had her down as thrown away. I've said sorry to her. Out loud. On the third plank.", "“If I bring her in slantwise.” Slantwise! With no lift, and a river wind! I'd have liked to shake that woman by the hand.", "I'm building something. It isn't a boat. It's got too much sail on it to be a boat. Don't tell Maelis.", "I've cleaned the name off, as far as it goes. I still can't tell you how it ends. I'd sooner that somebody came and told me."],
	"fenna": ["I'm doing messages for the SKY now! There's only been one, and it was a feather! I've got it safe!", "“Up went the first ones, up in the blue, and one came down, and she brought us shoes!” It's better! You can jump on 'shoes'!", "Your dragon let me sit on her foot. She said that I could. Well, she didn't say that I couldn't.", "I've told everybody that she bites. She doesn't mind. I asked."],
}
const COAT_AGAIN := "Halla's sister's coat. It's been brushed"
const BOXES_AGAIN := "Thirty-nine boxes. The fortieth was Halla's, and Maelis keeps it by her bed. They're opening the rest one a night, all together, and reading out the lid"
