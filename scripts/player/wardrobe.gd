class_name Wardrobe
extends RefCounted
## Everything the witch can wear, and how a look is put on her. A look is {slot: [item, colour,
## second colour]}. The garments come from assets/characters/wear/wardrobe.glb (made by
## tools/blender/make_wardrobe.py), are hung on her own bones and dyed in two colours.

const SIZE := 0.958          # she stands 1.65 m, and is drawn at 1.72
const PIECES := preload("res://assets/characters/wear/wardrobe.glb")
const FABRICS := "res://assets/characters/wear/"
const TOON := preload("res://addons/Godot-MToon-Shader/mtoon_common.gdshaderinc")
const GOLD := Color("e8bd62")
const GLOW := Color("bdf3ff")
const COTTON := Color("fff3e2")

## slot -> [name, {item: [name, pieces to wear]}]. An item of "hat:<file>" comes from assets/characters/hats.
const SLOTS := {
	"hair": ["Hair", {
		"long": ["Long waves", ["hair_long"]], "straight": ["Straight and long", ["hair_straight"]], "bob": ["Neat bob", ["hair_bob"]],
		"cat": ["Cat-eared twin tails", ["hair_cat"]], "side": ["Side ponytail", ["hair_side"]], "bangs": ["Little buns", ["hair_bangs"]], "short": ["Short and tousled", ["hair_short"]],
		"twins": ["Two plaits", ["hair_twins"]], "braid": ["One long plait", ["hair_braid"]], "tail": ["High tail and a ribbon", ["hair_tail"]], "knot": ["Plaited knot", ["hair_knot"]],
		"flow": ["Straight, to the hips", ["hair_flow"]], "curls": ["Long curls", ["hair_curls"]], "halfup": ["Long, and half tied up", ["hair_halfup"]], "plait": ["One great plait, down the back", ["hair_plait"]],
	}],
	"hat": ["Hat", {
		"none": ["Bare head", []], "witch": ["Witch's hat", ["witch"]], "moon": ["Moonchaser hat", ["hat_moon"]], "mushroom": ["Toadstool cap", ["hat_mushroom"]],
		"circlet": ["Star circlet", ["hat_circlet"]], "ears": ["Cat-ear band", ["hat_ears"]], "beret": ["Beret", ["hat:beret"]], "bonnet": ["Bonnet", ["hat:bonnet"]],
		"flowers": ["Flower crown", ["hat:flower_crown"]], "straw": ["Straw hat", ["hat:straw_hat"]], "top": ["Top hat", ["hat:top_hat"]],
		"tricorn": ["Captain's tricorn", ["hat:tricorn"]], "acorn": ["Acorn cap", ["hat:acorn"]], "nightcap": ["Sleepy nightcap", ["hat:nightcap"]], "frog": ["Frog hat", ["hat:frog"]],
		"halo": ["Ring of stars", ["hat:halo"]], "crescent": ["Crescent crown", ["hat:crescent"]], "pearl": ["Moon Pearl tiara", ["hat:pearl"]], "moonsilver": ["Moonsilver diadem", ["hat:moonsilver"]],
	}],
	"top": ["Top", {
		"tied": ["Tied jacket", ["top_tied"]], "puff": ["Puff sleeves and corset", ["top_puff"]], "bell": ["Stargazer mantle", ["top_bell"]],
		"vest": ["Embroidered waistcoat", ["top_vest"]], "coat": ["Fur-trimmed coat", ["top_coat"]],
		"shirt": ["Billowing shirt and sash", ["top_shirt"]], "tunic": ["Belted tunic", ["top_tunic"]], "robe": ["Long wizard's robe", ["top_robe"]],
		"kebaya": ["Kebaya", ["top_kebaya"]], "bib": ["Workshop dungarees", ["top_bib"]], "school": ["Open school robe", ["top_school"]], "every": ["Everybody's Coat", ["top_every"]], "tails": ["Swallow-tailed coat", ["top_tails"]],
	}],
	"skirt": ["Skirt & trousers", {
		"plain": ["Plain skirt", ["skirt_plain"]], "stars": ["Star-stitched skirt", ["skirt_stars"]], "tiers": ["Three tiers", ["skirt_tiers"]],
		"petals": ["Petal skirt", ["skirt_petals"]], "pleats": ["Pleated skirt", ["skirt_pleats"]], "train": ["Trailing overskirt", ["skirt_train"]],
		"long": ["Long embroidered skirt", ["skirt_long"]], "gown": ["Ball gown", ["skirt_gown"]], "bloom": ["Gown of petals", ["skirt_bloom"]], "dusk": ["Gown of dusk", ["skirt_dusk"]], "fall": ["Gown of falling stars", ["skirt_fall"]], "leaf": ["Gown of the great tree", ["skirt_leaf"]], "quince": ["Gown with a dozen pockets", ["skirt_quince"]], "rider": ["Dragon-rider's skirts", ["skirt_rider"]], "kain": ["Batik wrap", ["skirt_kain"]],
		"breeches": ["Riding breeches", ["legs_breeches"]], "wide": ["Wide trousers", ["legs_wide"]], "balloon": ["Balloon trousers", ["legs_balloon"]], "shorts": ["Pumpkin shorts", ["legs_shorts"]],
	}],
	"back": ["Cape", {
		"none": ["Nothing", []], "short": ["Travelling capelet", ["cape_short"]], "stars": ["Starfall cape", ["cape_stars"]], "leaves": ["Leaf mantle", ["cape_leaves"]],
		"hood": ["Hooded winter cloak", ["cape_hood"]], "shawl": ["Star shawl", ["cape_shawl"]], "rider": ["Folded-wing cape", ["cape_rider"]], "fall": ["Train of light", ["cape_fall"]], "feather": ["Borrowed feathers", ["cape_feather"]], "quince": ["Paper-bird capelet", ["cape_quince"]], "bow": ["Great bow", ["extra_bow"]], "wings": ["Lantern-fly wings", ["extra_wings"]],
	}],
	"legs": ["Stockings", {
		"tights": ["Stockings", []], "striped": ["Striped stockings", []], "garters": ["Stockings and garters", ["legs_garters"]], "bare": ["Bare legs", []],
	}],
	"feet": ["Shoes", {
		"flats": ["Buckled shoes", []], "boots": ["Laced boots", ["feet_boots"]], "ankle": ["Fur ankle boots", ["feet_ankle"]],
	}],
	"hands": ["Gloves", {"none": ["Bare hands", []], "gloves": ["Gloves", ["hands_gloves"]]}],
	"neck": ["Neck", {"none": ["Nothing", []], "moon": ["Moon necklace", ["extra_moon"]], "scarf": ["Striped scarf", ["extra_scarf"]]}],
	"eyes": ["Glasses", {
		"none": ["No glasses", []], "round": ["Round glasses", ["eyes_round"]], "half": ["Half-moon glasses", ["eyes_half"]], "cat": ["Cat-eye glasses", ["eyes_cat"]], "square": ["Square glasses", ["eyes_square"]],
		"heart": ["Heart glasses", ["eyes_heart"]], "star": ["Star glasses", ["eyes_star"]], "dark": ["Glasses for bright days", ["eyes_dark"]], "monocle": ["Monocle on a chain", ["eyes_monocle"]],
	}],
	"extra": ["Extras", {
		"none": ["Nothing", []], "satchel": ["Satchel", ["extra_satchel"]], "belt": ["Potion belt", ["extra_belt"]],
	}],
}

