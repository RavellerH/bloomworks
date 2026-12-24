class_name MereStory
extends Node3D
## What happens on the Mirrormere, from the crack in the tailor's mirror to the dance. Nothing here can be
## lost or run out: whatever doesn't answer is tried again. Everything done is a flag, so it can be left and
## come back to at any time. The words of the scenes are in MereWords.

const MEND := {"glass_lens": 2, "moon_dew": 4, "moon_silk": 1}
const STEPS := ["ribbon", "music", "letters"]
const HUE := {"ribbon": "rose", "music": "honey", "letters": "mint"}
const PANES := [Color("ffb3cc"), Color("ffdca0"), Color("aee6d2"), Color("c6b2f5"), Color("b3d4ff"), Color("ffc3a6")]
const PARTS := ["bodice", "skirt", "bow"]
## She leads, and the witch answers with the same.
const DANCES := [["curtsy"], ["wave", "twirl"], ["heart", "curtsy", "twirl"]]
const CALLED := {"curtsy": "a curtsy", "twirl": "a twirl", "wave": "a wave", "heart": "her hand on her heart"}
const KEYED := {"curtsy": "1", "twirl": "2", "wave": "3", "heart": "9"}
const FLOWERS := ["lavender", "sunflower", "rose", "snowdrop", "forget_me_not", "sea_thrift"]
const MOONSEAT := MereIsles.MOON + Vector3(0, 0.17, 0)

signal said(text: String)

var mere: Node3D
var player: CharacterBody3D
var build: Node
var scene: Cutscene
var dialogue: CanvasLayer
var pages: CanvasLayer
var ribbon: MereRibbon
var hand := ""                      # the flower she is carrying
var _held: Node3D
var _dance := 0                     # which of DANCES
var _show: Array = []               # what the girl is still going to show: [when, gesture]
var _wants: Array = []              # what the witch is to answer
var _free := 0                      # how many she has danced of her own, at the end
var _was := ""
var _panes := [-1, -1, -1]
var _wheels: Array = []
var _letters: Array = []
var _moon: Array = []               # the seat in the middle, and the one under it
var _still := 0.0
var _beat := 0
var _beside := false                # sitting with her
var _glass: Array = []
var _song: AudioStreamPlayer
var _loud := [-60.0, -60.0, -60.0, -60.0, -60.0]
var _choice: Control
var _answers: Array = []
var _then := Callable()
var _busy := false
var _isolde: Node3D
var _spin: Tween


static func has(what: String) -> bool:
	return StoryState.has_flag("mere:" + what)


static func mark(what: String) -> void:
	StoryState.set_flag("mere:" + what)


# ---- what there is to touch ----

func _touch(tag: String, size: Vector3, at: Vector3, on: Node3D = self) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("mere", tag)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)
	return body


func _untouch(tag: String) -> void:
	for body in find_children("*", "StaticBody3D", true, false):
		if str(body.get_meta("mere", "")) == tag:
			body.queue_free()


## A floor of the same water, held up.
func _pane(at: Vector3, r: float) -> void:
	var sheet := MeshInstance3D.new()
	sheet.mesh = CylinderMesh.new()
	sheet.mesh.top_radius = r
	sheet.mesh.bottom_radius = r
	sheet.mesh.height = 0.002
	sheet.mesh.radial_segments = 48
	sheet.material_override = mere._water
	sheet.position = at
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = r + 0.1
	shape.shape.height = 0.1
	shape.position = at - Vector3(0, 0.05, 0)
	body.add_child(shape)
	add_child(body)
	_glass.append([at, r])


