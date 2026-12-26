extends Node
## What the band is playing. Songs are files in assets/music/ (tools/make_music.py makes them; a recording
## with the same name may take the place of any). It follows where she is, the hour, what is being
## celebrated and what is happening, never in a hurry, and now and then it stops to let the island be heard.

const PATH := "res://assets/music/%s.ogg"
const FADE := 4.0
const CUE := 1.4              # and how quickly the song of a scene is there
const SURE := 3.0             # how long somewhere has to be somewhere before the song changes
const LEAST := 14.0           # and how long a song gets, once it has begun
const ROUNDS := 2.0           # times through before a rest
const REST := 38.0
const LOUD := -5.0
const LANDS := {"frost": "frost", "ember": "ember", "grove": "grove", "elder": "elder", "desert": "desert", "lake": "lake", "fields": "fields", "coast": "coast", "marsh": "marsh", "bamboo": "bamboo", "reef": "coast"}
const FEASTS := {"lantern": "fest_lantern", "bloom": "fest_moonbloom", "harvest": "fest_harvest", "stars": "fest_star"}
const GREAT := ["gate_turned", "chapter_7", "chapter_8"]     # scenes with a song of their own

var song := ""                # what is playing, or "" for the quiet
var main: Node
var _hands: Array[AudioStreamPlayer] = []
var _which := 0
var _at := {}                 # song -> where it was left
var _next := ""
var _sure := 0.0
var _played := 0.0
var _rest := 0.0
var _look := 0.0
var _aloft := 0.0
var _moment := ""
var _moment_left := 0.0
var _on := DisplayServer.get_name() != "headless"


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		_hands.append(p)


func attend(world: Node) -> void:
	main = world
	set_process(_on)


## Something is happening that has a song of its own, for as long as it lasts or this many seconds.
func moment(what: String, seconds: float) -> void:
	_moment = what
	_moment_left = seconds
	_next = what
	_sure = SURE
	_played = LEAST
	_look = 0.0


## What a short scene is played to, unless something is playing already that it belongs to.
func accompany(what: String, seconds: float) -> void:
	if _moment_left <= 0.0:
		moment(what, seconds + 1.0)


## It's over, or she has seen enough of it: back to the song of the place.
func let_go(what: String) -> void:
	if _moment == what and _moment_left > 0.0:
		_moment_left = 0.0
		_played = LEAST
		_look = 0.0


## The song for here and now.
func wanted() -> String:
	if not main.playing:
		return "theme"
	var player: CharacterBody3D = main.player
	var p := player.global_position
	if Mirrormere.within(p):      # it has a waltz of its own
		return ""
	var far := FarPlace.at(p)
	if far and _moment_left <= 0.0:
		return far.song()
	if _moment_left > 0.0:
		return _moment
	if Hollow.within(p):
		return "elder"
	if Cloudmere.up(p):
		return "sky" if player.flying else "theme"
	if _aloft > 5.0:
		return "sky"
	var h := Town.hour()
	var night := h >= 20.0 or h < 5.5
	if Island.tier_distance(0, p.x, p.z) < 4.0:
		if Festival.is_open():
			return FEASTS.get(Festival.kind(), "town_day")
		if night:
			return "town_night"
		if Island.tier_distance(2, p.x, p.z) < 2.0:
			return "citadel"
		return "market" if Town.day() % 7 == 0 and h < 16.0 else "town_day"
	if Caravan.here() and Vector2(p.x, p.z).distance_to(Island.PEAK_SITES.camp[0]) < 26.0:
		return "caravan"
	var land := Biomes.dominant(p.x, p.z)
	if LANDS.has(land):
		return LANDS[land]
	return "town_night" if night else "meadow"


func _process(delta: float) -> void:
	_moment_left = maxf(_moment_left - delta, 0.0)
	var talking: bool = main.playing and (main._scene.playing() or main.get_node("Talks").camera.active())
	for i in 2:
		var p := _hands[i]
		var to := (LOUD - (4.0 if talking and _moment_left <= 0.0 else 0.0)) if i == _which and song != "" else -60.0
		var now := db_to_linear(p.volume_db)
		p.volume_db = linear_to_db(maxf(move_toward(now, db_to_linear(to), delta / (CUE if _moment_left > 0.0 and _moment.begins_with("cine_") else FADE)), 0.001))
		if p.playing and i != _which and p.volume_db <= -59.0:
			p.stop()
	_played += delta
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	_aloft = _aloft + 0.5 if main.playing and (main.player.flying or main.player.aloft > 0.0) and main.player.global_position.y - Island.height(main.player.global_position.x, main.player.global_position.z) > 18.0 else 0.0
	var want := wanted()
	if want != song and (song != "" or _rest <= 0.0 or want != _next):
		_sure = _sure + 0.5 if want == _next else 0.0
		_next = want
		if _sure >= SURE and (_played >= LEAST or song == "" or want == ""):
			play(want)
		return
	_sure = 0.0
	_next = want
	if song != "" and _moment_left <= 0.0 and main.playing and _played > _hands[_which].stream.get_length() * ROUNDS:
		play("")
		_next = want
		_rest = REST
	elif song == "":
		_rest -= 0.5


## Changes over to a song; "" for none.
func play(what: String) -> void:
	if song != "" and _hands[_which].playing:
		_at[song] = _hands[_which].get_playback_position()
	song = what
	_sure = 0.0
	_played = 0.0
	if what == "" or not ResourceLoader.exists(PATH % what):
		song = ""
		_which = 1 - _which
		return
	_which = 1 - _which
	var stream: AudioStreamOggVorbis = load(PATH % what)
	stream.loop = true
	_hands[_which].stream = stream
	_hands[_which].volume_db = -60.0
	_hands[_which].play(0.0 if what.begins_with("cine_") else float(_at.get(what, 0.0)))
