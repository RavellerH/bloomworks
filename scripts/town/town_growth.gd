class_name TownGrowth
extends Node3D
## Moonwell as the Town Book says it is by now: what each house has on, over what TownView built. Every place
## is one mesh; what there's a great deal of (cogs, tulip lamps, small lights) is drawn all at once. Taking a
## place back to how it used to be is only a matter of not drawing it.

const S := 3.0                    # a storey
const DYES := {
	"bakery": [Color("ffd27a"), Color("fff0c8"), Color("ffb08a")], "cafe": [Color("ff8fae"), Color("ffc4d6"), Color("fff0f4")], "tailor": [Color("ffc4de"), Color("ffffff"), Color("e6b0f0")],
	"hats": [Color("c9a6ff"), Color("ffc4e0"), Color("fff0a8")], "apothecary": [Color("d8f0a8"), Color("ffffff"), Color("b8a6f0")], "inn": [Color("b89af0"), Color("d8c4ff"), Color("9a8ae8")],
	"store": [Color("ffb05c"), Color("8fd8ff"), Color("ff9cc6"), Color("fff08a")], "books": [Color("ffffff"), Color("d0c4f0"), Color("a8c8f0")], "lab": [Color("ffcf4a"), Color("ffa84a"), Color("fff0a0")],
	"guild": [Color("ff8a8a"), Color("ffffff"), Color("ffc4c4")], "observatory": [Color("a8b8ff"), Color("ffffff"), Color("d0b8ff")], "gate": [Color("ff7a96"), Color("ffb8c8"), Color("ffffff")],
	"houses": [Color("ffb8d0"), Color("fff0b0"), Color("c8b0ff"), Color("ffffff"), Color("ffb890")], "market": [Color("ff9cc6"), Color("ffd98a"), Color("a8e0ff")],
}
const HOMES := ["house1", "house2", "house3", "house4", "house5", "house6", "tower_e"]
## Where the street lamps stand (town_view.gd), for the tulips on top of them.
const POSTS := [
	Vector3(-3.6, 0, -42), Vector3(3.6, 0, -42), Vector3(-3.6, 0, -56), Vector3(3.6, 0, -56), Vector3(-3.6, 0, -68), Vector3(3.6, 0, -68),
	Vector3(-6, 3, -118), Vector3(6, 3, -118), Vector3(-22, 3, -125), Vector3(22, 3, -126), Vector3(-25, 3, -143), Vector3(29.6, 3, -138), Vector3(-6.8, 3, -134), Vector3(19, 3, -128),
	Vector3(-7, 6, -147), Vector3(7, 6, -142), Vector3(-19, 6, -151), Vector3(19, 6, -152), Vector3(-30, 0, -108), Vector3(30, 0, -106), Vector3(-44, 0, -134), Vector3(44, 0, -130)]

var _paint: ShaderMaterial
var _turning: ShaderMaterial
var _tulips: ShaderMaterial
var _motes: ShaderMaterial
var _drawn := {}                  # id -> [how far it's drawn, its node]
var _cogs := {}                   # id -> transforms
var _bulbs := {}
var _many := {}                   # what -> MultiMeshInstance3D
var _stand: Node3D
var _look := 0.0
var wonders: TownWonders
var _night := -1.0


func _ready() -> void:
	_paint = _material(TownKit.PAINT)
	_turning = _material(TownKit.TURNING)
	_tulips = _material(TownKit.TULIP)
	_motes = _material(TownKit.MOTE)
	wonders = TownWonders.new(_paint)
	add_child(wonders)
	_book_stand()
	Township.changed.connect(_catch_up)
	Township.grown.connect(_celebrate)
	_catch_up()


