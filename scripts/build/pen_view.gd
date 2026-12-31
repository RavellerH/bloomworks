class_name PenView
extends Node3D
## Who lives in a pen. Hens stroll, scratch and look up, come over to see what she's doing, and go in when it gets
## dark. Cows and goats graze, lift their heads, look at her, and stand by their shed at night. All of a kind are
## drawn at once, part by part. Where they are is nobody's business but theirs.

## most: how many at most; each: squares for one; house and how far from the back fence its middle is; edge: how far
## they stay from the fence; apart: from each other; off: from what stands about; turn: how quickly they turn.
## neck and hips: where the head and the legs turn; sink: how far a hoof goes into the grass; steps: how far their legs go for a metre.
## floats: how high they hang in the air, asleep.
const KINDS := {
	"hen": {"most": 6, "few": 3, "each": 4.0, "house": "coop", "back": 1.35, "edge": 0.45, "apart": 0.5, "off": 0.0, "speed": 0.55, "turn": 5.0, "neck": Vector3(0, 0.285, 0.105)},
	"cow": {"most": 5, "few": 2, "each": 12.0, "house": "shed", "back": 1.8, "edge": 1.45, "apart": 2.4, "off": 0.75, "speed": 0.6, "turn": 0.9, "neck": Vector3(0, 1.16, 0.62), "drop": 0.12, "other": "fawn", "sink": 0.06,
		"hips": [Vector3(0.20, 0.80, 0.52), Vector3(0.20, 0.84, -0.56)], "steps": 5.2, "swing": 0.36, "body": Vector3(0.66, 1.0, 1.75), "middle": 0.95, "curious": 0.25},
	"goat": {"most": 6, "few": 2, "each": 6.0, "house": "shed", "back": 1.8, "edge": 0.8, "apart": 1.25, "off": 0.3, "speed": 0.7, "turn": 2.0, "neck": Vector3(0, 0.66, 0.33), "drop": 0.06, "other": "tan", "sink": 0.04,
		"hips": [Vector3(0.10, 0.47, 0.27), Vector3(0.10, 0.49, -0.29)], "steps": 8.0, "swing": 0.40, "body": Vector3(0.36, 0.5, 0.92), "middle": 0.55, "curious": 0.55},
	"sheep": {"most": 6, "few": 2, "each": 6.0, "house": "shed", "back": 1.8, "edge": 0.85, "apart": 1.35, "off": 0.35, "speed": 0.55, "turn": 1.6, "neck": Vector3(0, 0.70, 0.40), "drop": 0.08, "other": "mist", "sink": 0.03,
		"hips": [Vector3(0.105, 0.43, 0.22), Vector3(0.105, 0.45, -0.24)], "steps": 9.0, "swing": 0.38, "body": Vector3(0.55, 0.6, 1.0), "middle": 0.6, "curious": 0.45, "floats": 0.20},
}
const NAMES := {
	"cow": ["Cowslip", "Primrose", "Barley", "Damson", "Mallow", "Hollyhock", "Clover"],
	"goat": ["Thistle", "Nettle", "Teasel", "Burdock", "Parsley", "Catkin", "Bilberry"],
	"sheep": ["Dandelion", "Thimble", "Drift", "Feather", "Bobbin", "Downy", "Snowdrop"],
}
const VOICES := {"hen": "cluck", "cow": "moo", "goat": "bleat", "sheep": "baa"}
## Stroking, all from where the head turns: where her wrist begins and ends, on the side she's on; how far to the side
## she stands; how far she bends down to it.
const STROKED := {"cow": [Vector3(0.175, 0.17, 0.26), Vector3(0.18, 0.12, 0.07), 0.49, 0.18], "goat": [Vector3(0.085, 0.225, 0.05), Vector3(0.10, 0.13, -0.09), 0.45, 0.74], "sheep": [Vector3(0.085, 0.20, 0.10), Vector3(0.10, 0.13, -0.06), 0.52, 0.76]}
const STROKE := 1.35
const STROKES := 3
const HIP := Vector3(0.052, 0.165, 0)        # a hen's
const SEEN := 48.0
const CHICKS := 3
const INDOORS := [20.0, 6.0]

var player: Node3D
var field := {}
var kind := ""

