class_name Moments
extends CanvasLayer
## The first time of things. Each is a seal in the journal, pressed when it has happened and never asked for: no
## numbers to reach for its own sake, nothing given for it, nothing that can be missed for good. What hasn't happened
## yet is an empty ring with a hint; what would give a story away isn't there at all until it has been lived through.
## Which there are, and on which day, is in StoryState.moments; the page is in quest_ui.gd.

const GROUPS := [["Hearth", Color("c4553f")], ["Far and near", Color("4f86a8")], ["Company", Color("cf6a8d")], ["Moonwell", Color("8a6bbd")]]
## id -> [group, name, picture, what she writes, the hint ("" keeps it a secret)]
const ALL := {
	"home": [0, "A plot of my own", "chimney", "A whole square of grass with my name on it. I walked round the edge twice, to be sure that it went all the way.", "There's a plot in Moonwell that nobody has walked round yet"],
	"potion": [0, "The first potion", "item_moon_potion", "It was the right colour. I looked at it for so long that it went cold, and then I looked at it a bit more.", "Something ought to come out of that cauldron"],
	"by_hand": [0, "With my own two hands", "item_wind_charm", "No kettle, no ribbon, no wheel. I asked it nicely and it turned into something else.", "Not everything needs a machine. The page about things knows how"],
	"workshop": [0, "It hums by itself", "ribbon", "I went to have my tea, and when I came back there was more of it than there had been. Nobody was even looking.", "Ten machines would make a proper hum"],
	"works": [0, "A hundred things turning", "comet_carousel", "I can hear it from the path now. It sounds like a very large cat.", ""],
	"door": [0, "A door that shuts", "wall_door_arch", "Walls, and a door in them. I went in and out of it a dozen times.", "Walls, and something to hang a door in"],
	"cosy": [0, "Where things go", "decor_armchair", "I moved the chair back to where it was to begin with. That's how one knows that it's a home.", "It's very empty, for a room. Ten things would do it"],
	"supper": [0, "Cooked for somebody", "decor_bread_oven", "It isn't the soup. I had thought that it was the soup.", "Oma Bramble's table is wide enough for two"],
	"walk": [1, "Over the first hill", "waystone", "The path goes on after the last house. I don't know why that surprised me.", "The path goes on, after the last house"],
	"everywhere": [1, "All round the island", "copy", "Snow and sand and ash and bamboo, all in the same pair of boots.", "There's a corner of the island that hasn't seen your hat"],
	"swim": [1, "In at the deep end", "item_tideglass", "It holds you up. You only have to stop arguing with it.", "The lake isn't only for looking at"],
	"shard": [1, "Something in the grass", "item_starshard", "It was only lying there, being a star. I looked round to see if anybody had dropped it.", "Now and then something glints, off the path"],
	"notebook": [1, "The blue notebook", "decor_books", "Seven pages, and the wind had had every one of them. They go together now. So do some other things.", "Pages from a blue notebook, wherever the wind got to"],
	"keeper": [1, "Slow enough", "item_sunstone", "Somebody hid that for a person who wouldn't hurry. And then I came along and didn't hurry.", "Some places only open for somebody who waits"],
	"keepers": [1, "All five of them", "item_starmetal_ingot", "They never met me. They knew just how long I'd sit there, though.", ""],
	"pearlhaven": [1, "Over the sea", "raft_dock", "You can smell the salt before you can see it. I'd been told, but nobody tells you properly.", ""],
	"cloudmere": [1, "Back up there", "item_cloudcotton", "The stairs are smaller than they were. I put my feet in the same places.", ""],
	"highbloom": [1, "Up to the star", "moonrail_station", "I looked down, and there was the whole of it, with its lamps on. Mine is the one by the gate.", ""],
	"cat": [2, "She has a name", "decor_rug", "I tried four. She came for one of them. I don't think that I had much to do with it.", "Somebody small and soft hasn't been called anything yet"],
	"asked": [2, "Somebody asked me", "decor_signboard", "They needed a thing and I had it. It's a very good feeling, walking away with empty hands.", "There's a board, and people do put things on it"],
	"friend": [2, "They looked up", "item_honey_cake", "They were busy, and they looked up, and it was me, and they were pleased. I saw it.", "Somebody in town would like to be asked how they are"],
	"close": [2, "The good chair", "decor_chair", "There's a chair that they keep things on, and they moved the things. I shan't forget that.", "It takes a while to be given the good chair"],
	"told": [2, "Trusted with it", "decor_tea_set", "They told me something that they don't tell. I only held it for them. That was all it wanted.", "People do say more, once they've known you a bit"],
	"small": [2, "It isn't afraid now", "gloom_button", "I sat down, and I didn't do anything, and it came and sat by me and didn't do anything either.", "Something small in the grove is afraid. It wants somebody to go softly"],
	"dance": [2, "The whole square, dancing", "decor_bunting", "I don't know the steps. It turned out that nobody knew the steps.", "On a festival night there's always room for one more in the ring"],
	"together": [2, "All at once", "item_glowing_lantern", "I went round to every one of them. And then nobody gave the word, and we all did it.", "On a festival night there's something that wants everybody, and somebody to begin it"],
	"picture": [2, "To keep", "decor_painting", "It's a bit crooked. So was the evening. I like it crooked.", "Some light won't be there tomorrow. There's a camera: K"],
	"letter": [2, "News from the road", "decor_mailbox", "I read it standing by the box, and then I sat down on the step and read it again.", "The caravan goes round the bend, but it does write"],
	"ribbon": [2, "The ribbon", "item_moon_ribbon", "I had practised it. I got the first word right.", ""],
	"wedding": [2, "Everybody came", "item_rose", "Everybody came. Everybody. I kept looking round to see who was crying and it was me.", ""],
	"stall": [3, "The stall by the gate", "decor_market_cart", "I'd made it, and put it out, and somebody had wanted it. There was a note in the box, too.", "There's an old sheet over something, by the gate"],
	"gate": [3, "It opened", "decor_moon_arch", "I had the key in my hand for so long that it had gone warm. Or it was warm already.", ""],
	"told_all": [3, "Good evening", "item_promise_lantern", "I haven't got a word for it. I put the kettle on. There were more cups than there used to be.", ""],
	"came_home": [3, "Somebody's window", "decor_candle", "There's a light in a house that wasn't there. They've hung the washing out already.", ""],
	"the_lane": [3, "The whole of the lane", "loom", "I went up it after dark and counted the windows. I needn't have counted. I just wanted to.", ""],
	"glad": [3, "Glad of us", "giving_bowl", "It's not a thing that one can see. The ground's warmer. Juniper has taken her shoes off.", ""],
	"counted": [3, "What holds it up", "decor_table", "A loaf, a hinge, a key, a coat with no name in it. I had wondered what held the town up. It was all on the one table.", "Twice a year there's a long table out in the square"],
	"rails": [3, "Down where it's quiet", "moonrail_post", "All those years in the dark, and it only wanted somebody to ask it to go.", ""],
	"mended": [3, "Mended", "decor_mirror", "You can't see the join. I know where it is, though, and I'm fond of it.", ""],
	"song": [3, "The long song", "decor_music_box", "It has so many verses. I'm in one of them. I hadn't expected that.", ""],
	"last_table": [3, "A place laid", "decor_table", "We ate too much, and nobody wanted to be the first to get up. So nobody did.", ""],
}
const EVERY := 1.6

