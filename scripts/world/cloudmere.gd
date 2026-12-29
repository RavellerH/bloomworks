class_name Cloudmere
extends Node3D
## The School of Practical Magic, on five islands above the clouds. A new game begins here on the day
## she finishes: the headmistress hands her a certificate and a letter, her broom hangs on the landing
## terrace, and five rings show the way down to Moonwell. Later a ring over her plot leads back up.
## Nothing of it is built until somebody is there (see CloudIsles). The school's front looks along +Z.

signal said(text: String)
signal invited                  # she has the letter with the key in it in her hands
signal went_down(first: bool)
signal talk(who: Node3D)         # to somebody indoors
signal slept(at: Vector3)

const AT := Vector3(520, 520, -560)
const CLOUDS := -45.0        # where the floor of cloud is, from the court
const HIGH := 300.0          # anything above this is up there
const REACH := 235.0
## id: [middle, radius, seed]
const ISLES := {
	"court": [Vector3(0, 0, 0), 29.0, 3], "terrace": [Vector3(-43, -3.5, 29), 13.0, 5], "cherry": [Vector3(43, -4.0, 27), 11.0, 8],
	"garden": [Vector3(-46, 4.0, -22), 13.5, 11], "tower": [Vector3(45, 4.5, -22), 11.0, 14],
}
const HEAD := Vector3(0.9, 0, -0.6)          # where the headmistress stands
const RACK := Vector3(-49.0, -3.5, 22.5)
## Each ring: how far out from the terrace, and how high over it.
const RINGS := [[16.0, 2.5], [40.0, 5.0], [70.0, -7.0], [100.0, -20.0], [130.0, -33.0]]
const WIDE := 3.7            # of a ring
const INDOORS := Vector3(0, 170, 0)   # where the rooms are, from the court
const BARS := 4              # of Moonsilver, to keep the given piece company
const PORCH := Vector3(1.0, 1.3, -5.3)
const HOME_RING := Vector3(-47, 44, 81)
## Her friends: where they stand, which way they look, who they are, and what they say on the day.
const FRIENDS := [[Vector3(-7.5, 0, 3.5), 2.2, "Folk_A", "You did it! We ALL did it! Does your hat feel heavier? Mine feels heavier!"], [Vector3(-6.4, 0, 2.6), -0.9, "Folk_C", "I'm off to a lighthouse, and she's off to a bakery. And you've got a whole workshop! You have to write to us!"],
	[Vector3(7.8, 0, 1.6), -1.5, "Folk_B", "Oh, and I was sick on the landing terrace in my first year. Third flagstone. They've put a plant on it."]]
const CERTIFICATE := ["THE SCHOOL OF PRACTICAL MAGIC", "CERTIFICATE OF GRADUATION\n\nKnow all who read this page, and the other one with the tea stain,\n\nThat our witch{, name}, has successfully completed her studies in Potions, Broomcraft, Listening, and the rather important art of Tidying Up Afterwards.\n\nBy the authority of this school, she is hereby declared a fully graduated witch, free to practise her craft without further supervision.\n\nOne examiner was briefly on fire during the final examination. He assures us it was, in his words, a very good fire.\n\nCelandine\nHeadmistress, The School of Practical Magic\n\nIssued under the seal of the Academy."]

var player: CharacterBody3D
var scene: Cutscene
var pages: CanvasLayer
var _isles: CloudIsles
var _rooms: SchoolRooms
var _glass: Glasshouse
var _next := 0
var _going := false              # on the way up or down
var _home: Node3D
var _look := 0.0
var _hour := 24.0


static func up(p: Vector3) -> bool:
	return p.y > HIGH


static func inside(p: Vector3) -> bool:
	return p.y > AT.y + 120.0


## Whether the school has its doors open to her.
static func welcome() -> bool:
	return StoryState.has_flag("chapter_1")


## The way from the terrace to Moonwell, over the ground.
static func way() -> Vector3:
	return (Vector3(0, 0, -60) - AT - ISLES.terrace[0]).slide(Vector3.UP).normalized()


static func ring_at(i: int) -> Vector3:
	return ISLES.terrace[0] + way() * RINGS[i][0] + Vector3(0, RINGS[i][1], 0)


# ---- the first day, as the HUD's guide ----

func on() -> bool:
	return StoryState.has_flag("cloud_open") and not StoryState.has_flag("cloud_down")


