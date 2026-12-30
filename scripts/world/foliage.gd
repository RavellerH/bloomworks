class_name Foliage
extends Node3D
## Ground cover over the island: grass tufts, bushes, wildflowers and small rocks, scattered in
## noisy clumps and batched into one MultiMesh per kind per square. Visual only (no collision);
## each kind fades out at its own distance. Keeps clear of the factory meadow, paths, the plaza,
## town buildings, water and steep ground.

const SHADER := preload("res://scripts/world/foliage.gdshader")
const CHUNK := 64.0
## Each chunk is drawn in this many pieces a side, so what is off screen or far costs little.
const PARTS := {"grass": 3, "bush": 2, "fern": 2}
const REACH := 7  # chunks from the centre in each direction
const SEED := 4242
const MEADOW_CLEAR := 42.0
## Ground textures where nothing green grows (rocks still do).
const BARREN := [Biomes.Tex.SNOW, Biomes.Tex.SAND, Biomes.Tex.SANDSTONE, Biomes.Tex.ASH, Biomes.Tex.LAVA]
const FLOWER_COLORS := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ffffff"), Color("ffb37a"), Color("8fd3ff")]
## kind: [visible to (m), fade margin (m), casts shadow, sway, tint leaves, flat normals]
const KINDS := {
	"grass": [95.0, 25.0, false, 0.2, true, true],
	"flower": [110.0, 25.0, false, 0.22, false, true],
	"bush": [170.0, 35.0, true, 0.035, true, false],
	"rock": [320.0, 50.0, true, 0.0, true, false],
	"pine": [450.0, 60.0, true, 0.004, true, false],
	"glowtree": [450.0, 60.0, true, 0.004, true, false],
	"sakura": [450.0, 60.0, true, 0.004, true, false],
	"bamboo": [350.0, 50.0, true, 0.006, true, false],
	"cactus": [300.0, 40.0, true, 0.0, false, false],
	"deadtree": [350.0, 50.0, true, 0.0, true, false],
	"reeds": [110.0, 25.0, false, 0.1, true, true],
	"bigoak": [520.0, 60.0, true, 0.003, false, false],
	"cypress": [480.0, 60.0, true, 0.004, true, false],
	"birch": [450.0, 60.0, true, 0.004, false, false],
	"fern": [110.0, 25.0, false, 0.12, true, true],
}
## Signature plants per biome: [kind, chance per try, may grow on barren ground].
const FLORA := {
	"frost": ["pine", 0.9, true],
	"grove": ["glowtree", 0.35, false],
	"bamboo": ["bamboo", 0.6, false],
	"desert": ["cactus", 0.12, true],
	"fields": ["sakura", 0.15, false],
	"marsh": ["deadtree", 0.06, false],
	"ember": ["deadtree", 0.05, true],
	"elder": [["bigoak", "bigoak", "cypress", "birch"], 0.75, false],
}
## Kinds with a leafy crown (TreeKit) and the picture on its cards.
const CANOPY := {"bush": "leaf", "glowtree": "leaf", "sakura": "blossom", "bigoak": "leaf", "cypress": "leaf", "birch": "leaf"}
const GLOW := {"glowtree": 0.3}

## Metres past which a kind no longer moves by a pixel: it swaps to a copy of its material without
## wind there, which the engine doesn't have to draw a second time to track its motion.
const CALM := {"grass": 55.0, "flower": 55.0, "fern": 50.0, "reeds": 55.0, "bush": 60.0}
const CALM_TREES := 130.0

var _meshes := {}
var _windy: Array = []     # [node, moving material, still material, calm distance squared]
var _next := 0
var _chunks := {}  # Vector2i -> Array of MultiMeshInstance3D
var _clumps := FastNoiseLite.new()
var _blooms := FastNoiseLite.new()
var _blobs := FastNoiseLite.new()


