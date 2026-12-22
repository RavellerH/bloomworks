extends Node
## What the sky is doing. The weather follows from the clock alone: each day has six spells of four
## hours, and the same day always has the same ones, so nothing needs saving. It never touches the
## factory; WeatherView and DayNightEnvironment show it.

const SPELL := 240.0         # game minutes
const TURN := 40.0           # how long one spell takes to become the next
## How much of each thing a kind of weather has.
const KINDS := {
	"clear": {"name": "", "cloud": 0.0, "rain": 0.0, "mist": 0.0, "petals": 0.0},
	"clouds": {"name": "Cloudy", "cloud": 0.6, "rain": 0.0, "mist": 0.0, "petals": 0.0},
	"rain": {"name": "Rain", "cloud": 1.0, "rain": 1.0, "mist": 0.25, "petals": 0.0},
	"mist": {"name": "Morning mist", "cloud": 0.35, "rain": 0.0, "mist": 1.0, "petals": 0.0},
	"breeze": {"name": "Petal wind", "cloud": 0.12, "rain": 0.0, "mist": 0.0, "petals": 1.0},
}
const CHANCE := {"clear": 0.44, "clouds": 0.18, "rain": 0.22, "breeze": 0.16}

var debug_kind := ""


## The weather in the spell `n` (counted from the first midnight).
func kind_of(n: int) -> String:
	if debug_kind != "":
		return debug_kind
	var day := floori(n / 6.0) + 1
	var part := posmod(n, 6)
	if day <= 1:
		return "breeze" if part == 3 else "clear"
	if Festival.is_day(day) and part >= 3:   # nobody has ever seen it rain on a festival
		return "clear"
	var luck := _luck(n)
	if part == 1 and _luck(n + 5000) < 0.3:
		return "mist"
	for kind: String in CHANCE:
		luck -= CHANCE[kind]
		if luck < 0.0:
			return "clear" if kind == "breeze" and (part < 2 or part > 4) else kind
	return "clear"


func kind() -> String:
	return kind_of(int(Town.minutes / SPELL))


func title() -> String:
	return KINDS[kind()].name


## How much there is of `what` (cloud, rain, mist, petals) right now, 0 to 1.
func amount(what: String) -> float:
	if debug_kind != "":
		return KINDS[debug_kind][what]
	var n := int(Town.minutes / SPELL)
	return lerpf(KINDS[kind_of(n - 1)][what], KINDS[kind_of(n)][what], smoothstep(0.0, TURN, fmod(Town.minutes, SPELL)))


## A rainbow stands for a while when rain gives way to sun.
func rainbow() -> float:
	var n := int(Town.minutes / SPELL)
	if debug_kind != "" or kind_of(n - 1) != "rain" or kind_of(n) == "rain":
		return 0.0
	var since := fmod(Town.minutes, SPELL)
	return smoothstep(TURN * 0.3, TURN, since) * smoothstep(TURN * 4.5, TURN * 3.0, since) * smoothstep(6.0, 7.5, Town.hour()) * smoothstep(19.0, 17.5, Town.hour())


static func _luck(n: int) -> float:
	return fposmod(sin(n * 12.9898 + 4.137) * 43758.5453, 1.0)
