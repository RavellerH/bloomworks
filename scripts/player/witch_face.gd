class_name WitchFace
extends RefCounted
## The witch's own face: skin, eyes, make-up and marks. Not part of a look (see Wardrobe), so it stays
## hers whatever she puts on. A face is {part: [style, colour]}; the masks come from tools/make_faces.py.

const MASKS := "res://assets/characters/face/%s_%s.png"
const TOON := preload("res://addons/Godot-MToon-Shader/mtoon_common.gdshaderinc")
enum { MOUTH, IRIS, SHINE, SKIN, WHITE, BROW, LASH, LINE }

## part -> [name, {style: name}, colours to pick from]. A part with one style is only a colour.
const PARTS := {
	"skin": ["Skin", {"own": "Skin"}, ["fff4ee", "ffe9dd", "fbdac6", "f3c8a8", "e8b48c", "d99f76", "c68a60", "ad724c", "91593a", "74452e", "5a3525", "452a20"]],
	"eyes": ["Eyes", {"own": "Eyes"}, ["2f7ea3", "57b6e8", "3fc9b0", "4fa35c", "a5c84a", "e0b03c", "d9803a", "9a5a32", "5e3a26", "b23b4e", "f07aa8", "b07be8", "6a4bc4", "3b4a9a", "8e93a8", "3a3442"]],
	"other": ["Other eye", {"same": "The same", "own": "Its own colour"}, []],
	"shape": ["Eye shape", {"own": "Open", "soft": "Gentle", "sharp": "Keen", "wide": "Wide awake", "sleepy": "Half asleep"}, []],
	"mouth": ["Mouth", {"own": "Calm", "smile": "A small smile", "grin": "Sunny", "pout": "Thoughtful", "fang": "One little fang"}, []],
	"brows": ["Brows", {"own": "Brows"}, ["8a5230", "5a3a2a", "2a2430", "c79a5a", "ead9b0", "b9b4c9", "f7f4ff", "c2553a", "e0769a", "8a6ac8", "4a6ab0", "3f8f86", "6f9a52"]],
	"lashes": ["Lashes", {"own": "Lashes"}, ["7a4436", "2a2028", "4a3a7a", "2f5f7a", "a03a5a", "b98a4a", "f4f0ff"]],
	"blush": ["Blush", {"none": "None", "soft": "Rosy", "sun": "Sun-kissed", "doll": "Doll's cheeks", "drawn": "Pencil strokes"}, ["ff8f9c", "f0647c", "e8788a", "f59a6a", "d9603c", "c05a8a", "b04a4a", "a878d8"]],
	"lids": ["Eyelids", {"none": "Bare", "soft": "Soft shadow", "smoky": "Smoky", "wing": "Winged line", "under": "Under the eye"}, ["e88aa4", "c0506e", "8a3a4a", "e0a05a", "f0cf7a", "7a4a34", "8a6ac8", "4a3a7a", "4a86b8", "3fa394", "6f9a52", "2a2430", "f4f0ff"]],
	"lips": ["Lips", {"none": "Bare", "tint": "A little tint", "full": "Painted", "heart": "Bitten"}, ["f08a94", "e0567f", "c23a4e", "8c2438", "d9705a", "b0604a", "a0508a", "5a2f5a", "2a2430", "f6b8a8"]],
	"freckles": ["Freckles", {"none": "None", "few": "A few", "many": "A skyful"}, []],
	"mark": ["Marks", {"none": "None", "eye": "Beauty mark", "lip": "Mark by the mouth", "stars": "Fallen stars", "moon": "Moon on the brow", "tears": "Three dewdrops", "leaf": "Leaf sprig"}, ["4a2a28", "2a2430", "ffd56b", "ffffff", "8fe6ff", "ff9ab8", "9a7fe0", "6fb96a"]],
}
const PLAIN := {"skin": ["own", "ffe9dd"], "eyes": ["own", "2f7ea3"], "other": ["same", "e0b03c"], "shape": ["own", ""], "mouth": ["own", ""], "brows": ["own", "8a5230"], "lashes": ["own", "7a4436"],
	"blush": ["none", "ff8f9c"], "lids": ["none", "e88aa4"], "lips": ["none", "f08a94"], "freckles": ["none", ""], "mark": ["none", "4a2a28"], "form": {}}
