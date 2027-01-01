class_name Visits
extends Node
## Friends at her place. Asked (while talking, or by letter from her mailbox), they come up the road and in
## at the door, sit on her chairs, look at her books, say what they think of it all, and go home before it
## gets late. Nobody minds not being asked, and there is nothing to have ready for them but a chair.

const HEARTS := TeaParty.HEARTS
const MOST := 5
const HOURS := [8.0, 19.5]           # when one can ask somebody over
const STAY := 300.0                  # minutes
const LATE := {"pippa": 18.0, "tobin": 18.0}
const BED := 21.5
const REACH := 13.0                  # metres round her bed that count as home
const STEP := 0.25
const CELLS := 128
const ELBOWS := 0.32
const HEARD := 12.0
const DOOR := 1.7                    # as near as somebody comes before they open a door
const NOWHERE := "I'd love to! Only, is there a chair? Put one out, or a sofa, and ask me again. I'll bring the talk."

## yes: asked over. hello: come in. likes: [the things they go to first, what they say about them]. bye.
const FRIENDS := {
	"pim": {"yes": "To YOUR place? Yes! I'm bringing nothing! I'm bringing a bun. I'm bringing six.", "hello": "It smells of you in here! In a nice way! Like jam and thunder!", "likes": [["bread_oven", "wood_stove", "bread", "cake_stand"], "Oh, that's a good one. May I put my hand on it? I've got my hand on it."], "bye": "I've got dough that needs talking to. This was the BEST. Same again soon?"},
	"odile": {"yes": "Darling, I thought that you'd never ask. Give me a moment to choose my coat.", "hello": "Now, don't tidy. I want to see how you really live. ...Oh, it's charming.", "likes": [["mirror", "dress_form", "vanity"], "You've put it where the light comes from the left. That's either luck or talent. I've decided on talent."], "bye": "I'm leaving while I'm still enjoying it. That's the whole secret of visiting."},
	"marlow": {"yes": "Round to yours? I'll shut up shop. Don't look so surprised, I do know how.", "hello": "So this is where you go when you go home. It suits you.", "likes": [["armchair", "sofa", "chair"], "I've sold a hundred of these, and I've never once sat in one. That was a mistake."], "bye": "I'll go the long way, I think. It's that kind of evening. Thank you."},
	"vesper": {"yes": "I should be delighted. I'll cancel nothing, because I find that I've nothing to cancel.", "hello": "What a very well-run room. I say that as the highest praise that I have.", "likes": [["writing_desk", "grandfather_clock", "clock", "bookshelf"], "Everything within reach, and nothing in rows. I must try that. I shall try it on one drawer."], "bye": "I have stayed ten minutes longer than I'd planned. I'd like it noted that I did it on purpose."},
	"wren": {"yes": "YES! Can I bring a hat? Can I bring THREE hats?", "hello": "Everything in here would look good in a HAT!", "likes": [["hat_stand"], "It's got ARMS! For hats! I could live in this corner! I'd be so quiet! I wouldn't!"], "bye": "I've left you a feather! I won't say where! Bye! BYE!"},
	"juniper": {"yes": "I'd like that. The beans can mind themselves for an afternoon. They've been asking to.", "hello": "It's a good house. Something's growing behind the wall, and it's happy.", "likes": [["plant", "hanging_plant", "bed_moonpetal", "bed_lavender", "bed_sunflower"], "You talk to this one. No, I can tell. It leans."], "bye": "The light's going home, so I will, too. Water the shy one."},
	"isolde": {"yes": "To visit! Without a ribbon to cut! My dear, I'll be there before you've put the lamps on.", "hello": "Don't get up. Nobody's to get up. I've been waiting years for that.", "likes": [["armchair", "sofa"], "A chair that one can sink into. The ones at the hall are all for sitting up straight."], "bye": "I shall tell everyone that you have a lovely home, and nobody what I had seconds of."},
	"barnaby": {"yes": "Me, a guest? Hm. I'll have to practise on the way over. Aye. I'd like that, lass.", "hello": "You've left the door on the latch and a light on. That's all there is to innkeeping, you know.", "likes": [["fireplace", "ever_hearth", "wood_stove"], "That's a well-laid fire. Somebody's shown you how, or you've a feeling for it."], "bye": "I'll be off, before I start clearing the cups. Grand, that was. Grand."},
	"sorrel": {"yes": "A house call where nobody is ill? I'll come at once, before somebody is.", "hello": "Good air. Soft light. You may go on living here. That's my professional opinion.", "likes": [["bed"], "Is it slept in? Eight hours? Seven? We'll say seven, and I'll look at the ceiling while you think."], "bye": "I feel better. I didn't know that I felt worse. Put yourself to bed on time."},
	"fennick": {"yes": "YES! Do you have anything that's BROKEN? No? I'll come ANYWAY!", "hello": "I wiped my feet! Twice! I think I've wiped off a bit of the SOLE!", "likes": [["orrery", "gramophone", "grandfather_clock", "music_box", "clock"], "It goes ROUND! And there's a tooth on that wheel that's doing it for LOVE, because it doesn't need to!"], "bye": "I haven't blown up ANYTHING! Tell people! Tell Vesper!"},
	"thessaly": {"yes": "I should be so glad. I'll bring one book. ...I'll bring one bag of books.", "hello": "One learns a person by their shelves. Forgive me if I go straight to them.", "likes": [["bookshelf"], "You've put the sad one next to the funny one. That was kindly done. They'll be good for one another."], "bye": "I'll stop here, at the end of a chapter. It's the only polite place."},
	"orin": {"yes": "By daylight? I'm a little out of practice with daylight. But yes. Gladly.", "hello": "You can see the sky from the door. I'd hoped that you could.", "likes": [["orrery", "star_tree", "moon_ornament", "moon_arch"], "It's very nearly right, you know. It wants one more star, and I wouldn't dream of saying where."], "bye": "They'll be coming out soon, and they do like somebody to be there. Thank you for the daylight."},
	"nettie": {"yes": "Ooh! A look round somebody's HOUSE! It's my favourite thing in the world! Give me a tick!", "hello": "Look at it all! It's all been CHOSEN! You can tell!", "likes": [["gramophone", "snow_globe", "grandfather_clock", "vase"], "I know this one! I know it! It was behind a wardrobe for nine years! Look how WELL it's doing!"], "bye": "I've counted my gloves, and I've got one more than I came with! It's been that sort of day!"},
	"zahra": {"yes": "You open your door to me? Then I bring salt, for luck, and a story, for the lamp.", "hello": "Peace on this roof, and on whoever sweeps under it.", "likes": [["fireplace", "ever_hearth", "candle", "sofa"], "In a tent, one says it with rugs. You say it with this. It's the same word: stay."], "bye": "I go first, so that you can say you wished I'd stayed. That's how it's done with friends."},
	"kito": {"yes": "Your place? I've been leaving a gap for it on the map! I'll bring the pencil!", "hello": "So this is what's inside the little square that I drew. I'd drawn it far too small.", "likes": [["globe", "painting"], "That's my coast! That bay's in the wrong place, though. No, leave it. I'd like to go there."], "bye": "I'm off. It's all right, I know the way back now. I've drawn it."},
	"lumi": {"yes": "Yes, yes, YES! What's the echo like? Never mind! I'll bring my own!", "hello": "La! ...Oh, it's a warm one! Your walls have got such a nice voice!", "likes": [["gramophone", "music_box"], "You've got MUSIC in the house! In a BOX! You can have it with your TOAST!"], "bye": "I'll sing you down the path! You stay there and hear it get small!"},
	"amabel": {"yes": "Oh! Socially? I mean, yes. I'd like to very much. Should I bring a ruler? I'll leave the ruler.", "hello": "It's all standing up so nicely. I'm sorry. It's only that I notice it. It really is, though.", "likes": [["bookshelf", "table", "writing_desk"], "Look at that joint. No nails. It's only two pieces of wood that have agreed about something."], "bye": "I didn't measure anything. I'd like you to know that. I guessed one thing, and it was the ceiling."},
	"moira": {"yes": "Come home with you for a bit? You needn't ask, love. ...No. Do ask. I like being asked.", "hello": "Look what you've made of it. Oh, look what you've made.", "likes": [["bed"], "A proper quilt, and it's been made up in the morning. I used to lie awake wondering who was telling you to."], "bye": "I'm only over the bridge now. It's the loveliest thing to be able to say. Goodnight, my love."},
	"bramble": {"yes": "Hm. What have you got to sit on? I'll see for myself. Go on. I'm coming.", "hello": "It's clean. I looked. Don't tell anybody that I looked.", "likes": [["wood_stove", "bread_oven"], "This wants blackleading. ...No. It doesn't. You've done it. Well, I'll be blowed."], "bye": "My knees say that it's time. I say that it isn't. The knees generally win. It was nice. There."},
	"garrick": {"yes": "Aye. All right. ...I'll wash my hands.", "hello": "Mind the doorframe. That was for me, not for you.", "likes": [["fireplace", "wood_stove"], "Good grate, that. Holds its heat. Whoever made it wasn't in a hurry."], "bye": "Best get on. ...It's a good house. It's quiet in the right places."},
	"rowan": {"yes": "I'm off at noon, and I've nowhere to be. I'd like nowhere to be at your place, if I may.", "hello": "I checked the latch on my way in. It's a good latch. That's me done, then. I'm only here.", "likes": [["garden_lamp", "floor_lamp", "wall_lamp"], "I see this one from the gate, you know. When it goes on, I think, that's everybody home."], "bye": "I'll walk back by the lane, and see it lit from outside. That's the other half of a nice evening."},
	"elowen": {"yes": "Down there? In the warm? ...Yes. Yes, I think that the mountain can spare me.", "hello": "It has been so long since I knocked snow off my boots for anybody.", "likes": [["fireplace", "ever_hearth", "candle"], "Up there, one keeps a flame so that it won't go out. You keep one because it's nice. I'd forgotten that."], "bye": "I'll take the long stairs before dark. It isn't nearly so far, with something to think about."},
	"pippa": {"yes": "YOUR house? With the CAULDRON? Can I touch things? Which things? ALL the things?", "hello": "I'm BEING a GUEST! Look! This is me doing it!", "likes": [["snow_globe", "globe"], "It's got a whole TINY one inside! Is there a tiny ME? I bet she's the BOSS of it!"], "bye": "I've got to go home because of SUPPER. I didn't break it! It was only NEARLY!"},
	"tobin": {"yes": "...Is there somewhere to sit where I can see everything? Then yes, please.", "hello": "I took my shoes off. They're by the door. They're saying hello to yours.", "likes": [["crystal", "bubble_lamp", "books", "snow_globe"], "If you lie on the floor, it's a different house. I like this one, and I like that one."], "bye": "I have to go now. I left a stone under your chair. It's a sitting stone."},
}
## What anybody might say of a thing. The rest of the things are only sat on or looked at.
const ABOUT := {
	"chair": ["There. That's the weight off.", "A cushion! Somebody was thinking of people."], "stool": ["I like a stool. You can turn round on it, if nobody's looking.", "Just perching. Don't mind me."],
	"sofa": ["Budge up, cushion. ...Oh, that's lovely.", "I may never get up from here. You'll have to dust round me."], "armchair": ["Is this your chair? Say so, and I'll move. ...I'm not moving.", "One could read a very long book in this."],
	"bench": ["It's nice to sit and look at nothing much.", "You can hear the whole valley from here."], "moon_swing": ["I'm sitting on the MOON. Tell them at the cafe.", "It does look as if it would tip, and then it doesn't."],
	"bookshelf": ["Have you read all of these? ...No, nobody ever has. It's all right.", "I'm only looking at the spines. That's how it starts."], "books": ["May I? Only the first page.", "This one falls open by itself. I'll not ask where."],
	"fireplace": ["That's better. My hands had forgotten that they were hands.", "You can't be sad and look at a fire. Not both, not for long."], "ever_hearth": ["It never goes out? Never? What does it do at night, then?", "It's like standing next to a very kind cow."],
	"wood_stove": ["Is there something on? No, no, I've eaten. What is it?", "It ticks. I like a stove that ticks."], "bread_oven": ["Whatever that is, I'd like to be near it.", "It smells like the best part of being small."],
	"mirror": ["Hello, me. You look as if you're having a nice time.", "It's a flattering one. Keep hold of it."], "globe": ["Where are we? ...Oh. We're ever so little.", "Round and round. I could do this all afternoon."],
	"orrery": ["Which one is us?", "I'm not going to touch it. I'm going to stand here and want to."], "snow_globe": ["I shook it. I couldn't not.", "It's always the first snow, in there."],
	"grandfather_clock": ["It's slow. Good. So are we.", "What a voice! You'd never feel alone with that."], "clock": ["Is that the time? It can't be. Let's not look.", "The moon on it winked at me. It did!"],
	"gramophone": ["Oh, put something on! Anything!", "I do like a tune with a bit of crackle in it."], "music_box": ["Shh. It's singing.", "I know that tune. I don't know where from."],
	"plant": ["It looks happy. You can always tell a house by its plant.", "It's got a new leaf! Did you see?"], "vase": ["Those are fresh. You did that for us, didn't you?", "What a colour. I'd like a coat like that."],
	"star_fountain": ["I could listen to that all day.", "There's a star in it! It's looking at me!"], "writing_desk": ["Somebody has drawn a cat in the margin. It's a very good cat.", "I'm not reading it! I'm only admiring the ink."],
	"cake_stand": ["Is that for anybody in particular?", "I only want to look at it. ...I've looked. Now what?"], "bread": ["I took a corner. It was coming off anyway.", "You can't walk past bread. It isn't manners."],
	"cauldron_deco": ["Is it meant to be that green? Good. It's a lovely green.", "What's in it? No, don't tell me."], "gold_cauldron": ["Is that REAL? No. I don't want to know. Yes, I do.", "I can see my own nose in it. It's enormous."],
	"crystal": ["There's a rainbow on your ceiling, did you know?", "It's warm! Why is it warm?"],
}
## Two of them, about nothing: the first says one thing, the second the other.
const CHATS := [["It's nice, isn't it? Just sitting about.", "Mm. I'd forgotten how."], ["Did you walk up by the lane?", "I did. There were such a lot of moths."], ["We ought to do this more often.", "We say that every time. We're right every time."], ["Is it getting late?", "Not unless you look."], ["Who made this? It's lovely.", "She did. You can tell."], ["I had something important to tell you.", "Is it gone?"], ["You're in a good mood.", "It's the company. And the biscuits."], ["Listen. What's that?", "Nothing. That's what's so nice about it."]]

