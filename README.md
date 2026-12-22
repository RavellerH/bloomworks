# Bloomworks

**A cozy alchemy automation game about a young witch, her grandmother's workshop, and an island that has dimmed.**

[**Download for Windows**](https://github.com/RavellerH/bloomworks/releases) · [**Wiki** (Indonesia / English)](https://ravellerh.github.io/bloomworks/) · [Report a problem](https://github.com/RavellerH/bloomworks/issues)

![The young witch on her broom above Moonwell](docs/img/promo/01_flight_moonwell.jpg)

Pick a few moonpetals, set out some flying ribbons and a cauldron, and let the potions make themselves. Then build a house, choose a hat, make friends in town, and find out why the island has gone quiet. There is no fighting, no power grid, no hunger and no losing.

*Pre-release: the whole main story is playable. There is no music yet.*

## What you can do

| | |
|---|---|
| ![A potion factory](docs/img/promo/04b_factory_close.jpg) | **Automate.** Gatherers, ribbons, splitters, glass pipes and 23 machines that gather or make things. Send goods by broom, pumpkin carriage, lily raft or moon train. |
| ![Moonwell at night](docs/img/promo/05_town_night.jpg) | **Belong somewhere.** A town of makers with their own days, tastes and stories. Shops, festivals, a travelling caravan, and romance if you want it. |
| ![The sky islands](docs/img/promo/09_sky_islands.jpg) | **Explore.** Ten biomes and five sky islands, on foot or by broom, in first or third person, with secrets for those who go slowly. |
| ![Mossveil](docs/img/promo/08_mossveil.jpg) | **Make it yours.** Build a house piece by piece, furnish it, paint it, and mix hair, hats, tops, skirts and capes in colours of your own. |

## Install

1. Download the newest zip from [Releases](https://github.com/RavellerH/bloomworks/releases).
2. Extract **all** of it into a new folder and open `Bloomworks.exe`.
3. If Windows says "Windows protected your PC", choose **More info → Run anyway**. The game isn't code-signed.

If it closes at once, update your graphics driver, then try `Bloomworks (DirectX 12).bat` or `Bloomworks (ringan).bat`. If it runs slowly, press **F10** until it says **Light** or **Feather**.

The keys, a first-potion guide, every recipe and a map are in the [wiki](https://ravellerh.github.io/bloomworks/en/start.html). In the game, **H** shows the keys.

## Bahasa Indonesia

Bloomworks adalah game otomasi alkimia yang santai. Kamu mewarisi bengkel nenek, membuat jalur ramuan yang bekerja sendiri, membangun rumah, berteman dengan warga kota, dan mencari tahu kenapa pulau ini meredup. Tidak ada pertarungan, listrik, rasa lapar, atau kalah.

[Unduh untuk Windows](https://github.com/RavellerH/bloomworks/releases) · [Wiki bahasa Indonesia](https://ravellerh.github.io/bloomworks/id/index.html)

Ekstrak **semua** isi zip ke folder baru, lalu buka `Bloomworks.exe`. Petunjuk lengkap ada di `BACA DULU.txt`.

## For developers

Made with [Godot 4.8](https://godotengine.org/download) and GDScript. Open `project.godot` and press **F5**.

- The factory is a pure-data simulation (`scripts/factory/factory_sim.gd`); everything you see is drawn from it.
- The models are built by scripts in `tools/blender`, the sounds by `tools/make_sounds.py`, and the wiki by `tools/make_wiki.py`, straight from the game's own data.
- Tests: `godot --headless --path . -s res://tests/test_factory.gd`, and the others in `tests/`.
- Design notes are in [`docs/`](docs/), mostly in Indonesian.
