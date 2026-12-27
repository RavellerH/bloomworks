extends Node
## The Town Book: what the witch has put into Moonwell since the story ended, how far the town has come, and
## what it gives back of a morning. Pure data and state. TownGrowth draws it, TownBook is the panel.

signal changed
signal grown(id: String, level: int)
signal ranked(rank: int)
signal shared(coins: int, gifts: Dictionary)
signal arrived                     # the engineer, the morning after Vesper has had her letter

const TOP := 3
## Rank, from 1: [what it's called, how much fame it takes, what Vesper writes under it].
const RANKS := [
	["Lantern Town", 0, "Population, forty-one. Lamps, all lit. That's how we left it, and it's a very good place to begin."],
	["Blooming Town", 8, "People have started coming to look. I had a letter addressed to 'the pretty one, by the mountain'. It arrived."],
	["Clockwork Borough", 26, "I have been asked for a timetable. We never needed one, because nothing ever left. I've drawn a border round it."],
	["Starlit City", 52, "The word 'city' is in the ledger. I wrote it in pencil. Isolde went over it in ink."],
	["City of Two Skies", 72, "There's a second line under 'Address', now. It says, 'or directly above'."],
]
const FAME := [1, 2, 3]            # what each level is worth
const NEEDS := [1, 2, 3]           # the rank before a level may be begun
const SHARE := [3, 7, 14]          # coins of a morning, by how far a place has come
const ROOM := [0, 10, 25, 50]      # how many more of a thing a shop pays in full for, each day

