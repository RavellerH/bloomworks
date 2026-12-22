# Bloomworks: Arah Desain (21 Desember 2026)

Catatan permintaan dari pemilik proyek. Dokumen ini melengkapi `MASTER_PLAN.md` dan `ROADMAP.md`.
Visi dan prinsip besar ada di `BLOOMWORKS_VISION_AND_DEVELOPMENT_GUIDE.md`. Dokumen ini berisi keputusan konkret pemilik proyek.
Kalau ada yang bertentangan, angkat konfliknya dan perbarui dokumen yang relevan (sesuai aturan di guide), jangan pilih salah satu diam-diam.

Status: ✅ sudah ada · 🟡 sebagian · ⬜ belum

---

## 0. Prinsip utama: tidak bertele-tele

- Pemain **langsung bisa menjelajah** sejak detik pertama: tanpa tutorial panjang, tanpa cutscene wajib, tanpa gerbang cerita sebelum boleh membangun.
- Pemain langsung bisa melihat **apa saja yang bisa dibuat**. Katalog build terbuka dan bisa dijelajahi dari awal. Yang belum bisa dibangun tetap tampil, dengan keterangan bahannya.
- **UI/UX adalah fitur utama**, bukan pelengkap:
  - Setiap aksi maksimal 1–2 klik.
  - Tooltip menjelaskan input dan output.
  - Ghost bangunan memberi tahu kenapa sesuatu tidak bisa ditaruh.
- Tutorial berupa **petunjuk kontekstual kecil**, misalnya "Tekan E untuk memetik", bukan layar teks.
- Intro dan cerita **boleh dilewati** (tombol Skip).

## 1. Rumah di mana saja + furnitur teleport

- ⬜ Pemain bisa membangun rumah **di lokasi mana pun**: padang, bukit, tepi danau, pulau langit.
  - Konsekuensi teknis: foundation tidak lagi terkunci di tanah datar (lihat §3).
- ⬜ **Furnitur teleport**, contohnya:
  - *Lingkaran Sihir* di lantai
  - *Cermin Perjalanan*
  - *Lemari Pintu*
  - Cara kerja: pasang beberapa, beri nama masing-masing, lalu pilih tujuan dari menu.
  - Bisa juga ditaruh di pabrik dan di kota (dibuka lewat progres).
- ⬜ Opsi: **Rumah Tujuan Spawn**, yaitu titik muncul pertama kali dan setelah memuat save.

## 2. Pabrik menjulang tinggi (gaya Satisfactory)

- 🟡 Dinding dan lantai/foundation sudah ada (`structures.gd`). Yang perlu ditambah:
  - Membangun **bertingkat tanpa batas** (tumpuk foundation di atas foundation, atau pilar).
  - Mesin bisa ditaruh **di atas foundation di ketinggian berapa pun**, tidak hanya di y = 0.
  - Snap ke tepi foundation dan ke tingkat.
- ⬜ **Foundation punya ketebalan**: tipis 0,5 m, normal 1 m, tebal 2 m. Sisi foundation bisa diberi material.
- ⬜ **Ramp**, **tangga**, **pilar**, **railing**, dan **jalan setapak di udara** (catwalk bertema sulur/akar).

## 3. Conveyor (pita) yang bisa dikustom

- 🟡 Saat ini pita hanya lurus per sel 2 m. Target:
  - ✅ (Soaring Ribbon, `arc_path.gd`) **Bebas belok (spline)**: tarik dari titik A ke B, pita melengkung halus (seperti belt Satisfactory).
  - ⬜ **Pita siku khusus**: sudut 90° rapi untuk pemain yang suka grid.
  - ⬜ **Pita naik/turun**:
    - ramp miring
    - **lift vertikal**: *Tangga Spiral Pita* atau *Gelembung Naik* yang mengangkat item lurus ke atas
  - ⬜ Splitter dan merger yang sudah ada di katalog tetap snap ke pita spline.
- Sim tetap data murni. Pita spline disimpan sebagai daftar titik + panjang, dan item bergerak berdasarkan jarak di sepanjang pita.

## 4. Transportasi otomatis bertema penyihir

Padanan truk, kereta, dan drone Satisfactory. Semuanya bisa diatur jalur dan otomasinya:
- stasiun muat dan bongkar
- jadwal
- filter item

