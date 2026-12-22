class_name Motifs
extends RefCounted
## Two-colour patterns for painted pieces (wallpaper, wall cladding, floors, roofs), drawn in code.
## Each pattern is a small tileable mask: red = how much accent colour, green = shading.

const SIZE := 128
const SHADER := preload("res://scripts/build/motif.gdshader")
const GROUPS := [
	["Wallpaper", [["stripes", "Stripes"], ["dashed", "Dashed stripes"], ["dots", "Dots"], ["diamond", "Diamonds"], ["ogee", "Ogee"], ["flowers", "Little flowers"], ["check", "Check"]]],
	["Wall", [["planks", "Wood planks"], ["plaster", "Plaster"], ["brick", "Brick"], ["halftimber", "Half-timber"]]],
	["Floor", [["boards", "Floorboards"], ["herringbone", "Herringbone"], ["tiles", "Big tiles"], ["cobble", "Cobble"], ["parquet", "Parquet"]]],
	["Roof", [["shingle", "Shingles"], ["rooftile", "Clay tiles"], ["tin", "Corrugated tin"]]],
]
## Metres one repeat covers; everything else repeats every metre.
const PERIOD := {"halftimber": 2.0}

static var _textures := {}
static var _materials := {}
static var _noise: Image


static func display_name(id: String) -> String:
	for group in GROUPS:
		for m in group[1]:
			if m[0] == id:
				return m[1]
	return ""