## The shape of it -> [name, one end, the other end]; -1 to 1, and 0 is how she came. See FaceLook.FORMS.
const FORMS := {
	"eye_size": ["Eyes", "Smaller", "Larger"], "eye_high": ["Eyes, up and down", "Lower", "Higher"], "eye_apart": ["Eyes, apart", "Closer", "Further"], "eye_tilt": ["Corners of the eyes", "Down", "Up"],
	"nose": ["Nose", "Slighter", "Stronger"], "mouth": ["Mouth", "Smaller", "Wider"], "lips": ["Lips", "Thinner", "Fuller"],
	"jaw": ["Jaw", "Slender", "Fuller"], "chin": ["Chin", "Pointed", "Round"], "ears": ["Ears", "Smaller", "Larger"],
}
## How her face is held, on the shapes it came with.
const SHAPES := {
	"soft": {"Fcl_EYE_Sorrow": 0.45, "Fcl_BRW_Sorrow": 0.35}, "sharp": {"Fcl_EYE_Angry": 0.45, "Fcl_BRW_Angry": 0.3}, "wide": {"Fcl_EYE_Spread": 0.6, "Fcl_BRW_Surprised": 0.35},
	"joy": {"Fcl_EYE_Joy": 1.0, "Fcl_BRW_Joy": 0.6, "Fcl_MTH_Fun": 1.0}, "wink": {"Fcl_EYE_Close_L": 1.0, "Fcl_BRW_Fun": 0.5, "Fcl_MTH_Fun": 0.8}, "oh": {"Fcl_EYE_Surprised": 0.7, "Fcl_BRW_Surprised": 0.8, "Fcl_MTH_O": 0.35},
	"sleepy": {"Fcl_EYE_Close": 0.3}, "smile": {"Fcl_MTH_Fun": 0.6}, "grin": {"Fcl_MTH_Fun": 1.0, "Fcl_MTH_Large": 0.6}, "pout": {"Fcl_MTH_Small": 0.6, "Fcl_MTH_Down": 0.4}, "fang": {"Fcl_MTH_Fun": 0.5, "Fcl_MTH_SkinFung_R": 1.0},
}

static var _skin: Shader
static var _dye := {}

var worn: Dictionary = {}
var mood := ""               # a passing look, over her usual one
var _face: MeshInstance3D
var _body: MeshInstance3D
var _own := {}
var _blink := 3.0


static func whole(part: Dictionary) -> Dictionary:
	var out := PLAIN.duplicate(true)
	for id: String in PLAIN:
		var kept = part.get(id)
		if kept is Array and kept.size() == 2 and PARTS[id][1].has(str(kept[0])):
			out[id] = [str(kept[0]), str(kept[1])]
	var form = part.get("form")
	if form is Dictionary:
		for id: String in FORMS:
			if form.get(id) is float or form.get(id) is int:
				out.form[id] = snappedf(clampf(form[id], -1.0, 1.0), 0.05)
	return out


static func surprise() -> Dictionary:
	var out := PLAIN.duplicate(true)
	for id: String in PARTS:
		var styles: Array = PARTS[id][1].keys()
		out[id][0] = styles[0] if randf() < 0.45 else styles.pick_random()
		var shades := colours(id)
		if not shades.is_empty():
			out[id][1] = shades.pick_random()
	out.other[0] = "own" if randf() < 0.12 else "same"
	for id: String in FORMS:
		out.form[id] = snappedf(randf_range(-0.6, 0.6), 0.05)
	return out


static func colours(id: String) -> Array:
	return PARTS.eyes[2] if id == "other" else PARTS[id][2]


