class_name HomePlot
extends Node3D
## The bit of ground between the meadow and the lake that came with the workshop: level, with a fence
## round it and her name on the gate. A house goes here; machines don't (see Factory.can_place).

const STEP := 2.0            # a panel of the fence
const GATE := 3              # panels left out for the way in

var _name: Label3D


func _ready() -> void:
	var site: Array = Island.PEAK_SITES.home
	var middle: Vector2 = site[0]
	var r: float = site[1] - 0.8
	var way := atan2(-middle.y, -middle.x)       # the gate looks toward the workshop
	var n := int(TAU * r / STEP)
	for i in n:
		if absf(i - n / 2.0) > n / 2.0 - GATE / 2.0:
			continue
		var a := way + TAU * i / n
		var p := middle + Vector2.from_angle(a) * r
		var panel := DecorView.build_item("fence")
		panel.position = Vector3(p.x, site[2], p.y)
		panel.rotation.y = -a + PI / 2.0
		panel.scale.x = TAU * r / n / STEP
		add_child(panel)
		var body := StaticBody3D.new()
		body.position = panel.position
		body.rotation.y = panel.rotation.y
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(STEP * 1.04, 1.0, 0.14)
		shape.position.y = 0.5
		body.add_child(shape)
		add_child(body)
	var side := Vector2.from_angle(way + PI / 2.0)
	var gate := middle + Vector2.from_angle(way) * r
	for s: float in [-1.0, 1.0]:
		var lamp := DecorView.build_item("garden_lamp")
		var p := gate + side * s * (STEP * GATE / 2.0 + 0.15)
		lamp.position = Vector3(p.x, site[2], p.y)
		add_child(lamp)
	var sign := Node3D.new()
	var at := gate + side * (STEP * GATE / 2.0 + 1.6) + Vector2.from_angle(way) * 0.7
	sign.position = Vector3(at.x, Island.height(at.x, at.y), at.y)
	sign.rotation.y = -way + PI / 2.0
	add_child(sign)
	for s: float in [-0.62, 0.62]:
		sign.add_child(Palette.cyl(0.05, 0.06, 1.45, Color("8a5a3c"), Vector3(s, 0.72, 0)))
	sign.add_child(Palette.box(Vector3(1.7, 0.62, 0.07), Color("c98b5a"), Vector3(0, 1.18, 0)))
	sign.add_child(Palette.box(Vector3(1.56, 0.48, 0.09), Color("fbeed2"), Vector3(0, 1.18, 0)))
	_name = Label3D.new()
	_name.font = UiKit.hand_font()
	_name.font_size = 64
	_name.pixel_size = 0.0034
	_name.modulate = Color("6b4a3e")
	_name.outline_size = 0
	_name.width = 430.0
	_name.position = Vector3(0, 1.18, 0.052)
	sign.add_child(_name)
	_process(0.0)


func _process(_delta: float) -> void:
	var text := "%s's home" % StoryState.witch_name if StoryState.witch_name != "" else "Room for a home"
	if _name.text != text:
		_name.text = text


## The plot lay 0.4 m higher once: what stood on it in an older save comes down with it.
static func settle(decor: Dictionary) -> void:
	for id in decor.get("items", {}):
		var pos: Array = decor.items[id].pos
		if has(Vector2(pos[0], pos[2])) and pos[1] < 5.9:
			pos[1] -= 0.4


static func has(p: Vector2, margin := 0.0) -> bool:
	return p.distance_to(Island.PEAK_SITES.home[0]) < float(Island.PEAK_SITES.home[1]) + margin
