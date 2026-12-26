extends Node
## Quest board, delivery contracts and world-state hand-offs (MVP).
## Pure data/state: the UI lives in scripts/ui/quest_ui.gd, markers in npc.gd.
##
## Rule from the design docs: build/customization is free, so quest requirements are always
## crafted goods or gathered materials paid from the witch's bag (Factory.spend), Creative or not.

signal changed

const QUESTS := {
	"pim_sweet_delivery": {
		"type": "main", "giver": "pim", "title": "Sweet Delivery",
		"summary": "Pim's cafe ran out of Sweet Elixir before the morning rush.",
		"need": {"sweet_elixir": 1},
		"prereq": ["first_potion_brewed"],
		"sets": ["pim_delivery_done"],
		"board": false, "repeatable": false,
		"thanks": "Sweet Elixir! The whole cafe smells like summer now. Come by any time, little witch.",
	},
	"vesper_fountain": {
		"type": "town_project", "giver": "vesper", "title": "Moonwell Fountain",
		"summary": "It has been dry for eleven years. Everybody has a reason ready, and no two of them agree. Vesper has written 'out of order', and would like somebody to go and find out what that means.",
		"need": {}, "after": "fount:home", "marks": Waterway.STAGES,
		"clues": ["Put an ear to the fountain, or ask somebody why it stopped",
			"Follow the blue stones east. Listen at the lids with a moon on",
			"Find where the water turns back, at the terrace wall",
			"Warm the sleeping stone with your hands",
			"Walk back to the fountain with the water"],
		"prereq": ["pim_delivery_done"],
		"sets": ["fountain_fixed"],
		"board": true, "repeatable": false,
		"thanks": "I had a line ready for this. I've had it ready for nine years. ...It's gone.",
	},
	"barnaby_soup": {
		"type": "side", "giver": "barnaby", "title": "Soup on the Step",
		"summary": "Every evening Barnaby makes a bowl of soup too many, and every evening it goes to the apothecary, and it stops at the step. He says that it's because of the kettle.",
		"need": {}, "after": "sup:home", "clues": [],
		"prereq": ["fountain_fixed"], "sets": ["soup_done"], "gives": {"honey": 4}, "coins": 60,
		"board": false, "repeatable": false,
		"thanks": "She's coming Sundays. ...She's bringing her own salt. And Fennick's going to make one for every bench round that fountain, and I've ordered them, all four, with money, and he wouldn't let go of my hand. Here. It isn't much. You carried it further than I'd managed.",
	},
	"odile_moonlit_hem": {
		"type": "side", "giver": "odile", "title": "Moonlit Hem",
		"summary": "Odile wants two Moon Potions for a moonlit-blue dye bath.",
		"need": {"moon_potion": 2},
		"prereq": [],
		"sets": ["odile_hem_done"],
		"board": true, "repeatable": true,
		"thanks": "Moonlit blue! Hold still, I'll pin the hem while it's still warm.",
	},
	"marlow_market_crate": {
		"type": "side", "giver": "marlow", "title": "Market Crate",
		"summary": "Marlow needs five Moon Potions for the next trading boat.",
		"need": {"moon_potion": 5},
		"prereq": [],
		"sets": ["marlow_crate_done"],
		"board": true, "repeatable": true,
		"thanks": "Five bottles, all sealed. The trading boat leaves at dusk — perfect timing.",
	},
	"wren_ribbon_hat": {
		"type": "side", "giver": "wren", "title": "Ribbon Hat",
		"summary": "Wren is short of Sweet Elixir for her ribbon-dyeing batch.",
		"need": {"sweet_elixir": 2},
		"prereq": [],
		"sets": ["wren_hat_done"],
		"board": true, "repeatable": true,
		"thanks": "These ribbons will glow pink by tonight. You've made a milliner very happy.",
	},
	"juniper_garden_glow": {
		"type": "side", "giver": "juniper", "title": "Garden Glow",
		"summary": "Juniper wants six Moonpetals to edge the plaza flower beds.",
		"need": {"moonpetal": 6},
		"prereq": [],
		"sets": ["juniper_garden_done"],
		"board": true, "repeatable": true,
		"thanks": "Moonpetals along the whole bed! The garden will hum tonight.",
	},
	"marlow_lost_goods": {
		"type": "side", "giver": "marlow", "title": "What the Sea Kept",
		"summary": "Five crates went down with Marlow's boat and drifted into the drowned town beside Pearlhaven, south-west over the sea. Marlow says it's all in the past. Marlow says so rather often.",
		"need": {"lost_goods": 5},
		"prereq": ["boat_chest"],
		"sets": ["marlow_goods_done"],
		"gives": {"rose_dye": 1, "gold_dye": 1}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "All five. And dry! I was bound for Pearlhaven when the rain came, you know. They had a garden there, under the water. People crossed three seas to look at it. Every colour was poured on by hand. These two were meant for it. I think they still are.",
	},
	"wren_pearl_hat": {
		"type": "side", "giver": "wren", "title": "A Hat for the Tide",
		"summary": "Wren has dreamt of a hat three nights running, and it's under the sea every time. Three Moon Pearls and a length of Moon Silk would get it out. Pearls lie at the bottom of Starfall Lake and all round the island.",
		"need": {"moon_pearl": 3, "moon_silk": 1},
		"prereq": ["reef_found"],
		"sets": ["pearl_hat"],
		"wears": ["wear:hat:pearl"],
		"board": true, "repeatable": false,
		"thanks": "Don't look yet. Don't look. ...There! It isn't really a hat, is it? It's what the sea wears when it's going out. I kept nothing back, not one pearl. It's yours. It wouldn't look at anybody else.",
	},
	"pippa_admiral": {
		"type": "side", "giver": "pippa", "title": "The Admiral",
		"summary": "Pippa and Tobin are playing hide-and-seek with a fish in Starfall Lake. He's called the Admiral, he has a hat, and he's been winning for eleven days, because he hides at the bottom.",
		"need": {}, "after": "admiral_5",
		"clues": ["Tobin says he'll begin at the old arch on the desert side of the lake. Everybody begins there.", "Bubbles going off toward the keeper's little island. Look underneath, not on top.",
			"He went north. There's a clam at that end of the lake. Tobin says it can keep a secret.", "Off he goes, toward home. The arch on Moonwell's side, then?", "Where would you go last, if you'd been everywhere? Tobin says: where you began."],
		"prereq": ["pim_delivery_done"],
		"sets": ["admiral_done"],
		"gives": {"star_biscuit": 3, "starshard": 1}, "coins": 60,
		"board": true, "repeatable": false,
		"thanks": "You found him FIVE TIMES? Tobin! TOBIN! She found him five times! ...Tobin says that means it's the Admiral's turn to count. He can only count to two. We'll be hiding for AGES. Here, this is our whole treasure. You can have the shiny one.",
	},
	"garrick_below": {
		"type": "side", "giver": "garrick", "title": "The Warm Dark",
		"summary": "Garrick has opened the old mine again. He doesn't want ore. He wants somebody who listens to go all the way down, and tell him who's there.",
		"need": {}, "after": "hollow_done", "marks": ["hollow_boulder", "hollow_bridge", "hollow_gate", "hollow_water", "hollow_stubborn", "page_5_read"],
		"clues": ["Past the gallery there's a stone across the way, with pale green caps growing on it. It might be fond of its own kind.", "The Lantern Roads are broken in two. There's a niche for a lamp, and two lenses that turn.",
			"The round door hums. Five bells hang in front of it, and the frogs in the marsh would know the tune.", "By the still water the stones answer one another. Go to the one that answered.",
			"Somebody very large is asleep across the road. Sparks, then walls, then warmth.", "The lift won't go to the bottom yet. Moira's last page will say whose bones the mountain is.", "It's warm at the bottom. Put your hand on it."],
		"prereq": ["hollow_met"],
		"sets": ["garrick_heard"],
		"gives": {"moonsilver_bar": 1}, "coins": 80,
		"board": false, "repeatable": false,
		"thanks": "All the way down. ...And it was only asleep. I thought so. I've thought so for eleven years, and never said it to a soul who'd been. Sit down a bit. You don't have to tell me the rest of it. I can see it.",
	},
	"odile_mirror": {
		"type": "side", "giver": "odile", "title": "The Glass That Runs Late",
		"summary": "One of the tall mirrors at Thimble & Thread has somebody else's evening in it. Odile has turned it to the wall twice, and felt rude both times. She'd like a witch to look into it.",
		"need": {}, "after": "mere:home", "marks": ["mere:seen", "mere:mended", "mere:ribbon", "mere:music", "mere:letters", "mere:dress", "mere:sat", "mere:dance"],
		"clues": ["Look into the tall glass on the right-hand wall at Thimble & Thread.", "The crack wants glass, dew, and silk to hold it: 2 Glass Lenses, 4 Moon Dew and 1 Moon Silk.", "Step through the glass, and follow the lamps.", "There's more to see on the water. Follow the lamps.",
			"There's one more light to follow, out on the water.", "The great dress has a light on in it.", "She's gone out to the middle of the water. She might not want to talk.", "Take the ribbon to somebody who has her tea at four, and says 'henceforth'.", "The glass will take you home."],
		"prereq": ["chapter_6"], "sets": ["mirror_heard"], "gives": {"moon_silk": 3}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "My aunt made that dress. She made it for a girl who never came to fetch it, and she'd never let anybody sell it, and she never would say why. …Pink, you say. With the ribbon. Oh, I'm going to have to sit down. No, I'm not crying, I'm measuring.",
	},
	"orin_bell": {
		"type": "side", "giver": "orin", "title": "An Answer at Six",
		"summary": "Since the school bell was mended Orin has listened for it every evening. Eleven seconds after it, from the north, where there's only sea, something answers. He has hung up a little bell by the stargazing spot, and he can't bring himself to ring it.",
		"need": {}, "after": "ever:home", "marks": ["ever:in", "ever:hello", "ever:echo:hall", "ever:song", "ever:shawl", "ever:beds"],
		"clues": ["Ring the little bell by the stargazing spot, up behind the citadel. After dark.", "All the lamps are lit. Somebody must have lit them.", "Ask the air, wherever it's the shape of somebody.", "Four lines have got out of their books in the library.", "The great loom wants 3 Moon Silk and 6 Cloud Thread, and three ends of the lights.", "Say good night to the girls: a candle by each bed.", "It's the evening of the ball."],
		"prereq": ["bell_mended"], "sets": ["ever_heard"], "gives": {"star_ore": 4, "moon_dye": 3}, "coins": 150,
		"board": true, "repeatable": false,
		"thanks": "A school. With no roof. ...Of course it hasn't got a roof. Nineteen years I've apologised to people for keeping these hours, and there was a whole school. Do they need an astronomer? No. No, I expect they were all astronomers. Would you tell me about the ceiling again? The one with no ceiling?",
	},
	"orin_song": {
		"type": "side", "giver": "orin", "title": "One of Them Stopped",
		"summary": "Orin has watched the same small star for nineteen years. It twinkles. On the night that you came home it stopped, he says, all at once, as you do when you think that you've heard your name. He'd like to know what it's listening for.",
		"need": {}, "after": "long_song", "marks": ["verse:cloudmere", "verse:moonwell", "verse:road", "verse:hollowhearth", "verse:abbey", "verse:pearlhaven", "verse:lake", "song_whole"],
		"clues": ["You've one verse, from the night school. Tansy hums something when she's folding, up at Cloudmere.", "There'll be one in Moonwell. Ask at the ovens: Oma Bramble.", "Moira rode with the Lantern Caravan for a season. She'll have theirs.", "They'd have had one down the old mine. Ask Garrick.", "Elowen has the one from the abbey.", "Marlow was a day's row from Pearlhaven, once.", "Somebody used to hum on the citadel steps at four o'clock. Ask the mayor.", "The last verse.", "It wants somewhere high, and a clear night, after eight: the abbey on Frostpeak, by the railing that looks at the town."],
		"prereq": ["star_home"], "sets": ["long_heard"], "gives": {"star_ore": 8, "moon_silk": 4}, "coins": 300,
		"board": true, "repeatable": false,
		"thanks": "I was on the plaza. I know. I don't sing. I sang. ...I had the telescope out, and I didn't look through it once. Nineteen years of looking up, and they came down, and one of them put its nose in my scarf. I've had to begin a new page. It's headed 'Neighbours'.",
	},
	"vesper_book": {
		"type": "side", "giver": "vesper", "title": "A Line in the Ledger",
		"summary": "Moonwell is awake, and mended, and rather quiet about it. Vesper has started a new book for the town. The first page is blank. He says that a town grows when its makers do, and he'd like you to go first.",
		"need": {}, "after": "town:rank2", "marks": ["town:first"],
		"clues": ["There's a book on a stand outside the Guild Hall. Put something in it.", "One place is a start. A few more, and people will begin to notice."],
		"prereq": ["chapter_8"], "sets": ["town_begun"], "gives": {"copper_leaf": 6}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "Blooming. That's what they've started calling us, in the post. I looked it up, to be sure that it was a compliment. ...There's a letter come, as well, from a place that I'd thought was only a story. It's from an engineer. She wants to know whether we'd mind if a machine was pretty.",
	},
	"amabel_bird": {
		"type": "side", "giver": "amabel", "title": "Forty-One Parts",
		"summary": "Amabel Quince has nine trunks, and eight of them are springs. She'd like to begin with something small, so that if it goes wrong it goes wrong quietly. It's a bird. It doesn't do anything. She keeps on saying so, and looking to see if you mind.",
		"need": {}, "after": "town:birds", "marks": ["bird:made", "town:birds"],
		"clues": ["4 Copper Leaf, 3 Moon Silk and 8 Moon Glass, on her drawing table. It's on the terrace, by the hat shop.", "Wind it up, and let it go.", "Amabel wasn't looking. She'll say that she was."],
		"prereq": ["town:amabel"], "sets": ["town:birds_told"], "gives": {"wind_charm": 2}, "coins": 180,
		"board": true, "repeatable": false,
		"thanks": "I had my hands over my eyes. ...It flew? It FLEW. It didn't crash or report anything to anybody? Where I'm from, they'd have asked me what it's for. I had an answer ready. I had a card with it written on. And nobody here's asked! Pim only asked what it's called. ...I hadn't thought. Can it be called Tuesday?",
	},
	"amabel_tram": {
		"type": "side", "giver": "amabel", "title": "No Front, and No Back",
		"summary": "In the white city, where Amabel grew up, the trams have got a front and a back, and it matters a great deal which end you get in at. She drew one without, when she was nineteen. She's had the drawing in her sleeve ever since. Oma Bramble's knees have never once been up to the overlook, and it's given Amabel an idea.",
		"need": {}, "after": "town:tram", "marks": ["tram:made", "tram:tie0", "tram:tie1", "tram:tie2"],
		"clues": ["8 Copper Leaf, 8 Moon Silk, 4 Glowing Lanterns and 6 Starmetal, on her drawing table.", "Tie the ribbon on by the plaza. It's on the grass, below the inn.", "Tie it at the overlook, by the Guild Hall, where the knees don't go.", "And by the old cable car, north of the walls.", "Tell Amabel that it holds."],
		"prereq": ["town:birds_told", "town:rank3"], "sets": ["town:tram_told"], "gives": {"moon_silk": 4}, "coins": 320,
		"board": true, "repeatable": false,
		"thanks": "She went ROUND. Oma Bramble. She went round four times, and she wouldn't get out, and she said that she'd never seen the roof of her own bakery, and that it wanted sweeping. ...Nobody asked which end was the good end. I stood there waiting for it. I'd been waiting for it for ten years, I think. And they just got in, and budged up.",
	},
	"amabel_dock": {
		"type": "side", "giver": "amabel", "title": "What Would You Take Up There?",
		"summary": "Amabel has asked for a place to moor something. She won't say what. She's pinned up sheets of paper about the town, with a question at the top, and she goes past them quickly with her eyes shut. She'd like you to read them to her. She'd like you to read them first, by yourself, in case.",
		"need": {}, "after": "town:dock", "marks": ["dock:made", "dock:paper0", "dock:paper1", "dock:paper2", "dock:hers"],
		"clues": ["10 Timber Frames, 10 Starmetal, 8 Stormglass and 3 Moonsilver, on her drawing table.", "There's a sheet by the door of the bakery.", "There's one by the observatory.", "And one at the south gate.", "There's a sheet on her own table that's been folded up very small.", "Amabel ought to hear them."],
		"prereq": ["town:tram_told", "town:rank4"], "sets": ["town:dock_told"], "gives": {"aether_foam": 3}, "coins": 460,
		"board": true, "repeatable": false,
		"thanks": "You read mine. It was in my sleeve, and now it isn't. ...Did you notice? I asked them what they'd TAKE. And there isn't one of them that wrote down anything that was only for themselves. I've been working out for eleven years what it would take to hold a town up. I had it the wrong way round. I ought to have asked what a town holds up.",
	},
	"amabel_sky": {
		"type": "side", "giver": "amabel", "title": "It Isn't Heavy",
		"summary": "She was nineteen, and she drew a town. They asked her what it was for, and she said, 'It's so that people can see each other's roofs', and they laughed, and she put it in her sleeve. It's a big drawing. She's been unfolding it, a bit at a time, ever since she came. She says that there's only one part missing, and that it isn't one she can make.",
		"need": {}, "after": "high:in", "marks": ["sky:made", "town:high", "high:in"],
		"clues": ["20 Starmetal, 8 Aether Foam, 14 Stormglass, 4 Astral Elixir and 24 Elder Sap, on her drawing table.", "Come to the fountain, after dark. Everybody's coming.", "Go up and see. The tram goes there now, and so do the swans.", "Find Amabel. She may be a while saying anything."],
		"prereq": ["town:dock_told", "town:ready"], "sets": ["town:sky_told"], "gives": {"aether_foam": 4, "starmetal_ingot": 4}, "coins": 900,
		"wears": ["look:27", "wear:skirt:quince", "wear:back:quince"],
		"board": true, "repeatable": false,
		"thanks": "...Sorry. I'm all right. I only came round the corner, and there was somebody's washing up. In the sky. With pegs. ...The one before fell down because it took. It never once asked. This one only stays up if somebody waters the edge, and says good evening to it, and I lay awake thinking what if they forget. And Isolde said, 'My dear. We've been remembering the fountain for three hundred years.' ...I've made you something. I've put eleven pockets in it. Nobody ever gives one pockets.",
	},
	"rowan_cloud": {
		"type": "side", "giver": "rowan", "title": "The Wrong Way About",
		"summary": "Rowan logs what goes past the gate. For eleven evenings running there's been a cloud, out over the west, and it goes against the wind. It gets so far, and it stops, and it stands there. He's put it down as 'inconvenient'. He can't leave his post to look into it, and you've got somebody who can fly.",
		"need": {}, "after": "under:home", "marks": ["under:in", "under:hello", "under:tavren", "under:fenna", "under:asked", "under:hold", "under:box", "under:given", "under:stone:flat", "under:stone:thin", "under:stone:ring"],
		"clues": ["Call the old dragon, and fly west. Keep on going when the island stops.", "There's a tree, by the near end of it, and somebody under the tree.", "Ask Tavren about the ship.", "Ask Fenna about the ship.", "Now ask Maelis.", "Nobody's ever asked to see the front of the ship.", "Read the book, and then the lids.", "There was a leaf by the name. Take it to Maelis.", "Say good morning to the stone on the great flat tower.", "And to the one on the thin tower. The leaves are going up beside it.", "Fly through the ring in the river.", "Maelis ought to hear it."],
		"prereq": ["star_home"], "sets": ["under_heard"], "gives": {"cloud_thread": 8, "moon_silk": 4}, "coins": 260,
		"board": true, "repeatable": false,
		"thanks": "So it was looking for somebody. ...I had it down as 'inconvenient'. Eleven evenings. I'd like to put that right. Give me a moment, I want to get the spelling. There. 'Cloud, one. From the west. Expected.' I'll leave the lamp on the gate a bit later, I think. In case any more of them have got the wrong island.",
	},
	"moira_star": {
		"type": "side", "giver": "moira", "title": "One of Them",
		"summary": "There's a great chart that you've seen on a floor, and every arrow on it points at nothing. Moira sat up with the old dragon for eleven years. She says that she used to talk in her sleep, and that it was always the same place. Somebody ought to ask her.",
		"need": {}, "after": "star:home", "marks": ["star:asked", "star:in", "star:song", "star:down", "star:under", "star:empty", "star:letter", "star:sung", "star:lit"],
		"clues": ["Ask her, nicely. She's on the high ledge on Frostpeak, where she always was.", "Up. A good deal further than you'd think.", "She's remembering something. There's a light on it.", "She's remembering something else.", "One more, to the north.", "The middle of it.", "Somebody else has been here.", "Ask the air, by the ring of stones.", "There's a lamp, right up at the top.", "There's only one way down."],
		"prereq": ["chapter_8", "ever_home"], "sets": ["star_heard"], "gives": {"star_ore": 6, "cloud_thread": 6}, "coins": 200,
		"board": true, "repeatable": false,
		"thanks": "So that's what it was. Eleven years, I held her paw and told her that it was only a dream. ...She let you see it. She never let me. No, I'm not hurt, my love. I'd have cried, and she can't bear it. Sit down here. Tell me what colour it was.",
	},
	"sorrel_stillroom": {
		"type": "side", "giver": "sorrel", "title": "Behind the Good Jars",
		"summary": "There's a draught in the apothecary, and it comes from the tall shelf of jars by the side wall. Sorrel doesn't open that one. It was her teacher's. She'd rather that somebody else put a hand in.",
		"need": {}, "after": "still:home", "marks": ["still:in", "still:hello", "still:up", "still:stag", "still:green", "still:rue_told", "still:met"],
		"clues": ["Reach in behind the good jars, on the side wall of the apothecary.", "Somebody is keeping supper warm.", "The herbs are asleep, and each of them wants something different.", "There's a snowdrift by the north wall that breathes.", "The spring runs where the stag runs.",
			"One bit of white is left, by the thyme.", "Tell Sorrel who's in there.", "Kettle, basin, brush."],
		"prereq": ["chapter_3"], "sets": ["still_heard"], "gives": {"glowcap_salve": 4, "moonbloom": 2}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "I go on Sundays. She's got opinions about my shelves. ...I've had a nineteen-year-old headache, and I didn't know that it was a headache. I thought that it was just what my head was like. Here. Don't say anything. I'm perfectly all right. That's what's so odd.",
	},
	"garrick_lamps": {
		"type": "side", "giver": "garrick", "title": "The Curly Bit",
		"summary": "Garrick would like to make a lamp bracket again, the way he did at sixteen, with the curl that holds no weight. He needs four Copper Leaf. Copperbloom grows in Hollowhearth, and an Ember Hearth beats it flat.",
		"need": {"copper_leaf": 4}, "prereq": ["hollow_met"], "sets": ["copper_lamp"], "wears": ["decor:copper_lamp"],
		"board": true, "repeatable": false,
		"thanks": "Hold that end. ...There. It doesn't do anything, the curl. It's just nice. I'd forgotten that I liked that. Hang it by your door, so I can see it from the road.",
	},
	"fennick_music_box": {
		"type": "side", "giver": "fennick", "title": "It Sings Back",
		"summary": "Fennick has an idea for a box that remembers tunes. He's had it four times today. It needs a Singing Lens, from the Echo Crystal by the still water in Hollowhearth.",
		"need": {"singing_lens": 1}, "prereq": ["hollow_met"], "sets": ["music_box"], "wears": ["decor:music_box"],
		"board": true, "repeatable": false,
		"thanks": "It's DOING it! I hummed at it, and it hummed BACK, and it was BETTER than me! It's yours! Take it before I put wheels on it!",
	},
	"odile_moonsilver": {
		"type": "side", "giver": "odile", "title": "Something for the Evening",
		"summary": "Odile has drawn a diadem that nobody could afford and nothing could be made from. Then somebody showed her Moonsilver. Two bars, she says, and an evening without interruptions.",
		"need": {"moonsilver_bar": 2}, "prereq": ["hollow_met"], "sets": ["moonsilver_hat"], "wears": ["wear:hat:moonsilver"],
		"board": true, "repeatable": false,
		"thanks": "Stand still. No, stand as you like. ...There. I wouldn't change a thing, and I've been trying to for a full minute. Wear it to something important. Wear it to buy bread.",
	},
	"fennick_cable_car": {
		"type": "side", "giver": "fennick", "title": "The Sunday Cable",
		"summary": "The cable car up Frostpeak came off its wheel years ago. Fennick is sure it only wants eight planks, something to drink and some encouragement.",
		"need": {"plank": 8, "moon_potion": 2},
		"prereq": [],
		"sets": ["cable_fixed"],
		"board": true, "repeatable": false,
		"thanks": "It MOVED! Up! AND down! In that order! The lower station's up behind the fields. Sit on the bench side, the other side's all view!",
	},
}

