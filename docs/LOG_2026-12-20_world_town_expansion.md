# Log — World 2x + Tiered Town (Sandrock-inspired)

Tanggal: 2026-12-20  
Status: implemented (blockout/slice 1). **Belum divalidasi runtime di Godot Editor/CLI** (`godot` tidak ditemukan di PATH sesi ini).

## Tujuan slice ini
- Dunia 2x lebih luas.
- Kota lebih bagus dan bertingkat (elevasi) ala feel Sandrock: plaza pusat, distrik bertingkat, tangga/ramp/landmark.
- Tetap selaras arsitektur: sim data-only terpisah; town layout data di `Town`, visual di `TownView`.

## Riset web singkat (untuk arah desain)
- Sandrock wiki (Martle's Oasis / Sandrock locations): kota punya landmark pusat (oasis/square), distrik bernama (Main Street/Uptown/dll), fungsi kota jelas.
  - https://mytimeatsandrock.fandom.com/wiki/Martle%27s_Oasis
  - https://mytimeatsandrock.fandom.com/wiki/Map
- Diskusi pemain Sandrock (Reddit): vertical building menarik tapi tangga besar/bulky; perlu landing/ramp/space planning.
  - https://www.reddit.com/r/MyTimeAtSandrock/comments/17uqqhb/my_workshop/
  - https://www.reddit.com/r/MyTimeAtSandrock/comments/13knmbl/i_may_havemiscalculated/
  - https://www.reddit.com/r/MyTimeAtSandrock/comments/18xrun8/why_is_building_a_home_so_annoying/
- Prinsip level design kota (umum): landmark kuat, distrik readable, edge/elevasi membantu orientasi, loop jalan.

## Keputusan desain yang dipakai
- **World size:** `Island.SIZE` 512 -> 1024 (2x), shore diperbesar.
- **Town concept:** "Moonwell Town" 3 tier.
  - Tier 0 (y=0): Lower Market / plaza / gate dari meadow / garden edge.
  - Tier 1 (y=3): Main Street (shops/houses/cafe terrace).
  - Tier 2 (y=6): Uptown (Guild Hall landmark / clock tower feel).
- **Elevasi:** step 3m (selaras `Structures.STOREY`).
- **Akses vertikal:** ramp utama + side stairs blockout (mudah dibaca, NPC bisa lewat via waypoint ramp).
- **Build rule tetap:** customization/build tidak dikunci; factory/craft requirement tetap di sistem factory/craft (tidak diubah).

## File yang diubah
- `scripts/world/island.gd`
  - Perbesar world (`SIZE=1024`, `SHORE=430`).
  - Tambah plateau/tier town + ramp sebagai zona datar/lereng authored (`FLAT_DISCS`, `LANES` dengan `y`).
  - `height()` sekarang mengembalikan elevasi tier/ramp di area town.
  - Tambah helper: `surface_height()`, `_zone_info()`, `_disc_info()`, `_lane_info()`.
- `scripts/world/world_terrain.gd`
  - Sea plane diskalakan ke `Island.SIZE * 3`.
  - Forest spread/count disesuaikan untuk dunia 2x.
- `scripts/town/town.gd`
  - Layout bangunan diubah ke 3 tier (Moonwell Town) + posisi Z diperluas.
  - `PLAZA` dipindah ke `Vector3(0,0,-90)`.
  - Posisi `place()/door()/center()` sekarang y-aware (`TIER_Y`, `building_y()`, `_surface()`).
  - Route NPC menyisipkan waypoint ramp saat pindah tier (`_append_ramp_path()`).
  - Menambah konstanta `GATE`, `RAMP_0_1`, `RAMP_1_2`.
- `scripts/town/town_view.gd`
  - Render plaza/tier/ramp/stairs/landmark sesuai layout baru.
  - Bangunan ditempatkan dengan offset elevasi (`position.y += y`).
  - Cafe table/flower bed/stall/tree mengikuti elevasi.
- `scripts/town/npc.gd`
  - Spawn mengikuti elevasi place.
  - Ground snap saat schedule berubah (mencegah NPC nyangkut saat tiered world).
  - Stuck-hop menyesuaikan y target ke terrain.
- `scripts/build/build_system.gd`
  - `is_flat()` dibuat lebih toleran untuk permukaan datar bertingkat (plateau) agar build block/foundation tidak terkunci ke y=0 saja.
- `scripts/main.gd`
  - Ore patch hanya ditempatkan jika masih di flat authored zone (aman untuk map baru).

## Catatan penting untuk Claude/Codex
- **Jangan kembalikan town ke asumsi y=0.** Town sekarang multi-elevasi.
- **Sim factory tetap pure data** (`scripts/factory/factory_sim.gd`) — jangan masukkan node/mesh.
- NPC movement masih waypoint sederhana (bukan navmesh). Ramp waypoint disisipkan manual di `Town.route()`.
- Jika menambah bangunan town baru: set `tier`/tile/door dan pastikan ada akses ramp/tangga; update route jika perlu.
- Jika menambah plateau/tier baru di `Island.gd`, sinkronkan:
  - `Town` layout/elevasi
  - `TownView` visual terraces/ramps
  - `BuildSystem.is_flat()`/placement rules
  - spawn/ore/landmark positions
- Belum ada validasi runtime visual karena `godot` CLI tidak ditemukan.

## Hasil test (CLI)
- `godot --headless --path . --quit` ✅ (exit 0 setelah fix type inference di `island.gd`)
- `godot --headless --path . -s res://tests/test_factory.gd` ✅ (`Moon potions after 30s: 8`, `PASS`)

## Screenshot
- `docs/img/smoke_demo.png` (demo factory baseline, `--demo --shot=...`)
- `docs/img/town_tiered_overview.png` (overview Moonwell Town dari sisi meadow)
- `docs/img/town_tiered_overview_street.png` (street-level, memperlihatkan elevasi/tier)

Catatan: screenshot diambil via mode dev `--townshot --shot=...` (ditambah di `scripts/main.gd`) karena script screenshot temp gagal saat load autoload di mode `-s` pada environment ini.

## Cara test manual (Godot 4.8)
1. Buka project di Godot 4.8, jalankan scene utama.
2. Cek player spawn di meadow lalu jalan/terbang ke Moonwell Town (utara, z negatif).
3. Cek 3 tier: plaza (y=0), main street (y=3), uptown (y=6).
4. Cek NPC bisa naik/turun ramp antar tier (tunggu pergantian jadwal).
5. Cek build/dismantle machine di meadow tetap normal.
6. Cek foundation/block bisa ditempatkan di plateau town (flat tiered) tapi tidak di lereng curam.
7. Cek kamera/FPS kasar saat area kota.

## Risiko / next slice
- NPC bisa masih snag di edge ramp (waypoint sederhana, belum navmesh).
- Ramp piece player-buildable sudah ada (basic), tapi butuh tuning visual/collision feel.
- Belum ada distrik tambahan (lake/bridge/market lane detail) dan belum ada zone sky island kedua.
- Perlu pass visual: paving, railing, signage, lamp spacing, prop density, occlusion/readability.

## Update lanjutan (same day)
- `scripts/player/player.gd`: FP mode diubah ke gaya Satisfactory (body tetap visible; head/face/hair/hat disembunyikan saat FP untuk hindari clipping; camera dekat). Perlu tuning visual di editor.
- `scripts/build/structures.gd`: tambah piece `ramp`; build/custom pieces diset free (`cost=0`) sesuai aturan build bebas.
- `scripts/build/structure_view.gd`: visual/collider untuk `ramp`.
- `scripts/build/build_system.gd`: build pieces tidak bayar/refund; hanya mesin factory yang butuh resource.
- `scripts/ui/build_ui.gd`: label "Free (build/custom)" untuk house pieces.
- `scripts/ui/minimap_ui.gd` + `scripts/core/input_setup.gd` + `scripts/main.gd`: minimap toggle `M` (default off, top-down follow player).
- Story/docs skeleton: `docs/STORY_BIBLE.md`, `docs/QUESTS_MVP.md`, `scripts/story/story_state.gd` (autoload `StoryState`), save/load wired in `main.gd`, HUD objective line.
- Test ulang: headless boot PASS, `tests/test_factory.gd` PASS (8 moon potions / 30s).

## Update lanjutan 2 (same day) — audit next steps
### NPC navigation (lebih tahan snag/ramp)
- `scripts/town/npc.gd`: grounding pakai raycast turun (layer 1, built floors + terrain) dengan fallback `Island.height`; climb/descend halus (`move_toward`) bukan snap mendadak; hop saat stuck memakai ground hasil raycast.
- `scripts/town/town.gd`: `_append_ramp_path()` sekarang menyisipkan 5 titik per ramp (bukan 3) supaya follow tanah di ramp mulus.
- NPC sekarang masuk grup `"npc"`; ada marker `Label3D` di atas kepala: `!` (siap delivery, emas) / `?` (request board terbuka untuk NPC itu, lavender), update tiap 0.35 s.

### Quest MVP nyata (board + delivery + world-state)
- `scripts/story/quests.gd` (autoload `Quests`, `project.godot`): data quest `QUESTS` (main `pim_sweet_delivery`, town project `vesper_fountain`, side repeatable `odile_moonlit_hem`, `marlow_market_crate`, `wren_ribbon_hat`, `juniper_garden_glow`), auto-accept main saat prereq flag terpenuhi (`sync()`), `accept()`, `can_deliver()`, `deliver()` (bayar dari stash via `Factory.pay`, set flag `StoryState`, tambah friendship), `npc_marker()`, `next_objective()`, save/load.
- `scripts/ui/quest_ui.gd`: panel Request Board/journal, buka dengan `J` (action `quest_log`, `KEY_J` di `input_setup.gd`) atau interaksi board (`E`); daftar Active (progress stash live) + Requests (tombol Accept) + Completed.
- `scripts/town/town_view.gd`: prop papan permintaan di depan Guild Hall dengan collider meta `"board"`.
- `scripts/build/build_system.gd`: deteksi meta `"board"` → `aimed_object = "board|"`, signal `board_requested`, interaksi `E` dalam jangkauan.
- `scripts/main.gd`: saat bicara NPC (`E`), coba delivery dulu (`Quests.deliverable_for`) lalu dialog thanks; kalau tidak, dialog biasa. HUD memakai `Quests.next_objective()` dan hint `E ... /board`, `J quests`. Save/load menyimpan `quests`.
- `tests/test_quests.tscn` + `tests/test_quests.gd`: test headless autoload penuh (auto-accept, delivery bayar stash, friendship, board repeatable, town project flag, save round-trip).

### Visual pass kota + minimap
- `scripts/town/town_view.gd`: railing tepi plateau dengan celah di ramp/tangga, lampu jalan (lane, plaza, main street, uptown), bench, planter, banner di cafe/tailor/hats, dua kolam kecil + boardwalk antar plaza–garden, perbaikan tinggi side stairs (`_stairs` sekarang terima `y0`/`y1`).
- `scripts/ui/minimap_ui.gd` ditulis ulang: north-up, overlay `scripts/ui/minimap_overlay.gd` (panah player sesuai arah hadap, blip NPC warna quest, marker town, huruf N), zoom mouse wheel (36–220), ikon tidak lagi mengotori kamera utama.

### Hasil test
- `--headless --path . --quit` ✅
- `--headless --path . -s res://tests/test_factory.gd` ✅ (`Moon potions after 30s: 8`, `PASS`)
- `--headless --path . res://tests/test_quests.tscn` ✅ (`PASS`)
- Screenshot: `docs/img/town_tiered_v2.png`, `docs/img/town_tiered_v2_street.png` (townshot + `--show-minimap`)

## Update lanjutan 3 (same day) — riset resep (dokumen saja, belum ada perubahan kode)
- `docs/BRAINSTORM_RECIPE.md`: brainstorm awal resep (potion-only vs material, by-product, alternate, discovery).
- `docs/RESEARCH_RECIPE_TREES_SATISFACTORY.md`: riset pohon resep Satisfactory dari wiki.gg (`Milestones`, `Iron_Plate`, `Modular_Frame`) + database resep SatisfactoryBase (1.2 Beta, 297 resep / 113 alternate).
  - Analisis pola: trunk & branch, eskalasi arity mesin `1→1 → 2→1 → 3–4→1`, loop by-product (HOR/polymer resin → residual/recycled/diluted fuel), alternate sebagai trade-off, milestone/Space Elevator sebagai gate bercerita, AWESOME sink.
  - Adaptasi Bloomworks: 3 pohon (Alkemi, Kaca–Kayu, Kain–Angin), by-product `Moon Dew` + `Petal Residue`, 4 alternate, finisher `Astral Elixir` & `Moon Gate Key` di Enchanting Altar, fase Moon Gate.
  - Nama mesin/tier mengikuti `docs/ROADMAP.md`; aturan build/kustomisasi gratis dipertahankan (Moon Silk/dye bukan gate outfit).
  - Usulan skema `RECIPES` multi-input + by-product + alternate + rencana test; belum diimplementasikan.
- Catatan: `docs/BRAINSTORM_RECIPE.md` diberi cross-link ke dokumen riset (nama mesin & tier di riset yang dipakai).

## Update lanjutan 4 (same day) — katalog semua mesin Satisfactory versi Bloomworks (dokumen saja)
- `docs/KATALOG_MESIN_SATISFACTORY.md`: pemetaan lengkap semua building Satisfactory (Wiki `Buildings` + `BuildingNav`) → versi cozy Bloomworks, dengan cek cakupan di bagian akhir.
  - Special: Hearthstone (HUB), Research Bench (MAM), Moon Gate (Space Elevator), Wishing Well (Sink), Peddler's Cart (Shop), Blueprint Table, Workbench, Mortar & Pestle, Waystone.
  - Production baru yang belum ada di ROADMAP: Ember Hearth (Foundry 2→1), Jarring Table (Packager), Whisking Basin (Blender), Comet Carousel (Particle Accelerator), Aether Sieve (Quantum Encoder), Transmutation Mirror (Converter); plus Sap Tapper, Wellspring Waker, Spring Syphon.
  - Power (13 building): dihapus sebagai grid → dekorasi gratis (Garden Brazier, Copper Kettle Stove, String Lights, Lantern Post, Maypole, Hot Spring Pool, Luminous Moonwell, Starshard Shrine, dll.). Aturan tanpa power grid tetap.
  - Logistics: Ribbon Mk1–6 bernama (Floating/Humming/Glimmer/Zephyr/Gale/Tempest), Counting Chime, Courteous/Enchanted Merger-Sorter, Brook/Rushing Channel, Sluice Gate, Water Wheel/Twin Water Wheel, varian pole/support/hole.
  - Transportation: Breeze Chute (hypertube), Cloud Ferry (kereta awan: Tug/Gondola/Dock/Landing/Skyway/Beacon), Springy Toadstool, Pillow Moss, Pulley Basket, Moon Arch, Wagon Stop, Familiar Perch/Courier, Star Broom.
  - Organization: Satchel Locker/Herbal Tin/Hazard Chest/Open Shelf/Big Trunk/Bottomless Basket/Rain Barrel/Cistern/Stargazer Tower/Scrying Tower; Architecture → set gratis ROADMAP.
  - Ringkasan tier T0–T6 + dampak schema `MACHINES` (`category` + `special`/`transport`, tanpa field power) + urutan implementasi aman.
- `docs/ROADMAP.md`: pointer ke katalog; tambah baris mesin/resep baru (Ember Hearth, Jarring Table, Whisking Basin, Comet Carousel, Aether Sieve, Transmutation Mirror, Sap Tapper/Wellspring, ribbon Mk2–6, dll.) dan Special/Organization/Transport; catatan power→dekor.
- Tidak ada perubahan kode; test belum dijalankan ulang (tidak perlu).

## Update lanjutan 5 (same day) - implementasi katalog mesin/resep ke kode
- `scripts/factory/factory_sim.gd`:
  - Schema resep baru: `RECIPES` id -> `{machine, in:{item:n}, out:{item:n}, byproduct?, time, tier, tags}`; buffer input multi-item (`in_items`), output count (`output_n`), resep alternate dipilih dari kombinasi buffer (default dulu), by-product langsung ke stash.
  - Save v2 + normalisasi/migrasi v1 (`input` tunggal -> `in_items`); dismantle me-refund cost + isi buffer + input resep aktif + output.
  - Item baru termasuk `kind` (solid/liquid/potion/...): quartz, glowcap, spring_water, clay, honey, cloudcotton, aether_mote, moon_glass, glass_lens, glass_jar, plank, clay_brick, cloud_thread, cloud_cloth, moon_silk, moon_dye, wind_charm, petal_residue, starmetal_ingot, aether_dust, dll.
  - Resep baru: rantai kiln/kaca/bata, carpenter/plank/timber, spinning/loom, dye vat, ember hearth, alchemy table (2->1 + alternate), grand alembic (by-product Moon Dew + Petal Residue + loop cauldron), jarring table, whisking basin, comet carousel, aether sieve, transmutation mirror, enchanting altar (4->1: Astral Elixir, Moon Gate Key).
  - Mesin baru: gatherer Mk2/Mk3, crystal chipper, dew collector, cloud spinner, beehive, mushroom ring, ribbon Mk4-Mk6, ribbon merger, kiln, spinning wheel, carpenter bench, ember hearth, loom, dye vat, grand alembic, jarring table, whisking basin, comet carousel, aether sieve, transmutation mirror, enchanting altar, big trunk, rain barrel + cistern (storage khusus liquid via `accepts_kind`).
- `scripts/factory/factory_view.gd`: fallback mesh prosedural `Palette` untuk semua mesin baru (tidak butuh GLB), varian ribbon Mk2-Mk6 & gatherer Mk2/Mk3, animasi Spin/Bob, label status/recipe mendukung multi-input/by-product/alternate/storage liquid. Mesin lama tetap memakai GLB di `assets/machines/`.
- `scripts/main.gd`: patch resource baru di meadow (quartz, glowcap, spring_water, clay, honey, cloudcotton, aether_mote) tetap dalam flat disc; demo factory menampilkan kiln, alchemy table, merger, ribbon Mk2, big trunk.
- `tests/test_factory.gd`: test multi-input 2->1, alternate, by-product loop alembic->cauldron, output count 3 plank, merger, gatherer specialization + Mk2 speed, ribbon Mk6, rain barrel/cistern liquid-only, save/load buffer + recipe aktif.
- `tests/test_structures.gd`: disesuaikan dengan aturan build/kustomisasi gratis (tidak ada biaya/refund house pieces).
- `docs/KATALOG_MESIN_SATISFACTORY.md`: ditambah status implementasi kode vs desain (yang belum: lift vertikal, sorter configurable, channel cairan/pompa, sap/wellspring, special/transport/dekor power, discovery/katalis/tier unlock).

### Hasil test
- `godot --headless --path . --quit` PASS (tanpa error).
- `godot --headless --path . --quit-after 10 -- --demo` PASS (tanpa error runtime visual).
- `godot --headless --path . -s res://tests/test_factory.gd` PASS.
- `godot --headless --path . -s res://tests/test_structures.gd` PASS.
- `godot --headless --path . -s res://tests/test_town.gd` PASS.
- `godot --headless --path . res://tests/test_quests.tscn` PASS.

### Catatan
- Blender 4.5/5.2 ternyata terpasang di mesin; GLB untuk mesin baru belum di-generate (visual masih prosedural). Bisa dilanjut dengan menambah fungsi di `tools/blender/make_machines.py`.
- Belum ada validasi visual manual di editor (perlu cek bentuk/posisi mesin prosedural, label, dan clipping FP).
