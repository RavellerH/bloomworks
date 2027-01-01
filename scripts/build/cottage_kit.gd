class_name CottageKit
extends RefCounted
## What house pieces look like in the "cottage" material: oak posts and braces round lime plaster, a
## stone foot, plank doors, small panes with shutters, and clay tiles laid one by one. Sizes and slots
## are those of structures.gd; painted faces keep the player's paint.

const T := 4.0
const S := 3.0
const WALL := 0.2
const OAK := [Color("6b4a36"), Color("74523c"), Color("624331")]
const LIME := Color("f6ecdc")
const STONES := [Color("a79f95"), Color("b3aba0"), Color("989189"), Color("beb6aa"), Color("a69a8c")]
const CLAY := [Color("8f6350"), Color("80564a"), Color("9b7059"), Color("8a6254"), Color("745045"), Color("937060")]
const SHUTTER := Color("5e7f8c")
const IRON := Color("3a3740")
static var _pane: ShaderMaterial
static var _looked := 0

## half width, foot and head of each opening
const LIFT := 0.16             # how much higher the roof sits, to clear the heads of the posts
const HOLES := {
	"wall_window": [0.62, 0.95, 2.25], "wall_window_box": [0.62, 0.95, 2.25], "wall_window_wide": [1.18, 0.95, 2.25],
	"wall_door": [0.55, 0.0, 2.2], "wall_door_glass": [0.55, 0.0, 2.2], "wall_door_double": [0.95, 0.0, 2.25],
}


static func _put(out: Array, size: Vector3, dye: Color, at: Vector3, turn := Basis()) -> void:
	out.append([Palette.box_shape(size.snappedf(0.001), dye), Transform3D(turn, at)])


static func _beam(out: Array, a: Vector3, b: Vector3, wide: float, deep: float, dye: Color) -> void:
	var way := (b - a).normalized()
	_put(out, Vector3(wide, a.distance_to(b), deep), dye, (a + b) * 0.5, Basis(way.cross(Vector3.BACK), way, Vector3.BACK))


## Joins parts into one mesh about its own middle, so that it can fly in on its own.
static func _join(root: Node3D, parts: Array) -> MeshInstance3D:
	if parts.is_empty():
		return null
	var mid := Vector3.ZERO
	for part: Array in parts:
		mid += part[1].origin / parts.size()
	var st := SurfaceTool.new()
	for part: Array in parts:
		st.append_from(Near.of(part[0]), 0, Transform3D(part[1].basis, part[1].origin - mid))
	var mi := MeshInstance3D.new()
	mi.mesh = Near.commit(st)
	mi.material_override = Palette.craft()
	mi.position = mid
	root.add_child(mi)
	return mi


static func _solid(root: Node3D, size: Vector3, at: Vector3, key: String) -> void:
	if key != "":
		var shape := BoxShape3D.new()
		shape.size = size
		StructureView._add_collider(root, shape, at, key)


