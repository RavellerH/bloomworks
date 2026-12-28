class_name Hollow
extends Node3D
## Hollowhearth, under the mountain: four floors below Garrick's old mine, down to a wall that is warm and goes
## in and out. The Storm Lamp she carries is all that can run low, and it fills again beside any lantern; if it
## goes out she wakes by the last one. Floors are data (HollowPlans); the rock is HollowCave; what stands on each
## floor is HollowWorks; who is down here is Crustling and OldStubborn. It stands far above everything, where
## nobody can see it, one floor at a time.

signal said(text: String)
signal talk(who: Node3D)

const AT := Vector3(-560, 900, 560)
const HIGH := 800.0
const DOOR := Vector3(50.6, 8.0, -192.2)     # in the mountainside, beside the smithy
const GLOW := 5
## What Garrick says to a Storm Lamp.
const KEY := [
	"That lamp. ...Hold it up. Closer. It doesn't flicker. My dad told me about those. He'd never seen one, either.",
	"I shut the mine. You'll have heard. They say the roof was bad. The roof was never bad.",
	"There's something warm, a long way down. It's old, and it's asleep, and I'd not have picks near it. But a lamp… A lamp's all right. A lamp's only company.",
	"I'd like somebody to go down who listens first. I can't think of anybody else. Here's the key. I'll be just inside, if it's all the same to you.",
]
const BUBBLE := 1.7          # seconds one lasts

static var haze := Color("2a2440")            # what the distance goes to, on this floor

var player: CharacterBody3D
var build: Node
var scene: Cutscene
var cave: HollowCave
var works: HollowWorks
var floor_no := -1
var glow := GLOW
var last := 0                # the way lantern she comes back to
var _light: OmniLight3D
var _carried: Node3D
var _bubble: MeshInstance3D
var _air := BUBBLE
var _safe := 0.0
var _shove := Vector3.ZERO
var _shake := 0.0
var _back := 0.0
var _going := false
var _pick := 0
var _pips: Control
var _charging := 0.0


static func within(p: Vector3) -> bool:
	return p.y > HIGH and p.x < 0.0 and p.z > 0.0 and p.x > -1000.0


static func open() -> bool:
	return StoryState.has_flag("hollow_met")


static func reached(i: int) -> bool:
	return i == 0 or StoryState.has_flag("hollow:%d" % i)


func _ready() -> void:
	var portal := Node3D.new()
	portal.position = DOOR
	add_child(portal)
	portal.add_child(HollowWorks.thing("mine_frame", Vector3.ZERO, 0.0, 0.82))
	portal.add_child(Palette.box(Vector3(3.9, 3.0, 0.2), Color("1c1626"), Vector3(0, 1.5, -0.25)))
	for k in 6:
		portal.add_child(Palette.box(Vector3(0.52, 2.7, 0.08), Color("7a4e36").lightened(0.05 * (k % 3)), Vector3(-1.45 + 0.58 * k, 1.35, -0.08)))
	portal.add_child(Palette.box(Vector3(3.5, 0.2, 0.1), Color("6a4030"), Vector3(0, 1.9, -0.02)))
	HollowWorks.touch(portal, "door", Vector3(3.6, 2.8, 0.6), Vector3(0, 1.4, 0.1), 3)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_pips = Control.new()
	_pips.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.draw.connect(_draw_pips)
	layer.add_child(_pips)
	_pips.visible = false


# ---- small things others ask ----

func down() -> bool:
	return works != null and within(player.global_position)


func her() -> Vector2:
	var p := player.global_position - AT
	return Vector2(p.x, p.z)


## Whether anybody down here may trouble her just now.
func fighting() -> bool:
	return not player.controls_locked and not _going and not scene.playing() and not Settings.values.quiet_caves


## On the ground, or near enough for something rolling by.
func low(over := 0.75) -> bool:
	return player.global_position.y - AT.y - cave.floor_at(her()) < over


func guarded() -> bool:
	return _bubble != null and _bubble.visible


