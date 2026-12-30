extends Node3D
## Bootstraps the prototype world in code: sky, light, ground, ore patches, player, build system, HUD.

const PLAYER := preload("res://scripts/player/player.gd")
const BUILD := preload("res://scripts/build/build_system.gd")
const BUILD_UI := preload("res://scripts/ui/build_ui.gd")
const DIALOGUE_UI := preload("res://scripts/ui/dialogue_ui.gd")
const SPLASH := preload("res://scripts/ui/splash_intro.gd")
const DAY_NIGHT := preload("res://scripts/world/day_night.gd")
const MINIMAP_UI := preload("res://scripts/ui/minimap_ui.gd")
const WORLD_MAP := preload("res://scripts/ui/world_map.gd")
const PAGE_PANEL := preload("res://scripts/ui/page_panel.gd")
const CARAVAN_PANEL := preload("res://scripts/ui/caravan_panel.gd")
const QUEST_UI := preload("res://scripts/ui/quest_ui.gd")
const RECIPE_PICKER := preload("res://scripts/ui/recipe_picker.gd")
const CHEST_PANEL := preload("res://scripts/ui/chest_panel.gd")
const RESOURCE_PATCH := preload("res://scripts/world/resource_patch.gd")
const OLD_SAVE_PATH := "user://bloomworks_save.json"  # single save from before slots; becomes slot 1
const SAVE_DIR := "user://saves/"
const SLOTS := ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5", "slot_6", "slot_7", "slot_8", "slot_9", "slot_10", "slot_11", "slot_12"]
## Bump when the save layout changes; older saves still load (missing sections fall back to defaults).
const SAVE_VERSION := 1
const AUTOSAVE_SECONDS := 300.0
const ORE_SEED := 7  # fixed, so source nodes sit in the same cells every run and saves line up
const LIGHTING_PRESETS := [5.5, 12.0, 18.5, 23.0]

## Dev runs (--demo, --shot, test scripts) never autosave over the player's save.
var _autosave_on := OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless"
var _autosave_left := AUTOSAVE_SECONDS
var _new_rank := 0               # what the town has just become, till it's been shown
## The slot F5, F9 and autosave use. Set by the title menu; nothing saves until play starts.
var current_slot := "slot_1"
var playing := false
static var _told := {}           # slot -> [when and how big its file was, slot_info()]
var plan := GivingPlan.new()
var player: CharacterBody3D
var foliage: Foliage
var build: Node3D
var _hud: Hud
var _outfit_name := ""


var _caravan_here := false
var _town_view: TownView
var _props: StoryProps
var _forge: ForgeProps
var _roots: RootProps
var _beacon: BeaconProps
var _gate: GateProps
var _nest: NestProps
var _guide: Guide
var _page_panel: CanvasLayer
var musing: Musing
var _calling: Calling
var _biome_look := 2.0
var _rituals: Rituals
var _tea: TeaParty
var _home: HomeLife
var _devotion: Devotion
var _welcome: Welcome
var _scene: Cutscene


