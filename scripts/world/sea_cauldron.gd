class_name SeaCauldron
extends Node3D
## The end of Pearlhaven's story, in the middle of the Pearl Hall. The cauldron wakes once all three gardens
## have their colour back. It wants nine measures of the witch's own dyes, as much of each as of the others;
## too much of one and it shows. Then a spark. Stands in the hall's own space, on its floor.

signal said(text: String)
signal page(content: Array)
signal woke

const FULL := 9
const MOST := 4              # of one dye
const SWIFT := 1.35          # how much better she swims once the sea knows her
const SURFACE := 1.68
const COLD := Color("2a3a56")
const PEARL := Color("d9c8ec")
const TEXT := ["The Sea Cauldron", "It's as wide as a room, and cold right down to its feet.\n\nRound the rim somebody has cut one line, over and over, until it came back to where it began:\n\nALL THE COLOURS AT ONCE AND THE SEA WILL DO THE REST\n\nALL THE COLOURS AT ONCE AND THE SEA WILL DO THE REST\n\nALL THE COLOURS AT ONCE AND"]
## The gardens, as the three great pearls over the rim: [their colour, how they are spoken of].
const GARDENS := [[Color("ff8fb8"), "the white garden south of the pier"], [Color("ffc93f"), "the bells in the west"], [Color("7fdc8a"), "the dark wood in the north"]]
const BREW := """shader_type spatial;
uniform vec4 tint : source_color = vec4(1.0);
uniform float shine = 0.0;
uniform float iris = 0.0;     // every colour at once
varying vec2 at;
void vertex() { at = VERTEX.xz; VERTEX.y += sin(TIME * 1.3 + at.x * 2.4) * cos(TIME * 1.1 + at.y * 2.1) * 0.03; }
void fragment() {
	float a = atan(at.y, at.x);
	float r = length(at);
	float curl = sin(a * 3.0 + r * 5.0 - TIME * 0.9) * 0.5 + 0.5;
	vec3 all = 0.55 + 0.45 * cos(6.28318 * (r * 0.55 + a / 6.28318 * 2.0 - TIME * 0.07 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(tint.rgb, all * 0.72, iris * 0.62) * (0.72 + 0.30 * curl);
	EMISSION = ALBEDO * (0.08 + shine * 0.45);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}"""

var player: CharacterBody3D
var held := 0
var _brew: MeshInstance3D
var _pearls: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _glow: OmniLight3D
var _tint := COLD
var _shine := 0.0
var _iris := 0.0
var _t := 0.0


func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.36
	disc.bottom_radius = 1.36
	disc.height = 0.04
	disc.radial_segments = 36
	disc.rings = 1
	_brew = MeshInstance3D.new()
	_brew.mesh = disc
	_brew.material_override = Deep._shader(BREW)
	_brew.position.y = SURFACE
	add_child(_brew)
	_glow = OmniLight3D.new()
	_glow.omni_range = 9.0
	_glow.light_energy = 0.0
	_glow.position.y = SURFACE + 0.9
	add_child(_glow)
	for i in GARDENS.size():
		var pearl := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		pearl.mesh = ball
		pearl.material_override = StandardMaterial3D.new()
		pearl.material_override.roughness = 0.25
		add_child(pearl)
		var light := OmniLight3D.new()
		light.light_color = GARDENS[i][0]
		light.omni_range = 5.0
		pearl.add_child(light)
		_pearls.append(pearl)
		_lights.append(light)


static func gardens() -> Array[bool]:
	return [WhiteGarden.done(), TideBells.done(), DarkForest.done()]


static func awake() -> bool:
	return not gardens().has(false)


static func done() -> bool:
	return StoryState.has_flag("pearlhaven")


## How much of a dye is in it; kept as three flags to a dye.
static func measure(dye: String) -> int:
	var n := 0
	for bit in 3:
		n += (1 << bit) if StoryState.has_flag("pot_%s_%d" % [dye, bit]) else 0
	return n


static func _set_measure(dye: String, n: int) -> void:
	for bit in 3:
		StoryState.set_flag("pot_%s_%d" % [dye, bit], n & (1 << bit) != 0)


static func filled() -> int:
	return WhiteGarden.DYES.reduce(func(sum: int, dye: String) -> int: return sum + measure(dye), 0)


static func even() -> bool:
	return WhiteGarden.DYES.all(func(dye: String) -> bool: return measure(dye) == FULL / 3)


## The colour of what is in it: pearl when it is even, and leaning to whatever there is too much of.
static func colour() -> Color:
	var all := filled()
	if all == 0:
		return COLD
	var mix := Color(0, 0, 0)
	var most := 0
	var least := 9
	for dye: String in WhiteGarden.DYES:
		var n := measure(dye)
		mix += WhiteGarden.TINTS[dye] * (float(n) / all)
		most = maxi(most, n)
		least = mini(least, n)
	mix.a = 1.0
	return COLD.lerp(mix.lerp(PEARL, 1.0 - clampf((most - least) / 2.5, 0.0, 1.0)), clampf(0.45 + all / float(FULL) * 0.55, 0.0, 1.0))


func _offers() -> Array:
	return WhiteGarden.DYES.filter(func(dye: String) -> bool: return int(Factory.totals.get(dye, 0)) > 0 and measure(dye) < MOST)


