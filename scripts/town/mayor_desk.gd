class_name MayorDesk
extends Node3D
## The letters on Isolde's desk, in the east tower. Each wants somebody to choose, there's no wrong answer to any
## of them, and none of them minds waiting. What she chooses is there in the town from then on, and in the day book.
## A choice is a StoryState flag: "matter:lamps:1".

const MATTERS := [
	{"id": "overlook", "from": "From eleven people, who hadn't talked to one another", "says": "There's nothing on the overlook but the view. We all go up there to look at it, and then we stand about, and then we go home because of our feet. Could it have some company?",
		"choices": [["A swing. For whoever wants it most", "Pippa was first, and Tobin was second. Mr Barnaby was third. He'd gone up there to see that it was safe, and it took him an hour."],
			["A bench, with room on it", "Two of the eleven have met on it now. They've each written to thank me for the other one."],
			["Flowers, and let the view do the talking", "Juniper went up with a trowel before breakfast. She says that they've the best room in town, and that they know it."]]},
	{"id": "lamps", "from": "From Captain Thorne, at the gate", "says": "The new glass has come for the street lamps. They want to know what colour. I said, 'lamp colour'. They said that there are three.",
		"choices": [["Honey, like a kitchen with somebody in it", "Everybody says that the evenings have got longer. They haven't. They're only not hurrying home."],
			["Rose, like the sky just after", "Miss Odile walked the whole length of the lane, and back again, and said nothing at all. She'd like it known that that's the highest thing she has."],
			["Pale, like the moon, so it needn't be jealous", "Orin came down off his tower to see. In the EVENING. He said that it was like walking about underneath himself."]]},
	{"id": "lane", "from": "From Odds & Ends, with a parcel that's been to four houses", "says": "The lane up from the gate has never had a name. We've always just said 'the lane'. This was addressed to 'the lane', and so it's been to all of them. Could it be called something, please?",
		"choices": [["Moira's Way", "Somebody had put a flower under the sign before the paint was dry. I know who it was. I've got the same flower on my desk."],
			["Kettle Lane", "Three people have asked who Mr Kettle was. Bramble's told each of them something different, and they were all very touching."],
			["Goodnight Lane", "They've begun saying it as they go through. To the lane, I mean. Rowan says it back. He thinks that nobody's heard."]]},
	{"id": "gate", "from": "From Juniper, on the back of a seed packet", "says": "There's bare earth on both sides of the gate, and I've got three sorts left over. It's the first thing that anybody smells when they come home. I can't choose! I love them all!",
		"choices": [["Lavender", "You can tell who's been in and out, now. They smell like a clean pillow. Garrick's asked that it isn't mentioned."],
			["Sunflowers", "They all turn round and look at whoever's coming up the road. One feels very expected."],
			["Moonpetals", "They shut by day and open for whoever's late. Marlow says that he's been let in by a flower."]]},
	{"id": "house", "needs": "chapter_6", "from": "In Isolde's own hand, and not sent to anybody", "says": "If someone were to come back to us, after all this time, they'd come in the evening, and tired. I should like there to be one thing in the window to say that they'd got the right house. I can't think which. I've been at it since Tuesday.",
		"choices": [["A lamp, lit", "It's put by, with its wick trimmed. I walk past it, and I feel as if somebody's already on the road."],
			["A kettle, on", "Pim's given us her second-best. She says that the best one's for once they've stopped being visitors."],
			["A quilt, turned down", "Odile has begun it. Everybody's sent her a scrap. It's going to be the ugliest quilt in the kingdom, and I've already cried on it."]]},
]
const INVITES := ["You must come and see my room, dear. The east tower, just beside the guild. It isn't locked. I've never found the key.",
	"There's a desk in it, with a good many letters on it, and what they all want is somebody to say 'yes', or 'blue', or 'the swing'.",
	"I've been choosing things for this town for forty years. I should so like to find out what somebody else would say."]