## Main quests are auto-accepted once their prerequisite flag is set, so the player never has to
## hunt for a board entry to keep the story moving.
var accepted: Dictionary = {}    # quest id -> true
var followed := ""               # the request whose giver she is being shown the way to
var delivered: Dictionary = {}   # quest id -> times handed in


func _ready() -> void:
	Factory.storage_changed.connect(_on_storage_changed)
	StoryState.changed.connect(_on_story_changed)
	sync()


func _on_storage_changed(_totals: Dictionary) -> void:
	sync()


func _on_story_changed() -> void:
	sync()


func quest(id: String) -> Dictionary:
	return QUESTS[id]


func prereqs_met(id: String) -> bool:
	for flag in QUESTS[id].get("prereq", []):
		if not StoryState.has_flag(flag):
			return false
	return true


func is_repeatable(id: String) -> bool:
	return bool(QUESTS[id].get("repeatable", false))


func is_completed(id: String) -> bool:
	return delivered.get(id, 0) > 0 and not is_repeatable(id)


func is_active(id: String) -> bool:
	return accepted.has(id) and not is_completed(id)


func can_deliver(id: String) -> bool:
	return is_active(id) and Factory.bag_missing(QUESTS[id].need).is_empty() and (not QUESTS[id].has("after") or StoryState.has_flag(QUESTS[id].after))


