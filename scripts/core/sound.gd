extends Node
## Everything there is to hear but the music: steps, spells, the workshop at work, the weather and
## what lives in each part of the island. The sounds are made by tools/make_sounds.py and all play
## through the Effects bus. Nothing in the game waits on this; it only listens.

const PATH := "res://assets/sounds/%s.ogg"
const VOICES := 20            # short sounds at once in the world
const WORKING := 7            # machines heard at once: the nearest ones
const HEARD := 24.0           # how far off a machine can be heard
const TERRAIN := {Biomes.Tex.ROCK: "stone", Biomes.Tex.PATH: "stone", Biomes.Tex.SNOW: "snow", Biomes.Tex.SAND: "sand", Biomes.Tex.SANDSTONE: "stone",
	Biomes.Tex.ASH: "sand", Biomes.Tex.MUD: "sand", Biomes.Tex.LAVA: "stone"}
## What each machine sounds like at work, and how loud.
const MACHINES := {"cauldron": ["bubble", 0.0], "whisking_basin": ["bubble", -3.0], "dye_vat": ["bubble", -3.0], "kiln": ["fire", 0.0], "ember_hearth": ["fire", 2.0],
	"spinning_wheel": ["loom", -3.0], "loom": ["loom", 0.0], "carpenter_bench": ["saw", -1.0], "crystal_chipper": ["chip", 2.0], "alchemy_table": ["drip", 0.0], "grand_alembic": ["drip", 2.0],
	"jarring_table": ["drip", -3.0], "moon_mill": ["loom", -5.0], "moon_churn": ["bubble", -6.0], "hearth_oven": ["fire", -1.0], "enchanting_altar": ["hum", -9.0], "comet_carousel": ["hum", -7.0], "aether_sieve": ["hum", -9.0], "transmutation_mirror": ["hum", -11.0],
	"dew_collector": ["drip", -5.0], "cloud_spinner": ["loom", -7.0], "gatherer": ["rustle", 0.0], "gatherer_mk2": ["rustle", 0.0], "gatherer_mk3": ["rustle", 0.0], "wishing_well": ["trickle", -9.0]}
const TRAVEL := {"carriage": "carriage", "raft": "paddle", "rail": "train"}
## What is in the air, and how loud at its fullest.
const AIR := {"birds": -9.0, "crickets": -12.0, "wind": -11.0, "rain": -7.0, "sea": -9.0, "frogs": -8.0, "grove": -11.0, "crater": -8.0, "deep": -7.0, "roof": -9.0,
	"town": -8.0, "feast": -9.0, "river": -9.0, "cave": -8.0, "mere": -13.0}
