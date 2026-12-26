class_name StarWords
extends RefCounted
## Everything that is said and written where the stars came down. Shots of scenes as in FarPlace.play.

const ASK := [
	"You ask her nicely. You say that there's a place where all the islands are going, and that you've been told she knows the way.",
	"She doesn't open her eyes. But all the snow goes off her at once.",
]
const OFF := [
	[Vector3(-19, 3, -27), Vector3(-15, 1, -24), Vector3(0, -3, -6), Vector3(0, -3, -8), 7.0, 46.0, "It had been a good while since anybody had asked her a thing, and then waited to hear."],
	[Vector3(15, 1, -20), Vector3(11, 1.5, -17), Vector3(0, 1.0, -7), Vector3(0, 1.4, -7), 6.5, 40.0, "She didn't get up. She couldn't, with an island on her. She shut her eyes and dreamed, and the dream had wings. It was only a small one of her, about as big as a house. It was all that she could spare."],
]
## These two go along with her: [from, to (both from where she is), seconds, lens, words].
const FIRST := [
	[Vector3(-22, 8, -30), Vector3(-26, 5, -6), 7.0, 50.0, "There's a top to the sky. It isn't very well known. You go through it, and it's morning."],
	[Vector3(10, 5, 20), Vector3(3, 9, 26), 8.0, 58.0, "She was old, and she was asleep, and she hadn't been up here for longer than there'd been a town. She laughed. You could feel it in your knees."],
]

## The three things she remembers. Told from inside her.
const MEMORIES := {
	"song": {"title": "Before she was anybody", "open": [
			[Vector3(0, 6, 30), Vector3(0, 3, 22), Vector3(0, -4, -40), Vector3(0, -24, -60), 8.0, 50.0, "Before she was a dragon she was one of those. She had a place, and she kept it. It's quiet work."],
			[Vector3(4, 2, 18), Vector3(2, 1, 14), Vector3(0, -30, -60), Vector3(0, -60, -60), 8.5, 46.0, "Then the one next to her, who had never been able to leave a thing alone, went down to have a look. And she didn't come back up. And one evening there was a noise."],
		],
		"lines": ["“Come down, come down, the night is deep...”", "“...and nobody's by, and nobody's near.”", "Somebody was singing. Somebody very small, and rather flat, to somebody very large.", ],
		"shut": [
			[Vector3(0, 2, 16), Vector3(0, -6, 6), Vector3(0, -40, -50), Vector3(0, -90, -60), 8.0, 48.0, "Nobody had ever sung to one of them before. They'd been looked at a good deal. It isn't the same."],
		]},
	"down": {"title": "Down", "open": [
			[Vector3(-14, 7, 20), Vector3(-9, 3, 15), Vector3(0, 0, 0), Vector3(0, 0, 0), 8.0, 46.0, "So she let go. She was bigger than any mountain, up there. She made herself small on the way down, so as not to frighten anybody. They can, if they like."],
		],
		"shut": [
			[Vector3(-17, 5.5, 13), Vector3(-13, 4.0, 10), Vector3(1, 2.0, -3), Vector3(1, 2.0, -3), 8.5, 48.0, "There was a fire about as big as a hat. There was a girl beside it. And round the pair of them, with her nose on her tail, was her sister, fast asleep."],
			[Vector3(-1.2, 1.6, 7.2), Vector3(-0.8, 1.4, 5.8), Vector3(0.4, 0.9, 2.2), Vector3(0.4, 0.9, 2.2), 8.0, 36.0, "“Shh,” said the girl. “She's only just gone off. ...Oh. There's TWO of you.”"],
			[Vector3(8, 2.2, 11), Vector3(6, 2.0, 9), Vector3(0, 1.6, 1), Vector3(0, 1.6, 1), 9.0, 42.0, "And she budged up. There was about a foot of blanket. “Go on, then,” she said. “I'll start again from the beginning.”"],
		]},
	"under": {"title": "What she offered", "open": [
			[Vector3(-34, 16, 52), Vector3(-26, 12, 44), Vector3(0, 0, 0), Vector3(0, -2, 0), 8.5, 50.0, "They stayed. Others came. There was an island, in the end, with people on it, and lamps. And one winter the sea came up, and it didn't stop."],
			[Vector3(1.4, 2.5, 9.0), Vector3(0.8, 2.2, 7.4), Vector3(0, 1.5, 0), Vector3(0, 1.5, 0), 7.5, 44.0, "Nobody asked her. She'd like that to be known. They were all of them far too busy saying goodbye to one another."],
		],
		"lines": ["It was a good deal heavier than she'd thought. So she stopped being small.", "It had an orchard on it. She could feel the roots. She got bigger still.", "Somebody up there had started to sing. A bit flat. It ran in the family."],
		"shut": [
			[Vector3(-22, 9, 34), Vector3(-34, 15, 50), Vector3(0, 0, 0), Vector3(0, -4, 0), 9.0, 50.0, "By then she was as big as she really was, and you couldn't have seen the end of her. It fitted, rather well. And she thought: I could stay like this. I shouldn't mind it."],
			[Vector3(-430, 210, 420), Vector3(-330, 170, 520), Vector3(-40, -10, 60), Vector3(40, -10, 90), 11.0, 52.0, "And it wasn't only the one. There were islands all the way out, great big ones, with towns on them, and the sea was coming up over every one of them. So she lifted every one that she could reach."],
			[Vector3(17, 5.0, 33), Vector3(13, 4.0, 31), Vector3(3, 1.4, 20), Vector3(1, 1.4, 21), 8.0, 44.0, "They'd stood in a ring all night, soaked through, with a thread round the lot of them. When it had stopped shaking, they came to the edge with their lamps, and looked over. And they saw who it was."],
		]},
}

