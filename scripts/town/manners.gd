class_name Manners
extends RefCounted
## How each of the townsfolk stands, what they do with their hands, how high their voice is, and how
## what they are saying shows on their face. bearing.gd moves them; npc.gd asks.

## Where the hands rest: right and left, in arm's lengths from the shoulder (outward, up, forward), and
## which way the elbow points; then how the head is held (down, to the side, tilted).
const STANCES := {
	"easy": [],
	"hips": [Vector3(0.16, -0.70, 0.12), Vector3(0.16, -0.70, 0.12), Vector3(1.0, -0.15, -0.55), Vector3.ZERO],
	"one_hip": [Vector3(0.16, -0.70, 0.12), null, Vector3(1.0, -0.15, -0.55), Vector3(0, 0, 0.09)],
	"crossed": [Vector3(-0.34, -0.40, 0.30), Vector3(-0.32, -0.50, 0.24), Vector3(0.45, -1.0, 0.27), Vector3(-0.02, 0, 0)],
	"behind": [Vector3(-0.20, -0.78, -0.30), Vector3(-0.20, -0.74, -0.30), Vector3(0.7, -0.6, -0.8), Vector3(-0.03, 0, 0)],
	"clasped": [Vector3(-0.13, -0.84, 0.28), Vector3(-0.13, -0.84, 0.26), Vector3(0.75, -0.6, -0.5), Vector3(0.04, 0, 0)],
	"chin": [Vector3(-0.24, -0.04, 0.34), Vector3(-0.32, -0.55, 0.27), Vector3(0.5, -1.0, -0.45), Vector3(0.05, 0, 0.10)],
	"hem": [Vector3(0.36, -0.83, 0.10), Vector3(0.36, -0.83, 0.10), Vector3(1.0, -0.4, -0.5), Vector3(0.02, 0, 0.05)],
	"skirt": [Vector3(0.36, -0.88, 0.15), Vector3(0.36, -0.88, 0.15), Vector3(0.8, -0.5, -0.6), Vector3.ZERO],      # clear of whatever she has on
	"lap": [Vector3(-0.13, -0.60, 0.48), Vector3(-0.13, -0.62, 0.46), Vector3(0.8, -0.8, -0.4), Vector3(0.05, 0, 0.05)],
	"shy": [Vector3(-0.12, -0.42, 0.36), Vector3(-0.12, -0.44, 0.33), Vector3(0.7, -1.0, -0.6), Vector3(0.14, 0, 0.08)],
}
## Something done now and then: [seconds, right hand, left hand, how far they swing and which way, the
## swings a second, elbow, head (down, to the side, tilted), how far the back bends].
const GESTURES := {
	"hold": [1.6, Vector3(0.03, -0.24, 0.40), null, Vector3.ZERO, 0.0, Vector3(0.7, -0.9, 0.0), Vector3(0.10, 0, 0), 0.0],
	"raise": [1.6, Vector3(0.16, 0.56, 0.32), null, Vector3(0, 0.02, 0), 1.2, Vector3(0.8, -0.7, 0.1), Vector3(-0.14, 0, 0), 0.0],
	"wave": [1.7, Vector3(0.30, 0.62, 0.25), null, Vector3(0.20, 0, 0), 2.6, Vector3(0.9, -0.8, 0.0), Vector3(0, 0, 0.10), 0.0],
	"shrug": [1.3, Vector3(0.46, -0.42, 0.42), Vector3(0.46, -0.42, 0.42), Vector3(0, 0.05, 0), 1.0, Vector3(0.6, -1.0, -0.1), Vector3(-0.04, 0, 0.16), 0.0],
	"point_up": [1.5, Vector3(-0.02, 0.70, 0.36), null, Vector3(0, 0.05, 0.05), 2.2, Vector3(0.7, -0.8, 0.2), Vector3(-0.08, 0, 0), 0.0],
	"clap": [1.5, Vector3(-0.15, -0.34, 0.42), Vector3(-0.15, -0.34, 0.42), Vector3(0.13, 0, 0), 4.0, Vector3(0.8, -0.9, -0.5), Vector3(-0.06, 0, 0.06), 0.0],
	"cheer": [1.4, Vector3(0.22, 0.90, 0.12), Vector3(0.22, 0.90, 0.12), Vector3(0, 0.08, 0), 3.4, Vector3(1.0, -0.2, 0.0), Vector3(-0.16, 0, 0), -0.05],
	"hat": [1.6, Vector3(0.02, 0.58, 0.18), null, Vector3.ZERO, 0.0, Vector3(1.0, -0.4, 0.2), Vector3(0.12, 0, -0.06), 0.03],
	"glasses": [1.4, Vector3(-0.18, 0.20, 0.30), null, Vector3(0, 0.02, 0), 2.0, Vector3(0.7, -1.0, -0.3), Vector3(0.08, 0, 0), 0.0],
	"neck": [2.0, Vector3(-0.02, 0.30, -0.16), null, Vector3(0.05, 0.03, 0), 2.0, Vector3(1.0, 0.1, 0.4), Vector3(0.12, 0.10, 0.16), 0.0],
	"look": [2.6, null, null, Vector3.ZERO, 0.0, Vector3(0.5, -1, 0), Vector3(0.0, 0.62, 0.0), 0.0],
	"bow": [1.7, Vector3(-0.10, -0.32, 0.28), null, Vector3.ZERO, 0.0, Vector3(0.7, -0.9, 0.0), Vector3(0.18, 0, 0), 0.34],
	"giggle": [1.6, Vector3(-0.24, 0.04, 0.34), null, Vector3(0, 0.02, 0), 5.0, Vector3(0.5, -1.0, -0.4), Vector3(0.12, 0.06, 0.12), 0.05],
	"stretch": [2.2, Vector3(0.10, 0.96, -0.08), Vector3(0.10, 0.96, -0.08), Vector3(0.03, 0, 0), 0.7, Vector3(1.0, 0.0, -0.2), Vector3(-0.22, 0, 0), -0.12],
	"think": [2.4, Vector3(-0.24, -0.04, 0.34), Vector3(-0.32, -0.55, 0.27), Vector3.ZERO, 0.0, Vector3(0.5, -1.0, -0.45), Vector3(-0.06, 0.12, 0.12), 0.0],
	"heart": [1.6, Vector3(-0.10, -0.30, 0.26), Vector3(-0.09, -0.33, 0.33), Vector3.ZERO, 0.0, Vector3(0.8, -0.9, -0.5), Vector3(0.10, 0, 0.10), 0.02],
	"nod": [1.1, null, null, Vector3.ZERO, 0.0, Vector3(0.5, -1, 0), Vector3(0.24, 0, 0), 0.03],
	"box": [1.6, Vector3(-0.06, -0.12, 0.50), Vector3(-0.02, -0.18, 0.36), Vector3(0, 0, 0.26), 3.4, Vector3(0.7, -1.0, -0.4), Vector3(0.04, 0, 0), 0.06],
	"hush": [1.8, Vector3(-0.27, 0.06, 0.36), null, Vector3.ZERO, 0.0, Vector3(0.5, -1.0, -0.4), Vector3(0.08, 0.20, 0.0), 0.08],
	"hammer": [1.6, Vector3(0.06, 0.12, 0.52), null, Vector3(0, 0.30, 0), 2.6, Vector3(0.7, -0.8, 0.0), Vector3(0.08, 0, 0), 0.0],
	"curtsy": [1.9, Vector3(0.50, -0.70, 0.12), Vector3(0.50, -0.70, 0.12), Vector3.ZERO, 0.0, Vector3(1.0, -0.2, -0.4), Vector3(0.26, 0, 0.06), 0.10],
	"twirl": [1.5, Vector3(0.66, -0.36, 0.06), Vector3(0.66, -0.36, 0.06), Vector3.ZERO, 0.0, Vector3(0.6, -0.8, -0.3), Vector3(-0.10, 0, 0.08), -0.04],
	"kiss": [1.8, Vector3(-0.20, -0.02, 0.52), null, Vector3(0.0, 0.06, 0.24), 0.55, Vector3(0.6, -1.0, -0.3), Vector3(0.02, 0, 0.12), 0.02],
	"hair": [1.7, Vector3(-0.04, 0.24, 0.10), null, Vector3(0.02, -0.03, -0.03), 0.9, Vector3(0.8, -0.8, 0.3), Vector3(0.08, 0.16, 0.16), 0.0],
	"skirt": [1.6, Vector3(0.12, -0.80, 0.30), Vector3(0.12, -0.80, 0.30), Vector3(0.02, 0.09, 0), 1.3, Vector3(0.9, -0.5, -0.5), Vector3(0.34, 0, 0), 0.10],
	"sniff": [2.1, Vector3(-0.16, -0.08, 0.40), Vector3(-0.16, -0.08, 0.40), Vector3(0, 0.015, 0), 0.9, Vector3(0.7, -1.0, -0.3), Vector3(0.30, 0, 0.06), 0.04],
	"sip": [5.0, Vector3(-0.135, -0.16, 0.44), Vector3(-0.135, -0.16, 0.44), Vector3(0, 0.19, -0.03), 0.40, Vector3(0.7, -1.0, -0.3), Vector3(0.05, 0, 0.03), 0.0],
	"brush": [2.4, Vector3(0.06, 0.18, 0.06), null, Vector3(0.0, 0.20, 0.0), 0.85, Vector3(0.9, -0.6, 0.2), Vector3(0.04, 0.10, 0.16), 0.0],
	"hug": [4.0, Vector3(-0.10, -0.06, 0.58), Vector3(-0.14, -0.20, 0.54), Vector3(0, 0.015, 0), 0.5, Vector3(1.0, -0.5, 0.1), Vector3(0.16, 0.0, 0.16), 0.05],
	"hug_down": [4.0, Vector3(-0.06, -0.52, 0.42), Vector3(-0.10, -0.60, 0.38), Vector3(0, 0.015, 0), 0.5, Vector3(1.0, -0.7, 0.0), Vector3(0.34, 0.0, 0.14), 0.12],
	"cradle": [4.0, Vector3(-0.20, -0.30, 0.30), Vector3(-0.22, -0.36, 0.28), Vector3(0, 0.012, 0), 0.4, Vector3(0.8, -1.0, -0.4), Vector3(0.20, 0.10, 0.12), 0.0],
	"conjure": [3.1, Vector3(0.20, -0.26, 0.66), Vector3(0.20, -0.26, 0.66), Vector3(0.05, 0.05, 0.02), 0.9, Vector3(0.9, -0.9, -0.2), Vector3(0.12, 0, 0), 0.02],
	"carry": [4.0, Vector3(0.34, -0.62, 0.32), null, Vector3.ZERO, 0.0, Vector3(0.9, -0.4, -0.4), Vector3(0.05, 0, 0), 0.0],
	"carry_left": [4.0, null, Vector3(0.34, -0.62, 0.32), Vector3.ZERO, 0.0, Vector3(0.9, -0.4, -0.4), Vector3(0.05, 0, 0), 0.0],
	"letter": [4.0, Vector3(-0.02, -0.34, 0.50), Vector3(-0.02, -0.34, 0.50), Vector3(0, 0.008, 0), 0.3, Vector3(0.7, -1.0, -0.3), Vector3(0.24, 0, 0.04), 0.0],
	"treasure": [4.0, Vector3(-0.17, -0.26, 0.40), Vector3(-0.17, -0.31, 0.42), Vector3(0, 0.008, 0), 0.3, Vector3(0.7, -1.0, -0.3), Vector3(0.28, 0, 0.04), 0.0],
	"sigh": [1.8, null, null, Vector3.ZERO, 0.0, Vector3(0.5, -1, 0), Vector3(0.26, 0, 0.05), 0.10],
}
## Everybody: how they stand, what they do when nobody is looking, how high the voice is, and what
## they are apt to do in a talk.
const WHO := {
	"pim": {"stance": "clasped", "does": ["stretch", "look", "clap"], "voice": 1.22, "glad": "clap", "shy": "giggle"},
	"odile": {"stance": "one_hip", "does": ["think", "look", "glasses"], "voice": 1.02, "glad": "bow", "shy": "neck"},
	"marlow": {"stance": "hips", "does": ["wave", "hat", "point_up"], "voice": 0.80, "glad": "hat", "shy": "neck"},
	"vesper": {"stance": "behind", "does": ["look", "glasses", "nod"], "voice": 0.86, "glad": "nod", "shy": "sigh"},
	"wren": {"stance": "shy", "does": ["clap", "cheer", "hat"], "voice": 1.34, "glad": "cheer", "shy": "giggle"},
	"juniper": {"stance": "clasped", "does": ["look", "heart", "stretch"], "voice": 1.12, "glad": "heart", "shy": "nod"},
	"isolde": {"stance": "clasped", "does": ["nod", "look", "sigh"], "voice": 0.98, "glad": "heart", "shy": "sigh"},
	"barnaby": {"stance": "crossed", "does": ["wave", "neck", "stretch"], "voice": 0.70, "glad": "wave", "shy": "neck"},
	"sorrel": {"stance": "crossed", "does": ["think", "glasses", "nod"], "voice": 0.95, "glad": "nod", "shy": "think"},
	"fennick": {"stance": "hips", "does": ["hammer", "point_up", "cheer"], "voice": 0.96, "glad": "cheer", "shy": "neck"},
	"thessaly": {"stance": "behind", "does": ["glasses", "think", "hush"], "voice": 1.06, "glad": "nod", "shy": "glasses"},
	"orin": {"stance": "chin", "does": ["point_up", "look", "glasses"], "voice": 0.84, "glad": "point_up", "shy": "neck"},
	"nettie": {"stance": "hips", "does": ["clap", "wave", "point_up"], "voice": 1.28, "glad": "clap", "shy": "giggle"},
	"zahra": {"stance": "one_hip", "does": ["look", "wave", "stretch"], "voice": 0.92, "glad": "bow", "shy": "nod"},
	"kito": {"stance": "easy", "does": ["point_up", "look", "hat"], "voice": 0.98, "glad": "shrug", "shy": "neck"},
	"lumi": {"stance": "skirt", "does": ["clap", "cheer", "heart"], "voice": 1.38, "glad": "cheer", "shy": "giggle"},
	"moira": {"stance": "one_hip", "does": ["think", "stretch", "nod"], "voice": 1.0, "glad": "heart", "shy": "shrug"},
	"amabel": {"stance": "shy", "does": ["glasses", "think", "point_up"], "voice": 1.18, "glad": "clap", "shy": "glasses"},
	"bramble": {"stance": "crossed", "does": ["nod", "sigh", "point_up"], "voice": 0.88, "glad": "nod", "shy": "sigh"},
	"garrick": {"stance": "crossed", "does": ["neck", "sigh", "look"], "voice": 0.62, "glad": "nod", "shy": "neck"},
	"rowan": {"stance": "behind", "does": ["look", "nod", "bow"], "voice": 0.78, "glad": "bow", "shy": "neck"},
	"elowen": {"stance": "clasped", "does": ["look", "heart", "bow"], "voice": 1.08, "glad": "bow", "shy": "heart"},
	"pippa": {"stance": "hips", "does": ["box", "cheer", "wave"], "voice": 1.62, "glad": "cheer", "shy": "box"},
	"tobin": {"stance": "shy", "does": ["hush", "look", "shrug"], "voice": 1.48, "glad": "nod", "shy": "hush"},
}
## The men, a little taller and wider in the shoulder than the plain bodies are.
const MEN := {"marlow": 1.05, "vesper": 1.05, "barnaby": 1.07, "fennick": 1.03, "orin": 1.05, "kito": 1.03, "garrick": 1.09, "rowan": 1.08}
const SHOULDERS := 1.30
## How much of their weight one hip takes, standing about: 0 like a post, 1 as if leaning on the air.
const EASE := {"garrick": 0.35, "rowan": 0.30, "barnaby": 0.45, "vesper": 0.55, "orin": 0.75, "marlow": 0.85, "fennick": 0.95, "kito": 0.9, "isolde": 0.45, "thessaly": 0.5, "bramble": 0.5, "sorrel": 0.7,
	"odile": 1.0, "zahra": 1.0, "moira": 0.85, "pippa": 0.9, "tobin": 0.5, "wren": 0.8, "lumi": 0.9, "nettie": 0.95}
