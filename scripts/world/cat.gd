class_name WitchCat
extends Node3D
## The cat that takes the witch on. It turns up by the letterbox, makes up its mind, and from then on goes
## where she goes: at her heels, on the front of the broom, asleep by the bed. It notices things that are
## hidden. Models from tools/blender/make_sites.py; forward is +Z.

signal said(text: String)
signal chosen        # it has decided

const MODELS := "res://assets/sites/cat_%s.glb"
const DOORSTEP := Vector3(5.6, 0, 8.6)
const SIZE := 1.18
const KEEN := 38.0           # how far off it notices something hidden
const ASIDE := Vector3(-0.85, 0, 0.75)   # where it walks, from her
const STAND := {"head": Vector3(0, 0.292, 0.196), "tail": Vector3(0, 0.258, -0.170), "lean": 0.0}
const SIT := {"head": Vector3(0, 0.312, 0.070), "tail": Vector3(0, 0.040, -0.120), "lean": 0.0}
const CURL := {"head": Vector3(0.015, 0.060, 0.120), "tail": Vector3.ZERO, "lean": 0.34}
const LEGS := [Vector3(0.040, 0.200, 0.115), Vector3(-0.040, 0.200, 0.115), Vector3(0.042, 0.200, -0.125), Vector3(-0.042, 0.200, -0.125)]
const COATS := ["2b2833", "f4efe6", "8d8aa0", "e39a4e", "c9a27a", "6a4a38", "f0d9b0", "b9b4c9", "4a4f6a", "d9b8c4"]
const PATCHES := ["f7f1e4", "2b2833", "8d8aa0", "e39a4e", "c9a27a", "6a4a38", "f0d9b0"]
const EYES := ["f0c23c", "7fc85a", "5ab4e8", "e08a3c", "b48af0", "f08ab0"]
const WEARS := {"none": "Nothing", "collar": "Collar and bell", "bow": "Ribbon bow", "hat": "A small hat", "both": "Hat and collar"}
const PLAIN := {"coat": "2b2833", "patch": "f7f1e4", "eyes": "f0c23c", "wears": "none", "sash": "9a7fe0"}
const SKIN := """shader_type spatial;
instance uniform vec4 coat : source_color = vec4(1.0);
instance uniform vec4 fur_patch : source_color = vec4(1.0);
instance uniform vec4 iris : source_color = vec4(1.0);
instance uniform vec4 sash : source_color = vec4(1.0);
vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void fragment() {
	vec3 k = COLOR.rgb;
	vec3 c = linear(k);
	float full_r = step(0.97, k.r), full_g = step(0.97, k.g), full_b = step(0.97, k.b);
	float no_r = step(k.r, 0.03), no_g = step(k.g, 0.03), no_b = step(k.b, 0.03);
	c = mix(c, coat.rgb, full_r * full_g * full_b);
	c = mix(c, fur_patch.rgb, full_r * no_g * full_b);
	c = mix(c, iris.rgb, no_r * full_g * full_b);
	c = mix(c, sash.rgb, full_r * no_g * no_b);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = c;
	EMISSION = c * 0.10 + (c + 0.05) * edge * 0.30 + iris.rgb * no_r * full_g * full_b * 0.35;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}"""

const COAT := """instance uniform vec4 coat : source_color = vec4(1.0);
instance uniform vec4 fur_patch : source_color = vec4(1.0);
vec3 colour(vec3 k) { return k.g < 0.03 ? fur_patch.rgb : coat.rgb; }
vec3 shine(vec3 k) { return colour(k) * 0.10; }"""
const CUDDLE := 14.0

static var _skin: ShaderMaterial

var player: CharacterBody3D
var known := false           # whether it is hers
var strokes := 0
var along := true            # at her heels, or at home
var look: Dictionary = PLAIN.duplicate()
var posed := Vector3.INF     # held here to be looked at
var _fig: Dictionary = {}
var _body: StaticBody3D
var _yaw := 0.0
var _phase := 0.0
var _pace := 0.0
var _pose := "sit"
var _change := 1.0           # 0 as it settles into a new pose, 1 once it has
var _still := 0.0
var _stuck := 0.0
var _joy := 0.0
var _held := 0.0             # seconds left in her arms
var _blink := 3.0
var _t := 0.0
var _sniff := 4.0
var _noticed: Dictionary = {}
var _point := Vector3.INF    # what it is looking at
var _keen := 0.0
var _greeted := false


