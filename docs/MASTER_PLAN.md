# Bloomworks — Master Plan

> Dokumen perencanaan produk/prototipe. Melengkapi `GDD.md` (visi awal) dan `ROADMAP.md` (milestone teknis).
> Status: draft perencanaan, 20 December 2026.

## 1. Visi

**Bloomworks** adalah game cozy 3D open-world yang menggabungkan:

| Referensi | Yang diambil untuk Bloomworks |
|---|---|
| **Satisfactory** | Kepuasan membangun pabrik yang berkembang besar: rantai produksi, logistik, optimasi layout, ekspansi bertahap. |
| **Coral Island** | Nuansa kota kecil yang hangat, hubungan sosial, rutinitas warga, hadiah/quest, rasa "pulau hidup". |
| **My Time at Sandrock** | Loop bengkel + komisi + membangun/memulihkan tempat, crafting tangan ke otomatisasi, progres komunitas. |
| **Genshin Impact** | Eksplorasi dunia yang mengundang rasa ingin tahu, landmark kuat, pergerakan bebas (terbang/glide), koleksi/penemuan, reward kosmetik. |

**Fantasy inti:** penyihir magang memulihkan workshop nenek, menghidupkan kota kecil, dan membangun jaringan alkimia dari tanah sampai ke langit/angkasa — dengan kebebasan eksplorasi dan kustomisasi penuh.

## 2. Pilar desain

1. **Eksplorasi penuh, bebas tekanan.** Tidak ada combat wajib, tidak ada fall damage, tidak ada hunger/stamina keras. Pemain boleh menjelajah kapan saja.
2. **Kustomisasi di semua lapisan.** Karakter, outfit, rumah, dekor, layout pabrik, kendaraan/broom/familiar, dan gaya kota/workshop.
3. **Automation yang memuaskan, bukan melelahkan.** Rantai produksi terlihat hidup; magic menggantikan power grid; scale besar tetap readable.
4. **Base & pabrik adalah ekspresi diri.** Pabrik efisien boleh, pabrik cantik juga boleh. Rumah dan workshop menyatu.
5. **Kota kecil terasa hidup.** NPC punya jadwal, pekerjaan, hubungan, reaksi terhadap pemain/dunia, dan perubahan akibat progres pemain.
6. **Dunia bisa di tanah dan di angkasa.** Dua ruang main yang saling terhubung: pulau/daratan untuk kehidupan & sumber alam, zona langit/angkasa untuk resource langka, landmark, dan pabrik endgame.

## 3. Baseline saat ini (sudah ada di repo)

Fondasi prototype yang sudah ada dan harus dipertahankan:

- **Simulasi factory data-only** (`scripts/factory/factory_sim.gd`): grid 2m, item/mesin/resep data-driven, place/remove/build/dismantle/gather/save-load.
- **Visual factory terpisah** (`scripts/factory/factory_view.gd`): mesh mesin + MultiMesh item belt.
- **Build system** (`scripts/build/build_system.gd`): raycast aim, ghost preview, hotbar/menu, biaya/refund, drag placement.
- **House/structure system** (`scripts/build/structures.gd`, `structure_view.gd`): tile/edge/fill/block, material, door, save/load.
- **Player** (`scripts/player/player.gd`): VRM witch, FP/TP, broom flight, outfit tint, cast.
- **World** (`scripts/world/island.gd`, `world_terrain.gd`, `day_night.gd`): heightmap island, terrain, sea, forest, day/night.
- **Town/NPC** (`scripts/town/town.gd`, `town_view.gd`, `npc.gd`): jam hari, schedule, route, dialog, friendship dasar.
- **Save/load**: factory + structures + town + player + hotbar.

Prinsip arsitektur yang tidak boleh dilanggar: simulasi tetap pure data; visual terpisah; konten baru ditambah via data table dulu.

## 4. Target pengalaman pemain

