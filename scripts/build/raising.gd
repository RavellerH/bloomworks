class_name Raising
extends Node3D
## What she builds comes together before her eyes: legs first, then what stands on them, each part out of the
## air and into its place, and a row goes up one after another. What she takes down comes apart the same way.
## Only the look of it: whatever it is stands there, and works, from the moment that it was put down.

const FLIES := 0.42            # how long one part is on its way
const WAITS := 0.16            # while the wand comes round
const SPREAD := 0.62           # from the first part of a thing to the last
const NEXT := 0.055            # from one thing in a row to the next
const LONGEST := 1.5           # and the end of the row doesn't wait longer than that
const MOST := 300              # parts in the air at once; past that a thing goes up in one piece
const PARTS := 16              # what a machine is taken into
const GOES := 0.40

static var on := DisplayServer.get_name() != "headless"
static var _taken := {}        # [type, paint] -> [[mesh, middle], ...]
static var _asked := {}

var machines: FactoryView
var pieces: StructureView
var things: DecorView
var player: CharacterBody3D
var _jobs: Array[Dictionary] = []
var _flying := 0
var arcane := Arcane.new()
var _laid: Array[String] = []  # pieces that are up, and wait to be drawn with the others


func _ready() -> void:
	add_child(arcane)
	arcane.player = player


# ---- taking a machine into its parts ----

## Called as soon as a tool is in her hand, so that it's done by the time she uses it.
static func ready_for(type: String, paint := "") -> void:
	var key := [type, paint]
	if not on or _asked.has(key) or not Factory.MACHINES.has(type.trim_suffix("_large")) or Factory.MACHINES[type.trim_suffix("_large")].has("brook") or type.begins_with("ribbon"):
		return
	_asked[key] = true
	var whole := FactoryView.build_machine_mesh(type)
	var work := []
	for group: String in FactoryView._groups(whole):
		var at := Transform3D()
		if group != "":
			var up: Node = whole.get_node(group)
			while up != whole:
				at = (up as Node3D).transform * at
				up = up.get_parent()
		var mesh := FactoryView._joined_mesh(type, group, 0, paint)
		for s in mesh.get_surface_count():
			work.append([mesh.surface_get_arrays(s), mesh.surface_get_material(s), at])
	whole.free()
	WorkerThreadPool.add_task(func(): _part(key, work))