## Furnishings that can be heard close by, while they are lit.
const HEARTHS := {"fireplace": ["hearth", 1.0], "wood_stove": ["hearth", -2.0], "bread_oven": ["hearth", 0.0], "star_fountain": ["trickle", -2.0]}
## Places with a sound of their own: [PEAK_SITES name, sound, how loud].
const SPOTS := [["springs", "bubble", -2.0], ["forge", "hearth", 4.0]]
## How a place answers back: [how large, how soft its walls are, how much].
const ROOMS := {"cave": [0.85, 0.35, 0.34], "hall": [0.75, 0.4, 0.2], "mere": [0.95, 0.2, 0.26], "deep": [0.6, 0.9, 0.2], "roof": [0.25, 0.7, 0.09], "": [0.25, 0.7, 0.0]}
## What is heard in each scene of the story: [which shot, seconds into it, sound, how loud].
const CUES := {
	"fountain": [[0, 0.6, "bubble", -10.0], [0, 2.6, "groan", -16.0], [1, 1.2, "bubble", -8.0], [3, 1.6, "drip", -8.0], [4, 1.3, "swell", -8.0], [4, 1.9, "splash", -8.0], [8, 1.2, "breath", 0.0]],
	"chapter_1": [[1, 1.2, "swell", -9.0]],
	"chapter_2": [[0, 1.4, "swell", -10.0], [1, 1.0, "groan", -8.0], [1, 3.8, "breath", 0.0]],
	"roots_joined": [[0, 0.6, "swell", -10.0], [1, 1.0, "rustle", -4.0], [2, 0.8, "heart", -4.0]],
	"chapter_3": [[1, 0.4, "swell", -8.0], [2, 2.4, "hand_bell", -5.0], [2, 2.8, "rustle", -5.0], [3, 0.8, "swell", -12.0]],
	"chapter_4": [[0, 1.8, "swell", -9.0], [1, 0.6, "swell", -3.0], [1, 0.7, "whoosh", -6.0]],
	"chapter_5": [[0, 1.4, "swell", -10.0], [1, 0.8, "heart", 2.0], [1, 2.6, "roll", -10.0], [2, 1.2, "groan", -6.0], [2, 5.0, "dragon", -12.0], [3, 0.4, "dragon", -14.0], [5, 0.2, "breath", 2.0]],
	"chapter_6": [[0, 0.1, "cheer", -20.0], [4, 0.8, "breath", -14.0], [8, 1.2, "groan", -12.0], [26, 0.3, "swell", -10.0], [31, 1.5, "breath", -6.0]],
	"gate_turned": [[0, 1.0, "groan", -4.0], [1, 0.4, "stone", 0.0], [2, 0.6, "great_bell", -14.0]],
	"chapter_7": [[5, 0.8, "swell", -2.0], [5, 1.4, "splash", -9.0], [8, 0.3, "swell", -5.0], [9, 1.0, "breath", -4.0], [10, 1.0, "groan", -14.0], [11, 3.0, "tap", -2.0], [11, 3.5, "tap", -3.0]],
	"chapter_8": [[0, 1.4, "tap", 0.0], [0, 2.8, "tap", -5.0], [1, 1.0, "crack", 0.0], [1, 2.2, "crack", -4.0], [2, 0.9, "chirp", -4.0], [2, 3.8, "chirp", -7.0], [4, 6.6, "dragon", 0.0],
		[5, 0.6, "chirp", -8.0], [6, 1.6, "breath", -4.0], [6, 4.2, "chirp", -6.0], [15, 1.0, "cheer", -16.0]],
}
const SKIRTLESS := ["breeches", "wide", "balloon", "shorts"]
const QUIET := -60.0

var main: Node
var player: CharacterBody3D
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _air: Dictionary = {}          # name -> its player
var _works: Array[AudioStreamPlayer3D] = []
var _worked: Array = []            # what each of those is playing for
var _flight: AudioStreamPlayer
var _ride: AudioStreamPlayer
var _fountain: AudioStreamPlayer3D
var _last := {}                    # sound -> when it was last begun
var _foot := -1                    # the one she put down last
var _aloft := false
var _fell := 0.0
var _timer := 0.0
var _coins := 0
var _quests := 0
var _hush := 0                     # until then nothing that was built is heard: a save is being opened
var _cues: Array = []
var _echo := AudioEffectReverb.new()
var _muffle := AudioEffectLowPassFilter.new()
var _wet := 0.0
var _folk := {}                    # who is walking near by -> [where they were, the foot last put down]
var _turns := {}                   # machine near by -> how far along it was
var _trains := {}
var _was := {}                     # what was so a moment ago: flying, resting, the shop she is in...
var _rumble := 40.0
var _chirp := 5.0
var _smith := 12.0
var _on := DisplayServer.get_name() != "headless"