## Tops that reach the ground, so nothing is worn over the legs beneath them; and what is worn without bloomers.
const FULL := ["robe"]
const NO_BLOOMERS := ["rider", "breeches", "wide", "balloon", "shorts", "kain"]
## Long tops are cut twice: one hangs like a short skirt, "<piece>_legs" follows her legs over these.
## The tunic has a narrower cut again for trousers.
const LONG_TOPS := ["coat", "tunic", "kebaya", "tails"]
const LEGGED := ["breeches", "wide", "balloon", "shorts", "kain", "long", "gown", "bloom", "dusk", "fall", "leaf", "quince", "rider"]
## Hair pictures that run from root to tip, so its ends can be let fray.
const SILKS := ["skirt_gown", "skirt_bloom", "skirt_dusk", "skirt_fall", "skirt_leaf", "skirt_quince", "skirt_train", "top_kebaya", "back_shawl", "back_bow", "back_wings", "neck_scarf"]
const WISPS := ["hair_bangs", "hair_bangs1", "hair_bob", "hair_side", "hair_side1", "hair_straight"]
## Tops whose cloth runs right up over the shoulders.
const WHOLE_CLOTH := ["shirt", "tunic", "robe"]

const DYES := ["ffffff", "fff0dc", "f3d9b8", "c9a27a", "8a5a3c", "4a342e", "ffd1e6", "ff9ab8", "e0567f", "a8324a", "ffb38a", "f08a3c", "ffd56b", "e8bd62",
	"cfe6a4", "8fb96a", "4f7a4a", "2f5f56", "b9ecf0", "6fc3d8", "3f7fb0", "2b3a6b", "c9b6f2", "9a7fe0", "5b3f86", "2f2444", "b9b4c9", "2a2833"]

## Boxes of colours from Thimble & Thread and the Wishing Well (Shops.DYES).
const RARE_DYES := {"sunset": ["ffe08f", "ffb066", "ff7f5c", "e8483f", "c23a6e", "8c2f5b", "ffc2b0"], "lagoon": ["d6fff0", "8ff0d0", "3fc9b0", "1f8f9a", "1d5f8a", "6fa0ff", "b0c8ff"],
	"aurora": ["d9ffe6", "a4f5c8", "8fe6ff", "b7b0ff", "f0b8ff", "7a5cc9", "2f3f8f"]}

