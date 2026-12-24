class_name EverWords
extends RefCounted
## Everything that is said and written at the night school. Shots of scenes as in FarPlace.play.

const FIRST := [
	[Vector3(3.5, 1.8, 7.0), Vector3(2.2, 1.7, 5.0), Vector3(0, 1.4, 0), Vector3(0, 1.6, -10), 7.0, 46.0, "You rang, and a long way off something rang back. And then there was a stair, and it was made of the light that's in the north."],
	[Vector3(-9, 1.6, -6), Vector3(-12, 7.0, -16), Vector3(0, 9.0, -70), Vector3(0, 12.0, -90), 10.0, 54.0, "It stood on the sea. It had no roof, because it had never wanted one."],
	[Vector3(4, 3.0, -52), Vector3(3, 2.4, -56), Vector3(0, 3.4, -70), Vector3(0, 3.0, -78), 7.5, 44.0, "All the lamps were lit. There wasn't anybody there."],
]
const HELLO := [
	"You're late. ...Forgive me. I've been practising that for three hundred years, and it was meant to be a joke.",
	"Ottoline Vane. I'm the headmistress here. Or I was, and the lamps have got into the habit of me. You needn't mind that I'm lit up. It's only like being very early in the morning.",
	"This is Evermere. There were two schools, once. Your Cloudmere had the day. We had the rest of it.",
	"We always lay one place more than we've got girls. It's the rule of the house. I'm so very glad that it's for you.",
	"You'd better have this first. It's what we give to everyone who's missed something. Stand where somebody stood, and ask the air to say it again. It nearly always will.",
]
const WAITING := [
	"The library's to your left, and the looms are to your right. The girls slept up the round stair. I've left everything as it was. I did dust.",
	"Go and ask the air, dear. It remembers them better than I do. I remember them as I liked them, and that's not the same.",
	"I don't come past the doors. I said that I'd keep them, you see. I said it to eleven girls and a cat.",
]
const READY := ["You've got the shawl, and you've got the dark. ...Oh, I know what evening it is. Go through to the floor. I'll see to the music. I always did."]
const AFTER := ["You've your own peg now. Third from the left. It was always the best one, it's by the pipe.", "Come at any hour. We're a night school. There isn't a wrong one.", "I heard the bell this evening. Yours, and then ours. I stood in the doorway like a girl."]