## id -> name, who minds it, what it gives (from the last level on), and the three levels:
## [what it's called, what it says in the book, coins, goods].
const WORKS := {
	"bakery": {"name": "Bramble Bakery", "who": "bramble", "gift": ["moonberry_bun", 2], "levels": [
		["Honeysuckle round the door", "Oma Bramble says that it'll bring bees. She's already put out a saucer of water for them.", 60, {"plank": 12, "honey": 10}],
		["The proving clock", "A little brass flower that opens when the dough is ready. It's never been wrong. She checks it anyway.", 220, {"copper_leaf": 4, "moon_glass": 10, "clay_brick": 12}],
		["The star oven", "It bakes by starlight, saved up overnight. Whatever you're wishing for, the biscuits come out that shape.", 620, {"starmetal_ingot": 10, "stormglass": 8, "ember_coal": 30}]]},
	"cafe": {"name": "Moonbean Cafe", "who": "pim", "gift": ["petal_tea", 1], "levels": [
		["Roses on the balcony", "Pim has named all of them. The big one's called Gerald.", 60, {"plank": 12, "blossom": 10}],
		["The pouring arm", "It pours tea from the balcony into a cup on the terrace, and it hardly ever misses.", 220, {"copper_leaf": 4, "glass_jar": 10, "sweet_elixir": 12}],
		["The great teapot", "It floats over the roof and brews whatever people need. On rainy days it makes cocoa.", 620, {"starmetal_ingot": 8, "aether_foam": 4, "faerie_cordial": 10}]]},
	"tailor": {"name": "Thimble & Thread", "who": "odile", "gift": ["cloud_thread", 3], "levels": [
		["Lace along the eaves", "Odile didn't measure anything, and it fits perfectly.", 60, {"cloud_thread": 10, "plank": 8}],
		["The sewing sign", "A big golden needle sews a star over the door all day, and starts again every night.", 220, {"copper_leaf": 4, "moon_silk": 4, "moon_dye": 6}],
		["The waltz upstairs", "Three dress forms dance over the roof all day. One of them always wears the same colour as you.", 620, {"starmetal_ingot": 8, "cloud_cloth": 10, "stormglass": 6}]]},
	"hats": {"name": "Pepperpot Hats", "who": "wren", "gift": ["blossom", 6], "levels": [
		["A ribbon round the roof", "Wren measured the roof for it, just like a head for a hat.", 60, {"cloud_cloth": 4, "plank": 8}],
		["The hat that turns", "It turns to face whoever has the best hat in the street. People walk past on purpose.", 220, {"copper_leaf": 4, "moon_silk": 4, "wind_charm": 3}],
		["The hat-tree", "New hats grow on it now and then, like fruit.", 620, {"starmetal_ingot": 8, "elder_sap": 16, "cloud_cloth": 8}]]},
	"apothecary": {"name": "Starlight Apothecary", "who": "sorrel", "gift": ["glowcap_salve", 1], "levels": [
		["Herbs on every sill", "Sorrel planted them in alphabetical order. The mint is already growing over everything else.", 60, {"plank": 8, "glowcap": 14}],
		["The slow still", "It drips exactly once an hour, so people use it as a clock.", 220, {"copper_leaf": 4, "glass_jar": 12, "glowcap_salve": 8}],
		["The breathing roof", "Glass petals open when the herbs need air. It's the first roof that Sorrel has ever liked.", 620, {"starmetal_ingot": 8, "moon_glass": 24, "dew_tonic": 10}]]},
	"inn": {"name": "Crescent Inn", "who": "barnaby", "gift": ["honey", 4], "levels": [
		["Wisteria, and a bench", "There's room for two on the bench. Barnaby says that somebody always needs a rest.", 60, {"plank": 14, "clay_brick": 6}],
		["The moon that minds the door", "A crescent moon over the roof. It shines brighter when there's a bed free.", 220, {"copper_leaf": 4, "glowing_lantern": 4, "moon_dew": 8}],
		["The room at the top", "A bedroom in a glass bubble. It floats up at bedtime, so that you can see the stars, and comes down for breakfast.", 620, {"starmetal_ingot": 10, "aether_foam": 4, "moon_silk": 6}]]},
	"store": {"name": "Odds & Ends", "who": "nettie", "gift": ["starshard", 1], "levels": [
		["Everything she couldn't sell, nailed up", "It looks wonderful. Four people have already asked to buy it.", 60, {"plank": 10, "glass_jar": 6}],
		["The globe on the roof", "A giant snow globe. When it snows inside, it's about to snow in town.", 220, {"copper_leaf": 4, "moon_glass": 12, "frost_crystal": 14}],
		["The finding bell", "It rings when somebody has lost something, so that everybody helps to look.", 620, {"starmetal_ingot": 8, "echo_crystal": 6, "wind_charm": 4}]]},
	"books": {"name": "Quill & Candle", "who": "thessaly", "gift": ["moon_dye", 1], "levels": [
		["Ivy, on condition", "Thessaly allows the ivy as long as it stays outside. It keeps looking in at the window.", 60, {"plank": 10, "bamboo": 10}],
		["The reading lamp", "A big lamp on the roof, so that the whole street can read at night.", 220, {"copper_leaf": 4, "glass_lens": 6, "glowing_lantern": 3}],
		["Shelves that come to you", "The shelves fly to you when you call them. Some need to be called twice.", 620, {"starmetal_ingot": 8, "aether_foam": 3, "moon_silk": 6}]]},
	"lab": {"name": "Copper Kettle Lab", "who": "fennick", "gift": ["glass_lens", 1], "levels": [
		["Sunflowers, and a sand bucket", "The sunflowers are pretty. The bucket is for when Fennick's experiments catch fire.", 60, {"plank": 8, "sunstone": 8}],
		["The kettle with opinions", "It whistles a tune every morning at six. Fennick is very proud of it. The neighbours are less sure.", 220, {"copper_leaf": 6, "starmetal_ingot": 5, "ember_coal": 20}],
		["The bench on the roof", "It opens like a flower when the sun's out. It has two stools. Fennick used to build things only for himself.", 620, {"starmetal_ingot": 12, "stormglass": 8, "glass_lens": 10}]]},
	"guild": {"name": "Guild Hall", "who": "vesper", "gift": ["plank", 6], "levels": [
		["Window boxes, by resolution", "The guild voted for them, and everybody said yes.", 60, {"timber_frame": 6, "clay_brick": 10}],
		["The star that keeps the time", "It chimes every hour, softly, so that nobody feels late.", 220, {"copper_leaf": 6, "starmetal_ingot": 5, "echo_crystal": 3}],
		["The table of the town", "A model of the whole town on a table. If you look closely, you can find yourself in it.", 620, {"starmetal_ingot": 12, "moonsilver_bar": 3, "glowing_lantern": 8}]]},
	"observatory": {"name": "The Observatory", "who": "orin", "gift": ["star_ore", 2], "levels": [
		["Night-scented stock", "These flowers smell sweetest at night, when Orin's working.", 60, {"stone": 20, "moonbloom": 8}],
		["The rings", "Orin's whole sky, made of brass, turning over the roof. It shows where every star is.", 220, {"copper_leaf": 6, "star_ore": 14, "glass_lens": 5}],
		["The dome that blooms", "The dome opens at dusk, one petal at a time, and Orin says 'good evening' to the stars.", 620, {"starmetal_ingot": 12, "stormglass": 10, "astral_elixir": 3}]]},
	"gate": {"name": "The South Gate", "who": "rowan", "gift": ["glowing_lantern", 1], "levels": [
		["Roses over the arch", "Rowan trims the thorns every evening, so that nobody gets scratched.", 60, {"stone": 20, "plank": 8}],
		["The lamp that knows you", "It softly says your name when you come home.", 220, {"copper_leaf": 4, "storm_lamp": 2, "echo_crystal": 3}],
		["The gate of light", "It isn't there to keep anybody out. It's so that people can find their way home from far away.", 620, {"starmetal_ingot": 10, "stormglass": 8, "moonsilver_bar": 2}]]},
	"houses": {"name": "The Houses", "who": "juniper", "gift": ["moonpetal", 20], "levels": [
		["A climber for every door", "Everybody chose their own flowers, after a good look at what the neighbours had.", 90, {"plank": 20, "clay_brick": 14, "blossom": 12}],
		["Warm pipes, and little lights", "Glass pipes full of warm light keep every house cosy. The cats love them.", 300, {"copper_leaf": 8, "moon_glass": 24, "glass_jar": 12}],
		["Gardens on the roofs", "Juniper said that nobody was using the roofs. Now they have flowers, beehives and a little grass.", 780, {"starmetal_ingot": 12, "elder_sap": 20, "aether_foam": 4}]]},
	"lamps": {"name": "The Street Lamps", "who": "tobin", "gift": ["aether_mote", 3], "levels": [
		["Lamps that open", "Glass tulips. They're closed all day, and at dusk they open one after another, all the way up the hill.", 90, {"moon_glass": 16, "glowing_lantern": 4}],
		["The lights between", "Small lights float between the lamps. Tobin counts them every night.", 300, {"copper_leaf": 6, "aether_mote": 24, "moon_dew": 10}],
		["Lamplight that walks you home", "At night a light follows you home, and goes back when you've reached your door.", 780, {"starmetal_ingot": 10, "astral_elixir": 4, "storm_lamp": 3}]]},
	"market": {"name": "The Market", "who": "marlow", "gift": ["sugar_crystal", 20], "levels": [
		["Garlands on the stalls", "Marlow says that it's only good for business. But he picked every flower himself.", 90, {"plank": 16, "cloud_cloth": 6, "blossom": 10}],
		["Canopies like flowers", "They turn with the sun, so that the stalls are always in the shade.", 300, {"copper_leaf": 8, "cloud_cloth": 14, "wind_charm": 3}],
		["The fountain's sky", "A small night sky floats over the fountain, with all the real stars in it.", 780, {"starmetal_ingot": 14, "stormglass": 10, "star_ore": 24}]]},
}

