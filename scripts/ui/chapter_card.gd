class_name ChapterCard
extends CanvasLayer
## Says that a chapter is over, and which one: over the last picture of its scene, or over the game if that was
## skipped. A vine grows round the place and flowers open on it while a pen of light writes the words.

const STAYS := 8.2
const FADES := 0.9
const TALL := 900.0
const MIDDLE := Vector2(800, 292)
const COMPLETE := 16         # in PenLines, after eight names and eight numbers
const NAME_WIDE := 1010.0

static var _made := {}
var _field: Control
var _garland: Control
var _lines: Array = []       # [rect, which line, from, to, scale]
var _pen: CPUParticles2D
var _tip: TextureRect
var _petals: CPUParticles2D
var _things: Array = []      # [texture, place, angle, size, when it opens, sway]
var _vines: Array[PackedVector2Array] = []
var _at := 0.0
var _rung := false


static func show_over(tree: SceneTree, chapter: int) -> void:
	var card := ChapterCard.new()
	card.layer = 41
	tree.root.add_child(card)
	card._write(chapter)


static func _art(what: String) -> Texture2D:
	return load("res://assets/ui/bloom/%s.png" % what)


## One that is shown a good deal smaller than it was painted.
static func _flower(what: String) -> Texture2D:
	if not _made.has(what):
		var image := _art(what).get_image()
		image.generate_mipmaps()
		_made[what] = ImageTexture.create_from_image(image)
	return _made[what]


func _write(chapter: int) -> void:
	_field = Control.new()
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.modulate.a = 0.0
	add_child(_field)
	var veil := _glow(MIDDLE + Vector2(0, 14), Vector2(1900, 760), Color(0.10, 0.05, 0.18, 0.62))
	_field.add_child(veil)
	_garland = Control.new()
	_garland.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garland.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_garland.draw.connect(_draw_garland)
	_field.add_child(_garland)
	var wide := _art("line_%d" % chapter).get_width()
	var size := minf(0.92, NAME_WIDE / wide)
	_grow(maxf(wide * size * 0.5, 330.0), chapter)
	_add_line(8 + chapter, MIDDLE.y - 124.0, 0.58, 0.7, 1.7)
	_add_line(chapter, MIDDLE.y, size, 1.8, 4.0)
	_add_line(COMPLETE, MIDDLE.y + 124.0, 0.66, 4.2, 5.2)
	_pen = _sparks(40, 0.9, 0.10, 0.34)
	_pen.direction = Vector2(0, 1)
	_pen.spread = 70.0
	_pen.initial_velocity_min = 8.0
	_pen.initial_velocity_max = 46.0
	_pen.gravity = Vector2(0, 40)
	_field.add_child(_pen)
	_tip = _glow(Vector2.ZERO, Vector2(90, 90), Color(1.0, 0.88, 0.55, 0.9), _art("star"))
	_tip.material = _pen.material
	_field.add_child(_tip)
	var stars := _sparks(26, 2.2, 0.12, 0.42)
	stars.position = MIDDLE
	stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	stars.emission_rect_extents = Vector2(720, 210)
	stars.gravity = Vector2(0, -6)
	stars.emitting = true
	_field.add_child(stars)
	_petals = CPUParticles2D.new()
	_petals.texture = _flower("petal")
	_petals.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_petals.amount = 46
	_petals.lifetime = 6.0
	_petals.preprocess = 0.6
	_petals.position = Vector2(MIDDLE.x, -60)
	_petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_petals.emission_rect_extents = Vector2(1000, 30)
	_petals.direction = Vector2(0.35, 1)
	_petals.spread = 16.0
	_petals.gravity = Vector2(5, 14)
	_petals.initial_velocity_min = 55.0
	_petals.initial_velocity_max = 125.0
	_petals.angle_max = 360.0
	_petals.angular_velocity_min = -90.0
	_petals.angular_velocity_max = 90.0
	_petals.scale_amount_min = 0.13
	_petals.scale_amount_max = 0.36
	_petals.color = Color(1, 1, 1, 0.92)
	_field.add_child(_petals)


func _glow(middle: Vector2, size: Vector2, tint: Color, picture: Texture2D = null) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = picture if picture else _art("glow")
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.size = size
	rect.position = middle - size / 2.0
	rect.modulate = tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _sparks(many: int, life: float, least: float, most: float) -> CPUParticles2D:
	var out := CPUParticles2D.new()
	out.texture = _art("star")
	out.amount = many
	out.lifetime = life
	out.emitting = false
	out.local_coords = false
	out.scale_amount_min = least
	out.scale_amount_max = most
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.0))
	grow.add_point(Vector2(0.3, 1.0))
	grow.add_point(Vector2(1, 0.0))
	out.scale_amount_curve = grow
	out.color = Color(1.0, 0.90, 0.66)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	out.material = add
	return out


func _add_line(which: int, y: float, size: float, from: float, to: float) -> void:
	var rect := TextureRect.new()
	rect.texture = _art("line_%d" % which)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.scale = Vector2.ONE * size
	rect.position = Vector2(MIDDLE.x, y) - rect.texture.get_size() * size * 0.5
	var ink := ShaderMaterial.new()
	ink.shader = load("res://scripts/ui/pen_line.gdshader")
	if which >= 8:
		ink.set_shader_parameter("top", Color("fff0c4"))
		ink.set_shader_parameter("foot", Color("ffc98e"))
	rect.material = ink
	_field.add_child(rect)
	_lines.append([rect, which, from, to, size])