| Satisfactory | Bloomworks | Cara kerja |
|---|---|---|
| Truk / traktor | **Kereta Labu** (Pumpkin Carriage) ditarik kuda awan | Rekam rute dengan mengemudikannya sekali, lalu kereta mengulang rute itu otomatis. Lewat tanah dan jalan. |
| Kereta api | **Moonrail**: kereta lentera di atas rel sulur | Pasang rel, stasiun, dan sinyal. Muatan besar, jarak jauh. |
| Drone | **Burung Hantu Pos** / **Sapu Kurir** | Terbang antar-*Sarang Pos*. Muatan kecil, bisa ke mana saja termasuk pulau langit. Butuh "bahan bakar" seperti madu bulan. |
| Kapal (tambahan) | **Rakit Daun Teratai** | Lewat sungai, danau, dan kanal buatan. |
| Late game | **Paus Awan** (kapal udara) | Rute ke pulau langit, muatan sangat besar. |
| Pipa | **Tabung Gelembung** | Untuk cairan: embun, ramuan, madu. |

## 5. Pewarnaan

- ✅ **Alat cat**: pilih warna dari palet, lalu klik foundation, dinding, atap, mesin, pita, furnitur, atau kendaraan.
- ⬜ **Palet tersimpan** dan swatch, serta **kuas area** (warnai satu baris atau satu bangunan sekaligus).
- ⬜ Mesin punya dua slot warna: utama + aksen.
- ⬜ Pewarna (dye) dibuat di Dye Vat, sehingga terhubung dengan pabrik dan fashion.

## 6. Sistem save

- 🟡 Sudah ada: F5/F9, satu slot JSON (`user://bloomworks_save.json`). Isinya pabrik, bangunan, kota, pemain, dan hotbar.
- ⬜ Target:
  - **Beberapa slot** dengan nama, tanggal, waktu main, dan gambar kecil (screenshot).
  - **Autosave** tiap N menit, saat tidur, dan saat keluar game.
  - Menu: Continue, Load, Save, dan Hapus.
  - **Versi format save** + migrasi, supaya save lama tidak rusak setelah update.
  - Menyimpan juga: warna cat, rute kendaraan, titik teleport, perubahan terrain, quest, pakaian, dan teman NPC.

## 7. Dunia yang di-sculpt (biome buatan tangan)

Untuk sekarang **tanpa random**: dunia dibentuk manual di Blender.

### 7.1 Alur kerja Blender → Godot
1. File `tools/blender/island.blend` berisi plane 512 × 512 m yang di-subdivide. Di-sculpt bebas di Blender.
2. **Cat biome** pakai vertex color atau texture paint (satu warna untuk tiap biome).
3. Script `tools/blender/bake_heightmap.py` mengekspor:
   - `assets/world/height.exr` (16/32-bit)
   - `assets/world/biome.png` (mask biome)
4. `world_terrain.gd` membaca kedua file itu. Kalau file ada, dipakai menggantikan `Island.height()`:
   - height → Terrain3D
   - biome → tekstur tanah, pohon, batu, dan sumber daya
5. Zona datar untuk kota tetap bisa diratakan di Blender.

### 7.2 Brainstorm biome

| # | Biome | Suasana / palet | Sumber daya | Peran gameplay |
|---|---|---|---|---|
| 1 | **Padang Moonpetal** (awal) | Rumput hijau muda, bunga lilac | Moonpetal, kayu, batu | Area aman, datar, pabrik pertama |
| 2 | **Kota Bloomhaven** | Atap ungu-merah bata, jalan batu | Toko, NPC | Sosial, quest, jual-beli |
| 3 | **Hutan Lumut Berkabut** | Hijau tua, kabut, kunang-kunang | Jamur, lumut, getah | Mushroom Ring, eksplorasi malam |
| 4 | **Danau Cermin** | Biru muda jernih, alang-alang | Embun, ikan, tanah liat | Dew Collector, Rakit Teratai |
| 5 | **Kebun Sakura Senja** | Pohon pink, cahaya jingga | Madu, kelopak, sutra | Beehive, bahan dye pink |
| 6 | **Rawa Teh** | Hijau zaitun, kabut rendah, katak | Daun teh, gambut, herba | Ramuan, jalur kanal |
| 7 | **Tebing Kristal** (gunung barat laut) | Batu lilac, kristal bercahaya | Mooncrystal, kuarsa | Tambang, pabrik vertikal di tebing |
| 8 | **Lembah Bara** | Batu merah, ventilasi uap hangat | Batu bara sihir, belerang | Bahan bakar kiln dan hearth |
| 9 | **Bukit Pasir Bintang** | Pasir krem berkilau, reruntuhan | Pasir → kaca, relik | Arkeologi ringan, glassworks |
| 10 | **Pantai Kerang** | Pasir putih, laut toska | Garam, mutiara, rumput laut | Rumah pantai, festival |
| 11 | **Puncak Gula Beku** | Salju biru-pink, es | Frost lily, es | Ramuan dingin, quest akhir |
| 12 | **Pulau Langit** | Awan, cahaya emas | Aether, kapas awan | Endgame, Paus Awan, Cloud Spinner |

