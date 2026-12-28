class_name RootProps
extends Node3D
## Chapter Three before the Elder Tree: twelve turning stones with roots set in them. Turned so the
## roots meet, they carry the light from the clearing's edge to the hollow, where the third page is.
## A tip of the same root comes up in Juniper's flower beds.

const STEP := 2.3
const FIRST := Vector3(-9.2, 0, -2.3)      # the north-west stone, from the middle of the clearing
const STONE := Color("8f8a94")
const DRY := Color("7d6650")
const LIT := Color("ffd27a")
const ARMS := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]

var tree: ElderTree
var _stones: Array[Node3D] = []
var _veins: Array = []              # per stone, its root pieces
var _shown: Array[int] = []         # quarter turns each stone has been given, never wrapped
var _lead_in: Array[MeshInstance3D] = []
var _lead_out: Array[MeshInstance3D] = []
var _page: Node3D
var _sprout: Node3D
var _was := false
var _ear: StaticBody3D              # round the new stone, while it waits for good evening


func _ready() -> void:
	var s: Array = Island.PEAK_SITES.elder
	position = Vector3(s[0].x, s[2], s[0].y)
	for i in Chapter.ROOTS.size():
		_stone(i)
	var from := FIRST + Vector3(-STEP / 2.0, 0, STEP)
	_vein([from, from + Vector3(-2.2, 0, 0.5), from + Vector3(-4.0, -0.1, -0.3), from + Vector3(-6.0, -0.5, 0.4)], _lead_in)
	var to := FIRST + Vector3(STEP * 3.5, 0, STEP)
	_vein([to, to + Vector3(1.2, 0, -0.25), to + Vector3(2.4, 0.02, 0.15), Vector3(2.0, 0.1, 0)], _lead_out)
	_make_page()
	_make_sprout()
	_ear = StaticBody3D.new()
	_ear.collision_mask = 0
	_ear.set_meta("story", "greeting")
	var round_it := CollisionShape3D.new()
	round_it.shape = BoxShape3D.new()
	round_it.shape.size = Vector3(2.7, 3.4, 2.7)
	round_it.position.y = 1.7
	_ear.add_child(round_it)
	_ear.top_level = true
	add_child(_ear)
	Factory.machine_added.connect(func(_cell: Vector2i) -> void: _listen.call_deferred())
	Factory.machine_removed.connect(func(_cell: Vector2i) -> void: _listen.call_deferred())
	Chapter.changed.connect(_refresh.bind(1.4))
	StoryState.changed.connect(func():
		var joined := StoryState.has_flag("roots_joined")
		if joined and not _was and get_tree().get_nodes_in_group("player").any(func(p: Node3D) -> bool: return p.global_position.distance_to(global_position) < 40.0):
			for k in 5:   # and on, the way that it wants to go
				LightThread.run(self, global_position + Vector3(4.0 + k * 0.5, 5.0 + k, 0), global_position + Vector3(-90, 60, -95), LIT, 2.6, 26.0, 0.22, k * 0.28)
		_was = joined)
	_was = StoryState.has_flag("roots_joined")
	_refresh(0.0)


func _listen() -> void:
	var at: Vector3 = Chapter.speaker() if Chapter.current().get("object", "") == "greeting" else Vector3.INF
	_ear.collision_layer = 2 if at != Vector3.INF else 0
	if at != Vector3.INF:
		_ear.global_position = at


## The light goes from stone to stone and in under the tree.
func flow() -> void:
	var at := global_position + FIRST + Vector3(-STEP * 1.5, 0.35, STEP)
	var k := 0
	for i: int in Chapter.root_flow():
		var to := global_position + FIRST + Vector3(i % 4, 0, i / 4) * STEP + Vector3(0, 0.35, 0)
		LightThread.run(self, at, to, LIT, 0.55, 0.05, 0.16, k * 0.3)
		at = to
		k += 1
	LightThread.run(self, at, global_position + Vector3(2.0, 0.6, 0), LIT, 0.8, 0.05, 0.16, k * 0.3)