## Two vines from the sides, each running over the words and under them, fullest where they start.
func _grow(half: float, chapter: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + chapter
	var flowers := ["blossom", "rose", "white", "lilac", "peach", "blossom"]
	for side: float in [-1.0, 1.0]:
		for up: float in [-1.0, 1.0]:
			var way := PackedVector2Array()
			for k in 41:
				var u := k / 40.0
				var a := u * 1.22 if up > 0.0 else u * 1.05
				way.append(MIDDLE + Vector2(side * cos(a) * (half + 120.0), up * sin(a) * (178.0 if up > 0.0 else 172.0) + sin(u * 9.0) * 7.0))
			_vines.append(way)
			for k in 20:
				var u := (k + 0.6) / 20.0
				var at := way[int(u * 40.0)]
				var ahead := (way[mini(int(u * 40.0) + 1, 40)] - way[maxi(int(u * 40.0) - 1, 0)]).angle()
				var lean := (1.0 if k % 2 else -1.0) * rng.randf_range(0.5, 1.1)
				var long := lerpf(84.0, 42.0, u) * rng.randf_range(0.85, 1.15)
				_things.append([_flower("leaf" if rng.randf() < 0.6 else "leaf_blue"), at + Vector2.from_angle(ahead + lean) * long * 0.45, ahead + lean, long, 0.3 + u * 1.7, rng.randf() * TAU])
			for k in 13:
				var u := (k + 0.3) / 13.0
				var at := way[int(u * 40.0)] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6.0, 24.0) * (1.25 - u)
				_things.append([_flower(flowers[(k + chapter + (2 if up > 0.0 else 0)) % flowers.size()]), at, rng.randf() * TAU, lerpf(96.0, 36.0, u) * rng.randf_range(0.88, 1.12), 0.55 + u * 2.1, rng.randf() * TAU])
		var heart := MIDDLE + Vector2(side * (half + 124.0), 0)
		for big: Array in [["blossom", Vector2(34, 104), 70.0], ["peach", Vector2(18, -112), 74.0], ["white", Vector2(62, -14), 78.0], ["lilac", Vector2(-10, 78), 80.0], ["lilac", Vector2(20, -62), 82.0], ["white", Vector2(26, 58), 80.0], ["peach", Vector2(-34, 34), 96.0], ["blossom", Vector2(-30, -40), 92.0], ["rose", Vector2(4, 0), 150.0]]:
			_things.append([_flower(big[0]), heart + Vector2(big[1].x * side, big[1].y), rng.randf() * TAU, big[2], 0.35 + rng.randf() * 0.5, rng.randf() * TAU])


func _draw_garland() -> void:
	for way in _vines:
		var n := int(clampf(smoothstep(0.1, 2.3, _at), 0.0, 1.0) * way.size())
		if n > 1:
			_garland.draw_polyline(way.slice(0, n), Color(0.16, 0.24, 0.20, 0.8), 5.0, true)
			_garland.draw_polyline(way.slice(0, n), Color("8fb884"), 2.4, true)
	for one: Array in _things:
		var open := clampf((_at - one[4]) / 0.9, 0.0, 1.0)
		if open <= 0.0:
			continue
		var size: float = one[3] * (1.0 + 2.2 * pow(open - 1.0, 3.0) + 1.2 * pow(open - 1.0, 2.0))
		var turn: float = one[2] + (1.0 - open) * -1.1 * signf(one[5] - PI) + sin(_at * 1.2 + one[5]) * 0.045
		var half := Vector2.ONE * size * 0.5
		_garland.draw_set_transform(one[1] + Vector2(2, 5), turn)
		_garland.draw_texture_rect(one[0], Rect2(-half, half * 2.0), false, Color(0.10, 0.04, 0.16, 0.34 * open))
		_garland.draw_set_transform(one[1], turn)
		_garland.draw_texture_rect(one[0], Rect2(-half, half * 2.0), false, Color(1, 1, 1, minf(open * 2.0, 1.0)))
	_garland.draw_set_transform(Vector2.ZERO)


func _process(delta: float) -> void:
	_at += delta
	if _at >= STAYS:
		queue_free()
		return
	var view := _field.get_viewport_rect().size
	_field.scale = Vector2.ONE * minf(view.y / TALL, view.x / 1440.0)
	_field.position = Vector2(view.x / 2.0 - MIDDLE.x * _field.scale.x, view.y * 0.085)
	_field.modulate.a = smoothstep(0.0, 0.5, _at) * (1.0 - smoothstep(STAYS - FADES, STAYS, _at))
	_garland.queue_redraw()
	var writing := false
	for line: Array in _lines:
		var done := clampf((_at - line[2]) / (line[3] - line[2]), 0.0, 1.0)
		line[0].material.set_shader_parameter("now", done + maxf(_at - line[3], 0.0) if _at >= line[2] else -1.0)
		line[0].material.set_shader_parameter("shine", (_at - 5.3) * 1.1 - 0.1)
		if done > 0.0 and done < 1.0:
			writing = true
			var way: Array = PenLines.WAYS[line[1]]
			var k := done * (way.size() / 2 - 1)
			var i := int(k) * 2
			var a := Vector2(way[i], way[i + 1])
			var b := Vector2(way[mini(i + 2, way.size() - 2)], way[mini(i + 3, way.size() - 1)])
			_pen.position = line[0].position + a.lerp(b, k - int(k)) * float(line[4])
			_tip.position = _pen.position - _tip.size / 2.0
	_pen.emitting = writing
	_tip.modulate.a = move_toward(_tip.modulate.a, 0.95 if writing else 0.0, delta * 5.0)
	if not _rung and _at >= 5.2:
		_rung = true
		Sound.play("tender", -9.0)