var _hens := []
var _many := {}                # part -> MultiMesh
var _area := Rect2()
var _coop := Transform2D()     # from the coop to the world
var _door := Vector2.ZERO
var _k := {}
var _bodies: Array[StaticBody3D] = []
var _heads: Array[Transform3D] = []
var _stroked := -1             # who is being stroked, for how long now, and from which side
var _stroke := 0.0
var _side := 1.0
var _passing: StaticBody3D     # she may stand this close to it, until she has gone
var _corn := 0.0               # how long they'll be at the trough
var _meal := Vector2.ZERO
var _speaks := 12.0
var _posts: Array = []         # [middle, how far to stay off]


## `from` is where the pen's own node is.
func settle(from: Vector3) -> void:
	kind = Fields.CROPS[field.crop].pen
	_k = KINDS[kind]
	var r := Fields.rect(field)
	_area = Rect2(Vector2(r.position) * Factory.CELL, Vector2(r.size) * Factory.CELL).grow(-float(_k.edge))
	var out := Vector2(Fields.SIDES[int(field.side)])
	var deep: float = (r.size.y if int(field.side) % 2 == 0 else r.size.x) * Factory.CELL
	var at := _area.get_center() - out * (deep / 2.0 - float(_k.back))
	var yaw := atan2(out.x, out.y)
	_coop = Transform2D(-yaw, at)
	_door = _coop * Vector2(-0.55, 2.15)
	var coop := PlazaLife.model(_k.house, "pen")
	coop.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, _level(), at.y) - from)
	add_child(coop)
	var wide: float = (r.size.x if int(field.side) % 2 == 0 else r.size.y) * Factory.CELL
	var meal := _coop * Vector2(minf(wide / 2.0 - 0.9, 2.6), 2.1) if kind == "hen" else _coop * Vector2(0, 0.35)
	var trough := PlazaLife.model("trough", "pen")
	trough.transform = Transform3D(Basis(Vector3.UP, yaw + 0.35), Vector3(meal.x, Island.height(meal.x, meal.y), meal.y) - from)
	add_child(trough)
	var body := StaticBody3D.new()
	var boxes := [[Vector3(2.4, 2.1, 1.8), Vector3(0, 1.05, 0)], [Vector3(0.46, 0.9, 1.3), Vector3(1.38, 0.5, 0)]]
	if kind != "hen":
		boxes = [[Vector3(3.7, 1.9, 0.7), Vector3(0, 0.95, -0.9)], [Vector3(0.16, 1.4, 2.3), Vector3(1.78, 0.7, 0)], [Vector3(0.16, 1.4, 2.3), Vector3(-1.78, 0.7, 0)]]
		for x: float in [-1.8, 0.0, 1.8]:
			boxes.append([Vector3(0.24, 2.4, 0.24), Vector3(x, 1.2, 1.15)])
	for box: Array in boxes:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.position = box[1]
		body.add_child(shape)
	coop.add_child(body)
	_meal = meal
	if kind != "hen":
		trough.free()
	else:
		var solid := _solid_body(Vector3(1.1, 0.5, 0.5), 0.25)
		solid.transform = trough.transform
		solid.set_meta("pet", -1)
	_posts = [[meal, 0.62]] if kind == "hen" else []
	for cell in Fields.points_of(field):
		var w := Factory.cell_to_world(cell)
		_posts.append([Vector2(w.x, w.z) - out * 1.55, 0.72 + float(_k.off)])
	var n := clampi(roundi(r.get_area() / float(_k.each)), _k.few, _k.most)
	var young := CHICKS if kind == "hen" else 0
	for k in n + young:
		var p := _free()
		_hens.append({"at": p, "way": randf() * TAU, "goal": p, "does": "stand", "wait": randf() * 3.0, "step": randf() * TAU, "peck": 0.0, "pace": 0.0, "in": false, "chick": k >= n, "turned": 0.0, "rest": 0.0, "size": randf_range(0.94, 1.08)})
	var pale := n / 2
	var parts := [["hen_body", n - pale], ["hen_head", n - pale], ["pale_body", pale], ["pale_head", pale], ["hen_leg", n * 2], ["chick", CHICKS]]
	if kind != "hen":
		parts = [[kind + "_body", n - pale], [kind + "_head", n - pale], [_k.other + "_body", pale], [_k.other + "_head", pale], [kind + "_front", n * 2], [kind + "_hind", n * 2]]
		for k in n:                                    # she can't walk through a cow
			var solid := _solid_body(_k.body, _k.middle)
			solid.set_meta("pet", k)
			_bodies.append(solid)
			_heads.append(Transform3D())
	for part: Array in parts:
		var one := PlazaLife.model(part[0], "pen")
		var node := MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = one.get_child(0).mesh
		node.multimesh.instance_count = part[1]
		node.material_override = one.get_child(0).material_override
		node.visibility_range_end = SEEN
		node.custom_aabb = AABB(Vector3(-_area.size.x, -2, -_area.size.y), Vector3(_area.size.x * 2, 4, _area.size.y * 2))
		if part[0] in ["hen_leg", "chick"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.free()
		add_child(node)
		_many[part[0]] = node.multimesh
	_draw()


## On the highest ground under the coop: its feet go deep.
func _level() -> float:
	var high := -INF
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-0.7, 0.7]:
			var p := _coop * Vector2(x, z)
			high = maxf(high, Island.height(p.x, p.y))
	return high - 0.02


