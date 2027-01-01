![Bloomworks: Witch of Moonwell](docs/img/promo/00_banner.jpg)

# Bloomworks: Witch of Moonwell

**A cozy alchemy automation game about a young witch, her grandmother's workshop, and an island that has dimmed.**

[**Download for Windows**](https://github.com/RavellerH/bloomworks/releases) · [**Wiki** (Indonesia / English)](https://ravellerh.github.io/bloomworks/) · [What's coming](https://ravellerh.github.io/bloomworks/en/roadmap.html) · [Report a problem](https://github.com/RavellerH/bloomworks/issues)

Pick a few moonpetals, set out some flying ribbons and a cauldron, and let the potions make themselves. Then build a house, choose a hat, make friends in town, and find out why the island has gone quiet. There is no power grid, no hunger and no losing. The only scuffles are deep under the mountain, with creatures who turn friendly once their stone crust cracks, and a setting turns even those off.

*Pre-release: the whole main story is playable, in English. Made with the help of AI tools, for code, writing, models and music among other things.*

## What you can do

| | |
|---|---|
| ![A potion factory](docs/img/promo/04b_factory_close.jpg) | **Automate.** Gatherers, ribbons, splitters, glass pipes and 23 machines that gather or make things. Send goods by broom, pumpkin carriage, lily raft or moon train. |
| ![Moonwell at night](docs/img/promo/05_town_night.jpg) | **Belong somewhere.** A town of makers with their own days, tastes and stories. Shops, festivals, a travelling caravan, and romance if you want it. |
| ![The sky islands](docs/img/promo/09_sky_islands.jpg) | **Explore.** Ten biomes, five sky islands and a drowned town under the sea, on foot, by broom or swimming, with secrets for those who go slowly. |
| ![A small house by the lake, in the evening](docs/img/promo/14_home.jpg) | **Make it yours.** Choose your witch's face, name and clothes. Build a house piece by piece on a plot of your own, furnish it, and keep a cat. |
| ![The school above the clouds](docs/img/promo/11_cloudmere.jpg) | **Begin above the clouds.** The last day at a school of magic: a certificate, a letter with a warm key in it, and five rings of light down to Moonwell. |
| ![The first floor of Hollowhearth](docs/img/promo/13_hollowhearth.jpg) | **Go below.** Hollowhearth, four floors under the old mine: rare ores, puzzles of light and sound, and creatures who are only cross on the outside. |
| ![Harvest Season in Moonwell](docs/img/promo/12_harvest_season.jpg) | **See the year go round.** Four seasons that change the trees, the doorsteps and what people wear, each ending with a festival. |

## Install

1. Download the newest zip from [Releases](https://github.com/RavellerH/bloomworks/releases).
2. Extract **all** of it into a new folder and open `Bloomworks.exe`. A small window comes up: press **Play**.
3. If Windows says "Windows protected your PC", choose **More info → Run anyway**. The game isn't code-signed.

From 0.9.9 on you download the zip only once. When there is a newer version, that window says so and fetches only what changed, if you want it. Your saves are never touched.

If it closes at once, update your graphics driver, then try `Bloomworks (DirectX 12).bat` or `Bloomworks (ringan).bat`. If it runs slowly, press **F10** until it says **Light** or **Feather**.

The keys, a first-potion guide, every recipe and a map are in the [wiki](https://ravellerh.github.io/bloomworks/en/start.html). In the game, **H** shows the keys.

## Bahasa Indonesia

Bloomworks: Witch of Moonwell adalah game otomasi alkimia yang santai. Kamu mewarisi bengkel nenek, membuat jalur ramuan yang bekerja sendiri, membangun rumah, mendandani penyihirmu, berteman dengan warga kota, dan mencari tahu kenapa pulau ini meredup. Tidak ada listrik, rasa lapar, atau kalah. Pertarungan kecil hanya ada jauh di bawah gunung, melawan makhluk yang jadi ramah begitu kulit batunya retak, dan itu pun bisa dimatikan di pengaturan.

[Unduh untuk Windows](https://github.com/RavellerH/bloomworks/releases) · [Wiki bahasa Indonesia](https://ravellerh.github.io/bloomworks/id/index.html) · [Yang akan datang](https://ravellerh.github.io/bloomworks/id/roadmap.html)

Ekstrak **semua** isi zip ke folder baru, lalu buka `Bloomworks.exe` dan klik **Main**. Mulai 0.9.9 kamu cukup mengunduh zip sekali: kalau ada versi baru, jendela itu memberi tahu dan hanya mengunduh yang berubah. Petunjuk lengkap ada di `BACA DULU.txt`.

## For developers

Made with [Godot 4.8](https://godotengine.org/download) and GDScript. Open `project.godot` and press **F5**.

- The factory is a pure-data simulation (`scripts/factory/factory_sim.gd`); everything you see is drawn from it.
- The models are built by scripts in `tools/blender`, the sounds by `tools/make_sounds.py`, and the wiki by `tools/make_wiki.py`, straight from the game's own data.
- Tests: `godot --headless --path . -s res://tests/test_factory.gd`, and the others in `tests/`.
- Design notes are in [`docs/`](docs/), mostly in Indonesian.
- The townsfolk's bodies come from VRoid Studio's CC0 sample models. Licences for everything used are in `LICENSES.txt`, inside the download.
- The game itself is © RavellerH, all rights reserved. You're welcome to play it and to share videos of it: see [LICENSE.txt](LICENSE.txt).