func _ready() -> void:
	if OS.has_feature("template"):   # once the launcher has gone
		get_tree().create_timer(12.0).timeout.connect(FreshLauncher.settle_in)
	UiKit.install(get_tree())
	# Nothing is clicked through Godot's own picking; its mouse ray costs up to 200 ms on this terrain.
	get_viewport().physics_object_picking = false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if FileAccess.file_exists(OLD_SAVE_PATH) and not FileAccess.file_exists(slot_path("slot_1")):
		DirAccess.rename_absolute(OLD_SAVE_PATH, slot_path("slot_1"))
	var splash := SPLASH.new()
	splash.main = self
	add_child(splash)
	_make_environment()
	add_child(WorldTerrain.new())
	_make_ore_patches()

	var machines := FactoryView.new()
	machines.name = "FactoryView"
	add_child(machines)
	add_child(Couriers.new())
	add_child(BrookView.new())
	var pieces := StructureView.new()
	add_child(pieces)
	var things := DecorView.new()
	add_child(things)

	player = PLAYER.new()
	player.position = Vector3(0, 1, 6)
	player.outfit_changed.connect(func(n): _outfit_name = n)
	add_child(player)

	build = BUILD.new()
	build.camera = player.camera
	build.player = player
	$DayNight.follow = player
	build.cast.connect(player.cast)
	build.raising.machines = machines
	build.raising.pieces = pieces
	build.raising.things = things
	build.raising.player = player
	build.raising.arcane.player = player
	add_child(build)

	for id in Factory.STARTING_ITEMS:
		Factory.add_items(id, Factory.STARTING_ITEMS[id])

	_guide = Guide.new()
	_guide.main = self
	_guide.player = player
	_guide.build = build
	add_child(_guide)
	_make_hud()
	var ui := BUILD_UI.new()
	ui.name = "BuildMenu"
	ui.build = build
	add_child(ui)
	var minimap := MINIMAP_UI.new()
	minimap.name = "Minimap"
	minimap.player = player
	add_child(minimap)
	var world_map := WORLD_MAP.new()
	world_map.name = "WorldMap"
	world_map.player = player
	world_map.build = build
	add_child(world_map)
	_outfit_name = Wardrobe.name_of(player.wardrobe.look)

	_town_view = TownView.new()
	add_child(_town_view)
	var seasons := SeasonView.new()
	seasons.town = _town_view
	add_child(seasons)
	seasons.turned.connect(func(kind: String): if playing and not Festival.is_open(): build.say(Season.ALL[kind].begins))
	foliage = Foliage.new()
	add_child(foliage)
	var drawn := DrawnView.new()
	drawn.foliage = foliage
	add_child(drawn)
	var trunks := Trunks.new()
	trunks.player = player
	add_child(trunks)
	add_child(Landmarks.new())
	add_child(Mist.new())
	plan.player = player
	add_child(plan)
	add_child(WorldRim.new())
	add_child(SkyIslands.new())
	var dialogue := DIALOGUE_UI.new()
	add_child(dialogue)
	var quest_ui := QUEST_UI.new()
	quest_ui.name = "Journal"
	quest_ui.player = player
	quest_ui.build = build
	add_child(quest_ui)
	var hands := HandMagic.new()
	hands.name = "HandMagic"
	hands.player = player
	add_child(hands)
	quest_ui.hands = hands
	var picker := RECIPE_PICKER.new()
	picker.name = "RecipePicker"
	add_child(picker)
	build.recipe_requested.connect(picker.open_for)
	var chest_panel := CHEST_PANEL.new()
	chest_panel.name = "ChestPanel"
	chest_panel.player = player
	chest_panel.build = build
	add_child(chest_panel)
	build.storage_requested.connect(chest_panel.open_for)
	var travel := ConfirmationDialog.new()
	travel.name = "TravelPanel"
	travel.ok_button_text = "Travel"
	var stones := ItemList.new()
	stones.custom_minimum_size = Vector2(420, 220)
	travel.add_child(stones)
	add_child(travel)
	var mouse_before := [Input.MOUSE_MODE_CAPTURED]
	build.travel_requested.connect(func(from: Vector2i):
		stones.clear()
		var here := Factory.cell_to_world(from)
		for cell: Vector2i in Factory.machines:
			if cell == from or not Factory.MACHINES[Factory.machines[cell].type].has("teleport"):
				continue
			var there := Factory.cell_to_world(cell)
			var biome := Biomes.dominant(there.x, there.z)
			var where: String = Biomes.LIST[biome].name if biome != "" else "Countryside"
			stones.add_item("%s · %d m away" % [where, int(here.distance_to(there))])
			stones.set_item_metadata(stones.item_count - 1, cell)
		if stones.item_count == 0:
			build.say("Build another Waystone to travel to it")
			return
		stones.select(0)
		travel.title = "Waystone · travel"
		mouse_before[0] = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		travel.popup_centered())
	travel.confirmed.connect(func():
		var picked := stones.get_selected_items()
		if picked.is_empty():
			return
		var cell: Vector2i = stones.get_item_metadata(picked[0])
		var m: Dictionary = Factory.machines[cell]
		var front := Factory.DIRS[int(m.dir)]
		var land := Factory.cell_to_world(cell + front)
		land.y = maxf(Factory.height_of(cell), SkyIslands.ground(land.x, land.z)) + 0.3
		player.global_position = land
		player.velocity = Vector3.ZERO
		Sound.play("mount", -6.0, 0.8)
		build.say("Whoosh!"))
	travel.visibility_changed.connect(func(): if not travel.visible: Input.mouse_mode = mouse_before[0])
	var talk_camera := TalkCamera.new()
	talk_camera.name = "TalkCamera"
	talk_camera.player = player
	talk_camera.dialogue = dialogue
	add_child(talk_camera)
	_scene = Cutscene.new()
	_scene.player = player
	_scene.dialogue = dialogue
	add_child(_scene)
	_props = StoryProps.new()
	add_child(_props)
	_forge = ForgeProps.new()
	add_child(_forge)
	_roots = RootProps.new()
	_roots.tree = Landmarks.elder
	add_child(_roots)
	_beacon = BeaconProps.new()
	add_child(_beacon)
	add_child(ShrineProps.new())
	_gate = GateProps.new()
	add_child(_gate)
	plan.lay(_gate)
	_nest = NestProps.new()
	add_child(_nest)
	_nest.said.connect(func(text: String): build.say(text))
	var festival := FestivalView.new()
	festival.name = "FestivalView"
	festival.player = player
	add_child(festival)
	festival.told.connect(func(text: String): build.say(text))
	var wishes := FestivalPanel.new()
	wishes.name = "FestivalPanel"
	wishes.player = player
	wishes.build = build
	add_child(wishes)
	wishes.chosen.connect(func(i: int): build.say(Festival.wish(i)))
	build.festival_requested.connect(func(kind: String):
		if not Festival.is_open():
			return
		if kind == "wish" and not Festival.wished:
			wishes.open()
		elif kind == "wisps":
			festival.start_wisps()
		elif kind == "hang" and Factory.bag_missing(Festival.price()).is_empty():
			var got := Festival.hang()
			var parts := []
			for item in got:
				parts.append("%d %s" % [got[item], Factory.ITEMS[item].name])
			build.say(Festival.about().offer.done % Festival.hung if got.is_empty() else "The town thanks you with %s" % " and ".join(parts)))
	var festive := [Festival.today(), Festival.is_open()]
	Festival.changed.connect(func():
		if Festival.is_open() and not festive[1]:
			build.say(Festival.about().begun)
		elif Festival.today() and not festive[0]:
			build.say(Festival.about().soon)
		elif festive[1] and not Festival.is_open():
			festival.turn_north(false)
		festive[0] = Festival.today()
		festive[1] = Festival.is_open())
	var page_panel := PAGE_PANEL.new()
	_page_panel = page_panel
	page_panel.player = player
	add_child(page_panel)
	add_child(Countryside.new())
	add_child(preload("res://scripts/world/finds_view.gd").new())
	var secrets := SecretSites.new()
	secrets.name = "SecretSites"
	secrets.player = player
	add_child(secrets)
	build.secrets = secrets
	build.gloomlings = GloomlingView.new()
	build.gloomlings.player = player
	build.gloomlings.build = build
	add_child(build.gloomlings)
	build.gloomlings.said.connect(func(text: String): build.say(text))
	build.gloomlings.settled.connect(_hush_scene)
	add_child(FlowersView.new())
	var wings := WildWings.new()
	wings.name = "WildWings"
	wings.player = player
	add_child(wings)
	add_child(Footpaths.new())
	add_child(HomePlot.new())
	build.cloud = Cloudmere.new()
	build.cloud.player = player
	build.cloud.scene = _scene
	build.cloud.pages = _page_panel
	build.cloud.invited.connect(_invite)
	add_child(build.cloud)
	build.cloud.said.connect(func(text: String): build.say(text))
	build.cloud.slept.connect(func(at: Vector3):
		player.rest("sleep", at, PI, at + Vector3(0, 0.70, 0.1))
		_sleep())
	build.cloud.went_down.connect(func(first: bool):
		if first:
			_arrive()
		else:
			build.say("Home again. The ring over your plot goes back up"))
	build.cat = WitchCat.new()
	build.cat.player = player
	add_child(build.cat)
	build.cat.said.connect(func(text: String): build.say(text))
	build.cat.chosen.connect(func(): get_tree().create_timer(2.2).timeout.connect(func(): get_node("WardrobePanel").open(false, "cat")))
	build.deep = Deep.new()
	build.deep.player = player
	add_child(build.deep)
	build.deep.tide.view = build.gloomlings
	build.deep.tide.woke.connect(_tide_scene)
	build.deep.said.connect(func(text: String): build.say(text))
	build.cast.connect(func(point: Vector3, how: String, _glow: Color):
		if how == "attack":
			build.cloud.spark(point)
			build.hollow.spark(point)
			build.fountain.spark(point)
			build.deep.forest.spark(point)
			build.deep.tide.spark(point)
		if how == "attack" and build.aimed_object == "deep|saltpot":
			build.deep.reef.gate.cauldron.spark()
		if how == "attack" and build.aimed_object.begins_with("deep|tide"):
			build.deep.tides.struck(build.aimed_object.trim_prefix("deep|")))
	build.deep.page.connect(func(content: Array): page_panel.open(content))
	var night := Night.new()
	night.player = player
	add_child(night)
	var remarks := Remarks.new()
	remarks.main = self
	add_child(remarks)
	var company := Company.new()
	company.main = self
	add_child(company)
	var visits := Visits.new()
	visits.main = self
	add_child(visits)
	_home = HomeLife.new()
	_home.main = self
	add_child(_home)
	build.deep.reef.gate.cauldron.woke.connect(_pearl_scene)
	build.driver = Driver.new()
	build.driver.player = player
	build.driver.say = build.say
	add_child(build.driver)
	build.cable = CableCar.new()
	build.cable.player = player
	build.cable.say = build.say
	add_child(build.cable)
	var weather := WeatherView.new()
	weather.player = player
	add_child(weather)
	secrets.said.connect(func(text: String): build.say(text))
	secrets.page.connect(func(content: Array):
		page_panel.open(content)
		var parts := []
		for item in content[2]:
			parts.append("%d %s" % [content[2][item], Factory.ITEMS[item].name])
		if not parts.is_empty():
			build.say("Behind the tablet: %s  ·  Keepers' secrets %d of %d" % [" and ".join(parts), Secrets.taken.size(), Secrets.ALL.size()])
			if Secrets.all_found():
				page_panel.closed.connect(page_panel.open.bind(Secrets.LAST_NOTE), CONNECT_ONE_SHOT | CONNECT_DEFERRED))
	build.notebook_found.connect(func(id: String):
		Music.moment("mystery", 42.0)
		page_panel.open(Chapter.PAGES[id].map(StoryState.address))
		build.say("A page from a blue notebook. That makes %d of %d" % [Finds.count("diary_page", true), Finds.count("diary_page")]))
	build.old_found.connect(func(id: String):
		var about: Array = OldThings.ALL[id]
		var page := OldThings.page(id)
		if page.is_empty():
			build.say("%s. %s" % [about[1], about[3]])
			build._message_timer = 9.0
			return
		Music.moment("mystery", 42.0)
		page_panel.open(page)
		build.say("%s. That's the last of the three  ·  With it: %s" % [about[1], ", ".join(page[2].keys().map(func(item: String) -> String: return "%d %s" % [page[2][item], Factory.ITEMS[item].name]))])
		if OldThings.wholes() == OldThings.WHO.size():
			page_panel.closed.connect(page_panel.open.bind(OldThings.LAST), CONNECT_ONE_SHOT | CONNECT_DEFERRED))
	add_child(LetterBox.new())
	var stall_panel := StallPanel.new()
	stall_panel.name = "StallPanel"
	stall_panel.player = player
	add_child(stall_panel)
	var mayor_panel := MayorPanel.new()
	mayor_panel.name = "MayorPanel"
	mayor_panel.player = player
	add_child(mayor_panel)
	Stall.collected.connect(func(paid: int): build.say("Mr Pell has been by the stall. %d coins are waiting in the box" % paid))
	Letters.changed.connect(func():
		if Letters.waiting >= 0 and playing:
			build.say("There's a letter in the box by the workshop path"))
	build.story_requested.connect(func(object: String):
		if object == "long_song":
			build.long_song.use()
			return
		if object == "coat":
			build.coat.use()
			return
		if object.begins_with("fount:"):
			build.fountain.use(object.trim_prefix("fount:"))
			return
		if object.begins_with("sup:"):
			build.supper.use(object.trim_prefix("sup:"))
			return
		if object.begins_with("tale:"):
			build.tales.use(object.trim_prefix("tale:"))
			return
		if object.begins_with("person:"):
			build.settlers.talk(object.get_slice(":", 1))
			return
		if object.begins_with("high:"):
			build.skyworks.high.use(object.get_slice(":", 1))
			return
		if object.begins_with("swan:"):
			build.skyworks.dock.use(object.get_slice(":", 1))
			return
		if object.begins_with("tram:"):
			build.skyworks.tram.use(object.get_slice(":", 1))
			return
		if object.begins_with("sky:"):
			build.skyworks.use(object.get_slice(":", 1))
			return
		if object == "townbook":
			return
		if object.begins_with("fest:"):
			build.together.use(object.get_slice(":", 1))
			return
		if object.begins_with("count:"):
			build.count.use(object.get_slice(":", 1))
			return
		if object.begins_with("dish:"):
			build.kitchen.use(object.get_slice(":", 1))
			return
		if object.begins_with("lane:"):
			build.lane.use(object.get_slice(":", 1))
			return
		if object.begins_with("happen:"):
			build.happenings.use(object.get_slice(":", 1))
			return
		if object.begins_with("rod:"):
			build.landings.use(object.get_slice(":", 1))
			return
		if object.begins_with("road:"):
			build.travellers.use(object.get_slice(":", 1))
			return
		if object.begins_with("place:"):
			build.gathering.use(object.get_slice(":", 1))
			return
		if object == "desk":
			if StoryState.has_flag("met_mayor"):
				mayor_panel.open()
			return
		if object == "stall:box" and Stall.opened():
			var got: int = Stall.empty_box()
			if got > 0:
				Sound.play("coin", -6.0)
				build.say("%d coins. “%s”" % [got, Stall.slip])
			return
		if object.begins_with("stall"):
			if Stall.opened():
				stall_panel.open()
				return
			get_tree().get_first_node_in_group("stall").lift()
			Stall.open_up()
			build.say("Moira's old stall. Put out what you can spare, and somebody will be by for it before supper")
			return
		if object == "letterbox":
			var letter: Array = Letters.open()
			if letter.is_empty():
				return
			page_panel.open(letter)
			var parts := []
			for item in letter[2]:
				parts.append("%d %s" % [letter[2][item], Factory.ITEMS[item].name])
			if not parts.is_empty():
				build.say("In the envelope: %s" % " and ".join(parts))
			return
		var done: String = Chapter.current().get("done", "")
		if not Chapter.use(object):
			return
		if Chapter.PAGES.has(done):
			page_panel.open(Chapter.PAGES[done].map(StoryState.address), done)
			if done == "letter_found":
				page_panel.closed.connect(_sat_up, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		elif done.begins_with("chapter_") or done == "gate_turned":
			_play_scene(done)
		else:
			if done == "roots_joined":
				_play_scene(done)
				await _scene.ended
			build.say({"springs_solved": "Stone slides on stone behind you", "forge_answered": "The forge doors swing open", "roots_joined": "The roots draw back from the hollow", "lamps_lit": "Nine lamps burn. The keeper's door swings open",
				"water_shared": "Four and four. Something settles on the altar",
				"gate_open": "The key turns by itself. Behind the lock, something stops pulling",
				"nest_laid": "The egg settles, sighs, and knocks"}[done] + (". In the air, in Gran's hand: %s" % GivingPlan.PARTS[done][1].to_lower() if GivingPlan.PARTS.has(done) else ""))
			plan.teach(done))
	var gifts := GiftPanel.new()
	gifts.name = "GiftPanel"
	add_child(gifts)
	var talks := Talks.new()
	talks.name = "Talks"
	talks.main = self
	talks.player = player
	talks.build = build
	talks.dialogue = dialogue
	talks.camera = talk_camera
	talks.gifts = gifts
	talks.bouquets = BouquetPanel.new()
	add_child(talks.bouquets)
	talks.scene = _scene
	talks.outfit = func() -> String: return _outfit_name
	add_child(talks)
	build.talk_requested.connect(talks.begin)
	build.cloud.talk.connect(talks.begin)
	build.fountain = Waterway.new()
	build.fountain.main = self
	build.fountain.player = player
	build.fountain.build = build
	build.fountain.talks = talks
	add_child(build.fountain)
	build.fountain.said.connect(func(text: String): build.say(text))
	build.supper = Supper.new()
	build.supper.main = self
	build.supper.player = player
	build.supper.build = build
	build.supper.talks = talks
	add_child(build.supper)
	build.supper.said.connect(func(text: String): build.say(text))
	build.tales = Errands.new()
	build.tales.main = self
	build.tales.player = player
	build.tales.build = build
	build.tales.talks = talks
	add_child(build.tales)
	_calling = Calling.new()
	_calling.main = self
	add_child(_calling)
	musing = Musing.new()
	musing.main = self
	musing.player = player
	musing.build = build
	musing.talks = talks
	add_child(musing)
	var knacks := Knacks.new()
	knacks.name = "Knacks"
	knacks.main = self
	knacks.player = player
	knacks.build = build
	knacks.hud = _hud
	knacks.musing = musing
	musing.knacks = knacks
	add_child(knacks)
	build.hollow = Hollow.new()
	build.hollow.player = player
	build.hollow.build = build
	build.hollow.scene = _scene
	add_child(build.hollow)
	build.hollow.said.connect(func(text: String): build.say(text))
	build.hollow.talk.connect(talks.begin)
	_far_places()
	build.settlers = Settlers.new()
	build.settlers.main = self
	add_child(build.settlers)
	build.lane = LaneView.new()
	build.lane.main = self
	add_child(build.lane)
	build.gathering = GatheringView.new()
	build.gathering.main = self
	add_child(build.gathering)
	var store := Storehouse.new()
	store.name = "Storehouse"
	store.main = self
	add_child(store)
	build.happenings = Happenings.new()
	build.happenings.main = self
	add_child(build.happenings)
	build.landings = Landings.new()
	build.landings.main = self
	add_child(build.landings)
	build.travellers = Travellers.new()
	build.travellers.main = self
	add_child(build.travellers)
	add_child(LightChannel.new())
	var moments := Moments.new()
	moments.name = "Moments"
	moments.main = self
	add_child(moments)
	quest_ui.moments = moments
	build.count = CountDay.new()
	build.count.main = self
	add_child(build.count)
	build.together = Together.new()
	build.together.main = self
	add_child(build.together)
	build.kitchen = Kitchen.new()
	build.kitchen.main = self
	add_child(build.kitchen)
	build.kitchen.beside = Beside.new()
	build.kitchen.beside.main = self
	build.kitchen.beside.talks = talks
	add_child(build.kitchen.beside)
	build.skyworks = Skyworks.new()
	build.skyworks.main = self
	add_child(build.skyworks)
	Township.arrived.connect(func(): build.say("Somebody's at the gate with nine trunks and a drawing table, asking who's in charge of pretty"))
	build.long_song = LongSong.new()
	build.long_song.main = self
	build.long_song.player = player
	build.long_song.build = build
	build.long_song.scene = _scene
	build.long_song.pages = _page_panel
	add_child(build.long_song)
	build.coat = CoatDay.new()
	build.coat.main = self
	build.coat.player = player
	build.coat.build = build
	build.coat.scene = _scene
	add_child(build.coat)
	add_child(preload("res://scripts/world/mine_yard.gd").new())
	_devotion = Devotion.new()
	_devotion.main = self
	_devotion.player = player
	_devotion.build = build
	add_child(_devotion)
	talks.devotion = _devotion
	_welcome = Welcome.new()
	_welcome.main = self
	_welcome.player = player
	_welcome.build = build
	_welcome.talk = talk_camera
	_welcome.pages = _page_panel
	add_child(_welcome)
	talks.welcome = _welcome
	_guide.welcome = _welcome
	_tea = TeaParty.new()
	_tea.name = "TeaParty"
	_tea.main = self
	_tea.player = player
	_tea.build = build
	_tea.talks = talks
	_tea.scene = _scene
	add_child(_tea)
	Chapter.raised.connect(func(done: String):
		if talk_camera.active():
			await talk_camera.ended
		await get_tree().create_timer(1.2).timeout
		if done.begins_with("chapter_"):
			_play_scene(done)
		else:
			if done == "bowl_set":
				plan.close_up()
			build.say({"stone_raised": "The stone settles into the earth. Press E at it to say good evening", "bowl_set": "The bowl begins to hum. Press E at it to pour something in. A ribbon that ends at it does that by itself", "poured_back": "The rings are full to the brim. The Gate is waiting",
				"egg_answered": "Behind you, somebody puts down a bucket"}[done]))
	build.board_requested.connect(quest_ui.open)
	var caravan_panel := CARAVAN_PANEL.new()
	caravan_panel.name = "CaravanPanel"
	caravan_panel.player = player
	add_child(caravan_panel)
	build.caravan_requested.connect(caravan_panel.open)
	var shop_panel := ShopPanel.new()
	shop_panel.name = "ShopPanel"
	shop_panel.player = player
	add_child(shop_panel)
	talks.shop = shop_panel
	build.shop_requested.connect(shop_panel.open)
	var town_book := TownBook.new()
	town_book.name = "TownBook"
	town_book.player = player
	add_child(town_book)
	build.story_requested.connect(func(object: String): if object == "townbook" and Township.open(): town_book.open())
	var list := MilestonePanel.new()
	list.name = "MilestonePanel"
	list.player = player
	add_child(list)
	build.story_requested.connect(func(object: String): if object == "store:list": list.open())
	Milestones.finished.connect(func(id: String, n: int): build.say(Milestones.ALL[id].levels[n - 1].gets))
	Township.shared.connect(func(coins: int, gifts: Dictionary):
		build.say("The town's share: %d coins%s" % [coins, "".join(gifts.keys().map(func(i: String) -> String: return ", %d %s" % [gifts[i], Factory.ITEMS[i].name]))]))
	Township.grown.connect(_show_growth)
	Warmth.risen.connect(func(n: int):
		if n > 0:
			Sound.play("wake", -7.0)
			build.say(Warmth.STAGES[n - 1][2]))
	Township.ranked.connect(func(rank: int):
		_new_rank = rank
		_show_rank.call_deferred())
	Shops.wished.connect(func(): build.say("The well has a wish for you"))
	Shops.served.connect(func(kind: String):
		shop_panel.close()
		if kind == "bed":
			_sleep()
		else:
			build.say("Warm all the way down. Your feet feel light"))
	Caravan.changed.connect(func():
		if Caravan.here() != _caravan_here:
			_caravan_here = Caravan.here()
			build.say("The Lantern Caravan is camped by the south gate!" if _caravan_here else "The Lantern Caravan rolls on. Back on day %d" % Caravan.next_day()))
	build.use_requested.connect(_use_decor)
	build.seat_requested.connect(_use_seat)
	Factory.storage_changed.connect(_on_storage_changed)
	Graphics.changed.connect(func(mode_name: String): build.say("Graphics: %s" % mode_name))
	_update_story_flags()
	var closet := WardrobePanel.new()
	closet.name = "WardrobePanel"
	var photo := PhotoMode.new()
	photo.name = "PhotoMode"
	photo.player = player
	photo.build = build
	add_child(photo)
	_rituals = Rituals.new()
	_rituals.name = "Rituals"
	_rituals.player = player
	_rituals.build = build
	_rituals.closet = closet
	add_child(_rituals)
	var graces := Graces.new()
	graces.name = "Graces"
	graces.player = player
	graces.build = build
	add_child(graces)
	var stages := Stages.new()
	stages.player = player
	stages.said.connect(build.say)
	add_child(WearyGround.new())
	var echoes := EchoSpots.new()
	echoes.player = player
	echoes.scene = _scene
	echoes.say = build.say
	add_child(echoes)
	add_child(stages)
	graces.did.connect(func(id: String):
		if id in ["twirl", "curtsy"]:
			stages.turn())
	photo.struck.connect(func(pose: String):
		if pose in ["grace/twirl", "grace/curtsy", "ual/Dance"]:
			stages.turn())
	var wheel := SpellWheel.new()
	wheel.name = "SpellWheel"
	wheel.player = player
	wheel.build = build
	wheel.graces = graces
	wheel.journal = get_node("Journal")
	add_child(wheel)
	closet.player = player
	add_child(closet)
	var while_away := WhileAway.new()
	while_away.name = "WhileAway"
	while_away.main = self
	while_away.player = player
	while_away.chosen.connect(_pass_time)
	add_child(while_away)
	var menu := GameMenu.new()
	menu.name = "GameMenu"
	menu.main = self
	menu.player = player
	add_child(menu)
	player.menu_requested.connect(menu.open)
	Sound.attend(self)
	Music.attend(self)
	splash.stage(_autosave_on)

	# Dev flags: `godot --path . -- --demo [--shot=out.png]`
	var args := OS.get_cmdline_user_args()
	if OS.is_debug_build():
		for arg in args:
			if arg.begins_with("--time="):
				var hour := arg.trim_prefix("--time=")
				if hour.is_valid_float():
					Town.debug_set_hour(hour.to_float())
		Town.debug_clock_frozen = "--freeze-time" in args
	if "--demo" in args:
		_build_demo_factory()
	if "--townshot" in args:
		for a in args:
			if a.begins_with("--shot="):
				_townshot_later(a.trim_prefix("--shot="))
	else:
		for a in args:
			if a.begins_with("--shot="):
				_screenshot_later(a.trim_prefix("--shot="))


func _build_demo_factory() -> void:
	Factory.place("gatherer", Vector2i(-5, -4), 1)  # east edge of the moonpetal patch
	for x in range(-4, -2):
		Factory.place("ribbon", Vector2i(x, -4), 1)
	Factory.place("cauldron", Vector2i(-2, -4), 1)
	for x in range(-1, 1):
		Factory.place("ribbon", Vector2i(x, -4), 1)
	Factory.place("chest", Vector2i(1, -4), 0)
	# A small showcase corner: new machines idle next to the line.
	Factory.place("kiln", Vector2i(-2, -8), 0)
	Factory.place("alchemy_table", Vector2i(1, -8), 0)
	Factory.place("ribbon_merger", Vector2i(-2, -6), 0)
	Factory.place("ribbon_mk2", Vector2i(-2, -7), 0)
	Factory.place("big_trunk", Vector2i(2, -8), 0)
	player.position = Vector3(-3, 0.1, 3)
	build.set_tool("ribbon")
	if "--fly" in OS.get_cmdline_user_args():
		player.set_flying(true)


func _screenshot_later(path: String) -> void:
	await get_tree().create_timer(20.0).timeout
	print("frames=", Engine.get_frames_drawn(), " physics=", Engine.get_physics_frames(), " stored=", Factory.totals)
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _townshot_later(path: String) -> void:
	await get_tree().create_timer(2.5).timeout
	player.first_person = false
	player.camera.current = true
	player.camera.global_position = Vector3(0, 24.0, -52.0)
	player.camera.look_at(Vector3(0, 2.5, -132.0), Vector3.UP)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(path)
	# second angle: street-level showing elevation
	player.camera.global_position = Vector3(-28.0, 7.0, -88.0)
	player.camera.look_at(Vector3(2.0, 3.5, -145.0), Vector3.UP)
	await get_tree().create_timer(0.8).timeout
	var p2 := path.replace(".png", "_street.png")
	get_viewport().get_texture().get_image().save_png(p2)
	print("townshots=", path, p2)
	get_tree().quit()


func _make_environment() -> void:
	var day_night := DAY_NIGHT.new()
	day_night.name = "DayNight"
	add_child(day_night)


func _make_ore_patches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ORE_SEED
	var mesh_batches := {}
	# Herb patch, crystal beds, fallen logs, stone rubble, plus the new biome resources
	# (quartz, glowcap, spring water, clay, honey, cloudcotton, aether mote) near the meadow.
	var patches := {
		Vector2i(-6, -4): "moonpetal", Vector2i(6, -6): "sugar_crystal",
		Vector2i(-8, 6): "wood", Vector2i(9, 5): "stone",
		Vector2i(14, -4): "quartz", Vector2i(10, 10): "glowcap",
		Vector2i(-13, -10): "spring_water", Vector2i(-16, 2): "clay",
		Vector2i(2, 14): "honey", Vector2i(-3, 16): "cloudcotton",
		Vector2i(14, 12): "aether_mote",
	}
	var wild := _biome_patches()
	patches.merge(wild)
	for center in patches:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if absi(x) + absi(y) == 2 and rng.randf() < 0.5:
					continue
				var cell: Vector2i = center + Vector2i(x, y)
				var world := Factory.cell_to_world(cell)
				if not wild.has(center) and Island.flat_distance(world.x, world.z) > 0.0:
					continue
				Factory.source_nodes[cell] = patches[center]
				# Preserve the seed's draw order so old saves keep the same source cells.
				var yaw := rng.randf() * TAU
				var offsets: Array[Vector2] = []
				for k in 3:
					offsets.append(Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)))
				var patch := RESOURCE_PATCH.make(patches[center], offsets, yaw)
				patch.position = world + Vector3.UP * (SkyIslands.ground(world.x, world.z) if wild.has(center) else 0.0)
				RESOURCE_PATCH.collect_meshes(patch, mesh_batches)
				patch.free()
	var resource_visuals := Node3D.new()
	resource_visuals.name = "ResourcePatches"
	RESOURCE_PATCH.add_batches(resource_visuals, mesh_batches)
	add_child(resource_visuals)


