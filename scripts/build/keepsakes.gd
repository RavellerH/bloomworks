class_name Keepsakes
extends RefCounted
## What she's given for her own house when a part of the KeepingRoom is full: a little board of fish, one of flowers,
## a piece of three lands on a stand, and a duck like the one that somebody was carried here with.

## type -> [the board, how high up its middle hangs, [thing, where, the room it has], ...]
const SETS := {
	"fish_frame": ["little_fish", 0.066, ["fish:starscale", Vector3(-0.17, 0.035, 0.066), Vector3(0.27, 0.16, 0.05)], ["fish:lantern_carp", Vector3(0.17, 0.035, 0.066), Vector3(0.27, 0.16, 0.05)],
		["fish:petalfin", Vector3(-0.17, -0.215, 0.066), Vector3(0.27, 0.16, 0.05)], ["fish:bamboo_koi", Vector3(0.17, -0.215, 0.066), Vector3(0.27, 0.16, 0.05)]],
	"flower_frame": ["little_flowers", 0.066, ["flower:lavender", Vector3(-0.26, -0.15, 0.066), Vector3(0.20, 0.32, 0.05)], ["flower:rose", Vector3(0, -0.15, 0.066), Vector3(0.20, 0.32, 0.05)], ["flower:snowdrop", Vector3(0.26, -0.15, 0.066), Vector3(0.20, 0.32, 0.05)]],
	"stone_rack": ["little_stones", 0.0, ["stone:sunstone", Vector3(-0.25, 0.084, 0), Vector3(0.18, 0.18, 0.18)], ["stone:frost_crystal", Vector3(0, 0.114, 0), Vector3(0.18, 0.20, 0.18)], ["stone:tideglass", Vector3(0.25, 0.084, 0), Vector3(0.18, 0.18, 0.18)]],
	"toy_duck": ["", 0.0, ["duck", Vector3.ZERO, Vector3(0.28, 0.22, 0.18)]],
}


static func build(type: String) -> Node3D:
	var root := Node3D.new()
	var set_: Array = SETS[type]
	if set_[0] != "":
		var board := PlazaLife.model(set_[0], "keep")
		board.position.z = set_[1]
		root.add_child(board)
	for one: Array in set_.slice(2):
		var it := KeepingRoom.figure(one[0])
		it.transform = Transform3D(Basis(), one[1]) * KeepingRoom.fit(it, one[2], one[0].get_slice(":", 0))
		root.add_child(it)
	return root


static func give(type: String) -> String:
	Shops.owned["decor:" + type] = true
	return "For your own house: %s. It's with the furniture" % Decor.ITEMS[type].name
