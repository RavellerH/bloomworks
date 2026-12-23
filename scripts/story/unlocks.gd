class_name Unlocks
extends RefCounted
## What opens up as the story goes on, for whoever plays step by step (Factory.creative off): finer
## machines come with each chapter. At your ease, everything is there from the start.

## [what must have happened, what it is called, what it opens]
const TIERS := [
	["chapter_1", "Chapter One", ["ribbon_mk2", "gatherer_mk2", "ribbon_sorter", "ribbon_arc", "big_trunk", "ember_hearth", "loom", "broom_post", "brook_pipe", "brook_burrow", "brook_gate", "cistern"]],
	["chapter_2", "Chapter Two", ["dye_vat", "waystone", "carriage_stop", "jarring_table", "wishing_well"]],
	["chapter_4", "Chapter Four", ["ribbon_mk3", "gatherer_mk3", "raft_dock", "grand_alembic"]],
	["chapter_5", "Chapter Five", ["ribbon_mk4", "moonrail_station", "moonrail_post", "whisking_basin", "comet_carousel", "enchanting_altar", "giving_bowl"]],
	["chapter_7", "Chapter Seven", ["ribbon_mk5", "ribbon_mk6", "aether_sieve", "transmutation_mirror"]],
]


## What still has to happen before something can be built, or "" when nothing does.
static func waits_for(type: String) -> String:
	if Factory.creative:
		return ""
	for tier: Array in TIERS:
		if type in tier[2] and not StoryState.has_flag(tier[0]):
			return tier[1]
	return ""


## The names of what a piece of the story has just opened, or [] for most of them.
static func opened_by(flag: String) -> Array:
	for tier: Array in TIERS:
		if tier[0] == flag:
			return tier[2].map(func(id: String) -> String: return Factory.MACHINES[id].name)
	return []
