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

## Flat discs: [center, radius, y]. The meadow stays at y=0.
const FLAT_DISCS := [
	[Vector2(0, 0), 44.0, 0.0],      # meadow / starter factory
]
## Moonwell Town's tiers: [centre, radii, y], ellipses stacked toward the citadel in the north.
## A higher tier wins inside it; its rim is a curved retaining wall (TownView).
const TOWN_TIERS := [
	[Vector2(0, -120), Vector2(54, 62), 0.0],   # Tier 0: the lower ring, plaza and gate
	[Vector2(0, -140), Vector2(40, 34), 3.0],   # Tier 1: Main Street ring
	[Vector2(0, -154), Vector2(26, 17), 6.0],   # Tier 2: Uptown and the citadel
]
## Width of the strip behind a tier's retaining wall where the ground is left low; a paved walk
## (TownView) covers it.
const RIM := 1.9
## Stairs up a tier's rim: [tier climbed to, angle on its ellipse (deg, 90 = south), width, grand].
const STAIRS := [
	[1, 90.0, 7.0, true], [1, 26.0, 3.2, false], [1, 148.0, 3.2, false],
	[2, 90.0, 7.0, true], [2, 146.0, 3.2, false],
]
## Flat/sloped capsules: [a, b, radius, y_a, y_b]. Inside one, it wins over the tiers.
static var LANES: Array = _lanes()
## Level ground cut into the hills for Frostpeak's sights and the caravan camp: [centre, radius, y, blend].
const PEAK_SITES := {
	"shrine": [Vector2(-20, -380), 13.0, 122.0, 14.0],
	"watchtower": [Vector2(40, -318), 7.0, 118.0, 12.0],
	"hermitage": [Vector2(24, -222), 15.0, 76.0, 10.0],
	"dragon": [Vector2(88, -338), 22.0, 70.0, 14.0],
	"springs": [Vector2(-115, -300), 12.0, 60.0, 12.0],
	"hut": [Vector2(49, -232), 11.0, 76.0, 9.0],
	"kiln": [Vector2(-170, -204), 11.0, 15.6, 9.0],
	"mine": [Vector2(50, -186), 7.0, 8.0, 5.0],
	"camp": [Vector2(21, -48), 11.0, 0.0, 7.0],
	"station": [Vector2(80, -172), 5.0, 12.0, 12.0],
	"forge": [Vector2(-228, -262), 9.0, 74.0, 7.0],
	"elder": [Vector2(320, -84), 18.0, 7.5, 9.0],
	"cove": [Vector2(-383, 151), 12.0, 1.7, 8.0],
	"beacon": [Vector2(-333, 244), 13.0, 9.0, 6.0],
	"bamboo": [Vector2(232, 242), 10.0, 4.8, 5.0],
	"gate": [Vector2(92, -44), 18.0, 6.0, 11.0],
	"home": [Vector2(-47, 81), 17.0, 3.0, 12.0],   # her own plot, by the lake: level with a floor (Structures.STOREY)
}
const LAKE := [Vector2(-110, 25), 70.0, 8.0]  # Starfall Lake: centre, radius, depth (see Biomes)

## Once the baked terrain is loaded (WorldTerrain), heights come from it, sculpting included.
static var data: Terrain3DData


static func tier_point(tier: int, angle: float) -> Vector2:
	var r: Vector2 = TOWN_TIERS[tier][1]
	var c: Vector2 = TOWN_TIERS[tier][0]
	return c + Vector2(r.x * cos(angle), r.y * sin(angle))


static func tier_normal(tier: int, angle: float) -> Vector2:
	var r: Vector2 = TOWN_TIERS[tier][1]
	return Vector2(cos(angle) / r.x, sin(angle) / r.y).normalized()


