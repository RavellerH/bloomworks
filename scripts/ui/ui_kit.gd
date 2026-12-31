class_name UiKit
## The game's look for every screen: cream parchment, thin gold lines, a lilac rim, plum ink. The
## theme goes on the root window, so plain Buttons, fields and dialogs already match.

const INK := Color("5a3d5c")
const INK_SOFT := Color("8a7288")
const CREAM := Color("fff8ec")
const TILE := Color("fbeedb")
const GOLD := Color("d4a94e")
const GOLD_DEEP := Color("9a6f1c")
const LILAC := Color("c9b6ff")
const LILAC_SOFT := Color("e9e0ff")
const HONEY := Color("ffe3a0")
const OK := Color("3f7a4a")
const SHORT := Color("b0475e")

const ICONS := "res://assets/ui/icons/"

static var _theme: Theme
static var _heading: Font
static var _body: Font
static var _hand: Font
static var _icons: Dictionary = {}


static func heading_font() -> Font:
	if _heading == null:
		_heading = load("res://assets/ui/fonts/MarcellusSC-Regular.ttf")
	return _heading


static func body_font() -> Font:
	if _body == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/ui/fonts/Nunito.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		_body = f
	return _body


## Handwriting, for Moira's pages.
static func hand_font() -> Font:
	if _hand == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/ui/fonts/Caveat.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		_hand = f
	return _hand


static func box(fill: Color, line: Color, radius := 12, width := 2, pad := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 0.8
	return s


## A parchment panel: cream, gold line, a soft lilac rim outside it.
static func panel(pad := 14.0, radius := 16) -> StyleBoxFlat:
	var s := box(CREAM, GOLD, radius, 2, pad)
	s.shadow_color = Color(LILAC, 0.75)
	s.shadow_size = 4
	return s


## Dresses every screen, now and later. A theme doesn't pass through a CanvasLayer, so the topmost
## Control under each one gets it as it enters the tree.
static func install(tree: SceneTree) -> void:
	tree.root.theme = theme()
	var dress := func(node: Node) -> void:
		if node is Control and node.theme == null and not (node.get_parent() is Control or node.get_parent() is Window):
			node.theme = theme()
		elif node is Window and node.theme == null:
			node.theme = theme()
	tree.node_added.connect(dress)


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 16
	var normal := box(Color("fff3dc"), GOLD, 12, 2, 8.0)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := normal.duplicate()
	hover.bg_color = HONEY
	var pressed := normal.duplicate()
	pressed.bg_color = Color("f3cf84")
	var disabled := normal.duplicate()
	disabled.bg_color = Color("efe6da")
	disabled.border_color = Color("d8cbb6")
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(state, type, INK)
		t.set_color("font_disabled_color", type, Color("b3a398"))
	t.set_color("font_color", "Label", INK)
	var field := box(Color.WHITE, LILAC, 14, 2, 8.0)
	field.content_margin_left = 14
	t.set_stylebox("normal", "LineEdit", field)
	var focus := field.duplicate()
	focus.border_color = GOLD
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", INK_SOFT)
	t.set_color("caret_color", "LineEdit", INK)
	var groove := box(Color(LILAC, 0.25), Color.TRANSPARENT, 4, 0, 0.0)
	groove.content_margin_left = 4
	groove.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", groove)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", box(LILAC if state == "grabber" else GOLD, Color.TRANSPARENT, 4, 0, 0.0))
	var track := box(LILAC_SOFT, LILAC, 6, 1, 0.0)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	for state in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(state, "HSlider", box(HONEY, GOLD, 6, 1, 5.0))
	t.set_icon("grabber", "HSlider", _knob(CREAM))
	t.set_icon("grabber_highlight", "HSlider", _knob(HONEY))
	t.set_stylebox("panel", "AcceptDialog", box(CREAM, GOLD, 0, 0, 16.0))
	var frame := panel(14.0, 16)
	frame.expand_margin_top = 40
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_expand_margin(side, 8)
	t.set_stylebox("embedded_border", "Window", frame)
	t.set_stylebox("embedded_unfocused_border", "Window", frame)
	t.set_font("title_font", "Window", heading_font())
	t.set_font_size("title_font_size", "Window", 20)
	t.set_color("title_color", "Window", INK)
	t.set_constant("title_height", "Window", 40)
	t.set_stylebox("panel", "PopupMenu", box(CREAM, GOLD, 10, 2, 8.0))
	t.set_stylebox("hover", "PopupMenu", box(HONEY, Color.TRANSPARENT, 6, 0, 4.0))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_color("font_separator_color", "PopupMenu", GOLD_DEEP)
	t.set_stylebox("panel", "ItemList", box(Color.WHITE, LILAC, 10, 2, 8.0))
	t.set_color("font_color", "ItemList", INK)
	t.set_color("font_hovered_color", "ItemList", INK)
	t.set_color("font_selected_color", "ItemList", INK)
	for state in ["selected", "selected_focus"]:
		t.set_stylebox(state, "ItemList", box(HONEY, GOLD, 6, 1, 4.0))
	t.set_stylebox("panel", "TooltipPanel", box(CREAM, GOLD, 8, 1, 8.0))
	t.set_color("font_color", "TooltipLabel", INK)
	_theme = t
	return t


