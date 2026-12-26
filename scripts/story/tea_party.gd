class_name TeaParty
extends CanvasLayer
## Tea at her own table: up to three friends come when they are asked, sit wherever there is a chair, and
## say what one says over tea. Once a day, and there is nothing to get right.

const HEARTS := 3
const GUESTS := 3
const REACH := 2.8           # metres from the pot that still count as at the table
const HOURS := [7.0, 21.0]
const SAYS := {
	"pim": ["You made it, and I didn't have to carry a single tray! Is this what customers feel like? It's WONDERFUL.", "I'm not going to say anything about the crumb. It's a lovely crumb. I said something about the crumb."],
	"odile": ["You've put out the good cups. One can tell everything about a house from that. This is a kind one.", "I shall have a second. And you may tell people that I had a third."],
	"marlow": ["In my own chair, at somebody's own table. You'd be surprised how few of those there have been. This one's going on the list.", "I didn't bring anything to sell. I want that noted. I brought myself, at a loss."],
	"vesper": ["I was told that this is an appointment with nothing on the agenda. I read it four times. I'm extremely happy.", "It's twenty past. I don't know past what. How marvellous."],
	"wren": ["Everybody's sitting in hats! Indoors! At a TABLE! This is the best day of my life since Tuesday!", "I'm holding the cup with BOTH hands! It's like holding a little warm animal!"],
	"juniper": ["The leaves in this were somebody once. Say thank you. ...There. They like it here.", "Your garden waved to me on the way in. I waved back. We've all met now."],
	"isolde": ["At four o'clock, too. Oh, my dear. You've no idea. Or perhaps you have.", "I've sat at a great many tables. At most of them I was the mayor. Pour me another, would you? I'm only Isolde."],
	"barnaby": ["Somebody's bringing ME a cup. Look at that. I don't know what to do with my hands.", "You've the makings of an innkeeper. You looked to see who was cold before you sat down yourself."],
	"sorrel": ["Hot, sweet, and in company. I've nothing to add. It's a complete treatment.", "I came to see if you were looking after yourself. I shall write down 'yes'."],
	"fennick": ["I haven't knocked anything over! It's been SIX MINUTES! Nobody move!", "It's so quiet here. It's not an empty quiet. It's a... full one. Does that make sense? Pass the sugar!"],
	"thessaly": ["There's a chapter in every good book where they simply have tea. It's always my favourite. I skip back to it.", "Nobody has asked me a single question about where anything is shelved. I may weep."],
	"orin": ["Four of us round one warm thing in the middle. That's how one gets a solar system, you know.", "I'm generally asleep by now. I'd rather be here. I believe that I'm dreaming it in any case."],
	"nettie": ["Ooh, a cup with a chip! That's how you know it's been LOVED! I've got its brother somewhere!", "I'll have two lumps, and that spoon, if you ever get tired of it!"],
	"zahra": ["In my family you never leave a table first. So I warn you, I may be here till spring.", "Good tea. Bad jokes. That's a camp. You've made a camp, with walls on."],
	"kito": ["I'm putting this table on the map! It'll be bigger than the mountain!", "Everywhere I go, somebody else's kettle. And then there's yours. It's different when you know which cup is yours."],
	"lumi": ["I've made up a tune for the spoon and the saucer! It goes ting! That's the whole tune! It's PERFECT!", "Shh, listen. Everybody stirring. That's an orchestra."],
	"amabel": ["The teapot pours without a drip! Do you know how HARD that is? Who made this? I want to shake them by the hand.", "Nobody has asked me what I'm working on. We've only talked about jam. It's been the best meeting of my career."],
	"moira": ["You hold the pot just as my mother did. Little finger out, as if it might fly off.", "I dreamed about this, for eleven years. You were smaller in it, and the biscuits were worse."],
	"bramble": ["Shop-bought? ...Hm. No. It isn't. Well. Somebody taught you right.", "I'll sit. Don't fuss. Fuss a bit."],
	"garrick": ["Cup's small. ...I'll be careful. Nice, this. Nobody's ever put me by the window.", "Had tea on my own for eleven years. Same tea. Didn't taste of this."],
	"rowan": ["I've asked someone to watch the gate. For an hour. It's the first time. I've looked round only twice.", "I know the sound of everybody's front door. I like the sound of yours best, from the inside."],
	"elowen": ["Four cups. I had got so used to counting one. Would you mind if I counted them again?", "I'll carry the warmth of this all the way up. It ought to last me past the third bend."],
	"pippa": ["I had SEVEN biscuits! I can feel my HAIR!", "Is this a grown-up party? Am I being grown-up? Look at my LITTLE FINGER!"],
	"tobin": ["I was under the table for the first bit. It's nice under there. It's nice up here as well.", "I left something for you. You'll find it. It isn't hard this time."],
}
const OPENING := ["The kettle had hardly begun to sing when somebody knocked.", "There were just enough cups, as there always are.", "They came up the path talking, and went on talking all the way to the table."]
const ENDING := ["They stayed till the pot was cold, and then a bit longer.", "It was nobody's birthday. It only felt like it.", "Somebody washed up. Nobody would say who."]

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Talks
var scene: Cutscene
var _panel: PanelContainer
var _rows: VBoxContainer
var _asked: Array[String] = []
var _treat := ""
var _pot := -1               # or -1 for letters from the mailbox