func _ready() -> void:
	var isles: MereIsles = mere.isles
	_pane(MereIsles.MUSIC + Vector3(0, 2.05, 0), 7.0)
	_pane(MereIsles.GOWN + Vector3(0, 0.13, 0), 6.0)
	_pane(MOONSEAT, 6.55)
	_touch("door", Vector3(2.6, 4.0, 0.7), MereIsles.DOOR + Vector3(0, 2.4, 0))
	for i in isles.nests.size():
		_touch("nest:%d" % i, Vector3(2.6, 1.4, 1.7), isles.nests[i][0] + Vector3(0, 0.8, 0))
	ribbon = MereRibbon.new()
	ribbon.mere = mere
	ribbon.position = MereIsles.RIBBON
	add_child(ribbon)
	ribbon.fell.connect(func():
		if not has("fell"):
			mark("fell")
			said.emit("Your skirt opens, and lets you down as softly as a dandelion. Under the water she's laughing. She got wet as well"))
	var end: Vector3 = ribbon._pads[-1]
	_touch("ribbon", Vector3(1.0, 2.4, 1.6), MereIsles.RIBBON + end + Vector3(-1.5, 1.2, 0))
	var tail := MereIsles.silk([end + Vector3(-5.8, 5.6, 0), end + Vector3(-3.8, 3.9, 0.2), end + Vector3(-2.0, 2.1, 0), end + Vector3(-1.5, 0.7, -0.1)], 0.5, Vector3.BACK, 1.2)
	ribbon.add_child(tail)
	tail.material_override.set_shader_parameter("sway", 0.06)
	isles.isle = "music"
	isles.put("mere_wheel", MereIsles.MUSIC + Vector3(4.6, 2.05, 0), -PI / 2.0, 1.1, false)
	var steps := StaticBody3D.new()     # a slope, under what looks like steps
	var slope := CollisionShape3D.new()
	slope.shape = BoxShape3D.new()
	var low := MereIsles.MUSIC + Vector3(-13.3, -0.02, 0)
	var high := MereIsles.MUSIC + Vector3(-9.1, 2.30, 0)
	slope.shape.size = Vector3(low.distance_to(high) + 0.3, 0.2, 3.9)
	slope.transform = Transform3D(Basis(Vector3.BACK, atan2(high.y - low.y, high.x - low.x)), (low + high) / 2.0 - Vector3(-0.05, 0.08, 0))
	steps.add_child(slope)
	add_child(steps)
	_touch("comb", Vector3(1.8, 2.6, 1.8), MereIsles.MUSIC + Vector3(4.6, 3.3, 0))
	for i in 3:
		_hang_letter(i)
	isles.isle = "letters"
	for i in FLOWERS.size():
		var a := deg_to_rad(20.0 + i * 26.0)
		var at := MereIsles.LETTERS + Vector3(cos(a) * 7.6, 0, sin(a) * 7.6)
		isles.put("mere_boat", at, i * 1.1, 1.7)
		for k in 3:
			var stem := FlowersView.figure(FLOWERS[i])
			stem.position = at + Vector3(cos(k * 2.1) * 0.24, 0.18, sin(k * 2.1) * 0.24)
			stem.rotation.y = k * 1.9
			stem.scale = Vector3.ONE * 1.5
			add_child(stem)
			MereIsles.under(stem, self)
		_touch("flower:" + FLOWERS[i], Vector3(1.4, 1.3, 1.4), at + Vector3(0, 0.65, 0))
	isles.isle = "dress"
	for i in 3:
		var a := deg_to_rad(-90.0 + (i - 1) * 62.0)
		var at := MereIsles.GOWN + Vector3(cos(a) * 7.2, 0.15, sin(a) * 7.2)
		_wheels.append(isles.put("mere_wheel", at, atan2(-cos(a), -sin(a)) + PI, 1.15, false))
		_touch("wheel:%d" % i, Vector3(1.7, 2.6, 1.7), at + Vector3(0, 1.3, 0))
	_touch("ask", Vector3(1.3, 0.5, 1.3), MereIsles.GOWN + Vector3(0, 0.35, 0))
	_recall()
	if DisplayServer.get_name() != "headless":
		_song = AudioStreamPlayer.new()
		var all := AudioStreamSynchronized.new()
		all.stream_count = 5
		for i in 5:
			all.set_sync_stream(i, Sound.stream("song_" + ["box", "harp", "strings", "voice", "floor"][i], true))
			all.set_sync_stream_volume(i, -60.0)
		_song.stream = all
		_song.bus = "Music"
		add_child(_song)


## Puts everything as it was left.
func _recall() -> void:
	for what: String in STEPS:
		mere.woken[HUE[what]] = 1.0 if has(what) else 0.0
	if has("ribbon"):
		mere.girl.tie()
		ribbon.finish()
		_unroll(0.0)
	for i in 3:
		for k in PANES.size():
			if has("pane:%d:%d" % [i, k]):
				_panes[i] = k
		if has("letter:%d" % i):
			_letters[i].visible = false
	if has("dress"):
		_colour_dress()
		mere.woken.dress = 1.0
		if not has("home"):
			_go_dark(0.0)
	if has("home"):
		mere.night = 1.0
		mere.stars_rise()
		_after_all()


func _hang_letter(i: int) -> void:
	var it := Node3D.new()
	var paper := MeshInstance3D.new()
	paper.mesh = BoxMesh.new()
	paper.mesh.size = Vector3(0.62, 0.42, 0.02)
	paper.material_override = Palette.toon(Color("fffaf0"), 1.0, true)
	it.add_child(paper)
	var seal := MeshInstance3D.new()
	seal.mesh = SphereMesh.new()
	seal.mesh.radius = 0.055
	seal.mesh.height = 0.11
	seal.scale.z = 0.4
	seal.position = Vector3(0, 0.02, 0.015)
	seal.material_override = Palette.toon(Color("e8809f"))
	it.add_child(seal)
	it.add_child(Palette.cyl(0.008, 0.008, 3.2, Color("cfe9df"), Vector3(0, 1.8, 0)))
	var a := deg_to_rad(215.0 + i * 50.0)
	it.position = MereIsles.LETTERS + Vector3(cos(a) * 3.9, 1.55, sin(a) * 3.9)
	it.rotation.y = atan2(cos(a), sin(a))
	add_child(it)
	_touch("letter:%d" % i, Vector3(1.0, 0.9, 0.9), Vector3.ZERO, it)
	_letters.append(it)


