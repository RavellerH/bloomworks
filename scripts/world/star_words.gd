class_name StarWords
extends RefCounted
## Everything that is said and written where the stars came down. Shots of scenes as in FarPlace.play.

const ASK := [
	"You ask her nicely. You say that there's a place where all the islands are going, and that you've been told she knows the way.",
	"She doesn't open her eyes. But all the snow goes off her at once.",
]
const OFF := [
	[Vector3(-66, -26, -40), Vector3(-50, -30, -22), Vector3(0, -40, 80), Vector3(0, -36, 80), 7.0, 46.0, "It was a long time since anybody had asked the dragon a question and waited for her answer."],
	[Vector3(27, 3, -30), Vector3(20, 3, -25), Vector3(0, 0, 0), Vector3(0, 1, 0), 11.0, 40.0, "She couldn't get up, with an island on her back. So she closed her eyes and dreamed, and her dream could fly. It was only a small dragon, about as big as a house, but you could ride it."],
]
## These two go along with her: [from, to (both from where she is), seconds, lens, words].
const FIRST := [
	[Vector3(-22, 8, -30), Vector3(-26, 5, -6), 7.0, 50.0, "You flew up through the clouds, until you were above the whole sky. Up there it was morning."],
	[Vector3(10, 5, 20), Vector3(3, 9, 26), 8.0, 58.0, "She hadn't flown up here for more than three hundred years. She laughed, and you could feel it shake under you."],
]

## The three things she remembers. Told from inside her.
const MEMORIES := {
	"song": {"title": "Before she was anybody", "open": [
			[Vector3(0, 6, 30), Vector3(0, 3, 22), Vector3(0, -4, -40), Vector3(0, -24, -60), 8.0, 50.0, "Before she was a dragon, she was a star. She had her own place in the sky, and she kept it."],
			[Vector3(4, 2, 18), Vector3(2, 1, 14), Vector3(0, -30, -60), Vector3(0, -60, -60), 11.0, 46.0, "The star next to her was her sister, who was always curious. One day her sister went down to look at the world, and didn't come back. Then one evening she heard a sound from below."],
		],
		"lines": ["“Come down, come down, the night is deep...”", "“...and nobody's by, and nobody's near.”", "Somebody was singing. Somebody very small, and rather flat, to somebody very large.", ],
		"shut": [
			[Vector3(0, 2, 16), Vector3(0, -6, 6), Vector3(0, -40, -50), Vector3(0, -90, -60), 8.0, 48.0, "Somebody down there was singing to a star. People had always looked at the stars. Nobody had ever sung to one before."],
		]},
	"down": {"title": "Down", "open": [
			[Vector3(-14, 7, 20), Vector3(-9, 3, 15), Vector3(0, 0, 0), Vector3(0, 0, 0), 8.5, 46.0, "So she came down too. In the sky she was bigger than a mountain. She made herself small on the way, so that she wouldn't frighten anybody."],
		],
		"shut": [
			[Vector3(-17, 5.5, 13), Vector3(-13, 4.0, 10), Vector3(1, 2.0, -3), Vector3(1, 2.0, -3), 8.5, 48.0, "There was a girl beside a small fire. And curled round them both, fast asleep, was her sister."],
			[Vector3(-1.2, 1.6, 7.2), Vector3(-0.8, 1.4, 5.8), Vector3(0.4, 0.9, 2.2), Vector3(0.4, 0.9, 2.2), 8.0, 36.0, "“Shh,” said the girl. “She's only just gone to sleep. ...Oh. There are TWO of you.”"],
			[Vector3(8, 2.2, 11), Vector3(6, 2.0, 9), Vector3(0, 1.6, 1), Vector3(0, 1.6, 1), 9.0, 42.0, "The girl moved over, to make room on the blanket. “Come on, then,” she said. “I'll start the song again.”"],
		]},
	"under": {"title": "What she offered", "open": [
			[Vector3(-34, 16, 52), Vector3(-26, 12, 44), Vector3(0, 0, 0), Vector3(0, -2, 0), 8.5, 50.0, "The dragons stayed, and more people came. In time there was a whole village. Then one winter the sea began to rise, and it didn't stop."],
			[Vector3(1.4, 2.5, 9.0), Vector3(0.8, 2.2, 7.4), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 7.5, 44.0, "Nobody asked her for help. They were all too busy saying goodbye to one another."],
		],
		"lines": ["It was a good deal heavier than she'd thought. So she stopped being small.", "It had an orchard on it. She could feel the roots. She got bigger still.", "Somebody up there had started to sing. A bit flat. It ran in the family."],
		"shut": [
			[Vector3(-22, 9, 34), Vector3(-34, 15, 50), Vector3(0, 0, 0), Vector3(0, -4, 0), 9.0, 50.0, "So she grew back to her real size, and lifted the island onto her back. It fitted rather well. She thought: I could stay like this. I wouldn't mind."],
			[Vector3(-430, 210, 420), Vector3(-330, 170, 520), Vector3(-40, -10, 60), Vector3(40, -10, 90), 11.0, 52.0, "There were other islands too, big ones, with whole towns on them, and they were all going under. So she lifted every one that she could reach."],
			[Vector3(17, 5.0, 33), Vector3(13, 4.0, 31), Vector3(3, 1.4, 20), Vector3(1, 1.4, 21), 10.5, 44.0, "The people had stood together all night, soaked and frightened. When the shaking stopped, they took their lamps to the edge and looked down. And they saw who was holding them up."],
		]},
}