static var guests := {}              # id -> {until, spot, act, piece, turn, came, greeted, liked}
static var _left := {}               # id -> where they were when they said goodbye

var main: Node
var _look := 0.0
var _wait := {}                      # id -> seconds before they move on to something else
var _opened := {}                    # doors they opened, to be shut behind them
var _chat := 25.0


# ---- asking ----

## Whether this friend could come over just now.
static func can_ask(id: String) -> bool:
	var h := Town.hour()
	return id in TeaParty.friends() and not guests.has(id) and guests.size() < MOST and h >= HOURS[0] and h < minf(HOURS[1], float(LATE.get(id, 24.0)) - 1.5) \
		and not Festival.is_open() and not Stories.due(id) and not Comfort.is_sad(id) and not Devotion.helping(id) and Hearts.stage(id) != "married"


static func invite(id: String) -> bool:
	var first := _choose(id, true)
	if first.is_empty():
		return false
	_left.erase(id)
	guests[id] = first.merged({"until": minf(Town.minutes + STAY, (Town.day() - 1) * 1440.0 + 60.0 * float(LATE.get(id, BED))), "turn": 0, "came": false, "liked": false, "was": Vector3.INF})
	return true


static func forget() -> void:
	guests = {}
	_left = {}


## Off home again, by the door.
static func send_home(id: String) -> void:
	_left[id] = guests[id].spot
	guests.erase(id)
	var key := id + "|visit"
	if int(Remarks.heard.get(key, 0)) != Town.day():
		Remarks.heard[key] = Town.day()
		Town.warm(id, 2)


