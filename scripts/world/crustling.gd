class_name Crustling
extends Node3D
## Somebody small and warm who has been cold for so long that it has set round them like stone. It is the
## stone that is fought, never them: sparks crack it, a bubble turns it back, and when it goes they shake
## themselves and are friends from then on ("crust:<id>" in StoryState). Three kinds: pebblers roll, shellbacks
## charge and are only soft underneath, and drips come down on a thread to put lanterns out.

const KINDS := {
	"pebbler": {"name": "Pebbler", "round": 0.42, "takes": 3, "sees": 7.5, "quick": 8.5, "far": 9.0, "aims": 0.75, "dazed": 1.5},
	"shellback": {"name": "Shellback", "round": 1.0, "takes": 3, "sees": 9.0, "quick": 7.0, "far": 15.0, "aims": 1.1, "dazed": 3.4},
	"drip": {"name": "Drip", "round": 0.35, "takes": 2, "sees": 9.0, "quick": 2.4, "far": 0.0, "aims": 0.0, "dazed": 0.0},
}
const THREAD := 4.4          # how high a drip hangs

var kind := "pebbler"
var id := ""
var home := Vector2.ZERO
var lamp := -1               # the lantern a drip has its eye on
var hollow: Hollow
var works: HollowWorks
var soft := false
var state := "asleep"
var cracks := 0
var _shell: Node3D
var _fluff: Node3D
var _turn := Node3D.new()    # what rolls
var _left := 0.0
var _way := Vector2.ZERO
var _gone := 0.0
var _hop := 0.0
var _touch: StaticBody3D
var _thread: MeshInstance3D
var _shake := 0.0
var _wary := 0.0            # it keeps its guard up for a moment after a crack


func _ready() -> void:
	soft = StoryState.has_flag("crust:" + id) or Settings.values.quiet_caves
	add_child(_turn)
	_turn.position.y = _round()
	_shell = _model("crust_" + kind)
	_fluff = _model("fluff_" + kind)
	_shell.position.y = -_round() if kind != "drip" else 0.0
	_fluff.position.y = -_round()
	var big: float = {"pebbler": 0.36, "shellback": 0.72, "drip": 0.30}[kind]
	Fur.grow(_fluff, big * 0.13, 26.0 / big, 16.0 + big * 10.0)
	_touch = StaticBody3D.new()
	_touch.collision_layer = 2
	_touch.collision_mask = 0
	_touch.set_meta("hollow", "crust:" + id)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = _round() * 1.35
	_touch.add_child(shape)
	_turn.add_child(_touch)
	if kind == "drip":
		_thread = Palette.cyl(0.012, 0.012, 1.0, Color("cfe6ea"), Vector3.ZERO)
		add_child(_thread)
	reset()


func _model(what: String) -> Node3D:
	var node := ShopInteriors.furnish((load("res://assets/sites/%s.glb" % what) as PackedScene).instantiate(), Transform3D(), 1, true)
	for body in node.find_children("*", "StaticBody3D", true, false):
		body.queue_free()
	_turn.add_child(node)
	return node


func _round() -> float:
	return KINDS[kind].round


## Back where it was, and asleep.
func reset() -> void:
	soft = soft or StoryState.has_flag("crust:" + id)
	cracks = 0
	state = "soft" if soft else "asleep"
	_shell.visible = not soft
	_fluff.visible = soft
	_turn.rotation = Vector3.ZERO
	_put(home)
	if kind == "drip" and not soft:
		position.y += THREAD
	_hop = randf() * 3.0


func _put(p: Vector2) -> void:
	position = Vector3(p.x, hollow.cave.floor_at(p), p.y)


func middle() -> Vector3:
	return _turn.global_position


## How near its middle a spark has to land.
func reach() -> float:
	return _round() * 1.5 + 0.3


func at() -> Vector2:
	return Vector2(position.x, position.z)


## Whether it is up and about and minds her.
func cross() -> bool:
	return state not in ["asleep", "soft"]


func hint() -> String:
	if soft:
		return "E  Say hello"
	return "LMB  Spark   ·   RMB  Hold for a bubble" if state != "asleep" else "It looks like a stone. It's breathing"


## A spark has hit it.
func struck() -> void:
	if soft:
		return
	if state == "asleep":
		_wake()
		return
	if kind == "shellback" and state != "dazed":
		Sound.at("tap", global_position, -2.0, 0.2)
		_shake = 0.15
		hollow.tell("shellback", "It goes off that back like rain off a roof. It must be softer underneath. If it ran into something…")
		return
	if state == "roll" or _wary > 0.0:
		Sound.at("tap", global_position, -8.0, 0.2)
		return
	crack()


