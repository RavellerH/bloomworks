class_name GloomlingView
extends Node3D
## The Gloomlings themselves: how each kind looks, moves and minds what the witch does. Who they are and
## who is a friend is Gloomlings'. Models from tools/blender/make_sites.py; forward is +Z.

signal said(text: String)
signal settled       # the Old Hush has gone to sleep

const MODELS := "res://assets/sites/%s.glb"
const SEEN := 95.0
const HAND := 3.2            # how near she must be to touch one
const PATIENCE := 4.5        # seconds of standing still before a hushcap makes up its mind
const BREATH := 4.4          # seconds to a breath of the Old Hush
const WIDE := 0.14           # how near its widest the ring must be, as part of a breath
const COMPANY := 3.6         # how near an umbrel she must keep, how fast is hurrying, and for how long
const HURRY := 4.8
const DRIFT := 7.0
const CAP := 0.385           # how high a hushcap wears its cap, and how far back
const TILT := -0.3
const BY_LAMP := Vector3(1.05, 0, 0.35)   # where a wick keeps to beside its lantern
const SKIN := """shader_type spatial;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float gloom = 0.0;
instance uniform float glow = 0.0;
vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
varying vec3 at;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	at = VERTEX;
}
void fragment() {
	vec3 c = linear(COLOR.rgb);
	float near = smoothstep(26.0, 8.0, -VERTEX.z);
	float mottle = noise(at * 9.0) * 0.55 + noise(at * 31.0) * 0.3 + noise(at * 120.0) * 0.15 * near;   // skin, not paint
	float white = step(0.93, min(COLOR.r, min(COLOR.g, COLOR.b)));   // what is pure white takes the colour of whoever it is
	c = mix(c, c * tint.rgb, white);
	vec3 cold = vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.42, 0.46, 0.72);
	ALBEDO = mix(c, cold, gloom) * mix(0.74, 1.14, mottle);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
	float det = dot(dx, r1), bump = mottle * 0.012 * near;
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2));
	EMISSION = mix(c * (0.10 + glow), cold * 0.05, gloom);
	ROUGHNESS = mix(0.72, 0.5, mottle);
	SPECULAR = 0.35;
}"""
const COAT := """instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float gloom = 0.0;
instance uniform float glow = 0.0;
vec3 colour(vec3 k) {
	vec3 c = mix(k / 12.92, pow((k + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), k));
	return mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.42, 0.46, 0.72), gloom);
}
vec3 shine(vec3 k) { return colour(k) * mix(0.10 + glow, 0.05, gloom); }"""

static var _skin: ShaderMaterial
static var _perches: Dictionary = {}

var player: CharacterBody3D
var build: Node
var _all: Dictionary = {}        # id -> its state (see _make)
var _lamps: Dictionary = {}      # wick -> [its lantern, the light in it]
var _ring: MeshInstance3D
var _breaths := -1               # -1 while the Old Hush isn't being breathed with
var _breath := 0.0
var _told := false
var _t := 0.0


func _ready() -> void:
	for id in Gloomlings.everyone():
		if id != Gloomlings.TIDE:
			_make(id)
	Gloomlings.changed.connect(_sort_out)
	build.cast.connect(_on_cast)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 64
	torus.ring_segments = 5
	_ring.mesh = torus
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = Color("ffe9a8")
	_ring.material_override = light
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_sort_out()


# ---- How they look ----

static func _piece(name: String) -> Node3D:
	if _skin == null:
		_skin = ShaderMaterial.new()
		_skin.shader = Shade.of(SKIN)
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(), 1, true)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			mi.material_override = _skin
	if name == "wick_body":
		Fur.grow(node, 0.035, 170.0, 12.0, COAT, "|| min(k.r, min(k.g, k.b)) > 0.93")
	elif name == "old_hush_body":
		Fur.grow(node, 0.30, 15.0, 45.0, COAT, "|| k.g > k.r + 0.02")
	return node


