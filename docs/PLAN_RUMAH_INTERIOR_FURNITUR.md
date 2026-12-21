# Plan: Rumah (Exterior + Interior) dan Furnitur

Status: draft, 21 Desember 2026. Melengkapi `ARAH_DESAIN_2026-12-21.md` §1, §2, dan §5.

Gambar acuan dari pemilik proyek adalah screenshot game sejenis. Kita **meniru gaya dan tingkat detailnya**, bukan asetnya: semua model, motif, dan tekstur dibuat sendiri (Blender atau kode) atau diambil dari sumber CC0.

---

## 1. Apa yang membuat acuan itu terasa cozy

### Interior (gambar dapur dan gambar dua lantai)
- **Dinding berlapis, tidak pernah polos:**
  - wallpaper bermotif (ogee / gelombang, belah ketupat, titik, bunga kecil)
  - di bawahnya ada **wainscot**: panel bawah dari kayu atau warna lain
  - **chair rail** (list tengah) bermotif ukiran belah ketupat
  - **list atas** (crown molding) di dekat langit-langit
- **Lantai bertekstur:** papan kayu dengan variasi warna per papan, herringbone, dan ubin besar dengan nat. Karpet dipakai untuk membagi area.
- **Furnitur chunky dan membulat:**
  - proporsinya sedikit dilebih-lebihkan, kaki tebal, sudut di-bevel
  - tekstur bergaya cat tangan dengan highlight di tepi
  - warna saling melengkapi (hijau mint, teal, oranye, krem)
- **Benda di dinding:** lukisan, rak, jam, jendela, lemari gantung.
- **Benda di langit-langit:** lampu gantung dan chandelier.
- **Benda kecil di atas meja:** roti, keranjang, pot tanaman, buku. Benda bisa ditumpuk di atas benda lain.
- **Lantai dua** dengan **balkon dan railing berbaluster**, serta **tangga berpagar**.
- **Grid penempatan** yang terlihat saat menaruh furnitur (kotak hijau di lantai).
- **Cahaya hangat:** lampu interior yang menyala, ambient oranye.

### Exterior (gambar workshop)
- **Material berlapis:** lantai dasar dari bata, lantai atas dari papan atau plester dengan rangka kayu (half-timber).
- **Atap genteng oranye** dengan banyak **gable** (segitiga atap), **dormer**, dan **lisplang** (fascia) berukir.
- **Jendela bervariasi:** melengkung, kotak, dan bundar, dengan kusen tebal dan bak bunga.
- **Teras, pergola, dan balkon** dengan railing.
- **Papan nama** dan **ornamen bertema** (di contoh: bulan sabit, yang cocok untuk tema penyihir kita).
- **Halaman:** pagar, kursi luar, payung, rumah anjing, tanaman.

## 2. Referensi lain yang perlu dipelajari

Game sejenis, untuk sistem housing (pelajari UX-nya, jangan salin asetnya):

| Game | Yang dipelajari |
|---|---|
| My Time at Portia / Sandrock | Rumah modular per ruangan, wallpaper dan lantai sebagai item, furnitur di grid |
| Animal Crossing: New Horizons | Penempatan bebas, benda di atas meja, wallpaper/lantai per ruangan, desain motif custom |
| Palia | Plot rumah, build mode bebas, snap furnitur ke permukaan, mode dekorasi yang nyaman |
| Disney Dreamlight Valley | Mode furnish dengan rotasi bebas, katalog terfilter, wallpaper per dinding |
| The Sims 4 | Build mode modular (dinding, atap otomatis, tangga), wallpaper per sisi dinding, swatch warna |
| Fae Farm | Rumah cozy-fantasi, furnitur bertema sihir |
| Satisfactory | Foundation, dinding, dan atap modular yang snap; build mode ringan untuk konstruksi besar |

Sumber aset CC0 / bebas (selalu cek lisensi di halaman resminya sebelum dipakai):

