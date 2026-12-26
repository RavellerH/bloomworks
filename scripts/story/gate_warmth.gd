class_name GateWarmth
extends Node3D
## What the Moon Gate has of its own again, for the warmth that's poured into it: lamps, water, banners,
## towers and a star. And a stone by the walk that says how much there has been, and what is next.

const MODELS := "res://assets/sites/%s.glb"

var _parts: Array[Array] = [[], [], [], [], []]
var _heart: Node3D
var _count: Label3D
var _next: Label3D
var _bar: MeshInstance3D
var _shown := 0.0
var _drawn := -1
var _told := {}                    # cell -> [Label3D, how much, how long it stays]


func _ready() -> void:
	_stand("gate_arch", Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(3.9, 9.0, 4.0), Vector3(s * 11.3, 4.5, 0))
		_solid(Vector3(3.7, 15.0, 3.7), Vector3(s * 14.6, 7.5, -0.6))
		_solid(Vector3(3.6, 0.8, 3.6), Vector3(s * 7.6, 0.4, 5.6))
	_stand("gate_basins", Vector3.ZERO).find_child("Glow", true, false).visible = false
	_parts[0] = [_stand("gate_lights", Vector3.ZERO), _stand("gate_lamps", Vector3.ZERO)]
	var water := _stand("gate_basins", Vector3.ZERO)
	water.find_child("Paint", true, false).visible = false
	_parts[1] = [water, _stand("gate_crystals", Vector3.ZERO)]
	for s: float in [-1.0, 1.0]:
		for z: float in [13.5, -8.5]:
			var pole := Node3D.new()
			pole.position = Vector3(s * 10.6, 0, z)
			add_child(pole)
			pole.add_child(Palette.cyl(0.5, 0.6, 0.35, Color("8d86a3"), Vector3(0, 0.17, 0)))
			pole.add_child(Palette.cyl(0.07, 0.11, 6.6, Color("e6bd62"), Vector3(0, 3.4, -0.12)))
			_parts[2].append(pole)
			_parts[2].append(_stand("gate_banner", Vector3(s * 10.6, 6.2, z)))
	_parts[3] = [_stand("gate_turrets", Vector3.ZERO)]
	for s: float in [-1.0, 1.0]:
		for spot: Array in [[Vector3(3.0, 11.0, 3.0), Vector3(s * 14.4, 5.5, 5.6)], [Vector3(3.0, 13.0, 3.0), Vector3(s * 14.4, 6.5, -6.6)]]:
			_parts[3].append(_solid(spot[0], spot[1]))
	_heart = _stand("gate_heart", Vector3(0, 21.6, 0))
	_heart.position = Vector3(0, 25.8, 0)
	_heart.scale = Vector3.ONE * 1.5
	_parts[4] = [_heart]
	for lamp: Array in [[0, Color("ffd48a"), Vector3(0, 3.4, 11.0), 13.0, 1.6], [1, Color("8fd0ff"), Vector3(-7.6, 2.4, 5.6), 9.0, 1.4], [1, Color("8fd0ff"), Vector3(7.6, 2.4, 5.6), 9.0, 1.4], [4, Color("bfe6ff"), Vector3(0, 25.8, 0), 30.0, 2.4]]:
		var light := OmniLight3D.new()
		light.light_color = lamp[1]
		light.position = lamp[2]
		light.omni_range = lamp[3]
		light.light_energy = lamp[4]
		light.distance_fade_enabled = true
		light.distance_fade_begin = 90.0
		add_child(light)
		_parts[lamp[0]].append(light)
	_stone()
	Solid.each(self, func(_x: float, _z: float) -> float: return 0.0)
	Warmth.warmed.connect(_tell)
	Warmth.risen.connect(_on_risen)
	StoryState.changed.connect(_refresh)
	_refresh()


func _stand(what: String, at: Vector3, yaw := 0.0) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % what) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1, true)
	add_child(node)
	return node


func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body


