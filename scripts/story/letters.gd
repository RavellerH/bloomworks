extends Node
## Letters from the road. When the Lantern Caravan has gone round the bend, one from Zahra turns up in
## the workshop's mailbox the next morning, with something in the envelope. Pure data and state;
## letter_box.gd is the box.

signal changed

const HOUR := 7.0
## [heading, what it says, what is in it]. In order; married to her, she writes nothing: she is home.
const FROM_ZAHRA := [
	["From the Salt Road", "Friend,\n\nI said I'd write, and Kito bet me a week of washing-up that I wouldn't. So.\n\nWe're three days out. The snails are sulking because the road is flat. There's a town here with no name; they had it on a sign, and the sign blew away, and nobody can agree what it said. I sold them a bigger sign.\n\nA pinch of the salt is in with this. It tastes of a sea that isn't there any more. Put it on something you like.\n\nThe lanterns still lean your way. I check.\n\nZ.", {"sea_salt": 6}],
	["From under a very large tree", "Friend,\n\nIt has rained for four days, and I've been taught seven card games by a woman of ninety who cheats at all of them.\n\nShe asked where I was going. I said, round. She said, 'and what's in the middle?' I'd never thought of it like that. I drew the road in the mud for her, and there you were. The whole thing goes round your island like a dog round a chair.\n\nI lost my good hat to her. It was worth it.\n\nSome of what she cheated out of other people is enclosed.\n\nZ.", {"glass_jar": 3, "sugar_crystal": 8}],
	["From a town with a bell tower", "Friend,\n\nLumi has gone to see her sister. We've been here two days longer than we should be, and not one of us has mentioned it.\n\nThey stood on opposite sides of the square and played at each other. It wasn't good. Then it was. A man selling onions sat down on his onions.\n\nI don't have family that I didn't pick up on the way. I used to say that so people would stop asking. I notice that I've started saying it because I'm pleased about it.\n\nHere's a bit of the bell rope. They were changing it. Lumi says it's lucky.\n\nZ.", {"cloud_thread": 4, "wind_charm": 1}],
	["From the desert, at night", "Friend,\n\nToo hot to sleep. The sand hums. I put my hand on it, the way you do with things, to see if it was breathing. It wasn't. It's just sand. I was quite disappointed.\n\nYou've ruined me for ordinary ground.\n\nThe stars here come right down to the edge. I went to the edge. It took an hour and it was further away when I got there. I laughed so much that Kito came out with a lamp to see if I was all right.\n\nI picked these up on the way back. They're still warm.\n\nZ.", {"sunstone": 5}],
	["From the wrong road", "Friend,\n\nKito has made a mistake. He's so happy. We've no idea where we are.\n\nThere's a valley here that isn't on anything. It's got a lake in it like a dropped plate. We were going to name it, and we stood there, and nobody said anything, and then we all agreed not to. We're not going to tell anybody. I'm telling you.\n\nIf I ever stop, I think that it won't be because I'm tired. I'll just have found somewhere and not wanted to say its name.\n\nWe drank from the lake. I've bottled you some.\n\nZ.", {"moon_dew": 3, "spring_water": 10}],
	["From the last hill", "Friend,\n\nThis one will hardly beat me to you. I can see your chimneys.\n\nI've been leading this caravan for thirteen years, and every time, at the top of this hill, I count the wagons. It's a habit. You count what you've brought. Tonight I got to the end and went on counting. There's the lighthouse. There's the inn. There's that ridiculous glowing workshop.\n\nI thought you should know you're in the count.\n\nPut the kettle on. The bad coffee. I've missed it.\n\nZ.", {"starlight_tonic": 2, "moon_dye": 2}],
]

const SCHOOL := 100          # not one of Zahra's: from Cloudmere, once the first chapter is over

var waiting := -1            # the one in the box, unread
var read := 0                # how many have been read
var _day := 0                # the day the last one came


func _process(_delta: float) -> void:
	if waiting < 0 and StoryState.has_flag("chapter_1") and not StoryState.has_flag("school_letter") and Town.hour() >= HOUR:
		waiting = SCHOOL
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