### 4.1 Loop utama
**Explore -> gather -> craft/build -> automate -> decorate/customize -> unlock area/story/social -> repeat.**

### 4.2 Loop pendukung
- **Eksplorasi:** temukan biome, node, relic, chest kosmetik, NPC event, dungeon ringan/puzzle.
- **Sosial:** bicara, hadiah, komisi, festival, reputasi kota.
- **Rumah:** bangun, furnish, tampilkan koleksi, undang NPC.
- **Pabrik:** desain line kecil -> menengah -> besar lintas area.
- **Fashion:** kumpulkan/craft/dye outfit, foto mode, tampilkan di kota.

## 5. Pillar sistem

### A. Eksplorasi (Genshin-lite, cozy)
- Dunia terbuka dengan landmark visual kuat (menara jam, kincir, air terjun, reruntuhan, pulau langit).
- Pergerakan: jalan, lompat, sprint ringan, broom flight, glide/boost ring (opsional), teleport waypoint.
- Kamera: FP/TP toggle. **First-person menampilkan tangan dan tubuh player (ala Satisfactory)**, bukan floating hands; kustomisasi tetap terlihat saat FP.
- Discovery: titik pandang, chest kosmetik, blueprint, relic, bahan langka, foto spot.
- Aktivitas dunia: puzzle kecil, parkour ringan, shrine/ritual, gather node, event cuaca/langit.
- Tidak ada combat wajib; tantangan berupa navigasi, puzzle, logistik, dan manajemen waktu/event.

**Aturan:** semua area bisa dicapai dengan alat dasar; upgrade memberi kenyamanan/opsi, bukan gate keras.

### B. Customisasi
- **Karakter:** outfit modular (hat/hair/top/bottom/dress/cape/shoes/accessory), dye/pattern, preset, pose/photo mode.
- **Broom/familiar:** skin, trail, charm, efek kosmetik.
- **Rumah/base:** struktur, material, furniture, lighting, wallpaper/flooring, signage.
- **Pabrik:** skin ribbon/mesin, warna lampu, dekor fungsional/non-fungsional.
- **Town contribution:** dekor publik, bangunan komunitas yang dipilih pemain.

### C. Base building
- Grid/snap building untuk struktur (sudah ada fondasi sistem).
- Free placement untuk furniture/dekor.
- Mode indoor/outdoor mulus.
- Utilitas: storage, bed, wardrobe, crafting station, display, workshop expansion.
- Blueprint/copy-paste untuk bangunan besar (late).

### D. Factory / automation
- Rantai dari gather -> process -> combine -> package/decor/fashion item.
- Logistik: belt/ribbon, splitter/merger, lift, sorter, storage, drone/familiar delivery.
- Skala bertahap: hand-craft -> semi-auto -> full line -> multi-area line.
- Tanpa listrik/fuel; upgrade pakai magic shard/overclock.
- Metrik enak dilihat: throughput, bottleneck, item flow, storage status.

### E. Kota kecil yang hidup
- NPC named + background walker.
- Schedule harian/musiman/cuaca.
- Kebutuhan kota: suplai barang, proyek restorasi, festival.
- Sistem relasi: friendship, gift, dialog reaktif (outfit/progres/event).
- Ekonomi sederhana: jual produk, beli bahan/langka/kosmetik, komisi.
- Dunia bereaksi: toko buka/upgrade, bangunan diperbaiki, warga pindah/aktifitas baru.

## 6. Struktur dunia: Tanah + Angkasa

### 6.1 Konsep
Dunia dibagi menjadi lapisan yang bisa diakses progresif tapi tetap bebas dijelajah:

1. **Meadow/Home Island (tanah awal):** workshop, rumah pemain, farm/resource dasar, tutorial alami.
2. **Witch Town:** sosial, toko, quest board, festival.
3. **Wild Biomes (tanah):** forest, crystal cliff, lake, swamp/mushroom, ruins.
4. **Sky Islands:** pulau melayang, resource langit, puzzle navigasi, jalur ferry.
5. **Astral/Space Layer:** observatorium, asteroid garden, starlight refinery, endgame logistics.