func _ready() -> void:
	layer = 5
	visible = false
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(22.0, 20))
	centre.add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	_panel.add_child(_rows)


## Who would come: friends, awake and about.
static func friends() -> Array:
	return Town.NPCS.keys().filter(func(id: String) -> bool: return int(Town.friendship.get(id, 0)) >= HEARTS and not (Town.NPCS[id].get("caravan", false) and not Caravan.here()))


func open(id: int) -> void:
	if int(Remarks.heard.get("tea|day", 0)) == Town.day():
		build.say("The pot has been round once today. Tomorrow there'll be more")
		return
	if Town.hour() < HOURS[0] or Town.hour() >= HOURS[1] or Festival.is_open():
		build.say("Tea is for the daytime. They'd be in their slippers by now" if not Festival.is_open() else "Everybody is at the plaza tonight")
		return
	if friends().is_empty():
		build.say("Tea for whom? Make friends with somebody first (%d hearts)" % HEARTS)
		return
	_pot = id
	_asked = []
	_treat = ""
	visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


## The same round table of faces, for asking people over (Visits).
func open_letters() -> void:
	var able := _guests()
	if able.is_empty():
		build.say("Everybody has the evening off from visiting" if Festival.is_open() or Town.hour() < Visits.HOURS[0] or Town.hour() >= Visits.HOURS[1] else "Write to whom? Make friends with somebody first (%d hearts)" % HEARTS if friends().is_empty() else "Nobody is free just now")
		return
	if not Visits.pieces().any(Visits._sits):
		build.say("They'd need somewhere to sit. Put out a chair or a sofa first")
		return
	_pot = -1
	_asked = []
	visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


func _guests() -> Array:
	return friends() if _pot >= 0 else friends().filter(Visits.can_ask)


func _post() -> void:
	close()
	var coming := _asked.filter(Visits.invite)
	Sound.play("page", -6.0)
	build.say("The letters fold themselves up and fly off. %s" % ("Somebody will be along" if coming.size() == 1 else "They'll be along"))


