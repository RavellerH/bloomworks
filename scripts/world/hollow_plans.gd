class_name HollowPlans
extends RefCounted
## The four floors of Hollowhearth as data. Distances in metres from where the lift stands; the way in is -Z.
## halls, ways, pits, high, paint: see HollowCave. props: [model, x, z, turned, size, solid radius].
## ways_lamps are lanterns she comes back to; road_lamps are only light. veins: [kind, x, z, turned].
## crust: [kind, x, z, and for a drip its road lamp].

const FLOORS := [
	{
		"name": "Garrick's Gallery", "says": "It's warm down here. It shouldn't be", "seed": 3, "high": 5.4,
		"paint": {"floor": "8a7468", "floor2": "9c8676", "wall": "7a6674", "wall2": "5c5068", "roof": "4e4458", "deep": "2a2440"},
		"light": ["ffb870", 0.34], "lift": [0.0, 3.6], "down": [1.0, -51.0],
		"halls": [[Vector2(0, 0), 7.0, 0.0], [Vector2(0, -21), 8.5, 0.0], [Vector2(-17, -27), 6.5, 0.3], [Vector2(15, -32), 7.0, -1.5], [Vector2(1, -47), 7.0, -3.0]],
		"ways": [[Vector2(0, 0), Vector2(0, -21), 2.9, 0.0, 0.0], [Vector2(0, -21), Vector2(-17, -27), 2.5, 0.0, 0.3], [Vector2(0, -21), Vector2(15, -32), 2.6, 0.0, -1.5], [Vector2(15, -32), Vector2(1, -47), 2.5, -1.5, -3.0]],
		"props": [["mine_frame", 0.0, -8.6, 0.0, 1.0, 0.0], ["mine_frame", 0.0, -12.6, 3.1416, 1.0, 0.0], ["mine_frame", -8.8, -24.1, 1.23, 0.95, 0.0], ["mine_frame", 7.6, -26.6, -0.94, 0.95, 0.0],
			["mine_frame", 8.3, -39.2, 0.75, 0.9, 0.0]],
		"rails": [[Vector2(-1.2, -2.0), Vector2(-1.2, -19.0)], [Vector2(-1.2, -19.0), Vector2(-14.0, -26.4)]],
		"ways_lamps": [[3.6, -1.6], [-5.4, -17.0], [4.6, -45.6]], "road_lamps": [],
		"veins": [["copper", -21.6, -29.2, 1.2], ["copper", -16.4, -32.0, 0.1], ["copper", 20.4, -33.6, -1.4], ["copper", 6.6, -20.4, -1.5]],
		"crust": [["pebbler", -13.6, -25.0], ["pebbler", 13.4, -29.4], ["pebbler", 17.6, -33.6]],
	},
	{
		"name": "The Lantern Roads", "says": "Somebody built this, before there was anybody", "seed": 8, "high": 9.0,
		"paint": {"floor": "a59db4", "floor2": "b8b0c4", "wall": "6f6888", "wall2": "565278", "roof": "3c3a5c", "deep": "1c3a6a"},
		"light": ["9cb8ff", 0.32], "lift": [0.0, 3.6], "down": [0.0, -70.0],
		"halls": [[Vector2(0, 0), 7.0, 0.0], [Vector2(0, -16), 9.5, 0.0], [Vector2(0, -47), 10.0, 0.0], [Vector2(-18, -49), 6.0, 0.0], [Vector2(18, -46), 7.5, -0.5], [Vector2(0, -66), 6.6, 0.0]],
		"ways": [[Vector2(0, 0), Vector2(0, -16), 4.0, 0.0, 0.0], [Vector2(0, -16), Vector2(0, -47), 8.5, 0.0, 0.0], [Vector2(0, -47), Vector2(-18, -49), 2.7, 0.0, 0.0], [Vector2(0, -47), Vector2(18, -46), 3.3, 0.0, -0.5], [Vector2(0, -47), Vector2(0, -66), 3.7, 0.0, 0.0]],
		"pits": [[Vector2(0, -31.5), Vector2(16, 5.6), 17.0, 1.1]],
		"props": [["road_pillar", -7.0, -10.4, 0.0, 1.0, 0.7], ["road_pillar", 7.0, -10.4, 0.4, 1.0, 0.7], ["road_pillar", 7.4, -23.0, 0.9, 1.0, 0.7], ["broken_pillar", -7.4, -23.4, 0.2, 1.0, 0.8],
			["road_pillar", -7.0, -40.4, 0.3, 1.0, 0.7], ["road_pillar", 7.0, -40.4, 0.0, 1.0, 0.7], ["road_pillar", -6.6, -53.4, 0.0, 1.0, 0.7], ["road_pillar", 6.6, -53.4, 0.7, 1.0, 0.7],
			["road_pillar", 15.6, -42.6, 0.0, 0.9, 0.7], ["broken_pillar", 20.6, -48.8, 1.0, 0.9, 0.8], ["road_pillar", 14.8, -49.4, 0.5, 0.9, 0.7]],
		"rails": [],
		"ways_lamps": [[3.4, -1.4], [-3.6, -39.4]], "road_lamps": [[-5.2, -7.6], [5.6, -16.6], [3.9, -44.6], [-4.2, -51.2]],
		"veins": [["silver", -22.4, -50.6, 1.4], ["silver", -17.4, -54.0, 0.0], ["silver", 24.0, -45.2, -1.5]],
		"crust": [["drip", 5.6, -15.4, 1], ["drip", 3.9, -45.8, 2], ["shellback", 18.0, -46.0], ["pebbler", -3.6, -46.6]],
	},
	{
		"name": "The Still Water", "says": "Whatever you say here, it thinks about, and says it back", "seed": 14, "high": 8.0,
		"paint": {"floor": "5f7a86", "floor2": "6f8c94", "wall": "4c5f7c", "wall2": "3e4c70", "roof": "2c3a56", "deep": "1f5a66"},
		"light": ["7fe0e0", 0.30], "lift": [0.0, 3.4], "down": [0.0, -76.0],
		"halls": [[Vector2(0, 0), 6.5, 0.0], [Vector2(0, -25), 18.0, 0.0], [Vector2(0, -56), 11.5, 0.0], [Vector2(0, -73), 6.0, 0.0]],
		"ways": [[Vector2(0, 0), Vector2(0, -25), 3.4, 0.0, 0.0], [Vector2(0, -25), Vector2(0, -56), 3.6, 0.0, 0.0], [Vector2(0, -56), Vector2(0, -73), 3.0, 0.0, 0.0]],
		"pits": [[Vector2(0, -25.5), Vector2(24, 8.6), 2.3, 4.6]],
		"props": [["glow_mushrooms", -15.6, -18.0, 0.5, 1.2, 0.8], ["glow_mushrooms", 15.4, -18.2, 2.0, 1.4, 0.9], ["glow_mushrooms", -4.6, -3.4, 1.0, 0.7, 0.4], ["glow_mushrooms", -12.8, -36.4, 0.0, 1.5, 0.9], ["glow_mushrooms", 7.4, -39.6, 1.2, 1.0, 0.7],
			["still_crystals", 12.4, -35.8, 0.3, 1.3, 0.8], ["still_crystals", -15.6, -20.0, 1.0, 1.1, 0.7], ["still_crystals", 4.9, 2.4, 2.0, 0.8, 0.5], ["glow_mushrooms", 9.6, -62.2, 0.4, 1.0, 0.6], ["still_crystals", -9.8, -61.0, 0.0, 1.0, 0.7]],
		"rails": [],
		"ways_lamps": [[3.4, -1.2], [4.2, -40.6]], "road_lamps": [[-7.4, -11.6], [7.4, -11.6]],
		"veins": [["echo", -14.0, -14.6, 2.21], ["echo", 14.0, -14.6, -2.21], ["echo", -8.6, -40.0, 0.52]],
		"crust": [["drip", -7.4, -12.8, 0], ["pebbler", 9.6, -14.0], ["pebbler", -4.0, -38.2]],
	},
	{
		"name": "The Warm Wall", "says": "It goes in, and out. In, and out", "seed": 21, "high": 14.0,
		"paint": {"floor": "a07c72", "floor2": "b48e7e", "wall": "8a6470", "wall2": "6e5068", "roof": "5a4258", "deep": "3a2440"},
		"light": ["ffae88", 0.42], "lift": [0.0, 3.4], "down": [],
		"halls": [[Vector2(0, 0), 6.5, 0.0], [Vector2(0, -22), 17.0, -0.6]],
		"ways": [[Vector2(0, 0), Vector2(0, -22), 4.0, 0.0, -0.6]],
		"props": [["offerings", 0.0, -24.4, 0.0, 1.2, 0.0]],
		"rails": [], "ways_lamps": [[3.2, -1.2]], "road_lamps": [[-6.4, -9.8], [6.4, -9.8]], "veins": [], "crust": [],
	},
]
## Where the light is turned across the first hall of the Lantern Roads, and where it has to come in.
const NICHE := Vector2(-6.0, -12.8)
const LENSES := [Vector2(4.0, -12.8), Vector2(-4.0, -20.8)]
const EYE := Vector2(3.4, -20.8)
const RIGHT := [5, 0]           # eighths of a turn each lens has to stand at (see Hollow.way_of)
const BRIDGE := [Vector2(0, -25.0), Vector2(0, -38.0)]
const GATE := Vector2(0, -57.4)
const TUNE := [2, 0, 4, 1, 3]   # what the frogs in the marsh sing, too
const STONES := [Vector2(-10.6, -14.2), Vector2(-3.7, -15.4), Vector2(3.7, -15.4), Vector2(10.6, -14.2)]
const ANSWERS := [2, 3, 1, 0]   # which of them says it back
const BRAZIERS := [Vector2(-6.6, -50.4), Vector2(6.6, -50.4), Vector2(-7.0, -61.4), Vector2(6.4, -62.0)]
const BOSS := Vector2(0, -57.0)
const BOULDER := Vector2(10.3, -37.0)
const CART := Vector2(-15.0, -27.6)
