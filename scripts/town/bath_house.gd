class_name BathHouse
extends Node3D
## At the top of Weavers' Lane, once four houses stand and there's warmth enough (WeaversLane.BATH): a basin to sit
## round with one's feet in and hear what people say when they're warm, and a tub behind a curtain, for one.

const FOLK := preload("res://scripts/town/townsfolk.gd")
const POOL := Vector3(-1.55, 0.0, -0.15)
const WATER := Vector2(3.4, 2.8)
const TUB := Vector3(2.45, 0.0, -2.3)
const NEAR := 3.4
## What's said over the water, whoever says it: by day, in the evening, and when it's late.
const TALK := [
	["“Is it meant to come up to the knee?” “It is if you're Hob”", "“I've walked from the harbour.” “I know, dear. The water knows, too”", "“My feet have gone quiet.” “Mine never do”", "“I only came to look.” That was an hour ago", "“That one's asleep, isn't it?” “That's the spout.” “Well, it's very peaceful”"],
	["“What did you do today?” “This”", "“My mother used to talk about the bath house. I thought that she'd made it up”", "Nobody says anything for a while. It's a good while", "“Budge up.” Everybody does, all the way round, until the first one's been moved as well", "“You can see our window from here.” “Which?” “The one with somebody in it”"],
	["There's only the water now, and somebody's forgotten towel", "The stone dragon goes on dribbling. It's very good company", "The steam goes up through the roof, and gets in among the stars"],
]
const WHY := "‘Warmed by the Gate, and the Gate by whoever pours. Nobody underneath was asked for it’"

var main: Node
var _said := 0
var _line := 4.0
var _was := false


func _ready() -> void:
	add_child(ShopInteriors.furnish((load("res://assets/sites/bath_house.glb") as PackedScene).instantiate(), Transform3D(), 1, true))
	_landing()
	_water()
	for at: Array in [[POOL + Vector3(0, 0.55, 0), Vector3(1.6, 0.05, 1.2), 22], [Vector3(0, 5.2, 0), Vector3(1.2, 0.05, 0.25), 10]]:
		add_child(_steam(at[0], at[1], at[2]))
	var tub := DecorView.build_item("bubble_bath")
	tub.position = TUB
	add_child(tub)
	_touch("tub", Vector3(1.75, 0.8, 1.08), TUB + Vector3(0, 0.4, 0), 3)
	_touch("why", Vector3(0.95, 1.3, 0.6), Vector3(POOL.x, 0.7, -1.95), 2)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = Sound.stream("trickle", true)
	sound.volume_db = -14.0
	sound.max_distance = 16.0
	sound.unit_size = 3.0
	sound.bus = "Around"
	sound.position = POOL + Vector3(0, 0.6, -1.4)
	add_child(sound)
	if DisplayServer.get_name() != "headless":
		sound.play()


## From the round paving at the top of the lane to the floor.
func _landing() -> void:
	var slab := MeshInstance3D.new()
	slab.mesh = BoxMesh.new()
	slab.mesh.size = Vector3(5.7, 3.2, 2.3)
	slab.position = Vector3(1.5, -1.765, 4.7)
	slab.material_override = Palette.toon(Color("cfc4dc"))
	add_child(slab)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = slab.mesh.size
	body.add_child(shape)
	slab.add_child(body)