## One of them put together: {"root", "body", "cap" or "wings", "open" and "shut" eyes}.
static func figure(id: String) -> Dictionary:
	var kind: String = Gloomlings.kind_of(id)
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var out := {"root": root, "body": body}
	match kind:
		"hushcap", "old_hush":
			out.trunk = _piece(kind + "_body")
			body.add_child(out.trunk)
			var cap := _piece(kind + "_cap")
			cap.position.y = CAP if kind == "hushcap" else 1.9
			if kind == "hushcap":
				cap.rotation.x = TILT
			body.add_child(cap)
			out.cap = cap
		"wick":
			body.add_child(_piece("wick_body"))
			out.wings = []
			for s: float in [-1.0, 1.0]:
				var wing := _piece("wick_wing")
				wing.scale.x = s
				wing.position = Vector3(s * 0.05, 0.10, -0.03)
				body.add_child(wing)
				out.wings.append(wing)
		"umbrel":
			body.add_child(_piece("umbrel_body"))
			out.bell = _piece("umbrel_bell")
			out.bell.position.y = 0.09
			body.add_child(out.bell)
		"long_tide":
			body.add_child(_piece("long_tide_body"))
			out.tail = _piece("long_tide_tail")
			out.tail.position = Vector3(0, 1.75, -6.2)
			body.add_child(out.tail)
			out.fins = []
			for s: float in [1.0, -1.0]:
				var fin := _piece("long_tide_fin")
				fin.scale.x = s
				fin.position = Vector3(s * 1.75, 1.1, 2.7)
				body.add_child(fin)
				out.fins.append(fin)
	for eyes: String in ["open", "shut"]:
		var pair := _piece("%s_eyes_%s" % [kind, eyes])
		body.add_child(pair)
		out[eyes] = pair
	out.shut.visible = false
	dress(root, Gloomlings.colour_of(id), 0.0)
	return out


## Those that hang in the air rather than hop.
static func floats(g: Dictionary) -> bool:
	return g.kind in ["wick", "umbrel"]


static func dress(root: Node3D, colour: Color, gloom: float, glow := 0.0) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			mi.set_instance_shader_parameter("tint", colour)
			mi.set_instance_shader_parameter("gloom", gloom)
			mi.set_instance_shader_parameter("glow", glow)
	for coat: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		coat.set_instance_shader_parameter("tint", colour)
		coat.set_instance_shader_parameter("gloom", gloom)
		coat.set_instance_shader_parameter("glow", glow)


func _make(id: String) -> void:
	var kind: String = Gloomlings.kind_of(id)
	var g := figure(id)
	var spot: Array = Gloomlings.spots()[id]
	g.merge({"id": id, "kind": kind, "home": spot[0], "at": spot[0], "yaw": randf() * TAU, "hide": 0.0, "trust": 0.0, "hop": 1.0, "from": spot[0], "to": spot[0], "rest": randf() * 3.0,
		"gloom": 1.0, "joy": 0.0, "chase": Vector3.INF, "keen": 0.0, "blink": randf_range(1.0, 5.0), "seat": Vector3.INF})
	add_child(g.root)
	g.root.global_position = spot[0]
	var body := StaticBody3D.new()
	body.collision_layer = 2 if id != Gloomlings.BIG else 3
	body.collision_mask = 0
	body.set_meta("gloomling", id)
	var shape := CollisionShape3D.new()
	if id == Gloomlings.BIG:
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = 2.1
		shape.shape.height = 3.4
		shape.position.y = 1.7
	else:
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.55
		shape.position.y = 0.36 if kind == "hushcap" else 0.1
	body.add_child(shape)
	g.root.add_child(body)
	g.touch = body
	_all[id] = g
	if kind == "wick":
		var lamp := _piece("wick_lamp")
		add_child(lamp)
		lamp.global_position = spot[1]
		var light := OmniLight3D.new()
		light.position = Vector3(0.42, 1.62, 0)
		light.light_color = Gloomlings.colour_of(id)
		light.omni_range = 7.0
		light.light_energy = 0.0
		lamp.add_child(light)
		var post := StaticBody3D.new()
		post.collision_layer = 3
		post.set_meta("gloomling", "lamp:" + id)
		var col := CollisionShape3D.new()
		col.shape = BoxShape3D.new()
		col.shape.size = Vector3(0.9, 2.2, 0.5)
		col.position = Vector3(0.2, 1.1, 0)
		post.add_child(col)
		lamp.add_child(post)
		_lamps[id] = [lamp, light]