## From the island, afterwards: what they promised her, what she does when she's bidden good evening, and what became of it.
const PROMISE := [
	[Vector3(4.6, 2.3, 28.5), Vector3(3.4, 2.1, 27.0), Vector3(0, 1.3, 21), Vector3(0, 1.3, 21), 9.0, 40.0, "“Not by yourself,” said the girl at the front. “Not ever. I promise. One of us will come down here every night, and say good evening to you. So that you know there's somebody in.”"],
	[Vector3(-9, 2.6, 29), Vector3(-6, 2.4, 28), Vector3(0, 1.2, 20), Vector3(0, 1.0, 20), 7.5, 42.0, "And then they all said it, one after another, down to the smallest. “Good evening. Good evening. Good evening, dear.”"],
]
const PROMISED := [
	[Vector3(-10, 13, -30), Vector3(-15, 17, -38), Vector3(3, -1, 50), Vector3(3, -2, 50), 8.5, 48.0, "So she breathed out, and it was warm, and it went up through the whole island. They didn't have to light a fire that night. That was from her. She wanted them to have it."],
	[Vector3(-90, 40, -110), Vector3(-190, 95, -210), Vector3(0, -5, 20), Vector3(60, -20, 120), 12.0, 50.0, "They came every night, for years and years. The ones who lived furthest from her head forgot first. Then somebody made a tap for the warm, and she got smaller. And in the end nobody knew that there'd been a promise."],
]

const EMPTY := [
	[Vector3(-18, 16, 40), Vector3(-10, 11, 30), Vector3(0, 1, 0), Vector3(0, 0, 0), 9.0, 50.0, "And that was where they'd landed, all of them, one after another. It used to be so bright that you couldn't look at it."],
	[Vector3(11, 8.5, 15), Vector3(5, 6.5, 14), Vector3(0, 0, -1), Vector3(-1, 0, -2), 9.0, 46.0, "There were seven hollows in the moss, each about as long as a street. There was grass in them."],
	[Vector3(-13, 3.0, 24), Vector3(-10.5, 2.4, 26), Vector3(0, 1.6, 33), Vector3(0, 0.9, 32), 10.0, 40.0, "She didn't look surprised. She put her head down on the edge of it, very carefully, as you would on somebody's shoulder."],
]
const ASIDE := ["You knew, didn't you?", "(Sit down beside her)"]
const KNEW := ["She knew. She's known for three hundred years. She only wanted to see it once more. And it's a thing that you'd sooner not do by yourself.", "You sit. She breathes out. Your hair goes everywhere. Neither of you says a thing, for quite some time."]