func _ready() -> void:
	set_process(false)
	if not _on:
		return
	var bus := AudioServer.get_bus_index("Around")   # what is out in the world; buttons and pages are not
	_echo.dry = 1.0
	_echo.wet = 0.0
	_muffle.cutoff_hz = 900.0
	AudioServer.add_bus_effect(bus, _echo)
	AudioServer.add_bus_effect(bus, _muffle)
	AudioServer.set_bus_effect_enabled(bus, 1, false)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _muffle)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, false)
	for i in VOICES:
		_voices.append(_speaker(22.0))
	for i in WORKING:
		_works.append(_speaker(HEARD))
		_works[i].bus = "Works"
		_worked.append(null)
	for i in 16:       # a tune has all its notes ringing at once
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		p.process_mode = PROCESS_MODE_ALWAYS   # buttons click while the game is paused
		add_child(p)
		_flat.append(p)
	get_tree().node_added.connect(func(node: Node):
		if node is BaseButton:
			node.pressed.connect(play.bind("tap", -8.0)))


func _speaker(reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Around"
	p.max_distance = reach * 1.6
	p.unit_size = 4.0
	p.attenuation_filter_cutoff_hz = 9000.0
	add_child(p)
	return p


func _looping(name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Air" if name.begins_with("air_") else "Around"
	p.stream = stream(name, true)
	p.volume_db = QUIET
	add_child(p)
	return p


func stream(name: String, loop := false) -> AudioStream:
	if not _streams.has(name):
		var s: AudioStreamOggVorbis = load(PATH % name)
		s.loop = loop
		_streams[name] = s
	return _streams[name]


## Whether a sound has rested long enough to be begun again.
func _rested(name: String, gap: int) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -10000)) < gap:
		return false
	_last[name] = now
	return true


## Plays something that comes from nowhere in particular.
func play(name: String, db := 0.0, pitch := 1.0, bus := "Effects") -> void:
	if not _on or not _rested(name, 40):
		return
	for p in _flat:
		if not p.playing:
			p.stream = stream(name)
			p.bus = bus
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return


## Plays something at a place in the world.
func at(name: String, where: Vector3, db := 0.0, spread := 0.06, gap := 50, bus := "Around") -> void:
	if not _on or not _rested(name, gap):
		return
	for p in _voices:
		if not p.playing:
			p.stream = stream(name)
			p.global_position = where
			p.bus = bus
			p.volume_db = db
			p.pitch_scale = randf_range(1.0 - spread, 1.0 + spread)
			p.play()
			return


## Begins listening, once the world stands.
func attend(world: Node) -> void:
	if not _on:
		return
	main = world
	player = world.player
	_flight = _looping("flight")
	_ride = _looping("carriage")
	_ride.stream = null
	for name: String in AIR:
		_air[name] = _looping("air_" + name)
	_fountain = _speaker(26.0)
	_fountain.bus = "Air"
	_fountain.stream = stream("trickle", true)
	_fountain.volume_db = 3.0
	var build: Node = world.build
	build.cast.connect(func(_point: Vector3, how: String, _glow: Color):
		if how != "paint":
			at("bolt" if how == "attack" else "whoosh" if how == "gather" else "spell", player.global_position + Vector3(0, 1.2, 0), {"attack": -8.0, "gather": -16.0}.get(how, -10.0)))
	build.gathered.connect(func(_id: String): at("pick", player.global_position + Vector3(0, 1, 0), -4.0))
	Factory.machine_added.connect(func(c: Vector2i): _built("place", Factory.cell_to_world(c) + Vector3(0, Factory.height_of(c), 0)))
	Factory.machine_removed.connect(func(c: Vector2i): _built("remove", Factory.cell_to_world(c)))
	Factory.gate_turned.connect(func(c: Vector2i): _built("tap", Factory.cell_to_world(c)))
	Factory.machine_painted.connect(func(c: Vector2i): _built("brush", Factory.cell_to_world(c)))
	Structures.piece_added.connect(func(key: String): _built("place", Structures.piece_transform(key, 0).origin))
	Structures.piece_removed.connect(func(_key: String): _built("remove", player.global_position))
	Structures.piece_changed.connect(func(key: String): _built("door" if String(Structures.pieces[key].type).begins_with("wall_door") else "brush", Structures.piece_transform(key, 0).origin))
	Decor.item_added.connect(func(id: int): _built("place", Decor.items[id].pos))
	Decor.item_removed.connect(func(_id: int): _built("remove", player.global_position))
	Decor.item_changed.connect(func(id: int): _built("brush", Decor.items[id].pos))
	_coins = Shops.coins
	Shops.changed.connect(func():
		if Shops.coins != _coins:
			_coins = Shops.coins
			_say("coin", -6.0))
	Shops.wished.connect(_say.bind("wish", -11.0))
	Shops.served.connect(func(_kind: String): _say("coin", -6.0))
	Finds.changed.connect(_say.bind("found", -11.0))
	Secrets.changed.connect(_say.bind("page_found", -10.0))
	player.outfit_changed.connect(func(_name: String): _say("cloth", -9.0))
	build.storage_requested.connect(func(_c: Vector2i): play("chest", -9.0))
	build.recipe_requested.connect(func(_c: Vector2i): play("page", -10.0))
	build.board_requested.connect(play.bind("page", -10.0))
	Chapter.rang.connect(func(vent: int, right: bool): play("ding" if right else "crack", -5.0, [0.75, 0.84, 1.0, 1.12, 1.33][vent % 5]))
	Chapter.knocked.connect(play.bind("tap", -1.0, 0.7))
	_quests = _handed_in()
	Quests.changed.connect(func():
		if _handed_in() > _quests:
			_say("quest", -12.0)
		_quests = _handed_in())
	set_process(true)


