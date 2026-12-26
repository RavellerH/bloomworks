class_name Stillgarden
extends FarPlace
## The garden behind the good jars at the apothecary's, where it has been the same snowy evening for
## fifteen years. Nine herbs as tall as trees are asleep in it; each wakes to something different, and
## where one wakes the spring runs out from its foot. How much of the ground is green is painted into a
## picture (`_mask`), which the ground, the grass, the trees and the hanging snow all read.
## The words are in StillWords.

const WALL := 64.0
const N := 256                    # the picture's side
const SPAN := 150.0               # and the metres it covers
const TABLE := Vector3(0, 0, 0)
const STAG := Vector3(0, 0, -45)
const POND := Vector3(-31, 0, 17)
## Where each herb grows: how far round (degrees, 0 is east, 90 south), how far out.
const BEDS := {"rosemary": [62.0, 25.0], "mint": [24.0, 33.0], "chamomile": [100.0, 37.0], "elder": [140.0, 44.0], "lavender": [182.0, 40.0], "sage": [222.0, 34.0], "thyme": [258.0, 27.0], "mugwort": [300.0, 41.0], "rue": [322.0, 22.3]}
const HERB_ORDER := ["rosemary", "mint", "chamomile", "elder", "lavender", "sage", "thyme", "mugwort"]
const TALL := {"rosemary": 6.4, "lavender": 6.2, "chamomile": 4.8, "mint": 3.0, "elder": 9.0, "sage": 5.0, "thyme": 3.0, "mugwort": 7.6, "rue": 4.0}
const POUR := {"glowcap_salve": 2, "dew_tonic": 2}
const MINT_RUN := [Vector3(30, 0, 13.4), Vector3(38, 0, 30), Vector3(18, 0, 46), Vector3(5, 0, 33), Vector3(14, 0, 22)]
const GREEN_ENOUGH := 0.90        # how much of it, before the stag stops to be thanked

const SKY := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform float dawn = 0.0;
float star(vec3 d, float many, float seed) {
	vec2 at = vec2(atan(d.x, d.z) * many / 6.2832, d.y * many * 0.36);
	vec2 cell = floor(at);
	float luck = fract(sin(dot(cell, vec2(127.1, 311.7)) + seed) * 43758.5);
	vec2 off = fract(at) - (0.25 + 0.5 * vec2(fract(luck * 71.3), fract(luck * 193.7)));
	return exp(-dot(off, off) * 700.0) * step(0.62, luck) * (0.6 + 0.4 * sin(TIME * (0.6 + luck * 2.0) + luck * 40.0));
}
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	float west = 0.5 + 0.5 * dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(-0.6, 0.0, -0.8)));
	vec3 dusk = mix(mix(vec3(0.36, 0.33, 0.62), vec3(0.93, 0.56, 0.62), pow(max(west, 0.0), 2.0)), vec3(0.10, 0.12, 0.34), pow(up, 0.48));
	float east = 0.5 + 0.5 * dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(0.5, 0.0, -0.85)));
	vec3 morning = mix(mix(vec3(0.98, 0.80, 0.74), vec3(1.0, 0.82, 0.52), pow(max(east, 0.0), 2.0)), vec3(0.42, 0.66, 0.94), pow(up, 0.55));
	vec3 c = mix(dusk, morning, dawn);
	vec2 flat_ = d.xz / (up + 0.18);
	float veil = texture(drift, flat_ * vec2(0.055, 0.085) + TIME * 0.0012).r * 0.62 + texture(drift, flat_ * vec2(0.13, 0.19) - TIME * 0.0020).g * 0.38;
	veil = smoothstep(0.48, 0.76, veil) * smoothstep(0.0, 0.14, up);
	c = mix(c, mix(vec3(0.74, 0.52, 0.72), vec3(1.0, 0.92, 0.84), dawn), veil * 0.55);
	c += (star(d, 90.0, 3.0) + star(d, 170.0, 9.0) * 0.7) * (1.0 - dawn) * smoothstep(0.12, 0.45, up);
	float sunward = dot(d, normalize(vec3(0.5, 0.20, -0.85)));
	c += dawn * (vec3(1.0, 0.80, 0.50) * pow(max(sunward, 0.0), 40.0) * 0.5 + vec3(1.0, 0.95, 0.82) * smoothstep(0.9985, 0.9992, sunward));
	float moonward = dot(d, normalize(vec3(0.5, 0.42, 0.6)));
	c += (1.0 - dawn) * (vec3(0.30, 0.32, 0.46) * pow(max(moonward, 0.0), 60.0) + vec3(0.95, 0.96, 1.0) * smoothstep(0.9988, 0.9992, moonward));
	COLOR = c;
}"""
const GROUND := """shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform vec3 middle;
uniform float dawn = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle; }
void fragment() {
	float lumps = texture(drift, at.xz * 0.09).r;
	float fine = texture(drift, at.xz * 0.41).g;
	float m = texture(mask, at.xz / 150.0 + 0.5).r + (lumps - 0.5) * 0.45;
	float up = smoothstep(0.40, 0.60, m);
	vec3 snow = mix(vec3(0.70, 0.76, 0.96), vec3(0.97, 0.97, 1.0), smoothstep(0.3, 0.7, lumps * 0.6 + fine * 0.4));
	float glitter = step(0.985, fract(sin(dot(floor(at.xz * 26.0), vec2(12.9898, 78.233))) * 43758.5)) * step(0.6, fract(dot(VIEW, vec3(37.0, 91.0, 53.0))));
	vec3 grass = mix(vec3(0.30, 0.52, 0.22), vec3(0.62, 0.80, 0.36), smoothstep(0.25, 0.75, lumps * 0.5 + fine * 0.5));
	float r = length(at.xz);
	float path = smoothstep(1.7, 1.2, abs(at.x)) * step(4.0, at.z) * step(at.z, 62.0);
	path = max(path, smoothstep(1.5, 1.0, abs(r - 19.0)));
	path = max(path, smoothstep(6.6, 6.0, r));
	vec2 slab = vec2(atan(at.x, at.z) * 14.0, r * 1.2);
	vec3 stone = mix(vec3(0.66, 0.60, 0.62), vec3(0.80, 0.74, 0.72), fine) * (0.86 + 0.14 * step(0.08, fract(slab.x)) * step(0.10, fract(slab.y)));
	grass = mix(grass, stone, path * 0.92);
	snow = mix(snow, snow * vec3(0.86, 0.88, 0.96), path * 0.55);
	ALBEDO = mix(snow, grass, up);
	float edge = smoothstep(0.34, 0.48, m) * smoothstep(0.64, 0.50, m);
	EMISSION = vec3(1.0, 0.80, 0.42) * edge * 0.85 + vec3(0.9, 0.95, 1.0) * glitter * (1.0 - up) * 0.8;
	ROUGHNESS = mix(0.72, 0.95, up);
	SPECULAR = 0.2;
}"""
## Snow that hangs where it was, and turns to petals.
const FLAKES := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D petal : filter_linear_mipmap;
uniform vec3 middle;
uniform float let_go = 0.0;
varying float gone;
varying float turned;
varying vec3 dye;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec4 luck = INSTANCE_CUSTOM;
	float t = TIME;
	float m = textureLod(mask, (root.xz - middle.xz) / 150.0 + 0.5, 0.0).r;
	turned = let_go;
	float fall = let_go * (t * (0.35 + luck.x * 0.5) + luck.y * 14.0);
	vec3 p = root + vec3(sin(t * 0.3 + luck.x * 40.0) * 0.10, sin(t * 0.23 + luck.y * 50.0) * 0.08, cos(t * 0.27 + luck.z * 60.0) * 0.10);
	if (let_go > 0.0) {
		p.y = middle.y + mod(root.y - middle.y - fall, 15.0);
		p.xz += vec2(sin(t * 0.5 + luck.z * 30.0), cos(t * 0.4 + luck.x * 30.0)) * 0.9 * let_go;
	}
	gone = smoothstep(0.35, 0.75, m) * (1.0 - let_go);
	dye = mix(vec3(1.0, 0.74, 0.84), vec3(1.0, 0.95, 0.93), luck.w);
	float s = (0.030 + 0.035 * luck.x) * mix(1.0, 2.1, let_go);
	float a = luck.y * 40.0 + t * (0.15 + let_go * (0.6 + luck.z));
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	q.x *= mix(1.0, 0.35 + 0.65 * abs(sin(t * (0.8 + luck.x) + luck.z * 20.0)), let_go);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 upward = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + right * q.x + upward * q.y, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float arm = abs(sin(atan(q.y, q.x) * 3.0)) * r;
	float flake = max((1.0 - smoothstep(0.06, 0.16, arm)) * (1.0 - smoothstep(0.75, 0.95, r)), 1.0 - smoothstep(0.12, 0.26, r));
	float leaf = texture(petal, UV).a;
	ALBEDO = mix(vec3(0.95, 0.97, 1.0), dye, turned);
	ALPHA = mix(flake * 0.85, leaf, turned) * (1.0 - gone);
}"""

var _mask: Image
var _seen_mask: ImageTexture
var _discs: Array[Image] = []
var _dirty := true
var _upload := 0.0
var _green := 0.0
var _looks := 0.0
var _sky: ShaderMaterial
var _ground: ShaderMaterial
var _flakes: ShaderMaterial
var _plants: Array[ShaderMaterial] = []
var _light: DirectionalLight3D
var _bounce := FastNoiseLite.new()
var _herbs := {}                  # id -> its node
var _figures := {}                # id -> the plant itself
var _dawn := 0.0
var _warmth := 0.0             # how far the evening has thawed
var _hesper: SchoolPerson
var _stag: Mount
var _antlers: Node3D
var _drift: MeshInstance3D
var _legs: Array[Node3D] = []
var _neck: Node3D
var _gait := 0.0
var _mint := 0
var _mint_at := Vector3.ZERO
var _back := 0.0                  # how long she has had her back to it
var _shy := 0
var _round := 0.0
var _was := INF
var _hand: Node3D
var _lamps: Array = []
var _lit := {}
var _still := 0.0
var _cared := {}
var _crack: MeshInstance3D
var _things: Array[Node3D] = []   # what belongs to the end of it
var _steps := Vector3.ZERO