func _ready() -> void:
	_clumps.seed = SEED
	_clumps.frequency = 0.022
	_blooms.seed = SEED + 1
	_blooms.frequency = 0.03
	_blobs.frequency = 1.6
	_meshes.grass = _grass_mesh()
	_meshes.flower = _flower_mesh()
	_meshes.bush = _bush_mesh()
	_meshes.rock = _rock_mesh()
	_meshes.pine = _pine_mesh()
	_meshes.glowtree = TreeKit.tree(5, Color("4a3a5a"), 5.0, 6, 1.7, 1.25)
	_meshes.sakura = TreeKit.tree(9, Color("6b4a3a"), 3.6, 7, 1.6, 1.1)
	_meshes.bamboo = _bamboo_mesh()
	_meshes.cactus = _cactus_mesh()
	_meshes.deadtree = _dead_tree_mesh()
	_meshes.reeds = _reeds_mesh()
	_meshes.bigoak = TreeKit.tree(14, Color("6b4630"), 8.0, 8, 2.9, 2.0, Color(0.66, 0.68, 0.66, 0), Color(1.08, 1.06, 0.98, 0), 18)
	_meshes.cypress = _cypress_mesh()
	_meshes.birch = _birch_mesh()
	_meshes.fern = _fern_mesh()
	for kind in _meshes:
		if not CANOPY.has(kind):
			_meshes[kind] = Palette.with_lods(_meshes[kind])
	var materials := {}
	var still := {}
	for kind in KINDS:
		var k: Array = KINDS[kind]
		if CANOPY.has(kind):
			materials[kind] = TreeKit.material(CANOPY[kind], k[3], k[4], GLOW.get(kind, 0.0))
			continue
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("sway", k[3])
		mat.set_shader_parameter("tint_leaves", k[4])
		mat.set_shader_parameter("flat_normals", k[5])
		mat.set_shader_parameter("on_land", k[5])
		mat.set_shader_parameter("glow", GLOW.get(kind, 0.0))
		mat.set_shader_parameter("skin", {"rock": 3, "deadtree": 1}.get(kind, 0))
		mat.set_shader_parameter("grain", load("res://assets/textures/craft.png"))
		materials[kind] = mat
	for kind in materials:
		var mat: ShaderMaterial = materials[kind]
		mat.set_shader_parameter("calm", CALM.get(kind, CALM_TREES))
		if not still.has(mat.shader):
			var calm := Shader.new()
			calm.code = mat.shader.code.replace("TIME", "0.0")
			still[mat.shader] = calm
		var copy: ShaderMaterial = mat.duplicate()
		copy.shader = still[mat.shader]
		mat.set_meta("still", copy)
	var kept: Array = Baked.part("plants") if Baked.part("plants") != null else []
	for one: Array in kept:
		_plant(one[0], one[1], materials[one[0]])
		_chunks.get_or_add(one[2], []).append(get_child(-1))
	var record := []
	for cx in range(-REACH, REACH if kept.is_empty() else -REACH):
		for cz in range(-REACH, REACH):
			Palette.breathe()
			var placed := _scatter(cx, cz)
			for kind in placed:
				if placed[kind].is_empty():
					continue
				var cut: int = PARTS.get(kind, 1)
				var parts := {}
				for item: Array in placed[kind]:
					var o: Vector3 = item[0].origin
					var key := Vector2i(floori((o.x / CHUNK - cx) * cut), floori((o.z / CHUNK - cz) * cut)).clampi(0, cut - 1)
					parts.get_or_add(key, []).append(item)
				for key in parts:
					_batch(kind, parts[key], materials[kind])
					if Baked.recording:
						record.append([kind, _buffer(parts[key]), Vector2i(cx, cz)])
					_chunks.get_or_add(Vector2i(cx, cz), []).append(get_child(-1))
	Baked.keep("plants", record)
	_sky_flora(materials)
	Structures.piece_added.connect(func(key: String): _clear(_footprint(key), true))
	Structures.piece_removed.connect(_on_piece_removed)
	Graphics.applied.connect(_thin_out)
	_thin_out()
	for key in Structures.pieces:
		_clear(_footprint(key), true)


## How much of the small growth stands, and how far off things are seen, in this picture mode.
func _thin_out() -> void:
	var look: Dictionary = Graphics.detail()
	for stand: Node in get_children():
		if not stand.has_meta("kind"):
			continue
		var kind: String = stand.get_meta("kind")
		stand.visibility_range_end = KINDS[kind][0] * look.reach
		if kind in ["grass", "flower", "fern", "reeds"]:
			stand.multimesh.visible_instance_count = -1 if look.grass == 1.0 else ceili(stand.multimesh.instance_count * look.grass)


## Walks through the plants a slice at a time, handing each the moving or the still material.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _windy.is_empty():
		return
	var eye := cam.global_position
	for i in ceili(_windy.size() / 20.0):
		_next = (_next + 1) % _windy.size()
		var w: Array = _windy[_next]
		var box: AABB = w[4]
		var near := eye.clamp(box.position, box.end)
		w[0].material_override = w[1] if near.distance_squared_to(eye) < w[3] else w[2]


## Moira's camp keeps the west side of the smallest one clear.
func _camp(id: String, p: Vector2) -> bool:
	return id == "sky_west" and p.distance_to(SkyIslands.LIST[id].center + Vector2(-3.4, 0.0)) < 5.6


## Meadows on the floating islands: grass, wildflowers, a few bushes and one or two trees each.
func _sky_flora(materials: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 7
	for id in SkyIslands.LIST:
		var isle: Dictionary = SkyIslands.LIST[id]
		var c: Vector2 = isle.center
		var patch := c + Vector2(4, 2)
		var r: float = isle.radius
		var out := {"grass": [], "flower": [], "bush": [], "sakura": [], "glowtree": []}
		for i in int(r * r * 1.6):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r * 0.92
			var y := SkyIslands.top(p.x, p.y)
			if is_nan(y) or p.distance_to(patch) < 4.0 or _camp(id, p):
				continue
			out.grass.append([_xform(rng, p, y, rng.randf_range(0.75, 1.3)), Color(rng.randf_range(0.9, 1.1), 1.0, rng.randf_range(0.8, 1.0))])
		for i in int(r * 0.8):
			var at := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r * 0.8
			var color: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
			for j in rng.randi_range(3, 7):
				var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.8
				var y := SkyIslands.top(p.x, p.y)
				if not is_nan(y) and p.distance_to(patch) > 4.0 and not _camp(id, p):
					out.flower.append([_xform(rng, p, y, rng.randf_range(0.8, 1.2)), color])
		for i in int(r * 0.4):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.55, 0.85) * r
			var y := SkyIslands.top(p.x, p.y)
			if not is_nan(y) and not _camp(id, p):
				out.bush.append([_xform(rng, p, y - 0.1, rng.randf_range(0.8, 1.3)), Color(0.9, 1, 0.9)])
		var tree := "glowtree" if isle.resource == "aether_mote" else "sakura"
		for i in 1 + int(r / 9.0):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.45, 0.7) * r
			var y := SkyIslands.top(p.x, p.y)
			if is_nan(y) or p.distance_to(patch) < 6.0 or _camp(id, p):
				continue
			var tint: Color = Color("8a5ae0") if tree == "glowtree" else Color("f396bf")
			out[tree].append([_xform(rng, p, y - 0.1, rng.randf_range(0.9, 1.2)), tint])
		for kind in out:
			if out[kind].is_empty():
				continue
			_batch(kind, out[kind], materials[kind])
			_chunks.get_or_add(Vector2i(floori(c.x / CHUNK), floori(c.y / CHUNK)), []).append(get_child(-1))