var main: Node
var fresh: Array[String] = []       # not looked at in the journal yet
var _wait := 0.0
var _waiting: Array[String] = []    # to be shown, when she isn't busy
var _slip: Control


func _ready() -> void:
	layer = 2
	Factory.hand_made.connect(func(_items: Dictionary): keep("by_hand"))


static func day_of(id: String) -> int:
	return int(StoryState.moments.get(id, -1))


static func has(id: String) -> bool:
	return StoryState.moments.has(id)


## Whether it has happened, as far as anything can tell by looking.
static func happened(id: String) -> bool:
	match id:
		"home": return StoryState.has_flag("been_home")
		"potion": return StoryState.has_flag("first_potion_brewed")
		"workshop": return Factory.machines.size() >= 10
		"works": return Factory.machines.size() >= 100
		"door": return Structures.pieces.size() >= 12 and Structures.pieces.values().any(func(p: Dictionary) -> bool: return str(p.type).begins_with("wall_door"))
		"cosy": return Decor.items.size() >= 10
		"supper": return Dishes.ALL.keys().any(func(dish: String) -> bool: return Dishes.flag(dish, "eaten"))
		"walk": return Biomes.LIST.keys().any(func(b: String) -> bool: return StoryState.has_flag("been_" + b))
		"everywhere": return Biomes.LIST.keys().all(func(b: String) -> bool: return StoryState.has_flag("been_" + b))
		"swim": return StoryState.has_flag("knows_swim")
		"shard": return Finds.count("starshard", true) > 0
		"notebook": return Finds.count("diary_page", true) >= 7
		"keeper": return not Secrets.taken.is_empty()
		"keepers": return Secrets.taken.size() >= Secrets.ALL.size()
		"pearlhaven": return StoryState.has_flag("been_reef")
		"cloudmere": return StoryState.has_flag("school_in")
		"highbloom": return StoryState.has_flag("town:high")
		"cat": return StoryState.cat_name != ""
		"asked": return Quests.delivered.keys().any(func(q: String) -> bool: return Quests.QUESTS.has(q) and Quests.QUESTS[q].type != "main")
		"friend": return Town.friendship.values().any(func(h: int) -> bool: return h >= 1)
		"close": return Town.friendship.values().any(func(h: int) -> bool: return h >= 5)
		"told": return Stories.met.values().any(func(n: int) -> bool: return n >= 1)
		"small": return not Gloomlings.friends.is_empty()
		"dance": return not Festival.danced.is_empty()
		"together": return not Festival.together.is_empty()
		"picture": return not Memories.photos.is_empty()
		"letter": return Letters.read > 0
		"ribbon": return not Hearts.stages.is_empty()
		"wedding": return "married" in Hearts.stages.values()
		"stall": return StoryState.has_flag("stall_sold")
		"gate": return StoryState.has_flag("gate_open")
		"told_all": return StoryState.has_flag("chapter_8")
		"came_home": return _homes() >= 1
		"the_lane": return _homes() >= 10
		"glad": return Warmth.stage() >= 3
		"counted": return CountDay.seen(0) or CountDay.seen(1)
		"rails": return StoryState.has_flag("rails_run")
		"mended": return StoryState.has_flag("mere:mended")
		"song": return StoryState.has_flag("long_song")
		"last_table": return StoryState.has_flag("sup:home")
	return false


