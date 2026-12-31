class_name Countryside
extends Node3D
## What Moonwell lives on, round about it: the fields on the eastern shelf, two windmills, the
## watermill and the bridge on the river, the rill that runs from the terrace wall past the garden, and
## the smithy at the old mine. Models from tools/blender/make_sites.py.

const MODELS := "res://assets/sites/%s.glb"
## Kept clear of trees and bushes: [centre, radius].
const CLEAR := [[Vector2(80, -95), 19.0], [Vector2(84, -121), 6.0], [Vector2(-60, -57), 6.0], [Vector2(-89.5, -25), 6.0], [Vector2(-104, -115), 4.0], [Vector2(-77, -115), 4.0]]
const WINDMILLS := [[Vector2(84, -121), -0.55], [Vector2(-60, -57), 0.75]]
const MILL := Vector3(-89.5, -0.45, -25)
const BRIDGE := Vector3(-90.5, 4.35, -115)
const SMITHY := Vector3(54.6, 8.0, -188.6)
## Plots: [north-west corner, how far east, how far south, crop, metres between plants, between rows].
const PLOTS := [
	[Vector2(65, -110), 13.0, 9.0, "wheat", 0.55, 0.62], [Vector2(81, -110), 13.0, 9.0, "wheat", 0.55, 0.62],
	[Vector2(65, -98), 13.0, 6.6, "cabbage", 0.72, 1.1], [Vector2(81, -98), 13.0, 6.6, "moonroot", 0.62, 1.1],
	[Vector2(65, -88.6), 13.0, 6.6, "pumpkin", 1.25, 1.65], [Vector2(81, -88.6), 13.0, 6.6, "wheat", 0.55, 0.62],
]
## The rill's way, from the spout in the terrace wall past the garden beds to its basin.
const RILL := [[Vector2(41.6, -132.0), Vector2(42.0, -125.0), Vector2(39.6, -119.4), Vector2(37.2, -112.0), Vector2(36.8, -105.4), Vector2(38.4, -101.0), Vector2(40.2, -94.0), Vector2(38.6, -86.0), Vector2(34.5, -79.5)]]
const RILL_WIDE := 1.1

var _turning: Array = []      # [node, axis, turns a second]


## Whether a place is taken: a field, a mill, a keeper's secret. Nothing is planted there.
static func taken(p: Vector2, margin := 0.0) -> bool:
	if LightChannel.keeps(p, margin) or Gathering.keeps(p, margin) or Storehouse.keeps(p, margin):
		return true
	for clear: Array in CLEAR:
		if p.distance_to(clear[0]) < clear[1] + margin:
			return true
	for secret: Dictionary in Secrets.ALL.values():
		if p.distance_to(secret.at) < secret.radius + 1.5 + margin:
			return true
	return false


func _ready() -> void:
	for mill: Array in WINDMILLS:
		var p: Vector2 = mill[0]
		var at := Vector3(p.x, _low(p, 3.0) + 0.25, p.y)
		_stand("windmill", at, mill[1])
		add_child(_skirt(at, 3.05))
		var hub := Node3D.new()
		hub.transform = Transform3D(Basis(Vector3.UP, mill[1]), at) * Transform3D(Basis(), Vector3(0, 7.4, 1.95))
		add_child(hub)
		var sails := _stand("sails", Vector3.ZERO, 0.0, hub)
		_turning.append([sails, Vector3.BACK, 0.055])
	_stand("watermill", MILL, 0.0)
	var wheel := _stand("waterwheel", MILL + Vector3(-2.62, 1.15, 0), 0.0)
	_turning.append([wheel, Vector3.RIGHT, 0.09])
	add_child(Palette.box(Vector3(4.3, 3.0, 5.1), Color("a9a2c0"), MILL + Vector3(0, -1.6, 0)))
	_solid_mesh(_stand("river_bridge", BRIDGE, 0.0))
	_stand("smithy", SMITHY, 0.0)
	_fields()
	_rill()
	Solid.wrap(self, [_turning[0][0], _turning[1][0]])
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.get_aabb().size.length() < 3.0:   # rails and kerbs are not worth drawing from across the island
			mi.visibility_range_end = 110.0


func _process(delta: float) -> void:
	for t: Array in _turning:
		t[0].rotate_object_local(t[1], TAU * t[2] * delta)