## The ground a piece covers, when it sits low enough to smother plants; else an empty rect.
func _footprint(key: String, any_height := false) -> Rect2:
	var s := key.split("|")
	var x := s[1].to_int()
	var level := s[2].to_int()
	var z := s[3].to_int()
	var size: float = Structures.TILE if s[0] == "tile" else Structures.BLOCK
	if s[0] != "tile" and s[0] != "block":
		return Rect2()
	var ground := Island.height((x + 0.5) * size, (z + 0.5) * size)
	var bottom: float = level * Structures.STOREY - float(Structures.PIECES.get(Structures.pieces.get(key, {}).get("type", ""), {}).get("thickness", 0.2)) if s[0] == "tile" else level * Structures.BLOCK
	var grounded: bool = Structures.is_foundation(Structures.pieces.get(key, {}).get("type", ""))
	if bottom > ground + 0.6 and not any_height and not grounded:
		return Rect2()
	return Rect2(x * size, z * size, size, size).grow(0.2 if s[0] == "tile" else 0.1)


func _on_piece_removed(key: String) -> void:
	var rect := _footprint(key, true)
	_clear(rect, false)
	for other in Structures.pieces:
		var r := _footprint(other)
		if r.intersects(rect):
			_clear(r, true)


## Hides (or brings back) every plant standing inside `rect`.
func _clear(rect: Rect2, hide_them: bool) -> void:
	if rect.size == Vector2.ZERO:
		return
	for cx in range(floori(rect.position.x / CHUNK), floori(rect.end.x / CHUNK) + 1):
		for cz in range(floori(rect.position.y / CHUNK), floori(rect.end.y / CHUNK) + 1):
			for mmi: MultiMeshInstance3D in _chunks.get(Vector2i(cx, cz), []):
				var mm := mmi.multimesh
				var hidden: Dictionary = mmi.get_meta("hidden", {})
				if hide_them:
					for i in mm.instance_count:
						var t := mm.get_instance_transform(i)
						if not hidden.has(i) and rect.has_point(Vector2(t.origin.x, t.origin.z)):
							hidden[i] = t
							mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
				else:
					for i in hidden.keys():
						var t: Transform3D = hidden[i]
						if rect.has_point(Vector2(t.origin.x, t.origin.z)):
							mm.set_instance_transform(i, t)
							hidden.erase(i)
				mmi.set_meta("hidden", hidden)


