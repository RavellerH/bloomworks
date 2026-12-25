class_name WhiteGarden
extends Node3D
## The first of Pearlhaven's gardens, in the lagoon south of the pier. Five great corals gone white, and an
## old mosaic that shows how they looked: a shape to each medallion, in one kind of tile or in two. The
## witch pours dyes of her own over them; two in one coral make a third colour, and what the tide rinses
## out it gives back. Once all five are right, the colour runs out over that side of the lagoon.

signal said(text: String)
signal bloomed

const MODELS := "res://assets/sites/%s.glb"
const PLACE := Biomes.GARDEN + Vector2(0, -1.0)
const DYES := ["rose_dye", "gold_dye", "tide_dye"]
const TINTS := {"rose_dye": Color("ff5c92"), "gold_dye": Color("ffc53a"), "tide_dye": Color("2fa4ea")}
const MIXED := {"rose_dye+gold_dye": Color("ff8742"), "gold_dye+tide_dye": Color("5cc968"), "rose_dye+tide_dye": Color("9d6cf2")}
## The corals from left to right as they stand: [model, size, the dyes the mosaic shows for it].
const BEDS := [["coral_brain", 1.0, ["rose_dye"]], ["coral_branch", 2.5, ["gold_dye"]], ["coral_tubes", 1.0, ["gold_dye", "tide_dye"]], ["coral_fan", 2.6, ["rose_dye", "gold_dye"]], ["coral_cups", 2.7, ["rose_dye", "tide_dye"]]]
const NAMES := {"rose_dye": "rose", "gold_dye": "gold", "tide_dye": "blue"}
const BONE := Color("f3eee6")
const SKIN := """shader_type spatial;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float shine = 0.0;
vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void vertex() { VERTEX.x += sin(TIME * 0.9 + VERTEX.y * 1.4) * VERTEX.y * VERTEX.y * 0.012; }
void fragment() {
	vec3 c = linear(COLOR.rgb);
	c = mix(c, c * tint.rgb, step(max(COLOR.r, max(COLOR.g, COLOR.b)) - min(COLOR.r, min(COLOR.g, COLOR.b)), 0.07 * max(COLOR.r, max(COLOR.g, COLOR.b))));
	ALBEDO = c;
	ROUGHNESS = 0.8;
	EMISSION = c * (0.10 + shine);
}"""

var player: CharacterBody3D
var held := 0                  # which of the dyes she would pour next
var _corals: Array[Node3D] = []
var _now: Array[Color] = []
var _shine: Array[float] = []


func _ready() -> void:
	var skin := Deep._shader(SKIN)
	var wall_at := Reef.on_ground(PLACE + Vector2(0, 8.5))
	var wall := ShopInteriors.furnish((load(MODELS % "mosaic_wall") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, PI), wall_at + Vector3(0, -0.15, 0)), 1, true)
	add_child(wall)
	_touch(wall, "mosaic", Vector3(8.2, 3.2, 0.7), Vector3(0, 1.6, 0))
	for i in BEDS.size():
		var a := PI + PI * (i + 0.5) / BEDS.size()
		var p := PLACE + Vector2(cos(a) * 6.4, sin(a) * 5.0 + 1.0)
		var foot := ShopInteriors.furnish((load(MODELS % "coral_bed") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, a), Reef.on_ground(p) + Vector3(0, -0.06, 0)), 1, true)
		add_child(foot)
		var coral: Node3D = (load(MODELS % BEDS[i][0]) as PackedScene).instantiate()
		coral.scale = Vector3.ONE * float(BEDS[i][1])
		coral.position.y = 0.42
		foot.add_child(coral)
		for mi: MeshInstance3D in coral.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = skin
		_touch(foot, "bed:%d" % i, Vector3(2.0, 2.4, 2.0), Vector3(0, 1.2, 0))
		_corals.append(coral)
		_now.append(BONE)
		_shine.append(0.0)
	StoryState.changed.connect(_catch_up)