static func _luck(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	return rng


## A row of stones from `a` to `b`, `high` tall and `deep` through, its foot at their height.
static func _course(out: Array, a: Vector3, b: Vector3, high: float, deep: float, rng: RandomNumberGenerator, least := 0.42, most := 0.78) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / long
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	var s := 0.0
	while s < long - 0.01:
		var one := snappedf(rng.randf_range(least, most), 0.06)
		if long - s - one < least * 0.6:
			one = long - s
		_put(out, Vector3(one - 0.014, high - 0.014, deep + rng.randi_range(0, 2) * 0.02), STONES[rng.randi() % STONES.size()], a + way * (s + one * 0.5) + Vector3(0, high * 0.5, 0), turn)
		s += one


## `outside` is which way the shutters and the sill look: 1 for the front face (+Z), -1 for the back.
static func wall(root: Node3D, type: String, faces: Dictionary, plain: bool, outside: float, key: String) -> void:
	var rng := _luck(key)
	var hole: Array = HOLES.get(type, [])
	var w: float = hole[0] if hole else 0.0
	var y0: float = hole[1] if hole else 0.0
	var y1: float = hole[2] if hole else 0.0
	var spans := [[-T / 2, T / 2, 0.0, S]]
	if hole:
		spans = [[-T / 2, -w, 0.0, S], [w, T / 2, 0.0, S], [-w, w, y1, S]]
		if y0 > 0.0:
			spans.append([-w, w, 0.0, y0])
	var lime := []
	for s: Array in spans:
		if plain:
			var size := Vector3(s[1] - s[0], s[3] - s[2], WALL)
			var at := Vector3((s[0] + s[1]) / 2, (s[2] + s[3]) / 2, 0)
			_put(lime, size, LIME, at)
			_solid(root, size, at, key)
		else:
			StructureView._wall_box(root, s[0], s[1], s[2], s[3], faces, OAK[0], key)
	_join(root, lime)

	var foot := []
	var gaps := [[-T / 2, -w], [w, T / 2]] if hole and y0 == 0.0 else [[-T / 2, T / 2]]
	if _stands_on_another(key):                                   # upstairs it's a sill on the ends of the joists
		for g: Array in gaps:
			_put(foot, Vector3(g[1] - g[0] - (0.14 if gaps.size() == 2 else 0.28), 0.24, 0.29), OAK[rng.randi() % 3], Vector3((g[0] + g[1]) / 2, 0.13, 0))
		for i in 7:
			_put(foot, Vector3(0.15, 0.17, 0.34), OAK[rng.randi() % 3], Vector3(-1.5 + i * 0.5, -0.105, outside * 0.12))
		gaps = [] if gaps.size() == 1 else gaps
	for g: Array in [] if not foot.is_empty() else gaps:
		for row in 2:
			_course(foot, Vector3(g[0], row * 0.18, 0), Vector3(g[1], row * 0.18, 0), 0.18, 0.33 - row * 0.03, rng)
	_join(root, foot)

	if gaps.is_empty():
		gaps = [[-T / 2, T / 2]]
	var along := key.ends_with("|1")
	for s: float in [-1.0, 1.0]:                                # the posts at its two ends stand where the next wall's do
		var thick := 0.300 - (0.016 if along else 0.0) - (0.008 if s < 0.0 else 0.0)
		var post := []
		_put(post, Vector3(thick, S, thick), OAK[0], Vector3(s * T / 2, S / 2, 0))
		_join(root, post)
	var frame := []
	_put(frame, Vector3(T - 0.28, 0.22, 0.27), OAK[rng.randi() % 3], Vector3(0, S - 0.115, 0))
	for g: Array in gaps:
		_put(frame, Vector3(g[1] - g[0] - (0.14 if gaps.size() == 2 else 0.28), 0.13, 0.28), OAK[rng.randi() % 3], Vector3((g[0] + g[1]) / 2, 0.42, 0))
	if hole:
		for s: float in [-1.0, 1.0]:
			_put(frame, Vector3(0.15, S - 0.7, 0.262), OAK[rng.randi() % 3], Vector3(s * (w + 0.075), 0.48 + (S - 0.7) / 2, 0))
			if w < 1.0:
				_beam(frame, Vector3(s * 1.80, 1.50, 0), Vector3(s * (w + 0.16), 0.50, 0), 0.13, 0.25, OAK[rng.randi() % 3])
		_put(frame, Vector3(2 * w + 0.02, 0.16, 0.27), OAK[rng.randi() % 3], Vector3(0, y1 + 0.08, 0))
	else:
		_put(frame, Vector3(0.16, S - 0.7, 0.262), OAK[rng.randi() % 3], Vector3(0, 0.48 + (S - 0.7) / 2, 0))
		for s: float in [-1.0, 1.0]:
			_beam(frame, Vector3(s * 1.78, 0.52, 0), Vector3(s * 0.12, 2.74, 0), 0.14, 0.25, OAK[rng.randi() % 3])
	_join(root, frame)
	if type.begins_with("wall_window"):
		_window(root, w, y0, y1, outside, key)
		if type == "wall_window_box":
			_flowers(root, w, y0, outside, rng)
	elif hole:
		_door(root, type, w, y1, outside, key)


static func _stands_on_another(key: String) -> bool:
	if key == "":
		return false
	var s := key.split("|")
	var type: String = Structures.pieces.get("%s|%s|%d|%s|%s" % [s[0].replace("slant", "diag"), s[1], s[2].to_int() - 1, s[3], s[4]], {}).get("type", "")
	return type.begins_with("wall") or type == "opening"


## Two posts, a beam, and a brace in each corner: where one house goes on into the next.
static func opening(root: Node3D, key: String) -> void:
	var rng := _luck(key)
	var oak := []
	var along := key.ends_with("|1")
	for s: float in [-1.0, 1.0]:
		var thick := 0.300 - (0.016 if along else 0.0) - (0.008 if s < 0.0 else 0.0)
		_put(oak, Vector3(thick, S, thick), OAK[0], Vector3(s * T / 2, S / 2, 0))
		_beam(oak, Vector3(s * 1.86, 2.02, 0), Vector3(s * 1.12, 2.76, 0), 0.13, 0.17, OAK[rng.randi() % 3])
		_solid(root, Vector3(0.3, S, 0.3), Vector3(s * (T / 2 - 0.02), S / 2, 0), key)
	_put(oak, Vector3(T - 0.28, 0.28, 0.27), OAK[rng.randi() % 3], Vector3(0, S - 0.145, 0))
	_solid(root, Vector3(T, 0.28, 0.27), Vector3(0, S - 0.145, 0), key)
	_join(root, oak)


static func _window(root: Node3D, w: float, y0: float, y1: float, outside: float, key: String) -> void:
	var sash := []
	var mid := (y0 + y1) / 2
	var tall := y1 - y0
	var leaves := 2 if w < 1.0 else 4
	for k in leaves + 1:
		_put(sash, Vector3(0.07, tall, 0.10), OAK[2], Vector3(lerpf(-w + 0.035, w - 0.035, k / float(leaves)), mid, 0))
	for y: float in [y0 + 0.035, y1 - 0.035]:
		_put(sash, Vector3(2 * w, 0.07, 0.10), OAK[2], Vector3(0, y, 0))
	for k in 3:
		_put(sash, Vector3(2 * w - 0.1, 0.028, 0.045), OAK[2], Vector3(0, lerpf(y0, y1, (k + 1) / 4.0), 0))
	for k in leaves:
		_put(sash, Vector3(0.028, tall - 0.1, 0.045), OAK[2], Vector3(lerpf(-w, w, (k + 0.5) / leaves), mid, 0))
	_put(sash, Vector3(2 * w + 0.34, 0.09, 0.40), OAK[1], Vector3(0, y0 - 0.03, outside * 0.06))
	_join(root, sash)
	var pane := QuadMesh.new()
	pane.size = Vector2(2 * w, tall)
	var glass := MeshInstance3D.new()
	glass.mesh = pane
	glass.material_override = _glass()
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(0, mid, 0)
	glass.rotation.y = 0.0 if outside > 0.0 else PI
	root.add_child(glass)
	_solid(root, Vector3(2 * w, tall, 0.04), Vector3(0, mid, 0), key)
	for s: float in [-1.0, 1.0]:
		var shutter := []
		var x := s * (w + 0.36)
		for k in 3:
			_put(shutter, Vector3(0.135, tall + 0.04, 0.035), SHUTTER.darkened(0.05 * ((k + int(s)) % 2)), Vector3(x + (k - 1) * 0.14, mid, outside * 0.165))
		for y: float in [y0 + 0.24, y1 - 0.24]:
			_put(shutter, Vector3(0.41, 0.09, 0.03), SHUTTER.darkened(0.12), Vector3(x, y, outside * 0.193))
			_put(shutter, Vector3(0.16, 0.035, 0.02), IRON, Vector3(s * (w + 0.18), y, outside * 0.213))
		_join(root, shutter)


## Clear by day; and from outside there's a light in it in the evening.
static func _glass() -> ShaderMaterial:
	if _pane == null:
		_pane = ShaderMaterial.new()
		_pane.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float lit = 0.0;
void fragment() {
	float glow = FRONT_FACING ? lit : 0.0;
	float rim = 1.0 - smoothstep(0.0, 0.75, length((UV - vec2(0.5, 0.45)) * vec2(1.0, 0.8)));
	ALBEDO = mix(vec3(0.42, 0.52, 0.56), vec3(0.5, 0.3, 0.12), glow);
	ALPHA = mix(0.22, 0.90, glow);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = vec3(1.0, 0.56, 0.22) * glow * (0.55 + 0.75 * rim);
}
")
	return _pane


static func evening() -> void:
	if _pane and Time.get_ticks_msec() - _looked > 900:
		_looked = Time.get_ticks_msec()
		var h := Town.hour()
		_pane.set_shader_parameter("lit", maxf(smoothstep(17.0, 18.8, h) * smoothstep(23.6, 23.0, h), smoothstep(5.4, 6.0, h) * smoothstep(8.2, 7.4, h)))


static func _flowers(root: Node3D, w: float, y0: float, outside: float, rng: RandomNumberGenerator) -> void:
	var box := []
	var z := outside * 0.36
	var y := y0 - 0.20
	for s: float in [-1.0, 1.0]:
		_put(box, Vector3(2 * w + 0.1, 0.22, 0.03), OAK[1], Vector3(0, y, z + s * 0.12))
		_put(box, Vector3(0.03, 0.22, 0.24), OAK[0], Vector3(s * (w + 0.04), y, z))
		_beam(box, Vector3(s * w * 0.7, y - 0.12, z), Vector3(s * w * 0.7, y - 0.36, outside * 0.12), 0.05, 0.05, OAK[2])
	_put(box, Vector3(2 * w + 0.04, 0.16, 0.22), Color("4a3428"), Vector3(0, y, z))
	_join(root, box)
	_blooms(root, w, y, z, outside, rng)


## A row of leaves and flowers, `w` to each side; as tall as `big` says when they stand in a bed.
static func _blooms(root: Node3D, w: float, y: float, z: float, outside: float, rng: RandomNumberGenerator, big := 1.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := int(w * 34.0)
	for k in many:
		var at := Vector3(lerpf(-w, w, (k + rng.randf()) / many), y + 0.06, z + rng.randf_range(-0.08, 0.10) * 1.0)
		var tip := at + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.08, 0.26) * big, outside * rng.randf_range(-0.04, 0.16))
		if k % 4 == 0 and big == 1.0:                                                        # some hang over the edge
			tip = at + Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.16, 0.02), outside * 0.17)
		var side := (tip - at).cross(Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1))).normalized() * rng.randf_range(0.035, 0.06)
		var green: Color = [Color("5c7d46"), Color("6d8f50"), Color("4d6e40")][k % 3]
		var n := Vector3(0, 0.8, outside * 0.6)
		var mid := at.lerp(tip, 0.55) + Vector3(0, 0.02, 0)
		for face: float in [1.0, -1.0]:
			Palette._facet(st, [at, mid + side, tip, mid - side], [n * face, n * face, n * face, n * face], [Vector2.ZERO, Vector2(0.05, 0.05), Vector2(0, 0.1), Vector2(-0.05, 0.05)], Palette._tone(green, 6))
		if k % 2 == 0:
			var dye: Color = [Color("d9708f"), Color("f1ead8"), Color("c9a4dc"), Color("e7b45a")][rng.randi() % 4]
			var up := Vector3(0, 0.75, outside * 0.65).normalized()
			var u := up.cross(Vector3.RIGHT).normalized()
			for petal in 5:
				var a := TAU * petal / 5.0 + rng.randf()
				var o := (Vector3.RIGHT * cos(a) + u * sin(a)) * 0.042
				var q := up.cross(o).normalized() * 0.021
				var c := tip + up * 0.015
				Palette._facet(st, [c, c + o * 0.6 + q, c + o + up * 0.008, c + o * 0.6 - q], [up, up, up, up], [Vector2.ZERO, Vector2(0.02, 0.02), Vector2(0, 0.04), Vector2(-0.02, 0.02)], Palette._tone(dye, 4))
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = Near.commit(st)
	mi.material_override = Palette.craft()
	root.add_child(mi)