## Ready-made looks. The last three are sold by Odile ("look:18" and on in Shops.LIST). The first four are the ones the game began with, in their old order.
const LOOKS := [
	["Apprentice Robes", {"hair": ["long", "ffb0cf", "ffb0cf"], "hat": ["witch", "b8a3e3", "b8a3e3"], "top": ["tied", "c9b6f2", "f7bcd5"], "skirt": ["plain", "f7bcd5", "f7bcd5"], "legs": ["tights", "fff0dc", "fff0dc"], "feet": ["flats", "f3e6cf", "f3e6cf"]}],
	["Moonlit Witch", {"hair": ["straight", "e8e6ff", "c9b6f2"], "hat": ["moon", "1f1b3a", "ffd56b"], "top": ["bell", "2b2d5c", "c9b6f2"], "skirt": ["stars", "343a72", "ffd56b"], "legs": ["tights", "2f2444", "2f2444"], "feet": ["boots", "2a2833", "5b3f86"], "neck": ["moon", "ffffff", "ffffff"]}],
	["Herbalist", {"hair": ["bob", "8a5a3c", "8a5a3c"], "hat": ["mushroom", "a8324a", "fff0dc"], "top": ["vest", "4f7a4a", "fff0dc"], "skirt": ["petals", "8fb96a", "4f7a4a"], "legs": ["tights", "f3d9b8", "f3d9b8"], "feet": ["boots", "8a5a3c", "c9a27a"], "extra": ["satchel", "8a5a3c", "8fb96a"]}],
	["Strawberry Hex", {"hair": ["cat", "fff0c8", "ff9ab8"], "hat": ["none", "ffffff", "ffffff"], "top": ["puff", "ffffff", "ff9ab8"], "skirt": ["tiers", "ff9ab8", "ffffff"], "legs": ["striped", "ffffff", "e0567f"], "feet": ["flats", "a8324a", "a8324a"], "back": ["bow", "e0567f", "ffffff"]}],
	["Starfall", {"hair": ["side", "2b3a6b", "9a7fe0"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["bell", "c9b6f2", "ffd56b"], "skirt": ["train", "5b3f86", "c9b6f2"], "back": ["stars", "2b2d5c", "ffd56b"], "legs": ["tights", "2f2444", "2f2444"], "feet": ["boots", "2b3a6b", "c9b6f2"], "hands": ["gloves", "2f2444", "2f2444"]}],
	["Frostpeak Traveller", {"hair": ["bangs", "b9b4c9", "ffffff"], "hat": ["none", "ffffff", "ffffff"], "top": ["coat", "3f7fb0", "ffffff"], "skirt": ["pleats", "2b3a6b", "b9ecf0"], "back": ["hood", "2b3a6b", "ffffff"], "legs": ["tights", "b9b4c9", "b9b4c9"], "feet": ["ankle", "8a5a3c", "fff0dc"], "hands": ["gloves", "8a5a3c", "8a5a3c"]}],
	["Grove Keeper", {"hair": ["long", "cfe6a4", "6fc3d8"], "hat": ["flowers", "ffffff", "ffffff"], "top": ["puff", "2f5f56", "ffd56b"], "skirt": ["petals", "cfe6a4", "2f5f56"], "back": ["leaves", "8fb96a", "4f7a4a"], "legs": ["bare", "ffffff", "ffffff"], "feet": ["ankle", "8a5a3c", "cfe6a4"], "neck": ["moon", "ffffff", "ffffff"]}],
	["Harvest Baker", {"hair": ["bob", "f08a3c", "ffd56b"], "hat": ["straw", "ffffff", "ffffff"], "top": ["vest", "a8324a", "fff0dc"], "skirt": ["tiers", "f3d9b8", "a8324a"], "legs": ["garters", "ffffff", "ffffff"], "feet": ["boots", "8a5a3c", "a8324a"], "neck": ["scarf", "ffd56b", "a8324a"]}],
	["Lantern Night", {"hair": ["straight", "2a2833", "a8324a"], "hat": ["moon", "a8324a", "ffd56b"], "top": ["puff", "2a2833", "ffd56b"], "skirt": ["train", "a8324a", "2a2833"], "back": ["wings", "ffd56b", "ffd56b"], "legs": ["striped", "2a2833", "a8324a"], "feet": ["boots", "2a2833", "a8324a"], "extra": ["belt", "8a5a3c", "e0567f"]}],
	["Little Inventor", {"hair": ["short", "8a5a3c", "8a5a3c"], "hat": ["top", "ffffff", "ffffff"], "top": ["vest", "c9a27a", "ffffff"], "skirt": ["pleats", "2f5f56", "ffd56b"], "back": ["short", "2f5f56", "ffd56b"], "legs": ["striped", "fff0dc", "2f5f56"], "feet": ["boots", "4a342e", "c9a27a"], "eyes": ["round", "e8bd62", "ffffff"], "hands": ["gloves", "fff0dc", "fff0dc"]}],
	["Broom Courier", {"hair": ["side", "c9a27a", "ffd56b"], "hat": ["beret", "ffffff", "ffffff"], "top": ["shirt", "fff0dc", "a8324a"], "skirt": ["breeches", "8a5a3c", "4a342e"], "back": ["short", "a8324a", "ffd56b"], "feet": ["boots", "4a342e", "c9a27a"], "hands": ["gloves", "8a5a3c", "8a5a3c"], "extra": ["satchel", "8a5a3c", "a8324a"]}],
	["Midnight Scholar", {"hair": ["long", "4a342e", "8a5a3c"], "hat": ["moon", "2b3a6b", "e8bd62"], "top": ["robe", "2b3a6b", "e8bd62"], "feet": ["boots", "2a2833", "2b3a6b"], "eyes": ["round", "e8bd62", "ffffff"]}],
	["Moonlit Kebaya", {"hair": ["bangs", "2a2833", "2a2833"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["kebaya", "ffd1e6", "ffffff"], "skirt": ["kain", "8a5a3c", "f3d9b8"], "legs": ["bare", "ffffff", "ffffff"], "feet": ["flats", "a8324a", "a8324a"]}],
	["Cloud Wanderer", {"hair": ["long", "b9ecf0", "ffffff"], "hat": ["none", "ffffff", "ffffff"], "top": ["tunic", "ffffff", "6fc3d8"], "skirt": ["balloon", "6fc3d8", "ffd56b"], "back": ["wings", "b9ecf0", "b9ecf0"], "feet": ["flats", "e8bd62", "e8bd62"], "neck": ["moon", "ffffff", "ffffff"]}],
	["Workshop Day", {"hair": ["short", "e0567f", "e0567f"], "hat": ["ears", "ffd56b", "fff0dc"], "top": ["bib", "3f7fb0", "ffd56b"], "skirt": ["wide", "3f7fb0", "ffd56b"], "feet": ["flats", "8a5a3c", "8a5a3c"], "extra": ["belt", "8a5a3c", "6fc3d8"]}],
	["Midwinter Ball", {"hair": ["straight", "fff0c8", "ffffff"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["puff", "9a7fe0", "ffffff"], "skirt": ["gown", "9a7fe0", "e8e6ff"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "ffffff", "ffffff"], "hands": ["gloves", "ffffff", "ffffff"], "neck": ["moon", "ffffff", "ffffff"]}],
	["Meadow Walk", {"hair": ["bob", "ffb38a", "ffd56b"], "hat": ["straw", "ffffff", "ffffff"], "top": ["shirt", "ffffff", "8fb96a"], "skirt": ["long", "8fb96a", "fff0dc"], "feet": ["ankle", "8a5a3c", "fff0dc"]}],
	["Ringmaster", {"hair": ["cat", "2a2833", "e0567f"], "hat": ["top", "ffffff", "ffffff"], "top": ["tails", "a8324a", "2a2833"], "skirt": ["shorts", "fff0dc", "a8324a"], "legs": ["tights", "2a2833", "2a2833"], "feet": ["boots", "2a2833", "a8324a"], "hands": ["gloves", "ffffff", "ffffff"]}],
	["Harbour Dusk", {"hair": ["side", "8c2f5b", "ffb066"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["shirt", "ffe08f", "c23a6e"], "skirt": ["long", "c23a6e", "ffb066"], "back": ["short", "8c2f5b", "ffe08f"], "feet": ["boots", "4a342e", "c23a6e"]}],
	["Tidepool Scholar", {"hair": ["bob", "1f8f9a", "8ff0d0"], "hat": ["moon", "1d5f8a", "d6fff0"], "top": ["tunic", "d6fff0", "1f8f9a"], "skirt": ["wide", "1d5f8a", "3fc9b0"], "feet": ["flats", "2b3a6b", "2b3a6b"], "eyes": ["round", "e8bd62", "ffffff"]}],
	["First Snow", {"hair": ["straight", "ffffff", "b0c8ff"], "hat": ["none", "ffffff", "ffffff"], "top": ["coat", "b0c8ff", "ffffff"], "skirt": ["gown", "ffffff", "b0c8ff"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["ankle", "6fa0ff", "ffffff"], "neck": ["scarf", "6fa0ff", "ffffff"]}],
	["The Dress That Waited", {"hair": ["straight", "8a6c78", "c9aebb"], "hat": ["none", "ffffff", "ffffff"], "top": ["puff", "ffb3cc", "fff3f7"], "skirt": ["gown", "fff3f7", "ffb3cc"], "back": ["bow", "ff9cbc", "ff9cbc"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "f3d9e4", "f3d9e4"]}],
	["The Stillroom Gown", {"hair": ["long", "c9a27a", "ffd1e6"], "hat": ["flowers", "ffffff", "ffffff"], "top": ["puff", "fff0dc", "8fb96a"], "skirt": ["bloom", "ffc4d6", "fff3e6"], "back": ["leaves", "b7d48f", "8fb96a"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "e8bd62", "e8bd62"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["none", "ffffff", "ffffff"]}],
	["Evermere Evening", {"hair": ["straight", "2b3a6b", "9a7fe0"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["bell", "2b2d5c", "bff5dc"], "skirt": ["dusk", "2b2d5c", "7a5cc9"], "back": ["shawl", "8fe6d0", "c9b6f2"], "legs": ["tights", "2f2444", "2f2444"], "feet": ["flats", "c9b6f2", "c9b6f2"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["gloves", "c9b6f2", "c9b6f2"]}],
	["First to Be Asked", {"hair": ["side", "e8e6ff", "8f9ae0"], "hat": ["none", "ffffff", "ffffff"], "top": ["tunic", "fff0dc", "3a4390"], "skirt": ["rider", "3a4390", "8f9ae0"], "back": ["rider", "e88aa6", "3a4390"], "legs": ["tights", "2f2444", "2f2444"], "feet": ["boots", "4a342e", "e8bd62"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["gloves", "4a342e", "4a342e"]}],
	["Falling Star", {"hair": ["long", "fff0c8", "c9b6f2"], "hat": ["halo", "ffffff", "ffffff"], "top": ["puff", "2b2d5c", "ffe08f"], "skirt": ["fall", "2b2d5c", "fff0dc"], "back": ["fall", "c9b6f2", "ffe08f"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "ffd56b", "ffd56b"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["gloves", "ffffff", "ffffff"]}],
	["One of the Ones Who Stayed", {"hair": ["long", "e8d3a0", "a8c47a"], "hat": ["circlet", "ffffff", "ffffff"], "top": ["bell", "f4eedc", "7c9a56"], "skirt": ["leaf", "6f9350", "dfe6b4"], "back": ["feather", "fffdf4", "7c9a56"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["flats", "e8bd62", "e8bd62"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["none", "ffffff", "ffffff"]}],
	["The First to Fly", {"hair": ["side", "b8705a", "ffd1a8"], "hat": ["none", "ffffff", "ffffff"], "top": ["puff", "fff4e6", "c0607e"], "skirt": ["quince", "8f6fc4", "fff0dc"], "back": ["quince", "c0607e", "fffaf2"], "legs": ["tights", "ffffff", "ffffff"], "feet": ["ankle", "7a4a3c", "ffe9c8"], "neck": ["moon", "ffffff", "ffffff"], "hands": ["none", "ffffff", "ffffff"], "eyes": ["round", "e8bd62", "ffffff"]}],
	["School Robe", {"hair": ["long", "6b4a3a", "6b4a3a"], "hat": ["witch", "1f2547", "d9c08a"], "top": ["school", "2a3260", "d9c08a"], "skirt": ["long", "f3ead6", "d9c08a"], "legs": ["tights", "2a2833", "2a2833"], "feet": ["boots", "2a2430", "8a7a9a"]}],
]

## VRoid's bone names and what they are called on the imported skeleton.
const BONES := {"C_Hips": "Hips", "C_Spine": "Spine", "C_Chest": "Chest", "C_UpperChest": "UpperChest", "C_Neck": "Neck", "C_Head": "Head",
	"Shoulder": "Shoulder", "UpperArm": "UpperArm", "LowerArm": "LowerArm", "Hand": "Hand", "UpperLeg": "UpperLeg", "LowerLeg": "LowerLeg", "Foot": "Foot", "ToeBase": "Toes",
	"Thumb1": "ThumbMetacarpal", "Thumb2": "ThumbProximal", "Thumb3": "ThumbDistal", "Index1": "IndexProximal", "Index2": "IndexIntermediate", "Index3": "IndexDistal",
	"Middle1": "MiddleProximal", "Middle2": "MiddleIntermediate", "Middle3": "MiddleDistal", "Ring1": "RingProximal", "Ring2": "RingIntermediate", "Ring3": "RingDistal",
	"Little1": "LittleProximal", "Little2": "LittleIntermediate", "Little3": "LittleDistal"}
enum { BODY_SKIN, BODY_CAP, BODY_SHOES, BODY_DRESS, BODY_JACKET, BODY_LEGS }

static var _library: Dictionary = {}   # piece -> its mesh and skin as they came. Never the nodes: a static outlives the engine's servers, and freeing nodes that late crashes the game as it closes
static var _measured_body: ArrayMesh
static var _cloth: Shader
static var _veil: Shader

var look: Dictionary = {}
var face: WitchFace
var _skeleton: Skeleton3D
var _head: Node3D
var _body: MeshInstance3D
var _own := {}                         # body surface -> the material it came with
var _worn: Dictionary = {}             # slot -> [nodes]
var _bodice: MeshInstance3D
var _bloomers: MeshInstance3D
var _cut := ""
var long_hem := false                  # whether it comes to the ground
var _hide: ShaderMaterial


## The look numbered `i`, with every slot filled in.
static func ready_made(i: int) -> Dictionary:
	return whole(LOOKS[posmod(i, LOOKS.size())][1])


static func whole(part: Dictionary) -> Dictionary:
	if part.get("extra", [""])[0] == "glasses":   # from before glasses had a place of their own
		part = part.merged({"eyes": ["round", "e8bd62", "ffffff"], "extra": ["none", "ffffff", "ffffff"]}, true)
	var out := {}
	for slot: String in SLOTS:
		var first: String = SLOTS[slot][1].keys()[0]
		var kept: Array = part.get(slot, [first, "ffffff", "ffffff"])
		out[slot] = [str(kept[0]) if SLOTS[slot][1].has(str(kept[0])) else first, str(kept[1]), str(kept[2])]
	return out


## What to call a look: its own name when it is one of ours, else the most striking thing in it.
static func name_of(worn: Dictionary) -> String:
	for i in LOOKS.size():
		if ready_made(i) == worn:
			return LOOKS[i][0]
	for slot in ["back", "hat", "skirt", "top"]:
		if worn[slot][0] != "none":
			return SLOTS[slot][1][worn[slot][0]][0]
	return LOOKS[0][0]


## How many colours an item can be dyed: 0, 1 or 2.
static func colours(slot: String, item: String) -> int:
	if item in ["none", "bare", "circlet", "moon"] and not (slot == "hat" and item == "moon"):
		return 0
	if slot == "hat" and SLOTS.hat[1][item][1][0].begins_with("hat:"):
		return 0
	if slot == "eyes":
		return 2 if item in ["heart", "star", "dark"] else 1
	if item in ["witch", "tights", "gloves", "flats", "garters", "wings"]:
		return 1
	return 2


func _init(skeleton: Skeleton3D, head: Node3D) -> void:
	_skeleton = skeleton
	_head = head
	_stock()
	_hide = ShaderMaterial.new()
	_hide.shader = Shade.of("shader_type spatial; void fragment() { discard; }")
	for mi: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_surface_count() == 6:
			_body = mi
		elif mi.mesh.get_surface_count() == 1:
			mi.visible = false   # her own hair; "Long waves" is the same, dyed
	for s in 6:
		_own[s] = _body.get_active_material(s)
	_own[BODY_SKIN] = FaceLook.skin(_own[BODY_SKIN])
	FaceLook.bends(_own[BODY_SKIN], skeleton)
	if _measured_body == null:
		_measured_body = ClothEdge.measured(_body.mesh)
	_body.mesh = _measured_body
	_body.set_surface_override_material(BODY_SKIN, _own[BODY_SKIN])
	_body.set_surface_override_material(BODY_DRESS, _hide)
	_body.set_surface_override_material(BODY_JACKET, _hide)
	_body.layers |= FaceLook.PEOPLE
	(skeleton.get_node("Face") as MeshInstance3D).layers |= FaceLook.PEOPLE
	face = WitchFace.new(skeleton.get_node("Face"), _body)
	_bodice = _hang("bodice")
	_bloomers = _hang("bloomers")
	_paint(_bloomers, COTTON, COTTON)


static func _stock() -> void:
	if not _library.is_empty():
		return
	var pieces: Node = PIECES.instantiate()
	for mi: MeshInstance3D in pieces.find_children("*", "MeshInstance3D", true, false):
		_library[String(mi.name)] = {"mesh": mi.mesh, "skin": mi.skin}
	pieces.free()
	var code := TOON.code
	code = code.replace("vec4 mainTex = texture(_MainTex, mainUv);", """if (tall < _Shod) {      // a foot in a boot
		discard;
	}
	if (rest.y > _Hid && rest.z < 0.05) {      // a skirt behind an open coat that comes down as far as this
		discard;
	}
	vec4 raw = texture(_MainTex, mainUv);
	float light = raw.r;
	float second = raw.g;
	if (_Mode == 1) {          // a picture she came with: only its light and dark
		light = clamp(dot(raw.rgb, vec3(0.30, 0.59, 0.11)) * 1.18, 0.0, 1.0);
		second = 0.0;
	} else if (_Mode == 2) {   // hair: the second colour gathers at the tips
		second = smoothstep(_Tips.x, _Tips.y, tall);
		light = mix(light, 0.88, 0.45);
	} else if (_Mode == 3) {   // stripes round the legs
		light = 0.95;
		second = step(0.5, fract(tall * 17.0));
	} else if (_Mode >= 4) {
		light = 0.95;
		second = 0.0;
	}
	vec3 cloth_ = mix(_Color.rgb, _Trim.rgb, second);
	if (_Mode == 6) {          // cloth of many colours, all its own; lined
		light = 1.0;
		cloth_ = FRONT_FACING ? raw.rgb : vec3(0.80, 0.72, 0.56);
	}
	vec3 dye = cloth_ * mix(vec3(1.0), vec3(0.60, 0.62, 0.70), soaked);
	vec4 mainTex = vec4(vec3(light), raw.a);""")
	code = code.replace("shade = texture(_ShadeTexture, mainUv);", "shade = mainTex;")
	code = code.replace("shade *= _ShadeColor;", "shade *= vec4(_ShadeColor.rgb * dye, 1.0);")
	code = code.replace("lit *= _Color;", "lit *= vec4(dye, _Color.a);")
	code = code.replace("uniform vec4 _ShadeColor", "instance uniform float soaked = 0.0;\nuniform vec4 _Trim : source_color = vec4(1.0);\nuniform int _Mode = 0;\nuniform vec2 _Tips = vec2(1.55, 1.33);\nvarying float tall;\nuniform float _Shod = 0.0;\nuniform float _Hid = 9.0;\nuniform vec4 _ShadeColor")
	code = code.replace("void vertex() {", "void vertex() {\n	tall = CUSTOM0.x;")
	# Legs under a long skirt: same place on screen, a little further away, so a bent knee never shows through.
	code = FaceLook.tucked(code)
	_cloth = Shade.of("shader_type spatial;\nrender_mode cull_disabled;\n#define ALPHA_CUTOUT\n" + FaceLook.over(code, FaceLook.LACE + FaceLook.THREADS + FaceLook.STRANDS + "	if (_Mode == 5) {" + FaceLook.SKINNED + "	mainTex.rgb = _bent(mainTex.rgb);\n	}\n", FaceLook.BENDS))
	_veil = Shade.of(FaceLook.veil(_cloth.code))


static func _bone(name: String) -> String:
	if not name.begins_with("J_Bip_"):
		return name
	var rest := name.trim_prefix("J_Bip_")
	if rest.begins_with("C_"):
		return BONES.get(rest, rest)
	return ("Left" if rest.begins_with("L_") else "Right") + String(BONES.get(rest.substr(2), rest.substr(2)))


## Hangs a piece on her skeleton: its own weights, bound to where her bones rest.
func _hang(piece: String) -> MeshInstance3D:
	var from: Skin = _library[piece].skin
	var mi := MeshInstance3D.new()
	mi.name = piece
	mi.layers |= FaceLook.PEOPLE
	mi.mesh = _measured(piece)
	var skin := Skin.new()
	for i in from.get_bind_count():
		var at := maxi(_skeleton.find_bone(_bone(from.get_bind_name(i))), 0)   # eye bones have no cloth on them
		skin.add_bind(at, _skeleton.get_bone_global_rest(at).affine_inverse())
	mi.skin = skin
	_skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(_skeleton) if mi.is_inside_tree() else NodePath("..")
	return mi


## The mesh with each point's height kept beside it (the shader's stripes and hair tips go by it).
static func _measured(piece: String) -> ArrayMesh:
	var from: Dictionary = _library[piece]
	if not from.has("measured"):
		from.measured = ClothEdge.measured(from.mesh)
	return from.measured


## Cloth in two colours. mode: see the shader.
func _dyed(picture: Texture2D, first: Color, second: Color, mode := 0, hair := false, kind := FaceLook.COTTON) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _cloth
	var like: ShaderMaterial = _own[BODY_JACKET]
	for key in ["_ShadeShift", "_ShadeToony", "_BumpMap", "_SphereAdd", "_RimColor", "_RimFresnelPower", "_RimLift", "_RimLightingMix", "_IndirectLightIntensity", "_LightColorAttenuation", "_MatcapColor", "_AlphaCutoutEnable", "_Cutoff"]:
		mat.set_shader_parameter(key, like.get_shader_parameter(key))
	mat.set_shader_parameter("_MainTex", picture)
	mat.set_shader_parameter("_Color", first)
	mat.set_shader_parameter("_Trim", second)
	mat.set_shader_parameter("_ShadeColor", Color(0.70, 0.66, 0.86))
	mat.set_shader_parameter("_EmissionColor", Color.BLACK)
	mat.set_shader_parameter("_Mode", mode)
	mat.set_shader_parameter("_Edged", 0.0 if hair or mode in [3, 4, 5] else 1.0)
	FaceLook.cloth(mat, hair, FaceLook.PLAIN if hair else kind)
	return mat


func _fabric(name: String) -> Texture2D:
	if name == "own_dress":
		return _own[BODY_DRESS].get_shader_parameter("_MainTex")
	if name == "own_jacket":
		return _own[BODY_JACKET].get_shader_parameter("_MainTex")
	return load(FABRICS + ("" if name.begins_with("hair_") else "fabric_") + name + ".png")


## What a piece is made of, by what it is.
static func _made_of(piece: String, picture: String, trim: bool) -> int:
	if picture == "fur":
		return FaceLook.FUR
	if picture in ["petal", "wing", "lace"]:
		return FaceLook.SATIN if picture != "lace" else FaceLook.COTTON
	if piece.begins_with("feet") or piece.begins_with("hands") or piece in ["extra_belt", "extra_satchel", "skirt_breeches"]:
		return FaceLook.LEATHER
	if trim or piece in SILKS:
		return FaceLook.SATIN
	if piece == "extra_scarf" or piece.begins_with("back") or piece.begins_with("top_coat") or piece.begins_with("top_tails") or piece.begins_with("hat"):
		return FaceLook.VELVET if piece in ["back_hood", "back_stars"] else FaceLook.WOOL
	return FaceLook.COTTON


static func _lens(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.42)
	mat.roughness = 0.08
	mat.metallic_specular = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _paint(mi: MeshInstance3D, first: Color, second: Color) -> void:
	for s in mi.mesh.get_surface_count():
		var tag: String = (mi.mesh as ArrayMesh).surface_get_name(s)
		var role := tag.get_slice(":", 0)
		var picture := tag.get_slice(":", 1)
		var mat: Material
		match role:
			"gold":
				mat = _dyed(_fabric("plain"), GOLD, GOLD, 0, false, FaceLook.METAL)
			"frame":
				mat = _dyed(_fabric("plain"), first, first, 0, false, FaceLook.METAL)
			"lens":
				mat = _lens(second)
			"cotton":
				mat = _dyed(_fabric(picture), COTTON, COTTON)
			"glow":
				mat = Palette.toon(first if picture == "wing" else GLOW, 0.62 if picture == "wing" else 1.0, true)
				if picture == "wing":
					mat = mat.duplicate()
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			"hair":
				mat = _dyed(_fabric(picture), first, second, 2, true)
				if picture in WISPS:
					mat.set_shader_parameter("_Wisp", 0.34)
					mat.set_shader_parameter("_AlphaCutoutEnable", 1.0)
					mat.set_shader_parameter("_Cutoff", 0.96)
					var ends: ShaderMaterial = mat.duplicate()
					ends.shader = _veil
					mat.next_pass = ends
			"trim":
				mat = _dyed(_fabric(picture), second, first, 1 if picture.begins_with("own_") else 0, false, _made_of(mi.name, picture, true))
			_:
				mat = _dyed(_fabric(picture), first, second, 1 if picture.begins_with("own_") else 0, false, _made_of(mi.name, picture, false))
		if picture in ["patches", "names"]:
			mat = _dyed(_fabric(picture), Color.WHITE, Color.WHITE, 6)
			if picture == "patches":
				mat.set_shader_parameter("_BumpMap", _fabric("patches_bump"))
				mat.set_shader_parameter("_Band", 1.0 if String(mi.name).begins_with("skirt") or picture == "own_dress" else 0.0)
		if picture == "lace":
			if not mi.mesh.has_meta("lace%d" % s):
				mi.mesh.set_meta("lace%d" % s, FaceLook.lace(mi.mesh, s))
			mat.set_shader_parameter("_Lace", mi.mesh.get_meta("lace%d" % s))
		if mat is ShaderMaterial and (mi.mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR:
			mat.set_shader_parameter("_Folded", 1.0)
		mi.set_surface_override_material(s, mat)


## Whether there's enough skirt on her for a hand hanging down to go into it.
func wide_skirt() -> bool:
	return not (look.get("skirt", [""])[0] in NO_BLOOMERS) or look.get("top", [""])[0] in FULL + ["coat", "school", "every"]


## Puts a whole look on her, changing only what is different.
func wear(next: Dictionary) -> void:
	next = whole(next)
	var cut: String = "" if next.skirt[0] not in LEGGED else "_slim" if next.top[0] == "tunic" and next.skirt[0] in NO_BLOOMERS else "_legs"
	if cut != _cut and look.get("top", [""])[0] in LONG_TOPS:
		for node: Node in _worn.top:
			node.queue_free()
		_worn.top = []
		look.erase("top")
	_cut = cut
	for slot: String in SLOTS:
		if look.get(slot, []) == next[slot]:
			continue
		var item: String = next[slot][0]
		var first := Color(next[slot][1])
		var second := Color(next[slot][2])
		if look.get(slot, [""])[0] != item:
			for node: Node in _worn.get(slot, []):
				node.queue_free()
			_worn[slot] = []
			for piece: String in SLOTS[slot][1][item][1]:
				_worn[slot].append(_hat(piece) if piece == "witch" or piece.begins_with("hat:") else _hang(piece + (cut if slot == "top" and item in LONG_TOPS else "")))
		for node: Node3D in _worn[slot]:
			if node is MeshInstance3D:
				_paint(node, first, second)
			elif item == "witch":
				for part in ["Crown", "Brim"]:
					node.get_node(part).material_override = Palette.toon(first)
				node.get_node("Band").material_override = Palette.toon(first.darkened(0.5))
		match slot:
			"hair":
				_body.set_surface_override_material(BODY_CAP, _dyed(_fabric("hair_side"), first.darkened(0.14), first.darkened(0.14), 2, true))
			"top":
				_paint(_bodice, first, first if item in WHOLE_CLOTH else COTTON if item in ["tails", "school", "every"] else second)
				if item in LONG_TOPS:   # the waistband under a long top is of the same cloth
					for s in _bodice.mesh.get_surface_count():
						if (_bodice.mesh as ArrayMesh).surface_get_name(s) == "trim:plain":
							_bodice.set_surface_override_material(s, _hide if item in ["kebaya", "tails"] else _dyed(_fabric("plain"), first, first))
			"feet":
				_body.set_surface_override_material(BODY_SHOES, _hide if item != "flats" else _dyed(_own[BODY_SHOES].get_shader_parameter("_MainTex"), first, first, 1, false, FaceLook.LEATHER))
			"legs":
				var hose := _dyed(_fabric("plain"), first, second, 3 if item == "striped" else 4)
				if item == "bare":
					hose = _dyed(_fabric("plain"), WitchFace.tint(face.worn.skin[1]) * Color(WitchFace.PLAIN.skin[1]), second, 5)
					FaceLook.bare(hose)
					FaceLook.bends(hose, _skeleton)
				_body.set_surface_override_material(BODY_LEGS, hose)
	look = next
	var full: bool = look.top[0] in FULL
	for node: Node3D in _worn.skirt:
		node.visible = not full
	_bloomers.visible = full or look.skirt[0] not in NO_BLOOMERS or look.skirt[0] == "rider"
	# And a full skirt never shows through the coat over it.
	var tucked := 0.06 if look.top[0] in ["school", "every"] else 0.0 if look.top[0] not in LONG_TOPS else 0.08 if look.skirt[0] == "gown" else 0.05 if look.top[0] != "tails" and look.skirt[0] not in LEGGED else 0.0
	for mi: Node in _worn.skirt:
		_paint(mi, Color(look.skirt[1]), Color(look.skirt[2]))
		for s in mi.mesh.get_surface_count():
			var cloth: Material = mi.get_surface_override_material(s)
			if tucked > 0.0 and cloth is ShaderMaterial and cloth.shader == _cloth:
				cloth.set_shader_parameter("_Under", tucked)
				if look.top[0] in ["school", "every"] and look.skirt[0] not in NO_BLOOMERS:
					cloth.set_shader_parameter("_Hid", 0.42 if look.top[0] == "every" else 0.20)
	var gown: bool = full or (look.skirt[0] in LEGGED and look.skirt[0] not in NO_BLOOMERS) or look.skirt[0] == "kain"
	var under := 0.16 + tucked if gown else 0.09 + tucked if look.skirt[0] in ["wide", "balloon"] else 0.0 if look.skirt[0] in NO_BLOOMERS else 0.17   # wide trousers hide tall boots too
	long_hem = gown
	for skin: ShaderMaterial in [_own[BODY_SKIN], _body.get_surface_override_material(BODY_SKIN)]:   # and her thighs
		skin.set_shader_parameter("_Under", under)
	for mi: Node in [_body, _bloomers] + _worn.feet + _worn.legs:
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(s)
			if mat is ShaderMaterial and mat.shader == _cloth and (mi != _body or s in [BODY_LEGS, BODY_SHOES]):
				mat.set_shader_parameter("_Under", under)
	var hose := _body.get_surface_override_material(BODY_LEGS)
	if hose is ShaderMaterial and hose.shader == _cloth:
		hose.set_shader_parameter("_Shod", 0.0 if look.feet[0] == "flats" else 0.15)


## Gives her this face; bare legs go with it.
func make_up(next: Dictionary) -> void:
	face.put(next, _own[BODY_SKIN])
	if look.get("legs", [""])[0] == "bare":
		var kept := look.duplicate(true)
		look.erase("legs")
		wear(kept)


## Darkens the cloth and the hair as water does, 0..1.
func soak(much: float) -> void:
	var cloth: Array = [_body, _bodice, _bloomers]
	for slot: String in _worn:
		cloth.append_array(_worn[slot].filter(func(n: Node) -> bool: return n is MeshInstance3D))
	for mi: MeshInstance3D in cloth:
		mi.set_instance_shader_parameter("soaked", much)


func _hat(piece: String) -> Node3D:
	var witch := piece == "witch"
	var hat: Node3D = load("res://assets/characters/witch_hat.glb" if witch else "res://assets/characters/hats/%s.glb" % piece.trim_prefix("hat:")).instantiate()
	hat.position = Vector3(0, 0.15, 0)
	for part: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
		part.layers |= FaceLook.PEOPLE
	hat.rotation_degrees.x = -12.0 if witch else -8.0
	if not witch:
		for mi: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if src:
					mi.set_surface_override_material(i, Palette.toon(src.albedo_color))
	_head.add_child(hat)
	return hat


## Leaves only the shadow of something.
static func _unseen(node: Node3D, on: bool) -> void:
	for mi: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Hides what sits on her head, for looking out through her eyes.
func show_head(on: bool) -> void:
	for slot in ["hair", "hat", "eyes"]:
		for node: Node3D in _worn.get(slot, []):
			_unseen(node, not on)
	if on:
		var kept: Array = look.hair
		look.erase("hair")
		wear(look.merged({"hair": kept}))
	else:
		_body.set_surface_override_material(BODY_CAP, _hide)