## Says nothing about what is built for a moment, while a save is put up.
func hush() -> void:
	_hush = Time.get_ticks_msec() + 1500


func _handed_in() -> int:
	return Quests.delivered.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


func _built(name: String, where: Vector3) -> void:
	if Time.get_ticks_msec() > _hush:
		at(name, where, -4.0, 0.05, 90)


func _say(name: String, db: float) -> void:
	if Time.get_ticks_msec() > _hush:
		play(name, db)


## A syllable of somebody talking; everybody has their own voice.
## A little sound somebody makes: hello, a laugh, a sigh. Everybody has their own pitch.
func voice(who: String, what: String) -> void:
	play("voice_" + what, -13.0, float(Manners.WHO.get(who, {"voice": 1.0}).voice) * randf_range(0.96, 1.05), "Voices")


func speak(who: String) -> void:
	play("blip_%s" % ["a", "o", "e"][randi() % 3], -17.0, float(Manners.WHO.get(who, Manners.WHO[SchoolFolk.WHO.get(who, {"voice": "pim"}).voice]).voice) * randf_range(0.94, 1.08), "Voices")


## The sounds of a scene of the story, to go with its pictures.
func scene(id: String) -> void:
	_cues = CUES.get(id, []).duplicate()


func _process(delta: float) -> void:
	_walk(delta)
	_walkers(delta)
	_notice(delta)
	_echo.wet = move_toward(_echo.wet, _wet, delta * 0.4)
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _timer <= 0.0 and cam:
		_timer = 0.25
		_workshop(cam.global_position)
		_weigh_air(cam.global_position)
		_gather_folk(cam.global_position)
	for name: String in _air:
		_swell(_air[name], _air[name].get_meta("goal", QUIET), delta)
	var speed := player.velocity.length()
	_swell(_flight, lerpf(-20.0, -4.0, clampf(speed / player.BROOM_BOOST, 0.0, 1.0)) if player.flying or player.aloft > 0.0 else QUIET, delta * 2.0)
	_flight.pitch_scale = lerpf(0.85, 1.2, clampf(speed / player.BROOM_BOOST, 0.0, 1.0))
	var driver: Driver = main.build.driver
	if driver.busy():
		var wanted := stream(TRAVEL[driver.kind], true)
		if _ride.stream != wanted:
			_ride.stream = wanted
		var pace := clampf(driver.pace() / 9.0, 0.0, 1.6)
		_ride.pitch_scale = clampf(0.55 + 0.45 * pace, 0.5, 1.25)
		_swell(_ride, -9.0 if pace > 0.05 else QUIET, delta * 2.5)
	else:
		_swell(_ride, QUIET, delta * 2.5)