func _init(face: MeshInstance3D, body: MeshInstance3D) -> void:
	_face = face
	_body = body
	var irises := FaceLook.irises(face.mesh)
	face.mesh = FaceLook.reshape(face.mesh, 1.0, FaceLook.FORMS)
	for s in face.mesh.get_surface_count():
		_own[s] = FaceLook.part(face.get_active_material(s), s, irises)
		face.set_surface_override_material(s, _own[s])
	if _skin == null:
		var code := TOON.code.replace("shade = texture(_ShadeTexture, mainUv);", "shade = mainTex;")
		_skin = Shader.new()
		_skin.code = "shader_type spatial;\nrender_mode cull_disabled;\n#define ALPHA_CUTOUT\n" + code.replace("vec4 mainTex = texture(_MainTex, mainUv);", """vec4 mainTex = texture(_MainTex, mainUv);
	mainTex.rgb *= skin;
	mainTex.rgb = mix(mainTex.rgb, mainTex.rgb * vec3(0.62, 0.42, 0.34), texture(freckles, mainUv).r * 0.8);
	mainTex.rgb = mix(mainTex.rgb, blush_dye * mix(vec3(1.0), skin, 0.45), texture(blush, mainUv).r * 0.62);
	mainTex.rgb = mix(mainTex.rgb, lids_dye, texture(lids, mainUv).r * 0.85);
	mainTex.rgb = mix(mainTex.rgb, lips_dye, texture(lips, mainUv).r * 0.8);
	mainTex.rgb = mix(mainTex.rgb, mark_dye, texture(mark, mainUv).r);""").replace("uniform vec4 _ShadeColor", """uniform vec3 skin : source_color = vec3(1.0);
uniform sampler2D freckles : hint_default_black;
uniform sampler2D blush : hint_default_black;
uniform sampler2D lids : hint_default_black;
uniform sampler2D lips : hint_default_black;
uniform sampler2D mark : hint_default_black;
uniform vec3 blush_dye : source_color;
uniform vec3 lids_dye : source_color;
uniform vec3 lips_dye : source_color;
uniform vec3 mark_dye : source_color;
uniform vec4 _ShadeColor""")
		_skin.code = FaceLook.over(_skin.code, FaceLook.EXTRA[SKIN])
		# eyes, brows and lashes: only the light and dark of their own picture
		var dye := "shader_type spatial;\nrender_mode cull_disabled;\n#define ALPHA_BLEND\n" + code.replace("vec4 mainTex = texture(_MainTex, mainUv);", """vec4 mainTex = texture(_MainTex, mainUv);
	float light = dot(mainTex.rgb, vec3(0.30, 0.59, 0.11)) / bright;
	mainTex.rgb = mix((mainUv.x < 0.5 ? second_dye : first_dye) * min(light, 1.25), vec3(1.0), smoothstep(2.2, 6.0, light));""").replace("uniform vec4 _ShadeColor", """uniform vec3 first_dye : source_color;
uniform vec3 second_dye : source_color;
uniform float bright = 0.15;
uniform vec4 _ShadeColor""")
		for s: int in [IRIS, BROW, LASH, LINE]:
			_dye[s] = Shader.new()
			_dye[s].code = FaceLook.over(dye, FaceLook.EXTRA.get(s, ""), FaceLook.WHERE)


## How much paler or darker than the skin she came with. The toon light deepens colours, so deep tones
## go on a little lighter and greyer than they are to look.
static func tint(hex: String) -> Color:
	var to := Color(hex)
	var deep := 1.0 - to.v
	to = Color.from_hsv(to.h, to.s * (1.0 - maxf(0.55 * deep, 0.38 * smoothstep(0.15, 0.45, to.s))), pow(to.v, 1.0 - 0.45 * deep), 1.0)
	var from := Color(PLAIN.skin[1])
	return Color(to.r / from.r, to.g / from.g, to.b / from.b)