## Shows who is about, and puts friends where they have been sent.
func _sort_out() -> void:
	for id: String in _all:
		var g: Dictionary = _all[id]
		var friend: bool = Gloomlings.is_friend(id)
		var place: String = Gloomlings.friends.get(id, "")
		if place != g.get("place", ""):
			g.place = place
			g.hop = 1.0
			if place == "home":
				g.at = _home_spot(id)
			elif place == "wild":
				g.at = g.home if g.kind != "wick" else Gloomlings.spots()[id][1] + BY_LAMP
			elif place.begins_with("at:"):
				g.at = Factory.cell_to_world(Gloomlings.cell_of(place))
			if place == "home" or place.begins_with("at:"):
				g.root.global_position = g.at
		g.root.visible = friend or Gloomlings.awake()
		g.touch.process_mode = Node.PROCESS_MODE_INHERIT if g.root.visible else Node.PROCESS_MODE_DISABLED
	for id: String in _lamps:
		_lamps[id][0].visible = Gloomlings.awake() or Gloomlings.is_friend(id)


## A place of its own round the witch's bed, or by the workshop while she has none.
func _home_spot(id: String) -> Vector3:
	var middle := Vector3(3.0, 0, 9.0)
	for item: Dictionary in Decor.items.values():
		if item.type == "bed":
			middle = item.pos
			break
	var a := absi(hash(id)) % 628 / 100.0
	return _ground(middle + Vector3(cos(a), 0, sin(a)) * (4.5 + absi(hash(id)) % 20 / 10.0))


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(maxf(Island.height(p.x, p.z), Island.SEA_LEVEL - 0.16), SkyIslands.ground(p.x, p.z) if p.y > 40.0 else -INF), p.z)


# ---- What she can do ----

func hint(what: String) -> String:
	if what.begins_with("lamp:"):
		var whose := what.trim_prefix("lamp:")
		return "%s's lantern, lit again" % Gloomlings.name_of(whose) if Gloomlings.is_friend(whose) else "A lantern gone cold. Something used to live in it"
	var g: Dictionary = _all[what]
	var name: String = Gloomlings.name_of(what)
	if what == Gloomlings.BIG:
		if Gloomlings.is_friend(what):
			return "The Old Hush is asleep. Shh"
		if _breaths >= 0:
			return "E  Breathe, when the ring is at its widest   ·   %d of %d" % [_breaths, Gloomlings.BREATHS]
		var n: int = Gloomlings.small_friends().size()
		return "E  Call your friends to lie against it" if n >= Gloomlings.FRIENDS_FOR_BIG else "It's shivering, and much too big for one witch to warm. Bring friends (%d of %d)" % [n, Gloomlings.FRIENDS_FOR_BIG]
	if Gloomlings.is_friend(what):
		match String(Gloomlings.friends[what]):
			"with":
				return "E  Pet %s   ·   Shift+E  Send it home" % name
			"wild":
				return "E  Ask %s home with you   ·   Shift+E  Ask it along" % name
			"home":
				return "E  Pet %s   ·   Shift+E  Ask it along" % name
		return "%s is helping" % name
	if g.kind == "umbrel":
		return "It's out for a drift. Keep it company, and don't hurry"
	if g.kind == "wick":
		return "It goes after light. Throw a spark ahead of it (LMB)"
	if g.hide > 0.0:
		return "Just a mushroom. Nothing to see here"
	var treat: String = Gloomlings.treat_for(what)
	if treat != "":
		return "E  Hold out a %s" % Factory.ITEMS[treat].name
	return "Stand still. It's making up its mind"


func use(what: String) -> void:
	if what.begins_with("lamp:"):
		return
	var g: Dictionary = _all[what]
	if what == Gloomlings.BIG:
		_use_big()
		return
	if Gloomlings.is_friend(what):
		var along := Input.is_key_pressed(KEY_SHIFT)
		var place: String = Gloomlings.friends[what]
		if place.begins_with("at:"):
			return
		if along:
			Gloomlings.send(what, "home" if place == "with" else "with")
			said.emit("%s goes home" % Gloomlings.name_of(what) if place == "with" else "%s comes along" % Gloomlings.name_of(what))
		elif place == "wild":
			Gloomlings.send(what, "home")
			said.emit("%s will be waiting by your bed" % Gloomlings.name_of(what))
		_delight(g)
		return
	if g.kind == "hushcap" and g.hide <= 0.0:
		var treat: String = Gloomlings.treat_for(what)
		if treat != "":
			Factory.spend({treat: 1})
			player.cast(g.root.global_position + Vector3(0, 0.4, 0), "offer")
			_soothe(g)


func _soothe(g: Dictionary) -> void:
	Gloomlings.soothe(g.id)
	_delight(g)
	Sound.play("found", -11.0)
	said.emit("%s, %s %s. You have a friend" % [Gloomlings.name_of(g.id), "an" if g.kind == "umbrel" else "a", Gloomlings.KINDS[g.kind].name] if g.id != Gloomlings.BIG else "The Old Hush is asleep")


