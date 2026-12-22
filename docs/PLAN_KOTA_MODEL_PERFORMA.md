# Plan: Kota Hidup, Model, dan Performa (2026-12-21)

Dikerjakan satu per satu. Tiap butir: screenshot bukti, tes lulus, commit + push.

## Sudah
- ✅ Props kota (bendera, lampu tali, pasar, pagar halaman, dekor pintu).
- ✅ Kota lebih padat: 20 bangunan, menara beratap kerucut, balkon, cerobong.
- ✅ 18 warga ambient (jalan, ngobrol, belanja, duduk).
- ✅ Terrain di-bake ke `res://terrain/` → bisa di-sculpt di editor (buka `terrain/terrain.scn`).
  Tier kota jadi tanah asli, dinding penahan batu pasir, jalan tanah.

## A. Kota kurang "flat" (vertikal, ala Sandrock + concept art)
1. ⬜ Tier tambahan & bukit di dalam kota: rumah di lereng, teras kecil berundak, tangga batu antar teras.
2. ⬜ Jalan layang/jembatan kayu antar balkon, dek kayu di tepi tebing (seperti concept art #3).
3. ✅ Sungai kecil + kincir air, jembatan batu (map concept art #1).
4. ✅ Plaza organik (tepi berkelok, teluk sakura, gundukan bunga). ⬜ Sisa: area duduk berundak — dulu: Plaza diperkecil/dipecah: air mancur bertekstur, pohon sakura, area duduk berundak.
5. ⬜ Landmark: menara penyihir tinggi / kubah kaca observatorium di uptown.

## B. Perbaikan model 3D lama (Blender, satu per satu)
1. ✅ Kios pasar → kios kayu papan, kanopi kain bergelombang, rak peti buah, botol, lentera, papan nama.
2. ✅ Lampu jalan (bola besar) → lentera besi bergaya.
3. ✅ Air mancur (silinder polos) → air mancur batu berukir + air animasi.
4. ✅ Meja kafe kayu berkaki besi + payung 8 panel bergaris bertepi gelombang, cangkir. Papan request & pot bunga sudah ada.
5. ⬜ Mesin pabrik: cek ulang skala/detail (gatherer, cauldron, chest, ribbon).
6. ✅ Pohon kota: ±40% jadi sakura (lebih besar), sisanya pohon hijau.

## C. Performa (tanpa menurunkan visual/UX, tanpa mengganggu simulasi pabrik)
Prinsip: simulasi `Factory` tetap jalan penuh; yang dioptimasi hanya render.
1. ✅ Ukur: plaza 23 FPS / 33.902 draw call / 15.531 MeshInstance di kota.
2. ✅ Gabung mesh statis kota per material per sel 16 m → plaza 52 FPS / 6.857 draw call, visual sama.
   ✅ Sama untuk bangunan buatan pemain (StructureView) — digabung ulang saat ada perubahan.
3. ✅ Vegetasi MultiMesh per sel 64 m (rumput, semak, bunga, batu) dengan fade jarak. ⬜ Sisa: pagar, lampu, tong, bendera.
4. ⬜ Occlusion culling (bangunan + bukit sebagai occluder).
5. ⬜ `visibility_range` + fade halus untuk props kecil yang jauh (tidak terlihat bedanya dari dekat).
6. ⬜ Warga jauh: animasi diperbarui lebih jarang (visual saja; jadwal & posisi tetap jalan).

## Hasil 2026-12-22 (GTX 1050 Ti, 1600×900, tanpa vsync)
| Pemandangan | Sebelum | Sesudah (Smooth) |
|---|---|---|
| Kemah karavan | 31 | 48 |
| Kota dari udara | 36 | 56 |
| Plaza | 36 | 49 |
| Mossveil | 55 | 68 |
| Dunia | 31 | 47 |

- ✅ Bola kecil tidak lagi 4.000 segitiga; LOD otomatis untuk vegetasi dan mesh kota (`Palette.with_lods`).
- ✅ Warna polos digabung ke satu permukaan (`Palette.add_plain_surface`), 20 ribu node kosong dibuang.
- ✅ NPC jauh atau di dalam rumah tidak digambar; bayangannya hanya di bawah 32 m.
- ✅ Mode grafis F10: Smooth (FSR 2), Sharp, Light.
- ✅ 2026-12-23: pegas rambut dan kain warga jauh benar-benar berhenti (dulu tetap dihitung untuk ke-23 warga): CPU padang 15,3 → 6,4 ms, plaza 17,0 → 9,2 ms.
- ✅ 2026-12-23: mode Light diringankan (± 10 ms) dan mode Feather untuk laptop (± 5–10 ms), di 1600x900 pada GTX 1050 Ti. Grafis bawaan prosesor mulai dengan Feather.
- ⬜ Sisa: hutan (alpha scissor ±5 ms), SSAO dan prepass (±5 ms), tanah (±6 ms), 13 NPC dengan outline.