static func _door(root: Node3D, type: String, w: float, y1: float, outside: float, key: String) -> void:
	var step := []
	_put(step, Vector3(2 * w + 0.3, 0.07, 0.62), STONES[1], Vector3(0, 0.035, outside * 0.08))
	_join(root, step)
	if key != "":                                                    # up over the sill without a stumble
		var slope := ConvexPolygonShape3D.new()
		slope.points = PackedVector3Array([-w, w].reduce(func(all: Array, x: float) -> Array: return all + [Vector3(x, -1.16, outside * 1.59), Vector3(x, 0.07, outside * 0.22), Vector3(x, 0.07, outside * -0.2), Vector3(x, -0.02, outside * -0.55), Vector3(x, -0.25, 0)], []))
		StructureView._add_collider(root, slope, Vector3.ZERO, key)
	var sides := [-1.0, 1.0] if type == "wall_door_double" else [-1.0]
	for s: float in sides:
		var hinge := StructureView._hinge(root, "Hinge" if s < 0.0 else "Hinge2", s * w)
		var wide := (w if sides.size() == 2 else 2 * w) - 0.01
		var leaf := []
		var boards := maxi(3, roundi(wide / 0.2))
		var glass := type == "wall_door_glass"
		for k in boards:
			_put(leaf, Vector3(wide / boards - 0.006, 1.05 if glass else y1 - 0.09, 0.06), OAK[k % 3].lightened(0.10), Vector3(-s * wide * (k + 0.5) / boards, (1.05 if glass else y1 - 0.09) / 2 + 0.075, 0))
		if glass:
			for x: float in [0.05, wide / 2, wide - 0.05]:
				_put(leaf, Vector3(0.09, y1 - 1.10, 0.06), OAK[1], Vector3(-s * x, 1.10 + (y1 - 1.12) / 2, 0))
			for y: float in [1.16, 1.62, y1 - 0.06]:
				_put(leaf, Vector3(wide, 0.08, 0.055), OAK[1], Vector3(-s * wide / 2, y, 0))
			StructureView._box(hinge, Vector3(wide - 0.1, y1 - 1.2, 0.02), Vector3(-s * wide / 2, 1.15 + (y1 - 1.2) / 2, 0), StructureView.GLASS, "", 0.28)
		for y: float in [0.42, y1 - 0.36] if not glass else [0.35, 0.95]:
			for z: float in [-0.036, 0.036]:
				_put(leaf, Vector3(wide * 0.82, 0.055, 0.014), IRON, Vector3(-s * wide * 0.41, y, z))
		for z: float in [-0.055, 0.055]:
			_put(leaf, Vector3(0.03, 0.17, 0.03), Color("b08d4a"), Vector3(-s * (wide - 0.10), 1.08, z))
		_join(hinge, leaf)
		_solid(hinge, Vector3(wide, y1, 0.08), Vector3(-s * wide / 2, y1 / 2, 0), key)