Urutan pengerjaan yang diusulkan: 1 → 3 → 4 → 7 → 5. Sisanya menyusul.

## 8. NPC lebih banyak

- ⬜ Target ~20–30 warga. Ambil VRM yang **lisensinya mengizinkan** (CC0 / boleh dimodifikasi dan komersial):
  - VRoid Hub, model yang "modification + commercial OK"
  - open-source-avatars (ToxSam)
  - OpenGameArt
  - sampel VRoid lain
- Variasikan dengan **mengganti warna baju, rambut, dan aksesoris**, plus topi peran (sistem tint dan topi sudah ada).
- Setiap model dicek lisensinya dari metadata VRM, lalu dicatat di `assets/characters/npcs/LICENSE.txt`.

## 9. Interaksi NPC yang lebih kaya (inspirasi genre: Coral Island)

- ✅ **Hadiah**: suka, biasa, tidak suka. Reaksi dan ekspresi berbeda per warga.
- ✅ **Heart event**: adegan pendek saat persahabatan mencapai level tertentu.
- ✅ **Komisi / papan permintaan** di kota.
- ✅ **Surat** di kotak pos (hadiah, resep, undangan).
- ✅ **Festival musiman** dengan mini-game.
- ⬜ Dialog berubah menurut musim, cuaca, progres pabrik, dan pakaian pemain.
- ✅ Opsi: menjalin hubungan (romance) dan teman yang datang ke rumah pemain.

## 10. Kamera

- ✅ **Third person bisa zoom in/out** dengan scroll mouse, kira-kira 1,5 m sampai 10 m, halus.
- Bentrok input: mockup build mode memakai Scroll untuk ganti kategori.
  - Usulan: **scroll biasa = zoom**, **Shift + scroll = kategori build**.

## 11. Rok + legging

- ⬜ **Rok dipendekkan** (kira-kira di atas lutut, sesuai design sheet) dan pemain **memakai legging / kaus kaki tinggi**. Dengan begitu kaki yang menembus rok tidak terlihat lagi.
- Cara:
  - Edit mesh `witch.vrm` di Blender: potong bagian bawah rok, lalu tambah legging sebagai material di kaki.
  - Atau buat ulang di VRoid Studio. Catatan: `model.vroid` sudah tidak ada di folder proyek.
- Sesudah itu, `skirt_follow.gd` mungkin bisa disederhanakan atau dihapus.

## 12. Fashion, dengan pemilik proyek ikut mendesain

- ⬜ Slot sesuai mockup wardrobe:
  - Topi, Rambut, Atasan, Bawahan, Sepatu
  - Aksesoris, Sapu, Familiar
- ⬜ **Topi, rambut, dan aksesoris punya banyak pilihan**, bukan sekadar ganti warna:
  - **Topi**: witch hat (lebar, kecil, terkulai), baret, bonnet, topi jerami, mahkota bunga, tudung jubah, pita, tanpa topi.
  - **Rambut**: twin-tail, panjang lurus, bob, kepang, sanggul, poni berbeda-beda.
    - Mesh rambut VRoid terpisah per gaya.
    - Warna rambut bisa di-dye.
  - **Aksesoris**:
    - jepit/pita rambut, anting, kalung
    - kacamata, syal
    - tas/satchel, sayap kecil
    - aksesoris yang melayang (bintang, kupu-kupu)
    - sarung tangan, stoking/legging
  - Topi sudah punya sistem tempel ke tulang kepala (`witch_hat.glb`, topi NPC). Rambut dan aksesoris memakai cara yang sama (BoneAttachment), atau mesh VRoid terpisah.
