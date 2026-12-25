class_name Stages
extends Node3D
## Nine places on the island that like a skirt. Let her turn round there (G, Twirl, or the pose for a
## picture) and the place turns round with her, in the colours of what she has on.

signal said(text: String)

const EACH := 9.0            # seconds it goes on for
## id -> [name, where, how near, what flies up, what is said the first time].
const ALL := {
	"fountain": ["The fountain", Vector2(0, -88), 11.0, "drop", "The fountain has caught your colours, and it's throwing them about"],
	"fields": ["The Blooming Fields", Vector2(288, 105), 34.0, "petal", "Every petal in the field got up to see"],
	"lake": ["Starfall Lake", Vector2(-108, 45), 46.0, "star", "The lake has turned round too, underneath"],
	"grove": ["Moonlight Grove", Vector2(-257, -123), 34.0, "glow", "The mushrooms are blinking in time"],
	"snow": ["Frostpeak", Vector2(-20, -370), 95.0, "snow", "The snow has forgotten which way is down"],
	"coast": ["The Azure Coast", Vector2(-275, 200), 62.0, "bubble", "The sea has sent something up to dance with"],
	"bamboo": ["The bamboo gate", Vector2(235, 235), 62.0, "leaf", "The bamboo bows, and comes up again"],
	"desert": ["The Sunspire dunes", Vector2(-295, 10), 74.0, "gold", "The sand gets up, and it's gold all the way through"],
	"overlook": ["The citadel overlook", Vector2(-5.6, -146.5), 13.0, "star", "For a moment the whole town looks up"],
}
const SIZE := {"drop": 0.07, "petal": 0.17, "star": 0.20, "glow": 0.13, "snow": 0.13, "bubble": 0.16, "leaf": 0.19, "gold": 0.06}

static var _pictures := {}

var player: CharacterBody3D
var _until := 0.0


## The place she is at, or "".
static func at(p: Vector3) -> String:
	for id: String in ALL:
		if Vector2(p.x, p.z).distance_to(ALL[id][1]) < ALL[id][2]:
			return id
	return ""


static func danced() -> int:
	return ALL.keys().filter(func(id: String) -> bool: return Remarks.heard.has("stage|" + id)).size()


## She has turned round.
func turn() -> void:
	var id := at(player.global_position)
	var now := Time.get_ticks_msec() / 1000.0
	if id == "" or now < _until or player.flying:
		return
	_until = now + EACH - 2.0
	var look: Dictionary = player.wardrobe.look
	var cloth: Array = look.top if look.top[0] == "robe" else look.skirt
	_rise(ALL[id][3], Color(cloth[1]), Color(cloth[2]))
	Sound.play("crossing", -10.0, 1.1)
	if Remarks.heard.has("stage|" + id):
		return
	Remarks.heard["stage|" + id] = Town.day()
	var many := danced()
	if many < ALL.size():
		said.emit("%s  ·  Places that danced with you: %d of %d" % [ALL[id][4], many, ALL.size()])
	else:
		Factory.add_items("moon_silk", 6)
		Factory.add_items("moon_dye", 6)
		said.emit("The whole island has danced with you. It has left you something to sew with: 6 Moon Silk, 6 Moon Dye")


func _rise(what: String, first: Color, second: Color) -> void:
	for ring in 2:
		var p := CPUParticles3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * SIZE[what] * (1.0 if ring == 0 else 1.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _picture(what)
		if what == "star":
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		quad.material = m
		p.mesh = quad
		p.amount = 150 if ring == 0 else 90
		p.lifetime = 5.0
		p.one_shot = true
		p.explosiveness = 0.45
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 1.6 if ring == 0 else 5.0
		p.emission_ring_inner_radius = 0.7 if ring == 0 else 2.6
		p.emission_ring_height = 0.2
		p.direction = Vector3.UP
		p.spread = 18.0
		p.gravity = Vector3(0, -0.12, 0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.7
		p.orbit_velocity_min = 0.0
		p.tangential_accel_min = 0.5
		p.tangential_accel_max = 1.3
		p.angle_max = 360.0
		p.angular_velocity_min = -90.0
		p.angular_velocity_max = 90.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.12, 0.7, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
		p.color_ramp = fade
		var both := Gradient.new()
		both.set_color(0, _bright(first))
		both.set_color(1, _bright(second))
		both.add_point(0.5, _bright(first).lerp(Color.WHITE, 0.25))
		p.color_initial_ramp = both
		add_child(p)
		p.global_position = player.global_position + Vector3(0, 0.1, 0)
		p.emitting = true
		get_tree().create_timer(EACH).timeout.connect(p.queue_free)
	var light := OmniLight3D.new()
	light.light_color = first.lerp(Color.WHITE, 0.3)
	light.omni_range = 9.0
	light.light_energy = 0.0
	add_child(light)
	light.global_position = player.global_position + Vector3(0, 1.6, 0)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 1.4, 0.7)
	tw.tween_interval(2.5)
	tw.tween_property(light, "light_energy", 0.0, 2.5)
	tw.tween_callback(light.queue_free)


## A cloth's colour as light: never too dark to be seen, nor so pale that it isn't one.
static func _bright(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 1.35, 0.0, 0.9), maxf(c.v, 0.78))


static func _picture(what: String) -> Texture2D:
	if _pictures.has(what):
		return _pictures[what]
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var r := q.length()
			var a := 0.0
			match what:
				"petal", "leaf":
					var w := 0.42 if what == "petal" else 0.2
					a = 1.0 - smoothstep(0.85, 1.0, sqrt(pow(q.x / (w + 0.25 * (0.5 - q.y * 0.5)), 2.0) + q.y * q.y))
				"star":
					a = clampf(0.05 / (absf(q.x * q.y) * 9.0 + 0.05) * (1.0 - r), 0.0, 1.0) + pow(maxf(0.0, 1.0 - r * 2.2), 2.0)
				"snow":
					var arm := absf(sin(atan2(q.y, q.x) * 3.0)) * r
					a = (1.0 - smoothstep(0.08, 0.16, arm)) * (1.0 - smoothstep(0.8, 0.95, r))
				"bubble":
					a = smoothstep(0.62, 0.86, r) * (1.0 - smoothstep(0.88, 0.98, r)) + (1.0 - smoothstep(0.05, 0.16, (q - Vector2(-0.35, -0.4)).length()))
				"drop":
					a = 1.0 - smoothstep(0.6, 0.9, r)
				_:
					a = pow(maxf(0.0, 1.0 - r), 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	_pictures[what] = ImageTexture.create_from_image(img)
	return _pictures[what]