func _ready() -> void:
	_fig = figure()
	add_child(_fig.root)
	_body = StaticBody3D.new()
	_body.collision_mask = 0
	_body.set_meta("cat", true)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.36
	shape.position.y = 0.25
	_body.add_child(shape)
	_fig.root.add_child(_body)
	dress(_fig, look)
	_place(_doorstep())
	_settle("sit")


# ---- How it looks ----

static func _piece(name: String) -> Node3D:
	if _skin == null:
		_skin = ShaderMaterial.new()
		_skin.shader = Shade.of(SKIN)
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(), 1, true)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			mi.material_override = _skin
	if name in ["body", "sit", "curl", "leg", "tail_bit", "tail_tip", "head"]:
		Fur.grow(node, 0.009 if name in ["head", "leg"] else 0.014, 340.0, 9.0, COAT, "|| (k.r < 0.95 && k.r > 0.85 && k.g > 0.85)")
	return node


static func figure() -> Dictionary:
	var out := {"root": Node3D.new(), "body": Node3D.new(), "stand": Node3D.new(), "head": Node3D.new(), "tail": [], "legs": []}
	out.body.scale = Vector3.ONE * SIZE
	out.root.add_child(out.body)
	out.body.add_child(out.stand)
	out.stand.add_child(_piece("body"))
	for at: Vector3 in LEGS:
		var leg := _piece("leg")
		leg.position = at
		out.stand.add_child(leg)
		out.legs.append(leg)
	for pose in ["sit", "curl"]:
		out[pose] = _piece(pose)
		out.body.add_child(out[pose])
	out.body.add_child(out.head)
	for part in ["head", "eyes_open", "eyes_shut", "collar", "bow", "hat"]:
		var piece := _piece(part)
		out.head.add_child(piece)
		out["face" if part == "head" else part] = piece
	var last: Node3D = out.body
	for i in 6:
		var bit := _piece("tail_bit" if i < 5 else "tail_tip")
		bit.position = Vector3(0, 0, -0.054) if i > 0 else Vector3.ZERO
		last.add_child(bit)
		out.tail.append(bit)
		last = bit
	return out


static func dress(fig: Dictionary, look: Dictionary) -> void:
	for mi: MeshInstance3D in fig.root.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			mi.set_instance_shader_parameter("coat", Color(look.coat))
			mi.set_instance_shader_parameter("fur_patch", Color(look.patch))
			mi.set_instance_shader_parameter("iris", Color(look.eyes))
			mi.set_instance_shader_parameter("sash", Color(look.sash))
	for coat: MultiMeshInstance3D in fig.root.find_children("*", "MultiMeshInstance3D", true, false):
		coat.set_instance_shader_parameter("coat", Color(look.coat))
		coat.set_instance_shader_parameter("fur_patch", Color(look.patch))
	fig.collar.visible = look.wears in ["collar", "both"]
	fig.bow.visible = look.wears == "bow"
	fig.hat.visible = look.wears in ["hat", "both"]


func wear(next: Dictionary) -> void:
	for id: String in PLAIN:
		look[id] = str(next.get(id, look[id]))
	if not WEARS.has(look.wears):
		look.wears = "none"
	dress(_fig, look)


# ---- What she can do ----

## Whether there is a cat to be seen at all.
func about() -> bool:
	return known or StoryState.has_flag("first_potion_brewed")


func at() -> Vector3:
	return _fig.root.global_position


func hint() -> String:
	if known and _joy > 0.0 and _held <= 0.0 and _can_be_held():
		return "E  Pick %s up" % StoryState.cat()
	return "E  Hold out your hand" if not known else "E  Stroke %s" % StoryState.cat()


func _can_be_held() -> bool:
	return player.resting == "" and not player.flying and not player.swimming and player.velocity.length() < 0.5


## Up into her arms, until she walks off or it has had enough.
func _pick_up() -> void:
	_held = CUDDLE
	Sound.at("mew", at(), -10.0, 0.1)
	player.strike("grace/cradle")
	player.wardrobe.face.mood = "soft"
	player.wardrobe.face._hold(0.0)
	_hearts()


