extends Node
## Moonwell's shops: what each one sells and buys, the witch's coins and everything she has bought.
## Pure data and state; the counter is shop_panel.gd.
##
## Wares are "kind:id". "item" goes in the bag. "decor", "wear", "look" and "dyes" are bought once and
## then stay in the build catalog or the wardrobe. "serve" happens there and then. "map" marks a
## keeper's secret on the world map.

signal changed
signal served(kind: String)
signal wished                   # the well has granted another wish

const START_COINS := 40
const FRESH := 20            # of one thing a shop pays in full for each day; after that, half
const WELL := "well"         # the Wishing Well: anything goes down it, and it gives wishes for it
const PEDLAR := "stall"      # Marlow's barrow: buys anything, for a little less
const PEDLAR_SHARE := 0.75
const LIGHT_FEET := 1.25     # how much faster she walks after something hot
const LIGHT_HOURS := 6.0

const LIST := {
	"cafe": {"name": "Moonbean Cafe", "keeper": "pim", "cloth": "5f9a92",
		"says": ["The cocoa's hot. You'll feel it in your feet!", "Sit anywhere. The chairs like company."],
		"away": "Gone to look at the oven! Coins in the cup, please.",
		"sells": [["serve:cocoa", 6, 1], ["item:petal_tea", 9, 1], ["item:honey", 22, 6], ["decor:tea_set", 45, 1], ["decor:parasol", 90, 1]],
		"buys": ["sweet_elixir", "honey", "faerie_cordial", "sugar_crystal", "spring_water"]},
	"bakery": {"name": "Bramble Bakery", "keeper": "bramble", "cloth": "d98a72",
		"says": ["Everything's still warm. Take two, you're thin.", "Don't poke the loaves. They remember."],
		"away": "Retired. Back in ten minutes. Leave coins, wipe feet.",
		"sells": [["item:moonberry_bun", 8, 1], ["item:honey_cake", 14, 1], ["item:star_biscuit", 10, 2], ["decor:cake_stand", 50, 1], ["decor:bread_oven", 140, 1]],
		"buys": ["honey", "sugar_crystal", "sea_salt", "wood", "ember_coal", "wheat", "flour", "egg", "milk", "butter", "pumpkin"]},
	"tailor": {"name": "Thimble & Thread", "keeper": "odile", "cloth": "c9749a",
		"says": ["Touch the cloth. Go on. That's what it's for.", "I dyed these at dusk, when nobody could stop me."],
		"away": "At a fitting. Coins in the thimble. The big one.",
		"sells": [["item:cloud_thread", 32, 5], ["item:cloud_cloth", 62, 4], ["item:moon_silk", 60, 2], ["dyes:sunset", 80, 1], ["dyes:lagoon", 80, 1],
			["look:18", 120, 1], ["look:19", 120, 1], ["look:20", 120, 1], ["decor:dress_form", 75, 1], ["decor:folding_screen", 110, 1]],
		"buys": ["cloudcotton", "wool", "cloud_thread", "cloud_cloth", "moon_silk", "moon_dye", "rose_dye", "gold_dye", "tide_dye"]},
	"hats": {"name": "Pepperpot Hats", "keeper": "wren", "cloth": "8a6aa8",
		"says": ["Try it on! If it sulks, try another.", "Every one of these was somebody's idea. Mostly mine."],
		"away": "Chasing a hat. Coins in the brim of the blue one!",
		"sells": [["wear:hat:tricorn", 70, 1], ["wear:hat:acorn", 60, 1], ["wear:hat:nightcap", 60, 1], ["wear:hat:frog", 85, 1], ["decor:hat_stand", 65, 1]],
		"buys": ["moon_pearl", "blossom", "wind_charm", "cloud_cloth", "moon_dye", "moonpetal"]},
	"apothecary": {"name": "Starlight Apothecary", "keeper": "sorrel", "cloth": "6a8a62",
		"says": ["Seeds on the left, remedies on the right. Don't mix them.", "Plant them, water them with patience. They're up in a day."],
		"away": "Picking glowcaps. The jar takes coins. The jar counts.",
		"sells": [["decor:bed_moonpetal", 30, 1], ["decor:bed_sunflower", 40, 1], ["decor:bed_lavender", 40, 1], ["decor:bed_toadstool", 55, 1],
			["item:moonbloom", 34, 8], ["item:elder_sap", 34, 8], ["item:glowcap", 26, 12]],
		"buys": ["moon_potion", "glowcap_salve", "starlight_tonic", "dew_tonic", "dew_jar", "moon_dew", "astral_elixir", "glowcap", "elder_sap"]},
	"inn": {"name": "Crescent Inn", "keeper": "barnaby", "cloth": "b9704a",
		"says": ["A bed's a bed, but ours has two pillows.", "Soup's on the house. The house insists."],
		"away": "In the cellar! Coins on the bar, key on the hook.",
		"sells": [["serve:bed", 12, 1], ["decor:wood_stove", 130, 1], ["decor:bunting", 35, 1]],
		"buys": ["moon_potion", "sweet_elixir", "faerie_cordial", "plank", "glowing_lantern"]},
	"store": {"name": "Odds & Ends", "keeper": "nettie", "cloth": "5f8f9a",
		"says": ["It plays by itself on Thursdays! I didn't sell you that.", "If it ticks, that's normal. If it stops ticking, that's also normal."],
		"away": "Out buying a lamp from a man. Coins in the boot!",
		"sells": [["decor:grandfather_clock", 120, 1], ["decor:gramophone", 95, 1], ["decor:snow_globe", 40, 1], ["item:glass_jar", 28, 8], ["item:clay_brick", 48, 10]],
		"buys": ["glass_jar", "petal_residue", "sunstone", "clay", "bamboo", "aether_foam"]},
	"books": {"name": "Quill & Candle", "keeper": "thessaly", "cloth": "7a5a8a",
		"says": ["Please buy something heavy. The shelf is tired.", "There are five of these maps. I don't know who drew them. I'd like to."],
		"away": "Reading. Do not interrupt. Coins under the paperweight.",
		"sells": [["map:secret", 45, 1], ["decor:writing_desk", 110, 1], ["decor:globe", 85, 1], ["item:moon_dye", 40, 3]],
		"buys": ["glowing_lantern", "glass_lens", "moon_dye", "moon_silk"]},
	"lab": {"name": "Copper Kettle Lab", "keeper": "fennick", "cloth": "8a7a5a",
		"says": ["Mind the blue one. It isn't hot, it's just rude.", "Everything here works! Some of it on purpose!"],
		"away": "Fetching a bucket. Coins in the OTHER bucket.",
		"sells": [["decor:orrery", 160, 1], ["decor:bubble_lamp", 60, 1], ["item:glass_lens", 54, 3], ["item:starmetal_ingot", 52, 1], ["item:ember_coal", 26, 10]],
		"buys": ["quartz", "moon_glass", "glass_lens", "starmetal_ingot", "aether_dust", "aether_mote", "star_ore"]},
	"guild": {"name": "Guild Hall", "keeper": "vesper", "cloth": "5a4a8a",
		"says": ["The guild pays fairly and on the day.", "Good timber speaks for itself. I only do the paperwork."],
		"away": "At the board. The strongbox takes coins. It does not give change.",
		"sells": [["decor:guild_banner", 70, 1], ["decor:guild_lamp", 100, 1], ["item:plank", 42, 10], ["item:timber_frame", 52, 5], ["item:stone", 20, 10]],
		"buys": ["plank", "timber_frame", "clay_brick", "stone", "starmetal_ingot"]},
	"stall": {"name": "Marlow's Barrow", "keeper": "marlow", "cloth": "d9a441",
		"says": ["If you can lift it, I can sell it.", "Everything has a buyer. Today it's me."],
		"away": "",
		"sells": [["item:bamboo", 26, 10], ["item:blossom", 26, 10], ["item:bog_peat", 26, 10], ["item:sea_salt", 26, 10], ["item:sunstone", 30, 8], ["item:frost_crystal", 30, 8]],
		"buys": []},
	"well": {"name": "The Wishing Well", "keeper": "", "cloth": "5f6fc0",
		"says": ["You hear it land. A long way down, something says thank you.", "It isn't greedy. It's only very deep."],
		"away": "",
		"sells": [["decor:star_tree", 4, 1], ["decor:moon_arch", 6, 1], ["decor:star_fountain", 8, 1], ["decor:gold_cauldron", 5, 1], ["decor:comet_lamp", 4, 1], ["decor:moon_swing", 6, 1],
			["wear:hat:halo", 5, 1], ["wear:hat:crescent", 5, 1], ["dyes:aurora", 4, 1], ["item:starshard", 6, 1], ["item:golden_sprout", 10, 1]],
		"buys": []},
}