static func _homes() -> int:
	return range(10).filter(func(n: int) -> bool: return StoryState.has_flag("lane:came:%d" % n)).size()


## [what they are, how many she has, how many there are], for everything there is to find. A ribbon and a wedding are
## nobody's business to count.
static func found() -> Array:
	var firsts := ALL.keys().filter(func(id: String) -> bool: return not id in ["ribbon", "wedding"])
	var out := [["Firsts", firsts.filter(has).size(), firsts.size()]]
	for what: Array in [["Very old things", "old_thing"], ["Starshards", "starshard"], ["Golden sprouts", "golden_sprout"], ["Moon pearls", "moon_pearl"], ["Pages of the blue notebook", "diary_page"], ["Things that somebody lost", "lost_goods"]]:
		out.append([what[0], Finds.count(what[1], true), Finds.count(what[1])])
	out.append(["Keepers' secrets", Secrets.taken.size(), Secrets.ALL.size()])
	return out


## All of it together, 0..100. It only says a hundred when it is.
static func percent() -> int:
	var have := 0
	var all := 0
	for row: Array in found():
		have += mini(row[1], row[2])
		all += row[2]
	return int(100.0 * have / all)


## Pressed into the book. A save from before there were seals gets its own without any fuss, on no particular day.
func keep(id: String, quietly := false) -> void:
	if has(id):
		return
	StoryState.moments[id] = 0 if quietly else Town.day()
	if not quietly:
		fresh.append(id)
		_waiting.append(id)


func look() -> void:
	var quietly: bool = StoryState.moments_loaded
	StoryState.moments_loaded = false
	if quietly:
		fresh.clear()
		_waiting.clear()
	for id: String in ALL:
		if not has(id) and happened(id):
			keep(id, quietly)


func _process(delta: float) -> void:
	if not main.playing:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		look()
	if not _waiting.is_empty() and _slip == null and not main.player.controls_locked and not main.build.menu_open and visible:
		_show(_waiting.pop_front())