func _solid_body(size: Vector3, middle: float) -> StaticBody3D:
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = middle
	solid.add_child(shape)
	add_child(solid)
	return solid


func name_of(k: int) -> String:
	return field.get("names", {}).get(str(k), _came_as(k))


## The name it came with: by where its pen is, so that it's the same next time.
func _came_as(k: int) -> String:
	return NAMES[kind][posmod(int(field.x) * 3 + int(field.z) * 5 + k, NAMES[kind].size())]


## She writes down what it's called. With nothing written it has the name it came with.
func rename(k: int) -> void:
	if k < 0 or _stroked >= 0 or player.controls_locked:
		return
	var panel := NamePanel.new()
	panel.player = player
	panel.asks = "What would you like to call %s?" % name_of(k)
	panel.names = NAMES[kind]
	panel.now = field.get("names", {}).get(str(k), "")
	panel.empty = _came_as(k)
	panel.agreed = "That's the name"
	panel.keep = call_it.bind(k)
	get_tree().root.add_child(panel)


func call_it(text: String, k: int) -> void:
	var those: Dictionary = field.get_or_add("names", {})
	if text == "":
		those.erase(str(k))
	else:
		those[str(k)] = text


func hint(k: int) -> String:
	if k < 0:
		return "E  Put out some corn"
	return "" if _stroked >= 0 else ("E  Stroke %s   ·   T  Another name" if _by_her(k) else "E  Call %s over   ·   T  Another name") % name_of(k)


## Whether she's near enough to lay a hand on it.
func _by_her(k: int) -> bool:
	return _place_beside(k).distance_to(player.global_position) < 1.3


## Where she stands to stroke it: at its neck, on the side she's on.
func _place_beside(k: int) -> Vector3:
	var h: Dictionary = _hens[k]
	var ahead := Vector2(sin(h.way), cos(h.way))
	var across := Vector2(ahead.y, -ahead.x)
	var her := Vector2(player.global_position.x, player.global_position.z)
	var side := _side if _stroked == k else (1.0 if across.dot(her - h.at) > 0.0 else -1.0)
	var hand: Array = STROKED[kind]
	var p: Vector2 = h.at + ahead * (float(_k.neck.z) + (hand[0].z + hand[1].z) / 2.0 + side * 0.10) * float(h.size) + across * side * float(hand[2])   # 0.10: her right shoulder is that far from her middle
	return Vector3(p.x, Island.height(p.x, p.y), p.y)


func use(k: int) -> void:
	if k < 0:
		_corn = 16.0
		player.cast(Vector3(_meal.x, Island.height(_meal.x, _meal.y) + 0.2, _meal.y), "offer")
		return
	if _stroked >= 0 or player.resting != "" or player.flying or player.swimming:
		return
	var h: Dictionary = _hens[k]
	var her := Vector2(player.global_position.x, player.global_position.z)
	if not _by_her(k):
		_speak(k)
		h.does = "walk"
		h.goal = _kept_off(her + her.direction_to(h.at) * (float(_k.neck.z) + 0.6))
		h.wait = 14.0
		return
	var ahead := Vector2(sin(h.way), cos(h.way))
	_side = 1.0 if Vector2(ahead.y, -ahead.x).dot(her - h.at) > 0.0 else -1.0
	_stroked = k
	_stroke = 0.0
	_part()
	_passing = _bodies[k]
	player.add_collision_exception_with(_passing)
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	player.wardrobe.face.mood = "soft"
	player.create_tween().tween_property(player, "global_position", _place_beside(k), 0.5).set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	_let_go()


