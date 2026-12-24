extends Node
## Everything there is to hear but the music: steps, spells, the workshop at work, the weather and
## what lives in each part of the island. The sounds are made by tools/make_sounds.py and all play
## through the Effects bus. Nothing in the game waits on this; it only listens.

const PATH := "res://assets/sounds/%s.ogg"
const VOICES := 14            # short sounds at once in the world
const WORKING := 7            # machines heard at once: the nearest ones
const HEARD := 24.0           # how far off a machine can be heard
const STRIDE := 1.75          # metres to a step
const TERRAIN := {Biomes.Tex.ROCK: "stone", Biomes.Tex.PATH: "stone", Biomes.Tex.SNOW: "snow", Biomes.Tex.SAND: "sand", Biomes.Tex.SANDSTONE: "stone",
	Biomes.Tex.ASH: "sand", Biomes.Tex.MUD: "sand", Biomes.Tex.LAVA: "stone"}
## What each machine sounds like at work, and how loud.
const MACHINES := {"cauldron": ["bubble", 0.0], "whisking_basin": ["bubble", -3.0], "dye_vat": ["bubble", -3.0], "kiln": ["fire", 0.0], "ember_hearth": ["fire", 2.0],
	"spinning_wheel": ["loom", -3.0], "loom": ["loom", 0.0], "carpenter_bench": ["saw", -1.0], "crystal_chipper": ["chip", 2.0], "alchemy_table": ["drip", 0.0], "grand_alembic": ["drip", 2.0],
	"jarring_table": ["drip", -3.0], "enchanting_altar": ["hum", -9.0], "comet_carousel": ["hum", -7.0], "aether_sieve": ["hum", -9.0], "transmutation_mirror": ["hum", -11.0],
	"dew_collector": ["drip", -5.0], "cloud_spinner": ["loom", -7.0], "gatherer": ["rustle", 0.0], "gatherer_mk2": ["rustle", 0.0], "gatherer_mk3": ["rustle", 0.0], "wishing_well": ["trickle", -9.0]}
const TRAVEL := {"carriage": "carriage", "raft": "paddle", "rail": "train"}
## What is in the air, and how loud at its fullest.
const AIR := {"birds": -9.0, "crickets": -12.0, "wind": -11.0, "rain": -7.0, "sea": -9.0, "frogs": -8.0, "grove": -11.0, "crater": -8.0, "deep": -7.0, "roof": -9.0}
## Furnishings that can be heard close by, while they are lit.
const HEARTHS := {"fireplace": ["hearth", 1.0], "wood_stove": ["hearth", -2.0], "bread_oven": ["hearth", 0.0], "star_fountain": ["trickle", -2.0]}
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
var _walked := 0.0
var _aloft := false
var _fell := 0.0
var _timer := 0.0
var _coins := 0
var _quests := 0
var _hush := 0                     # until then nothing that was built is heard: a save is being opened
var _on := DisplayServer.get_name() != "headless"


func _ready() -> void:
	set_process(false)
	if not _on:
		return
	for i in VOICES:
		_voices.append(_speaker(22.0))
	for i in WORKING:
		_works.append(_speaker(HEARD))
		_worked.append(null)
	for i in 5:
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
	p.bus = "Effects"
	p.max_distance = reach * 1.6
	p.unit_size = 4.0
	p.attenuation_filter_cutoff_hz = 9000.0
	add_child(p)
	return p