# ---- the house ----

## The middle of her home: her bed, or failing that anything to sit on; INF if there is neither.
static func home() -> Vector3:
	var seat := Vector3.INF
	for it: Dictionary in Decor.items.values():
		if it.type == "bed":
			return it.pos
		if seat == Vector3.INF and Decor.ITEMS[it.type].get("use", "") == "sit":
			seat = it.pos
	return seat


## What there is at home for a guest: ids of things to sit on and to look at, on the floor that one walks in on.
static func pieces() -> Array:
	var middle := home()
	var out := []
	if middle == Vector3.INF:
		return out
	var low := INF
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		var use: String = Decor.ITEMS[it.type].get("use", "")
		if not (use == "sit" or ABOUT.has(Decor.kind(it.type)) or FRIENDS.values().any(func(f: Dictionary) -> bool: return Decor.kind(it.type) in f.likes[0])) or Vector2(it.pos.x - middle.x, it.pos.z - middle.z).length() > REACH:
			continue
		out.append(id)
		if Decor.ITEMS[it.type].mount == "floor" and it.parent < 0:
			low = minf(low, it.pos.y)
	return out.filter(func(id: int) -> bool: return Decor.items[id].pos.y > low - 0.5 and Decor.items[id].pos.y < low + 2.4) if low < INF else []