func step() -> String:
	if not StoryState.has_flag("cloud_met"):
		return "meet"
	if not StoryState.has_flag("cloud_broom"):
		return "broom"
	return "rings" if player.flying or _next > 0 else "fly"


func title() -> String:
	return "The last day of school  ·  %d of 4" % (["meet", "broom", "fly", "rings"].find(step()) + 1)


func words() -> String:
	return {"meet": "Beyond the dormitory island, the academy's great towers rise above the clouds. The Headmistress is waiting in front of the dormitory doors", "broom": "Your broom is waiting on the landing terrace, just across the bridge of light",
		"fly": "Up you get! Come on, old thing. You've been waiting for this day as long as I have!", "rings": "The graduation flight is a tradition. Through the floating rings, past the towers, and down through the great opening in the clouds"}[step()]


func keys() -> Array:
	match step():
		"meet":
			return [["W A S D", "Walk"], ["Mouse", "Look"], ["E", "Talk"]]
		"broom":
			return [["E", "Take your broom"]]
		"fly":
			return [["F", "Get on the broom"]]
	return [["Space", "Up"], ["Ctrl", "Down"], ["Shift", "Faster"]]


func target() -> Vector3:
	return AT + {"meet": HEAD, "broom": RACK, "fly": ISLES.terrace[0], "rings": ring_at(mini(_next, RINGS.size() - 1)) - Vector3(0, 2.2, 0)}[step()]


func _unhandled_input(event: InputEvent) -> void:
	if on() and not _going and not player.controls_locked and event.is_action_pressed("skip_guide"):
		get_viewport().set_input_as_handled()
		_leave()


# ---- coming and going ----

func _ready() -> void:
	_home = CloudIsles.hoop(1.0)
	_home.position = HOME_RING
	_home.visible = false
	add_child(_home)


func _raise() -> void:
	if _isles:
		return
	_isles = CloudIsles.new()
	_isles.position = AT
	_isles.anims = player.ANIMS
	add_child(_isles)
	_show_hoops()


func begin() -> void:
	StoryState.set_flag("cloud_open")
	_raise()
	_put(Vector3(2.0, 0.1, 14.5), 0.0)
	var c := AT
	scene.kept = "The last day of school"
	scene.plain = true
	scene.play([
		{"from": c + Vector3(-34, 42, 128), "to": c + Vector3(-14, 31, 104), "look": c + Vector3(24, 19, 0), "time": 6.5, "fov": 48.0,
			"text": "By the time you were dressed, the whole court was full of hats."},
		{"from": c + Vector3(-9, 2.2, 23), "to": c + Vector3(-6, 2.6, 20), "look": c + Vector3(2, 7, -14), "look_to": c + Vector3(7, 13, -14), "time": 5.5, "fov": 54.0,
			"text": "It teaches practical magic to young witches and wizards, and its great bell rings whenever a student graduates."},
		{"from": c + Vector3(3.6, 1.3, 11.4), "to": c + Vector3(3.0, 1.5, 12.0), "look": c + Vector3(2.0, 1.3, 14.5), "time": 5.0, "fov": 40.0,
			"text": StoryState.address("Today, the bell is ringing for you{, name}."), "at": 0.0, "act": func(): Sound.play("crossing", -8.0)},
	])


## Up through the ring over her plot.
func visit() -> void:
	_veil(func():
		_raise()
		_put(ISLES.terrace[0] - way() * 2.0 + Vector3(0, 0.1, 0), atan2(way().x, way().z))
		said.emit("Cloudmere. The bell hasn't changed. Dive into the clouds when you want to go home"))


func go_in() -> void:
	Sound.play("door", -8.0)
	_veil(func():
		if _rooms == null:
			_rooms = SchoolRooms.new()
			_rooms.position = AT + INDOORS
			add_child(_rooms)
			_rooms.lesson.said.connect(func(text: String): said.emit(text))
		_rooms.folk.arrive()
		_rooms.pin_up()
		_show_rooms(true)
		_put(INDOORS + Vector3(0, 0.05, 4.3), 0.0)
		if not StoryState.has_flag("school_in"):
			StoryState.set_flag("school_in")
			said.emit("It smells exactly the same. Floor polish, and toast, and a little bit of lightning"))


