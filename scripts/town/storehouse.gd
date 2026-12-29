class_name Storehouse
extends Node3D
## The Town Storehouse, outside the wall beside the road: a slate roof over shelves, open towards the meadow. In front
## of it are three hatches that ribbons can lead into. What has come for the load the town is at lies on the shelves.
## Milestones keeps count. The floor is y = 0, and the hatches are ahead, at +Z.

const WIDE := 3.7
const BACK := -2.7
const FRONT := 2.3
const RIDGE := 4.7
const TIMBER := Color("7a563f")
const BOARD := Color("c39a6e")
const SLATE := Color("5f6f9a")
const STONE := Color("b9ab98")
const HATCH := "storehouse_hatch"
const ROOM := 6.6                 # how much round it has to be clear
## The middle one of its hatches: the first place that nothing of hers stands on.
const SITES := [Vector2i(-9, -18), Vector2i(12, -18), Vector2i(-14, -13)]

var main: Node
var site := -1
var _piles: Node3D
var _drawn := ""
var _wait := 0.0


func _ready() -> void:
	Milestones.changed.connect(_stand)
	Milestones.brought.connect(func(_item: String, _n: int) -> void: _wait = minf(_wait, 0.2))
	_stand()


static func middle(k: int) -> Vector3:
	var at := Factory.cell_to_world(SITES[k])
	var top := -INF
	for x: float in [-WIDE, 0.0, WIDE]:
		for z: float in [-6.1, -3.4, 0.0]:
			top = maxf(top, Island.height(at.x + x, at.z + z))
	return Vector3(at.x, top, at.z - 3.4)


## Nothing grows where it may stand.
static func keeps(p: Vector2, margin := 0.0) -> bool:
	return SITES.any(func(c: Vector2i) -> bool: return p.distance_to(Vector2((c.x + 0.5) * Factory.CELL, (c.y + 0.5) * Factory.CELL - 3.0)) < 5.6 + margin or p.distance_to(Vector2((c.x + 0.5) * Factory.CELL, (c.y + 0.5) * Factory.CELL + 3.5)) < 5.0 + margin)   # and in front, where ribbons come in


static func taken(k: int) -> bool:
	var mid := middle(k)
	var on := func(p: Vector3) -> bool: return Vector2(p.x - mid.x, p.z - mid.z).length() < ROOM
	for cell: Vector2i in Factory.machines:
		if Factory.machines[cell].type != HATCH and on.call(Factory.cell_to_world(cell)):
			return true
	for thing: Dictionary in Decor.items.values():
		if on.call(thing.pos):
			return true
	for key: String in Structures.pieces:
		if on.call(Structures.piece_transform(key, 0).origin):
			return true
	return false


## Puts it up where there's room, and sees that its hatches are there.
func _stand() -> void:
	if site < 0 or not _hatched():
		var now := -1
		for k in SITES.size():
			if (Milestones.site < 0 or Milestones.site == k) and not taken(k):
				now = k
				break
		if now < 0 and Milestones.site >= 0:
			now = Milestones.site
		if now != site:
			_clear()
			site = now
			if site >= 0:
				_build()
		if site >= 0:
			if not Milestones.level.is_empty() or not Milestones.stock.is_empty():
				Milestones.site = site
			for x in 3:
				Factory.place(HATCH, SITES[site] + Vector2i(x - 1, 0), 0, position.y)
	_wait = 0.0


func _hatched() -> bool:
	return Factory.machines.get(SITES[site], {}).get("type", "") == HATCH


func _clear() -> void:
	for c in get_children():
		c.queue_free()
	_piles = null
	_drawn = ""
	for cell: Vector2i in Factory.machines.keys():
		if Factory.machines[cell].type == HATCH:
			Factory.remove(cell)


func _build() -> void:
	position = middle(site)
	add_child(GatheringView._joined(_stones() + _frame() + _walls() + _roof()))
	for wall: Array in [[Vector3(WIDE * 2.0, 3.0, 0.2), Vector3(0, 1.5, BACK)], [Vector3(0.2, 3.0, FRONT - BACK - 0.4), Vector3(-WIDE, 1.5, -0.2)], [Vector3(0.2, 3.0, FRONT - BACK - 0.4), Vector3(WIDE, 1.5, -0.2)],
			[Vector3(WIDE * 2.0 + 0.4, 0.3, FRONT - BACK + 0.4), Vector3(0, -0.05, (FRONT + BACK) * 0.5)]]:
		_solid(wall[0], Transform3D(Basis(), wall[1]))
	for s: float in [-1.0, 1.0]:
		var deep := (FRONT - BACK) * 0.5 + 0.5
		var tilt := atan2(RIDGE - 2.95, deep)
		_solid(Vector3(WIDE * 2.0 + 0.9, 0.15, Vector2(deep, RIDGE - 2.95).length()), Transform3D(Basis(Vector3.RIGHT, s * tilt), Vector3(0, (RIDGE + 2.95) * 0.5, (FRONT + BACK) * 0.5 + s * deep * 0.5)))
	_sign()
	for x: float in [-1.85, 1.85]:
		var lamp := DecorView.build_item("pendant")
		lamp.position = Vector3(x, 2.72, 0.6)
		add_child(lamp)
	_piles = Node3D.new()
	add_child(_piles)


