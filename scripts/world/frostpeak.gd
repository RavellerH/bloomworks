class_name Frostpeak
extends Node3D
## Things to find on Frostpeak Summit, mostly from the air: a shrine on the peak with a beacon
## crystal and prayer flags, a hermitage on a ledge facing Moonwell (cable_car.gd goes up to it),
## the bones of a great dragon on the east slope, steaming hot springs, an old crystal mine and
## a ruined watchtower on the second peak.

const BONE := Color("efe6d2")

## Where the old dragon's head and heart are, for the story.
static var dragon_head := Transform3D()
static var dragon_big := 1.0             # how large her head is
static var dragon_chest := Vector3.ZERO
static var dragon_body: DragonBody
static var dragon_stone: DragonStone
static var _bones: Array[Node] = []
var _beacon: Node3D


func _ready() -> void:
	_light(_site("shrine"))
	var ledge := _site("hermitage") + Vector3(0, 0, 5)
	var abbey := Abbey.new()
	abbey.position = ledge + Vector3(0, 0.4, 0)
	abbey.deep = ledge.y + 0.4 - _lowest(ledge, 13.2) + 2.0
	add_child(abbey)
	_dragon(_site("dragon"))
	for pool: Array in PeakSights.POOLS:
		var at := _site("springs") + Vector3(pool[0].x, 0, pool[0].y)
		at.y = _h(at.x, at.z) + 0.6
		_steam(at, pool[1])
	Solid.each(self, Island.height)
	Palette.gather(self, _bones)
	add_child(PeakSights.new())


func _site(id: String) -> Vector3:
	var s: Array = Island.PEAK_SITES[id]
	return Vector3(s[0].x, s[2], s[0].y)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _beacon:
		_beacon.rotation.y = t * 0.5
		_beacon.position.y = _beacon.get_meta("y") + sin(t * 1.1) * 0.4


func _h(x: float, z: float) -> float:
	return Island.height(x, z)


func _lowest(p: Vector3, size: float) -> float:
	var lo := INF
	for k in 12:
		var q := Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / 12.0) * size
		lo = minf(lo, _h(q.x, q.y))
	return minf(lo, _h(p.x, p.z))


## The crystal that floats in the summit shrine. What it stands in is PeakSights'.
func _light(peak: Vector3) -> void:
	var top := peak.y + 0.6
	_beacon = Node3D.new()
	_beacon.position = Vector3(peak.x, top + 3.2, peak.z)
	_beacon.set_meta("y", _beacon.position.y)
	add_child(_beacon)
	var gem := Gem.shard(1.5, 3.2, Color("9fe7ff"), 0, 1.0, true)
	gem.position.y = -0.6
	_beacon.add_child(gem)
	var light := OmniLight3D.new()
	light.light_color = Color("9fe7ff")
	light.light_energy = 3.0
	light.omni_range = 22.0
	_beacon.add_child(light)


## A place in front of her, in heads: so far ahead, aside and above her eyes, and never under the ground.
static func before_her(ahead: float, aside: float, up: float) -> Vector3:
	var a := dragon_head.basis.z.slide(Vector3.UP).normalized()
	var at := dragon_head.origin + (a * ahead + dragon_head.basis.x.normalized() * aside + Vector3.UP * up) * dragon_big
	at.y = maxf(at.y, Island.height(at.x, at.z) + 5.0)
	return at


## A great dragon, as large as the mountain and long taken for a part of it. Her head lies on the east
## slope with its chin in the valley, looking over the gate at the town; her neck comes up out of the sea
## behind Frostpeak and over the ridge, past the ledge. Bones first, with crystals grown between them.
func _dragon(p: Vector3) -> void:
	var before := get_child_count()
	const BIG := 24.0
	dragon_big = BIG
	dragon_head = Transform3D(Basis.from_euler(Vector3(deg_to_rad(22.0), deg_to_rad(-3.0), 0)).scaled(Vector3.ONE * BIG), Vector3(154, 66, -298))
	var line := Curve3D.new()
	for q: Array in [[dragon_head * Vector3(0, 0.1, -1.3), dragon_head.basis.z * -0.5], [p + Vector3(34, 32, -24), Vector3(-13, 3, -9)],
			[p + Vector3(4, 40, -50), Vector3(-7, 1, -11)], [p + Vector3(-10, 30, -80), Vector3(-1, -7, -11)], [p + Vector3(-8, -26, -126), Vector3(1, -20, -10)], [p + Vector3(-4, -124, -150), Vector3(0, -22, -2)]]:
		line.add_point(q[0], -q[1], q[1])
	var spine: Array[Vector3] = []
	for i in 34:
		spine.append(line.sample_baked(line.get_baked_length() * i / 33.0, true))
	dragon_chest = p + Vector3(10, 24, -34)
	var stone := DragonStone.new()
	stone.spine = spine
	stone.ground = p.y
	stone.head = dragon_head
	add_child(stone)
	dragon_stone = stone
	_bones = get_children().slice(before)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 9:
		var q := Vector2(p.x + rng.randf_range(-16, 14), p.z - 14.0 + rng.randf_range(-6, 6))
		var at := Vector3(q.x, _h(q.x, q.y), q.y)
		var tall := rng.randf_range(1.8, 4.2)
		var gem := Gem.shard(0.95, tall, Color("c9a6ff"), i)
		gem.position = at + Vector3(0, tall * 0.4, 0)
		gem.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		add_child(gem)
	dragon_body = DragonBody.new()
	dragon_body.spine = spine
	dragon_body.ground = p.y
	dragon_body.head = dragon_head
	add_child(dragon_body)
	var glow := OmniLight3D.new()
	glow.light_color = Color("c9a6ff")
	glow.light_energy = 1.5
	glow.omni_range = 16.0
	glow.position = p + Vector3(0, 3, 0)
	add_child(glow)


func _steam(at: Vector3, radius: float) -> void:
	var parts := GPUParticles3D.new()
	parts.amount = 18
	parts.lifetime = 5.0
	parts.preprocess = 5.0
	parts.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 20, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.7
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.2, 0.1, 0.1)
	pm.scale_min = 1.0
	pm.scale_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 0.26))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	parts.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(3, 3)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(soft.get_point_count() - 1, Color(1, 1, 1, 0))
	var blob := GradientTexture2D.new()
	blob.gradient = soft
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	blob.width = 32
	blob.height = 32
	var mat := StandardMaterial3D.new()
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # it makes room for whoever walks into it
	mat.distance_fade_min_distance = 1.0
	mat.distance_fade_max_distance = 9.0
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = blob
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.5)
	puff.material = mat
	parts.draw_pass_1 = puff
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = at
	add_child(parts)