func go_in_glass() -> void:
	Sound.play("door", -8.0)
	_veil(func():
		if _glass == null:
			_glass = Glasshouse.new()
			_glass.player = player
			_glass.position = AT + INDOORS
			_glass.said.connect(func(text: String): said.emit(text))
			add_child(_glass)
		_show_rooms(false)
		_glass.arrive()
		_show(_glass, true)
		_put(INDOORS + Vector3(0, 0.05, 6.4), 0.0))


## Which way the glasshouse's door looks.
static func glass_way() -> Vector3:
	return (Vector3(0, 0, 11) - ISLES.garden[0]).slide(Vector3.UP).normalized()


## A spark, wherever it went.
func spark(point: Vector3) -> void:
	if _glass and _glass.visible:
		_glass.spark(point)


func go_out() -> void:
	Sound.play("door", -8.0)
	_veil(func():
		_show_rooms(false)
		_put(PORCH, PI))


func _show_rooms(on: bool) -> void:
	_show(_rooms, on)
	if on:
		_show(_glass, false)


## A place that isn't being visited is neither seen nor stood on.
func _show(place: Node3D, on: bool) -> void:
	if place == null:
		return
	place.visible = on
	place.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for body: CollisionObject3D in place.find_children("*", "CollisionObject3D", true, false):
		if not body.has_meta("layer"):
			body.set_meta("layer", body.collision_layer)
		body.collision_layer = body.get_meta("layer") if on else 0


func _leave() -> void:
	if _going:
		return
	var first := on()
	Sound.play("whoosh", -6.0)
	_veil(func():
		StoryState.set_flag("cloud_down")
		StoryState.set_flag("cloud_broom")
		_next = 0
		_show_hoops()
		if not first:
			player.global_position = HOME_RING + Vector3(12, 6, 8)
			player.velocity = Vector3.ZERO
			player.set_flying(true)
		went_down.emit(first))