func _touch(on: Node3D, what: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 3
	body.set_meta("deep", what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)


static func done() -> bool:
	return StoryState.has_flag("white_garden")


static func poured(bed: int) -> Array:
	return DYES.filter(func(dye: String) -> bool: return StoryState.has_flag("garden_%d_%s" % [bed, dye]))


static func colour(dyes: Array) -> Color:
	if dyes.is_empty():
		return BONE
	return TINTS[dyes[0]] if dyes.size() == 1 else MIXED["+".join(dyes)]


static func right(bed: int) -> bool:
	return poured(bed) == BEDS[bed][2]


## The dyes in the bag that this coral hasn't had yet.
func _offers(bed: int) -> Array:
	var had := poured(bed)
	return DYES.filter(func(dye: String) -> bool: return not dye in had and int(Factory.totals.get(dye, 0)) > 0)


func hint(what: String) -> String:
	if what == "mosaic":
		return "E  Look at the mosaic"
	if done():
		return "It hums a little, if you put your ear to it"
	var bed := what.get_slice(":", 1).to_int()
	var had := poured(bed)
	var rinse := "Shift+E  Let the tide rinse it" if not had.is_empty() else ""
	if had.size() == 2:
		return rinse
	var offers := _offers(bed)
	if offers.is_empty():
		return rinse if rinse != "" else "White all through. It looks thirsty for a dye"
	var line := "E  Pour in %s" % Factory.ITEMS[offers[held % offers.size()]].name
	if offers.size() > 1:
		line += "   ·   R  Another dye"
	return line + ("   ·   " + rinse if rinse != "" else "")


func swap() -> void:
	held += 1


func use(what: String) -> void:
	if what == "mosaic":
		said.emit("It shows five corals, each its own shape. Some are laid in one kind of tile, and some in two")
		return
	if done():
		return
	var bed := what.get_slice(":", 1).to_int()
	var had := poured(bed)
	if Input.is_key_pressed(KEY_SHIFT) or had.size() == 2:
		rinse(bed)
		return
	var offers := _offers(bed)
	if not offers.is_empty():
		pour(bed, offers[held % offers.size()])


func pour(bed: int, dye: String) -> void:
	Factory.spend({dye: 1})
	StoryState.set_flag("garden_%d_%s" % [bed, dye])
	var at: Vector3 = _corals[bed].global_position + Vector3(0, 1.0, 0)
	player.cast(at, "offer", TINTS[dye])
	player._light._burst(at, TINTS[dye], 26, 0.4, 1.5, Vector3(0, 0.6, 0), 0.10)
	Sound.at("bubble", at, -4.0, 0.1)
	_shine[bed] = 0.5
	var had := poured(bed)
	if range(BEDS.size()).all(right):
		_bloom()
	elif right(bed):
		Sound.play("found", -10.0, 0.9 + 0.06 * bed)
		said.emit("The coral takes the colour, and holds it")
	elif had.size() == 2:
		said.emit("The two run together into a third")


## The tide takes the colour out again, and gives the dyes back.
func rinse(bed: int) -> void:
	var had := poured(bed)
	for dye: String in had:
		StoryState.set_flag("garden_%d_%s" % [bed, dye], false)
		Factory.add_items(dye, 1)
	if not had.is_empty():
		Sound.at("swim_1", _corals[bed].global_position, -6.0, 0.1)
		said.emit("The tide rinses it white, and leaves the dye in your hands")


func _bloom() -> void:
	StoryState.set_flag("white_garden")
	Factory.add_items("moon_pearl", 2)
	Factory.add_items("starshard", 1)
	Sound.play("wake", -7.0)
	for i in _shine.size():
		_shine[i] = 1.0
	said.emit("All five remember. The colour runs out over the lagoon  ·  two Moon Pearls and a Starshard")
	bloomed.emit()


## A save has been opened: straight to the colours it holds.
func _catch_up() -> void:
	for i in BEDS.size():
		if poured(i).is_empty() and not done():
			_shine[i] = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for i in _corals.size():
		_now[i] = _now[i].lerp(colour(poured(i)), 1.0 - exp(-2.2 * delta))
		_shine[i] = move_toward(_shine[i], 0.16 if done() else 0.0, delta * 0.35)
		for mi: MeshInstance3D in _corals[i].find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("tint", _now[i])
			mi.set_instance_shader_parameter("shine", _shine[i])
