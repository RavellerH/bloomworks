class_name Deep
extends Node3D
## The world below the water, in Starfall Lake and round the island: how it looks from underneath, the
## fish and plants that live there, three drowned arches and a boat somebody lost. Plants and fish are
## put out one stretch of water at a time as the witch comes near. Models from tools/blender/make_sites.py.

signal said(text: String)
signal page(content: Array)

const MODELS := "res://assets/sites/%s.glb"
const SEA := Island.SEA_LEVEL
const NEAR := 85.0
const SECTORS := 40                     # stretches of sea round the island
const SHORE := Vector2(436.0, 474.0)    # the sea bed she can swim over
const LAKE_REACH := 66.0
const WEDGES := 6                       # stretches of the lagoon and reef round Pearlhaven; the last one is its drowned town
const BONE := [Color("f4efe6"), Color("e9e6ee"), Color("fff6ea"), Color("dfe3e8")]   # coral that has lost its colour
const ARCHES := [[Vector2(-136, 47), 0.7], [Vector2(-118, -3), -0.4], [Vector2(-86, 40), 1.9]]
const BOAT := [Vector2(-363, 262), 0.9]
const FISH := {"minnow": [16, [Color("ffb38a"), Color("9fe0ff"), Color("ffe08a"), Color("d9c6ff")], 1.5], "round": [7, [Color("ff9ab8"), Color("8fe0c8"), Color("b7b0ff"), Color("ffd27a")], 0.8],
	"ribbon": [4, [Color("9fc4ff"), Color("ffc4dc")], 1.1]}
const CORALS := [Color("ff9a8a"), Color("ffb3d1"), Color("ffd08a"), Color("c9a6ff"), Color("8fd8cc")]
const NOTE := ["In the lid of a sea chest", "MARLOW FINCH, GENERAL GOODS\n\nOne boat, slightly used.\nOne sail, slightly.\nForty coins, all my own.\nSilk, two bolts, for whoever is rich there.\n\nIf found: I expect I made it. I've very good arms. If I'm in a town somewhere with my hands in my pockets, please don't tell me what I lost. Tell me what the weather's like.\n\nIf I didn't make it, then it's yours, and so is the weather."]