## Brings a loop up or down toward `goal`, and rests it when nobody could hear it.
func _swell(p: AudioStreamPlayer, goal: float, delta: float) -> void:
	p.volume_db = move_toward(p.volume_db, goal, delta * (26.0 if goal > p.volume_db else 18.0))
	if p.volume_db > QUIET + 1.0 and not p.playing and p.stream:
		p.play(randf() * p.stream.get_length())
	elif p.volume_db <= QUIET + 1.0 and p.playing:
		p.stop()


# ---- Steps ----

func _walk(delta: float) -> void:
	if player.flying or player.swimming or player.resting != "":
		_aloft = false
		_fell = 0.0
		return
	if not player.is_on_floor():
		if not _aloft and player.velocity.y > 1.0:
			at("whoosh", player.global_position, -14.0)
		_aloft = true
		_fell = minf(_fell, player.velocity.y)
		return
	if _aloft:
		_aloft = false
		if _fell < -3.0:
			at("land", player.global_position, -4.0)
		_fell = 0.0
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var foot := Gait.foot(player._anim) if speed > 0.6 else -1
	if foot != _foot:
		_foot = foot
		if foot < 0:
			return
		var loud := -3.0 if speed > 5.0 else -6.0 if speed > 2.9 else -17.0
		var floor := _underfoot(player.global_position)
		at("step_%s_%d" % [floor, randi() % 3], player.global_position, loud, 0.0 if floor == "glass" else 0.09)
		if floor != "water" and _wet_out():
			at("step_water_%d" % (randi() % 3), player.global_position, loud - 9.0, 0.12)
		if speed > 2.9 and not player.wardrobe.look.skirt[0] in SKIRTLESS:   # the cloth keeps time
			at("cloth", player.global_position + Vector3(0, 0.7, 0), -19.0, 0.14)


## Raining, and no roof over her.
func _wet_out() -> bool:
	return Weather.amount("rain") > 0.4 and not _was.get("under", false) and not Cloudmere.up(player.global_position) and not Deep.under


func _underfoot(p: Vector3) -> String:
	var far := FarPlace.at(p)
	if far:
		return far.underfoot(p)
	if Mirrormere.within(p):
		return "glass" if p.y < Mirrormere.AT.y + 0.4 else "stone"
	if Hollow.within(p):
		return "stone"
	if Cloudmere.up(p):
		return "wood" if Cloudmere.inside(p) else "stone"
	if p.y < Island.SEA_LEVEL + 0.05:
		return "water"
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.6, 0), 1, [player.get_rid()]))
	if not hit.is_empty() and hit.collider.has_meta("piece_key"):
		var key: String = hit.collider.get_meta("piece_key")
		return "wood" if key != "town" and Structures.pieces.get(key, {}).get("material", "") == "timber" else "stone"
	if not hit.is_empty() and hit.collider.has_meta("decor_id"):
		return "wood"
	var shop := _shop_at(p)
	if shop != "":
		return "stone" if ":tiles" in ShopInteriors.ROOMS[shop][2] else "wood"
	if Vector2(p.x - Town.PLAZA.x, p.z - Town.PLAZA.z).length() < Town.plaza_radius(atan2(p.z - Town.PLAZA.z, p.x - Town.PLAZA.x)):
		return "stone"
	if Island.data == null:
		return "grass"
	return TERRAIN.get(WorldTerrain.ground(p), "grass")


## Other people's feet: the nearest few who are on the move.
func _gather_folk(ear: Vector3) -> void:
	var near := []
	for n: Node3D in get_tree().get_nodes_in_group("townsfolk") + get_tree().get_nodes_in_group("npc"):
		var far := n.global_position.distance_to(ear)
		if far < 14.0 and n.is_visible_in_tree():
			near.append([far, n])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var kept := {}
	for one: Array in near.slice(0, 5):
		kept[one[1]] = _folk.get(one[1], [one[1].global_position, -1])
	_folk = kept


