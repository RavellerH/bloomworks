class_name BeaconProps
extends Node3D
## Chapter Four at the foot of the Azure Coast lighthouse: nine tide lamps that change their
## neighbours when touched, the keeper's door behind them with the fourth page, the fire bowl that
## feeds the great lamp, and the star that is hung again over Moonwell.

const STEP := 2.5
const FIRST := Vector3(3.2, 0, -2.5)          # the north-west lamp, from the middle of the point
const STONE := Color("8d93a6")
const BRASS := Color("d9a441")
const LIT := Color("ffd98a")
const DARK := Color("4a5a78")
const BLUE := Color("9fd0ff")
const DOOR := Vector3(-0.95, 0, 0)            # on the tower's east side
const STAR_WAY := Vector3(-0.60, 0.56, 0.57)  # where it hangs: south-west, clear of the mountain from town
const STAR_AWAY := 1500.0

var _glasses: Array[MeshInstance3D] = []
var _flames: Array[MeshInstance3D] = []
var _posts: Array[StaticBody3D] = []
var _light: OmniLight3D
var _door: Node3D
var _hall: OmniLight3D
var _page: Node3D
var _bowl_body: StaticBody3D
var _fire: Node3D
var _star: MeshInstance3D
var _rise := 1.0             # 0 while the new star is at the lamp, 1 once it is in its place


func _ready() -> void:
	var s: Array = Island.PEAK_SITES.beacon
	position = Vector3(s[0].x, s[2], s[0].y)
	for i in 9:
		_lamp(i)
	_light = _omni(LIT, 0.0, 14.0, FIRST + Vector3(STEP, 2.2, STEP), self)
	_make_door()
	_make_bowl()
	_make_star()
	Chapter.changed.connect(_refresh.bind(1.6))
	Chapter.touched.connect(func(object: String, right: bool, others: Array):
		if object.begins_with("lamp"):
			for k: int in others:
				LightThread.run(self, _flames[object.get_slice(":", 1).to_int()].global_position, _flames[k].global_position, LIT if Chapter.lamps[k] else BLUE, 0.45, 0.45))
	_refresh(0.0)


func _refresh(seconds: float) -> void:
	var lit := 0
	for i in 9:
		var on: bool = Chapter.lamps[i]
		lit += int(on)
		_glasses[i].material_override = Palette.toon(LIT if on else DARK, 1.0, on)
		_flames[i].visible = on
	_light.light_energy = lit * 0.28
	var open := StoryState.has_flag("lamps_lit")
	for post in _posts:   # once they burn, nothing about them stands between the eye and the door
		post.collision_layer = 0 if open else 1
	var turn := -1.9 if open else 0.0
	if not is_equal_approx(_door.rotation.y, turn):
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", turn, maxf(seconds, 0.001))
	_hall.visible = open
	_page.visible = open and not StoryState.has_flag("page_4")
	_bowl_body.set_meta("story", "beacon" if StoryState.has_flag("page_4") else "page4")
	burn(StoryState.has_flag("chapter_4"))


func burn(on: bool) -> void:
	_fire.visible = on


## Lets the new star climb from the great lamp to its place in the sky.
func raise_star(seconds: float) -> void:
	_rise = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "_rise", 1.0, seconds)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_page.position.y = 1.5 + sin(t * 1.6) * 0.08
	_page.rotation.y = t * 0.7
	for k in _fire.get_child_count():
		var tongue := _fire.get_child(k) as MeshInstance3D
		if tongue:
			tongue.scale.y = 0.85 + 0.3 * sin(t * (6.0 + k * 1.7) + k)
	var cam := get_viewport().get_camera_3d()
	var hour := Town.hour()
	var night := clampf(maxf((hour - 18.3) / 1.0, (5.8 - hour) / 0.8), 0.0, 1.0)
	_star.visible = cam != null and StoryState.has_flag("chapter_4") and night > 0.0
	if not _star.visible:
		return
	var lamp := global_position + Vector3(-6, 21.5, 0)
	_star.global_position = lamp.lerp(cam.global_position + STAR_WAY.normalized() * STAR_AWAY, pow(_rise, 3.0))
	var size := lerpf(1.6, 150.0, pow(_rise, 3.0)) * (0.92 + 0.08 * sin(t * 2.3))
	_star.scale = Vector3.ONE * size
	(_star.material_override as ShaderMaterial).set_shader_parameter("strength", night)


