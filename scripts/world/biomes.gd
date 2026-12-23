class_name Biomes
extends RefCounted
## The island's regions: where each biome sits, how its ground rises, and what it is painted with.
## Pure data plus height/texture rules; Island.height blends these with the authored town and
## meadow zones, WorldTerrain bakes them into Terrain3D. North = −Z.

## Terrain3D texture ids (WorldTerrain builds the textures in this order).
enum Tex { ROCK, GRASS, PATH, SNOW, SAND, SANDSTONE, ASH, MUD, MOSS, BLOSSOM, LAVA, GLOAM }

## id: name, centre (x, z), radius, map colour, ground and cliff textures.
const LIST := {
	"frost": {"name": "Frostpeak Summit", "center": Vector2(-20, -350), "radius": 207.4, "map": Color("eef4ff"), "ground": Tex.SNOW, "cliff": Tex.ROCK},
	"ember": {"name": "Ember Crater", "center": Vector2(-255, -265), "radius": 140.3, "map": Color("8a4a3c"), "ground": Tex.ASH, "cliff": Tex.ROCK},
	"grove": {"name": "Moonlight Grove", "center": Vector2(-255, -125), "radius": 115.9, "map": Color("9a7fe0"), "ground": Tex.GLOAM, "cliff": Tex.ROCK},
	"elder": {"name": "Mossveil Sanctum", "center": Vector2(285, -150), "radius": 210.0, "map": Color("3f8a4a"), "ground": Tex.MOSS, "cliff": Tex.ROCK},
	"desert": {"name": "Sunspire Desert", "center": Vector2(-290, 20), "radius": 152.5, "map": Color("e8b070"), "ground": Tex.SAND, "cliff": Tex.SANDSTONE},
	"lake": {"name": "Starfall Lake", "center": Vector2(-110, 25), "radius": 70.0, "map": Color("5fb0e0"), "ground": Tex.GRASS, "cliff": Tex.ROCK},
	"fields": {"name": "Blooming Fields", "center": Vector2(270, 85), "radius": 140.3, "map": Color("ffb7d5"), "ground": Tex.BLOSSOM, "cliff": Tex.ROCK},
	"coast": {"name": "Azure Coast", "center": Vector2(-270, 205), "radius": 128.1, "map": Color("7fd3d0"), "ground": Tex.GRASS, "cliff": Tex.SANDSTONE},
	"marsh": {"name": "Misty Marsh", "center": Vector2(-15, 235), "radius": 146.4, "map": Color("6f8a6a"), "ground": Tex.MUD, "cliff": Tex.MOSS},
	"bamboo": {"name": "Verdant Bamboo", "center": Vector2(235, 245), "radius": 134.2, "map": Color("8fd06a"), "ground": Tex.MOSS, "cliff": Tex.ROCK},
	"reef": {"name": "Pearlhaven", "center": REEF, "radius": 130.0, "map": Color("f3dfb4"), "ground": Tex.SAND, "cliff": Tex.SANDSTONE},
}
## A small island of its own in the south-western sea: a hill, a beach, a lagoon and a ring of reef round
## it, with a drowned town in a hollow on the side that faces Moonwell. [metres out, height] from its middle.
const REEF := Vector2(-405, 405)
const REEF_REACH := 114.0
const REEF_SLOPE := [[0.0, 9.0], [13.0, 8.0], [25.0, 4.2], [36.0, 1.1], [45.0, -0.7], [53.0, -2.6], [62.0, -4.6], [73.0, -4.7], [81.0, -2.2], [86.0, -3.2], [96.0, -8.6], [106.0, -10.0], [200.0, -10.0]]
const DROWNED := Vector2(-352, 350)
const DROWNED_FLOOR := -14.0
const GARDEN := Vector2(-384, 467)     # the White Garden's level floor in the lagoon
const GARDEN_FLOOR := -5.8
const BELLS := Vector2(-466, 424)      # and the Tide Bells', to the west
const BELLS_FLOOR := -6.4
const FOREST := Vector2(-434, 341)     # and the Dark Forest's, to the north
const TIDE_BED := Vector2(-190, 412)      # where the Long Tide lay down
const FOREST_FLOOR := -8.2
## Rivers as polylines: from the snowfields down to the lake, the lake out to the marsh, and an
## eastern one through Mossveil to the sea.
const RIVERS := [
	[Vector2(-40, -240), Vector2(-78, -180), Vector2(-92, -110), Vector2(-100, -50), Vector2(-105, -25)],
	[Vector2(-80, 85), Vector2(-55, 140), Vector2(-25, 195), Vector2(-15, 240)],
	[Vector2(60, -265), Vector2(130, -215), Vector2(200, -150), Vector2(255, -95), Vector2(320, -40), Vector2(380, 10), Vector2(440, 30)],
]
## The terraced old sanctum in the north of Mossveil, below the sky islands.
const SANCTUM_RUINS := Vector2(270, -255)
const RIVER_BED := -2.6
const RIVER_WIDTH := 4.5