- Alur kolaborasi yang diusulkan:
  1. Pemilik proyek membuat desain: sketsa, gambar AI, atau langsung di VRoid Studio.
  2. Satu item = satu lembar desain, berisi tampak depan dan belakang, palet warna, dan nama item.
  3. Item dibuat sebagai mesh terpisah (Blender) atau tekstur VRoid, lalu dipasang ke slot.
  4. Semua item bisa diwarnai ulang (dye), terhubung dengan §5.
- Folder masukan: `design study/fashion/` (dibuat saat pertama kali dipakai).

## 13. Menu depan (title screen)

- ⬜ Pakai gaya dari folder `design study`:
  - **Latar**: `Apprentice_witch_flying_over_island` atau `Flying_over_floating_alchemy_fac…` (bisa bergantian).
  - **Panel dan tombol**: gaya panel krem-lilac berbingkai emas, seperti `Witch_wardrobe_UI_mockup` dan `Game_UI_build_mode_mockup`.
  - **Ikon**: `Magical_game_icon_set_items`.
  - **Menu**: Continue · New Game · Load · Wardrobe · Settings · Quit.
- Build mode memakai **menu kategori melengkung**:
  - kategori: Gather / Transport / Brew / Craft / Decor
  - **kartu resep** (input → output + waktu)
  - **bar tombol** di bawah layar

## 14. Prompt musik latar (BGM)

Prompt ditulis dalam bahasa Inggris (generator musik lebih akurat dengan bahasa Inggris). Semua lagu dibuat **instrumental** dan **bisa di-loop dengan mulus**.

**Gaya dasar**, tempel di awal setiap prompt:
> cozy fantasy life-sim soundtrack, whimsical witch theme, instrumental, seamless loop, warm and gentle, no vocals

| Track | Prompt |
|---|---|
| **Title / Menu** | `…, main theme, celesta and music box melody over soft strings and harp, gentle choir pad "ooh", sense of wonder and beginning, 80 bpm, waltz feel 3/4, 2 minutes` |
| **Pagi di Padang** | `…, sunny morning meadow, acoustic guitar fingerpicking, flute melody, light pizzicato strings, birdsong-like woodwind trills, hopeful, 95 bpm` |
| **Kota Bloomhaven (siang)** | `…, bustling small seaside town, accordion and mandolin, bouncy upright bass, glockenspiel accents, friendly and warm, 105 bpm` |
| **Workshop / Pabrik** | `…, magical factory automation, playful rhythmic marimba ostinato, clockwork ticking percussion, bubbling synth plucks, bassoon melody, focused and satisfying, 110 bpm, steady groove` |
| **Build Mode** | `…, calm creative building music, soft electric piano, light lo-fi beat with brushed drums, kalimba, unobtrusive, 85 bpm` |
| **Malam** | `…, peaceful starry night, slow solo piano with soft string pad, distant chimes, crickets ambience, sleepy and safe, 65 bpm` |
| **Hutan Lumut Berkabut** | `…, misty enchanted forest, wooden flute, hang drum, airy pads, mysterious but cozy, gentle wind chimes, 75 bpm` |
| **Danau Cermin** | `…, calm crystal lake, harp arpeggios, glass harmonica, soft cello, reflective and serene, 70 bpm` |
| **Tebing Kristal** | `…, crystal mountain cliffs, shimmering bells, tubular bells, wide string chords, sense of height and adventure, 90 bpm` |
| **Terbang dengan sapu** | `…, flying on a broom over the island, soaring strings and french horn melody, light percussion, adventurous and free, 120 bpm` |
| **Pulau Langit** | `…, floating sky islands above the clouds, ethereal choir pad, celesta, airy synth, golden light feeling, slow and majestic, 72 bpm` |
| **Hujan** | `…, rainy day indoors, soft jazz piano trio, brushed snare, mellow, rain ambience, 80 bpm` |
| **Festival** | `…, village festival celebration, fiddle and tin whistle jig, hand claps, tambourine, joyful, 125 bpm` |
| **Wardrobe / Toko** | `…, cute boutique shopping music, pizzicato strings, vibraphone, playful bassoon, light and charming, 100 bpm` |
| **Heart Event** | `…, tender friendship moment, warm piano and solo violin, emotional but light, 70 bpm, 1 minute` |

