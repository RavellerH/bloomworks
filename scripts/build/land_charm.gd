class_name LandCharm
extends Node3D
## The charm in her hand while she shapes the land: a ring on the ground that shows how much it takes in,
## and the stroke she's in the middle of. What it does to the ground is in Shaping.

const DOES := {"level": "Level it with where you begin", "raise": "Raise it", "lower": "Lower it", "soften": "Soften it"}
const EVERY := 0.08
const GOLD := Color("ffd56b")
const ROSE := Color("ff8f8f")

var build: Node3D
var way := 0
var size := 1

var _stroke := ""        # what the stroke does, or ""
var _to := 0.0
var _wait := 0.0
var _known := {}
var _began := {}
var _most := {}
var _ring := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.no_depth_test = true
	_ring.mesh = ImmediateMesh.new()
	_ring.material_override = _paint
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Whether this key was meant for it.
func takes(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_material"):
		way = (way + 1) % Shaping.WAYS.size()
		let_go()
		return true
	if event.is_action_pressed("rotate_build"):
		size = (size + 1) % Shaping.SIZES.size()
		_known.clear()
		return true
	if event.is_action_pressed("place") or event.is_action_pressed("remove"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not build.has_aim:
			return true
		var no := why_not()
		if no != "":
			build.say(no)
			return true
		let_go()
		_stroke = "back" if event.is_action_pressed("remove") else Shaping.WAYS[way]
		_to = Island.height(build.aim_point.x, build.aim_point.z)
		_wait = 0.0
		build._cast("place", GOLD)
		return true
	if event.is_action_released("place") or event.is_action_released("remove"):
		let_go()
		return true
	return false


## Ends the stroke, and has it remembered as one thing to undo.
func let_go() -> void:
	if _stroke == "":
		return
	_stroke = ""
	var before := {}
	var after := {}
	for at: Vector2i in _began:
		var now := Island.height(at.x, at.y)
		if absf(now - _began[at]) > 0.004:
			before[at] = _began[at]
			after[at] = now
	if not before.is_empty():
		build.edits.note([["ground", 0, before, after]])
	_known.clear()
	_began.clear()
	_most.clear()


func why_not() -> String:
	var p: Vector3 = build.aim_point
	if absf(p.y - Island.height(p.x, p.z)) > 1.2:
		return "Point it at the ground"
	return Shaping.why_not(Vector2(p.x, p.z))


func hint() -> String:
	if not build.has_aim:
		return "Point it at the ground   ·   Q  Put it away"
	var no := why_not()
	if no != "" and _stroke == "":
		return no
	return "LMB  Hold: %s   ·   T  %s   ·   R  Wider or narrower   ·   RMB  Put it back as it was" % [DOES[Shaping.WAYS[way]], DOES[Shaping.WAYS[(way + 1) % 4]].get_slice(" ", 0) + " instead"]


func _process(delta: float) -> void:
	_ring.visible = build.tool == build.LAND and build.has_aim and absf(build.aim_point.y - Island.height(build.aim_point.x, build.aim_point.z)) < 1.2
	if build.tool != build.LAND:
		return
	if _ring.visible:
		_draw_ring()
	_wait -= delta
	if _stroke == "" or _wait > 0.0 or not build.has_aim:
		return
	_wait = EVERY
	var part := Shaping.patch(get_world_3d().direct_space_state, Vector2(build.aim_point.x, build.aim_point.z), Shaping.SIZES[size], _known)
	Shaping.put(get_tree(), Shaping.shaped(_stroke, part, _to, _began, _most))
	var feet: Vector3 = build.player.global_position
	var floor_here := Island.height(feet.x, feet.z)
	if feet.y < floor_here and feet.y > floor_here - 1.5:   # the ground comes up under her too
		build.player.global_position.y = floor_here + 0.02


func _draw_ring() -> void:
	_paint.albedo_color = Color(GOLD if _stroke != "" or why_not() == "" else ROSE, 0.6)
	var mesh: ImmediateMesh = _ring.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 65:
		var out := Vector2.from_angle(TAU * i / 64.0)
		for r: float in [Shaping.SIZES[size] - 0.07, Shaping.SIZES[size] + 0.07]:
			var p := Vector2(build.aim_point.x, build.aim_point.z) + out * r
			mesh.surface_add_vertex(Vector3(p.x, Island.height(p.x, p.y) + 0.09, p.y))
	mesh.surface_end()
