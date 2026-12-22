# Plan: Bioma Dunia + Sky Island (2026-12-21)

Sumber: concept map "Bloomworks — Craft · Build · Explore · Live" dari user.
Tujuan gameplay: tiap bioma punya bahan mentah khas, jadi pabrik harus menarik bahan antar
bioma → logistik (ribbon, lift, nanti kereta/ferry) jadi inti keseruan.

Kode: `scripts/world/biomes.gd` (posisi final, radius ±1,2× tabel). Iterasi berikut: transisi antar bioma lebih halus, kawah berasap, air rawa.

Skala: pulau Ø ~860 m (pantai r 430). Gambar concept: pusat ≈ (627, 640) px, 1 px ≈ 0,7 m.
Utara = −Z. Koordinat di bawah = pusat bioma (x, z) dalam meter, perkiraan.

## Bioma

| # | Bioma | Pusat (x, z) | Radius | Medan | Bahan mentah (✱ = baru) |
|---|---|---|---|---|---|
| 1 | Frostpeak Summit (salju) | (−20, −370) | 120 | gunung tinggi, salju di atas 60 m | stone, ✱frost_crystal, ✱snowmelt |
| 2 | Ember Crater (vulkanik) | (−250, −275) | 100 | kawah + aliran lava, batu gelap | ✱ember_ore, ✱obsidian, stone |
| 3 | Skyreach Ruins (reruntuhan) | (270, −260) | 90 | dataran tinggi, pilar & lengkung batu | ✱rune_shard, quartz, aether_mote |
| 4 | Moonlight Grove (hutan mistis) | (−260, −135) | 90 | pohon ungu bercahaya | glowcap, ✱moonwood, moonpetal |
| 5 | Moonwell Town | (0, −110) | 70 | tetap (sudah ada) | — (pasar, quest) |
| 6 | Elderwood Forest (hutan sihir) | (310, −55) | 100 | hutan lebat, pohon raksasa | wood, honey, ✱elder_sap |
| 7 | Sunspire Desert (gurun) | (−295, 10) | 110 | mesa batu pasir, ngarai (ala Sandrock) | sugar_crystal, clay, ✱sunstone |
| 8 | Starfall Lake (danau) | (−110, 25) | 70 | danau besar + pulau kecil, dermaga | spring_water, ✱star_pearl |
| 9 | Meadow / pabrik awal | (0, 0) | 45 | tetap datar (rumah + pabrik awal) | moonpetal, stone |
| 10 | Blooming Fields (sakura) | (275, 80) | 100 | padang bunga, sakura | moonpetal, honey, ✱blossom |
| 11 | Azure Coast (tebing pantai) | (−275, 200) | 90 | tebing + air terjun ke laut | ✱sea_salt, ✱coral, spring_water |
| 12 | Misty Marsh (rawa) | (−10, 225) | 110 | rawa berkabut, air dangkal | clay, glowcap, ✱bog_iron |
| 13 | Verdant Bamboo (bambu) | (235, 235) | 100 | hutan bambu, kuil | ✱bamboo, wood, cloudcotton |

Sungai: dari Frostpeak turun ke Starfall Lake, cabang ke timur (Elderwood) dan selatan (Marsh).

## Sky Island (melayang)
Gugusan di timur laut di atas laut/pantai, plus 1–2 kecil di barat.

| Pulau | Posisi (x, z) | Tinggi (y) | Ukuran | Isi |
|---|---|---|---|---|
| Sky 1 (gerbang) | (140, −410) | 70 | Ø 40 m | portal/teleport, aether_mote |
| Sky 2 | (230, −380) | 95 | Ø 30 m | cloudcotton, ✱skysilk |
| Sky 3 | (320, −345) | 120 | Ø 35 m | ✱starmetal ore |
| Sky 4 | (375, −275) | 85 | Ø 25 m | aether_mote |
| Sky W | (−335, −325) | 75 | Ø 20 m | rahasia / dungeon kecil |

Akses: terbang sapu (sudah ada), nanti lift ribbon/jembatan awan buatan pemain.

