class_name Talks
extends Node
## What happens when the witch speaks to someone: a delivery, the story, a heart talk or a chat with
## its replies (a gift, a ribbon, an evening out), and the small scenes that follow from them.

const WHERE := {
	"marlow": "An evening out? I'll shut the stall. I've already shut the stall. Where are we going?", "fennick": "YES! Where? No, don't tell me! Do tell me!", "orin": "I should like that. Is there somewhere that you'd care to look at?",
	"rowan": "I've had my good coat on since four, in case. Where to?", "vesper": "The evening's yours. I've not written anything in it. Where shall we go?", "garrick": "Aye. You pick.",
}
const PETALS := [Color("ff9cc4"), Color("ffd2e2")]

var main: Node
var player: CharacterBody3D
var build: Node
var dialogue: CanvasLayer
var camera: TalkCamera
var gifts: GiftPanel
var bouquets: BouquetPanel
var scene: Cutscene
var shop: ShopPanel
var devotion: Devotion
var welcome: Welcome
var outfit: Callable          # the name of what the witch is wearing
var _lines: Array = []        # a told passage; empty while chatting
var _told := Callable()       # runs with its last line
var _after := Callable()      # runs once they part
var _chats := 0
var _choices: Array = []      # [what the witch can say, what they answer]
var _part := 0                # how many times she has answered in this step of the story
var _beat := ""               # which moment of somebody's own story these belong to; "" for the main one
var _cast: Array = []         # who belongs in the scene that is playing
var _sent_off: Array = []     # who stepped out of its picture


func _ready() -> void:
	camera.next_line.connect(_next)
	camera.reply.connect(_reply)
	camera.ended.connect(func():
		var then := _after
		_after = Callable()
		if then.is_valid():
			then.call()
		elif camera.last.id == "moira" and StoryState.has_flag("chapter_8") and not StoryState.has_flag("little_asked"):
			main._name_her()
		elif not SchoolFolk.WHO.has(camera.last.id):
			camera.last.part(player.global_position, Partings.bye(camera.last.id)))
	dialogue.beat.connect(func(mark: String):
		if camera.npc == null:
			return
		if mark == "…":
			camera.npc.hint("aside")
		elif mark == "?":
			camera.npc.hint("tilt")
		elif randf() < 0.28:
			camera.npc.hint("nod"))
	gifts.chosen.connect(_give)
	dialogue.said.connect(func(text: String):
		if camera.npc:
			camera.npc.react(text))
	gifts.bouquet.connect(func(): bouquets.open(camera.npc.id))
	bouquets.closed.connect(func(): gifts.closed.emit())
	bouquets.chosen.connect(func(stems: Array):
		dialogue.say(camera.npc.id, Flowers.give(camera.npc.id, stems))
		dialogue.offer(_replies(camera.npc.id)))