func _delight(g: Dictionary) -> void:
	g.joy = 1.4
	Sound.at("squeak", g.root.global_position, -4.0, 0.16)
	player._light._burst(g.root.global_position + Vector3(0, 0.7, 0), Gloomlings.colour_of(g.id), 14, 0.4, 1.2, Vector3(0, 0.8, 0), 0.09)


## A spark thrown with empty hands draws every wick that can see it.
func _on_cast(point: Vector3, how: String, _glow: Color) -> void:
	if how != "attack" or not Gloomlings.awake():
		return
	for id: String in _lamps:
		var g: Dictionary = _all[id]
		if not Gloomlings.is_friend(id) and g.root.global_position.distance_to(point) < 20.0 and player.global_position.distance_to(g.root.global_position) < 40.0:
			g.chase = point
			g.keen = 5.0
			Sound.at("squeak", g.root.global_position, -8.0, 0.2)


# ---- The Old Hush ----

func _use_big() -> void:
	if Gloomlings.is_friend(Gloomlings.BIG):
		return
	var g: Dictionary = _all[Gloomlings.BIG]
	if _breaths < 0:
		if Gloomlings.small_friends().size() < Gloomlings.FRIENDS_FOR_BIG:
			said.emit("You put your hand on its side. It's like touching the inside of a well")
			return
		_breaths = 0
		_breath = 0.0
		var k := 0
		var all: Array[String] = Gloomlings.small_friends()
		for id in all:
			var a := TAU * k / all.size() + 0.4
			_all[id].seat = _ground(g.home + Vector3(cos(a), 0, sin(a)) * 2.75)
			_all[id].at = _ground(g.home + Vector3(cos(a), 0, sin(a)) * 8.0)
			_all[id].root.global_position = _all[id].at
			_all[id].hop = 1.0
			k += 1
		said.emit("They come from all over the grove. Now breathe with it")
		return
	var phase := fposmod(_breath / BREATH, 1.0)
	if absf(phase - 0.5) <= WIDE:
		_breaths += 1
		_breath = BREATH * 0.5
		player.cast(g.home + Vector3(0, 1.4, 0), "offer")
		Sound.at("groan", g.home + Vector3(0, 1.5, 0), 0.0, 0.02)
		g.joy = 0.8
		if _breaths == Gloomlings.BREATHS:
			_breaths = -1
			_soothe(g)
			settled.emit()
			for id: String in _all:
				_all[id].seat = Vector3.INF if id == Gloomlings.BIG else _all[id].seat
			get_tree().create_timer(16.0).timeout.connect(func(): for id: String in _all: _all[id].seat = Vector3.INF)
	else:
		said.emit("Not yet. Wait for it to fill" if phase < 0.5 else "A little late. The next one")


func _run_big(g: Dictionary, delta: float, far: float) -> void:
	var asleep: bool = Gloomlings.is_friend(g.id)
	_breath += delta
	var phase := fposmod(_breath / BREATH, 1.0)
	var full := 0.5 - 0.5 * cos(phase * TAU)
	if asleep:
		full = 0.5 + 0.5 * sin(_t * 0.7)
	var shiver := 0.0 if asleep else (0.012 if _breaths < 0 else 0.004)
	g.body.position = Vector3(sin(_t * 41.0) * shiver, 0, cos(_t * 37.0) * shiver)
	g.body.scale = Vector3(1.0 + full * 0.045, 1.0 + full * 0.03, 1.0 + full * 0.045)
	g.cap.rotation.z = sin(_t * 0.8) * 0.02
	g.root.global_position = g.home
	g.root.rotation.y = 0.6
	_ring.visible = _breaths >= 0 and far < 40.0
	if _ring.visible:
		var r := lerpf(2.4, 4.6, full)
		_ring.global_position = g.home + Vector3(0, 0.25, 0)
		_ring.scale = Vector3(r, 0.6, r)
		_ring.material_override.albedo_color = Color("ffe9a8").lerp(Color("fff9e0"), full) if absf(phase - 0.5) > WIDE else Color("8dffb8")
		if far > 16.0:   # she has gone off; it goes back to shivering
			_breaths = -1
			for id: String in _all:
				_all[id].seat = Vector3.INF
	elif not asleep and far < 26.0 and int(_t / 7.0) != int((_t - delta) / 7.0):
		Sound.at("groan", g.home + Vector3(0, 1.5, 0), -5.0, 0.05)


