extends SceneTree
## Headless test for the scrapbook: pictures are kept, written on, taken out and saved.
## Run: godot --headless --path . -s res://tests/test_memories.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var book: Node = root.get_node("Memories")
	var image := Image.create_empty(3200, 1800, false, Image.FORMAT_RGB8)
	image.fill(Color("ffd1e6"))
	var photo: Dictionary = book.keep(image, "A pink day", "Moonwell")
	_check(FileAccess.file_exists(book.DIR + photo.file) and book.photos.size() == 1, "a picture is kept")
	_check(book.picture(photo.file).get_width() == 1000, "and comes out small enough for the page")
	photo.words = "A very pink day"
	_check(book.press("rose") and not book.press("rose") and book.pressed == ["rose"], "a flower is pressed once")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(book.to_save()))
	book.from_save({})
	_check(book.photos.is_empty() and book.pressed.is_empty(), "an old save has an empty book")
	book.from_save(kept)
	_check(book.photos[0].words == "A very pink day" and book.photos[0].day == 1 and book.pressed == ["rose"], "the book survives a save")
	book.from_save({"photos": [{"file": "../saves/slot_1.json"}]})
	_check(book.photos.is_empty(), "only pictures from its own folder")
	book.from_save(kept)
	book.remove(photo.file)
	_check(book.photos.is_empty() and not FileAccess.file_exists(book.DIR + photo.file), "taken out for good")
	_check(book.place_at(root.get_node("Town").PLAZA) == "Moonwell" and book.place_at(Vector3(0, 0, 0)) == "the workshop", "it knows where it was")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
