class_name Angling
extends Node3D
## Fishing from the stool at the end of the jetty. The line's a thread of light, with a glass ball on it and no hook:
## fish come because they're curious. LMB casts; when the ball goes under, LMB held and the rod leaned the way that the
## fish swims bring it closer; then it's lifted out in a ball of water, to be looked at. Too late only means that it swims
## on. The stool is at this node, and the lake is ahead at +Z.

const SEAT := Vector3(0, 0.62, 0)
const HAND := Vector3(-0.10, 0.93, 0.40)      # her right hand on the rod, from the stool
const LONG := 2.5
const REST := Vector3(-0.10, 0.62, 0.78)
const NEAREST := 4.0
const FURTHEST := 13.0
const WAITS := [5.0, 11.0]
const PATIENCE := 9.0                         # how long a fish stays curious
const HELD_AT := Vector3(0.02, 1.16, 1.25)    # where it's looked at
const ROD := """shader_type spatial;
instance uniform vec3 pull = vec3(0.0);
instance uniform float tall = 2.5;
varying float up;
void vertex() { up = VERTEX.y / tall; VERTEX += pull * max(up, 0.0) * max(up, 0.0); }
void fragment() {
	float ring = smoothstep(0.012, 0.006, abs(fract(up * 6.0) - 0.5) * 0.17) * step(0.1, up);
	float grain = 0.88 + 0.12 * sin(UV.x * 40.0 + sin(up * 90.0) * 2.0);
	vec3 wood = mix(vec3(0.20, 0.085, 0.045), vec3(0.36, 0.19, 0.10), up) * grain;
	vec3 cork = vec3(0.52, 0.33, 0.19) * (0.86 + 0.14 * sin(up * 900.0));
	ALBEDO = mix(up < 0.065 ? cork : wood, vec3(0.83, 0.60, 0.26), ring);
	METALLIC = ring * 0.7; ROUGHNESS = mix(0.55, 0.3, ring);
}"""
const RINGS := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float age = 1.0;
instance uniform float glow = 0.0;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = 0.0;
	for (int i = 0; i < 3; i++) { float at = age - float(i) * 0.22; a += smoothstep(0.045, 0.0, abs(r - at)) * step(0.0, at) * (1.0 - at); }
	ALBEDO = mix(vec3(0.86, 0.96, 1.0), vec3(0.72, 0.93, 1.0), r);
	ALPHA = clamp(a, 0.0, 1.0) * 0.75 * smoothstep(1.0, 0.8, r) + glow * 0.35 * pow(max(1.0 - r, 0.0), 2.0);
}"""
const DROP := """shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
void vertex() { VERTEX += NORMAL * 0.014 * (sin(TIME * 2.3 + VERTEX.y * 9.0) + sin(TIME * 1.7 + VERTEX.x * 11.0)); }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	ALBEDO = vec3(0.62, 0.88, 1.0);
	EMISSION = vec3(0.45, 0.75, 0.95) * rim * 0.6;
	ROUGHNESS = 0.05; SPECULAR = 0.8;
	ALPHA = 0.10 + 0.62 * rim;
}"""
const THREAD := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float full = 0.0;
void fragment() {
	float gold = step(UV.x, full);
	ALBEDO = mix(vec3(0.86, 0.97, 1.0) * 1.25, vec3(1.0, 0.62, 0.16), gold); ALPHA = 0.85;
}"""
const SPOT := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float shown = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = smoothstep(0.05, 0.0, abs(r - 0.72)) * (0.35 + 0.65 * smoothstep(-0.2, 0.2, sin(atan(p.y, p.x) * 12.0 + TIME * 0.9)));
	a += smoothstep(0.03, 0.0, abs(r - 0.92)) * 0.6 + 0.35 * exp(-r * r * 7.0);
	ALBEDO = vec3(1.0, 0.74, 0.32);
	ALPHA = clamp(a, 0.0, 1.0) * 0.85 * shown;
}"""
const ARROWS := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float shown = 0.0;
instance uniform float right = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float x = p.x * 1.25 - (float(i) - 1.0) * 0.55 + abs(p.y) * 0.55;
		a += smoothstep(0.12, 0.03, abs(x)) * (0.45 + 0.55 * pow(0.5 + 0.5 * sin(TIME * 4.0 - float(i) * 1.3), 2.0));
	}
	ALBEDO = mix(vec3(0.75, 0.95, 1.0), vec3(1.0, 0.66, 0.20), right);
	ALPHA = clamp(a, 0.0, 1.0) * smoothstep(0.85, 0.6, abs(p.y)) * 0.9 * shown;
}"""
const BESIDE := Vector2(-0.95, 0.30)          # how far the camera goes to her left, and up, to see past her hat

