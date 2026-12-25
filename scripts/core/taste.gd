class_name Taste
extends RefCounted
## How somebody likes their picture: brighter, softer, warmer. The world says how a moment ought to look
## (base()), and this is laid over it, the same for every sky there is. Settings hold what was chosen.

const ALONE := {"bright": 1.0, "contrast": 1.0, "colour": 1.0, "warmth": 0.0, "nights": 1.0, "glow": 1.0, "haze": 1.0, "shade": 1}
## Ready-made. "As it comes" is ours, and everything else is a good idea that somebody else had.
const READY := [
	["As it comes", {}],
	["Soft", {"bright": 1.04, "contrast": 0.90, "colour": 0.90, "warmth": 0.10, "glow": 1.35, "haze": 1.2, "shade": 2}],
	["Vivid", {"contrast": 1.08, "colour": 1.18, "glow": 0.9, "haze": 0.7}],
	["Golden", {"bright": 1.03, "colour": 1.04, "warmth": 0.45, "nights": 1.15, "glow": 1.25, "shade": 2}],
	["Film", {"bright": 0.97, "contrast": 1.12, "colour": 0.80, "warmth": 0.16, "nights": 0.85, "haze": 1.3}],
	["Moonlit", {"contrast": 0.98, "colour": 0.95, "warmth": -0.25, "nights": 1.5, "glow": 1.3}],
]

static var _warm: GradientTexture1D
static var _warm_for := INF


static func of(key: String) -> float:
	return float(Settings.values[key])


## What a sky would look like by itself; what the player likes goes over the top.
static func base(env: Environment, exposure: float, contrast: float, saturation: float, glow: float, fog: float) -> void:
	env.set_meta("base", [exposure, contrast, saturation, glow, fog])
	lay_over(env)


## A sky that somebody else has made, as it stands.
static func adopt(env: Environment) -> void:
	if env == null:
		return
	if not env.has_meta("base"):
		env.set_meta("base", [env.tonemap_exposure, env.adjustment_contrast if env.adjustment_enabled else 1.0, env.adjustment_saturation if env.adjustment_enabled else 1.0, env.glow_intensity, env.fog_density])
	lay_over(env)


static func lay_over(env: Environment) -> void:
	var b: Array = env.get_meta("base")
	env.adjustment_enabled = true
	env.tonemap_exposure = b[0] * of("bright")
	env.adjustment_contrast = b[1] * of("contrast")
	env.adjustment_saturation = b[2] * of("colour")
	env.glow_intensity = b[3] * of("glow")
	env.fog_density = b[4] * of("haze")
	env.adjustment_color_correction = warmth()


## A tint for the whole picture, or none.
static func warmth() -> GradientTexture1D:
	var w := of("warmth")
	if absf(w) < 0.01:
		return null
	if _warm_for != w:
		_warm_for = w
		var ramp := Gradient.new()
		ramp.set_color(0, Color.BLACK)
		ramp.set_color(1, Color(1.0, 1.0 - maxf(-w, 0.0) * 0.03, 1.0 - maxf(w, 0.0) * 0.16) if w > 0.0 else Color(1.0 + w * 0.12, 1.0 + w * 0.02, 1.0))
		ramp.add_point(0.5, Color(0.5 + w * 0.045, 0.5 + w * 0.008, 0.5 - w * 0.055))
		_warm = GradientTexture1D.new()
		_warm.gradient = ramp
		_warm.width = 128
	return _warm


## Puts on one of the ready-made ones.
static func wear(i: int) -> void:
	for key: String in ALONE:
		Settings.put(key, READY[i][1].get(key, ALONE[key]))


## Which of them is on, or -1 for something of one's own.
static func worn() -> int:
	for i in READY.size():
		if ALONE.keys().all(func(key: String) -> bool: return is_equal_approx(of(key), float(READY[i][1].get(key, ALONE[key])))):
			return i
	return -1