func begin(npc: Node3D) -> void:
	if camera.active() or scene.playing():
		return
	var id: String = npc.id
	_lines = []
	_after = Callable()
	_chats = 0
	if LongSong.wanted_by(id):
		camera.begin(npc)
		_tell(npc, LongSong.lines(id), func(): _after = build.long_song.learned(id))
		return
	if build.keeping.hosts(npc) and not KeepingRoom.owed().is_empty():
		var owed := KeepingRoom.owed()
		npc.turn_to(player.global_position)
		camera.begin(npc)
		_tell(npc, owed.map(func(one: Array) -> String: return one[1]), func(): _after = build.keeping.heard(owed))
		return
	if build.keeping.word_of(npc) != "":
		npc.turn_to(player.global_position)
		camera.begin(npc)
		_tell(npc, [build.keeping.word_of(npc)], func(): StoryState.set_flag("keep_word:" + id))
		return
	if SchoolFolk.WHO.has(id):
		camera.begin(npc)
		_school(npc)
		return
	var quest := Quests.deliverable_for(id)
	if id == "garrick" and StoryState.has_flag("storm_lamp") and not StoryState.has_flag("hollow_met"):
		camera.begin(npc)
		_tell(npc, Hollow.KEY, func():
			StoryState.set_flag("hollow_met")
			Quests.accept("garrick_below")
			_after = build.say.bind("The door is beside the smithy. LMB sparks, and holding RMB makes a bubble"))
		return
	if id == "sorrel" and StoryState.has_flag("still:rue_told") and not StoryState.has_flag("still:met"):
		camera.begin(npc)
		_tell(npc, StillWords.TOLD, func(): _after = main.build.still.bring)
		return
	if MereStory.wanted_by(id):
		camera.begin(npc)
		_tell(npc, MereWords.TOLD, func():
			StoryState.set_flag("mere:told")
			_after = main.build.mere.bring_isolde)
		return
	if id == "pim" and welcome.waiting():
		camera.begin(npc)
		_tell(npc, Welcome.PIM, func():
			welcome.greeted()
			_after = welcome.come_along)
	elif quest != "":
		camera.begin(npc)
		Quests.deliver(quest)
		if quest == "pim_sweet_delivery":
			_tell(npc, Errands.CUPS.lines, _tale_answers.bind(Errands.CUPS.choices))
		else:
			dialogue.say(id, Quests.delivery_line(quest))
	elif not Chapter.lines_for(id).is_empty():
		camera.begin(npc)
		_step_talk(npc, 0)
	elif CoatDay.word(id) != "" and not Festival.is_open():
		camera.begin(npc)
		_tell(npc, CoatDay.lines(id), func(): _after = build.say.bind(CoatDay.heard(id)))
	elif Supper.word(id) != "" and not Festival.is_open():
		camera.begin(npc)
		_tell(npc, Supper.lines(id), func():
			if Supper.word(id) != "told":
				var asks := Supper.word(id) == "ask"
				Supper.heard(id)
				if asks:
					_after = build.say.bind(Supper.AGAIN)
				return
			_beat = "supper"
			_choices = Supper.ANSWERS
			camera.waiting = true
			dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]])))
	elif Errands.word(id) != "" and not Festival.is_open():
		camera.begin(npc)
		var asked := Errands.choices(id)
		_tell(npc, Errands.lines(id), build.tales.heard.bind(id) if asked.is_empty() else _tale_answers.bind(asked))
	elif id == "isolde" and not MayorDesk.invited():
		camera.begin(npc)
		_tell(npc, MayorDesk.INVITES, func():
			StoryState.set_flag("desk_invited")
			_after = build.say.bind("Isolde's room is in the east tower, beside the Guild Hall"))
	elif id == "bramble" and Dishes.wants_asking() != "":
		var dish := Dishes.wants_asking()
		camera.begin(npc)
		_tell(npc, Dishes.ALL[dish].ask, func():
			StoryState.set_flag("dish:%s:asked" % dish)
			_after = build.say.bind(Dishes.ALL[dish].asked))
	elif Dishes.brings(id) != "" and not Festival.is_open():
		var dish := Dishes.brings(id)
		camera.begin(npc)
		_tell(npc, Dishes.eating(dish), func():
			StoryState.set_flag("dish:%s:eaten" % dish)
			Town.warm(id, 5)
			Sound.play("cup", -8.0))
	elif id == "isolde" and WeaversLane.wants_asking():
		camera.begin(npc)
		_tell(npc, WeaversLane.ASK, func():
			StoryState.set_flag("lane:asked")
			_after = build.say.bind("There's a low wall outside the gate, on the way to the Moon Gate, with a gap in it"))
	elif id == "isolde" and WeaversLane.wants_telling():
		camera.begin(npc)
		_tell(npc, WeaversLane.HOME, func(): StoryState.set_flag("lane:told"))
	elif Stories.due(id):
		camera.begin(npc)
		var beat := str(int(Stories.met.get(id, 0)))
		_tell(npc, Stories.waiting(id).lines, _offer_answers.bind(id, beat))
	elif Comfort.is_sad(id) and not Festival.is_open():
		camera.begin(npc)
		_tell(npc, Comfort.BAD[id][0], func():
			_beat = "sad"
			_choices = Comfort.answers(id)
			camera.waiting = true
			dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]])))
	elif Company.asks(id):
		_company(npc)
	elif Onward.offer(id) != "" and (Town.met(id) or not Before.LINES.has(id)) and not Festival.is_open():
		camera.begin(npc)
		var request := Onward.offer(id)
		_tell(npc, Onward.ASKS[request], func():
			Town.spoke(id)
			_beat = "request:" + request
			_choices = [[Onward.YES, Onward.THANKS], [Onward.NO, Onward.ANOTHER_DAY]]
			camera.waiting = true
			dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]])))
	elif Hearts.talk_ready(id) > 0:
		var at := Hearts.talk_ready(id)
		camera.begin(npc)
		_tell(npc, Hearts.talks(id)[at], func():
			Hearts.heard(id, at)
			if at == 5 and StoryLines.ANSWERS.has(id):
				_offer_answers(id, "talk")
			if at == 8 and HeartTalks.PARTING.has(id):
				var parts := []
				for item in HeartTalks.PARTING[id]:
					parts.append("%d %s" % [HeartTalks.PARTING[id][item], Factory.ITEMS[item].name])
				_after = build.say.bind("%s gives you %s" % [Town.NPCS[id].name.get_slice(" ", 0), " and ".join(parts)]))
	elif Waterway.has_reason(id) and not Festival.is_open():
		camera.begin(npc)
		_tell(npc, Waterway.reason(id), func(): pass)
	elif not Stories.to_ask(id).is_empty() and not Festival.is_open():
		camera.begin(npc)
		var meeting := Stories.to_ask(id)
		_tell(npc, meeting.ask, func():
			Stories.ask(id)
			_after = build.say.bind("In your journal: %s" % meeting.goal))
	elif not Town.met(id) and Before.LINES.has(id) and not Festival.is_open():
		camera.begin(npc)
		_tell(npc, [Town.talk(id, outfit.call()), Before.tell(id)], func(): pass)
	else:
		camera.begin(npc)
		_chat(npc)