func _init() -> void:
	id = "still"
	title = "The Stillgarden"
	middle = Vector3(1500, 640, -1500)
	wide = 90.0
	low = -30.0
	high = 90.0
	sight = 260.0


# ---- the cupboard ----

static func open() -> bool:
	return Quests.is_active("sorrel_stillroom") or Quests.is_completed("sorrel_stillroom")


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("far", "still|cupboard")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.7, 2.3, 0.7)
	body.add_child(shape)
	var at_ := Town._in_shop("apothecary", -3.55, 1.75)
	var out := (Town._in_shop("apothecary", 0.0, 1.75) - at_).normalized()
	body.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at_ + Vector3(0, 1.15, 0))
	_crack = MeshInstance3D.new()
	_crack.mesh = QuadMesh.new()
	_crack.mesh.size = Vector2(1.5, 2.2)
	var cold := ShaderMaterial.new()
	cold.shader = Shade.of("""shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 p = UV;
	float seam = exp(-abs(p.x - 0.5 - 0.02 * sin(p.y * 30.0)) * 70.0);
	float breath = exp(-abs(p.x - 0.5) * 7.0) * (0.55 + 0.45 * sin(TIME * 0.9 + p.y * 5.0));
	ALBEDO = (vec3(0.8, 0.9, 1.0) * seam + vec3(0.45, 0.6, 1.0) * breath * 0.35) * smoothstep(0.0, 0.1, p.y) * smoothstep(1.0, 0.9, p.y);
}""")
	_crack.material_override = cold
	_crack.position.z = 0.30
	_crack.visible = false
	body.add_child(_crack)
	beside(body)


func way_home() -> Array:
	var at_ := Town._in_shop("apothecary", -2.3, 1.75)
	var out := (Town._in_shop("apothecary", 0.0, 1.75) - at_).normalized()
	return [at_ + Vector3(0, 0.1, 0), atan2(-out.x, -out.z)]


func doorstep() -> Array:
	return [Vector3(0, height(0, 58) + 0.1, 58.0), 0.0]


# ---- the lie of the land ----

func height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := (_bounce.get_noise_2d(x, z) * 1.5 + 0.35) * smoothstep(8.0, 24.0, r)
	h *= 1.0 - 0.75 * smoothstep(2.6, 1.0, absf(x)) * float(z > 0.0)
	var pond := Vector2(x - POND.x, z - POND.z).length()
	h -= smoothstep(11.0, 6.5, pond) * 1.25
	return h + smoothstep(WALL + 1.0, WALL + 24.0, r) * 7.0


func bed(herb: String) -> Vector3:
	var a := deg_to_rad(BEDS[herb][0])
	var x: float = cos(a) * BEDS[herb][1]
	var z: float = sin(a) * BEDS[herb][1]
	return Vector3(x, height(x, z), z)


func _build() -> void:
	_bounce.frequency = 0.028
	_bounce.seed = 19
	_mask = Image.create(N, N, false, Image.FORMAT_RGBA8)
	_mask.fill(Color(0, 0, 0, 1))
	for k in 24:
		_discs.append(_disc(3 + k * 4))
	_seen_mask = ImageTexture.create_from_image(_mask)
	var noise := drift()
	_sky = sky(SKY)
	_sky.set_shader_parameter("drift", noise)
	world.fog_enabled = true
	world.fog_density = 0.006
	world.fog_sky_affect = 0.0
	_light = sun(Color("b9c4ff"), 0.55, Vector3(deg_to_rad(-38), deg_to_rad(140), 0), true)
	_ground = ShaderMaterial.new()
	_ground.shader = Shade.of(GROUND)
	_ground.set_shader_parameter("mask", _seen_mask)
	_ground.set_shader_parameter("drift", noise)
	_ground.set_shader_parameter("middle", middle)
	_land()
	_walls()
	_plant()
	_make_roses()
	_furnish()
	_hang_snow()
	_lay_table()
	for herb: String in BEDS:
		_make_bed(herb)
	_make_stag()
	_make_door()
	_hesper = person("hesper", Vector3(0, height(0, -6.6), -6.6), 0.0)
	_recall()
	_time(0.0)


static func _disc(r: int) -> Image:
	var side := r * 2 + 1
	var im := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var d := Vector2(x - r, y - r).length() / r
			im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.6, 0.0, 1.0)))
	return im


func _land() -> void:
	var half := 92
	var step := 2.0
	var side := int(half * 2 / step) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in side:
		for i in side:
			var x := -half + i * step
			var z := -half + j * step
			var h := height(x, z)
			st.set_normal(Vector3(height(x - 0.6, z) - height(x + 0.6, z), 1.2, height(x, z - 0.6) - height(x, z + 0.6)).normalized())
			st.add_vertex(Vector3(x, h, z))
	for j in side - 1:
		for i in side - 1:
			var a := j * side + i
			for k in [a, a + 1, a + side, a + 1, a + side + 1, a + side]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ground
	add_child(mi)
	var map := HeightMapShape3D.new()
	var cells := 145
	map.map_width = cells
	map.map_depth = cells
	var data := PackedFloat32Array()
	for j in cells:
		for i in cells:
			data.append(height(i - 72.0, j - 72.0))
	map.map_data = data
	solid(map, Vector3.ZERO)
	var ice := MeshInstance3D.new()
	ice.mesh = CylinderMesh.new()
	ice.mesh.top_radius = 10.6
	ice.mesh.bottom_radius = 10.6
	ice.mesh.height = 0.04
	ice.mesh.radial_segments = 40
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.78, 0.96, 0.72)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic_specular = 0.8
	ice.material_override = glass
	ice.position = POND + Vector3(0, -0.42, 0)
	ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ice)
	var lid := CylinderShape3D.new()
	lid.radius = 10.6
	lid.height = 0.3
	solid(lid, POND + Vector3(0, -0.55, 0))


## An old brick wall all the way round, with snow along the top of it, and lamps.
func _walls() -> void:
	var bricks := []
	var caps := []
	var many_ := 72
	var wide_ := TAU * WALL / many_ + 0.06
	for i in many_:
		var a := i * TAU / many_
		if absf(angle_difference(a, PI / 2.0)) < 0.035:
			continue
		var p := Vector3(cos(a) * WALL, 0, sin(a) * WALL)
		p.y = height(p.x, p.z) + 1.3
		var turn := Basis(Vector3.UP, -a + PI / 2.0)
		bricks.append([Transform3D(turn, p), Color.from_hsv(0.02, 0.28, randf_range(0.52, 0.62))])
		caps.append([Transform3D(turn, p + Vector3(0, 2.62, 0)), Color("f6f7ff")])
		if i % 6 == 3:
			var post := Transform3D(turn, p + Vector3(0, 0.6, 0))
			bricks.append([post.scaled_local(Vector3(0.26, 1.24, 1.9)), Color.from_hsv(0.02, 0.26, 0.56)])
		var hull := BoxShape3D.new()
		hull.size = Vector3(wide_, 9.0, 1.0)
		solid(hull, p, Vector3(0, -a + PI / 2.0, 0))
	var brick := BoxMesh.new()
	brick.size = Vector3(wide_, 5.0, 0.7)
	many(brick, bricks, _own("""	vec2 q = vec2((abs(NORMAL_LOCAL.x) > 0.5 ? LOCAL.z : LOCAL.x) * 2.2, LOCAL.y * 5.0);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	float seam = step(0.06, fract(q.x)) * step(0.10, fract(q.y));
	float luck = fract(sin(dot(floor(q) + floor(WORLD.xz), vec2(12.9, 78.2))) * 43758.5);
	ALBEDO = mix(vec3(0.62, 0.55, 0.56), DYE * (0.82 + 0.34 * luck), seam);"""), true)
	var cap := BoxMesh.new()
	cap.size = Vector3(wide_ + 0.1, 0.30, 1.05)
	many(cap, caps, _own("""	float up = thaw(WORLD.xz * 0.965);
	ALBEDO = mix(vec3(0.95, 0.96, 1.0), vec3(0.36, 0.55, 0.28), up);"""))