## What the air remembers: who, by body, and how they stand; what was said. at: which place (Evermere.SPOTS).
const ECHOES := {
	"hall": {"who": [["Celandine", Vector3(-0.7, 0, 0.2), 1.2, "ual/Idle_Talking"], ["Ottoline", Vector3(0.7, 0, -0.1), -1.3, "ual/Idle"]], "said": "The two who built it",
		"shots": [
			[Vector3(-2.4, 1.6, 3.4), Vector3(-1.9, 1.5, 2.8), Vector3(0, 1.3, 0), Vector3(0, 1.35, 0), 7.0, 38.0, "“You'll be cold,” said Augusta. “I'm always cold,” said Hermia. “I might as well be cold where there's something to look at.”"],
			[Vector3(2.4, 1.6, 2.6), Vector3(2.0, 1.55, 2.2), Vector3(-0.2, 1.35, 0), Vector3(-0.2, 1.35, 0), 7.5, 34.0, "“You take the day, Gussie. You're good at it. I'll have whoever can't sleep.”"],
			[Vector3(0.4, 2.2, 6.0), Vector3(0.2, 3.0, 8.0), Vector3(0, 1.5, 0), Vector3(0, 5.0, -4), 7.0, 46.0, "They were sisters. They had one bell between them, and they had it cast in two."]]},
	"library": {"who": [["Linnet", Vector3(-0.6, 0, 0.3), 0.5, "ual/Sitting_Idle"], ["Posy", Vector3(0.5, 0, 0.0), -0.6, "ual/Idle_Talking"], ["Elowen", Vector3(0.0, 0, -0.9), 0.1, "ual/Idle"]], "said": "What a spell is",
		"shots": [
			[Vector3(2.4, 1.5, 3.0), Vector3(1.9, 1.4, 2.5), Vector3(0, 1.0, 0), Vector3(0, 1.1, 0), 7.5, 38.0, "“Miss? Who made up the words? For the spells?” “Nobody made them up, Bea. Somebody was answered.”"],
			[Vector3(-1.9, 1.5, 2.3), Vector3(-1.6, 1.5, 1.9), Vector3(0.2, 1.3, -0.6), Vector3(0.2, 1.3, -0.6), 9.0, 34.0, "“There was a girl who sat up with something very large that couldn't get to sleep. She sang to it. And in the end it was so grateful that it told her what the words were for.”"],
			[Vector3(0.8, 1.8, 4.2), Vector3(1.0, 3.6, 6.0), Vector3(0, 1.4, 0), Vector3(0, 6.0, -3), 7.5, 48.0, "“So it's all one song, Miss?” “It's all one lullaby. We've only ever had it in bits.”"]]},
	"looms": {"who": [["Odile", Vector3(-0.8, 0, 0.0), 0.8, "ual/Fixing_Kneeling"], ["Thessaly", Vector3(0.6, 0, 0.2), -0.9, "ual/Idle_Talking"]], "said": "Something to be seen in",
		"shots": [
			[Vector3(-2.6, 1.5, 2.8), Vector3(-2.1, 1.4, 2.3), Vector3(0, 1.1, 0), Vector3(0, 1.1, 0), 7.5, 38.0, "“They can't see us, that's all it is,” said one of them. “They used to come down because they could see that there was somebody up.”"],
			[Vector3(2.2, 1.5, 2.2), Vector3(1.8, 1.5, 1.8), Vector3(-0.4, 1.1, 0), Vector3(-0.4, 1.1, 0), 7.5, 34.0, "“Then we'll make something that they can see. Out of their own sort of stuff. Pass me the green.”"]]},
	"beds": {"who": [["Wren", Vector3(-0.9, 0, 0.2), 0.9, "ual/Idle_Talking"], ["Juniper", Vector3(0.8, 0, 0.3), -0.9, "ual/Idle"], ["Pim", Vector3(0.1, 0, -0.9), 0.1, "ual/Idle"]], "said": "The night they decided",
		"shots": [
			[Vector3(-2.4, 1.6, 3.0), Vector3(-1.9, 1.5, 2.5), Vector3(0, 1.3, 0), Vector3(0, 1.3, 0), 8.0, 38.0, "“They've put a TAP in her,” said the smallest one. “Down there. Under the town. I heard them say it at supper, and everybody went on eating.”"],
			[Vector3(2.4, 1.6, 2.4), Vector3(2.0, 1.55, 2.0), Vector3(-0.3, 1.35, 0), Vector3(-0.3, 1.35, 0), 7.5, 34.0, "“She only offered her BACK. She never said that they could have the rest.”"],
			[Vector3(0.0, 1.6, 3.4), Vector3(0.0, 1.55, 2.8), Vector3(0.1, 1.35, -0.6), Vector3(0.1, 1.35, -0.6), 8.5, 34.0, "“Then somebody's got to go and say sorry,” said the third. “To her people. All the way up. Has anybody seen my good shoes?”"]]},
	"jetty": {"who": [["Lumi", Vector3(-1.0, 0, -0.2), 2.6, "ual/Idle_Talking"], ["Nettie", Vector3(0.9, 0, -0.5), -2.7, "ual/Idle"], ["Ottoline", Vector3(0.0, 0, 1.3), 3.1, "ual/Idle"]], "said": "The eleven, going",
		"shots": [
			[Vector3(-3.0, 1.7, 3.6), Vector3(-2.4, 1.6, 3.0), Vector3(0, 1.3, 0), Vector3(0, 1.3, 0), 8.0, 40.0, "Eleven of them went, in their good shoes, with a cat, to the place in the sky where the islands go. “Somebody has to stay and mind the doors,” said Ottoline Vane."],
			[Vector3(2.2, 1.6, -1.6), Vector3(1.8, 1.55, -1.2), Vector3(0, 1.4, 1.2), Vector3(0, 1.4, 1.2), 7.5, 34.0, "“We'll be back for the ball,” they said. “Keep us a place.” And she said, “I'll keep all of them.”"],
			[Vector3(0.0, 2.0, 6.0), Vector3(0.0, 4.0, 11.0), Vector3(0, 1.4, 0), Vector3(0, 7.0, -40), 8.0, 50.0, "And at home they crossed the school out of the book, because it's easier to have never had a sister than to have let her go by herself."]]},
}