const TONE := """
vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
"""
const FISH_SKIN := """shader_type spatial;
instance uniform vec3 shy = vec3(0.0, 90.0, 0.0);   // where the witch is, from the middle of the school
""" + TONE + """
void vertex() {
	float size = COLOR.a;
	float round_ = INSTANCE_CUSTOM.y;
	float a = INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.w / round_;
	vec3 at = vec3(cos(a) * round_, INSTANCE_CUSTOM.z + sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 3.0) * 0.18, sin(a) * round_ * 0.75);
	vec3 off = at - shy;
	at += normalize(off + vec3(0.001)) * max(2.4 - length(off), 0.0) * 0.9;
	vec3 ahead = normalize(vec3(-sin(a), 0.0, cos(a) * 0.75));
	mat3 turn = mat3(vec3(ahead.z, 0.0, -ahead.x), vec3(0.0, 1.0, 0.0), ahead);
	vec3 v = VERTEX;
	v.x += sin(TIME * 8.0 * INSTANCE_CUSTOM.w + v.z * 7.0 + INSTANCE_CUSTOM.x * 9.0) * (0.035 + max(-v.z, 0.0) * 0.22);
	VERTEX = turn * v * size + at;
	NORMAL = turn * NORMAL;
}
void fragment() { ALBEDO = linear(COLOR.rgb); ROUGHNESS = 0.55; SPECULAR = 0.4; EMISSION = ALBEDO * 0.12; }"""
const PLANT_SKIN := """shader_type spatial;
render_mode cull_disabled;
uniform float bend = 0.05;
""" + TONE + """
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float up = VERTEX.y * VERTEX.y * bend;
	VERTEX.x += sin(TIME * 0.9 + at.x * 0.6 + VERTEX.y * 0.9) * up;
	VERTEX.z += cos(TIME * 0.7 + at.z * 0.6 + VERTEX.y * 0.8) * up;
}
void fragment() { ALBEDO = linear(COLOR.rgb); ROUGHNESS = 0.9; SPECULAR = 0.2; EMISSION = ALBEDO * 0.16; }"""
## Drawn over everything while the eye is under: water takes the red first, then the rest.
const VEIL := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float level = -1.0;
uniform float light = 1.0;
uniform vec3 sun = vec3(0.3, 0.8, 0.2);
uniform float dark = 0.0;     // under the kelp, where the day doesn't reach
varying flat vec3 eye;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); eye = INV_VIEW_MATRIX[3].xyz; }
float bands(vec2 p) { return sin(p.x * 1.7 + TIME * 0.35) * sin(p.x * 0.9 - p.y * 0.7 - TIME * 0.22) * sin(p.y * 1.3 + TIME * 0.28); }
void fragment() {
	vec2 uv = SCREEN_UV + vec2(sin(SCREEN_UV.y * 22.0 + TIME * 1.3), cos(SCREEN_UV.x * 18.0 + TIME * 1.1)) * 0.0011;
	float d = texture(depths, uv).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(d, 0.00001), 1.0);
	vec3 view = back.xyz / back.w;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(view, 0.0)).xyz);
	float far = length(view);
	float under = max(level - eye.y, 0.0);
	if (way.y > 0.0) far = min(far, under / max(way.y, 0.0001));
	float down = under - way.y * min(far, 14.0) * 0.5;
	vec3 water = mix(vec3(0.012, 0.085, 0.16), vec3(0.075, 0.36, 0.43), exp(-max(down, 0.0) * 0.14)) * light;
	water *= mix(1.0, 0.10, dark);
	vec3 left = exp(-far * vec3(0.068, 0.040, 0.034) * mix(1.0, 3.2, dark));
	float shaft = smoothstep(0.12, 0.75, bands((eye.xz + way.xz * 6.0 - sun.xz * (way.y * 6.0)) * 0.55)) * smoothstep(-0.5, 0.7, way.y) * light;
	ALBEDO = texture(seen, uv).rgb * mix(1.0, 0.20, dark) * left + water * (1.0 - left) + vec3(0.10, 0.17, 0.16) * shaft * (1.0 - left.r) * (1.0 - dark);
}"""
## The top of the water, from below: a bright round window overhead, and a dark mirror beyond it.
const CEILING := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float light = 1.0;
uniform float dark = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float wave(vec2 p) { return sin(p.x * 1.1 + TIME * 0.8) + sin(p.y * 1.4 - TIME * 0.7) + sin((p.x + p.y) * 0.8 + TIME * 1.1) + sin((p.x - p.y) * 2.1 - TIME * 1.4) * 0.5; }
void fragment() {
	vec3 way = at - INV_VIEW_MATRIX[3].xyz;
	float far = length(way);
	way /= far;
	vec2 slope = vec2(wave(at.xz + vec2(0.1, 0.0)) - wave(at.xz), wave(at.xz + vec2(0.0, 0.1)) - wave(at.xz));
	float open = smoothstep(0.50, 0.80, way.y + dot(slope, way.xz) * 0.55 + (slope.x + slope.y) * 0.10);
	float glint = smoothstep(0.16, 0.30, abs(slope.x) + abs(slope.y) * 0.8);
	vec3 col = mix(vec3(0.05, 0.27, 0.36), vec3(0.62, 0.92, 0.96), open) + glint * vec3(0.10, 0.16, 0.16);
	ALBEDO = mix(vec3(0.05, 0.28, 0.36), col, exp(-far * 0.045)) * light * mix(1.0, 0.10, dark);
	ALPHA = mix(mix(0.92, 0.45, open) * exp(-max(far - 30.0, 0.0) * 0.06), 1.0, dark);
}"""

static var under := false       # whether the eye is below the water