## One patch of each biome resource, on the gentlest ground found spiralling out from the biome's
## centre (crater rims, river beds and the sea are skipped).
func _biome_patches() -> Dictionary:
	var out := {}
	for id in Factory.ITEMS:
		var biome: String = Factory.ITEMS[id].get("biome", "")
		if biome == "":
			continue
		var centre: Vector2 = Biomes.LIST[biome].center
		var spots := []
		for i in 900:
			var a := i * 2.39996
			var p := centre + Vector2(cos(a), sin(a)) * (12.0 + i * 0.25)
			var y := Island.height(p.x, p.y)
			if p.distance_to(Island.PEAK_SITES.forge[0]) < 18.0 or p.distance_to(Island.PEAK_SITES.elder[0]) < 29.0 or p.distance_to(Island.PEAK_SITES.beacon[0]) < 21.0 or p.distance_to(Island.PEAK_SITES.bamboo[0]) < 15.4 or Countryside.taken(p, 5.0):
				continue
			if y < Island.SEA_LEVEL + 1.0 or Biomes.dominant(p.x, p.y) != biome or Biomes.river_distance(p.x, p.y) < 10.0:
				continue
			var bump := 0.0
			for d in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				bump = maxf(bump, absf(Island.height(p.x + d.x, p.y + d.y) - y))
			spots.append([bump + i * 0.0004, p])
		spots.sort_custom(func(a: Array, b: Array): return a[0] < b[0])
		var chosen: Array[Vector2] = []
		for spot: Array in spots:
			if chosen.size() == 3:
				break
			if chosen.all(func(q: Vector2): return q.distance_to(spot[1]) > 40.0):
				chosen.append(spot[1])
				out[Factory.world_to_cell(Vector3(spot[1].x, 0, spot[1].y))] = id
	for sky in SkyIslands.LIST:
		var c: Vector2 = SkyIslands.LIST[sky].center
		out[Factory.world_to_cell(Vector3(c.x + 4.0, 0, c.y + 2.0))] = SkyIslands.LIST[sky].resource
	return out


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		save_game()
	elif event.is_action_pressed("quick_load"):
		load_game()
	elif event.is_action_pressed("toggle_creative"):
		Factory.creative = not Factory.creative
		build.say("Creative mode: building is free" if Factory.creative else "Survival: building costs items from your bag")
		Factory.storage_changed.emit(Factory.totals)
	elif OS.is_debug_build():
		if event.is_action_pressed("debug_time_preset"):
			var current := Town.hour()
			var next: float = LIGHTING_PRESETS[0]
			for preset: float in LIGHTING_PRESETS:
				if preset > current + 0.04:
					next = preset
					break
			Town.debug_set_hour(next)
		elif event.is_action_pressed("debug_time_back"):
			Town.debug_set_hour(Town.hour() - 1.0)
		elif event.is_action_pressed("debug_time_forward"):
			Town.debug_set_hour(Town.hour() + 1.0)
		elif event.is_action_pressed("debug_time_freeze"):
			Town.debug_clock_frozen = not Town.debug_clock_frozen
		else:
			return
		build.say("%s%s" % [Town.clock_text(), " · clock frozen" if Town.debug_clock_frozen else ""])
		get_viewport().set_input_as_handled()


## A chair in a shop. She gets up to the side: there is usually a table in front.
func _use_seat(seat: Array) -> void:
	var turn := Basis(Vector3.UP, seat[1])
	player.rest("sit", seat[0], seat[1] + PI, seat[0] + turn * seat[2])
	if can_wait():
		build.say("T  Let the time go by")
	player._rise = turn.x * 0.75


## Sit on a chair, or lie down in bed and sleep through to 6:00 the next morning (with a save).
func _use_decor(id: int) -> void:
	var it: Dictionary = Decor.items[id]
	var def: Dictionary = Decor.ITEMS[it.type]
	if def.use == "dress":
		get_node("WardrobePanel").open()
		return
	if def.use == "tea":
		_tea.open(id)
		return
	if def.use == "moment":
		_home.use(id)
		return
	if def.use in ["vanity", "bath"]:
		_rituals.begin(id)
		return
	var turn := Basis(Vector3.UP, it.yaw)
	player.rest(def.use, it.pos, it.yaw + PI, it.pos + turn * def.seat)
	if def.use == "sit" and can_wait():
		build.say("T  Let the time go by")
	if def.use != "sleep":
		return
	if Town.hour() >= 7.0 and Town.hour() < 19.0:
		get_node("WhileAway").open(true)
	else:
		_sleep()


## The night goes by behind a veil: six the next morning, and a save.
var _sleeping := false


func _sleep() -> void:
	StoryState.set_flag("knows_sleep")
	_veil(WhileAway.next(Town.minutes, 6.0), 0.8, true, func(): build.say("Good morning! Day %d" % Town.day()))


## A nap, or a while on a bench. She stays sat, if she was.
func _pass_time(until: float, bed: bool) -> void:
	_veil(until, 0.3, bed, func(): build.say(Town.clock_text()))


## Whether it is anybody's business but hers how the time goes: not in a scene, or a long way from home.
func can_wait() -> bool:
	return playing and not _sleeping and not _scene.playing() and player.global_position.y < 400.0 and not player.flying and not player.swimming


func _veil(until: float, dark: float, up: bool, then: Callable) -> void:
	if _sleeping:
		return
	_sleeping = true
	player.controls_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	var veil := ColorRect.new()
	veil.color = Color(0.08, 0.06, 0.16, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 1.0, 1.2)
	tw.tween_callback(func():
		Town.minutes = until
		if up and _autosave_on and playing:
			save_game("Slept well · saved"))
	tw.tween_interval(dark)
	tw.tween_property(veil, "color:a", 0.0, 1.2)
	tw.tween_callback(func():
		layer.queue_free()
		_sleeping = false
		player.controls_locked = false
		if up:
			player.stand_up()
		then.call())