## One at a time: the others wait their turn.
func may_charge() -> bool:
	if _charging > 0.0:
		return false
	_charging = 1.6
	return true


## Something said once, the first time it matters.
func tell(what: String, text: String) -> void:
	if not StoryState.has_flag("told:" + what):
		StoryState.set_flag("told:" + what)
		said.emit(text)


func shudder(much: float) -> void:
	_shake = maxf(_shake, much)


func puff(where: Vector3, tint: Color, much: int) -> void:
	player._light._burst(where, tint, much, 0.5, 2.6, Vector3(0, -2.0, 0), 0.10)


## Something has hit the bubble.
func rang(from: Vector3) -> void:
	Sound.at("glass", from, -3.0, 0.15)
	puff(player.global_position + Vector3(0, 1.0, 0), Color("bfe4ff"), 14)


## Knocked back, and the lamp a little lower. That is all that ever happens.
func hurt(from: Vector3) -> void:
	if _safe > 0.0 or not fighting():
		return
	_safe = 1.3
	glow -= 1
	_back = 0.0
	_shove = (player.global_position - from).slide(Vector3.UP).normalized() * 9.0
	player.velocity.y = 3.2
	shudder(0.25)
	Sound.play("land", -4.0)
	Sound.play("cloth", -4.0)
	tell("hurt", "Oof! Your lamp dips. It fills up again beside a lantern, or if you're left in peace")
	if glow <= 0:
		_wake_by_lantern()


# ---- in, out, up and down ----

func _veil(then: Callable) -> void:
	_going = true
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.04, 0.1, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 1.0, 0.45)
	tw.tween_callback(func():
		player.controls_locked = false
		then.call())
	tw.tween_interval(0.5)
	tw.tween_property(shade, "color:a", 0.0, 0.8)
	tw.tween_callback(func():
		layer.queue_free()
		_going = false)


## The floors the lift will go to, and -1 for the daylight.
func _stops() -> Array:
	var out := []
	for i in HollowPlans.FLOORS.size():
		if reached(i) and i != floor_no:
			out.append(i)
	if floor_no >= 0:
		out.append(-1)
	return out


func _stop() -> int:
	var stops := _stops()
	return stops[_pick % stops.size()]


func ride(to: int) -> void:
	Sound.play("roll", -10.0)
	_veil(func():
		_pick = 0
		if to < 0:
			clear()
			_place(DOOR + Vector3(0, 0.1, 2.4), PI)
			return
		StoryState.set_flag("hollow:%d" % to)
		grow(to)
		var lift: Array = HollowPlans.FLOORS[to].lift
		_put(Vector2(lift[0], lift[1] - 6.4), 0.0)
		glow = GLOW
		said.emit("%s. %s" % [HollowPlans.FLOORS[to].name, HollowPlans.FLOORS[to].says]))


func _place(at: Vector3, yaw: float) -> void:
	player.stand_up()
	player.set_flying(false)
	player.global_position = at
	player.velocity = Vector3.ZERO
	player._model.rotation.y = yaw
	player._yaw.rotation.y = yaw


func _put(p: Vector2, yaw: float) -> void:
	_place(AT + Vector3(p.x, cave.floor_at(p) + 0.3, p.y), yaw)


func _by_lantern(text: String) -> void:
	_put(cave.keep_in(works.lamps[last].at + Vector2(0.9, 0.9), 0.8), player._yaw.rotation.y)
	said.emit(text)


func _wake_by_lantern() -> void:
	Sound.play("whoosh", -6.0)
	_veil(func():
		glow = GLOW
		for one in works.crust:
			one.reset()
		if works.big:
			works.big.reset()
		_by_lantern(["You wake up beside the lantern, with a blanket round you and a flask of something hot. There's nobody there. The flask says G.S.", "The lantern's lit, and so is your lamp. Somebody has left a bun"][randi() % 2]))


func clear() -> void:
	if works:
		works.queue_free()
	works = null
	cave = null
	floor_no = -1
	if _bubble:
		_bubble.visible = false