func _put_down() -> void:
	_held = 0.0
	player.strike("")
	player.wardrobe.face.mood = ""
	player.wardrobe.face._hold(0.0)
	_place(_ground(player._model.to_global(Vector3(0.5, 0, -0.35)), player.global_position.y))


func use() -> void:
	if known and _joy > 0.0 and _held <= 0.0 and _can_be_held():
		_pick_up()
		return
	_joy = 2.4
	_still = 0.0
	_keen = 0.0
	Sound.at("purr", at(), -6.0, 0.04)
	if known:
		_hearts()
		return
	strokes += 1
	if strokes < 3:
		said.emit(["It smells your fingers, one at a time. It's thinking about it", "It pushes its whole head into your hand. Again, please"][strokes - 1])
		return
	known = true
	_hearts()
	Sound.at("mew", at(), -5.0)
	said.emit("It has made up its mind. You belong to a cat now")
	chosen.emit()


func _hearts() -> void:
	hearts(self, at())


static func hearts(on: Node3D, where: Vector3) -> void:
	for i in 3:
		var heart := Label3D.new()
		heart.text = "♥"
		heart.font_size = 56
		heart.pixel_size = 0.0032
		heart.modulate = Color("ff8fb3")
		heart.outline_modulate = Color("fff4f0")
		heart.outline_size = 10
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		on.add_child(heart)
		heart.global_position = where + Vector3(randf_range(-0.18, 0.18), 0.55 + i * 0.05, randf_range(-0.18, 0.18))
		var tw := heart.create_tween().set_parallel()
		tw.tween_property(heart, "position:y", heart.position.y + 0.5, 1.3).set_delay(i * 0.18)
		tw.tween_property(heart, "modulate:a", 0.0, 1.3).set_delay(i * 0.18)
		tw.chain().tween_callback(heart.queue_free)


# ---- What it does ----

func _doorstep() -> Vector3:
	return Vector3(DOORSTEP.x, Island.height(DOORSTEP.x, DOORSTEP.z), DOORSTEP.z)


## Where it stays when it isn't out with her: by the bed, if there is one.
func _home() -> Vector3:
	for item: Dictionary in Decor.items.values():
		if item.type == "bed":
			return item.pos + Basis(Vector3.UP, item.yaw) * Vector3(-0.95, 0, 0.7)
	return _doorstep()


func _place(p: Vector3) -> void:
	_fig.root.global_position = p


func _settle(pose: String) -> void:
	if pose == _pose and _fig.stand.visible == (pose == "stand"):
		return
	_pose = pose
	_change = 0.0
	_fig.stand.visible = pose == "stand"
	_fig.sit.visible = pose == "sit"
	_fig.curl.visible = pose == "curl"
	_fig.tail[0].visible = pose != "curl"


func _process(delta: float) -> void:
	_t += delta
	visible = about()
	_body.collision_layer = 2 if visible and not player.flying else 0
	if not visible:
		return
	_joy = maxf(_joy - delta, 0.0)
	_change = minf(_change + delta * 4.0, 1.0)
	var here: Vector3 = player.global_position
	if _held > 0.0:
		_held -= delta
		_joy = 1.0
		_settle("curl")
		_place(player._model.to_global(Vector3(0.02, 1.02, -0.27)))
		_yaw = player._model.rotation.y + PI * 0.5
		if fmod(_held, 3.0) < delta:
			Sound.at("purr", at(), -7.0, 0.04)
		if _held <= 0.0 or player.velocity.length() > 0.6 or not player.is_on_floor() or player.controls_locked:
			_put_down()
	elif posed != Vector3.INF:
		_place(posed)
		_turn(player.get_viewport().get_camera_3d().global_position, delta * 3.0)
		_settle("sit")
	elif not known:
		if not _greeted and at().distance_to(here) < 16.0:
			_greeted = true
			Sound.at("mew", at(), -8.0)
			said.emit("There's a cat by the letterbox. It's pretending not to look at you")
		_place(_doorstep())
		if at().distance_to(here) < 8.0:
			_turn(here, delta)
		_settle("sit")
	elif not along:
		_place(_home())
		_settle("curl" if at().distance_to(here) > 5.0 and _joy <= 0.0 else "sit")
		if _pose == "sit":
			_turn(here, delta)
	elif player.flying:
		_ride()
	elif player.resting == "sit" and player.held():
		_settle("sit")
		_place(player._model.to_global(Vector3(0.42, 0.44, -0.10)))
		_yaw = player._model.rotation.y + PI
	else:
		_follow(delta)
	_animate(delta)