static var now: Angling         # the one she's sitting at
var main: Node
var water := "lake"            # see Fishing.WATERS
var doing := ""                # "", ready, cast, fly, wait, touch, bite, lead, lift, look, back
var fish := ""                 # which one it is
var held := false              # LMB is down
var lean := 0.0                # how far she leans the rod: 1 to her left, -1 to her right
var near := 0.0                # 0: where it bit, 1: by the jetty
var dart := 1.0                # which way it's swimming, the same way round
var _t := 0.0
var _long := 1.0
var _turn := 0.0
var _side := 0.0
var _since := 0.0              # since it turned
var _idle := 0.0
var _rod: MeshInstance3D
var _ball: Node3D
var _line: MeshInstance3D
var _rings: MeshInstance3D
var spare: Node3D              # the rod on the stand, which is the one she takes
var _spot: MeshInstance3D      # where the ball would land
var _arrows: MeshInstance3D    # which way the fish is swimming
var _beside := 0.0
var _shoal: Node3D             # what the fish is in, while it's hers to look at
var _seen: MeshInstance3D
var _drop: MeshInstance3D
var _to := Vector3.ZERO
var _bit := Vector3.ZERO
var _way := REST
var _pull := Vector3.ZERO
var _cam: Camera3D
var _ui: CanvasLayer
var _hidden: Array[CanvasLayer] = []
var _zoomed := 0.0


func _ready() -> void:
	_ball = Node3D.new()
	_ball.top_level = true
	_ball.visible = false
	add_child(_ball)
	var glass := MeshInstance3D.new()
	glass.mesh = SphereMesh.new()
	glass.mesh.radius = 0.055
	glass.mesh.height = 0.11
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(0.86, 0.96, 1.0, 0.85)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.roughness = 0.05
	clear.emission_enabled = true
	clear.emission = Color("ffe6b0")
	clear.emission_energy_multiplier = 0.55
	glass.material_override = clear
	_ball.add_child(glass)
	_ball.add_child(Palette.plain_cyl(0.057, 0.057, 0.014, Color("d9a441"), Vector3.ZERO))
	_ball.add_child(Palette.plain_cyl(0.012, 0.016, 0.035, Color("d9a441"), Vector3(0, 0.062, 0)))
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	_line.top_level = true
	_line.material_override = _made_of(THREAD)
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_rings = MeshInstance3D.new()
	_rings.mesh = PlaneMesh.new()
	_rings.mesh.size = Vector2(3.0, 3.0)
	_rings.top_level = true
	_rings.material_override = _made_of(RINGS)
	_rings.visible = false
	add_child(_rings)
	_spot = _mark(SPOT, Vector2(1.7, 1.7))
	_arrows = _mark(ARROWS, Vector2(1.5, 0.75))
	set_process(false)


