class_name WeatherView
extends Node3D
## Shows the weather round the camera: rain, snow where it is cold, blown sand in the desert, petals
## on the wind, rings where drops land and a wet shine on the ground. What stands between the ground
## and the sky is felt out with a few rays a frame, so it stays dry under every roof.

const FALLING := preload("res://scripts/world/falling.gdshader")
const SPLASH := preload("res://scripts/world/splash.gdshader")
const CELLS := 48
const CELL := 0.5
const RAYS := 72             # a frame, only while something is falling
const UP := 16.0
const DOWN := 16.0
const SOAK := 25.0           # seconds of rain until the ground shines
const DRY := 60.0

var player: CharacterBody3D

var _falls := {}             # name -> MeshInstance
var _roofs := PackedFloat32Array()
var _known: Array[Vector2i] = []
var _image: Image
var _texture: ImageTexture
var _next := 0
var _wet := 0.0
var _cold := 0.0
var _dry_land := 0.0
var _look := 0.0


func _ready() -> void:
	_roofs.resize(CELLS * CELLS)
	_roofs.fill(-1000.0)
	_known.resize(CELLS * CELLS)
	_known.fill(Vector2i(1 << 20, 0))
	_image = Image.create_from_data(CELLS, CELLS, false, Image.FORMAT_RF, _roofs.to_byte_array())
	_texture = ImageTexture.create_from_image(_image)
	_fall("rain", 2600, {"hole": 1.0, "size": Vector2(0.014, 0.62), "tint": Color(0.90, 0.96, 1.0, 0.62), "tint_b": Color(0.76, 0.87, 1.0, 0.42)})
	_fall("far_rain", 2600, {"sheltered": false, "box": Vector3(76, 34, 76), "hole": 12.0, "size": Vector2(0.045, 1.9), "drift": Vector3(-0.8, -17.0, 0.4), "tint": Color(0.90, 0.96, 1.0, 0.36), "tint_b": Color(0.80, 0.89, 1.0, 0.22)})
	_fall("snow", 2000, {"flake": true, "hole": 0.8, "size": Vector2(0.06, 0.06), "drift": Vector3(-0.5, -1.25, 0.35), "sway": 0.5, "tint": Color(1, 1, 1, 0.95), "tint_b": Color(0.92, 0.96, 1.0, 0.8)})
	_fall("far_snow", 2000, {"sheltered": false, "flake": true, "box": Vector3(76, 34, 76), "hole": 12.0, "size": Vector2(0.17, 0.17), "drift": Vector3(-0.9, -1.7, 0.6), "sway": 0.8, "tint": Color(1, 1, 1, 0.75), "tint_b": Color(1, 1, 1, 0.5)})
	_fall("petals", 170, {"hole": 1.2, "petal": true, "size": Vector2(0.085, 0.12), "drift": Vector3(2.3, -0.42, 0.9), "sway": 0.7, "tint": Color("ffc4dc"), "tint_b": Color("fff0f4")})
	_fall("season", 340, {"hole": 1.0, "petal": true, "size": Vector2(0.095, 0.13), "drift": Vector3(0.7, -0.62, 0.35), "sway": 0.8})
	_fall("sand", 700, {"size": Vector2(0.010, 0.42), "drift": Vector3(9.0, -0.35, 3.0), "sway": 0.3, "tint": Color(1.0, 0.87, 0.62, 0.5), "tint_b": Color(0.95, 0.78, 0.52, 0.3)})
	var rings := _sheet(SPLASH, 260)
	rings.material_override.set_shader_parameter("roofs", _texture)
	_falls["splash"] = rings


func _fall(what: String, count: int, settings: Dictionary) -> void:
	var sheet := _sheet(FALLING, count)
	sheet.material_override.set_shader_parameter("roofs", _texture)
	for key: String in settings:
		sheet.material_override.set_shader_parameter(key, settings[key])
	_falls[what] = sheet


func _sheet(shader: Shader, count: int) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = shader
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	node.visible = false
	add_child(node)
	return node


func _show(what: String, amount: float) -> void:
	_falls[what].visible = amount > 0.01
	if amount > 0.01:
		_falls[what].material_override.set_shader_parameter("amount", amount)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		var land := Biomes.weights(eye.x, eye.z)
		_cold = maxf(smoothstep(0.25, 0.6, land.get("frost", 0.0)), smoothstep(70.0, 90.0, eye.y) * smoothstep(-150.0, -200.0, eye.z))
		_dry_land = smoothstep(0.3, 0.6, land.get("desert", 0.0))
	var rain := Weather.amount("rain")
	var wind := Weather.amount("petals")
	if Cloudmere.up(eye):   # over all of it
		rain = 0.0
		_cold = 0.0
	var warm := (1.0 - _cold) * (1.0 - _dry_land)
	_show("rain", rain * warm)
	_show("far_rain", rain * warm)
	_show("splash", rain * warm)
	_show("snow", maxf(rain, Weather.amount("cloud") * 0.45) * _cold)
	_show("far_snow", maxf(rain, Weather.amount("cloud") * 0.45) * _cold)
	_show("petals", wind * warm)
	var season: Dictionary = Season.about()
	var near := smoothstep(150.0, 90.0, Vector2(eye.x, eye.z).distance_to(Vector2(0, -80)))
	var drifting: float = season.much * near * warm * (1.0 - rain) * (1.0 - wind)
	if drifting > 0.01:
		var sheet: ShaderMaterial = _falls.season.material_override
		sheet.set_shader_parameter("tint", season.falls[0])
		sheet.set_shader_parameter("tint_b", season.falls[1])
		sheet.set_shader_parameter("flake", Season.now() == "stars")
		sheet.set_shader_parameter("petal", Season.now() != "stars")
	_show("season", drifting)
	_show("sand", maxf(rain, wind) * _dry_land)
	_wet = move_toward(_wet, rain * warm, delta / (SOAK if rain > 0.0 else DRY))
	RenderingServer.global_shader_parameter_set("wet", _wet)
	if maxf(maxf(maxf(rain, wind), drifting), Weather.amount("cloud") * _cold) > 0.01:
		_feel(eye)


## Looks up what is under the sky in the next few squares, those the camera has just come to first.
func _feel(eye: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var corner := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL)) - Vector2i(CELLS, CELLS) / 2
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var left := RAYS
	for pass_no in 2:
		for i in CELLS * CELLS:
			if left == 0:
				break
			var k := (_next + i) % (CELLS * CELLS)
			var here := Vector2i(k % CELLS, k / CELLS)
			var cell := corner + Vector2i(posmod(here.x - corner.x, CELLS), posmod(here.y - corner.y, CELLS))
			if pass_no == 0 and _known[k] == cell:
				continue
			_known[k] = cell
			var x := (cell.x + 0.5) * CELL
			var z := (cell.y + 0.5) * CELL
			query.from = Vector3(x, eye.y + UP, z)
			query.to = Vector3(x, eye.y - DOWN, z)
			var hit := space.intersect_ray(query)
			_roofs[k] = maxf(hit.position.y, Island.SEA_LEVEL) if not hit.is_empty() else -1000.0
			left -= 1
			if left == 0 and pass_no == 1:
				_next = (k + 1) % (CELLS * CELLS)
	_image.set_data(CELLS, CELLS, false, Image.FORMAT_RF, _roofs.to_byte_array())
	_texture.update(_image)