func hint(_what: String) -> String:
	if done():
		return "It's warm. It smells of the first day of summer"
	if not awake() or not StoryState.has_flag("pot_read"):
		return "E  Read the rim"
	if even():
		return "It's all one colour, and every colour. Throw it a spark (LMB)"
	var rinse := "Shift+E  Let it run out again" if filled() > 0 else ""
	if filled() == FULL:
		return "Full, and not quite right   ·   " + rinse
	var have := _offers()
	if have.is_empty():
		return "%d of %d measures. It wants more dye" % [filled(), FULL] + ("   ·   " + rinse if rinse != "" else "")
	return "E  Pour in %s  (%d of %d)" % [Factory.ITEMS[have[held % have.size()]].name, filled(), FULL] + ("   ·   R  Another dye" if have.size() > 1 else "") + ("   ·   " + rinse if rinse != "" else "")


func use(_what: String) -> void:
	if done():
		return
	if not StoryState.has_flag("pot_read") or not awake():
		StoryState.set_flag("pot_read")
		page.emit([TEXT[0], TEXT[1], {}])
		if not awake():
			var asleep := range(3).filter(func(i: int) -> bool: return not gardens()[i]).map(func(i: int) -> String: return GARDENS[i][1])
			said.emit("Three great pearls hang over it. %s hasn't lit: %s" % ["One" if asleep.size() == 1 else "Some", ", and ".join(asleep)] if asleep.size() == 1 else "Three great pearls hang over it, waiting for %s" % ", and ".join(asleep))
		return
	if even():
		wake()
	elif Input.is_key_pressed(KEY_SHIFT) or filled() == FULL:
		empty()
	else:
		var have := _offers()
		if not have.is_empty():
			pour(have[held % have.size()])


func pour(dye: String) -> void:
	if filled() >= FULL or measure(dye) >= MOST:
		return
	Factory.spend({dye: 1})
	_set_measure(dye, measure(dye) + 1)
	var at := to_global(Vector3(0, SURFACE + 0.3, 0))
	player.cast(at, "offer", WhiteGarden.TINTS[dye])
	player._light._burst(at, WhiteGarden.TINTS[dye], 22, 0.4, 1.4, Vector3(0, 0.6, 0), 0.10)
	Sound.at("bubble", at, -4.0, 0.12)
	_shine = 0.5
	if even():
		Sound.play("found", -9.0, 0.8)
		said.emit("Every colour goes into every other, and what's left is pearl. It wants only a spark")
	elif filled() == FULL:
		var most: String = WhiteGarden.DYES.reduce(func(a: String, b: String) -> String: return a if measure(a) >= measure(b) else b)
		said.emit("Full to the brim, and it leans to %s. The sea would like them even" % WhiteGarden.NAMES[most])


## Lets it run out; the dyes come back to her.
func empty() -> void:
	for dye: String in WhiteGarden.DYES:
		if measure(dye) > 0:
			Factory.add_items(dye, measure(dye))
			_set_measure(dye, 0)
	Sound.at("swim_1", global_position, -5.0, 0.1)
	said.emit("It runs out between its own feet, and leaves the dyes in your hands")


func spark() -> void:
	if awake() and even() and not done():
		await get_tree().create_timer(0.35).timeout
		wake()


func wake() -> void:
	if done():
		return
	StoryState.set_flag("pearlhaven")
	Factory.add_items("golden_sprout", 2)
	Factory.add_items("moon_pearl", 3)
	Shops.coins += 300
	Shops.changed.emit()
	var at := to_global(Vector3(0, SURFACE + 0.5, 0))
	for tint: Color in WhiteGarden.TINTS.values():
		player._light._burst(at, tint, 50, 1.0, 4.0, Vector3(0, 0.8, 0), 0.13)
	Sound.play("wake", -5.0)
	Sound.at("groan", at, -2.0, 0.02)
	woke.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or player.global_position.distance_to(global_position) > 80.0:
		return
	_t += delta
	_tint = _tint.lerp(PEARL if done() else colour(), 1.0 - exp(-2.0 * delta))
	_shine = lerpf(_shine, 1.0 if done() else 0.45 if even() else 0.05, 1.0 - exp(-1.2 * delta))
	_brew.material_override.set_shader_parameter("tint", _tint)
	_brew.material_override.set_shader_parameter("shine", _shine)
	_brew.material_override.set_shader_parameter("iris", _iris)
	_iris = lerpf(_iris, 1.0 if even() or done() else 0.0, 1.0 - exp(-1.5 * delta))
	_glow.light_color = _tint
	_glow.light_energy = _shine * 1.7
	var lit := gardens()
	for i in _pearls.size():
		var a := i * TAU / 3.0 + _t * (0.5 if awake() else 0.08)
		_pearls[i].position = Vector3(cos(a) * 1.15, SURFACE + 1.25 + sin(_t * 0.9 + i * 2.0) * 0.10, sin(a) * 1.15)
		var tone: Color = GARDENS[i][0] if lit[i] else Color("8b93a8")
		var mat: StandardMaterial3D = _pearls[i].material_override
		mat.albedo_color = tone
		mat.emission_enabled = lit[i]
		mat.emission = tone
		mat.emission_energy_multiplier = 0.7
		_lights[i].light_energy = 1.4 if lit[i] else 0.0