var player: CharacterBody3D
var _veil: MeshInstance3D
var _ceiling: MeshInstance3D
var _motes: GPUParticles3D
var _muffle: Array = []          # [bus, effect]
var _stretches: Array = []       # [middle, its node or null, schools]
var _arches: Array[Node3D] = []
var _rings: Array[Node3D] = []
var reef: Reef
var garden: WhiteGarden
var tides: TideBells
var forest: DarkForest
var admiral: Admiral
var tide: LongTide
var _gloom := 0.0
var _timer := 0.0
var _sorts := {}                 # model name -> [mesh, material]


func _ready() -> void:
	_stretches.append([Vector2(Island.LAKE[0]), null, []])
	for k in SECTORS:
		_stretches.append([Vector2.from_angle((k + 0.5) * TAU / SECTORS) * (SHORE.x + SHORE.y) * 0.5, null, []])
	for k in WEDGES:
		_stretches.append([Biomes.REEF + Vector2.from_angle((k + 0.5) * TAU / WEDGES) * 72.0, null, []])
	_stretches.append([Biomes.DROWNED, null, []])
	reef = Reef.new()
	reef.player = player
	reef.said.connect(func(text: String): said.emit(text))
	add_child(reef)
	reef.gate.page.connect(func(content: Array): page.emit(content))
	reef.gate.cauldron.woke.connect(_colour_runs)
	garden = WhiteGarden.new()
	garden.player = player
	garden.said.connect(func(text: String): said.emit(text))
	garden.bloomed.connect(_colour_runs)
	reef.add_child(garden)
	tides = TideBells.new()
	tides.player = player
	tides.said.connect(func(text: String): said.emit(text))
	tides.bloomed.connect(_colour_runs)
	reef.add_child(tides)
	forest = DarkForest.new()
	forest.player = player
	forest.said.connect(func(text: String): said.emit(text))
	forest.bloomed.connect(_colour_runs)
	reef.add_child(forest)
	admiral = Admiral.new()
	admiral.player = player
	admiral.said.connect(func(text: String): said.emit(text))
	add_child(admiral)
	tide = LongTide.new()
	tide.player = player
	tide.said.connect(func(text: String): said.emit(text))
	add_child(tide)
	_make_veil()
	_make_arches()
	_make_boat()
	StoryState.changed.connect(_show_lit)
	_show_lit()


# ---- How it looks from below ----

func _make_veil() -> void:
	_veil = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_veil.mesh = quad
	_veil.material_override = _shader(VEIL)
	_veil.material_override.render_priority = -100
	_veil.extra_cull_margin = 16384.0
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.visible = false
	add_child(_veil)
	_ceiling = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	_ceiling.mesh = plane
	_ceiling.material_override = _shader(CEILING)
	_ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ceiling.visible = false
	add_child(_ceiling)
	_motes = GPUParticles3D.new()
	_motes.amount = 70
	_motes.lifetime = 7.0
	_motes.emitting = false
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 20, 28))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(10, 5, 10)
	drift.gravity = Vector3(0, 0.01, 0)
	drift.spread = 180.0
	drift.initial_velocity_max = 0.12
	drift.color_ramp = Wake._fading([0.0, 0.5, 0.5, 0.0])
	_motes.process_material = drift
	var speck := SphereMesh.new()
	speck.radius = 0.010
	speck.height = 0.020
	speck.radial_segments = 5
	speck.rings = 2
	speck.material = Wake._finish(null)
	_motes.draw_pass_1 = speck
	add_child(_motes)
	for bus in ["Effects", "Music"]:
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 720.0
		var i := AudioServer.get_bus_index(bus)
		AudioServer.add_bus_effect(i, low)
		AudioServer.set_bus_effect_enabled(i, AudioServer.get_bus_effect_count(i) - 1, false)
		_muffle.append([bus, low])


func _exit_tree() -> void:
	under = false
	for pair: Array in _muffle:
		var i := AudioServer.get_bus_index(pair[0])
		for k in range(AudioServer.get_bus_effect_count(i) - 1, -1, -1):
			if AudioServer.get_bus_effect(i, k) == pair[1]:
				AudioServer.remove_bus_effect(i, k)