## A plain material for many things at once, that knows where it stands and how far the spring has come.
func _own(body: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("""shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec3 middle;
varying vec3 LOCAL;
varying vec3 NORMAL_LOCAL;
varying vec3 WORLD;
varying vec3 DYE;
float thaw(vec2 p) { return smoothstep(0.40, 0.62, texture(mask, p / 150.0 + 0.5).r); }
void vertex() {
	LOCAL = VERTEX;
	NORMAL_LOCAL = NORMAL;
	WORLD = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	DYE = INSTANCE_CUSTOM.rgb;
}
void fragment() {
%s
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}""" % body)
	mat.set_shader_parameter("mask", _seen_mask)
	mat.set_shader_parameter("middle", middle)
	_plants.append(mat)
	return mat


## One of the meadow's own shaders, taught to stay in the ground until the spring gets there.
func _springing(code: String, crown: bool) -> Shader:
	var s := Shader.new()
	s.code = code.replace("void vertex() {", """uniform sampler2D thawed : filter_linear, repeat_disable;
uniform vec3 garden;
void vertex() {
	vec2 lies = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz - garden.xz;
	float come = textureLod(thawed, lies / 150.0 + 0.5, 0.0).r + (fract(lies.x * 3.7 + lies.y * 1.9) - 0.5) * 0.30;
	float grown = smoothstep(0.42, 0.78, come);""" + ("""
	""" if crown else """
	VERTEX *= grown * (1.0 + 0.35 * sin(grown * 3.1416));"""))
	if crown:
		s.code = s.code.replace("tint = mix(INSTANCE_CUSTOM.rgb, season.rgb, season.a);", "tint = mix(vec3(0.84, 0.88, 1.06), INSTANCE_CUSTOM.rgb, grown);\n\tVERTEX *= mix(0.86, 1.0, grown) + 0.10 * sin(grown * 3.1416);")
	return s


func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900
	var kit := Foliage.new()
	kit._blobs.frequency = 1.6
	var small := _springing(Foliage.SHADER.code, false)
	var grass := ShaderMaterial.new()
	grass.shader = small
	grass.set_shader_parameter("sway", 0.2)
	grass.set_shader_parameter("flat_normals", true)
	var flower := ShaderMaterial.new()
	flower.shader = small
	flower.set_shader_parameter("sway", 0.22)
	flower.set_shader_parameter("tint_leaves", false)
	flower.set_shader_parameter("flat_normals", true)
	flower.set_shader_parameter("glow", 0.12)
	var blades := []
	var blooms := []
	var tints := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ffffff"), Color("ffb37a"), Color("8fd3ff"), Color("ff7f9f")]
	for i in 15000:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (WALL - 1.6)
		var p := Vector2(cos(a), sin(a)) * r
		if r < 6.8 or absf(r - 19.0) < 1.4 or (absf(p.x) < 1.7 and p.y > 4.0) or p.distance_to(Vector2(POND.x, POND.z)) < 9.6:
			continue
		var at_ := Vector3(p.x, height(p.x, p.y) - 0.02, p.y)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.25))
		if rng.randf() < 0.60:
			blades.append([Transform3D(turn, at_), Color(rng.randf_range(0.85, 1.1), rng.randf_range(0.95, 1.1), rng.randf_range(0.8, 1.0))])
		else:
			var patch := posmod(int(floor(p.x / 9.0) * 3 + floor(p.y / 8.0) * 5), tints.size())
			blooms.append([Transform3D(turn, at_), tints[patch if rng.randf() < 0.75 else rng.randi() % tints.size()]])
	many(kit._grass_mesh(), blades, grass)
	many(kit._flower_mesh(), blooms, flower)
	var crowns := TreeKit.material("blossom", 0.004, true, 0.10)
	crowns.shader = _springing(TreeKit.SHADER.code, true)
	var trees := []
	var mesh := TreeKit.tree(9, Color("6b4a3a"), 3.6, 7, 1.6, 1.1)
	var hues := [Color("ffc0d8"), Color("fff0f2"), Color("ffd9a8"), Color("d8c4ff"), Color("ff9fc0")]
	for i in 34:
		var a := i * TAU / 34.0 + 0.09
		var r := WALL - rng.randf_range(4.0, 8.5)
		var p := Vector2(cos(a), sin(a)) * r
		var close := absf(p.x) < 4.0 and p.y > 0.0
		for herb: String in BEDS:
			close = close or p.distance_to(Vector2(bed(herb).x, bed(herb).z)) < 9.0
		if close or p.distance_to(Vector2(STAG.x, STAG.z)) < 11.0:
			continue
		var big := rng.randf_range(0.85, 1.35)
		trees.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(p.x, height(p.x, p.y) - 0.1, p.y)), hues[i % hues.size()]])
		var trunk := CylinderShape3D.new()
		trunk.radius = 0.35 * big
		trunk.height = 4.0
		solid(trunk, Vector3(p.x, height(p.x, p.y) + 2.0, p.y))
	many(mesh, trees, crowns, true)
	var pine := ShaderMaterial.new()
	pine.shader = Foliage.SHADER
	pine.set_shader_parameter("sway", 0.004)
	var outside := []
	for i in 90:
		var a := rng.randf() * TAU
		var r := WALL + rng.randf_range(5.0, 24.0)
		var p := Vector2(cos(a), sin(a)) * r
		outside.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.4, 2.4)), Vector3(p.x, height(p.x, p.y) - 0.3, p.y)), Color(0.62, 0.70, 1.05)])
	many(kit._pine_mesh(), outside, pine)
	kit.free()
	for mat: ShaderMaterial in [grass, flower, crowns]:
		mat.set_shader_parameter("thawed", _seen_mask)
		mat.set_shader_parameter("garden", middle)


func _hang_snow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var flakes := []
	for i in 9000:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 66.0
		flakes.append([Transform3D(Basis(), Vector3(cos(a) * r, rng.randf_range(0.3, 14.5), sin(a) * r)), Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())])
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_flakes = ShaderMaterial.new()
	_flakes.shader = Shade.of(FLAKES)
	_flakes.set_shader_parameter("mask", _seen_mask)
	_flakes.set_shader_parameter("middle", middle)
	_flakes.set_shader_parameter("petal", Mirrormere._petal())
	var all_ := many(quad, flakes, _flakes)
	all_.custom_aabb = AABB(Vector3(-70, -2, -70), Vector3(140, 20, 140))


## What people put in a garden to walk to: arches of roses over the path, seats, a swing, hedges, lamps.
func _furnish() -> void:
	var put := func(path: String, x: float, z: float, yaw: float, big: float, hull := false) -> void:
		stand(path, Vector3(x, height(x, z) - 0.03, z), yaw, big, hull)
	for z: float in [51.0, 42.0, 33.0, 24.5]:
		_arch(Vector3(0, height(0, z), z), 0.0)
	for a: float in [0.0, 45.0, 135.0, 180.0, 225.0, 270.0]:
		var r := deg_to_rad(a + 11.0)
		_arch(Vector3(cos(r) * 19.0, height(cos(r) * 19.0, sin(r) * 19.0), sin(r) * 19.0), -r)
	for a: float in [30.0, 75.0, 120.0, 165.0, 205.0, 250.0, 290.0, 340.0]:
		var r := deg_to_rad(a)
		put.call("furniture/garden_lamp", cos(r) * 21.6, sin(r) * 21.6, 0.0, 1.25)
		put.call("furniture/garden_lamp", cos(r + 0.2) * 45.0, sin(r + 0.2) * 45.0, 0.0, 1.25)
	put.call("furniture/moon_swing", -44.0, -14.0, 1.2, 1.4)
	put.call("furniture/star_fountain", 45.0, -20.0, 0.0, 1.7)
	put.call("sites/wishing_well", 48.0, 12.0, -1.4, 1.2)
	put.call("sites/cloud_bench", -20.6, 10.6, 2.0, 1.2)
	put.call("sites/cloud_bench", 12.0, -23.5, -0.5, 1.2)
	put.call("sites/cloud_bench", -9.0, 47.0, 2.7, 1.2)
	put.call("sites/quiet_stone", -52.0, 6.0, 0.4, 1.0)
	var kit := Foliage.new()
	kit._blobs.frequency = 1.6
	var bush: ArrayMesh = kit._bush_mesh(2.2)
	kit.free()
	var green := TreeKit.material("leaf", 0.01, true)
	green.shader = _springing(TreeKit.SHADER.code, true)
	green.set_shader_parameter("thawed", _seen_mask)
	green.set_shader_parameter("garden", middle)
	var rows := []
	for ring: Array in [[29.5, 1.9], [51.5, 2.5]]:
		var count := int(TAU * ring[0] / 1.35)
		for i in count:
			var a := i * TAU / count
			var p := Vector2(cos(a), sin(a)) * float(ring[0])
			var clear := posmod(int(i * 1.35), 17) < 6 or absf(p.x) < 3.4
			for herb: String in BEDS:
				clear = clear or p.distance_to(Vector2(bed(herb).x, bed(herb).z)) < 5.4
			for q: Vector3 in MINT_RUN + [STAG, POND]:
				clear = clear or p.distance_to(Vector2(q.x, q.z)) < (12.5 if q == POND else 6.0)
			if clear:
				continue
			var at_ := Vector3(p.x, height(p.x, p.y) - 0.1, p.y)
			rows.append([Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(1.0, 1.05, 1.0) * float(ring[1])), at_), Color(0.86 + 0.1 * (i % 3), 1.0, 0.92)])
			var hull := CylinderShape3D.new()
			hull.radius = 0.62
			hull.height = 3.0
			solid(hull, at_ + Vector3(0, 0.9, 0))
	many(bush, rows, green, true)


var _arched: ArrayMesh


## Where the arch goes, 0 at one foot and 1 at the other, `r` outside its middle line.
static func _over(t: float, r: float, z: float) -> Vector3:
	const LEG := 0.31
	if t < LEG:
		return Vector3(1.75 + r, 2.44 * t / LEG, z)
	if t > 1.0 - LEG:
		return Vector3(-1.75 - r, 2.44 * (1.0 - t) / LEG, z)
	var a := PI * (t - LEG) / (1.0 - 2.0 * LEG)
	return Vector3(cos(a) * (1.75 + r), 2.44 + sin(a) * (1.35 + r), z)