func _scatter(cx: int, cz: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(cx, cz)) + SEED
	var out := {}
	for kind in KINDS:
		out[kind] = []
	var x0 := cx * CHUNK
	var z0 := cz * CHUNK
	for i in 260:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _clumps.get_noise_2dv(c) < -0.3:
			continue
		var golden := _blooms.get_noise_2dv(c * 0.5) > 0.35
		for j in rng.randi_range(4, 9):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.8
			var y := _ground(p, 0.45)
			if not is_nan(y):
				var tint := Color(rng.randf_range(0.85, 1.1), rng.randf_range(0.92, 1.08), rng.randf_range(0.8, 1.0))
				if golden:
					tint = Color(1.35, 1.12, 0.55)
				out.grass.append([_xform(rng, p, y, rng.randf_range(0.75, 1.35)), tint])
	for i in 40:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _blooms.get_noise_2dv(c) < 0.0:
			continue
		var color: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
		for j in rng.randi_range(3, 8):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 2.2
			var y := _ground(p, 0.4)
			if not is_nan(y):
				out.flower.append([_xform(rng, p, y, rng.randf_range(0.8, 1.25)), color])
	for i in 55:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _clumps.get_noise_2dv(c * 1.3) < -0.2:
			continue
		for j in rng.randi_range(1, 3):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.6
			var y := _ground(p, 0.5)
			if not is_nan(y):
				var g := rng.randf_range(0.85, 1.15)
				out.bush.append([_xform(rng, p, y - 0.1, rng.randf_range(0.7, 1.4)), Color(g * rng.randf_range(0.9, 1.1), g, g * rng.randf_range(0.85, 1.0))])
	for i in 70:
		var p := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		var biome := Biomes.dominant(p.x, p.y)
		if biome == "marsh" and rng.randf() < 0.5:
			var y := _ground(p, 0.5)
			if not is_nan(y):
				for j in rng.randi_range(3, 7):
					var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.6
					var g := rng.randf_range(0.85, 1.1)
					out.reeds.append([_xform(rng, q, Island.height(q.x, q.y), rng.randf_range(0.8, 1.3)), Color(g, g, g)])
		if biome == "elder":
			for j in rng.randi_range(2, 5):
				var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 3.0
				var fy := _ground(q, 0.6)
				if not is_nan(fy):
					var g := rng.randf_range(0.85, 1.15)
					out.fern.append([_xform(rng, q, fy, rng.randf_range(0.8, 1.5)), Color(g * 0.95, g, g * 0.8)])
		if not FLORA.has(biome) or rng.randf() > FLORA[biome][1]:
			continue
		var y := _ground(p, 0.7, FLORA[biome][2])
		if is_nan(y) or (biome == "frost" and y > 105.0):
			continue
		var kinds = FLORA[biome][0]
		var kind: String = kinds[rng.randi() % kinds.size()] if kinds is Array else kinds
		var tint := Color(1, 1, 1)
		match kind:
			"glowtree":
				tint = [Color("8a5ae0"), Color("6f4fd0"), Color("a86ee8"), Color("5f7fe8")][rng.randi() % 4]
			"sakura":
				tint = [Color("ee7fb0"), Color("f396bf"), Color("e06a9e"), Color("f7a8c8")][rng.randi() % 4]
			"cactus":
				tint = [Color("ff9cc6"), Color("ffd56b"), Color("ffffff")][rng.randi() % 3]
			"deadtree":
				tint = Color(0.55, 0.5, 0.5) if biome == "ember" else Color(1, 1, 1)
			"bigoak":
				tint = [Color("2a5e22"), Color("356b26"), Color("427a2a"), Color("24521f")][rng.randi() % 4]
			"birch":
				tint = [Color("c08a10"), Color("b07a0c"), Color("5f8a22"), Color("d09a18")][rng.randi() % 4]
			"cypress":
				tint = Color(rng.randf_range(0.7, 0.85), rng.randf_range(0.8, 0.95), rng.randf_range(0.65, 0.8))
		out[kind].append([_xform(rng, p, y - 0.1, rng.randf_range(0.8, 1.3)), tint])
	for id in Town.BUILDINGS:
		var bd: Dictionary = Town.BUILDINGS[id]
		if bd.get("round", false):
			continue
		var rect := Rect2(Vector2(bd.tile) * Town.TILE, Vector2(bd.size) * Town.TILE).grow(0.95)
		if not Rect2(x0, z0, CHUNK, CHUNK).has_point(rect.get_center()):
			continue
		var d: Array = Town.door(id)
		var door := Vector2(d[0].x, d[0].z)
		var corners := [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]
		for e in 4:
			var a: Vector2 = corners[e]
			var b: Vector2 = corners[(e + 1) % 4]
			var steps := int(a.distance_to(b) / 1.3)
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps) + Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15))
				if p.distance_to(door) < 2.4 or rng.randf() < 0.3 or _indoors(p, 0.7):
					continue
				var y := Island.height(p.x, p.y)
				if Island.data != null and WorldTerrain.ground(Vector3(p.x, y, p.y)) == 2:
					continue
				var g := rng.randf_range(0.85, 1.15)
				out.bush.append([_xform(rng, p, y - 0.1, rng.randf_range(0.48, 0.68)), Color(g, g, g * 0.95)])
				var bloom := p + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
				if rng.randf() < 0.35 and not _indoors(bloom):
					out.flower.append([_xform(rng, bloom, y, 1.0), FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]])
	for i in 18:
		var p := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		var y := _ground(p, 9.0)
		if is_nan(y) or (_slope(p, y) < 0.3 and rng.randf() > 0.25):
			continue
		var s := rng.randf_range(0.35, 1.3)
		var t := _xform(rng, p, y - s * 0.18, s)
		t.basis = t.basis * Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
		var g := rng.randf_range(0.88, 1.08)
		out.rock.append([t, Color(g, g, g)])
	for kind: String in out:                  # taken out afterwards, so that everything else stays where it was
		var low: bool = kind in ["grass", "flower", "bush", "fern", "reeds"]
		out[kind] = out[kind].filter(func(one: Array) -> bool:
			var p := Vector2(one[0].origin.x, one[0].origin.z)
			return not RiverBridge.keeps(p) and not Landings.keeps(p) and not (low and Travellers.trodden(p, 2.6 if kind == "bush" else 1.5)))
	return out


func _xform(rng: RandomNumberGenerator, p: Vector2, y: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, y - 0.02, p.y))


func _slope(p: Vector2, y: float) -> float:
	return maxf(absf(Island.height(p.x + 1.0, p.y) - y), absf(Island.height(p.x, p.y + 1.0) - y))


