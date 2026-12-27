class_name Skyworks
extends Node3D
## What Amabel Quince makes for Moonwell: the drawing table where it begins, and then the things that fly.
## Each begins with a request of hers (quests.gd). What it wants is put on the table, and then there's
## something to do about it. Everything is kept as flags: "<job>:made" once the table has had what it wants.
##
## Touched things are tagged "story|sky:<what>" (build_system.gd asks hint() and use()).

const TABLE := Vector3(9.9, 3.0, -112.7)
const JOBS := ["bird", "tram", "dock", "sky"]
const QUEST := {"bird": "amabel_bird", "tram": "amabel_tram", "dock": "amabel_dock", "sky": "amabel_sky"}
const WANTS := {
	"bird": {"copper_leaf": 4, "moon_silk": 3, "moon_glass": 8},
	"tram": {"copper_leaf": 8, "moon_silk": 8, "glowing_lantern": 4, "starmetal_ingot": 6},
	"dock": {"timber_frame": 10, "starmetal_ingot": 10, "stormglass": 8, "moonsilver_bar": 3},
	"sky": {"starmetal_ingot": 20, "aether_foam": 8, "stormglass": 14, "astral_elixir": 4, "elder_sap": 24},
}
const MADE := {
	"bird": "It's folded, and riveted, and it's got a face. It only wants letting go",
	"tram": "The ribbon's wound. It wants tying in three places: by the plaza, at the overlook, and at the cable car",
	"dock": "It's all cut and numbered. But first she'd like to know what everybody would take up there",
	"sky": "That's all of it. It wants a night, and the plaza, and everybody",
}
const FLOCK := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float awake = 1.0;
varying float brass;
vec3 along(float a, vec4 c) {
	return vec3(cos(a) * mix(24.0, 50.0, c.r), 17.5 + c.g * 9.0 + sin(a * 2.0 + c.b * 6.28) * 2.2, -116.0 + sin(a) * mix(26.0, 48.0, fract(c.r * 7.3)));
}
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	brass = UV2.x;
	float way = c.a > 0.5 ? 1.0 : -1.0;
	float a = way * TIME * mix(0.07, 0.12, c.b) + c.g * 6.28;
	vec3 at = along(a, c);
	vec3 f = normalize(along(a + way * 0.02, c) - at);
	vec3 r = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
	vec3 u = cross(r, f);
	float beat = sin(TIME * (6.0 + c.r * 3.0) + c.b * 40.0) * smoothstep(-0.3, 0.6, sin(TIME * 0.6 + c.g * 30.0));
	vec3 v = VERTEX;
	v.y += abs(v.x) * (beat * 0.75 + 0.15);
	v *= awake * 1.9;
	NORMAL = normalize(r * NORMAL.x + u * NORMAL.y - f * NORMAL.z);
	VERTEX = at + r * v.x + u * v.y - f * v.z;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	METALLIC = brass * 0.5;
	ROUGHNESS = mix(0.8, 0.35, brass);
	EMISSION = ALBEDO * 0.12;
}"""

## Where the ribbon is tied: the two stops, and the overlook, that it goes above.
const TIES := [Vector3(-28.5, 0.0, -82.4), Vector3(-8.6, 6.0, -143.2), Vector3(88.0, 10.2, -166.0)]

## The sheets of paper: by whose door, and what's been written on them.
const PAPERS := [
	["bakery", ["What would you take up there?", "An oven.  B.\n\nA chair, for whoever's waiting for the oven.  B.\n\nMY FROG  (in crayon)\nAND MINE  (in another crayon)\n\nEnough buns for the first night, for anybody who's frightened. You can't be frightened with your mouth full.  B."]],
	["observatory", ["What would you take up there?", "My good chart. And the bad one, which is prettier.  O. Starling\n\nSomebody to say good evening to.  O.S.\n\nA clock, if I may. It needn't be right.  C. Hale\n\nA blanket, for Orin, who won't have thought of it.  Thessaly W."]],
	["gate", ["What would you take up there?", "A lamp, so that people up there can see which way home is.  R. Thorne\n\nAlso so that we can see them.  R.T.\n\nA door. I know that there isn't a wall. People like to be let in.  Sunniva\n\nCAN'T WE JUST TAKE MOONWELL?  Pippa"]],
]
const HERS := ["(folded up very small)", "What I'd take up there:\n\nI don't want to put this on a wall.\n\nThere was one before, you know. A city that flew. It's in all the books, at home. It went up because it was better than everybody, and it drank up whatever was underneath it, so as to stay there. And one day it had had it all. They teach it as arithmetic.\n\nI think that it was only lonely.\n\nSo what I'd take is everybody. Or else I shan't go."]

var main: Node
var tram := PetalTram.new()
var dock := AirDock.new()
var high := Highbloom.new()
var _ribbon: Node3D
var _paint: ShaderMaterial
var _table: Node3D
var _work := {}                  # job -> what of it lies about on the table
var _flock: MultiMeshInstance3D
var _ties: Array[Node3D] = []
var _sheets: Array[Node3D] = []
var _look := 0.0


func _ready() -> void:
	_paint = TownGrowth._material(TownKit.PAINT)
	_make_table()
	_make_flock()
	for i in TIES.size():
		_ties.append(_make_tie(i))
	tram.main = main
	add_child(tram)
	dock.main = main
	add_child(dock)
	high.main = main
	add_child(high)
	_ribbon = _make_ribbon()
	for i in PAPERS.size():
		_sheets.append(_make_sheet(i))


## Another game's been opened: nobody's halfway to anywhere, and what's there in this one is there at once,
## because she may be standing on it.
func start_over() -> void:
	for id: String in main.build.settlers._here:
		main.build.settlers._get_out(id)
	tram.riding = -1
	tram._rush = 1.0
	tram._aboard = [{}, {}]
	if dock.riding >= 0:
		dock._off()
	for i in 2:
		dock._moor(i)
	high.lift = 1.0
	high.coming = false
	high.position = Highbloom.MIDDLE
	high._see()
	tram._show_what_is()
	dock._show_what_is()
	_catch_up()


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.3
	_catch_up()


func _catch_up() -> void:
	var here := Town.here("amabel")
	_table.visible = here
	_table.get_node("Touch").collision_layer = 3 if here else 0
	for what: String in _work:
		_work[what].visible = StoryState.has_flag(what + ":made") and not StoryState.has_flag("town:" + {"bird": "birds", "tram": "tram", "dock": "dock", "sky": "high"}[what])
	_flock.visible = StoryState.has_flag("town:birds")
	var asked := StoryState.has_flag("sky:made") and not StoryState.has_flag("town:high") and not high.coming
	_ribbon.visible = asked
	_ribbon.get_node("Touch").collision_layer = 3 if asked else 0
	for i in _ties.size():
		var on := StoryState.has_flag("tram:made") and not StoryState.has_flag("town:tram")
		_ties[i].visible = on
		_ties[i].get_node("Touch").collision_layer = 3 if on else 0
		_ties[i].get_node("Bow").visible = StoryState.has_flag("tram:tie%d" % i)
	for i in _sheets.size():
		var up := StoryState.has_flag("dock:made") and not StoryState.has_flag("town:dock_told")
		_sheets[i].visible = up
		_sheets[i].get_node("Touch").collision_layer = 3 if up else 0
	var h := Town.hour()
	_flock.material_override.set_shader_parameter("awake", smoothstep(5.4, 6.4, h) * (1.0 - smoothstep(20.4, 21.4, h)))


# ---- what she can do ----

## What Amabel has asked for and hasn't had yet, or "".
static func job() -> String:
	for one: String in JOBS:
		if Quests.is_active(QUEST[one]) and not StoryState.has_flag(one + ":made"):
			return one
	return ""


func hint(what: String) -> String:
	if what == "ribbon":
		return "E  Take hold of it, with everybody" if _dark() else "After dark, she said. Everybody's coming"
	if what.begins_with("paper"):
		return "E  Read what's been written on it"
	if what.begins_with("tie"):
		return "It holds" if StoryState.has_flag("tram:" + what) else "E  Tie the ribbon of light, in a bow"
	if what != "table":
		return ""
	var one := job()
	if one != "":
		var missing: Dictionary = Factory.bag_missing(WANTS[one])
		if missing.is_empty():
			return "E  Put it all on the drawing table"
		var parts := []
		for item: String in missing:
			parts.append("%d %s" % [missing[item], Factory.ITEMS[item].name])
		return "It still wants %s" % ", ".join(parts)
	if StoryState.has_flag("bird:made") and not StoryState.has_flag("town:birds"):
		return "E  Wind it up, and let it go"
	if StoryState.has_flag("dock:made") and not StoryState.has_flag("town:dock") and range(3).all(func(i: int) -> bool: return StoryState.has_flag("dock:paper%d" % i)):
		return "E  Unfold the sheet that's been folded up very small"
	return "Forty sheets of paper, and every one of them has a flower in the corner"


func use(what: String) -> void:
	if what == "ribbon":
		if _dark() and not StoryState.has_flag("town:high"):
			_the_night()
		return
	if what.begins_with("paper"):
		main._page_panel.open(PAPERS[what.trim_prefix("paper").to_int()][1])
		StoryState.set_flag("dock:" + what)
		return
	if what.begins_with("tie"):
		if StoryState.has_flag("tram:" + what):
			return
		StoryState.set_flag("tram:" + what)
		Sound.at("made", TIES[what.trim_prefix("tie").to_int()] + Vector3(0, 1.2, 0), -4.0)
		var left := 3 - range(3).filter(func(i: int) -> bool: return StoryState.has_flag("tram:tie%d" % i)).size()
		if left > 0:
			main.build.say("It pulls, just a little, like somebody holding your hand. %s to go" % ["", "One", "Two"][left])
		else:
			_first_tram()
		return
	if what != "table":
		return
	var one := job()
	if one != "":
		if not Factory.bag_missing(WANTS[one]).is_empty():
			return
		Factory.spend(WANTS[one])
		StoryState.set_flag(one + ":made")
		Sound.at("made", TABLE + Vector3(0, 1.4, 0), -4.0)
		main.build.say(MADE[one])
	elif StoryState.has_flag("bird:made") and not StoryState.has_flag("town:birds"):
		_let_go()
	elif hint("table").begins_with("E  Unfold"):
		main._page_panel.open(HERS)
		StoryState.set_flag("dock:hers")
		main._page_panel.closed.connect(_put_out_the_dock, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _put_out_the_dock() -> void:
	StoryState.set_flag("town:dock")
	dock._show_what_is()
	_catch_up()
	var a := AirDock.FROM
	var out := AirDock.WAY
	var side := out.cross(Vector3.UP)
	Sound.play("swell", -8.0)
	main._scene.environment = null
	main._scene.kept = "The dock, the first evening"
	main._scene.play([
		{"from": a - out * 4.0 + side * 6.0 + Vector3(0, 3.4, 0), "to": a - out * 1.0 + side * 7.0 + Vector3(0, 2.6, 0), "look": a + out * 7.0 + Vector3(0, 0.8, 0), "time": 6.0, "fov": 52.0, "text": "It's a jetty. There isn't any water. Rowan has looked under it twice."},
		{"from": a + out * 2.2 - side * 0.7 + Vector3(0, 2.1, 0), "to": a + out * 3.0 - side * 0.5 + Vector3(0, 1.9, 0), "look": dock.swans[0].global_position + Vector3(0, 0.6, 0), "time": 6.0, "fov": 46.0, "text": "She made two, so that neither of them would be by itself."},
	])


func _let_go() -> void:
	var bird := MeshInstance3D.new()
	bird.mesh = bird_mesh()
	bird.material_override = _paint
	bird.set_instance_shader_parameter("tall", 60.0)
	bird.position = TABLE + Vector3(0, 1.45, 0)
	bird.scale = Vector3.ONE * 0.8
	bird.visible = false
	add_child(bird)
	var top := TABLE + Vector3(-9, 17, 14)
	var fly := func():
		StoryState.set_flag("town:birds")
		_catch_up()
		bird.visible = true
		Sound.play("swell", -9.0)
		var tw := bird.create_tween()
		tw.tween_property(bird, "position", TABLE + Vector3(-1.0, 3.0, 3.0), 1.5).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(bird, "rotation:y", 2.6, 1.5)
		tw.tween_property(bird, "position", top, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(bird.queue_free)
	main._scene.environment = null
	main._scene.kept = "The first one, over the plaza"
	main._scene.play([
		{"from": TABLE + Vector3(-2.6, 1.9, 2.4), "to": TABLE + Vector3(-2.0, 1.8, 2.0), "look": TABLE + Vector3(0, 1.35, 0), "time": 3.2, "fov": 42.0, "text": "It's got forty-one parts. Forty of them are to make it fly. One of them is so that it looks pleased about it."},
		{"from": TABLE + Vector3(-1.8, 1.7, -2.6), "to": TABLE + Vector3(-1.5, 1.9, -2.2), "look": TABLE + Vector3(0, 1.6, 0), "look_to": top, "time": 5.5, "fov": 55.0, "at": 0.3, "act": fly, "text": ""},
		{"from": Vector3(13, 9, -72), "to": Vector3(8, 13, -76), "look": Vector3(-8, 22, -122), "look_to": Vector3(-14, 25, -118), "time": 6.5, "fov": 58.0, "text": "By teatime there are fourteen of them. They've begun taking people's letters, and nobody told them to."},
	])


static func _dark() -> bool:
	return (Town.hour() >= 19.5 or Town.hour() < 4.0) and not Festival.is_open()


## The end of a ribbon, by the fountain, going up out of sight.
func _make_ribbon() -> Node3D:
	var on := Node3D.new()
	on.position = Town.PLAZA + Vector3(0, 0, 6.6)
	add_child(on)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.GLOW)
	for i in 14:
		var a := i * 0.5
		var b := (i + 1) * 0.5
		TownKit.tube(st, Vector3(sin(a) * 0.12, 0.5 + 0.35 * i, cos(a) * 0.12), Vector3(sin(b) * 0.12, 0.85 + 0.35 * i, cos(b) * 0.12), 0.05, 0.05, Color("ffc4de") if i % 2 else Color("d8c8ff"), 7)
	TownKit.tube(st, Vector3(sin(7.0) * 0.12, 5.4, cos(7.0) * 0.12), Vector3(0, 90, -60), 0.05, 0.02, Color("ffd8ea"), 6)
	_piece(st, on)
	var body := StaticBody3D.new()
	body.name = "Touch"
	body.set_meta("story", "sky:ribbon")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.8, 2.4, 0.8)
	shape.position.y = 1.2
	body.add_child(shape)
	on.add_child(body)
	return on


## The whole town, and one end of a ribbon each.
func _the_night() -> void:
	var c := Town.PLAZA
	var folk: Array[Node3D] = []
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id != "moira" or StoryState.has_flag("chapter_8"):
			if Town.here(npc.id) and not Town.NPCS[npc.id].get("caravan", false) or npc.is_visible_in_tree():
				folk.append(npc)
	var strands := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.GLOW)
	var knot := Vector3(0, 13.0, 0)
	var amabel: Node3D
	for i in folk.size():
		var a := PI * 0.5 + (i + 1.0) * TAU / (folk.size() + 1.0)
		var at := c + Vector3(cos(a), 0, sin(a)) * (6.4 + 1.5 * (i % 2))
		at.y = Island.height(at.x, at.z) + 0.02
		folk[i].visible = true
		folk[i].pose(at, c - at)
		if folk[i].id == "amabel":
			amabel = folk[i]
		_strand(st, at - c + Vector3(0, 1.15, 0) + (c - at).slide(Vector3.UP).normalized() * 0.35, knot, [Color("ffc4de"), Color("d8c8ff"), Color("ffe8b8")][i % 3], i)
	var player: CharacterBody3D = main.player
	player.global_position = c + Vector3(0, 0.05, 6.6)
	player._model.rotation.y = 0.0
	_strand(st, Vector3(0, 1.2, 6.2), knot, Color("ffe0ee"), 3)
	TownKit.tube(st, knot, Vector3(0, 210, -160), 0.10, 0.04, Color("ffe0ee"), 7)
	strands.mesh = st.commit()
	strands.material_override = _paint
	strands.position = c
	strands.set_instance_shader_parameter("tall", 900.0)
	add_child(strands)
	_ribbon.visible = false
	_paint.set_shader_parameter("night", 1.0)
	high.lift = 0.0
	high.coming = true
	high._open = 0.0
	high._see()
	var m := Highbloom.MIDDLE
	var her: Vector3 = amabel.global_position if amabel else c
	var to := (c - her).slide(Vector3.UP).normalized()
	var rise := func():
		Sound.play("song_harp", -8.0)
		Sound.play("swell", -4.0)
		high.create_tween().tween_property(high, "lift", 1.0, 10.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var done := func():
		high.lift = 1.0
		high.coming = false
		StoryState.set_flag("town:high")
		strands.queue_free()
		for npc in folk:
			npc.unpose()
		_catch_up()
	Music.moment("long_song", 60.0)
	main._scene.environment = null
	main._scene.kept = "The night we lifted it"
	main._scene.play([
		{"from": c + Vector3(-5.0, 6.8, 17.0), "to": c + Vector3(-3.0, 5.0, 14.0), "look": c + Vector3(0, 2.6, 0), "time": 7.0, "fov": 54.0, "text": "Everybody has the end of a ribbon. Nobody's been told how hard to pull."},
		{"from": her + to * 2.3 + to.cross(Vector3.UP) * 0.7 + Vector3(0, 1.45, 0), "to": her + to * 1.9 + to.cross(Vector3.UP) * 0.5 + Vector3(0, 1.45, 0), "look": her + Vector3(0, 1.36, 0), "time": 6.5, "fov": 36.0, "at": 0.0, "act": func(): if amabel: amabel.speaking = true,
			"text": "“It isn't heavy,” says Amabel. “It's only that nobody's ever asked it nicely.”"},
		{"from": c + Vector3(-1.2, 2.2, 8.4), "to": c + Vector3(-0.8, 1.7, 9.0), "look": c + Vector3(0, 2.4, 0), "look_to": c + Vector3(0, 22, -50), "time": 6.0, "fov": 60.0, "at": 0.0, "act": func(): if amabel: amabel.speaking = false, "text": "“Ready?” says Isolde. And they all say, “Up you come.”"},
		{"from": m + Vector3(104, 26, 78), "to": m + Vector3(88, 28, 80), "look": m + Vector3(0, -70, 0), "look_to": m + Vector3(0, 10, 0), "time": 11.0, "fov": 55.0, "at": 0.0, "act": rise, "text": "And behind the mountain, a thing that had been folded up in somebody's sleeve for ten years came undone."},
		{"from": m + Vector3(78, 15, 26), "to": m + Vector3(70, 10, 34), "look": m + Vector3(20, 6, 0), "time": 8.0, "fov": 58.0, "text": "It didn't drink anything. It didn't ask for anything. It opened, and it stayed."},
		{"from": c + Vector3(1.5, 1.6, 12.5), "to": c + Vector3(0.6, 2.0, 14.0), "look": c + Vector3(0, 74, -110), "time": 7.0, "fov": 60.0, "at": 0.0, "act": done, "text": "From the plaza you can't see it at all. Only a star, over the mountain, that wasn't there yesterday. And it's theirs."},
	])
	main._scene.ended.connect(Township.crown, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


## A ribbon from somebody's hands: flat, turning over as it goes, and not pulled tight.
func _strand(st: SurfaceTool, a: Vector3, b: Vector3, dye: Color, own: int) -> void:
	TownKit.kind(st, TownKit.MATTE)
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var last := []
	for k in 29:
		var t := k / 28.0
		var over := t * 7.0 + own * 1.3
		var across := side * cos(over) + up * sin(over)
		var at := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.85, 0) + side * sin(t * 9.0 + own) * 0.10 * sin(t * PI)
		var now := [at - across * 0.026, at + across * 0.026, across.cross(way)]
		if k > 0:
			st.set_color(dye.lightened(0.15) if k % 2 == 0 else dye)
			for c: Array in [[last, 0], [last, 1], [now, 1], [last, 0], [now, 1], [now, 0]]:
				st.set_normal(c[0][2])
				st.add_vertex(c[0][c[1]])
		last = now
	TownKit.kind(st, TownKit.GLOW)


func _first_tram() -> void:
	StoryState.set_flag("town:tram")
	tram._clock = tram._round() - 9.0                # one of them's on its way in to the plaza
	tram._show_what_is()
	_catch_up()
	var car := func(k: float) -> Vector3: return tram.where(tram._round() - 9.0 + k)[0]
	var a: Vector3 = PetalTram.STOPS[0]
	Sound.play("swell", -7.0)
	main._scene.environment = null
	main._scene.kept = "The first tram, coming in over the roofs"
	main._scene.play([
		{"from": Vector3(-14, 13, -70), "to": Vector3(-15, 9, -73), "look": car.call(1.5) + Vector3(0, 1, 0), "look_to": car.call(5.5) + Vector3(0, 1, 0), "time": 5.5, "fov": 58.0, "text": "There's nothing up there to hold it. There's a bow at each end, and one in the middle."},
		{"from": a + Vector3(7.5, 1.9, 6.5), "to": a + Vector3(5.8, 1.9, 5.4), "look": a + Vector3(0, 2.2, 0), "time": 5.0, "fov": 55.0, "text": "By four o'clock there's a queue. It's the sort where everybody says, 'No, you first.'"},
		{"from": Vector3(10, 47, -70), "to": Vector3(26, 46, -84), "look": Vector3(4, 22, -124), "look_to": Vector3(24, 22, -132), "time": 6.0, "fov": 60.0, "text": "And none of them had ever seen their own roofs."},
	])


# ---- what it looks like ----

## A sheet of paper on a stand, by somebody's door, with a pencil on a string.
func _make_sheet(i: int) -> Node3D:
	var on := Node3D.new()
	var d: Array = Town.door("gate_e" if PAPERS[i][0] == "gate" else PAPERS[i][0])
	var out: Vector3 = d[1]
	on.position = Vector3(d[0]) + out * 1.5 + out.cross(Vector3.UP) * 2.0 if PAPERS[i][0] != "gate" else Vector3(5.6, 0, -68.4)
	on.rotation.y = atan2(out.x, out.z) if PAPERS[i][0] != "gate" else PI
	add_child(on)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		TownKit.tube(st, Vector3(0.34 * s, 0, 0.10), Vector3(0.10 * s, 1.75, 0), 0.028, 0.022, TownKit.GOLD, 7)
	TownKit.tube(st, Vector3(0, 0, -0.45), Vector3(0, 1.7, -0.02), 0.028, 0.022, TownKit.GOLD, 7)
	var board := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 1.22, 0.08))
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, board, Vector3(0.70, 0.86, 0.03), Color("a8745a"))
	Masonry.box(st, board * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, 0, 0.02)), Vector3(0.60, 0.76, 0.01), Color("fffaf0"))
	Masonry.box(st, board * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, 0.29, 0.028)), Vector3(0.44, 0.03, 0.004), Color("7a5a9a"))
	for k in 6:
		Masonry.box(st, board * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(-0.05 + 0.04 * (k % 3), 0.18 - 0.085 * k, 0.028)), Vector3(0.40 - 0.06 * (k % 3), 0.016, 0.004), [Color("6a7ab0"), Color("b05a7a"), Color("5a8a6a")][k % 3])
	TownKit.tube(st, board * Vector3(0.28, -0.36, 0.05), board * Vector3(0.34, -0.60, 0.05), 0.014, 0.014, Color("ffcf5a"), 6)
	_piece(st, on)
	var body := StaticBody3D.new()
	body.name = "Touch"
	body.set_meta("story", "sky:paper%d" % i)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.8, 1.8, 0.6)
	shape.position.y = 0.9
	body.add_child(shape)
	on.add_child(body)
	return on


## A brass hook in the ground, with a bow on it once it's been tied.
func _make_tie(i: int) -> Node3D:
	var on := Node3D.new()
	on.position = TIES[i]
	add_child(on)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.BRASS)
	Masonry.lathe(st, Vector3(0, -0.4, 0), [[0.0, 0.24], [0.44, 0.24], [0.52, 0.08], [1.3, 0.05], [1.36, 0.09], [1.42, 0.0]], TownKit.GOLD, 14)
	TownKit.ring(st, Vector3(0, 1.16, 0), 0.15, 0.03, Vector3.BACK, TownKit.GOLD, 20)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, Vector3(0, 1.16, 0), Vector3.ONE * 0.05, Color("ffc4de"), 8)
	_piece(st, on)
	var bow := SurfaceTool.new()
	bow.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(bow, TownKit.GLOW)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.05, 0.05]:
			TownKit.tri(bow, Vector3(0, 1.16, z), Vector3(0.42 * s, 1.36, z), Vector3(0.44 * s, 1.02, z), Vector3(0, 0, signf(z)), Color("ffb0d2"))
			TownKit.tri(bow, Vector3(0, 1.14, z), Vector3(0.24 * s, 0.62, z * 2.0), Vector3(0.10 * s, 0.58, z * 2.0), Vector3(0, 0, signf(z)), Color("ffc8e0"))
	TownKit.tube(bow, Vector3(0, 1.2, 0), Vector3(0, 44.0, 0), 0.025, 0.0, Color("ffc4de"), 5)
	_piece(bow, on).name = "Bow"
	var body := StaticBody3D.new()
	body.name = "Touch"
	body.set_meta("story", "sky:tie%d" % i)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.9, 1.7, 0.9)
	shape.position.y = 0.85
	body.add_child(shape)
	on.add_child(body)
	return on


func _make_table() -> void:
	_table = Node3D.new()
	_table.position = TABLE
	add_child(_table)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		TownKit.tube(st, Vector3(0.72 * s, 0, 0.30), Vector3(0.62 * s, 1.0, -0.02), 0.035, 0.03, TownKit.GOLD)
		TownKit.tube(st, Vector3(0.72 * s, 0, -0.36), Vector3(0.62 * s, 0.94, 0.02), 0.035, 0.03, TownKit.GOLD)
		TownKit.ball(st, Vector3(0.72 * s, 0.03, 0.30), Vector3.ONE * 0.06, TownKit.ROSE_GOLD, 8)
		TownKit.ball(st, Vector3(0.72 * s, 0.03, -0.36), Vector3.ONE * 0.06, TownKit.ROSE_GOLD, 8)
	TownKit.tube(st, Vector3(-0.68, 0.35, -0.02), Vector3(0.68, 0.35, -0.02), 0.025, 0.025, TownKit.GOLD)
	var top := Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0, 1.04, 0))       # it slopes down to her side of it
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, top, Vector3(1.70, 0.06, 1.05), Color("a8745a"))
	Masonry.box(st, top * Transform3D(Basis(), Vector3(0, 0.055, -0.49)), Vector3(1.70, 0.05, 0.05), Color("8a5a48"))
	var sheets := [[Vector3(-0.30, 0.036, 0.02), 0.06, Vector2(0.86, 0.66), Color("fff8ea")], [Vector3(0.42, 0.041, 0.10), -0.16, Vector2(0.62, 0.52), Color("e4f0fb")], [Vector3(0.30, 0.046, -0.24), 0.10, Vector2(0.46, 0.30), Color("ffeef4")]]
	for one: Array in sheets:
		var on := top * Transform3D(Basis(Vector3.UP, one[1]), one[0])
		Masonry.box(st, on, Vector3(one[2].x, 0.006, one[2].y), one[3])
		for i in 5:
			Masonry.box(st, on * Transform3D(Basis(Vector3.UP, 0.5 * i), Vector3(0, 0.005, 0)), Vector3(one[2].y * 0.7, 0.003, 0.010), Color("8f9ad0"))
		TownKit.flower(st, on * Vector3(one[2].x * 0.40, 0.010, one[2].y * 0.36), top.basis.y, 0.05, Color("ff9cc6"))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, top * Vector3(0.80, 0.02, 0.42), top * Vector3(0.80, 0.62, 0.36), 0.02, 0.016, TownKit.GOLD)
	TownKit.tube(st, top * Vector3(0.80, 0.62, 0.36), top * Vector3(0.52, 0.72, 0.16), 0.016, 0.016, TownKit.GOLD)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, top * Vector3(0.50, 0.68, 0.14), Vector3.ONE * 0.075, Color("ffe2a8"), 10)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(1.12, 0, 0.15), [[0.0, 0.16], [0.42, 0.19], [0.44, 0.20], [0.45, 0.0]], Color("c98aa8"), 12)
	for i in 6:
		var foot := Vector3(1.12 + 0.07 * cos(i * 1.1), 0.40, 0.15 + 0.07 * sin(i * 1.1))
		TownKit.tube(st, foot, foot + Vector3(0.10 * cos(i * 1.1), 0.52 + 0.05 * (i % 3), 0.10 * sin(i * 1.1)), 0.035, 0.035, [Color("fff6e0"), Color("dfeaf8"), Color("ffe6ee")][i % 3], 7)
	_piece(st, _table)
	for what: String in JOBS:
		var on := Node3D.new()
		_table.add_child(on)
		_work[what] = on
		on.position = Vector3(-0.35, 1.18, 0.02)
	var bird := MeshInstance3D.new()
	bird.mesh = bird_mesh()
	bird.material_override = _paint
	bird.scale = Vector3.ONE * 0.8
	bird.position.y = 0.18
	_work.bird.add_child(bird)
	var coil := SurfaceTool.new()
	coil.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(coil, TownKit.GLOW)
	for i in 4:
		TownKit.ring(coil, Vector3(0, 0.05 * i, 0), 0.20 - 0.02 * i, 0.028, Vector3.UP, Color("ffc4de"), 20)
	_piece(coil, _work.tram)
	var body := StaticBody3D.new()
	body.name = "Touch"
	body.set_meta("story", "sky:table")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.8, 1.3, 1.0)
	shape.position.y = 0.65
	body.add_child(shape)
	_table.add_child(body)


func _piece(st: SurfaceTool, on: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", 400.0)
	on.add_child(mi)
	return mi


## A bird of folded paper and brass, a metre across, flying toward -Z.
static func bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paper := Color("fff8ee")
	var shade := Color("ffd6e4")
	TownKit.kind(st, TownKit.MATTE)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0.3 * s, 0.9, 0.0).normalized()
		TownKit.tri(st, Vector3(0, 0.05, -0.16), Vector3(0.52 * s, 0.10, 0.02), Vector3(0, 0.02, 0.16), n, paper)
		TownKit.tri(st, Vector3(0.22 * s, 0.06, -0.08), Vector3(0.56 * s, 0.10, 0.16), Vector3(0.10 * s, 0.03, 0.12), n, shade)
		TownKit.tri(st, Vector3(0, 0.08, -0.20), Vector3(0.07 * s, 0.0, 0.0), Vector3(0, -0.08, -0.02), Vector3(s, 0, 0), paper)
		TownKit.tri(st, Vector3(0, 0.06, 0.24), Vector3(0.07 * s, 0.0, 0.0), Vector3(0, -0.08, -0.02), Vector3(s, 0, 0), shade)
		TownKit.tri(st, Vector3(0, 0.04, 0.16), Vector3(0.13 * s, 0.10, 0.44), Vector3(0, 0.12, 0.38), n, paper)
	TownKit.tri(st, Vector3(-0.03, 0.02, -0.14), Vector3(0.03, 0.02, -0.14), Vector3(0, 0.20, -0.32), Vector3(0, 0.4, -1).normalized(), paper)
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, Vector3(0, 0.19, -0.31), Vector3(0, 0.15, -0.45), 0.024, 0.004, TownKit.GOLD, 6)
	TownKit.ball(st, Vector3(0, 0.19, -0.31), Vector3.ONE * 0.036, TownKit.GOLD, 8)
	TownKit.ring(st, Vector3(0, 0.0, 0.02), 0.075, 0.012, Vector3.BACK, TownKit.ROSE_GOLD, 14)
	return st.commit()


func _make_flock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bird_mesh()
	mm.instance_count = 14
	for i in 14:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), i / 14.0, rng.randf(), i % 2))
	_flock = MultiMeshInstance3D.new()
	_flock.multimesh = mm
	_flock.material_override = TownGrowth._material(FLOCK)
	_flock.custom_aabb = AABB(Vector3(-56, 10, -170), Vector3(112, 34, 110))
	_flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flock)