## The lullaby, as far as the night school had it. In the library its lines have got out of their books.
const LINES := ["Come down, come down, the night is deep,", "and nobody's by, and nobody's near.", "We'll sing the smallest star to sleep.", "Lie down, lie down. There's somebody here."]
const LEARNED := ["The song, in the order it goes", "Come down, come down, the night is deep,\nand nobody's by, and nobody's near.\nWe'll sing the smallest star to sleep.\nLie down, lie down. There's somebody here.\n\n(In the margin, in another hand:)\n\nThere's more of it than this. There's a verse for wherever anybody ever sat up with one of them. Moonwell will have one. Ask at the ovens.\n\nIt doesn't matter who sings it. It only matters that it isn't nobody.\n\nH. V."]

const BALL := [
	[Vector3(0, 1.9, 13.5), Vector3(0, 2.6, 15.5), Vector3(0, 1.4, 0), Vector3(0, 1.8, 0), 8.0, 50.0, "You put the shawl on, and you asked for the dark. And the floor remembered what it was for."],
	[Vector3(-9.0, 1.4, 6.0), Vector3(-6.0, 1.3, 9.0), Vector3(0, 1.4, 0), Vector3(0, 1.4, 0), 10.0, 42.0, "They came up out of the glass a pair at a time, in their good shoes, three hundred years late and not in the least bit sorry."],
	[Vector3(5.6, 1.5, 7.4), Vector3(4.2, 1.45, 6.2), Vector3(0, 1.35, 3.4), Vector3(0, 1.35, 3.4), 8.5, 36.0, "There was a gap in the ring. It was about the size of you. It always had been."],
]
const DANCING := [
	[Vector3(7.5, 1.6, 7.5), Vector3(-1.0, 1.5, 10.5), Vector3(0, 1.35, 0), Vector3(0, 1.35, 0), 11.0, 44.0, "Somebody took your hand. It weighed about as much as moonlight does."],
	[Vector3(-3.0, 0.7, 5.0), Vector3(2.0, 0.8, 5.6), Vector3(0, 1.4, 0), Vector3(0, 1.5, 0), 10.0, 46.0, "And round they went, and round you went, and nobody asked who you were, because it was written on the place card."],
	[Vector3(0, 9.0, 10.0), Vector3(0, 21.0, 0.5), Vector3(0, 0.6, 0), Vector3(0, 0.0, 0), 12.0, 56.0, "From above it must have looked like something you could steer by."],
]
const FADED := [
	[Vector3(4.0, 1.6, 6.5), Vector3(3.2, 1.55, 5.6), Vector3(0, 1.35, 0), Vector3(0, 1.35, 0), 7.5, 40.0, "Then it was only the floor again, and the sea under it, and two people out of breath. One of them hadn't any to be out of."],
	[Vector3(-1.9, 1.6, 2.0), Vector3(-1.6, 1.55, 1.7), Vector3(0.7, 1.45, 0), Vector3(0.7, 1.45, 0), 9.0, 32.0, "“They never came back from up there,” said Ottoline. “I expect that they got talking. I've kept the door, in case. It's a great while since anybody came in at it.”"],
	[Vector3(-1.4, 1.55, 2.0), Vector3(-1.2, 1.5, 1.6), Vector3(0.7, 1.45, 0), Vector3(0.7, 1.45, 0), 9.0, 30.0, "“Would you... it's only a formality. There's the register. There's one line left on the page. I ruled it myself, the night they went. I didn't know who it was for.”"],
]
const REGISTER := ["The register of the night school", "HERMIA, WHO WAS COLD\nOTTOLINE V.\nBEA (THE SMALLEST)\nCLEMENCY\nTHE OTHER CLEMENCY\nIVO'S SISTER\nMARIGOLD, WHO SINGS FLAT\nDOROTHEA\nPRU\nANNIS\nWINIFRED, AND HER CAT\nSAL\n\nand, on the last line, in your own hand, and hardly crooked at all:\n\n{NAME}"]
const CHART := ["The great chart, in the last room", "It's painted on the floor, and it's bigger than the room is.\n\nAll the islands of the sky are on it, each with a little arrow. The arrows don't go anywhere in particular. Then you stand on a chair, and they do.\n\nThey all point at one place. There's nothing drawn there. There's only a hole worn in the paint, about as wide as a hand, from people touching it.\n\nUnderneath, in the smallest writing in the school:\n\nTHAT'S WHERE THEY COME DOWN.\n\nAnd in a different ink:\n\nTake somebody who knows the way. She'll be under the town. Ask her nicely. She's one of them."]