func _part() -> void:
	if _passing:
		player.remove_collision_exception_with(_passing)
	_passing = null


func _let_go() -> void:
	if _stroked < 0:
		return
	_stroked = -1
	player._spell.work = []
	player._spell.stoop = 0.0
	player.controls_locked = false
	player.wardrobe.face.mood = ""


## Her hand goes along its neck, is lifted, and begins again.
func _under_her_hand(delta: float) -> void:
	var h: Dictionary = _hens[_stroked]
	_stroke += delta
	h.does = "stand"
	h.wait = 2.0
	var head := _heads[_stroked]
	var hand: Array = STROKED[kind]
	var here := Vector2(sin(h.way), cos(h.way)).orthogonal() * -_side
	player.face(player.global_position + Vector3(here.x, 0, here.y), delta)
	player._spell.stoop = float(hand[3])
	if _stroke > 0.45:
		var t := fmod(_stroke - 0.45, STROKE) / STROKE
		var along := smoothstep(0.0, 0.72, t) if t < 0.72 else 1.0 - smoothstep(0.72, 1.0, t)
		var up := 0.0 if t < 0.72 else sin((t - 0.72) / 0.28 * PI) * 0.06
		var across := head.basis.x.normalized() * _side
		var on: Vector3 = (hand[0] as Vector3).lerp(hand[1], along) * Vector3(_side, 1, 1)
		var slope := 0.75 if kind == "cow" else 0.35
		player._spell.work = [head * on + across * up + Vector3(0, up, 0), (-across + Vector3(0, slope, 0)).normalized(), false, (-across * slope - Vector3(0, 1, 0)).normalized()]
	if _stroke > 0.45 + STROKE * STROKES:
		WitchCat.hearts(self, head * Vector3(0, 0.25, 0.3))
		_speak(_stroked)
		_let_go()


func _speak(k: int) -> void:
	var at: Vector2 = _hens[k].at
	Sound.at(VOICES[kind], Vector3(at.x, Island.height(at.x, at.y) + 0.6, at.y), -10.0, 0.08)


func _free() -> Vector2:
	for k in 30:
		var p := _area.position + Vector2(randf(), randf()) * _area.size
		if _kept_off(p).distance_to(p) < 0.01 and (kind == "hen" or _hens.all(func(h: Dictionary) -> bool: return h.at.distance_to(p) > float(_k.apart))):
			return p
	return _kept_off(_door)