static func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	if under != (eye.y < SEA):
		under = eye.y < SEA
		_veil.visible = under
		_ceiling.visible = under
		_motes.emitting = under
		for pair: Array in _muffle:
			var i := AudioServer.get_bus_index(pair[0])
			for k in AudioServer.get_bus_effect_count(i):
				if AudioServer.get_bus_effect(i, k) == pair[1]:
					AudioServer.set_bus_effect_enabled(i, k, under)
	if under:
		var high := sin((Town.hour() - 6.0) / 24.0 * TAU)
		var light := lerpf(0.16, 1.0, smoothstep(-0.12, 0.35, high)) * (1.0 - 0.35 * Weather.amount("cloud"))
		_veil.global_position = eye
		_veil.material_override.set_shader_parameter("light", light)
		_ceiling.global_position = Vector3(eye.x, SEA - 0.02, eye.z)
		_ceiling.material_override.set_shader_parameter("light", light)
		_motes.global_position = eye
		_gloom = move_toward(_gloom, DarkForest.dark(eye), delta * 0.7)
		_veil.material_override.set_shader_parameter("dark", _gloom)
		_ceiling.material_override.set_shader_parameter("dark", _gloom)
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.4
		_tend(eye)
	for stretch: Array in _stretches:
		if stretch[1] and stretch[1].visible:
			for school: MultiMeshInstance3D in stretch[2]:
				school.set_instance_shader_parameter("shy", player.global_position + Vector3(0, 0.9, 0) - school.global_position)
	_pass_arches()


# ---- What lives there ----

## Puts out the stretches of water near by, and hides those that aren't.
func _tend(eye: Vector3) -> void:
	for k in _stretches.size():
		var stretch: Array = _stretches[k]
		var near: bool = eye.y < 45.0 and Vector2(eye.x, eye.z).distance_to(stretch[0]) < NEAR + (30.0 if k == 0 else 0.0)
		if near and stretch[1] == null:
			_settle(k)
			return   # one at a time
		if stretch[1]:
			stretch[1].visible = near


func _spot(k: int, rng: RandomNumberGenerator) -> Vector2:
	if k == 0:
		return Vector2(Island.LAKE[0]) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * LAKE_REACH
	if k <= SECTORS:
		return Vector2.from_angle((k - 1 + rng.randf()) * TAU / SECTORS) * rng.randf_range(SHORE.x, SHORE.y)
	if k <= SECTORS + WEDGES:
		return Biomes.REEF + Vector2.from_angle((k - SECTORS - 1 + rng.randf()) * TAU / WEDGES) * rng.randf_range(44.0, 100.0)
	return Biomes.DROWNED + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf_range(0.10, 1.0)) * 33.0