static func _sits(id: int) -> bool:
	return Decor.ITEMS[Decor.items[id].type].get("use", "") == "sit"


## Where a guest goes next: {piece, spot, act}, or nothing when there is nowhere to sit at all.
static func _choose(id: String, first := false) -> Dictionary:
	var all := pieces()
	if not all.any(_sits):
		return {}
	var now: Dictionary = guests.get(id, {})
	var busy := []
	for other: String in guests:
		busy.append(guests[other].spot[0])
	var liked: Array = FRIENDS[id].likes[0]
	all.shuffle()
	if not first and not now.get("liked", false):
		all.sort_custom(func(a: int, b: int) -> bool: return Decor.kind(Decor.items[a].type) in liked and not Decor.kind(Decor.items[b].type) in liked)
	elif first or int(now.get("turn", 0)) % 2 == 0:
		all.sort_custom(func(a: int, b: int) -> bool: return _sits(a) and not _sits(b))
	else:
		all.sort_custom(func(a: int, b: int) -> bool: return not _sits(a) and _sits(b))
	var grid := floor_plan()
	for piece: int in all:
		if piece == int(now.get("piece", -1)):
			continue
		for spot: Array in spots(piece, grid):
			if busy.all(func(p: Vector3) -> bool: return p.distance_to(spot[0]) > 0.75) and (Town.witch == null or Town.witch.global_position.distance_to(spot[0]) > 0.6):
				return {"piece": piece, "spot": spot, "act": "sit" if _sits(piece) else "idle"}
	return {}