## Bent wood in pairs, laced together with withies, standing in stone shoes; bleached by a long winter.
func _arch_mesh() -> ArrayMesh:
	if _arched:
		return _arched
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wood := Color("a08d78")
	var bar := func(line: Array, thick: float, colour: Color, sides: int) -> void:
		var rings := []
		for p: Vector3 in line:
			var c := colour.lerp(Color("cbbfae"), rng.randf() * 0.5)
			rings.append([p, thick * rng.randf_range(0.88, 1.1), thick * rng.randf_range(0.88, 1.1), c, c.darkened(0.28)])
		Loft.skin(st, rings, sides, true, 0.0, 2)
	for z: float in [-0.35, 0.35]:
		for r: float in [0.0, 0.16]:
			var line := []
			for i in 25:
				line.append(_over(i / 24.0, r + rng.randf_range(-0.012, 0.012), z + rng.randf_range(-0.012, 0.012)))
			bar.call(line, 0.052 if r == 0.0 else 0.034, wood, 8)
		for i in 26:       # laced between the two
			bar.call([_over((i + 0.3) / 26.6, 0.0, z), _over((i + 1.3) / 26.6, 0.16, z)], 0.014, wood.darkened(0.2), 5)
		for s: float in [-1.0, 1.0]:
			Masonry.lathe(st, Vector3(1.83 * s, -0.25, z), [[0.0, 0.23], [0.34, 0.21], [0.42, 0.15], [0.421, 0.0]], Color("a9a4b2"), 12)
	for i in 15:           # rungs across, and a slant between every two
		var t := 0.03 + 0.94 * i / 14.0
		bar.call([_over(t, 0.05, -0.43), _over(t, 0.05, 0.0), _over(t, 0.05, 0.43)], 0.026, wood.darkened(0.08), 6)
		if i < 14:
			var way := 1.0 if i % 2 else -1.0
			bar.call([_over(t, 0.05, -0.35 * way), _over(t + 0.94 / 14.0, 0.05, 0.35 * way)], 0.015, wood.darkened(0.2), 5)
	_arched = st.commit()
	return _arched


## An arch to walk under, with roses on it that only show when the spring gets that far.
func _arch(at_: Vector3, yaw: float) -> void:
	var it := Node3D.new()
	it.position = at_
	it.rotation.y = yaw
	add_child(it)
	var frame := MeshInstance3D.new()
	frame.mesh = _arch_mesh()
	frame.material_override = Palette.vertex_paint()
	it.add_child(frame)
	var roses := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at_)
	for i in 74:
		var t := rng.randf()
		var a := PI * (t * 1.5 - 0.25)
		var p := Vector3(cos(clampf(a, 0.0, PI)) * 1.75, 2.44 + sin(clampf(a, 0.0, PI)) * 1.35, rng.randf_range(-0.4, 0.4))
		if a < 0.0 or a > PI:
			p.y = lerpf(2.4, 0.3, (absf(a - PI / 2.0) - PI / 2.0) / (PI * 0.25))
		roses.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(-1, 1), rng.randf() * TAU, rng.randf_range(-1, 1))).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), it.transform * p), [Color("ff9ab8"), Color("fff0f4"), Color("ffc8d8"), Color("e0567f")][i % 4]])
	many(_rose_mesh, roses, _rose_paint)


var _rose_mesh: ArrayMesh
var _rose_paint: ShaderMaterial


func _make_roses() -> void:
	var kit := Foliage.new()
	kit._blobs.frequency = 1.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * TAU / 5.0
		HerbFigure._leaf(kit, st, Vector3.ZERO, Vector3(cos(a), 0.2, sin(a)), 0.26, 0.07, Color("3f7a3a"), Color("8fc86a"))
	for i in 7:
		var a := i * 2.4
		kit._blob(st, Vector3(cos(a) * 0.05, 0.05 + i * 0.008, sin(a) * 0.05), 0.075, Color(1, 1, 1, 0), 0.15, Color(1, 1, 1, 0), Vector3(1, 0.8, 1), Vector2i(6, 4))
	_rose_mesh = st.commit()
	kit.free()
	_rose_paint = ShaderMaterial.new()
	_rose_paint.shader = _springing(Foliage.SHADER.code, false)
	_rose_paint.set_shader_parameter("sway", 0.0)
	_rose_paint.set_shader_parameter("tint_leaves", false)
	_rose_paint.set_shader_parameter("glow", 0.16)
	_rose_paint.set_shader_parameter("thawed", _seen_mask)
	_rose_paint.set_shader_parameter("garden", middle)


# ---- supper ----

func _lay_table() -> void:
	var y := height(0, 0)
	var top := Palette.box(Vector3(2.0, 0.10, 11.4), Color("7a5236"), Vector3(0, y + 0.86, 0))
	add_child(top)
	add_child(Palette.box(Vector3(1.5, 0.02, 11.0), Color("fbf3e6"), Vector3(0, y + 0.92, 0)))
	add_child(Palette.box(Vector3(0.42, 0.024, 11.3), Color("a8506a"), Vector3(0, y + 0.925, 0)))
	for z in [-4.6, 0.0, 4.6]:
		add_child(Palette.box(Vector3(1.4, 0.86, 0.22), Color("5a3a28"), Vector3(0, y + 0.43, z)))
	var hull := BoxShape3D.new()
	hull.size = Vector3(2.0, 1.0, 11.4)
	solid(hull, Vector3(0, y + 0.5, 0))
	for i in 5:
		var z := -4.2 + i * 2.1
		stand("furniture/chair", Vector3(-1.45, y, z), PI / 2.0)
		stand("furniture/chair", Vector3(1.45, y, z), -PI / 2.0)
		for side: float in [-1.0, 1.0]:
			add_child(Palette.cyl(0.17, 0.13, 0.03, Color("e8eef8"), Vector3(side * 0.68, y + 0.945, z)))
			add_child(Palette.cyl(0.12, 0.08, 0.07, Color("f4d9a8"), Vector3(side * 0.68, y + 0.985, z)))
		stand("furniture/candle", Vector3(0.0, y + 0.93, z + 1.05), 0.0, 1.1)
	stand("furniture/chair", Vector3(0, y, 6.2), PI)
	stand("furniture/bread", Vector3(0, y + 0.93, -2.1), 0.4, 1.0)
	stand("furniture/bread", Vector3(0.05, y + 0.93, 2.6), -0.9, 1.0)
	stand("furniture/tea_set", Vector3(0, y + 0.93, 4.2), 0.2, 1.0)
	stand("furniture/cauldron_deco", Vector3(0, y + 0.93, -5.0), 0.0, 0.8)
	for k in 6:
		var a := k * TAU / 6.0
		stand("furniture/garden_lamp", Vector3(cos(a) * 7.6, height(cos(a) * 7.6, sin(a) * 7.6), sin(a) * 7.6), 0.0, 1.35)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffbe78")
	glow.light_energy = 2.2
	glow.omni_range = 15.0
	glow.position = Vector3(0, y + 2.6, 0)
	add_child(glow)
	touch("chair", Vector3(1.0, 1.4, 1.0), Vector3(0, y + 0.7, 6.2))


func _make_door() -> void:
	var y := height(0, WALL)
	stand("sites/school_door", Vector3(0, y, WALL - 0.4), PI, 1.25)
	var hull := BoxShape3D.new()
	hull.size = Vector3(6.0, 9.0, 0.8)
	solid(hull, Vector3(0, y + 3.0, WALL + 0.4))
	add_child(Palette.box(Vector3(6.4, 5.0, 0.7), Color("8f6a68"), Vector3(0, y + 1.3, WALL + 0.55)))
	stand("furniture/garden_lamp", Vector3(-2.4, height(-2.4, 60.5), 60.5), 0.0, 1.3)
	stand("furniture/garden_lamp", Vector3(2.4, height(2.4, 60.5), 60.5), 0.0, 1.3)
	touch("door", Vector3(2.2, 3.4, 1.0), Vector3(0, y + 1.6, WALL - 0.6))


# ---- the herbs ----

func _make_bed(herb: String) -> void:
	var at_ := bed(herb)
	var it := Node3D.new()
	it.position = at_
	add_child(it)
	_herbs[herb] = it
	var r := 1.9 if herb != "mint" else 1.2
	for i in 13:
		var a := i * TAU / 13.0
		var stone := Palette.box(Vector3(0.80, 0.34 + 0.06 * (i % 3), 0.42), Color("a79fb4").darkened(0.05 * (i % 3)), Vector3(cos(a) * r, 0.10, sin(a) * r))
		stone.rotation.y = -a + PI / 2.0
		it.add_child(stone)
	var figure := HerbFigure.make(herb, TALL[herb])
	it.add_child(figure)
	_figures[herb] = figure
	var post := Palette.box(Vector3(0.62, 0.42, 0.05), Color("4a4658"), Vector3(0, 0.62, r + 0.55))
	it.add_child(post)
	it.add_child(Palette.cyl(0.03, 0.03, 0.62, Color("6b4a34"), Vector3(0, 0.30, r + 0.58)))
	var words := Label3D.new()
	words.text = "%s\nfor %s" % [StillWords.HERBS[herb].name, StillWords.HERBS[herb]["for"]]
	words.font_size = 34
	words.pixel_size = 0.0027
	words.modulate = Color("fbf3e6")
	words.position = Vector3(0, 0.62, r + 0.58)
	it.add_child(words)
	post.position.z = r + 0.54
	it.rotation.y = atan2(-at_.x, -at_.z)
	touch("herb:" + herb, Vector3(3.6, 3.2, 3.6), Vector3(0, 1.4, 0), it)
	match herb:
		"thyme":
			var dial := stand("sites/sundial", Vector3(0, 0, 0), 0.0, 0.9, false, it)
			dial.position.y = 0.05
			_hand = Node3D.new()
			it.add_child(_hand)
			var ray := MeshInstance3D.new()
			ray.mesh = BoxMesh.new()
			ray.mesh.size = Vector3(0.16, 0.02, 4.2)
			ray.position = Vector3(0, 0.34, 2.1)
			ray.material_override = Palette.toon(Color("ffe6a0"), 0.75, true)
			_hand.add_child(ray)
		"mugwort":
			for i in 3:
				var a := deg_to_rad(40.0 + i * 50.0)
				var lamp := stand("sites/way_lamp", Vector3(cos(a) * 3.4, 0, sin(a) * 3.4), 0.0, 0.9, false, it)
				var flame := MeshInstance3D.new()
				flame.mesh = SphereMesh.new()
				flame.mesh.radius = 0.14
				flame.mesh.height = 0.34
				flame.material_override = Palette.toon(Color("bfe4ff"), 1.0, true)
				flame.position = Vector3(cos(a) * 3.4, 1.15, sin(a) * 3.4)
				flame.visible = false
				it.add_child(flame)
				_lamps.append([lamp, flame])