static func _material(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(code)
	return mat


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	_stand.visible = Township.open()
	_stand.get_node("Touch").collision_layer = 3 if _stand.visible else 0
	var h := Town.hour()
	var night := smoothstep(17.6, 19.6, h) if h > 12.0 else 1.0 - smoothstep(5.0, 6.6, h)
	if not is_equal_approx(night, _night):
		_night = night
		for mat: ShaderMaterial in [_paint, _turning, _tulips, _motes]:
			mat.set_shader_parameter("night", night)


## The book, on a stand of its own by the door of the Guild Hall, across from the request board.
func _book_stand() -> void:
	var d: Array = Town.door("guild")
	var out: Vector3 = d[1]
	_stand = Node3D.new()
	_stand.position = d[0] + out * 2.4 + out.cross(Vector3.UP) * 3.2
	_stand.rotation.y = atan2(out.x, out.z)
	add_child(_stand)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.BRASS)
	Masonry.lathe(st, Vector3.ZERO, [[0.0, 0.34], [0.06, 0.34], [0.14, 0.12], [0.30, 0.07], [0.62, 0.05], [0.70, 0.10], [0.78, 0.05], [0.98, 0.09], [1.02, 0.0]], TownKit.GOLD, 14)
	var top := Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 1.10, 0))
	Masonry.box(st, top, Vector3(1.02, 0.05, 0.72), TownKit.GOLD)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, top * Transform3D(Basis(), Vector3(0, 0.045, 0)), Vector3(0.96, 0.05, 0.66), Color("6b4a86"))
	for s: float in [-1.0, 1.0]:
		Masonry.box(st, top * Transform3D(Basis(Vector3.BACK, -0.10 * s), Vector3(0.235 * s, 0.095, 0)), Vector3(0.45, 0.05, 0.60), Color("fff6e0"))
		for i in 6:
			Masonry.box(st, top * Transform3D(Basis(Vector3.BACK, -0.10 * s), Vector3(0.235 * s, 0.124, -0.22 + i * 0.085)), Vector3(0.34 - 0.06 * (i % 3), 0.004, 0.014), Color("b39ac8"))
	Masonry.box(st, top * Transform3D(Basis(), Vector3(0.03, 0.13, 0.20)), Vector3(0.05, 0.012, 0.44), Color("e0668f"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	_stand.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Touch"
	body.set_meta("story", "townbook")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.0, 1.4, 0.8)
	shape.position.y = 0.7
	body.add_child(shape)
	_stand.add_child(body)


## Draws whatever isn't as the book has it.
func _catch_up() -> void:
	var stale := false
	for id: String in Township.WORKS:
		var want: int = Township.shows(id)
		if _drawn.has(id) and _drawn[id][0] == want:
			continue
		if not _drawn.has(id) and want == 0:
			continue
		stale = true
		if _drawn.has(id):
			_drawn[id][1].queue_free()
		_cogs.erase(id)
		_bulbs.erase(id)
		var root := Node3D.new()
		root.name = id
		add_child(root)
		_drawn[id] = [want, root]
		wonders.forget(id)
		if want > 0:
			_dress(id, want, root)
			Solid.wrap(root)
		if want == Township.TOP:
			wonders.put_up(id, root, frame(id) if Town.BUILDINGS.has(id) else {})
	if stale:
		_draw_many("cogs", _cogs, TownKit.gear_flower, _turning)
		_draw_many("bulbs", _bulbs, TownKit.tulip, _tulips)


func _draw_many(what: String, from: Dictionary, mesh: Callable, mat: Material, shadows := false) -> void:
	if _many.has(what):
		_many[what].queue_free()
		_many.erase(what)
	var all := []
	for id: String in from:
		all.append_array(from[id])
	if all.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh.call()
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, all[i][0])
		mm.set_instance_custom_data(i, all[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_many[what] = mmi


# ---- what there is to dress ----

## Nothing else the town has built stands between an eye and a building.
static func clear(id: String, eye: Vector3, at: Vector3) -> bool:
	for b: String in Town.BUILDINGS:
		if b == id or id in ["market", "lamps", "houses"]:
			continue
		var it: Dictionary = Town.BUILDINGS[b]
		var on := Rect2(Vector2(it.tile) * Town.TILE, Vector2(it.size) * Town.TILE).grow(1.0)
		var high: float = middle(b).y + it.storeys * S + (0.5 if it.get("roof", "") == "roof_flat" else 3.6)
		for k in 25:
			var p := eye.lerp(at, k / 24.0)
			if p.y < high and on.has_point(Vector2(p.x, p.z)):
				return false
	return true


## A building's own way of looking at itself: x to its right-hand side, y up, z out of the door, from the
## middle of its floor. And how wide, how deep and how tall it is that way.
static func frame(b: String) -> Dictionary:
	var it: Dictionary = Town.BUILDINGS[b]
	var out: Vector3 = Town.door(b)[1]
	var side := Vector3(out.z, 0, -out.x)
	var turned: bool = out.x != 0.0
	var size := Vector2(it.size.x, it.size.y) * Town.TILE / 2.0
	var tall: float = it.storeys * S
	var ridge_x: bool = it.size.x >= it.size.y                 # which way the roof runs, in the world
	var short: float = minf(size.x, size.y)
	return {"xf": Transform3D(Basis(side, Vector3.UP, out), Town.center(b)), "w": size.y if turned else size.x, "d": size.x if turned else size.y, "h": tall,
		"porch": it.get("porch", false) and it.storeys > 1, "roof": it.get("roof", "roof_auto"), "top": tall + ((1.15 if b == "guild" else 0.7) * short if it.get("roof", "") in ["", "roof_auto", "roof_hip"] else 0.4 if it.get("roof", "") == "roof_flat" else 3.2),
		"along": Vector3(1, 0, 0) if ridge_x != turned else Vector3(0, 0, 1), "door": (Vector3(Town.door(b)[0]) - Town.center(b)).dot(side)}


func _dress(id: String, far: int, root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tall := 12.0
	match id:
		"lamps":
			_light_up(far, root)
			return
		"market":
			root.position = Town.PLAZA
			_market(st, far, root)
			tall = 4.0
		"houses":
			for i in HOMES.size():
				var f := frame(HOMES[i])
				_front(st, f, f.xf, "houses", i + 40, far)
				if far >= 2:
					_brass(st, f, f.xf, "houses", i)
				if far >= 3 and f.roof != "" and HOMES[i] != "tower_e":
					wonders.roof_garden(st, f, i)
		"gate":
			for i in 2:
				var f := frame(["gate_w", "gate_e"][i])
				_tower(st, f, f.xf, id, i + 60, far)
			_arch(st, far)
			if far >= 2:
				_emblem(id, root, Vector3(0, 13.4, -62.0))
		"observatory":
			var f := frame(id)
			_tower(st, f, f.xf, id, 70, far)
			if far >= 2:
				_emblem(id, root, f.xf.origin + Vector3(0, f.top + 3.6, 0), 1.35)
		_:
			var f := frame(id)
			_front(st, f, f.xf, id, id.hash() % 1000, far)
			if far >= 2:
				_brass(st, f, f.xf, id, 0)
				_emblem(id, root, f.xf.origin + Vector3(0, f.top + 2.5, 0))
	st.index()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Dress"
	mi.mesh = mesh
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", tall + (6.0 if id != "market" else 0.0))
	root.add_child(mi)


func _emblem(id: String, root: Node3D, at: Vector3, big := 1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Emblem"
	mi.mesh = TownKit.emblem(id)
	mi.material_override = _paint
	mi.position = at
	mi.scale = Vector3.ONE * big * 1.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("spin", 0.35)
	mi.set_instance_shader_parameter("bob", 1.0)
	mi.set_instance_shader_parameter("tall", 60.0)
	root.add_child(mi)


## The first thing: something growing. Up both corners, along under the eaves, round the balcony.
func _front(st: SurfaceTool, f: Dictionary, xf: Transform3D, id: String, luck: int, far: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var dyes: Array = DYES[id]
	var w: float = f.w
	var d: float = f.d
	var h: float = f.h
	var x := xf.basis.x
	var z := xf.basis.z
	var p := func(a: float, y: float, c: float) -> Vector3: return xf * Vector3(a, y, c)
	for s: float in [-1.0, 1.0]:
		TownKit.climber(st, p.call(s * (w - 0.35), 0.0, d + 0.12), h - 0.5, x, z, dyes, rng)
		TownKit.climber(st, p.call(s * (w + 0.12), 0.0, d - 0.55), h * 0.72, z, x * s, dyes, rng)
	for k in range(1, int(h / S) + 1):
		var y := k * S + (-0.30 if k * S >= h else 0.30)       # over the sign, not over what's written on it
		if k == 1 and f.porch:
			continue
		TownKit.garland(st, p.call(-w, y, d + 0.14), p.call(0, y, d + 0.14), 0.16, z, dyes, rng)
		TownKit.garland(st, p.call(0, y, d + 0.14), p.call(w, y, d + 0.14), 0.16, z, dyes, rng)
		for s: float in [-1.0, 1.0]:
			TownKit.garland(st, p.call(s * (w + 0.14), y, d), p.call(s * (w + 0.14), y, -d), 0.12, x * s, dyes, rng, 0.14)
	if f.porch:
		var o: float = d + 4.0
		TownKit.garland(st, p.call(-w, S + 0.95, o + 0.06), p.call(0, S + 0.95, o + 0.06), 0.24, z, dyes, rng, 0.26)
		TownKit.garland(st, p.call(0, S + 0.95, o + 0.06), p.call(w, S + 0.95, o + 0.06), 0.24, z, dyes, rng, 0.26)
		for s: float in [-1.0, 1.0]:
			TownKit.garland(st, p.call(s * (w + 0.05), S + 0.95, d + 0.2), p.call(s * (w + 0.05), S + 0.95, o), 0.2, x * s, dyes, rng, 0.22)
			TownKit.climber(st, p.call(s * (w - 0.2), 0.0, o - 0.05), S - 0.1, x, z, dyes, rng, 0.4)
		TownKit.lace(st, p.call(-w, S - 0.12, o + 0.10), p.call(w, S - 0.12, o + 0.10), 0.40, z, TownKit.LACE)
	else:
		TownKit.lace(st, p.call(-w - 0.1, h + 0.02, d + 0.30), p.call(w + 0.1, h + 0.02, d + 0.30), 0.42, z, TownKit.LACE)
	var bulbs := []
	for s: float in [-1.0, 1.0]:
		var at: Vector3 = p.call(s * (w - 0.35), 2.85, d + (4.35 if f.porch else 0.45))
		TownKit.kind(st, TownKit.BRASS)
		TownKit.tube(st, at + Vector3(0, -0.35, 0) - z * 0.40, at + Vector3(0, -0.08, 0), 0.03, 0.02, TownKit.GOLD, 6)
		bulbs.append([Transform3D(Basis(z, 0.35) * Basis().scaled(Vector3.ONE * 0.85), at), Color(rng.randf(), rng.randf(), 0, 0)])
	var had: Array = _bulbs.get(id, [])
	had.append_array(bulbs)
	_bulbs[id] = had


## The second: brass, and slow light in glass.
func _brass(st: SurfaceTool, f: Dictionary, xf: Transform3D, id: String, luck: int) -> void:
	var w: float = f.w
	var d: float = f.d
	var h: float = f.h
	var along: Vector3 = f.along
	var half: float = (w if along.x != 0.0 else d) * (1.0 if f.roof == "roof_auto" or f.roof == "" else 0.02)
	var p := func(a: float, y: float, c: float) -> Vector3: return xf * Vector3(a, y, c)
	if f.roof in ["roof_auto", "roof_hip"]:
		if half > 1.0:
			var end := along * half
			TownKit.cresting(st, xf * (-end + Vector3(0, f.top + 0.06, 0)), xf * (end + Vector3(0, f.top + 0.06, 0)), 0.34, TownKit.GOLD)
			for s: float in [-1.0, 1.0]:
				TownKit.finial(st, xf * (along * s * (half + 0.05) + Vector3(0, f.top, 0)), 1.0, TownKit.LIGHT)
		else:
			TownKit.finial(st, xf * Vector3(0, f.top - 0.1, 0), 1.6, TownKit.LIGHT)
	# A pipe up the side of it, and across to the front.
	var s := -1.0 if luck % 2 == 0 else 1.0
	var out: float = s * (w + 0.22)
	TownKit.pipe(st, [p.call(out, 0.1, -d + 0.5), p.call(out, h - 0.45, -d + 0.5), p.call(out, h - 0.45, d + 0.30), p.call(s * (w - 0.3), h - 0.10, d + 0.46)], 0.07)
	TownKit.lace(st, p.call(-w - 0.05, h + 0.10, -d - 0.02 + (d + 0.36) * 2.0 - d), p.call(w + 0.05, h + 0.10, d + 0.34), 0.20, xf.basis.z, TownKit.GOLD, TownKit.BRASS)
	var cogs: Array = _cogs.get(id, [])
	var face := xf.basis
	for one: Array in [[s * (w - 0.10), h + 0.30, 0.60, 0.030], [s * (w - 1.08), h + 0.42, 0.42, -0.042], [s * (w - 1.80), h + 0.30, 0.32, 0.055]]:
		cogs.append([Transform3D(face.scaled_local(Vector3.ONE * one[2]), p.call(one[0], one[1], d + 0.62)), Color(one[3] + 0.0, 0.3 * luck, 0, 0)])
	_cogs[id] = cogs


## A tower is only a tile wide: it has something round its neck, and up two of its corners.
func _tower(st: SurfaceTool, f: Dictionary, xf: Transform3D, id: String, luck: int, far: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var dyes: Array = DYES[id]
	var w: float = f.w + 0.14
	var h: float = f.h
	var which: String = ["gate_w", "gate_e"][(luck - 60) % 2] if id == "gate" else id
	if Town.BUILDINGS.get(which, {}).get("round", false):
		_round(st, f, which, dyes, rng, far)
		return
	var turns := [Basis(), Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0)]
	for i in 4:
		var on: Transform3D = xf * Transform3D(turns[i], Vector3.ZERO)
		var n := on.basis.z
		TownKit.garland(st, on * Vector3(-w, h - 0.25, w), on * Vector3(w, h - 0.25, w), 0.22, n, dyes, rng, 0.24)
		TownKit.garland(st, on * Vector3(-w, S + 0.1, w), on * Vector3(w, S + 0.1, w), 0.12, n, dyes, rng, 0.14)
		TownKit.climber(st, on * Vector3(w - 0.4, 0, w - 0.02), h * (0.9 if i % 2 == 0 else 0.6), on.basis.x, n, dyes, rng, 0.45)
		if far >= 2:
			TownKit.lace(st, on * Vector3(-w - 0.1, h + 0.05, w + 0.12), on * Vector3(w + 0.1, h + 0.05, w + 0.12), 0.34, n, TownKit.GOLD, TownKit.BRASS)
	if far >= 2:
		TownKit.pipe(st, [xf * Vector3(-w - 0.08, 0.1, -w + 0.5), xf * Vector3(-w - 0.08, h - 0.5, -w + 0.5)], 0.07)
		var cogs: Array = _cogs.get(id, [])
		for one: Array in [[-0.7, h - 1.35, 0.62, 0.030], [0.34, h - 1.05, 0.42, -0.044]]:
			cogs.append([Transform3D(xf.basis.scaled_local(Vector3.ONE * one[2]), xf * Vector3(one[0], one[1], w + 0.12)), Color(one[3], 0.2, 0, 0)])
		_cogs[id] = cogs


## The same for a round one: garlands all the way round, roses up the wall, and its cogs over the road.
func _round(st: SurfaceTool, f: Dictionary, id: String, dyes: Array, rng: RandomNumberGenerator, far: int) -> void:
	var mid := Town.center(id)
	var gate := id != TownObservatory.ID
	var spot := func(a: float, r: float, y: float) -> Vector3: return TownGate.spot(id, a, r, y) if gate else TownObservatory.tower().spot(a, r, y)
	for ring: Array in [[8.55, 4.42, 0.16, 0.24], [4.75, 4.16, 0.10, 0.14]] if gate else [[10.15, 3.98, 0.16, 0.22], [4.75, 4.0, 0.10, 0.14]]:
		for k in 16:
			var a := 22.5 * k
			TownKit.garland(st, mid + spot.call(a, ring[1], ring[0]), mid + spot.call(a + 22.5, ring[1], ring[0]), ring[2], spot.call(a + 11.25, 1.0, 0.0), dyes, rng, ring[3])
	for one: Array in [[60.0, 5.6], [150.0, 7.4], [213.0, 5.2], [330.0, 3.8]]:
		var n: Vector3 = spot.call(one[0], 1.0, 0.0)
		TownKit.climber(st, mid + n * (4.14 if gate else 3.98), one[1], n.cross(Vector3.UP), n, dyes, rng, 0.45)
	if far >= 2:
		var key := "gate" if gate else id
		var cogs: Array = _cogs.get(key, [])
		for one: Array in [[164.0, 3.6, 0.62, 0.030], [176.0, 3.9, 0.42, -0.044]] if gate else [[24.0, 3.9, 0.62, 0.030], [36.0, 4.2, 0.42, -0.044]]:
			var n: Vector3 = spot.call(one[0], 1.0, 0.0)
			cogs.append([Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)).scaled_local(Vector3.ONE * one[2]), mid + spot.call(one[0], 4.24 if gate else 4.10, one[1])), Color(one[3], 0.2, 0, 0)])
		_cogs[key] = cogs


## Roses from one side of the gate to the other.
func _arch(st: SurfaceTool, far: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := Vector3.INF
	for i in 15:
		var a := PI * i / 14.0
		var on := Vector3(cos(a) * 3.9, 4.6 + sin(a) * 2.7, -59.7)
		if last != Vector3.INF:
			TownKit.kind(st, TownKit.BRASS)
			TownKit.tube(st, last, on, 0.07, 0.07, TownKit.GOLD, 7)
			TownKit.garland(st, last, on, 0.0, Vector3(0, 0, 1), DYES.gate, rng, 0.42)
			TownKit.garland(st, last - Vector3(0, 0, 0.2), on - Vector3(0, 0, 0.2), 0.0, Vector3(0, 0, -1), DYES.gate, rng, 0.42)
		last = on
	if far >= 2:
		TownKit.kind(st, TownKit.GLOW)
		for i in 9:
			var a := PI * (i + 1) / 10.0
			TownKit.ball(st, Vector3(cos(a) * 3.35, 4.6 + sin(a) * 2.15, -59.7), Vector3.ONE * 0.10, TownKit.LIGHT if i % 2 == 0 else Color("ffd6e8"), 8)


func _market(st: SurfaceTool, far: int, root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var tops := []
	for i in Town.STALLS.size():
		var s: Vector3 = Town.STALLS[i] - Town.PLAZA
		var to := -s.normalized()
		var xf := Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), s)
		var n := -xf.basis.z
		TownKit.garland(st, xf * Vector3(-1.1, 2.42, -0.74), xf * Vector3(1.1, 2.42, -0.74), 0.16, n, DYES.market, rng, 0.2)
		TownKit.garland(st, xf * Vector3(-1.05, 0.88, -0.56), xf * Vector3(1.05, 0.88, -0.56), 0.24, n, DYES.market, rng, 0.14)
		for q: float in [-1.0, 1.0]:
			TownKit.climber(st, xf * Vector3(q, 0, -0.50), 2.4, xf.basis.x, n, DYES.market, rng, 0.28)
		if far >= 2:
			TownKit.kind(st, TownKit.BRASS)
			TownKit.tube(st, xf * Vector3(0, 2.6, 0.1), xf * Vector3(0, 3.5, 0.0), 0.04, 0.03, TownKit.GOLD, 7)
			tops.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.12), Town.PLAZA + xf * Vector3(0, 3.55, 0)), Color(0.004, i * 0.17, 0, 0)])
	if not tops.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = TownKit.canopy()
		mm.instance_count = tops.size()
		for i in tops.size():
			mm.set_instance_transform(i, root.transform.affine_inverse() * tops[i][0])
			mm.set_instance_custom_data(i, tops[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _turning
		root.add_child(mmi)


## Tulips on every post, and then the ones that don't need a post.
func _light_up(far: int, root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var out := []
	for i in POSTS.size():
		var up: float = clampf((-42.0 - POSTS[i].z) / 110.0, 0.0, 1.0)       # up the hill, one after another
		out.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.25), POSTS[i] + Vector3(0, 3.72, 0)), Color(up, rng.randf(), 0, 0)])
	_bulbs["lamps"] = out
	if far < 2:
		return
	var spots := []
	for i in 130:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := Vector3(cos(a) * 44.0 * r, 0, -118.0 + sin(a) * 46.0 * r)
		p.y = maxf(Island.height(p.x, p.z), 0.0) + rng.randf_range(2.2, 6.5)
		spots.append([Transform3D(Basis(), p), Color(rng.randf(), rng.randf(), 0, 0)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mm.mesh = quad
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i][0])
		mm.set_instance_custom_data(i, spots[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _motes
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-60, -2, -180), Vector3(120, 30, 130))
	root.add_child(mmi)


# ---- the moment it goes up ----

func _celebrate(id: String, _level: int) -> void:
	if not _drawn.has(id):
		return
	for part in _drawn[id][1].get_children():
		if part is MeshInstance3D:
			part.set_instance_shader_parameter("grow", 0.0)
			part.create_tween().tween_method(func(k: float): part.set_instance_shader_parameter("grow", k), 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	var at := middle(id)
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 4.0
	p.one_shot = true
	p.explosiveness = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5, 3, 5)
	p.direction = Vector3.UP
	p.spread = 60.0
	p.gravity = Vector3(0, -0.5, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.4
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.mesh = SpellLight._star_of(0.13)
	p.material_override = SpellLight.paint(Color("ffe9bd"))
	add_child(p)
	p.global_position = at + Vector3(0, 4, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## About where a place is, for looking at.
static func middle(id: String) -> Vector3:
	match id:
		"lamps":
			return Vector3(0, 0, -108)
		"market":
			return Town.PLAZA
		"houses":
			return Town.center("house3")
		"gate":
			return Vector3(0, 0, -62)
	return Town.center(id)