## Places at a piece of furniture: [where, which way, where the hips go]. On it, or in front of it.
static func spots(piece: int, grid: AStarGrid2D) -> Array:
	var it: Dictionary = Decor.items[piece]
	var def: Dictionary = Decor.ITEMS[it.type]
	var turn := Basis(Vector3.UP, it.yaw)
	if _sits(piece):
		var out := []
		for side: float in ([-0.42, 0.42] if def.size.x > 1.55 else [0.0]):
			var at: Vector3 = it.pos + turn * Vector3(side, 0, 0.12)
			out.append([at, turn * Vector3(0, 0, 1), it.pos + turn * (Decor.seat(it) + Vector3(side, 0, 0))])
		return out
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var way := turn * Vector3(sin(a), 0, cos(a))
		for far: float in [0.55, 0.85, 1.2]:
			var at: Vector3 = it.pos + way * (minf(Decor.box(it).x, Decor.box(it).z) * 0.5 + far)
			at.y = _floor()
			var c := _cell(grid, at)
			if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
				return [[at, -way, Vector3.INF]]
	return []


static func _floor() -> float:
	var low := INF
	for id: int in pieces():
		if Decor.ITEMS[Decor.items[id].type].mount == "floor" and Decor.items[id].parent < 0:
			low = minf(low, Decor.items[id].pos.y)
	return low


