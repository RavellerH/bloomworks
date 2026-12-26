class_name PageTurn
extends Control
## The paper of the journal in motion: its cover coming open, and a leaf going over. It lies on top of the book and
## shows what was on the pages a moment ago (a picture of them) while the new ones are already there underneath.

signal landed

const STRIPS := 22
const LEAF := Color("fbf0d9")

var book := Vector2(1240, 740)
var cover := Color("5b3f78")
var _old: Texture2D          # the open book as it was, or nothing for the cover
var _way := 1.0              # 1: over to the left, as one reads; -1: back again
var _t := 1.0
var _tween: Tween
var _motes: Array = []       # [where, which way, how old]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = book


func turning() -> bool:
	return _t < 1.0


func turn(old: Texture2D, way: float, seconds := 0.52) -> void:
	_old = old
	_way = way
	_t = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_t", 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_land)


func stop() -> void:
	if _tween:
		_tween.kill()
	_t = 1.0
	_old = null
	_motes.clear()
	queue_redraw()


func _land() -> void:
	_old = null
	for i in 12:
		_motes.append([Vector2(book.x * 0.5 + randf_range(-30, 30), randf_range(60, book.y - 80)), Vector2(-_way * randf_range(20, 90), randf_range(-34, -8)), randf_range(-0.2, 0.1)])
	landed.emit()


func _process(delta: float) -> void:
	if _motes.is_empty() and _t >= 1.0:
		return
	for m: Array in _motes:
		m[2] += delta
		m[0] += m[1] * delta
	_motes = _motes.filter(func(m: Array) -> bool: return m[2] < 1.4)
	queue_redraw()


func _draw() -> void:
	for m: Array in _motes:
		if m[2] > 0.0:
			UiKit.star(self, m[0], 5.0, Color(UiKit.GOLD, 0.7 * sin(PI * m[2] / 1.4)))
	if _t >= 1.0:
		return
	var spine := book.x / 2.0
	var wide := spine - 24.0
	var top := 18.0
	var foot := book.y - 24.0
	if _old == null:          # the cover is larger than the leaves
		wide = spine
		top = 0.0
		foot = book.y
	else:                     # the page that it is on its way to is still the old one
		var from := 24.0 if _way > 0.0 else spine
		draw_texture_rect_region(_old, Rect2(from, top, wide, foot - top), _part(from, wide, top, foot))
	var bent := sin(PI * _t)
	var x := 0.0
	var z := 0.0
	var each := wide / STRIPS
	var mid := book.y / 2.0
	var shade_to := spine + _way * wide * (0.35 + 0.65 * absf(cos(PI * _t)))
	draw_polygon(PackedVector2Array([Vector2(spine, top), Vector2(shade_to, top), Vector2(shade_to, foot), Vector2(spine, foot)]), PackedColorArray([Color(0.2, 0.1, 0.1, 0.34 * bent), Color(0.2, 0.1, 0.1, 0.0), Color(0.2, 0.1, 0.1, 0.0), Color(0.2, 0.1, 0.1, 0.34 * bent)]))
	if _t > 0.5:
		var reach := spine - _way * wide * absf(cos(PI * _t)) * 1.12
		draw_polygon(PackedVector2Array([Vector2(spine, top), Vector2(reach, top), Vector2(reach, foot), Vector2(spine, foot)]), PackedColorArray([Color(0.2, 0.1, 0.1, 0.30 * bent), Color(0.2, 0.1, 0.1, 0.0), Color(0.2, 0.1, 0.1, 0.0), Color(0.2, 0.1, 0.1, 0.30 * bent)]))
	for i in STRIPS:
		var s := (i + 0.5) / STRIPS
		var a := clampf(PI * _t + bent * (0.95 if _old else 0.12) * (s - 0.35), 0.0, PI)
		var x2 := x + cos(a) * each
		var z2 := z + sin(a) * each
		var points := PackedVector2Array()
		for corner: Array in [[x, z, top], [x2, z2, top], [x2, z2, foot], [x, z, foot]]:
			var near: float = 1.0 + corner[1] / 2600.0
			points.append(Vector2(spine + _way * corner[0] * near, mid + (corner[2] - mid) * near - corner[1] * 0.03))
		var lit := 1.0 - 0.26 * sin(a)
		if cos(a) > 0.0 and _old:
			var u := spine + _way * i * each
			var u2 := spine + _way * (i + 1) * each
			var h := float(book.y)
			draw_polygon(points, PackedColorArray([Color(lit, lit, lit)]), PackedVector2Array([Vector2(u / book.x, top / h), Vector2(u2 / book.x, top / h), Vector2(u2 / book.x, foot / h), Vector2(u / book.x, foot / h)]), _old)
		else:
			var tint := LEAF if _old or cos(a) <= 0.0 else cover
			if cos(a) <= 0.0 and i < 2:
				tint = tint.darkened(0.12)
			tint = Color(tint.r * lit, tint.g * lit, tint.b * lit)
			draw_polygon(points, PackedColorArray([tint]))
			if _old == null and cos(a) > 0.0:
				draw_line(points[0].lerp(points[3], 0.02), points[1].lerp(points[2], 0.02), Color(UiKit.GOLD, 0.8), 2.0, true)
				draw_line(points[0].lerp(points[3], 0.98), points[1].lerp(points[2], 0.98), Color(UiKit.GOLD, 0.8), 2.0, true)
				if i == STRIPS / 2:
					var c := (points[0] + points[2]) / 2.0
					for ring: float in [118.0, 104.0]:
						var round_it := PackedVector2Array()
						for k in 41:
							round_it.append(c + Vector2(cos(k * TAU / 40.0) * ring * cos(a), sin(k * TAU / 40.0) * ring))
						_later.append(round_it)
		x = x2
		z = z2
	for line in _later:
		draw_polyline(line, UiKit.GOLD, 2.5, true)
	if not _later.is_empty() and cos(PI * _t) > 0.3:
		var middle := Vector2.ZERO
		for p in _later[0]:
			middle += p / _later[0].size()
		UiKit.star(self, middle, 62.0 * cos(PI * _t), UiKit.GOLD)
	_later.clear()


var _later: Array[PackedVector2Array] = []


## A piece of the book, in its picture.
func _part(from: float, wide: float, top: float, foot: float) -> Rect2:
	var k := _old.get_size() / book
	return Rect2(Vector2(from, top) * k, Vector2(wide, foot - top) * k)