func _settle(k: int) -> void:
	var stretch: Array = _stretches[k]
	var home := Node3D.new()
	add_child(home)
	stretch[1] = home
	var rng := RandomNumberGenerator.new()
	rng.seed = 6011 + k * 97
	var by_reef := k > SECTORS
	var pale := by_reef and not _coloured(k)
	var many := 4 if k == 0 else 3 if by_reef else 1
	var sights: Array[Vector2] = []     # gardens grow round whatever there is to find
	for arch: Array in ARCHES:
		sights.append(arch[0])
	sights.append(BOAT[0])
	for id: String in Finds.spots():
		if Finds.item_of(id) == "moon_pearl":
			sights.append(Vector2(Finds.spots()[id].x, Finds.spots()[id].z))
	sights = sights.filter(func(p: Vector2) -> bool: return p.distance_to(stretch[0]) < LAKE_REACH if k == 0 else not by_reef and p.length() > 400.0 and absf(angle_difference(p.angle(), stretch[0].angle())) < PI / SECTORS)
	for plan: Array in [["kelp", 44, 4.2, 1.5], ["seagrass", 130, 1.2, 2.2], ["coral_branch", 20, 2.4, 1.6], ["coral_fan", 20, 2.4, 1.8], ["coral_cups", 22, 2.0, 1.6], ["starfish", 9, 1.5, 3.0]]:
		var stands: Array[Transform3D] = []
		var tints: Array[Color] = []
		var brights: Array[Color] = []
		var clump := Vector2.ZERO
		for i in int(plan[1]) * many * (2 if by_reef and String(plan[0]).begins_with("coral") else 1):
			if i % 7 == 0:
				clump = _spot(k, rng) if sights.is_empty() or rng.randf() < 0.45 else sights[rng.randi() % sights.size()] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.5, 8.0)
			var p := clump + Vector2(rng.randfn(0.0, plan[3]), rng.randfn(0.0, plan[3]))   # model, how many, water it needs, how far a clump spreads
			var y := Island.height(p.x, p.y)
			if SEA - y < plan[2] or _taken(p) or absf(Island.height(p.x + 0.8, p.y) - y) > 0.9:
				continue
			var size := rng.randf_range(0.75, 1.35)
			if plan[0] == "kelp":
				size = minf(size, (SEA - y - 0.9) / 4.3)
			stands.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, y - 0.03, p.y)))
			var bright: Color = CORALS[rng.randi() % CORALS.size()]
			brights.append(bright)
			tints.append((BONE[rng.randi() % BONE.size()] if pale else bright) if String(plan[0]).begins_with("coral") or plan[0] == "starfish" else Color.WHITE.darkened(rng.randf() * 0.18))
		if not stands.is_empty():
			var mm := _crowd(plan[0], stands.size(), false)
			for i in stands.size():
				mm.multimesh.set_instance_transform(i, stands[i])
				mm.multimesh.set_instance_color(i, tints[i])
			if pale and (String(plan[0]).begins_with("coral") or plan[0] == "starfish"):
				mm.set_meta("brights", brights)
			home.add_child(mm)
	for sort: String in FISH:
		for n in (2 if sort == "minnow" else 1) * many:
			var middle := Vector3.INF
			var wide := rng.randf_range(2.6, 5.0) if sort != "ribbon" else rng.randf_range(3.5, 6.0)
			for tries in 40:
				var p := _spot(k, rng)
				var bed := -INF
				for a in 8:
					var q := p + Vector2.from_angle(a * TAU / 8.0) * (wide + 1.2)
					bed = maxf(bed, Island.height(q.x, q.y))
				if SEA - bed > 3.4 and p.distance_to(DarkForest.PLACE) > DarkForest.REACH + 6.0:
					middle = Vector3(p.x, rng.randf_range(bed + 1.3, SEA - 1.5), p.y)
					break
			if middle == Vector3.INF:
				continue
			var count: int = FISH[sort][0]
			var school := _crowd("fish_" + sort, count, true)
			var tint: Color = FISH[sort][1][rng.randi() % FISH[sort][1].size()]
			var start := rng.randf() * TAU
			var pace: float = FISH[sort][2] * rng.randf_range(0.8, 1.2) * (1.0 if rng.randf() < 0.5 else 0.85)
			for i in count:
				school.multimesh.set_instance_transform(i, Transform3D())
				school.multimesh.set_instance_color(i, Color(tint.lerp(Color.WHITE, rng.randf() * 0.3), rng.randf_range(0.85, 1.45)))
				school.multimesh.set_instance_custom_data(i, Color(start + rng.randf() * (2.2 if sort == "minnow" else 6.28), wide + rng.randf_range(-0.9, 0.9), rng.randf_range(-0.7, 0.7), pace))
			school.position = middle
			school.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 6, 18))
			home.add_child(school)
			stretch[2].append(school)


## Whether a stretch by the reef has its colour back. The White Garden's share is the lagoon from the pier
## round to the south, the Tide Bells' from there round to the west, and the Dark Forest's the north.
func _coloured(k: int) -> bool:
	var wedge := k - SECTORS - 1
	return (WhiteGarden.done() and wedge in [0, 1]) or (TideBells.done() and wedge in [2, 3]) or (DarkForest.done() and wedge in [4, 5]) or (SeaCauldron.done() and wedge == WEDGES)