## One warm beat from the hollow, and then quiet ones.
func beat() -> void:
	var glow := _glow(global_position + Vector3(0.6, 1.8, 0), 16.0)
	var tw := glow.create_tween().set_trans(Tween.TRANS_SINE)
	for high: float in [7.0, 2.4, 2.4, 2.4]:
		tw.tween_property(glow, "light_energy", high, 0.5)
		tw.tween_property(glow, "light_energy", 0.4, 1.1)
	tw.tween_callback(glow.queue_free)


## The new stone has been spoken to: it takes light, and passes it down and across to the tree.
func hear() -> void:
	var at := Chapter.speaker()
	var glow := _glow(at + Vector3(0, 2.0, 0), 9.0)
	var tw := glow.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "light_energy", 5.0, 1.4)
	tw.tween_property(glow, "light_energy", 0.0, 2.6)
	tw.tween_callback(glow.queue_free)
	for k in 5:
		var out := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 5.0) * 1.2
		LightThread.run(self, at + Vector3(0, 2.6, 0) + out * 0.6, at + out + Vector3(0, 0.1, 0), LIT, 0.9, 0.0, 0.1, 0.9 + k * 0.1)
	for k in 3:
		LightThread.run(self, at + Vector3(0, 0.25, 0), global_position + Vector3(2.0, 0.5, k - 1.0), LIT, 2.0, 0.3, 0.16, 1.9 + k * 0.25)


## And from below, a light that isn't hers.
func reply() -> void:
	var glow := _glow(global_position + Vector3(0.4, 0.8, 0), 14.0)
	glow.light_color = Color("ffe9d0")
	var tw := glow.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "light_energy", 6.0, 1.8)
	tw.tween_property(glow, "light_energy", 0.0, 4.4)
	tw.tween_callback(glow.queue_free)
	for k in 9:
		var at := global_position + FIRST + Vector3(k % 4, 0.1, k % 3) * STEP
		LightThread.run(self, at, at + Vector3(0, 2.2 + k % 3, 0), Color("ffe9d0"), 1.8, 0.0, 0.05, k * 0.17)


func _glow(at: Vector3, reach: float) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.light_color = LIT
	glow.omni_range = reach
	glow.light_energy = 0.0
	add_child(glow)
	glow.global_position = at
	return glow


func _refresh(seconds: float) -> void:
	_listen()
	var lit := Chapter.root_flow()
	var joined := StoryState.has_flag("roots_joined")
	for i in _stones.size():
		var turns: int = _shown[i] + posmod(Chapter.roots[i] - _shown[i], 4)
		if turns != _shown[i]:
			_shown[i] = turns
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_stones[i], "rotation:y", -turns * PI / 2.0, 0.35 if seconds > 0.0 else 0.001)
		_paint(_veins[i], i in lit)
	_paint(_lead_in, true)
	_paint(_lead_out, joined)
	tree.open(joined, seconds)
	_page.visible = joined and not StoryState.has_flag("page_3")
	_sprout.visible = StoryState.has_flag("chapter_2")
	tree.bloom(StoryState.has_flag("chapter_3"), 0.0)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_page.position.y = 1.6 + sin(t * 1.6) * 0.08
	_page.rotation.y = t * 0.7


func _paint(pieces: Array, on: bool) -> void:
	for piece: MeshInstance3D in pieces:
		piece.material_override = Palette.toon(LIT if on else DRY, 1.0, on)