## What there is to go on so far, for a request that is looked for rather than gathered.
func clue(id: String) -> String:
	if id == Supper.ID:
		return Supper.clue()
	var clues: Array = QUESTS[id].get("clues", [])
	var got: int = QUESTS[id].marks.filter(StoryState.has_flag).size() if QUESTS[id].has("marks") else Admiral.found()
	return clues[mini(got, clues.size() - 1)] if not clues.is_empty() else ""


## Auto-accept main quests whose prerequisite flags are set.
func sync() -> void:
	var dirty := false
	for id in QUESTS:
		var q: Dictionary = QUESTS[id]
		if q.type == "main" and not accepted.has(id) and not is_completed(id) and prereqs_met(id):
			accepted[id] = true
			dirty = true
	if dirty:
		changed.emit()


func accept(id: String) -> bool:
	if not QUESTS.has(id) or accepted.has(id) or not prereqs_met(id) or is_completed(id):
		return false
	accepted[id] = true
	followed = id
	changed.emit()
	return true


## Hands a quest in: pays its requirement from the bag, sets flags, grants friendship.
func deliver(id: String) -> bool:
	if not can_deliver(id):
		return false
	var q: Dictionary = QUESTS[id]
	Factory.spend(q.need)
	for item: String in q.get("gives", {}):
		Factory.add_items(item, q.gives[item])
	for ware: String in q.get("wears", []):
		Shops.owned[ware] = true
	if q.has("coins"):
		Shops.coins += int(q.coins)
		Shops.changed.emit()
	delivered[id] = delivered.get(id, 0) + 1
	if followed == id:
		followed = ""
	if not is_repeatable(id):
		accepted.erase(id)
	for flag in q.get("sets", []):
		StoryState.set_flag(flag)
	var giver: String = q.giver
	if is_repeatable(id):
		Town.warm(giver, 2)
	else:
		Town.befriend(giver)
	changed.emit()
	return true


