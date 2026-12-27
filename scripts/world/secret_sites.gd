class_name SecretSites
extends Node3D
## The five keepers' secrets out in the world (secrets.gd says what they are). Each site is made of
## models from tools/blender/make_sites.py when the witch first comes near, and plays only while she
## is. All of them end the same way: a stone egg with an ear carved on it swings open.

signal said(text: String)
signal page(content: Array)

const MODELS := "res://assets/sites/%s.glb"
const NEAR := 95.0
const REACH := 5.0
const CAPS := [Color("ff8fb8"), Color("ffd27a"), Color("8fe0a8"), Color("8fc8ff"), Color("c9a8ff")]
const CAP_NAMES := ["pink", "gold", "green", "blue", "violet"]
const BEAM := Color("ffdf8a")
const STILL := 0.45               # slower than this, she is standing still
const WAIT := 0.9                 # seconds on one stone before the next comes
const HUSH := 9.0                 # seconds of quiet that open the ring
const SONG := [2, 0, 4, 1, 3]     # the order the frogs sing in

var player: CharacterBody3D
var _sites := {}                  # id -> its root, once made
var _t := 0.0
var _pace := 0.0                  # how fast she is moving, eased
var _was := Vector3.ZERO
var _doors := {}                  # id -> [left, right, tablet]
# the grove
var _caps: Array[Node3D] = []
var _glow: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _tune: Array[int] = []
var _at := -1                     # which note she is on; -1 while nobody has asked them to sing
var _play := -1.0                 # seconds into their singing it, or -1
var _sulk := 0.0
var _round := 0
# the desert
var _mirrors: Array[Node3D] = []
var _turns: Array[int] = [3, 5, 2]
var _beams: Array[MeshInstance3D] = []
var _dial := 0.0
# the lake
var _stones: Array[Dictionary] = []
var _up := 0                      # stones standing out of the water
var _stood := 0.0
var _away := 0.0
# the fields
var _petals: Array = []           # [hinge, how far round, which ring]
var _open := 0.0
var _flies: Array[Node3D] = []
# the marsh
var _frogs: Array[Node3D] = []
var _notes: Array[MeshInstance3D] = []
var _bells: Array[Node3D] = []
var _rung := 0
var _hide := 0.0


func _ready() -> void:
	Secrets.changed.connect(_refresh)


func _process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	var here := player.global_position
	var step := Vector2(here.x - _was.x, here.z - _was.z).length() / maxf(delta, 0.001)
	_was = here
	_pace = lerpf(_pace, minf(step, 30.0), 1.0 - exp(-9.0 * delta))
	for id: String in Secrets.ALL:
		var c: Vector2 = Secrets.ALL[id].at
		var far := Vector2(here.x, here.z).distance_to(c)
		if far > NEAR:
			if _sites.has(id):
				_sites[id].visible = false
			continue
		if not _sites.has(id):
			_make(id)
			return
		_sites[id].visible = true
		_swing(id, delta)
		call("_run_" + id, delta, far)


# ---- making them ----

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, Island.height(p.x, p.y), p.y)


func _thing(name: String, parent: Node3D, at := Vector3.ZERO, yaw := 0.0, shadows := true) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1, shadows)
	parent.add_child(node)
	return node