## On the front of the broom, with its ears in the wind.
func _ride() -> void:
	_settle("sit")
	_place(player._model.to_global(Vector3(-0.05, 0.485, -0.76)))
	_yaw = player._model.rotation.y + PI
	_still = 0.0
	_keen = 0.0


func _follow(delta: float) -> void:
	var here: Vector3 = player.global_position
	var goal: Vector3 = here + player._model.global_basis.orthonormalized() * ASIDE
	var far := Vector2(at().x - here.x, at().z - here.z).length()
	if player.resting == "sleep":
		goal = here + player._model.global_basis.orthonormalized() * Vector3(-1.05, 0, 0)
	if player.swimming or player.diving:   # it doesn't care for that at all, and waits
		_pace = 0.0
		_still += delta
		_settle("sit")
		_turn(here, delta)
		return
	if far > 20.0 or absf(at().y - here.y) > 5.0 or _stuck > 1.6:
		_place(_ground(goal, here.y))
		_stuck = 0.0
	_sniff_about(delta)
	if _keen > 0.0:
		_keen -= delta
		_pace = 0.0
		_settle("sit")
		_turn(_point, delta)
		return
	var way := goal - at()
	way.y = 0.0
	var close := 1.5 if _pace < 0.1 else 0.35
	if far > 2.3 or (way.length() > close and _pace > 0.1):
		_still = 0.0
		_settle("stand")
		var speed := clampf(way.length() * 2.3, 1.1, 11.0)
		_pace = lerpf(_pace, speed, 1.0 - exp(-6.0 * delta))
		var ahead := way.normalized()
		var space := get_world_3d().direct_space_state
		var nose := at() + Vector3(0, 0.32, 0)
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(nose, nose + ahead * 0.45, 1, [player.get_rid()]))
		if not wall.is_empty() and wall.normal.y < 0.6:   # round it, whichever side is nearer to her
			var n: Vector3 = wall.normal
			var side := Vector3(-n.z, 0, n.x).normalized()
			ahead = side if side.dot(ahead) > 0.0 else -side
			_stuck += delta
		else:
			_stuck = maxf(_stuck - delta * 0.5, 0.0)
		_yaw = lerp_angle(_yaw, atan2(ahead.x, ahead.z), 1.0 - exp(-9.0 * delta))
		_place(_ground(at() + ahead * minf(_pace * delta, way.length()), at().y))
	else:
		_pace = 0.0
		_stuck = 0.0
		_still += delta
		_place(_ground(at(), at().y))
		_settle("curl" if (_still > 24.0 or player.resting == "sleep") and _joy <= 0.0 else "sit" if _still > 1.6 else "stand")
		if _pose != "curl" and _still < 14.0:
			_turn(here, delta)


func _turn(to: Vector3, delta: float) -> void:
	var d := to - at()
	if Vector2(d.x, d.z).length() > 0.2:
		_yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-5.0 * delta))


## What is underfoot there: a floor, a deck or the ground.
func _ground(p: Vector3, near: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, near + 0.75, p.z), Vector3(p.x, near - 2.5, p.z), 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var y: float = hit.position.y if not hit.is_empty() else maxf(Island.height(p.x, p.z), SkyIslands.ground(p.x, p.z) if near > 40.0 else -INF)
	return Vector3(p.x, maxf(y, Island.SEA_LEVEL), p.z)