## Two people who have been talking to one another would like to know what the witch thinks.
func _company(npc: Node3D) -> void:
	var two: Array = Company.asking.who.map(func(id: String) -> Node3D: return get_tree().get_nodes_in_group("npc").filter(func(n: Node3D) -> bool: return n.id == id)[0])
	var first: Node3D = two[Company.asking.ask[0]]
	var second: Node3D = two[1 - int(Company.asking.ask[0])]
	camera.begin(npc)
	camera.turn(first)
	dialogue.say(first.id, Company.asking.ask[1])
	_beat = "company"
	_choices = Company.asking.answers.map(func(a: Array) -> Array: return [a[0], [[first, a[1]], [second, a[2]]]])
	camera.waiting = true
	dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]]))


## Somebody at Cloudmere.
func _school(npc: Node3D) -> void:
	var words := SchoolFolk.words(npc.id)
	_tell(npc, words.lines, func():
		if not words.has("talk"):
			return
		SchoolFolk.told(npc.id, words.talk)
		_choices = SchoolFolk._book(npc.id)[words.talk].get("choices", [])
		if not _choices.is_empty():
			_beat = "school:%d" % words.talk
			camera.waiting = true
			dialogue.offer(_choices.map(func(c): return [str(_choices.find(c) + 1), c[0]])))


func _tale_answers(answers: Array) -> void:
	_beat = "tale"
	_choices = answers
	camera.waiting = true
	dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]]))


## What the witch can say to somebody who has just told her something. It is remembered.
func _offer_answers(id: String, beat: String) -> void:
	_beat = beat
	_choices = StoryLines.answers(id, beat)
	camera.waiting = true
	dialogue.offer(_choices.map(func(c): return [str(_choices.find(c) + 1), c[0]]))


## Passers-by keep out of the picture during a scene.
func _process(_delta: float) -> void:
	if not scene.playing():
		return
	for folk in get_tree().get_nodes_in_group("townsfolk"):
		if folk.global_position.distance_to(player.global_position) < 5.0 or folk.global_position.distance_to(scene.global_position) < 5.0:
			folk._model.visible = false
	for npc: Node3D in get_tree().get_nodes_in_group("npc") if not _cast.is_empty() else []:
		if npc.visible and not npc in _cast and npc.global_position.distance_to(player.global_position) < 12.0:
			npc.visible = false
			_sent_off.append(npc)


## Somebody a long way off has something to say; `told` runs with the last of it.
func tell(who: Node3D, lines: Array, told := func(): pass) -> void:
	if camera.active() or scene.playing():
		return
	_after = Callable()
	_beat = ""
	_choices = []
	camera.begin(who)
	_tell(who, lines, told)


## Runs through `lines`, one per press; `told` runs as the last one shows.
## The story step they're ready to talk about; `part` of it, after `first`, if she has answered something.
func _step_talk(npc: Node3D, part: int, first := "") -> void:
	var step := Chapter.current()
	var now: Dictionary = step if part == 0 else step.more[part - 1]
	_part = part
	_tell(npc, ([first] if first != "" else []) + now.lines, func():
		_choices = now.get("choices", [])
		if not _choices.is_empty():
			camera.waiting = true
			dialogue.offer(_choices.map(func(c): return [str(_choices.find(c) + 1), c[0]]))
			return
		Chapter.finish_talk(npc.id)
		if step.done.begins_with("chapter_"):
			_after = main._play_scene.bind(step.done))


func _tell(npc: Node3D, lines: Array, told: Callable) -> void:
	_lines = lines
	_told = told
	camera.restart(lines.size())
	_next(npc)


func _next(npc: Node3D) -> void:
	if _lines.is_empty():
		_chat(npc)
		return
	var i := camera.line()
	if _lines[i] is Array:   # one of two people
		npc = _lines[i][0]
		camera.turn(npc)
	dialogue.say(npc.id, _lines[i] if _lines[i] is String else _lines[i][1])
	if i == _lines.size() - 1:
		_told.call()