func grow(i: int) -> void:
	clear()
	floor_no = i
	last = 0
	works = HollowWorks.new()
	works.hollow = self
	works.plan = HollowPlans.FLOORS[i]
	works.position = AT
	haze = Color(works.plan.paint.deep)
	add_child(works)


## The same floor again, after something on it has changed for good.
func grow_again() -> void:
	var where := player.global_position
	var lantern := last
	grow(floor_no)
	last = lantern
	player.global_position = where + Vector3(0, 0.1, 0)


# ---- what she can do ----

func hint(what: String) -> String:
	match what.get_slice(":", 0):
		"door":
			if not open():
				return "The old mine. It's boarded up" if not StoryState.has_flag("storm_lamp") else "The old mine. Garrick has the key"
			return "E  Go down: %s%s" % [_stop_name(_stop()), _others()]
		"lift":
			return "E  %s%s" % [_stop_name(_stop()), _others()]
		"liftdown":
			return "E  Go deeper: %s" % HollowPlans.FLOORS[floor_no + 1].name
	return works.hint(what) if works else ""


func _others() -> String:
	return "   ·   R  Another floor" if _stops().size() > 1 else ""


func _stop_name(i: int) -> String:
	return "Up to the daylight" if i < 0 else HollowPlans.FLOORS[i].name


## R: the lift thinks of another floor.
func swap() -> void:
	_pick += 1


func use(what: String) -> void:
	if _going:
		return
	match what.get_slice(":", 0):
		"door":
			if open():
				ride(_stop())
			else:
				said.emit("Boarded up, and the boards are dusted. Somebody looks after it")
		"lift":
			ride(_stop())
		"liftdown":
			if floor_no == 2 and not StoryState.has_flag("chapter_5"):
				said.emit("The lift won't go lower yet. Go on with the main story, until you've put your hand on the crystal on the east ridge")
			else:
				ride(floor_no + 1)
		_:
			if works:
				works.use(what)


## A spark, where it lands.
func spark(point: Vector3) -> void:
	if works and within(point):
		works.spark(point)


# ---- all the time ----

func _physics_process(delta: float) -> void:
	if not within(player.global_position):
		if works != null and not _going:
			clear()
		_pips.visible = false
		if _light and _light.visible:
			_light.visible = false
			_carried.visible = false
			player.camera.h_offset = 0.0
			player.camera.v_offset = 0.0
		return
	if works == null:   # a game that was saved down here
		if not _going:
			ride(0)
		return
	if player.flying:
		player.set_flying(false)
		said.emit("There's no room for a broom down here. It would only sulk")
	if _shove.length() > 0.2:
		player.move_and_collide(_shove * delta)
		_shove = _shove.move_toward(Vector3.ZERO, 26.0 * delta)
	var p := player.global_position - AT
	if p.y < cave.level(her()) - 5.0 and not _going:
		_veil(_by_lantern.bind("The dark thinks better of it, and puts you back by the lantern"))
	works.mind(p, delta)


