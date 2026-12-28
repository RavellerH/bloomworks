class_name Invitation
extends Node3D
## The letter with a key in it, before she reads it: how warm it is, and who is airing a bed. Nobody's face is
## shown, and nobody says who sent the key.

const STOOD := Vector3(4.2, 0.1, 9.6)      # at Cloudmere, from the middle of the court
const PAPER := Color("f6e8cc")
const WARM := Color("ffb860")

var player: CharacterBody3D
var scene: Cutscene
var _letter := Node3D.new()
var _key := Node3D.new()
var _light := OmniLight3D.new()
var _window := OmniLight3D.new()
var _holds: Array[Node3D] = []            # her hands, or somebody else's
var _lift := 0.0                           # how far the key is out of its envelope


func _ready() -> void:
	add_child(_letter)
	_letter.add_child(Palette.plain_box(Vector3(0.19, 0.008, 0.13), PAPER))
	for side in [-1.0, 1.0]:
		var fold := Palette.plain_box(Vector3(0.115, 0.003, 0.004), PAPER.darkened(0.28), Vector3(side * 0.046, 0.005, 0.022))
		fold.rotation.y = side * 0.62
		_letter.add_child(fold)
	_letter.add_child(Palette.plain_cyl(0.015, 0.016, 0.006, Color("a8455a"), Vector3(0, 0.007, -0.006)))
	add_child(_key)
	var gold := Color("f0c060")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 30:                          # a crescent moon for a handle, open away from the stem
		var a := PI + 0.62 + (TAU - 1.24) * k / 30.0
		var b := PI + 0.62 + (TAU - 1.24) * (k + 1) / 30.0
		TownKit.tube(st, Vector3(cos(a), 0, sin(a)) * 0.019, Vector3(cos(b), 0, sin(b)) * 0.019, 0.0012 + 0.0045 * sin(PI * k / 30.0), 0.0012 + 0.0045 * sin(PI * (k + 1) / 30.0), gold, 8)
	var bow := MeshInstance3D.new()
	bow.mesh = st.commit()
	bow.material_override = Palette.toon(gold, 1.0, true)
	bow.position.x = -0.045
	_key.add_child(bow)
	var stem := Palette.plain_cyl(0.0042, 0.0042, 0.075, gold, Vector3(0.012, 0, 0), true)
	stem.rotation.z = PI / 2
	_key.add_child(stem)
	for x in [0.034, 0.046]:
		_key.add_child(Palette.plain_box(Vector3(0.006, 0.005, 0.018), gold, Vector3(x, 0, 0.010), true))
	_light.light_color = WARM
	_light.omni_range = 1.5
	_light.light_energy = 0.0
	add_child(_light)
	_window.light_color = WARM
	_window.omni_range = 9.0
	_window.light_energy = 0.0
	add_child(_window)
	process_priority = 10
	visible = false
	set_process(false)


func _process(_delta: float) -> void:
	var a := _holds[0].global_position
	var b := _holds[1].global_position
	var out := (b - a).slide(Vector3.UP).cross(Vector3.UP).normalized()
	if out.z < 0.0:                       # both of them stand looking south
		out = -out
	var middle := (a + b) * 0.5 + Vector3(0, 0.022, 0)
	_letter.global_transform = Transform3D(Basis.looking_at(out, Vector3.UP) * Basis(Vector3.RIGHT, 0.12), middle)
	_key.global_transform = Transform3D(Basis.looking_at(out, Vector3.UP) * Basis(Vector3.RIGHT, 0.12 + 1.35 * _lift), middle + Vector3(0, 0.005 + _lift * 0.09 + sin(Time.get_ticks_msec() * 0.002) * 0.004 * _lift, 0))
	_light.global_position = middle + Vector3(0, 0.16, 0) + out * 0.16


func _hold(who: Node3D) -> void:
	for hand in _holds:
		hand.queue_free()
	_holds.clear()
	var bones: Skeleton3D = who.find_child("GeneralSkeleton", true, false)
	for side: String in ["RightMiddleProximal", "LeftMiddleProximal"]:
		var hold := BoneAttachment3D.new()
		bones.add_child(hold)
		hold.bone_name = side
		_holds.append(hold)


func play() -> void:
	var c := Cloudmere.AT
	var here := c + STOOD
	player.stand_up()
	player.global_position = here
	player.velocity = Vector3.ZERO
	player._model.rotation.y = PI
	player._yaw.rotation.y = PI
	player.strike("grace/letter")
	_hold(player)
	visible = true
	_key.visible = false
	set_process(true)
	var hands := here + Vector3(0, 0.98, 0.26)
	var inn: Array = Town.door("inn")
	var out: Vector3 = inn[1]
	var side := Vector3(out.z, 0, -out.x)
	var door: Vector3 = inn[0]
	_window.global_position = door + out * 1.0 + Vector3(0, 3.6, 0)
	scene.kept = "The letter with a key in it"
	scene.keep_at = 1
	scene.score = "none"
	scene.play([
		{"from": hands + Vector3(0.42, 0.42, 0.62), "to": hands + Vector3(0.24, 0.34, 0.50), "look": hands, "time": 6.0, "fov": 34.0,
			"text": "It had come in the night. There was no stamp on it, and nobody had seen who brought it.", "at": 1.2, "act": func(): _shine(0.10, 3.0)},
		{"from": hands + Vector3(-0.34, 0.34, 0.52), "to": hands + Vector3(-0.16, 0.26, 0.38), "look": hands + Vector3(0, 0.05, 0), "time": 7.0, "fov": 30.0,
			"text": "There was a key in it, and the key was warm. Like a cup that somebody has only just put down.", "at": 0.5, "act": func():
				_key.visible = true
				Sound.play("note", -14.0, 0.8)
				create_tween().tween_property(self, "_lift", 1.0, 2.6).set_trans(Tween.TRANS_SINE)
				_shine(0.22, 2.6)},
		{"from": door + out * 26.0 + side * 9.0 + Vector3(0, 15.0, 0), "to": door + out * 13.0 + side * 4.0 + Vector3(0, 6.5, 0), "look": door + Vector3(0, 3.0, 0), "time": 7.5, "fov": 46.0,
			"text": "A long way under the clouds, in a small town called Moonwell, somebody was airing a bed.", "at": 0.0, "act": func():
				Night.hush(true, get_tree())
				create_tween().tween_property(_window, "light_energy", 3.0, 2.4).set_trans(Tween.TRANS_SINE)},
		{"from": here + Vector3(1.3, 1.75, -2.5), "to": here + Vector3(1.6, 2.3, -4.2), "look": here + Vector3(-0.2, 1.1, 4.0), "time": 7.0, "fov": 50.0,
			"text": StoryState.address("You turned it over. On the back, in a careful hand, it said: “Please come{, name}.”"), "at": 0.0, "act": func():
				Night.hush(false, get_tree())
				_window.light_energy = 0.0},
	])
	scene.ended.connect(_over, CONNECT_ONE_SHOT)


func _shine(how: float, time: float) -> void:
	create_tween().tween_property(_light, "light_energy", how, time).set_trans(Tween.TRANS_SINE)


func _over() -> void:
	player.strike("")
	for hand in _holds:
		hand.queue_free()
	queue_free()