func _chat(npc: Node3D) -> void:
	var id: String = npc.id
	var text := Chapter.news(id) if Town.friendship.get(id, 0) > 0 else ""
	var remark := Remarks.next(id, player) if text == "" and _chats == 0 and Town.friendship.get(id, 0) > 0 and not Festival.is_open() else ""
	if text == "" and _chats == 0 and not Festival.is_open():
		var thought := Stories.recall(id)
		if thought == "":
			thought = Comfort.after(id)
		if thought == "":
			thought = Hearts.special_line(id)
		if thought != "":
			remark = thought
	var warm := {}
	if text == "" and remark == "" and _chats == 0 and not Festival.is_open():
		warm = Wishes.next(id, player.wardrobe.look)
		remark = warm.get("say", "")
	var helped := Devotion.help_line(id) if _chats == 0 else []
	if not helped.is_empty():
		text = ""
		remark = helped[0]
		warm = {"gives": helped[1]}
	if text == "" and remark == "" and warm.is_empty() and _chats == 0 and Hearts.stage(id) != "married" and not Festival.is_open():
		warm = Kindness.next(id, player.wardrobe.look)
		remark = warm.get("say", "")
	if text == "" and remark == "" and warm.is_empty() and _chats == 0 and Hearts.stage(id) != "married" and not Festival.is_open():
		remark = Partings.opener(id)
	if remark != "":
		text = remark
	elif text == "" and Festival.is_open() and _chats == 0:
		text = Festival.about().says.get(id, "")
	elif text == "" and CountDay.is_open() and _chats == 0:
		text = CountDay.SAYS.get(id, "")
	elif text == "" and _chats == 0 and Together.word(id) != "":
		text = Together.word(id)
	elif text == "" and Hearts.stage(id) != "" and _chats % 2 == 0:
		text = Hearts.sweet_line(id)
	if text == "" and _chats > 0 and Before.untold(id):
		text = Before.tell(id)
	if text == "":
		text = Town.talk(id, outfit.call())
	else:
		Town.spoke(id)
	_chats += 1
	for item: String in warm.get("gives", {}):
		text += "  (%d %s)" % [warm.gives[item], Factory.ITEMS[item].name]
	dialogue.say(id, text)
	if warm.has("asks"):
		_beat = "care"
		_choices = Kindness.answers(id)
		camera.waiting = true
		dialogue.offer(_choices.map(func(c): return [str(_choices.find(c) + 1), c[0]]))
		return
	var kept := Hearts.morning_gift(id)
	if not kept.is_empty():
		var item: String = kept.keys()[0]
		dialogue.say(id, "Good morning, you. I put something aside for you. (%d %s)" % [kept[item], Factory.ITEMS[item].name])
	dialogue.offer(_replies(id))


func _replies(id: String) -> Array:
	var out := [["E", "Keep talking"]]
	if Shops.minding(id) != "" and not Festival.is_open():
		out.append(["B", "Buy and sell"])
	if Festival.can_dance(id):
		out.append(["F", "Dance together"])
	if Hearts.can_gift(id):
		out.append(["G", "Give a gift"])
	if Comfort.can_hug(id):
		out.append(["U", "A hug"])
	if Visits.can_ask(id):
		out.append(["V", "Come over to mine?"])
	elif Visits.guests.has(id):
		out.append(["V", "Thank you for coming"])
	if Hearts.offering(id) != "":
		out.append(["R", "Offer the %s" % Factory.ITEMS[Hearts.offering(id)].name])
	if Hearts.can_date(id):
		out.append(["T", "Spend the evening together"])
	if Evenings.breakfast(id):
		out.append(["K", "Have breakfast together"])
	if devotion.can_walk(id):
		out.append(["H", "Walk me home?"])
	out.append(["Q", "Goodbye"])
	return out