func crack() -> void:
	cracks += 1
	_shake = 0.3
	Sound.at("crack", global_position, -3.0, 0.12)
	hollow.puff(_turn.global_position, Color("9d96a8"), 14)
	_wary = 0.8
	if cracks >= int(KINDS[kind].takes):
		soften()
	elif kind == "pebbler" and state in ["watch", "aim"]:   # that stung: it hops back, and comes again
		state = "watch"
		_left = 0.55
		_step((at() - hollow.her()).normalized() * 0.7)


func soften() -> void:
	soft = true
	state = "soft"
	StoryState.set_flag("crust:" + id)
	_shell.visible = false
	_fluff.visible = true
	_turn.rotation = Vector3.ZERO
	_turn.scale = Vector3.ONE * 0.5
	create_tween().tween_property(_turn, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hollow.puff(_turn.global_position, Color("9d96a8"), 34)
	hollow.puff(_turn.global_position + Vector3(0, 0.3, 0), Color("ffb878"), 16)
	Sound.at("squeak", global_position, -4.0, 0.12)
	works.freed(self)


## E, once they are friends.
func greet() -> void:
	Sound.at("squeak", global_position, -7.0, 0.2)
	hollow.puff(_turn.global_position + Vector3(0, 0.5, 0), Color("ff8fb3"), 8)
	_hop = 0.0


func _wake() -> void:
	state = "wake"
	_left = 0.7
	Sound.at("crack", global_position, -10.0, 0.2)
	hollow.tell("crust", "It isn't a stone. LMB throws a spark: that cracks the crust. Hold RMB for a bubble, and it bounces off")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var her: Vector2 = hollow.her()
	var off := her - at()
	_shake = maxf(_shake - delta, 0.0)
	_wary = maxf(_wary - delta, 0.0)
	_turn.position.x = sin(Time.get_ticks_msec() * 0.09) * 0.06 * float(_shake > 0.0 or state == "aim")
	if soft:
		_play(delta, off)
		return
	if kind == "drip":
		_hang(delta, off)
		return
	_left -= delta
	var k: Dictionary = KINDS[kind]
	match state:
		"asleep":
			_turn.scale = Vector3.ONE * (1.0 + 0.02 * sin(Time.get_ticks_msec() * 0.0016 + home.x))
			if off.length() < float(k.sees) and hollow.fighting():
				_wake()
		"wake":
			_turn.position.y = _round() + absf(sin(_left * 9.0)) * 0.25
			_look(off, delta)
			if _left <= 0.0:
				state = "watch"
				_left = randf_range(0.5, 1.3)
		"watch":
			_look(off, delta)
			_turn.position.y = _round() + absf(sin(Time.get_ticks_msec() * 0.008)) * 0.10
			if off.length() > 3.0:
				_step(off.normalized() * 1.5 * delta)
			if at().distance_to(home) > 17.0 or not hollow.fighting():
				state = "asleep"
				_put(home)
			elif _left <= 0.0 and off.length() < 11.0 and hollow.may_charge():
				state = "aim"
				_left = k.aims
				_way = off.normalized()
				Sound.at("crack", global_position, -14.0, 0.3)
		"aim":
			_look(off, delta * 0.5)
			if _left > 0.3:
				_way = off.normalized()
			if _left <= 0.0:
				state = "roll"
				_gone = 0.0
				Sound.at("roll", global_position, -5.0, 0.1)
		"roll":
			var go: float = float(k.quick) * delta
			_gone += go
			_turn.rotation = Vector3.ZERO
			if kind == "pebbler":
				_turn.basis = Basis(Vector3(_way.y, 0, -_way.x).normalized(), _gone / _round())
			else:
				_turn.rotation.y = atan2(_way.x, _way.y)
				_turn.position.y = _round() + absf(sin(_gone * 2.0)) * 0.12
			var next := at() + _way * go
			var hit: bool = hollow.cave.edge(next) > -_round() or works.obstacle(next, _round())
			if hit:
				Sound.at("land", global_position, -2.0, 0.1)
				hollow.shudder(0.12 if kind == "pebbler" else 0.3)
				_way = -_way
				_daze(float(k.dazed) * (1.0 if kind == "shellback" else 0.8))
				return
			_put(next)
			if off.length() < _round() + 0.55 and hollow.low():
				if hollow.guarded():
					hollow.rang(global_position)
					_way = -off.normalized()
					if kind == "pebbler":
						crack()
						if soft:
							return
					_daze(float(k.dazed) + 0.6 if kind == "pebbler" else 0.5)
					if kind == "shellback":
						state = "watch"
						_left = 1.0
				else:
					hollow.hurt(global_position)
					state = "watch"
					_left = 1.8
			elif _gone > float(k.far):
				state = "watch" if kind == "shellback" else "dazed"
				_left = 1.2
		"dazed":
			var over := 1.0 if kind == "shellback" else 0.0   # on its back, with its belly showing
			_turn.rotation.x = lerpf(_turn.rotation.x, PI * over, 1.0 - exp(-10.0 * delta))
			_turn.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.2
			_turn.position.y = lerpf(_turn.position.y, _round(), 1.0 - exp(-8.0 * delta))
			if _left <= 0.0:
				_turn.rotation = Vector3(0, _turn.rotation.y, 0)
				state = "watch"
				_left = randf_range(0.7, 1.5)


func _daze(seconds: float) -> void:
	state = "dazed"
	_left = seconds
	_turn.rotation = Vector3(0, atan2(_way.x, _way.y), 0)
	_put(hollow.cave.keep_in(at() + _way * 0.5, _round() + 0.1))
	if kind == "shellback":
		hollow.tell("belly", "It's on its back. Now, while the soft side is up!")


func _look(off: Vector2, delta: float) -> void:
	_turn.rotation = Vector3(0, lerp_angle(_turn.rotation.y, atan2(off.x, off.y), 1.0 - exp(-7.0 * delta)), 0)


func _step(by: Vector2) -> void:
	var next := at() + by
	if hollow.cave.edge(next) < -_round() and not works.obstacle(next, _round()):
		_put(next)


## Friends: they hop about near where they live, and look up when she comes.
func _play(delta: float, off: Vector2) -> void:
	_hop += delta
	var near := off.length() < 6.0
	var beat := fmod(_hop, 1.1 if near else 2.6)
	_turn.position.y = _round() + maxf(sin(clampf(beat / 0.45, 0.0, 1.0) * PI), 0.0) * 0.32 * _round() * 1.6
	_turn.scale = _turn.scale.lerp(Vector3(1.0, 1.0 - 0.12 * float(beat > 0.45 and beat < 0.6), 1.0), 1.0 - exp(-14.0 * delta)) if _turn.scale.x > 0.95 else _turn.scale
	if near:
		_look(off, delta)
		if beat < 0.45 and off.length() > 2.2:
			_step(off.normalized() * delta * 2.0)
	elif at().distance_to(home) > 1.5 and beat < 0.45:
		_look(home - at(), delta)
		_step((home - at()).normalized() * delta * 2.0)
	if _thread:
		_thread.visible = false


## A drip: up on its thread till a lantern shines, then down to put it out; the light coming back is what warms it.
func _hang(delta: float, off: Vector2) -> void:
	var top: float = hollow.cave.floor_at(home) + THREAD
	var want := top
	var lit: bool = works.lamp_lit(lamp)
	_left -= delta
	match state:
		"asleep":
			if off.length() < float(KINDS.drip.sees) and lit and hollow.fighting():
				state = "down"
				_left = 0.9
		"down":
			want = hollow.cave.floor_at(home) + 2.9
			if position.y < want + 0.25 and lit and _left < 0.0:
				works.snuff(lamp)
				state = "up"
				_left = 2.0
				hollow.tell("drip", "Something let itself down on a thread and put the lantern out. A spark would light it again")
		"up":
			if lit:   # it has been lit again: down it comes, to see how that's done
				state = "warm"
				_left = 5.0
				crack()
		"warm":
			want = hollow.cave.floor_at(home) + 2.3
			if _left <= 0.0 and not soft:
				state = "down"
				_left = 0.4
	if soft:
		_put(home)
		return
	position.y = lerpf(position.y, want, 1.0 - exp(-2.6 * delta))
	_turn.rotation = Vector3(0, atan2(off.x, off.y), sin(Time.get_ticks_msec() * 0.0016) * 0.08)
	_thread.visible = true
	var long := maxf(top + 1.2 - position.y, 0.1)
	_thread.scale.y = long
	_thread.position = Vector3(0, long / 2.0 + 0.2, 0)
