class_name Night
extends Node
## The hours when Moonwell sleeps: who goes to bed when, where the bed is, which windows still have a light in
## them, and what happens when a witch needs somebody at two in the morning (they get up, and nobody minds).

## From when until when they sleep. Early birds, night owls, and a baker.
const HOURS := {
	"pim": [21.6, 5.4], "odile": [22.6, 7.0], "marlow": [23.2, 6.2], "vesper": [23.6, 6.0], "wren": [22.3, 7.2], "juniper": [20.9, 5.2],
	"isolde": [23.0, 6.0], "barnaby": [0.3, 5.7], "sorrel": [21.0, 5.4], "fennick": [1.2, 7.4], "thessaly": [23.8, 7.0], "orin": [4.6, 11.2],
	"nettie": [21.7, 6.0], "zahra": [22.6, 6.0], "kito": [23.6, 7.2], "lumi": [1.0, 8.4], "moira": [21.8, 6.4], "amabel": [23.0, 6.2],
	"bramble": [20.5, 4.2], "garrick": [22.0, 6.6], "rowan": [22.6, 5.2], "elowen": [22.2, 5.6], "pippa": [20.3, 7.2], "tobin": [20.2, 7.0],
}
## What they say when they're woken, and what they murmur when they aren't.
const WORDS := {
	"pim": ["Mm? Is it the oven? ...Oh, it's you. Hello, you", "...no, the round ones go on the left..."],
	"odile": ["One moment. Nobody sees me without a collar", "...a half inch... only a half..."],
	"marlow": ["We're closed. No, we aren't. What do you need?", "...for you, my friend, two for one..."],
	"vesper": ["I was only resting my eyes. Is something wrong?", "...seconded... all in favour..."],
	"wren": ["I'm up! I'm up. Is it morning? It isn't. That's all right!", "...it needs a feather... a bigger feather..."],
	"juniper": ["Oh. The moonflowers are open, then. What is it, dear?", "...grow, then... nobody's rushing you..."],
	"isolde": ["At my age one is glad to be woken. Come, tell me", "...Moira... you've got the lantern..."],
	"barnaby": ["Coming, coming! There's a kettle on. There always is", "...room four... two pillows..."],
	"sorrel": ["Who's ill? Nobody? Good. Then what is it?", "...twice a day... with food..."],
	"fennick": ["I had it! I had it in my dream! ...No. Hello!", "...it goes round... why does it go round..."],
	"thessaly": ["Let me find my glasses. They're on my head, aren't they?", "...overdue... since the spring..."],
	"orin": ["Is it dark already? No? Then I'm still asleep, a little", "...seven... eight... there's a new one..."],
	"nettie": ["Quietly, love, the little ones have only just gone off", "...shoes, Pippa... both shoes..."],
	"zahra": ["Hm. The road's still there? Good. Sit, then", "...left at the red rock... left..."],
	"kito": ["Where are we? Oh! Here. I like here", "...that isn't a ridge..."],
	"lumi": ["Is there an encore? I can do an encore", "...sleep, long breath... la la..."],
	"moira": ["Can't you sleep, love? Come here a minute", "...she'll be all right... she's got the chin for it..."],
	"amabel": ["Is it leaking? It isn't leaking. Oh, good", "...load-bearing... that one's load-bearing..."],
	"bramble": ["Hungry? Sit. It's no trouble", "...another ten minutes... golden, I said..."],
	"garrick": ["Mm. You all right? ...Good", "...steady... steady now..."],
	"rowan": ["Halt! ...Sorry. Sorry. Good evening", "...nothing to report..."],
	"elowen": ["You came up in the dark? Warm your hands first", "...four chimneys... five... good night..."],
	"pippa": ["Is it a RACE?", "...I won... I WON..."],
	"tobin": ["...You found me again", "...shh... they're counting..."],
}
const TILL := 7.0                  # nobody's house is dark by day
const NAP := 25.0                  # minutes on the clock that somebody stays up when she's gone again
const NEAR := 6.0
## In the caravan's camp, from its middle: where the bedroll is, and which way the feet lie (to the fire).
const ROLLS := {"zahra": Vector3(-3.1, 0.02, -1.4), "lumi": Vector3(0.9, 0.02, -3.3), "kito": Vector3(3.5, 0.02, -0.5)}
## The blanket each of them has.
const QUILTS := {"pim": "f2b8c6", "odile": "b9a2d8", "marlow": "e0a84a", "vesper": "7f86c4", "wren": "9fd0c8", "juniper": "a9cf8f", "garrick": "a8705a", "zahra": "b8434f", "kito": "5f9fb0", "lumi": "9b86dc"}
const PANES := 24

