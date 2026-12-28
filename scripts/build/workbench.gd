class_name Workbench
extends RefCounted
## Moira's workbench: oak, burnt here and there, with a brass vice, her tools in a rack, and one drawer without
## a keyhole. The back of it is low, so that it can stand under a window. DecorView puts it down.

const WIDE := 1.5
const DEEP := 0.66
const TOP := 0.86
const OAK := Color("ab7a4e")
const BRASS := Color("c99a4a")
const IRON := Color("7d7268")


static func rim(paint := "") -> MeshInstance3D:
	var out := []
	var wood := OAK if paint == "" else Color(paint)
	var dark := wood.darkened(0.16)
	var put := func(size: Vector3, dye: Color, at: Vector3) -> void: TeaHouse._put(out, size, dye, at)
	for k in 4:                                                          # the top, plank by plank
		put.call(Vector3(WIDE, 0.07, DEEP / 4.0 - 0.004), wood.lightened(0.05 * ((k * 3) % 4) / 2.0), Vector3(0, TOP - 0.035, -DEEP * 0.5 + DEEP * (k + 0.5) / 4.0))
	for x: float in [-1.0, 1.0]:
		put.call(Vector3(0.05, 0.05, DEEP - 0.03), dark, Vector3(x * (WIDE * 0.5 - 0.16), TOP - 0.095, 0))
		for z: float in [-1.0, 1.0]:
			put.call(Vector3(0.10, TOP - 0.07, 0.10), dark, Vector3(x * (WIDE * 0.5 - 0.10), (TOP - 0.07) * 0.5, z * (DEEP * 0.5 - 0.08)))
		put.call(Vector3(0.06, 0.07, DEEP - 0.24), dark, Vector3(x * (WIDE * 0.5 - 0.10), 0.20, 0))
	for z: float in [-1.0, 1.0]:
		put.call(Vector3(WIDE - 0.28, 0.17, 0.035), wood, Vector3(0, TOP - 0.155, z * (DEEP * 0.5 - 0.075)))
	for k in 3:                                                          # a shelf below, for the heavy things
		put.call(Vector3(WIDE - 0.24, 0.03, 0.155), wood.darkened(0.08 + 0.04 * k), Vector3(0, 0.235, -0.165 + 0.165 * k))
	put.call(Vector3(0.50, 0.125, 0.03), wood.lightened(0.07), Vector3(-0.16, TOP - 0.155, DEEP * 0.5 - 0.047))
	put.call(Vector3(0.40, 0.065, 0.012), wood.darkened(0.05), Vector3(-0.16, TOP - 0.155, DEEP * 0.5 - 0.030))
	put.call(Vector3(WIDE - 0.06, 0.035, 0.03), dark, Vector3(0, TOP + 0.015, -DEEP * 0.5 + 0.018))
	put.call(Vector3(WIDE - 0.06, 0.03, 0.05), dark, Vector3(0, TOP + 0.21, -DEEP * 0.5 + 0.028))
	for x: float in [-0.70, 0.0, 0.70]:
		put.call(Vector3(0.035, 0.20, 0.03), dark, Vector3(x, TOP + 0.10, -DEEP * 0.5 + 0.018))
	put.call(Vector3(0.24, 0.045, 0.17), Color("6d3f4e"), Vector3(0.12, 0.275, 0.0))   # two books, and a box
	put.call(Vector3(0.22, 0.04, 0.16), Color("4f6172"), Vector3(0.13, 0.318, 0.01))
	put.call(Vector3(0.28, 0.17, 0.24), wood.darkened(0.3), Vector3(-0.32, 0.335, 0.0))
	return GatheringView._joined(out)


static func build() -> Node3D:
	var root := Node3D.new()
	var bench := rim()
	bench.name = "Rim"
	root.add_child(bench)
	var st := Happenings._begun()
	var front := DEEP * 0.5 - 0.022
	for k in 7:                                                          # a moon of brass where a keyhole would be
		var a := PI * 0.32 + PI * 1.36 * k / 7.0
		var b := PI * 0.32 + PI * 1.36 * (k + 1) / 7.0
		TownKit.tube(st, Vector3(-0.16 + cos(a) * 0.024, TOP - 0.155 + sin(a) * 0.024, front), Vector3(-0.16 + cos(b) * 0.024, TOP - 0.155 + sin(b) * 0.024, front), 0.0025 + 0.0045 * sin(PI * k / 7.0), 0.0025 + 0.0045 * sin(PI * (k + 1) / 7.0), BRASS, 7)
	var v := Vector3(0.50, TOP, DEEP * 0.5 - 0.09)                        # the vice
	TownKit.tube(st, v + Vector3(0, 0, 0), v + Vector3(0, 0.035, 0), 0.055, 0.045, IRON, 12)
	for z: float in [-0.035, 0.035]:
		TownKit.tube(st, v + Vector3(-0.05, 0.065, z), v + Vector3(0.05, 0.065, z), 0.028, 0.028, IRON.lightened(0.08), 10)
	TownKit.tube(st, v + Vector3(0, 0.06, -0.06), v + Vector3(0, 0.06, 0.15), 0.010, 0.010, BRASS, 8)
	TownKit.tube(st, v + Vector3(-0.055, 0.06, 0.142), v + Vector3(0.055, 0.06, 0.142), 0.006, 0.006, BRASS, 6)
	for k in 8:                                                          # her tools, in the rack
		var x := -0.62 + k * 0.085
		var foot := Vector3(x, TOP + 0.045 + 0.018 * (k % 3), -DEEP * 0.5 + 0.052)
		TownKit.tube(st, foot, foot + Vector3(0, 0.12, 0), 0.0045, 0.0045, IRON.lightened(0.15), 6)
		TownKit.tube(st, foot + Vector3(0, 0.12, 0), foot + Vector3(0, 0.22, 0), 0.011, 0.013, [Color("a8553f"), Color("c08a4e"), Color("5d7466")][k % 3], 8)
	for j: Array in [[0.18, 0.032, 0.10, "7fa8a0"], [0.27, 0.026, 0.13, "c98a5a"], [0.35, 0.030, 0.08, "9a86b8"]]:
		var foot := Vector3(j[0], TOP, -DEEP * 0.5 + 0.10)
		TownKit.tube(st, foot, foot + Vector3(0, j[2], 0), j[1], j[1] * 0.95, Color(j[3]), 12)
		TownKit.tube(st, foot + Vector3(0, j[2], 0), foot + Vector3(0, j[2] + 0.022, 0), j[1] * 0.62, j[1] * 0.66, Color("b98a5c"), 10)
	for s: Array in [[-0.42, 0.10, 0.050], [-0.02, 0.17, 0.034], [0.20, 0.06, 0.040]]:   # where something was too hot
		TownKit.tube(st, Vector3(s[0], TOP - 0.002, s[1]), Vector3(s[0], TOP + 0.0012, s[1]), s[2], s[2] * 0.7, OAK.darkened(0.38), 14)
	Happenings._paint(root, st, 40.0)
	return root