func _mark(code: String, size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PlaneMesh.new()
	mi.mesh.size = size
	mi.top_level = true
	mi.material_override = _made_of(code)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


static func _made_of(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shade.of(code)
	return m


## A rod, along +Y from where it's held: thick in the hand and thin at the tip.
static func rod() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 26
	for i in rows + 1:
		var y := lerpf(-0.26, LONG, i / float(rows))
		var r := 0.017 if y < 0.16 else lerpf(0.012, 0.0035, y / LONG)
		for k in 9:
			var a := TAU * k / 8.0
			st.set_uv(Vector2(k / 8.0, y))
			st.set_normal(Vector3(cos(a), 0, sin(a)))
			st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
	for i in rows:
		for k in 8:
			var a := i * 9 + k
			for v: int in [a, a + 9, a + 1, a + 1, a + 9, a + 10]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _made_of(ROD)
	mi.set_instance_shader_parameter("tall", LONG)
	return mi


func busy() -> bool:
	return doing != ""


func hint() -> String:
	match doing:
		"ready":
			return "LMB  Cast   ·   R  Let them come by themselves: %s   ·   E  Get up" % ("on" if Fishing.by_itself else "off")
		"wait":
			return "Wait for the ball to go under   ·   RMB  Draw it in   ·   E  Get up"
		"touch", "bite":
			return "" if Fishing.by_itself else "Something's curious. Hold LMB and bring it closer"
		"lead":
			if Fishing.by_itself:
				return ""
			return "Hold LMB and bring it closer" if not held else "It's swimming %s. Move the mouse %s, and it comes sooner" % (["left", "left"] if dart > 0.0 else ["right", "right"])
	return ""


func use() -> void:
	if busy():
		return
	var player: CharacterBody3D = main.player
	if player.first_person:
		player.set_first_person(false)
	player.rest("sit", global_position, global_rotation.y + PI, to_global(SEAT))
	player._rise = global_basis * Vector3(-0.9, 0, 0.35)
	var see := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	see.tween_property(player._yaw, "rotation:y", player._yaw.rotation.y + wrapf(global_rotation.y + PI + 0.30 - player._yaw.global_rotation.y, -PI, PI), 0.9)
	see.tween_property(player._pitch, "rotation:x", -0.30, 0.9)
	_zoomed = player._zoom
	player._zoom = minf(player._zoom, 2.9)
	doing = "ready"
	now = self
	_t = 0.0
	_way = REST
	lean = 0.0
	main.get_node("SpellWheel")._put_away_thought()
	_rod = rod()
	if spare:
		spare.visible = false
	_rod.transform = player._wand.transform
	_rod.scale = Vector3.ONE
	player._hand.add_child(_rod)
	_ball.visible = true
	_ball.global_position = to_global(Vector3(0, 0.6, 1.4))
	Sound.play("pick", -14.0)
	set_process(true)


## Puts everything away; she's on her feet already, or about to be.
func end() -> void:
	if not busy():
		return
	if _cam:
		_shut()
	doing = ""
	now = null
	held = false
	var player: CharacterBody3D = main.player
	player._zoom = _zoomed
	player._spell.work = []
	player._spell.work_left = []
	_rod.queue_free()
	if spare:
		spare.visible = true
	_rod = null
	_let_go()
	_ball.visible = false
	_rings.visible = false
	_spot.visible = false
	_arrows.visible = false
	_beside = 0.0
	player.camera.h_offset = 0.0
	player.camera.v_offset = 0.0
	(_line.mesh as ImmediateMesh).clear_surfaces()
	set_process(false)
	if player.resting != "":
		player.stand_up()


func _exit_tree() -> void:
	end()


func _input(event: InputEvent) -> void:
	if not busy():
		return
	if doing == "look":
		if event.is_action_pressed("release_mouse"):
			get_viewport().set_input_as_handled()
			choose("back")
		return
	if main.player.controls_locked or main.build.menu_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		held = false
		return
	if event is InputEventMouseMotion and held and doing in ["bite", "lead"]:
		lean = clampf(lean - event.relative.x * 0.006, -1.0, 1.0)
	elif event.is_action_pressed("place"):
		_press()
	elif event.is_action_released("place"):
		held = false
	elif event.is_action_pressed("remove"):
		if doing in ["wait", "touch", "bite", "lead"]:
			_draw_in()
	elif event.is_action_pressed("rotate_build"):
		Fishing.by_itself = not Fishing.by_itself
	elif event.is_action_pressed("interact") and not event.is_echo():
		end()
	else:
		return
	get_viewport().set_input_as_handled()


func _press() -> void:
	held = true
	if doing == "ready" and _t > 0.7:
		cast(_aimed())
	elif doing in ["touch", "bite"]:
		_begin_lead()


## Where she's looking, on the water.
func _aimed() -> Vector3:
	var cam: Camera3D = main.player.camera
	var way := -cam.global_basis.z
	var from := cam.get_camera_transform().origin
	return from + way * ((Island.SEA_LEVEL - from.y) / way.y) if way.y < -0.03 else from + way * 30.0


## Where the ball comes down when it's thrown toward `at`: as far as the line goes, and never behind her.
func _lands(at: Vector3) -> Vector3:
	var p := to_local(at)
	var a := clampf(atan2(p.x, p.z), -1.05, 1.05)
	var far := clampf(Vector2(p.x, p.z).length(), NEAREST, FURTHEST)
	var to := to_global(Vector3(sin(a) * far, 0, cos(a) * far))
	while far > NEAREST and Island.height(to.x, to.z) > Island.SEA_LEVEL - 0.8:       # not onto the other bank
		far -= 0.5
		to = to_global(Vector3(sin(a) * far, 0, cos(a) * far))
	to.y = Island.SEA_LEVEL
	return to


func cast(at: Vector3) -> void:
	_to = _lands(at)
	lean = 0.0
	_go("cast")
	Sound.play("whoosh", -16.0)


func _go(what: String) -> void:
	doing = what
	_t = 0.0


func _wait() -> void:
	_let_go()
	_go("wait")
	_long = randf_range(WAITS[0], WAITS[1])


func _begin_lead() -> void:
	_go("lead")
	near = 0.0
	_idle = 0.0
	_turn = 0.0
	_since = 0.0
	_side = 0.0
	_bit = _to
	Sound.at("splash", _to, -20.0)


func _draw_in() -> void:
	_let_go()
	_go("ready")
	_rings.visible = false
	Sound.play("whoosh", -22.0)


func _swim_on() -> void:
	main.build.say("It had a look, and swam on. There'll be another")
	_wait()


## The one that comes, out in the water already.
func _come() -> void:
	fish = Fishing.who_comes(water, Town.hour(), Weather.amount("rain") > 0.3, randf())
	_shoal = Node3D.new()
	_shoal.top_level = true
	add_child(_shoal)
	_seen = FishKit.fish(fish, 1.0)
	_shoal.add_child(_seen)
	for k in int(Fishing.KINDS[fish].get("group", 1)) - 1:                  # the others, that wait for it
		var other := FishKit.fish(fish, 1.0)
		other.scale = Vector3.ONE * (0.86 - 0.08 * k)
		other.position = Vector3(0.75 + 0.35 * k, -0.22 - 0.10 * k, 0.8 if k == 0 else -0.7)
		_seen.add_child(other)
	_shoal.global_position = _to + Vector3(0, -0.9, 0) + global_basis * Vector3(3.2 * dart, 0, 1.6)


func _let_go() -> void:
	if _shoal:
		_shoal.queue_free()
	_shoal = null
	_seen = null
	_drop = null


func _splash(at: Vector3, glow: float) -> void:
	_rings.visible = true
	_rings.global_position = Vector3(at.x, Island.SEA_LEVEL + 0.03, at.z)
	_rings.set_instance_shader_parameter("glow", glow)
	var spread := create_tween()
	spread.tween_method(func(k: float): _rings.set_instance_shader_parameter("age", k), 0.0, 1.45, 1.7)


func _swim(to: Vector3, delta: float, pace: float) -> void:
	var was := _shoal.global_position
	_shoal.global_position = was.lerp(to, 1.0 - exp(-pace * delta))
	var way := _shoal.global_position - was
	if way.length() > 0.0005:
		_seen.rotation.y = lerp_angle(_seen.rotation.y, FishKit.heading(way), 1.0 - exp(-6.0 * delta))


# ---- what happens ----

func _process(delta: float) -> void:
	var player: CharacterBody3D = main.player
	if player.resting == "":
		end()
		return
	_t += delta
	var want := REST
	var pull := Vector3.ZERO
	var bob := 0.025 * sin(_t * 2.1)
	match doing:
		"ready":
			_ball.global_position = _ball.global_position.lerp(_tip() + Vector3(0.02 * sin(_t * 1.7), -0.62, 0), 1.0 - exp(-7.0 * delta))
			if Fishing.by_itself and _t > 2.2:
				cast(to_global(Vector3(randf_range(-3.0, 3.0), 0, randf_range(6.0, 9.0))))
		"cast":
			want = Vector3(-0.12, 1.0, -0.42) if _t < 0.42 else Vector3(-0.05, 0.20, 1.0)
			pull = Vector3(0, 0, 0.35) if _t < 0.42 else Vector3(0, 0, -0.30)
			_ball.global_position = _ball.global_position.lerp(_tip() + Vector3(0, -0.35, 0), 1.0 - exp(-14.0 * delta))
			if _t > 0.58:
				_bit = _ball.global_position
				_go("fly")
		"fly":
			want = Vector3(-0.05, 0.30, 1.0)
			var k := minf(_t / 0.75, 1.0)
			_ball.global_position = _bit.lerp(_to, k) + Vector3(0, 1.6 * sin(PI * k), 0)
			if k >= 1.0:
				_splash(_to, 0.0)
				Sound.at("drip", _to, -6.0)
				_wait()
		"wait":
			_ball.global_position = _to + Vector3(0, bob, 0)
			if _shoal == null and _t > _long - 3.2:
				dart = [-1.0, 1.0].pick_random()
				_come()
			if _shoal:
				var a := (_t - _long) * 1.5
				_swim(_to + Vector3(cos(a) * 0.8, -0.30, sin(a) * 0.8), delta, 1.3)
			if _t > _long:
				_go("touch")
				_splash(_to, 0.3)
				Sound.at("drip", _to, -10.0)
		"touch":
			_ball.global_position = _to + Vector3(0, bob - 0.05 * absf(sin(_t * 5.0)), 0)
			_swim(_to + Vector3(0.1, -0.20, 0.05), delta, 2.0)
			if _t > 1.4:
				_go("bite")
				_splash(_to, 1.0)
				Sound.at("bubble", _to, -8.0)
		"bite":
			_ball.global_position = _to + Vector3(0.05 * sin(_t * 9.0), -0.16, 0.05 * cos(_t * 7.0))
			_swim(_to + Vector3(0.12 * sin(_t * 3.0), -0.20, 0.1), delta, 3.0)
			pull = global_basis.z * 0.25 - Vector3(0, 0.12, 0)
			if (Fishing.by_itself and _t > 1.0) or held:
				_begin_lead()
			elif _t > PATIENCE:
				_swim_on()
		"lead":
			want = Vector3(-0.10 + 0.55 * lean, 0.80, 0.62)
			pull = _lead(delta)
		"lift", "look", "back":
			want = Vector3(-0.95, 0.10, 0.30)
			_ball.global_position = _ball.global_position.lerp(_tip() + Vector3(0, -0.5, 0), 1.0 - exp(-6.0 * delta))
			_show(delta)
	if not busy():
		return
	_way = _way.lerp(want.normalized(), 1.0 - exp(-(13.0 if doing in ["cast", "fly"] else 5.0) * delta)).normalized()
	_pull = _pull.lerp(pull, 1.0 - exp(-7.0 * delta))
	_rod.set_instance_shader_parameter("pull", _rod.global_basis.inverse() * _pull)
	if _t > 0.0 and (doing != "ready" or _t > 0.45 or not player._spell.work.is_empty()):
		var way := global_basis * _way
		player._spell.work = [to_global(HAND), way, true]
		player._spell.work_left = [to_global(HAND + Vector3(0.05, -0.02, 0.0)) - way * 0.17, global_basis * Vector3(-0.65, 0.1, 0.75).normalized()]
	_draw_line()
	_show_marks(delta)


## The light on the water, and the camera beside her shoulder while there's a fish to see.
func _show_marks(delta: float) -> void:
	var player: CharacterBody3D = main.player
	var aiming: bool = doing == "ready" and _t > 0.7 and not Fishing.by_itself and not player.controls_locked
	_spot.visible = aiming
	if aiming:
		_spot.global_position = _lands(_aimed()) + Vector3(0, 0.05, 0)
		_spot.set_instance_shader_parameter("shown", smoothstep(0.7, 1.2, _t))
	var leading := doing == "lead" and not Fishing.by_itself
	_arrows.visible = leading
	if leading:
		var at := _shoal.global_position + global_basis.x * dart * 1.35
		_arrows.global_position = Vector3(at.x, Island.SEA_LEVEL + 0.05, at.z)
		_arrows.global_rotation = Vector3(0, global_rotation.y + (0.0 if dart > 0.0 else PI), 0)
		_arrows.set_instance_shader_parameter("shown", smoothstep(0.0, 0.35, _since))
		_arrows.set_instance_shader_parameter("right", smoothstep(0.0, 0.3, lean * dart) if held else 0.0)
	_beside = lerpf(_beside, float(not player.first_person), 1.0 - exp(-2.2 * delta))
	player.camera.h_offset = BESIDE.x * _beside
	player.camera.v_offset = BESIDE.y * _beside
	if doing == "lead" and held and not player.first_person:      # the fish stays in sight, above the words and beside her
		var way: Vector3 = _shoal.global_position - player.camera.get_camera_transform().origin
		var k := 1.0 - exp(-1.8 * delta)
		player._yaw.rotation.y = lerp_angle(player._yaw.rotation.y, atan2(-way.x, -way.z) - 0.10, k)
		player._pitch.rotation.x = lerpf(player._pitch.rotation.x, maxf(atan2(way.y, Vector2(way.x, way.z).length()) - 0.10, -0.8), k)


## It swims this way and that, and comes along sooner when the rod leans the same way. It never gets away for good.
func _lead(delta: float) -> Vector3:
	_turn -= delta
	_since += delta
	if _turn <= 0.0:
		_since = 0.0
		_turn = randf_range(2.2, 3.6)
		dart = -dart
	if Fishing.by_itself:
		held = true
		lean = move_toward(lean, dart * 0.8, delta * 1.2)
	_side = lerpf(_side, dart, 1.0 - exp(-1.5 * delta))
	if held:
		_idle = 0.0
		near += delta / 6.5 * lerpf(0.35, 1.0, clampf(0.5 + lean * dart * 1.7, 0.0, 1.0))
	else:
		_idle += delta
		near = maxf(near - delta * 0.05, 0.0)
	if near >= 1.0:
		_lift()
		return _pull
	if _idle > PATIENCE:
		_swim_on()
		return Vector3.ZERO
	var at := _bit.lerp(to_global(Vector3(0, 0, 2.6)), near) + global_basis.x * _side * 1.6 * (1.0 - near * 0.7)
	at.y = Island.SEA_LEVEL
	_swim(at + Vector3(0, -0.20 + 0.07 * sin(_t * 3.0), 0), delta, 4.0)
	_ball.global_position = _ball.global_position.lerp(_shoal.global_position + Vector3(0, 0.17, 0), 1.0 - exp(-12.0 * delta))
	if _t > 1.2:
		_t = 0.0
		_splash(_shoal.global_position, 0.5)
		Sound.at("swim_%d" % (randi() % 3), _shoal.global_position, -14.0)
	var way := (_ball.global_position - _tip()).normalized()
	return way * (0.75 if held else 0.25)


## Up out of the water, in a ball of it.
func _lift() -> void:
	_go("lift")
	held = false
	_bit = _shoal.global_position
	if Fishing.KINDS[fish].has("group"):
		for other in _seen.get_children():
			other.queue_free()
	_drop = MeshInstance3D.new()
	_drop.mesh = SphereMesh.new()
	_drop.mesh.radius = 0.5
	_drop.mesh.height = 1.0
	_drop.material_override = _made_of(DROP)
	_drop.scale = Vector3.ONE * 0.05
	_shoal.add_child(_drop)
	_splash(_bit, 1.0)
	Sound.at("splash", _bit, -10.0)
	Sound.play("spell", -12.0)


func _show(delta: float) -> void:
	var wide: float = Fishing.KINDS[fish].long * 1.62
	if doing == "back":
		var k := smoothstep(0.0, 1.0, minf(_t / 1.1, 1.0))
		_shoal.global_position = to_global(HELD_AT).lerp(_to, k) + Vector3(0, 0.5 * sin(PI * k), 0)
		if k >= 1.0:
			_splash(_to, 0.6)
			Sound.at("splash", _to, -14.0)
			_draw_in()
		return
	_seen.position = -_seen.basis.x * 0.155     # its middle, and not its shoulders
	_drop.scale = _drop.scale.lerp(Vector3.ONE * wide, 1.0 - exp(-4.0 * delta))
	if doing == "lift":
		var k := smoothstep(0.0, 1.0, minf(_t / 1.3, 1.0))
		_shoal.global_position = _bit.lerp(to_global(HELD_AT), k) + Vector3(0, 0.25 * sin(PI * k), 0)
		_seen.rotation.y = lerp_angle(_seen.rotation.y, FishKit.heading(global_basis.x), 1.0 - exp(-4.0 * delta))
		if k >= 1.0:
			_look()
		return
	_shoal.global_position = to_global(HELD_AT) + Vector3(0, 0.02 * sin(_t * 1.6), 0)
	_seen.rotation.y = FishKit.heading(global_basis.x) + 0.35 * sin(_t * 0.7)
	if Fishing.KINDS[fish].has("puffs"):
		var full := 1.0 + 0.24 * smoothstep(0.4, 1.0, sin(_t * 1.1 - 0.6))
		_seen.scale = Vector3(1.0 + (full - 1.0) * 0.4, full, full) * float(Fishing.KINDS[fish].long)


# ---- looking at it ----

func _look() -> void:
	_go("look")
	var first := not Fishing.met.has(fish)
	Fishing.meet(fish)
	var player: CharacterBody3D = main.player
	player.controls_locked = true
	player.wardrobe.face.mood = "smile"
	Cutscene.melt(get_tree())
	_cam = Camera3D.new()
	_cam.fov = 44.0
	add_child(_cam)
	_cam.position = Vector3(-1.15, 1.42, -0.62)
	_cam.look_at(to_global(HELD_AT + Vector3(0.10, -0.20, 0)))
	_cam.make_current()
	_hidden = TalkCamera.hide_layers(main, null)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("found" if first else "ding", -10.0)
	_ask(first)


func _ask(first: bool) -> void:
	var about: Dictionary = Fishing.KINDS[fish]
	_ui = CanvasLayer.new()
	_ui.layer = 4
	add_child(_ui)
	var foot := MarginContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foot.add_theme_constant_override("margin_bottom", 34)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(foot)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(20.0))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.custom_minimum_size.x = 620
	foot.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	card.add_child(box)
	var head := UiKit.heading(about.name, 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var note := UiKit.label("You haven't met one of these before. It's in your journal now, under Creatures" if first else about.when, 15, UiKit.GOLD_DEEP)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var words := UiKit.label(about.about, 18)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(words)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var field := LineEdit.new()
	field.max_length = 16
	field.text = Fishing.NAMES.pick_random()
	field.custom_minimum_size.x = 170
	field.text_submitted.connect(func(text: String): choose("keep", text))
	row.add_child(field)
	for way: Array in [["keep", "Keep it"], ["go", "Let it go"]] + ([["cook", "For the kitchen"]] if about.has("plain") else []):
		var b := Button.new()
		b.text = way[1]
		b.custom_minimum_size.x = 120
		b.pressed.connect(func(): choose(way[0], field.text))
		row.add_child(b)


func choose(what: String, called := "") -> void:
	if doing != "look":
		return
	var about: Dictionary = Fishing.KINDS[fish]
	var name_ := called.strip_edges() if called.strip_edges() != "" else String(about.name)
	_shut()
	match what:
		"keep":
			Fishing.keep(fish, called)
			main.build.say("%s lives with you now, %s" % [name_, "at home" if not Fishing.ponds().is_empty() else "and waits by the Boathouse jetty. Build a Fish Pond or an Aquarium (Tab, Decor) to have it at home"])
		"cook":
			Fishing.to_kitchen(fish)
			main.build.say("Into the basket. Any wood stove will fry it for you")
			main.player._light._burst(to_global(HELD_AT), Color("cfeaff"), 18, 0.2, 0.7, Vector3(0, -0.3, 0), 0.06)
			_draw_in()
			return
		_:
			main.build.say("Off it goes, with a flick of its tail")
	_go("back")


func _shut() -> void:
	Cutscene.melt(get_tree())
	_ui.queue_free()
	_cam.queue_free()
	_ui = null
	_cam = null
	var player: CharacterBody3D = main.player
	player.wardrobe.face.mood = ""
	TalkCamera.show_layers(_hidden)
	player.controls_locked = false
	player.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---- the line ----

func _tip() -> Vector3:
	return _rod.global_transform * Vector3(0, LONG, 0) + _pull


func _draw_line() -> void:
	var mesh: ImmediateMesh = _line.mesh
	mesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_line.global_transform = Transform3D()
	var a := _tip()
	var b := _ball.global_position + Vector3(0, 0.075, 0)
	var slack := 0.02 if doing in ["lead", "bite", "cast"] else clampf(a.distance_to(b) * 0.10, 0.0, 0.9)
	var full := near if doing in ["lead", "lift"] else 0.0
	_line.set_instance_shader_parameter("full", full)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var many := 22
	for i in many + 1:
		var k := i / float(many)
		var p := a.lerp(b, k) - Vector3(0, slack * 4.0 * k * (1.0 - k), 0)
		if p.y < Island.SEA_LEVEL + 0.01 and doing != "lead":
			p.y = maxf(p.y, minf(b.y, Island.SEA_LEVEL + 0.01))
		var see := cam.global_position - p
		var side := (b - a).cross(see).normalized() * (0.0014 + see.length() * 0.00055 + (0.006 if 1.0 - k <= full else 0.0))
		mesh.surface_set_uv(Vector2(1.0 - k, 0.0))
		mesh.surface_add_vertex(p + side)
		mesh.surface_set_uv(Vector2(1.0 - k, 1.0))
		mesh.surface_add_vertex(p - side)
	mesh.surface_end()