## Ground height at `p`, or NAN where nothing should grow.
func _ground(p: Vector2, max_slope: float, barren_ok := false) -> float:
	var r := p.length()
	if (r > 418.0 and p.distance_to(Biomes.REEF) > 40.0) or r < MEADOW_CLEAR:
		return NAN
	if absf(p.x) < 4.5 and p.y < 6.0 and p.y > -80.0:
		return NAN
	var lake: Vector2 = Island.LAKE[0]
	if p.distance_to(lake) < Island.LAKE[1] + 3.0:
		return NAN
	var plaza := Vector2(Town.PLAZA.x, Town.PLAZA.z)
	var off := p - plaza
	if off.length() < Town.plaza_radius(off.angle()) + 1.2:
		return NAN
	if Countryside.taken(p) or WildPatches.keeps(p) or Gloomlings.keeps_clear(p):
		return NAN
	if p.distance_to(Vector2(Stall.SPOTS[0].x, Stall.SPOTS[0].z)) < 3.0:
		return NAN
	for site: Array in Island.PEAK_SITES.values():
		if p.distance_to(site[0]) < site[1] + 4.0:
			return NAN
	for lane in Island.LANES:
		var a: Vector2 = lane[0]
		var b: Vector2 = lane[1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a + (b - a) * t) < lane[2] + 0.8:
			return NAN
	for id in Town.BUILDINGS:
		var bd: Dictionary = Town.BUILDINGS[id]
		var rect := Rect2(Vector2(bd.tile) * Town.TILE, Vector2(bd.size) * Town.TILE).grow(0.3)
		if rect.has_point(p):
			return NAN
	var y := Island.height(p.x, p.y)
	if y < Island.SEA_LEVEL + 0.5:
		return NAN
	if Island.data != null:
		var tex := WorldTerrain.ground(Vector3(p.x, y, p.y))
		if tex == Biomes.Tex.PATH or (max_slope < 9.0 and not barren_ok and tex in BARREN):
			return NAN
	if max_slope < 9.0 and _slope(p, y) > max_slope:
		return NAN
	return y


## Plants as a MultiMesh keeps them: three rows of the transform, then the tint.
func _buffer(items: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for item: Array in items:
		var b: Basis = item[0].basis
		var o: Vector3 = item[0].origin
		var c: Color = item[1]
		out.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, c.r, c.g, c.b, c.a])
	return out


func _batch(kind: String, items: Array, mat: ShaderMaterial) -> void:
	_plant(kind, _buffer(items), mat)


func _plant(kind: String, buffer: PackedFloat32Array, mat: ShaderMaterial) -> void:
	var k: Array = KINDS[kind]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _meshes[kind]
	mm.instance_count = buffer.size() / 16
	mm.buffer = buffer
	var mmi := MultiMeshInstance3D.new()
	mmi.name = kind.capitalize()
	mmi.set_meta("kind", kind)
	mmi.multimesh = mm
	if k[0] > 300.0 and kind != "rock" or kind == "bush":
		mmi.add_to_group("tall_plants")
	mmi.add_to_group("growing")
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = k[0]
	mmi.visibility_range_end_margin = k[1]
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)
	if k[3] > 0.0:
		var calm: float = CALM.get(kind, CALM_TREES) + 6.0
		_windy.append([mmi, mat, mat.get_meta("still"), calm * calm, mm.get_aabb()])


## One slender blade from `base`, bending over toward `dir` as it goes up, coloured dark at the root and light
## at the tip.
static func _blade(st: SurfaceTool, base: Vector3, dir: Vector3, h: float, w: float, root: Color, tip: Color, steps := 2) -> void:
	var side := dir.cross(Vector3.UP).normalized() * w
	var at := []
	for i in steps + 1:
		var t := float(i) / steps
		var broad := side * (1.0 - t * t * 0.85) if i < steps else Vector3.ZERO
		at.append([base + dir * h * 0.45 * t * t + Vector3(0, h * (t - 0.12 * t * t * dir.length()), 0), broad, root.lerp(tip, pow(t, 0.8))])
	for i in steps:
		var low: Array = at[i]
		var high: Array = at[i + 1]
		var corners := [[low, -1.0], [low, 1.0], [high, 1.0], [low, -1.0], [high, 1.0], [high, -1.0]]
		for k in 6 if i < steps - 1 else 3:
			st.set_color(corners[k][0][2])
			st.add_vertex(corners[k][0][0] + corners[k][0][1] * corners[k][1])


func _grass_mesh() -> ArrayMesh:
	return tuft(18, 3, 1.0)


## A tuft: a few tall blades in the middle and shorter ones leaning out round them.
static func tuft(blades: int, steps: int, stout: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in blades:
		var a := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var out := sqrt(float(i) / blades)
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * out * 0.34, dir.rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * lerpf(0.35, 1.25, out) * rng.randf_range(0.7, 1.2), lerpf(0.6, 0.3, out) * rng.randf_range(0.8, 1.15), rng.randf_range(0.016, 0.025) * stout, Color("6fa354"), Color("b9d983"), steps)
	return st.commit()


func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 6:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * 0.05, dir * 0.5, rng.randf_range(0.18, 0.3), 0.04, Color("4f8a3c"), Color("9fd07c"))
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.04, 0.16)
		var h := rng.randf_range(0.28, 0.46)
		var lean := Vector3(cos(a), 0, sin(a)) * 0.06
		_blade(st, base, lean, h, 0.012, Color("4f8a3c"), Color("6fb85a"))
		_head(st, base + lean * h * 0.45 + Vector3(0, h, 0), (lean * 6.0 + Vector3(0, 1, 0)).normalized(), rng.randf_range(0.085, 0.11), rng.randf() * TAU)
	return st.commit()