const LAMPS := [Color("fff0b3"), Color("ffe08a"), Color("ffd27a")]   # the glass of the street lamps, and the citadel's windows
static var _some := false
static var hushed := false         # everybody has put their lamp out (the story does)
static var roused := {}            # id -> Town.minutes until which they stay up
static var _pane: ShaderMaterial

var player: CharacterBody3D
var _look := 0.0
var _inside := 0.0                 # how long she's been standing in a house that sleeps
var _where := ""
var _muttered := {}                # id -> the day it was
var _lit := PackedVector4Array()
var _goal := {}                    # building -> whether somebody has a light on


## Whether it's their time to sleep, wherever they are.
static func hours(id: String) -> bool:
	if not HOURS.has(id):
		return false
	var h := Town.hour()
	var from: float = HOURS[id][0]
	var till: float = HOURS[id][1]
	return (h >= from or h < till) if from > till else (h >= from and h < till)


## Asleep there, if that's where they spend the night.
static func abed(id: String, now: Array) -> bool:
	var night: Array = Town.NPCS[id].schedule[0]
	if not hours(id) or float(roused.get(id, -1.0)) > Town.minutes or now[0].begins_with("yours:"):
		return false
	return now[0] == "inside:" + Town.NPCS[id].home or (now[0] == night[1] and Town.NPCS[id].home == "" and not Stories.due(id))


static func rouse(id: String) -> void:
	roused[id] = Town.minutes + NAP


## Where they lie: [the middle of the bed, on its floor; which way it's turned; how high the mattress is;
## where they get in]. Empty when that's upstairs or behind a door, where nobody sees.
static func bed(id: String) -> Array:
	var home: String = Town.NPCS[id].home
	if home.begins_with("house"):
		var f := room(home)
		var at: Vector3 = f.at.call(2.65, 2.72)
		return [at, f.yaw, 0.5, f.at.call(1.55, 2.5)]
	if home == "tower_e":
		var f := room(home)
		return [f.at.call(2.55, 2.85), f.yaw, 0.55, f.at.call(1.45, 2.2)]
	if home == "observatory":
		var t := TownObservatory.tower()
		return [Town.center(home) + t.spot(TownObservatory.BED[0], TownObservatory.BED[1], 0.04), t.facing(TownObservatory.BED[0]) + PI / 2.0, 0.55, Town.center(home) + t.spot(TownObservatory.BED[0], 1.0, 0.04)]
	if home == "gate_e":
		return [Town.center(home) + TownGate.spot(home, 288.0, 2.32, 0.04), TownGate.facing(home, 288.0) + PI / 2.0, 0.55, Town.center(home) + TownGate.spot(home, 288.0, 1.3, 0.04)]
	if ROLLS.has(id):
		var camp: Array = Island.PEAK_SITES.camp
		var from: Vector3 = ROLLS[id]
		var at := Vector3(camp[0].x, camp[2], camp[0].y) + from
		var way := -from.slide(Vector3.UP).normalized()
		return [at, atan2(way.x, way.z), 0.13, at + way.cross(Vector3.UP) * 0.85]
	if id == "garrick":
		var at := Town._with_surface(Vector3(44.6, 0, -187.4))
		return [at, 0.5, 0.13, Town._with_surface(Vector3(45.6, 0, -187.6))]
	return []