func delivery_line(id: String) -> String:
	return QUESTS[id].get("thanks", "Thank you, apprentice.")


## The quest a townsfolk can take off your hands right now, or "".
func deliverable_for(npc: String) -> String:
	for id in QUESTS:
		if QUESTS[id].giver == npc and can_deliver(id):
			return id
	return ""


## Quest markers above heads: "!" = can hand in, "?" = open board request for them.
func npc_marker(npc: String) -> String:
	if deliverable_for(npc) != "" or not Chapter.lines_for(npc).is_empty() or Stories.due(npc):
		return "!"
	for id in QUESTS:
		var q: Dictionary = QUESTS[id]
		if q.giver == npc and q.get("board", false) and not accepted.has(id) and not is_completed(id) and prereqs_met(id):
			return "?"
	return ""


func board_offers() -> Array[String]:
	var out: Array[String] = []
	for id in QUESTS:
		var q: Dictionary = QUESTS[id]
		if not q.get("board", false):
			continue
		if not accepted.has(id) and not is_completed(id) and prereqs_met(id):
			out.append(id)
	return out


func active() -> Array[String]:
	var out: Array[String] = []
	for id in QUESTS:
		if is_active(id):
			out.append(id)
	return out


## The things that have to be fetched before `item` can be made: itself, if it's fetched.
static func raw_of(item: String) -> Array[String]:
	var out: Array[String] = []
	var look: Array[String] = [item]
	var seen := {}
	while not look.is_empty():
		var id: String = look.pop_front()
		if seen.has(id):
			continue
		seen[id] = true
		var how := Factory.recipe_for(id)
		if how == "":
			out.append(id)
		else:
			for part: String in Factory.RECIPES[how]["in"]:
				look.append(part)
	return out


