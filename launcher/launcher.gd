extends Control
## The small window before the game: says which version this is, asks GitHub whether there is a newer one,
## fetches only what changed, and opens the game. It sends nothing about whoever plays, never insists,
## and without the internet it simply opens the game.

const REPO := "https://github.com/RavellerH/bloomworks/releases/"
const INK := Color("5a3d5c")
const SOFT := Color("8a7288")
const CREAM := Color("fff8ec")
const GOLD := Color("d4a94e")
const LILAC := Color("c9b6ff")
const HONEY := Color("ffe3a0")
const WORDS := {
	"play": ["Play", "Main"], "update": ["Update  (%s)", "Perbarui  (%s)"], "full": ["Download the new version", "Unduh versi baru"],
	"looking": ["Looking for a newer version...", "Mencari versi baru..."], "newest": ["You have the newest version", "Ini sudah versi terbaru"],
	"away": ["No answer from the internet. You can play all the same", "Internet tidak tersambung. Tetap bisa main"],
	"there": ["Version %s is here", "Versi %s sudah ada"], "far": ["Version %s is here. This one is too old to mend, so it needs the whole download", "Versi %s sudah ada. Versimu terlalu lama untuk diperbarui sebagian, jadi perlu unduh penuh"],
	"fetching": ["Fetching... %d%%", "Mengunduh... %d%%"], "mending": ["Putting it in place... %d%%", "Memasang... %d%%"], "ready": ["Version %s is ready", "Versi %s siap dimainkan"],
	"failed": ["That didn't work (%s). Your game is as it was", "Gagal (%s). Gim yang lama tetap utuh"], "cut": ["the download stopped", "unduhan terputus"],
	"news": ["New in %s", "Yang baru di %s"], "version": ["Version %s", "Versi %s"], "saves": ["Your saves are never touched", "Simpananmu tidak pernah disentuh"], "opening": ["The island is waking up...", "Pulaunya sedang bangun..."],
	"lost": ["The game's own files are missing. Unpack the whole zip again", "Berkas gimnya tidak ada. Ekstrak lagi seluruh isi zip"],
}

var from := REPO               # tests may serve it from this very computer instead
var mender: Mender
var version := ""
var _offer := {}
var _packet := ""
var _http: HTTPRequest
var _worker: Thread
var _busy := ""
var _say: Label
var _news_title: Label
var _news: VBoxContainer
var _card: PanelContainer
var _bar: ProgressBar
var _play: Button
var _update: Button
var _tongue := 1 if OS.get_locale_language() == "id" else 0


func _ready() -> void:
	var home := OS.get_executable_path().get_base_dir() + "/"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("from=http://127.0.0.1:"):
			from = arg.trim_prefix("from=")
		elif arg.begins_with("lang="):
			_tongue = 1 if arg == "lang=id" else 0
	if OS.has_feature("editor") and OS.has_environment("BLOOM_HOME"):
		home = OS.get_environment("BLOOM_HOME")
	mender = Mender.new(home)
	mender.settle()
	version = str(Mender.read_json(home + Mender.VERSION).get("version", "?"))
	_dress()
	get_window().title = "Bloomworks: Witch of Moonwell"
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 12.0
	add_child(_http)
	if not FileAccess.file_exists(home + Mender.PACK):
		_tell("lost")
		_play.disabled = true
		return
	_tell("looking")
	_look()
	if "play" in OS.get_cmdline_user_args():
		_open()


func say(id: String) -> String:
	return WORDS[id][_tongue]


func _tell(id: String, with: Variant = null) -> void:
	_say.text = say(id) if with == null else say(id) % with


static func newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false


func _look() -> void:
	if _http.request(from + "latest/download/update.json") != OK:
		_tell("away")
		return
	var answer: Array = await _http.request_completed
	if _busy != "":
		return
	var read: Variant = JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8()) if answer[1] == 200 else null
	if not read is Dictionary or not _is_version(str(read.get("version"))):
		_tell("away" if answer[1] != 404 else "newest")
		return
	_offer = read
	if not newer(_offer.version, version):
		_tell("newest")
		_show_news()
		return
	_show_news()
	_update.visible = true
	var small: Variant = _offer.get("patches", {}).get(version)
	if small is Dictionary:
		_tell("there", _offer.version)
		_update.text = say("update") % size_of(int(small.size))
	else:
		_tell("far", _offer.version)
		_update.text = say("full")
	_update.grab_focus()


static func _is_version(text: String) -> bool:
	return RegEx.create_from_string("^[0-9]+(\\.[0-9]+){1,3}$").search(text) != null


static func size_of(bytes: int) -> String:
	return "%.1f MB" % (bytes / 1e6) if bytes >= 100000 else "%d KB" % maxi(bytes / 1000, 1)