## The colour comes back into the coral, nearest the garden first.
func _colour_runs() -> void:
	for k in _stretches.size():
		if k <= SECTORS or not _coloured(k) or _stretches[k][1] == null:
			continue
		for stand: Node in _stretches[k][1].get_children():
			if not stand.has_meta("brights"):
				continue
			var brights: Array = stand.get_meta("brights")
			var mm: MultiMesh = stand.multimesh
			var from: Array[Color] = []
			var wait: Array[float] = []
			for i in mm.instance_count:
				from.append(mm.get_instance_color(i))
				var at := mm.get_instance_transform(i).origin
				var flat := Vector2(at.x, at.z)
				wait.append(minf(flat.distance_to(WhiteGarden.PLACE), minf(flat.distance_to(TideBells.PLACE), minf(flat.distance_to(DarkForest.PLACE), flat.distance_to(Biomes.DROWNED + Vector2.from_angle(Reef.HALL) * 17.5)))) / 11.0)
			create_tween().tween_method(func(t: float):
				for i in mm.instance_count:
					var part := clampf(t - wait[i], 0.0, 1.0)
					if part > 0.0:
						mm.set_instance_color(i, from[i].lerp(brights[i], part)), 0.0, 9.0, 9.0)


func _crowd(model: String, count: int, swims: bool) -> MultiMeshInstance3D:
	if not _sorts.has(model):
		var scene: Node = (load(MODELS % model) as PackedScene).instantiate()
		var skin := _shader(FISH_SKIN if swims else PLANT_SKIN)
		if not swims:
			skin.set_shader_parameter("bend", {"kelp": 0.030, "seagrass": 0.11}.get(model, 0.0))
		_sorts[model] = [(scene.find_child("Paint") as MeshInstance3D).mesh, skin]
		scene.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = swims
	mm.mesh = _sorts[model][0]
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _sorts[model][1]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Kept free of plants: the arches, the boat, the pearls, and the keeper's stones in the lake.
func _taken(p: Vector2) -> bool:
	for arch: Array in ARCHES:
		if p.distance_to(arch[0]) < 3.6:
			return true
	for id: String in Finds.spots():
		if Finds.item_of(id) == "moon_pearl" and p.distance_to(Vector2(Finds.spots()[id].x, Finds.spots()[id].z)) < 1.3:
			return true
	if p.distance_to(WhiteGarden.PLACE + Vector2(0, 2)) < 9.5 or p.distance_to(TideBells.PLACE) < 15.5 or p.distance_to(DarkForest.PLACE) < DarkForest.REACH:
		return true
	if p.distance_to(Biomes.DROWNED) < 24.0:
		if p.distance_to(Biomes.DROWNED) < 7.6 or p.distance_to(Biomes.DROWNED + Vector2.from_angle(Reef.HALL) * 15.5) < 8.0:
			return true
		for house: Array in Reef.HOUSES:
			if p.distance_to(Biomes.DROWNED + Vector2.from_angle(house[1]) * float(house[2])) < 4.2:
				return true
	return p.distance_to(LongTide.PLACE) < 8.0 or p.distance_to(BOAT[0]) < 4.0 or p.distance_to(Secrets.ALL.lake.at) < 9.0


# ---- Three arches at the bottom of the lake ----

func _make_arches() -> void:
	for k in ARCHES.size():
		var p: Vector2 = ARCHES[k][0]
		var at := Transform3D(Basis(Vector3.UP, ARCHES[k][1]), Vector3(p.x, Island.height(p.x, p.y) - 0.12, p.y))
		var arch := ShopInteriors.furnish((load(MODELS % "drowned_arch") as PackedScene).instantiate(), at, 1, true)
		add_child(arch)
		for s: float in [-1.0, 1.0]:
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(0.55, 3.0, 0.55)
			shape.position = Vector3(s * 1.75, 1.5, 0)
			body.add_child(shape)
			arch.add_child(body)
		var ring := ShopInteriors.furnish((load(MODELS % "arch_light") as PackedScene).instantiate(), Transform3D(), 1)
		var glow := OmniLight3D.new()
		glow.light_color = Color("a8f0ff")
		glow.omni_range = 8.0
		glow.light_energy = 1.6
		glow.position.y = 2.45
		ring.add_child(glow)
		arch.add_child(ring)
		_arches.append(arch)
		_rings.append(ring)