# ---- Everybody else ----

func _process(delta: float) -> void:
	_t += delta
	var here := player.global_position
	var pace := Vector2(player.velocity.x, player.velocity.z).length() if player.resting == "" else 0.0
	for id: String in _all:
		var g: Dictionary = _all[id]
		if not (Gloomlings.is_friend(id) or Gloomlings.awake()):
			continue
		var far: float = here.distance_to(g.root.global_position)
		var place: String = Gloomlings.friends.get(id, "")
		if place != "with" and far > SEEN:
			g.root.visible = false
			continue
		g.root.visible = true
		if far < 14.0:
			if g.kind == "umbrel" and not Gloomlings.met.has(id) and not Gloomlings.KINDS.umbrel.who.keys().any(func(other: String) -> bool: return Gloomlings.met.has(other)):
				said.emit("Something like an umbrella is drifting by under the water. Dive down and keep it company")
			Gloomlings.meet(id)
			if not _told and place == "" and g.kind == "hushcap":
				_told = true
				said.emit("Something small just turned into a mushroom. Go softly (Ctrl)")
		g.gloom = move_toward(g.gloom, 0.0 if place != "" else (1.0 - 0.8 * g.trust / DRIFT if g.kind == "umbrel" else 1.0), delta * 0.7)
		g.joy = maxf(g.joy - delta, 0.0)
		dress(g.root, Gloomlings.colour_of(id), g.gloom, 0.12 + 0.25 * minf(g.joy, 1.0) if place != "" else 0.0)
		_eyes(g, delta)
		if id == Gloomlings.BIG:
			_run_big(g, delta, far)
		elif g.kind == "umbrel" and g.seat != Vector3.INF:
			_glide(g, g.seat + Vector3(0, sin(_t * 1.1 + g.home.x) * 0.2, 0), delta, 1.6)
		elif g.seat != Vector3.INF:
			_go(g, g.seat, delta, 5.0)
			_stand(g, _all[Gloomlings.BIG].home, delta)
		elif place.begins_with("at:"):
			_run_helper(g, Gloomlings.cell_of(place), delta)
		elif g.kind == "umbrel" and place == "with" and player.diving:
			_glide(g, player.global_position + player._model.global_basis * Vector3(0.95, 0, 0.7) + Vector3(0, 1.15 + 0.12 * sin(_t * 1.3), 0), delta, 3.0)
		elif g.kind == "umbrel" and place in ["", "wild"]:
			_run_umbrel(g, delta, far, place == "wild")
		elif place == "with":
			_run_along(g, delta)
		elif floats(g):
			_run_wick(g, delta, place)
		elif place == "":
			_run_shy(g, delta, far, pace)
		else:
			_run_friend(g, delta, far)
	for id: String in _lamps:
		var lit: bool = Gloomlings.is_friend(id)
		_lamps[id][1].light_energy = lerpf(_lamps[id][1].light_energy, (1.5 + 0.15 * sin(_t * 7.0)) if lit else 0.0, 1.0 - exp(-3.0 * delta))
		dress(_lamps[id][0], Gloomlings.colour_of(id), 0.0 if lit else 0.85, 0.9 if lit else 0.0)


func _eyes(g: Dictionary, delta: float) -> void:
	g.blink -= delta
	if g.blink < -0.14:
		g.blink = randf_range(1.8, 5.5)
	var shut: bool = g.blink < 0.0 or g.joy > 0.3 or (g.id == Gloomlings.BIG and Gloomlings.is_friend(g.id)) or (g.kind == "hushcap" and g.hide > 0.0)
	g.open.visible = not shut
	g.shut.visible = shut


## An umbrel lets the lagoon carry it round. Whoever drifts along with it for a while is a friend.
func _run_umbrel(g: Dictionary, delta: float, far: float, friend: bool) -> void:
	var a: float = _t * 0.24 + g.home.x
	var to: Vector3 = g.home + Vector3(cos(a) * 4.2, sin(_t * 0.4) * 0.35, sin(a) * 4.2)
	to.y = clampf(to.y, Island.height(to.x, to.z) + 0.8, Deep.SEA - 0.55)
	if not friend and player.diving and far < COMPANY + 1.2:
		if player.velocity.length() > HURRY:
			if g.trust > 0.4:
				Sound.at("squeak", g.root.global_position, -9.0, 0.2)
				said.emit("It shuts with a snap, and opens again further off. No hurry")
			g.trust = 0.0
			g.hide = 1.2
		elif far < COMPANY:
			g.trust += delta
			if g.trust > DRIFT:
				_soothe(g)
	else:
		g.trust = maxf(g.trust - delta * 0.5, 0.0)
	g.hide = maxf(g.hide - delta, 0.0)
	_glide(g, to, delta, 1.0, player.global_position if far < 6.0 and (friend or g.trust > 1.0) else Vector3.INF)