func close() -> void:
	visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact"):
		close()
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var title := UiKit.heading("Who's coming to tea?" if _pot >= 0 else "Who shall come over?", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_rows.add_child(grid)
	for id: String in _guests():
		var b := _button("", id in _asked, func():
			if id in _asked:
				_asked.erase(id)
			elif _asked.size() < (GUESTS if _pot >= 0 else Visits.MOST - Visits.guests.size()):
				_asked.append(id)
			_fill())
		b.custom_minimum_size = Vector2(92, 104)
		b.tooltip_text = Town.NPCS[id].name
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face := UiKit.picture(load("res://assets/ui/faces/%s.png" % id), 66.0)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(face)
		var name := UiKit.label(Town.NPCS[id].name.trim_prefix("Oma ").get_slice(" ", 0), 14)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		b.add_child(box)
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UiKit.label("With it", 15, UiKit.INK_SOFT))
	row.add_child(_button("Only tea", _treat == "", func():
		_treat = ""
		_fill()))
	for item: String in Factory.ITEMS:
		if Factory.ITEMS[item].kind == "treat" and int(Factory.totals.get(item, 0)) > 0:
			row.add_child(_button(Factory.ITEMS[item].name, _treat == item, func():
				_treat = item
				_fill()))
	if _pot >= 0:
		_rows.add_child(row)
	else:
		row.free()
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 10)
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_child(_button("Another day", false, close))
	var go := _button("Put the kettle on", true, _begin) if _pot >= 0 else _button("Send the letters", true, _post)
	go.disabled = _asked.is_empty()
	last.add_child(go)
	_rows.add_child(last)


func _button(text: String, on: bool, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if on or state == "hover" else Color("e3cfa6"), 12, 2, 9.0))
	b.pressed.connect(pressed)
	return b


# ---- at the table ----

## Places round the pot: [where, which way, a chair's id or -1], hers first.
func _places(at: Vector3, count: int) -> Array:
	var out := []
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if Decor.ITEMS[it.type].get("use", "") == "sit" and Vector2(it.pos.x - at.x, it.pos.z - at.z).length() < REACH and absf(it.pos.y - at.y) < 1.6:
			var wide: bool = Decor.ITEMS[it.type].size.x > 1.2
			for side: float in ([-0.42, 0.42] if wide else [0.0]):
				var turn := Basis(Vector3.UP, it.yaw)
				out.append([it.pos + turn * Vector3(side, 0, 0.12), turn * Vector3(0, 0, 1), id])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_to(at) < b[0].distance_to(at))
	var floor_y: float = out[0][0].y if not out.is_empty() else player.global_position.y
	var k := 0
	while out.size() < count:   # no chair left: they stand, cup in hand
		var a := 0.8 + k * TAU / 5.0
		var p := Vector3(at.x + cos(a) * 1.25, floor_y, at.z + sin(a) * 1.25)
		k += 1
		if out.all(func(o: Array) -> bool: return o[0].distance_to(p) > 0.7) or k > 9:
			out.append([p, (Vector3(at.x, floor_y, at.z) - p).normalized(), -1])
	return out.slice(0, count)


func _begin() -> void:
	visible = false
	Remarks.heard["tea|day"] = Town.day()
	if _treat != "":
		Factory.spend({_treat: 1})
	var back := player.global_position
	var at: Vector3 = Decor.items[_pot].pos
	var guests := []
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id in _asked:
			guests.append(npc)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sound.play("pour", -8.0)
	talks._veil(func():
		talks._cast = guests.duplicate()
		var places := _places(at, guests.size() + 1)
		_sit_her(places[0])
		for i in guests.size():
			var p: Array = places[i + 1]
			var man := Manners.MEN.has(guests[i].id)
			guests[i].pose(p[0] + (p[1] * 0.16 if man and p[2] >= 0 else Vector3.ZERO), p[1], &"ual/Sitting_Idle" if p[2] >= 0 else &"")
			guests[i].visible = true
		var names: Array = guests.map(func(g: Node3D) -> String: return Town.NPCS[g.id].name.trim_prefix("Oma ").get_slice(" ", 0))
		scene.kept = "Tea with %s" % (names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]])
		scene.score = "cine_tender"
		scene.play(_shots(at, places, guests, names))
		scene.ended.connect(_over.bind(guests, back, names), CONNECT_ONE_SHOT))


func _sit_her(p: Array) -> void:
	if p[2] >= 0:
		var it: Dictionary = Decor.items[p[2]]
		var turn := Basis(Vector3.UP, it.yaw)
		var foot: Vector3 = p[0] - turn * Vector3(0, 0, 0.12)
		var seat: Vector3 = Decor.ITEMS[it.type].seat
		player.rest("sit", foot, it.yaw + PI, foot + turn * Vector3(0, seat.y, seat.z))
	else:
		player.global_position = p[0] + Vector3(0, 0.02, 0)
		player._model.rotation.y = atan2(-p[1].x, -p[1].z)