func _reply(key: String) -> void:
	var npc := camera.npc
	if key.to_int() in range(1, _choices.size() + 1):
		dialogue.muse()
		npc.hint("aside" if randf() < 0.5 else "tilt")
	if _beat == "sad" and key.to_int() in range(1, _choices.size() + 1):
		var said: String = _choices[key.to_int() - 1][1]
		_choices = []
		_beat = ""
		camera.waiting = false
		Comfort.comforted(npc.id)
		if key == "3":
			_after = _embrace.bind(npc, said)
			camera.finish()
		else:
			_tell(npc, [said], func(): pass)
		return
	if _beat.begins_with("request") and key.to_int() in range(1, _choices.size() + 1):
		var said: String = _choices[key.to_int() - 1][1]
		var request := _beat.trim_prefix("request:")
		_choices = []
		_beat = ""
		camera.waiting = false
		if key == "1":
			Quests.accept(request)
		else:
			Onward.put_off[request] = Town.day()
		_tell(npc, [said], func(): pass)
		return
	if _beat == "supper" and key.to_int() in range(1, _choices.size() + 1):
		var said: String = _choices[key.to_int() - 1][1]
		_choices = []
		_beat = ""
		camera.waiting = false
		_tell(npc, [said, Supper.PLATES], Supper.heard.bind(npc.id))
		return
	if _beat == "tale" and key.to_int() in range(1, _choices.size() + 1):
		var said: String = _choices[key.to_int() - 1][1]
		_choices = []
		_beat = ""
		camera.waiting = false
		var id := Errands.word(npc.id)
		var last: String = Errands.CUPS.thanks if id == "" else Errands.step(id).thanks
		if id == "":
			StoryState.set_flag("tale:pim:%s" % key)
			_tell(npc, [said, last], func(): pass)
		else:
			_tell(npc, [said, last], build.tales.heard.bind(npc.id, key.to_int() - 1))
		return
	if _beat == "where" and key.to_int() in range(1, _choices.size() + 1):
		var place: String = _choices[key.to_int() - 1][1]
		_choices = []
		_beat = ""
		_after = _evening.bind(npc, Hearts.go_out(npc.id, place))
		camera.finish()
		return
	if _beat == "company" and key.to_int() in range(1, _choices.size() + 1):
		var words: Array = _choices[key.to_int() - 1][1]
		_choices = []
		_beat = ""
		camera.waiting = false
		Company.answered()
		_tell(npc, words, func(): pass)
		return
	if not _choices.is_empty() and key.to_int() in range(1, _choices.size() + 1):
		var dialogue_line: String = _choices[key.to_int() - 1][1]
		dialogue.say(npc.id, dialogue_line)
		_choices = []
		camera.waiting = false
		if _beat.begins_with("school"):
			SchoolFolk.answered(npc.id, _beat.get_slice(":", 1).to_int(), key.to_int() - 1)
			_beat = ""
			return
		if _beat in ["breakfast", "evening"]:
			Town.warm(npc.id, 1)
			_beat = ""
			_lines = [""]
			camera.restart(1)
			return
		if _beat == "care":
			Kindness.told(npc.id, key.to_int() - 1)
			_beat = ""
			dialogue.offer(_replies(npc.id))
			return
		if _beat != "":
			Stories.answer(npc.id, _beat, key.to_int() - 1)
			if _beat != "talk":
				Stories.finish(npc.id)
			_beat = ""
			return
		var step := Chapter.current()
		if _part < step.get("more", []).size():
			_step_talk(npc, _part + 1, dialogue_line)
			return
		Chapter.finish_talk(npc.id)
		_after = main._play_scene.bind(step.done)
		return
	if not _lines.is_empty():
		return
	if key == "B" and Shops.minding(npc.id) != "" and not Festival.is_open():
		_after = shop.open.bind(Shops.minding(npc.id))
		camera.finish()
		return
	if key == "F" and Festival.can_dance(npc.id):
		_after = _dance.bind(npc)
		camera.finish()
		return
	if key == "U" and Comfort.can_hug(npc.id):
		_after = _embrace.bind(npc, Comfort.hugged(npc.id))
		camera.finish()
		return
	if key == "V" and Visits.guests.has(npc.id):
		_after = Visits.send_home.bind(npc.id)
		_tell(npc, [Visits.FRIENDS[npc.id].bye], func(): pass)
		return
	if key == "V" and Visits.can_ask(npc.id):
		if Visits.invite(npc.id):
			_tell(npc, [Visits.FRIENDS[npc.id].yes], func(): pass)
		else:
			dialogue.say(npc.id, Visits.NOWHERE)
			dialogue.offer(_replies(npc.id))
		return
	if key == "G" and Hearts.can_gift(npc.id):
		camera.paused = true
		gifts.open(npc.id)
		await gifts.closed
		camera.paused = false
	elif key == "R" and Hearts.offering(npc.id) == Hearts.RIBBON:
		Hearts.court(npc.id)
		_tell(npc, Hearts.ANSWERS[npc.id].ribbon, func(): pass)
	elif key == "R" and Hearts.offering(npc.id) == Hearts.PROMISE:
		if not Decor.items.values().any(func(it): return it.type == "bed"):
			dialogue.say(npc.id, "A lantern needs a doorway to hang in. Do you have a home of your own yet? With a bed in it? Build that first. I'll wait.")
			dialogue.offer(_replies(npc.id))
			return
		Hearts.marry(npc.id)
		_after = _wedding.bind(npc)
		_tell(npc, Hearts.ANSWERS[npc.id].promise, func(): pass)
	elif key == "H" and devotion.can_walk(npc.id):
		_after = devotion.walk.bind(npc)
		camera.finish()
	elif key == "T" and Hearts.can_date(npc.id):
		dialogue.say(npc.id, WHERE[npc.id])
		_beat = "where"
		_choices = Hearts.DATES.keys().filter(func(p: String) -> bool: return p != "lighthouse" or StoryState.has_flag("chapter_4")).map(func(p: String) -> Array: return [Hearts.DATES[p].name, p])
		camera.waiting = true
		dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), "%s%s" % [c[0].left(1).to_upper(), Hearts.DATES[c[1]].name.substr(1)]]))
	elif key == "K" and Evenings.breakfast(npc.id):
		Evenings.had_breakfast(npc.id)
		var meal: Array = Evenings.BREAKFAST[npc.id]
		Music.moment("heart", 30.0)
		_tell(npc, [meal[0][Town.day() % 2], meal[1]], func():
			camera.waiting = true
			_choices = meal[2]
			_beat = "breakfast"
			dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]])))