## Through the water, straight to a place and as high as that is.
func _glide(g: Dictionary, to: Vector3, delta: float, eager: float, look := Vector3.INF) -> void:
	var from: Vector3 = g.root.global_position
	if from.distance_to(to) > 60.0:
		from = to + (from - to).normalized() * 9.0
	var at := from.lerp(to, 1.0 - exp(-eager * delta))
	g.root.global_position = at
	g.at = at
	g.hop = 1.0
	var way := (look if look != Vector3.INF else to) - at
	if Vector2(way.x, way.z).length() > 0.05:
		g.yaw = lerp_angle(g.yaw, atan2(way.x, way.z), 1.0 - exp(-2.0 * delta))
	g.root.rotation.y = g.yaw
	_open_and_shut(g)


func _open_and_shut(g: Dictionary) -> void:
	var beat: float = sin(_t * (5.0 if g.joy > 0.0 else 1.9) + g.home.z)
	var wide := 1.0 + 0.10 * beat
	if g.hide > 0.0:
		wide = 0.45
	g.bell.scale = Vector3(wide, 2.0 - wide, wide)
	g.body.position.y = 0.05 * beat


## Calls the umbrels to three places, or lets them go again ([]).
func gather(places: Array) -> void:
	var k := 0
	for id: String in Gloomlings.KINDS.umbrel.who:
		_all[id].seat = places[k] if k < places.size() else Vector3.INF
		if k < places.size() and _all[id].root.global_position.distance_to(places[k]) > 14.0:
			_all[id].root.global_position = places[k] + Vector3(cos(k * 2.1) * 7.0, 1.0, sin(k * 2.1) * 7.0)
		if places.is_empty() and Gloomlings.friends.get(id, "") != "wild":
			_all[id].at = _home_spot(id)
		k += 1


## Goes toward a place: hops for a hushcap, glides for a wick. True once there.
func _go(g: Dictionary, to: Vector3, delta: float, speed: float) -> bool:
	var way: Vector3 = to - g.at
	way.y = 0.0
	if floats(g):
		if way.length() < 0.25:
			return true
		g.at += way.normalized() * minf(speed * delta, way.length())
		g.yaw = lerp_angle(g.yaw, atan2(way.x, way.z), 1.0 - exp(-5.0 * delta))
		return false
	if g.hop >= 1.0:
		if way.length() < 0.3:
			return true
		g.from = g.at
		g.to = _ground(g.at + way.normalized() * minf(way.length(), clampf(speed * 0.34, 0.45, 2.2)))
		g.hop = 0.0
		g.yaw = atan2(way.x, way.z)
	g.hop = minf(g.hop + delta * 3.0, 1.0)
	g.at = (g.from as Vector3).lerp(g.to, g.hop)
	return false


