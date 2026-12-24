class_name MereWords
extends RefCounted
## Everything that is said and written on the Mirrormere. A shot of a scene is
## [camera from, to, looking at, and at the end, seconds, lens, words], placed from the middle of
## the scene; with one more thing at its end it is seen from under the water, where she is the right way up.

const LETTERS := [
	{"page": ["To whoever I turn into", "I expect that you're very grand by now, and say 'henceforth'.\n\nI've been put away somewhere safe. It's quite all right. It's quiet, and there's nobody here to laugh.\n\nOnly, are you tired? You looked tired, the last time you went by the glass. You used to look in."],
		"yes": {"lavender": "Rest now. The paper sighs, and all its creases go", "forget_me_not": "I remember. The ink runs a little, the way ink does when somebody is glad", "snowdrop": "It will get better. The paper folds one corner down, to keep the place"}},
	{"page": ["Papa", "I shan't go on Thursday. I've told Miss Bell that I've hurt my foot.\n\nYou needn't mind any more about what people would say. They won't have anything to say it about.\n\nIt was only dancing.\n\n(I was good at it, Papa. I don't think that anybody told you.)"],
		"yes": {"sunflower": "I'm so proud of you. The paper stands up very straight", "rose": "You're dear to me. It takes the paper a while to believe it", "sea_thrift": "I'm not going anywhere. The paper stops shaking, which you hadn't noticed it doing"}},
	{"page": ["(There's no name on this one)", "Did I do something wrong?"],
		"yes": {"rose": "No. You were dear to somebody the whole time", "sunflower": "No. You did something beautiful, and nobody said so", "sea_thrift": "No. And I'm staying", "lavender": "No. You can put it down now"}},
]

const RIGHT := [["1", "“It's perfect. Everybody will say so.”"], ["2", "“It's what people are wearing.”"], ["3", "“Do YOU like it?”"]]
const PUT_AWAY := [["1", "“There was something.”"], ["2", "“I've still got it.”"], ["3", "(You don't say anything.)"]]
const TRIED := ["She sees. She doesn't look up", "It's kind of you. She can't, just now", "Not everything wants an answer. The seat above hers is empty"]
const STILL := [[2.5, "The water is very still."], [8.0, "You don't say anything. Neither does she."], [14.5, "It's a different kind of quiet, with two in it."],
	[21.0, "“You needn't stay,” she said. And then, after a bit, “You're staying.”"], [28.5, "“It isn't that I mind being here,” she said. “It's that she stopped looking in.”"], [36.0, "“What about you?” she asked. “What did you put away?”"]]