func _shots(at: Vector3, places: Array, guests: Array, names: Array) -> Array:
	var from := _clear(at, places)
	var shots := [{"from": at + from * 3.4 + Vector3(0, 1.75, 0), "to": at + from * 2.7 + Vector3(0, 1.45, 0), "look": at + Vector3(0, 0.45, 0), "time": 4.5, "fov": 48.0, "text": OPENING[Town.day() % OPENING.size()], "at": 1.2, "act": func(): Sound.play("cup", -8.0)}]
	for i in guests.size():
		var face: Vector3 = places[i + 1][0] + Vector3(0, (1.14 if places[i + 1][2] >= 0 else 1.46) * float(Manners.MEN.get(guests[i].id, 1.0 if not Town.NPCS[guests[i].id].has("size") else 0.82)) + (0.06 if Manners.MEN.has(guests[i].id) else 0.0), 0)
		var to: Vector3 = places[i + 1][1]
		var side := to.cross(Vector3.UP) * (1.0 if i % 2 == 0 else -1.0)
		var turns: Array = SAYS[guests[i].id]
		var line: String = turns[int(Remarks.heard.get(guests[i].id + "|tea", 0)) % turns.size()]
		shots.append({"from": face + to * 1.35 + side * 0.55 + Vector3(0, 0.08, 0), "to": face + to * 1.2 + side * 0.4 + Vector3(0, 0.05, 0), "look": face - Vector3(0, 0.08, 0), "time": clampf(line.length() * 0.058, 4.5, 8.5), "fov": 40.0,
			"text": StoryState.address("%s: “%s”" % [names[i], line]), "at": 0.0, "act": func():
				for g: Node3D in guests:
					g.speaking = g == guests[i]
				guests[i].react(line)
				Sound.play("cup", -12.0)})
	var her: Vector3 = places[0][0] + Vector3(0, 1.15, 0)
	shots.append({"from": her + places[0][1] * 1.5 + Vector3(0.4, 0.1, 0), "to": at + from * 4.2 + Vector3(0, 2.3, 0), "look": her, "look_to": at + Vector3(0, 0.5, 0), "time": 6.0, "fov": 44.0, "text": ENDING[Town.day() % ENDING.size()], "at": 0.0, "act": func():
		player.wardrobe.face.mood = "smile"
		player.wardrobe.face._hold(0.0)
		for g: Node3D in guests:
			g.speaking = false})
	return shots


## The way out from the table with the most room for a camera.
func _clear(at: Vector3, places: Array) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := Vector3(0, 0, 1)
	var most := -1.0
	for k in 12:
		var way := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 12.0)
		var eye := at + Vector3(0, 0.9, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * 4.6, 1, [player.get_rid()]))
		var room: float = 4.6 if hit.is_empty() else eye.distance_to(hit.position)
		for p: Array in places:
			room -= maxf((p[0] - at).slide(Vector3.UP).normalized().dot(way), 0.0) * 0.5
		if room > most:
			most = room
			best = way * minf(room / 4.6, 1.0)
	return best


func _over(guests: Array, back: Vector3, names: Array) -> void:
	for g: Node3D in guests:
		Town.warm(g.id, 3 if _treat != "" else 2)
		Remarks.heard[g.id + "|tea"] = int(Remarks.heard.get(g.id + "|tea", 0)) + 1
	talks._veil(func():
		talks._cast = []
		for n: Node3D in talks._sent_off:
			n.visible = true
		talks._sent_off = []
		for g: Node3D in guests:
			g.unpose()
		player.wardrobe.face.mood = ""
		player.wardrobe.face._hold(0.0)
		player.resting = ""
		player._rider_pose.mounted = false
		player.global_position = back
		player.controls_locked = false
		build.say("%s went home the long way" % " and ".join(names)), 0.0)