## Where it has to be instead, so as not to be in the coop, a basket or the trough, or through the fence.
func _kept_off(p: Vector2) -> Vector2:
	var q := _coop.affine_inverse() * p
	if kind != "hen":
		if absf(q.x) < 2.0 + float(_k.off) and q.y < 1.5 + float(_k.off):
			p = _coop * Vector2(q.x, 1.5 + float(_k.off))
	elif absf(q.x) < 1.9 and q.y > -1.3 and q.y < 1.25:                   # round the house, by the shortest way
		var ways := [Vector2(1.9, q.y), Vector2(-1.9, q.y), Vector2(q.x, 1.25)]
		ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(q) < b.distance_to(q))
		p = _coop * (ways[0] as Vector2)
	elif absf(q.x + 0.55) < 0.42 and q.y >= 1.25 and q.y < 2.0:         # nor up the side of the ramp
		p = _coop * Vector2(-0.55 + (0.42 if q.x > -0.55 else -0.42), q.y)
	for post: Array in _posts:
		if p.distance_to(post[0]) < post[1]:
			p = post[0] + (post[0].direction_to(p) if p != post[0] else Vector2.RIGHT) * post[1]
	return p.clamp(_area.position, _area.end)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or Vector2(eye.global_position.x, eye.global_position.z).distance_to(_area.get_center()) > SEEN + 8.0:
		return
	var night: bool = Town.hour() >= INDOORS[0] or Town.hour() < INDOORS[1]
	var her := Vector2(player.global_position.x, player.global_position.z) if player else Vector2.INF
	var visits := _area.grow(1.6).has_point(her)
	_corn = maxf(_corn - delta, 0.0)
	_speaks -= delta
	if _speaks <= 0.0:
		_speaks = randf_range(14.0, 40.0)
		if not night and _area.get_center().distance_to(her) < 22.0:
			_speak(randi() % _hens.size())
	if _stroked >= 0:
		_under_her_hand(delta)
	elif _passing and Vector2(_passing.global_position.x, _passing.global_position.z).distance_to(her) > 1.6:
		_part()
	for k in _hens.size():
		if kind == "hen":
			_live(_hens[k], delta, night, her, visits)
		else:
			_graze(k, delta, night, her, visits)
	for k in _hens.size():
		for other in range(k + 1, _hens.size()):
			var a: Dictionary = _hens[k]
			var b: Dictionary = _hens[other]
			var near := 0.17 if a.chick and b.chick else (float(_k.apart) if kind == "hen" else float(_k.apart) * 0.8)
			var gap: float = a.at.distance_to(b.at)
			if gap < near and gap > 0.001 and not a.in and not b.in:
				var push: Vector2 = a.at.direction_to(b.at) * (near - gap) * minf(delta * (6.0 if kind == "hen" else 0.6), 0.5)
				a.at = _kept_off(a.at - push)
				b.at = _kept_off(b.at + push)
	_draw()


func _live(h: Dictionary, delta: float, night: bool, her: Vector2, visits: bool) -> void:
	h.wait -= delta
	if h.in:
		if not night and h.wait <= 0.0:                # out again, one after the other
			h.in = false
			h.at = _door
			h.wait = 0.0
		return
	if night:
		h.goal = _door
		h.does = "walk"
		if h.at.distance_to(_door) < 0.35:
			h.in = true
			h.wait = randf_range(1.0, 9.0)
			return
	elif _corn > 0.0:                                  # corn! They come running
		var place: Vector2 = _meal + Vector2.from_angle(TAU * _hens.find(h) / _hens.size()) * (0.92 if h.chick else 0.74)
		h.goal = _kept_off(place)
		h.wait = 0.5
		if h.at.distance_to(h.goal) > 0.3:
			h.does = "walk"
		elif h.does == "walk":
			h.does = "peck"
	elif h.wait <= 0.0:
		var what := randf()
		h.wait = randf_range(1.5, 4.5)
		if h.chick:                                    # the little ones run after the first
			h.does = "walk"
			h.goal = _kept_off(_hens[0].at + Vector2.from_angle(randf() * TAU) * randf_range(0.35, 0.8))
		elif visits and what < 0.55:
			h.does = "walk"
			h.goal = _kept_off(her + Vector2.from_angle(randf() * TAU) * randf_range(0.8, 1.5))
			h.wait = 5.0
		elif what < 0.70:
			h.does = "peck"
		elif what < 0.93:
			h.does = "walk"
			h.goal = _free()
			h.wait = 8.0
		else:
			h.does = "stand"
	var far: float = h.at.distance_to(h.goal)
	if h.does == "walk" and far < 0.12:
		h.does = "peck" if randf() < 0.6 else "stand"
		h.wait = randf_range(1.2, 3.5)
	var walks: bool = h.does == "walk"
	h.pace = move_toward(h.pace, float(_k.speed) * (2.4 if _corn > 0.0 and far > 0.5 else 1.5 if h.chick and far > 0.8 else 1.0) if walks else 0.0, delta * 1.6)
	if walks:
		var to: Vector2 = h.goal - h.at
		h.way = lerp_angle(h.way, atan2(to.x, to.y), minf(delta * float(_k.turn), 1.0))
	var next: Vector2 = h.at + Vector2(sin(h.way), cos(h.way)) * h.pace * delta
	var kept := _kept_off(next)
	if her.distance_to(kept) < 0.5:                    # out from under her feet
		kept = _kept_off(her + (her.direction_to(kept) if kept != her else Vector2.RIGHT) * 0.5)
	if kept.distance_to(next) > 0.02 and walks and randf() < delta * 2.0:
		h.goal = _free()
	h.at = kept
	h.step += h.pace * delta * 21.0
	h.peck = move_toward(h.peck, 1.0 if h.does == "peck" else 0.0, delta * 3.0)