const DRESS := [
	[Vector3(-2.6, 1.3, 4.0), Vector3(-1.8, 1.2, 3.2), Vector3(0, 0.85, 0), Vector3(0, 0.95, 0), 6.5, 42.0, "She looked down at it for a long time.", true],
	[Vector3(1.0, 1.36, 2.1), Vector3(0.75, 1.36, 1.75), Vector3(0, 1.22, 0), Vector3(0, 1.26, 0), 7.0, 32.0, "“Nobody ever asked me,” she said. “Not once. I'd have said this one.”", true],
	[Vector3(-5.6, 1.2, 5.2), Vector3(-6.4, 3.4, 6.2), Vector3(0, 0.2, 0), Vector3(0, 3.4, -1), 7.0, 64.0, "And she turned round, once, to hear what it sounded like."],
	[Vector3(-0.8, 1.34, 1.9), Vector3(-0.6, 1.34, 1.55), Vector3(0, 1.24, 0), Vector3(0, 1.28, 0), 8.0, 32.0, "“She'd be so ashamed,” said the girl. “If I came out. She'd be ashamed of me all over again.”", true],
	[Vector3(0, 2.4, 7.5), Vector3(0, 3.0, 9.0), Vector3(0, 1.4, -4.0), Vector3(0, 2.6, -6.0), 5.5, 60.0, "And the lights in the great dress went out, one after another."],
]
const HEARD := [
	[Vector3(2.6, 1.6, 3.9), Vector3(2.1, 1.5, 3.4), Vector3(0, 0.95, 0), Vector3(0, 1.0, 0), 7.0, 42.0, "She nodded, as if all the answers there were came to the same one.", true],
	[Vector3(-1.5, 1.3, 2.5), Vector3(-1.2, 1.28, 2.2), Vector3(0, 1.10, 0), Vector3(0, 1.12, 0), 7.5, 35.0, "“There's somebody who has her tea at four,” she said, “and puts the spoon down very straight. She'll say that she's busy.”", true],
	[Vector3(0.7, 1.25, 1.95), Vector3(0.5, 1.25, 1.65), Vector3(0, 1.14, 0), Vector3(0, 1.16, 0), 8.5, 31.0, "“Would you give her this? You needn't say who it's from. Only say that I'm still here, and it's all right.”", true],
	[Vector3(6, 3.0, 12), Vector3(9, 7.0, 20), Vector3(0, 0.5, 0), Vector3(0, 0.5, 0), 6.5, 50.0, "And there it was, lying on the water between them: a ribbon, and not wet at all."],
]
const TOLD := [
	"Good afternoon. If it's about the drains, henceforth all questions about the drains are to be… What is that you have there?",
	"It's a hair ribbon. One sees them about. I can't think why you'd… It's an old one. They don't make that pink now.",
	"I had one like it. I danced, you know. No, you don't know. Nobody does. I was rather good.",
	"My father was mayor. He'd watched people laugh at his own father once, in the square, and he never got over it. He said, 'A mayor doesn't dance, Isolde.' He wasn't unkind. He was frightened, and he thought that was the same thing as being right.",
	"So I folded the dress up. It took me a whole afternoon. I was very neat about it. I thought it was only a dress that I was folding.",
	"…She'll be nineteen. She'll have been nineteen all this time, and nobody has taken her so much as a cup of tea.",
	"Where's my stick? No. Never mind the stick. Take me to her, please, and quickly, before I think of something sensible.",
]
const MEET := [
	[Vector3(9, 3.4, 17), Vector3(6, 2.6, 13), Vector3(0, 1.2, 2), Vector3(0, 1.2, 2), 7.5, 46.0, "Isolde Quillfeather walked out over the sky, and didn't look down. She was looking at something else."],
	[Vector3(-1.6, 1.5, -4.4), Vector3(-1.2, 1.45, -3.9), Vector3(0, 1.25, -1.2), Vector3(0.1, 1.35, 2.0), 6.5, 38.0, "“You've got old,” said the girl, without turning round."],
	[Vector3(1.7, 1.55, 0.7), Vector3(1.4, 1.5, 0.9), Vector3(0.2, 1.42, 2.6), Vector3(0.2, 1.42, 2.6), 6.5, 32.0, "“I have,” said Isolde. “I say 'henceforth'. I'm told that I say it a great deal.”"],
	[Vector3(1.6, 1.45, 1.1), Vector3(1.2, 1.42, 0.8), Vector3(0, 1.32, -1.3), Vector3(0, 1.32, -1.3), 6.0, 32.0, "The girl turned round. “Were you ashamed of me?”"],
	[Vector3(-1.4, 1.5, 0.6), Vector3(-1.1, 1.48, 0.9), Vector3(0.2, 1.42, 2.6), Vector3(0.2, 1.42, 2.6), 9.5, 28.0, "“Never. Not for one day. I was afraid for you. From where you were it must have looked exactly the same, and I'm sorry.”"],
	[Vector3(-3.0, 1.5, 0.8), Vector3(-3.3, 1.6, 0.9), Vector3(0.1, 1.2, 0.7), Vector3(0.1, 1.2, 0.7), 8.0, 48.0, "“People will laugh,” said the girl. “They may,” said Isolde. “I've been laughed at by experts. One goes on having tea.”"],
	[Vector3(-5.6, 1.9, 3.6), Vector3(-5.9, 2.0, 3.9), Vector3(0.1, 1.0, 0.6), Vector3(0.1, 1.0, 0.6), 6.0, 46.0, "And then neither of them knew what to do with her hands."],
]
const DANCE := [
	[Vector3(-3.6, 1.6, 2.4), Vector3(-2.6, 1.5, 2.2), Vector3(0, 1.1, 0), Vector3(0, 1.1, 0), 7.5, 44.0, "You took the one hand, and the other hand, and put them together. That was all it wanted."],
	[Vector3(3.0, 1.2, 3.4), Vector3(3.6, 1.0, -2.6), Vector3(0, 1.1, 0), Vector3(0, 1.1, 0), 8.0, 40.0, "“I've forgotten the steps,” said Isolde. “I haven't,” said the girl."],
	[Vector3(4, 2.0, 9), Vector3(-9, 5.0, 15), Vector3(0, 1.4, 0), Vector3(0, 3.0, 0), 10.0, 48.0, "And out of the water came the stars, one at a time, to see who was dancing."],
	[Vector3(-20, 9.0, 34), Vector3(-34, 26.0, 62), Vector3(0, 2.0, -8), Vector3(0, 8.0, -40), 11.0, 52.0, "Everything that anybody had ever put away was there, and all of it was lit."],
	[Vector3(-2.4, 1.3, 2.0), Vector3(-2.0, 1.3, 1.7), Vector3(0, 1.3, 0), Vector3(0, 1.3, 0), 7.0, 36.0, "“Henceforth,” said Isolde, and had to stop, and began again. “From now on.”"],
]
const MORNING := [
	[Vector3(2.6, 1.9, 7.0), Vector3(1.6, 1.7, 5.4), Vector3(0, 1.2, 0), Vector3(0, 1.25, 0), 7.5, 40.0, "In the morning, the Mayor of Moonwell came across the square with a ribbon in her hair, and it was pink."],
	[Vector3(0.9, 1.6, 2.5), Vector3(0.6, 1.58, 2.1), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 6.5, 32.0, "Nobody said anything, for about as long as it takes to put down a cup."],
	[Vector3(-0.7, 1.5, 1.0), Vector3(-0.95, 1.45, 1.25), Vector3(-2.3, 1.22, 2.6), Vector3(-2.3, 1.22, 2.6), 6.0, 38.0, "Then Pim began to clap, and found that she couldn't stop."],
	[Vector3(-0.8, 1.55, 2.2), Vector3(-0.6, 1.55, 1.9), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 8.5, 30.0, "“Good morning,” said Isolde. “Henceforth there will be dancing on Thursdays. I shall need somebody to remind me of the steps.”"],
	[Vector3(3, 2.4, 8), Vector3(6, 5.4, 14), Vector3(0, 1.6, 0), Vector3(0, 1.8, 0), 7.0, 46.0, "And if anybody laughed, it was only because they were glad."],
]
