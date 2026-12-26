class_name StopNames
extends RefCounted
## Names for the places that couriers go to and from, out of the land they stand in: no two alike.

const LONGEST := 24
const KINDS := {"broom": "Post", "carriage": "Halt", "raft": "Landing", "rail": "Station"}
const WORDS := {
	"": ["Clover", "Daisy", "Skylark", "Buttercup", "Haystack", "Ladybird", "Hedgerow", "Dewdrop", "Bramble", "Foxglove", "Meadowsweet", "Thistledown"],
	"frost": ["Snowdrop", "Icicle", "Mitten", "First Snow", "Pinecone", "Frostfern", "Silver Breath", "White Hare"],
	"ember": ["Cinder", "Kettle", "Red Glass", "Ember", "Warm Stone", "Firefly", "Old Smoke", "Copper"],
	"grove": ["Moonpetal", "Lilac", "Sleeping Owl", "Violet", "Hush", "Lantern Moss", "Nightingale", "Starlit"],
	"elder": ["Mossy Step", "Old Root", "Fernlight", "Acorn", "Green Arch", "Ivy", "Quiet Stag", "Hollow Oak"],
	"desert": ["Sunspire", "Warm Wind", "Sandglass", "Amber", "Golden Hour", "Fig", "Long Shadow", "Sunbonnet"],
	"lake": ["Lily", "Heron", "Starfall", "Willow", "Still Water", "Dragonfly", "Reed", "Moonlit"],
	"fields": ["Tulip", "Honeybee", "Rosy", "Petal", "Poppy", "Butterfly", "Bouquet", "Sweet Pea"],
	"coast": ["Seashell", "Gull", "Driftwood", "Salt Breeze", "Blue Window", "Sandpiper", "Bottle Letter", "Low Tide"],
	"marsh": ["Mistletoe", "Will-o'-Wisp", "Bulrush", "Soft Fog", "Frog Song", "Puddle", "Marsh Lamp", "Grey Heron"],
	"bamboo": ["Bamboo", "Paper Lantern", "Green Rain", "Tea Leaf", "Wind Chime", "Stepping Stone", "Bronze Bell", "Maple"],
	"reef": ["Pearl", "Coral", "Starfish", "Mermaid", "Sea Glass", "Lagoon", "Little Wave", "Moon Shell"],
}


## One for a stop here that isn't in `taken`; the same place always thinks of the same ones first.
static func fresh(courier: String, at: Vector3, taken: Array) -> String:
	var words: Array = WORDS.get(Biomes.dominant(at.x, at.z), WORDS[""])
	var first := absi(hash(Vector2i(roundi(at.x), roundi(at.z)))) % words.size()
	for i in words.size():
		var name := "%s %s" % [words[(first + i) % words.size()], KINDS[courier]]
		if not name in taken:
			return name
	return apart("%s %s" % [words[first], KINDS[courier]], taken)


## The same name, with a number to tell it from the one that has it already.
static func apart(name: String, taken: Array) -> String:
	var n := 2
	var out := name
	while out in taken:
		out = "%s %d" % [name, n]
		n += 1
	return out