## Where one can walk at home, a quarter of a metre at a time: round the furniture and the machines, and
## through the doors, not the walls.
static func floor_plan() -> AStarGrid2D:
	var middle := home()
	var y := _floor()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, CELLS, CELLS)
	grid.cell_size = Vector2(STEP, STEP)
	grid.offset = Vector2(snappedf(middle.x, STEP), snappedf(middle.z, STEP)) - Vector2.ONE * CELLS * STEP * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for it: Dictionary in Decor.items.values():
		var def: Dictionary = Decor.ITEMS[it.type]
		if def.mount == "floor" and not def.get("floorlike", false) and it.parent < 0 and absf(it.pos.y - y) < 1.2 and Vector2(it.pos.x - middle.x, it.pos.z - middle.z).length() < CELLS * STEP:
			_fill(grid, Transform3D(Basis(Vector3.UP, it.yaw), it.pos), Vector2(Decor.box(it).x, Decor.box(it).z) * 0.5 + Vector2.ONE * ELBOWS)
	for key: String in Structures.pieces:
		var p: Dictionary = Structures.pieces[key]
		if not key.begins_with("edge|") and not key.begins_with("diag|"):
			continue
		var at: Transform3D = Structures.piece_transform(key, p.dir)
		if absf(at.origin.y - y) > 1.2 or Vector2(at.origin.x - middle.x, at.origin.z - middle.z).length() > CELLS * STEP:
			continue
		var half: float = Structures.TILE * (0.5 if key.begins_with("edge|") else sqrt(0.5))
		if String(p.type).begins_with("wall_door"):
			var gap := 1.0 if p.type == "wall_door_double" else 0.6
			var post := (half - gap) * 0.5
			for side: float in [-1.0, 1.0]:
				_fill(grid, at.translated_local(Vector3(side * (gap + post), 0, 0)), Vector2(post + ELBOWS, 0.18 + ELBOWS))
		else:
			_fill(grid, at, Vector2(half + 0.15, 0.18 + ELBOWS))
	for cell: Vector2i in Factory.machines:
		var at: Vector3 = Factory.cell_to_world(cell)
		if absf(at.y - y) < 1.2:
			_fill(grid, Transform3D(Basis(), at), Vector2.ONE * (Factory.CELL * 0.5 + 0.1))
	return grid


static func _cell(grid: AStarGrid2D, p: Vector3) -> Vector2i:
	return Vector2i(((Vector2(p.x, p.z) - grid.offset) / STEP).round())


static func _fill(grid: AStarGrid2D, at: Transform3D, half: Vector2) -> void:
	var far := half.length()
	var a := _cell(grid, at.origin - Vector3(far, 0, far)).clampi(0, CELLS - 1)
	var b := _cell(grid, at.origin + Vector3(far, 0, far)).clampi(0, CELLS - 1)
	var back := at.affine_inverse()
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			var p := grid.offset + Vector2(x, z) * STEP
			var q := back * Vector3(p.x, at.origin.y, p.y)
			if absf(q.x) < half.x and absf(q.z) < half.y:
				grid.set_point_solid(Vector2i(x, z))


## The way from one place to another at home, ending at the second.
static func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var grid := floor_plan()
	var a := Footpaths.free_near(grid, _cell(grid, from).clampi(0, CELLS - 1), 8)
	var b := Footpaths.free_near(grid, _cell(grid, to), 8)
	if a.x >= 0 and b.x >= 0:
		var y := _floor()
		if _cell(grid, from).distance_to(a) > 1.5:
			var start := grid.offset + Vector2(a) * STEP
			out.append(Vector3(start.x, y, start.y))
		for c: Vector2i in Footpaths.along(grid, a, b):
			var p := grid.offset + Vector2(c) * STEP
			out.append(Vector3(p.x, y, p.y))
	out.append(to)
	return out


