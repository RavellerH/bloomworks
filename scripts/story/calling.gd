class_name Calling
extends Node
## What the witch studied, and hardly anybody else did: arcane technology. A circle to hold a thing, letters
## to ask it, teeth to pass it on. It isn't explained to the player anywhere. She thinks of it when she has
## made something (Wonders), people have heard of it or haven't (Remarks), and at Cloudmere there's a desk.

const DESK := ["In the Smallest Desk", "ARCANE TECHNOLOGY\nThursdays, after tea. One desk.\n\nPupils, in the last hundred years:\n\n   Fern, who said it was like knitting\n   W. Tallow (two weeks)\n   a goat, by mistake\n   nobody\n   and you{, name}. Four years. Every Thursday.\n\nUnderneath, in the Headmistress's hand:\n\nIt isn't on the certificate. The printer had never been asked to include it, and wanted to know how to spell it.\n\nFirst pupil in sixty years. She asks a thing what it is before she asks what it does.\n\nI've nothing left to teach her.\n\nI never had very much to begin with.\n\nAnd inside the lid, cut with a hairpin:\n\nA CIRCLE TO HOLD IT\nLETTERS TO ASK IT\nTEETH TO PASS IT ON\nAND NEVER TAKE MORE THAN IT OFFERS"]
const MANY := 20
## What the story has told her -> what she makes of it, some while after, with her own subject in mind.
const LATER := [["chapter_1", "calling:tap"], ["chapter_2", "calling:gave"], ["chapter_5", "calling:took"], ["chapter_7", "calling:turned"]]
const WHILE := 45.0            # seconds of having nothing else on her mind

var main: Node
var _mulling := 0.0


func _ready() -> void:
	Factory.machine_added.connect(func(_cell: Vector2i): _look())
	Factory.storage_changed.connect(func(totals: Dictionary): _look(not totals.is_empty()))


func _process(delta: float) -> void:
	if not main.playing or main.player.controls_locked or main._scene.playing():
		return
	for note: Array in LATER:
		if StoryState.has_flag(note[0]) and not StoryState.has_flag(note[1]):
			_mulling += delta
			if _mulling > WHILE:
				_mulling = 0.0
				StoryState.set_flag(note[1])
			return


func _look(made := false) -> void:
	if not main.playing or StoryState.has_flag("calling:many"):
		return
	_mark("calling:first", not Factory.machines.is_empty())
	_mark("calling:goes", made and Factory.machines.size() >= 3)
	_mark("calling:many", Factory.machines.size() >= MANY)


func _mark(flag: String, so: bool) -> void:
	if so and not StoryState.has_flag(flag):
		StoryState.set_flag(flag)


## A game begun before any of this was told: what she has done already goes without saying.
func catch_up() -> void:
	if StoryState.has_flag("calling:first"):
		return
	_mark("calling:first", not Factory.machines.is_empty())
	_mark("calling:goes", Factory.machines.size() >= 3)
	for note: Array in LATER:
		_mark(note[1], StoryState.has_flag(note[0]) and not Factory.machines.is_empty())
	_mark("calling:many", Factory.machines.size() >= MANY)
