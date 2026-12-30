class_name Waking
extends CanvasLayer
## The first thing on the screen: the boot picture with how far along the game is. What the world is
## made of is read on every core at once, then the world is built, and the picture melts into the title.
## How long each part took is kept, so the next time the line moves as evenly as the work does.

const MAIN := "res://scenes/main.tscn"
const TOWNSFOLK := preload("res://scripts/town/townsfolk.gd")
const MODELS := "res://assets"
const KEPT := "user://waking.json"
const PICTURE := Vector2(1600, 900)
const BAR := Rect2(560, 700, 480, 10)              # drawn empty in boot.png as well (tools/make_logo.py)
const AT_ONCE := 12                                # files being read at a time: all of them at once and one start in ten froze for good
const LAST := 1800.0                               # the first picture of the world, in ms
## Before there is anything to go by, in ms.
const USUAL := {"world_terrain.gd": 1700.0, "player.gd": 600.0, "town_view.gd": 7000.0, "foliage.gd": 1200.0, "landmarks.gd": 1700.0, "nest_props.gd": 500.0}
const WORDS := {
	"": "Loading models and pictures",
	"world_terrain.gd": "Shaping the island",
	"factory_view.gd": "Setting up the workshop",
	"player.gd": "Dressing the witch",
	"town_view.gd": "Building the town",
	"season_view.gd": "Planting trees and flowers",
	"landmarks.gd": "Placing the landmarks",
	"dialogue_ui.gd": "Adding the last details",
}

var _steps := {}            # what the world is built of, in order -> ms, as it went last time
var _load := 2500.0
var _waiting: Array = []
var _asked: Array[String] = []
var _held: Array[Resource] = []
var _now := ""              # the step being built
var _since := 0
var _took := {}
var _shown := 0.0
var _words: String = WORDS[""]
var _drawn := 0
var _begun := 0
var _building := false
var _picture: TextureRect
var _ink: RID


func _ready() -> void:
	layer = 128
	if DisplayServer.get_name() == "headless":      # a check without a screen: the world straight away
		var main: Node = load(MAIN).instantiate()
		get_tree().root.add_child.call_deferred(main)
		queue_free()
		return
	_begun = Time.get_ticks_msec()
	_picture = TextureRect.new()
	_picture.texture = load("res://assets/ui/boot.png")
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	_ink = RenderingServer.canvas_item_create()     # drawn to directly: nothing else is redrawn while the world is being built
	RenderingServer.canvas_item_set_parent(_ink, _picture.get_canvas_item())
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT)) if FileAccess.file_exists(KEPT) else null
	_steps = before.steps if before is Dictionary else USUAL
	_load = before.load if before is Dictionary else _load
	_waiting = [MAIN] + _people() + _models(MODELS)
	_ask(AT_ONCE)
	_paint()


func _ask(more: int) -> void:
	while more > 0 and not _waiting.is_empty():
		var path: String = _waiting.pop_front()
		if ResourceLoader.load_threaded_request(path) == OK:
			_asked.append(path)
			more -= 1


func _exit_tree() -> void:
	if _ink.is_valid():
		RenderingServer.free_rid(_ink)


func _process(_delta: float) -> void:
	if _building:
		_paint()
		return
	var done := 0.0
	var busy := 0
	var part := []
	for path in _asked:
		match ResourceLoader.load_threaded_get_status(path, part):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				done += part[0]
				busy += 1
			_: done += 1.0
	var all := busy == 0 and _waiting.is_empty()
	_ask(AT_ONCE - busy)
	_reach(done / (_asked.size() + _waiting.size()) * _load)
	_paint()
	if all:
		_building = true
		_build()


func _build() -> void:
	for path in _asked:
		_held.append(ResourceLoader.load_threaded_get(path))
	_load = Time.get_ticks_msec() - _begun
	var root := get_tree().root
	var main: Node = _held[0].instantiate()
	main.child_entered_tree.connect(_step)
	Palette.watched = _tick
	root.disable_3d = true
	_since = Time.get_ticks_msec()
	root.add_child(main)
	main.child_entered_tree.disconnect(_step)
	_step(null)
	Palette.watched = Callable()
	root.disable_3d = false
	get_tree().current_scene = main
	_words = "Almost ready"
	_reach(_total() - LAST * 0.5)
	for i in 4:
		await get_tree().process_frame
	_shown = 1.0
	_paint()
	_keep()
	_held.clear()
	var fade := create_tween()
	fade.tween_property(_picture, "modulate:a", 0.0, 1.0).set_delay(0.15)
	fade.tween_callback(queue_free)