func _omni(color: Color, energy: float, reach: float, at: Vector3, parent: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	parent.add_child(l)
	return l


func _solid(size: Vector3, at: Vector3, story: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("story", story)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	add_child(body)
	return body


## A harbour lamp on a tide-worn stone, with a ring of shells at its foot.
func _lamp(i: int) -> void:
	var l := Node3D.new()
	l.position = FIRST + Vector3(i % 3, 0, i / 3) * STEP
	add_child(l)
	var foot := Palette.cyl(0.42, 0.6, 0.5, STONE.lerp(Color("a7aebf"), (i * 5 % 4) * 0.25), Vector3(0, 0.22, 0))
	foot.rotation.y = i * 1.1
	l.add_child(foot)
	l.add_child(Palette.cyl(0.16, 0.22, 0.75, STONE.darkened(0.12), Vector3(0, 0.8, 0)))
	l.add_child(Palette.cyl(0.36, 0.30, 0.08, BRASS, Vector3(0, 1.2, 0)))
	var glass := Palette.cyl(0.22, 0.27, 0.46, DARK, Vector3(0, 1.47, 0))
	l.add_child(glass)
	_glasses.append(glass)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		l.add_child(Palette.cyl(0.018, 0.018, 0.5, BRASS, Vector3(cos(a) * 0.28, 1.47, sin(a) * 0.28)))
	l.add_child(Palette.cyl(0.05, 0.34, 0.2, BRASS, Vector3(0, 1.8, 0)))
	l.add_child(Palette.cyl(0.05, 0.05, 0.1, BRASS, Vector3(0, 1.94, 0)))
	var flame := Palette.cyl(0.0, 0.10, 0.34, Color("fff6d8"), Vector3(0, 1.47, 0), true)
	flame.scale = Vector3(1.0, 1.0, 1.0)
	l.add_child(flame)
	_flames.append(flame)
	for k in 7:
		var a := TAU * k / 7.0 + i
		var shell := Palette.cyl(0.02, 0.11, 0.09, [Color("fff0e0"), Color("ffd0c0"), Color("e8dcff")][(k + i) % 3], Vector3(cos(a) * 0.72, 0.04, sin(a) * 0.72))
		shell.rotation = Vector3(0.5, a, 0.3)
		l.add_child(shell)
	_posts.append(_solid(Vector3(0.95, 2.0, 0.95), l.position + Vector3(0, 1.0, 0), "lamp:%d" % i))


## The keeper's door, set into the tower's stone foot.
func _make_door() -> void:
	var frame := Node3D.new()
	frame.position = DOOR
	add_child(frame)
	for z: float in [-0.86, 0.86]:
		frame.add_child(Palette.box(Vector3(0.7, 2.5, 0.34), STONE, Vector3(-0.15, 1.25, z)))
	frame.add_child(Palette.box(Vector3(0.7, 0.4, 2.06), STONE, Vector3(-0.15, 2.66, 0)))
	frame.add_child(Palette.box(Vector3(0.12, 2.45, 1.4), Color("241a22"), Vector3(-0.16, 1.22, 0)))
	frame.add_child(Palette.box(Vector3(1.7, 2.86, 2.06), STONE, Vector3(-1.08, 1.43, 0)))
	frame.add_child(Palette.box(Vector3(1.0, 0.16, 1.9), STONE.lightened(0.1), Vector3(0.4, 0.08, 0)))
	_door = Node3D.new()
	_door.position = Vector3(0.02, 0, -0.68)
	frame.add_child(_door)
	var leaf := Palette.box(Vector3(0.12, 2.36, 1.36), Color("3f6f9a"), Vector3(0, 1.2, 0.68))
	leaf.material_override = Motifs.material("planks", Color("3f6f9a"), Color("27496b"), 3)
	_door.add_child(leaf)
	for y: float in [0.55, 1.9]:
		_door.add_child(Palette.box(Vector3(0.16, 0.12, 1.2), BRASS, Vector3(0, y, 0.62)))
	_door.add_child(Palette.cyl(0.07, 0.07, 0.07, BRASS, Vector3(0.11, 1.15, 1.18)))
	_hall = _omni(Color("ffcf8a"), 1.6, 6.0, DOOR + Vector3(0.7, 1.6, 0), self)


## The fire bowl on the step: the page floats over it, then it takes the light that feeds the lamp.
func _make_bowl() -> void:
	var at := DOOR + Vector3(1.5, 0, 0)
	var bowl := Node3D.new()
	bowl.position = at
	add_child(bowl)
	for k in 3:
		var a := TAU * k / 3.0
		var leg := Palette.cyl(0.04, 0.05, 0.95, Color("3b3444"), Vector3(cos(a) * 0.3, 0.45, sin(a) * 0.3))
		leg.rotation = Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25)
		bowl.add_child(leg)
	bowl.add_child(Palette.cyl(0.62, 0.34, 0.28, BRASS, Vector3(0, 0.98, 0)))
	bowl.add_child(Palette.cyl(0.54, 0.54, 0.02, Color("241a22"), Vector3(0, 1.12, 0)))
	_fire = Node3D.new()
	_fire.position = Vector3(0, 1.1, 0)
	bowl.add_child(_fire)
	for k in 5:
		var a := TAU * k / 5.0
		var tall := 0.85 if k == 0 else 0.5
		var out := 0.0 if k == 0 else 0.22
		_fire.add_child(Palette.cyl(0.0, 0.16, tall, BLUE if k % 2 == 0 else Color("e6f4ff"), Vector3(cos(a) * out, tall / 2.0, sin(a) * out), true))
	_omni(BLUE, 2.0, 9.0, Vector3(0, 0.9, 0), _fire)
	_page = Node3D.new()
	_page.position = at + Vector3(0, 1.5, 0)
	add_child(_page)
	_page.add_child(Palette.box(Vector3(0.42, 0.56, 0.02), Color("fff0c8"), Vector3.ZERO, true))
	for k in 5:
		_page.add_child(Palette.box(Vector3(0.3 - (k % 2) * 0.06, 0.025, 0.03), Color("6b4a3a"), Vector3(0, 0.18 - k * 0.085, 0)))
	_bowl_body = _solid(Vector3(1.3, 2.1, 1.3), at + Vector3(0, 1.05, 0), "beacon")


func _make_star() -> void:
	_star = MeshInstance3D.new()
	var quad := QuadMesh.new()
	_star.mesh = quad
	_star.top_level = true
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float strength = 1.0;
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float core = smoothstep(0.13, 0.05, r);
	float rays = pow(max(1.0 - abs(p.x) * 14.0, 0.0), 2.0) * pow(max(1.0 - abs(p.y), 0.0), 2.5)
		+ pow(max(1.0 - abs(p.y) * 14.0, 0.0), 2.0) * pow(max(1.0 - abs(p.x), 0.0), 2.5);
	float halo = pow(max(1.0 - r, 0.0), 3.0) * 0.35;
	ALBEDO = (vec3(1.0) * core * 1.6 + vec3(0.62, 0.82, 1.0) * (rays * 1.1 + halo)) * strength;
}
"""
	_star.material_override = look
	add_child(_star)
