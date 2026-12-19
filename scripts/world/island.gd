class_name Island
## The island's shape as one height function (meters), shared by the terrain and anything that
## stands on it. Pure math, no nodes.
##
## The meadow (factory), the lane and the town stay perfectly flat at y = 0, because the factory
## grid and house foundations sit at 0. Everything else rises into terraced hills, a mountain
## range to the north-west, a lake to the west, and drops into the sea at the edge.

const SIZE := 512           # heightmap is SIZE x SIZE samples, 1 m apart, centred on the origin
const SEA_LEVEL := -1.0
const BLEND := 28.0         # meters from a flat zone's edge to full hill height
const TERRACE := 5.0        # cliff step height on the hills
const SHORE := 205.0        # radius where the land starts sinking into the sea

## [centre, radius] flat discs, plus the lane as a capsule between two points.
const FLAT_DISCS := [[Vector2(0, 0), 40.0], [Vector2(0, -80), 52.0]]
const LANE := [Vector2(0, -30), Vector2(0, -60), 9.0]
const LAKE := [Vector2(-75, 15), 26.0, 6.0]  # centre, radius, depth

static var _hills: FastNoiseLite
static var _ridges: FastNoiseLite


static func _noise() -> void:
	_hills = FastNoiseLite.new()
	_hills.seed = 3
	_hills.frequency = 0.009
	_hills.fractal_octaves = 4
	_ridges = FastNoiseLite.new()
	_ridges.seed = 9
	_ridges.frequency = 0.006
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 3


## Distance from (x, z) to the nearest flat zone (0 inside one).
static func flat_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := INF
	for disc in FLAT_DISCS:
		d = minf(d, p.distance_to(disc[0]) - disc[1])
	var a: Vector2 = LANE[0]
	var b: Vector2 = LANE[1]
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	d = minf(d, p.distance_to(a + (b - a) * t) - LANE[2])
	return maxf(d, 0.0)


static func height(x: float, z: float) -> float:
	if _hills == null:
		_noise()
	var d := flat_distance(x, z)
	if d == 0.0:
		return 0.0
	# Rolling hills cut into terraces, so they read as cliffs and ledges you can build on.
	var h := 8.0 + _hills.get_noise_2d(x, z) * 14.0
	h = floorf(h / TERRACE) * TERRACE + smoothstep(0.75, 1.0, fmod(h, TERRACE) / TERRACE) * TERRACE
	# Mountains rise toward the north-west.
	var range_mask := smoothstep(60.0, 170.0, Vector2(x, z).dot(Vector2(-0.6, -0.8)))
	h += maxf(_ridges.get_noise_2d(x, z), 0.0) * 75.0 * range_mask + 25.0 * range_mask
	h *= smoothstep(0.0, BLEND, d)
	var lake_d := Vector2(x, z).distance_to(LAKE[0])
	h = lerpf(h, SEA_LEVEL - LAKE[2], 1.0 - smoothstep(LAKE[1] * 0.5, LAKE[1], lake_d))
	var shore := smoothstep(SHORE, SIZE / 2.0, Vector2(x, z).length())
	return lerpf(h, SEA_LEVEL - 10.0, shore)