func _curled(herb: String, much: float) -> void:
	_figures[herb].scale = Vector3.ONE * lerpf(0.16, 1.0, much)
	_figures[herb].rotation.x = lerpf(0.75, 0.0, much)


func woken() -> int:
	return HERB_ORDER.filter(func(h: String) -> bool: return has(h)).size()


func _recall() -> void:
	for herb: String in BEDS:
		_curled(herb, 1.0 if has(herb) else 0.0)
		if has(herb):
			_paint(bed(herb), 25.0)
	if has("mint"):
		_herbs.mint.position = bed("mint")
	_mint_at = bed("mint")
	if has("green"):
		_mask.fill(Color.WHITE)
		if not has("home"):
			_leave_rue()
		_dirty = true
	if has("home"):
		_dawn = 1.0
		_curled("rue", 1.0)
		_flakes.set_shader_parameter("let_go", 1.0)
		_settle_her()
	_stag.visible = true


## The last of the snow, round the one that won't.
func _leave_rue() -> void:
	var c := bed("rue")
	var p := _pixel(c)
	for y in range(-9, 10):
		for x in range(-9, 10):
			var d := Vector2(x, y).length()
			if d < 9.0:
				_mask.set_pixel(p.x + x, p.y + y, Color.WHITE * smoothstep(5.0, 9.0, d) + Color(0, 0, 0, 1))


func _pixel(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x / SPAN + 0.5) * N), roundi((p.z / SPAN + 0.5) * N))


## Green, `r` metres round a place.
func _paint(p: Vector3, r: float) -> void:
	var disc := _discs[clampi(roundi((r / SPAN * N - 3.0) / 4.0), 0, _discs.size() - 1)]
	_mask.blend_rect(disc, Rect2i(Vector2i.ZERO, disc.get_size()), _pixel(p) - disc.get_size() / 2)
	_dirty = true


## The spring runs out from a place.
func _run_out(from: Vector3, r: float, seconds := 4.5) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float): _paint(from, k), 2.0, r, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _wake(herb: String) -> void:
	if has(herb):
		return
	mark(herb)
	var c: Vector3 = _herbs[herb].position
	Sound.play("swell", -7.0)
	Sound.play("wake", -8.0, 0.9 + woken() * 0.05)
	_run_out(c, 27.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_figures[herb], "scale", Vector3.ONE, 3.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.3)
	tw.tween_property(_figures[herb], "rotation:x", 0.0, 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.3)
	burst(c + Vector3(0, 1.6, 0), HerbFigure.PETALS[herb], 150, 0.16)
	said.emit(StillWords.HERBS[herb].woken)
	_dress_her(woken())
	if woken() == HERB_ORDER.size():
		mark("up")
		get_tree().create_timer(6.0).timeout.connect(func(): said.emit("Along the north wall, one of the snowdrifts has started breathing"))


## The gown that grows: a little more of it with every herb.
func _dress_her(many_: int) -> void:
	var look: Dictionary = player.wardrobe.look.duplicate(true)
	var full := Wardrobe.ready_made(HERB_LOOK)
	var parts: Array = [["hat"], ["neck"], ["skirt"], ["feet", "legs"], ["top"], ["hands"], ["back"], ["hair"]]
	if many_ == 1:
		StoryState.set_flag("still:before")
		_before = player.wardrobe.look.duplicate(true)
	for slot: String in parts[clampi(many_ - 1, 0, 7)]:
		if slot != "hair" and full.has(slot):
			look[slot] = full[slot].duplicate()
	player.wear(look)
	burst(here() + Vector3(0, 1.0, 0), [Color("ffd0e0"), Color("d8f0b0"), Color("fff6d8")], 40, 0.09, 0.5)


const HERB_LOOK := 22
var _before := {}


# ---- the stag ----

func _make_stag() -> void:
	_stag = Mount.new()
	_stag.player = player
	_stag.figure = _stag_figure()
	_stag.seat = Vector3(0, 2.26, 0.16)
	_stag.top = 11.0
	_stag.ground = func(p: Vector3) -> float: return middle.y + height(p.x - middle.x, p.z - middle.z)
	_stag.limit = func(p: Vector3) -> Vector3:
		var q := p - middle
		var flat_ := Vector2(q.x, q.z)
		if flat_.length() > WALL - 4.5:
			flat_ = flat_.normalized() * (WALL - 4.5)
		if absf(flat_.x) < 2.6 and absf(flat_.y) < 7.6:    # not over the table
			flat_.x = 2.6 * (1.0 if flat_.x >= 0.0 else -1.0)
		return middle + Vector3(flat_.x, q.y, flat_.y)
	add_child(_stag)
	_stag.position = STAG + Vector3(0, height(STAG.x, STAG.z), 0)
	_stag.figure.rotation.y = PI
	_stag.yaw = PI
	touch("stag", Vector3(3.4, 3.0, 4.2), Vector3(0, 1.4, 0), _stag)
	_drift = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Loft.skin(st, [[Vector3(0, 0.0, 2.4), 0.2, 0.1, Color.WHITE, Color.WHITE], [Vector3(0, 0.1, 1.5), 1.35, 0.95, Color.WHITE, Color.WHITE], [Vector3(0, 0.1, 0.1), 1.6, 1.25, Color.WHITE, Color.WHITE], [Vector3(0, 0.1, -1.4), 1.3, 1.05, Color.WHITE, Color.WHITE], [Vector3(0, 0.0, -2.5), 0.2, 0.1, Color.WHITE, Color.WHITE]], 24)
	_drift.mesh = st.commit()
	_drift.material_override = Palette.toon(Color("e9ecff"))
	_drift.position = _stag.position
	_drift.rotation.y = 0.5
	add_child(_drift)
	_drift.visible = not has("stag")
	_lie(0.0 if has("stag") else 1.0)


