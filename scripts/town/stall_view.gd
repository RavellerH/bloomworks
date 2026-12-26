class_name StallView
extends Node3D
## Moira's stall by the gate road (Stall): under its sheet until somebody lifts it, and then whatever has been put
## out, tray by tray, the box for the money, and a lamp that's lit for him in the evening.

const MODELS := "res://assets/sites/%s.glb"
const CARGO := preload("res://scripts/factory/cargo_mesh.gd")
const TRAY := [Vector3(-0.95, 0.99, 0.22), Vector3(-0.33, 0.99, 0.22), Vector3(0.29, 0.99, 0.22), Vector3(-0.95, 1.375, -0.44), Vector3(-0.33, 1.375, -0.44), Vector3(0.29, 1.375, -0.44)]
const HEAP := [Vector3(-0.12, 0, 0.08), Vector3(0.12, 0, 0.08), Vector3(0, 0, -0.08), Vector3(-0.13, 0, -0.09), Vector3(0.13, 0, -0.09), Vector3(0, 0.13, 0.02)]
const BOX := Vector3(0.98, 0.92, 0.24)

var _sheet: Node3D
var _box: Node3D
var _coins: MultiMeshInstance3D
var _lamp: OmniLight3D
var _heaps: Array[MultiMeshInstance3D] = []
var _shown: Array = []
var _time := 0.0


func _ready() -> void:
	add_to_group("stall")
	add_child(_model("stall", Vector3.ZERO))
	_sheet = _model("stall_sheet", Vector3.ZERO)
	add_child(_sheet)
	_box = _model("stall_box", BOX)
	add_child(_box)
	_solid("stall", Vector3(3.1, 0.95, 0.80), Vector3(0, 0.475, 0.10))
	_solid("stall", Vector3(2.9, 1.95, 0.46), Vector3(0, 0.975, -0.48))
	_solid("stall:box", Vector3(0.40, 0.30, 0.34), BOX + Vector3(0, 0.14, 0))
	for at: Vector3 in TRAY:
		var heap := MultiMeshInstance3D.new()
		heap.position = at
		heap.visibility_range_end = 60.0
		add_child(heap)
		_heaps.append(heap)
		_shown.append([])
	_coins = MultiMeshInstance3D.new()
	_coins.position = BOX + Vector3(0, 0.215, 0)
	_coins.multimesh = MultiMesh.new()
	_coins.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var coin := CylinderMesh.new()
	coin.top_radius = 0.034
	coin.bottom_radius = 0.034
	coin.height = 0.009
	coin.radial_segments = 14
	coin.rings = 1
	coin.material = Palette.toon(Color("f0c04a"))
	_coins.multimesh.mesh = coin
	_coins.multimesh.instance_count = 9
	for i in 9:
		_coins.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3([-0.075, 0.0, 0.08][i % 3] + 0.004 * (i / 3), 0.005 + 0.0095 * (i / 3), [0.05, -0.055, 0.04][i % 3])))
	add_child(_coins)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(1.40, 1.87, 0.95)
	_lamp.light_color = Color("ffc477")
	_lamp.light_energy = 1.3
	_lamp.omni_range = 4.5
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 28.0
	_lamp.distance_fade_length = 8.0
	add_child(_lamp)
	Stall.changed.connect(_show)
	Stall.moved.connect(_stand)
	_stand()
	_show()


func _stand() -> void:
	global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Stall.spot)


func _model(name: String, at: Vector3) -> Node3D:
	return ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(Basis(), at), 1, true)


func _solid(what: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta("story", what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	add_child(body)


func _show() -> void:
	var open := Stall.opened()
	if not _sheet.has_meta("going"):
		_sheet.visible = not open
	_box.visible = open
	_coins.visible = open and Stall.box > 0
	_coins.multimesh.visible_instance_count = clampi(ceili(Stall.box / 12.0), 1, 9)
	for i in _heaps.size():
		var tray: Array = Stall.shelf[i]
		if tray == _shown[i]:
			continue
		var more: bool = not tray.is_empty() and (_shown[i].is_empty() or _shown[i][0] != tray[0] or _shown[i][1] < tray[1])
		_shown[i] = tray.duplicate()
		_heaps[i].visible = not tray.is_empty()
		if tray.is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = CARGO.for_item(tray[0], Factory.ITEMS[tray[0]].color)
		many.instance_count = clampi(ceili(tray[1] / 4.0), 1, HEAP.size())
		for k in many.instance_count:
			many.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 2.1 + i).scaled(Vector3.ONE * 0.52), HEAP[k]))
		_heaps[i].multimesh = many
		if more:
			_heaps[i].scale = Vector3.ONE * 0.6
			create_tween().tween_property(_heaps[i], "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The sheet goes up off it by itself, folds twice, and is put away behind.
func lift() -> void:
	_sheet.set_meta("going", true)
	Sound.at("cloth", global_position + Vector3.UP, 0.0)
	var t := create_tween()
	t.tween_property(_sheet, "position", Vector3(0, 1.1, 0.1), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_sheet, "scale", Vector3(1.0, 0.5, 1.0), 0.9)
	t.tween_property(_sheet, "scale", Vector3(0.5, 0.35, 0.8), 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(_sheet, "scale", Vector3(0.22, 0.12, 0.35), 0.45).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_sheet, "position", Vector3(-0.5, 1.5, -1.0), 0.45)
	t.tween_property(_sheet, "position", Vector3(-0.5, 0.52, -1.1), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func(): Sound.at("place", global_position + Vector3.UP, -6.0))


func _process(delta: float) -> void:
	_time -= delta
	if _time > 0.0:
		return
	_time = 0.6
	_lamp.visible = Stall.opened() and (Town.hour() >= 17.0 or Town.hour() < 6.0)