## A mood on the face: the shapes that make it, what pops up over the head, and the sound that goes with it.
const MOODS := {
	"calm": [{"MTH_Up": 0.22, "BRW_Fun": 0.10}, "", "hm"],
	"glad": [{"BRW_Fun": 0.5, "EYE_Fun": 0.45, "MTH_Fun": 0.6}, "", "hello"],
	"joy": [{"BRW_Joy": 0.8, "EYE_Joy": 1.0, "MTH_Fun": 1.0}, "♪", "laugh"],
	"oh": [{"BRW_Surprised": 1.0, "EYE_Surprised": 0.75, "MTH_O": 0.3}, "!", "gasp"],
	"ask": [{"BRW_Surprised": 0.45, "EYE_Spread": 0.2}, "?", "hm"],
	"sad": [{"BRW_Sorrow": 0.9, "EYE_Sorrow": 0.7, "MTH_Sorrow": 0.4}, "", "sigh"],
	"shy": [{"BRW_Sorrow": 0.45, "EYE_Close": 0.18, "MTH_Fun": 0.3}, "...", "sigh"],
	"cross": [{"BRW_Angry": 0.8, "EYE_Angry": 0.5, "MTH_Angry": 0.3}, "", "grumble"],
	"love": [{"BRW_Joy": 0.5, "EYE_Joy": 0.6, "MTH_Fun": 0.8}, "♥", "laugh"],
}
const SAD := ["sorry", "cried", "crying", "miss her", "missed her", "she's been gone", "nobody knew", "never came", "lonely", "frightened", "scared", "tired"]
const CROSS := ["dreadful", "nonsense", "how dare", "too thin", "wipe your feet"]
const LOVE := ["i love you", "my love", "marry", "sweetheart", "i like you", "forty-one"]