## One more part of the world begins; the last one is finished.
func _step(part: Node) -> void:
	var now := Time.get_ticks_msec()
	_took[_now] = _took.get(_now, 0.0) + now - _since
	_since = now
	if part == null:
		return
	_now = part.get_script().resource_path.get_file() if part.get_script() else part.get_class()
	_words = WORDS.get(_now, _words)
	_tick()


func _tick() -> void:
	if Time.get_ticks_msec() - _drawn < 70:
		return
	var at := _load
	for step: String in _steps:
		if _took.has(step) and step != _now:
			at += _steps[step]
	var length: float = _steps.get(_now, 0.0)
	_reach(at + minf(_took.get(_now, 0.0) + Time.get_ticks_msec() - _since, length * 0.98))
	_paint()
	RenderingServer.force_draw()


func _total() -> float:
	var sum := _load + LAST
	for step: String in _steps:
		sum += _steps[step]
	return sum


func _reach(ms: float) -> void:
	_shown = maxf(_shown, minf(ms / _total(), 0.99))


func _paint() -> void:
	_drawn = Time.get_ticks_msec()
	var size := _picture.size
	var scale_ := maxf(size.x / PICTURE.x, size.y / PICTURE.y)
	RenderingServer.canvas_item_clear(_ink)
	RenderingServer.canvas_item_set_transform(_ink, Transform2D(0.0, Vector2.ONE * scale_, 0.0, (size - PICTURE * scale_) / 2.0))
	var full := StyleBoxFlat.new()
	full.set_corner_radius_all(5)
	full.anti_aliasing_size = 0.6
	full.bg_color = Color("4a2e78", 0.55)
	full.draw(_ink, BAR.grow(2.0))
	full.bg_color = UiKit.HONEY
	var tip := BAR.position.x + maxf(BAR.size.x * _shown, 10.0)
	full.draw(_ink, Rect2(BAR.position, Vector2(tip - BAR.position.x, BAR.size.y)))
	_star(Vector2(tip, BAR.get_center().y), 15.0 + sin(_drawn * 0.006) * 2.0)
	var font := UiKit.body_font()
	var line := "%s   %d%%" % [_words, int(_shown * 100.0)]
	var at := Vector2(BAR.position.x - 100.0, BAR.end.y + 42.0)
	font.draw_string_outline(_ink, at, line, HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x + 200.0, 24, 7, Color("4a2e78"))
	font.draw_string(_ink, at, line, HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x + 200.0, 24, Color("fff6e4"))


func _star(at: Vector2, size: float) -> void:
	for ring: Array in [[size + 3.5, Color("4a2e78")], [size, Color("ffcd60")]]:
		var points := PackedVector2Array()
		for i in 8:
			points.append(at + Vector2.UP.rotated(i * PI / 4.0) * ring[0] * (1.0 if i % 2 == 0 else 0.42))
		RenderingServer.canvas_item_add_polygon(_ink, points, PackedColorArray([ring[1]]))


func _keep() -> void:
	FileAccess.open(KEPT, FileAccess.WRITE).store_string(JSON.stringify({"load": _load, "steps": _took}))


static func _models(folder: String) -> Array:
	var found := []
	for file in ResourceLoader.list_directory(folder):
		if file.ends_with("/"):
			found.append_array(_models(folder + "/" + file.trim_suffix("/")))
		elif file.get_extension() == "glb":
			found.append(folder + "/" + file)
	return found


## Only whoever is in town from the first: everybody's pictures at once are more than a small graphics card holds.
static func _people() -> Array:
	var them := {}
	for who: Dictionary in Town.NPCS.values():
		if not who.get("caravan", false) and not who.has("later"):
			them[Baked.place_of(who.body)] = true
	for folk: String in TOWNSFOLK.BODIES + TOWNSFOLK.CHILDREN:
		for cut: String in TOWNSFOLK.CUTS[folk]:
			them[Baked.place_of(cut)] = true
	return them.keys() + ([Baked.PATH] if Baked.wanted() else [])