| Sumber | Isi | Catatan |
|---|---|---|
| Kenney – Furniture Kit | Furnitur low-poly | CC0 menurut halamannya |
| KayKit – Furniture Bits / Restaurant Bits (Kay Lousberg) | Furnitur gaya chunky | CC0 menurut halamannya |
| Quaternius (paket rumah / interior) | Model stylized | Cek paket mana yang CC0 |
| Poly Pizza | Kumpulan model low-poly | Lisensi per model berbeda: hanya pakai yang CC0 / CC-BY dengan atribusi |
| ambientCG | Tekstur PBR (kayu, ubin, plester) | CC0. Berguna untuk normal map, lalu di-stylize |

Dengan gaya pastel dan chunky kita, **model Blender buatan sendiri** (script seperti `make_machines.py`) akan lebih konsisten. Aset CC0 dipakai sebagai pengisi atau bahan awal.

---

## 3. Sistem yang perlu dibangun

### 3.1 Cat dan motif (lanjutan dari #6)
- ✅ Kuas cat dengan palet 12 warna.
- ✅ **Slider warna:** Hue, Saturasi, Brightness, plus **Variance** (setiap potongan sedikit berbeda warnanya) dan warna terakhir dipakai.
- ✅ **Motif** dalam dua warna (dasar + aksen), dibuat di kode:
  - **Wallpaper:** ogee, belah ketupat, garis, garis putus-putus, titik, bunga kecil, kotak-kotak.
  - **Dinding:** papan kayu, plester, bata, dan half-timber.
  - **Lantai:** papan kayu (variasi per papan), herringbone, ubin besar + nat, cobble, parket.
  - **Atap:** genteng, sirap, dan seng bergelombang.
- ✅ **Cat per sisi dinding:** sisi dalam dan sisi luar dinding bisa berbeda (wallpaper di dalam, bata di luar).

### 3.2 Kit dinding yang lebih kaya
- 🟡 Dinding punya **tiga zona** yang bisa dicat dan diberi motif terpisah: wainscot (bawah), chair rail, dan wallpaper (atas). ✅ Wainscot dan chair rail per sisi sudah ada (rail di 1 m). ⬜ Tinggi rail yang bisa diatur dan list atas.
- 🟡 **Varian jendela:** ✅ kotak, lebar, melengkung, bundar, kotak + bak bunga, semuanya dengan kusen tebal. ⬜ Bay window.
- ✅ **Varian pintu:** tunggal (berpanel), ganda (double door seperti di acuan), melengkung, dan pintu kaca.
- ✅ **Half-timber:** sebagai motif cat (rangka kayu di atas plester).

### 3.3 Atap dan exterior
- ✅ **Atap pintar:** tile "Roof" yang bersebelahan bergabung jadi satu atap pelana (gable) dengan bubungan di sisi terpanjang, tritisan, dan dinding segitiga di ujung. Motif atap mengikuti lereng. ✅ Denah L dipecah jadi atap utama + sayap, ✅ atap limasan (Hip Roof), ✅ atap datar (Flat Roof) dengan dinding pembatas.
- 🟡 ✅ **Cerobong asap** bata dengan asap. ⬜ **Dormer**, lisplang berukir.
- 🟡 ✅ **Railing berbaluster** dan **tiang teras**; balkon = lantai di level 1 + railing. ⬜ Pergola.
- 🟡 ✅ **Ornamen dinding luar:** papan gantung, lampu dinding, bulan dan bintang, bak bunga; plus bangku taman, lampu taman, kotak surat. ⬜ Teks papan nama yang bisa diedit.

### 3.4 Penempatan furnitur (mode Dekorasi)
- ✅ **Grid halus 0,25 m** di dalam tile 4 m. Grid terlihat saat menaruh, seperti di acuan.
- ✅ **Rotasi 15° dan 90°** (R / Shift+R). Benda dinding otomatis menghadap keluar dari dinding.
- ✅ **Tiga cara penempatan:**
  - **di lantai:** meja, kursi, lemari, kasur
  - **di dinding:** lukisan, rak, jam, lampu dinding, jendela palsu
  - **di langit-langit:** lampu gantung, chandelier, tanaman gantung