func _give(item: String) -> void:
	var npc := camera.npc
	dialogue.say(npc.id, Hearts.give(npc.id, item))
	dialogue.offer(_replies(npc.id))


# ---- Scenes ----

const AGAIN := {
	"springs": ["The steam had kept their place for them.", "By now they knew which stone was the warm one."],
	"lighthouse": ["They took the path more slowly this time. Neither of them was counting.", "The lamp woke up, and found them there already."],
	"stars": ["Somebody had left a blanket on the wall, just where they'd stood before.", "It was the same sky. It was getting to be theirs."],
	"cablecar": ["The valley lay below them, with two or three more lamps in it than last time.", "They had stopped pointing things out. They only looked."],
}


## Closes the picture to plum, runs `then` in the dark, and opens it again.
func _veil(then: Callable, dark := 0.6) -> void:
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var shade := ColorRect.new()
	shade.color = Color(0.14, 0.08, 0.2, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 1.0, dark)
	tw.tween_callback(then)
	tw.tween_interval(0.35)
	tw.tween_property(shade, "color:a", 0.0, 0.8)
	tw.tween_callback(layer.queue_free)


## Where the pair stands for an evening: [the ground between them, the way they look out, how far
## behind them the camera has room].
static func date_spot(place: String) -> Array:
	var spot: Array = {
		"springs": [Vector2(-110.0, -304.5), Vector3(-0.7, 0, 0.7)],        # over the steaming pools
		"lighthouse": [Vector2(-307.0, 265.0), Vector3(-0.84, 0, -0.55)],   # the headland across from it
		"stars": [Vector2(0.0, -146.4), Vector3(0, 0, 1), 0.4],            # the town below the citadel
		"cablecar": [Vector2(106.8, -162.2), Vector3(-0.97, 0, 0.26)],
	}[place]
	return [Vector3(spot[0].x, Island.height(spot[0].x, spot[0].y), spot[0].y), spot[1].normalized(), spot[2] if spot.size() > 2 else 1.0]


func _place_pair(npc: Node3D, at: Vector3, out: Vector3, gap := 0.42) -> void:
	var right := out.cross(Vector3.UP)
	player.set_flying(false)
	player.velocity = Vector3.ZERO
	player.global_position = _on_ground(at - right * gap)
	player._model.rotation.y = atan2(-out.x, -out.z)
	npc.pose(_on_ground(at + right * gap), out)


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(Island.height(p.x, p.z), p.y - 0.6) + 0.02, p.z)


## Lifts any camera that a slope would swallow.
func _above_ground(shots: Array) -> Array:
	for shot: Dictionary in shots:
		for end in ["from", "to"]:
			var p: Vector3 = shot[end]
			shot[end].y = maxf(p.y, Island.height(p.x, p.z) + 1.1)
	return shots


func _turn_to_each_other(npc: Node3D) -> void:
	var d: Vector3 = npc.global_position - player.global_position
	player._model.rotation.y = atan2(-d.x, -d.z)
	npc.pose(npc.global_position, -d)
	npc.speaking = true


func _evening(npc: Node3D, place: String) -> void:
	if place == "":
		return
	Music.moment("heart", 55.0)
	var back := player.global_position
	var name: String = Town.NPCS[npc.id].name.get_slice(" ", 0)
	var date: Dictionary = Hearts.DATES[place]
	var time := Evenings.which(npc.id, place)
	var words := Evenings.words(npc.id, place, time)
	Evenings.went(npc.id, place)
	var spot := date_spot(place)
	var c: Vector3 = spot[0]
	var out: Vector3 = spot[1]
	var side := out.cross(Vector3.UP)
	var room: float = spot[2]
	_veil(func():
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + (20.5 if place == "stars" else 17.4) * 60.0)
		_cast = [npc]
		_place_pair(npc, c, out)
		var face := c + Vector3(0, 1.35, 0)
		scene.kept = "An evening with %s, at %s" % [name, date.name]
		scene.play(_above_ground([
			{"from": c - out * 6.5 * room + side * 2.2 * room + Vector3(0, 2.3, 0), "to": c - out * 5.0 * room + side * 1.2 * room + Vector3(0, 1.9, 0), "look": c + out * 14.0 + Vector3(0, 1.2, 0), "time": 5.0, "fov": 46.0,
				"text": date.opening if time == 1 else AGAIN[place][time - 2]},
			{"from": c + out * 2.7 + side * 0.9 + Vector3(0, 1.45, 0), "to": c + out * 2.3 + side * 0.5 + Vector3(0, 1.42, 0), "look": face, "time": 5.5, "fov": 38.0,
				"text": "%s: “%s”" % [name, words[0]], "at": 0.0, "act": _turn_to_each_other.bind(npc)},
			{"from": c + out * 2.0 - side * 1.7 + Vector3(0, 1.4, 0), "to": c + out * 2.2 - side * 1.3 + Vector3(0, 1.4, 0), "look": face + side * 0.2, "time": 5.5, "fov": 34.0,
				"text": "%s: “%s”" % [name, words[1]]},
			{"from": c - out * 5.0 * room - side * 2.0 * room + Vector3(0, 2.0, 0), "to": c - out * 9.0 * room - side * 3.5 * room + Vector3(0, 4.2 * room, 0), "look": c + out * 14.0 + Vector3(0, 1.8, 0), "time": 4.5, "fov": 48.0,
				"text": "They stayed until the lamps came on in town.", "at": 0.0, "act": func():
					Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 17.9 * 60.0)
					_place_pair(npc, c, out, 0.3)},
		]))
		scene.ended.connect(func():
			var said := Evenings.answers(npc.id, place, time)
			if said.is_empty():
				_home_again(npc, back, "An evening with %s" % name)
			else:
				_answer_him(npc, words[1], said, _home_again.bind(npc, back, "An evening with %s" % name)), CONNECT_ONE_SHOT))


