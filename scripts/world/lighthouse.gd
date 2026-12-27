class_name Lighthouse
extends Node3D
## The lighthouse on the Azure Coast: a tapering stone tower in weathered red and white, a hundred and twelve steps
## winding up past the keeper's rooms, and on top the great lens behind glass, with a gallery round it. Its light goes
## round every nine seconds, once it has been lit again (Chapter Four). The door itself belongs to BeaconProps.

const DECK := 21.34
const FLOORS := [0.06, 5.38, 10.70, 16.02, DECK]
const WHITES := [Color("ddd6c8"), Color("d3cbbc"), Color("e4ddd0"), Color("cbc3b5")]
const REDS := [Color("a8483e"), Color("9c4138"), Color("b25147"), Color("8f3b34")]
const GREYS := [Color("8f8a88"), Color("99938f"), Color("847f7e"), Color("a19a94")]
const GLASS := 3.2                 # how far out the panes of the lamp room stand
const EDGE := 4.7
const OUT := 67.5                  # the pane that is a door to the gallery
const LIP := 0.75
const HIGH := 3.3
const LAMP := DECK + 1.75
const TURN := TAU / 9.0

static var shape: RoundTower

var _beam: Node3D
var _light: SpotLight3D
var _core: MeshInstance3D
var _glow: OmniLight3D


static func tower() -> RoundTower:
	if shape:
		return shape
	var t := RoundTower.new()
	t.front = PI / 2.0                                            # its door looks east, to the point
	t.outline = [[-1.5, 5.05], [0.5, 4.92]]
	t.bands = [[], GREYS]
	for k in 7:
		t.outline.append([0.5 + (k + 1) * 2.83, lerpf(4.92, 3.75, (k + 1) / 7.0)])
		t.bands.append(REDS if k % 2 == 1 else WHITES)
	t.outline.append([DECK - 0.06, EDGE])
	t.bands.append(WHITES)
	t.room = 3.1
	t.well = 1.7
	t.floors = FLOORS
	t.flights = [[30.0, 260.0], [285.0, 515.0], [540.0, 770.0], [795.0, 1025.0]]
	t.doors = [[0.0, 0.7, 0.0, 1.75]]
	t.windows = [[120.0, 3.7, 0.6, 1.1], [30.0, 9.5, 0.6, 1.1], [290.0, 14.9, 0.6, 1.1], [150.0, 19.1, 0.5, 0.9]]
	t.blind = [[180.0, 13.2, 0.6, 1.1], [0.0, 13.0, 0.6, 1.1], [240.0, 7.6, 0.6, 1.1]]
	t.row = 0.47
	t.dyes = WHITES
	t.plaster = Color("cfc6b6")
	t.rings = [[-0.35, 0.0, 0.32], [20.1, 20.32, 0.12]]
	t.roofed = false
	t.luck = 63
	shape = t
	return t


func _ready() -> void:
	add_to_group("lighthouse")
	var t := tower()
	var stone := t.build()
	add_child(stone)
	_head(t)
	_lens()
	_furnish(t)
	_rays()


func _process(_delta: float) -> void:
	var hour: float = Town.hour()
	var burns := StoryState.has_flag("chapter_4") and (hour < 6.5 or hour > 18.5)
	_beam.visible = burns
	_glow.visible = burns
	_core.visible = burns
	_beam.rotation.y = fmod(Time.get_ticks_msec() * 0.001 * TURN, TAU)