static var _hills: FastNoiseLite
static var _ridges: FastNoiseLite
static var _detail: FastNoiseLite
static var _warp: FastNoiseLite
static var _mesa: FastNoiseLite


static func _noise() -> void:
	_hills = FastNoiseLite.new()
	_hills.seed = 3
	_hills.frequency = 0.009
	_hills.fractal_octaves = 4
	_ridges = FastNoiseLite.new()
	_ridges.seed = 9
	_ridges.frequency = 0.011
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 17
	_detail.frequency = 0.04
	_detail.fractal_octaves = 3
	_warp = FastNoiseLite.new()
	_warp.seed = 23
	_warp.frequency = 0.006
	_mesa = FastNoiseLite.new()
	_mesa.seed = 31
	_mesa.frequency = 0.014
	_mesa.fractal_octaves = 2


## Biome weights at (x, z): id -> weight, summing to 1 with the plain countryside as "".
static func weights(x: float, z: float) -> Dictionary:
	if _hills == null:
		_noise()
	var p := Vector2(x, z) + Vector2(_warp.get_noise_2d(x, z), _warp.get_noise_2d(z + 300.0, x - 300.0)) * 45.0
	var out := {"": 0.12}
	var total := 0.12
	for id in LIST:
		var b: Dictionary = LIST[id]
		var w := smoothstep(1.0, 0.5, (Vector2(x, z) if id == "reef" else p).distance_to(b.center) / b.radius)
		if w > 0.0:
			out[id] = w
			total += w
	for id in out:
		out[id] /= total
	return out


static func dominant(x: float, z: float) -> String:
	var w := weights(x, z)
	var best := ""
	for id in w:
		if w[id] > w.get(best, 0.0):
			best = id
	return best


## The land's natural height before the town/meadow zones are pressed flat.
static func natural_height(x: float, z: float) -> float:
	if Vector2(x, z).distance_to(REEF) < REEF_REACH:
		return reef_height(x, z)
	var w := weights(x, z)
	var h := 0.0
	for id in w:
		h += _height(id, x, z) * w[id]
	h = _carve_rivers(x, z, h)
	var coast := 430.0 + _warp.get_noise_2d(x * 2.0, z * 2.0) * 22.0
	return lerpf(h, -10.0, smoothstep(coast - 14.0, coast + 4.0, Vector2(x, z).length()))


static func reef_height(x: float, z: float) -> float:
	if _hills == null:
		_noise()
	var from := Vector2(x, z) - REEF
	var edge := smoothstep(REEF_REACH, 92.0, from.length())
	var d := from.length() + (_detail.get_noise_2d(x * 0.45, z * 0.45) * 9.0 + sin(from.angle() * 3.0 + 0.8) * 3.0) * edge
	var h := -10.0
	for i in REEF_SLOPE.size() - 1:
		if d < REEF_SLOPE[i + 1][0]:
			h = lerpf(REEF_SLOPE[i][1], REEF_SLOPE[i + 1][1], smoothstep(REEF_SLOPE[i][0], REEF_SLOPE[i + 1][0], maxf(d, 0.0)))
			break
	h += _detail.get_noise_2d(x * 1.4, z * 1.4) * 0.5 * edge
	var crest := smoothstep(72.0, 80.0, d) * smoothstep(90.0, 83.0, d)
	h += crest * smoothstep(0.05, 0.35, _mesa.get_noise_2d(x * 3.0 + 90.0, z * 3.0)) * 3.0     # rocks that stand out of the water
	h -= crest * smoothstep(-0.15, -0.4, _mesa.get_noise_2d(x * 1.6 + 40.0, z * 1.6)) * 2.4    # and ways in between them
	h = lerpf(GARDEN_FLOOR + _detail.get_noise_2d(x * 1.2, z * 1.2) * 0.12, h, smoothstep(11.5, 19.0, Vector2(x, z).distance_to(GARDEN)))
	h = lerpf(BELLS_FLOOR + _detail.get_noise_2d(x * 1.2, z * 1.2) * 0.10, h, smoothstep(16.0, 23.0, Vector2(x, z).distance_to(BELLS)))
	h = lerpf(FOREST_FLOOR + _detail.get_noise_2d(x * 1.2, z * 1.2) * 0.35, h, smoothstep(17.0, 25.0, Vector2(x, z).distance_to(FOREST)))
	return lerpf(DROWNED_FLOOR + _detail.get_noise_2d(x * 0.8, z * 0.8) * 0.35, h, smoothstep(25.0, 41.0, Vector2(x, z).distance_to(DROWNED) + _detail.get_noise_2d(x * 0.6, z * 0.6) * 4.0))


## How far a swimmer at `p` is out of the waters she may swim in, as the way back to them; zero inside.
static func way_back(p: Vector2) -> Vector2:
	var home := p.normalized() * minf(p.length(), 465.0)
	var a := REEF.normalized() * 440.0
	var lane := a + (REEF - a) * clampf((p - a).dot(REEF - a) / (REEF - a).length_squared(), 0.0, 1.0)
	lane += (p - lane).limit_length(48.0)
	var isle := REEF + (p - REEF).limit_length(103.0)
	var best := home
	for q: Vector2 in [lane, isle]:
		if p.distance_to(q) < p.distance_to(best):
			best = q
	return best - p