## A flower's face: five cupped petals, darker towards a yellow heart.
static func _head(st: SurfaceTool, at: Vector3, up: Vector3, r: float, turn: float) -> void:
	var u := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var v := up.cross(u)
	var deep := Color(0.62, 0.58, 0.62, 0)
	var pale := Color(1, 1, 1, 0)
	for i in 5:
		var a := turn + TAU * i / 5.0
		var out := u * cos(a) + v * sin(a)
		var side := up.cross(out)
		var mid := at + out * r * 0.62 + up * r * 0.34
		var tip := at + out * r + up * r * 0.42
		var line := [[at, deep], [mid - side * r * 0.42, pale], [mid + side * r * 0.42, pale], [tip - side * r * 0.2, pale], [tip + side * r * 0.2, pale]]
		for k: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.set_color(line[k][1])
			st.add_vertex(line[k][0])
	for i in 5:
		for p: Vector3 in [at + up * r * 0.30, at + (u * cos(TAU * i / 5.0) + v * sin(TAU * i / 5.0)) * r * 0.2 + up * r * 0.16, at + (u * cos(TAU * (i + 1) / 5.0) + v * sin(TAU * (i + 1) / 5.0)) * r * 0.2 + up * r * 0.16]:
			st.set_color(Color("f0c04a"))
			st.add_vertex(p)


func _bush_mesh(leafy := 1.0) -> ArrayMesh:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := Color("3f7a3a")
	var high := Color("94cf6c")
	TreeKit.puff(st, rng, Vector3(0, 0.4, 0), 0.52, Vector3(0, 0.1, 0), low, high, int(11 * leafy))
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf_range(-0.3, 0.3)
		TreeKit.puff(st, rng, Vector3(cos(a) * 0.42, rng.randf_range(0.22, 0.34), sin(a) * 0.42), rng.randf_range(0.32, 0.42), Vector3(0, 0.1, 0), low, high, int(7 * leafy))
	return TreeKit.finish(st)


func _rock_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radial_segments = 18
	ball.rings = 11
	var arrays := ball.get_mesh_arrays()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var cuts := []   # where it has split, flat
	for i in 9:
		cuts.append([Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.2, rng.randfn()).normalized(), rng.randf_range(0.66, 0.88)])
	for idx: int in arrays[Mesh.ARRAY_INDEX]:
		var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][idx] * 2.0
		var p := v * (1.0 + _blobs.get_noise_3dv(v * 1.2) * 0.25)
		for cut: Array in cuts:
			p -= cut[0] * maxf(p.dot(cut[0]) - cut[1], 0.0) * 0.93
		st.set_color(Color("8d849f").lerp(Color("cfc6da"), clampf(v.y * 0.5 + 0.5, 0.0, 1.0)))
		st.add_vertex(Vector3(0, 0.2, 0) + p * Vector3(0.58, 0.36, 0.5))
	st.generate_normals()
	return st.commit()


## A lumpy low-poly sphere; vertex colour runs from `low` at the bottom to `high` on top.
func _blob(st: SurfaceTool, centre: Vector3, radius: float, low: Color, rough: float, high := Color(-1, 0, 0), squash := Vector3.ONE, detail := Vector2i(7, 4)) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = detail.x
	sphere.rings = detail.y
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for idx in indices:
		var v := verts[idx]
		var p := v * radius * (1.0 + _blobs.get_noise_3dv(v * 2.0 + centre * 3.0) * rough) * squash
		st.set_color(low if high.r < 0.0 else low.lerp(high, clampf(v.y * 0.5 + 0.5, 0.0, 1.0)))
		st.set_normal(v)
		st.add_vertex(centre + p)


## A triangle wound so its front faces along `n` (Godot draws clockwise faces as front).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_normal(n)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


## A tapered tube from `a` to `b`, coloured c0 at the base to c1 at the top. A radius of 0 at
## the top makes a cone.
func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, c0: Color, c1: Color, sides := 6) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var n := (d0 + d1).normalized()
		_tri(st, a + d0 * r0, a + d1 * r0, b + d1 * r1, n, c0, c0, c1)
		_tri(st, a + d0 * r0, b + d1 * r1, b + d0 * r1, n, c0, c1, c1)


## Boughs in rings, drooping, with needles along both sides and snow on the upper ones. Within them it's dark.
func _pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	_tube(st, Vector3.ZERO, Vector3(0, 4.4, 0), 0.2, 0.05, Color("4a3428"), Color("5a4030"), 7)
	for t: Array in [[0.95, 1.15, 1.9], [2.0, 0.85, 1.6], [3.0, 0.55, 1.5]]:
		_tube(st, Vector3(0, t[0], 0), Vector3(0, t[0] + t[2], 0), t[1], 0.0, Color("16382a"), Color("245a3e"), 7)
	const RINGS := 9
	for ring in RINGS:
		var k := float(ring) / (RINGS - 1)
		var y := lerpf(1.15, 4.55, pow(k, 0.92))
		var long := lerpf(1.72, 0.30, pow(k, 0.85))
		var boughs := 9 - int(k * 4.0)
		for b in boughs:
			var a := TAU * (b + rng.randf_range(-0.22, 0.22)) / boughs + ring * 0.7
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var l := long * rng.randf_range(0.84, 1.1)
			var root := Vector3(0, y + 0.22 * l, 0)
			var snow := rng.randf_range(0.05, 0.4) + k * 0.45
			var at := func(u: float) -> Vector3: return root + out * l * u + Vector3(0, -0.30 * l * u - 0.16 * l * u * u + 0.14 * l * pow(u, 4.0), 0)
			var n := (out * 0.55 + Vector3.UP).normalized()
			var dark := Color("1f4d37").lerp(Color("2f6b4a"), rng.randf())
			var tip := Color("4f9068").lerp(Color("e8f0ff"), snow)
			for f in 5:
				var u0 := 0.12 + f * 0.155
				var wide := l * (0.30 - 0.036 * f)
				for s: float in [-1.0, 1.0]:
					var p0: Vector3 = at.call(u0)
					var p1: Vector3 = at.call(u0 + 0.20)
					var end: Vector3 = at.call(minf(u0 + 0.30, 1.0)) + side * s * wide - Vector3(0, wide * 0.34, 0)
					_tri(st, p0, p1, end, (n + side * s * 0.4).normalized(), dark, dark.lerp(tip, 0.35), tip)
			_tri(st, at.call(0.72) - side * l * 0.06, at.call(0.72) + side * l * 0.06, at.call(1.08), n, dark, dark, tip)
	_tube(st, Vector3(0, 4.4, 0), Vector3(0, 5.2, 0), 0.13, 0.0, Color("2f6b4a"), Color("e8f0ff"), 6)
	return st.commit()