## What a thing is worth in coins.
const WORTH := {
	"moonpetal": 1, "sugar_crystal": 1, "wood": 1, "stone": 1, "quartz": 1, "glowcap": 1, "spring_water": 1, "clay": 1, "honey": 2, "cloudcotton": 1, "aether_mote": 3,
	"frost_crystal": 2, "ember_coal": 1, "sunstone": 2, "moonbloom": 2, "bamboo": 1, "blossom": 1, "bog_peat": 1, "sea_salt": 1, "elder_sap": 2, "star_ore": 4,
	"moon_potion": 3, "sweet_elixir": 3, "starlight_tonic": 10, "faerie_cordial": 8, "glowcap_salve": 5, "moon_dew": 4, "dew_tonic": 7, "dew_jar": 6, "aether_foam": 28, "astral_elixir": 32,
	"moon_glass": 4, "glass_lens": 9, "glass_jar": 2, "plank": 2, "timber_frame": 6, "clay_brick": 3, "glowing_lantern": 15, "cloud_thread": 3, "cloud_cloth": 8, "moon_silk": 15,
	"moon_dye": 6, "wind_charm": 16, "moon_pearl": 18, "tideglass": 2, "rose_dye": 5, "gold_dye": 5, "tide_dye": 5, "petal_residue": 1, "stormglass": 6, "storm_lamp": 24, "copperbloom": 2, "moonsilver": 4, "echo_crystal": 8, "copper_leaf": 7, "moonsilver_bar": 18, "singing_lens": 30, "starmetal_ingot": 26, "aether_dust": 48,
	"lavender": 1, "sunflower": 1, "rose": 2, "snowdrop": 2, "sea_thrift": 1, "forget_me_not": 1, "poppy": 1,
	"wheat": 1, "cabbage": 1, "moonroot": 1, "pumpkin": 1, "egg": 1, "milk": 1, "goat_milk": 1, "wool": 1, "flour": 2, "butter": 5, "cheese": 6, "bread": 7,
	"petal_tea": 4, "moonberry_bun": 4, "honey_cake": 13, "roast_pumpkin": 9, "moonroot_soup": 6, "cheese_omelette": 11, "honey_toast": 12, "cabbage_rolls": 11, "star_biscuit": 2,
}
const SERVICES := {
	"cocoa": ["Hot cocoa", "Drink it here. Light feet for six hours"],
	"bed": ["A bed for the night", "Sleep through to six in the morning"],
}
const DYES := {"sunset": ["Sunset dyes", "Seven warm colours for the wardrobe"], "lagoon": ["Lagoon dyes", "Seven cool colours for the wardrobe"], "aurora": ["Aurora dyes", "Seven colours from the far north sky"]}