static func _part(key: Array, work: Array, most := PARTS) -> void:
	var lumps := []            # [middle, size, [[work, triangles], ...]]
	for w in work.size():
		var v: PackedVector3Array = work[w][0][Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = work[w][0][Mesh.ARRAY_INDEX]
		var same := {}
		var root := PackedInt32Array()
		root.resize(v.size())
		for i in v.size():
			var p := Vector3i((v[i] * 2000.0).round())
			root[i] = same.get_or_add(p, i)
		for t in range(0, idx.size(), 3):
			var a := _root(root, idx[t])
			for k in [1, 2]:
				var b := _root(root, idx[t + k])
				if a != b:
					root[maxi(a, b)] = mini(a, b)
					a = mini(a, b)
		var islands := {}
		for t in range(0, idx.size(), 3):
			var r := _root(root, idx[t])
			if not islands.has(r):
				islands[r] = [AABB(work[w][2] * v[idx[t]], Vector3.ZERO), PackedInt32Array()]
			for k in 3:
				islands[r][0] = islands[r][0].expand(work[w][2] * v[idx[t + k]])
				islands[r][1].append(idx[t + k])
		for box: Array in islands.values():
			lumps.append([box[0].get_center(), box[0].size.length(), [[w, box[1]]]])
	lumps.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for i in range(most, lumps.size()):       # what's small goes along with what it sits on
		var best := 0
		var near := INF
		for k in most:
			var d: float = lumps[k][0].distance_to(lumps[i][0]) - lumps[k][1] * 0.35
			if d < near:
				near = d
				best = k
		lumps[best][2].append_array(lumps[i][2])
	var out := []
	for lump: Array in lumps.slice(0, most):
		var by := {}
		for bit: Array in lump[2]:
			if not by.has(bit[0]):
				by[bit[0]] = PackedInt32Array()
			by[bit[0]].append_array(bit[1])
		var surfaces := []
		for w: int in by:
			surfaces.append([_cut(work[w][0], by[w], work[w][2], lump[0]), work[w][1]])
		out.append([surfaces, lump[0]])
	_keep.call_deferred(key, out)


static func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i


## Only the corners that these triangles use, about `middle`.
static func _cut(arrays: Array, idx: PackedInt32Array, at: Transform3D, middle: Vector3) -> Array:
	var new := {}
	var order := PackedInt32Array()
	var index := PackedInt32Array()
	for i in idx:
		if not new.has(i):
			new[i] = order.size()
			order.append(i)
		index.append(new[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	for a in Mesh.ARRAY_INDEX:
		if arrays[a] == null:
			continue
		var each: int = arrays[a].size() / count
		var some: Variant = arrays[a].duplicate()
		some.clear()
		for i in order:
			for k in each:
				some.append(arrays[a][i * each + k])
		out[a] = some
	for i in order.size():
		out[Mesh.ARRAY_VERTEX][i] = at * out[Mesh.ARRAY_VERTEX][i] - middle
		if out[Mesh.ARRAY_NORMAL] != null:
			out[Mesh.ARRAY_NORMAL][i] = (at.basis * out[Mesh.ARRAY_NORMAL][i]).normalized()
	out[Mesh.ARRAY_INDEX] = index
	return out


static func _keep(key: Array, parts: Array) -> void:
	_taken[key] = parts.map(func(p: Array) -> Array:
		var mesh := ArrayMesh.new()
		for s: Array in p[0]:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0])
			mesh.surface_set_material(mesh.get_surface_count() - 1, s[1])
		return [mesh, p[1]])


# ---- putting up, and taking down ----

## What has just been changed by hand (see Edits): [kind, key, before, after] each.
func watch(changed: Array, first := 2) -> void:
	if not on:
		return
	var order := 0
	var began := _jobs.size()
	for e: Array in changed:
		if e[0] in ["ground", "line", "field"]:
			continue
		var before: Dictionary = e[first]
		var after: Dictionary = e[5 - first]
		if before.is_empty() and not after.is_empty():
			_raise(e[0], e[1], order)
			order += 1
		elif after.is_empty() and not before.is_empty():
			_scatter(e[0], e[1], before, order)
			order += 1
	_encircle(_jobs.slice(began))


## A circle under it, or one great one when it's a row or a whole house.
func _encircle(jobs: Array[Dictionary]) -> void:
	var all := AABB()
	var long := 0.0
	for job in jobs:
		var box := AABB(job.at.origin, Vector3.ZERO)
		for p: Dictionary in job.parts:
			box = box.expand(p.home.origin)
		all = box if job == jobs[0] else all.merge(box)
		long = maxf(long, job.wait + job.long)
		if jobs.size() == 1:
			arcane.open(box.get_center() * Vector3(1, 0, 1) + Vector3(0, job.at.origin.y, 0), clampf(Vector2(box.size.x, box.size.z).length() * 0.5 + 0.75, 0.9, 4.0), box.size.y + 0.25 if job.up and job.kind != "decor" else 0.0, maxf(job.wait - WAITS, 0.0), job.long + WAITS, Arcane.GOLD if job.up else Arcane.ROSE)
	if jobs.size() > 1:
		arcane.open(all.get_center() * Vector3(1, 0, 1) + Vector3(0, all.position.y, 0), clampf(Vector2(all.size.x, all.size.z).length() * 0.5 + 1.2, 2.0, 14.0), all.size.y + 0.3 if jobs[0].up else 0.0, 0.0, long, Arcane.GOLD if jobs[0].up else Arcane.ROSE)


func _raise(kind: String, key: Variant, order: int) -> void:
	var node: Node3D = {"machine": machines._machine_nodes, "piece": pieces._nodes, "decor": things._nodes}[kind].get(key)
	if node == null:
		return
	var parts := []
	var room := MOST - _flying
	match kind:
		"machine":
			var m: Dictionary = Factory.machines[key]
			if Factory.MACHINES[m.type].has("brook"):
				return
			parts = _of_machine(FactoryView.look(m.type, m.get("wide", false)), m.get("paint", ""))
		"piece":
			parts = _of_piece(node)
			pieces.raising[key] = true
	if parts.size() > room or parts.is_empty():
		for p: Dictionary in parts:
			p.node.free()
		parts = [_whole(node)] if room > 0 else []      # past that it only waits for its turn
	var at := node.transform
	_job({"kind": kind, "key": key, "node": node, "wait": WAITS + minf(order * NEXT, LONGEST), "up": true}, parts, at)
	node.visible = false


func _scatter(kind: String, key: Variant, was: Dictionary, order: int) -> void:
	var parts := []
	var at := Transform3D()
	match kind:
		"machine":
			if Factory.MACHINES[was.type].has("brook") or was.type == "ribbon_arc_end":
				return
			at = Transform3D(Basis(Vector3.UP, FactoryView.dir_to_yaw(was.dir)), Factory.cell_to_world(key) + Vector3(0, was.h, 0))
			var look := FactoryView.look(was.type, was.get("wide", false))
			parts = _of_machine(look, was.get("paint", ""))
			if parts.is_empty():
				var made := FactoryView._made(look)
				parts = [_whole(made)]
				made.free()
		"piece":
			if was.type in StructureView.ROOF_TYPES:
				return
			at = Structures.piece_transform(key, was.dir)
			var piece := StructureView.build_piece(was.type, was.material, "", was.merged({"slant": String(key).begins_with("diag|")}))
			parts = _of_piece(piece)
			piece.free()
		"decor":
			at = Transform3D(Basis(Vector3.UP, was.yaw), was.pos)
			var thing := DecorView.build_item(was.type, -1, was.get("size", 1.0))
			parts = [_whole(thing)]
			thing.free()
	if parts.size() > MOST - _flying:
		for p: Dictionary in parts:
			p.node.free()
	else:
		_job({"kind": kind, "key": key, "node": null, "wait": 0.10 + minf(order * NEXT * 0.5, 0.6), "up": false}, parts, at)


## Each part is {"node", "home"}: something to be seen, and where it belongs in the thing.
func _of_machine(type: String, paint: String) -> Array:
	var out := []
	ready_for(type, paint)
	for p: Array in _taken.get([type, paint], []):
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		out.append({"node": mi, "home": Transform3D(Basis(), p[1])})
	return out


func _of_piece(node: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var at := mi.transform
		var up := mi.get_parent()
		while up != node:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var box := mi.mesh as BoxMesh
		if box and maxf(box.size.x, box.size.z) > 1.3:      # a floor is laid a board at a time, and a wall a course at a time
			var n := Vector3i((box.size / Vector3(1.0, 0.75, 1.0)).round()).clampi(1, 4)
			for x in n.x:
				for y in n.y:
					for z in n.z:
						var bit := BoxMesh.new()
						bit.size = box.size / Vector3(n)
						bit.material = mi.get_active_material(0)
						out.append(_bit(bit, at * Transform3D(Basis(), (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)) * bit.size - box.size * 0.5)))
		else:
			var one := _bit(mi.mesh, at)
			for s in mi.mesh.get_surface_count():
				one.node.set_surface_override_material(s, mi.get_active_material(s))
			out.append(one)
	if out.size() > 48:        # so many little stones go in by the handful
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.home.origin.y < b.home.origin.y)
		var lots := []
		for i in out.size():
			var k := i * 24 / out.size()
			if k == lots.size():
				lots.append({"node": Node3D.new(), "home": Transform3D(Basis(), out[i].home.origin)})
			out[i].node.transform = Transform3D(Basis(), -lots[k].home.origin) * out[i].home
			lots[k].node.add_child(out[i].node)
		return lots
	return out