func _process(delta: float) -> void:
	if not down():
		return
	_make_lamp()
	_safe = maxf(_safe - delta, 0.0)
	_charging = maxf(_charging - delta, 0.0)
	_shake = maxf(_shake - delta * 0.9, 0.0)
	player.camera.h_offset = randf_range(-1, 1) * _shake * 0.22
	player.camera.v_offset = randf_range(-1, 1) * _shake * 0.22
	var near := works.near_lantern()
	if near >= 0:
		last = near
	var peace := works.peace()
	_back += delta * (4.0 if near >= 0 else (1.0 if peace else 0.35))
	if glow < GLOW and _back > 4.0:
		_back = 0.0
		glow += 1
	var want: bool = Input.is_action_pressed("remove") and build.tool == "" and fighting() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var up: bool = want and (_air > 0.0 if _bubble.visible else _air > 0.4)
	if up and not _bubble.visible:
		Sound.play("bubble", -8.0)
	_bubble.visible = up
	_air = clampf(_air + (-delta if up else delta * 0.9), 0.0, BUBBLE)
	_bubble.global_position = player.global_position + Vector3(0, 0.85, 0)
	_bubble.scale = Vector3.ONE * (1.0 + 0.03 * sin(Time.get_ticks_msec() * 0.012))
	var t := Time.get_ticks_msec() * 0.001
	var turn: Basis = player._model.global_basis
	_carried.global_position = _carried.global_position.lerp(player.global_position + turn.x * 0.66 - turn.z * 0.35 + Vector3(0, 1.30 + 0.06 * sin(t * 1.6), 0), 1.0 - exp(-7.0 * delta))
	_light.global_position = _carried.global_position + Vector3(0, 0.1, 0)
	var much := float(glow) / GLOW
	_light.omni_range = lerpf(5.0, 13.0, much)
	_light.light_energy = lerpf(0.7, 2.0, much) * (1.0 + 0.05 * sin(t * 9.0) * sin(t * 5.3))
	_pips.visible = glow < GLOW or not peace or _bubble.visible
	if _pips.visible:
		_pips.queue_redraw()


func _make_lamp() -> void:
	if _light == null:
		_light = OmniLight3D.new()
		_light.light_color = Color("dcebff")
		_light.shadow_enabled = true
		_light.shadow_blur = 1.5
		add_child(_light)
		_carried = Node3D.new()
		add_child(_carried)
		_carried.add_child(HollowWorks.thing("way_flame", Vector3(0, 0.12, 0), 0.0, 0.46))
		_bubble = MeshInstance3D.new()
		_bubble.mesh = SphereMesh.new()
		_bubble.mesh.radius = 1.15
		_bubble.mesh.height = 2.3
		_bubble.material_override = CloudIsles._paint("""shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float rim = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 2.2);
	float swirl = 0.5 + 0.5 * sin(UV.x * 18.0 + UV.y * 11.0 + TIME * 2.0);
	ALBEDO = mix(vec3(0.42, 0.72, 1.0), vec3(1.0, 0.70, 0.92), swirl) * (rim * 0.9 + 0.05);
}""")
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bubble.visible = false
		add_child(_bubble)
	if not _light.visible or _carried.global_position.distance_to(player.global_position) > 30.0:
		_carried.global_position = player.global_position
	_light.visible = true
	_carried.visible = true


## The lamp's five measures over the hotbar, and how much bubble there is, while anything is going on.
func _draw_pips() -> void:
	var mid := Vector2(_pips.size.x / 2.0, _pips.size.y - 112.0)
	for i in GLOW:
		var c := mid + Vector2((i - 2) * 30.0, 0)
		_pips.draw_circle(c, 11.0, Color(0.13, 0.10, 0.22, 0.72), true, -1.0, true)
		var fire := PackedVector2Array()
		for k in 20:
			var a := k * TAU / 20.0
			fire.append(c + Vector2(sin(a) * (5.6 + 0.8 * cos(a)), -cos(a) * (8.0 if cos(a) > 0.0 else 5.6) + 0.5))
		_pips.draw_colored_polygon(fire, Color("ffe6a0") if i < glow else Color(0.45, 0.42, 0.60, 0.5))
	_pips.draw_rect(Rect2(mid + Vector2(-73, 17), Vector2(146, 4)), Color(0.13, 0.10, 0.22, 0.6))
	_pips.draw_rect(Rect2(mid + Vector2(-73, 17), Vector2(146.0 * _air / BUBBLE, 4)), Color("a8d8ff"))
	if works and works.big and works.big.cross():
		var font: Font = _pips.get_theme_default_font()
		_pips.draw_string_outline(font, mid + Vector2(-300, -26), works.big.words(), HORIZONTAL_ALIGNMENT_CENTER, 600, 16, 6, Color("2a2038"))
		_pips.draw_string(font, mid + Vector2(-300, -26), works.big.words(), HORIZONTAL_ALIGNMENT_CENTER, 600, 16, Color("fff4dc"))
