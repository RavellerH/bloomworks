class_name FishSchool
extends Node3D
## The fish that live with her, going round: in a pond of hers (Decor id), or by the jetty until there is one (-1).

var pond := -1
var round_ := 1.0              # how far out they swim
var deep := 0.05               # how far up and down
var size := 1.0
var flat := 1.0                # how much of that toward the front and the back
var tiers := 0.0               # the three rings one above the other, so far apart
var longest := INF             # nobody longer than this, where there's little room to turn
var _fish: Array = []          # [node, phase, pace, how far out]: three rings, so that nobody swims through anybody


func _ready() -> void:
	Fishing.changed.connect(_fill)
	Decor.item_added.connect(_fill.unbind(1))
	Decor.item_removed.connect(_fill.unbind(1))
	_fill()


func _fill() -> void:
	for one: Array in _fish:
		one[0].queue_free()
	_fish = []
	var who := Fishing.living_in(pond)
	for k in who.size():
		var node := FishKit.fish(who[k][0], 0.6)
		node.scale *= minf(size, longest / (node.get_aabb().size.x * node.scale.x))
		node.visibility_range_end = 45.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_fish.append([node, (k / 3) * TAU / 3.0 + (k % 3) * 1.1, [0.26, -0.20, 0.17][k % 3], [0.92, 0.64, 0.34][k % 3]])
	set_process(not _fish.is_empty())


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for one: Array in _fish:
		var at := _along(one, t)
		var way := _along(one, t + 0.08) - at
		one[0].position = at
		one[0].rotation.y = FishKit.heading(way)


func _along(one: Array, t: float) -> Vector3:
	var a: float = one[1] + t * one[2]
	var far: float = round_ * (one[3] + 0.05 * sin(t * 0.43 + one[1] * 2.0))
	return Vector3(cos(a) * far, tiers * (0.64 - one[3]) / 0.29 + deep * sin(t * 0.4 + one[1] * 5.0), sin(a) * far * flat)