## At the end of an evening he has asked something, and she can answer.
func _answer_him(npc: Node3D, asked: String, said: Array, then: Callable) -> void:
	_after = then
	_place_facing(npc)
	camera.begin(npc)
	dialogue.say(npc.id, asked)
	_beat = "evening"
	_choices = said
	camera.waiting = true
	dialogue.offer(_choices.map(func(c: Array) -> Array: return [str(_choices.find(c) + 1), c[0]]))


func _place_facing(npc: Node3D) -> void:
	var d: Vector3 = (npc.global_position - player.global_position).slide(Vector3.UP)
	player.global_position = _on_ground(npc.global_position - d.normalized() * 1.25)
	npc.pose(npc.global_position, -d)
	player._model.rotation.y = atan2(-d.x, -d.z)


func _home_again(npc: Node3D, back: Vector3, words: String) -> void:
	_veil(func():
		_cast = []
		for n: Node3D in _sent_off:
			n.visible = true
		_sent_off = []
		npc.unpose()
		player.global_position = back
		player.controls_locked = false
		build.say(words), 0.0)


## Arms round somebody, for as long as it takes to say one thing.
func _embrace(npc: Node3D, words: String) -> void:
	var was := npc.global_position
	var front: Vector3 = (npc.global_position - player.global_position).slide(Vector3.UP).normalized()
	var small: bool = Town.NPCS[npc.id].has("size")
	player.velocity = Vector3.ZERO
	player._model.rotation.y = atan2(-front.x, -front.z)
	_cast = [npc]
	npc.smile_for(player.global_position + front * (0.36 if small else 0.33) + front.cross(Vector3.UP) * 0.07, -front, "hug_down" if Manners.MEN.has(npc.id) else "hug")
	npc.react(words)
	npc._mood = "love" if Hearts.partner() == npc.id else "glad"
	player.strike("grace/hug_down" if small else "grace/hug")
	player.wardrobe.face.mood = "soft"
	player.wardrobe.face._hold(0.0)
	Sound.at("cloth", player.global_position + Vector3(0, 1, 0), -10.0, 0.05)
	Sound.play("heart", -14.0)
	var c := player.global_position + front * 0.16
	var side := front.cross(Vector3.UP)
	var space := player.get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.3, 0), c + side * 2.6 + Vector3(0, 1.4, 0), 1, [player.get_rid()])).is_empty():
		side = -side
	var name: String = Town.NPCS[npc.id].name.get_slice(" ", 0) if npc.id != "bramble" else "Oma Bramble"
	scene.play([{"from": c + side * 2.1 - front * 0.8 + Vector3(0, 1.45, 0), "to": c + side * 1.55 - front * 0.95 + Vector3(0, 1.42, 0), "look": c + Vector3(0, 1.10 if small else 1.36 if Manners.MEN.has(npc.id) else 1.26, 0), "time": maxf(4.5, 1.6 + words.length() * 0.055), "fov": 38.0,
		"text": "%s: “%s”" % [name, words]}])
	scene.ended.connect(func():
		_cast = []
		for n: Node3D in _sent_off:
			n.visible = true
		_sent_off = []
		player.strike("")
		player.wardrobe.face.mood = ""
		player.wardrobe.face._hold(0.0)
		npc.step_out(was), CONNECT_ONE_SHOT)


