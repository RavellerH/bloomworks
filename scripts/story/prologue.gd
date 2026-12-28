class_name Prologue
extends Painting
## The last morning at school, in seven leaves of the picture book: before she has chosen what to wear.

## [picture, seconds, from, to, what is said]
const LEAVES := [
	["cloudmere", 7.0, Vector3(0.50, 0.44, 0.92), Vector3(0.54, 0.40, 0.76), "Above the clouds, where the weather is somebody else's business, stands a school called Cloudmere."],
	["dormitory", 5.5, Vector3(0.50, 0.50, 0.94), Vector3(0.50, 0.46, 0.76), "It was the last morning of your last year."],
	["names", 6.5, Vector3(0.52, 0.46, 0.80), Vector3(0.55, 0.40, 0.66), "Everybody who has ever slept here cut a name into the bed. Yours is the newest."],
	["corridor", 6.0, Vector3(0.50, 0.50, 0.90), Vector3(0.47, 0.50, 0.72), "Four years. You knew every stone of that corridor, and most of the people in it."],
	["academy", 6.0, Vector3(0.36, 0.52, 0.72), Vector3(0.60, 0.44, 0.76), "From the dormitory island you could see the whole school, whenever the clouds let you."],
	["terminal", 6.5, Vector3(0.42, 0.52, 0.76), Vector3(0.55, 0.50, 0.90), "The first trains left before breakfast. Everybody promised to write. You'd be going by broom."],
	["dormitory", 6.0, Vector3(0.40, 0.56, 0.62), Vector3(0.44, 0.52, 0.76), "The school robe stays here. So, what will you wear today?"],
]


func shots(at: Vector3) -> Array:
	var eye := {"from": at + Vector3(0, 30, 0), "to": at + Vector3(0, 30, 0), "look": at + Vector3(0, 30, -10), "fov": 45.0}
	return LEAVES.map(func(l: Array) -> Dictionary: return shot(l[0], l[4], l[2], l[3], l[1], eye))