func _on_update() -> void:
	var small: Variant = _offer.get("patches", {}).get(version)
	if not small is Dictionary:
		OS.shell_open(REPO + "tag/v" + str(_offer.version))
		return
	_busy = "fetching"
	_play.disabled = true
	_update.disabled = true
	_bar.visible = true
	_packet = OS.get_user_data_dir() + "/packet.zip"
	_http.timeout = 0.0
	_http.download_file = _packet
	var way := from + "download/v%s/update-%s-from-%s.zip" % [_offer.version, _offer.version, version]
	if _http.request(way) != OK:
		_failed(say("cut"))
		return
	var answer: Array = await _http.request_completed
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200 or Mender.digest(_packet) != str(small.sha256):
		_failed(say("cut"))
		return
	_busy = "mending"
	_worker = Thread.new()
	_worker.start(mender.mend.bind(_packet))
	while _worker.is_alive():
		await get_tree().process_frame
	var good: bool = _worker.wait_to_finish()
	_worker = null
	if not good:
		_failed(mender.trouble)
		return
	DirAccess.remove_absolute(_packet)
	_busy = ""
	version = str(_offer.version)
	_bar.visible = false
	_update.visible = false
	_play.disabled = false
	_tell("ready", version)
	(get_node("Version") as Label).text = say("version") % version
	_play.grab_focus()


func _failed(why: String) -> void:
	_busy = ""
	_bar.visible = false
	_play.disabled = false
	_update.disabled = false
	_tell("failed", why)


func _process(_delta: float) -> void:
	OS.low_processor_usage_mode = _busy == ""
	if _busy == "fetching":
		var whole := maxi(_http.get_body_size(), 1)
		_bar.value = 100.0 * _http.get_downloaded_bytes() / whole if whole > 1 else 0.0
		_tell("fetching", int(_bar.value))
	elif _busy == "mending":
		_bar.value = 100.0 * mender.done
		_tell("mending", int(_bar.value))


func _open() -> void:
	_play.disabled = true
	_update.visible = false
	_tell("opening")
	await get_tree().process_frame
	if OS.create_process(mender.home + "game/Moonwell.exe", []) < 0:
		_play.disabled = false
		_tell("lost")
		return
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _worker:   # let it finish what it is writing
		_worker.wait_to_finish()


# ---- how it looks ----

func _show_news() -> void:
	var lines: Variant = _offer.get("notes", {}).get("id" if _tongue else "en", [])
	if not lines is Array or lines.is_empty():
		return
	_card.visible = true
	_news_title.text = say("news") % _offer.version
	for line: Variant in lines.slice(0, 6):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var star := _label("✦", 13, GOLD)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(star)
		var text := _label(str(line).left(140), 14, INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		_news.add_child(row)


static func _box(fill: Color, line: Color, radius: int, pad: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(LILAC, 0.7)
	s.shadow_size = 4
	return s


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, fill: Color, wide: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(wide, 54)
	b.add_theme_font_size_override("font_size", 20)
	for state: Array in [["normal", fill], ["hover", fill.lightened(0.35)], ["pressed", fill.darkened(0.08)], ["disabled", Color("e9dfd6")], ["focus", Color.TRANSPARENT]]:
		var s := _box(state[1], GOLD if state[0] != "disabled" else Color("cfc0b4"), 18, 10.0)
		if state[0] == "focus":
			s.shadow_size = 0
			s.border_color = Color("a27fe0")
		b.add_theme_stylebox_override(state[0], s)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK)
	b.add_theme_color_override("font_disabled_color", Color("a8988e"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _dress() -> void:
	var look := Theme.new()
	var font := FontVariation.new()
	font.base_font = load("res://art/Nunito.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	look.default_font = font
	theme = look
	var back := TextureRect.new()
	back.texture = load("res://art/back.jpg")
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(24, 18)
	logo.size = Vector2(390, 167)
	add_child(logo)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _box(Color(CREAM, 0.95), GOLD, 16, 16.0))
	_card.position = Vector2(588, 24)
	_card.size = Vector2(348, 0)
	_card.visible = false
	add_child(_card)
	_news = VBoxContainer.new()
	_news.add_theme_constant_override("separation", 7)
	_card.add_child(_news)
	_news_title = _label("", 22, INK)
	_news_title.add_theme_font_override("font", load("res://art/MarcellusSC-Regular.ttf"))
	_news.add_child(_news_title)
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", _box(CREAM, GOLD, 18, 16.0))
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 24
	foot.offset_right = -24
	foot.offset_top = -122
	foot.offset_bottom = -24
	add_child(foot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	foot.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_say = _label("", 17, INK)
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_say)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 12
	_bar.visible = false
	for part: Array in [["background", Color("e9e0ff")], ["fill", Color("ffb3cf")]]:
		var s := _box(part[1], LILAC, 6, 0.0)
		s.set_border_width_all(1)
		s.shadow_size = 0
		_bar.add_theme_stylebox_override(part[0], s)
	words.add_child(_bar)
	words.add_child(_label(say("saves"), 13, SOFT))
	_update = _button("", Color("ffd0e0"), 210)
	_update.visible = false
	_update.pressed.connect(_on_update)
	row.add_child(_update)
	_play = _button(say("play"), HONEY, 170)
	_play.pressed.connect(_open)
	row.add_child(_play)
	_play.grab_focus()
	var which := _label(say("version") % version, 13, Color.WHITE)
	which.name = "Version"
	which.add_theme_color_override("font_outline_color", INK)
	which.add_theme_constant_override("outline_size", 6)
	which.position = Vector2(34, 388)
	add_child(which)