func _walkers(_delta: float) -> void:
	for n in _folk:
		if not is_instance_valid(n):
			continue
		var p: Vector3 = n.global_position
		var gone := Vector2(p.x - _folk[n][0].x, p.z - _folk[n][0].z).length()
		_folk[n][0] = p
		if gone > 1.0:   # put somewhere else, not walked
			continue
		var foot := Gait.foot(n._anim)
		if foot != _folk[n][1]:
			_folk[n][1] = foot
			if foot < 0:
				continue
			at("step_%s_%d" % [_underfoot(p), randi() % 3], p, -13.0, 0.12)


# ---- What has just changed ----

## Whether `what` is something else than it was.
func _turned(what: String, now: Variant) -> bool:
	var before: Variant = _was.get(what, now)
	_was[what] = now
	return before != now


func _notice(delta: float) -> void:
	var p := player.global_position
	if not _cues.is_empty():
		var reel: Cutscene = main._scene
		if not reel.playing():
			_cues.clear()
		while not _cues.is_empty() and (reel._index > _cues[0][0] or reel._index == _cues[0][0] and reel._time >= _cues[0][1]):
			var cue: Array = _cues.pop_front()
			play(cue[2], cue[3])
	if _turned("flying", player.flying):
		at("mount" if player.flying else "whoosh", p + Vector3(0, 1, 0), -7.0 if player.flying else -10.0)
	if _turned("resting", player.resting):
		at("cloth", p + Vector3(0, 0.7, 0), -10.0)
	if _turned("shop", _shop_at(p)):
		at("shop_bell", p + Vector3(0, 2.2, 0), -9.0 if _was.shop != "" else -14.0)
	if _turned("open", Festival.is_open()) and _was.open and p.distance_to(Town.PLAZA) < 60.0:
		play("cheer", -8.0)
	var driver: Driver = main.build.driver
	if _turned("train", driver.busy() and driver.kind == "rail") and _was.train:
		play("whistle", -10.0)
	if not main.playing or FarPlace.at(p) or Mirrormere.within(p) or Hollow.within(p) or Cloudmere.up(p) or Deep.under:
		return
	_rumble -= delta
	if _turned("kind", Weather.kind()) and _was.kind == "rain":
		_rumble = 5.0
	if _rumble <= 0.0:
		_rumble = randf_range(70.0, 160.0)
		if Weather.kind() == "rain":
			play("thunder", randf_range(-19.0, -13.0), randf_range(0.85, 1.1))
	_smith -= delta
	if _smith <= 0.0:
		_smith = randf_range(14.0, 40.0)
		if Town.hour() > 8.0 and Town.hour() < 17.0 and p.distance_to(Town.PLAZA) < 70.0:
			var lab: Dictionary = Town.BUILDINGS.lab
			at("anvil", Vector3(lab.tile.x + lab.size.x * 0.5, 2.0, lab.tile.y + lab.size.y * 0.5) * Vector3(Town.TILE, 1, Town.TILE) + Vector3(0, Island.TOWN_TIERS[lab.tier][2] if Island.TOWN_TIERS[lab.tier].size() > 2 else 0.0, 0), 0.0, 0.03)
	_chirp -= delta
	if _chirp <= 0.0:
		_chirp = randf_range(7.0, 18.0)
		var young: Hatchling = main._nest.hatchling
		if young and young.is_visible_in_tree() and not young.held:
			var far := young.global_position.distance_to(p)
			if young.flying and far < 120.0:
				play("chirp", -9.0 - far * 0.14, randf_range(0.92, 1.12))
			elif far < 20.0:
				at("purr", young.global_position, -2.0, 0.05)


func _shop_at(p: Vector3) -> String:
	if p.y < 60.0:
		for shop: String in ShopInteriors.ROOMS:
			if Rect2(Vector2(Town.BUILDINGS[shop].tile) * Town.TILE, Vector2(Town.BUILDINGS[shop].size) * Town.TILE).has_point(Vector2(p.x, p.z)):
				return shop
	return ""