## Draws it where it has got to, looking at `look` when it isn't on its way.
func _stand(g: Dictionary, look: Vector3, delta: float, sunk := 0.0) -> void:
	var up := sin(g.hop * PI) * 0.42 if g.hop < 1.0 else 0.0
	if look != Vector3.INF and (g.hop >= 1.0 or floats(g)):
		var d: Vector3 = look - g.at
		g.yaw = lerp_angle(g.yaw, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	if g.joy > 0.0 and not floats(g):
		up += absf(sin(_t * 9.0)) * 0.26 * minf(g.joy, 1.0)
	if g.kind == "umbrel":
		up += 1.5 + sin(_t * 1.1 + g.home.x) * 0.14
		_open_and_shut(g)
	if g.kind == "wick":
		up += 1.35 + sin(_t * 2.1 + g.home.x) * 0.16 + absf(sin(_t * 8.0)) * 0.2 * minf(g.joy, 1.0)
		for i in 2:
			g.wings[i].rotation.z = (1.0 if i == 0 else -1.0) * (0.25 + 0.75 * sin(_t * (17.0 if g.keen > 0.0 or g.joy > 0.0 else 11.0)))
	g.root.global_position = _ground(g.at) + Vector3(0, up - sunk * 0.04, 0)
	g.root.rotation.y = g.yaw
	if g.kind == "hushcap":
		var squash := 1.0 - 0.16 * sin(g.hop * PI * 2.0) * (1.0 if g.hop < 1.0 else 0.0) + 0.02 * sin(_t * 2.3 + g.home.z)
		g.body.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
		var quick := 1.0 - exp(-14.0 * delta)
		g.cap.position.y = lerpf(g.cap.position.y, CAP - sunk * 0.15, quick)
		g.cap.rotation.x = lerpf(g.cap.rotation.x, TILT * (1.0 - sunk), quick)
		g.trunk.scale = (g.trunk.scale as Vector3).lerp(Vector3(1.0 - sunk * 0.42, 1.0 - sunk * 0.45, 1.0 - sunk * 0.42), quick)
		g.shut.visible = g.shut.visible and sunk == 0.0


## Not yet a friend: under its cap at the first quick step, and nearer by itself when she keeps still.
func _run_shy(g: Dictionary, delta: float, far: float, pace: float) -> void:
	var fright := 13.0 if pace > 6.5 or player.flying else (6.5 if pace > 2.8 else 0.0)
	if far < fright:
		if g.hide <= 0.0:
			Sound.at("squeak", g.root.global_position, -9.0, 0.2)
		g.hide = 3.4 if pace > 6.5 or player.flying else 2.2
		g.trust = 0.0
	g.hide = maxf(g.hide - delta, 0.0)
	var quiet: bool = pace < 0.4 and not player.flying
	if g.hide <= 0.0 and far < 9.0 and quiet:
		if far > 1.9:
			_go(g, player.global_position, delta, 2.2)
		else:
			g.hop = minf(g.hop + delta * 3.0, 1.0)
		if far < 4.0:
			g.trust += delta
			if g.trust > PATIENCE:
				_soothe(g)
	elif g.hop < 1.0:
		g.hop = minf(g.hop + delta * 3.0, 1.0)
		g.at = (g.from as Vector3).lerp(g.to, g.hop)
	_stand(g, player.global_position if far < 12.0 else Vector3.INF, delta, 1.0 if g.hide > 0.0 else 0.0)


## A friend with time on its hands: potters about its place, and comes to say hello.
func _run_friend(g: Dictionary, delta: float, far: float) -> void:
	var middle: Vector3 = _home_spot(g.id) if g.place == "home" else g.home
	g.rest -= delta
	if far < 6.0 and far > 2.0 and g.joy <= 0.0 and g.at.distance_to(middle) < 9.0:
		_go(g, player.global_position, delta, 3.0)
	elif g.rest <= 0.0 or g.hop < 1.0:
		if g.rest <= 0.0 and g.get("goal", Vector3.INF) == Vector3.INF:
			g.goal = middle + Vector3(randf_range(-2.6, 2.6), 0, randf_range(-2.6, 2.6))
		if g.get("goal", Vector3.INF) == Vector3.INF or _go(g, g.goal, delta, 2.0):
			g.rest = randf_range(2.0, 6.0)
			g.goal = Vector3.INF
			g.hop = 1.0
	_stand(g, player.global_position if far < 6.0 else Vector3.INF, delta)


func _run_wick(g: Dictionary, delta: float, place: String) -> void:
	var lamp: Vector3 = Gloomlings.spots()[g.id][1]
	g.keen = maxf(g.keen - delta, 0.0)
	if place == "" and g.keen > 0.0:
		if _go(g, g.chase, delta, 4.6):
			g.keen = minf(g.keen, 1.2)
		if Vector2(g.at.x - lamp.x, g.at.z - lamp.z).length() < 3.2:
			g.at = lamp + BY_LAMP
			_soothe(g)
	else:   # round and round where it is
		var middle: Vector3 = g.at if place == "" else (lamp + BY_LAMP if place == "wild" else _home_spot(g.id))
		if place == "":
			if g.get("round", Vector3.INF) == Vector3.INF or (g.round as Vector3).distance_to(g.at) > 5.0:
				g.round = g.at
			middle = g.round
		var reach := 1.7 if place != "wild" else 0.45
		_go(g, middle + Vector3(cos(_t * 0.55 + g.home.z), 0, sin(_t * 0.7 + g.home.x)) * reach, delta, 1.6)
	_stand(g, Vector3.INF, delta)


## Along with her: at her heels on foot, and behind her on the broom.
func _run_along(g: Dictionary, delta: float) -> void:
	if player.flying or player.resting != "":
		g.at = player.global_position
		g.hop = 1.0
		g.root.global_position = player._model.to_global(Vector3(0.0, 0.52, 0.72)) if player.flying else player._model.to_global(Vector3(0.75, 0.0, 0.1))
		g.root.rotation.y = player._model.rotation.y + PI
		return
	var back: Vector3 = player.global_position + player._model.global_basis * Vector3(0.9, 0, 1.0)
	if g.at.distance_to(player.global_position) > 22.0:
		g.at = back
		g.hop = 1.0
	if g.at.distance_to(player.global_position) > 2.2 or g.hop < 1.0:
		_go(g, back, delta, clampf(g.at.distance_to(player.global_position) * 2.4, 2.0, 10.0))
	_stand(g, player.global_position, delta)
	var floor_y := player.global_position.y
	if absf(g.root.global_position.y - floor_y) < 6.0 and floor_y > g.root.global_position.y + 0.5:   # up on a deck with her
		g.root.global_position.y += floor_y - _ground(g.at).y


## Up on a machine, keeping time with it.
func _run_helper(g: Dictionary, cell: Vector2i, delta: float) -> void:
	var m: Dictionary = Factory.machines.get(cell, {})
	if m.is_empty():
		return
	var busy: bool = m.recipe != "" or m.timer > 0.0
	var a := _t * 0.8 + cell.x
	var turn := FactoryView.dir_to_yaw(m.dir)
	var seat := Vector3(cos(a) * 1.4, 1.7, sin(a) * 1.4) if floats(g) else _perch(m.type)
	g.at = Factory.cell_to_world(cell) + seat.rotated(Vector3.UP, turn) * Vector3(1, 0, 1)
	g.root.global_position = g.at + Vector3(0, float(m.h) + seat.y + absf(sin(_t * (5.0 if busy else 1.3))) * (0.16 if busy else 0.03), 0)
	g.root.rotation.y = turn + (-a + PI if floats(g) else atan2(seat.x, seat.z) + sin(_t * 0.7) * 0.6)
	if g.kind == "wick":
		for i in 2:
			g.wings[i].rotation.z = (1.0 if i == 0 else -1.0) * (0.25 + 0.75 * sin(_t * 12.0))
	elif g.kind == "umbrel":
		_open_and_shut(g)
	else:
		g.body.scale = Vector3.ONE * 0.8
		g.cap.position.y = CAP
		g.cap.rotation.x = TILT
		g.trunk.scale = Vector3.ONE


## Somewhere to sit on a kind of machine: the highest spot, not out of reach, with something under it.
static func _perch(type: String) -> Vector3:
	if _perches.has(type):
		return _perches[type]
	var shape := FactoryView.build_machine_mesh(type)
	var parts := []
	for mi: MeshInstance3D in shape.find_children("*", "MeshInstance3D", true, false):
		var to := Transform3D()
		var up: Node = mi
		while up != shape:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		if mi.mesh != null:
			parts.append([mi.mesh.generate_triangle_mesh(), to.affine_inverse()])
	var top := func(x: float, z: float) -> float:
		var y := -1.0
		for part: Array in parts:
			var inv: Transform3D = part[1]
			var hit: Dictionary = part[0].intersect_ray(inv * Vector3(x, 5.0, z), (inv.basis * Vector3.DOWN).normalized()) if part[0] != null else {}
			if not hit.is_empty():
				y = maxf(y, (inv.affine_inverse() * (hit.position as Vector3)).y)
		return y
	var best := Vector3(0, 0, 0.8)
	for r: float in [0.45, 0.6, 0.72, 0.84]:
		for k in 16:
			var x := cos(k * TAU / 16.0) * r
			var z := sin(k * TAU / 16.0) * r
			var y: float = top.call(x, z)
			if y <= best.y or y > 2.3:
				continue
			var firm := 0
			for d: Vector2 in [Vector2(0.13, 0), Vector2(-0.13, 0), Vector2(0, 0.13), Vector2(0, -0.13)]:
				if absf(float(top.call(x + d.x, z + d.y)) - y) < 0.13:
					firm += 1
			if firm >= 3:
				best = Vector3(x, y, z)
	shape.free()
	_perches[type] = best
	return best