# ---- where she is in it ----

static func ready_for_dress() -> bool:
	return STEPS.all(has)


func clue() -> String:
	if has("home"):
		return "The one under your feet is you, from now on. Stay as long as you like"
	if has("dance"):
		return "Take your broom, if you like. There are stars in every direction. The glass will see you home"
	if has("met"):
		return "They're both waiting for somebody to be first. Go to them"
	if has("sat"):
		return "Take the ribbon to somebody who has her tea at four, and says 'henceforth'"
	if has("dress"):
		return "She's gone out to the middle of the water, where the moon will be"
	if ready_for_dress():
		return "The great dress has a light on in it. She's looking at it, and trying not to"
	var left := {"ribbon": "a reel of ribbon", "music": "a music box", "letters": "a willow with letters in it"}
	var names: Array = STEPS.filter(func(s: String) -> bool: return not has(s)).map(func(s: String) -> String: return left[s])
	var last: String = names.pop_back()
	return "Somebody walks under your feet, and does as you do. Follow the lamps: %s" % (last if names.is_empty() else "%s and %s" % [", ".join(names), last])


## Where the lamps would have her go next, or INF.
func target() -> Vector3:
	var best := Vector3.INF
	if has("home"):
		return best
	if has("dance") or (has("sat") and not has("met")):
		best = MereIsles.DOOR
	elif has("met") or has("dress"):
		best = MereIsles.MOON
	elif ready_for_dress():
		best = MereIsles.GOWN
	else:
		var here: Vector3 = player.global_position - mere.AT
		for part: Array in [["letters", MereIsles.LETTERS], ["ribbon", MereIsles.RIBBON + Vector3(66, 0, 0)], ["music", MereIsles.MUSIC + Vector3(-12, 0, 0)]]:
			if not has(part[0]) and (best == Vector3.INF or part[1].distance_to(here) < best.distance_to(here)):
				best = part[1]
	return best + mere.AT


# ---- touching things ----

func hint(tag: String) -> String:
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	match what:
		"door":
			return "E  Go home through the glass"
		"nest":
			return "E  Sit down a while"
		"ribbon":
			return "" if has("ribbon") else "E  Pull the loose end"
		"comb":
			return "" if has("music") or not _show.is_empty() or not _wants.is_empty() else "E  Let it play"
		"letter":
			if has("letter:" + which):
				return ""
			return "E  Give it the %s   ·   R  Read it again" % Factory.ITEMS[hand].name.to_lower() if hand != "" else "E  Read it"
		"flower":
			return "" if has("letters") else "E  Take one. “%s”" % Flowers.LANGUAGE[which][2]
		"wheel":
			return "E  Turn the panes: the %s" % PARTS[int(which)] if ready_for_dress() and not has("dress") else ""
		"ask":
			return "E  Is it right?" if ready_for_dress() and not has("dress") and not -1 in _panes else ""
		"moon":
			return "" if has("sat") else "E  Sit down beside her"
		"hands":
			return "E  Put their hands together"
	return ""


func use(tag: String) -> void:
	if _busy or _choice:
		return
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	match what:
		"door":
			_home()
		"nest":
			_sit(mere.isles.nests[int(which)])
		"ribbon":
			if not has("ribbon"):
				_pull()
		"comb":
			if not has("music") and _show.is_empty() and _wants.is_empty():
				said.emit("One tooth of the comb lifts, and lets go. Under the glass she steps away from your feet, for the first time")
				_lead_on()
		"letter":
			if has("letter:" + which):
				return
			if hand != "":
				_answer_letter(int(which))
				return
			pages.open(MereWords.LETTERS[int(which)].page)
			if not has("read"):
				mark("read")
				said.emit("There are flowers floating round the tree. You know what each of them says")
		"flower":
			if not has("letters"):
				_take(which)
		"wheel":
			if ready_for_dress() and not has("dress"):
				_turn_wheel(int(which))
		"ask":
			if ready_for_dress() and not has("dress") and not -1 in _panes:
				_ask_right()
		"moon":
			if not has("sat"):
				_sit([MOONSEAT, Vector3(0, 0, 1)])
				_still = 0.0
				_beat = 0
				_beside = true
		"hands":
			_join()


## R, on a letter with a flower in her hand.
func reread(tag: String) -> void:
	if tag.begins_with("letter:") and not has(tag):
		pages.open(MereWords.LETTERS[int(tag.trim_prefix("letter:"))].page)