## A body of smooth bark, with an orchard for antlers.
func _stag_figure() -> Node3D:
	var it := Node3D.new()
	var back := Color("9a7460")
	var side := Color("c9a88c")
	var belly := Color("f3e6d2")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Loft.skin(st, [[Vector3(0, 1.72, 1.34), 0.05, 0.06, back, belly], [Vector3(0, 1.74, 1.22), 0.25, 0.30, back, belly], [Vector3(0, 1.73, 0.92), 0.36, 0.42, back, side], [Vector3(0, 1.72, 0.45), 0.35, 0.40, back, belly],
		[Vector3(0, 1.72, -0.05), 0.36, 0.43, back, belly], [Vector3(0, 1.76, -0.50), 0.37, 0.49, back, side], [Vector3(0, 1.86, -0.84), 0.29, 0.42, back, side], [Vector3(0, 1.98, -1.02), 0.12, 0.20, side, belly]], 22)
	Loft.skin(st, [[Vector3(0, 1.95, 1.24), 0.03, 0.05, back, belly], [Vector3(0, 1.98, 1.36), 0.085, 0.12, back, belly], [Vector3(0, 1.84, 1.46), 0.055, 0.09, back, belly], [Vector3(0, 1.70, 1.48), 0.01, 0.02, belly, belly]], 10)
	it.add_child(_wood(st))
	for i in 4:
		var fore := i < 2
		var leg := Node3D.new()
		leg.position = Vector3(0.24 if i % 2 == 0 else -0.24, 1.62, -0.62 if fore else 0.90)
		var ls := SurfaceTool.new()
		ls.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bend := 0.03 if fore else 0.17
		Loft.skin(ls, [[Vector3(0, 0.20, 0), 0.06, 0.10, side, side], [Vector3(0, 0.02, 0.0), 0.145, 0.20 if fore else 0.27, back, side], [Vector3(0, -0.34, 0.02 if fore else -0.02), 0.105, 0.13 if fore else 0.17, back, side],
			[Vector3(0, -0.72, bend), 0.060, 0.070, side, side], [Vector3(0, -0.80, bend), 0.062, 0.072, side, side], [Vector3(0, -1.10, bend * 0.45), 0.040, 0.044, side, belly], [Vector3(0, -1.42, 0.0), 0.044, 0.050, side, belly],
			[Vector3(0, -1.52, -0.02), 0.062, 0.074, Color("5a4444"), Color("5a4444")], [Vector3(0, -1.62, -0.03), 0.070, 0.086, Color("4a3638"), Color("4a3638")]], 12)
		leg.add_child(_wood(ls))
		it.add_child(leg)
		_legs.append(leg)
	_neck = Node3D.new()
	_neck.position = Vector3(0, 2.00, -0.84)
	it.add_child(_neck)
	var ns := SurfaceTool.new()
	ns.begin(Mesh.PRIMITIVE_TRIANGLES)
	Loft.skin(ns, [[Vector3(0, -0.26, 0.28), 0.20, 0.26, back, belly], [Vector3(0, 0.02, 0.02), 0.215, 0.31, back, belly], [Vector3(0, 0.38, -0.20), 0.160, 0.225, back, belly], [Vector3(0, 0.72, -0.34), 0.120, 0.160, back, belly], [Vector3(0, 0.93, -0.38), 0.105, 0.13, back, side]], 18)
	Loft.skin(ns, [[Vector3(0, 0.98, -0.22), 0.05, 0.05, back, side], [Vector3(0, 0.98, -0.34), 0.130, 0.135, back, side], [Vector3(0, 0.955, -0.52), 0.128, 0.138, back, belly], [Vector3(0, 0.90, -0.72), 0.088, 0.096, back, belly], [Vector3(0, 0.845, -0.92), 0.064, 0.070, side, belly], [Vector3(0, 0.815, -1.02), 0.052, 0.054, Color("5a4444"), belly], [Vector3(0, 0.81, -1.06), 0.015, 0.015, Color("4a3638"), Color("4a3638")]], 18)
	for s: float in [-1.0, 1.0]:      # ears
		Loft.skin(ns, [[Vector3(0.10 * s, 1.04, -0.32), 0.02, 0.03, back, side], [Vector3(0.22 * s, 1.09, -0.28), 0.03, 0.075, back, belly], [Vector3(0.36 * s, 1.07, -0.24), 0.02, 0.05, back, belly], [Vector3(0.43 * s, 1.04, -0.22), 0.004, 0.006, back, belly]], 10)
	_neck.add_child(_wood(ns))
	for s: float in [-1.0, 1.0]:
		for part: Array in [[0.036, Color("2a1c22"), Vector3(0.112 * s, 0.985, -0.575)], [0.012, Color("fff6e0"), Vector3(0.138 * s, 1.003, -0.592)]]:
			var eye := MeshInstance3D.new()
			eye.mesh = SphereMesh.new()
			eye.mesh.radius = part[0]
			eye.mesh.height = part[0] * 2.0
			eye.position = part[2]
			eye.material_override = Palette.toon(part[1], 1.0, part[0] < 0.02)
			_neck.add_child(eye)
	_antlers = Node3D.new()
	_antlers.position = Vector3(0, 1.08, -0.36)
	_neck.add_child(_antlers)
	var boughs: Array[Vector3] = []
	var tree := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wood := Color("8a6a55")
	var pale := Color("c9ab90")
	for s: float in [-1.0, 1.0]:
		var beam := [Vector3(0.06 * s, 0, 0), Vector3(0.36 * s, 0.38, 0.22), Vector3(0.86 * s, 0.86, 0.34), Vector3(1.12 * s, 1.48, 0.12), Vector3(1.00 * s, 2.02, -0.20)]
		TreeKit.limb(tree, beam, 0.062, 0.022, wood, pale)
		for tine: Array in [[beam[1], Vector3(0.40 * s, 0.86, -0.42)], [beam[2], Vector3(0.62 * s, 1.62, 0.10)], [beam[2], Vector3(1.55 * s, 1.18, 0.44)], [beam[3], Vector3(1.62 * s, 1.92, 0.02)], [beam[1], Vector3(0.30 * s, 0.42, -0.56)]]:
			var mid: Vector3 = (tine[0] + tine[1]) / 2.0 + Vector3(0.05 * s, -0.06, 0)
			TreeKit.limb(tree, [tine[0], mid, tine[1]], 0.040, 0.012, wood, pale)
			for q in 9:
				boughs.append(tine[1].lerp(mid, rng.randf() * 0.8) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1)) * 0.13)
		for q in 14:
			boughs.append((beam[4] as Vector3).lerp(beam[3], rng.randf()) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1)) * 0.15)
	TreeKit.puff(tree, rng, Vector3(0, 0.02, 0), 0.05, Vector3(0, 1, 0), wood, pale, 3)
	var bloom := MultiMesh.new()
	bloom.transform_format = MultiMesh.TRANSFORM_3D
	bloom.use_custom_data = true
	bloom.mesh = _rose_mesh
	bloom.instance_count = boughs.size()
	for q in boughs.size():
		bloom.set_instance_transform(q, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-1, 1), rng.randf() * TAU, rng.randf_range(-1, 1))).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), boughs[q]))
		bloom.set_instance_custom_data(q, [Color("ffb0ce"), Color("fff2f6"), Color("ff8fb4"), Color("ffd9e6")][q % 4])
	var roses := MultiMeshInstance3D.new()
	roses.multimesh = bloom
	var lit := ShaderMaterial.new()
	lit.shader = Foliage.SHADER
	lit.set_shader_parameter("sway", 0.0)
	lit.set_shader_parameter("tint_leaves", false)
	lit.set_shader_parameter("glow", 0.35)
	roses.material_override = lit
	_antlers.add_child(roses)
	var crown := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = TreeKit.finish(tree)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_custom_data(0, Color("ffb0ce"))
	crown.multimesh = mm
	crown.material_override = TreeKit.material("blossom", 0.0, true, 0.30)
	_antlers.add_child(crown)
	for k in 34:       # a garland round its neck, and what grows along its back
		var f := FlowersView.figure(["rose", "snowdrop", "forget_me_not", "sea_thrift"][k % 4])
		if k < 18:
			var a := k * TAU / 18.0
			f.position = Vector3(cos(a) * 0.29, 0.10 + sin(a) * 0.10, -0.10 + sin(a) * 0.36)
			f.rotation = Vector3(-sin(a) * 1.2, a, -cos(a) * 1.3)
			f.scale = Vector3.ONE * 0.62
			_neck.add_child(f)
		else:
			var z := lerpf(0.55, 1.15, (k - 18) / 16.0)
			var a := rng.randf_range(-1.0, 1.0)
			f.position = Vector3(sin(a) * 0.35, 1.74 + cos(a) * 0.38, z)
			f.rotation = Vector3(0.2, rng.randf() * TAU, -a)
			f.scale = Vector3.ONE * rng.randf_range(0.45, 0.7)
			it.add_child(f)
	return it


func _wood(st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("""shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float grain = sin(p.z * 7.0 + sin(p.y * 11.0 + p.x * 9.0) * 2.0) * 0.5 + 0.5;
	float moss = smoothstep(0.35, 0.9, sin(p.x * 5.0 + 1.0) * sin(p.z * 4.0) * 0.5 + 0.5) * smoothstep(0.0, 1.0, NORMAL.y + 0.2);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (0.90 + 0.14 * grain);
	ALBEDO = mix(c, vec3(0.30, 0.44, 0.16), moss * 0.34);
	EMISSION = vec3(1.0, 0.74, 0.40) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.28;
	ROUGHNESS = 0.9;
}""")
	mi.material_override = mat
	return mi


## down 1: a drift by the wall. 0: on its feet.
func _lie(down: float) -> void:
	_stag.figure.position.y = -1.30 * down
	_neck.rotation.x = -0.95 * down
	for i in 4:
		_legs[i].rotation.x = (1.35 if i < 2 else -1.35) * down
	_antlers.scale = Vector3.ONE * lerpf(1.0, 0.25, down)


func _rouse() -> void:
	mark("stag")
	var c := STAG + Vector3(0, height(STAG.x, STAG.z), 0)
	Music.moment("mystery", 40.0)
	play(StillWords.WAKE_STAG, c, {
		0: [2.2, func():
			Sound.play("groan", -14.0, 1.3)
			create_tween().tween_property(_drift, "scale", Vector3(1.25, 0.02, 1.25), 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			get_tree().create_timer(1.6).timeout.connect(func(): _drift.visible = false)
			burst(c + Vector3(0, 1.0, 0), [Color("ffffff"), Color("dfe8ff"), Color("f3f6ff")], 260, 0.14)],
		1: [0.2, func():
			create_tween().tween_method(_lie, 1.0, 0.0, 4.6).set_trans(Tween.TRANS_SINE)
			_run_out(c, 14.0, 5.0)],
		2: [0.0, func(): create_tween().tween_property(_neck, "rotation:x", -0.55, 2.2).set_trans(Tween.TRANS_SINE)],
	}, "It had an orchard on its head", func():
		_neck.rotation.x = 0.0
		said.emit("E  Get on. It goes where you look:  W A S D,  Shift to run. The spring will follow"))


func _ride(delta: float) -> void:
	if not has("stag") or busy:
		if not has("stag"):       # breathing, under there
			var full := woken() == HERB_ORDER.size()
			_drift.scale = Vector3.ONE * (1.0 + (0.025 if full else 0.0) * sin(Time.get_ticks_msec() * 0.0014))
		return
	_gait += delta * (2.0 + _stag.speed * 0.95)
	var go := clampf(_stag.speed / 6.0, 0.0, 1.0)
	var bound := clampf((_stag.speed - 8.0) / 5.0, 0.0, 1.0)
	for i in 4:
		var beat: float = _gait + [0.0, PI, PI, 0.0][i] * (1.0 - bound) + ([0.0, 0.5, 2.6, 3.1][i]) * bound
		_legs[i].rotation.x = sin(beat) * lerpf(0.42, 0.75, bound) * go
	_stag.figure.position.y = absf(sin(_gait)) * 0.07 * go + maxf(sin(_gait * 1.0), 0.0) * 0.20 * bound
	_neck.rotation.x = 0.06 * sin(_gait * 2.0) * go + 0.04 * sin(Time.get_ticks_msec() * 0.0012)
	_neck.rotation.y = -_stag.bank * 0.7
	if not _stag.ridden:
		return
	var p := _stag.position
	if _stag.speed > 1.0:
		_paint(p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 8.5 + _stag.speed * 0.25)
		if randf() < delta * 3.0:
			burst(p + Vector3(0, 0.6, 0), [Color("ffc0d8"), Color("fff4c8"), Color("d2f0b4")], 14, 0.12, 0.6)
	var foot := fmod(_gait, PI)
	if foot < delta * (2.0 + _stag.speed * 0.95) and go > 0.3:
		Sound.at("step_grass_%d" % (randi() % 3), _stag.global_position, -8.0, 0.1)
	if not has("green") and _green > GREEN_ENOUGH:
		_all_green()


func _all_green() -> void:
	mark("green")
	Sound.play("swell", -4.0)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		for q: Vector3 in [Vector3(-40, 0, -30), Vector3(40, 0, 30), Vector3(-40, 0, 34), Vector3(20, 0, -50), Vector3(-10, 0, 10), Vector3(0, 0, 50), Vector3(44, 0, 0), Vector3(-50, 0, 0)]:
			_paint(q, k)
		_leave_rue(), 6.0, 34.0, 3.5)
	tw.tween_callback(func():
		_mask.fill(Color.WHITE)
		_leave_rue()
		_dirty = true)
	said.emit("Every wall of it, every corner. The stag stops, and looks round at what it's done, and is very nearly smug. ...There's a bit of white left, by the thyme")


# ---- what she can do about each ----

func hint(tag: String) -> String:
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	if busy or asking():
		return ""
	match what:
		"cupboard":
			return "E  Reach in behind the jars" if open() else "The good jars. Sorrel keeps them dusted, and doesn't open them"
		"door":
			return "E  Back through the cupboard"
		"person":
			return "E  Talk to %s" % SchoolFolk.WHO[which].name
		"stag":
			if _stag.ridden:
				return ""
			if not has("stag"):
				return "E  Brush the snow off" if woken() == HERB_ORDER.size() else "A snowdrift. It's a good deal too tidy. Wake the herbs first"
			return "E  Get on"
		"chair":
			return "E  Pull out the chair" if has("met") and not has("home") and _cared.is_empty() else ""
		"care":
			return StillWords.CARES[which][0]
		"herb":
			if has(which):
				return "%s, for %s" % [StillWords.HERBS[which].name, StillWords.HERBS[which]["for"]]
			if which == "rue" and has("rue_told"):
				return "It won't wake for you. It's waiting for Sorrel"
			if which == "rue" and not has("green"):
				return "Rue, for being sorry. It has its back to you"
			if which == "mint" and _mint == MINT_RUN.size() - 1:
				return "E  Gotcha"
			return StillWords.HERBS[which].hint
	return ""


func use(tag: String) -> void:
	var what := tag.get_slice(":", 0)
	var which := tag.trim_prefix(what + ":")
	if busy or asking() or going or scene.playing():
		return
	match what:
		"cupboard":
			if open():
				enter(Color(0.93, 0.95, 1.0))
		"door":
			leave(Color(0.93, 0.95, 1.0))
		"person":
			if which == "hesper":
				_talk()
		"stag":
			if _stag.ridden:
				return
			if has("stag"):
				_stag.get_on()
			elif woken() == HERB_ORDER.size():
				_rouse()
		"care":
			_care(which)
		"herb":
			if has(which):
				return
			match which:
				"rosemary":
					ask(_memories(), func(i: int):
						StoryState.set_flag("still:told:%d" % i)
						_wake("rosemary"))
				"lavender":
					var at_ := middle + bed("lavender")
					var out: Vector3 = (player.global_position - at_).slide(Vector3.UP).normalized()
					var where := at_ + out * 2.5
					where.y = middle.y + height(where.x - middle.x, where.z - middle.z)
					player.rest("sit", where, atan2(-out.x, -out.z), where + Vector3(0, 0.38, 0))
					_still = 0.0
				"mint":
					_chase()
				"sage":
					var short := Factory.bag_missing(POUR)
					if not short.is_empty():
						said.emit("Not yet. It wants: %s" % ", ".join(short.keys().map(func(i: String) -> String: return Factory.ITEMS[i].name)))
						return
					Factory.spend(POUR)
					Sound.play("pour", -6.0)
					_wake("sage")
				"rue":
					if has("green") and not has("rue_told"):
						_refuse()


## Three true things, from what she has done.
func _memories() -> Array:
	var best := "pim"
	for who: String in Town.NPCS:
		if int(Town.friendship.get(who, 0)) > int(Town.friendship.get(best, 0)):
			best = who
	var name_: String = "Oma Bramble" if best == "bramble" else Town.NPCS[best].name.get_slice(" ", 0)
	return ["The evening I came up the road, and there was a light on", "The first potion I ever made, and what it did to my eyebrows", "%s, laughing at something I'd said" % name_]


func _chase() -> void:
	_mint += 1
	Sound.at("rustle", _herbs.mint.global_position, -4.0, 0.1)
	if _mint >= MINT_RUN.size():
		_wake("mint")
		return
	var from: Vector3 = _herbs.mint.position
	var to: Vector3 = MINT_RUN[_mint]
	to.y = height(to.x, to.z)
	said.emit(["It's off!", "Under the wall, and round the corner!", "It's looking back to see if you're coming", "It's getting out of breath. So are you"][_mint - 1])
	burst(from + Vector3(0, 0.6, 0), HerbFigure.PETALS.mint, 30, 0.11, 0.7)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y = height(p.x, p.z) + absf(sin(k * PI * 7.0)) * 0.7
		_herbs.mint.position = p
		_paint(p, 2.4), 0.0, 1.0, maxf(from.distance_to(to) / 9.0, 1.0)).set_trans(Tween.TRANS_SINE)