func _graze(k: int, delta: float, night: bool, her: Vector2, visits: bool) -> void:
	var h: Dictionary = _hens[k]
	h.wait -= delta
	if h.wait <= 0.0:
		var what := randf()
		h.wait = randf_range(5.0, 14.0)
		if night:                                      # side by side before the shed
			var bed := _kept_off(_coop * Vector2((k - (_hens.size() - 1) / 2.0) * float(_k.apart), 1.5 + float(_k.off)))
			h.does = "walk" if h.at.distance_to(bed) > 0.8 else "stand"
			h.goal = bed
		elif visits and what < _k.curious:
			h.does = "walk"
			h.goal = _kept_off(her + her.direction_to(h.at) * (float(_k.neck.z) * 2.0 + 0.7))
		elif what < 0.62:
			h.does = "peck"
		elif what < 0.90:
			h.does = "walk"
			h.goal = _free()
			h.wait = 14.0
		else:
			h.does = "stand"
	var to: Vector2 = h.goal - h.at
	if h.does == "walk" and to.length() < 0.25:
		h.does = "peck" if randf() < 0.7 and not night else "stand"
		h.wait = randf_range(5.0, 12.0)
	var fast := 0.0
	if _stroked == k:
		pass
	elif h.does == "walk" and h.peck < 0.15:
		var off := angle_difference(h.way, atan2(to.x, to.y))
		var ahead: Vector2 = h.at + Vector2(sin(h.way), cos(h.way)) * 0.3
		var shut: bool = her.distance_to(ahead) < float(_k.neck.z) * 2.0 + 0.45 and her.distance_to(ahead) < her.distance_to(h.at)
		for other: Dictionary in _hens:
			shut = shut or (other != h and other.at.distance_to(ahead) < float(_k.apart) and other.at.distance_to(ahead) < other.at.distance_to(h.at))
		if not shut or absf(off) > 0.5:
			h.way += clampf(off, -float(_k.turn) * delta, float(_k.turn) * delta)
			fast = float(_k.speed) * (maxf(cos(off), 0.0) if not shut else 0.0)
			h.step += absf(off) * delta * 1.5 if fast < 0.1 else 0.0
		else:
			h.does = "stand"
			h.wait = randf_range(1.0, 3.0)
	h.pace = move_toward(h.pace, fast, delta * 0.9)
	h.at = _kept_off(h.at + Vector2(sin(h.way), cos(h.way)) * h.pace * delta)
	h.step += h.pace * delta * float(_k.steps)
	h.peck = move_toward(h.peck, 1.0 if h.does == "peck" else 0.0, delta * 0.8)
	var look := 0.0
	if _stroked == k:
		look = 0.0
	elif visits and h.peck < 0.3:                        # she has their attention
		look = clampf(angle_difference(h.way, atan2(her.x - h.at.x, her.y - h.at.y)), -0.7, 0.7)
	h.turned = lerpf(h.turned, look, minf(delta * 2.0, 1.0))
	h.rest = move_toward(h.rest, 1.0 if night and h.does == "stand" and _stroked != k and _k.has("floats") else 0.0, delta * 0.35)