## Where the road from town comes up to the house.
static func edge() -> Vector3:
	var middle := home()
	var to := (Town.GATE - middle).slide(Vector3.UP).normalized()
	var at := middle + to * CELLS * STEP * 0.48
	at.y = Town._surface(at.x, at.z)
	return at


## In from the road, about the house, or out to the road again (see Town.route).
static func route(from: String, to: String) -> Array[Vector3]:
	var coming := to.begins_with("visit:")
	var goal: Vector3 = place(to)[0] if coming else edge()
	var start := edge()
	if from.begins_with("visit:"):
		var one: Dictionary = guests.get(from.get_slice(":", 1), {})
		start = one.was if coming and not one.is_empty() and one.was != Vector3.INF else Vector3(place(from)[0])
	return way(start, goal)


# ---- for the town's timetable ----

static func spot(id: String) -> Array:
	return ["visit:%s:%d" % [id, guests[id].turn], "dance" if guests[id].act == "idle" and guests[id].came and HomeLife.music() else guests[id].act]


static func place(p: String) -> Array:
	var id := p.get_slice(":", 1)
	var at: Array = guests[id].spot if guests.has(id) else _left.get(id, [Town.GATE, Vector3.FORWARD])
	return [at[0], at[1]]


static func seat(p: String) -> Vector3:
	var id := p.get_slice(":", 1)
	return guests[id].spot[2] if guests.has(id) and guests[id].spot[2] != Vector3.INF else Vector3(place(p)[0]) + Vector3(0, Town.HIPS, 0)


# ---- while they are here ----

func _process(delta: float) -> void:
	for id: String in _wait:
		_wait[id] -= delta
	_chat -= delta
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	if guests.is_empty() and _left.is_empty() and _opened.is_empty():
		return
	var her: Vector3 = main.player.global_position
	var folk := {}
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if guests.has(npc.id) or _left.has(npc.id):
			folk[npc.id] = npc
	for id: String in guests.keys():
		if folk.has(id):
			_mind(id, folk[id], her)
	for id: String in _left.keys():
		if not folk.has(id) or not folk[id]._place.begins_with("visit:") and folk[id]._route.size() < 2:
			_left.erase(id)
		elif not folk[id]._seen and not folk[id]._place.begins_with("visit:"):   # the rest of the way nobody sees
			folk[id]._route = [] as Array[Vector3]
			folk[id]._spot = Vector3.INF
			folk[id].global_position = Vector3(Town.place(folk[id]._place)[0]) + Vector3(0, 0.05, 0)
	_doors(folk)
	if _chat < 0.0:
		_talk(folk, her)


func _mind(id: String, npc: Node3D, her: Vector3) -> void:
	var g: Dictionary = guests[id]
	var near: bool = npc.global_position.distance_to(her) < HEARD and not main.player.controls_locked
	if Town.minutes > g.until or Festival.is_open():
		if npc.busy() and near:
			return
		if near and npc.arrived() and not g.has("bye"):
			g.bye = true
			_wait[id] = 5.0
			npc.tell(FRIENDS[id].bye, 5.0, her)
			return
		if _wait.get(id, 0.0) <= 0.0 or not near:
			send_home(id)
			if near:
				Town.friendship_changed.emit(id)
		return
	if not Decor.items.has(g.piece):   # she took the chair away
		if npc.busy() or not _move(id):
			send_home(id)
		return
	if not g.came:
		if npc.arrived() and npc._place.begins_with("visit:"):
			g.came = true
			_wait[id] = randf_range(14.0, 22.0)
			if near:
				npc.tell(FRIENDS[id].hello, 5.5, her)
		else:
			_hurry(npc, her)
		return
	if _wait.get(id, 0.0) > 0.0 or not npc.arrived():
		return
	if not g.has("said"):
		g.said = true
		_wait[id] = randf_range(24.0, 40.0) if g.act == "sit" else randf_range(12.0, 20.0)
		_remark(id, npc, her, near)
		return
	_move(id)