var level := {}                    # id -> how far it has come, 1 to 3
var plain := {}                    # id -> true, for the ones she'd sooner see as they used to be
var paid_day := 0
var crowned := false               # the last rank is a night's work, not a sum
var _seen := 1


static func open() -> bool:
	return StoryState.has_flag("chapter_4")


func at(id: String) -> int:
	return int(level.get(id, 0))


## How far a place looks as if it has come.
func shows(id: String) -> int:
	return 0 if plain.has(id) else at(id)


func fame() -> int:
	var out := 0
	for id: String in level:
		for i in at(id):
			out += FAME[i]
	return out


## From 1 to 5.
func rank() -> int:
	var f := fame()
	var out := 1
	for i in RANKS.size():
		if f >= RANKS[i][1] and (i < RANKS.size() - 1 or crowned):
			out = i + 1
	return out


## [what she has toward the next rank, what it takes], or [] at the top.
func toward() -> Array:
	var r := rank()
	return [fame(), RANKS[r][1]] if r < RANKS.size() else []


func next(id: String) -> Array:
	return WORKS[id].levels[at(id)] if at(id) < TOP else []


## Why the next level can't be begun, or "".
func refusal(id: String) -> String:
	if at(id) >= TOP:
		return "There's nothing left to want for it"
	if rank() < NEEDS[at(id)]:
		return "When we're a %s" % RANKS[NEEDS[at(id)] - 1][0]
	var step := next(id)
	if Shops.coins < int(step[2]):
		return "%d more coins" % (int(step[2]) - Shops.coins)
	return "" if Factory.bag_missing(step[3]).is_empty() else "It wants a few more things"