## What is on top: the gallery and its railing, corbels, the glass room and its roof.
func _head(t: RoundTower) -> void:
	var stone := TownStone.Faces.new()
	var solid := TownStone.Faces.new()
	var part := 22.5
	t.block(stone, 0.0, 360.0, t.room, EDGE, DECK - 0.1, DECK + 0.002)
	t.block(solid, 0.0, 360.0, t.room, EDGE, DECK - 0.1, DECK + 0.002)
	t.block(stone, OUT + part / 2.0, OUT + 360.0 - part / 2.0, GLASS - 0.14, GLASS + 0.14, DECK, DECK + LIP)
	t._show(self, stone, Motifs.material("tiles", Color("a99f92"), Color("7d7468"), 3))
	t.block(solid, OUT + part / 2.0, OUT + 360.0 - part / 2.0, GLASS - 0.14, GLASS + 0.14, DECK, DECK + HIGH)
	t.block(solid, 0.0, 360.0, EDGE - 0.16, EDGE - 0.10, DECK, DECK + 1.15)
	t.block(solid, 0.0, 360.0, 0.0, GLASS + 0.3, DECK + HIGH, DECK + HIGH + 0.2)
	t._solid(self, [solid], 1 | Solid.BIG)
	var under := TownStone.Faces.new()
	t.block(under, 0.0, 360.0, 0.0, GLASS + 0.3, DECK + HIGH, DECK + HIGH + 0.1)
	t._show(self, under, Motifs.material("planks", Color("8f6a4a"), Color("5f432f"), 3))
	var iron := []
	var dark := Color("3a4a52")
	for k in 16:
		var a := OUT + part / 2.0 + k * part
		var at := t.spot(a, GLASS, DECK)
		var on := Basis(Vector3.UP, t.turn(a))
		CottageKit._put(iron, Vector3(0.09, HIGH, 0.12), dark, at + Vector3(0, HIGH / 2.0, 0), on)
		var mid := t.spot(a + part / 2.0, GLASS * cos(deg_to_rad(part / 2.0)), DECK)
		var along := Basis(Vector3.UP, t.turn(a + part / 2.0))
		var wide := 2.0 * GLASS * sin(deg_to_rad(part / 2.0))
		for y: float in [LIP, 1.95, HIGH - 0.06]:
			if k < 15 or y > 2.5:                                 # nothing across the door
				CottageKit._put(iron, Vector3(wide, 0.07, 0.10), dark, mid + Vector3(0, y, 0), along)
	for k in 40:                                                  # the railing of the gallery
		var a := k * 9.0
		var next := a + 9.0
		CottageKit._put(iron, Vector3(0.035, 1.05, 0.035), dark, t.spot(a, EDGE - 0.13, DECK + 0.52))
		for y: float in [0.35, 0.70, 1.05]:
			CottageKit._beam(iron, t.spot(a, EDGE - 0.13, DECK + y), t.spot(next, EDGE - 0.13, DECK + y), 0.035 if y < 1.0 else 0.07, 0.035, dark)
	TownStone.skin(CottageKit._join(self, iron))
	var trim := TownStone.Faces.new()
	for k in 30:
		t.block(trim, k * 12.0 + 0.12, k * 12.0 + 11.88, EDGE - 0.34, EDGE + 0.07, DECK - 0.16, DECK + 0.035, Palette._tone(TownStone.COPE[k % 3], 3))
	trim.put(self)
	var parts := []
	for k in 26:
		var a := (k + 0.5) * 360.0 / 26.0
		for q in 2:
			CottageKit._put(parts, Vector3(0.22, 0.30, 0.34 + q * 0.30), GREYS[(k + q) % 4], t.spot(a, 3.94 + q * 0.14, DECK - 0.92 + q * 0.30), Basis(Vector3.UP, t.turn(a)))
	TownStone.skin(CottageKit._join(self, parts))
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.75, 0.90, 0.96, 0.16)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.06
	pane.metallic_specular = 0.8
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	var panes := TownStone.Faces.new()
	for k in 15:
		var a := OUT + part / 2.0 + k * part
		var one := t.spot(a, GLASS, DECK)
		var two := t.spot(a + part, GLASS, DECK)
		panes.quad(one + Vector3(0, LIP, 0), two + Vector3(0, LIP, 0), two + Vector3(0, HIGH, 0), one + Vector3(0, HIGH, 0), t.spot(a + part / 2.0, 1.0, 0.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Color.WHITE)
	var glass := MeshInstance3D.new()
	glass.mesh = panes.mesh()
	glass.material_override = pane
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	add_child(Palette.cyl(GLASS + 0.34, GLASS + 0.34, 0.14, dark, Vector3(0, DECK + HIGH + 0.12, 0), false, 32))
	TownStone.spire(self, Vector3(0, DECK + HIGH + 0.18, 0), GLASS + 0.55, 2.3, 16, REDS, 0.0, 0.28)
	TownStone.put(self, TownStone.turned([[0.0, 0.0], [0.34, 0.0], [0.36, 0.12], [0.22, 0.22], [0.30, 0.42], [0.30, 0.62], [0.16, 0.82], [0.05, 0.90], [0.0, 0.92]], Color("b98a3e"), 18, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, DECK + HIGH + 2.2, 0)))
	add_child(Palette.cyl(0.02, 0.03, 1.5, Color("4a4258"), Vector3(0, DECK + HIGH + 3.7, 0)))


