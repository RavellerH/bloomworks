class_name Before
extends RefCounted
## What Moonwell was before she came: a line from each of them, the first time they talk, and what she has
## made of it so far, in her own hand, on the first leaf of the journal. Nothing here says more than the
## story has told her by then.

const LINES := {
	"odile": "Oh, you're Moira's grandchild. I wondered when you'd arrive. Come closer, let me have a look at you. Your grandmother wore the same green coat for thirty years. I tried to get her into something new. She said the town had quite enough things trying to shine without her adding to it. She was impossible.",
	"barnaby": "Ah! You must be the new arrival. Have you eaten? No? Sit down, then. Your gran used to come in here with her sleeves smoking. Never explained a thing. Just asked for soup. Eleven years, and I still make too much.",
	"vesper": "Welcome to Moonwell. I'm Vesper Vale, Guildmaster. If you need anything, the guild hall is just across the square. Ah, the fountain? It hasn't run in years. I keep meaning to do something about it. There's still a repair request on my board, actually. I dust it every morning.",
	"marlow": "Mind the baskets! Oh, you're the new witch! Well, that's something. This market used to be so busy you could hear it from the sea. Boats came all the way here for Moira's potions. And the lights, of course. Oh, the lights were lovely.",
	"wren": "Are you the witch who just moved in? Do you think you could make a star? Not a real one, obviously. Just something that looks like ours did. It was peach-coloured, you know. Nobody believes me.",
	"juniper": "Moira used to come and stand in my beds and listen to the ground. I thought that it was for the flowers. I don't think it was, now.",
	"isolde": "You have her chin. Moira's. I'm sorry, I'd been practising something better to say. We've not had a witch since she went. I hadn't let myself count on another.",
	"sorrel": "Everything that I brew goes grey by evening. It used to keep for a year. Nobody remembers that but me and the labels.",
	"fennick": "There were forty cauldrons going in this town, and a WITCH to ask when they sulked! I've got one and a manual. It's in your gran's writing. It says 'be nicer to it'.",
	"thessaly": "Moonwell is three hundred years old and has written down every single night of them but one. The one when your grandmother left. I've been asked not to ask about it. So I'm asking everybody.",
	"orin": "There's a gap over the mountain, just there. One star wide. We called it ours. It went out the night that Moira left. I look at where it was, most evenings. I feel that somebody should.",
	"nettie": "People used to come here just to LOOK at it! The town! All lit up! And then they stopped, and then some of the ones who LIVED here went. I've got four of their door keys. I'm not selling those.",
	"garrick": "You'll hear a deal about how it was. It was warmer. That's all. The ground was.",
	"rowan": "My father stood watch over the brightest town on the coast. A good half of it has packed up and gone since. I still try their doors, every night. I'd not say so to the mayor.",
}
## flag she has to have ("" for from the start) -> what she writes down.
const NOTES := [
	["", "Moonwell. Three hundred years old, and known everywhere for its light and its potions. It isn't very bright now. Nobody says so. They look at the lamps, and then they're nice to me."],
	["", "Such a lot of the houses are shut up. The people who stayed all have a reason ready for the ones who went. It's the winters. Or else it's something that they did themselves."],
	["", "My grandmother was its witch. Moira. One night, eleven years ago, she went away, and there hasn't been a witch since. I'm the first."],
	["calling:first", "What I do has a name, though hardly anybody's heard it. Arcane technology. A circle to hold a thing, letters to ask it, teeth to pass it on. I was the only one who took it."],
	["", "The same night, a star went out over the mountain. They called it theirs."],
	["fountain_fixed", "The fountain wasn't broken. It was asleep. When it woke, people came out of their houses and didn't say anything."],
	["met_mayor", "There hadn't been a witch in anybody's memory till Gran. She and Isolde lit this town again, lamp by lamp, and people came home to it. Isolde told me that part slowly. 'She's only travelling,' she said very fast."],
	["journal_found", "She cut five pages out of her own journal, and hid them for whoever woke the fountain. She wanted me to know something. She didn't want them to know that she wanted it."],
	["chapter_1", "She put the Moon Gate to sleep herself, and Isolde held the lantern. That was the night the star went out. I asked Isolde what the tap's on, and she talked about pages."],
	["chapter_2", "Something under this island is warm, and it's what has kept every cauldron going. Moira gave a little back, once. She only had two hands."],
	["chapter_3", "It's ill, and it's lonely, and it isn't angry. Somebody promised it something, once. The book doesn't say what."],
	["chapter_4", "Gran and Isolde did it on purpose, and told nobody. The star was the lamp of the Moon Gate. Orin was only seventeen, and he thought that he'd worn it out with looking."],
	["chapter_5", "The bones on the ridge are a dragon. She lifted this island out of the flood, and she's holding it up still. We promised to look after her, and we forgot. If she goes out, we go down. And Isolde knew."],
	["chapter_6", "Isolde told everybody, from the step. Sorrel had thought that it was her hands. Orin wouldn't look at her. Then Pim blew her lamp out, and so did all the rest of them."],
	["chapter_7", "It goes the other way now. They all came, and nobody had called them. That's the promise. It's only three hundred years late. You can't see through her any more."],
	["chapter_8", "Gran was on the smallest island in the sky, keeping an egg warm with herself, because it had nobody else. It hatched. One day it'll be {little} who holds us up, and her mother can have a rest. Gran's home. Good evening."],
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