func save_game(note := "Saved") -> bool:
	var path := slot_path(current_slot)
	var data := {
		"version": SAVE_VERSION,
		"day": Town.day(),
		"saved_at": Time.get_datetime_string_from_system(),
		"factory": Factory.to_save(),
		"structures": Structures.to_save(),
		"decor": Decor.to_save(),
		"land": Shaping.to_save(),
		"lines": Drawn.to_save(),
		"town": Town.to_save(),
		"story": StoryState.to_save(),
		"quests": Quests.to_save(),
		"caravan": Caravan.to_save(),
		"chapter": Chapter.to_save(),
		"hearts": Hearts.to_save(),
		"festival": Festival.to_save(),
		"letters": Letters.to_save(),
		"stories": Stories.to_save(),
		"memories": Memories.to_save(),
		"flowers": Flowers.to_save(),
		"secrets": Secrets.to_save(),
		"shops": Shops.to_save(),
		"stall": Stall.to_save(),
		"township": Township.to_save(),
		"milestones": Milestones.to_save(),
		"warmth": Warmth.to_save(),
		"finds": Finds.to_save(),
		"fishing": Fishing.to_save(),
		"gloomlings": Gloomlings.to_save(),
		"cat": build.cat.to_save(),
		"player": {"position": [player.position.x, player.position.y, player.position.z], "look": _rituals.day_look(), "care": _rituals.to_save(), "devotion": _devotion.to_save(), "face": player.wardrobe.face.worn, "manner": player.manner},
		"hotbar": build.hotbar,
		"plot": Island.PEAK_SITES.home[2],
	}
	# Write beside the save, then swap it in, so a crash mid-write never ruins the old save.
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		build.say("Couldn't save: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var trouble := file.get_error()
	file.close()
	if trouble == OK:
		trouble = DirAccess.rename_absolute(path + ".tmp", path)
	if trouble != OK:
		build.say("Couldn't save: %s. Your last save is still there" % error_string(trouble))
		return false
	_autosave_left = AUTOSAVE_SECONDS
	Sound.play("saved", -12.0)
	build.say("%s (Slot %s)" % [note, current_slot.right(1)])
	return true


static func slot_path(slot: String) -> String:
	return SAVE_DIR + slot + ".json"


## Day and save time of a slot, or {} when it's empty or unreadable.
## {} for an empty slot. `trouble` says why a save that's there can't be opened.
static func slot_info(slot: String) -> Dictionary:
	var stamp := [FileAccess.get_modified_time(slot_path(slot)), FileAccess.get_size(slot_path(slot))] if FileAccess.file_exists(slot_path(slot)) else []
	if _told.get(slot, [null])[0] != stamp:
		_told[slot] = [stamp, _slot_info(slot)]
	return _told[slot][1]


static func _slot_info(slot: String) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {}
	var data = _read_save(slot)
	if data is String:
		return {"name": "", "day": 0, "saved_at": "", "trouble": data}
	return {"name": str(data.get("story", {}).get("witch_name", "")), "day": int(data.get("day", 1)), "saved_at": str(data.get("saved_at", "")).replace("T", " ")}


## What a slot holds, or, in words, why it can't be read.
static func _read_save(slot: String) -> Variant:
	var data = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	if not data is Dictionary or not data.get("factory") is Dictionary or not data.get("player") is Dictionary or not data.get("hotbar") is Array:
		return "This save is damaged"
	if int(data.get("version", 0)) > SAVE_VERSION:
		return "This save is from a newer version of Bloomworks"
	return data


## The most recently saved slot, or "" when there are no saves.
static func latest_slot() -> String:
	var best := ""
	var best_time := ""
	for slot in SLOTS:
		var info := slot_info(slot)
		if not info.is_empty() and not info.has("trouble") and info.saved_at >= best_time:
			best = slot
			best_time = info.saved_at
	return best


## Starts play on a fresh world, in the given slot or the first empty one.
func start_new_game(slot := "") -> void:
	current_slot = slot
	if slot == "":
		current_slot = SLOTS.filter(func(s): return slot_info(s).is_empty())[0]
	playing = true


## Before the first day: who she is.
func meet_witch(slot := "") -> void:
	start_new_game(slot)
	var book := Prologue.new()
	_town_view.add_child(book)
	_scene.plain = true
	_scene.play(book.shots(player.global_position))
	Music.accompany("cine_tender", 44.0)
	_scene.ended.connect(func():
		Music.let_go("cine_tender")
		book.queue_free()
		get_node("WardrobePanel").open(true)
		get_node("WardrobePanel").begun.connect(build.cloud.begin, CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)


## The letter that came with the key in it.
const ARRIVAL := ["A Letter from Moonwell", "To our newest witch{, name},\n\nCongratulations on your graduation!\n\nThe School of Practical Magic has informed us that you've passed all your examinations. Quite an achievement, especially considering the rather unusual combination of Arcane studies, technology, and magic you've chosen to pursue.\n\nI hear you've made quite an impression on your professors. Hopefully, in a good way.\n\nYou will remember your grandmother Moira's little workshop by the lake. She left town eleven years ago, when you were small, and although she promised to return, nobody has worked there since.\n\nWell, the council has been discussing it for quite some time, and we've finally made a decision.\n\nHer place is yours now. The old roof didn't last the winters, so the town has built you a small house on the same stones, and her workbench is waiting inside. The garden is yours too, and the old fence, and whatever might still be growing there.\n\nYou'll find the key enclosed with this letter.\n\nIt's a rather peculiar thing. It feels warm to the touch, even on the coldest mornings. Nobody here knows why, but somehow, we thought it belonged in your hands.\n\nWe hope you'll come visit us soon.\n\nMoonwell could use a little magic these days. The gardens need tending, the old buildings could use some care, and there are still plenty of things waiting to be discovered.\n\nBesides, we have fresh moonpetal buns every morning, and I suspect you'll like them.\n\nWarm wishes,\n\nVesper Vale\nGuildmaster of Moonwell\n\nP.S. Your grandmother always said that one day, someone would come to open that workshop again. I've aired a bed, just in case.\n\n— Barnaby"]


## Who else has been looking after the egg.
func _sat_up() -> void:
	var book := Painting.new()
	_town_view.add_child(book)
	var e := _nest.at(NestProps.EGG) + Vector3(0, 0.8, 0)
	var eye := {"from": e + Vector3(3.2, 1.0, 3.0), "to": e + Vector3(2.8, 0.9, 2.6), "look": e, "fov": 42.0}
	_scene.score = "cine_tender"
	_scene.play([
		book.shot("egg", "So there had been two of them sitting up with it.", Vector3(0.38, 0.55, 0.62), Vector3(0.46, 0.52, 0.78), 6.0, eye),
		book.shot("egg", "One who couldn't get up any more, and one who couldn't go home.", Vector3(0.46, 0.52, 0.78), Vector3(0.52, 0.50, 0.98), 7.0, eye),
	])
	_scene.ended.connect(book.queue_free, CONNECT_ONE_SHOT)


## What was in the envelope, before she reads what it says.
func _invite() -> void:
	var letter := Invitation.new()
	letter.player = player
	letter.scene = _scene
	add_child(letter)
	letter.play()
	_scene.ended.connect(func(): _page_panel.open(ARRIVAL.map(StoryState.address)), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


## How she came here: out of the cloud, over the town, to the workshop.
func _arrive() -> void:
	var gate := Vector3(0, 0, -68)
	var home := Welcome.plot()
	var her := Welcome.gate(2.0) + Vector3(0, 0.05, 0)
	var front := -Welcome.out()
	var aside := front.cross(Vector3.UP)
	var meadow := Vector3(0, 0, 0)
	_welcome.begin()
	var sky := Vector3(-150, 96, 150)
	var ahead := Vector3(0.62, 0, -0.78)
	var out := ahead.cross(Vector3.UP)
	player.global_position = sky
	player.velocity = Vector3.ZERO
	player.set_flying(true)
	player._model.rotation.y = atan2(-ahead.x, -ahead.z)
	Town.minutes = Town.START_HOUR * 60.0
	_scene.kept = "The day I came to Moonwell"
	_scene.play([
		{"from": sky - ahead * 5.2 + out * 1.8 + Vector3(0, 2.6, 0), "to": sky - ahead * 4.0 + out * 1.1 + Vector3(0, 2.0, 0), "look": sky + ahead * 30.0 + Vector3(0, -9.0, 0), "time": 6.0, "fov": 58.0,
			"text": "And then, as the clouds parted, there it was."},
		{"from": gate + Vector3(10, 4.0, 26), "to": gate + Vector3(4, 5.5, 18), "look": gate + Vector3(0, 6, -30), "time": 5.5, "fov": 46.0,
			"text": StoryState.address("Moonwell. The little town you had heard so much about in your grandmother's stories, now spread out beneath you.")},
		{"from": meadow + Vector3(20, 7.0, 26), "to": meadow + Vector3(15, 5.5, 21), "look": meadow + Vector3(-4, 0, -6), "time": 4.5, "fov": 48.0,
			"text": "Beyond the rooftops, the meadows stretched toward the lake, where your grandmother Moira's old workshop once stood."},
		{"from": home + Vector3(21, 8, -14), "to": home + Vector3(15, 5.5, -11.5), "look": home + Vector3(-1, 1.6, 3), "time": 5.0, "fov": 46.0,
			"text": "And there, beside the water, stood a little house with your name carved into its garden gate."},
		{"from": her + front * 3.4 + aside * 1.6 + Vector3(0, 1.3, 0), "to": her + front * 2.6 + aside * 0.9 + Vector3(0, 1.5, 0), "look": her + Vector3(0, 1.25, 0), "time": 5.0, "fov": 38.0,
			"text": "The key was still warm in your hand. Somehow, it felt as though the house had been waiting for you all along.", "at": 0.0, "act": func():
				player.set_flying(false)
				player.velocity = Vector3.ZERO
				player.global_position = her
				player._model.rotation.y = atan2(-front.x, -front.z)
				player._yaw.rotation.y = player._model.rotation.y},
	])
	if not StoryState.has_flag("cloud_met"):   # she left without waiting for it
		_scene.ended.connect(func(): _page_panel.open(ARRIVAL.map(StoryState.address)), CONNECT_ONE_SHOT)


## Something new goes up: a look at it, with whatever the book says; and if that makes the town more than it
## was, the whole of it.
func _show_growth(id: String, level: int) -> void:
	var c := TownGrowth.middle(id)
	var out := Vector3(0, 0, 1)
	if Town.BUILDINGS.has(id):
		out = Town.door(id)[1]
	var side := Vector3(out.z, 0, -out.x)
	var wide := 2.1 if id in ["market", "lamps", "houses"] else 1.0
	var top := c + Vector3(0, 4.6, 0)
	Sound.play("swell", -7.0)
	var eyes := []
	for one: Array in [[1.0, 1.0], [-1.0, 1.0], [1.0, 1.5], [-1.0, 1.5], [1.0, 2.1], [-1.0, 2.1], [1.0, 2.8]]:      # whichever way no other roof's between
		eyes = [c + (out * 17.0 + side * 9.0 * one[0]) * wide + Vector3(0, 7.5 * wide * one[1], 0), c + (out * 14.0 + side * 3.0 * one[0]) * wide + Vector3(0, 6.0 * wide * one[1], 0)]
		if TownGrowth.clear(id, eyes[0], top) and TownGrowth.clear(id, eyes[1], top):
			break
	var shots := [
		{"from": eyes[0], "to": eyes[1], "look": top, "time": 6.5, "fov": 52.0, "text": Township.WORKS[id].levels[level - 1][1]}]
	if _new_rank > 0:
		shots.append(_rank_shot())
	_scene.environment = null
	_scene.kept = Township.WORKS[id].levels[level - 1][0] if _new_rank == 0 else Township.RANKS[_new_rank - 1][0]
	_new_rank = 0
	_scene.play(shots)


func _rank_shot() -> Dictionary:
	return {"from": Vector3(44, 30, -40), "to": Vector3(26, 26, -52), "look": Vector3(0, 6, -122), "time": 8.0, "fov": 52.0, "at": 0.4, "act": func(): Sound.play("great_bell", -12.0, 1.1),
		"text": "%s. “%s”" % [Township.RANKS[_new_rank - 1][0], Township.RANKS[_new_rank - 1][2]]}


## For when it wasn't the book that did it, but something of Amabel's.
func _show_rank() -> void:
	if _new_rank == 0:
		return
	if _scene.playing():
		_scene.ended.connect(_show_rank, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	_scene.environment = null
	_scene.kept = Township.RANKS[_new_rank - 1][0]
	var shots := [_rank_shot()]
	_new_rank = 0
	_scene.play(shots)


## The places that can only be got to by magic. Made afresh for every game that's opened, so that nothing of
## the last one is left standing in them.
func _far_places() -> void:
	if build.dragon and build.dragon.mount:
		build.dragon.vanish()
	for old: FarPlace in FarPlace.all.duplicate():
		old.forget()
		remove_child(old)
		old.queue_free()
	if build.mere:
		build.mere.forget()
		remove_child(build.mere)
		build.mere.queue_free()
	build.mere = Mirrormere.new()
	build.mere.player = player
	build.mere.build = build
	build.mere.scene = _scene
	build.mere.dialogue = _scene.dialogue
	build.mere.pages = _page_panel
	add_child(build.mere)
	build.mere.said.connect(func(text: String): build.say(text))
	build.still = Stillgarden.new()
	build.ever = Evermere.new()
	build.star = FirstStar.new()
	build.under = Undercloud.new()
	for place: FarPlace in [build.still, build.ever, build.star, build.under]:
		place.main = self
		place.player = player
		place.build = build
		place.scene = _scene
		place.dialogue = _scene.dialogue
		place.pages = _page_panel
		add_child(place)
		place.said.connect(func(text: String): build.say(text))


func load_game(slot := "") -> void:
	if slot == "":
		slot = current_slot
	if not FileAccess.file_exists(slot_path(slot)):
		build.say("No save yet (F5 to save)")
		return
	var data = _read_save(slot)
	if data is String:
		build.say(data)
		return
	current_slot = slot      # only now: a save that won't open must not be the one that's written over
	playing = true
	build.edits.forget()
	_far_places()
	if player.wings:
		player.wings.put_away()
	Sound.hush()
	Shaping.from_save(get_tree(), data.get("land", []))
	Drawn.from_save(data.get("lines", []))
	Factory.from_save(data.factory)
	Structures.from_save(data.get("structures", {"pieces": {}}))
	if not data.has("plot"):
		HomePlot.settle(data.get("decor", {}))
	Decor.from_save(data.get("decor", {}))
	HouseShape.tuck_stairs()
	Town.from_save(data.get("town", {}))
	StoryState.from_save(data.get("story", {}))
	Quests.from_save(data.get("quests", {}))
	Caravan.from_save(data.get("caravan", {}))
	Chapter.from_save(data.get("chapter", {}))
	Hearts.from_save(data.get("hearts", {}))
	Festival.from_save(data.get("festival", {}))
	Letters.from_save(data.get("letters", {}))
	Stories.from_save(data.get("stories", {}))
	Memories.from_save(data.get("memories", {}))
	Flowers.from_save(data.get("flowers", {}))
	Secrets.from_save(data.get("secrets", {}))
	Shops.from_save(data.get("shops", {}))
	Stall.from_save(data.get("stall", {}))
	Township.from_save(data.get("township", {}))
	Milestones.from_save(data.get("milestones", {}))
	Warmth.from_save(data.get("warmth", {}))
	Finds.from_save(data.get("finds", {}))
	Fishing.from_save(data.get("fishing", {}))
	Gloomlings.from_save(data.get("gloomlings", {}))
	build.cat.from_save(data.get("cat", {}))
	_town_view.set_fountain(StoryState.has_flag("fountain_fixed"), 0.0)
	player.hold(null)
	player.stand_up()
	player.set_flying(false)
	player.gliding = false
	build.tales.start_over()
	var p: Array = data.player.position
	player.position = Vector3(p[0], p[1], p[2])
	player.velocity = Vector3.ZERO
	_new_rank = 0
	build.skyworks.start_over()
	player.wardrobe.make_up(data.player.get("face", {}))
	player.manner = str(data.player.get("manner", "easy")) if Graces.STANDS.has(str(data.player.get("manner", ""))) else "easy"
	if data.player.has("look"):
		player.wear(data.player.look)
	else:   # a save from before the wardrobe
		player.apply_outfit(int(data.player.get("outfit", 0)))
	_rituals.from_save(data.player.get("care", {}))
	_devotion.from_save(data.player.get("devotion", {}))
	_make_good()
	_calling.catch_up()
	musing.settle()
	for i in mini(data.hotbar.size(), build.HOTBAR_SIZE):
		var id: String = data.hotbar[i]
		build.hotbar[i] = id if build.is_tool(id) else ""
	build.set_tool("")
	build.say("Loaded")


## Things that she'd earned, in games that were closed before the scene had got as far as giving them to her.
func _make_good() -> void:
	if StoryState.has_flag("mere:dance"):
		Shops.owned["look:21"] = true
	if StoryState.has_flag("ever:shawl"):
		StoryState.set_flag("ever_shawl")
		Shops.owned["wear:back:shawl"] = true
	if StoryState.has_flag("star:sung"):
		StoryState.set_flag("spell:wing")


func _on_storage_changed(_totals: Dictionary) -> void:
	_update_story_flags()


func _update_story_flags() -> void:
	_tell_unlocks()
	if Factory.stored("moon_potion") > 0:
		StoryState.set_flag("first_potion_brewed")


## Something new in the catalogue, when a chapter ends.
func _tell_unlocks() -> void:
	for tier: Array in Unlocks.TIERS:
		var told: String = "told_" + tier[0]
		if StoryState.has_flag(tier[0]) and not StoryState.has_flag(told):
			StoryState.set_flag(told)
			if playing and not Factory.creative and not _scene.playing():
				build.say("New in the catalogue: %s" % ", ".join(Unlocks.opened_by(tier[0]).slice(0, 5)))
				build._message_timer = 9.0


func _story_objective() -> String:
	var chapter := Chapter.objective(player.global_position)
	return chapter if chapter != "" else Quests.next_objective()


## The Old Hush drops off to sleep, with everybody who helped lying against it.
func _hush_scene() -> void:
	var c: Vector3 = Gloomlings.spots()[Gloomlings.BIG][0]
	await get_tree().create_timer(1.0).timeout
	_scene.score = "cine_tender"
	_scene.play([
		{"from": c + Vector3(6.5, 2.6, 6.0), "to": c + Vector3(5.2, 2.0, 5.0), "look": c + Vector3(0, 1.5, 0), "time": 5.0, "fov": 46.0,
			"text": "Five deep breaths, and the cold was gone."},
		{"from": c + Vector3(1.6, 1.3, 5.2), "to": c + Vector3(2.6, 1.1, 4.6), "look": c + Vector3(0.6, 0.7, 2.6), "time": 4.6, "fov": 38.0,
			"text": "Nobody moved for a while. It would have been rude."},
		{"from": c + Vector3(-7, 5, 10), "to": c + Vector3(-10, 11, 17), "look": c + Vector3(0, 2, 0), "time": 5.5, "fov": 52.0,
			"text": "Under the whole grove, very slowly, something began to snore."},
	])


## The Long Tide opens its eyes.
func _tide_scene() -> void:
	var c: Node3D = build.deep.tide._g.root
	await get_tree().create_timer(1.0).timeout
	_scene.score = "cine_awe"
	_scene.play([
		{"from": c.to_global(Vector3(5.2, 2.6, 8.8)), "to": c.to_global(Vector3(4.4, 2.3, 8.0)), "look": c.to_global(Vector3(0.6, 1.9, 4.2)), "time": 5.0, "fov": 48.0,
			"text": "It looked at the flowers first, and then at you."},
		{"from": c.to_global(Vector3(12, 5.0, 9)), "to": c.to_global(Vector3(14, 5.6, 6)), "look": c.to_global(Vector3(0, 2.6, 0)), "time": 6.5, "fov": 58.0,
			"text": "It had slept for so long that a garden had grown on its back. It got up carefully, so that no flower fell off."},
	])


## The Sea Cauldron wakes, and Pearlhaven with it.
func _pearl_scene() -> void:
	var reef: Reef = build.deep.reef
	var pot: Node3D = reef.gate.cauldron
	var t := Reef.on_ground(Biomes.DROWNED)
	var isle := Vector3(Biomes.REEF.x, 0, Biomes.REEF.y)
	var ring := func():
		Sound.at("sea_bell", t + Vector3(0, 14.5, 0), 4.0, 0.0, 100)
		player._light._burst(t + Vector3(0, 14.6, 0), Color("ffe3a0"), 24, 0.5, 1.8, Vector3(0, -0.6, 0), 0.09)
	await get_tree().create_timer(1.4).timeout
	_scene.play([
		{"from": pot.to_global(Vector3(2.5, 3.6, 2.6)), "to": pot.to_global(Vector3(1.9, 4.0, 1.7)), "look": pot.to_global(Vector3(0, 1.6, 0)), "time": 5.0, "fov": 58.0,
			"text": "It wasn't loud, but you could hear it everywhere."},
		{"from": t + Vector3(15, 11.2, 9), "to": t + Vector3(9, 10.0, 14), "look": t + Vector3(-1, 1.0, 0), "time": 6.0, "fov": 60.0, "at": 0.0, "act": func(): Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 19.3 * 60.0),
			"text": "One lamp came on in the drowned town. Then the one beside it. Then the next."},
		{"from": t + Vector3(9, 17.5, 9), "to": t + Vector3(7, 16.6, 10.5), "look": t + Vector3(0, 14.6, 0), "time": 5.5, "fov": 44.0,
			"text": "Nobody had touched the bell.", "at": 0.8, "act": ring},
		{"from": isle + Vector3(120, 60, -40), "to": isle + Vector3(105, 74, -75), "look": isle + Vector3(10, 0, -5), "time": 6.5, "fov": 52.0,
			"text": "A moment later, from far across the water, Moonwell's bell answered.", "at": 2.0, "act": func(): Sound.play("hand_bell", -15.0, 0.84)},
	])
	build.say("Pearlhaven is awake. The sea knows you now: you swim much faster  ·  two Golden Sprouts, three Moon Pearls and 300 coins")
	build._message_timer = 26.0


## Short scenes in the live world. The fountain's water and the crystal wait for their shot.
## What is written under the picture a scene leaves in the scrapbook.
const KEPT := {"fountain": "The day the fountain woke", "supper": "Four places", "chapter_6": "What Isolde said", "chapter_7": "The night we poured it back", "chapter_8": "Everybody, all together"}


const SCORES := {"supper": "cine_tender", "chapter_1": "cine_awe", "chapter_2": "cine_awe", "chapter_4": "cine_awe", "chapter_5": "cine_awe", "chapter_6": "cine_tender"}


func _person(id: String) -> Node3D:
	return get_tree().get_nodes_in_group("npc").filter(func(n: Node3D) -> bool: return n.id == id)[0]


## `shot` with these said in it, one after another, each for as long as it takes to read.
func _spoken(shot: Dictionary, lines: Array) -> Dictionary:
	var out := shot.duplicate()
	var at := 0.6
	out.words = []
	for one: String in lines:
		out.words.append([at, one])
		at += 1.5 + one.length() / 15.0
	out.time = at + 0.2
	return out


## Somebody standing behind a lit window, seen only as her outline.
func _shade_in(pane: Vector3) -> Node3D:
	var half := [Vector2(0, 0.405), Vector2(0.03, 0.4), Vector2(0.045, 0.375), Vector2(0.042, 0.345), Vector2(0.066, 0.325), Vector2(0.081, 0.285), Vector2(0.08, 0.24), Vector2(0.066, 0.195), Vector2(0.042, 0.165), Vector2(0.034, 0.135), Vector2(0.045, 0.112),
		Vector2(0.10, 0.09), Vector2(0.138, 0.06), Vector2(0.155, 0.01), Vector2(0.162, -0.10), Vector2(0.158, -0.22), Vector2(0.15, -0.30), Vector2(0.165, -0.449)]
	var line := PackedVector2Array(half)
	for k in range(half.size() - 1, 0, -1):
		line.append(half[k] * Vector2(-1, 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in Geometry2D.triangulate_polygon(line):
		st.add_vertex(Vector3(line[k].x, line[k].y, 0))
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.albedo_color = Color("54434a")
	out.material_override = dark
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	out.global_position = pane - Vector3(0.09, 0, 0)
	out.hide()
	return out


func _play_scene(id: String) -> void:
	_scene.kept = KEPT.get(id, "")
	_scene.score = SCORES.get(id, "cine_wonder")
	Sound.scene(id)
	if id in Music.GREAT:
		Music.moment("gate", 75.0)
	if id == "fountain":
		_scene.keep_at = 4
		_scene.play(build.fountain.shots(_town_view.set_fountain))
	elif id == "supper":
		_scene.keep_at = 9
		_scene.play(build.supper.shots())
	elif id == "chapter_1":
		var s: Array = Island.PEAK_SITES.dragon
		var d := Vector3(s[0].x, s[2], s[0].y)
		var c := d + Vector3(2.0, 1.2, 8.5)
		var hill := _gate.global_position
		var spark := _far_light(c + Vector3(0, 5.0, 3.0))
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 20.6 * 60.0)
		_props.grow(false, 0.0)
		_scene.ended.connect(func():
			Night.hush(false, get_tree())
			spark.queue_free(), CONNECT_ONE_SHOT)
		_scene.play([
			{"from": hill.lerp(Town.PLAZA, 0.16) + Vector3(0, 13, 4), "to": hill.lerp(Town.PLAZA, 0.24) + Vector3(0, 14, 4), "look": Town.PLAZA + Vector3(0, 8, 0), "time": 7.0, "fov": 52.0,
				"text": "From the hill by the Moon Gate, you could see how dim the town had become.", "at": 0.0, "act": func(): Night.hush(true, get_tree(), true)},
			{"from": Vector3(20, 62, 10), "to": Vector3(24, 64, -8), "look": d + Vector3(-14, 2, 0), "time": 7.0, "fov": 40.0,
				"text": "That night, a small light came on, high up on Frostpeak. Nobody had lit it.", "at": 1.6, "act": func():
					_props.grow(true, 2.4)
					create_tween().tween_property(spark, "scale", Vector3.ONE, 2.4).set_trans(Tween.TRANS_SINE)},
			{"from": Vector3(24, 64, -8), "to": Vector3(22, 70, 4), "look": d + Vector3(-14, 2, 0), "time": 8.4, "fov": 40.0,
				"over": 0},
		])
	elif id == "chapter_2":
		var f: Vector3 = _forge.global_position
		var fennick := _person("fennick")
		_forge.calm(false, 0.0)
		_scene.play([
			{"from": f + Vector3(-0.6, 2.7, 4.2), "to": f + Vector3(-1.0, 2.2, 3.4), "look": f + Vector3(-3.4, 0.7, 0), "time": 5.0, "fov": 46.0, "at": 1.4, "act": _forge.run_down},
			{"from": f + Vector3(6.4, 3.0, 5.4), "to": f + Vector3(5.6, 2.7, 4.8), "look": f + Vector3(-2.6, 1.0, 0), "time": 8.0, "fov": 52.0, "at": 1.0, "act": _forge.answer},
			{"from": f + Vector3(1.5, 1.75, 1.5), "to": f + Vector3(1.0, 1.7, 1.3), "look": f + Vector3(-1.9, 1.45, 0.5), "time": 10.5, "fov": 40.0,
				"at": 0.0, "act": fennick.pose.bind(f + Vector3(-1.9, 0.1, 0.5), Vector3(1.0, 0, 0.55)),
				"words": [[1.0, "“Did you feel that?”"], [3.8, "“That wasn't the furnace. That was something answering.”"], [7.8, "“...I think it heard us.”"]]},
			{"from": f + Vector3(9.0, 3.4, 8.0), "to": f + Vector3(13.0, 7.0, 11.0), "look": f + Vector3(-4, 2.0, 0), "time": 8.4, "fov": 48.0,
				"over": 1, "at": 0.0, "act": func():
					fennick.unpose()
					_props.open_face(0, true, 2.4)},
		])
	elif id == "roots_joined":
		var r: Vector3 = _roots.global_position
		_scene.play([
			{"from": r + Vector3(-10.5, 4.2, 6.8), "to": r + Vector3(-7.0, 3.4, 5.8), "look": r + Vector3(-7.5, 0.2, 0), "look_to": r + Vector3(-1.0, 1.0, 0), "time": 5.0, "fov": 52.0, "at": 0.6, "act": _roots.flow},
			{"from": r + Vector3(-34, 26, 26), "to": r + Vector3(-31, 25, 24), "look": r + Vector3(7, 26, 0), "time": 6.0, "fov": 56.0, "at": 1.0, "act": Landmarks.elder.look_round.bind(4.0)},
			{"from": r + Vector3(-13.0, 2.4, 6.0), "to": r + Vector3(-12.0, 2.2, 5.4), "look": r + Vector3(4, 4.0, 0), "time": 7.0, "fov": 56.0, "at": 0.8, "act": _roots.beat},
		])
	elif id == "chapter_3":
		var r: Vector3 = _roots.global_position
		var tree := Landmarks.elder
		var w := Chapter.speaker()
		var way := (player.global_position - w) * Vector3(1, 0, 1)
		var stone := Factory.world_to_cell(w)
		var front := Vector3.BACK.rotated(Vector3.UP, FactoryView.dir_to_yaw(Factory.machines[stone].dir if Factory.machines.has(stone) else 0))
		way = front if way.dot(front) >= 0.0 else -front      # the side with the writing on it that she is nearest to
		var by := way.cross(Vector3.UP)
		var here := w + way * 2.1 - by * 0.25
		if Factory.column(Factory.world_to_cell(here)).is_empty():
			player.global_position = here + Vector3(0, 0.15, 0)
			player._model.rotation.y = atan2(way.x, way.z)
		tree.bloom(false, 0.0)
		_scene.play([
			{"from": w + way * 5.4 + by * 1.7 + Vector3(0, 2.3, 0), "to": w + way * 5.0 + by * 1.5 + Vector3(0, 2.2, 0), "look": w + way * 0.5 - by * 1.3 + Vector3(0, 1.5, 0), "time": 2.6, "fov": 48.0,
				"choices": ["Good evening.", "Good evening. I'm sorry it's been so long.", "(Put your hand on the stone) Good evening."]},
			{"from": w + way * 5.0 + by * 1.5 + Vector3(0, 2.2, 0), "to": w + way * 6.6 + by * 2.6 + Vector3(0, 3.2, 0), "look": w + Vector3(0, 1.3, 0), "time": 5.5, "fov": 48.0, "at": 0.4, "act": _roots.hear},
			{"from": r + Vector3(-34, 26, 26), "to": r + Vector3(-37, 28, 28), "look": r + Vector3(7, 26, 0), "time": 7.5, "fov": 56.0, "at": 2.4, "act": func():
				tree.look_round(4.0)
				tree.bloom(true, 3.6)},
			{"from": r + Vector3(-11.0, 2.4, 6.0), "to": r + Vector3(-9.6, 2.1, 5.0), "look": r + Vector3(1.0, 1.8, 0), "time": 7.5, "fov": 52.0, "at": 0.8, "act": _roots.reply,
				"words": [[3.0, "I don't know if it understood me. But something answered."]]},
			{"from": r + Vector3(-30, 14, 26), "to": r + Vector3(-40, 20, 32), "look": r + Vector3(4, 20, 0), "time": 8.4, "fov": 56.0,
				"over": 2, "at": 0.0, "act": _props.open_face.bind(1, true, 2.4)},
		])
	elif id == "chapter_4":
		var b: Vector3 = _beacon.global_position
		var tower := b + Vector3(-6, 0, 0)
		var roof := Vector3(-7.0, 6.0, -146.5)
		var pane := Town.center("tower_e") + Vector3(4.0, 9.2, 5.052)
		var watching := _shade_in(pane)
		var orin := _person("orin")
		var up := BeaconProps.STAR_WAY.normalized()
		var toward := Vector3(up.x, 0, up.z).normalized()
		_beacon.burn(false)
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 19.6 * 60.0)
		_scene.play([
			{"from": b + Vector3(3.8, 2.6, 5.6), "to": b + Vector3(2.8, 2.2, 4.5), "look": b + Vector3(0.4, 1.4, 1.2), "time": 5.5, "fov": 44.0,
				"text": "Three lanterns, four pieces of fallen star, and nothing borrowed.", "at": 1.8, "act": _beacon.burn.bind(true)},
			{"from": tower + Vector3(34, 9, -26), "to": tower + Vector3(40, 7, -30), "look": tower + Vector3(0, 18, 0), "look_to": tower + Vector3(2, 33, 2), "time": 7.5, "fov": 58.0, "at": 0.6, "act": _beacon.raise_star.bind(6.5)},
			{"from": roof + toward * 2.3 + Vector3(0.7, 1.5, 0), "to": roof + toward * 1.9 + Vector3(0.5, 1.55, 0), "look": roof + Vector3(0, 1.55, 0), "time": 6.0, "fov": 36.0, "at": 0.0, "act": orin.pose.bind(roof, toward),
				"words": [[1.0, "“There it is. Nobody had to lose anything for that one.”"]]},
			{"from": roof + Vector3(2.2, 0.9, -2.3), "to": roof + Vector3(1.8, 0.8, -1.9), "look": roof + Vector3(0, 1.5, 0) + up * 24.0, "time": 6.5, "fov": 58.0,
				"words": [[0.8, "“I'll sit with it for a while, if you don't mind. On my own.”"]]},
			{"from": pane + Vector3(0.9, -0.5, 3.6), "to": pane + Vector3(0.6, -0.3, 2.9), "look": pane + Vector3(0, 0.1, 0), "time": 5.5, "fov": 36.0, "at": 0.2, "act": func():
				watching.show()
				watching.create_tween().set_trans(Tween.TRANS_SINE).tween_property(watching, "position:x", pane.x + 0.05, 2.2)},
			{"from": tower + Vector3(44, 6, -32), "to": tower + Vector3(56, 10, -40), "look": tower + Vector3(2, 30, 2), "time": 8.4, "fov": 58.0,
				"over": 3, "at": 0.0, "act": func():
					orin.unpose()
					watching.queue_free()
					_props.open_face(2, true, 2.4)},
		])
	elif id == "chapter_5":
		var s: Array = Island.PEAK_SITES.dragon
		var c := Vector3(s[0].x + 2.0, s[2] + 1.2, s[0].y + 8.5)
		var chest := Frostpeak.dragon_chest
		var head := Frostpeak.dragon_head
		var face := head.origin
		var ahead := head.basis.z.normalized()
		var aside := ahead.cross(Vector3.UP)
		var her := player.global_position
		var off := (her - c).slide(Vector3.UP).normalized()
		var to_face := (face - her).slide(Vector3.UP).normalized()
		_props.wake(false, 0.0)
		_props.open_face(3, false, 0.0)
		_scene.play([
			{"from": her + off * 3.4 + Vector3(0.8, 2.2, 0), "to": her + off * 2.6 + Vector3(0.6, 2.0, 0), "look": c + Vector3(0, 1.0, 0), "time": 5.5, "fov": 46.0, "at": 1.4, "act": _props.open_face.bind(3, true, 2.4)},
			{"from": c + Vector3(-7.0, 1.6, 9.0), "to": c + Vector3(-4.0, 2.2, 5.0), "look": chest, "time": 7.0, "fov": 48.0, "at": 0.8, "act": func():
				_props.wake(true, 11.0)
				_props.shed()},
			{"from": Frostpeak.before_her(8.6, 4.6, 0.6), "to": Frostpeak.before_her(7.0, 3.4, 0.2), "look": Frostpeak.before_her(1.6, 0.1, 0.1), "time": 9.0, "fov": 42.0, "words": [[5.2, "“...Moira?”"]]},
			_spoken({"from": Frostpeak.before_her(5.6, 1.8, 0.5), "to": Frostpeak.before_her(5.0, 1.5, 0.4), "look": Frostpeak.before_her(1.2, 0.0, 0.2), "fov": 40.0}, [
				"“No. You are not Moira. You have her eyes, though.”", "“How long has it been? I can no longer count the seasons from down here.”"]),
			_spoken({"from": her - to_face * 3.6 + to_face.cross(Vector3.UP) * 1.2 + Vector3(0, 2.0, 0), "to": her - to_face * 3.2 + to_face.cross(Vector3.UP) * 1.0 + Vector3(0, 1.9, 0), "look": her + to_face * 6.0 + Vector3(0, 2.6, 0) - to_face.cross(Vector3.UP) * 0.6, "fov": 54.0}, [
				"“You came all this way to see me. Tell me, little witch... did she send you?”"]).merged({"choices": ["She told me to look after you.", "I came to find out what holds this island up.", "I'm here because you shouldn't have to do this alone."]}),
			_spoken({"from": Frostpeak.before_her(7.0, -3.0, 1.0), "to": Frostpeak.before_her(8.4, -4.0, 1.6), "look": Frostpeak.before_her(0.6, 0.0, 0.3), "fov": 50.0}, ["“I see.”", "“Then perhaps... the promise has not been entirely forgotten.”"]),
			{"from": c + Vector3(10, 9, 20), "to": c + Vector3(15, 16, 30), "look": chest + Vector3(0, 2, 0), "time": 8.4, "fov": 50.0,
				"over": 4},
		])
	elif id == "chapter_6":
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 20.9 * 60.0)
		var step := Town.PLAZA + Vector3(0, 0, 4.7)
		step.y = Island.height(step.x, step.z)
		var folk := {}
		for npc: Node3D in get_tree().get_nodes_in_group("npc"):
			if npc.is_visible_in_tree():
				folk[npc.id] = npc
		var speaker: Node3D = folk.isolde
		speaker.pose(step + Vector3(0, 0.02, 0), Vector3(0, 0, 1))
		var crowd := ["barnaby", "pim", "vesper", "thessaly", "odile", "fennick", "juniper", "orin", "marlow", "sorrel", "wren", "nettie", "zahra", "kito", "lumi"].filter(func(n): return folk.has(n))
		var seats := {}
		for i in crowd.size():
			var a := lerpf(0.28, PI - 0.28, (i % 8) / 7.0) if i < 8 else lerpf(0.4, PI - 0.4, (i - 8) / 6.0)
			var at := step + Vector3(cos(a), 0, sin(a)) * (4.6 if i < 8 else 6.4)
			at.y = Island.height(at.x, at.z)
			seats[crowd[i]] = at
			folk[crowd[i]].pose(at + Vector3(0, 0.02, 0), step - at)
		player.global_position = step + Vector3(-2.3, 0.05, 1.6)
		player._model.rotation.y = atan2(-2.3, 1.6)
		var close_up := func(who: String, side: float) -> Dictionary:
			var at: Vector3 = seats[who]
			var to := (step - at).normalized()
			var tall: float = folk[who].eye_height()
			return {"from": at + to * 1.9 + to.cross(Vector3.UP) * side + Vector3(0, tall + 0.02, 0), "to": at + to * 1.6 + to.cross(Vector3.UP) * side * 0.7 + Vector3(0, tall, 0), "look": at + Vector3(0, tall - 0.1, 0)}
		var view: FestivalView = get_node("FestivalView")
		var face := Frostpeak.dragon_head.origin
		var ahead := Frostpeak.dragon_head.basis.z.normalized()
		var mayor := step + Vector3(0, 1.42, 0)
		# Eleven years ago, while she tells it.
		var past := _the_past()
		var bench: Vector3 = past.bench
		var gran: Node3D = _nest.moira
		var held := _gate.yard(Vector3(-1.3, 0.05, 3.2))      # where she stood with the lantern
		var shut := _gate.yard(Vector3(0.6, 0.05, 2.0))
		var ring := _gate.middle()
		var sky: DayNightEnvironment = past.sky
		var eye := {"from": mayor + Vector3(-1.0, 0.0, 1.9), "to": mayor + Vector3(-0.7, 0.0, 1.6), "look": mayor, "fov": 32.0}
		var says := func(who: String) -> void:
			for one: String in folk:
				folk[one].speaking = one == who
				folk[one]._mood = "sad" if one in ["isolde", "sorrel", "orin"] else "calm"
		var near := {"from": mayor + Vector3(0.9, 0.05, 2.5), "to": mayor + Vector3(0.6, 0.03, 2.0), "look": mayor, "fov": 34.0, "at": 0.0, "act": says.bind("isolde")}
		var nearer := {"from": mayor + Vector3(0.5, 0.05, 2.1), "to": mayor + Vector3(0.35, 0.03, 1.7), "look": mayor, "fov": 32.0, "at": 0.0, "act": says.bind("isolde")}
		var of := func(who: String, side: float, lines: Array, act = null) -> Dictionary:
			return _spoken(close_up.call(who, side).merged({"fov": 34.0, "at": 0.0, "act": act if act != null else says.bind(who)}), lines)
		_scene.play([
			{"from": step + Vector3(-1.5, 5.2, 13.5), "to": step + Vector3(-0.8, 3.6, 10.5), "look": step + Vector3(0, 1.8, 0), "time": 5.5, "fov": 50.0},
			_spoken(near, ["“I have something to tell you. I have spent eleven years not telling it.”"]),
			_spoken({"from": step + Vector3(1.4, 2.0, -1.4), "to": step + Vector3(0.8, 2.1, -1.8), "look": step + Vector3(-0.4, 1.0, 5.0), "fov": 52.0}, [
				"“The Moon Gate never broke. Moira and I put it to sleep, because it was draining someone dry.”"]),
			_spoken(past.book.shot("flood", "", Vector3(0.5, 0.52, 0.80), Vector3(0.45, 0.50, 0.92), 10.0, eye), [
				"“There is a dragon beneath this island. You have seen the old bones on the east ridge. They are hers. She is alive.”"]),
			_spoken(past.book.shot("lift", "", Vector3(0.46, 0.62, 0.84), Vector3(0.55, 0.42, 0.92), 10.0, eye), [
				"“When the great flood came, she put her back under this land and lifted it into the sky. She has held us up for three hundred years.”"]),
			_spoken(past.book.shot("promise", "", Vector3(0.40, 0.58, 0.80), Vector3(0.52, 0.48, 0.92), 10.0, eye), [
				"“The first people promised that she would never have to carry us alone. They came every evening, with food and water. They said good evening.”"]),
			_spoken(past.book.shot("gate", "", Vector3(0.50, 0.45, 0.78), Vector3(0.50, 0.54, 0.96), 16.0, eye), [
				"“Then they built the Gate. It was meant to take only a little warmth, a little light. But there was always another lamp to light.”",
				"“We remembered the tap. We forgot that there was someone on the other end of it.”"]),
			_spoken({"from": bench + Vector3(1.6, 1.5, 4.6), "to": bench + Vector3(0.9, 1.35, 3.7), "look": bench + Vector3(0, 0.95, 0), "fov": 40.0, "at": 0.0, "act": func():
					says.call("")
					past.book.visible = false
					past.sheet.visible = true
					past.tea.visible = true
					sky.recall = 16.0
					speaker.pose(bench + Vector3(-0.38, 0, 0.12), Vector3(0.35, 0, 1), &"ual/Sitting_Idle")
					gran.visible = true
					gran.process_mode = Node.PROCESS_MODE_INHERIT
					gran.pose(bench + Vector3(0.38, 0, 0.12), Vector3(-0.35, 0, 1), &"ual/Sitting_Idle")
					gran._mood = "sad"
					speaker._mood = "sad"
					gran.speaking = true}, ["“When Moira understood what was happening, she came to me.”"]),
			_spoken({"from": _gate.yard(Vector3(-2.6, 1.9, 14.0)), "to": _gate.yard(Vector3(-2.0, 1.7, 11.0)), "look": ring + Vector3(0, -3.4, 0), "fov": 62.0, "at": 0.0, "act": func():
					sky.recall = 21.5
					past.lamp.visible = true
					speaker.smile_for(held, (ring - held).slide(Vector3.UP), "carry")
					gran.smile_for(shut, (ring - shut).slide(Vector3.UP), "conjure")
					speaker._mood = "calm"
					gran._mood = "calm"
					_gate.recalled = 1.0
					create_tween().tween_property(_gate, "recalled", 0.0, 7.0).set_trans(Tween.TRANS_SINE)}, [
				"“We went up the hill together, and she put the Gate to sleep. I held the lantern.”"]),
			_spoken({"from": bench + Vector3(-0.2, 1.3, 2.7), "to": bench + Vector3(0.5, 1.5, 3.5), "look": bench + Vector3(0, 0.9, 0), "fov": 40.0, "at": 0.0, "act": func():
					sky.recall = 16.0
					past.lamp.visible = false
					speaker._bearing.held = ""
					speaker.pose(bench + Vector3(-0.38, 0, 0.12), Vector3(0.2, 0, 1), &"ual/Sitting_Idle")
					speaker._mood = "sad"
					_nest._place_moira()
					gran._bearing.held = ""}, ["“The next morning, someone asked me why the lights were dim. I said that it was the winter.”"]),
			_spoken(past.book.shot("dark", "", Vector3(0.44, 0.75, 0.52), Vector3(0.52, 0.75, 0.52), 9.0, eye), [
				"“When people began to leave, I stood on the bridge and waved goodbye. I told them the same thing.”"]),
			_spoken(nearer.merged({"act": func():
					past.over.call()
					_gate.recalled = -1.0
					sky.recall = -1.0
					speaker.pose(step + Vector3(0, 0.02, 0), Vector3(0, 0, 1))
					says.call("isolde")}, true), ["“I let you think it was the weather. I let you think it was your own fault.”", "“I knew. And I said nothing.”"]),
			{"from": step + Vector3(0.6, 2.0, 8.0), "to": step + Vector3(0.8, 2.1, 8.7), "look": step + Vector3(0, 1.5, 0), "time": 5.5, "fov": 48.0,
				"text": "Nobody moved. The fountain went on, as it always had.", "at": 0.0, "act": says.bind("")},
			of.call("sorrel", 0.5, ["“It was my hands.”"]),
			of.call("sorrel", -0.4, ["She looked down at her palms.", "“Eleven years, I thought my hands were ruining every potion I made.”", "“I changed my recipes. I changed my ingredients. I even stopped teaching people.”", "“You could have told me.”"], func():
					says.call("sorrel")
					folk.sorrel.smile_for(seats.sorrel + Vector3(0, 0.02, 0), step - seats.sorrel, "letter")
					folk.sorrel._mood = "sad"),
			{"from": mayor + Vector3(-0.8, 0.0, 2.0), "to": mayor + Vector3(-0.5, 0.0, 1.6), "look": mayor, "time": 5.5, "fov": 32.0,
				"text": "Isolde lowered her eyes. She did not try to answer.", "at": 0.0, "act": func():
					says.call("")
					speaker._mood = "sad"},
			of.call("orin", -0.5, ["“You knew about my star.”"]),
			_spoken(nearer, ["“Yes, Orin. I did.”"]),
			of.call("orin", 0.4, ["“You watched me look for it every night. You knew I thought it was my fault.”", "“I don't know what to say to you.”"]),
			_spoken(close_up.call("orin", -0.9).merged({"fov": 44.0, "at": 1.4, "act": func():
					says.call("")
					folk.orin.pose(seats.orin + Vector3(0, 0.02, 0), seats.orin - step)}), ["He turned away from the fountain. But he didn't leave the square."]),
			of.call("vesper", 0.5, ["“And what do you expect us to do now?”"]),
			_spoken(near, ["“I don't know. I don't have a plan that can make eleven years right again.”"]),
			of.call("vesper", -0.4, ["“Then we start by finding out what she needs. And we stop pretending that this is somebody else's problem.”"]),
			of.call("pim", -0.5, ["“There's a bit of her in that one, isn't there?”", "She reached up to the lamp on her stall, and put it out."]),
			of.call("barnaby", 0.5, ["“Then I suppose I can manage without mine for one evening.”"]),
			_spoken({"from": step + Vector3(-7, 9.0, 17), "to": step + Vector3(-5, 11.0, 20), "look": step + Vector3(0, 4.5, -22), "fov": 56.0, "at": 0.8, "act": func():
					says.call("")
					Night.hush(true, get_tree(), true)}, ["One by one, other people followed. Not everyone.", "The lights that remained were the ones that people had made themselves."]),
			{"from": step + Vector3(1.5, 1.4, 13.0), "to": step + Vector3(0.5, 2.2, 17.0), "look": step + Vector3(0, 5.0, -4), "look_to": step + Vector3(7, 25.0, -34), "time": 7.5, "fov": 58.0,
				"text": "For the first time in eleven years, Moonwell looked towards the east ridge together.", "at": 0.3, "act": view.turn_north.bind(true)},
			of.call("orin", 0.5, ["“I don't think I can forgive her tonight.”"], func():
					folk.orin.pose(seats.orin + Vector3(0, 0.02, 0), step - seats.orin)
					says.call("orin")),
			of.call("pim", 0.5, ["“You don't have to.”"]),
			of.call("orin", 0.3, ["“But I can help find another way to light the town.”"]),
			_spoken({"from": step + Vector3(-1.2, 4.2, 11.0), "to": step + Vector3(-1.5, 5.0, 13.0), "look": step + Vector3(0, 1.0, 2.6), "fov": 50.0, "at": 0.0, "act": func():
					says.call("")
					for pair: Array in [["sorrel", "juniper"], ["orin", "pim"], ["vesper", "barnaby"], ["fennick", "thessaly"]]:
						if folk.has(pair[0]) and folk.has(pair[1]):
							for k in 2:
								folk[pair[k]].pose(seats[pair[k]] + Vector3(0, 0.02, 0), seats[pair[1 - k]] - seats[pair[k]])}, [
				"The festival did not end with dancing.", "People stayed by the fountain, talking quietly, and asking questions that should have been asked years ago."]),
			{"from": Frostpeak.before_her(6.4, 3.2, 0.2), "to": Frostpeak.before_her(7.6, 4.0, 0.8), "look": Frostpeak.before_her(1.4, 0.0, 0.1), "time": 6.5, "fov": 46.0,
				"text": "And up on the ridge, the dragon felt it. A little less was being taken from her."},
			{"from": step + Vector3(0, 11, 17), "to": step + Vector3(0, 15, 20), "look": step + Vector3(0, 5, -10), "time": 8.4, "fov": 54.0,
				"over": 5, "at": 0.0, "act": func():
					Night.hush(false, get_tree())
					folk.sorrel._bearing.held = ""
					for n: Node3D in folk.values():
						n.unpose()},
		])
	elif id == "gate_turned":
		var g := _gate.global_position
		var m := _gate.middle()
		_gate.turn(false, 0.0)
		_scene.play([
			{"from": _gate.yard(Vector3(-2.0, 2.6, 17.0)), "to": _gate.yard(Vector3(-1.4, 2.4, 14.5)), "look": m + Vector3(0, -0.5, 0), "time": 5.0, "fov": 62.0,
				"text": "All three moons were at the top. Inside the Gate, something heavy came loose."},
			{"from": g + Vector3(-9.0, 3.4, 16.0), "to": g + Vector3(-13.0, 6.0, 15.0), "look": m, "time": 9.0, "fov": 58.0,
				"text": "For three hundred years, the Moon Gate had taken the dragon's warmth and given it to the town. Now it began to turn.", "at": 0.4, "act": _gate.turn.bind(true, 8.0)},
			{"from": g + Vector3(2.0, 3.0, 17.0), "to": g + Vector3(2.0, 4.4, 20.0), "look": m + Vector3(0, 6.0, -20), "time": 5.0, "fov": 60.0,
				"text": "Now it faced the mountain. This time, the town could give something back."},
		])
	elif id == "chapter_7":
		var g := _gate.global_position
		var m := _gate.middle()
		var head := Frostpeak.dragon_head
		var face := head.origin
		var ahead := head.basis.z.normalized()
		var aside := ahead.cross(Vector3.UP)
		var chest := Frostpeak.dragon_chest
		var tail: Vector3 = Frostpeak.dragon_body.spine[-1]
		var t := Town.PLAZA
		var isle: Dictionary = SkyIslands.LIST.sky_west
		var nest := Vector3(isle.center.x, isle.y, isle.center.y)
		var folk := {}
		for npc: Node3D in get_tree().get_nodes_in_group("npc"):
			folk[npc.id] = npc
		var mayor: Node3D = folk.isolde
		var orin: Node3D = folk.orin
		Town.minutes = maxf(Town.minutes, (Town.day() - 1) * 1440.0 + 19.4 * 60.0)
		var stand := g + Vector3(-1.5, 0.05, 3.0)
		mayor.smile_for(stand, Vector3(0.1, 0, -1), "carry")
		mayor._mood = "calm"
		var came := ["pim", "garrick", "barnaby", "sorrel", "fennick", "juniper", "vesper", "odile", "marlow", "thessaly", "wren", "nettie"].filter(func(n: String) -> bool: return folk.has(n))
		for i in came.size():
			var at := g + Vector3(lerpf(-6.5, 6.5, (i % 6) / 5.0) + (0.9 if i > 5 else 0.0), 0, 6.2 + (1.7 if i > 5 else 0.0) - absf(i % 6 - 2.5) * 0.5)
			at.y = Island.height(at.x, at.z) + 0.05
			folk[came[i]].pose(at, g + Vector3(0, 0, -2) - at)
		orin.pose(g + Vector3(3.4, 0.05, 5.0), Vector3(-0.5, 0, -1))
		orin._bearing.stance = "easy"      # one hand for the lantern, and the other by his side
		player.global_position = g + Vector3(-3.2, 0.1, 3.6)
		player._model.rotation.y = 0.0
		var lamp := GateProps.lantern()
		var hand := _hand_of(mayor, "RightHand")
		add_child(lamp)
		var other := _hand_of(orin, "LeftHand")
		var shared := [false]
		var follow := func():
			var at := hand.global_position
			if shared[0]:
				at = at.lerp(other.global_position, 0.5)
			lamp.global_position = at + Vector3(0, -0.04, 0)
		get_tree().process_frame.connect(follow)
		_scene.ended.connect(func():
			get_tree().process_frame.disconnect(follow)
			orin._bearing.stance = Manners.WHO.orin.stance
			for node: Node in [lamp, hand, other]:
				node.queue_free(), CONNECT_ONE_SHOT)
		_gate.flow(false, 0.0)
		_props.mend(false, 0.0)
		_scene.play([
			{"from": g + Vector3(-7.5, 2.4, 12.5), "to": g + Vector3(-6.0, 2.0, 10.5), "look": g + Vector3(0, 3.2, -1), "time": 6.5, "fov": 58.0,
				"text": "Nobody had called them. They had come up the hill by themselves, and every one of them had brought something."},
			{"from": stand + Vector3(-1.5, 1.6, -2.4), "to": stand + Vector3(-1.1, 1.5, -2.1), "look": stand + Vector3(0, 1.1, 0), "time": 6.0, "fov": 42.0,
				"text": "Isolde took out the old lantern. Its handle was worn smooth, where her fingers had held it eleven years ago."},
			{"from": stand + Vector3(1.6, 1.65, -3.5), "to": stand + Vector3(1.3, 1.6, -3.1), "look": stand + Vector3(0.36, 1.25, 0), "time": 6.5, "fov": 42.0,
				"words": [[0.2, "Somebody took hold of the other side."], [3.4, "“I'm still cross.”"]], "at": 0.0, "act": func():
					orin.smile_for(stand + Vector3(0.74, 0, 0), Vector3(-0.05, 0, -1), "carry_left")
					orin._mood = "calm"
					shared[0] = true
					orin.speaking = true},
			{"from": stand + Vector3(1.3, 1.6, -3.1), "to": stand + Vector3(1.05, 1.58, -2.9), "look": stand + Vector3(0.36, 1.25, 0), "time": 4.0, "fov": 40.0,
				"text": "“I know, dear. Lift.”", "at": 0.0, "act": func():
					orin.speaking = false
					mayor.speaking = true},
			{"from": stand + Vector3(0.4, 1.7, -3.4), "to": stand + Vector3(0.4, 1.75, -3.9), "look": stand + Vector3(0.3, 1.3, 0), "time": 7.5, "fov": 48.0,
				"words": [[0.2, "Together, they raised the lantern towards the Gate."], [4.0, "“Good evening. We've brought some back.”"]]},
			{"from": g + Vector3(6.5, 3.0, 13.0), "to": g + Vector3(8.5, 4.0, 17.0), "look": m, "look_to": m + Vector3(0, 9, -10), "time": 8.0, "fov": 64.0,
				"words": [[0.3, "For the first time since it was built, the Moon Gate did not drink."], [5.2, "It poured."]], "at": 0.8, "act": func():
					mayor.speaking = false
					_gate.flow(true, 9.0, true)},
			{"from": g + Vector3(-34, 14, 46), "to": g + Vector3(-42, 24, 56), "look": g + Vector3(0, 40, -90), "time": 7.0, "fov": 66.0,
				"text": "Over the meadow, over the forest, and up towards the east ridge."},
			{"from": t + Vector3(-7, 7, 14), "to": t + Vector3(-3, 9, 16), "look": t + Vector3(0, 4, -20), "time": 7.0, "fov": 52.0,
				"text": "The town's lamps had gone out, and nobody seemed to mind. The lights that they had made themselves were still burning."},
			{"from": chest + Vector3(-150, 90, -170), "to": chest + Vector3(-150, 120, 90), "look": tail.lerp(chest, 0.6), "look_to": face, "time": 10.0, "fov": 56.0,
				"words": [[0.3, "It reached her tail first."], [3.4, "Then it ran along the back that had carried an island for three hundred years."]], "at": 0.3, "act": _props.mend.bind(true, 9.5)},
			{"from": Frostpeak.before_her(10.0, 6.0, 1.2), "to": Frostpeak.before_her(8.0, 4.6, 0.6), "look": Frostpeak.before_her(1.2, 0.0, 0.1), "time": 7.0, "fov": 44.0,
				"words": [[0.3, "Slowly, the dragon became whole again. You could no longer see through her."]]},
			{"from": t + Vector3(-60, 60, 120), "to": t + Vector3(-70, 66, 140), "look": t + Vector3(40, 10, -120), "time": 7.5, "fov": 58.0,
				"text": "High above the clouds, the island trembled gently. Not as if it were falling. As if someone had finally been allowed to rest."},
			{"from": nest + Vector3(26, 7, 24), "to": nest + Vector3(16, 4.5, 15), "look": nest + Vector3(0, 2, 0), "time": 6.5, "fov": 44.0,
				"text": "And on the smallest of the sky islands, something tapped twice, from the inside."},
			{"from": g + Vector3(-22, 9, 34), "to": g + Vector3(-28, 14, 42), "look": g + Vector3(0, 26, -60), "time": 8.4, "fov": 62.0,
				"over": 6, "at": 0.0, "act": func():
					for who: String in ["isolde", "orin"] + came:
						folk[who]._bearing.held = ""
						folk[who].unpose()
					_gate.flow(true, 0.0)},
		])
	elif id == "chapter_8":
		var e := _nest.at(NestProps.EGG)
		var baby := e + Vector3(0, 0.45, 0)
		var head := Frostpeak.dragon_head
		var face := head.origin
		var ahead := head.basis.z.normalized()
		var aside := head.basis.x.normalized()
		var gran: Node3D = _nest.moira
		var folk := {}
		for npc: Node3D in get_tree().get_nodes_in_group("npc"):
			folk[npc.id] = npc
		var past := _the_past()       # the same bench
		var book := Painting.new()
		_town_view.add_child(book)
		var bench: Vector3 = past.bench
		Town.minutes = (Town.day() - 1) * 1440.0 + 18.1 * 60.0
		_nest.hatchling.visible = false
		_nest.hatchling.held = true
		_nest._half.visible = true
		_nest._heart.visible = true
		_scene.ended.connect(_name_her, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		gran.pose(_nest.at(NestProps.EGG + Vector3(1.5, 0.03, 0.9)), Vector3(-1.5, 0, -0.9))
		player.global_position = _nest.at(NestProps.EGG + Vector3(0.3, 0.05, 1.75))
		player._model.rotation.y = atan2(-0.3, -1.75) + PI
		_scene.play([
			{"from": e + Vector3(5.0, 2.4, 3.8), "to": e + Vector3(4.0, 2.0, 3.0), "look": e + Vector3(0.5, 0.9, 0.5), "time": 5.5, "fov": 46.0,
				"text": "It knocked once. They knocked once back."},
			{"from": e + Vector3(1.9, 1.3, 2.7), "to": e + Vector3(1.5, 1.2, 2.2), "look": e + Vector3(0, 0.85, 0), "time": 5.0, "fov": 40.0,
				"text": "For a moment, there was no answer. Then the shell gave a little shiver.", "at": 1.0, "act": _nest.crack},
			{"from": baby + Vector3(1.5, 0.75, 1.9), "to": baby + Vector3(1.1, 0.65, 1.45), "look": baby + Vector3(0, 0.42, 0.1), "time": 6.5, "fov": 42.0,
				"text": "She was about the size of a kettle, and very surprised.", "at": 0.3, "act": _nest.hatch},
			{"from": gran.global_position + Vector3(-1.5, 1.45, -0.9), "to": gran.global_position + Vector3(-1.2, 1.42, -0.7), "look": gran.global_position + Vector3(0, 1.36, 0), "time": 5.5, "fov": 36.0,
				"text": "“Good evening.”", "at": 0.6, "act": func(): gran.speaking = true},
			{"from": Frostpeak.before_her(7.4, 4.4, 0.6), "to": Frostpeak.before_her(6.6, 3.8, 0.4), "look": Frostpeak.before_her(1.6, 0.1, 0.0), "time": 9.0, "fov": 44.0,
				"words": [[0.2, "And on the east ridge, someone who had not spoken to the people of Moonwell in three hundred years said one word."], [6.8, "“Home.”"]], "at": 0.0, "act": func(): gran.speaking = false},
			_spoken({"from": e + Vector3(4.6, 1.7, 1.9), "to": e + Vector3(4.2, 1.6, 1.7), "look": e + Vector3(1.6, 1.15, 0.9), "fov": 44.0, "at": 0.0, "act": func():
					_nest.carried(true)
					gran.smile_for(gran.global_position, Vector3(1, 0, 0.35), "cradle")}, [
				"It isn't far, if you've got wings. The little one had two, and hadn't quite worked out what they were for.", "So Moira carried her."]),
			{"from": head * Vector3(0.16, 0.90, 3.75), "to": head * Vector3(0.10, 0.80, 3.55), "look": head * Vector3(0.0, 0.66, 3.2), "look_to": head * Vector3(0.0, 0.68, 3.0), "time": 7.5, "fov": 50.0,
				"text": "One day, not soon, she would take her turn at holding up the island. Tonight she only had to be held.", "at": 0.0, "act": func():
					_nest.carried(false)
					gran._bearing.held = ""
					_nest.at_home()},
			{"from": bench + Vector3(0.9, 1.6, 3.6), "to": bench + Vector3(0.7, 1.5, 3.2), "look": bench + Vector3(0.5, 1.0, 0.1), "time": 5.5, "fov": 50.0,
				"text": "At four o'clock the next day, on the same old bench: “You're late.”", "at": 0.0, "act": func():
					Town.minutes = Town.day() * 1440.0 + 16.0 * 60.0
					past.tea.visible = true
					folk.isolde.pose(bench + Vector3(-0.38, 0, 0.12), Vector3(0.5, 0, 1), &"ual/Sitting_Idle")
					gran.pose(bench + Vector3(1.55, 0, 0.75), Vector3(-1, 0, -0.25))
					folk.isolde.speaking = true},
			{"from": bench + Vector3(0.15, 1.5, 2.3), "to": bench + Vector3(0.3, 1.48, 2.0), "look": bench + Vector3(1.5, 1.36, 0.75), "time": 5.0, "fov": 36.0,
				"text": "“I know. You've got flour on you.”", "at": 0.0, "act": func():
					folk.isolde.speaking = false
					gran.speaking = true},
			{"from": bench + Vector3(0.6, 1.3, 2.3), "to": bench + Vector3(0.4, 1.27, 1.9), "look": bench + Vector3(-0.34, 1.08, 0.1), "time": 7.0, "fov": 36.0,
				"text": "“You told me about the dragon. You never told me that you were going. I put two cups out, Moira. Every day.”", "at": 0.0, "act": func():
					gran.speaking = false
					folk.isolde.speaking = true},
			{"from": bench + Vector3(-0.6, 1.3, 2.3), "to": bench + Vector3(-0.4, 1.27, 1.9), "look": bench + Vector3(0.36, 1.06, 0.1), "time": 7.0, "fov": 36.0,
				"text": "“If I'd said so, you'd have asked me to stay. And I would have. And it would have gone cold.”", "at": 0.0, "act": func():
					folk.isolde.speaking = false
					gran.pose(bench + Vector3(0.38, 0, 0.12), Vector3(-0.5, 0, 1), &"ual/Sitting_Idle")
					gran.speaking = true},
			{"from": bench + Vector3(0.5, 1.28, 2.0), "to": bench + Vector3(0.3, 1.25, 1.65), "look": bench + Vector3(-0.34, 1.1, 0.1), "time": 5.5, "fov": 34.0,
				"text": "“I'd have asked you to let me take the other end.”", "at": 0.0, "act": func():
					gran.speaking = false
					folk.isolde.speaking = true},
			{"from": bench + Vector3(-0.5, 1.28, 2.0), "to": bench + Vector3(-0.3, 1.25, 1.65), "look": bench + Vector3(0.36, 1.08, 0.1), "time": 8.0, "fov": 34.0,
				"text": "“Yes. I thought that a secret was a thing you could carry for people. It only gets heavier. I'm so sorry, Isolde.”", "at": 0.0, "act": func():
					folk.isolde.speaking = false
					gran.speaking = true},
			{"from": bench + Vector3(0.3, 1.3, 2.8), "to": bench + Vector3(0.7, 1.6, 3.6), "look": bench + Vector3(0, 0.95, 0), "time": 7.0, "fov": 42.0,
				"text": "Then the mayor poured the tea. It went in both cups. It went very nearly everywhere else.", "at": 0.0, "act": func(): gran.speaking = false},
			{"from": Vector3(-9, 5, 20), "to": Vector3(-12, 9, 27), "look": Vector3(0, 2, -4), "look_to": Vector3(0, 6, -60), "time": 7.0, "fov": 56.0,
				"text": "That evening every lamp in Moonwell was lit, and not one of them had been taken from anybody.", "at": 0.0, "act": func():
					past.over.call()
					Town.minutes = (Town.day() - 1) * 1440.0 + 19.8 * 60.0
					player.global_position = Vector3(-1, 0.1, 7)
					player.velocity = Vector3.ZERO
					player._model.rotation.y = 0.0
					folk.isolde.unpose()
					gran.unpose()
					_nest.settle()},
			{"from": Vector3(-12, 26, 60), "to": Vector3(-12, 40, 78), "look": Vector3(0, 6, -60), "look_to": Vector3(0, 12, -110), "time": 7.5, "fov": 56.0,
				"text": "You could see it from the sea. The first boat was in before the week was out, with somebody's kettle in it, and somebody's cat."},
			book.shot("home", "And after that there was hardly a morning without one.", Vector3(0.50, 0.56, 0.78), Vector3(0.50, 0.48, 0.98), 7.0, {"from": Vector3(-12, 40, 78), "to": Vector3(-12, 40, 78), "look": Vector3(0, 12, -110), "fov": 56.0}),
			{"from": Vector3(-12, 40, 78), "to": Vector3(-12, 48, 90), "look": Vector3(0, 12, -110), "look_to": Vector3(0, 18, -120), "time": 8.4, "fov": 56.0,
				"over": 7, "quiet": true, "at": 0.0, "act": book.queue_free},
			{"from": Vector3(-12, 48, 90), "to": Vector3(-12, 54, 100), "look": Vector3(0, 18, -120), "look_to": Vector3(0, 24, -120), "time": 7.0, "fov": 56.0,
				"text": "That was hers. There are a good many other stories in Moonwell, and most of them have been waiting for you to ask."},
		])


## A small light on the mountain, to be seen from a long way off.
func _far_light(at: Vector3) -> MeshInstance3D:
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 1))
	soft.gradient.add_point(0.18, Color(1, 1, 1, 0.75))
	soft.gradient.add_point(0.35, Color(1, 1, 1, 0.18))
	soft.gradient.set_color(soft.gradient.get_point_count() - 1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = soft
	mat.albedo_color = Color("ffe2b0")
	mat.disable_fog = true
	mat.no_depth_test = true
	mat.render_priority = 20
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2(13, 13)
	mi.mesh.material = mat
	mi.scale = Vector3.ONE * 0.001
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	return mi


## A thing to go by for where somebody's hand really is, gestures and all.
func _hand_of(npc: Node3D, bone: String) -> Node3D:
	var hold := BoneAttachment3D.new()
	npc.find_children("*", "Skeleton3D", true, false)[0].add_child(hold)
	hold.bone_name = bone
	return hold


## The bench at four o'clock, the lantern, and old paper over the picture: what the festival looks back on.
func _the_past() -> Dictionary:
	var bench := Vector3(6.9, 6.0, -154.6)
	var layer := CanvasLayer.new()
	layer.layer = 0
	_town_view.add_child(layer)       # not beside the other layers: a scene puts those away
	var sheet := PhotoMode.sheet("old")
	sheet.visible = false
	layer.add_child(sheet)
	var book := Painting.new()
	_town_view.add_child(book)
	var tea := Node3D.new()
	tea.visible = false
	tea.position = bench
	add_child(tea)
	tea.add_child(DecorView.build_item("bench"))
	tea.add_child(Palette.cyl(0.34, 0.34, 0.04, Color("9a6a45"), Vector3(0, 0.52, 1.05)))
	tea.add_child(Palette.cyl(0.05, 0.16, 0.5, Color("8a5a3c"), Vector3(0, 0.25, 1.05)))
	var cups := DecorView.build_item("tea_set")
	cups.position = Vector3(0, 0.54, 1.05)
	tea.add_child(cups)
	var lamp := GateProps.lantern()
	lamp.visible = false
	add_child(lamp)
	var hand: Node3D
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == "isolde":
			hand = _hand_of(npc, "RightHand")
	var follow := func(): lamp.global_position = hand.global_position + Vector3(0, -0.04, 0)
	get_tree().process_frame.connect(follow)
	return {"bench": bench, "sheet": sheet, "book": book, "tea": tea, "lamp": lamp, "sky": get_node("DayNight"), "over": func():
		get_tree().process_frame.disconnect(follow)
		for node: Node in [layer, book, tea, lamp, hand]:
			node.queue_free()}


## The small dragon has no name until she gives her one.
func _name_her() -> void:
	StoryState.set_flag("little_asked")
	var panel := NamePanel.new()
	panel.player = player
	add_child(panel)
	panel.closed.connect(func(): build.say("“%s,” says Moira. “Yes. That's who that is.”" % StoryState.little_name if StoryState.little_name != "" else "“There's no hurry,” says Moira. “Come and tell me, when you know.”"))


func _make_hud() -> void:
	_hud = Hud.new()
	_hud.name = "Hud"
	_hud.player = player
	_hud.build = build
	_hud.guide = _guide
	_hud.debug_text = _readout
	add_child(_hud)


## The developers' numbers (F3).
func _readout() -> String:
	var p := player.global_position
	return "%d fps   %s\nat %.1f  %.1f  %.1f   cell %s\ntool %s   facing %s\noutfit %s   %s" % [
		Engine.get_frames_per_second(), Town.clock_text(), p.x, p.y, p.z, Factory.world_to_cell(p),
		build.tool if build.tool != "" else "-", ["N", "E", "S", "W"][build.dir], _outfit_name,
		"first person" if player.first_person else "third person"]


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _autosave_on and playing:
		_finish_scene()
		save_game()


## A scene that is cut short still ends as it would have, so that nothing it was about to give her is lost.
func _finish_scene() -> void:
	for i in 6:
		if _scene.playing():
			_scene._skip()


## The first time she sets foot anywhere, what grows there and nowhere else.
func _name_the_place() -> void:
	var p := player.global_position
	if Cloudmere.up(p) or (Highbloom.up() and p.distance_to(Highbloom.MIDDLE) < 90.0):
		return
	if HomePlot.has(Vector2(p.x, p.z)) and not StoryState.has_flag("been_home"):
		StoryState.set_flag("been_home")
		build.say("This house is yours, and the ground inside the fence. To make it bigger: Tab, House charm, click the house, then pull an arrow")
		build._message_timer = 8.0
		return
	if Island.tier_distance(0, p.x, p.z) < 4.0:
		if p.distance_to(TownCastle.AT) < 17.0 and not StoryState.has_flag("been_castle"):
			StoryState.set_flag("been_castle")
			build.say("The castle is open to everybody. The stairs in the round tower go all the way up to the balcony")
			build._message_timer = 8.0
		return
	var biome := Biomes.dominant(p.x, p.z)
	if biome == "" or StoryState.has_flag("been_" + biome):
		return
	StoryState.set_flag("been_" + biome)
	var grows := []
	for id: String in Factory.ITEMS:
		if Factory.ITEMS[id].get("biome", "") == biome:
			grows.append(Factory.ITEMS[id].name)
	if not grows.is_empty():
		build.say("%s. %s grows here and nowhere else. A gatherer picks it, and a broom, carriage or rail can carry it home" % [Biomes.LIST[biome].name, " and ".join(grows)])
		build._message_timer = 9.0


var _away := false
var _stayed := false         # past the end of a festival


func _process(delta: float) -> void:
	Town.witch = player
	Town.waiting = _autosave_on and playing and (_away or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE or (_hud._help.visible and player.velocity.length() < 0.5))
	if Town.held and not _stayed:
		build.say("Nobody wants to go home yet. It goes on for as long as you stay")
		build._message_timer = 7.0
	_stayed = Town.held or _stayed and Festival.is_open()
	if playing and Town.hour() >= 21.0 and not StoryState.has_flag("knows_sleep"):   # once, on the first late evening
		StoryState.set_flag("knows_sleep")
		if not Decor.items.values().any(func(it: Dictionary) -> bool: return it.type == "bed"):
			build.say("It's getting late. There's a Cozy Bed under Decor (Tab), or a room at the Crescent Inn")
			build._message_timer = 8.0
	_biome_look -= delta
	if playing and _biome_look <= 0.0:
		_biome_look = 1.0
		_name_the_place()
	if playing and player.swimming and not StoryState.has_flag("knows_swim"):
		StoryState.set_flag("knows_swim")
		build.say("The water's lovely. Ctrl dives, Space hops out onto a bank, F calls your broom")
		build._message_timer = 7.0
	if _autosave_on and playing and not _scene.playing():
		_autosave_left -= delta
		if _autosave_left <= 0.0:
			save_game("Autosaved")