## Now and then it stops, and looks at where something is hidden. Each thing once a day.
func _sniff_about(delta: float) -> void:
	_sniff -= delta
	if _sniff > 0.0 or _keen > 0.0:
		return
	_sniff = 5.0
	var best := KEEN
	var what := ""
	var spots: Dictionary = Finds.spots()
	for id: String in spots:
		if Finds.taken.has(id) or int(_noticed.get(id, 0)) == Town.day() or Finds.item_of(id) in ["moon_pearl", "lost_goods"]:
			continue
		var d: float = at().distance_to(spots[id])
		if d < best and d > 5.0:
			best = d
			what = id
	if what == "":
		return
	_noticed[what] = Town.day()
	_point = spots[what]
	_keen = 6.0
	_sniff = 25.0
	Sound.at("mew", at(), -7.0)
	said.emit(StoryState.address("{Cat} has noticed something, over there"))


# ---- How it moves ----

func _animate(delta: float) -> void:
	var how: Dictionary = {"stand": STAND, "sit": SIT, "curl": CURL}[_pose]
	var quick := 1.0 - exp(-12.0 * delta)
	_fig.root.rotation.y = _yaw
	var dip := sin(_change * PI) * 0.10
	_fig.body.scale = Vector3(SIZE * (1.0 + dip * 0.5), SIZE * (1.0 - dip + 0.012 * sin(_t * (1.6 if _pose == "curl" else 2.4))), SIZE * (1.0 + dip * 0.5))
	_phase += delta * (4.0 + _pace * 2.6) * (1.0 if _pace > 0.05 else 0.0)
	var stride := clampf(_pace * 0.24, 0.0, 0.85)
	for i in 4:
		var beat := _phase + (PI if i in [1, 2] else 0.0)
		_fig.legs[i].rotation.x = lerpf(_fig.legs[i].rotation.x, sin(beat) * stride, quick)
		_fig.legs[i].position.y = LEGS[i].y + maxf(cos(beat), 0.0) * stride * 0.030
	_fig.stand.position.y = absf(sin(_phase)) * stride * 0.030
	_fig.stand.rotation.x = sin(_phase * 2.0) * stride * 0.05
	var head: Node3D = _fig.head
	head.position = head.position.lerp(how.head + Vector3(0, _fig.stand.position.y if _pose == "stand" else 0.0, 0), quick)
	var nod := sin(_t * 7.0) * 0.16 * minf(_joy, 1.0)
	var glance := sin(_t * 0.7) * 0.24 * smoothstep(3.0, 6.0, _still) if _pose == "sit" else 0.0
	head.rotation = head.rotation.lerp(Vector3(-0.10 * minf(_joy, 1.0) - (0.10 if _keen > 0.0 else 0.0) + (0.16 if _pose == "curl" else 0.0), glance, how.lean + nod), quick)
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.0, 5.5)
	var shut: bool = _pose == "curl" or _blink < 0.13 or _joy > 0.6
	_fig.eyes_shut.visible = shut
	_fig.eyes_open.visible = not shut
	var root: Node3D = _fig.tail[0]
	root.position = how.tail + Vector3(0, _fig.stand.position.y if _pose == "stand" else 0.0, 0)
	for i in 6:
		var bit: Node3D = _fig.tail[i]
		var sway := sin(_t * (2.1 + _pace * 0.4) - i * 0.7) * (0.05 + 0.035 * i)
		var want := Vector3(0.0, sway, 0.0)
		if _pose == "stand":
			want.x = [0.75, 0.34, 0.26, 0.10, -0.24, -0.44][i]
		else:   # laid round its feet, with the tip up when something is interesting
			want.y = [0.55, 0.42, 0.46, 0.46, 0.36, 0.30][i] + sway * 0.5
			want.x = 0.0 if i < 4 else (0.40 if _keen > 0.0 or _joy > 0.0 else 0.10 + 0.10 * sin(_t * 1.7))
		bit.rotation = bit.rotation.lerp(want, 1.0 - exp(-7.0 * delta))


# ---- Kept ----

func to_save() -> Dictionary:
	return {"known": known, "strokes": strokes, "along": along, "look": look.duplicate(), "name": StoryState.cat_name}


func from_save(data: Dictionary) -> void:
	known = bool(data.get("known", false))
	strokes = int(data.get("strokes", 0))
	along = bool(data.get("along", true))
	StoryState.cat_name = str(data.get("name", ""))
	look = PLAIN.duplicate()
	wear(data.get("look", {}))
	posed = Vector3.INF
	_noticed = {}
	_greeted = known
	_keen = 0.0
	_place(_doorstep())
