# Notes for Claude Code

- Engine: **Godot 4.8**, GDScript, typed where practical. Tabs for indentation.
- Simulation lives in `scripts/factory/factory_sim.gd` (autoload `Factory`). It must stay
  pure data — no nodes, no meshes. Visuals go in `factory_view.gd`.
- Machine and item definitions are data (`MACHINES`, `ITEMS`, `RECIPES`). Add new
  content there first, then a visual in `factory_view.gd`.
- Grid: `Vector2i` cells, `Factory.CELL` meters wide. Direction index 0..3 = N, E, S, W (north = −Z).
- Prefer building scenes in code or small `.tscn` files; keep `.tscn` diffs readable.
- Headless check: `godot --headless --path . --quit` (should print no errors).
- Sim test: `godot --headless --path . -s res://tests/test_factory.gd`.
- Look check (needs a window; the headless tests are blind to how things look): `godot --path . -s res://tools/look_check.gd`. Run it after anything that touches rendering, light, terrain or physics settings. Do not turn on `physics_interpolation`: it spoils Terrain3D.
- Other tests: `-s res://tests/test_structures.gd`, `test_town.gd`, `test_decor.gd`, `test_hearts.gd`, `test_guide.gd`, `test_wardrobe.gd`, `test_secrets.gd`, `test_edits.gd`, `test_weather.gd`, `test_shops.gd`, `test_couriers.gd`, `test_brooks.gd`, `test_finds.gd`, `test_gloomlings.gd`, `test_swim.gd`, `test_garden.gd`, `test_remarks.gd`, `test_seats.gd`, `test_stories.gd`, `test_cat.gd`, `test_memories.gd`, `test_flowers.gd`, `test_ribbons.gd`, `test_manners.gd`, `test_footpaths.gd`, `test_unlocks.gd`, `test_cloudmere.gd`, `test_kindness.gd`, `test_everyday.gd`, `test_season.gd`, `test_devotion.gd`, `test_graces.gd`, `test_welcome.gd`, `test_hollow.gd`, `test_arrows.gd`, `test_mere.gd`, `test_sounds.gd`, `test_chatter.gd`, `test_company.gd`, `test_evenings.gd`, `test_dressing_up.gd`, `test_comfort.gd`, `test_still.gd`, `test_ever.gd`, `test_star.gd`, `test_song.gd`, `test_under.gd`, `test_opening.gd`, `test_township.gd`, `test_settlers.gd`, `test_tram.gd`, `test_highbloom.gd`, `test_things.gd`, `test_hillsides.gd`, `test_hand_magic.gd`, `test_shaping.gd`, `test_nudges.gd`, `test_visits.gd`, `test_waiting.gd`, `test_fountain.gd`, `test_supper.gd`, `test_wonders.gd`, `test_hands.gd`, `test_raising.gd`, `test_workings.gd`, `test_night.gd`, `test_partings.gd`, `test_calling.gd`, `test_time.gd`, `test_passersby.gd`, `test_onward.gd`, `test_knacks.gd`, `test_warmth.gd`, `test_locks.gd`, `test_stall.gd`, `test_mayor.gd`, `test_lane.gd`; scenes `res://tests/test_quests.tscn` and `res://tests/test_machine_visuals.tscn` (run as scene, not `-s`).
- After building models in Blender: `python tools/part_faces.py assets/sites` (or the folder in question) parts pieces that lie in exactly the same plane, which would flicker. `--dry` only counts.
- Playtest bot: `python tools/playtest/play.py --minutes 10 --seeds 1 2` plays with real keys in a save folder of its own and writes what went wrong, with pictures.
- Launcher: `launcher/` is a Godot project of its own (players open it; it fetches only what changed from the latest GitHub release, then starts `game/Moonwell.exe`). Test: `python tools/test_update.py`. Each release: `tools/build_windows.py`, then `tools/make_update.py` (what is new goes in `export/notes.json`), upload the zip and everything in `export/update/<version>/`. Keep `file_version` in both export presets as it is, or every update carries the whole exe.
- Creative mode (default) makes building free; quests always pay from the bag (`Factory.spend`).
- Asset budget: total export < 2 GB, aim < 800 MB. 1K textures by default.
- Wiki (GitHub Pages, Indonesian and English): `python tools/make_wiki.py --publish` rebuilds it from the game data. Words live in `tools/wiki_text.py`; a new machine, biome, role or story step needs a line there.
