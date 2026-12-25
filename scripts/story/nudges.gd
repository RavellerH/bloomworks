class_name Nudges
## A little help with the story's puzzles, only when it's asked for (L), a bit more each time: how to
## look at it, how it works, and last an arrow over the thing to touch next.

const WORDS := {
	"stone": ["Each stone has an hour carved on it. What colour is the sky just then?",
		"Half a sun coming up is dawn, and dawn is rose. A sun high up is noon, and that's gold. A moon is night: violet. A stone hums when it's right.",
		"The stone under the arrow isn't right yet. Turn its crystal until it hums."],
	"vent": ["Don't ring yet. Stand where you can see all four, and wait for the long rest. Their song starts again after it.",
		"It's five breaths long, and the vent that begins it ends it as well. A wrong bell only means that you start over.",
		"Ring the bell under the arrow, and then follow it to the next."],
	"root": ["The light comes in from the west. Follow it to where it stops. The next stone is the one to turn.",
		"It has to leave on the east side of the middle row, toward the tree. It needn't go through every stone.",
		"Turn the stone under the arrow until the arrow moves on."],
	"lamp": ["The order makes no difference, and touching a lamp twice is the same as leaving it alone. So each is touched once, or not at all.",
		"Go row by row. If a lamp in one row is dark, the lamp behind it in the next row lights it, and leaves its neighbours in that row be.",
		"Touch the lamp under the arrow, and then follow it to the next."],
	"cup": ["The cups hold eight, five and three. A cup takes no more than it has room for, and the rest stays where it was.",
		"Fill the five from the eight, and the three from the five. That leaves two in the five, and two is worth keeping.",
		"The arrow is over the cup to lift, and after that over the one to pour into."],
	"wheel": ["Every wheel drags two of the three rings. Turn each of them once, and watch which.",
		"All three moons belong at the top. When one is there already, use the wheel that leaves it alone.",
		"Turn the wheel under the arrow until the arrow moves on."],
	"egg": ["Count first. Then knock once for each, and stop. It waits until you've stopped.", ""],
}

static var asked := 0        # how much help she has had with this one
static var _with := ""


## The puzzle the story is waiting at, or "".
static func puzzle() -> String:
	var kind: String = Chapter.current().get("object", "")
	if kind != _with:
		_with = kind
		asked = 0
	return kind if WORDS.has(kind) else ""


static func more() -> bool:
	return puzzle() != "" and asked < WORDS[puzzle()].size()


static func ask() -> void:
	if more():
		asked += 1


static func words() -> String:
	if puzzle() == "" or asked == 0:
		return ""
	if _with == "egg" and asked == 2:
		return "This time it knocked %s." % ["once", "twice", "three times", "four times"][Chapter.KNOCKS[Chapter.knock_round] - 1]
	return WORDS[_with][asked - 1]


## What to touch next, once she has asked for that much: "lamp:4", or "".
static func pointed() -> String:
	return next_move() if puzzle() != "" and asked == 3 else ""


static func next_move() -> String:
	match puzzle():
		"stone":
			for i in 3:
				if Chapter.stones[i] != Chapter.STONE_ANSWER[i]:
					return "stone:%d" % i
		"vent":
			return "vent:%d" % Chapter.BREATHS[Chapter.answered.size()]
		"root":
			return _root()
		"lamp":
			return _lamp()
		"cup":
			return _cup()
		"wheel":
			return _wheel()
	return ""


## The first stone on the way across that doesn't join the one before it to the one after.
static func _root() -> String:
	var way := _way_on([Chapter.ROOT_IN], 8)
	for i in way.size():
		var from := 8 if i == 0 else _side(way[i], way[i - 1])
		var to := 2 if i == way.size() - 1 else _side(way[i], way[i + 1])
		if Chapter._root_edges(way[i]) != from | to:
			return "root:%d" % way[i]
	return ""


static func _side(from: int, to: int) -> int:
	return {-4: 1, 1: 2, 4: 4, -1: 8}[to - from]


## The way through the stones as far as it has got, carried on to the far side: [] if it can't be.
static func _way_on(so_far: Array, came: int) -> Array:
	var at: int = so_far[-1]
	var straight: bool = Chapter.ROOTS[at] in [5, 10]
	for side: int in [2, 1, 4, 8]:
		var across: bool = side | came in [5, 10]
		if side == came or across != straight:
			continue
		if at == Chapter.ROOT_OUT and side == 2:
			return so_far
		var x: int = at % 4 + {2: 1, 8: -1}.get(side, 0)
		var y: int = at / 4 + {4: 1, 1: -1}.get(side, 0)
		if x < 0 or x > 3 or y < 0 or y > 2 or y * 4 + x in so_far:
			continue
		var whole := _way_on(so_far + [y * 4 + x], {1: 4, 4: 1, 2: 8, 8: 2}[side])
		if not whole.is_empty():
			return whole
	return []


static func _lamp() -> String:
	for touched in 512:
		var right := true
		for k in 9:
			var on: bool = Chapter.lamps[k]
			for i in 9:
				if touched >> i & 1 and absi(k % 3 - i % 3) + absi(k / 3 - i / 3) <= 1:
					on = not on
			right = right and on
		if right:
			for i in 9:
				if touched >> i & 1:
					return "lamp:%d" % i
	return ""


static func _cup() -> String:
	var start: Array = Chapter.cups.duplicate()
	var seen := {start: true}
	var look := [[start, []]]
	while not look.is_empty():
		var here: Array = look.pop_front()
		if here[0] == Chapter.CUPS_SHARED:
			var pour: Array = here[1]
			if Chapter.lifted < 0:
				return "cup:%d" % pour[0]
			return "cup:%d" % (pour[1] if Chapter.lifted == pour[0] else Chapter.lifted)
		for a in 3:
			for b in 3:
				var n := mini(here[0][a], Chapter.CUP_SIZES[b] - here[0][b]) if a != b else 0
				if n > 0:
					var then: Array = here[0].duplicate()
					then[a] -= n
					then[b] += n
					if not seen.has(then):
						seen[then] = true
						look.append([then, here[1] if not here[1].is_empty() else [a, b]])
	return ""


static func _wheel() -> String:
	var best := ""
	var least := 99
	for turns in 512:
		var by := [turns % 8, turns / 8 % 8, turns / 64]
		var at: Array = Chapter.rings.duplicate()
		for i in 3:
			for ring: int in Chapter.WHEELS[i]:
				at[ring] = (at[ring] + by[i]) % 8
		if at == [0, 0, 0] and by[0] + by[1] + by[2] < least:
			least = by[0] + by[1] + by[2]
			best = "wheel:%d" % (0 if by[0] > 0 else (1 if by[1] > 0 else 2))
	return best