## Has anybody asked her for one of these, just now?
func wants(item: String) -> bool:
	return Chapter.current().get("need", {}).has(item) or active().any(func(id: String) -> bool: return QUESTS[id].get("need", {}).has(item))


## What somebody is waiting for and the bag is short of, and everything that goes into making it.
func wanted_items() -> Array[String]:
	var out: Array[String] = []
	var ask: Array[Dictionary] = [Chapter.current().get("need", {})]
	for id in active():
		ask.append(QUESTS[id].get("need", {}))
	var look: Array[String] = []
	for need in ask:
		for item: String in need:
			if int(Factory.totals.get(item, 0)) < int(need[item]):
				look.append(item)
	while not look.is_empty():
		var item: String = look.pop_front()
		if item in out:
			continue
		out.append(item)
		var how := Factory.recipe_for(item)
		if how != "":
			for id: String in Factory.RECIPES[how]["in"]:
				look.append(id)
	return out


var looking_for := ""         # a thing she has asked the notebook to show her the way to


func progress_text(id: String) -> String:
	var parts := []
	for item in QUESTS[id].need:
		parts.append("%d/%d %s" % [Factory.totals.get(item, 0), QUESTS[id].need[item], Factory.ITEMS[item].name])
	return ", ".join(parts) if not parts.is_empty() else clue(id)