## Signed distance (approximate) from (x, z) to a tier's rim; negative inside.
static func tier_distance(tier: int, x: float, z: float) -> float:
	var r: Vector2 = TOWN_TIERS[tier][1]
	var c: Vector2 = TOWN_TIERS[tier][0]
	var q := Vector2(x, z) - c
	var k0 := (q / r).length()
	var k1 := (q / (r * r)).length()
	return k0 * (k0 - 1.0) / maxf(k1, 0.0001)


## A flight of stairs: [foot (lower tier), head (upper tier), width, grand].
static func stair(i: int) -> Array:
	var s: Array = STAIRS[i]
	var a := deg_to_rad(s[1])
	var p := tier_point(s[0], a)
	var n := tier_normal(s[0], a)
	var grand: bool = s[3]
	var lo := p + n * (3.0 if grand else 2.5)
	var hi := p - n * (9.0 if grand else 4.5)
	var y: float = TOWN_TIERS[s[0]][2]
	return [Vector3(lo.x, y - 3.0, lo.y), Vector3(hi.x, y, hi.y), s[2], grand]


static func _lanes() -> Array:
	var out: Array = [[Vector2(0, -34), Vector2(0, -66), 9.0, 0.0, 0.0]]  # meadow -> town gate
	for i in STAIRS.size():
		var s := stair(i)
		var lo: Vector3 = s[0]
		var hi: Vector3 = s[1]
		out.append([Vector2(lo.x, lo.z), Vector2(hi.x, hi.z), s[2] / 2.0 + (0.1 if s[3] else 0.0), lo.y, hi.y])
	return out


static func _disc_info(x: float, z: float) -> Array:
	var p := Vector2(x, z)
	var best_d := INF
	var best_y := 0.0
	for disc in FLAT_DISCS:
		var d: float = p.distance_to(disc[0]) - float(disc[1])
		if d < best_d:
			best_d = d
			best_y = disc[2]
	for i in range(TOWN_TIERS.size() - 1, -1, -1):
		var d := tier_distance(i, x, z)
		if d <= 0.0:
			return [0.0, TOWN_TIERS[i][2]]
		if d < best_d - 0.001:
			best_d = d
			best_y = TOWN_TIERS[i][2]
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
	var d: float = _zone_info(x, z)[0]
	for site: Array in PEAK_SITES.values():
		d = minf(d, maxf(Vector2(x, z).distance_to(site[0]) - site[1], 0.0))
	return d


## Authored surface height for flat/sloped zones; INF when outside all zones.
static func surface_height(x: float, z: float) -> float:
	var info := _zone_info(x, z)
	return info[1] if info[0] == 0.0 else INF


## The highest and the lowest the ground comes under one cell.
static func lie(c: Vector3) -> Vector2:
	var out := Vector2(-INF, INF)
	for off: Vector2 in [Vector2.ZERO, Vector2(0.9, 0.9), Vector2(-0.9, 0.9), Vector2(0.9, -0.9), Vector2(-0.9, -0.9)]:
		var h := height(c.x + off.x, c.z + off.y)
		out = Vector2(maxf(out.x, h), minf(out.y, h))
	return out


static func height(x: float, z: float) -> float:
	if data != null:
		var baked := data.get_height(Vector3(x, 0, z))
		if not is_nan(baked):
			return baked
	var zone := _zone_info(x, z)
	var d: float = zone[0]
	var zone_y: float = zone[1]
	var h := Biomes.natural_height(x, z)
	if d == 0.0:
		if _lane_info(x, z)[0] > 0.0:
			for tier in [2, 1]:
				var inside := tier_distance(tier, x, z)
				if inside <= 0.0:
					return TOWN_TIERS[tier - 1][2] if inside > -RIM else zone_y
		return zone_y
	# Blend natural terrain toward the authored zone height near zone edges.
	h = lerpf(zone_y, h, smoothstep(0.0, BLEND, d))
	for site: Array in PEAK_SITES.values():
		var off := Vector2(x, z).distance_to(site[0]) - float(site[1])
		if off < site[3]:
			h = lerpf(site[2], h, smoothstep(0.0, site[3], off))
	return h
