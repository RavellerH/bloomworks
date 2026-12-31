extends Node
## Letters from the road. When the Lantern Caravan has gone round the bend, one from Zahra turns up in
## the workshop's mailbox the next morning, with something in the envelope. Pure data and state;
## letter_box.gd is the box.

signal changed

const HOUR := 7.0
## [heading, what it says, what is in it]. In order; married to her, she writes nothing: she is home.
const FROM_ZAHRA := [
	["From the Salt Road", "Friend,\n\nI said I'd write, and Kito bet me a week of washing-up that I wouldn't. So here I am.\n\nWe're three days out. The snails are sulking because the road is flat. There's a town here with no name. They had it written on a sign, but the sign blew away, and nobody can agree what it said. I sold them a bigger one.\n\nI've tucked a pinch of salt in with this. It tastes like a sea that isn't there anymore. Put it on something you like.\n\nThe lanterns still lean your way. I check.\n\nZ.", {"sea_salt": 6}],
	["From Under a Very Large Tree", "Friend,\n\nIt has rained for four days, and I've been taught seven card games by a ninety-year-old woman who cheats at every one of them.\n\nShe asked where I was going. I said, “Round.”\n\nShe said, “And what's in the middle?”\n\nI'd never thought of it like that.\n\nSo I drew the road in the mud for her. And there you were. The whole thing goes round your island, like a dog going round a chair.\n\nI lost my good hat to her. It was worth it.\n\nI've enclosed some of what she cheated out of the other players.\n\nZ.", {"glass_jar": 3, "sugar_crystal": 8}],
	["From a Town with a Bell Tower", "Friend,\n\nLumi has gone to see her sister.\n\nWe've been here two days longer than we should have, and not one of us has mentioned it.\n\nThey stood on opposite sides of the square and played to each other. It wasn't very good. Then it was.\n\nA man selling onions sat down on his onions.\n\nI don't have family I didn't pick up along the way. I used to say that so people would stop asking. I've noticed I say it now because I'm rather pleased about it.\n\nI've enclosed a piece of the bell rope. They were replacing it. Lumi says it's lucky.\n\nZ.", {"cloud_thread": 4, "wind_charm": 1}],
	["From the Desert, at Night", "Friend,\n\nToo hot to sleep. The sand hums.\n\nI put my hand on it, the way you do with things, to see if it was breathing.\n\nIt wasn't. It's just sand.\n\nI was quite disappointed.\n\nYou've ruined me for ordinary ground.\n\nThe stars here come right down to the edge. I went to the edge. It took an hour, and when I got there, it was further away than ever.\n\nI laughed so much that Kito came out with a lamp to see if I was all right.\n\nI picked these up on the way back. They're still warm.\n\nZ.", {"sunstone": 5}],
	["From the Wrong Road", "Friend,\n\nKito has made a mistake. He's so happy.\n\nWe have no idea where we are.\n\nThere's a valley here that isn't on any map. There's a lake in it, like a plate someone dropped.\n\nWe were going to name it. We stood there for a while, and nobody said anything. Then we all agreed not to.\n\nWe're not going to tell anybody.\n\nI'm telling you.\n\nIf I ever stop, I think it won't be because I'm tired. I'll just have found somewhere and not wanted to say its name.\n\nWe drank from the lake. I've bottled some for you.\n\nZ.", {"moon_dew": 3, "spring_water": 10}],
	["From the Last Hill", "Friend,\n\nThis one won't take long to reach you. I can see your chimneys.\n\nI've been leading this caravan for thirteen years. Every time, when we reach the top of this hill, I count the wagons. It's a habit. You count what you've brought with you.\n\nTonight, I got to the end and kept counting.\n\nThere's the lighthouse. There's the inn. There's that ridiculous glowing workshop.\n\nI thought you should know. You're in the count, too.\n\nPut the kettle on. The bad coffee. I've missed it.\n\nZ.", {"starlight_tonic": 2, "moon_dye": 2}],
]

const SCHOOL := 100          # not one of Zahra's: from Cloudmere, once the first chapter is over
const SHELVES := 101         # nor this: from Thessaly, once something old has been found (KeepingRoom)

var waiting := -1            # the one in the box, unread
var read := 0                # how many have been read
var _day := 0                # the day the last one came


func _process(_delta: float) -> void:
	if waiting < 0 and StoryState.has_flag("chapter_1") and not StoryState.has_flag("school_letter") and Town.hour() >= HOUR:
		waiting = SCHOOL
		changed.emit()
	if waiting < 0 and not StoryState.has_flag("keep_letter") and Town.hour() >= HOUR and OldThings.ALL.keys().any(OldThings.got) and not OldThings.ALL.keys().any(KeepingRoom.kept):
		waiting = SHELVES
		changed.emit()
	if waiting < 0 and read < FROM_ZAHRA.size() and Town.hour() >= HOUR and _gone_since() == 1 and _day != Town.day() and Hearts.stage("zahra") != "married":
		_day = Town.day()
		waiting = read
		changed.emit()


## Days since the caravan was last here: 1 the morning after it left; 0 while it is here or hasn't been yet.
func _gone_since() -> int:
	if Caravan.here() or Town.day() < 4 or Town.friendship.get("zahra", 0) < 1:
		return 0
	return 1 if (Town.day() - Caravan.FIRST_DAY) % Caravan.EVERY == Caravan.STAY else 2


## Opens what's in the box: its heading, its words, and what was in the envelope (now in the bag).
func open() -> Array:
	if waiting < 0:
		return []
	if waiting == SCHOOL:
		waiting = -1
		StoryState.set_flag("school_letter")
		changed.emit()
		return Chapter.PAGES.school_letter.map(StoryState.address) + [{}]
	if waiting == SHELVES:
		waiting = -1
		StoryState.set_flag("keep_letter")
		changed.emit()
		return KeepingRoom.LETTER + [{}]
	var letter: Array = FROM_ZAHRA[waiting]
	for item in letter[2]:
		Factory.add_items(item, letter[2][item])
	waiting = -1
	read += 1
	changed.emit()
	return letter


func to_save() -> Dictionary:
	return {"waiting": waiting, "read": read, "day": _day}


func from_save(data: Dictionary) -> void:
	waiting = int(data.get("waiting", -1))
	read = int(data.get("read", 0))
	_day = int(data.get("day", 0))
	changed.emit()