func _draw_herd() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for k in _hens.size():
		var h: Dictionary = _hens[k]
		var ahead := Vector2(sin(h.way), cos(h.way)) * float(_k.hips[0].z)
		var front := Island.height(h.at.x + ahead.x, h.at.y + ahead.y)
		var behind := Island.height(h.at.x - ahead.x, h.at.y - ahead.y)
		var going: float = clampf(h.pace / float(_k.speed), 0.0, 1.0)
		var swing: float = float(_k.swing) * going
		var dip: float = float(_k.hips[0].y) * (1.0 - cos(swing)) * 0.6
		var ground := Transform3D(Basis(Vector3.UP, h.way) * Basis(Vector3.RIGHT, -atan2(front - behind, ahead.length() * 2.0)) * Basis().scaled(Vector3.ONE * h.size), Vector3(h.at.x, (front + behind) / 2.0 - float(_k.sink), h.at.y) - (global_position if is_inside_tree() else Vector3.ZERO))
		var up: float = smoothstep(0.0, 1.0, h.rest)
		ground.origin.y += up * (float(_k.get("floats", 0.0)) + 0.035 * sin(now * 0.9 + k * 2.1))
		var body := ground * Transform3D(Basis(Vector3.BACK, sin(h.step) * 0.014 * going), Vector3(0, -dip, 0))
		var hue: String = _k.other if k % 2 else kind
		_many[hue + "_body"].set_instance_transform(k / 2, body)
		var low: float = smoothstep(0.0, 1.0, h.peck)
		var nod: float = low * (1.30 + 0.06 * sin(now * 2.2 + k * 2.0)) + sin(h.step * 2.0) * 0.045 * going + sin(now * 0.6 + k) * 0.03 + up * 0.55
		var sway: float = h.turned * (1.0 - low) + low * sin(now * 0.5 + k * 1.7) * 0.22
		var head := body * Transform3D(Basis(Vector3.UP, sway) * Basis(Vector3.RIGHT, nod), _k.neck - Vector3(0, low * float(_k.drop), 0))
		_many[hue + "_head"].set_instance_transform(k / 2, head)
		_heads[k] = Transform3D(head.basis, head.origin + (global_position if is_inside_tree() else Vector3.ZERO))
		for i in 4:                                    # hind, fore, the other hind, the other fore
			var phase: float = h.step + PI / 2.0 * i
			var fore := i % 2
			var hip: Vector3 = _k.hips[1 - fore]
			if i >= 2:
				hip.x = -hip.x
			var leg := ground * Transform3D(Basis(Vector3.RIGHT, -sin(phase) * swing + up * (0.32 if fore else -0.32)), hip + Vector3(0, up * 0.10 + maxf(cos(phase), 0.0) * 0.05 * hip.y * going - dip, 0))
			_many[kind + ("_front" if fore else "_hind")].set_instance_transform(k * 2 + i / 2, leg)
		_bodies[k].transform = Transform3D(Basis(Vector3.UP, h.way), ground.origin)


func _draw() -> void:
	if kind != "hen":
		_draw_herd()
		return
	var seen := {"hen_body": 0, "pale_body": 0, "chick": 0, "hen_leg": 0}
	var grown := 0
	for h: Dictionary in _hens:
		var y := Island.height(h.at.x, h.at.y)
		var size: float = 0.0001 if h.in else h.size
		var at := Transform3D(Basis(Vector3.UP, h.way).scaled(Vector3.ONE * size), Vector3(h.at.x, y, h.at.y) - global_position if is_inside_tree() else Vector3.ZERO)
		var going: float = h.pace / float(_k.speed)
		if h.chick:
			at.origin.y += absf(sin(h.step * 1.4)) * 0.012 * going
			_many.chick.set_instance_transform(seen.chick, at)
			seen.chick += 1
			continue
		var now: float = Time.get_ticks_msec() / 1000.0 + h.size * 40.0
		var dab: float = h.peck * (0.62 + 0.38 * sin(now * 7.0) if fmod(now, 2.6) < 1.7 else 0.4)      # scratches about, looks up, goes on
		var body := at * Transform3D(Basis(Vector3.RIGHT, dab * 0.62) * Basis(Vector3.BACK, sin(h.step) * 0.05 * going), Vector3(0, HIP.y, 0)) * Transform3D(Basis(), Vector3(0, -HIP.y, 0))
		var hue := "hen" if grown % 2 == 0 else "pale"
		var look: float = sin(now * 0.7) * 0.5 * (1.0 - h.peck) * (1.0 - going)
		var head := body * Transform3D(Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, dab * 1.15), _k.neck + Vector3(0, 0, sin(h.step * 2.0) * 0.016 * going))
		_many[hue + "_body"].set_instance_transform(seen[hue + "_body"], body)
		_many[hue + "_head"].set_instance_transform(seen[hue + "_body"], head)
		seen[hue + "_body"] += 1
		for s: float in [-1.0, 1.0]:
			var leg := at * Transform3D(Basis(Vector3.RIGHT, sin(h.step + (PI if s > 0.0 else 0.0)) * 0.55 * going), Vector3(HIP.x * s, HIP.y, 0))
			_many.hen_leg.set_instance_transform(seen.hen_leg, leg)
			seen.hen_leg += 1
		grown += 1
