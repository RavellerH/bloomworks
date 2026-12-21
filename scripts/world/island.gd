class_name Island
## The island's shape as one height function (meters), shared by the terrain and anything that
## stands on it. Pure math, no nodes.
##
## Flat buildable zones (meadow, lane, tiered town plateaus and ramps) are authored explicitly so
## machines/foundations have stable ground. Everything else rises into terraced hills, with a
## mountain range to the north-west, a lake to the west, and sea at the edge.

const SIZE := 1024          # heightmap is SIZE x SIZE samples, 1 m apart, centred on the origin
const SEA_LEVEL := -1.0
const BLEND := 30.0         # meters from natural terrain into flat zones
const TERRACE := 5.0        # cliff step height on the hills
const SHORE := 430.0        # radius where the land starts sinking into the sea

## Flat discs: [center, radius, y]. The meadow stays at y=0.
const FLAT_DISCS := [
	[Vector2(0, 0), 44.0, 0.0],      # meadow / starter factory
]
## Moonwell Town's tiers: [rect (x, z, width, depth), y]. Where two touch, the step between them
## is a retaining wall (TownView); elsewhere they ease into the hills.
const TOWN_TIERS := [
	[Rect2(-46, -107, 92, 61), 0.0],   # Tier 0: lower town, plaza and gate
	[Rect2(-26, -146, 52, 39), 3.0],   # Tier 1: Main Street
	[Rect2(-36, -178, 54, 32), 6.0],   # Tier 2: Uptown
]
## Flat/sloped capsules: [a, b, radius, y_a, y_b]. Inside one, it wins over the tiers.
const LANES := [
	[Vector2(0, -34), Vector2(0, -66), 9.0, 0.0, 0.0],      # meadow -> town gate
	[Vector2(0, -104), Vector2(0, -116), 3.6, 0.0, 3.0],    # ramp Tier 0 -> Tier 1
	[Vector2(-9, -105), Vector2(-9, -111), 1.5, 0.0, 3.0],  # stairs Tier 0 -> Tier 1
	[Vector2(0, -142), Vector2(0, -154), 3.6, 3.0, 6.0],    # ramp Tier 1 -> Tier 2
	[Vector2(9, -143), Vector2(9, -149), 1.5, 3.0, 6.0],    # stairs Tier 1 -> Tier 2
]
const LAKE := [Vector2(-120, 40), 34.0, 7.0]  # centre, radius, depth

## Once the baked terrain is loaded (WorldTerrain), heights come from it, sculpting included.
static var data: Terrain3DData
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


static func _disc_info(x: float, z: float) -> Array:
	var p := Vector2(x, z)
	var best_d := INF
	var best_y := 0.0
	for disc in FLAT_DISCS:
		var d: float = p.distance_to(disc[0]) - float(disc[1])
		if d < best_d:
			best_d = d
			best_y = disc[2]
	for tier in TOWN_TIERS:
		var r: Rect2 = tier[0]
		var q := (p - r.get_center()).abs() - r.size / 2.0
		var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
		if d < best_d - 0.001:
			best_d = d
			best_y = tier[1]
	return [maxf(best_d, 0.0), best_y]


static func _lane_info(x: float, z: float) -> Array:
	var p := Vector2(x, z)
	var best_d := INF
	var best_y := 0.0
	for lane in LANES:
		var a: Vector2 = lane[0]
		var b: Vector2 = lane[1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d: float = p.distance_to(a + (b - a) * t) - float(lane[2])
		if d < best_d:
			best_d = d
			best_y = lerpf(lane[3], lane[4], t)
	return [maxf(best_d, 0.0), best_y]


static func _zone_info(x: float, z: float) -> Array:
	var disc := _disc_info(x, z)
	var lane := _lane_info(x, z)
	return disc if disc[0] < lane[0] else lane


## Distance from (x, z) to the nearest authored flat/sloped zone (0 inside one).
static func flat_distance(x: float, z: float) -> float:
	return _zone_info(x, z)[0]


## Authored surface height for flat/sloped zones; INF when outside all zones.
static func surface_height(x: float, z: float) -> float:
	var info := _zone_info(x, z)
	return info[1] if info[0] == 0.0 else INF


static func height(x: float, z: float) -> float:
	if data != null:
		var baked := data.get_height(Vector3(x, 0, z))
		if not is_nan(baked):
			return baked
	if _hills == null:
		_noise()
	var zone := _zone_info(x, z)
	var d: float = zone[0]
	var zone_y: float = zone[1]
	# Rolling hills cut into terraces, so they read as cliffs and ledges you can build on.
	var h := 8.0 + _hills.get_noise_2d(x, z) * 14.0
	h = floorf(h / TERRACE) * TERRACE + smoothstep(0.75, 1.0, fmod(h, TERRACE) / TERRACE) * TERRACE
	# Mountains rise toward the north-west.
	var range_mask := smoothstep(90.0, 280.0, Vector2(x, z).dot(Vector2(-0.6, -0.8)))
	h += maxf(_ridges.get_noise_2d(x, z), 0.0) * 90.0 * range_mask + 28.0 * range_mask
	var lake_d := Vector2(x, z).distance_to(LAKE[0])
	h = lerpf(h, SEA_LEVEL - LAKE[2], 1.0 - smoothstep(LAKE[1] * 0.5, LAKE[1], lake_d))
	var shore := smoothstep(SHORE, SIZE / 2.0, Vector2(x, z).length())
	h = lerpf(h, SEA_LEVEL - 10.0, shore)
	if d == 0.0:
		return zone_y
	# Blend natural terrain toward the authored zone height near zone edges.
	return lerpf(zone_y, h, smoothstep(0.0, BLEND, d))