## What nobody sells: made for the witch once she has done something -> what the wardrobe says until then.
const EARNED := {"wear:top:every": "It isn't sewn yet", "wear:hat:pearl": "Wren would make it, for Moon Pearls", "wear:hat:moonsilver": "Odile would make it, for Moonsilver", "decor:copper_lamp": "Garrick would make it, for Copper Leaf", "decor:music_box": "Fennick would make it, for a Singing Lens",
	"look:21": "It's waiting for somebody", "look:22": "It has to be grown", "wear:skirt:bloom": "It has to be grown", "wear:back:shawl": "It's made of something that isn't sold", "wear:skirt:dusk": "There's a peg with it on, somewhere very far north", "look:23": "There's a peg with it on, somewhere very far north", "look:24": "It's hanging over somebody's saddle", "wear:skirt:rider": "It's hanging over somebody's saddle", "wear:back:rider": "It's hanging over somebody's saddle",
	"look:25": "It hasn't come down yet", "wear:skirt:fall": "It hasn't come down yet", "wear:back:fall": "It hasn't come down yet", "look:26": "It grows a long way west", "wear:skirt:leaf": "It grows a long way west", "wear:back:feather": "Nobody sells those", "look:27": "It's still a drawing", "wear:skirt:quince": "It's still a drawing", "wear:back:quince": "They're still being folded", "decor:ever_hearth": "It takes a Hearthgem, and those are only ever given", "decor:fish_frame": "For whoever fills the fish board in the castle library", "decor:flower_frame": "For whoever fills the flower board in the castle library", "decor:stone_rack": "For whoever fills the case of the lands in the castle library", "decor:toy_duck": "For whoever fills the case of old things in the castle library", "decor:moira_bench": "It was already in your house when you moved in"}

var coins := START_COINS
var wishes := 0
var granted := 0                # wishes the well has given, ever
var thrown := 0                 # what has gone down it toward the next
var owned: Dictionary = {}      # "kind:id" -> true
var maps: Array[String] = []    # keepers' secrets marked by Thessaly's maps
var light_until := 0.0          # Town.minutes when her feet are ordinary again
var _sold: Dictionary = {}      # "shop|item" -> how many today
var _sold_day := 0


func _ready() -> void:
	Factory.thrown.connect(func(item: String): _throw(item, 1))


## What the next wish wants thrown in, in coins' worth. Each wants a little more than the last.
func next_wish() -> int:
	return mini(40 + granted * 15, 1200)


func _throw(item: String, n: int) -> void:
	thrown += int(WORTH.get(item, 1)) * n
	var before := wishes
	while thrown >= next_wish():
		thrown -= next_wish()
		wishes += 1
		granted += 1
	if wishes != before:
		wished.emit()
	changed.emit()