## Something the witch's hand can find: E on it calls use("<id>:<what>").
func _touch(parent: Node3D, key: String, size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("secret", key)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	parent.add_child(body)
	return body


## Paints a white model.
static var _skins := {}


static func _skin(bumps: bool) -> NoiseTexture2D:
	if not _skins.has(bumps):
		var t := NoiseTexture2D.new()
		t.noise = FastNoiseLite.new()
		t.noise.noise_type = FastNoiseLite.TYPE_CELLULAR if bumps else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		t.noise.frequency = 0.055 if bumps else 0.02
		t.width = 256
		t.height = 256
		t.seamless = true
		t.generate_mipmaps = true
		t.as_normal_map = bumps
		t.bump_strength = 3.0
		if not bumps:
			t.color_ramp = Gradient.new()
			t.color_ramp.set_color(0, Color(0.74, 0.74, 0.78))
			t.color_ramp.set_color(1, Color(1.0, 1.0, 1.0))
		_skins[bumps] = t
	return _skins[bumps]


func _tint(node: Node3D, color: Color, glow := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.48
	paint.uv1_triplanar = true      # skin, not paint
	paint.uv1_scale = Vector3.ONE * 2.2
	paint.albedo_texture = _skin(false)
	paint.normal_enabled = true
	paint.normal_scale = 0.55
	paint.normal_texture = _skin(true)
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = glow
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			mi.material_override = paint
	return paint


func _make(id: String) -> void:
	var root := Node3D.new()
	root.name = id
	add_child(root)
	_sites[id] = root
	var c: Vector2 = Secrets.ALL[id].at
	call("_make_" + id, root, c)
	if Secrets.solved.has(id):
		_refresh()


func _egg(id: String, root: Node3D, at: Vector3, yaw: float) -> void:
	var egg := _thing("cache", root, at, yaw)
	var doors := []
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(s * 0.50, 0.32, 0.58)
		egg.add_child(hinge)
		var leaf := _thing("cache_door", hinge, Vector3(-s * 0.50, 0, 0))
		leaf.scale.x = s
		doors.append(hinge)
	var tablet := _thing("tablet", egg, Vector3(0, 0.60, 0.05), 0.0, false)
	doors.append(tablet)
	_doors[id] = doors
	_touch(egg, id + ":egg", Vector3(1.7, 1.8, 1.5), Vector3(0, 0.9, 0.05))


func _swing(id: String, delta: float) -> void:
	var d: Array = _doors.get(id, [])
	if d.is_empty():
		return
	var open: bool = Secrets.solved.has(id)
	var k := 1.0 - exp(-1.6 * delta)
	d[0].rotation.y = lerp_angle(d[0].rotation.y, -2.0 if open else 0.0, k)
	d[1].rotation.y = lerp_angle(d[1].rotation.y, 2.0 if open else 0.0, k)
	d[2].visible = open and not Secrets.taken.has(id)
	d[2].position.y = 0.60 + sin(_t * 1.7) * 0.03


func _refresh() -> void:
	if Secrets.solved.has("lake"):
		_up = _stones.size()
	if Secrets.solved.has("fields"):
		_open = 1.0


func _done(id: String) -> void:
	Secrets.solve(id)
	said.emit({"grove": "They let go of it. Behind you, stone turns on stone", "desert": "The dial fills with light. Something heavy sighs and swings open",
		"lake": "The water goes quite flat. On the islet, stone turns on stone", "fields": "The whole ring is open, and there's an egg in the middle of it", "marsh": "Every frog in the marsh sings it back to you. Stone turns on stone"}[id])


# ---- what the crosshair says, and what E does ----

func hint(key: String) -> String:
	var id := key.get_slice(":", 0)
	var what := key.get_slice(":", 1)
	if what == "egg":
		if not Secrets.solved.has(id):
			return "A stone egg, shut tight. There's an ear carved on it"
		return "E  Read what's written here" if Secrets.taken.has(id) else "E  Reach inside"
	if Secrets.solved.has(id):
		return ""
	match id:
		"grove":
			if what == "stump":
				return "E  Listen" if _play < 0.0 else "Shh. They're singing"
			if _sulk > 0.0:
				return "It's sulking"
			return "E  Tread on the %s one" % CAP_NAMES[what.to_int()] if _at >= 0 and _play < 0.0 else "A very large mushroom. It seems to be waiting"
		"desert":
			return "E  Turn the mirror"
		"marsh":
			return "E  Ring the %s bell" % CAP_NAMES[what.to_int()] if _hide <= 0.0 else "They've gone under. Wait"
	return ""


func use(key: String) -> void:
	var id := key.get_slice(":", 0)
	var what := key.get_slice(":", 1)
	if what == "egg":
		if Secrets.solved.has(id):
			page.emit(Secrets.take(id))
		return
	if Secrets.solved.has(id):
		return
	match id:
		"grove":
			if what == "stump":
				_sing()
			else:
				_tread(what.to_int())
		"desert":
			var i := what.to_int()
			_turns[i] = posmod(_turns[i] + 1, 8)
		"marsh":
			_ring(what.to_int())


# ---- Moonlight Grove: listen, then tread it back, three rounds, each a note longer ----

func _make_grove(root: Node3D, c: Vector2) -> void:
	_touch(_thing("listening_stump", root, _ground(c)), "grove:stump", Vector3(1.4, 1.2, 1.4), Vector3(0, 0.6, 0))
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var foot := _thing("big_mushroom", root, _ground(c + Vector2.from_angle(a) * 4.6), -a)
		var cap := Node3D.new()
		cap.position.y = 0.52
		foot.add_child(cap)
		cap.set_meta("paint", _tint(_thing("big_cap", cap), CAPS[i]))
		_caps.append(cap)
		_touch(foot, "grove:%d" % i, Vector3(1.9, 1.1, 1.9), Vector3(0, 0.55, 0))
	_egg("grove", root, _ground(c + Vector2(0.4, -7.4)), 0.0)


func _sing() -> void:
	if _play >= 0.0:
		return
	if _at < 0:
		_tune = []
		for i in 3 + _round:
			var next := randi() % 5
			while not _tune.is_empty() and next == _tune[-1]:
				next = randi() % 5
			_tune.append(next)
	_at = 0
	_play = 0.0
	_sulk = 0.0
	said.emit("They hum it to you, one at a time")


func _tread(i: int) -> void:
	if _at < 0 or _play >= 0.0 or _sulk > 0.0:
		return
	_glow[i] = 1.0
	if i != _tune[_at]:
		_sulk = 2.2
		_at = -1
		said.emit("That wasn't it. They're sulking. Listen again")
		return
	_at += 1
	if _at == _tune.size():
		_at = -1
		_round += 1
		if _round == 3:
			_done("grove")
		else:
			said.emit(["Yes! They've got a longer one", "Yes! One more, longer still"][_round - 1])


func _run_grove(delta: float, _far: float) -> void:
	_sulk = maxf(_sulk - delta, 0.0)
	if _play >= 0.0:
		var before := int(_play / 0.7)
		_play += delta
		var now := int(_play / 0.7)
		if now != before or _play == delta:
			if now >= 1 and now <= _tune.size():
				_glow[_tune[now - 1]] = 1.0
			elif now > _tune.size():
				_play = -1.0
	for i in 5:
		_glow[i] = maxf(_glow[i] - delta * 1.7, 0.0)
		var g: float = 1.0 if Secrets.solved.has("grove") else _glow[i]
		var paint: StandardMaterial3D = _caps[i].get_meta("paint")
		paint.emission_energy_multiplier = 0.08 + g * 1.5
		var droop := 0.35 if _sulk > 0.0 else 0.0
		var hop := sin(g * PI) * 0.22 if not Secrets.solved.has("grove") else 0.05 * sin(_t * 1.5 + i)
		_caps[i].scale = _caps[i].scale.lerp(Vector3(1.0 + hop * 0.5 + droop * 0.4, 1.0 - droop + hop, 1.0 + hop * 0.5 + droop * 0.4), 1.0 - exp(-12.0 * delta))


# ---- the desert: three mirrors, one light, one dial ----

func _make_desert(root: Node3D, c: Vector2) -> void:
	_thing("sundial", root, _ground(c))
	_thing("sun_tower", root, _ground(c + Vector2(-9.0, 6.5)))
	for i in 3:
		var at := _ground(c + _mirror_spot(i))
		_thing("mirror_foot", root, at)
		var m := _thing("mirror", root, at + Vector3(0, 0.80, 0))
		_mirrors.append(m)
		_touch(root, "desert:%d" % i, Vector3(1.3, 2.0, 1.3), at + Vector3(0, 1.0, 0))
	for i in 4:
		var beam := Palette.cyl(0.055, 0.055, 1.0, BEAM, Vector3.ZERO, true)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(BEAM * 1.3, 0.8)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam.material_override = paint
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(beam)
		_beams.append(beam)
	_egg("desert", root, _ground(c + Vector2(1.5, -8.6)), 0.0)


func _mirror_spot(i: int) -> Vector2:
	return [Vector2(-8.0, -5.5), Vector2(7.5, -4.0), Vector2(8.0, 7.0)][i]


## The light's way: from the tower to the first mirror and on from each to the next while each is
## turned right, then off into the sand.
func _run_desert(delta: float, _far: float) -> void:
	var c: Vector2 = Secrets.ALL.desert.at
	var stops: Array[Vector2] = [c + Vector2(-9.0, 6.5), c + _mirror_spot(0), c + _mirror_spot(1), c + _mirror_spot(2), c]
	var solved: bool = Secrets.solved.has("desert")
	var lit := true
	for i in 3:
		var into := (stops[i + 1] - stops[i]).normalized()
		var on := (stops[i + 2] - stops[i + 1]).normalized()
		var right := (on - into).normalized()          # the way its glass must face
		var turn: int = 0 if solved else _turns[i]
		var facing := right.rotated(turn * TAU / 8.0)
		var yaw := atan2(facing.x, facing.y)
		_mirrors[i].rotation.y = lerp_angle(_mirrors[i].rotation.y, yaw, 1.0 - exp(-7.0 * delta))
	for i in 4:
		_beams[i].visible = lit
		if not lit:
			continue
		var from := stops[i]
		var to := stops[i + 1]
		if i > 0 and not solved and _turns[i - 1] != 0:
			var into := (stops[i] - stops[i - 1]).normalized()
			var glass := (((stops[i + 1] - stops[i]).normalized() - into).normalized()).rotated(_turns[i - 1] * TAU / 8.0)
			lit = false
			if into.dot(glass) >= -0.05:   # it only strikes the back of the glass
				_beams[i].visible = false
				continue
			to = from + into.bounce(glass) * 16.0
		var a := _ground(from) + Vector3(0, 1.55 if i == 0 else 1.42, 0)
		var b := _ground(to) + Vector3(0, 1.42 if i < 3 or not lit else 0.9, 0)
		_beams[i].position = (a + b) / 2.0
		_beams[i].quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		_beams[i].scale = Vector3(1.0 + 0.2 * sin(_t * 5.0 + i), a.distance_to(b), 1.0 + 0.2 * sin(_t * 5.0 + i))
	if lit and not solved:
		_dial += delta
		if _dial > 0.7:
			_done("desert")
	else:
		_dial = 0.0


# ---- the lake: a stone comes up for whoever stands still on the last ----

func _make_lake(root: Node3D, c: Vector2) -> void:
	var isle := Vector3(c.x, Island.SEA_LEVEL, c.y)
	_thing("islet", root, isle + Vector3(0, 0.1, 0))
	var land := StaticBody3D.new()
	land.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 3.7
	shape.shape.height = 6.0
	shape.position = isle + Vector3(0, -2.38, 0)
	land.add_child(shape)
	root.add_child(land)
	# from the nearest dry shore
	var best := Vector2.RIGHT
	var near := 999.0
	for i in 72:
		var way := Vector2.from_angle(TAU * i / 72.0)
		for d in range(8, 90):
			var h := Island.height(c.x + way.x * d, c.y + way.y * d)
			if h > Island.SEA_LEVEL + 0.25:
				if d < near:
					near = d
					best = way
				break
	var n := int(ceilf((near - 4.4) / 2.25))
	for i in n:
		var p := c + best * (near - 0.6 - (near - 5.0) * i / float(n - 1)) + best.orthogonal() * sin(i * 1.4) * 0.8
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.set_meta("piece_key", "town")
		body.position = Vector3(p.x, Island.SEA_LEVEL - 1.6, p.y)
		var top := CollisionShape3D.new()
		top.shape = CylinderShape3D.new()
		top.shape.radius = 0.78
		top.shape.height = 1.6
		top.position.y = -0.74
		body.add_child(top)
		root.add_child(body)
		_thing("step_stone", body)
		_stones.append({"body": body, "at": p})
	_up = _stones.size() if Secrets.solved.has("lake") else 1
	_egg("lake", root, isle + Vector3(0, 0.55, 0) - Vector3(best.x, 0, best.y) * 1.6, atan2(best.x, best.y))


func _run_lake(delta: float, far: float) -> void:
	var on := -1
	var here := Vector2(player.global_position.x, player.global_position.z)
	for i in _stones.size():
		var up := i < _up
		var want := Island.SEA_LEVEL + (0.28 if up else -1.6) + (0.03 * sin(_t * 1.3 + i) if up else 0.0)
		var body: AnimatableBody3D = _stones[i].body
		body.position.y = move_toward(body.position.y, want, delta * (1.9 if up else 1.1))
		if up and here.distance_to(_stones[i].at) < 0.95 and absf(player.global_position.y - body.position.y) < 0.6:
			on = i
	if Secrets.solved.has("lake"):
		return
	if on >= 0:
		_away = 0.0
		if on == _up - 1:
			_stood = _stood + delta if _pace < STILL else 0.0
			if _stood > WAIT:
				_stood = 0.0
				if _up < _stones.size():
					_up += 1
				else:
					_done("lake")
	elif far > 4.6:
		_stood = 0.0
		_away += delta
		if _up > 1 and _away > 3.5:
			_away = 2.6
			_up -= 1
			if _up == 1:
				said.emit("The stones have gone back down. They'll come for somebody who stands still")


# ---- the fields: sit down, and it opens ----

func _make_fields(root: Node3D, c: Vector2) -> void:
	_thing("quiet_stone", root, _ground(c))
	for i in 9:
		var a := TAU * i / 9.0
		var foot := _thing("bud_foot", root, _ground(c + Vector2.from_angle(a) * 5.4), -a)
		for k in 6:
			var arm := Node3D.new()
			arm.position.y = 0.50
			arm.rotation.y = TAU * k / 6.0
			foot.add_child(arm)
			var hinge := Node3D.new()
			hinge.position.z = 0.10
			arm.add_child(hinge)
			var tone: Color = [Color("ffb8d2"), Color("fff0f6"), Color("ffd9a8")][i % 3]
			_tint(_thing("bud_petal", hinge), tone.darkened(0.06 * (k % 2)), 0.12)
			_petals.append([hinge, i / 9.0])
	for i in 14:
		var fly := Node3D.new()
		for s: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.set_meta("side", s)
			fly.add_child(wing)
			_tint(_thing("butterfly_wing", wing, Vector3.ZERO, 0.0, false), [Color("ffd98a"), Color("ff9fc4"), Color("8fc4ff")][i % 3], 0.05)
			wing.get_child(0).scale.x = s
		root.add_child(fly)
		_flies.append(fly)
	_egg("fields", root, _ground(c + Vector2(0, -7.6)), 0.0)


func _run_fields(delta: float, far: float) -> void:
	if not Secrets.solved.has("fields"):
		var before := _open
		if far < 4.6 and _pace < STILL and not player.flying:
			_open = minf(_open + delta / HUSH, 1.0)
		elif far < 20.0 and _pace > 1.2:
			_open = maxf(_open - delta / 1.3, 0.0)
			if before > 0.25 and _open <= 0.25:
				said.emit("They close as you move. Perhaps if you were quiet")
		if _open >= 1.0:
			_done("fields")
	for p: Array in _petals:
		var o := clampf(_open * 1.9 - p[1] * 0.9, 0.0, 1.0)   # one flower after another, round the ring
		p[0].rotation.x = lerpf(-0.11, 1.12, smoothstep(0.0, 1.0, o)) + 0.03 * sin(_t * 1.1 + p[1] * 9.0)
	var c := _ground(Secrets.ALL.fields.at)
	for i in _flies.size():
		_flies[i].visible = _open * _flies.size() > i
		if not _flies[i].visible:
			continue
		var a := _t * (0.5 + 0.06 * (i % 5)) + i * 2.4
		var r := 1.6 + 1.1 * (i % 4)
		_flies[i].position = c + Vector3(cos(a) * r, 1.1 + 0.45 * sin(_t * 1.3 + i) + 0.2 * (i % 3), sin(a) * r)
		_flies[i].rotation.y = -a
		for wing: Node3D in _flies[i].get_children():
			wing.rotation.z = wing.get_meta("side") * (0.35 + 0.75 * absf(sin(_t * 11.0 + i)))


# ---- the marsh: five frogs, five bells ----

func _make_marsh(root: Node3D, c: Vector2) -> void:
	var y := _ground(c).y
	for k in 20:
		y = minf(y, _ground(c + Vector2.from_angle(k * 0.314) * 3.0).y)
	var pool := Palette.cyl(4.1, 4.1, 0.10, Color("6fb0a8"), Vector3(c.x, y + 0.30, c.y), false, 40)
	root.add_child(pool)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/world/water.gdshader")
	water.set_shader_parameter("shallow", Color("6f9f86"))
	water.set_shader_parameter("deep", Color("2f5f5c"))
	water.set_shader_parameter("foam", 0.1)
	pool.material_override = water
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_thing("pond_bank", root, Vector3(c.x, y, c.y))
	for i in 5:
		var a := deg_to_rad(-150.0 + i * 30.0)
		var p := c + Vector2.from_angle(a) * (2.7 if i % 2 == 0 else 1.5)
		var pad := _thing("lilypad", root, Vector3(p.x, y + 0.36, p.y), i * 1.1)
		pad.scale = Vector3.ONE * (0.8 + 0.12 * _frog_size(i))
		var frog := _thing("frog", root, Vector3(p.x, y + 0.40, p.y), atan2(-(p.x - c.x), 6.0))
		_tint(frog, CAPS[i].lerp(Color("7fae5a"), 0.15))
		frog.scale = Vector3.ONE * _frog_size(i)
		_frogs.append(frog)
		var note := Palette.cyl(0.1, 0.1, 0.1, CAPS[i], Vector3.ZERO, true)
		note.mesh = SphereMesh.new()
		note.mesh.radius = 0.14
		note.mesh.height = 0.28
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = CAPS[i].lightened(0.25)
		note.material_override = paint
		note.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		note.visible = false
		root.add_child(note)
		_notes.append(note)
		var q := c + Vector2(-3.4 + i * 1.7, 5.7 + 0.5 * absf(i - 2.0) * -1.0)
		var bell := _thing("reed_bell", root, _ground(q), 0.0)
		_tint(bell, Color.WHITE)
		var drop := Node3D.new()      # the coloured part, so that it can swing
		drop.position = Vector3(0.46, 1.60, 0)
		bell.add_child(drop)
		var gem := Palette.cyl(0.07, 0.235, 0.36, CAPS[i], Vector3(0, -0.34, 0), true)
		drop.add_child(gem)
		_bells.append(drop)
		_touch(bell, "marsh:%d" % i, Vector3(1.1, 1.9, 0.8), Vector3(0.25, 0.95, 0))
	_egg("marsh", root, _ground(c + Vector2(6.6, 1.0)), -0.7)


func _frog_size(i: int) -> float:
	return [1.0, 1.35, 1.75, 0.8, 1.2][i]


func _ring(i: int) -> void:
	if _hide > 0.0:
		return
	_bells[i].set_meta("rung", 1.0)
	if i != SONG[_rung]:
		_rung = 0
		_hide = 3.0
		said.emit("Plop. Plop, plop. That wasn't how it goes")
		return
	_rung += 1
	if _rung == SONG.size():
		_done("marsh")
	else:
		said.emit("♪".repeat(_rung))


func _run_marsh(delta: float, _far: float) -> void:
	_hide = maxf(_hide - delta, 0.0)
	var beat := fposmod(_t, 7.2) / 0.85          # they sing it, then leave a gap
	for i in 5:
		var turn := SONG.find(i)
		var on := clampf(1.0 - absf(beat - turn - 0.5) * 2.0, 0.0, 1.0) if _hide <= 0.0 else 0.0
		if Secrets.solved.has("marsh"):
			on = 0.5 + 0.5 * sin(_t * 5.0 + i)
		var size := _frog_size(i)
		var under := 0.0 if _hide <= 0.0 else 0.75 * size
		var home := _frogs[i].position
		_frogs[i].scale = Vector3(size * (1.0 + on * 0.16), size * (1.0 + on * 0.22), size * (1.0 + on * 0.16))
		if not _frogs[i].has_meta("y"):
			_frogs[i].set_meta("y", home.y)
		_frogs[i].position.y = lerpf(home.y, _frogs[i].get_meta("y") - under, 1.0 - exp(-7.0 * delta))
		_notes[i].visible = on > 0.02 and not Secrets.solved.has("marsh")
		_notes[i].position = Vector3(home.x, _frogs[i].get_meta("y") + size * 0.75 + (beat - turn) * 0.55, home.z)
		_notes[i].scale = Vector3.ONE * (0.5 + on) * (0.7 + size * 0.3)
		var rung: float = maxf(_bells[i].get_meta("rung", 0.0) - delta * 0.7, 0.0)
		_bells[i].set_meta("rung", rung)
		_bells[i].rotation.z = sin(_t * 13.0) * 0.55 * rung