func _sit(nest: Array) -> void:
	var out: Vector3 = nest[1]
	var at: Vector3 = mere.AT + nest[0]
	player.rest("sit", at + Vector3(0, 0.22, 0), atan2(-out.x, -out.z), at + Vector3(0, 0.70, 0) - out * 0.05)
	Sound.play("cloth", -8.0)


# ---- the reel ----

func _pull() -> void:
	mark("ribbon")
	Sound.play("cloth", -2.0)
	Sound.play("wish", -6.0)
	ribbon.ended = true
	_unroll(9.0)
	mere.girl.tie()
	mere.petals(player.global_position + Vector3(0, 2.0, 0), 90)
	_wake("ribbon", "It comes, and it goes on coming: yards of it, streets of it, up and round and out over the water. When you look down she has some of it in her hair, and is pretending that it was always there")


func _unroll(seconds: float) -> void:
	for k in 5:
		var points := []
		var turn := k * TAU / 5.0
		for i in 26:
			var t := i / 25.0
			var r := lerpf(3.0, 30.0 + 9.0 * (k % 3), pow(t, 1.35))
			var a := turn + t * (4.6 + 0.7 * (k % 2)) * (1.0 if k % 2 else -1.0)
			points.append(Vector3(cos(a) * r, 11.0 + 44.0 * pow(t, 1.2) + 5.0 * sin(t * 9.0 + k), sin(a) * r))
		var band := MereIsles.silk(points, 2.6 - 0.3 * (k % 3), Vector3.UP, 5.0)
		band.material_override.set_shader_parameter("sway", 0.55)
		band.material_override.set_shader_parameter("tint", [Color("ff9cbc"), Color("ffc2d4"), Color("f58cb0"), Color("ffd6e2"), Color("f7a8c4")][k])
		ribbon.add_child(band)
		MereIsles.under(band, ribbon)
		if seconds > 0.0:
			band.material_override.set_shader_parameter("grow", 0.0)
			var tw := create_tween()
			tw.tween_interval(k * 0.35)
			tw.tween_method(func(v: float): band.material_override.set_shader_parameter("grow", v), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A colour comes back into the world.
func _wake(what: String, words: String) -> void:
	Sound.play("page_found", -4.0)
	mere.ripple(player.global_position, 2.2)
	var hue: String = HUE[what]
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(v: float): mere.woken[hue] = v, 0.0, 1.0, 6.0)
	said.emit(words)
	build._message_timer = 11.0
	if ready_for_dress():
		get_tree().create_timer(12.0).timeout.connect(func():
			if not has("dress"):
				said.emit("Far off, a curtain is drawn aside. The dress as big as a hall has a light on in it"))


# ---- the music box ----

func _lead_on() -> void:
	if has("music") or not _on_box():
		return
	var girl: MirrorGirl = mere.girl
	var c := MereIsles.MUSIC + Vector3(0, 2.05, 0)
	_show = []
	_wants = []
	if _dance >= DANCES.size():
		_free = 0
		girl.again()
		girl.plane = c.y
		said.emit("She's back under your feet, and waiting. It's your turn to lead. Dance anything you like   (G)")
		return
	var at: Vector3 = player.global_position - mere.AT
	girl.plane = c.y
	if girl.alike:   # a step away, on whichever side there is room
		var side: Vector3 = player._model.global_basis.x.slide(Vector3.UP).normalized() * 1.7
		if (at + side - c).slide(Vector3.UP).length() > 6.0:
			side = -side
		var stand := Vector3(at.x + side.x, c.y, at.z + side.z)
		girl.lead(stand, atan2(side.x, side.z))
	var when := 1.6
	for g: String in DANCES[_dance]:
		_show.append([when, g])
		when += 2.3
	_wants = DANCES[_dance].duplicate()


func _danced(what: String) -> void:
	if what in ["hair", "skirt", "look", "hat"] and not what in _wants and _dance < DANCES.size():   # only fidgeting
		return
	if _dance >= DANCES.size():
		if mere.girl.alike:
			_free += 1
			Sound.play("ding", -6.0, 1.0 + _free * 0.2)
			mere.petals(player.global_position + Vector3(0, 1.6, 0), 22)
			if _free >= 3:
				mark("music")
				_wake("music", "There isn't a right way to do it. You find that out in the middle of the third one, and so does she. All round the edge of the world, lamps come on")
		return
	if _wants.is_empty() or not _show.is_empty():
		return
	if what != _wants[0]:
		said.emit("She shakes her head, but she's smiling. She'll show you again")
		_lead_on()
		return
	_wants.pop_front()
	Sound.play("ding", -7.0, 0.9 + 0.15 * (DANCES[_dance].size() - _wants.size()))
	mere.petals(player.global_position + Vector3(0, 1.6, 0), 14)
	if _wants.is_empty():
		_dance += 1
		said.emit(["She looks at you. Then she does something braver", "She's laughing with her whole face. Once more, she says, without saying it", "She gives you a very small nod, the kind one dancer gives another"][_dance - 1])
		get_tree().create_timer(2.6).timeout.connect(_lead_on)


