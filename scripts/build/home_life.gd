class_name HomeLife
extends Node
## Small moments with the things at home: a page out of a book, a record on the gramophone, warm hands by
## the fire. They cost nothing, give nothing and are never asked for.

## what -> the words for E, her gesture, a sound and how loud, and what comes of it, in turn.
## glow: a little light over it. serve: something to hold, one of SpellWheel.SNACKS. tune: "record" or "box".
const MOMENTS := {
	"bookshelf": {"hint": "Take a book down", "does": "think", "sound": ["page", -6.0], "lines": ["“...and so she opened the window, and the whole summer came in.” You put it back where you'll find it again", "Somebody has pressed a violet at page ninety. It might have been you", "The one with the blue back. You know how it ends. You read the end anyway", "A recipe for plum cake, being used as a bookmark in a book about dragons"]},
	"books": {"hint": "Read a page", "does": "think", "sound": ["page", -6.0], "lines": ["One page. ...Three pages. ...All right, the chapter", "“Never hurry a potion or a friend.” Underlined twice, in green", "It opens by itself at the part you like best"]},
	"bread": {"hint": "Break off a bit", "does": "sniff", "sound": ["rustle", -12.0], "lines": ["The crust, naturally. The crust is the cook's", "Still soft in the middle", "Only to see whether it's as good as yesterday's. It is"]},
	"cake_stand": {"hint": "Have a slice", "serve": ["cake", "tart", "bun"], "lines": ["A small slice. Then the slice next to it, so that it isn't lonely", "Cake, on a day that is nobody's birthday. The best sort", "You leave the piece with the cherry for somebody. ...You go back for the piece with the cherry"]},
	"fireplace": {"hint": "Warm your hands", "does": "clap", "sound": ["hearth", -10.0], "glow": "ffb066", "lines": ["The warmth goes in at the fingers, and gets as far as the shoulders", "There's a dragon in the embers, if you look at it sideways", "It pops, and settles, and goes on"]},
	"ever_hearth": {"hint": "Warm your hands", "does": "clap", "sound": ["hearth", -10.0], "glow": "ffb066", "lines": ["It has never once gone out. It seems to be rather proud of that", "Warm right through, like bread", "You tell it about your day. It's a good listener, for a fire"]},
	"wood_stove": {"hint": "Cook something", "serve": ["soup", "cocoa", "tea"], "sound": ["pour", -10.0], "lines": ["A small pan, a slow stir, and nowhere to be", "It's only for one. You use the good spoon anyway", "The window steams up. You draw a star on it"]},
	"bread_oven": {"hint": "Cook something", "serve": ["bun", "tart"], "sound": ["hearth", -12.0], "lines": ["Golden on top. You'd be a fool to wait until it cools", "The whole house smells of it by now", "One came out crooked. That's the one that is yours"]},
	"cauldron_deco": {"hint": "Give it a stir", "does": "conjure", "sound": ["bubble", -8.0], "glow": "8dffb0", "lines": ["It goes green, and then a happier green", "Seven times to the right. Once to the left, for luck", "It isn't for anything. It just likes being stirred"]},
	"gold_cauldron": {"hint": "Give it a stir", "does": "conjure", "sound": ["bubble", -8.0], "glow": "ffd76a", "lines": ["It hums a little, deep down, the way it did on the first day", "Your face in the gold: rounder, and very pleased", "For a moment, everything in the room has a golden edge"]},
	"mirror": {"hint": "Look in the mirror", "does": "hair", "sound": ["cloth", -14.0], "lines": ["There you are", "You try the face you make when you're listening. It's a kind one", "A bit of leaf in your hair. You decide to leave it. It suits you"]},
	"globe": {"hint": "Give it a spin", "does": "point_up", "sound": ["rustle", -12.0], "lines": ["Round it goes. Your finger comes down on the sea. It's nearly all sea", "Your finger comes down on Moonwell. It's a good sign, or a small globe", "Here be snails, it says, in very small letters"]},
	"orrery": {"hint": "Set it going", "does": "look", "sound": ["tap", -10.0], "glow": "ffe2a0", "lines": ["The little moon catches up with the little world, and goes by, and waves", "Everything goes round something. You've got a kettle", "A whole year in about a minute. It's a very pretty one"]},
	"snow_globe": {"hint": "Shake it", "does": "clap", "sound": ["tap", -14.0], "glow": "e8f4ff", "lines": ["It snows on the little house. There's a light on in the window. It wasn't on before", "All the snow goes up, thinks about it, and comes down", "Somewhere in there, somebody very small is putting on their boots"]},
	"moira_bench": {"hint": "Try the drawer", "does": "think", "sound": ["tap", -10.0], "lines": ["You pull at the drawer. It doesn't move, and there's no keyhole. Only a small brass moon", "Gran's workbench. There are old burn marks all over the top, and her tools are still in their rack", "You knock on the drawer. There's something in there. It sounds like paper"]},
	"writing_desk": {"hint": "Write a line", "does": "think", "sound": ["page", -6.0], "lines": ["“Dear nobody in particular. It was a good day, and I wanted to tell someone.”", "A list. One: finish the list. You cross it out at once", "You draw a cat in the margin. It's better than the letter", "You write down something nice that somebody said, so that you'll have it"]},
	"grandfather_clock": {"hint": "Listen to it", "does": "look", "sound": ["tap", -10.0], "lines": ["Tick. ...It takes its time over the tock", "It's four minutes slow. Nobody has the heart to tell it", "You breathe along with it for a while"]},
	"clock": {"hint": "See what time it is", "does": "look", "sound": ["tap", -12.0], "lines": ["It's {time}. There's time", "It's {time}, says the small hand. The big hand says that it doesn't matter", "It's {time}. The moon on the dial winks"]},
	"star_fountain": {"hint": "Trail your fingers in it", "does": "point_up", "sound": ["trickle", -8.0], "glow": "9fd8ff", "lines": ["Cold, and then not cold. A few of the lights come up to look at your fingers", "You think of somebody. You hope that they're having a nice day", "It sounds like people talking happily in another room"]},
	"plant": {"hint": "Say something nice to it", "does": "giggle", "sound": ["rustle", -10.0], "lines": ["You tell it that it's looking well. It is, now", "A new leaf! It's still rolled up, like a very small umbrella", "You turn it round, so that the other side can have some window"]},
	"vase": {"hint": "Smell the flowers", "does": "sniff", "sound": ["breath", -14.0], "lines": ["Like the lane behind the bakery, in the first week of spring", "You move one a little to the left. Yes. There", "A very small beetle is living in the third one. You wish it good day"]},
	"crystal": {"hint": "Hold it to the light", "does": "point_up", "sound": ["spell", -16.0], "glow": "cdb8ff", "lines": ["A small rainbow gets out, and hides on the ceiling", "It's warm on one side. It's always the same side", "If you hold it to your ear, it's thinking"]},
	"gramophone": {"hint": "Put on a record  (again for the next one)", "does": "nod", "sound": ["tap", -10.0], "tune": "record", "lines": [""]},
	"music_box": {"hint": "Wind it up", "does": "heart", "tune": "box", "lines": ["It remembers most of the tune, and makes up the rest", "It sings very quietly, as if somebody were asleep", "The last note always comes a little late, like a wave at the end of the road"]},
	"mailbox": {"hint": "Write to your friends"},
	"fish_pond": {"hint": "Look who's in the pond", "does": "look", "sound": ["bubble", -12.0], "lines": ["Nobody lives here yet. There's a fishing rod at the Boathouse on Starfall Lake", "Two water lilies, and your own face. There's room for a fish", "It's a very good pond. It only wants somebody to swim in it"]},
	"aquarium": {"hint": "Look who's in the tank", "does": "look", "sound": ["bubble", -14.0], "lines": ["Nobody lives here yet. There are rods by the rivers and the sea, and at the Boathouse", "Clean water, a stone arch, and nobody to swim through it yet", "The plants are doing well. All it needs now is a fish"]},
}
const RECORDS := [["theme", "Moonwell in the Morning"], ["market", "Saturday at the Stalls"], ["lake", "Barefoot by the Lake"], ["town_night", "Lanterns, Slowly"], ["caravan", "Seven Wagons"], ["meadow", "Lying in the Clover"]]
const OFF := "The needle lifts. The quiet comes back, and sits down"