static func material(id: String, base: Color, accent: Color, mode := 0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [id, base.to_html(false), accent.to_html(false), mode]
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask", texture(id))
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("accent_color", accent)
	mat.set_shader_parameter("scale", 1.0 / PERIOD.get(id, 1.0))
	mat.set_shader_parameter("mode", mode)
	_materials[key] = mat
	return mat


static func texture(id: String) -> ImageTexture:
	if not _textures.has(id):
		var kept: Image = Baked.part("motif_" + id)
		if kept != null:
			_textures[id] = ImageTexture.create_from_image(kept)
			return _textures[id]
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
		for x in SIZE:
			for y in SIZE:
				var m := _sample(id, (x + 0.5) / SIZE, (y + 0.5) / SIZE, x, y)
				img.set_pixel(x, y, Color(clampf(m.x, 0.0, 1.0), clampf(m.y, 0.0, 1.0), 0.0))
		img.generate_mipmaps()
		Baked.keep("motif_" + id, img)
		_textures[id] = ImageTexture.create_from_image(img)
	return _textures[id]


static func _h(a: int, b: int) -> float:
	return float(hash(Vector2i(a, b)) % 1000) / 999.0


static func _n(x: int, y: int) -> float:
	if _noise == null:
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.035
		_noise = noise.get_seamless_image(SIZE, SIZE)
	return _noise.get_pixel(x, y).r


## (accent, shade) at u, v in one repeat.
static func _sample(id: String, u: float, v: float, x: int, y: int) -> Vector2:
	match id:
		"stripes":
			return Vector2(1.0 if fposmod(u * 4.0, 1.0) < 0.32 else 0.0, 1.0)
		"dashed":
			var on := absf(fposmod(u * 4.0, 1.0) - 0.5) < 0.05 and fposmod(v * 8.0, 1.0) < 0.6
			return Vector2(1.0 if on else 0.0, 1.0)
		"dots":
			var row := floori(v * 4.0)
			var p := Vector2(fposmod(u * 4.0 + 0.5 * (row % 2), 1.0) - 0.5, fposmod(v * 4.0, 1.0) - 0.5)
			return Vector2(1.0 if p.length() < 0.14 else 0.0, 1.0)
		"diamond":
			var a := fposmod((u + v) * 3.0, 1.0)
			var b := fposmod((u - v) * 3.0, 1.0)
			var line := minf(minf(a, 1.0 - a), minf(b, 1.0 - b)) < 0.035
			var heart := absf(a - 0.5) + absf(b - 0.5) < 0.09
			return Vector2(1.0 if line or heart else 0.0, 1.0)
		"ogee":
			var cx := fposmod(u * 3.0, 1.0) - 0.5
			var s := 0.22 * sin(v * TAU * 2.0)
			var line := minf(absf(cx - s), absf(cx + s)) < 0.028
			var bud := Vector2(cx, (fposmod(v * 2.0 + 0.25, 1.0) - 0.5) * 0.6).length() < 0.05
			return Vector2(1.0 if line or bud else 0.0, 1.0)
		"flowers":
			var row := floori(v * 3.0)
			var p := Vector2(fposmod(u * 3.0 + 0.5 * (row % 2), 1.0) - 0.5, fposmod(v * 3.0, 1.0) - 0.5)
			var r := p.length()
			if r < 0.035:
				return Vector2(0.0, 0.8)
			return Vector2(1.0 if r < 0.13 * (0.7 + 0.3 * cos(5.0 * p.angle())) else 0.0, 1.0)
		"check":
			return Vector2(float((floori(u * 4.0) + floori(v * 4.0)) % 2), 1.0)
		"planks", "boards":
			var rows := 4.0 if id == "planks" else 5.0
			var row := floori(v * rows)
			var ly := fposmod(v * rows, 1.0)
			var joint := fposmod(u + _h(row, 3), 1.0)
			var shade := (0.86 + 0.14 * _h(row, 1)) * (0.95 + 0.05 * sin(u * TAU * 9.0 + _h(row, 2) * 6.0 + ly * 4.0))
			if ly < 0.07 or joint < 0.015:
				shade = 0.55
			elif ly > 0.9:
				shade *= 0.85
			return Vector2(0.0, shade)
		"plaster":
			var n := _n(x, y)
			return Vector2(clampf((n - 0.62) * 1.6, 0.0, 0.4), 0.9 + 0.1 * n)
		"brick":
			var row := floori(v * 4.0)
			var bu := u * 2.0 + 0.5 * (row % 2)
			var shade := 0.84 + 0.16 * _h(row, posmod(floori(bu), 2))
			var mortar := fposmod(v * 4.0, 1.0) < 0.07 or fposmod(bu, 1.0) < 0.035
			return Vector2(1.0 if mortar else 0.0, 1.0 if mortar else shade)
		"halftimber":
			var ly := fposmod(v * 2.0, 1.0)
			var diag := absf(u - ly) if v < 0.5 else absf(u - (1.0 - ly))
			var beam := u < 0.04 or u > 0.96 or ly < 0.04 or ly > 0.96 or diag < 0.03
			if beam:
				return Vector2(1.0, 0.9 + 0.1 * sin(u * TAU * 7.0 + v * 30.0))
			return Vector2(0.0, 0.92 + 0.08 * _n(x, y))
		"herringbone":
			var col := floori(u * 4.0)
			var lx := fposmod(u * 4.0, 1.0)
			var yy := v * 8.0 + (lx if col % 2 == 0 else 1.0 - lx) * 2.0
			var shade := 0.84 + 0.16 * _h(col, posmod(floori(yy), 8))
			if fposmod(yy, 1.0) < 0.09 or lx < 0.03:
				shade = 0.6
			return Vector2(0.0, shade)
		"tiles":
			var tu := fposmod(u * 2.0, 1.0)
			var tv := fposmod(v * 2.0, 1.0)
			var grout := tu < 0.02 or tu > 0.98 or tv < 0.02 or tv > 0.98
			return Vector2(1.0 if grout else 0.0, 1.0 if grout else 0.92 + 0.08 * _h(floori(u * 2.0), floori(v * 2.0)))
		"cobble":
			var cells := 4
			var gu := u * cells
			var gv := v * cells
			var d1 := 9.0
			var d2 := 9.0
			var near := Vector2i.ZERO
			for i in range(-1, 2):
				for j in range(-1, 2):
					var c := Vector2i(floori(gu) + i, floori(gv) + j)
					var w := Vector2i(posmod(c.x, cells), posmod(c.y, cells))
					var pt := Vector2(c) + Vector2(0.2 + 0.6 * _h(w.x, w.y), 0.2 + 0.6 * _h(w.y + 11, w.x))
					var d := Vector2(gu, gv).distance_to(pt)
					if d < d1:
						d2 = d1
						d1 = d
						near = w
					elif d < d2:
						d2 = d
			var edge := d2 - d1
			if edge < 0.08:
				return Vector2(1.0, 1.0)
			return Vector2(0.0, (0.82 + 0.18 * _h(near.x + 5, near.y)) * (0.8 + 0.2 * clampf(edge * 4.0, 0.0, 1.0)))
		"parquet":
			var i := floori(u * 4.0)
			var j := floori(v * 4.0)
			var along := fposmod(v * 4.0, 1.0) if (i + j) % 2 == 0 else fposmod(u * 4.0, 1.0)
			var across := fposmod(u * 4.0, 1.0) if (i + j) % 2 == 0 else fposmod(v * 4.0, 1.0)
			var slat := floori(along * 3.0)
			var shade := 0.84 + 0.16 * _h(i * 4 + j, slat)
			if fposmod(along * 3.0, 1.0) < 0.08 or across < 0.03:
				shade = 0.6
			return Vector2(0.0, shade)
		"shingle":
			var row := floori(v * 5.0)
			var lx := fposmod(u * 5.0 + 0.5 * (row % 2), 1.0) - 0.5
			var ly := fposmod(v * 5.0, 1.0)
			var shade := (0.72 + 0.28 * ly) * (0.9 + 0.1 * _h(row, floori(u * 5.0 + 0.5 * (row % 2))))
			if absf(lx) > 0.47 or (ly > 0.6 and pow(lx * 2.0, 2.0) + pow((ly - 0.6) / 0.4, 2.0) > 1.0):
				shade = 0.55
			return Vector2(0.0, shade)
		"rooftile":
			var shade := 0.68 + 0.32 * sin(fposmod(u * 5.0, 1.0) * PI)
			if fposmod(v * 3.0, 1.0) < 0.08:
				shade *= 0.7
			return Vector2(0.0, shade)
		"tin":
			var shade := 0.8 + 0.2 * (0.5 + 0.5 * sin(u * TAU * 10.0))
			if v < 0.02:
				shade *= 0.7
			return Vector2(clampf((_n(x, y) - 0.7) * 2.0, 0.0, 0.5), shade)
	return Vector2(0.0, 1.0)