## From the island, afterwards: what they promised her, what she does when she's bidden good evening, and what became of it.
const PROMISE := [
	[Vector3(4.6, 2.3, 28.5), Vector3(3.4, 2.1, 27.0), Vector3(0, 1.3, 21), Vector3(0, 1.3, 21), 10.5, 40.0, "“Not by yourself,” said the girl at the front. “Not ever. I promise. One of us will come down here every night, and say good evening to you. So that you know somebody's here.”"],
	[Vector3(-9, 2.6, 29), Vector3(-6, 2.4, 28), Vector3(0, 1.2, 20), Vector3(0, 1.0, 20), 7.5, 42.0, "Then everybody said it, one after another, even the smallest child. “Good evening. Good evening. Good evening, dear.”"],
]
const PROMISED := [
	[Vector3(-10, 13, -30), Vector3(-15, 17, -38), Vector3(3, -1, 50), Vector3(3, -2, 50), 8.5, 48.0, "So she breathed out, and her warm breath rose through the whole island. Nobody needed a fire that night. It was a gift from her."],
	[Vector3(-90, 40, -110), Vector3(-190, 95, -210), Vector3(0, -5, 20), Vector3(60, -20, 120), 12.0, 50.0, "They came every night, for years. Then the people who lived furthest away began to forget. Then somebody built a tap to take her warmth, and she grew smaller. In the end nobody remembered the promise."],
]

const EMPTY := [
	[Vector3(-18, 16, 40), Vector3(-10, 11, 30), Vector3(0, 1, 0), Vector3(0, 0, 0), 9.0, 50.0, "This was where the stars had come down, one after another. It used to be so bright that you couldn't look at it."],
	[Vector3(11, 8.5, 15), Vector3(5, 6.5, 14), Vector3(0, 0, -1), Vector3(-1, 0, -2), 9.0, 46.0, "There were seven hollows in the moss, where the other dragons used to sleep. They were empty, and grass had grown in them."],
	[Vector3(-13, 3.0, 24), Vector3(-10.5, 2.4, 26), Vector3(0, 1.6, 33), Vector3(0, 0.9, 32), 10.0, 40.0, "She didn't look surprised. She laid her head down beside them, very gently."],
]
const ASIDE := ["You knew, didn't you?", "(Sit down beside her)"]
const KNEW := ["She knew. She's known for three hundred years. She only wanted to see it once more. And it's a thing that you'd sooner not do by yourself.", "You sit. She breathes out. Your hair goes everywhere. Neither of you says a thing, for quite some time."]

const SHOES := ["Eleven Pairs, in a Row", "They're good shoes.\n\nThey've been set down side by side on a flat stone, as you'd leave them at the door of somebody's house, so as not to bring the mud in.\n\nThey're rather worn, on the way up. They've been cleaned since.\n\nAt the end of the row, there's a saucer."]
const LETTER := ["Under the Saucer, Folded Small", "Dear Ottoline,\n\nWe got here. It took twelve days, and Winifred's cat was sick on the map.\n\nThere isn't anybody to say it to. They've all gone back up, except for the first one, and she's bones.\n\nSo we took our shoes off, and we said it to the bones. We said it properly, all of us, one at a time. It took the whole of an afternoon.\n\nThen Pru said that it did look bare. So we've put in a few bulbs.\n\nWe know that we said we'd be back for the ball. But somebody ought to be here, in case any of them look down. So we sing it to them, every night, all the verses that we've got. Bea takes the low part. She's sixty.\n\nNone of them has come. We don't mind. We think that it wants more than eleven.\n\nKeep us a place.\n\nM., C., the other C., and everybody. And the cat."]