static func _height(id: String, x: float, z: float) -> float:
	var hills := _hills.get_noise_2d(x, z)
	match id:
		"frost":
			var d := Vector2(x, z).distance_to(LIST.frost.center) / LIST.frost.radius
			return 40.0 + (1.0 - d) * 60.0 + maxf(_ridges.get_noise_2d(x * 0.6, z * 0.6), 0.0) * 70.0 + _hills.get_noise_2d(x, z) * 10.0
		"ember":
			var d := Vector2(x, z).distance_to(LIST.ember.center)
			var cone := 88.0 * (1.0 - smoothstep(0.0, LIST.ember.radius, d))
			cone -= pow(1.0 - minf(d / 24.0, 1.0), 2.0) * 38.0
			var channel := 2.5 if _lava(x, z) else 0.0
			return cone + _detail.get_noise_2d(x, z) * 5.0 - channel
		"grove":
			return 9.0 + hills * 7.0
		"elder":
			var forest := 10.0 + hills * 9.0
			var plateau := _terrace(24.0 + hills * 6.0, 6.0)
			return lerpf(forest, plateau, smoothstep(115.0, 55.0, Vector2(x, z).distance_to(SANCTUM_RUINS)))
		"desert":
			var m := _mesa.get_noise_2d(x, z)
			var mesa := smoothstep(0.18, 0.24, m) * 16.0 + smoothstep(0.4, 0.45, m) * 10.0
			return 3.0 + _detail.get_noise_2d(x, z) * 1.2 + mesa
		"lake":
			var d := Vector2(x, z).distance_to(LIST.lake.center) / LIST.lake.radius
			var islet := smoothstep(0.45, 0.6, _mesa.get_noise_2d(x * 2.0, z * 2.0)) * 9.0
			return lerpf(-8.0 + islet, 2.0, smoothstep(0.55, 0.92, d))
		"fields":
			return 2.5 + hills * 3.0
		"coast":
			return _terrace(13.0 + hills * 6.0, 5.0)
		"marsh":
			return -0.7 + _detail.get_noise_2d(x, z) * 1.3 + hills * 0.8
		"bamboo":
			return 9.0 + hills * 11.0
	return 6.0 + hills * 7.0


static func _terrace(h: float, step: float) -> float:
	return floorf(h / step) * step + smoothstep(0.75, 1.0, fmod(h, step) / step) * step


## Thin glowing channels down the volcano's flanks.
static func _lava(x: float, z: float) -> bool:
	var d := Vector2(x, z).distance_to(LIST.ember.center)
	return d > 18.0 and d < 85.0 and _ridges.get_noise_2d(x * 2.2, z * 2.2) > 0.7


static func river_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for river in RIVERS:
		for i in river.size() - 1:
			var a: Vector2 = river[i]
			var b: Vector2 = river[i + 1]
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + (b - a) * t))
	return best + _detail.get_noise_2d(x * 0.5, z * 0.5) * 2.5


static func _carve_rivers(x: float, z: float, h: float) -> float:
	var d := river_distance(x, z)
	var bank := RIVER_WIDTH + 6.0 + maxf(h, 0.0) * 0.35
	return lerpf(RIVER_BED, h, smoothstep(RIVER_WIDTH, bank, d)) if h > RIVER_BED else h


## Control-map texture for a point: [base, overlay, blend 0..255]. Overlay is the biome's cliff
## texture, faded in by slope; beaches and river banks turn to sand, peaks to snow.
static func paint(x: float, z: float, h: float, slope: float) -> Array:
	var id := dominant(x + _detail.get_noise_2d(x * 3.0, z * 3.0) * 9.0, z + _detail.get_noise_2d(z * 3.0 + 70.0, x * 3.0) * 9.0)
	var ground: int = Tex.GRASS
	var cliff: int = Tex.ROCK
	if id != "":
		ground = LIST[id].ground
		cliff = LIST[id].cliff
	if id == "frost" and h < 55.0 + _detail.get_noise_2d(x, z) * 8.0:
		ground = Tex.MOSS
	if id == "ember" and _lava(x, z):
		ground = Tex.LAVA
	if h < Island.SEA_LEVEL + 1.4 and id != "marsh" and id != "lake":
		ground = Tex.SAND
	if id == "lake" and h < 2.4:
		ground = Tex.SAND
	if id == "reef" and h > 2.9 + _detail.get_noise_2d(x * 2.0, z * 2.0) * 1.6:
		ground = Tex.GRASS
	if river_distance(x, z) < RIVER_WIDTH + 2.5 and id != "marsh":
		ground = Tex.SAND
	if id == "" and slope < 0.5:
		ground = Tex.GRASS
	var steep := 1.3 if ground == Tex.SNOW else (1.1 if ground == Tex.ASH else 0.45)
	var blend := int(clampf((slope - steep) / 0.6, 0.0, 1.0) * 255.0)
	if ground == Tex.LAVA:
		blend = 0
	return [ground, cliff, blend]