static func _bit(mesh: Mesh, at: Transform3D) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return {"node": mi, "home": at}


func _whole(node: Node3D) -> Dictionary:
	var all := Node3D.new()
	for p: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if p.mesh == null or p.mesh is QuadMesh:
			continue
		var at := p.transform
		var up := p.get_parent()
		while up != node:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var mi := MeshInstance3D.new()
		mi.mesh = p.mesh
		mi.material_override = p.material_override
		for s in p.mesh.get_surface_count():
			mi.set_surface_override_material(s, p.get_surface_override_material(s))
		mi.transform = at
		all.add_child(mi)
	return {"node": all, "home": Transform3D(), "whole": true}


func _job(job: Dictionary, parts: Array, at: Transform3D) -> void:
	var low := INF
	var high := -INF
	var middle := Vector3.ZERO
	for p: Dictionary in parts:
		low = minf(low, p.home.origin.y)
		high = maxf(high, p.home.origin.y)
		middle += p.home.origin / parts.size()
	var spread := minf(SPREAD, parts.size() * 0.07)
	for p: Dictionary in parts:
		add_child(p.node)
		var out: Vector3 = p.home.origin - middle
		out.y = 0.0
		var up: float = inverse_lerp(low, high, p.home.origin.y) if high - low > 0.05 else (out.x + out.z) * 0.12 + 0.5
		p.wait = clampf(up if job.up else 1.0 - up, 0.0, 1.0) * spread * 0.86 + randf() * spread * 0.14
		if p.has("whole"):
			p.off = Vector3(0, 0.55, 0) if job.up else Vector3(0, 0.35, 0)
			p.turn = Vector3.ZERO
		else:
			p.off = out * 0.9 + Vector3(randf_range(-0.3, 0.3), randf_range(0.55, 1.15), randf_range(-0.3, 0.3))
			p.turn = Vector3(randf_range(-1.0, 1.0), randf_range(-1.8, 1.8), randf_range(-1.0, 1.0))
		p.skins = p.node.find_children("*", "MeshInstance3D", true, false)
		if p.node is MeshInstance3D:
			p.skins.append(p.node)
		var tint := Arcane.GOLD if job.up else Arcane.ROSE
		for mi: MeshInstance3D in p.skins:
			mi.material_overlay = Arcane.born()
			mi.set_instance_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		p.home = at * p.home
		p.off = at.basis * p.off
		p.node.visible = not job.up
		if not job.up:
			p.node.transform = p.home
	job.parts = parts
	job.at = at
	job.t = 0.0
	job.long = spread + (FLIES if job.up else GOES)
	_flying += parts.size()
	_jobs.append(job)


