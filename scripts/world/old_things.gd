class_name OldThings
extends RefCounted
## Eighteen small things that have been lying about the island for a very long time, with hardly any light left in
## them. Three belonged to each of six people. Nobody says so, and nobody says what comes of it: that is found out by
## picking them up. They're Finds ("old_thing:<id>"); their page is in the journal, under Firsts.

const WHO := {
	"baker": {"name": "The one who baked", "gives": {"honey_cake": 2, "golden_sprout": 1},
		"note": "A scoop, a stamp, a box for the salt. She'd have carried the flour in her arms.\n\nOne doesn't take a bread stamp when one is running away. One takes it when one means to be having breakfast somewhere.\n\nI think that she baked for all of them, that first morning, on whatever there was. And I think that nobody said very much, and that everybody had seconds."},
	"rower": {"name": "The one who rowed", "gives": {"moon_pearl": 1, "starshard": 1},
		"note": "An oar pin, a net float, the hook that his lamp hung from. It's worn on one side only. He always sat facing the people and not the way that he was going.\n\nHe went back. The pin's been mended twice, and in a hurry. You don't wear out a pin like that by going once.\n\nHe went back until there wasn't anybody left to go back for."},
	"child": {"name": "The smallest one", "gives": {"star_biscuit": 4, "glowing_lantern": 1},
		"note": "A duck, one shoe, two marbles. The big one was for giving away. It's always the big one.\n\nWhoever this was got carried. That's how one loses only one shoe.\n\nAnd they'll have been asked to say a bit of it too, whatever it was that they all said. You can tell by the duck. Somebody has scratched a small round moon on the bottom, and it isn't at all well drawn, and it's been kept."},
	"ringer": {"name": "The one who rang", "gives": {"singing_lens": 1, "wind_charm": 2},
		"note": "The tongue of a bell, one glove, a whistle.\n\nThe bell isn't anywhere. I've stopped looking. When it was too heavy to bring, the ringer took out the only bit of it that did anything, and brought that.\n\nThe glove's worn through at the palm. All night, then. So that the boat would know which way to come back."},
	"weaver": {"name": "The one who held the end", "gives": {"moon_silk": 3, "moon_ribbon": 1},
		"note": "A shuttle, a thimble, a button that doesn't go with anything.\n\nThere's a bit of thread in the shuttle still, and it isn't tied off. I pulled it, very gently. It pulled back.\n\nThey stood in a ring that night. I'm sure of it now. And somebody went round with a thread, so that nobody could let go without all the others feeling it."},
	"writer": {"name": "The one who wrote it down", "gives": {"star_ore": 6, "moonsilver": 2},
		"note": "An ink bottle, a pen case, and a clasp off a book. No book.\n\nThree edges are still sewn into the clasp, where there were pages. They weren't torn. They were cut, with a ruler, by somebody careful, and a good while afterwards.\n\nSo it was written down. All of it, what they said and who they said it to. And somebody took it somewhere bigger, to be kept safe. And there it is, I suppose. Being safe."},
}
## id -> [whose, what it is, the land that it lies in, what she thinks when she turns it over]
const ALL := {
	"scoop": ["baker", "A flour scoop", "fields", "It fits my hand. There's a white line all the way round it, and it isn't flour. I licked it. It's salt."],
	"stamp": ["baker", "A bread stamp", "desert", "So that people would know whose loaf it was. Salt again, in a ring. In the desert."],
	"saltbox": ["baker", "A box for salt", "coast", "There's salt on the inside, where it belongs, and a line of it on the outside, where it doesn't."],
	"oarpin": ["rower", "An oar pin", "marsh", "Mended, and then mended again on top of that. A white line, just over the mend."],
	"float": ["rower", "A glass float", "lake", "It's for a net in the sea. There's no sea in the lake. There's a line on it where the water came up to."],
	"hook": ["rower", "A hook for a lamp", "frost", "Right up here, in the snow. Whoever had it must have wanted to be seen from a long way down."],
	"duck": ["child", "A wooden duck", "bamboo", "It has been loved nearly flat on one side. The line goes straight across its middle, just where a duck floats."],
	"shoe": ["child", "One small shoe", "ember", "Only the one. It's shorter than my hand. It got wet, once, and somebody put it by the warm to dry."],
	"marble": ["child", "Two marbles", "grove", "A big one and a little one. They were lying side by side. After all this time, side by side."],
	"clapper": ["ringer", "The tongue of a bell", "elder", "Just the tongue. I swung it, and I'd swear that something a long way off said 'yes?'"],
	"glove": ["ringer", "A left glove", "frost", "The palm's gone. It's been darned, and then the darn went. White, up to the wrist."],
	"whistle": ["ringer", "A whistle", "bamboo", "It does two notes. I know them. I don't know where from. Everybody in town hums them when they're drying up."],
	"shuttle": ["weaver", "A shuttle", "elder", "There's still some thread in it. It's the wrong sort of dry, the sort that's been very wet."],
	"thimble": ["weaver", "A thimble", "coast", "It's much too big for me. I kept it on for the whole of the way back."],
	"button": ["weaver", "A button", "ember", "Off a coat. A big coat, a sensible one. I wonder whether they ever found it another."],
	"inkwell": ["writer", "A bottle for ink", "desert", "Empty. It didn't dry up. It was used, right to the bottom, and there are scratches where the pen went looking for more."],
	"pen": ["writer", "A pen case", "grove", "A bone pen and a slip of lilac paper. It says 'and we shall never' and then there's a blot."],
	"clasp": ["writer", "The clasp off a book", "reef", "Gold, and quite heavy. It's still shut. There isn't any book in it."],
}
const LAST := ["All six", "A baker, somebody who rowed, somebody very small, a ringer, a weaver, and somebody who wrote it down. Eighteen things, all over the island, and up a mountain, and every one has the same white line on it, at a different height.\n\nIt isn't the tide. The tide doesn't come up a mountain.\n\nSo our whole island was down in the sea, once, mountain and all. One night the water came up over it, and these people stood in a ring, soaked through, holding on to a thread so that nobody would be lost. And then the island rose up out of the sea, with all of them on it.\n\nThe small one's duck has something on the other wing. I'd taken it for scratches. It's in five different hands, and one of them couldn't write yet.\n\n'NOT BY YOURSELF. NOT EVER.'"]
const PLACE := "old_thing:%s"


static func got(id: String) -> bool:
	return Finds.taken.has(PLACE % id)


static func mine(who: String) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id][0] == who)


static func whole(who: String) -> bool:
	return mine(who).all(got)


static func wholes() -> int:
	return WHO.keys().filter(whole).size()


## What there is to read now that this one has been picked up: nothing yet, or whose it was, with what lay with it.
static func page(id: String) -> Array:
	var who: String = ALL[id][0]
	if not whole(who):
		return []
	return [WHO[who].name, WHO[who].note, WHO[who].gives]