func _on_box() -> bool:
	var p: Vector3 = player.global_position - mere.AT - MereIsles.MUSIC
	return Vector2(p.x, p.z).length() < 7.4 and p.y > 1.5 and p.y < 4.0


func _mind_dance(delta: float) -> void:
	var doing: String = player._bearing._doing
	if doing != _was and doing != "":
		_danced(doing)
	_was = doing
	if _show.is_empty():
		return
	for part: Array in _show:
		part[0] -= delta
	if _show[0][0] > 0.0:
		return
	var steps: Array = DANCES[_dance]
	mere.girl.perform(_show.pop_front()[1])
	Sound.play("ding", -10.0, 0.9 + 0.15 * (steps.size() - _show.size()))
	if _show.is_empty():
		said.emit("She does %s, and waits.   G, then %s" % [" and ".join(steps.map(func(x: String) -> String: return CALLED[x])), ", ".join(steps.map(func(x: String) -> String: return KEYED[x]))])
		build._message_timer = 9.0


# ---- the willow ----

func _take(flower: String) -> void:
	if _held:
		_held.queue_free()
	hand = flower
	_held = FlowersView.figure(flower)
	_held.scale = Vector3.ONE * 0.8
	add_child(_held)
	Sound.play("rustle", -6.0)
	said.emit(Flowers.LANGUAGE[flower][3])


