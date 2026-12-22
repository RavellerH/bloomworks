class_name LetterBox
extends Node3D
## The mailbox by the workshop path. When a letter is waiting (letters.gd) an envelope glows in it.

const AT := Vector3(4.2, 0, 9.4)

var _envelope: Node3D


func _ready() -> void:
	position = Vector3(AT.x, Island.height(AT.x, AT.z), AT.z)
	rotation.y = -0.5
	add_child(DecorView.build_item("mailbox"))
	_envelope = Node3D.new()
	_envelope.position = Vector3(0, 1.52, 0)
	add_child(_envelope)
	_envelope.add_child(Palette.box(Vector3(0.34, 0.23, 0.02), Color("fff6e0"), Vector3.ZERO, true))
	for s: float in [-1.0, 1.0]:
		var flap := Palette.box(Vector3(0.21, 0.012, 0.026), Color("d9b98a"), Vector3(s * 0.082, 0.045, 0))
		flap.rotation.z = s * 0.62
		_envelope.add_child(flap)
	_envelope.add_child(Palette.cyl(0.032, 0.032, 0.035, Color("c8503f"), Vector3(0, -0.005, 0)))
	_envelope.get_child(-1).rotation.x = PI / 2.0
	var body := StaticBody3D.new()
	body.set_meta("story", "letterbox")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.45, 1.5, 0.6)
	shape.position.y = 0.75
	body.add_child(shape)
	add_child(body)
	Letters.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_envelope.visible = Letters.waiting >= 0


func _process(_delta: float) -> void:
	if _envelope.visible:
		var t := Time.get_ticks_msec() * 0.001
		_envelope.position.y = 1.52 + sin(t * 2.0) * 0.05
		_envelope.rotation.y = sin(t * 0.9) * 0.5