- ✅ **Menumpuk benda:** benda kecil di atas permukaan meja, rak, atau konter (roti, keranjang, buku, pot).
- ⬜ **Interaksi furnitur:**
  - duduk di kursi atau sofa (animasi duduk sudah ada)
  - tidur di kasur, untuk lewat ke hari berikutnya + autosave
  - lemari sebagai storage
  - lampu yang bisa dinyalakan dan dimatikan
  - stasiun crafting sebagai furnitur
- ✅ Furnitur juga bisa **dicat**, memakai sistem warna yang sama.
- ✅ **Pindah furnitur:** E mengangkat benda, lalu taruh di mana saja (teleport). Karpet bisa diinjak furnitur lain.
- Data furnitur disimpan sebagai daftar (bukan slot grid): `{id, posisi, rotasi, warna, induk}`. Induk dipakai untuk benda yang ditumpuk.

### 3.5 Katalog furnitur awal (± 40 item, dibuat di Blender)

| Ruang | Item |
|---|---|
| Ruang tamu | sofa chunky, kursi berlengan, meja kopi, rak buku, karpet bundar dan persegi, lampu lantai, perapian |
| Dapur | konter dengan laci, wastafel, kompor ajaib (cauldron dapur), kulkas es-sihir, rak piring, meja makan, bangku bundar, keranjang |
| Kamar | kasur single dan double, lemari pakaian (pintu ke Wardrobe), meja rias, lampu tidur |
| Workshop | meja alkimia kecil, rak botol ramuan, grimoire stand, papan resep |
| Dinding | lukisan (4 gambar), rak dinding, jam bulan, cermin, jendela palsu, bunting bendera |
| Langit-langit | chandelier lilin, lampu gantung kaca, tanaman gantung, bintang gantung |
| Dekor kecil | roti, keranjang buah, pot tanaman (3 ukuran), tumpukan buku, botol ramuan, lilin, vas bunga |
| Luar | pagar kayu, bangku taman, payung jamur, kotak surat, lampu taman, bak bunga |
| Penyihir | **Lingkaran Teleport**, sapu di gantungan, kuali dekorasi, rak kristal |

Gaya modelnya: bevel di setiap sudut, kaki tebal, proporsi sedikit besar, dua sampai tiga warna per benda, dan highlight di tepi lewat vertex color atau tekstur kecil.

### 3.6 Pencahayaan interior
- ✅ Lampu furnitur memancarkan cahaya (OmniLight); hanya 16 lampu terdekat kamera yang menyala; api lilin/perapian berkedip.
- ✅ Saat pemain di bawah atap: ambient lebih hangat dan exposure naik perlahan.

---

## 4. Urutan pengerjaan yang diusulkan

| Tahap | Isi | Ukuran |
|---|---|---|
| A | Slider warna + variance ✅ | sedang |
| B | Motif wallpaper, lantai, dan atap + cat per sisi dinding ✅ | besar |
| C | Dinding tiga zona (wainscot, chair rail, list) + varian jendela dan pintu ✅ (kecuali bay window dan tinggi rail) | besar |
| D | Mode Dekorasi: grid halus, lantai/dinding/langit-langit, menumpuk benda ✅ (16 furnitur sementara dibuat di kode) | besar |
| E | Furnitur batch 1 (15 item inti) di Blender + interaksi duduk dan tidur ✅ (16 model, `tools/blender/make_furniture.py`; tidur memakai pose sementara) | besar |
| F | Atap pintar, dormer, teras, balkon, railing 🟡 (atap pelana/limasan/datar pintar, denah L, cerobong, railing, tiang teras sudah; dormer, pergola belum) | sangat besar |
| G | Furnitur batch 2 + lampu interior + ornamen exterior ✅ (21 model baru, total 37; teks papan nama belum) | besar |
