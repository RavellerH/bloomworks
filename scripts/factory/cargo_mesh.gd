extends RefCounted
## Hand-shaped belt cargo. Each item is baked to one vertex-colored surface for MultiMesh.

const WOOD := Color("895632")
const CUT := Color("d79d5d")
const BRASS := Color("ce9a50")
const CORK := Color("b57e50")
const INK := Color("47455b")
const LINEN := Color("fff0d1")
const LEAF := Color("548f55")

static var _meshes: Dictionary = {}
static var _material: StandardMaterial3D
var _surface := SurfaceTool.new()


static func for_item(id: String, color: Color) -> ArrayMesh:
	if not _meshes.has(id):
		if _material == null:
			_material = StandardMaterial3D.new()
			_material.vertex_color_use_as_albedo = true
			_material.vertex_color_is_srgb = true
			_material.roughness = 0.69
		var cargo := new()
		cargo._surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		cargo._shape(id, color)
		cargo._surface.set_material(_material)
		_meshes[id] = cargo._surface.commit()
	return _meshes[id]


func _shape(id: String, color: Color) -> void:
	match id:
		"wheat":
			for i in 7:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a)) * (0.02 + 0.012 * i)
				_cylinder(out + Vector3(0, 0.16, 0), 0.010, 0.010, 0.32, color.darkened(0.12), 5, Vector3(out.z, 0, -out.x) * 1.6)
				_rock(out * 1.7 + Vector3(0, 0.35 - 0.008 * i, 0), Vector3(0.05, 0.13, 0.05), color.lightened(0.05 * (i % 3)), a)
			_ring(Vector3(0, 0.15, 0), 0.085, 0.016, Color("b5627a"))
		"milk":
			_cylinder(Vector3(0, 0.10, 0), 0.082, 0.086, 0.20, color, 12)
			_cylinder(Vector3(0, 0.235, 0), 0.086, 0.046, 0.07, color.darkened(0.04), 12)
			_cylinder(Vector3(0, 0.285, 0), 0.046, 0.046, 0.04, Color("cfe0e2"), 12)
			_cylinder(Vector3(0, 0.312, 0), 0.056, 0.052, 0.022, Color("6f8fc4"), 12)
			_ring(Vector3(0, 0.272, 0), 0.048, 0.007, Color("d9b98a"))
		"goat_milk":
			_cylinder(Vector3(0, 0.035, 0), 0.066, 0.096, 0.07, color.darkened(0.12), 12)
			_cylinder(Vector3(0, 0.115, 0), 0.096, 0.090, 0.09, color, 12)
			_cylinder(Vector3(0, 0.195, 0), 0.090, 0.056, 0.07, color, 12)
			_cylinder(Vector3(0, 0.250, 0), 0.056, 0.068, 0.045, color.lightened(0.12), 12)
			_cylinder(Vector3(0, 0.274, 0), 0.060, 0.060, 0.006, Color("f8f3e8"), 12)
			_ring(Vector3(0.098, 0.165, 0), 0.044, 0.012, color.darkened(0.12), Vector3(PI / 2.0, 0, 0))
		"wool":
			for i in 11:
				var a := i * 2.4
				var up := 1.0 - 2.0 * (i + 0.5) / 11.0
				var flat := sqrt(1.0 - up * up)
				_rock(Vector3(cos(a) * flat * 0.105, 0.125 + up * 0.072, sin(a) * flat * 0.085), Vector3.ONE * (0.125 + 0.014 * (i % 3)), color.lightened(0.25 * (i % 2)), a, 10)
			_ring(Vector3(0, 0.125, 0), 0.139, 0.012, Color("8f7fc8"), Vector3(PI / 2.0, 0, 0))
		"flour":
			_cylinder(Vector3(0, 0.03, 0), 0.105, 0.135, 0.06, Color("d9c49a"), 12)
			_cylinder(Vector3(0, 0.12, 0), 0.135, 0.125, 0.12, Color("e2cfa8"), 12)
			_cylinder(Vector3(0, 0.215, 0), 0.125, 0.092, 0.07, Color("d9c49a"), 12)
			_ring(Vector3(0, 0.252, 0), 0.092, 0.018, Color("5f7fc4"))
			_cylinder(Vector3(0, 0.272, 0), 0.080, 0.016, 0.045, color.lightened(0.3), 12)
		"butter":
			_box(Vector3(0, 0.014, 0), Vector3(0.34, 0.028, 0.23), Color("f3efe6"))
			_box(Vector3(0, 0.034, 0), Vector3(0.30, 0.012, 0.19), Color("7f9fd6"))
			_box(Vector3(-0.025, 0.095, 0), Vector3(0.20, 0.11, 0.12), color)
			_box(Vector3(0.105, 0.080, 0), Vector3(0.022, 0.10, 0.115), color.lightened(0.25), 0.12)
		"cheese":
			_cylinder(Vector3(0, 0.075, 0), 0.155, 0.155, 0.13, color, 16)
			_ring(Vector3(0, 0.03, 0), 0.150, 0.014, color.darkened(0.22))
			_ring(Vector3(0, 0.12, 0), 0.150, 0.014, color.darkened(0.22))
			_cylinder(Vector3(0, 0.143, 0), 0.10, 0.10, 0.006, color.lightened(0.35), 16)
			_cylinder(Vector3(0.02, 0.18, 0.01), 0.10, 0.10, 0.065, color.lightened(0.4), 3, Vector3(0, 0.4, 0), Vector3(0.75, 1, 1.25))
		"bread":
			_cylinder(Vector3(0, 0.025, 0), 0.150, 0.180, 0.05, color.darkened(0.18), 16)
			_cylinder(Vector3(0, 0.075, 0), 0.180, 0.172, 0.05, color.darkened(0.06), 16)
			_cylinder(Vector3(0, 0.120, 0), 0.172, 0.135, 0.04, color, 16)
			_cylinder(Vector3(0, 0.155, 0), 0.135, 0.075, 0.03, color.lightened(0.08), 16)
			_cylinder(Vector3(0, 0.175, 0), 0.075, 0.010, 0.01, color.lightened(0.12), 16)
			for yaw in [0.4, 0.4 + PI / 2.0]:
				_box(Vector3(0, 0.166, 0), Vector3(0.19, 0.022, 0.022), Color("f3dcae"), yaw)
		"egg":
			for i in 3:
				var a := i * TAU / 3.0 + 0.4
				_egg(Vector3(cos(a) * 0.082, 0.068, sin(a) * 0.082), a, [color, color.darkened(0.10), Color("d9a878")][i])
		"cabbage":
			_rock(Vector3(0, 0.15, 0), Vector3(0.27, 0.25, 0.27), color.lightened(0.22), 0.3)
			for i in 6:
				var a := i * TAU / 6.0
				_rock(Vector3(cos(a) * 0.105, 0.105 + 0.02 * (i % 2), sin(a) * 0.105), Vector3(0.17, 0.20, 0.17), color.darkened(0.07 * (i % 3)), a)
		"moonroot":
			for i in 3:
				var a := i * TAU / 3.0
				_cylinder(Vector3(cos(a) * 0.085, 0.13, sin(a) * 0.085), 0.018, 0.062, 0.22, color.darkened(0.06 * i), 8)
				_rock(Vector3(cos(a) * 0.085, 0.25, sin(a) * 0.085), Vector3(0.13, 0.06, 0.13), color.lightened(0.2), a)
				_cylinder(Vector3(cos(a) * 0.085, 0.31, sin(a) * 0.085), 0.013, 0.009, 0.11, LEAF, 5, Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25))
		"pumpkin":
			for i in 7:
				var a := i * TAU / 7.0
				_rock(Vector3(cos(a) * 0.072, 0.125, sin(a) * 0.072), Vector3(0.18, 0.23, 0.18), color.darkened(0.07 * (i % 2)), a)
			_cylinder(Vector3(0.01, 0.27, 0), 0.026, 0.018, 0.09, LEAF.darkened(0.2), 6, Vector3(0, 0, -0.25))
		"clay":
			_rock(Vector3(-0.065, 0.092, 0.015), Vector3(0.31, 0.19, 0.31), Color("b46d48"), 0.35)
			_rock(Vector3(0.111, 0.078, -0.025), Vector3(0.23, 0.17, 0.24), Color("ca8556"), -0.48)
			_rock(Vector3(0.065, 0.043, 0.126), Vector3(0.16, 0.11, 0.16), Color("a96243"), 0.6)
		"wood":
			for i in 2:
				var x := -0.08 + i * 0.16
				var sideways := Vector3(PI / 2, 0, 0)
				_cylinder(Vector3(x, 0.083, 0), 0.084, 0.072, 0.39, WOOD, 7, sideways)
				for end in [-1.0, 1.0]:
					_cylinder(Vector3(x, 0.083, end * 0.196), 0.064, 0.064, 0.008, CUT, 7, sideways)
					_cylinder(Vector3(x, 0.083, end * 0.202), 0.028, 0.028, 0.006, CORK, 7, sideways)
		"stone":
			_rock(Vector3(-0.027, 0.13, 0), Vector3(0.35, 0.26, 0.32), Color("80798a"), 0.25)
			_rock(Vector3(0.125, 0.06, 0.11), Vector3(0.20, 0.14, 0.17), Color("aaa2ae"), -0.4)
		"quartz", "sugar_crystal":
			_crystal(Vector3(-0.05, 0.023, 0), 0.108, 0.37, color.darkened(0.13), -0.20)
			_crystal(Vector3(0.095, 0.019, 0.04), 0.078, 0.23, color, 0.41)
			_rock(Vector3(0, 0.03, -0.018), Vector3(0.31, 0.085, 0.24), INK.lightened(0.19), 0.25)
		"lavender", "sunflower", "rose", "snowdrop", "sea_thrift", "forget_me_not", "poppy":
			var tall := 0.20 + 0.018 * ["lavender", "sunflower", "rose", "snowdrop", "sea_thrift", "forget_me_not", "poppy"].find(id)
			for i in 3:
				var a := i * TAU / 3.0
				var top := Vector3(cos(a) * 0.075, tall + 0.03 * i, sin(a) * 0.075)
				_cylinder(top * Vector3(0.6, 0.5, 0.6), 0.013, 0.013, tall, LEAF, 5, Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2))
				_rock(top, Vector3(0.12, 0.10 if id != "lavender" else 0.20, 0.12), color.darkened(i * 0.05), a)
		"moonpetal", "petal_residue":
			if id == "moonpetal":
				_flower(color)
			else:
				for i in 6:
					var a := i * TAU / 6.0
					_rock(Vector3(cos(a) * 0.095, 0.04 + 0.012 * (i % 2), sin(a) * 0.085),
						Vector3(0.19, 0.07, 0.11), color.darkened(i * 0.035), a)
		"glowcap":
			for i in 2:
				var x := -0.10 + i * 0.18
				var h := 0.17 + i * 0.065
				_cylinder(Vector3(x, h * 0.5, 0), 0.038, 0.027, h, LINEN)
				_rock(Vector3(x, h, 0), Vector3(0.23, 0.13, 0.21), color.darkened(0.22), 0.4)
				for spot in [Vector3(-0.035, 0.060, 0.03), Vector3(0.055, 0.05, -0.019)]:
					_rock(Vector3(x, h, 0) + spot, Vector3(0.041, 0.018, 0.034), LINEN)
		"cloudcotton":
			for i in 4:
				var a := i * TAU / 4.0
				var pos := Vector3(cos(a) * 0.087, 0.105 + 0.022 * (i % 3), sin(a) * 0.072)
				_rock(pos, Vector3(0.19, 0.19, 0.19), color.darkened(0.05 * i), a)
			_box(Vector3(0, 0.026, 0), Vector3(0.22, 0.053, 0.05), LEAF)
		"spring_water", "honey", "dew_jar", "glowcap_salve", "glass_jar":
			_jar(id, color)
		"moon_dew":      # a round flask with a drop for a stopper, so it isn't taken for water
			_rock(Vector3(0, 0.115, 0), Vector3(0.29, 0.23, 0.29), color.darkened(0.12))
			_ring(Vector3(0, 0.115, 0), 0.142, 0.014, BRASS)
			_cylinder(Vector3(0, 0.235, 0), 0.05, 0.062, 0.07, color.lightened(0.1), 10)
			_ring(Vector3(0, 0.268, 0), 0.054, 0.012, BRASS)
			_crystal(Vector3(0, 0.262, 0), 0.052, 0.13, Color("fff2c1"), 0.0)
		"moon_potion", "sweet_elixir", "starlight_tonic", "faerie_cordial", "dew_tonic", "aether_foam", "astral_elixir", "moon_dye", "rose_dye", "gold_dye", "tide_dye":
			_bottle(id, color)
		"plank":
			for i in 3:
				_box(Vector3(0, 0.032 + i * 0.054, 0), Vector3(0.21, 0.052, 0.42), color.darkened(i * 0.12), i * 0.13 - 0.13)
		"timber_frame":
			for x in [-0.145, 0.145]:
				_box(Vector3(x, 0.065, 0), Vector3(0.065, 0.12, 0.32), WOOD)
			for z in [-0.145, 0.145]:
				_box(Vector3(0, 0.065, z), Vector3(0.35, 0.12, 0.063), color)
			_box(Vector3(0, 0.075, 0), Vector3(0.065, 0.09, 0.36), CUT, PI / 4)
		"clay_brick":
			_box(Vector3(0, 0.060, 0), Vector3(0.22, 0.12, 0.39), color.darkened(0.14))
			_box(Vector3(0.04, 0.176, -0.02), Vector3(0.22, 0.11, 0.36), color, -0.31)
			for z in [-0.11, 0.0, 0.11]:
				_box(Vector3(0.04 + sin(-0.31) * z, 0.232, -0.02 + cos(-0.31) * z), Vector3(0.10, 0.006, 0.051), color.darkened(0.42), -0.31)
		"starmetal_ingot":
			_cylinder(Vector3(0, 0.080, 0), 0.235, 0.177, 0.16, color.darkened(0.13), 4, Vector3(0, PI / 4, 0), Vector3(0.78, 1, 1.25))
			_box(Vector3(0, 0.163, 0), Vector3(0.08, 0.01, 0.16), color, PI / 4)
		"moon_glass":
			for i in 2:
				_box(Vector3(0, 0.047 + i * 0.057, 0), Vector3(0.27, 0.054, 0.36), color.darkened(0.22 - 0.09 * i), i * 0.23)
				_box(Vector3(0, 0.076 + i * 0.057, 0), Vector3(0.23, 0.004, 0.32), color, i * 0.23)
		"glass_lens":
			_cylinder(Vector3(0, 0.06, 0), 0.181, 0.181, 0.12, INK, 14)
			_rock(Vector3(0, 0.115, 0), Vector3(0.32, 0.11, 0.32), color.darkened(0.15))
			_ring(Vector3(0, 0.119, 0), 0.164, 0.017, BRASS)
		"cloud_thread":
			_cylinder(Vector3(0, 0.119, 0), 0.112, 0.112, 0.19, color)
			for y in [0.027, 0.214]:
				_cylinder(Vector3(0, y, 0), 0.143, 0.143, 0.050, WOOD)
			for y in [0.077, 0.108, 0.139, 0.170]:
				_ring(Vector3(0, y, 0), 0.112, 0.013, color.darkened(0.09))
		"cloud_cloth", "moon_silk":
			for i in 3:
				_box(Vector3(0.018 * i, 0.037 + i * 0.044, 0), Vector3(0.28, 0.045, 0.34 - i * 0.022), color.darkened(0.18 - i * 0.06), 0.15 * i)
			_box(Vector3(0.025, 0.103, 0.005), Vector3(0.065, 0.20, 0.35), LINEN, 0.16)
		"glowing_lantern":
			_cylinder(Vector3(0, 0.157, 0), 0.118, 0.104, 0.22, color, 6)
			for y in [0.040, 0.267]:
				_cylinder(Vector3(0, y, 0), 0.143, 0.143, 0.075, INK, 6)
			for i in 6:
				var a := i * TAU / 6.0
				_box(Vector3(cos(a) * 0.112, 0.150, sin(a) * 0.112), Vector3(0.022, 0.213, 0.025), BRASS)
			_ring(Vector3(0, 0.33, 0), 0.041, 0.012, BRASS, Vector3(PI / 2, 0, 0))
		"moon_ribbon":
			_ring(Vector3(0, 0.17, 0), 0.085, 0.030, color, Vector3(PI / 2, 0, 0))
			for x in [-1.0, 1.0]:
				_ring(Vector3(x * 0.115, 0.215, 0), 0.066, 0.026, color.lightened(0.18), Vector3(PI / 2, 0, 0))
				_box(Vector3(x * 0.055, 0.052, 0.01), Vector3(0.050, 0.105, 0.03), color.darkened(0.12))
			_crystal(Vector3(0, 0.135, 0.02), 0.034, 0.08, Color("fff2c1"), 0.0)
		"promise_lantern":
			_cylinder(Vector3(0, 0.157, 0), 0.118, 0.104, 0.20, Color("ffeab0"), 6)
			_rock(Vector3(-0.032, 0.18, 0.10), Vector3(0.075, 0.075, 0.05), Color("e0668f"))
			_rock(Vector3(0.032, 0.18, 0.10), Vector3(0.075, 0.075, 0.05), Color("e0668f"))
			_crystal(Vector3(0, 0.178, 0.105), 0.034, -0.07, Color("e0668f"), 0.0)
			for y in [0.040, 0.267]:
				_cylinder(Vector3(0, y, 0), 0.146, 0.146, 0.065, color, 6)
			for i in 6:
				var a := i * TAU / 6.0
				_box(Vector3(cos(a) * 0.112, 0.150, sin(a) * 0.112), Vector3(0.020, 0.200, 0.022), BRASS)
			_ring(Vector3(0, 0.33, 0), 0.045, 0.013, BRASS, Vector3(PI / 2, 0, 0))
		"wind_charm":
			_ring(Vector3(0, 0.179, 0), 0.129, 0.022, BRASS, Vector3(PI / 2, 0, 0))
			_crystal(Vector3(0, 0.09, 0), 0.062, 0.22, color, 0.30)
			for x in [-0.075, 0.075]:
				_crystal(Vector3(x, 0.008, 0), 0.038, 0.107, color.darkened(0.11), -x * 3.0)
		"aether_mote":
			_crystal(Vector3(0, 0.065, 0), 0.091, 0.27, color, 0.22)
			_ring(Vector3(0, 0.15, 0), 0.15, 0.018, color.darkened(0.28), Vector3(0.30, 0, 0.41))
			_crystal(Vector3(-0.14, 0.16, 0.09), 0.036, 0.11, LINEN, -0.4)
		"aether_dust":
			_rock(Vector3(0, 0.10, 0), Vector3(0.27, 0.21, 0.24), LINEN.darkened(0.1))
			_cylinder(Vector3(0, 0.195, 0), 0.097, 0.062, 0.073, color, 7)
			_ring(Vector3(0, 0.177, 0), 0.073, 0.014, WOOD)
		"moon_gate_key":
			_ring(Vector3(0, 0.28, 0), 0.095, 0.026, BRASS, Vector3(PI / 2, 0, 0))
			_crystal(Vector3(0, 0.23, 0), 0.053, 0.11, color, 0)
			_box(Vector3(0, 0.117, 0), Vector3(0.046, 0.20, 0.043), BRASS)
			_box(Vector3(0.057, 0.049, 0), Vector3(0.145, 0.04, 0.043), BRASS)
			_box(Vector3(0.111, 0.075, 0), Vector3(0.036, 0.052, 0.043), color)
		"bamboo":
			for i in 5:
				var at := Vector3([-0.09, 0.0, 0.09, -0.045, 0.045][i], 0.05 if i < 3 else 0.128, 0)
				_cylinder(at, 0.046, 0.044, 0.42, color.darkened(0.08 * (i % 2)), 8, Vector3(PI / 2, 0, 0))
				for z in [-0.11, 0.09]:
					_cylinder(at + Vector3(0, 0, z), 0.05, 0.05, 0.016, color.lightened(0.25), 8, Vector3(PI / 2, 0, 0))
				for end in [-0.211, 0.211]:
					_cylinder(at + Vector3(0, 0, end), 0.03, 0.03, 0.006, Color("e6dba0"), 8, Vector3(PI / 2, 0, 0))
			_box(Vector3(0, 0.09, -0.01), Vector3(0.29, 0.185, 0.035), CUT)
		"blossom":
			_cylinder(Vector3(0, 0.05, 0), 0.02, 0.012, 0.34, WOOD, 6, Vector3(0, 0, 1.25))
			for i in 4:
				var at: Vector3 = [Vector3(-0.09, 0.09, 0.05), Vector3(0.06, 0.13, -0.03), Vector3(0.13, 0.17, 0.07), Vector3(-0.01, 0.07, -0.1)][i]
				for k in 5:
					var turn := k * TAU / 5.0 + i
					_rock(at + Vector3(cos(turn) * 0.05, 0, sin(turn) * 0.05), Vector3(0.085, 0.035, 0.065), color.darkened(0.04 * (k % 2)), -turn)
				_rock(at + Vector3(0, 0.018, 0), Vector3(0.045, 0.03, 0.045), Color("ffe08a"))
		"bog_peat":
			for i in 3:
				_box(Vector3([-0.07, 0.08, 0.0][i], [0.055, 0.055, 0.155][i], 0), Vector3(0.14, 0.1, 0.3), color.lightened(0.05 * i), [0.08, -0.1, 0.5][i])
			_rock(Vector3(0.03, 0.21, 0.05), Vector3(0.16, 0.03, 0.12), Color("7f9a4a"))
			_rock(Vector3(-0.1, 0.11, 0.1), Vector3(0.1, 0.03, 0.1), Color("6d8a40"))
		"elder_sap":
			_jar(id, color)
			_rock(Vector3(0.07, 0.31, 0.05), Vector3(0.11, 0.025, 0.06), LEAF, 0.6)
		"ember_coal":
			for i in 3:
				var at: Vector3 = [Vector3(-0.08, 0.08, 0.02), Vector3(0.09, 0.07, -0.04), Vector3(0.02, 0.17, 0.02)][i]
				_rock(at, Vector3(0.2, 0.17, 0.19), Color("3a3038").lightened(0.04 * i), i * 0.8)
				_rock(at + Vector3(0.015, 0.012, 0.03), Vector3(0.15, 0.13, 0.16), color, i * 0.8 + 0.5)
			_rock(Vector3(0.0, 0.025, 0.09), Vector3(0.12, 0.05, 0.1), Color("ffb45a"))
		"frost_crystal":
			for i in 5:
				var a := i * TAU / 5.0
				_crystal(Vector3(cos(a) * 0.07, 0.02, sin(a) * 0.06), 0.045 + 0.012 * (i % 2), 0.2 + 0.06 * (i % 3), color.darkened(0.06 * (i % 3)), -cos(a) * 0.55)
			_crystal(Vector3(0, 0.03, 0), 0.062, 0.38, color.lightened(0.3), 0.04)
			_rock(Vector3(0, 0.02, 0), Vector3(0.3, 0.06, 0.26), Color("f4f8ff"))
		"moonbloom":
			_cylinder(Vector3(0, 0.1, 0), 0.016, 0.014, 0.2, LEAF, 6)
			for side in [-1.0, 1.0]:
				_rock(Vector3(side * 0.09, 0.07, 0), Vector3(0.18, 0.03, 0.08), LEAF, side * 0.4)
			for i in 8:
				var a := i * TAU / 8.0
				var low := i % 2 == 0
				_rock(Vector3(cos(a) * (0.1 if low else 0.06), 0.21 if low else 0.255, sin(a) * (0.1 if low else 0.06)), Vector3(0.15, 0.05, 0.075), color if low else color.lightened(0.25), -a)
			_rock(Vector3(0, 0.285, 0), Vector3(0.08, 0.08, 0.08), Color("f4ecff"))
		"sea_salt":
			_cylinder(Vector3(0, 0.05, 0), 0.13, 0.17, 0.1, Color("7fb3b0"), 10)
			_ring(Vector3(0, 0.1, 0), 0.165, 0.014, BRASS)
			_cylinder(Vector3(0, 0.165, 0), 0.155, 0.03, 0.14, color, 10)
			for i in 4:
				var a := i * TAU / 4.0 + 0.4
				_box(Vector3(cos(a) * 0.09, 0.15, sin(a) * 0.09), Vector3.ONE * 0.045, Color("dfe8ff"), a)
		"star_ore":
			_rock(Vector3(0, 0.12, 0), Vector3(0.33, 0.25, 0.3), Color("4a4668"), 0.3)
			for i in 6:
				var a := i * TAU / 6.0
				_crystal(Vector3(cos(a) * 0.1, 0.12 + 0.05 * (i % 2), sin(a) * 0.09), 0.028, 0.11, color.lightened(0.15 * (i % 2)), -cos(a) * 0.9)
			_box(Vector3(0, 0.245, 0), Vector3(0.09, 0.03, 0.03), Color("ffe9a0"), 0.4)
			_box(Vector3(0, 0.245, 0), Vector3(0.09, 0.03, 0.03), Color("ffe9a0"), 0.4 + PI / 2)
		"sunstone":
			_cylinder(Vector3(0, 0.07, 0), 0.11, 0.17, 0.12, color.darkened(0.12), 8)
			_cylinder(Vector3(0, 0.17, 0), 0.17, 0.1, 0.08, color.lightened(0.2), 8)
			_cylinder(Vector3(0, 0.213, 0), 0.095, 0.095, 0.008, Color("fff2c1"), 8)
			for i in 6:
				var a := i * TAU / 6.0
				_box(Vector3(cos(a) * 0.19, 0.025, sin(a) * 0.19), Vector3(0.05, 0.05, 0.05), Color("ff9a3c"), a)
		"starshard":
			_crystal(Vector3(0, 0.03, 0), 0.085, 0.40, color, 0.12)
			_crystal(Vector3(0.10, 0.02, 0.04), 0.05, 0.24, color.lightened(0.25), -0.5)
			_crystal(Vector3(-0.09, 0.02, -0.03), 0.045, 0.20, Color("d9c6ff"), 0.6)
			_box(Vector3(-0.02, 0.24, 0.085), Vector3(0.03, 0.09, 0.012), Color("fff6d8"))
			_box(Vector3(-0.02, 0.24, 0.085), Vector3(0.09, 0.03, 0.012), Color("fff6d8"))
		"stormglass":
			for k in 3:
				_crystal(Vector3(-0.06 + 0.06 * k, 0.04 + 0.11 * k, 0.02 * (k % 2)), 0.05 - 0.008 * k, 0.20, color.lightened(0.12 * k), [0.7, -0.75, 0.6][k])
			_crystal(Vector3(0.10, 0.03, 0.05), 0.03, 0.14, Color("e8f6ff"), -0.9)
		"storm_lamp":
			_cylinder(Vector3(0, 0.02, 0), 0.12, 0.13, 0.04, BRASS, 10)
			_cylinder(Vector3(0, 0.15, 0), 0.105, 0.095, 0.20, Color("5d78c4"), 10)
			_crystal(Vector3(0, 0.07, 0.09), 0.035, 0.16, Color("e8f6ff"), 0.3)
			_cylinder(Vector3(0, 0.27, 0), 0.05, 0.12, 0.05, BRASS, 10)
			_ring(Vector3(0, 0.34, 0), 0.06, 0.012, BRASS, Vector3(PI / 2, 0, 0))
		"copperbloom":
			_rock(Vector3(0, 0.05, 0), Vector3(0.30, 0.10, 0.26), Color("6e6078"))
			for k in 6:
				var a := k * TAU / 6.0
				_crystal(Vector3(cos(a) * 0.07, 0.07, sin(a) * 0.07), 0.035, 0.18, color.lightened(0.1 * (k % 2)), cos(a) * -0.8)
			_rock(Vector3(0, 0.16, 0), Vector3(0.09, 0.09, 0.09), Color("ffd08a"))
		"moonsilver":
			_rock(Vector3(0, 0.07, 0), Vector3(0.30, 0.14, 0.24), Color("5f5c7c"), 0.3)
			for k in 4:
				_rock(Vector3([-0.09, 0.03, 0.10, -0.02][k], [0.13, 0.16, 0.12, 0.10][k], [0.04, -0.03, 0.03, 0.11][k]), Vector3(0.10, 0.07, 0.09), color, k * 0.8)
		"echo_crystal":
			for k in 5:
				_crystal(Vector3(-0.12 + 0.06 * k, 0.02, 0.02 * (k % 2)), 0.034, 0.16 + 0.05 * k, color.lightened(0.08 * k), 0.0)
		"copper_leaf":
			for k in 4:
				_box(Vector3(0.012 * k, 0.02 + 0.022 * k, 0), Vector3(0.28, 0.014, 0.22), color.lightened(0.06 * k), k * 0.12)
			_rock(Vector3(0.03, 0.11, 0), Vector3(0.14, 0.02, 0.07), Color("ffc08a"), 0.5)
		"moonsilver_bar":
			_box(Vector3(-0.07, 0.045, 0), Vector3(0.12, 0.08, 0.28), color.darkened(0.12))
			_box(Vector3(0.07, 0.045, 0), Vector3(0.12, 0.08, 0.28), color.darkened(0.06))
			_box(Vector3(0, 0.125, 0), Vector3(0.12, 0.08, 0.28), color)
			_rock(Vector3(0, 0.168, 0), Vector3(0.06, 0.012, 0.06), Color("b9a6ff"))
		"singing_lens":
			_ring(Vector3(0, 0.17, 0), 0.13, 0.022, BRASS)
			_cylinder(Vector3(0, 0.17, 0), 0.12, 0.12, 0.02, color, 14, Vector3(PI / 2, 0, 0))
			for k in 3:
				_ring(Vector3(0, 0.17, 0.014), 0.03 + 0.03 * k, 0.005, Color("ffffff"))
		"hearthgem":
			_rock(Vector3(0, 0.05, 0), Vector3(0.26, 0.09, 0.22), Color("5a3a3c"))
			_crystal(Vector3(0, 0.05, 0), 0.10, 0.28, color, 0.0)
			_crystal(Vector3(0.07, 0.05, 0.03), 0.05, 0.16, Color("ffd08a"), -0.4)
			_crystal(Vector3(-0.07, 0.05, 0.02), 0.05, 0.18, Color("ff7a4a"), 0.4)
		"tideglass":
			_rock(Vector3(0, 0.055, 0), Vector3(0.24, 0.10, 0.17), color, 0.3)
			_rock(Vector3(0.10, 0.045, 0.10), Vector3(0.14, 0.08, 0.12), Color("bdf3e6"), -0.6)
			_rock(Vector3(-0.11, 0.045, 0.07), Vector3(0.13, 0.08, 0.15), Color("7cc8ea"), 0.9)
			_rock(Vector3(-0.01, 0.13, 0.01), Vector3(0.14, 0.08, 0.11), Color("d6fff4"), 1.4)
		"lost_goods":
			_box(Vector3(0, 0.13, 0), Vector3(0.34, 0.24, 0.28), color)
			_box(Vector3(0, 0.265, 0), Vector3(0.37, 0.035, 0.31), WOOD)
			_box(Vector3(0, 0.13, 0.145), Vector3(0.09, 0.09, 0.012), Color("ffc53a"), PI / 4)
		"moon_pearl":
			for i in 7:
				var a := (i - 3) * 0.36
				_crystal(Vector3(sin(a) * 0.04, 0.02, -0.02), 0.038, 0.21, Color("c9b4e6") if i % 2 else Color("b39bd8"), -a)
			_rock(Vector3(0, 0.06, 0.07), Vector3(0.34, 0.09, 0.22), Color("f3c6d6"))
			_rock(Vector3(0, 0.15, 0.08), Vector3(0.17, 0.17, 0.17), color)
			_rock(Vector3(-0.035, 0.195, 0.145), Vector3(0.045, 0.045, 0.03), Color("ffffff"))
		"golden_sprout":
			_cylinder(Vector3(0, 0.055, 0), 0.09, 0.13, 0.11, Color("a9643f"), 9)
			_cylinder(Vector3(0, 0.112, 0), 0.115, 0.115, 0.012, Color("5a3a2c"), 9)
			_cylinder(Vector3(0, 0.20, 0), 0.018, 0.014, 0.18, color.darkened(0.2), 6)
			for side in [-1.0, 1.0]:
				_rock(Vector3(side * 0.09, 0.295, 0), Vector3(0.20, 0.05, 0.11), color, 0.0)
				_rock(Vector3(side * 0.15, 0.325, 0), Vector3(0.10, 0.045, 0.08), color.lightened(0.35), 0.0)
			_rock(Vector3(0, 0.315, 0), Vector3(0.06, 0.09, 0.06), color.lightened(0.5))
		"roast_pumpkin":
			_dish()
			for i in 5:
				var a := i * TAU / 5.0
				_cylinder(Vector3(cos(a) * 0.075, 0.062, sin(a) * 0.075), 0.056, 0.050, 0.05, color.darkened(0.05 * (i % 2)), 20, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
			_box(Vector3(0, 0.098, 0), Vector3(0.055, 0.026, 0.055), Color("f8e08a"), 0.5)
		"moonroot_soup":
			_cylinder(Vector3(0, 0.010, 0), 0.080, 0.074, 0.020, Color("cfc8e6"), 32)
			_cylinder(Vector3(0, 0.045, 0), 0.074, 0.140, 0.05, Color("e6e1f2"), 36)
			_cylinder(Vector3(0, 0.085, 0), 0.140, 0.166, 0.03, Color("eeeaf6"), 36)
			for i in 3:
				_ring(Vector3(0, 0.104 + i * 0.009, 0), 0.164, 0.009, Color("f7f4fb") if i < 2 else Color("8f7fc4"), Vector3.ZERO, 36)
			_cylinder(Vector3(0, 0.101, 0), 0.158, 0.158, 0.006, color, 36)
			_ring(Vector3(0, 0.103, 0), 0.072, 0.005, Color("efe8ff"), Vector3.ZERO, 36)
			for i in 3:
				_rock(Vector3(cos(i * 2.1) * 0.04, 0.108, sin(i * 2.1) * 0.04), Vector3(0.045, 0.014, 0.022), LEAF, i * 1.3)
		"cheese_omelette":
			_dish()
			_cylinder(Vector3(0, 0.058, 0), 0.128, 0.118, 0.038, color, 36, Vector3.ZERO, Vector3(1.0, 1.0, 0.72))
			_cylinder(Vector3(0, 0.084, 0.012), 0.116, 0.092, 0.024, color.lightened(0.18), 36, Vector3.ZERO, Vector3(1.0, 1.0, 0.62))
			for i in 4:
				_box(Vector3(-0.06 + i * 0.04, 0.100, 0.014), Vector3(0.012, 0.010, 0.070), Color("e8923a"), 0.4)
			_rock(Vector3(0.11, 0.050, 0.075), Vector3(0.06, 0.04, 0.05), LEAF)
		"honey_toast":
			_dish()
			for i in 2:
				_box(Vector3(-0.022 + i * 0.045, 0.052 + i * 0.034, -0.012 + i * 0.03), Vector3(0.185, 0.034, 0.155), Color("a8642c"), 0.25 + i * 0.35)
				_box(Vector3(-0.022 + i * 0.045, 0.055 + i * 0.034, -0.012 + i * 0.03), Vector3(0.160, 0.034, 0.130), Color("f0cd8c"), 0.25 + i * 0.35)
			_cylinder(Vector3(0.023, 0.108, 0.018), 0.060, 0.050, 0.010, Color("ffb52e"), 28)
		"cabbage_rolls":
			_dish()
			for i in 3:
				var z := -0.062 + i * 0.062
				_cylinder(Vector3(0, 0.060, z), 0.031, 0.031, 0.19, color.darkened(0.07 * (i % 2)), 20, Vector3(0, 0, PI / 2.0))
				_cylinder(Vector3(0, 0.060, z), 0.018, 0.018, 0.196, Color("f6e2a0"), 20, Vector3(0, 0, PI / 2.0))
				_box(Vector3(0.0, 0.092, z), Vector3(0.05, 0.008, 0.036), Color("f3c95a"), 0.3 * i)
		"moonberry_bun":
			_rock(Vector3(0, 0.085, 0), Vector3(0.36, 0.17, 0.36), color)
			_rock(Vector3(0, 0.125, 0), Vector3(0.29, 0.13, 0.29), Color("f6e6ff"))
			for i in 5:
				var a := i * TAU / 5.0
				_rock(Vector3(cos(a) * 0.07, 0.185, sin(a) * 0.07), Vector3(0.06, 0.06, 0.06), Color("5b4bb0"))
			_rock(Vector3(0, 0.2, 0), Vector3(0.065, 0.065, 0.065), Color("7b5cff"))
		"honey_cake":
			_cylinder(Vector3(0, 0.02, 0), 0.2, 0.2, 0.03, LINEN, 12)
			for i in 3:
				_cylinder(Vector3(0, 0.07 + i * 0.065, 0), 0.155, 0.155, 0.045, Color("c9854a"), 12)
				_cylinder(Vector3(0, 0.1 + i * 0.065, 0), 0.16, 0.16, 0.022, color, 12)
			for i in 4:
				var a := i * TAU / 4.0
				_rock(Vector3(cos(a) * 0.1, 0.255, sin(a) * 0.1), Vector3(0.055, 0.05, 0.055), LINEN)
		"star_biscuit":
			for k in 2:
				for i in 5:
					var a := i * TAU / 5.0 + k * 0.5
					_cylinder(Vector3(0.05 * k + cos(a) * 0.1, 0.03 + 0.05 * k, sin(a) * 0.1), 0.1, 0.022, 0.15, color.darkened(0.14 * (1 - k)), 8, Vector3(0, -a, -PI / 2), Vector3(0.24, 1, 1))
				_cylinder(Vector3(0.05 * k, 0.03 + 0.05 * k, 0), 0.085, 0.08, 0.055, color.darkened(0.14 * (1 - k)), 10)
				_cylinder(Vector3(0.05 * k, 0.062 + 0.05 * k, 0), 0.07, 0.06, 0.012, Color("ffd1e6"), 10)
		"petal_tea":
			_cylinder(Vector3(0, 0.015, 0), 0.17, 0.2, 0.03, LINEN, 12)
			_cylinder(Vector3(0, 0.105, 0), 0.075, 0.135, 0.15, Color("b9dcd6"), 12)
			_cylinder(Vector3(0, 0.178, 0), 0.118, 0.118, 0.008, color, 12)
			_ring(Vector3(0.15, 0.11, 0), 0.046, 0.013, Color("b9dcd6"), Vector3(PI / 2, 0, 0))
			_rock(Vector3(0.02, 0.187, 0.03), Vector3(0.09, 0.018, 0.06), Color("ff9cc4"), 0.5)
		_:
			push_warning("No bespoke belt model for " + id)
			_box(Vector3(0, 0.115, 0), Vector3(0.28, 0.23, 0.29), color)


func _flower(color: Color) -> void:
	_cylinder(Vector3(0, 0.122, 0), 0.016, 0.016, 0.245, LEAF, 6, Vector3(0, 0, 0.15))
	for side in [-1.0, 1.0]:
		_rock(Vector3(side * 0.067, 0.102, 0), Vector3(0.146, 0.046, 0.084), LEAF, side * 0.30)
	for i in 5:
		var a := i * TAU / 5.0
		_rock(Vector3(cos(a) * 0.082, 0.261, sin(a) * 0.082), Vector3(0.146, 0.059, 0.103), color.darkened(i * 0.022), -a)
	_rock(Vector3(0, 0.286, 0), Vector3(0.09, 0.057, 0.09), BRASS)


func _jar(id: String, color: Color) -> void:
	var h := 0.21 if id == "glowcap_salve" else 0.286
	var body_color := color.darkened(0.22) if id != "glass_jar" else Color("739ea5")
	_cylinder(Vector3(0, h / 2, 0), 0.127, 0.11, h, body_color, 10)
	_cylinder(Vector3(0, 0.029, 0), 0.131, 0.111, 0.056, color.lightened(0.12), 10)
	_cylinder(Vector3(0, h, 0), 0.133, 0.132, 0.059, BRASS if id == "honey" else CORK, 10)
	_box(Vector3(0, h * 0.52, 0.12), Vector3(0.113, 0.093, 0.021), LINEN)
	_box(Vector3(0, h * 0.52, 0.134), Vector3(0.039, 0.047, 0.006), body_color, PI / 4)


func _bottle(id: String, color: Color) -> void:
	var slender := id in ["starlight_tonic", "dew_tonic", "astral_elixir"]
	var wide := 0.092 if slender else 0.128
	var shoulder := 0.28 if slender else 0.208
	var glass := color.darkened(0.26)
	_cylinder(Vector3(0, 0.04, 0), wide, wide * 0.74, 0.076, glass, 10)
	_cylinder(Vector3(0, shoulder * 0.5 + 0.02, 0), wide, wide, shoulder - 0.035, color.darkened(0.11), 10)
	_cylinder(Vector3(0, shoulder + 0.032, 0), wide * 0.39, wide, 0.071, color.lightened(0.13), 10)
	_cylinder(Vector3(0, shoulder + 0.095, 0), wide * 0.43, wide * 0.41, 0.052, glass, 10)
	_cylinder(Vector3(0, shoulder + 0.130, 0), wide * 0.49, wide * 0.45, 0.058, CORK, 10)
	_ring(Vector3(0, shoulder + 0.080, 0), wide * 0.46, 0.012, BRASS)
	_box(Vector3(0, shoulder * 0.59, wide * 0.95), Vector3(wide * 1.14, 0.096, 0.014), LINEN)
	_box(Vector3(0, shoulder * 0.59, wide * 1.02), Vector3(0.048, 0.035, 0.007), glass)


func _crystal(p: Vector3, r: float, h: float, color: Color, tilt: float) -> void:
	var rot := Vector3(0, 0.23, tilt)
	var axis := Basis.from_euler(rot) * Vector3.UP
	_cylinder(p + axis * h * 0.34, r, r * 0.83, h * 0.68, color, 6, rot)
	_cylinder(p + axis * h * 0.84, r * 0.83, 0.0, h * 0.32, color.lightened(0.21), 6, rot)


func _rock(p: Vector3, size: Vector3, color: Color, yaw := 0.0, sides := 7) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 2 if sides < 10 else 5
	mesh.radius = 0.5
	mesh.height = 1.0
	_append(mesh, p, size, Vector3(0, yaw, 0), color)


## The plate under a dish.
func _dish() -> void:
	_cylinder(Vector3(0, 0.010, 0), 0.105, 0.165, 0.020, Color("e9e4f2"), 36)
	_cylinder(Vector3(0, 0.026, 0), 0.165, 0.180, 0.012, Color("f7f4fb"), 36)
	_ring(Vector3(0, 0.032, 0), 0.172, 0.006, Color("7f8fcf"), Vector3.ZERO, 36)


## Lying on its side, blunt at one end, and smooth.
func _egg(p: Vector3, yaw: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var at := func(i: int, j: int) -> Array:
		var a := PI * i / 7.0
		var b := TAU * j / 10.0
		var r := sin(a) * (0.066 + 0.009 * cos(a))
		return [turn * Vector3(cos(b) * r, sin(b) * r, cos(a) * 0.088), turn * Vector3(cos(b) * sin(a), sin(b) * sin(a), cos(a) * 0.75).normalized()]
	for i in 7:
		for j in 10:
			for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var one: Array = at.call(i + corner[0], j + corner[1])
				_surface.set_normal(one[1])
				_surface.set_color(color)
				_surface.add_vertex(one[0] + p)


func _box(p: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_append(mesh, p, Vector3.ONE, Vector3(0, yaw, 0), color)


func _cylinder(p: Vector3, bottom: float, top: float, h: float, color: Color, sides := 8,
		rotation := Vector3.ZERO, scale := Vector3.ONE) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 0
	_append(mesh, p, scale, rotation, color)


func _ring(p: Vector3, r: float, tube: float, color: Color, rotation := Vector3.ZERO, sides := 12) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = r - tube
	mesh.outer_radius = r + tube
	mesh.rings = sides
	mesh.ring_segments = 5
	_append(mesh, p, Vector3.ONE, rotation, color)


func _append(mesh: PrimitiveMesh, p: Vector3, scale: Vector3, rotation: Vector3, color: Color) -> void:
	var data := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var basis := Basis.from_euler(rotation).scaled_local(scale)
	# Flat face normals keep tiny objects readable without extra surfaces or texture maps.
	for i in range(0, indices.size(), 3):
		var a := basis * vertices[indices[i]]
		var b := basis * vertices[indices[i + 1]]
		var c := basis * vertices[indices[i + 2]]
		var normal := (c - a).cross(b - a).normalized()
		if normal.is_zero_approx():
			continue
		_surface.set_normal(normal)
		_surface.set_color(color)
		_surface.add_vertex(a + p)
		_surface.add_vertex(b + p)
		_surface.add_vertex(c + p)