## What there is to pay with at a counter.
func purse(shop: String) -> int:
	return wishes if shop == WELL else coins


## The shop somebody is minding right now, or "".
func minding(npc: String) -> String:
	var place: String = Town.scheduled(npc)[0]
	for shop: String in LIST:
		if LIST[shop].keeper == npc and (place in ["counter:" + shop, "front:" + shop] or (shop == PEDLAR and place.begins_with("stall:"))):
			return shop
	return ""


## Where a pattern, hat, look or dye is sold, or "" for what everybody has from the start.
func seller(ware: String) -> String:
	for shop: String in LIST:
		for offer: Array in LIST[shop].sells:
			if offer[0] == ware:
				return shop
	return ""


func has(ware: String) -> bool:
	return owned.has(ware) or (seller(ware) == "" and not EARNED.has(ware))


static func once(ware: String) -> bool:
	return ware.get_slice(":", 0) in ["decor", "wear", "look", "dyes"]


func next_map() -> String:
	for id: String in Secrets.ALL:
		if not id in maps and not Secrets.solved.has(id):
			return id
	return ""


## Why an offer can't be bought, or "".
func refusal(offer: Array, shop := "") -> String:
	if once(offer[0]) and owned.has(offer[0]):
		return "Yours"
	if offer[0] == "map:secret" and next_map() == "":
		return "None left"
	return "" if purse(shop) >= int(offer[1]) else "Too dear"


func buy(shop: String, i: int) -> bool:
	var offer: Array = LIST[shop].sells[i]
	if refusal(offer, shop) != "":
		return false
	if shop == WELL:
		wishes -= int(offer[1])
	else:
		coins -= int(offer[1])
	var id: String = offer[0].get_slice(":", 1)
	match offer[0].get_slice(":", 0):
		"item":
			Factory.add_items(id, offer[2])
		"map":
			maps.append(next_map())
		"serve":
			if id == "cocoa":
				light_until = Town.minutes + LIGHT_HOURS * 60.0
			served.emit(id)
		_:
			owned[offer[0]] = true
	changed.emit()
	return true


func light_footed() -> bool:
	return Town.minutes < light_until


func buys(shop: String, item: String) -> bool:
	return WORTH.has(item) and (shop in [PEDLAR, WELL] or item in LIST[shop].buys)


func _sold_today(shop: String, item: String) -> int:
	return int(_sold.get("%s|%s" % [shop, item], 0)) if _sold_day == Town.day() else 0


## How many more a shop takes at the full price today.
func fresh_left(shop: String, item: String) -> int:
	return maxi(FRESH + Township.room(shop) - _sold_today(shop, item), 0) if shop != WELL else 1 << 30


## What the next one brings; `full` for the price before the shop has had its fill.
func price(shop: String, item: String, full := false) -> int:
	var each := maxi(int(WORTH[item] * (PEDLAR_SHARE if shop == PEDLAR else 1.0)), 1)
	return each if full or fresh_left(shop, item) > 0 else maxi(each / 2, 1)


func value(shop: String, item: String, n: int) -> int:
	var first := mini(n, fresh_left(shop, item))
	var each := price(shop, item, true)
	return first * each + (n - first) * maxi(each / 2, 1)


## Sells up to `n` of something from the bag; returns the coins it brought.
func sell(shop: String, item: String, n: int) -> int:
	n = mini(n, int(Factory.totals.get(item, 0)))
	if n <= 0 or not buys(shop, item):
		return 0
	var got := value(shop, item, n)
	if shop == WELL:
		Factory.spend({item: n})
		_throw(item, n)
		return got
	if _sold_day != Town.day():
		_sold = {}
		_sold_day = Town.day()
	_sold["%s|%s" % [shop, item]] = _sold_today(shop, item) + n
	coins += got
	Factory.spend({item: n})
	changed.emit()
	return got


func to_save() -> Dictionary:
	return {"wishes": wishes, "granted": granted, "thrown": thrown, "coins": coins, "owned": owned.keys(), "maps": maps.duplicate(), "light_until": light_until, "sold": _sold.duplicate(), "sold_day": _sold_day}


func from_save(data: Dictionary) -> void:
	coins = int(data.get("coins", START_COINS))
	wishes = int(data.get("wishes", 0))
	granted = int(data.get("granted", 0))
	thrown = int(data.get("thrown", 0))
	owned = {}
	for ware in data.get("owned", []):
		if seller(ware) != "" or EARNED.has(ware):
			owned[ware] = true
	maps.clear()
	for id in data.get("maps", []):
		if Secrets.ALL.has(id):
			maps.append(id)
	light_until = float(data.get("light_until", 0.0))
	_sold = {}
	for key in data.get("sold", {}):
		_sold[key] = int(data.sold[key])
	_sold_day = int(data.get("sold_day", 0))
	changed.emit()
