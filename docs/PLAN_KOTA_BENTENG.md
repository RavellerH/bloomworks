# Moonwell Town sebagai kota benteng

Acuan: `docs/img/concept_moonwell_fortress.png` (luar) dan `docs/img/concept_moonwell_street.png`
(dalam kota), concept dari user, 2026-12-22.
Gaya Bloomworks sendiri; semua model dibuat procedural/Blender oleh kita.

Kota sekarang sudah cocok dengan dasarnya: 3 tier naik ke utara (y 0 / 3 / 6), plaza + air mancur
di bawah, gerbang di selatan (z −66), observatorium + menara di Uptown.

## Item (satu per satu, tiap item: screenshot + tes + commit)
1. ✅ Tembok benteng melingkar dari batu pasir hangat, dengan crenel, mengikuti tepi Tier 0 dan
   naik mengitari Tier 1–2; menara bulat beratap kerucut biru di sudut; banner biru berlambang
   bulan-bunga.
2. ✅ Gerbang utama: lengkung batu, pintu kayu berpaku besi (terbuka), lentera, jalan batu masuk.
3. ✅ Citadel penyihir di puncak (Uptown): aula batu, menara runcing atap biru, kristal bercahaya di
   ujungnya. Observatorium jadi kubah kaca dengan teleskop.
4. ✅ Tangga besar lurus antar tier (seperti concept), dinding penahan tinggi bertanaman.
5. ✅ Air mancur plaza dengan kristal bercahaya di tengah (`town_fountain.gd`), plaza batu hangat bergaris lingkar.
6. ✅ (`countryside.gd`) Sungai kecil di luar tembok barat daya: air terjun kecil, rumah kincir air, jembatan batu
   lengkung di jalan masuk.
7. ✅ Kincir angin di barat laut, ladang sayur berpagar + orang-orangan sawah dekat gerbang.
8. ⬜ Detail: asap cerobong, cemara di luar tembok, lebih banyak kios dan bunting di plaza.

9. ⬜ Suasana jalan (concept dalam kota):
   - Jalan cobblestone hangat dari plaza naik ke tangga utama, citadel + kubah kaca terlihat di ujung.
   - ✅ Jembatan kayu melengkung di atas tangga Tier 1→2 (bisa diinjak), bunting, lentera.
   - ✅ Tiang banner biru bintang emas di tiang dan dinding.
   - ✅ Papan toko gantung berikon (botol ramuan, roti, topi…), papan kapur A-frame di depan toko.
   - Rak ramuan berkilau di kios, tong, pot kayu berbunga, gerobak kayu.
   - ✅ Tanaman rambat dan bunga di dinding penahan, kotak bunga di balkon, bunting di atas jalan.

## Sekaligus: bangunan menyatu dengan tanah
- ✅ Gradasi kotor/lumut di bawah dinding (shader motif + peta tinggi tanah global) + SSAO lebih lebar, shadow bias lebih rendah.
- ⬜ Semak, bunga dan pakis otomatis di kaki bangunan (di tanah, bukan di plaza/pabrik).

## Tata letak dinamis (izin user 2026-12-22: bebas ubah tata letak kota)
Sekarang tier, tembok dan jalan masih kotak dan lurus mengikuti grid. Konsep: kota bundar di bukit.
1. ✅ Teras jadi cincin melengkung naik ke citadel (bukan persegi), dinding penahan melengkung,
   tangga di beberapa sudut. Bake ulang terrain.
2. ✅ Tembok jadi oval mengikuti cincin terluar, menara berjarak rata, gerbang tetap di selatan.
3. ✅ Plaza bundar di cincin bawah, kios melingkar.
4. ✅ Bangunan disusun ulang di sepanjang jalan melengkung: posisi selang-seling, arah hadap
   bervariasi (kelipatan 90° karena grid 4 m), tinggi bervariasi, jembatan/balkon antar rumah.
   (Jembatan antar rumah belum; balkon dari porch.)
5. ✅ Tempat NPC, jadwal dan tes kota menyesuaikan.