## One stone: a round slab with its roots reaching the edges they leave by (unturned).
func _stone(i: int) -> void:
	var at := FIRST + Vector3(i % 4, 0, i / 4) * STEP
	var seat := Palette.cyl(1.13, 1.18, 0.10, STONE.darkened(0.35), at + Vector3(0, 0.03, 0))
	add_child(seat)
	var stone := Node3D.new()
	stone.position = at
	stone.rotation.y = -Chapter.roots[i] * PI / 2.0
	add_child(stone)
	_stones.append(stone)
	_shown.append(Chapter.roots[i])
	var slab := Palette.cyl(1.0, 1.06, 0.14, STONE.lerp(Color("a39c8a"), (i * 7 % 5) * 0.2), Vector3(0, 0.09, 0))
	slab.material_override = Motifs.material("plaster", STONE, Color("a7b08a"), 3)
	stone.add_child(slab)
	var pieces: Array[MeshInstance3D] = []
	var knot := Palette.cyl(0.17, 0.23, 0.13, DRY, Vector3(0, 0.2, 0))
	stone.add_child(knot)
	pieces.append(knot)
	for d in 4:
		if Chapter.ROOTS[i] & (1 << d):
			var arm := Palette.cyl(0.10, 0.16, 1.02, DRY, ARMS[d] * 0.56 + Vector3(0, 0.18, 0))
			arm.basis = Basis(Vector3.UP.cross(ARMS[d]), PI / 2.0)
			stone.add_child(arm)
			pieces.append(arm)
	_veins.append(pieces)
	var body := StaticBody3D.new()   # the pointing ray sees it; feet don't (see FactoryView)
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "root:%d" % i)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.1, 0.3, 2.1)
	shape.shape = box
	body.position = at + Vector3(0, 0.12, 0)
	body.add_child(shape)
	add_child(body)


func _vein(points: Array, into: Array[MeshInstance3D]) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var way := (b - a).normalized()
		var piece := Palette.cyl(0.13, 0.13, a.distance_to(b) + 0.12, DRY, (a + b) / 2.0 + Vector3(0, 0.14, 0))
		piece.basis = Basis(Vector3.UP.cross(way).normalized(), Vector3.UP.angle_to(way))
		add_child(piece)
		into.append(piece)


func _make_page() -> void:
	_page = Node3D.new()
	_page.position = Vector3(1.0, 1.6, 0)
	add_child(_page)
	_page.add_child(Palette.box(Vector3(0.42, 0.56, 0.02), Color("fff0c8"), Vector3.ZERO, true))
	for k in 5:
		_page.add_child(Palette.box(Vector3(0.3 - (k % 2) * 0.06, 0.025, 0.03), Color("6b4a3a"), Vector3(0, 0.18 - k * 0.085, 0)))
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "page3")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 3.0, 2.2)
	shape.shape = box
	body.position = Vector3(1.0, 1.5, 0)
	body.add_child(shape)
	add_child(body)


## The root tip in the left flower bed in town, lit from inside.
func _make_sprout() -> void:
	_sprout = Node3D.new()
	_sprout.top_level = true
	add_child(_sprout)
	_sprout.global_position = Town.FLOWER_BEDS[0] + Vector3(0.5, 0, 0.5)
	var last := Vector3(-0.9, -0.2, 0)
	for p: Vector3 in [Vector3(-0.5, 0.45, 0.05), Vector3(0.0, 0.72, 0.0), Vector3(0.45, 0.6, -0.1), Vector3(0.7, 0.85, -0.05)]:
		var way := (p - last).normalized()
		var piece := Palette.cyl(0.06, 0.09, p.distance_to(last) + 0.05, LIT, (p + last) / 2.0, true)
		piece.basis = Basis(Vector3.UP.cross(way).normalized(), Vector3.UP.angle_to(way))
		_sprout.add_child(piece)
		last = p
	for s: float in [-1.0, 1.0]:
		var leaf := Palette.box(Vector3(0.26, 0.02, 0.13), Color("9fd36a"), last + Vector3(0.05, 0.08, s * 0.1))
		leaf.rotation = Vector3(s * 0.5, s * 0.7, 0.4)
		_sprout.add_child(leaf)
	var light := OmniLight3D.new()
	light.light_color = LIT
	light.omni_range = 4.0
	light.light_energy = 1.2
	light.position = Vector3(0, 1.0, 0)
	_sprout.add_child(light)