## By the walk, on the right as you come: a slab, the number, a line that fills, and what comes next.
func _stone() -> void:
	var at := Node3D.new()
	at.position = Vector3(5.6, 0, 13.0)
	at.rotation.y = -0.35
	add_child(at)
	at.add_child(Palette.box(Vector3(2.5, 0.3, 0.8), Color("8d86a3"), Vector3(0, 0.15, 0)))
	at.add_child(Palette.box(Vector3(2.2, 1.7, 0.36), Color("cfc8dc"), Vector3(0, 1.1, 0)))
	at.add_child(Palette.box(Vector3(2.4, 0.16, 0.5), Color("e6bd62"), Vector3(0, 2.0, 0)))
	at.add_child(Palette.box(Vector3(1.8, 0.10, 0.03), Color("4c4668"), Vector3(0, 0.98, 0.19)))
	_bar = Palette.box(Vector3(1.0, 0.07, 0.03), Color("ffd98a"), Vector3.ZERO, true)
	at.add_child(_bar)
	_bar.position = Vector3(0, 0.98, 0.21)
	var title := _words(at, Vector3(0, 1.74, 0.20), 34, Color("4c4668"))
	title.text = "Warmth given"
	_count = _words(at, Vector3(0, 1.38, 0.20), 78, Color("8a5a1c"))
	_next = _words(at, Vector3(0, 0.66, 0.20), 27, Color("4c4668"))
	_next.width = 720.0
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var body := _solid(Vector3(2.4, 2.1, 0.7), at.position + Vector3(0, 1.05, 0))
	body.rotation.y = at.rotation.y


func _words(parent: Node3D, at: Vector3, size: int, dye: Color) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.pixel_size = 0.0028
	l.modulate = dye
	l.outline_size = 0
	l.position = at
	l.visibility_range_end = 45.0
	parent.add_child(l)
	return l


func _refresh() -> void:
	var open := StoryState.has_flag("gate_open")
	var n := Warmth.stage() if open else 0
	if n == _drawn:
		return
	_drawn = n
	for i in _parts.size():
		for part: Node3D in _parts[i]:
			part.visible = i < n
			if part is StaticBody3D:
				part.collision_layer = 1 if i < n else 0


func _on_risen(n: int) -> void:
	if n == 0:
		_shown = Warmth.total
		_count.text = ""
	_refresh()
	if n > 0:
		for part: Node3D in _parts[n - 1]:
			if part is StaticBody3D or part is Light3D:
				continue
			var whole := part.scale
			part.scale = whole * Vector3(1.0, 0.02, 1.0)
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(part, "scale", whole, 2.4)


func _tell(cell: Vector2i, amount: float) -> void:
	if not _told.has(cell):
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 44
		l.pixel_size = 0.006
		l.modulate = Color("ffe2a0")
		l.outline_modulate = Color("5a3d1c")
		l.visibility_range_end = 40.0
		add_child(l)
		l.global_position = Factory.cell_to_world(cell) + Vector3(0, 1.9, 0)
		_told[cell] = [l, 0.0, 0.0]
	_told[cell][1] += amount
	_told[cell][2] = 1.6
	_told[cell][0].text = "+%s" % Warmth.written(maxf(_told[cell][1], 1.0))


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _heart.visible:
		_heart.rotation.y = t * 0.4
		_heart.position.y = 25.8 + sin(t * 0.8) * 0.35
	for cell: Vector2i in _told.keys():
		var one: Array = _told[cell]
		one[2] -= delta
		one[0].modulate.a = clampf(one[2] * 1.6, 0.0, 1.0)
		one[0].outline_modulate.a = one[0].modulate.a
		if one[2] <= 0.0:
			one[0].queue_free()
			_told.erase(cell)
	if absf(_shown - Warmth.total) > 0.01 or _count.text == "":
		_shown = move_toward(_shown, Warmth.total, maxf(absf(Warmth.total - _shown) * 3.0, 4.0) * delta)
		_count.text = Warmth.written(roundf(_shown))
		var way := Warmth.toward()
		var k := 1.0 if way.is_empty() else clampf((_shown - way[0]) / (way[1] - way[0]), 0.004, 1.0)
		_bar.scale.x = 1.76 * k
		_bar.position.x = -0.88 + 0.88 * k
		_next.text = "It is as bright as it was in the drawings" if way.is_empty() else "%s, at %s" % [Warmth.STAGES[Warmth.stage()][1], Warmth.written(way[1])]
