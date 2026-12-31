extends SceneTree
## Writes everything the wiki is made from to one JSON file; tools/make_wiki.py turns it into pages.
## Run: godot --headless --path . -s res://tools/wiki_data.gd -- <file>

const REGION := 30.0


static func plain(v: Variant) -> Variant:
	if v is Color:
		return "#" + v.to_html(false)
	if v is Vector2 or v is Vector2i:
		return [v.x, v.y]
	if v is Vector3:
		return [v.x, v.y, v.z]
	if v is Dictionary:
		var out := {}
		for k in v:
			out[str(k)] = plain(v[k])
		return out
	if v is Array:
		return v.map(func(x): return plain(x))
	if v is Callable or v is Object:
		return null
	return v


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	var f: Node = root.get_node("Factory")
	var town: Node = root.get_node("Town")
	var shops: Node = root.get_node("Shops")
	var hearts: Node = root.get_node("Hearts")
	var chart: Script = load("res://scripts/ui/world_map.gd")
	var biomes: Script = load("res://scripts/world/biomes.gd")
	var skies: Script = load("res://scripts/world/sky_islands.gd")
	var out := {}
	for from: Array in [["Factory", ["ITEMS", "RECIPES", "MACHINES", "SHARD_SPEED", "MOST_SHARDS", "HELPER_SPEED"]], ["Shops", ["LIST", "WORTH", "SERVICES", "DYES", "START_COINS", "FRESH", "PEDLAR_SHARE"]],
			["Secrets", ["ALL", "LAST_GIFT"]], ["Quests", ["QUESTS"]], ["Decor", ["ITEMS"]], ["Structures", ["PIECES", "MATERIALS"]], ["Gloomlings", ["KINDS"]], ["Fishing", ["KINDS"]], ["Flowers", ["LANGUAGE"]], ["Hearts", ["CANDIDATES", "KEEPSAKES", "COURTING_CAP"]],
			["Caravan", ["WANTS", "WARES", "ORDERS", "MAPS", "MAP_PRICE", "EVERY", "STAY", "FIRST_DAY", "ARRIVES", "LEAVES", "DEALS_EACH"]], ["Festival", ["FIRST", "EVERY"]], ["Chapter", ["CHAPTERS", "STEPS"]], ["Weather", ["KINDS", "CHANCE"]]]:
		var all: Dictionary = root.get_node(from[0]).get_script().get_script_constant_map()
		out[from[0]] = {}
		for key: String in from[1]:
			out[from[0]][key] = plain(all[key])
	var wear: Dictionary = load("res://scripts/player/wardrobe.gd").get_script_constant_map()
	out.wear = plain({"slots": wear.SLOTS, "looks": wear.LOOKS})
	out.help = load("res://scripts/ui/hud.gd").get_script_constant_map().HELP
	var fests: Dictionary = load("res://scripts/town/festivals.gd").get_script_constant_map()
	out.festivals = []
	for id: String in fests.ORDER:
		var one: Dictionary = fests.ALL[id]
		out.festivals.append(plain({"id": id, "name": one.name, "opens": one.opens, "closes": one.closes, "offer": one.offer, "game": one.game}))

	out.people = {}
	for id: String in town.NPCS:
		var who: Dictionary = town.NPCS[id]
		var day := []
		for slot: Array in who.schedule:
			day.append([slot[0], town.place_name(slot[1])])
		var tastes: Dictionary = hearts.tastes(id)
		out.people[id] = {"name": who.name, "role": who.role, "caravan": who.get("caravan", false), "later": who.get("later", false), "child": who.has("size"), "line": who.lines[0], "day": day,
			"loved": tastes.loved, "liked": tastes.liked, "unwanted": tastes.unwanted, "talks": hearts.talks(id).keys()}

	main.patches.settle({"old": false, "lone": true})      # as a new game has it
	var spots := {}      # item -> [[region, uv]], one mark for each patch
	for cell: Vector2i in f.source_nodes:
		var item: String = f.source_nodes[cell]
		var at: Vector3 = f.cell_to_world(cell)
		var list: Array = spots.get_or_add(item, [])
		if list.any(func(q: Array) -> bool: return q[2].distance_to(at) < REGION):
			continue
		var y: float = skies.top(at.x, at.z)
		var region := "sky" if is_finite(y) else str(biomes.dominant(at.x, at.z))
		at.y = 0.0
		list.append([region, plain(chart._uv(Vector3(at.x, skies.ground(at.x, at.z), at.z))), at])
	out.sources = {}
	for item: String in spots:
		out.sources[item] = spots[item].map(func(q: Array) -> Array: return [q[0], q[1]])

	var on_map := {"biomes": {}, "places": {}, "secrets": {}, "finds": {}, "gloomlings": {}, "sky": {}, "sights": {}}
	var c: Dictionary = biomes.get_script_constant_map().LIST
	for id: String in c:
		on_map.biomes[id] = {"name": c[id].name, "colour": plain(c[id].map), "uv": plain(chart._ground(c[id].center))}
	var places: Dictionary = chart.get_script_constant_map().PLACES
	for name: String in places:
		on_map.places[name] = plain(chart._ground(places[name]))
	for id: String in out.Secrets.ALL:
		on_map.secrets[id] = plain(chart._ground(root.get_node("Secrets").ALL[id].at))
	var finds: Dictionary = root.get_node("Finds").spots()
	for id: String in finds:
		on_map.finds[id] = plain(chart._uv(finds[id]))
	var glooms: Dictionary = root.get_node("Gloomlings").spots()
	for id: String in glooms:
		on_map.gloomlings[id] = plain(chart._uv(glooms[id][0]))
	for id: String in skies.LIST:
		var isle: Dictionary = skies.LIST[id]
		on_map.sky[id] = {"y": isle.y, "resource": isle.resource, "uv": plain(chart._uv(Vector3(isle.center.x, isle.y, isle.center.y)))}
	var sites: Dictionary = load("res://scripts/world/island.gd").PEAK_SITES
	for id: String in sites:
		on_map.sights[id] = plain(chart._ground(sites[id][0]))
	out.map = on_map
	out.version = ProjectSettings.get_setting("application/config/version")
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "\t", false))
	file.close()
	print("wiki data written")
	quit()