func _solid(size: Vector3, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.transform = at
	add_child(body)


# ---- what it's made of ----

static func _stones() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for z: float in [BACK - 0.12, FRONT + 0.12]:
		var x := -WIDE - 0.3
		while x < WIDE + 0.2:
			var one := snappedf(rng.randf_range(0.5, 0.85), 0.05)
			TeaHouse._put(out, Vector3(one - 0.03, 0.34, 0.42), STONE.darkened(rng.randi_range(0, 3) * 0.05), Vector3(minf(x + one * 0.5, WIDE + 0.05), -0.08, z))
			x += one
	for s: float in [-1.0, 1.0]:
		var z := BACK
		while z < FRONT:
			var one := snappedf(rng.randf_range(0.5, 0.85), 0.05)
			TeaHouse._put(out, Vector3(0.42, 0.34, one - 0.03), STONE.darkened(rng.randi_range(0, 3) * 0.05), Vector3(s * (WIDE + 0.12), -0.08, minf(z + one * 0.5, FRONT - 0.2)))
			z += one
	return out


static func _frame() -> Array:
	var out := []
	for k in 20:
		TeaHouse._put(out, Vector3(WIDE * 2.0, 0.07, 0.242), BOARD.darkened([0.06, 0.14, 0.02, 0.10][k * 3 % 4]), Vector3(0, 0.09, BACK + 0.13 + k * 0.25))
	for x: float in [-WIDE, -1.25, 1.25, WIDE]:
		for z: float in [BACK, FRONT]:
			TeaHouse._put(out, Vector3(0.22, 2.75, 0.22), TIMBER, Vector3(x, 1.45, z))
			TeaHouse._put(out, Vector3(0.30, 0.14, 0.30), STONE.darkened(0.1), Vector3(x, 0.16, z))
		for s: float in [-1.0, 1.0]:                                        # braces under the beam in front
			if absf(x + s * 0.6) < WIDE:
				TeaHouse._beam(out, Vector3(x, 2.15, FRONT), Vector3(x + s * 0.6, 2.72, FRONT), 0.10, 0.12, TIMBER.lightened(0.06))
		TeaHouse._put(out, Vector3(0.18, 0.2, FRONT - BACK), TIMBER.darkened(0.06), Vector3(x, 2.88, (FRONT + BACK) * 0.5))
		TeaHouse._put(out, Vector3(0.16, RIDGE - 2.95, 0.16), TIMBER.darkened(0.06), Vector3(x, (RIDGE + 2.85) * 0.5, (FRONT + BACK) * 0.5))
	for z: float in [BACK, FRONT]:
		TeaHouse._put(out, Vector3(WIDE * 2.0 + 0.7, 0.24, 0.24), TIMBER.darkened(0.04), Vector3(0, 2.86, z))
	for x: float in [-1.25, 1.25]:                                          # between the shelves
		TeaHouse._put(out, Vector3(0.10, 1.9, 1.1), BOARD.darkened(0.12), Vector3(x, 1.05, BACK + 0.65))
	for y: float in [1.05, 1.95]:
		for x: float in [-2.45, 0.0, 2.45]:
			TeaHouse._put(out, Vector3(2.4, 0.07, 1.0), BOARD.darkened(0.05), Vector3(x, y, BACK + 0.62))
	return out


static func _walls() -> Array:
	var out := []
	for k in 28:
		var x := -WIDE + 0.13 + k * 0.265
		TeaHouse._put(out, Vector3(0.255, 2.7, 0.08), BOARD.darkened([0.16, 0.24, 0.12, 0.20, 0.27][k * 3 % 5]), Vector3(x, 1.45, BACK))
	for s: float in [-1.0, 1.0]:
		for k in 14:                                                        # boards that end lower and lower towards the front
			var z := BACK + 0.2 + k * 0.265
			TeaHouse._put(out, Vector3(0.08, 2.7 if k < 10 else 1.1, 0.255), BOARD.darkened([0.14, 0.22, 0.10, 0.18][k * 3 % 4]), Vector3(s * WIDE, 1.45 if k < 10 else 0.65, z))
		var mid := (FRONT + BACK) * 0.5
		for k in 17:                                                        # the gable
			var z := mid + (k - 8) * 0.29
			var tall := snappedf((RIDGE - 3.0) * (1.0 - absf(z - mid) / ((FRONT - BACK) * 0.5 + 0.35)), 0.01)
			if tall > 0.06:
				TeaHouse._put(out, Vector3(0.07, tall, 0.28), BOARD.darkened([0.02, 0.10, 0.05][k % 3]), Vector3(s * (WIDE + 0.02), 2.96 + tall * 0.5, z))
	return out


static func _roof() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mid := (FRONT + BACK) * 0.5
	var deep := (FRONT - BACK) * 0.5 + 0.6
	var drop := RIDGE - 2.85
	var tilt := atan2(drop, deep)
	for s: float in [-1.0, 1.0]:
		TeaHouse._block(out, Vector3(WIDE * 2.0 + 0.8, 0.07, Vector2(deep, drop).length()), TIMBER.darkened(0.15), Transform3D(Basis(Vector3.RIGHT, s * tilt), Vector3(0, RIDGE - drop * 0.5, mid + s * deep * 0.5)))
		for row in 10:
			var t := (row + 0.55) / 10.0
			for k in 17:
				var x := (k - 8) * 0.505 + (0.25 if row % 2 else 0.0)
				if absf(x) > WIDE + 0.45:
					continue
				var dye := SLATE.darkened(rng.randi_range(0, 4) * 0.05).lerp(Color("7f8f86"), 0.25 if rng.randf() < 0.12 else 0.0)
				TeaHouse._block(out, Vector3(0.49, 0.05, 0.42), dye, Transform3D(Basis(Vector3.RIGHT, s * (tilt - 0.09)), Vector3(x, RIDGE - drop * t + 0.085, mid + s * deep * t)))
		for x: float in [-WIDE - 0.42, WIDE + 0.42]:                        # barge boards
			TeaHouse._beam(out, Vector3(x, RIDGE + 0.06, mid), Vector3(x, RIDGE - drop - 0.02, mid + s * deep), 0.09, 0.22, TIMBER.lightened(0.10))
	TeaHouse._put(out, Vector3(WIDE * 2.0 + 0.95, 0.13, 0.26), SLATE.darkened(0.25), Vector3(0, RIDGE + 0.12, mid))
	return out


func _sign() -> void:
	var out := []
	TeaHouse._put(out, Vector3(2.5, 0.46, 0.08), Color("4b5f9c"), Vector3(0, 2.46, FRONT + 0.18))
	for y: float in [2.21, 2.71]:
		TeaHouse._put(out, Vector3(2.6, 0.06, 0.12), Color("d9b45c"), Vector3(0, y, FRONT + 0.18))
	add_child(GatheringView._joined(out))
	var words := Label3D.new()
	words.text = "Town Storehouse"
	words.font = UiKit.heading_font()
	words.font_size = 64
	words.outline_size = 0
	words.pixel_size = minf(0.0042, 2.2 / words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	words.modulate = Color("fff1cf")
	words.position = Vector3(0, 2.46, FRONT + 0.228)
	words.visibility_range_end = 60.0
	add_child(words)
	var body := StaticBody3D.new()                                          # anywhere in it, one opens the list
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("story", "store:list")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(WIDE * 2.0 - 0.4, 2.0, 1.2)
	shape.position = Vector3(0, 1.1, BACK + 0.7)
	body.add_child(shape)
	add_child(body)


## One of the hatches: a box of boards on a few flat stones, with brass at its corners and its lid up.
static func hatch() -> Node3D:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in 3:
		for z in 3:
			TeaHouse._put(out, Vector3(0.44, 0.16, 0.44), STONE.darkened(rng.randi_range(0, 4) * 0.045), Vector3((x - 1) * 0.46, 0.06, (z - 1) * 0.46))
	for y in 5:
		var dye := BOARD.darkened([0.12, 0.22, 0.16, 0.26, 0.14][y])
		for z: float in [-0.50, 0.44]:
			if z < 0.0 or y in [0, 4]:
				TeaHouse._put(out, Vector3(1.06, 0.135, 0.06), dye, Vector3(0, 0.22 + y * 0.14, z))
			else:                                                           # a mouth in the front of it
				for s: float in [-1.0, 1.0]:
					TeaHouse._put(out, Vector3(0.17, 0.135, 0.06), dye, Vector3(s * 0.445, 0.22 + y * 0.14, z))
		for s: float in [-1.0, 1.0]:
			TeaHouse._put(out, Vector3(0.06, 0.135, 0.90), dye.darkened(0.04), Vector3(s * 0.50, 0.22 + y * 0.14, -0.03))
	TeaHouse._put(out, Vector3(0.92, 0.04, 0.84), Color("2f2433"), Vector3(0, 0.20, -0.03))
	var brass := Color("c79a4a")
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.52, 0.46]:
			TeaHouse._put(out, Vector3(0.10, 0.74, 0.10), TIMBER, Vector3(s * 0.51, 0.51, z))
			for y: float in [0.24, 0.80]:
				TeaHouse._put(out, Vector3(0.125, 0.07, 0.125), brass, Vector3(s * 0.51, y, z))
		TeaHouse._put(out, Vector3(0.05, 0.50, 0.05), brass, Vector3(s * 0.33, 0.50, 0.475))
	for y: float in [0.29, 0.71]:
		TeaHouse._put(out, Vector3(0.72, 0.05, 0.05), brass, Vector3(0, y, 0.475))
	var lid := Transform3D(Basis(Vector3.RIGHT, -1.05), Vector3(0, 0.90, -0.52))
	for k in 4:
		TeaHouse._block(out, Vector3(0.27, 0.05, 0.92), Color("5b6fae").darkened([0.0, 0.08, 0.03, 0.11][k]), lid * Transform3D(Basis(), Vector3((k - 1.5) * 0.28, 0, 0.46)))
	for z: float in [0.12, 0.80]:
		TeaHouse._block(out, Vector3(1.14, 0.03, 0.07), brass, lid * Transform3D(Basis(), Vector3(0, 0.035, z)))
	var root := Node3D.new()
	root.add_child(GatheringView._joined(out))
	return root


# ---- what has come ----

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or site < 0 or _piles == null:
		return
	_wait = 1.0
	var words := str(Milestones.now(), Milestones.at(Milestones.now()) if Milestones.now() != "" else 0, Milestones.stock)
	if words != _drawn:
		_drawn = words
		_pile()


## A crate or two for each thing that's asked for, and as many of it on the shelves as there's room for.
func _pile() -> void:
	for c in _piles.get_children():
		c.queue_free()
	var id := Milestones.now()
	var cost: Dictionary = Milestones.load_of(id).get("cost", {})
	var k := 0
	for item: String in cost:
		var bay: float = [0.0, -2.45, 2.45][k % 3] if cost.size() != 2 else [-1.225 * 2.0, 2.45][k]
		k += 1
		var share := float(Milestones.stock.get(id, {}).get(item, 0)) / float(cost[item])
		var out := []
		for y: float in [0.13, 1.09, 1.99]:
			for i in 2:
				_crate(out, Vector3(bay + (i - 0.5) * 1.12, y, BACK + 0.66))
		_piles.add_child(GatheringView._joined(out))
		var full := ceili(share * 6.0)
		for n in full:
			var icon := Sprite3D.new()
			icon.texture = UiKit.item_icon(item)
			icon.pixel_size = 0.5 / maxf(icon.texture.get_width(), 1.0)
			icon.position = Vector3(bay + (n % 2 - 0.5) * 1.12, [0.13, 1.09, 1.99][n / 2] + 0.56, BACK + 0.72)
			icon.shaded = true
			icon.visibility_range_end = 40.0
			_piles.add_child(icon)


static func _crate(out: Array, at: Vector3) -> void:
	for y in 3:
		for z: float in [-0.33, 0.33]:
			TeaHouse._put(out, Vector3(0.9, 0.10, 0.04), BOARD.lightened(0.08).darkened(0.05 * y), at + Vector3(0, 0.06 + y * 0.125, z))
		for x: float in [-0.44, 0.44]:
			TeaHouse._put(out, Vector3(0.04, 0.10, 0.62), BOARD.lightened(0.04).darkened(0.05 * y), at + Vector3(x, 0.06 + y * 0.125, 0))


static func hint() -> String:
	var id := Milestones.now()
	if id == "":
		return "The Town Storehouse. Nothing's needed just now"
	return "E  See what the town needs  ·  %s" % Milestones.ALL[id].levels[Milestones.at(id)].name