func invest(id: String) -> bool:
	if not open() or refusal(id) != "":
		return false
	var step := next(id)
	Shops.coins -= int(step[2])
	Factory.spend(step[3])
	level[id] = at(id) + 1
	plain.erase(id)
	StoryState.set_flag("town:first")
	Shops.changed.emit()
	changed.emit()
	_notice()
	grown.emit(id, at(id))
	return true


func _notice() -> void:
	var r := rank()
	if fame() >= RANKS[-1][1]:
		StoryState.set_flag("town:ready")
	if r > _seen:
		_seen = r
		StoryState.set_flag("town:rank%d" % r)
		ranked.emit(r)


## The night that the second town went up.
func crown() -> void:
	crowned = true
	changed.emit()
	_notice()


func as_it_was(id: String, on: bool) -> void:
	if on:
		plain[id] = true
	else:
		plain.erase(id)
	changed.emit()


## How many more of a thing a shop is glad of in a day.
func room(shop: String) -> int:
	return ROOM[at(shop)] if WORKS.has(shop) else 0


## What comes back each morning.
func share() -> int:
	var out := 0
	for id: String in level:
		out += SHARE[at(id) - 1]
	return out


func gifts() -> Dictionary:
	var out := {}
	for id: String in level:
		if at(id) == TOP:
			var g: Array = WORKS[id].gift
			out[g[0]] = int(out.get(g[0], 0)) + int(g[1])
	return out


func _process(_delta: float) -> void:
	if level.is_empty() or Town.day() <= paid_day or Town.hour() < 6.0:
		return
	if StoryState.has_flag("town_begun") and StoryState.has_flag("chapter_8") and not StoryState.has_flag("town:amabel"):
		StoryState.set_flag("town:amabel")
		arrived.emit()
	if paid_day > 0:
		Shops.coins += share()
		for item: String in gifts():
			Factory.add_items(item, gifts()[item])
		Shops.changed.emit()
		shared.emit(share(), gifts())
	paid_day = Town.day()


func to_save() -> Dictionary:
	return {"level": level.duplicate(), "plain": plain.keys(), "paid_day": paid_day, "crowned": crowned}


func from_save(data: Dictionary) -> void:
	level = {}
	for id: String in data.get("level", {}):
		if WORKS.has(id):
			level[id] = clampi(int(data.level[id]), 1, TOP)
	plain = {}
	for id: String in data.get("plain", []):
		if level.has(id):
			plain[id] = true
	paid_day = int(data.get("paid_day", 0))
	crowned = bool(data.get("crowned", false))
	_seen = rank()
	changed.emit()
