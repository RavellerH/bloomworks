class_name Before
extends RefCounted
## What Moonwell was before she came: a line from each of them, the first time they talk, and what she has
## made of it so far, in her own hand, on the first leaf of the journal. Nothing here says more than the
## story has told her by then.

const LINES := {
	"odile": "Your grandmother wore one green coat for thirty years. I begged her. She said that the town had quite enough shining to do without her. It did, too, then.",
	"barnaby": "Moira kept a room here. Your gran, aye. She'd come in from that workshop with her sleeves smoking and ask for soup. Eleven years she's been gone. I still make too much.",
	"vesper": "The fountain ran day and night when I was a clerk. It stopped when Moira left us. The request for mending it is still up on the guild board. I dust it.",
	"marlow": "You could hear this market from the sea, once! Boats came for your gran's potions. They came just to look at the light! They mostly go where it's brighter now. No offence to the lamps.",
	"wren": "I was little when the star went out. Everybody says that I can't remember it. It was the colour of a peach. I've been trying to dye a ribbon like it ever since.",
	"juniper": "Moira used to come and stand in my beds and listen to the ground. I thought that it was for the flowers. I don't think it was, now.",
	"isolde": "You have her chin. Moira's. I'm sorry, I'd been practising something better to say. We've not had a witch since she went. I hadn't let myself count on another.",
	"sorrel": "Everything that I brew goes grey by evening. It used to keep for a year. Nobody remembers that but me and the labels.",
	"fennick": "There were forty cauldrons going in this town, and a WITCH to ask when they sulked! I've got one and a manual. It's in your gran's writing. It says 'be nicer to it'.",
	"thessaly": "Moonwell is three hundred years old and has written down every single night of them but one. The one when your grandmother left. I've been asked not to ask about it. So I'm asking everybody.",
	"orin": "There's a gap over the mountain, just there. One star wide. We called it ours. It went out the night that Moira left. I look at where it was, most evenings. I feel that somebody should.",
	"nettie": "People used to come here just to LOOK at it! The town! All lit up! I only know the lamps, but I think they're doing their best.",
	"garrick": "You'll hear a deal about how it was. It was warmer. That's all. The ground was.",
	"rowan": "My father stood watch over the brightest town on the coast. I stand watch over the stairs, mostly. I'd not say so to the mayor.",
}
## flag she has to have ("" for from the start) -> what she writes down.
const NOTES := [
	["", "Moonwell. Three hundred years old, and known everywhere for its light and its potions. It isn't very bright now. Nobody says so. They look at the lamps, and then they're nice to me."],
	["", "My grandmother was its witch. Moira. One night, eleven years ago, she went away, and there hasn't been a witch since. I'm the first."],
	["calling:first", "What I do has a name, though hardly anybody's heard it. Arcane technology. A circle to hold a thing, letters to ask it, teeth to pass it on. I was the only one who took it."],
	["", "The same night, a star went out over the mountain. They called it theirs."],
	["fountain_fixed", "The fountain wasn't broken. It was asleep. When it woke, people came out of their houses and didn't say anything."],
	["met_mayor", "Isolde says that Moira is only travelling, and that I mustn't fret. She said it very quickly."],
	["journal_found", "She cut five pages out of her own journal, and hid them for whoever woke the fountain. She wanted me to know something. She didn't want them to know that she wanted it."],
	["chapter_1", "She put the Moon Gate to sleep herself, and Isolde held the lantern. That was the night the star went out. It has been on Isolde's mind for eleven years."],
	["chapter_2", "Something under this island is warm, and it's what has kept every cauldron going. Moira gave a little back, once. She only had two hands."],
	["chapter_3", "It isn't angry. She thought that it was lonely."],
	["chapter_4", "The star was never a star. It was the lamp of the Moon Gate, and Gran put it out. There's one light on this island now that didn't come from below. I made it."],
	["chapter_5", "The bones on the ridge are a dragon. The island rests on her back, and it has all been hers: the lamps, the ovens, the fountain. Nobody ever thanked her. We built a tap."],
	["chapter_6", "Isolde told everybody, from the step. Nobody threw anything. She slept until nine."],
	["chapter_7", "It goes the other way now. We pour, and she drinks. You can't see through her any more."],
	["chapter_8", "Gran was on the smallest island in the sky with a bucket, a teacup and an egg. She's home. It hatched. Good evening."],
]


static func untold(id: String) -> bool:
	return LINES.has(id) and not StoryState.has_flag("before:" + id)


static func tell(id: String) -> String:
	StoryState.set_flag("before:" + id)
	return LINES[id]


static func notes() -> Array[String]:
	var out: Array[String] = []
	for note: Array in NOTES:
		if note[0] == "" or StoryState.has_flag(note[0]):
			out.append(note[1])
	return out
