class_name WeaversLane
extends RefCounted
## The lane outside the old wall, up the hill to where one sees the Moon Gate. It was grass for a hundred years.
## Isolde counts beds, everybody puts a stone back, and from then on two houses go up for every stage of the
## Gate's warmth (Warmth.stage), and somebody comes home to each. There's no day it has to be done by.
## All of it is StoryState flags: "lane:asked", "lane:mark:2" (her stone), "lane:house:3" (stands). Drawn by LaneView.

const FOOT := Vector2(31, -64)         # by the wall
const TOP := Vector2(66, -54)
const HALF := 2.3                      # half as wide as the paving
const ROUND := 5.2                     # the place at the top
const OUT := 6.25                      # from the middle of the lane to the middle of a house
const SIZE := Vector2(5.3, 6.0)
## How far up the lane, and which side of it: -1 the wall's, 1 the meadow's.
const PLOTS := [[5.0, -1], [10.4, 1], [10.4, -1], [15.8, 1], [15.8, -1], [21.2, 1], [21.2, -1], [26.6, 1], [26.6, -1], [32.0, 1]]
const A_STAGE := 2
const BATH := 10                      # not a house: the bath house, by the place at the top (BathHouse)
const ASK := ["I've been counting beds, dear. I do it when I can't sleep. It's better than sheep. One knows where they all are.",
	"A family came to the inn last night. Three of them, and a clock in a blanket. Somebody'd told them that there were lamps in the Gate again.",
	"Barnaby was full. So he gave them his own room, and he's been telling us since breakfast how much he's always liked the settle.",
	"Her grandmother had a house here, in Weavers' Lane. Up the hill outside the wall, with the Gate at the top of it. It's been grass since before I was born. I've never liked to say what was under it.",
	"So we each put a stone back this morning, before you were up. Only a low wall. It's a start, isn't it? There's a gap in the middle. Nobody would hear of filling it but you."]
const HOME := ["I walked up Weavers' Lane last night. I'd no reason to. I counted the windows. There was one.",
	"Do you know, I've been mayor for all these years, and I've only ever crossed names OUT of that book? I'd to go and look for the page where one puts them in.",
	"She's three streets from a sweetshop and she's called Nell. I wrote it very neatly."]
## Her own stone: what's cut in it.
const MARKS := [["moon", "A moon"], ["flower", "A flower"], ["heart", "A heart"], ["paw", "A cat's paw"]]
## The others', along the bottom and then along the top. The seventh is hers.
const STONES := [["P", "Pim's. The P has been glazed"], ["O", "Odile's. There's a hem on it"], ["M", "Marlow's. ‘Not for sale’, it says, very small"], ["V", "Vesper's. It's perfectly level"], ["W", "Wren's. It has a spare letter, in case"], ["J", "Juniper's. Something's growing out of it already"], [],
	["I", "Isolde's. She's put yours next to it"], ["B", "Barnaby's. It's the biggest. He says that it was the nearest"], ["S", "Sorrel's. ‘Lift with your knees’"], ["F", "Fennick's. It ticks. It shouldn't"], ["T", "Thessaly's. There's a date on it, and a shelf mark"], ["O", "Orin's. He laid it in the dark, and it's the straightest"], ["R", "Rowan's. He's saluted it. Nobody was meant to see"]]
## Who lives there: what they're called, and what one hears when one knocks. The last line is for late.
const HOMES := [
	["the Thistledowns", ["Come in, come in! Mind the clock. It's been in a blanket since Tuesday, and it's sulking.", "My grandmother drew me this house, on the back of a bill. She'd put the door on the right. It IS on the right!", "Nell's asleep. She's never had a window of her own. She said good night to it."]],
	["Mr Oatley", ["I was six when we left. There was a step just like that one. I've sat on it already. Twice.", "Do you like buns? I've made too many. I've been making too many for fifty years, and now there's somebody to give them to.", "Still up? So am I. I keep going round to see whether it's all still here."]],
	["the Weftons", ["There were a dozen looms along here once. We've brought one. That's how you start.", "My sister says that it's too quiet, and I say that it's too loud. So it must be about right.", "Shh. She's finally nodded off over the blue. Don't tell her she snores."]],
	["Hob Latchet", ["Left boot's done. The right boot's thinking about it.", "I went all over, mending shoes for people who were leaving. I thought I'd like to try the other sort.", "Go to bed, and take those boots off first. I can hear them from here."]],
	["the Merrows", ["We'd a boat. We've still got a boat. It's in the kitchen. We didn't think about the door.", "You can see the sea from the top window, if you're small, and somebody holds your ankles.", "They're all in. I've counted. I've counted again. It's a nice sort of counting."]],
	["Mrs Fennel", ["I've planted beans. I don't know how long I'm staying, I said. And then I went and planted beans.", "Smell that. No, lower. That's the hill. It smelled like that when I was a girl.", "Hush. The seedlings are asleep. ...I know. I know they aren't. Let me have it."]],
	["the Vanes", ["We did the lamps here, when there were lamps. Grandad had the long pole. We've still got the pole!", "He's gone round and lit the neighbours' as well. He says that he was passing. We live at the end.", "One left. There's always one left on. That's the job."]],
	["Miss Wardle", ["I'm a locksmith. I haven't had a day's work since I came. Isn't it wonderful?", "It's open. It's always open. I made that lock myself, and I've never once turned it.", "It's still open. Only push it gently, it squeaks, and Mr Oatley will think that I'm burglars."]],
	["the Pottingers", ["Careful, there's a bowl behind the door. There's a bowl behind everything.", "We only came to see it. We'd one bag. That was in the spring. Do you think that we've stayed?", "The kiln's cooling. Listen. ...There. That little ringing. That's them deciding to be cups."]],
	["", ["Nobody's in. There's a chair by the fire, and the kettle's been filled.", "The plate on the door is blank. It's been polished, all the same.", "The lamp's lit. It's for whoever's next."]],
]