### 6.2 Cara transisi
- Early: broom flight lokal.
- Mid: sky route / cloud gate ke pulau langit.
- Late: Moon Gate/Star Gate ke zona astral.
- Fast travel: waypoint yang sudah ditemukan (tidak menghapus eksplorasi).

### 6.3 Aturan build antar dunia
- Base bisa dibangun di zona tanah dan zona sky/space tertentu (plot/buildable area).
- Resource antar dunia bisa dipindah lewat familiar cargo, ferry, atau portal container (late game).
- Setiap dunia punya identitas resource & dekor unik.

## 7. Progresi pemain

### 7.1 Progresi ganda (tidak linear keras)
- **Workshop Rank (Sandrock-like):** komisi/produk meningkatkan reputasi.
- **Town Heart (Coral Island-like):** proyek komunitas memulihkan fasilitas kota.
- **Explorer Stars (Genshin-lite):** discovery landmark/chest/puzzle memberi reward kosmetik/utilitas.
- **Factory Milestones (Satisfactory-like):** unlock mesin/logistik baru.

### 7.2 Gate yang sehat
- Gate utama: pengetahuan, akses lokasi, bahan resep.
- Hindari: grind berulang wajib, stamina keras, biaya mahal tanpa alternatif.
- Creative mode tetap: semua unlock, tanpa biaya.

## 8. Roadmap implementasi (usulan)

### Phase 0 — Fondasi (sekarang, stabilkan)
- Rapikan baseline existing: save/load, build UX, performa, bug visual.
- Dokumentasi data schema (items/machines/recipes/pieces/NPC).
- Target: prototype stabil 15-30 menit.

### Phase 1 — Cozy life loop (tanah)
- Expand resource/recipe dasar.
- Crafting tangan + storage/inventory yang nyaman.
- Rumah kecil + furniture inti + wardrobe.
- Town requests sederhana + jual/beli.
- Target: loop "tinggal di kota, gather, craft, decorate".

### Phase 2 — Factory depth
- Splitter/merger/lift, sorter, multi-input machines.
- 3D/stacked factory grid.
- Blueprint dasar/copy row.
- Statistik produksi sederhana.
- Target: pabrik kecil-menengah yang memuaskan.

### Phase 3 — Living town
- 8-12 NPC named dengan schedule kuat.
- Friendship levels, gift, dialog reaktif outfit.
- Event/festival musiman sederhana.
- Town projects yang mengubah world state.
- Target: kota terasa hidup dan bereaksi.

### Phase 4 — Exploration expansion
- Tambah 2-3 biome tanah baru + landmark + puzzle.
- Fast travel/waypoint.
- Relic/treasure/cosmetic discovery.
- Photo mode.
- Target: eksplorasi jadi alasan main, bukan sekadar cari node.

### Phase 5 — Sky & Space
- Sky islands + resource langit.
- Moon/Star Gate progression.
- Astral zone dengan resource endgame.
- Logistics lintas dunia (ferry/drone/portal container).
- Target: base/pabrik bisa di tanah atau angkasa.

### Phase 6 — Polish & release slice
- Quest/story arc lengkap (vertical slice).
- Balancing, onboarding, audio, accessibility, optimization.
- Build pipeline, QA save compatibility, content lock.

## 9. Rencana teknis (selaras arsitektur saat ini)

### 9.1 Sim/data
- Pertahankan `Factory` sebagai sim data-only; perluas ke `Vector3i` saat stacked factory.
- Tambah layer sim terpisah: `Inventory`, `Quest`, `Economy`, `Relationship`, `WorldState`.
- Semua konten berbasis data table (id, display, cost, unlock, scene/path, tags).
- Save schema versioned + migrasi.

