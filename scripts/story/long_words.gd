class_name LongWords
extends RefCounted
## The old song, all of it, and who had which bit.

const TITLE := "The long song"
## In the order that it goes. who: whoever has it ("" is the night school's, out of the books).
const VERSES := [
	{"at": "evermere", "of": "the night school", "who": "", "lines": ["Come down, come down, the night is deep,", "and nobody's by, and nobody's near.", "We'll sing the smallest star to sleep.", "Lie down, lie down. There's somebody here."]},
	{"at": "cloudmere", "of": "the day school", "who": "tansy", "where": "Tansy hums something when she's folding, up at Cloudmere",
		"lines": ["The sheets are aired, the window's wide,", "there's one lamp lit on either side.", "Whoever's late may come in still.", "The key's where it was, on the sill."],
		"told": ["A song? I don't sing, dear. I fold. ...Well, yes. I do hum. You have to have something to fold to.",
			"It's an old one. The housekeeper before me had it, and she'd got it off the one before. It's to be done with two people and a sheet. Here, take the corners.",
			"“The sheets are aired, the window's wide, there's one lamp lit on either side. Whoever's late may come in still. The key's where it was, on the sill.”",
			"I never thought that it was ABOUT anything. I thought that it was about the key."]},
	{"at": "moonwell", "of": "Moonwell", "who": "bramble", "where": "There'll be one in Moonwell. Ask at the ovens",
		"lines": ["Sleep, long breath beneath the stone,", "we lit our lamps from you alone.", "The bread's put by, the fire's low.", "We'll bank it well before we go."],
		"told": ["Who told you to ask me? ...Hm. In a margin. Three hundred years old, and it knows who does the bread.",
			"I don't sing it. I say it. At the oven, last thing, when I shut the door on her. My mother did. You say it, or it's a flat loaf in the morning.",
			"“Sleep, long breath beneath the stone, we lit our lamps from you alone. The bread's put by, the fire's low. We'll bank it well before we go.”",
			"Seventy years I've thought that I was talking to an oven."]},
	{"at": "road", "of": "the lantern road", "who": "moira", "where": "Moira rode with the Lantern Caravan for a season. She'll have theirs",
		"lines": ["What was borrowed, pour again,", "and the mountain breathes like rain.", "The road is long, the lamp is small,", "there's room for you, there's room for all."],
		"told": ["The road's verse? I ought to have that. I was a season with the caravan, being nobody. They're very good at letting you.",
			"They sing it when they stop. The first lantern goes up, and whoever's hung it begins. I did it once. My voice went in the middle, and somebody I'd never met took it up from there without so much as looking round.",
			"“What was borrowed, pour again, and the mountain breathes like rain. The road is long, the lamp is small, there's room for you, there's room for all.”",
			"I used to think about you, at 'all'."]},
	{"at": "hollowhearth", "of": "the mine", "who": "garrick", "where": "They'd have had one down the old mine. Ask Garrick",
		"lines": ["Low and low, the dark's a bed.", "There's somebody to mind your head.", "We'll knock but twice, and then be still.", "Sleep under. Sleep under the hill."],
		"told": ["...You want me to SING.", "There was one. For the last cage up. You'd knock on the wall, twice, and the oldest would say it. So she'd know that we were off. So she'd know that the noise was done.",
			"“Low and low, the dark's a bed. There's somebody to mind your head. We'll knock but twice, and then be still. Sleep under. Sleep under the hill.”",
			"That's it. That's all of it. ...I still do it. Going home. Don't tell Marlow."]},
	{"at": "abbey", "of": "the abbey", "who": "elowen", "where": "The keepers of the abbey looked after her for longest. Elowen has theirs",
		"lines": ["The snow has put the stairs away,", "you needn't climb another day.", "We'll dust the frost from off your brow.", "There's no one cross with you, not now."],
		"told": ["We had one for the dusting. There were nine of us, and a great deal of dragon. It has a beat to it, so that nobody's broom gets in front.",
			"“The snow has put the stairs away, you needn't climb another day. We'll dust the frost from off your brow. There's no one cross with you, not now.”",
			"I used to stop at that last line. I thought, what an odd thing, to tell a lot of bones. Why ever would she think that anybody was cross?",
			"I sang it to her last week. With the eyes in, this time. She shut them."]},
	{"at": "pearlhaven", "of": "Pearlhaven", "who": "marlow", "where": "Pearlhaven's went under with it. Marlow was only a day's row away",
		"lines": ["The tide's gone out to turn the key,", "it won't be long, it's only the sea.", "It takes the sand, it brings it home.", "Nobody ever sank alone."],
		"told": ["Pearlhaven's? You'd want somebody from Pearlhaven, and there's nobody there to ask. ...You'll have to make do with me.",
			"I had it off their ferryman. He sang it at everybody who looked green. I looked very green. I bought it from him, as a joke: one song, one copper. He wrote me out a receipt.",
			"“The tide's gone out to turn the key, it won't be long, it's only the sea. It takes the sand, it brings it home. Nobody ever sank alone.”",
			"I've still got the receipt. It's the only thing that I've never once been tempted to sell. You can have the song. No charge. It wasn't ever mine.",
			"It's only one verse, mind. It's a long song, and every town kept the bit it liked best, and forgot about the rest. The mayor has the last one. I've heard her not singing it."]},
	{"at": "lake", "of": "the lake", "who": "isolde", "where": "Somebody used to hum on the citadel steps at four o'clock, and somebody else pretended not to join in. Ask the mayor",
		"lines": ["And if you wake, and if it's four,", "there's still a light beneath the door.", "And if there's no one there to hear,", "then sing it once again, my dear."],
		"told": ["I don't sing, dear. It's a matter of record. I was asked to stop, at school, by a very kind woman with tears in her eyes.",
			"...It was Moira who sang. I only sat there. She'd do it at four o'clock, with her feet up on the good chair. She said it was the last verse of a very long song, and that it had to be somebody's job to know how it ended.",
			"“And if you wake, and if it's four, there's still a light beneath the door. And if there's no one there to hear, then sing it once again, my dear.”",
			"Henceforth I'd be obliged if you didn't mention this to... oh, sing it to whomever you like. Sing it off the roof."]},
]