## A house's one room: how it's turned, and at.call(aside, back) for a point on its floor, aside from the door.
static func room(home: String) -> Dictionary:
	var d: Array = Town.door(home)
	var mid := Town.center(home)
	var out: Vector3 = d[1]
	var side: Vector3 = -(Vector3(d[0]) - mid).slide(out).normalized()
	return {"yaw": atan2(out.x, out.z), "out": out, "side": side, "mid": mid, "at": func(aside: float, back: float) -> Vector3: return mid + side * aside - out * back}


## The glass of the town's windows: one material, which knows which house it's in.
static func pane() -> ShaderMaterial:
	if _pane:
		return _pane
	_pane = ShaderMaterial.new()
	_pane.shader = Shade.of("
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 houses[%d];           // middle x and z, and half as wide and deep
uniform float lit[%d];
uniform int many = 0;
uniform vec4 day : source_color = vec4(0.75, 0.90, 1.0, 0.45);
uniform vec4 lamp = vec4(1.2, 0.8, 0.5, 0.92);
uniform vec4 dark : source_color = vec4(0.13, 0.15, 0.27, 0.80);
uniform float night = 0.0;
varying flat float on;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float best = 0.6;
	on = 1.0;
	for (int i = 0; i < many; i++) {
		vec2 off = max(abs(at.xz - houses[i].xy) - houses[i].zw, vec2(0.0));
		float far = length(off);
		if (far < best) { best = far; on = lit[i]; }
	}
}
void fragment() {
	vec4 now = mix(day, mix(dark, lamp, on), night);
	ALBEDO = now.rgb;
	ALPHA = now.a;
}
" % [PANES, PANES])
	var houses := PackedVector4Array()
	for id: String in Town.BUILDINGS:
		var mid := Town.center(id)
		var size := Vector2(Town.BUILDINGS[id].size) * Town.TILE * 0.5
		houses.append(Vector4(mid.x, mid.z, size.x, size.y))
	_pane.set_shader_parameter("houses", houses)
	_pane.set_shader_parameter("many", houses.size())
	var lit := PackedFloat32Array()
	lit.resize(PANES)
	lit.fill(1.0)
	_pane.set_shader_parameter("lit", lit)
	return _pane


## Every lamp in town, out or lit again.
static func hush(on: bool, tree: SceneTree, some := false) -> void:
	hushed = on
	_some = some
	var k := 0
	for light: Node in tree.get_nodes_in_group("decor_light"):
		if light.has_meta("street"):
			k += 1
			if on and (not some or k % 3 > 0):
				light.set_meta("out", true)
			else:
				light.remove_meta("out")
	for glass: Color in LAMPS.slice(0, 2 if some and on else 3):
		var lamp := Palette.toon(glass, 1.0, true)
		lamp.albedo_color = Color("4a4f6e") if on else glass
		lamp.emission_energy_multiplier = 0.0 if on else 0.6


## Whether somebody in there has a light on. A lamp is left burning for whoever is still out.
static func light_in(building: String) -> bool:
	if hushed and (not _some or hash(building) % 3 > 0):
		return false
	var h := Town.hour()
	if h >= TILL and h < 17.0 or Festival.is_open():
		return true
	var lives := false
	var asleep := false
	for id: String in Town.NPCS:
		if Town.NPCS[id].home != building or not Town.here(id) or Hearts.stage(id) == "married":
			continue
		lives = true
		var now := Town.scheduled(id)
		if now[1] == "sleep":
			asleep = true
		elif now[0].get_slice(":", 1) == building:
			return true
	return not asleep if lives else h < 22.4 and h >= 5.5


