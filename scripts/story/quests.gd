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
	},
	"vesper_fountain": {
		"type": "town_project", "giver": "vesper", "title": "Moonwell Fountain",
		"summary": "The fountain on the plaza has been dry for eleven years, and nobody knows why. Vesper would like you to find out what happened to the water.",
		"need": {}, "after": "fount:home", "marks": Waterway.STAGES,
		"clues": ["Listen to the fountain on the plaza, or ask people in town why it stopped",
			"Follow the blue stones east from the fountain. Listen at every lid with a moon on it",
			"Look for the place where the water turns away, at the terrace wall",
			"Put your hands on the sleeping stone to warm it up",
			"Walk back to the fountain together with the water"],
		"prereq": ["pim_delivery_done"],
		"sets": ["fountain_fixed"],
		"board": true, "repeatable": false,
		"thanks": "I had a line ready for this. I've had it ready for nine years. ...It's gone.",
	},
	"barnaby_soup": {
		"type": "side", "giver": "barnaby", "title": "Soup on the Step",
		"summary": "Every evening Barnaby leaves a bowl of soup on the step of the apothecary, and walks away without knocking. He and Sorrel haven't spoken for years. Find out why.",
		"need": {}, "after": "sup:home", "clues": [],
		"prereq": ["fountain_fixed"], "sets": ["soup_done"], "gives": {"honey": 4}, "coins": 60,
		"board": false, "repeatable": false,
		"thanks": "She's coming Sundays. ...She's bringing her own salt. And Fennick's going to make one for every bench round that fountain, and I've ordered them, all four, with money, and he wouldn't let go of my hand. Here. It isn't much. You carried it further than I'd managed.",
	},
	"odile_blue_hem": {
		"type": "side", "giver": "odile", "title": "The One at the Back",
		"summary": "Odile needs 2 Moon Potions to dye a dress blue. She says that it's for a customer.",
		"need": {}, "parts": {"moon_potion": 2}, "after": "tale:odile:own",
		"prereq": ["pim_delivery_done"], "sets": ["odile_hem_done"], "gives": {"moon_dye": 2}, "coins": 40,
		"board": true, "repeatable": false,
	},
	"marlow_unsigned": {
		"type": "side", "giver": "marlow", "title": "No Name on the Parcel",
		"summary": "Marlow needs 5 Moon Potions to send away on the evening boat. He isn't asking anybody to pay for them, and that isn't like him.",
		"need": {}, "parts": {"moon_potion": 5}, "after": "tale:marlow:home",
		"prereq": ["chapter_1"], "sets": ["marlow_crate_done"], "gives": {"glass_jar": 3}, "coins": 80,
		"board": true, "repeatable": false,
	},
	"wren_lost_colour": {
		"type": "side", "giver": "wren", "title": "What Colour Was It?",
		"summary": "Wren is looking for one special colour, and she has dyed forty ribbons without finding it. She needs 2 Sweet Elixir to try again.",
		"need": {}, "parts": {"sweet_elixir": 2}, "after": "tale:wren:home",
		"prereq": ["chapter_2"], "sets": ["wren_hat_done"], "gives": {"rose_dye": 1, "gold_dye": 1}, "coins": 60,
		"board": true, "repeatable": false,
	},
	"juniper_facing": {
		"type": "side", "giver": "juniper", "title": "Facing the Path",
		"summary": "Juniper would like you to plant 6 Moonpetals in the gaps in her flower bed. Please plant them facing the path, she says.",
		"need": {}, "parts": {"moonpetal": 6}, "after": "tale:juniper:home",
		"prereq": ["fountain_fixed"], "sets": ["juniper_garden_done"], "gives": {"honey": 3}, "coins": 40,
		"board": true, "repeatable": false,
	},
	"marlow_lost_goods": {
		"type": "side", "giver": "marlow", "title": "What the Sea Kept",
		"summary": "Marlow lost five crates when his boat sank. They're in the drowned town beside Pearlhaven, in the sea to the south-west. He says that it's all in the past, but he'd like them back.",
		"need": {}, "parts": {"lost_goods": 5}, "after": "tale:sea:told",
		"prereq": ["boat_chest"],
		"sets": ["marlow_goods_done"],
		"gives": {"rose_dye": 1, "gold_dye": 1}, "coins": 120,
		"board": true, "repeatable": false,
	},
	"wren_pearl_hat": {
		"type": "side", "giver": "wren", "title": "A Hat for the Tide",
		"summary": "Wren keeps on dreaming about a hat under the sea, and she wants to make it. She needs 3 Moon Pearls and 1 Moon Silk. You can dive for pearls in Starfall Lake and around the island.",
		"need": {}, "parts": {"moon_pearl": 3, "moon_silk": 1}, "after": "tale:wren:crowned",
		"prereq": ["reef_found"],
		"sets": ["pearl_hat"],
		"wears": ["wear:hat:pearl"],
		"board": true, "repeatable": false,
	},
	"pippa_admiral": {
		"type": "side", "giver": "pippa", "title": "The Admiral",
		"summary": "Pippa and Tobin are playing hide-and-seek with a fish in Starfall Lake. He's called the Admiral, and he wears a hat. They can't find him, because he hides at the bottom.",
		"need": {}, "after": "admiral_5",
		"clues": ["Dive at the old arch, on the desert side of the lake", "His bubbles go toward the little island in the lake. Look under the island",
			"He swam north. Look by the clam at the north end of the lake", "He swam toward Moonwell. Look by the arch on that side of the lake", "One more time! Look in the place where you found him first"],
		"prereq": ["pim_delivery_done"],
		"sets": ["admiral_done"],
		"gives": {"star_biscuit": 3, "starshard": 1}, "coins": 60,
		"board": true, "repeatable": false,
		"thanks": "You found him FIVE TIMES? Tobin! TOBIN! She found him five times! ...Tobin says that means it's the Admiral's turn to count. He can only count to two. We'll be hiding for AGES. Here, this is our whole treasure. You can have the shiny one.",
	},
	"garrick_below": {
		"type": "side", "giver": "garrick", "title": "The Warm Dark",
		"summary": "Garrick has opened the old mine again. He's sure that he heard something alive at the bottom. Go all the way down and find out what it is.",
		"need": {}, "after": "hollow_done", "marks": ["hollow_boulder", "hollow_bridge", "hollow_gate", "hollow_water", "hollow_stubborn", "chapter_5"],
		"clues": ["A boulder blocks the way, with pale green caps growing on it. It might like some more of them", "The road is broken in two. Put a lamp in the niche, and turn the two lenses",
			"The round door is humming a tune. Play it on the five bells. The frogs in the marsh know it, too", "Listen by the still water. One of the stones answers you. Go to that one",
			"Something very big is asleep on the road. Wake it gently: first sparks, then walls, then warmth", "The lift doesn't go to the bottom yet. Go on with the main story until you've put your hand on the crystal on the east ridge", "Go to the bottom of the mine and put your hand on the warm wall"],
		"prereq": ["hollow_met"],
		"sets": ["garrick_heard"],
		"gives": {"moonsilver_bar": 1}, "coins": 80,
		"board": false, "repeatable": false,
		"thanks": "All the way down. ...And it was only asleep. I thought so. I've thought so for eleven years, and never said it to a soul who'd been. Sit down a bit. You don't have to tell me the rest of it. I can see it.",
	},
	"odile_mirror": {
		"type": "side", "giver": "odile", "title": "The Glass That Runs Late",
		"summary": "There's a mirror at Thimble & Thread that shows a different room, where it's always evening. It frightens Odile. She'd like you to look into it.",
		"need": {}, "after": "mere:home", "marks": ["mere:seen", "mere:mended", "mere:ribbon", "mere:music", "mere:letters", "mere:dress", "mere:sat", "mere:dance"],
		"clues": ["Look into the tall glass on the right-hand wall at Thimble & Thread.", "Mend the crack in the mirror with 2 Glass Lenses, 4 Moon Dew and 1 Moon Silk", "Step through the glass, and follow the lamps.", "Go on following the lamps over the water",
			"Follow the last light, out on the water", "There's a light on inside the huge dress. Go in", "She's in the middle of the water. Go to her, and sit down with her", "Take the ribbon to Isolde", "Go back through the mirror"],
		"prereq": ["chapter_4"], "sets": ["mirror_heard"], "gives": {"moon_silk": 3}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "My aunt made that dress. She made it for a girl who never came to fetch it, and she'd never let anybody sell it, and she never would say why. …Pink, you say. With the ribbon. Oh, I'm going to have to sit down. No, I'm not crying, I'm measuring.",
	},
	"orin_bell": {
		"type": "side", "giver": "orin", "title": "An Answer at Six",
		"summary": "Every evening the school bell rings, and nine seconds later another bell answers it from the north. But there's only sea there. Orin would like you to find out who's ringing.",
		"need": {}, "after": "ever:home", "marks": ["ever:in", "ever:hello", "ever:echo:hall", "ever:song", "ever:shawl", "ever:beds"],
		"clues": ["Ring the little bell by the stargazing spot, behind the citadel. It has to be dark", "All the lamps are lit. Find out who lights them", "Look for places where the air has the shape of a person, and listen there", "Four lines have escaped from the books in the library. Catch them", "The great loom needs 3 Moon Silk, 6 Cloud Thread, and three ends of the northern lights", "Light a candle next to each bed", "Go to the ball"],
		"prereq": ["bell_mended"], "sets": ["ever_heard"], "gives": {"star_ore": 4, "moon_dye": 3}, "coins": 150,
		"board": true, "repeatable": false,
		"thanks": "A school. With no roof. ...Of course it hasn't got a roof. Nineteen years I've apologised to people for keeping these hours, and there was a whole school. Do they need an astronomer? No. No, I expect they were all astronomers. Would you tell me about the ceiling again? The one with no ceiling?",
	},
	"orin_song": {
		"type": "side", "giver": "orin", "title": "One of Them Stopped",
		"summary": "Orin has watched one small star for nineteen years. On the night that you came home, it stopped twinkling. It looks as if it's listening for something. Find out what.",
		"need": {}, "after": "long_song", "marks": ["verse:cloudmere", "verse:moonwell", "verse:road", "verse:hollowhearth", "verse:abbey", "verse:pearlhaven", "verse:lake", "song_whole"],
		"clues": ["You know one verse, from the night school. Ask Tansy at Cloudmere for another one", "Ask Oma Bramble at the bakery in Moonwell for her verse", "Ask Moira for the verse of the Lantern Caravan", "Ask Garrick for the miners' verse", "Ask Elowen at the abbey for her verse", "Ask Marlow for the verse from Pearlhaven", "Ask Isolde for the verse that she used to hum", "Find the last verse", "Sing the whole song at the abbey on Frostpeak, by the railing. The night has to be clear, after eight o'clock"],
		"prereq": ["star_home"], "sets": ["long_heard"], "gives": {"star_ore": 8, "moon_silk": 4}, "coins": 300,
		"board": true, "repeatable": false,
		"thanks": "I was on the plaza. I know. I don't sing. I sang. ...I had the telescope out, and I didn't look through it once. Nineteen years of looking up, and they came down, and one of them put its nose in my scarf. I've had to begin a new page. It's headed 'Neighbours'.",
	},
	"vesper_book": {
		"type": "side", "giver": "vesper", "title": "A Line in the Ledger",
		"summary": "Vesper would like Moonwell to grow, and he has started a new book of plans for it. The first page is empty. He'd like you to choose what to build first.",
		"need": {}, "after": "town:rank2", "marks": ["town:first"],
		"clues": ["Go to the book on the stand outside the Guild Hall, and choose something to build", "Build a few more things for the town, and people will begin to notice"],
		"prereq": ["chapter_4"], "sets": ["town_begun"], "gives": {"copper_leaf": 6}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "Blooming. That's what they've started calling us, in the post. I looked it up, to be sure that it was a compliment. ...There's a letter come, as well, from a place that I'd thought was only a story. It's from an engineer. She wants to know whether we'd mind if a machine was pretty.",
	},
	"amabel_bird": {
		"type": "side", "giver": "amabel", "title": "Forty-One Parts",
		"summary": "Amabel would like to build something small for the town: a mechanical bird. She's nervous about it, and she keeps on saying that it doesn't do anything useful.",
		"need": {}, "after": "town:birds", "marks": ["bird:made", "town:birds"],
		"clues": ["Bring 4 Copper Leaf, 3 Moon Silk and 8 Moon Glass to Amabel's drawing table, on the terrace by the hat shop", "Wind up the bird and let it fly", "Tell Amabel how it went"],
		"prereq": ["town:amabel"], "sets": ["town:birds_told"], "gives": {"wind_charm": 2}, "coins": 180,
		"board": true, "repeatable": false,
		"thanks": "I had my hands over my eyes. ...It flew? It FLEW. It didn't crash or report anything to anybody? Where I'm from, they'd have asked me what it's for. I had an answer ready. I had a card with it written on. And nobody here's asked! Pim only asked what it's called. ...I hadn't thought. Can it be called Tuesday?",
	},
	"amabel_tram": {
		"type": "side", "giver": "amabel", "title": "No Front, and No Back",
		"summary": "Amabel wants to build a tram that looks the same at both ends, so that nobody can get in at the wrong end. It would take Oma Bramble up to the overlook, because the climb hurts her knees.",
		"need": {}, "after": "town:tram", "marks": ["tram:made", "tram:tie0", "tram:tie1", "tram:tie2"],
		"clues": ["Bring 8 Copper Leaf, 8 Moon Silk, 4 Glowing Lanterns and 6 Starmetal to Amabel's drawing table", "Tie the ribbon to the post by the plaza, on the grass below the inn", "Tie the ribbon at the overlook, by the Guild Hall", "Tie the ribbon by the old cable car, north of the walls", "Tell Amabel that the ribbon holds"],
		"prereq": ["town:birds_told", "town:rank3"], "sets": ["town:tram_told"], "gives": {"moon_silk": 4}, "coins": 320,
		"board": true, "repeatable": false,
		"thanks": "She went ROUND. Oma Bramble. She went round four times, and she wouldn't get out, and she said that she'd never seen the roof of her own bakery, and that it wanted sweeping. ...Nobody asked which end was the good end. I stood there waiting for it. I'd been waiting for it for ten years, I think. And they just got in, and budged up.",
	},
	"amabel_dock": {
		"type": "side", "giver": "amabel", "title": "What Would You Take Up There?",
		"summary": "Amabel wants to build a dock, and she won't say what it's for. She has put up sheets of paper around the town with a question on them. Read what people wrote.",
		"need": {}, "after": "town:dock", "marks": ["dock:made", "dock:paper0", "dock:paper1", "dock:paper2", "dock:hers"],
		"clues": ["Bring 10 Timber Frames, 10 Starmetal, 8 Stormglass and 3 Moonsilver to Amabel's drawing table", "Read the sheet of paper by the door of the bakery", "Read the sheet by the observatory", "Read the sheet at the south gate", "Read the small folded paper on Amabel's own table", "Tell Amabel what people wrote"],
		"prereq": ["town:tram_told", "town:rank4"], "sets": ["town:dock_told"], "gives": {"aether_foam": 3}, "coins": 460,
		"board": true, "repeatable": false,
		"thanks": "You read mine. It was in my sleeve, and now it isn't. ...Did you notice? I asked them what they'd TAKE. And there isn't one of them that wrote down anything that was only for themselves. I've been working out for ten years what it would take to hold a town up. I had it the wrong way round. I ought to have asked what a town holds up.",
	},
	"amabel_sky": {
		"type": "side", "giver": "amabel", "title": "It Isn't Heavy",
		"summary": "When Amabel was twenty she drew a town in the sky, so that people could see each other's roofs. Everybody laughed at it. Now she wants to build it here, and she needs your help.",
		"need": {}, "after": "high:in", "marks": ["sky:made", "town:high", "high:in"],
		"clues": ["Bring 20 Starmetal, 8 Aether Foam, 14 Stormglass, 4 Astral Elixir and 24 Elder Sap to Amabel's drawing table", "Come to the fountain after dark. Everybody will be there", "Go up and see the new town. You can take the tram", "Find Amabel up there and talk to her"],
		"prereq": ["town:dock_told", "town:ready"], "sets": ["town:sky_told"], "gives": {"aether_foam": 4, "starmetal_ingot": 4}, "coins": 900,
		"wears": ["look:27", "wear:skirt:quince", "wear:back:quince"],
		"board": true, "repeatable": false,
		"thanks": "...Sorry. I'm all right. I only came round the corner, and there was somebody's washing up. In the sky. With pegs. ...The one before fell down because it took. It never once asked. This one only stays up if somebody waters the edge, and says good evening to it, and I lay awake thinking what if they forget. And Isolde said, 'My dear. We've been remembering the fountain for three hundred years.' ...I've made you something. I've put a dozen pockets in it. Nobody ever gives one pockets.",
	},
	"rowan_cloud": {
		"type": "side", "giver": "rowan", "title": "The Wrong Way About",
		"summary": "For twelve evenings a cloud has come from the west, against the wind, and stopped in the same place. Rowan can't leave the gate. He'd like you to fly out and find out where it comes from.",
		"need": {}, "after": "under:home", "marks": ["under:in", "under:hello", "under:tavren", "under:fenna", "under:asked", "under:worked", "under:hold", "under:box", "under:given", "under:stone:flat", "under:stone:thin", "under:stone:ring"],
		"clues": ["Call the old dragon, and fly west until you see another island", "Talk to the woman under the tree, at the near end of the island", "Ask Tavren about the ship.", "Ask Fenna about the ship.", "Ask Maelis about the ship", "Look at the wheel, the lamp and the horn on the ship. Then say what you think happened, at the door to the front", "Go and look at the front of the ship", "Read the book in the ship, and then what's written on the lids", "Take the leaf that you found by the name to Maelis", "Say good morning to the stone on the wide flat tower", "Say good morning to the stone on the thin tower", "Fly through the ring in the river.", "Tell Maelis what you found"],
		"prereq": ["chapter_8"], "sets": ["under_heard"], "gives": {"cloud_thread": 8, "moon_silk": 4}, "coins": 260,
		"board": true, "repeatable": false,
		"thanks": "So it was looking for somebody. ...I had it down as 'inconvenient'. Twelve evenings. I'd like to put that right. Give me a moment, I want to get the spelling. There. 'Cloud, one. From the west. Expected.' I'll leave the lamp on the gate a bit later, I think. In case any more of them have got the wrong island.",
	},
	"moira_star": {
		"type": "side", "giver": "moira", "title": "One of Them",
		"summary": "The old dragon talked in her sleep for eleven years, and it was always about the same place. Moira thinks that somebody should ask her about it.",
		"need": {}, "after": "star:home", "marks": ["star:asked", "star:in", "star:song", "star:down", "star:under", "star:empty", "star:letter", "star:sung", "star:lit"],
		"clues": ["Talk to the old dragon. She's on the high ledge on Frostpeak", "Fly up, much higher than you've ever been", "The dragon remembers something here. Go to the light", "She remembers something else. Go to the next light", "There's one more light, to the north", "Go to the middle of the island", "Somebody else has been here. Look around", "Listen by the ring of stones", "Go to the lamp at the very top", "Jump down, back to Moonwell"],
		"prereq": ["chapter_8", "ever_home"], "sets": ["star_heard"], "gives": {"star_ore": 6, "cloud_thread": 6}, "coins": 200,
		"board": true, "repeatable": false,
		"thanks": "So that's what it was. Eleven years, I sat beside her and told her that it was only a dream. ...She let you see it. She never let me. No, I'm not hurt, my love. I'd have cried, and she can't bear it. Sit down here. Tell me what colour it was.",
	},
	"sorrel_stillroom": {
		"type": "side", "giver": "sorrel", "title": "Behind the Good Jars",
		"summary": "A cold wind is coming out of a cupboard in the apothecary. It belonged to Sorrel's teacher, and Sorrel doesn't want to open it herself.",
		"need": {}, "after": "still:home", "marks": ["still:in", "still:hello", "still:up", "still:stag", "still:green", "still:rue_told", "still:met"],
		"clues": ["Reach in behind the jars, on the side wall of the apothecary", "Somebody is cooking supper in there. Talk to her", "Wake the sleeping herbs. Each of them needs something different", "There's a snowdrift by the north wall, and it's breathing. Go and look", "Ride the stag. The spring comes wherever it runs",
			"One patch of snow is left, by the thyme. Go there", "Tell Sorrel who you met in the cupboard", "Put the kettle on, fill the basin, and brush her hair"],
		"prereq": ["chapter_3"], "sets": ["still_heard"], "gives": {"glowcap_salve": 4, "moonbloom": 2}, "coins": 120,
		"board": true, "repeatable": false,
		"thanks": "I go on Sundays. She's got opinions about my shelves. ...I've had a fifteen-year-old headache, and I didn't know that it was a headache. I thought that it was just what my head was like. Here. Don't say anything. I'm perfectly all right. That's what's so odd.",
	},
	"garrick_lamps": {
		"type": "side", "giver": "garrick", "title": "The Curly Bit",
		"summary": "Garrick wants to make a lamp bracket with a curl on it, the way he did when he was sixteen. He needs 4 Copper Leaf. Copperbloom grows in Hollowhearth, and an Ember Hearth turns it into Copper Leaf.",
		"need": {}, "parts": {"copper_leaf": 4}, "after": "tale:garrick:home", "prereq": ["hollow_met"], "sets": ["copper_lamp"], "wears": ["decor:copper_lamp"],
		"board": true, "repeatable": false,
	},
	"fennick_music_box": {
		"type": "side", "giver": "fennick", "title": "It Sings Back",
		"summary": "Fennick wants to build a box that remembers tunes. He needs a Singing Lens. Look by the still water in Hollowhearth for the Echo Crystal.",
		"need": {}, "parts": {"singing_lens": 1}, "after": "tale:fennick:home", "prereq": ["hollow_met"], "sets": ["music_box"], "wears": ["decor:music_box"],
		"board": true, "repeatable": false,
	},
	"odile_moonsilver": {
		"type": "side", "giver": "odile", "title": "Something for the Evening",
		"summary": "Odile has designed a beautiful hat that nobody could ever pay for. She needs 2 Moonsilver bars to make it.",
		"need": {}, "parts": {"moonsilver_bar": 2}, "after": "tale:odile:crowned", "prereq": ["hollow_met"], "sets": ["moonsilver_hat"], "wears": ["wear:hat:moonsilver"],
		"board": true, "repeatable": false,
	},
	"fennick_cable_car": {
		"type": "side", "giver": "fennick", "title": "The Sunday Cable",
		"summary": "The cable car up Frostpeak hasn't run for years. Fennick says that he can mend it with 8 planks and something to drink.",
		"need": {}, "parts": {"plank": 8, "moon_potion": 2}, "after": "tale:cable:home",
		"prereq": [],
		"sets": ["cable_fixed"],
		"board": true, "repeatable": false,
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
	if Errands.TALES.has(id):
		return Errands.clue(id)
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


## What somebody is waiting for her to bring, now.
func need_of(id: String) -> Dictionary:
	return Errands.need(id) if Errands.TALES.has(id) else QUESTS[id].need


## What is asked for by a place and not by a person: [known from, until, what].
const PLACES := [
	["told:boulder", "hollow_boulder", {"glowcap_salve": 1}],
	["mere:seen", "mere:mended", {"glass_lens": 2, "moon_dew": 4, "moon_silk": 1}],
	["ever:in", "ever:warp", {"moon_silk": 3, "cloud_thread": 6}],
	["still:in", "still:sage", {"glowcap_salve": 2, "dew_tonic": 2}],
	["bell_silver", "bell_mended", {"moonsilver_bar": 4}],
]


## Everything that's asked of her just now, by anybody or anything.
func asked() -> Array[Dictionary]:
	var out: Array[Dictionary] = [Chapter.current().get("need", {})]
	for id in active():
		out.append(need_of(id))
	for place: Array in PLACES:
		if StoryState.has_flag(place[0]) and not StoryState.has_flag(place[1]):
			out.append(place[2])
	return out


## Has anybody asked her for one of these just now, or for something that's made with it?
func wants(item: String) -> bool:
	var seen := {}
	return asked().any(func(need: Dictionary) -> bool: return need.keys().any(_leads_to.bind(item, seen)))


func _leads_to(made: String, item: String, seen: Dictionary) -> bool:
	if made == item:
		return true
	if seen.has(made):
		return false
	seen[made] = true
	var how := Factory.recipe_for(made)
	return how != "" and Factory.RECIPES[how]["in"].keys().any(_leads_to.bind(item, seen))


## What somebody is waiting for and the bag is short of, and everything that goes into making it.
func wanted_items() -> Array[String]:
	var out: Array[String] = []
	var look: Array[String] = []
	for need in asked():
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
	looking_for = ""
	for id in data.get("accepted", {}):
		if QUESTS.has(id):
			accepted[id] = true
	for id in data.get("delivered", {}):
		if QUESTS.has(id):
			delivered[id] = int(data.delivered[id])
	followed = data.get("followed", "") if accepted.has(data.get("followed", "")) else ""
	sync()
	changed.emit()