func _answer_letter(i: int) -> void:
	var yes: Dictionary = MereWords.LETTERS[i].yes
	if not yes.has(hand):
		said.emit("It's kindly meant. It isn't quite what she was asking")
		Sound.play("page", -8.0)
		return
	var words: String = yes[hand]
	mark("letter:%d" % i)
	hand = ""
	_held.queue_free()
	_held = null
	var it: Node3D = _letters[i]
	Sound.play("page_found", -5.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(it, "position", it.position + Vector3(randf_range(-3, 3), 16.0, randf_range(-3, 3)), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(it, "rotation:y", it.rotation.y + 7.0, 6.0)
	tw.chain().tween_callback(it.hide)
	mere.petals(mere.AT + it.position, 30)
	if range(3).all(func(k: int) -> bool: return has("letter:%d" % k)):
		mark("letters")
		_wake("letters", words + ". And then the whole tree lets go of its breath")
	else:
		said.emit(words)


# ---- the dress ----

func _turn_wheel(i: int) -> void:
	_panes[i] = (_panes[i] + 1) % PANES.size()
	Sound.play("ding", -9.0, 0.8 + 0.1 * _panes[i])
	_colour_dress()
	mere.petals(_wheels[i].global_position + Vector3(0, 2.0, 0), 10)
	if not -1 in _panes and not has("coloured"):
		mark("coloured")
		said.emit("There's no list. There's no picture of how it ought to be. You look down, and she's looking up at you, to see if it's right")
		build._message_timer = 9.0


func _look() -> Dictionary:
	var out: Dictionary = MirrorGirl.LOOK.duplicate(true)
	var c := _panes.map(func(k: int) -> String: return (PANES[k] if k >= 0 else Color.WHITE).to_html(false))
	out.top = ["puff", c[0], c[1]]
	out.skirt = ["gown" if has("dress") else "tiers", c[1], c[0]]
	out.back = ["bow", c[2], c[2]]
	return out


func _colour_dress() -> void:
	mere.girl.wardrobe.wear(_look())
	mere.girl._draw_on(MirrorGirl.BELOW if mere.girl.scale.y < 0.0 else 1)
	mere.dress = PANES[_panes[1]] if _panes[1] >= 0 else Color("b79cf0")


func _ask_right() -> void:
	_ask(MereWords.RIGHT, func(i: int):
		if i == 0:
			said.emit("She goes on looking at you, and waits. That wasn't what she was wondering")
		elif i == 1:
			said.emit("She folds her arms. It turns out that somebody can do that upside down")
		else:
			_dress_done())


## Plays a scene from MereWords: each shot placed from `c`, with what happens in it by number.
func _play(shots: Array, c: Vector3, acts: Dictionary, kept: String, after: Callable) -> void:
	var out := []
	for i in shots.size():
		var s: Array = shots[i]
		var hers := Vector3(1, -1, 1) if s.size() > 7 else Vector3.ONE   # seen from her side of the water, where she is the right way up
		var shot := {"from": c + s[0] * hers, "to": c + s[1] * hers, "look": c + s[2] * hers, "look_to": c + s[3] * hers, "time": s[4], "fov": s[5], "text": s[6], "roll": 180.0 if s.size() > 7 else 0.0}
		if acts.has(i):
			shot.at = acts[i][0]
			shot.act = acts[i][1]
		out.append(shot)
	_busy = true
	scene.kept = kept
	scene.play(out)
	scene.environment = mere._world if mere.visible else null
	scene.ended.connect(func():
		_busy = false
		scene.environment = null
		after.call(), CONNECT_ONE_SHOT)


func _dress_done() -> void:
	mark("dress")
	for i in 3:
		mark("pane:%d:%d" % [i, _panes[i]])
	create_tween().tween_method(func(v: float): mere.woken.dress = v, 0.0, 1.0, 3.0)
	_colour_dress()
	var c: Vector3 = mere.AT + MereIsles.GOWN + Vector3(0, 0.13, 0)
	var girl: MirrorGirl = mere.girl
	girl.plane = 0.13
	girl.lead(MereIsles.GOWN + Vector3(0, 0.13, 0), PI)
	girl._bearing.stance = "hem"
	player.global_position = c + Vector3(0, 0.05, 0)
	player._model.rotation.y = PI
	Sound.play("wish", -4.0)
	mere.petals(c + Vector3(0, 3.0, 0), 120)
	_play(MereWords.DRESS, c, {
		0: [1.2, func(): girl.perform("skirt")],
		1: [0.4, func(): girl.perform("heart")],
		2: [0.6, func():
			girl.perform("twirl")
			mere.petals(c + Vector3(0, 4.0, 0), 160)],
		3: [2.4, func():
			girl.perform("shrug")
			_go_dark(4.0)],
		4: [0.2, func(): girl.walk_to(MereIsles.GOWN + Vector3(0, 0, 13.0), 3.0)],
	}, "The dress, and whoever it's for", func():
		_go_dark(0.0)
		player.global_position = c + Vector3(0, 0.05, 4.0))


# ---- the middle of the water ----

func _go_dark(seconds: float) -> void:
	var dim := func(v: float):
		for hue: String in ["rose", "honey", "mint", "dress"]:
			mere.woken[hue] = 1.0 - v * 0.88
		mere.night = v * 0.62
	if seconds > 0.0:
		create_tween().tween_method(dim, 0.0, 1.0, seconds)
		return
	dim.call(1.0)
	if _moon.is_empty():
		mere.isles.isle = "sea"
		var seat: Node3D = mere.isles.put("mere_nest", MOONSEAT, 0.0, 0.94, false)
		_moon = [seat, MereIsles.under(seat, mere.isles, 0.17)]
		_touch("moon", Vector3(2.4, 1.5, 1.8), MOONSEAT + Vector3(0, 0.8, 0))
	_sit_her_down()


func _sit_her_down() -> void:
	mere.girl.plane = 0.17
	mere.girl.sit(MOONSEAT + Vector3(0, 0.22, 0), PI)


## Nothing to do here but stay.
func _mind_still(delta: float) -> void:
	if _choice or _busy:
		return
	if player.resting != "sit":
		if _beside:
			_beside = false
			dialogue.caption("")
		var doing: String = player._bearing._doing
		var near: bool = (player.global_position - mere.AT - MereIsles.MOON).length() < 7.0
		if near and doing != _was and doing in ["wave", "curtsy", "twirl", "heart", "kiss", "clap"]:
			said.emit(MereWords.TRIED[_beat % 3])
			_beat += 1
		_was = doing
		return
	if not _beside:
		return
	_still += delta
	var lines: Array = MereWords.STILL
	if _beat < lines.size() and _still > lines[_beat][0]:
		dialogue.caption(lines[_beat][1])
		_beat += 1
		if _beat == 4:
			mere.girl.perform("look")
		if _beat == lines.size():
			get_tree().create_timer(3.0).timeout.connect(func():
				if player.resting == "sit" and _beside and not has("sat") and _choice == null:
					_ask(MereWords.PUT_AWAY, func(_i: int): _heard()))


func _heard() -> void:
	mark("sat")
	_beside = false
	dialogue.caption("")
	var c: Vector3 = mere.AT + MOONSEAT
	_play(MereWords.HEARD, c, {
		0: [0.5, func(): mere.girl.perform("nod")],
		2: [1.0, func():
			mere.girl.perform("hair")
			mere.ripple(c, 1.4)],
	}, "Two on the water", func():
		player.stand_up()
		_untouch("moon")
		said.emit("You have somebody's ribbon. The glass will take you home"))


# ---- the two of them ----

static func wanted_by(id: String) -> bool:
	return id == "isolde" and has("sat") and not has("met")


func _folk(id: String) -> Node3D:
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == id:
			return npc
	return null


## Isolde has seen the ribbon.
func bring() -> void:
	mere.veil(func():
		mere.arrive()
		_meet())


func _meet() -> void:
	_isolde = _folk("isolde")
	var c: Vector3 = mere.AT + MOONSEAT
	var girl: MirrorGirl = mere.girl
	for seat: Node3D in _moon:
		seat.queue_free()
	_moon = []
	mere.night = 0.62
	girl.lead(MOONSEAT + Vector3(0, 0.02, -1.3), 0.0, true)
	girl._bearing.stance = "clasped"
	_isolde.visible = true
	_isolde.pose(c + Vector3(0.3, 0.03, 5.6), Vector3(0, 0, -1))
	player.global_position = c + Vector3(-3.4, 0.05, 2.4)
	player._model.rotation.y = -PI / 2.0 - 0.7
	var speak := func(on: bool): _isolde.speaking = on
	_play(MereWords.MEET, c, {
		1: [1.0, func(): _isolde.pose(c + Vector3(0.2, 0.03, 2.6), Vector3(0, 0, -1))],
		2: [0.0, speak.bind(true)],
		3: [0.3, func():
			_isolde.speaking = false
			create_tween().tween_property(girl, "rotation:y", PI, 1.2)],
		4: [0.0, speak.bind(true)],
		5: [0.0, func(): girl.perform("giggle")],
		6: [0.0, speak.bind(false)],
	}, "What was in the mirror", func():
		mark("met")
		_wait_for_hands())


func _wait_for_hands() -> void:
	var c: Vector3 = mere.AT + MOONSEAT
	_isolde = _folk("isolde")
	_isolde.pose(c + Vector3(0.2, 0.03, 1.5), Vector3(0, 0, -1))
	mere.girl.lead(MOONSEAT + Vector3(0, 0.02, -0.6), PI, true)
	_untouch("hands")
	_touch("hands", Vector3(2.2, 2.2, 3.6), MOONSEAT + Vector3(0.1, 1.1, 0.5))
	player.global_position = c + Vector3(-3.6, 0.05, 0.6)
	player._yaw.rotation.y = -PI / 2.0
	player._model.rotation.y = -PI / 2.0
	said.emit("They're both looking at you")


func _waltz() -> void:
	var c: Vector3 = mere.AT + MOONSEAT
	var girl: MirrorGirl = mere.girl
	_isolde = _folk("isolde")
	girl.lead(MOONSEAT + Vector3(0, 0.02, 0.62), 0.0, true, &"ual/Dance")
	_isolde.pose(c + Vector3(0, 0.02, -0.62), Vector3(0, 0, 1), &"ual/Dance")
	if _spin:
		_spin.kill()
	_spin = create_tween().set_loops()
	_spin.tween_method(func(a: float):
		var u := Vector3(cos(a), 0, sin(a))
		girl.position = MOONSEAT + Vector3(0, 0.02, 0) + u * 0.60
		girl.rotation.y = atan2(u.x, u.z)
		_isolde.global_position = c + Vector3(0, 0.02, 0) - u * 0.60
		_isolde._model.rotation.y = atan2(-u.x, -u.z), 0.0, TAU, 7.8)


func _join() -> void:
	if has("dance"):
		return
	mark("dance")
	_untouch("hands")
	var c: Vector3 = mere.AT + MOONSEAT
	_waltz()
	player.global_position = c + Vector3(-5.2, 0.05, 1.6)
	player._model.rotation.y = -PI / 2.0
	Sound.play("wish", -3.0)
	var rise := create_tween().set_parallel()
	rise.tween_method(func(v: float): mere.night = v, mere.night, 1.0, 5.0)
	for hue: String in ["rose", "honey", "mint", "dress"]:
		rise.tween_method(func(v: float): mere.woken[hue] = v, float(mere.woken.get(hue, 0.0)), 1.0, 7.0)
	mere.stars_rise()
	_play(MereWords.DANCE, c, {2: [0.5, func(): mere.petals(c + Vector3(0, 5, 0), 160)]}, "The dance on the water", func():
		player.wear(_look())
		Shops.owned["look:%d" % (Wardrobe.LOOKS.size() - 1)] = true
		said.emit("The dress is yours as well: she made you try it on. You may fly here now   (F)   Nobody is in any hurry")
		build._message_timer = 12.0)


func _home() -> void:
	if not has("dance") or has("home"):
		mere.veil(mere.depart)
		return
	mark("home")
	if _spin:
		_spin.kill()
	mere.veil(func():
		mere.depart()
		_morning())


## What the town saw.
func _morning() -> void:
	var c: Vector3 = Town.PLAZA + Vector3(0, 0, 9.4)
	c.y = Island.height(c.x, c.z)
	Town.minutes += fposmod(9.0 * 60.0 - fmod(Town.minutes, 1440.0), 1440.0)
	_isolde = _folk("isolde")
	var pim := _folk("pim")
	var odile := _folk("odile")
	_isolde.wear_ribbon()
	_isolde.pose(c + Vector3(0, 0.03, 0), Vector3(0, 0, 1))
	pim.pose(c + Vector3(-2.3, 0.03, 2.6), Vector3(0.7, 0, -0.7))
	odile.pose(c + Vector3(2.4, 0.03, 2.4), Vector3(-0.7, 0, -0.7))
	player.global_position = c + Vector3(-0.9, 0.05, 4.4)
	player._model.rotation.y = 0.2
	var town: Node = get_parent().get_parent()
	_play(MereWords.MORNING, c, {
		2: [0.3, func():
			pim._bearing.start("clap")
			odile._bearing.start("clap")
			Sound.voice("pim", "laugh")],
		3: [0.0, func(): _isolde.speaking = true],
		4: [0.0, func():
			_isolde.speaking = false
			_isolde._bearing.start("curtsy")
			mere.petals(c + Vector3(0, 4.5, 0), 140, town)],
	}, "The Mayor of Moonwell, with a ribbon", func():
		for npc: Node3D in [_isolde, pim, odile]:
			npc.unpose()
		_after_all()
		said.emit("Odile will want to hear what was wrong with her mirror"))


## Once it is all over, the one under the water is the witch herself, in whatever she has on.
func _after_all() -> void:
	var girl: MirrorGirl = mere.girl
	girl.again()
	girl.plane = 0.0
	if girl.bow:
		girl.bow.visible = false
	girl.wardrobe.make_up(player.wardrobe.face.worn)
	_same_again()
	if not player.outfit_changed.is_connected(_same_again):
		player.outfit_changed.connect(_same_again)


func _same_again(_name := "") -> void:
	mere.girl.wardrobe.wear(player.wardrobe.look)
	mere.girl._draw_on(MirrorGirl.BELOW)


# ---- a question ----

func _ask(options: Array, then: Callable) -> void:
	player.controls_locked = true
	_then = then
	_answers = options
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.60
	box.anchor_bottom = 0.60
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(box)
	for option: Array in options:
		var tag := PanelContainer.new()
		var s := UiKit.panel(8.0, 14)
		s.content_margin_left = 14
		s.content_margin_right = 20
		tag.add_theme_stylebox_override("panel", s)
		tag.add_child(UiKit.key_row([option], 18))
		box.add_child(tag)
	_choice = box


func _input(event: InputEvent) -> void:
	if _choice == null or not event is InputEventKey or not event.pressed or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	for i in _answers.size():
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			_choice.get_parent().queue_free()
			_choice = null
			player.controls_locked = false
			Sound.play("tap", -6.0)
			_then.call(i)
			return


# ---- all the time ----

func mind(delta: float) -> void:
	var p: Vector3 = player.global_position - mere.AT
	ribbon.mind(p - MereIsles.RIBBON, delta)
	var girl: MirrorGirl = mere.girl
	if girl.alike:   # the glass they stand on either side of
		var high := 0.0
		for pane: Array in _glass:
			if Vector2(p.x - pane[0].x, p.z - pane[0].z).length() < pane[1] + 0.3 and p.y > pane[0].y - 0.3:
				high = pane[0].y
		girl.plane = move_toward(girl.plane, high, delta * 4.0) if absf(high - girl.plane) < 0.4 else high
	if not has("music"):
		if _on_box():
			_mind_dance(delta)
		elif not girl.alike and not has("dress"):
			_show = []
			_wants = []
			girl.again()
	if has("dress") and not has("sat"):
		_mind_still(delta)
	if _held:
		var bones: Skeleton3D = player._skeleton
		_held.global_position = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("RightHand")).origin - Vector3(0, 0.10, 0)


## She is here again after going away in the middle of it.
func came_back() -> void:
	if has("dance") and not has("home"):
		mere.night = 1.0
		for hue: String in ["rose", "honey", "mint", "dress"]:
			mere.woken[hue] = 1.0
		mere.stars_rise()
		_waltz()
	elif has("met") and not has("dance"):
		_wait_for_hands()


func hear(delta: float, here: bool) -> void:
	if _song == null:
		return
	if here and not _song.playing:
		_song.play()
	var many := STEPS.filter(has).size()
	var loud := [-9.0 if many > 0 or _on_box() or player.resting != "" else -19.0, -8.0 if many > 0 else -60.0, -7.0 if many > 1 else -60.0, -9.0 if many > 2 else -60.0, -60.0]
	if has("dress") and not has("dance"):   # all that is left is the box, and somebody holding a chord
		loud = [-17.0, -60.0, -15.0, -60.0, -60.0]
	if has("dance"):
		loud = [-6.0, -7.0, -5.0, -7.0, -6.0]
	for i in 5:
		_loud[i] = move_toward(_loud[i], loud[i] if here else -60.0, delta * (12.0 if here else 40.0))
		(_song.stream as AudioStreamSynchronized).set_sync_stream_volume(i, _loud[i])
	if not here and _loud.max() <= -59.0 and _song.playing:
		_song.stop()