## Syarat gameplay penting
- **Mesin di atas foundation (belum bisa).** Sekarang mesin hanya boleh di tanah datar yang
  dibuat khusus (meadow/kota). Grid pabrik masih 2D. Perlu: grid pabrik 3D (cell + level), mesin
  boleh di atas foundation mana saja, ribbon naik/turun (lift). = backlog #7.
- Simulasi `Factory` tetap data murni; ribbon panjang antar bioma tetap jalan walau jauh dari pemain.
- Vegetasi/foliage dihapus di bawah foundation saat pemain membangun.

## Tahapan (satu per satu, tiap tahap: screenshot + tes + commit)
1. ✅ Data bioma: `Biomes` (pusat, radius, warna tanah, tinggi, bahan) + peta bioma di world map.
2. ✅ Terrain ulang: gunung salju utara, kawah, mesa gurun, rawa, tebing pantai, sungai, danau
   besar → bake ulang (sebelum user sculpt).
3. ✅ Tekstur tanah per bioma (salju, batu vulkanik, pasir, lumpur, rumput sakura) di Terrain3D.
4. ✅ Vegetasi per bioma (pohon ungu bercahaya, bambu, kaktus berbunga, sakura, pohon mati + alang-alang rawa, pinus salju, pohon hangus).
5. ✅ Mesin di atas foundation/lantai/atap datar (tinggi per mesin) + Ribbon Lift (naik/turun 1 lantai). Batas: satu mesin per kolom grid.
6. ✅ 5 sky island (mesh + collision, bisa dibangun di atasnya), patch Aether Mote / Cloudcotton / Star Ore (baru, resep Star Smelt). Vegetasi di atas pulau ✅. Lanjutan: jembatan awan.
7. ✅ 9 bahan bioma (Frost Crystal, Ember Coal, Sunstone, Moonbloom, Bamboo, Sakura Blossom, Bog Peat, Sea Salt, Elder Sap), satu patch per bioma + 9 resep alternatif. Broom Post untuk mengangkutnya.
8. ✅ Landmark: asap Ember Crater, Elder Tree raksasa, mercusuar Azure Coast (sinar berputar malam), gerbang kuil bambu, reruntuhan Skyreach.
9. ✅ Waystone (logistik): E → pilih waystone lain → pemain teleport. Barang tetap lewat Broom Post.
10. ✅ Puzzle / hidden gems di setiap bioma (`secrets.gd`, `secret_sites.gd`; lima bioma terakhir 2026-12-23) yang membuka potongan cerita misteri (ide user 2026-12-22).

## Mossveil Sanctum (gabungan Elderwood + Skyreach, timur laut) — ide user 2026-12-22
Hutan purba yang menelan reruntuhan sanctum tua di bawah sky island. Gaya kita sendiri (kartun Bloomworks).
1. ✅ Data bioma digabung (pusat 285,−150, r 210; dataran berteras di reruntuhan), bake ulang terrain, pohon kanopi besar, cemara tinggi, birch daun emas, pakis.
2. ⬜ Lengkung batu gotik tertutup tanaman rambat + patung penjaga hewan (rubah/burung hantu bulan).
3. ⬜ Gerbang taman besi + sepasang patung penyihir + manor tua.
4. ⬜ Cahaya lokal: berkas sinar menembus kanopi, kabut tipis, nuansa lebih hijau-gelap.
5. ⬜ Bahan khas baru (mis. Mossstone, Glimmer Fern) + hidden gems untuk tahap 10.

## Frostpeak: tempat menarik dan kabut
- ✅ Pelataran datar dipahat ke terrain (`Island.PEAK_SITES`), bisa untuk mendarat.
- ✅ Kuil puncak, biara tebing + kereta gantung, kerangka naga, air panas, tambang kristal, menara runtuh (`frostpeak.gd`).
- ✅ Awan/kabut bergerak di lembah gunung dan bawah pulau langit (`mist.gd`), warna ikut jam.
- ⬜ Isi cerita: tiap tempat jadi petunjuk misteri (lihat tahap 10).
- ✅ Kereta gantung bisa dinaiki setelah Fennick memperbaikinya (`cable_car.gd`).

## Cuaca
- ✅ Cerah, berawan, hujan (salju di Frostpeak, pasir di gurun), kabut pagi, angin kelopak, pelangi; ikut jam, festival selalu cerah (`weather.gd`, `weather_view.gd`).