## A tall, narrow column of dark leaves, lighter toward the sun.
func _cypress_mesh() -> ArrayMesh:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	TreeKit.limb(st, [Vector3.ZERO, Vector3(0, 2.0, 0)], 0.26, 0.18, Color("4a3a2e"), Color("5a4a3a"))
	for i in 8:
		var t := i / 7.0
		var at := Vector3(sin(i * 2.1) * 0.2 * (1.0 - t), 1.7 + i * 1.08, cos(i * 2.1) * 0.2 * (1.0 - t))
		TreeKit.puff(st, rng, at, lerpf(1.2, 0.42, pow(t, 1.5)), at - Vector3(0, 1.0, 0), Color("1f4a26"), Color("6aa443"), 12, Vector3(1.0, 1.35, 1.0))
	return TreeKit.finish(st)


## A white, dark-flecked trunk under a crown of leaves that take the instance colour.
func _birch_mesh() -> ArrayMesh:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var pts := [Vector3.ZERO, Vector3(0.15, 2.0, 0.05), Vector3(-0.1, 4.0, 0.12), Vector3(0.2, 6.2, -0.05)]
	for k in 3:
		_tube(st, pts[k], pts[k + 1], 0.2 - k * 0.04, 0.16 - k * 0.04, Color("ece8df"), Color("d8d2c8"), 7)
		_tube(st, pts[k].lerp(pts[k + 1], 0.5), pts[k].lerp(pts[k + 1], 0.56), 0.2 - k * 0.04 + 0.01, 0.2 - k * 0.04 + 0.01, Color("3a3430"), Color("3a3430"), 7)
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		_tube(st, pts[2], pts[2] + Vector3(cos(a) * 1.3, 1.4, sin(a) * 1.3), 0.07, 0.03, Color("e4dfd5"), Color("e4dfd5"), 5)
	for i in 7:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var d := 0.0 if i == 6 else rng.randf_range(0.8, 1.4)
		TreeKit.puff(st, rng, Vector3(cos(a) * d, 7.2 if i == 6 else rng.randf_range(5.2, 6.7), sin(a) * d), rng.randf_range(0.8, 1.05), Vector3(0, 5.8, 0), Color(0.76, 0.74, 0.74, 0), Color(1.06, 1.05, 1.0, 0), 12, Vector3(1, 0.85, 1))
	return TreeKit.finish(st)


## A low clump of arching fern fronds.
func _fern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := TAU * i / 9.0 + (i % 2) * 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP)
		var prev := Vector3(0, 0.05, 0)
		for k in 5:
			var t := (k + 1) / 5.0
			var at := dir * t * 0.9 + Vector3(0, sin(t * PI * 0.8) * 0.55, 0)
			var w := 0.16 * (1.0 - t * 0.7)
			var c0 := Color("3f7a2e").lerp(Color("8fc24a"), t - 0.2)
			var c1 := Color("3f7a2e").lerp(Color("8fc24a"), t)
			for quad in [[prev - side * w, prev + side * w, at + side * w * 0.8], [prev - side * w, at + side * w * 0.8, at - side * w * 0.8]]:
				for v in quad:
					st.set_color(c0 if v.distance_to(prev) < v.distance_to(at) else c1)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
			prev = at
	return st.commit()


func _bamboo_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		var a := rng.randf() * TAU
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.7)
		var h := rng.randf_range(5.0, 8.5)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 0.9)
		var segs := int(h / 1.1)
		for k in segs:
			var p0 := base + lean * (float(k) / segs) + Vector3(0, h * k / segs, 0)
			var p1 := base + lean * (float(k + 1) / segs) + Vector3(0, h * (k + 1) / segs - 0.06, 0)
			_tube(st, p0, p1, 0.12, 0.11, Color("4f8a2e"), Color("7fb043"), 6)
		var tip := base + lean + Vector3(0, h, 0)
		for j in 5:
			var b := rng.randf() * TAU
			var leaf_at := tip - Vector3(0, rng.randf_range(0.0, 2.2), 0)
			_blade(st, leaf_at, Vector3(cos(b), -0.3, sin(b)) * 2.2, 0.35, 0.14, Color("3f7a2e"), Color("7fb24a"))
	return st.commit()