const NAMES := ["Moira's Way", "Kettle Lane", "Goodnight Lane"]
const GLASS := [Color("ffd59a"), Color("ffb0ae"), Color("b4ccff")]
const PLOTS := ["bed_lavender", "bed_sunflower", "bed_moonpetal"]
const VIEW := Vector3(-11.5, 6, -141.4)
const SIGN := Vector3(-3.9, 0, -54.6)
const BEDS := [Vector3(-5.6, 0, -58.2), Vector3(5.6, 0, -58.2), Vector3(-7.4, 0, -58.2), Vector3(7.4, 0, -58.2)]

var _made := {}


## What was chosen: 0, 1, 2, or -1.
static func chosen(id: String) -> int:
	for k in 3:
		if StoryState.has_flag("matter:%s:%d" % [id, k]):
			return k
	return -1


## The letter on top, or {} when they've all been seen to.
static func next() -> Dictionary:
	for one: Dictionary in MATTERS:
		if chosen(one.id) < 0 and (not one.has("needs") or StoryState.has_flag(one.needs)):
			return one
	return {}


static func choose(id: String, k: int) -> void:
	if chosen(id) < 0:
		StoryState.set_flag("matter:%s:%d" % [id, k])


static func invited() -> bool:
	return StoryState.has_flag("desk_invited") or not StoryState.has_flag("chapter_1")


static func lane() -> String:
	return NAMES[chosen("lane")] if chosen("lane") >= 0 else ""


static func hint() -> String:
	return "E  Sit down to Isolde's letters" if StoryState.has_flag("met_mayor") else "Somebody's letters. You haven't met her yet"


func _ready() -> void:
	StoryState.changed.connect(_show)
	_show()


func _show() -> void:
	for one: Dictionary in MATTERS:
		var k := chosen(one.id)
		if _made.get(one.id, [-1])[0] == k:
			continue
		for node: Node in _made.get(one.id, [-1, []])[1]:
			node.queue_free()
		_made[one.id] = [k, _make(one.id, k)]


func _make(id: String, k: int) -> Array:
	if id == "lamps":
		for lamp: Node in get_tree().get_nodes_in_group("decor_light"):
			if lamp.has_meta("street"):
				lamp.light_color = GLASS[maxi(k, 0)]
		return []
	if k < 0:
		return []
	match id:
		"overlook":
			return [_put("moon_swing", VIEW, 0.0)] if k == 0 else [_put("bench", VIEW, 0.0)] if k == 1 else [_put("bed_lavender", VIEW + Vector3(-1.0, 0, 0), 0.0), _put("bed_moonpetal", VIEW + Vector3(1.0, 0, 0), 0.0)]
		"gate":
			return BEDS.map(func(at: Vector3) -> Node3D: return _put(PLOTS[k], at, 0.0))
		"lane":
			return [_sign(NAMES[k])]
	return []


func _put(type: String, at: Vector3, yaw: float) -> Node3D:
	var node := DecorView.build_item(type)
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	var body := StaticBody3D.new()
	var size: Vector3 = Decor.ITEMS[type].size
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = size.y / 2.0
	if Decor.ITEMS[type].get("use", "") == "sit":
		body.set_meta("seat", [Vector3.ZERO, 0.0, Decor.ITEMS[type].seat])
	else:
		body.set_meta("piece_key", "town")
	body.add_child(shape)
	node.add_child(body)
	return node


func _sign(text: String) -> Node3D:
	var post := Node3D.new()
	post.position = SIGN
	post.scale = Vector3.ONE * 1.2
	add_child(post)
	post.add_child(Palette.cyl(0.05, 0.065, 2.3, Color("6b4a3a"), Vector3(0, 1.15, 0)))
	post.add_child(Palette.cyl(0.0, 0.09, 0.14, Color("c9a24e"), Vector3(0, 2.36, 0)))
	post.add_child(Palette.box(Vector3(1.5, 0.34, 0.06), Color("6b4a3a"), Vector3(0.5, 2.0, 0)))
	post.add_child(Palette.box(Vector3(1.42, 0.26, 0.08), Color("fff4e0"), Vector3(0.5, 2.0, 0)))
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = text
		label.position = Vector3(0.5, 2.0, 0.045 * side)
		label.rotation.y = 0.0 if side > 0.0 else PI
		label.pixel_size = 0.0028
		label.font_size = 64
		label.outline_size = 0
		label.modulate = Color("5a3d5c")
		post.add_child(label)
	return post