func _show_lit() -> void:
	for k in _rings.size():
		_rings[k].visible = StoryState.has_flag("arch_%d" % k)


## An arch lights when she swims through it.
func _pass_arches() -> void:
	if not player.diving:
		return
	for k in _arches.size():
		var at: Vector3 = _arches[k].to_local(player.global_position + Vector3(0, 0.95, 0))
		if StoryState.has_flag("arch_%d" % k) or absf(at.z) > 0.5 or absf(at.x) > 1.4 or at.y > 4.0 or at.y < 0.2:
			continue
		StoryState.set_flag("arch_%d" % k)
		var lit := range(ARCHES.size()).filter(func(i: int) -> bool: return StoryState.has_flag("arch_%d" % i)).size()
		player._light._burst(_arches[k].global_position + Vector3(0, 2.4, 0), Color("a8f0ff"), 30, 0.6, 2.2, Vector3(0, 0.5, 0), 0.1)
		if lit < ARCHES.size():
			Sound.play("found", -9.0, 0.8 + 0.1 * lit)
			said.emit("The old stones light as you go through  ·  %d of %d" % [lit, ARCHES.size()])
		else:
			Factory.add_items("golden_sprout", 1)
			Factory.add_items("starshard", 2)
			Sound.play("reward", -8.0)
			said.emit("All three. Somebody used to race here. The lake gives you a Golden Sprout and two Starshards")


# ---- A boat somebody lost ----

func _make_boat() -> void:
	var p: Vector2 = BOAT[0]
	var at := Transform3D(Basis(Vector3.UP, BOAT[1]) * Basis(Vector3.BACK, 0.24), Vector3(p.x, Island.height(p.x, p.y) - 0.05, p.y))
	var boat := ShopInteriors.furnish((load(MODELS % "sunken_boat") as PackedScene).instantiate(), at, 1, true)
	add_child(boat)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffd98a")
	lamp.omni_range = 9.0
	lamp.light_energy = 1.8
	lamp.position = Vector3(0, 0.9, -2.0)
	boat.add_child(lamp)
	var hull := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.4, 0.8, 4.0)
	shape.position.y = 0.4
	hull.add_child(shape)
	boat.add_child(hull)
	var q := p + Vector2(1.9, 1.1)
	var chest := ShopInteriors.furnish((load(MODELS % "sea_chest") as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(q.x, Island.height(q.x, q.y) - 0.03, q.y)), 1, true)
	add_child(chest)
	var touch := StaticBody3D.new()
	touch.collision_layer = 3
	touch.set_meta("deep", "chest")
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(0.8, 0.7, 0.6)
	box.position.y = 0.35
	touch.add_child(box)
	chest.add_child(touch)


func hint(what: String) -> String:
	if what == "bell":
		return "E  Ring the bell"
	if what == "longtide":
		return tide.hint()
	if what.begins_with("tide"):
		return tides.hint(what)
	if what.begins_with("glim"):
		return forest.hint(what)
	if what.begins_with("salt"):
		return reef.gate.hint(what)
	if what != "chest":
		return garden.hint(what)
	return "E  Read the lid again" if StoryState.has_flag("boat_chest") else "E  Open the sea chest"


## R over something that takes one thing or another.
func swap(what: String) -> void:
	garden.swap()
	reef.gate.held += 1
	reef.gate.cauldron.held += 1


func use(what: String) -> void:
	if what == "bell":
		reef.ring()
		return
	if what == "longtide":
		tide.use()
		return
	if what.begins_with("tide"):
		tides.use(what)
		return
	if what.begins_with("glim"):
		return
	if what.begins_with("salt"):
		reef.gate.use(what)
		return
	if what != "chest":
		garden.use(what)
		return
	if not StoryState.has_flag("boat_chest"):
		StoryState.set_flag("boat_chest")
		Factory.add_items("moon_silk", 2)
		Shops.coins += 40
		Shops.changed.emit()
		said.emit("Forty coins and two Moon Silk, quite dry")
	page.emit([NOTE[0], NOTE[1], {}])