func _ready() -> void:
	hushed = false
	for id: String in Town.BUILDINGS:
		_goal[id] = 1.0 if light_in(id) else 0.0
	_show(INF)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		for id: String in Town.BUILDINGS:
			_goal[id] = 1.0 if light_in(id) else 0.0
		for lamp: Node in get_tree().get_nodes_in_group("house_lamp"):
			if _goal[lamp.get_meta("house")] == 0.0:
				lamp.set_meta("out", true)
			elif lamp.has_meta("out"):
				lamp.remove_meta("out")
		if player:
			_visitor()
	_show(delta)


func _show(delta: float) -> void:
	var lit: PackedFloat32Array = pane().get_shader_parameter("lit")
	var i := 0
	var moved := false
	for id: String in Town.BUILDINGS:
		var to := move_toward(lit[i], _goal[id], delta * 0.8)
		moved = moved or to != lit[i]
		lit[i] = to
		i += 1
	if moved:
		pane().set_shader_parameter("lit", lit)


## The house she's standing in, on the ground floor, or "".
static func house_of(p: Vector3) -> String:
	for id: String in Town.BUILDINGS:
		var off := p - Town.center(id)
		var size := Vector2(Town.BUILDINGS[id].size) * Town.TILE * 0.5
		if absf(off.x) < size.x and absf(off.z) < size.y and off.y > -0.5 and off.y < 2.6:
			return id
	return ""


## Somebody is downstairs: whoever keeps the shop comes to see who, and so does anybody she has business with.
func _visitor() -> void:
	var here := player.global_position
	var house := house_of(here)
	if house != _where or player.controls_locked or player.resting != "":
		_where = house
		_inside = 0.0
	_inside += 0.5
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		var far := npc.global_position.distance_to(here)
		if roused.has(npc.id) and far < NEAR and float(roused[npc.id]) > Town.minutes:
			rouse(npc.id)              # not while she's still there
		if npc.abed == "bed" and far < 3.4 and int(_muttered.get(npc.id, 0)) != Town.day():
			_muttered[npc.id] = Town.day()
			npc.murmur(WORDS[npc.id][1], 4.0)
		elif npc.abed == "up" and _inside >= 1.5 and house == Town.NPCS[npc.id].home and (house != "" or far < 7.0):
			var keeps: bool = Shops.LIST.values().any(func(shop: Dictionary) -> bool: return shop.keeper == npc.id) or house in ["tower_e", "observatory", "gate_e", ""]
			if (keeps or Quests.npc_marker(npc.id) != "" or Chapter.current().get("npc", "") == npc.id) and (_inside > 6.0 or not get_viewport().get_camera_3d().is_position_in_frustum(npc.global_position + Vector3(0, 1.2, 0))):
				npc.wake(here)


# ---- What is in the bedrooms ----

## Where things stand in each house: [what, aside from the door, back from the middle, turned, height].
const COMMON := [["rug", 1.2, 1.7, 0.0], ["bubble_lamp", 1.62, 3.55, 0.0, 0.5], ["stool", 1.62, 3.55, 0.0], ["wardrobe", -0.6, 3.6, 0.0], ["pendant", 0.2, 0.0, 0.0, 2.9]]
const THINGS := {
	"house1": [["counter", 3.6, -0.8, -90.0], ["cake_stand", 3.6, -0.8, 0.0, 0.9], ["wood_stove", 3.5, -2.2, -90.0], ["table", 0.9, -2.3, 0.0], ["stool", 0.9, -1.5, 180.0], ["bread", 0.9, -2.3, 0.4, 0.78]],
	"house2": [["dress_form", 3.4, -0.4, -60.0], ["dress_form", 3.4, -1.5, -110.0], ["vanity", 3.3, -2.9, -90.0], ["folding_screen", -2.8, 2.6, 60.0], ["armchair", 0.8, -2.0, 60.0]],
	"house3": [["globe", 3.4, -0.4, 0.0], ["crate", 3.5, -1.6, 0.2], ["crate", 3.5, -2.4, -0.1], ["barrel", 3.5, -3.3, 0.0], ["armchair", 1.0, -2.2, 60.0], ["snow_globe", 3.5, -1.6, 0.3, 0.66]],
	"house4": [["writing_desk", 3.45, -1.4, -90.0], ["stool", 2.6, -1.4, 90.0], ["bookshelf", 3.6, -3.0, -90.0], ["grandfather_clock", -2.2, 3.6, 0.0], ["books", 3.45, -1.1, 0.4, 0.8]],
	"house5": [["hat_stand", 3.4, -0.5, 0.0], ["hat_stand", 3.4, -1.6, 0.8], ["sofa", 3.4, -2.9, -90.0], ["coffee_table", 2.2, -2.9, 90.0], ["gramophone", -2.2, 3.5, 0.0]],
	"house6": [["plant", 3.6, -0.4, 0.0], ["bed_lavender", 3.4, -1.6, 90.0], ["bed_moonpetal", 3.4, -2.9, 90.0], ["plant", -2.0, 3.6, 0.0], ["vase", -2.6, 3.6, 0.0], ["armchair", 0.9, -2.0, 60.0]],
}
const RISE := 0.036