# ---- The workshop ----

## Gives the nearest machines at work, and whatever is rolling by, a voice each.
func _workshop(ear: Vector3) -> void:
	var near := []
	var silk := 9.0
	var belt := Vector2i.ZERO
	var turns := {}
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		if m.item != "":
			var off := (Factory.cell_to_world(cell) + Vector3(0, float(m.h) + 0.4, 0)).distance_to(ear)
			if off < silk:
				silk = off
				belt = cell
		if not MACHINES.has(m.type):
			continue
		var def: Dictionary = Factory.MACHINES[m.type]
		if def.get("role", "") == "processor" and m.recipe == "" or def.has("gathers") and m.output != "":
			continue
		var where := Factory.cell_to_world(cell) + Vector3(0, float(m.h) + 0.8, 0)
		var far := where.distance_to(ear)
		if far < 12.0 and def.get("role", "") == "processor":
			turns[cell] = m.timer
			if m.timer < _turns.get(cell, 0.0) - 0.3:   # one more is ready
				at("done", where, -19.0, 0.08, 500, "Works")
		if far < HEARD:
			near.append([far, cell, MACHINES[m.type][0], MACHINES[m.type][1], where])
	_turns = turns
	if silk < 9.0:
		near.append([silk, "silk", "silk", -9.0, Factory.cell_to_world(belt) + Vector3(0, float(Factory.machines[belt].h) + 0.4, 0)])
	for spot: Array in SPOTS:
		var site: Array = Island.PEAK_SITES[spot[0]]
		var there := Vector3(site[0].x, site[2] + 0.6, site[0].y)
		if there.distance_to(ear) < HEARD:
			near.append([there.distance_to(ear), spot[0], spot[1], spot[2], there])
	var cable: CableCar = main.build.cable
	if cable and cable._speed > 0.0 and cable._cabin.global_position.distance_to(ear) < HEARD:
		near.append([cable._cabin.global_position.distance_to(ear), "cable", "cable", 0.0, cable._cabin.global_position + Vector3(0, 2.2, 0)])
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if HEARTHS.has(it.type) and not it.get("out", false) and it.pos.distance_to(ear) < HEARD * 0.6:
			near.append([it.pos.distance_to(ear), id, HEARTHS[it.type][0], HEARTHS[it.type][1], it.pos + Vector3(0, 0.6, 0)])
	var trains := {}
	for spot: Array in Couriers.moving(ear, HEARD * 1.3):
		if spot[2] == "rail":
			trains[spot[1]] = true
			if not _trains.has(spot[1]):   # just set off, or just come into hearing
				at("whistle", spot[0], -5.0, 0.03, 9000)
		near.append([spot[0].distance_to(ear), spot[1], TRAVEL[spot[2]], 1.0, spot[0]])
	_trains = trains
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near = near.slice(0, WORKING)
	for i in WORKING:
		if _worked[i] != null and not near.any(func(n: Array) -> bool: return [n[1], n[2]] == _worked[i]):
			_works[i].stop()
			_worked[i] = null
	for n: Array in near:
		var i := _worked.find([n[1], n[2]])
		if i < 0:
			i = _worked.find(null)
			_worked[i] = [n[1], n[2]]
			_works[i].stream = stream(n[2], true)
			_works[i].pitch_scale = 0.95 + absi(hash(n[1])) % 100 / 1000.0
			_works[i].volume_db = float(n[3]) + 1.0
			_works[i].global_position = n[4]
			_works[i].play(randf() * _works[i].stream.get_length())
		_works[i].global_position = n[4]


# ---- The air ----