## Stones round the edge of a floor's foot, on the sides `open` where no other one goes on. `back` undoes
## the turn of the piece itself.
static func plinth(root: Node3D, thick: float, open: Array, back: Basis, key: String) -> void:
	var rng := _luck(key)
	for d: Vector2i in open:
		var out := back * Vector3(d.x, 0, d.y)
		var way := back * Vector3(-d.y, 0, d.x)
		var stones := []
		var rows := maxi(2, ceili((thick + 0.03) / 0.36))
		for row in rows:
			var reach := T / 2 + (0.16 if absi(d.x) == 1 else 0.0)
			_course(stones, out * (T / 2 + 0.05) - way * reach + Vector3(0, -0.005 - (row + 1) * 0.36, 0), out * (T / 2 + 0.05) + way * reach + Vector3(0, -0.005 - (row + 1) * 0.36, 0), 0.36, 0.26, rng, 0.5, 1.05)
		_join(root, stones)


## Where the ground falls away under a floor it stands on oak: a post in the middle of each open side and at
## the corners, on a flat stone, with braces.
static func stilts(root: Node3D, open: Array, back: Basis, key: String) -> void:
	var rng := _luck(key)
	var oak := []
	var stone := []
	var s := key.split("|")
	var here := Vector3((s[1].to_int() + 0.5) * T, s[2].to_int() * S, (s[3].to_int() + 0.5) * T)
	var under := -0.62
	var posts := {}
	for d: Vector2i in open:
		var out := Vector3(d.x, 0, d.y)
		var way := Vector3(-d.y, 0, d.x)
		posts[out * (T / 2 - 0.2)] = way
		for o: Vector2i in open:
			if o == Vector2i(-d.y, d.x):
				posts[(out + Vector3(o.x, 0, o.y)) * (T / 2 - 0.2)] = Vector3.ZERO
		_put(oak, Vector3(T, 0.34, 0.24) if d.x == 0 else Vector3(0.232, 0.33, T), OAK[rng.randi() % 3], back * (out * (T / 2 - 0.08)) + Vector3(0, -0.40, 0), back)
	for p: Vector3 in posts:
		var at := here + p
		var foot := SkyIslands.ground(at.x, at.z) - here.y
		var tall := under + 0.05 - foot
		if tall < 0.25:
			continue
		_put(oak, Vector3(0.24, tall, 0.24), OAK[0], back * p + Vector3(0, foot + tall / 2, 0), back)
		_solid(root, Vector3(0.24, tall, 0.24), back * p + Vector3(0, foot + tall / 2, 0), key)
		_put(stone, Vector3(0.52, 0.34, 0.50), STONES[rng.randi() % STONES.size()], back * p + Vector3(0, foot + 0.02, 0), back * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
		var way: Vector3 = posts[p]
		if way != Vector3.ZERO and tall > 1.1:
			for side: float in [-1.0, 1.0]:
				var a := p + Vector3(0, under - 0.85, 0)
				var b := p + way * side * 0.85 + Vector3(0, under + 0.06, 0)
				var along := (b - a).normalized()
				var flat := way.cross(Vector3.UP).normalized()
				_put(oak, Vector3(0.13, a.distance_to(b), 0.12), OAK[1], back * ((a + b) / 2), back * Basis(along.cross(flat), along, flat))
	_join(root, oak)
	_join(root, stone)


## A rail round a floor in the open, as high as a hand.
static func veranda(root: Node3D, sides: Array, back: Basis, key: String) -> void:
	var rng := _luck(key)
	var oak := []
	for d: Vector2i in sides:
		var turn := back * Basis(Vector3.UP, atan2(d.x, d.y))
		var put := func(size: Vector3, at: Vector3, dye: Color) -> void:
			_put(oak, size, dye, turn * at, turn)
		var z := T / 2 - 0.13
		for x: float in [-T / 2 + 0.13, 0.0, T / 2 - 0.13]:
			put.call(Vector3(0.15 if d.x == 0 else 0.146, 1.06, 0.15 if d.x == 0 else 0.146), Vector3(x, 0.55, z), OAK[0])
		for x: float in [-0.97, 0.97]:
			put.call(Vector3(1.75, 0.09, 0.13), Vector3(x, 0.99, z), OAK[rng.randi() % 3])
			put.call(Vector3(1.75, 0.08, 0.08), Vector3(x, 0.20, z), OAK[rng.randi() % 3])
			for i in 5:
				put.call(Vector3(0.055, 0.72, 0.055), Vector3(x - 0.7 + i * 0.35, 0.59, z), OAK[rng.randi() % 3])
		var guard := BoxShape3D.new()
		guard.size = Vector3(T, 1.05, 0.14) if d.x == 0 else Vector3(0.14, 1.05, T)
		StructureView._add_collider(root, guard, back * Vector3(d.x * z, 0.55, d.y * z), key)
	_join(root, oak)


## What a roof stands on where there's no wall under its edge: posts, a beam and braces.
static func bare_frame(root: Node3D, d: Vector2i, deep: float, corner: bool, key: String) -> void:
	var rng := _luck(key + str(d))
	var oak := []
	var turn := Basis(Vector3.UP, atan2(d.x, d.y))
	var z := T / 2
	var thick := 0.28 if d.x == 0 else 0.268
	for s: float in [-1.0, 1.0]:
		if s < 0.0 or corner:
			_put(oak, Vector3(thick, S + deep, thick), OAK[0], turn * Vector3(s * T / 2, -(S + deep) / 2, z), turn)
			_solid(root, Vector3(0.28, S + deep, 0.28), turn * Vector3(s * T / 2, -(S + deep) / 2, z), key)
		var a := Vector3(s * 1.86, -0.98, z)
		var b := Vector3(s * 1.12, -0.24, z)
		var along := (b - a).normalized()
		_put(oak, Vector3(0.13, a.distance_to(b), 0.17), OAK[rng.randi() % 3], turn * ((a + b) / 2), turn * Basis(along.cross(Vector3.BACK), along, Vector3.BACK))
	_put(oak, Vector3(T - 0.27, 0.28, 0.25), OAK[rng.randi() % 3], turn * Vector3(0, -0.145, z), turn)
	_join(root, oak)


## Up a whole storey toward +X, between two low cheeks of stone.
static func stairs(root: Node3D, key: String) -> void:
	var rng := _luck(key)
	const MANY := 14
	var go := T / MANY
	var rise := S / MANY
	var treads := []
	var under := []
	for k in MANY:
		var x := -T / 2 + (k + 0.5) * go
		_course(treads, Vector3(x - 0.02, k * rise, -0.8), Vector3(x - 0.02, k * rise, 0.8), rise, go + 0.05, rng, 0.45, 0.9)
		if k > 0:
			_put(under, Vector3(go, k * rise, 1.56), STONES[2], Vector3(x, k * rise / 2, 0))
	_join(root, under)
	_join(root, treads)
	for s: float in [-1.0, 1.0]:
		var cheek := []
		for k in 5:
			var x := -T / 2 + (k + 0.5) * T / 5
			var high := (k + 1) * S / 5 + 0.05
			for row in ceili(high / 0.36):
				_course(cheek, Vector3(x - T / 10, high - (row + 1) * 0.36, s * 0.92), Vector3(x + T / 10, high - (row + 1) * 0.36, s * 0.92), 0.36, 0.24, rng, 0.4, 0.8)
		_join(root, cheek)
	if key != "":
		StructureView._add_collider(root, slope(-0.8, 0.8), Vector3.ZERO, key)
		for s: float in [-1.0, 1.0]:
			for k in 5:
				var high := (k + 1) * S / 5 + 0.05
				_solid(root, Vector3(T / 5, high, 0.24), Vector3(-T / 2 + (k + 0.5) * T / 5, high / 2, s * 0.92), key)


## What is underfoot on a flight: even, and just over the edge of the floor it leads to.
static func slope(a: float, b: float) -> ConvexPolygonShape3D:
	var out := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for z: float in [a, b]:
		points.append_array([Vector3(-T / 2 - 0.08, 0, z), Vector3(-T / 2 + 0.35, 0, z), Vector3(T / 2, S + 0.035, z), Vector3(T / 2 + 0.2, S + 0.035, z), Vector3(T / 2 + 0.2, S - 0.2, z)])
	out.points = points
	return out


static func _board(root: Node3D, a: Vector2, b: Vector2, high: float, z: float, key: String) -> void:
	if key != "":
		var shape := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for s: float in [-0.03, 0.03]:
			points.append_array([Vector3(a.x, a.y, z + s), Vector3(b.x, b.y, z + s), Vector3(a.x, a.y + high, z + s), Vector3(b.x, b.y + high, z + s)])
		shape.points = points
		StructureView._add_collider(root, shape, Vector3.ZERO, key)


## Oak stairs up toward +X, close along the wall on `side`: open underneath, a rail on the other side.
static func flight(root: Node3D, side: int, key: String) -> void:
	var rng := _luck(key)
	const MANY := 14
	var go := T / MANY
	var rise := S / MANY
	var tilt := Basis(Vector3.BACK, atan2(S, T))
	var long := Vector2(T, S).length()
	var treads := []
	for k in MANY:
		var x := -T / 2 + (k + 0.5) * go
		_put(treads, Vector3(go + 0.04, 0.05, 1.3), OAK[rng.randi() % 3].lightened(0.16), Vector3(x - 0.02, (k + 1) * rise - 0.025, side * 1.2))
		_put(treads, Vector3(0.025, rise - 0.05, 1.22), OAK[2].lightened(0.06), Vector3(x - go / 2 + 0.02, k * rise + (rise - 0.05) / 2, side * 1.2))
	_join(root, treads)
	var frame := []
	for z: float in [0.57, 1.82]:
		_put(frame, Vector3(long - 0.32, 0.26, 0.07), OAK[0], Vector3(0.06, S / 2 - 0.12, side * z), tilt)
	_put(frame, Vector3(0.12, 1.12, 0.12), OAK[1], Vector3(-T / 2 + 0.06, 0.56, side * 0.5))
	_put(frame, Vector3(0.17, 0.05, 0.17), OAK[2], Vector3(-T / 2 + 0.06, 1.145, side * 0.5))
	var from := Vector3(-T / 2 + 0.08, 0.98, side * 0.5)
	var to := Vector3(0.36, 0.98 + (0.36 + T / 2 - 0.08) * S / T, side * 0.5)
	_put(frame, Vector3(from.distance_to(to), 0.07, 0.09), OAK[1], (from + to) / 2, tilt)
	_join(root, frame)
	var bars := []
	for k in range(1, 8):
		for half: float in [0.25, 0.75]:
			var x := -T / 2 + (k + half) * go
			var foot := (k + 1) * rise - 0.03
			var head := 0.96 + (x + T / 2 - 0.08) * S / T
			_put(bars, Vector3(0.035, head - foot, 0.035), OAK[0], Vector3(x, (head + foot) / 2, side * 0.53))
	_join(root, bars)
	if key != "":
		var edges := [side * 0.53, side * 1.87]
		StructureView._add_collider(root, slope(edges.min(), edges.max()), Vector3.ZERO, key)
		_board(root, Vector2(-T / 2, 0), Vector2(0.36, 1.77), 1.0, side * 0.5, key)


## The rail round the top of such a flight. `open` where the next one begins.
static func balustrade(root: Node3D, side: int, open: bool, key: String) -> void:
	var parts := []
	_put(parts, Vector3(T, 0.27, 0.07), OAK[0], Vector3(0, -0.126, side * 0.53))
	var runs := [[Vector3(-T / 2 + 0.06, 0, side * 0.44), Vector3(T / 2 - 0.06, 0, side * 0.44)]]
	if not open:
		runs.append([Vector3(-T / 2 + 0.06, 0, side * 0.44), Vector3(-T / 2 + 0.06, 0, side * 1.8)])
		_put(parts, Vector3(0.12, 1.06, 0.12), OAK[1], Vector3(-T / 2 + 0.06, 0.53, side * 1.79))
	for x: float in [-T / 2 + 0.06, T / 2 - 0.06]:
		_put(parts, Vector3(0.12, 1.06, 0.12), OAK[1], Vector3(x, 0.53, side * 0.44))
		_put(parts, Vector3(0.17, 0.05, 0.17), OAK[2], Vector3(x, 1.085, side * 0.44))
	for run: Array in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var along := b - a
		var lying := Vector3(absf(along.x), 0, absf(along.z))
		var across := Vector3(0.08, 0, 0) if lying.x == 0.0 else Vector3(0, 0, 0.08)
		_put(parts, lying + across + Vector3(0, 0.06, 0), OAK[1], (a + b) / 2 + Vector3(0, 0.96, 0))
		_put(parts, lying + across * 0.7 + Vector3(0, 0.05, 0), OAK[0], (a + b) / 2 + Vector3(0, 0.12, 0))
		var many := roundi(along.length() / 0.17)
		for i in range(1, many):
			_put(parts, Vector3(0.035, 0.82, 0.035), OAK[0], a + along * i / many + Vector3(0, 0.54, 0))
		_solid(root, lying + Vector3(0.06, 1.0, 0.06), (a + b) / 2 + Vector3(0, 0.5, 0), key)
	_join(root, parts)


## A metre of steps, up toward +X: worn stones, and one even slope underfoot.
static func steps(root: Node3D, key: String) -> void:
	var rng := _luck(key)
	var stones := []
	for k in 4:
		var x := -0.5 + (k + 0.5) * 0.25
		for row in k + 1:
			var inner := row < k
			_course(stones, Vector3(x + (0.0 if inner else -0.015), row * 0.25, -0.5), Vector3(x + (0.0 if inner else -0.015), row * 0.25, 0.5), 0.25, 0.25 if inner else 0.28, rng, 0.5, 1.0)
	_join(root, stones)
	if key != "":
		var slope := ConvexPolygonShape3D.new()
		slope.points = PackedVector3Array([Vector3(-0.62, 0, -0.5), Vector3(-0.62, 0, 0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(0.5, 1.03, -0.5), Vector3(0.5, 1.03, 0.5)])
		StructureView._add_collider(root, slope, Vector3.ZERO, key)


static func chimney(root: Node3D, key: String, top: bool) -> void:
	var rng := _luck(key)
	var stones := []
	_put(stones, Vector3(0.6, 1.0, 0.6), STONES[2], Vector3(0, 0.5, 0))
	for row in 3:
		var turn := Basis(Vector3.UP, PI / 2 * (row % 2))
		for s: float in [-1.0, 1.0]:
			var cut := rng.randf_range(-0.08, 0.08)
			_course(stones, turn * Vector3(-0.41, row / 3.0, s * 0.27), turn * Vector3(0.41, row / 3.0, s * 0.27), 1 / 3.0, 0.27, rng, 0.3 + cut, 0.5)
	if top:
		_put(stones, Vector3(0.98, 0.10, 0.98), STONES[1], Vector3(0, 1.0, 0))
		_put(stones, Vector3(0.84, 0.08, 0.84), STONES[3], Vector3(0, 1.09, 0))
		for s: float in [-1.0, 1.0]:
			stones.append([Palette.cyl_shape(0.10, 0.13, 0.34, CLAY[2]), Transform3D(Basis(), Vector3(s * 0.2, 1.28, 0))])
	_join(root, stones)
	_solid(root, Vector3(0.84, 1, 0.84), Vector3(0, 0.5, 0), key)


static func _tie(out: Array, a: Vector3, b: Vector3, wide: float, high: float, dye := OAK[1]) -> void:
	var way := (b - a).normalized()
	_put(out, Vector3(wide, high, a.distance_to(b)), dye, (a + b) / 2, Basis(Vector3.UP.cross(way), Vector3.UP, way))


## The tiles of one square of a roof, and the oak that shows at its edges. `at` turns (along the ridge,
## across it, up) into where that is.
static func roof(root: Node3D, at: Callable, r: Array, a: Array, ends: Array, eaves: Array, ridge: float, lo: float, hi: float, pitch: float, paint: String, key: String, hidden := Callable(), bare := false, look := {}, cut := Rect2()) -> void:
	var rng := _luck(key)
	var slant := sqrt(1.0 + pitch * pitch)
	const ROW := 0.25
	const WIDE := 1.0 / 3.0
	const EAVE := 0.46
	var dyes: Array = look.get("roof", CLAY)
	var wood: Array = look.get("post", OAK)
	if paint != "":
		var own := StructureView.paint_color(paint, "")
		dyes = [own, own.darkened(0.06), own.lightened(0.05), own.darkened(0.11), own.lightened(0.02), own.darkened(0.03)]
	for side: float in [-1.0, 1.0]:                                  # up from the one eave, and from the other
		var from := (lo - EAVE) if side < 0.0 else (hi + EAVE)
		var rows := ceili((ridge - lo + EAVE) / ROW)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := 0
		for k in rows:
			var low := from - side * k * ROW
			var mid := low - side * ROW * 0.5
			if mid < a[0] - (EAVE if eaves[0] else 0.0) or mid >= a[1] + (EAVE if eaves[1] else 0.0):
				continue
			var top := low - side * ROW * 1.3
			top = minf(top, ridge) if side < 0.0 else maxf(top, ridge)
			var col := -1
			while r[0] + col * WIDE < r[1] + 0.3:
				var x0: float = r[0] + (col + 0.5 * (k % 2)) * WIDE
				var x1 := x0 + WIDE
				col += 1
				x0 = maxf(x0, r[0] - (0.30 if ends[0] else 0.0))
				x1 = minf(x1, r[1] + (0.30 if ends[1] else 0.5 * WIDE * (k % 2)))
				if not ends[0] and x0 < r[0] + 0.5 * WIDE * (k % 2) - 0.01:
					continue
				if x1 - x0 < 0.06:
					continue
				var lift := 0.055 + rng.randf() * 0.022
				var slip := -side * rng.randf() * -0.022
				var dye: Color = dyes[rng.randi() % dyes.size()]
				if hidden.is_valid() and hidden.call((x0 + x1) / 2, mid):
					continue
				var n: Vector3 = at.call(0.0, side * pitch / slant, 1.0 / slant) - at.call(0.0, 0.0, 0.0)
				var spans := [[x0, x1]]
				if cut.has_area() and mid > cut.position.y and mid < cut.end.y:            # round a window
					spans = [[x0, minf(x1, cut.position.x)], [maxf(x0, cut.end.x), x1]].filter(func(s: Array) -> bool: return s[1] - s[0] > 0.03)
				for span: Array in spans:
					x0 = span[0]
					x1 = span[1]
					var p := [at.call(x0 + 0.006, low + slip, pitch * ((low + slip - from) * -side - EAVE)) + n * lift, at.call(x1 - 0.006, low + slip, pitch * ((low + slip - from) * -side - EAVE)) + n * lift,
						at.call(x1 - 0.006, top, pitch * ((top - from) * -side - EAVE)) + n * 0.012, at.call(x0 + 0.006, top, pitch * ((top - from) * -side - EAVE)) + n * 0.012]
					var uv := Vector2(rng.randf(), rng.randf()) * 7.0
					var face: Vector3 = at.call(0.0, side, 0.0) - at.call(0.0, 0.0, 0.0)
					Palette._facet(st, p, [n, n, n, n], [uv, uv + Vector2(WIDE, 0), uv + Vector2(WIDE, 0.3), uv + Vector2(0, 0.3)], Palette._tone(dye, 3))
					Palette._facet(st, [p[0] - n * 0.05, p[1] - n * 0.05, p[1], p[0]], [face, face, face, face], [uv, uv + Vector2(WIDE, 0), uv + Vector2(WIDE, 0.05), uv + Vector2(0, 0.05)], Palette._tone(dye.darkened(0.28), 3))
				any += 1
		if any > 0:
			st.index()
			var mi := MeshInstance3D.new()
			mi.mesh = Near.commit(st)
			mi.material_override = Palette.craft()
			root.add_child(mi)
	if bare:
		return
	var oak := []
	var along: Vector3 = at.call(1.0, 0.0, 0.0) - at.call(0.0, 0.0, 0.0)
	var cross: Vector3 = at.call(0.0, 1.0, 0.0) - at.call(0.0, 0.0, 0.0)
	for e in 2:
		if ends[e]:
			var x: float = r[e] + (0.27 if e == 1 else -0.27)
			for side: float in [-1.0, 1.0]:                          # boards up the gable
				var p0 := maxf(a[0] - (0.44 if eaves[0] else 0.0), lo - 0.44 if side < 0.0 else ridge)
				var p1 := minf(a[1] + (0.44 if eaves[1] else 0.0), ridge if side < 0.0 else hi + 0.44)
				if p1 - p0 > 0.05:
					var y := func(q: float) -> float: return pitch * ((q - lo) if side < 0.0 else (hi - q)) - 0.10
					var one: Vector3 = at.call(x, p0, y.call(p0))
					var two: Vector3 = at.call(x, p1, y.call(p1))
					var way := (two - one).normalized()
					_put(oak, Vector3(0.07, 0.25, one.distance_to(two) + 0.02), wood[0], (one + two) / 2, Basis(along, way.cross(along).normalized(), way))
			var s := ceilf(a[0])                                      # studs in it
			while s <= a[1] + 0.01:
				var tall: float = pitch * ((hi - lo) / 2 - absf(s - ridge)) - 0.12
				if tall > 0.25 and (s < a[1] - 0.01 or eaves[1]):
					_put(oak, Vector3(0.262, tall, 0.14) if absf(along.x) > 0.5 else Vector3(0.14, tall, 0.262), wood[int(s) & 1], at.call(r[e], s, tall / 2))
				s += 1.0
			if a[0] < ridge + 0.01 or a[1] > ridge - 0.01:
				var y := pitch * (hi - lo) / 2 * 0.52
				var reach := (hi - lo) / 2 * 0.46
				var p0 := maxf(a[0], ridge - reach)
				var p1 := minf(a[1], ridge + reach)
				if p1 - p0 > 0.1:
					var size := Vector3(0.272, 0.15, p1 - p0) if absf(along.x) > 0.5 else Vector3(p1 - p0, 0.15, 0.272)
					_put(oak, size, wood[1], at.call(r[e], (p0 + p1) / 2, y))
	for e in 2:
		if eaves[e]:                                                 # the ends of the rafters
			var edge: float = (lo - 0.30) if e == 0 else (hi + 0.30)
			var x: float = r[0] + 0.25
			while x < r[1]:
				var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
				_put(oak, Vector3(0.09, 0.12, 0.42), wood[2], at.call(x, edge + (0.09 if e == 0 else -0.09), -0.21 * pitch / 0.7 - 0.16), turn)
				x += 0.5
	for e in 2:                                                       # a beam across from wall to wall
		if ends[e]:
			_tie(oak, at.call(r[e], a[0], -0.005), at.call(r[e], a[1], -0.005), 0.24, 0.33, wood[1])
	if not ends[0]:
		_tie(oak, at.call(r[0], a[0], -0.14), at.call(r[0], a[1], -0.14), 0.20, 0.22, wood[1])
		if a[0] < ridge and ridge < a[1] or is_equal_approx(ridge, a[1]):
			var tall := pitch * (hi - lo) / 2 - 0.1
			_put(oak, Vector3(0.18, tall, 0.18), wood[1], at.call(r[0], ridge, tall / 2 - 0.05))
	_join(root, oak)
	if a[0] <= ridge and ridge < a[1] or (eaves[1] and is_equal_approx(ridge, a[1])):
		var caps := []
		var x: float = r[0] - (0.28 if ends[0] else 0.0)
		var till: float = r[1] + (0.28 if ends[1] else 0.0)
		var many := roundi((till - x) / 0.42)
		for k in many:
			var one := (till - x) / many
			var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP)) * Basis(Vector3.RIGHT, PI / 4)
			_put(caps, Vector3(one + 0.03, 0.17, 0.17), dyes[rng.randi() % dyes.size()], at.call(x + one * (k + 0.5), ridge, pitch * (hi - lo) / 2 + 0.01 + 0.012 * (k % 2)), turn)
		_join(root, caps)