## Everything in one house, through `put` (type, where, turned), which town_view gives.
static func furnish(home: String, put: Callable) -> void:
	var f := room(home)
	put.call("bed", f.at.call(2.65, 2.72) + Vector3(0, RISE, 0), f.yaw)
	for one: Array in COMMON + THINGS[home]:
		var type: String = one[0]
		if not Decor.ITEMS.has(type):
			continue
		put.call(type, f.at.call(one[1], one[2]) + Vector3(0, RISE + (float(one[4]) if one.size() > 4 else 0.0), 0), f.yaw + (deg_to_rad(one[3]) if absf(one[3]) > 3.0 else one[3]) * signf(f.side.dot(Vector3(f.out.z, 0, -f.out.x))))


## A straw mattress and a pillow on the ground, for those who sleep under the sky.
static func roll(id: String) -> Node3D:
	var root := Node3D.new()
	var cloth := Color(QUILTS[id])
	root.add_child(Palette.plain_box(Vector3(0.92, 0.10, 2.05), Color("e8dcc4"), Vector3(0, 0.05, 0)))
	root.add_child(Palette.plain_box(Vector3(0.96, 0.03, 1.3), cloth.darkened(0.12), Vector3(0, 0.11, 0.38)))
	var pillow := Palette.plain_cyl(0.10, 0.10, 0.62, cloth.lightened(0.5), Vector3(0, 0.15, -0.80))
	pillow.rotation.z = PI / 2
	root.add_child(pillow)
	return root


## The blanket over somebody: a soft hill from the chest to over the toes; `tall` is how high they carry their head.
static func quilt(id: String, tall: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := Color(QUILTS.get(id, "c9b6ff"))
	var long := minf(tall + 0.02, 1.46)
	var across := 12
	var down := 14
	var p := func(i: int, j: int) -> Vector3:
		var u := i / float(across) * 2.0 - 1.0
		var v := j / float(down)
		var body := lerpf(0.37, 0.20, v) + 0.05 * exp(-pow((v - 0.93) / 0.05, 2.0))
		var y := body * pow(maxf(1.0 - pow(absf(u) / 0.86, 2.6), 0.0), 0.62)
		y *= smoothstep(1.0, 0.95, v)
		y += 0.012 * sin(u * 9.0 + v * 4.0) * (1.0 - absf(u)) + 0.02
		return Vector3(u * 0.56, y - (0.16 * smoothstep(0.86, 1.0, absf(u))), v * long)
	for j in down:
		for i in across:
			var patch := (i / 3 + j / 3) % 2 == 0
			var tone := cloth if patch else cloth.lightened(0.28)
			if j == 0:
				tone = Color("fff8ec")       # the sheet, turned back
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_color(tone)
				st.add_vertex(p.call(i + q.x, j + q.y))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Palette.vertex_paint()
	return mi