const ALL_OF_IT := "That's all of it. It wants somewhere high, and a clear night, after eight. The abbey on Frostpeak, by the railing that looks at the town"
const NOT_YET := {"dark": "It wants the dark. After eight", "clear": "Not in this. Nobody up there could see who it was", "short": "There's more of it than this"}

## By herself. All from where she stands; she looks out over the town.
const ALONE := [
	[Vector3(-7.5, 3.2, 9.5), Vector3(-5.0, 2.4, 7.5), Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), 9.0, 46.0, "So that was all of it. You knew the whole song now. So one clear night you went up the mountain, stood where everybody could see you, and sang it."],
	[Vector3(1.5, 1.6, 2.7), Vector3(1.1, 1.5, 2.2), Vector3(0, 1.38, 0), Vector3(0, 1.38, 0), 9.0, 34.0, "It's an easy tune. But you were on your own, and everybody could hear you."],
	[Vector3(0.9, 1.15, -2.5), Vector3(0.9, 0.95, -2.8), Vector3(0, 4.0, 10), Vector3(0, 13.0, 16), 9.5, 58.0, "You sang every verse, in order. Nothing in the sky changed."],
]
const AGAIN := ["(Sing it once again)", "(Sing it once again, and louder)"]
const JOINED := [
	[Vector3(1.9, 2.5, 0.6), Vector3(1.4, 2.4, 1.0), Vector3(-8.0, -30.0, 60), Vector3(-19.0, -72.0, 123), 9.0, 44.0, "For a long time nobody answered. Then one voice came up from the town, a little out of tune:"],
]
## In the town, from the middle of the plaza.
const TOWN := [
	[Vector3(-1.9, 1.7, 12.6), Vector3(-1.4, 1.55, 11.4), Vector3(0, 1.15, 9.0), Vector3(0, 1.15, 9.0), 7.5, 38.0, "“Well,” said Oma Bramble. “Somebody's got to.”"],
	[Vector3(7.5, 2.4, 13.5), Vector3(-4.5, 3.2, 15.5), Vector3(0, 1.4, 7.0), Vector3(0, 1.6, 5.0), 10.5, 52.0, "Then Pim joined in, with her mouth full. Then Fennick, who only knew one line and sang it four times. Then the whole town was singing."],
	[Vector3(3.9, 1.7, 9.8), Vector3(3.4, 1.6, 9.1), Vector3(2.3, 1.35, 6.4), Vector3(2.3, 1.35, 6.4), 8.5, 36.0, "Moira led the tune. Isolde hadn't sung since she was nine years old. She sang now."],
	[Vector3(-3.0, 5.0, 18.0), Vector3(-5.0, 15.0, 27.0), Vector3(0, 2.0, 4.0), Vector3(0, 12.0, -30), 9.0, 58.0, "Up at Cloudmere, somebody rang the school bell. Nine seconds later the bell at the northern school rang too."],
]
const HERS := [
	[Vector3(-7.4, 2.7, -2.5), Vector3(-6.2, 2.3, -2.4), Vector3(14, -4, 24), Vector3(-7, 5.0, 24), 10.0, 60.0, "Then a very deep voice joined in. It was the dragon. She had known the first verse all along. In three hundred years, nobody had ever asked her to sing it with them."],
	[Vector3(-0.8, 1.5, -2.3), Vector3(-0.8, 1.2, -2.7), Vector3(0.8, 9.0, 14), Vector3(3.0, 15.0, 16), 9.0, 56.0, "And one of them moved."],
	[Vector3(2.6, 3.2, -2.1), Vector3(3.2, 4.4, -1.7), Vector3(-6, -14.0, 50), Vector3(-10, -26.0, 66), 11.0, 64.0, "The stars came down slowly, like snow. First one, then another, then hundreds of them. Nobody had ever sung to them before."],
]
## Down on the plaza again, for a moment.
const OH := [[Vector3(-3.6, 1.0, 13.5), Vector3(-3.0, 0.9, 12.6), Vector3(0.4, 2.6, 6.0), Vector3(0.6, 7.0, 0.0), 6.0, 58.0, "“Oh,” said the whole of Moonwell."]]
const WINGS := [
	[Vector3(2.6, 1.6, -2.1), Vector3(3.2, 1.7, -1.9), Vector3(-2, 6.0, 16), Vector3(-6, 8.0, 20), 10.5, 62.0, "Just above the roofs, the stars remembered that they had wings."],
	[Vector3(-2.5, 1.85, 1.2), Vector3(-1.9, 1.7, 1.05), Vector3(3.0, 0.95, -0.3), Vector3(3.0, 0.95, -0.3), 10.0, 52.0, "This one was as big as a horse. It had never had a nose before, so it tried it out by sniffing you."],
	[Vector3(-12.0, 6.0, 16.0), Vector3(-22.0, 13.0, 32.0), Vector3(0, 1.0, -1), Vector3(2, 4.0, -8), 12.0, 54.0, "You never had to be clever to do it. You only had to sing to somebody. It didn't matter who did it, as long as somebody did."],
]
const DONE := "The last of the great spells: Lullaby. And somebody has left a gown over the railing. It's still warm, and it's got a good deal of sky on it"
const HUSHED := ["Everything that can hear you breathes out", "The crickets come in on the second line. They've been practising", "It goes very quiet. It's the nice sort"]
const YAWNS := ["(yawn) Oh, goodness", "...Mm? No, no, I was listening", "That's lovely. That's... mm", "I'd better sit down a minute"]