static var _way := PackedFloat32Array()


static func along() -> Vector2:
	return (TOP - FOOT).normalized()


static func long() -> float:
	return FOOT.distance_to(TOP)


## So far up the lane, and so far off the middle of it (towards the meadow).
static func at(s: float, off := 0.0) -> Vector2:
	var d := along()
	return FOOT + d * s + Vector2(-d.y, d.x) * off


## How high the paving is there: a little over the ground all the way across, and no sudden steps.
static func high(s: float) -> float:
	if _way.is_empty():
		for i in int(long()) + 2:
			var top := -INF
			for off: float in [-3.2, -2.4, -1.2, 0.0, 1.2, 2.4, 3.2]:
				for ahead: float in [-0.5, 0.0, 0.5]:
					var p := at(i + ahead, off)
					top = maxf(top, Island.height(p.x, p.y))
			_way.append(top + 0.10)
		var crown := -INF
		for k in 24:
			var p := TOP + Vector2.from_angle(k * TAU / 24.0) * (ROUND if k % 2 else ROUND * 0.5)
			crown = maxf(crown, Island.height(p.x, p.y))
		var low := _way.duplicate()
		for i in _way.size():
			if i > long() - ROUND:
				_way[i] = crown + 0.12
				low[i] = _way[i]
		for turn in 8:
			for i in range(1, _way.size() - 1):
				_way[i] = maxf(low[i], (_way[i - 1] + _way[i + 1]) * 0.5)
	s = clampf(s, 0.0, _way.size() - 1.001)
	return lerpf(_way[int(s)], _way[int(s) + 1], fposmod(s, 1.0))


static func paved(s: float, off := 0.0) -> Vector3:
	var p := at(s, off)
	return Vector3(p.x, high(s), p.y)


## Whether something of hers goes over the lane there: the paving leaves room for it.
static func crossed(s: float) -> bool:
	for off: float in [-2.0, -1.0, 0.0, 1.0, 2.0]:
		if not Factory.column(Factory.world_to_cell(paved(s, off))).is_empty():
			return true
	return false


## Where a house stands: its floor, facing the lane, with the door at the uphill end.
static func plot(n: int) -> Transform3D:
	if n == BATH:
		var turn := plot(0).basis
		return Transform3D(turn * Basis(Vector3.UP, PI), Vector3(TOP.x, high(99.0) + 0.16, TOP.y) + turn * Vector3(3.1, 0, 8.5))
	var side: int = PLOTS[n][1]
	var p := at(PLOTS[n][0], OUT * side)
	var d := along()
	return Transform3D(Basis(Vector3.UP, -atan2(d.y, d.x) + (PI if side > 0 else 0.0)), Vector3(p.x, high(PLOTS[n][0] + 1.45) - 0.02, p.y))


## In front of its door, on the paving.
static func step(n: int) -> Vector3:
	if n == BATH:
		return Vector3(TOP.x, high(99.0), TOP.y) + plot(0).basis * Vector3(2.2, 0, 4.2)
	return paved(PLOTS[n][0] + 1.45, (HALF - 0.45) * PLOTS[n][1])


## Whether a tree would be in the way. It isn't planted there, from the first day, so that none has to go.
static func keeps(p: Vector2) -> bool:
	if p.distance_to(TOP) < 13.0:
		return true
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, at(2.0), at(34.0))) < 11.5


static func asked() -> bool:
	return StoryState.has_flag("lane:asked")


static func wants_asking() -> bool:
	return Warmth.stage() > 0 and not asked()


static func wants_telling() -> bool:
	return stands(0) and StoryState.has_flag("lane:came:0") and not StoryState.has_flag("lane:told")


static func mark() -> int:
	for k in MARKS.size():
		if StoryState.has_flag("lane:mark:%d" % k):
			return k
	return -1


static func begun() -> bool:
	return mark() >= 0


static func stands(n: int) -> bool:
	return StoryState.has_flag("lane:house:%d" % n)


static func many() -> int:
	return range(PLOTS.size()).filter(stands).size()


## Houses that the Gate's warmth would carry, and that don't stand yet.
static func due() -> Array:
	if not begun():
		return []
	var out := range(mini(Warmth.stage() * A_STAGE, PLOTS.size())).filter(func(n: int) -> bool: return not stands(n))
	if Warmth.stage() >= 2 and many() >= 4 and not stands(BATH):
		out.append(BATH)
	return out


static func hint(what: String) -> String:
	if what.begins_with("take"):
		return "E  %s. Put this one in the gap" % MARKS[int(what.trim_prefix("take"))][1]
	if what.begins_with("stone"):
		var k := int(what.trim_prefix("stone"))
		return "Yours. It's a little warmer than the others" if k == 6 else STONES[k][1]
	if what in ["tub", "why"]:
		return BathHouse.hint(what)
	if what.begins_with("home"):
		var who: String = HOMES[int(what.trim_prefix("home"))][0]
		return "E  Knock" + (". ‘%s’, it says" % who if who != "" else ". There's no name on it")
	return "Kept for somebody. The hill's getting ready"


## What one hears at the door.
static func knock(n: int, turn: int) -> String:
	var says: Array = HOMES[n][1]
	return says[2] if Town.hour() >= 21.0 or Town.hour() < 6.5 else says[turn % 2]