func busy() -> bool:
	return not _jobs.is_empty()


func _process(delta: float) -> void:
	for i in range(_jobs.size() - 1, -1, -1):
		var job: Dictionary = _jobs[i]
		job.t += delta
		if job.up and not is_instance_valid(job.node):      # taken away again meanwhile
			_drop(job)
			_jobs.remove_at(i)
			if job.kind == "piece":
				_laid.append(job.key)                       # there may be another in its place
			continue
		for p: Dictionary in job.parts:
			_move(job, p)
		if job.t >= job.wait + job.long:
			_jobs.remove_at(i)
			_drop(job)
			if job.up:
				_stand(job)
	if _jobs.is_empty() and not _laid.is_empty():
		var cells := {}
		for key in _laid:
			pieces.raising.erase(key)
			for mi: MeshInstance3D in pieces._hidden.get(key, []):
				mi.visible = false
			if pieces._cell_of.has(key):
				cells[pieces._cell_of[key]] = true
		for cell: Vector3i in cells:
			pieces._merge_cell(cell)
		_laid.clear()


func _move(job: Dictionary, p: Dictionary) -> void:
	var t: float = job.t - job.wait - p.wait
	var k := clampf(t / (FLIES if job.up else GOES), 0.0, 1.0)
	p.node.visible = t > 0.0 if job.up else k < 1.0
	if t <= 0.0:
		return
	var home: Transform3D = p.home
	var away: float
	var size: float
	if job.up:
		var back := k - 1.0
		away = 1.0 - (1.0 + 2.1 * back * back * back + 1.1 * back * back)      # it goes a little too far, and settles
		size = smoothstep(0.0, 0.55, k) * (1.0 + 0.10 * sin(k * PI))
	else:
		away = k * k
		size = 1.0 - k * k
	p.node.transform = Transform3D(Basis.from_euler(p.turn * away) * home.basis.scaled(Vector3.ONE * maxf(size, 0.001)), home.origin + p.off * away)
	var light := 1.0 - smoothstep(0.45, 1.0, k) if job.up else smoothstep(0.0, 0.7, k)
	if light != p.get("light", -1.0):
		p.light = light
		for mi: MeshInstance3D in p.skins:
			mi.set_instance_shader_parameter("light", light)
	if k < 0.9 and player and player.global_position.distance_to(home.origin) < 30.0:
		arcane.thread(p.node.position, sin(PI * k), Arcane.GOLD if job.up else Arcane.ROSE)
	if job.up and k >= 0.72 and not p.has("down"):
		p.down = true
		Sound.at("tap", home.origin, -17.0, 0.16, 45)


func _drop(job: Dictionary) -> void:
	_flying -= job.parts.size()
	for p: Dictionary in job.parts:
		p.node.queue_free()


## It's up: the thing itself takes over from its parts.
func _stand(job: Dictionary) -> void:
	job.node.visible = true
	if job.kind == "piece":
		for mi: MeshInstance3D in pieces._hidden.get(job.key, []):
			mi.visible = true
		_laid.append(job.key)
		return
	var tw: Tween = job.node.create_tween()
	tw.tween_property(job.node, "scale", Vector3(1.045, 0.94, 1.045), 0.07)
	tw.tween_property(job.node, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