func _looping(name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Effects"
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
func play(name: String, db := 0.0, pitch := 1.0) -> void:
	if not _on or not _rested(name, 40):
		return
	for p in _flat:
		if not p.playing:
			p.stream = stream(name)
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return


## Plays something at a place in the world.
func at(name: String, where: Vector3, db := 0.0, spread := 0.06, gap := 50) -> void:
	if not _on or not _rested(name, gap):
		return
	for p in _voices:
		if not p.playing:
			p.stream = stream(name)
			p.global_position = where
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
	play("voice_" + what, -13.0, float(Manners.WHO.get(who, {"voice": 1.0}).voice) * randf_range(0.96, 1.05))


func speak(who: String) -> void:
	play("blip_%s" % ["a", "o", "e"][randi() % 3], -17.0, float(Manners.WHO.get(who, Manners.WHO[SchoolFolk.WHO.get(who, {"voice": "pim"}).voice]).voice) * randf_range(0.94, 1.08))


func _process(delta: float) -> void:
	_walk(delta)
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if _timer <= 0.0 and cam:
		_timer = 0.25
		_workshop(cam.global_position)
		_weigh_air(cam.global_position)
	for name: String in _air:
		_swell(_air[name], _air[name].get_meta("goal", QUIET), delta)
	var speed := player.velocity.length()
	_swell(_flight, lerpf(-20.0, -4.0, clampf(speed / player.BROOM_BOOST, 0.0, 1.0)) if player.flying else QUIET, delta * 2.0)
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
			_walked = 0.0
		_fell = 0.0
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_walked = _walked + speed * delta if speed > 0.6 else STRIDE * 0.7
	if _walked >= STRIDE * (1.25 if speed > 5.0 else 1.0):
		_walked = 0.0
		at("step_%s_%d" % [_underfoot(), randi() % 3], player.global_position, -3.0 if speed > 5.0 else -6.0 if speed > 2.9 else -17.0, 0.09)
		if speed > 2.9 and not player.wardrobe.look.skirt[0] in SKIRTLESS:   # the cloth keeps time
			at("cloth", player.global_position + Vector3(0, 0.7, 0), -19.0, 0.14)


func _underfoot() -> String:
	var p := player.global_position
	if p.y < Island.SEA_LEVEL + 0.05:
		return "water"
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.6, 0), 1, [player.get_rid()]))
	if not hit.is_empty() and hit.collider.has_meta("piece_key"):
		var key: String = hit.collider.get_meta("piece_key")
		return "wood" if key != "town" and Structures.pieces.get(key, {}).get("material", "") == "timber" else "stone"
	if not hit.is_empty() and hit.collider.has_meta("decor_id"):
		return "wood"
	for shop: String in ShopInteriors.ROOMS:
		if Rect2(Vector2(Town.BUILDINGS[shop].tile) * Town.TILE, Vector2(Town.BUILDINGS[shop].size) * Town.TILE).has_point(Vector2(p.x, p.z)):
			return "stone" if ":tiles" in ShopInteriors.ROOMS[shop][2] else "wood"
	if Vector2(p.x - Town.PLAZA.x, p.z - Town.PLAZA.z).length() < Town.plaza_radius(atan2(p.z - Town.PLAZA.z, p.x - Town.PLAZA.x)):
		return "stone"
	if Island.data == null:
		return "grass"
	return TERRAIN.get(Island.data.get_control_base_id(p), "grass")


# ---- The workshop ----

## Gives the nearest machines at work, and whatever is rolling by, a voice each.
func _workshop(ear: Vector3) -> void:
	var near := []
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		if not MACHINES.has(m.type):
			continue
		var def: Dictionary = Factory.MACHINES[m.type]
		if def.get("role", "") == "processor" and m.recipe == "" or def.has("gathers") and m.output != "":
			continue
		var where := Factory.cell_to_world(cell) + Vector3(0, float(m.h) + 0.8, 0)
		var far := where.distance_to(ear)
		if far < HEARD:
			near.append([far, cell, MACHINES[m.type][0], MACHINES[m.type][1], where])
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if HEARTHS.has(it.type) and not it.get("out", false) and it.pos.distance_to(ear) < HEARD * 0.6:
			near.append([it.pos.distance_to(ear), id, HEARTHS[it.type][0], HEARTHS[it.type][1], it.pos + Vector3(0, 0.6, 0)])
	for spot: Array in Couriers.moving(ear, HEARD * 1.3):
		near.append([spot[0].distance_to(ear), spot[1], TRAVEL[spot[2]], 1.0, spot[0]])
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
		"roof": 3.1 if wet and under else 0.0,
		"sea": maxf(shore, float(here.get("coast", 0.0)) * 0.35 * (1.0 - high)),
		"frogs": float(here.get("marsh", 0.0)) * (1.0 if light < 0.5 or wet else 0.55) * (1.0 - high),
		"grove": float(here.get("grove", 0.0)) * (1.0 - high),
		"crater": float(here.get("ember", 0.0)),
	}
	for name: String in loud:
		if Deep.under:
			loud[name] = 0.0
	loud["deep"] = 1.0 if Deep.under else 0.0
	for name: String in loud:
		var k: float = clampf(loud[name], 0.0, 1.0) * (0.32 if under else 1.0)
		_air[name].set_meta("goal", AIR[name] + linear_to_db(k) if k > 0.02 else QUIET)
	_fountain.global_position = Town.PLAZA + Vector3(0, 1.5, 0)
	var runs: bool = StoryState.has_flag("fountain_fixed") and ear.distance_to(_fountain.global_position) < 45.0
	if runs != _fountain.playing:
		_fountain.playing = runs


## Whether there is a roof close overhead.
func _indoors(ear: Vector3) -> bool:
	return not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ear, ear + Vector3(0, 7, 0), 1, [player.get_rid()])).is_empty()