func _refuse() -> void:
	_talk_over()
	var c := bed("rue")
	var out := (Vector3.ZERO - c).slide(Vector3.UP).normalized()
	Music.moment("heart", 50.0)
	player.global_position = middle + c + out.rotated(Vector3.UP, 0.9) * 3.4 + Vector3(0, 0.3, 0)
	_hesper.position = c + Vector3(1.5, 0, 0.4)
	_hesper.position.y = height(_hesper.position.x, _hesper.position.z)
	_hesper.look(0.1)
	play(StillWords.RUE, c, {4: [0.4, func():
		_hesper.position = Vector3(0, height(0, -6.6), -6.6)
		_hesper.look(0.0)]}, "", func():
		mark("rue_told")
		said.emit("There's only one person who would know what to do. She went out for snowdrops"))


func _talk_over() -> void:
	player.hold(null)
	if _stag.ridden:
		_stag.get_off(player.global_position + Vector3(1.5, 0.3, 0))
	player.stand_up()


func _talk() -> void:
	var words: Array = []
	if has("home"):
		words = [StillWords.AFTER.hesper[Town.day() % StillWords.AFTER.hesper.size()]]
	elif not has("hello"):
		words = StillWords.HELLO
		mark("hello")
	else:
		var up := woken()
		var lines: Array = StillWords.WAITING[0]
		for n: int in StillWords.WAITING:
			if up >= n:
				lines = StillWords.WAITING[n]
		_small += 1
		words = [lines[_small % lines.size()]]
	main.get_node("Talks").tell(_hesper, words, func():
		if not StoryState.has_flag("spell:bloom"):
			StoryState.set_flag("spell:bloom")
			said.emit("A new spell on your wheel, from the feet up: Bloom.   Hold Alt"))


var _small := 0


# ---- the end of the evening ----

## Sorrel has heard. She comes too.
func bring() -> void:
	Sound.play("whoosh", -9.0)
	veil(func():
		raise()
		put(Vector3(3.4, height(3.4, 9.0) + 0.1, 9.0), 0.6)
		wear(true)
		came()
		_meet(), Color(0.93, 0.95, 1.0))


func _meet() -> void:
	var sorrel := townsperson("sorrel")
	var c := Vector3(0, height(0, -7.2), -7.2)
	_hesper.position = c + Vector3(0.35, 0, -0.1)
	_hesper.look(PI)
	sorrel.pose(middle + c + Vector3(-0.35, 0.02, 0.9), Vector3(0.3, 0, -1))
	Music.moment("heart", 60.0)
	play(StillWords.MEET, c, {
		1: [0.0, func():
			_hesper.look(-0.35)
			sorrel.speaking = true],
		2: [0.0, func(): sorrel.speaking = false],
		3: [0.0, func(): sorrel.speaking = true],
		4: [0.0, func(): sorrel.speaking = false],
	}, "Fifteen years late for supper", func():
		mark("met")
		_seat_her())


## At the head of her own table, with three things to be done for her.
func _seat_her() -> void:
	var sorrel := townsperson("sorrel")
	var y := height(0, -8.0)
	_hesper.position = Vector3(0, y, -8.0)
	_hesper.look(PI)
	_hesper.clip = &"ual/Sitting_Idle"
	_hesper.sit(0.46)
	if _things.is_empty():
		_things.append(stand("furniture/armchair", Vector3(0, y, -7.78), PI, 1.0))
	sorrel.pose(middle + Vector3(-1.3, y + 0.02, -7.4), Vector3(1.0, 0, -0.5))
	for i in 3:
		var what: String = StillWords.CARES.keys()[i]
		if _cared.has(what):
			continue
		var p := [Vector3(2.0, y, -7.6), Vector3(-1.9, y, -9.2), Vector3(1.5, y, -9.5)][i] as Vector3
		var it := Node3D.new()
		it.position = p
		add_child(it)
		_things.append(it)
		match what:
			"kettle":
				stand("furniture/wood_stove", Vector3.ZERO, -PI / 2.0, 0.8, false, it)
			"basin":
				it.add_child(Palette.cyl(0.42, 0.30, 0.24, Color("5f8fc8"), Vector3(0, 0.12, 0)))
				it.add_child(Palette.cyl(0.37, 0.37, 0.02, Color("cfe8ff"), Vector3(0, 0.22, 0)))
			"brush":
				stand("furniture/stool", Vector3.ZERO, 0.0, 1.0, false, it)
				it.add_child(Palette.box(Vector3(0.07, 0.05, 0.28), Color("a8644a"), Vector3(0, 0.56, 0)))
		touch("care:" + what, Vector3(1.2, 1.4, 1.2), Vector3(0, 0.6, 0), it)
	said.emit("She's sitting down. She doesn't know what to do with her hands. There are three things that want doing")


func _care(what: String) -> void:
	_cared[what] = true
	untouch("care:" + what)
	said.emit(StoryState.address(StillWords.CARES[what][1]))
	match what:
		"kettle":
			Sound.play("pour", -6.0)
		"basin":
			Sound.play("splash", -9.0)
			for t: Node3D in _things:
				if t.position.distance_to(Vector3(-1.9, t.position.y, -9.2)) < 0.2:
					create_tween().tween_property(t, "position", Vector3(0, t.position.y, -7.35), 1.2)
		"brush":
			Sound.play("hairbrush", -4.0)
			player.grace("brush")
	if _cared.size() == StillWords.CARES.size():
		get_tree().create_timer(5.0).timeout.connect(_morning)


