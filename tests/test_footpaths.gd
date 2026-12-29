extends SceneTree
## Headless test for the ways through Moonwell: everybody's day, from place to place, without a wall in it.
## Run: godot --headless --path . -s res://tests/test_footpaths.gd

const MOST := 10   # bumps left when the ways were last looked over


func _init() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	var paths: Script = load("res://scripts/town/footpaths.gd")
	var town: Node = root.get_node("Town")
	while not paths.felt_out():
		await create_timer(0.2).timeout
	var space: PhysicsDirectSpaceState3D = main.get_viewport().get_world_3d().direct_space_state
	await physics_frame
	var before := 0
	var after := 0
	var legs := 0
	for id in town.NPCS:
		var day: Array = town.NPCS[id].schedule
		for i in day.size():
			var a: String = day[i][1]
			var b: String = day[(i + 1) % day.size()][1]
			if a == b or town.away(a) or town.away(b):
				continue
			legs += 1
			var from: Vector3 = town.place(a)[0]
			var plain: Array[Vector3] = town.route(a, b)
			before += _bumps(space, from, plain)
			var bumps := _bumps(space, from, paths.round_things(from, plain))
			after += bumps
			if bumps > 0:
				print("  %s: %s -> %s: %d" % [id, a, b, bumps])
	print("%s: %d ways, walls in them %d before, %d now" % ["PASS" if after <= MOST else "FAIL", legs, before, after])
	var outside := await _go_in(town)
	print("%s: over the doorstep, left outside: %s" % ["PASS" if outside.is_empty() else "FAIL", outside])
	quit(0 if after <= MOST and outside.is_empty() else 1)


## Every shopkeeper from their front to their counter: who is still before the door when they should long be in?
func _go_in(town: Node) -> Array:
	town.debug_clock_frozen = true
	var all := {}
	for n: Node3D in get_nodes_in_group("npc"):
		for one: Array in town.NPCS[n.id].schedule:
			if one[1].begins_with("counter:") and not all.values().has(one[1]):
				all[n] = one[1]
				break
	for n: Node3D in all:
		var shop: String = all[n].get_slice(":", 1)
		n.unpose()
		n.abed = ""
		n._look = INF
		n.set_process(false)            # as if she stood by: out of sight they take longer steps
		n._seen = true
		n._place = all[n]
		n._activity = "idle"
		n._settled = false
		n._spot = Vector3.INF
		n.global_position = town.place("front:" + shop)[0]
		n._route = town.route("front:" + shop, all[n])
	for i in 360:
		await physics_frame
	var out := []
	for n: Node3D in all:
		var d: Array = town.door(all[n].get_slice(":", 1))
		if (n.global_position - d[0]).dot(d[1]) > -0.5:
			out.append(n.id)
	if all.size() < 8:
		out.append("only %d shops" % all.size())
	return out


func _bumps(space: PhysicsDirectSpaceState3D, from: Vector3, route: Array[Vector3]) -> int:
	var n := 0
	var at := from
	for stop in route:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), stop + Vector3(0, 1.0, 0), 1))
		if not hit.is_empty() and not hit.collider is CharacterBody3D:
			n += 1
		at = stop
	return n
