extends SceneTree
## Writes the notices that go out with a build (engine, add-ons, fonts, animations, characters).
## Run: godot --headless --path . -s res://tools/write_licences.gd -- <file>

const OURS := {
	"Terrain3D (terrain add-on)": "res://addons/terrain_3d/LICENSE.txt",
	"godot-vrm (character add-on)": "res://addons/vrm/LICENSE",
	"Godot-MToon-Shader (character shader)": "res://addons/Godot-MToon-Shader/LICENSE",
	"Animations": "res://assets/animations/ual_LICENSE.txt",
	"Forest": "res://assets/world/forest/CREDITS.md",
	"Townsfolk": "res://assets/characters/npcs/LICENSE.txt",
	"Wardrobe": "res://assets/characters/wear/LICENSE.txt",
	"Font: Marcellus SC": "res://assets/ui/fonts/MarcellusSC-OFL.txt",
	"Font: Nunito": "res://assets/ui/fonts/Nunito-OFL.txt",
	"Font: Caveat": "res://assets/ui/fonts/Caveat-OFL.txt",
}


func _init() -> void:
	var line := "=".repeat(78)
	var out := "BLOOMWORKS uses the work of the people below, with thanks.\n"
	for title in OURS:
		out += "\n%s\n%s\n%s\n\n%s\n" % [line, title, line, FileAccess.get_file_as_string(OURS[title]).strip_edges()]
	out += "\n%s\nGodot Engine\n%s\n\n%s\n" % [line, line, Engine.get_license_text()]
	out += "\nParts of the engine:\n"
	for part: Dictionary in Engine.get_copyright_info():
		for piece: Dictionary in part.parts:
			out += "\n- %s (%s)\n" % [part.name, piece.license]
			for who in piece.copyright:
				out += "  (c) %s\n" % who
	var texts := Engine.get_license_info()
	for id in texts:
		out += "\n%s\n%s\n%s\n\n%s\n" % [line, id, line, texts[id]]
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(out)
	quit()