func _cactus_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbed(st, [[Vector3(0, -0.2, 0), 0.27], [Vector3(0.01, 0.35, 0), 0.31], [Vector3(-0.02, 1.4, 0.02), 0.35], [Vector3(0.02, 2.3, 0), 0.34], [Vector3(0.03, 2.85, 0), 0.29], [Vector3(0.03, 3.1, 0), 0.18], [Vector3(0.03, 3.2, 0), 0.02]], 11)
	for arm: Array in [[Vector3(1, 0, 0), 1.25, 2.35], [Vector3(-0.6, 0, 0.8), 1.65, 2.8]]:
		var dir: Vector3 = arm[0]
		var root := Vector3(0, arm[1], 0)
		var top: float = arm[2] - arm[1]
		_ribbed(st, [[root + dir * 0.18, 0.13], [root + dir * 0.46 + Vector3(0, 0.02, 0), 0.17], [root + dir * 0.68 + Vector3(0, 0.16, 0), 0.19], [root + dir * 0.76 + Vector3(0, 0.42, 0), 0.20], [root + dir * 0.75 + Vector3(0, top * 0.8, 0), 0.19], [root + dir * 0.75 + Vector3(0, top * 0.96, 0), 0.12], [root + dir * 0.75 + Vector3(0, top, 0), 0.01]], 8)
	for i in 3:
		var a := i * 2.2
		_head(st, Vector3(0.03 + cos(a) * 0.13, 3.14, sin(a) * 0.13), Vector3(cos(a) * 0.5, 1, sin(a) * 0.5).normalized(), 0.13, a)
	return st.commit()


## A fleshy stem through `line` ([where, how thick]) with `ribs` folds down it: dark in the folds, worn pale
## along the edges, and a tuft of spines every so often.
func _ribbed(st: SurfaceTool, line: Array, ribs: int) -> void:
	var fold := Color("35603c").srgb_to_linear()
	var edge := Color("87a866").srgb_to_linear()
	var sides := ribs * 4
	var rows := []
	for i in line.size():
		var way: Vector3 = ((line[mini(i + 1, line.size() - 1)][0] as Vector3) - (line[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var u := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
		var v := way.cross(u)
		var row := []
		for k in sides:
			var a := TAU * k / sides
			var out := u * cos(a) + v * sin(a)
			var side: Vector3 = (v * cos(a) - u * sin(a)) * [0.0, 0.75, 0.0, -0.75][k % 4]
			var deep: float = [1.0, 0.90, 0.80, 0.90][k % 4]
			row.append([line[i][0] + out * line[i][1] * deep, (out + side + way * (0.9 if i >= line.size() - 2 else 0.0)).normalized(), edge.lerp(fold, [0.0, 0.55, 1.0, 0.55][k % 4])])
		rows.append(row)
	for i in rows.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			for q: Array in [rows[i][k], rows[i + 1][k], rows[i][n], rows[i][n], rows[i + 1][k], rows[i + 1][n]]:
				st.set_normal(q[1])
				st.set_color(q[2])
				st.add_vertex(q[0])
	st.set_color(Color("e8dcc0").srgb_to_linear())
	for i in rows.size() - 2:
		for k in ribs:
			var a: Array = rows[i][k * 4]
			var b: Array = rows[i + 1][k * 4]
			var many := maxi(1, roundi((a[0] as Vector3).distance_to(b[0]) / 0.2))
			for q in many:
				var p := (a[0] as Vector3).lerp(b[0], (q + 0.5 * (k % 2)) / many)
				var along: Vector3 = ((b[0] as Vector3) - a[0]).normalized()
				var out: Vector3 = a[1]
				var across := out.cross(along)
				st.set_normal(out)
				for lean: Vector3 in [along * 0.8, across - along * 0.5, -across - along * 0.5]:
					var wide := out.cross(lean).normalized() * 0.006
					for t: Vector3 in [p - wide, p + wide, p + (out + lean * 0.8) * 0.055]:
						st.add_vertex(t)


func _dead_tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("6a5a4e")
	var pale := Color("8a7a6c")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var top := Vector3(0.3, 3.4, -0.2)
	_tube(st, Vector3.ZERO, top, 0.28, 0.12, bark, pale)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf_range(-0.4, 0.4)
		var from := Vector3(0, 0, 0).lerp(top, rng.randf_range(0.5, 0.95))
		var to := from + Vector3(cos(a) * 1.4, rng.randf_range(0.5, 1.3), sin(a) * 1.4)
		_tube(st, from, to, 0.09, 0.03, bark, pale, 5)
		var twig := to + Vector3(cos(a + 0.8) * 0.6, 0.5, sin(a + 0.8) * 0.6)
		_tube(st, to, twig, 0.03, 0.01, pale, pale, 4)
	return st.commit()


func _reeds_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 9:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * rng.randf_range(0.0, 0.2), dir * rng.randf_range(0.05, 0.25), rng.randf_range(1.1, 1.8), 0.035, Color("6d7f45"), Color("c9c07a"))
	for i in 3:
		var a := TAU * i / 3.0
		var at := Vector3(cos(a), 0, sin(a)) * 0.12
		_blade(st, at, Vector3.ZERO, 1.5, 0.012, Color("6d7f45"), Color("8a9a55"))
		_blob(st, at + Vector3(0, 1.55, 0), 0.06, Color("6a4a32"), 0.0, Color(-1, 0, 0), Vector3(1, 2.4, 1), Vector2i(5, 3))
	return st.commit()


func _indoors(p: Vector2, reach := 0.2) -> bool:
	for b: Dictionary in Town.BUILDINGS.values():
		if Rect2(Vector2(b.tile) * Town.TILE, Vector2(b.size) * Town.TILE).grow(reach).has_point(p):
			return true
	return false