func npc_name(npc: String) -> String:
	return Town.NPCS[npc].name if Town.NPCS.has(npc) else npc


## One line for the HUD: the next main objective, or the gate hint once the arc is done.
func next_objective() -> String:
	if not StoryState.has_flag("first_potion_brewed"):
		return "Objective: Brew 1 Moon Potion (gather Moonpetal -> Cauldron -> Chest)."
	for id in QUESTS:
		var q: Dictionary = QUESTS[id]
		if q.type != "main":
			continue
		if is_completed(id):
			continue
		if not prereqs_met(id):
			continue
		if is_active(id):
			return "Objective: %s — bring %s to %s." % [q.title, progress_text(id), npc_name(q.giver)]
	var more := Onward.next()
	if not more.is_empty():
		return "%s: %s." % [more.say, Town.whereabouts(more.who)]
	return "Nobody is waiting for anything. The day is yours."


func to_save() -> Dictionary:
	return {"accepted": accepted.duplicate(), "delivered": delivered.duplicate(), "followed": followed}


func from_save(data: Dictionary) -> void:
	accepted = {}
	delivered = {}
	Onward.put_off = {}
	Onward.picked = ""
	for id in data.get("accepted", {}):
		if QUESTS.has(id):
			accepted[id] = true
	for id in data.get("delivered", {}):
		if QUESTS.has(id):
			delivered[id] = int(data.delivered[id])
	followed = data.get("followed", "") if accepted.has(data.get("followed", "")) else ""
	sync()
	changed.emit()