func _weigh_air(ear: Vector3) -> void:
	var hour: float = Town.hour()
	var light := smoothstep(5.0, 7.0, hour) * (1.0 - smoothstep(18.0, 20.0, hour))
	var here := Biomes.weights(ear.x, ear.z)
	var kind: String = Weather.kind()
	var wet := kind == "rain" and float(here.get("frost", 0.0)) < 0.5
	var high := smoothstep(30.0, 80.0, ear.y)
	var under := _indoors(ear)
	var green: float = 1.0 - clampf(float(here.get("frost", 0.0)) + float(here.get("ember", 0.0)) + float(here.get("desert", 0.0)), 0.0, 1.0)
	var shore := smoothstep(330.0, 425.0, Vector2(ear.x, ear.z).length()) * (1.0 - smoothstep(20.0, 60.0, ear.y))
	var loud := {
		"birds": light * green * (1.0 - high) * (0.15 if wet else 1.0) * (1.0 - 0.7 * float(here.get("marsh", 0.0))),
		"crickets": (1.0 - light) * green * (1.0 - high) * (0.1 if wet else 1.0),
		"wind": clampf(high + float(here.get("frost", 0.0)) * 0.8 + float(here.get("desert", 0.0)) * 0.6 + (0.6 if kind == "breeze" else 0.12), 0.0, 1.0),
		"rain": 1.0 if wet else 0.0,
		"roof": 1.0 if wet and under else 0.0,
		"sea": maxf(shore, float(here.get("coast", 0.0)) * 0.35 * (1.0 - high)),
		"frogs": float(here.get("marsh", 0.0)) * (1.0 if light < 0.5 or wet else 0.55) * (1.0 - high),
		"grove": float(here.get("grove", 0.0)) * (1.0 - high),
		"crater": float(here.get("ember", 0.0)),
		"river": (1.0 - smoothstep(4.0, 30.0, Biomes.river_distance(ear.x, ear.z))) * (1.0 - smoothstep(12.0, 35.0, ear.y)),
	}
	var bustle := (1.0 - smoothstep(-6.0, 45.0, Island.tier_distance(0, ear.x, ear.z))) * (1.0 - high)
	var feast := Festival.is_open()
	loud["town"] = 0.0 if feast else bustle * smoothstep(6.5, 8.5, hour) * lerpf(1.0, 0.15, smoothstep(18.5, 21.5, hour)) * (0.4 if wet else 1.0)
	loud["feast"] = bustle if feast else 0.0
	var room := "deep" if Deep.under else "mere" if Mirrormere.within(ear) or FarPlace.at(ear) else "cave" if Hollow.within(ear) else "hall" if Cloudmere.inside(ear) else "roof" if under else ""
	if wet and not under:
		for shade: Node3D in get_tree().get_nodes_in_group("umbrella"):
			if shade.up and shade.global_position.distance_to(player.global_position) < 1.6:
				loud.roof = 0.5
	if room in ["mere", "cave", "hall"]:
		for name: String in loud:
			loud[name] = 0.0
	loud["mere"] = 1.0 if room == "mere" else 0.0
	loud["cave"] = 1.0 if room == "cave" else 0.0
	_was["under"] = under
	_echo.room_size = ROOMS[room][0]
	_echo.damping = ROOMS[room][1]
	_wet = ROOMS[room][2]
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Around"), 1, room == "deep")
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, room == "deep")
	for name: String in loud:
		if Deep.under:
			loud[name] = 0.0
	loud["deep"] = 1.0 if Deep.under else 0.0
	for name: String in loud:
		var k: float = clampf(loud[name], 0.0, 1.0) * (0.32 if under and not name in ["cave", "mere", "roof"] else 1.0)
		_air[name].set_meta("goal", AIR[name] + linear_to_db(k) if k > 0.02 else QUIET)
	_fountain.global_position = Town.PLAZA + Vector3(0, 1.5, 0)
	var runs: bool = StoryState.has_flag("fountain_fixed") and ear.distance_to(_fountain.global_position) < 45.0
	if runs != _fountain.playing:
		_fountain.playing = runs


## Whether there is a roof close overhead.
func _indoors(ear: Vector3) -> bool:
	return not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ear, ear + Vector3(0, 7, 0), 1, [player.get_rid()])).is_empty()