## A slip of paper from the edge of things, and the seal comes down on it.
func _show(id: String) -> void:
	var about: Array = ALL[id]
	_slip = Control.new()
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.size = Vector2(330, 74)
	add_child(_slip)
	var room := _slip.get_viewport_rect().size
	_slip.position = Vector2(-350, room.y * 0.60)
	_slip.draw.connect(func():
		_slip.draw_style_box(UiKit.box(Color("fbf0d9"), Color(UiKit.GOLD, 0.8), 8, 1, 0.0), Rect2(Vector2.ZERO, _slip.size)))
	var name := UiKit.label(about[1], 25, Color("6b4a3e"))
	name.add_theme_font_override("font", UiKit.hand_font())
	name.position = Vector2(96, 10)
	_slip.add_child(name)
	var where := UiKit.label("Kept in your journal", 14, UiKit.INK_SOFT)
	where.position = Vector2(97, 43)
	_slip.add_child(where)
	var seal := Moments.seal(id, 62.0)
	seal.position = Vector2(18, 6)
	_slip.add_child(seal)
	Sound.play("page", -16.0)
	var tw := _slip.create_tween()
	tw.tween_property(_slip, "position:x", 14.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Moments.press(seal))
	tw.tween_interval(4.6)
	tw.tween_property(_slip, "position:x", -360.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_slip.queue_free()
		_slip = null)
	seal.modulate.a = 0.0


## Down it comes, and the wax gives a little.
static func press(seal: Control) -> void:
	seal.pivot_offset = seal.size / 2.0
	seal.modulate.a = 0.0
	seal.scale = Vector2.ONE * 1.9
	seal.rotation = -0.35
	var tw := seal.create_tween()
	tw.set_parallel()
	tw.tween_property(seal, "modulate:a", 1.0, 0.12)
	tw.tween_property(seal, "scale", Vector2.ONE * 0.92, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(seal, "rotation", 0.0, 0.20)
	tw.chain().tween_callback(Sound.play.bind("place", -14.0))
	tw.chain().tween_property(seal, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A round of wax with a picture in it; an empty ring, for what hasn't happened yet.
static func seal(id: String, size: float) -> Control:
	var about: Array = ALL[id]
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var got := has(id)
	var wax: Color = GROUPS[about[0]][1]
	var uneven := hash(id)
	c.draw.connect(func():
		var mid := Vector2(size, size) / 2.0
		var r := size * 0.46
		if not got:
			for i in 14:
				c.draw_arc(mid, r * 0.86, i * TAU / 14.0, i * TAU / 14.0 + 0.26, 5, Color(0.42, 0.29, 0.24, 0.38), 1.6, true)
			return
		var edge := PackedVector2Array()
		for i in 48:
			var a := i * TAU / 48.0
			edge.append(Vector2.from_angle(a) * r * (0.95 + 0.045 * sin(a * 5.0 + uneven % 7) + 0.03 * sin(a * 3.0 + uneven % 11)))
		var lay := func(by: Vector2, k: float, tint: Color):
			var out := PackedVector2Array()
			for p in edge:
				out.append(mid + by + p * k)
			c.draw_colored_polygon(out, tint)
			out.append(out[0])
			c.draw_polyline(out, tint, 1.2, true)
		lay.call(Vector2(0, size * 0.035), 1.02, Color(0.25, 0.1, 0.1, 0.28))
		lay.call(Vector2.ZERO, 1.0, wax.darkened(0.22))
		lay.call(Vector2(-size, -size) * 0.012, 0.95, wax)
		c.draw_arc(mid, r * 0.74, 0.0, TAU, 40, wax.darkened(0.28), 2.0, true)
		c.draw_circle(mid, r * 0.72, wax.lightened(0.16), true, -1.0, true)
		c.draw_arc(mid, r * 0.88, PI * 1.05, PI * 1.55, 14, Color(1, 1, 1, 0.45), size * 0.03, true)
		var side := r * 1.12
		var icon := UiKit._icon(about[2])
		if icon:
			c.draw_texture_rect(icon, Rect2(mid - Vector2(side, side) / 2.0, Vector2(side, side)), false))
	return c