func _low(p: Vector2, r: float) -> float:
	var y := Island.height(p.x, p.y)
	for k in 12:
		var q := p + Vector2.from_angle(TAU * k / 12.0) * r
		y = minf(y, Island.height(q.x, q.y))
	return y


func _stand(name: String, at: Vector3, yaw: float, parent: Node3D = self) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw), at), 1, true)
	parent.add_child(node)
	return node


## Stonework from a mill down into whatever slope it stands on.
func _skirt(at: Vector3, r: float) -> MeshInstance3D:
	var foot := Palette.cyl(r, r + 0.35, 4.0, Color("a9a2c0"), at + Vector3(0, -1.85, 0))
	foot.material_override = Motifs.material("brick", Color("bdb7cf"), Color("8f88a6"), 3)
	return foot


## Walked on just as it is drawn.
func _solid_mesh(node: Node3D) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Paint":
			var body := StaticBody3D.new()
			body.set_meta("piece_key", "town")
			var shape := CollisionShape3D.new()
			shape.shape = mi.mesh.create_trimesh_shape()
			body.add_child(shape)
			node.add_child(body)


# ---- the fields ----

func _fields() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var spots := {"wheat": [], "cabbage": [], "moonroot": [], "pumpkin": [], "soil": []}
	for plot: Array in PLOTS:
		var rows := int(plot[2] / plot[5])
		for r in rows:
			var z: float = plot[0].y + (r + 0.5) * plot[2] / rows
			var n := int(plot[1] / plot[4])
			for k in n:
				var x: float = plot[0].x + (k + 0.5) * plot[1] / n
				var at := Vector3(x + rng.randf_range(-0.09, 0.09), 0, z + rng.randf_range(-0.07, 0.07))
				at.y = Island.height(at.x, at.z) + (0.10 if plot[3] != "wheat" else -0.03)
				var size := rng.randf_range(0.82, 1.18) * (1.25 if plot[3] == "wheat" else 1.0)
				spots[plot[3]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at))
			if plot[3] != "wheat":
				for k in int(plot[1]):
					var x: float = plot[0].x + k + 0.5
					var y0 := Island.height(x - 0.5, z)
					var y1 := Island.height(x + 0.5, z)
					spots.soil.append(Transform3D(Basis(Vector3.BACK, atan2(y1 - y0, 1.0)), Vector3(x, (y0 + y1) / 2.0, z)))
	FieldView.wheat(self, spots.wheat, 210.0)
	spots.erase("wheat")
	for crop: String in spots:
		var model: Node3D = (load(MODELS % crop) as PackedScene).instantiate()
		for mi: MeshInstance3D in model.get_children():
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mi.mesh
			many.instance_count = spots[crop].size()
			for i in spots[crop].size():
				many.set_instance_transform(i, spots[crop][i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = Palette.paint_of(mi.mesh)
			if mi.name == "Glow":
				node.material_override = Palette.vertex_paint().duplicate()
				node.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if crop == "soil" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.visibility_range_end = 210.0 if crop == "soil" else 120.0
			add_child(node)
		model.free()
	for p: Array in [[Vector2(79.6, -103.5), 0.3], [Vector2(79.6, -91.0), -0.8]]:
		_stand("scarecrow", Vector3(p[0].x, Island.height(p[0].x, p[0].y), p[0].y), p[1])
	for p: Array in [[Vector2(96.4, -112.0), 0.4], [Vector2(62.6, -99.8), 1.8], [Vector2(80.0, -81.0), 0.1]]:
		_stand("hay_pile", Vector3(p[0].x, Island.height(p[0].x, p[0].y), p[0].y), p[1])
	var x0 := 62.0
	while x0 < 97.0:   # a fence along the two long sides, with gaps to walk in by
		for z: float in [-112.2, -80.2]:
			if absf(x0 - 79.0) > 1.6:
				_fence(Vector2(x0, z), Vector2(x0 + 2.0, z))
		x0 += 2.0


func _fence(a: Vector2, b: Vector2) -> void:
	var ya := Island.height(a.x, a.y)
	var yb := Island.height(b.x, b.y)
	var node := DecorView.build_item("fence")
	var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
	node.transform = Transform3D(Basis(Vector3.UP, -atan2(along.z, along.x)) * Basis(Vector3.BACK, atan2(along.y, Vector2(along.x, along.z).length())), Vector3((a.x + b.x) / 2.0, (ya + yb) / 2.0 - 0.05, (a.y + b.y) / 2.0))
	add_child(node)


# ---- the rill ----

func _rill() -> void:
	var wet := ShaderMaterial.new()
	wet.shader = Shade.of("""shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float a = sin(UV.x * 9.0 + sin(UV.y * 5.0 - TIME * 3.0) * 1.2 + UV.y * 1.5 - TIME * 1.1);
	float b = sin(UV.x * 17.0 - UV.y * 6.0 + TIME * 4.2) * sin(UV.y * 2.3 - TIME * 2.6);
	float foam = smoothstep(0.80, 0.95, a * 0.6 + b * 0.55) + smoothstep(0.90, 1.0, abs(UV.x * 2.0 - 1.0)) * 0.7;
	ALBEDO = mix(vec3(0.30, 0.66, 0.80), vec3(0.93, 0.99, 1.0), clamp(foam, 0.0, 1.0));
	ROUGHNESS = 0.25;
	EMISSION = ALBEDO * 0.12;
}""")
	var mouth: Vector2 = RILL[0][0]
	_stand("spout", Vector3(mouth.x - 1.0, 0.1, mouth.y), PI / 2.0)
	var fall := MeshInstance3D.new()
	fall.mesh = _ribbon([Vector3(mouth.x - 0.55, 1.45, mouth.y), Vector3(mouth.x - 0.15, 1.25, mouth.y), Vector3(mouth.x + 0.05, 0.2, mouth.y)], 0.7)
	fall.material_override = wet
	add_child(fall)
	for part: Array in RILL:
		var line: Array[Vector2] = []
		for i in part.size() - 1:   # a soft curve through the points
			var p0: Vector2 = part[maxi(i - 1, 0)]
			var p3: Vector2 = part[mini(i + 2, part.size() - 1)]
			for k in 8:
				line.append(part[i].cubic_interpolate(part[i + 1], p0, p3, k / 8.0))
		line.append(part[-1])
		var run := []
		for p in line:
			run.append(Vector3(p.x, 0.17, p.y))
		var water := MeshInstance3D.new()
		water.mesh = _ribbon(run, RILL_WIDE)
		water.material_override = wet
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water)
		for i in line.size() - 1:
			var way := (line[i + 1] - line[i])
			for s: float in [-1.0, 1.0]:
				var at := (line[i] + line[i + 1]) / 2.0 + way.normalized().orthogonal() * s * (RILL_WIDE / 2.0 + 0.12)
				var curb := Palette.box(Vector3(way.length() + 0.06, 0.30, 0.26), [Color("c9c4d8"), Color("b5aec8"), Color("bdb7cf")][(i + int(s)) % 3], Vector3(at.x, 0.12 + 0.006 * (i % 2), at.y))
				curb.rotation.y = -way.angle()
				add_child(curb)
	for p: Array in [[Vector2(42.0, -126.2), 1.62], [Vector2(37.2, -112.0), 1.35], [Vector2(39.6, -97.0), 1.42]]:
		var bridge := _stand("stone_bridge", Vector3(p[0].x, 0.0, p[0].y), p[1])
		bridge.scale *= 0.62
		_solid_mesh(bridge)
	var basin := Vector3(33.6, 0, -78.4)
	add_child(Palette.cyl(1.75, 1.85, 0.36, Color("b5aec8"), basin + Vector3(0, 0.12, 0)))
	var pool := MeshInstance3D.new()
	pool.mesh = CylinderMesh.new()
	pool.mesh.top_radius = 1.5
	pool.mesh.bottom_radius = 1.5
	pool.mesh.height = 0.04
	pool.material_override = Palette.toon(Color("6fc3dc"))
	pool.position = basin + Vector3(0, 0.31, 0)
	add_child(pool)
	var pad := _stand("lilypad", basin + Vector3(0.4, 0.33, -0.3), 0.6)
	pad.scale *= 0.7


## A strip of water along `run`, `wide` across, its picture running with it.
func _ribbon(run: Array, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone := 0.0
	for i in run.size():
		var ahead: Vector3 = (run[mini(i + 1, run.size() - 1)] - run[maxi(i - 1, 0)]).normalized()
		var side := ahead.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.BACK
		if i > 0:
			gone += run[i].distance_to(run[i - 1])
		for s: float in [-0.5, 0.5]:
			st.set_normal(side.cross(ahead).normalized())
			st.set_uv(Vector2(s + 0.5, gone))
			st.add_vertex(run[i] + side * s * wide)
	for i in run.size() - 1:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	return st.commit()