const SHOES := ["Eleven pairs, in a row", "They're good shoes. They've been set down side by side on a flat stone, as you'd leave them at the door of somebody's house, so as not to bring the mud in.\n\nThey're rather worn, on the way up. They've been cleaned since.\n\nAt the end of the row, there's a saucer."]
const LETTER := ["Under the saucer, folded small", "Dear Ottoline,\n\nWe got here. It took twelve days, and Winifred's cat was sick on the map.\n\nThere isn't anybody to say it to. They've all gone back up, except for the first one, and she's bones. So we took our shoes off, and we said it to the bones. We said it properly, all of us, one at a time. It took the whole of an afternoon.\n\nThen Pru said that it did look bare. So we've put in a few bulbs.\n\nWe know that we said we'd be back for the ball. But somebody ought to be here, in case any of them look down. So we sing it to them, every night, all the verses that we've got. Bea takes the low part. She's sixty.\n\nNone of them has come. We don't mind. We think that it wants more than eleven.\n\nKeep us a place.\n\nM., C., the other C., and everybody. And the cat."]

## Eleven of them, round the first one, of an evening.
const SINGERS := [["Celandine", "ual/Idle_Talking"], ["Juniper", "ual/Sitting_Idle"], ["Odile", "ual/Idle"], ["Wren", "ual/Idle_Talking"], ["Moira", "ual/Sitting_Idle"], ["Elowen", "ual/Idle"], ["Thessaly", "ual/Idle_Talking"], ["Lumi", "ual/Sitting_Idle"], ["Pim", "ual/Idle_Talking"], ["Isolde", "ual/Idle"], ["Posy", "ual/Sitting_Idle"]]
const SINGING := [
	[Vector3(-9, 2.2, 10), Vector3(-6, 1.9, 9), Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), 8.5, 46.0, "You asked the air. It had been waiting for somebody to."],
	[Vector3(3.4, 1.5, 7.4), Vector3(0.6, 1.45, 7.8), Vector3(0, 1.25, 0), Vector3(-1, 1.25, 0), 9.5, 40.0, "Marigold sang flat. The other Clemency had a cold. They'd every one of them grown old, and not one of them had thought to stop."],
	[Vector3(0, 3.0, 13), Vector3(0, 9.0, 22), Vector3(0, 1.5, 0), Vector3(0, 7.0, -14), 9.5, 52.0, "“We'll sing the smallest star to sleep. Lie down, lie down.” And over their heads the whole sky went on not answering, the way it does."],
]
const GIFT := [
	[Vector3(-7.5, 2.2, -4.6), Vector3(-6.0, 1.9, -4.2), Vector3(0, 1.4, 0), Vector3(0, 1.4, 0), 8.0, 44.0, "Something breathed on the back of your neck. It was warm, and it smelled of snow."],
	[Vector3(0.6, 1.7, 4.0), Vector3(0.4, 1.8, 4.6), Vector3(0, 1.6, 0), Vector3(0, 1.8, 0), 8.0, 42.0, "It's what they taught the first girl, for the blanket. It wasn't ever a thing that you had to be clever for. You only had to be kind to somebody who was too big to ask."],
]
const LIT := [
	[Vector3(2.6, 1.8, 3.2), Vector3(2.1, 1.7, 2.6), Vector3(0, 1.3, 0), Vector3(0, 1.4, 0), 6.5, 42.0, "It was a lamp. That was all it was. They'd kept one lit, up at the top, so that anybody who was thinking about it could see where to put their feet."],
	[Vector3(10, -34, 74), Vector3(18, -26, 96), Vector3(0, -48, 0), Vector3(0, -40, 0), 10.0, 56.0, "And under it, all the way out to the edges, everything that eleven women had ever planted remembered what it was for."],
	[Vector3(-60, 6, 190), Vector3(-90, 26, 260), Vector3(0, -6, 0), Vector3(0, 0, 0), 9.0, 46.0, "From a long way up you'd have seen it. You'd have said, somebody's in."],
]
const CAUGHT := [
	[Vector3(-20, 4, -16), Vector3(-24, 0, -4), 5.5, 50.0, "You'd only just begun to wonder about it, when there she was, with her back under you. She's good at that."],
	[Vector3(16, 6, -26), Vector3(20, 4, -8), 7.0, 50.0, "She went up. She went up like something a good deal younger. The rain got out of the way."],
	[Vector3(-13, 1, -24), Vector3(-16, 3, -20), 9.0, 44.0, "And right up at the top she did what none of them had done for three hundred years. She opened her mouth, and sang the next line."],
	[Vector3(9, 2, 22), Vector3(5, 5, 30), 9.5, 48.0, "Nobody answered. But one of them, low down on the left, had been twinkling. And it stopped, as you do when you think that you've heard your name."],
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
