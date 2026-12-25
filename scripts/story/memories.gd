extends Node
## The scrapbook: photographs she took, pictures of the evenings that mattered (those take themselves),
## and flowers pressed the first time each was picked. The pictures are files beside the save; what is
## written under them is kept in it.

signal changed

const DIR := "user://photos/"
const WIDE := 1600           # a kept picture is no wider than this

var photos: Array = []       # [{file, words, where, day}], oldest first
var pressed: Array = []      # flowers, in the order they were first picked
var _small: Dictionary = {}  # file -> its picture, for the page


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


## Keeps a picture. `words` is what is written under it, until she changes it.
func keep(image: Image, words: String, where: String) -> Dictionary:
	if image.get_width() > WIDE:
		image.resize(WIDE, image.get_height() * WIDE / image.get_width(), Image.INTERPOLATE_LANCZOS)
	var file := "%d_%03d.jpg" % [int(Time.get_unix_time_from_system()), photos.size()]
	image.save_jpg(DIR + file, 0.92)
	var photo := {"file": file, "words": words, "where": where, "day": Town.day()}
	photos.append(photo)
	changed.emit()
	return photo


func picture(file: String) -> Texture2D:
	if not _small.has(file):
		var image := Image.load_from_file(DIR + file) if FileAccess.file_exists(DIR + file) else null
		if image == null:
			return null
		if image.get_width() > 1000:
			image.resize(1000, image.get_height() * 1000 / image.get_width(), Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_small[file] = ImageTexture.create_from_image(image)
	return _small[file]


## Takes one out of the book, and away.
func remove(file: String) -> void:
	photos = photos.filter(func(p: Dictionary) -> bool: return p.file != file)
	_small.erase(file)
	DirAccess.remove_absolute(DIR + file)
	changed.emit()


## The first of each flower goes between the pages.
func press(flower: String) -> bool:
	if flower in pressed:
		return false
	pressed.append(flower)
	changed.emit()
	return true


## Where something was, in a word or two.
static func place_at(p: Vector3) -> String:
	if FarPlace.at(p):
		return FarPlace.at(p).title
	if Mirrormere.within(p):
		return "the Mirrormere"
	if Hollow.within(p):
		return "Hollowhearth"
	if Vector2(p.x - Town.PLAZA.x, p.z - Town.PLAZA.z).length() < 78.0:
		return "Moonwell"
	if p.y > 100.0 and Vector2(p.x - Highbloom.MIDDLE.x, p.z - Highbloom.MIDDLE.z).length() < 80.0:
		return "Highbloom"
	if p.y > 100.0:
		return "the sky islands"
	var biome := Biomes.dominant(p.x, p.z)
	if biome != "":
		return Biomes.LIST[biome].name
	return "the workshop" if Vector2(p.x, p.z).length() < 45.0 else "the countryside"


func to_save() -> Dictionary:
	return {"photos": photos.duplicate(true), "pressed": pressed.duplicate()}


func from_save(data: Dictionary) -> void:
	photos = []
	for p in data.get("photos", []):
		if p is Dictionary and str(p.get("file", "")).is_valid_filename():
			photos.append({"file": str(p.file), "words": str(p.get("words", "")), "where": str(p.get("where", "")), "day": int(p.get("day", 1))})
	pressed = data.get("pressed", []).duplicate()
	_small = {}
	changed.emit()