## A five-pointed star drawn on any canvas item.
static func star(on: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.UP.rotated(TAU * i / 10.0) * (size if i % 2 == 0 else size * 0.45))
	on.draw_colored_polygon(points, color)


## A round slider knob: gold rim, cream or honey middle.
static func _knob(fill: Color) -> ImageTexture:
	var image := Image.create_empty(26, 26, false, Image.FORMAT_RGBA8)
	for y in 26:
		for x in 26:
			var d := Vector2(x - 12.5, y - 12.5).length()
			var c := fill if d < 9.5 else GOLD
			image.set_pixel(x, y, Color(c, clampf(12.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func label(text: String, size := 16, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func heading(text: String, size := 22, color := INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", heading_font())
	return l


## The picture of a tool (machine, building piece or furnishing), or null.
static func tool_icon(id: String) -> Texture2D:
	return _icon("decor_" + id if Decor.ITEMS.has(id) else id)


static func item_icon(id: String) -> Texture2D:
	return _icon("item_" + id)


static func _icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var path := ICONS + name + ".png"
		_icons[name] = load(path) if ResourceLoader.exists(path) else null
	return _icons[name]


static func picture(texture: Texture2D, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static var look_up: Callable     # what a click on a thing does: the journal opens at it


## Who sells it: "Odds & Ends, 28 coins for 8", or "".
static func sold_at(item: String) -> String:
	for shop: String in Shops.LIST:
		for ware: Array in Shops.LIST[shop].get("sells", []):
			if ware[0] == "item:" + item:
				return "%s, %d coins%s" % [Shops.LIST[shop].name, int(ware[1]), " for %d" % int(ware[2]) if int(ware[2]) > 1 else ""]
	return ""


static func a_machine(id: String) -> String:
	var name: String = Factory.MACHINES[id].name
	return ("an " if name[0] in "AEIOU" else "a ") + name


## Where something comes from, in a few words.
static func how_to_get(item: String) -> String:
	var name: String = Factory.ITEMS[item].name
	var how := Factory.recipe_for(item)      # the plain way, with what's near home; never one of the far-off others
	if how != "":
		return "%s is made, not found: %s, in %s" % [name, FactoryView.inputs_text(Factory.RECIPES[how]["in"]), a_machine(Factory.RECIPES[how].machine)]
	for id: String in Factory.RECIPES:
		if Factory.RECIPES[id].get("byproduct", {}).has(item):
			return "%s: left over from %s, in a %s" % [name, Factory.ITEMS[Factory.RECIPES[id]["out"].keys()[0]].name, Factory.MACHINES[Factory.RECIPES[id].machine].name]
	var told: String = {"starshard": "%s fell here and there: three in every land, and one on each floating island", "golden_sprout": "%s comes up where nobody planted it, one in every land",
		"moon_pearl": "%s lies at the bottom of the lake and the sea", "lost_goods": "%s went down with Marlow's boat, off the coast, where the drowned houses are"}.get(item, "")
	if told != "":
		return told % name
	if HomeKitchen.MEALS.has(item):
		return "Cook %s at home, at a Wood Stove or a Bread Oven: %s%s" % [name, HomeKitchen.wants(item), ". It's also for sale: " + sold_at(item) if sold_at(item) != "" else ""]
	if Factory.ITEMS[item].kind == "treat":
		return "%s is for sale: %s" % [name, sold_at(item)]
	if item in ["egg", "milk", "goat_milk", "wool"]:
		var who: String = {"egg": "Hens lay them", "milk": "Cows give it", "goat_milk": "Goats give it", "wool": "Cloud Sheep give it"}[item]
		return "%s, in a pen of your own. Lay one out with the Field charm (Tab, among the houses and paints) and press T until it says %s" % [who, who.get_slice(" ", 0).to_lower()]
	if Factory.ITEMS[item].has("grown"):
		return "%s grows in a field of your own. Lay one out with the Field charm: Tab, among the houses and paints" % name
	if not Factory.ITEMS[item].has("biome") and not item in ["copperbloom", "moonsilver"]:
		for id: String in Factory.MACHINES:
			if item in Factory.MACHINES[id].get("gathers", []):
				var how_ := "Pick it up by hand, or set a %s on it" % Factory.MACHINES[id].name
				if item in WildPatches.MEADOW.values():
					return "%s lies near the workshop, and in other lands. %s" % [name, how_]
				return "%s lies about the island, a good walk apart. Hold U and choose it to see where. %s" % [name, how_]
	var far: String = {"stormglass": "%s is picked in the glasshouse at Cloudmere", "copperbloom": "%s grows in Hollowhearth. Once the rails run, a Crystal Chipper takes it from the carts at the old mine", "moonsilver": "%s lies along the Lantern Roads in Hollowhearth. Once the rails run, a Crystal Chipper takes it from the carts at the old mine",
		"echo_crystal": "%s sings by the still water in Hollowhearth. Knock where it sings", "hearthgem": "%s is given, at the bottom of Hollowhearth. It can't be taken"}.get(item, "")
	if far != "":
		return far % name
	if Factory.ITEMS[item].kind == "flower":
		return "%s grows wild in %s. Pick it by hand" % [name, Biomes.LIST[Flowers.LANGUAGE[item][0]].name]
	var biome: String = Factory.ITEMS[item].get("biome", "")
	if biome != "":
		return "%s grows in %s" % [name, Biomes.LIST[biome].name]
	return "%s is found on the sky islands" % name if item == "star_ore" else "%s grows round the workshop meadow" % name


## An item in a small tile with a count in its corner. `short` paints the count rose.
static func item_tile(id: String, count: String, size := 48.0, short := false) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", box(TILE, Color(SHORT, 0.6) if short else Color("e3cfa6"), 9, 1, 3.0))
	tile.custom_minimum_size = Vector2(size, size)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.tooltip_text = how_to_get(id)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if look_up.is_valid() else Control.CURSOR_ARROW
	tile.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and look_up.is_valid():
			look_up.call(id))
	tile.add_child(picture(item_icon(id), size - 8.0))
	if count != "":
		var n := label(count, int(size * 0.33), SHORT if short else INK)
		n.add_theme_color_override("font_outline_color", CREAM)
		n.add_theme_constant_override("outline_size", 10)
		n.size_flags_horizontal = Control.SIZE_SHRINK_END
		n.size_flags_vertical = Control.SIZE_SHRINK_END
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(n)
	return tile


## inputs → outputs, as tiles, with the time it takes.
static func recipe_row(recipe: Dictionary, size := 42.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for id in recipe["in"]:
		row.add_child(item_tile(id, str(int(recipe["in"][id])) if int(recipe["in"][id]) > 1 else "", size))
	row.add_child(label("→", 20, GOLD_DEEP))
	for id in recipe["out"]:
		row.add_child(item_tile(id, str(int(recipe["out"][id])) if int(recipe["out"][id]) > 1 else "", size))
	var first: String = recipe["out"].keys()[0]
	row.add_child(label("%s a minute" % much(int(recipe["out"][first]) * 60.0 / float(recipe.time)), 14, INK_SOFT))
	return row


## A number as short as it can be: 20, or 7.5.
static func much(n: float) -> String:
	return String.num(n, 1).trim_suffix(".0")


## A key drawn as a little cap, for prompts.
static func key_cap(text: String, size := 15) -> PanelContainer:
	var cap := PanelContainer.new()
	var s := box(Color.WHITE, INK_SOFT, 6, 1, 1.0)
	s.border_width_bottom = 3
	s.content_margin_left = 7
	s.content_margin_right = 7
	cap.add_theme_stylebox_override("panel", s)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.add_child(label(text, size))
	return cap


## "E  Talk to Pim   ·   R  Rotate" as key caps with words.
static func key_row(parts: Array, size := 15) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	for part: Array in parts:
		if part[0] != "":
			row.add_child(key_cap(part[0], size - 1))
		var words := label(part[1], size)
		row.add_child(words)
	return row


## Splits a hint such as "E  Open · Shift+E  Take all" into [[key, words], ...].
static func parse_keys(hint: String) -> Array:
	var out := []
	for piece in hint.split("·"):
		var text := piece.strip_edges()
		if text == "":
			continue
		var cut := text.find("  ")
		out.append([text.left(cut), text.substr(cut).strip_edges()] if cut > 0 else ["", text])
	return out