## The great lamp: a brass foot, rings of cut glass, and the flame's place in the middle.
func _lens() -> void:
	var brass := Color("b98a3e")
	TownStone.put(self, TownStone.turned([[0.62, 0.0], [0.62, 0.10], [0.34, 0.18], [0.26, 0.42], [0.34, 0.66], [0.80, 0.76], [0.84, 0.86], [0.0, 0.88]], brass, 28, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, DECK, 0)))
	TownStone.put(self, TownStone.turned([[0.60, 0.0], [0.56, 0.10], [0.30, 0.24], [0.10, 0.34], [0.0, 0.36]], brass, 28, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, DECK + 2.62, 0)))
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.80, 0.95, 0.96, 0.34)
	cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cut.roughness = 0.04
	cut.metallic_specular = 1.0
	cut.rim_enabled = true
	cut.rim = 0.7
	for k in 9:                                                   # prisms, leaning in above and below the clear belt
		var up := (k - 4.0) / 4.0
		var r := lerpf(0.82, 0.60, up * up)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = r - (0.10 if k == 4 else 0.07)
		torus.outer_radius = r + (0.10 if k == 4 else 0.03)
		torus.rings = 40
		torus.ring_segments = 4
		ring.mesh = torus
		ring.material_override = cut
		ring.scale.y = 1.7
		ring.position.y = LAMP + up * 0.80
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	var bars := []
	for k in 6:
		var a := TAU * k / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		var last := Vector3.INF
		for q in 7:
			var up := q / 3.0 - 1.0
			var at := out * (lerpf(0.86, 0.62, up * up)) + Vector3(0, LAMP + up * 0.88, 0)
			if last != Vector3.INF:
				CottageKit._beam(bars, last, at, 0.035, 0.035, brass)
			last = at
	TownStone.skin(CottageKit._join(self, bars))
	_core = Flame.lit(0.7, 0.5, Vector3(0, LAMP - 0.35, 0), Color("ffd98a"), Color("fffbe8"))
	add_child(_core)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffe3a0")
	_glow.light_energy = 3.0
	_glow.omni_range = 11.0
	_glow.position.y = LAMP
	add_child(_glow)
	var body := StaticBody3D.new()
	var box := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.85
	tube.height = 3.2
	box.shape = tube
	box.position.y = DECK + 1.6
	body.add_child(box)
	add_child(body)


## The keeper's things, a room to a floor: a store, a kitchen, a bed, and a desk to watch the weather from.
func _furnish(t: RoundTower) -> void:
	for one: Array in [["barrel", 292.0, 2.5, 0, 0.0], ["barrel", 308.0, 2.55, 0, 0.5], ["crate", 326.0, 2.5, 0, 0.2], ["sack", 300.0, 1.8, 0, 0.0], ["mailbox", 340.0, 2.8, 0, 0.0], ["rug", 0.0, 0.0, 0, 0.0],
		["table", 0.0, 0.2, 1, 0.0], ["stool", 0.0, 1.15, 1, 0.0], ["stool", 180.0, 0.75, 1, 0.0],
		["rug", 0.0, 0.0, 2, 0.0], ["bed", 200.0, 0.35, 2, 0.0],
		["writing_desk", 200.0, 0.95, 3, 0.0], ["stool", 200.0, 0.2, 3, 0.0]]:
		_thing(one[0], t.spot(one[1], one[2], FLOORS[one[3]]), t.facing(one[1]) + one[4], one[0] != "rug")
	_thing("tea_set", t.spot(0.0, 0.2, FLOORS[1] + 0.78), 0.3, false)
	_thing("bubble_lamp", t.spot(200.0, 0.95, FLOORS[3] + 0.82) + Vector3(0.3, 0, 0), 0.0, false)
	for k in 3:
		_thing("pendant", Vector3(0, FLOORS[k + 1] - 0.25, 0), 0.0, false)


func _thing(type: String, at: Vector3, yaw: float, solid: bool) -> void:
	var node := DecorView.build_item(type)
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	for mi: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_end = 45.0                            # nobody sees them from outside
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for lamp: Light3D in node.find_children("*", "Light3D", true, false):
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 30.0
		lamp.distance_fade_length = 10.0
	if not solid:
		return
	var item: Dictionary = Decor.ITEMS[type]
	var body := StaticBody3D.new()
	if item.get("use", "") == "sit":
		body.set_meta("seat", [Vector3.ZERO, 0.0, item.seat])
	var it := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = item.size
	it.shape = box
	it.position.y = item.size.y / 2.0
	body.add_child(it)
	node.add_child(body)


func _rays() -> void:
	_beam = Node3D.new()
	_beam.position.y = LAMP
	add_child(_beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.5
	cone.bottom_radius = 7.0
	cone.height = 70.0
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var ray := MeshInstance3D.new()
	ray.mesh = cone
	ray.position = Vector3(36, 0, 0)
	ray.rotation.z = PI / 2.0
	var glow := ShaderMaterial.new()
	glow.shader = Shade.of("""shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
varying float along;
void vertex() { along = 0.5 - VERTEX.y / 70.0; }
void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = vec3(1.0, 0.93, 0.72) * 0.45 * rim * pow(max(1.0 - along, 0.0), 2.0);
}
""")
	ray.material_override = glow
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.add_child(ray)
	_light = SpotLight3D.new()
	_light.light_color = Color("fff2c1")
	_light.light_energy = 6.0
	_light.spot_range = 120.0
	_light.spot_angle = 8.0
	_light.position.x = 5.0
	_light.rotation.y = -PI / 2.0
	_beam.add_child(_light)