func put(next: Dictionary, body_skin: Material) -> void:
	worn = whole(next)
	var tone := tint(worn.skin[1])
	var was: Color = (body_skin.get_shader_parameter("_ShadeColor") as Color).lerp(Color(0.90, 0.76, 0.77), 0.75)
	# Her own skin goes rosy in the shade; on other tones that much pink would burn.
	var shade := was.lerp(Color(0.80, 0.71, 0.74), clampf((3.0 - tone.r - tone.g - tone.b) * 1.4, 0.0, 1.0))
	var skin := _with(SKIN, _skin)
	skin.set_shader_parameter("skin", tone)
	skin.set_shader_parameter("_ShadeColor", shade)
	for id in ["freckles", "blush", "lids", "lips", "mark"]:
		if worn[id][0] != "none":
			skin.set_shader_parameter(id, load(MASKS % [id, worn[id][0]]))
			if worn[id][1] != "":
				skin.set_shader_parameter(id + "_dye", Color(worn[id][1]))
	skin.set_shader_parameter("_Lips", worn.form.get("lips", 0.0))
	_face.set_surface_override_material(SKIN, skin)
	var all := _body.get_surface_override_material(0) as ShaderMaterial
	if all == body_skin:
		all = body_skin.duplicate()
		_body.set_surface_override_material(0, all)
	all.set_shader_parameter("_Color", tone)
	all.set_shader_parameter("_ShadeColor", Color(shade.r * tone.r, shade.g * tone.g, shade.b * tone.b))
	_colour([IRIS], worn.eyes[1], worn.other[1] if worn.other[0] == "own" else worn.eyes[1], PLAIN.eyes[1], 0.15)
	_colour([BROW], worn.brows[1], worn.brows[1], PLAIN.brows[1], 0.11)
	_colour([LASH, LINE], worn.lashes[1], worn.lashes[1], PLAIN.lashes[1], 0.09)
	_hold(0.0)


func _colour(surfaces: Array, first: String, second: String, plain: String, bright: float) -> void:
	for s: int in surfaces:
		var mat: ShaderMaterial = _own[s]
		if first != plain or second != plain:
			mat = _with(s, _dye[s])
			mat.render_priority = _own[s].render_priority
			mat.set_shader_parameter("first_dye", Color(first))
			mat.set_shader_parameter("second_dye", Color(second))
			mat.set_shader_parameter("bright", bright)
		_face.set_surface_override_material(s, mat)


func _with(surface: int, shader: Shader) -> ShaderMaterial:
	var mat: ShaderMaterial = _own[surface].duplicate()
	mat.shader = shader
	return mat


## Moves one thing about the shape of her face, there and then.
func form(id: String, to: float) -> void:
	worn.form[id] = to
	if id == "lips":
		_face.get_surface_override_material(SKIN).set_shader_parameter("_Lips", to)
	_hold(0.0)


## Her usual expression, with her eyes `shut` this far.
func _hold(shut: float) -> void:
	var by := {}
	if mood != "":
		by.merge(SHAPES[mood])
	else:
		for id in ["shape", "mouth"]:
			by.merge(SHAPES.get(worn[id][0], {}))
	by.Fcl_EYE_Close = maxf(by.get("Fcl_EYE_Close", 0.0), shut)
	var open := 1.0 - clampf(by.Fcl_EYE_Close + by.get("Fcl_EYE_Joy", 0.0) + by.get("Fcl_EYE_Close_L", 0.0), 0.0, 1.0)
	for id: String in FaceLook.FORMS:   # lids meet where they always did, however large the eyes are
		by["Form_" + id] = worn.form.get(id, 0.0) * (open if id in ["eye_size", "eye_tilt"] else 1.0)
	for i in _face.mesh.get_blend_shape_count():
		_face.set_blend_shape_value(i, by.get(String(_face.mesh.get_blend_shape_name(i)), 0.0))


func blink(delta: float) -> void:
	if mood in ["joy", "wink"]:
		return
	_blink -= delta
	if _blink < 0.16:
		_hold(1.0 - absf(_blink - 0.08) / 0.08 if _blink > 0.0 else 0.0)
	if _blink <= 0.0:
		_blink = randf_range(2.2, 6.0)