Jingle pendek (3–8 detik), formatnya `cozy fantasy jingle, …`:
- level up / quest selesai
- resep baru terbuka
- hadiah disukai
- tidur / hari baru

## 15. Prompt video intro (slideshow gambar)

Karakter harus konsisten di setiap slide. Tempel **blok karakter** ini di awal setiap prompt gambar:

> **Character anchor:** young apprentice witch girl, long pastel pink twin-tail hair with star hair ties, violet eyes, oversized droopy lilac witch hat with mint-and-pink ribbon band, pink bow and a little gold star charm on the hat tip, lilac hooded capelet with cream and gold trim, pink layered frilly skirt with mint and cream ruffles, brown leather belt and potion satchel, cream knee socks, chunky cream lace-up boots; soft anime illustration, pastel palette (lilac, pink, mint, cream, gold), warm cozy lighting, painterly, highly detailed, 16:9

> ⚠️ **Keputusan yang perlu dikunci**: blok karakter ini mengikuti *design sheet* (rambut pink twin-tail, rok pendek, boots). Model di dalam game sekarang masih berambut ungu tua dengan rok panjang. Pilih salah satu sebagai acuan:
> - model game diubah supaya cocok dengan design sheet (disarankan, sekalian dengan §11), atau
> - blok karakter ini disesuaikan dengan model yang sekarang.

| Slide | Narasi (opsional) | Prompt (setelah blok karakter) |
|---|---|---|
| 1 | "Di ujung laut, ada pulau yang hampir terlupakan…" | `wide establishing shot of a small green island in a pastel sea at dawn, a quaint town with purple roofs, misty mountains with glowing crystals to the northwest, no characters` |
| 2 | "Nenekku meninggalkan sebuah surat dan sebuah kunci." | `the witch girl at a wooden desk reading an old letter by candlelight, a brass key and a pressed moonpetal flower beside it, cozy attic room` |
| 3 | "…dan workshop tua yang sudah lama tertidur." | `the witch girl standing before an overgrown old alchemy workshop with vines, dusty cauldron visible through the open door, morning sunlight, hopeful expression` |
| 4 | "Dengan sapu warisannya, aku mulai terbang." | `the witch girl sitting side-saddle on a wooden broom, flying over the meadow and town, hat ribbon fluttering, birds and petals in the air, dynamic angle` |
| 5 | "Sedikit sihir, sedikit kerja keras…" | `the witch girl casting a spell with a glowing mint spark from her hand, a bubbling cauldron and floating ribbon conveyors carrying glowing items around her, magical workshop` |
| 6 | "…dan teman-teman baru di Bloomhaven." | `the witch girl waving to friendly townsfolk at a cozy town plaza with a fountain, bakery and hat shop, flower beds, afternoon light` |
| 7 | "Pulau ini akan mekar kembali." | `aerial view of the island at sunset, a thriving magical factory with glowing ribbons and cauldrons beside the town, floating sky islands above the clouds, the witch girl on her broom small in the sky` |
| 8 | Judul | `title card background: the witch girl's hat and broom resting on a grimoire among moonpetal flowers, soft bokeh, empty space in the center for the logo "Bloomworks"` |

Tips konsistensi:
- Pakai seed yang sama atau fitur character reference / IP-Adapter, dengan acuan `design study/Apprentice_witch_character_desig…jpg`.
- Rasio 16:9, minimal 1920×1080.
- Transisi slideshow: ken-burns pelan + crossfade ±1 detik, ±4–5 detik per slide, musik "Title / Menu".

---

## 16. Usulan urutan pengerjaan

1. **UX cepat**:
   - zoom kamera
   - katalog build terbuka dari awal
   - petunjuk kontekstual
   - foundation di mana saja, dengan ketebalan
2. **Rok pendek + legging** (sekalian menyamakan model dengan design sheet).
3. **Save system lengkap** (slot, autosave, versi), sebelum fitur besar menambah data.
4. **Pabrik vertikal + pita spline / siku / lift**.
5. **Alat cat**.
6. **Rumah bebas + furnitur teleport**.
7. **Alur sculpt Blender → Godot** + biome 1, 3, 4.
8. **Title screen** dari design study + intro slideshow.
9. **NPC tambahan** + interaksi kaya.
10. **Transportasi otomatis** (Kereta Labu → Burung Hantu Pos → Moonrail).