static var _turn := {}               # what -> which line comes next
static var _record := -1             # which one is on, or -1
static var _until := 0               # when it will have run out, in milliseconds

var main: Node


## The words for E, or "" for a thing that is only there to be looked at.
static func hint(type: String) -> String:
	return MOMENTS.get(Decor.kind(type), {}).get("hint", "")


## Whether a record is on: people get up and dance to it.
static func music() -> bool:
	return _record >= 0 and Time.get_ticks_msec() < _until


static func line(type: String) -> String:
	type = Decor.kind(type)
	var lines: Array = MOMENTS[type].lines
	var i: int = _turn.get(type, 0)
	_turn[type] = i + 1
	return lines[i % lines.size()].replace("{time}", Town.clock_text().right(5))


func use(id: int, small := false) -> void:
	var it: Dictionary = Decor.items[id]
	if it.type in HomeKitchen.STOVES and not small:
		main.build.home_kitchen.open(id)
		return
	if it.type == "mailbox":
		main._tea.open_letters()
		return
	var player: CharacterBody3D = main.player
	var wheel: SpellWheel = main.get_node("SpellWheel")
	var about: Dictionary = MOMENTS[Decor.kind(it.type)]
	var middle: Vector3 = it.pos + Vector3(0, Decor.box(it).y * 0.7, 0)
	var way := (middle - player.global_position).slide(Vector3.UP)
	if player.resting == "" and way.length() > 0.1:
		var to := atan2(-way.x, -way.z)
		create_tween().tween_property(player._model, "rotation:y", player._model.rotation.y + angle_difference(player._model.rotation.y, to), 0.25).set_trans(Tween.TRANS_SINE)
	if about.has("sound"):
		Sound.at(about.sound[0], middle, about.sound[1], 0.05)
	if it.type == "wood_stove":
		var caught := Fishing.cook()
		if caught != "":
			wheel.serve("fish")
			main.build.say("%s, fried in butter, with the skin gone crisp" % Fishing.KINDS[caught].name)
			return
	if about.has("serve"):
		wheel.serve(about.serve[int(_turn.get(it.type, 0)) % about.serve.size()])
	else:
		player.grace(about.does)
	if it.type in ["fish_pond", "aquarium"]:
		var here: Array = Fishing.living_in(id).map(func(one: Array) -> String: return one[1])
		main.build.say(line(it.type) if here.is_empty() else "%s come%s up to see whether it's you" % [here[0] if here.size() == 1 else ", ".join(here.slice(0, -1)) + " and " + here[-1], "s" if here.size() == 1 else ""])
		return
	if about.has("glow"):
		player._light._burst(middle, Color(about.glow), 14, 0.2, 0.7, Vector3(0, 0.5, 0), 0.06)
	match about.get("tune", ""):
		"record":
			_put_on()
			return
		"box":
			wheel._tune()
	main.build.say(line(it.type))


func _put_on() -> void:
	_record = _record + 1 if music() else maxi(_record, 0)
	if _record >= RECORDS.size():
		_record = -1
		Music.moment("", 0.0)
		main.build.say(OFF)
		return
	var long: float = (load(Music.PATH % RECORDS[_record][0]) as AudioStream).get_length()
	_until = Time.get_ticks_msec() + int(long * 1000.0)
	Music.moment(RECORDS[_record][0], long)
	main.build.say("♪ %s" % RECORDS[_record][1])