## One dance under the lanterns, with whoever was asked.
func _dance(npc: Node3D) -> void:
	var back := player.global_position
	var name: String = Town.NPCS[npc.id].name.get_slice(" ", 0)
	var words := Festival.dance(npc.id)
	var c := Town.PLAZA + Vector3(0, 0, 9.4)
	c.y = Island.height(c.x, c.z)
	_veil(func():
		_cast = [npc]
		player.set_flying(false)
		player.velocity = Vector3.ZERO
		player.global_position = _on_ground(c - Vector3(0.62, 0, 0))
		player._model.rotation.y = -PI / 2.0
		player.performing = &"ual/Dance"
		npc.pose(_on_ground(c + Vector3(0.62, 0, 0)), Vector3.LEFT, &"ual/Dance")
		scene.kept = "Dancing with %s" % name
		scene.play([
			{"from": c + Vector3(-2.6, 1.5, 3.6), "to": c + Vector3(-1.0, 1.7, 4.4), "look": c + Vector3(0, 1.3, 0), "time": 5.5, "fov": 44.0,
				"text": Festival.about().dance},
			{"from": c + Vector3(2.0, 1.1, 2.7), "to": c + Vector3(1.4, 1.25, 3.3), "look": c + Vector3(0, 1.45, 0), "time": 5.5, "fov": 40.0,
				"text": "%s: “%s”" % [name, words]},
			{"from": c + Vector3(-1.0, 1.0, 5.0), "to": c + Vector3(-1.5, 0.8, 7.0), "look": c + Vector3(0, 2.6, 0), "look_to": c + Vector3(-1, 9.5, -6), "time": 5.0, "fov": 56.0,
				"text": "And round they went, with everybody's wishes going up over their heads."},
		])
		scene.ended.connect(func():
			player.performing = &""
			_home_again(npc, back, "You danced with %s" % name), CONNECT_ONE_SHOT), 0.4)


## The Lantern Promise, by the fountain with everyone there.
func _wedding(npc: Node3D) -> void:
	Music.moment("heart", 70.0)
	var back := player.global_position
	var id: String = npc.id
	var name: String = Town.NPCS[id].name.get_slice(" ", 0)
	var c := Town.PLAZA + Vector3(0, 0, 5.4)
	c.y = Island.height(c.x, c.z)
	var guests := get_tree().get_nodes_in_group("npc").filter(func(n): return n != npc and n.is_visible_in_tree())
	var petals := _petal_fall(c + Vector3(0, 6.5, 0))
	_veil(func():
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 18.0 * 60.0)
		add_child(petals)
		_cast = [npc] + guests
		_place_pair(npc, c, Vector3(0, 0, 1), 0.5)
		_turn_to_each_other(npc)
		for i in guests.size():
			var a := lerpf(-0.15, PI + 0.15, i / maxf(guests.size() - 1.0, 1.0))
			var at := c + Vector3(cos(a) * 4.6, 0, sin(a) * 3.6 + 1.2)
			guests[i].pose(_on_ground(at), c - at)
		var face := c + Vector3(0, 1.35, 0)
		scene.kept = "The day we hung the lantern"
		scene.play([
			{"from": c + Vector3(-6.0, 5.0, 11.0), "to": c + Vector3(-2.0, 3.4, 8.6), "look": c + Vector3(0, 1.4, -2), "time": 5.5, "fov": 50.0,
				"text": "They hung the lantern by the fountain, where the whole town could see it."},
			{"from": c + Vector3(1.6, 1.5, 2.5), "to": c + Vector3(1.0, 1.45, 2.2), "look": face, "time": 6.5, "fov": 34.0,
				"text": "%s: “%s”" % [name, Hearts.VOWS[id]]},
			{"from": c + Vector3(-1.9, 1.5, 1.9), "to": c + Vector3(-1.5, 1.5, 2.1), "look": face, "time": 5.0, "fov": 34.0,
				"text": "And the witch, who had words for everything, had to try twice."},
			{"from": c + Vector3(0, 3.0, 9.0), "to": c + Vector3(0, 9.0, 17.0), "look": c + Vector3(0, 2, -4), "look_to": c + Vector3(0, 9, -30), "time": 6.0, "fov": 50.0,
				"text": "%s and the witch of Moonwell, one door, one lantern." % name},
		])
		scene.ended.connect(func():
			for g in guests:
				g.unpose()
			petals.queue_free()
			_home_again(npc, back, "%s will come home with you" % name), CONNECT_ONE_SHOT))


func _petal_fall(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 160
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.5, 9)
	p.direction = Vector3(0.3, -1, 0)
	p.spread = 25.0
	p.gravity = Vector3(0.1, -0.12, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.9
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	var petal := QuadMesh.new()
	petal.size = Vector2(0.12, 0.12)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var shape := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var q := Vector2(x - 7.5, y - 7.5) / 7.5
			shape.set_pixel(x, y, Color(1, 1, 1, 1.0 if Vector2(q.x + q.y * 0.5, q.y * 1.7).length() < 0.9 else 0.0))
	paint.albedo_texture = ImageTexture.create_from_image(shape)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.vertex_color_is_srgb = true
	petal.material = paint
	p.mesh = petal
	var tints := Gradient.new()
	tints.colors = PackedColorArray(PETALS)
	p.color_initial_ramp = tints
	return p