## Nobody sees them on the road, so they are nearly there already.
func _hurry(npc: Node3D, her: Vector3) -> void:
	var from := edge()
	var cam := get_viewport().get_camera_3d()
	if not npc._place.begins_with("visit:") or npc.busy() and npc._seen or npc._away < 30.0 or npc.global_position.distance_to(home()) < CELLS * STEP * 0.6 or from.distance_to(her) < 8.0 or cam and cam.is_position_in_frustum(from + Vector3(0, 1, 0)) and main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, from + Vector3(0, 1.4, 0), 1, [main.player.get_rid()])).is_empty():
		return
	npc.global_position = from + Vector3(0, 0.05, 0)
	npc._route = way(from, guests[npc.id].spot[0])


func _move(id: String) -> bool:
	var next := _choose(id)
	if next.is_empty():
		_wait[id] = 20.0
		return false
	var g: Dictionary = guests[id]
	g.was = g.spot[0]
	g.erase("said")
	g.merge(next, true)
	g.turn += 1
	return true


func _remark(id: String, npc: Node3D, her: Vector3, near: bool) -> void:
	var g: Dictionary = guests[id]
	var type: String = Decor.kind(Decor.items[g.piece].type)
	var about: Dictionary = HomeLife.MOMENTS.get(type, {})
	if g.act != "sit" and about.has("does"):
		npc._bearing.start(about.does)
	if g.act != "sit" and about.has("sound") and near:
		Sound.at(about.sound[0], npc.global_position + Vector3(0, 1, 0), about.sound[1] - 4.0, 0.05)
	if not near:
		return
	var words := ""
	if type in FRIENDS[id].likes[0] and not g.liked:
		g.liked = true
		words = FRIENDS[id].likes[1]
	elif ABOUT.has(type):
		var key := "about|" + type
		var n := int(HomeLife._turn.get(key, 0))
		HomeLife._turn[key] = n + 1
		words = ABOUT[type][n % ABOUT[type].size()]
	if words != "":
		npc.tell(words, clampf(2.0 + words.length() * 0.05, 3.5, 7.5), her)


## Two of them pass the time of day.
func _talk(folk: Dictionary, her: Vector3) -> void:
	_chat = randf_range(18.0, 34.0)
	var free := guests.keys().filter(func(id: String) -> bool: return folk.has(id) and guests[id].came and folk[id].arrived() and folk[id]._word_left <= 0.0 and folk[id].global_position.distance_to(her) < HEARD)
	free.shuffle()
	for i in range(1, free.size()):
		var a: Node3D = folk[free[0]]
		var b: Node3D = folk[free[i]]
		if a.global_position.distance_to(b.global_position) < 6.0:
			var said: Array = CHATS.pick_random()
			a.tell(said[0], 3.2, b.global_position)
			get_tree().create_timer(3.0).timeout.connect(func():
				if is_instance_valid(b) and b.arrived():
					b.tell(said[1], 3.6, a.global_position))
			for id: String in [free[0], free[i]]:
				_wait[id] = maxf(_wait.get(id, 0.0), 8.0)
			return


## They open a door when they come to it, and shut it again after them.
func _doors(folk: Dictionary) -> void:
	for key: String in Structures.pieces:
		if not String(Structures.pieces[key].type).begins_with("wall_door"):
			continue
		var at: Vector3 = Structures.piece_transform(key, 0).origin
		var by := folk.values().any(func(n: Node3D) -> bool: return not n._route.is_empty() and n.global_position.distance_to(at) < DOOR)
		if by and not Structures.pieces[key].open:
			Structures.toggle_door(key)
			_opened[key] = true
		elif not by and _opened.has(key) and main.player.global_position.distance_to(at) > 1.4:
			_opened.erase(key)
			if Structures.pieces[key].open:
				Structures.toggle_door(key)
	for key: String in _opened.keys():
		if not Structures.pieces.has(key):
			_opened.erase(key)