## Eleven of them, round the first one, of an evening.
const SINGERS := [["Celandine", "ual/Idle_Talking"], ["Juniper", "ual/Sitting_Idle"], ["Odile", "ual/Idle"], ["Wren", "ual/Idle_Talking"], ["Moira", "ual/Sitting_Idle"], ["Elowen", "ual/Idle"], ["Thessaly", "ual/Idle_Talking"], ["Lumi", "ual/Sitting_Idle"], ["Pim", "ual/Idle_Talking"], ["Isolde", "ual/Idle"], ["Posy", "ual/Sitting_Idle"]]
const SINGING := [
	[Vector3(-9, 2.2, 10), Vector3(-6, 1.9, 9), Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), 8.5, 46.0, "You asked to see what had happened here. And the place showed you."],
	[Vector3(3.4, 1.5, 7.4), Vector3(0.6, 1.45, 7.8), Vector3(0, 1.25, 0), Vector3(-1, 1.25, 0), 9.5, 40.0, "It was the eleven women from Evermere. Marigold sang out of tune. Clemency had a cold. They'd all grown old here, and they'd never stopped singing."],
	[Vector3(0, 3.0, 13), Vector3(0, 9.0, 22), Vector3(0, 1.5, 0), Vector3(0, 7.0, -14), 9.5, 52.0, "“We'll sing the smallest star to sleep. Lie down, lie down.” But the sky never answered them."],
]
const GIFT := [
	[Vector3(-7.5, 2.2, -4.6), Vector3(-6.0, 1.9, -4.2), Vector3(0, 1.4, 0), Vector3(0, 1.4, 0), 8.0, 44.0, "Something breathed on the back of your neck. It was warm, and it smelled of snow."],
	[Vector3(0.6, 1.7, 4.0), Vector3(0.4, 1.8, 4.6), Vector3(0, 1.6, 0), Vector3(0, 1.8, 0), 8.5, 42.0, "It was the gift that the first girl was given, for sharing her blanket. You didn't have to be clever to earn it. You only had to be kind."],
]
const LIT := [
	[Vector3(3.6, 1.5, 4.8), Vector3(2.9, 1.4, 3.9), Vector3(0, 2.0, 0), Vector3(0, 2.2, 0), 7.5, 46.0, "It was only a lamp. The eleven women had kept it lit at the top, so that any star that wanted to come down could find the way."],
	[Vector3(10, -34, 74), Vector3(18, -26, 96), Vector3(0, -48, 0), Vector3(0, -40, 0), 10.0, 56.0, "And below it, everything that they'd planted began to glow."],
	[Vector3(-60, 6, 190), Vector3(-90, 26, 260), Vector3(0, -6, 0), Vector3(0, 0, 0), 9.0, 46.0, "You could see it from very far away. It said: somebody's home."],
]
const CAUGHT := [
	[Vector3(-20, 4, -16), Vector3(-24, 0, -4), 5.5, 50.0, "You stepped off the edge, and there she was, right under you, to catch you."],
	[Vector3(16, 6, -26), Vector3(20, 4, -8), 7.0, 50.0, "She flew up as fast as if she were young again."],
	[Vector3(-13, 1, -24), Vector3(-16, 3, -20), 9.0, 44.0, "And at the very top she did something that no dragon had done for three hundred years. She sang the next line of the lullaby."],
	[Vector3(9, 2, 22), Vector3(5, 5, 30), 9.5, 48.0, "Nobody answered. But one small star stopped twinkling, as if it had heard its name."],
]
const HOMEWARD := "She'll come when you call, now. It's on your wheel. And there's a coat over the saddle: they made it for whoever came next"
const AGAIN := ["The seven hollows. Somebody has been lying in one of them. It's still warm", "Bulbs. They're coming up through her ribs, and she looks very well on it"]
const TO_OTTOLINE := [
	"You've been. You've got that look. It's the look of somebody who's been a long way up. ...Is that for me?",
	"“It took twelve days, and Winifred's cat was sick on the map.” Oh, that cat.",
	"...",
	"They got talking. I SAID that they'd got talking. Didn't I say so? Three hundred years, I've told that door that they'd only got talking.",
	"“Keep us a place.” Well. I have. I kept all of them. And I'll tell you what I'm going to do, dear. I'm going to lay the table tonight for the whole lot of them, and light every lamp in the house. And then I believe that I shall sing.",
]