### 9.2 World/streaming
- Pecah world jadi chunk/zone (meadow, town, biome, sky, astral).
- Load/unload visual per zone; sim penting tetap ringan.
- Gunakan marker/scene instancing untuk resource/node/NPC spawn.

### 9.3 NPC
- NPC definition table: identity, home, job, schedule, dialogue pool, gift preference, unlocks.
- State machine sederhana: idle/walk/work/talk/sit/sleep/event.
- Pathing: waypoint graph dulu (murah), navmesh jika perlu.

### 9.4 UI/UX
- Build menu kategori + search + favorites.
- Radial/quick wheel untuk tool.
- Journal: quest, requests, map, relationship, codex.
- Wardrobe/photo mode UI.

### 9.5 Performa & aset
- MultiMesh/instancing untuk item, pohon, props, bangunan berulang.
- Texture 1K default, style toon/pastel konsisten.
- Target: 45+ FPS di area padat (meadow factory + town).

## 10. Konten MVP yang direkomendasikan (vertical slice)

Agar visi besar tetap realistis, MVP harus kecil tapi mewakili semua pilar:

- 1 pulau tanah + 1 sky island kecil.
- 1 town kecil (6-8 NPC aktif).
- 10-14 mesin/buildables produksi + 20+ furniture/decor.
- 12-20 outfit pieces + dye.
- 1 questline utama (restore workshop) + 5 side requests.
- 1 base rumah pemain yang bisa ditinggali + 1 pabrik kecil otomatis.
- 1 transisi ke sky area (mini "space/sky" proof).

**Kriteria sukses MVP:** pemain baru bisa eksplor, ngobrol dengan NPC, membangun rumah, menjalankan pabrik sederhana, kustomisasi outfit, dan mencapai sky island dalam 2-3 jam tanpa bingung.

## 11. Risiko & mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Scope terlalu besar (Satisfactory + life sim + Genshin) | Tidak selesai | Kunci MVP vertical slice; tambah konten via data table; tunda fitur mahal. |
| Dunia "hidup" butuh konten banyak | NPC terasa kosong | Mulai 6 NPC berkualitas; schedule/dialog reaktif; event kecil tapi bermakna. |
| Space + land jadi 2 game terpisah | Produksi berat | Pakai aturan sistem sama (build/gather/logistics); bedakan visual/resource/landmark. |
| Performa pabrik besar | FPS drop | Sim data-only, MultiMesh, chunking, batched updates, LOD. |
| Art style tidak konsisten | Game terlihat campur | Palette/material rule, art bible, audit aset sebelum import. |
| Pipeline outfit modular kompleks | Waktu habis | Mulai tint/preset dulu, lalu modular bertahap per slot. |

## 12. Keputusan desain yang perlu dikunci berikutnya

1. **Definisi "angkasa":** sky islands fantasi atau luar angkasa literal (asteroid/orbit)? (Rekomendasi: sky-islands dulu, astral/orbit sebagai late-game layer.)
2. **Skala map awal:** 1 pulau besar vs beberapa pulau kecil terhubung.
3. **Model progresi utama:** quest-driven, milestone-driven, atau hybrid.
4. **NPC count MVP:** 6, 8, atau 12 named NPC.
5. **Combat?** default tidak ada; jika ada, optional sangat ringan (tidak disarankan untuk MVP).
6. **Multiplayer/co-op:** tunda sampai single-player loop solid.

## 13. Langkah berikutnya (praktis)

1. Review dan setujui visi + batas MVP dokumen ini.
2. Turunkan ke `ROADMAP.md` sebagai milestone Phase 1-2 yang konkret.
3. Buat `docs/WORLD_BIBLE.md` (biome, town, lore singkat, tone).
4. Buat `docs/CONTENT_TABLES.md` (schema item/mesin/resep/NPC/quest).
5. Implementasi vertical slice: **home + town + 1 factory line + 1 sky island + 1 quest chain**.