## White, as it is inside a cloud.
func _veil(then: Callable) -> void:
	_going = true
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var white := ColorRect.new()
	white.color = Color(1.0, 0.97, 0.95, 0.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(white)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(white, "color:a", 1.0, 0.45)
	tw.tween_callback(func():
		player.controls_locked = false
		then.call())
	tw.tween_interval(0.35)
	tw.tween_property(white, "color:a", 0.0, 1.1)
	tw.tween_callback(func():
		layer.queue_free()
		_going = false)


func _put(at: Vector3, yaw: float) -> void:
	player.stand_up()
	player.set_flying(false)
	player.global_position = AT + at
	player.velocity = Vector3.ZERO
	player._model.rotation.y = yaw
	player._yaw.rotation.y = yaw


func _physics_process(delta: float) -> void:
	var p := player.global_position
	var hour := Town.hour()
	if _hour < 18.0 and hour >= 18.0 and hour < 18.5 and StoryState.has_flag("bell_mended") and not scene.playing():
		Sound.play("great_bell", -6.0 if up(p) else -17.0)
	_hour = hour
	var high := up(p) and not Hollow.within(p) and not Mirrormere.within(p) and FarPlace.at(p) == null
	if high:
		_raise()
	var eye := get_viewport().get_camera_3d()
	if _isles:
		_isles.show_up(up(eye.global_position) and not Hollow.within(eye.global_position) and not Mirrormere.within(eye.global_position) and FarPlace.at(eye.global_position) == null if eye else high)
	if not high:
		_home.visible = StoryState.has_flag("cloud_down") or StoryState.has_flag("first_potion_brewed")
		if eye and _home.visible:
			var off := (eye.global_position - HOME_RING).slide(Vector3.UP)
			if off.length() > 0.5:
				_home.look_at(HOME_RING - off)
		if _home.visible and player.flying and not _going and not scene.playing() and p.distance_to(HOME_RING) < WIDE:
			Sound.play("crossing", -8.0)
			visit()
		return
	if _going or scene.playing():
		return
	if inside(p):
		if not (_rooms and _rooms.visible) and not (_glass and _glass.visible):   # a game saved in here
			go_in()
		elif player.flying:
			player.set_flying(false)
			said.emit("Not indoors. There was a rule about it, and the rule was about you")
		elif p.y < AT.y + INDOORS.y - 3.0:
			_put(INDOORS + Vector3(0, 0.05, 4.3), 0.0)
		return
	var here := p - AT
	if player.flying and not StoryState.has_flag("cloud_broom") and on():
		player.set_flying(false)
		said.emit("Your broom is on the landing terrace. It's the one with the violet ribbon")
	if here.y < CLOUDS + 7.0:
		_leave()
		return
	if not player.flying and here.y < -9.0:   # off the edge
		if on() and not StoryState.has_flag("cloud_broom"):
			_put(Vector3(2.0, 0.1, 12.0), 0.0)
			said.emit("The cloud thinks better of it, and puts you back")
		else:
			player.set_flying(true)
			said.emit("Your broom gets there first")
	var out := Vector2(here.x, here.z)
	if out.length() > REACH:
		out = out.normalized() * REACH
		player.global_position.x = AT.x + out.x
		player.global_position.z = AT.z + out.y
	if on() and player.flying and _next < RINGS.size() and here.distance_to(ring_at(_next)) < WIDE + 0.6:
		Sound.play("note", -5.0, 1.0 + _next * 0.12)
		_next += 1
		_show_hoops()
		if _next == RINGS.size():
			_leave()
		elif _next == 2:
			said.emit("Now Ctrl, and down. Follow the rings")
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		_isles.tint()


func _show_hoops() -> void:
	if _isles:
		_isles.show_hoops(_next if on() else RINGS.size(), not StoryState.has_flag("cloud_broom"))


# ---- talking and taking ----

func hint(what: String) -> String:
	match what.get_slice(":", 0):
		"head":
			return "E  Talk to the headmistress"
		"friend":
			return "E  Say goodbye" if on() else "E  Say hello"
		"broom":
			return "E  Take your broom" if _isles.own.visible else ""
		"door":
			return "" if on() else "E  Go in"
		"out":
			return "E  Go out to the court"
		"person":
			return "E  Talk to %s" % SchoolFolk.WHO[what.get_slice(":", 1)].name
		"names":
			return "E  Read the names by your bed"
		"panel":
			return "E  Pull the loose panel" if StoryState.has_flag("school_asked") else "It has never sat quite straight"
		"bed":
			return "E  Sleep in your old bed"
		"slate":
			return "E  Read the board"
		"desk":
			return "E  Look in the smallest desk"
		"glass":
			return "" if on() else ("E  Go into the glasshouse" if StoryState.has_flag("glass_open") else "The glasshouse. It's raining in there, in one corner")
		"glassout", "puff", "pot", "storm":
			return _glass.hint(what)
		"ing", "brew":
			return _rooms.lesson.hint(what)
	return ""


func use(what: String) -> void:
	match what.get_slice(":", 0):
		"friend":
			said.emit("“%s.”" % FRIENDS[what.get_slice(":", 1).to_int()][3] if on() else "“We're second-years. We've been told not to stare. Is it true about the examiner?”")
			Sound.at("voice_hello", player.global_position, -8.0, 0.1)
		"broom":
			if not _isles.own.visible:
				return
			if not StoryState.has_flag("cloud_met"):
				said.emit("The headmistress would like a word first. She's by the great doors")
				return
			StoryState.set_flag("cloud_broom")
			_show_hoops()
			Sound.play("found", -8.0)
			said.emit("Your own broom. It hums a little when you pick it up. F gets on, and off again")
		"head":
			_talk()
		"door":
			if on():
				return
			if welcome():
				go_in()
			else:
				said.emit("Lessons. You can hear somebody reciting, and somebody else being right. They'll write when you can come")
		"out":
			go_out()
		"person":
			talk.emit((_glass if _glass and _glass.visible else _rooms).folk.person(what.get_slice(":", 1)))
		"names":
			StoryState.set_flag("school_names")
			pages.open(Chapter.PAGES.school_names.map(_address))
		"panel":
			if StoryState.has_flag("school_asked"):
				StoryState.set_flag("school_note")
				pages.open(Chapter.PAGES.school_note.map(_address))
			else:
				said.emit("There's something behind it. Tansy would know. Tansy knows everything that's behind anything")
		"bed":
			slept.emit(AT + INDOORS + SchoolRooms.BED)
		"slate":
			if Glasshouse.done():
				pages.open(SchoolLesson.BOARD)
			else:
				said.emit("“A potion is finished when it stops asking.” Somebody has drawn a frog underneath")
		"desk":
			StoryState.set_flag("calling:desk")
			pages.open(Calling.DESK.map(_address))
		"glass":
			if StoryState.has_flag("glass_open"):
				go_in_glass()
		"glassout":
			Sound.play("door", -8.0)
			_veil(func():
				_show(_glass, false)
				_put(ISLES.garden[0] + glass_way() * 8.2 + Vector3(0, 0.1, 0), atan2(-glass_way().x, -glass_way().z)))
		"pot", "storm":
			_glass.use(what)
		"ing", "brew":
			_rooms.lesson.use(what)


## The bell: the piece that was given, and enough of its own kind to hold it.
func _bell() -> void:
	var missing: int = Factory.bag_missing({"moonsilver_bar": BARS}).get("moonsilver_bar", 0)
	var c := AT + HEAD
	var h := c + Vector3(0, 1.36, 0)
	var over := {"from": c + Vector3(1.25, 1.72, 3.2), "to": c + Vector3(1.05, 1.62, 2.9), "look": h, "fov": 38.0}
	var close := {"from": c + Vector3(-0.85, 1.42, 1.85), "to": c + Vector3(-0.70, 1.40, 1.75), "look": h - Vector3(0, 0.10, 0), "fov": 34.0}
	_put(HEAD + Vector3(0.2, 0.1, 1.9), 0.0)
	_isles.head_talks(true)
	if missing > 0:
		scene.play([[over, "Headmistress Celandine: “Is that… Give it here. No, don't. Let me look at it in your hand. It's humming.”"],
			[close, "“She did find somebody to ask, then. It's too small to mend a bell by itself, dear. It'll want company of its own kind. Moonsilver, %s.”" % ("%d bars" % BARS if missing == BARS else "%d more" % missing)],
		].map(func(l: Array) -> Dictionary: return l[0].merged({"time": clampf(l[1].length() * 0.058, 4.5, 8.0), "text": l[1]})))
		scene.ended.connect(func(): _isles.head_talks(false), CONNECT_ONE_SHOT)
		return
	Factory.spend({"moonsilver_bar": BARS})
	var bell := AT + CloudIsles.SCHOOL + Vector3(7.0, 16.6, 2.9)
	var town := Town.PLAZA
	scene.kept = "The evening the bell was heard"
	scene.play([
		{"from": over.from, "to": over.to, "look": h, "fov": 38.0, "time": 6.5, "text": "Headmistress Celandine: “All right. Everybody out of the tower. Basil, OUT of the tower.”"},
		{"from": bell + Vector3(-9, -3, 13), "to": bell + Vector3(-6, -1, 9), "look": bell, "fov": 46.0, "time": 7.0, "at": 0.4, "act": func(): Sound.play("wake", -6.0),
			"text": "It took one night and most of the kitchen. The small piece went in last. Nobody poured it. It went by itself."},
		{"from": bell + Vector3(4, 2, 16), "to": bell + Vector3(9, 6, 30), "look": bell, "fov": 50.0, "time": 7.0, "at": 0.8, "act": func(): Sound.play("great_bell", -3.0),
			"text": "And in the morning, somebody small was allowed to pull the rope."},
		{"from": town + Vector3(-13, 5.5, 19), "to": town + Vector3(-9, 4.5, 15), "look": town + Vector3(0, 2.5, 0), "fov": 50.0, "time": 7.0, "at": 0.6, "act": func(): Sound.play("great_bell", -12.0),
			"text": "A long way down, in Moonwell, everybody in the square stopped, and looked up."},
		{"from": close.from, "to": close.to, "look": close.look, "fov": 34.0, "time": 8.0, "at": 1.2, "act": func(): Sound.play("hand_bell", -9.0, 0.5),
			"text": "Headmistress Celandine: “Listen. No, wait. ...There. Do you hear? Somebody's ringing one back.”"},
	])
	scene.ended.connect(func():
		_isles.head_talks(false)
		StoryState.set_flag("bell_mended")
		Shops.coins += 200
		Shops.changed.emit()
		said.emit("The bell carries again. You'll hear it at home now, at six of an evening"), CONNECT_ONE_SHOT)


func _talk() -> void:
	if not on() and StoryState.has_flag("bell_silver") and not StoryState.has_flag("bell_mended"):
		_bell()
		return
	var first := on() and not StoryState.has_flag("cloud_met")
	var c := AT + HEAD
	var h := c + Vector3(0, 1.36, 0)
	_put(HEAD + Vector3(0.2, 0.1, 1.9), 0.0)
	var over := {"from": c + Vector3(1.25, 1.72, 3.2), "to": c + Vector3(1.05, 1.62, 2.9), "look": h, "fov": 38.0}
	var close := {"from": c + Vector3(-0.85, 1.42, 1.85), "to": c + Vector3(-0.70, 1.40, 1.75), "look": h - Vector3(0, 0.10, 0), "fov": 34.0}
	var her := {"from": c + Vector3(-1.1, 1.6, -0.2), "to": c + Vector3(-1.0, 1.55, 0.0), "look": c + Vector3(0.2, 1.25, 1.9), "fov": 40.0}
	var lines := [
		[over, "Headmistress Celandine: “There you are{, name}. Come closer, dear. And do try to stand straight. Just this once.”"],
		[close, "“You were never the tidiest student. But you always listened before trying to mend things. That's a rather rare quality.”"],
		[close, "“I must say, in all my years here, I've never had a student quite like you. Arcane, technology, and practical magic. An unusual combination.”"],
		[her, "“Some people might not understand what you've been trying to do. But then, some people still think a broom is only good for sweeping.”"],
		[over, "“Your grandmother was a little like that, you know. She took her broom test on the landing terrace and missed every single ring. On purpose, I suspect.”"],
		[close, "“She always did things her own way. I rather think you have that in common.”"],
		[over, "“Well, I suppose it's time. Here is your certificate. You've earned every bit of it.”"],
		[her, "“Oh, and this arrived for you last night. A letter, with a rather peculiar key inside. It's warm, isn't it?”"],
		[over, "“Well, I suppose I shouldn't keep you any longer. Your broom is waiting on the landing terrace, beyond the bridge of light.”"],
		[close, "“Whatever you find out there, dear, don't be too quick to decide something is impossible. You have a habit of surprising people.”"],
	] if first else ([[over, "Headmistress Celandine: “Your broom, dear. The landing terrace, over the bridge of light.”"]] if on() else [
		[over, "Headmistress Celandine: “Well, look at you{, name}. You've got soot on your nose. Quite right.”"],
		[close, "“I tell the first-years about you. I leave out the examiner. They find out about him by themselves.”"],
	])
	if not on() and not StoryState.has_flag("calling:desk"):
		lines.append([her, "“Your desk is still where you left it, by the way. Beside the classroom window. I never quite found the heart to move it.”"])
	if not on() and StoryState.has_flag("calling:desk") and not StoryState.has_flag("calling:head"):
		StoryState.set_flag("calling:head")
		lines = [
			[over, "Headmistress Celandine: “You found your desk. Nobody else has sat in it. They ask me what it's for, and then they go and do Brooms.”"],
			[close, "“Arcane used to be taught in every room here. Then, for three hundred years, hardly anyone wanted to learn it.”"],
			[her, "“Until one day, someone raised her hand and asked to study it. I remember thinking... perhaps it was simply waiting for the right person.”"],
		]
	elif not on() and StoryState.has_flag("calling:took") and StoryState.has_flag("calling:head") and not StoryState.has_flag("calling:told"):
		StoryState.set_flag("calling:told")
		lines = [
			[close, "Headmistress Celandine: “A tap. So that was what frightened them. ...They built the cleverest thing that anybody ever built, and it only took.”"],
			[her, "“Then I'm glad that it was you, dear. You'd have asked it first.”"],
		]
	scene.kept = "The certificate, and the letter" if first else ""
	scene.play(lines.map(func(l: Array) -> Dictionary: return l[0].merged({"time": clampf(l[1].length() * 0.058, 4.5, 8.0), "text": StoryState.address(l[1])})))
	Sound.at("voice_hm", c, -6.0, 0.05)
	_isles.head_talks(true)
	scene.ended.connect(func():
		_isles.head_talks(false)
		if first:
			StoryState.set_flag("cloud_met")
			var book := Painting.new()
			add_child(book)
			book.turn_to("diploma", Vector3(0.50, 0.50, 0.96), Vector3(0.50, 0.48, 0.84), 20.0)
			pages.open(CERTIFICATE.map(_address))
			pages.closed.connect(func():
				book.queue_free()
				invited.emit(), CONNECT_ONE_SHOT | CONNECT_DEFERRED), CONNECT_ONE_SHOT)


static func _address(line: String) -> String:
	return StoryState.address(line)