func _touch(what: String, size: Vector3, at: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("story", "lane:" + what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	add_child(body)


func _water() -> void:
	var pool := MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	pool.mesh.size = WATER
	pool.position = POOL + Vector3(0, 0.33, 0)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "
shader_type spatial;
render_mode cull_disabled;
varying vec2 at;
float ring(vec2 p, vec2 c, float t) {
	float d = length(p - c);
	return sin(d * 13.0 - t * 3.2) * exp(-d * 1.5);
}
void vertex() { at = VERTEX.xz; }
void fragment() {
	float r = ring(at, vec2(0.0, -1.15), TIME) + 0.35 * ring(at, vec2(1.4, 0.9), TIME * 0.8) + 0.35 * ring(at, vec2(-1.5, 0.5), TIME * 0.7 + 2.0);
	float glint = smoothstep(0.62, 0.95, r + 0.25 * sin(at.x * 9.0 + TIME) * sin(at.y * 11.0 - TIME * 0.8));
	ALBEDO = mix(vec3(0.16, 0.52, 0.52), vec3(0.62, 0.88, 0.84), clamp(0.35 + r * 0.35, 0.0, 1.0)) + glint * 0.25;
	EMISSION = ALBEDO * 0.10;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = 0.86;
}
"
	pool.material_override = mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 16:
		var petal := MeshInstance3D.new()
		petal.mesh = SphereMesh.new()
		petal.mesh.radius = 0.05
		petal.mesh.height = 0.02
		petal.mesh.radial_segments = 7
		petal.mesh.rings = 2
		petal.scale.x = 0.7
		petal.rotation.y = rng.randf() * TAU
		petal.position = POOL + Vector3(rng.randf_range(-1.5, 1.5), 0.34, rng.randf_range(-1.1, 1.2))
		petal.material_override = Palette.toon(Color("ffb8d0") if k % 3 else Color("fff4f8"))
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		petal.visibility_range_end = 30.0
		add_child(petal)
	var stream := Palette.cyl(0.022, 0.035, 0.46, Color("cfeeee"), POOL + Vector3(0, 0.55, -1.12))
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)


func _steam(at: Vector3, wide: Vector3, many: int) -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.position = at
	steam.amount = many
	steam.lifetime = 5.0
	steam.preprocess = 5.0
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = wide
	steam.direction = Vector3.UP
	steam.gravity = Vector3(0, 0.05, 0)
	steam.initial_velocity_min = 0.10
	steam.initial_velocity_max = 0.26
	steam.scale_amount_min = 0.7
	steam.scale_amount_max = 1.7
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	steam.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.7, 0.7)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	paint.albedo_texture = soft
	puff.material = paint
	steam.mesh = puff
	steam.visibility_range_end = 55.0
	return steam


## The seats that the townsfolk use: along the back and on the left. The others are kept for her.
func seats() -> Array:
	var out := []
	for at: Array in [[Vector3(-2.97, 0, -1.77), Vector3.BACK], [Vector3(-0.13, 0, -1.77), Vector3.BACK], [Vector3(-3.47, 0, 0.78), Vector3.RIGHT], [Vector3(-3.47, 0, -0.15), Vector3.RIGHT]]:
		out.append([global_transform * at[0], global_basis * at[1], "sit"])
	for at: Array in [[Vector3(-3.0, 0, 2.6), Vector3(0.4, 0, -1)], [Vector3(0.6, 0, 2.5), Vector3(-0.6, 0, -1)]]:
		out.append([global_transform * at[0], global_basis * at[1], "talk"])
	return out


## Whoever is in there, with their feet in it.
func fill(seeds: Array) -> Array:
	var out := []
	var spots := seats()
	for k in seeds.size():
		var one := FOLK.new()
		one.spots = spots
		one.seed_value = seeds[k]
		one.night_owl = k == 1
		one.position = spots[k][0] + Vector3(0, 0.3, 0)
		one.top_level = true
		add_child(one)
		one.global_position = spots[4 + k % 2][0] + Vector3(k * 0.4, 0.05, 0)
		one._target = k
		out.append(one)
	return out


static func hint(what: String) -> String:
	return "E  Shut the curtain. A bath, up to the chin" if what == "tub" else WHY


func use(what: String) -> void:
	if what == "tub":
		main._rituals.bathe(global_transform * TUB, global_rotation.y)


func soaking() -> bool:
	return main.player.resting == "sit" and to_local(main.player.global_position).distance_to(POOL) < NEAR


## With her feet in, she hears what there is to hear.
func _process(delta: float) -> void:
	var now := soaking()
	if now and not _was:
		Sound.at("splash", main.player.global_position, -16.0)
		_line = 3.0
	_was = now
	if not now:
		return
	_line -= delta
	if _line <= 0.0:
		_line = 9.0
		var h := Town.hour()
		var says: Array = TALK[2 if h >= 21.5 or h < 6.5 else 1 if h >= 17.0 else 0]
		main.build.say(says[_said % says.size()])
		_said += 1