## How somebody feels while saying this, from the words themselves.
static func mood_of(text: String) -> String:
	var low := text.to_lower()
	if LOVE.any(func(w: String) -> bool: return w in low):
		return "love"
	if SAD.any(func(w: String) -> bool: return w in low):
		return "sad"
	var loud := 0
	for word: String in text.split(" "):
		var bare := word.strip_edges().trim_suffix("!").trim_suffix("?").trim_suffix(",").trim_suffix(".")
		loud += int(bare.length() > 2 and bare == bare.to_upper() and bare != bare.to_lower())
	if text.begins_with("Oh!") or text.begins_with("Oh, ") or "?!" in text or "!?" in text:
		return "oh"
	if text.count("!") >= 3 or loud >= 2:
		return "joy"
	if CROSS.any(func(w: String) -> bool: return w in low):
		return "cross"
	if text.begins_with("...") or text.count("...") >= 2:
		return "shy"
	if "!" in text:
		return "glad"
	return "ask" if text.ends_with("?") else "calm"


## What somebody does with their hands in that mood.
static func gesture_for(id: String, mood: String) -> String:
	match mood:
		"joy", "glad":
			return WHO[id].glad
		"shy":
			return WHO[id].shy
		"love":
			return "heart"
		"sad":
			return "sigh"
		"oh":
			return "cheer" if WHO[id].glad == "cheer" else "nod"
		"ask":
			return "think"
		"cross":
			return "nod"
	return ""