func _morning() -> void:
	if has("home"):
		return
	if not visible:      # she went off before the kettle boiled: it can all be done again
		for thing in _things:
			thing.queue_free()
		_things.clear()
		_cared.clear()
		return
	_talk_over()
	var sorrel := townsperson("sorrel")
	var c := Vector3(0, height(0, -8.0), -8.0)
	sorrel.pose(middle + c + Vector3(-0.85, 0.02, -0.55), Vector3(1, 0, 0.6))
	Music.moment("heart", 75.0)
	play(StillWords.MORNING, c, {
		1: [0.0, func(): sorrel.speaking = true],
		2: [1.0, func():
			sorrel.speaking = false
			_curl_out()],
		3: [0.0, func():
			Sound.play("swell", -3.0)
			create_tween().tween_method(func(k: float):
				_dawn = k
				_time(k), 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE)],
		4: [0.0, func(): create_tween().tween_method(func(k: float): _flakes.set_shader_parameter("let_go", k), 0.0, 1.0, 5.0)],
	}, "It had been trying to be morning", func():
		mark("home")
		mark("rue")
		StoryState.set_flag("still_home")
		sorrel.unpose()
		_settle_her()
		Shops.owned["look:%d" % HERB_LOOK] = true
		Shops.owned["wear:skirt:bloom"] = true
		if not _before.is_empty():
			player.wear(_before)
		player.wear(Wardrobe.ready_made(HERB_LOOK))
		Factory.add_items("moonbloom", 6)
		said.emit("The Stillroom Gown is yours, all of it, and it's in your wardrobe. The door behind the jars will stay open"))


func _curl_out() -> void:
	var c := bed("rue")
	_run_out(c, 10.0, 4.0)
	burst(c + Vector3(0, 1.2, 0), HerbFigure.PETALS.rue, 120, 0.13)
	var tw := create_tween().set_parallel()
	tw.tween_property(_figures.rue, "scale", Vector3.ONE, 3.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_figures.rue, "rotation:x", 0.0, 3.0).set_trans(Tween.TRANS_SINE)


func _settle_her() -> void:
	var y := height(0, -8.0)
	_hesper.position = Vector3(0, y, -8.0)
	_hesper.look(PI)
	_hesper.clip = &"ual/Sitting_Idle"
	_hesper.sit(0.46)
	if _things.is_empty():
		_things.append(stand("furniture/armchair", Vector3(0, y, -7.78), PI, 1.0))


## dusk 0, morning 1.
func _time(k: float) -> void:
	_sky.set_shader_parameter("dawn", k)
	_ground.set_shader_parameter("dawn", k)
	_light.light_color = Color("b9c4ff").lerp(Color("ffe2b4"), k)
	_light.light_energy = lerpf(0.55, 1.15, k)
	_light.rotation = Vector3(deg_to_rad(lerpf(-38.0, -32.0, k)), deg_to_rad(lerpf(140.0, 210.0, k)), 0)
	var warm := _warmth * (1.0 - k)
	_light.light_color = _light.light_color.lerp(Color("ffcfb0"), warm * 0.8)
	_light.light_energy += warm * 0.45
	world.ambient_light_color = Color("8f93d8").lerp(Color("e0c4d8"), warm).lerp(Color("cfd8f0"), k)
	world.ambient_light_energy = lerpf(0.62, 0.70, k)
	world.fog_light_color = Color("7a76b8").lerp(Color("ffd9c0"), k)
	world.fog_density = lerpf(0.0065 - 0.003 * _warmth, 0.0025, k)


# ---- all the time ----

func came() -> void:
	if not has("in"):
		mark("in")
		play(StillWords.FIRST, Vector3(0, height(0, 56), 56), {}, "Behind the good jars")
	if has("met") and not has("home") and _cared.is_empty():
		_seat_her()
	var graces: Graces = main.get_node("Graces")
	if not graces.did.is_connected(_graced):
		graces.did.connect(_graced)
	if not build.cast.is_connected(_sparked):
		build.cast.connect(_sparked)


func left() -> void:
	if _stag and _stag.ridden:
		_stag.ridden = false
		player.hold(null)
	var sorrel := townsperson("sorrel")
	if has("met") and not has("home") and sorrel and sorrel._posed:
		sorrel.unpose()


func _graced(what: String) -> void:
	if visible and what == "curtsy" and not has("elder") and here().distance_to(bed("elder")) < 7.5:
		get_tree().create_timer(1.2).timeout.connect(func(): _wake("elder"))


func _sparked(point: Vector3, how: String, _glow: Color) -> void:
	if not visible or has("mugwort") or how != "attack":
		return
	for i in _lamps.size():
		var flame: MeshInstance3D = _lamps[i][1]
		if not flame.visible and flame.global_position.distance_to(point) < 1.7:
			flame.visible = true
			Sound.at("lamp", flame.global_position, -6.0, 0.1)
			_lit[i] = true
	if _lit.size() == _lamps.size():
		_wake("mugwort")


func _input(event: InputEvent) -> void:
	super(event)
	if visible and _stag and _stag.ridden and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_stag.get_off(player.global_position + _stag.figure.global_basis.x * 1.6 + Vector3(0, 0.2, 0))


func mind(delta: float) -> void:
	_ride(delta)
	_upload -= delta
	if _dirty and _upload <= 0.0:
		_dirty = false
		_upload = 0.05
		_seen_mask.update(_mask)
	_looks -= delta
	if _looks <= 0.0:
		_looks = 1.0
		_green = _how_green()
		if absf(_warmth - _green) > 0.004 and _dawn == 0.0:
			_warmth = lerpf(_warmth, _green, 0.5)
			_time(0.0)
	var p := here()
	if main.get_node("SpellWheel").blooming() and player.velocity.length() > 0.8 and p.distance_to(_steps) > 0.7:
		_steps = p
		_paint(p, 2.6)
	# Lavender: she only has to stop.
	if player.resting == "sit" and not has("lavender") and p.distance_to(bed("lavender")) < 3.4 and not _stag.ridden:
		_still += delta
		if _still > 9.0:
			_wake("lavender")
	# Chamomile: not while anybody's looking.
	if not has("chamomile"):
		var to := bed("chamomile") - p
		var cam: Camera3D = player.camera
		var seen: bool = -cam.global_basis.z.dot(to.normalized()) > 0.25
		if to.length() < 13.0 and not seen:
			_back += delta
			if _back > 1.5:
				_back = -2.0
				_shy += 1
				Sound.at("pick", middle + bed("chamomile"), -10.0, 0.2)
				if _shy >= 4:
					_wake("chamomile")
				else:
					_curled("chamomile", _shy * 0.22)
		else:
			_back = maxf(_back, 0.0) if seen else 0.0
	# Thyme: round with the dial.
	if not has("thyme"):
		var from := p - bed("thyme")
		from.y = 0.0
		if from.length() < 6.5 and from.length() > 1.2:
			var a := atan2(from.x, from.z)
			if _was != INF:
				_round += angle_difference(_was, a)
				_hand.rotation.y = a - _herbs.thyme.rotation.y
			_was = a
			if absf(_round) > TAU * 2.4:
				_wake("thyme")
		else:
			_was = INF


func _how_green() -> float:
	var small: Image = _mask.duplicate()
	small.resize(48, 48, Image.INTERPOLATE_BILINEAR)
	var up := 0
	var all_ := 0
	for y in 48:
		for x in 48:
			var q := Vector2((x + 0.5) / 48.0 - 0.5, (y + 0.5) / 48.0 - 0.5) * SPAN
			if q.length() < WALL - 5.0:
				all_ += 1
				up += int(small.get_pixel(x, y).r > 0.5)
	return float(up) / all_


func clue() -> String:
	if has("home"):
		return "All done here. Sit with Hesper, whenever you like"
	if has("met"):
		return "Look after Hesper: put the kettle on, fill the basin, brush her hair"
	if has("rue_told"):
		return "Tell Sorrel. She's behind her counter in town, most afternoons"
	if has("green"):
		return "Go to the last patch of snow, by the thyme"
	if has("stag"):
		return "Ride the stag over the snow until the whole garden is green   (%d of 100)" % roundi(_green * 100.0)
	if woken() == HERB_ORDER.size():
		return "A snowdrift by the north wall is breathing. Brush the snow off it"
	if not has("hello"):
		return "Talk to whoever is sitting at the end of the table"
	return "Wake the herbs. The slate beside each one says what it needs   (%d of %d are up)" % [woken(), HERB_ORDER.size()]


func target() -> Vector3:
	if has("home"):
		return Vector3.INF
	if has("met"):
		return Vector3(0, 0, -8)
	if has("rue_told"):
		return Vector3(0, 0, WALL - 2.0)
	if has("green"):
		return bed("rue")
	if has("stag"):
		return Vector3.INF if _stag.ridden else _stag.position
	if woken() == HERB_ORDER.size():
		return STAG
	if not has("hello"):
		return Vector3(0, 0, -6.6)
	var best := Vector3.INF
	for herb: String in HERB_ORDER:
		if not has(herb):
			var at_: Vector3 = _herbs[herb].position
			if best == Vector3.INF or at_.distance_to(here()) < best.distance_to(here()):
				best = at_
	return best


func song() -> String:
	return "spring_ride" if _stag and _stag.ridden else "stillgarden"


func underfoot(p: Vector3) -> String:
	if _mask == null:
		return "snow"
	var at_ := _pixel(p - middle)
	return "grass" if _mask.get_pixelv(at_.clampi(0, N - 1)).r > 0.5 else "snow"


func _process(_delta: float) -> void:
	if _crack:
		_crack.visible = open() and not has("home") and not visible


func floor_at(x: float, z: float) -> float:
	return height(x, z)
