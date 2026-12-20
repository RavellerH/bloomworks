# Riset Pohon Resep Satisfactory → Adaptasi Bloomworks

> **Tujuan:** mempelajari *bentuk* pohon resep Satisfactory (bukan menyalin isi/skalanya), lalu
> menerjemahkannya ke Bloomworks yang cozy, tanpa power grid, build/kustomisasi bebas, dan craft
> butuh resource.
>
> **Sumber (diakses 20 Des 2026):**
> - Satisfactory Wiki (wiki.gg): `Milestones`, `Iron_Plate`, `Modular_Frame`, `Alternate_recipes`
> - SatisfactoryBase `satisfactorybase.com/wiki/recipes` — database resep 1.2 Beta:
>   297 resep produksi (184 default + 113 alternate).
> - Angka di bawah = laju mesin 100% clock (per menit), versi 1.2 Beta; bisa bergeser antar patch.
>
> **Dokumen terkait:** `docs/ROADMAP.md` (nama mesin & tier Bloomworks), `docs/BRAINSTORM_RECIPE.md`
> (brainstorm awal), `docs/MASTER_PLAN.md` (aturan desain).

---

## 0. TL;DR untuk Bloomworks

1. **Bentuk pohon Satisfactory = "trunk & branch".** Hanya segelintir bahan mentah; puluhan item
   setengah jadi dipakai berulang; barang akhir (motor, komputer, roket) adalah pertemuan 3–4 cabang.
2. **Aritmetika mesin naik bertahap:** Smelter/Constructor `1→1`, Assembler/Foundry `2→1`,
   Manufacturer `3–4→1`, Refinery/Blender = cairan + by-product. Bloomworks sudah punya `1→1`
   (Cauldron, Kiln, Spinning Wheel) dan ROADMAP sudah merencanakan `2→1` (Alchemy Table, Loom,
   Carpenter's Bench), `Grand Alembic` (cairan + 2 output), `Enchanting Altar` (`4→1`).
3. **Tiga mekanisme paling berharga & murah untuk diadopsi:** resep multi-input `2→1`,
   **by-product dengan loop tertutup**, dan **alternate recipe** (trade-off, bukan upgrade murni).
4. **Yang jangan dibawa:** 10 tier / 297 resep / 17 mesin, power grid, angka puluhan ribu,
   grinding hard-drive RNG, dan 4-input di mana-mana.
5. **Usulan adaptasi:** 3 pohon (Alkemi, Kaca–Kayu, Kain–Angin) yang bertemu di 2 finisher
   (`Astral Elixir`, `Moon Gate Key`); 1 by-product loop (`Moon Dew` + `Petal Residue`);
   4 alternate; MVP T0–T2 = ~9 resep.

---

## 1. Anatomi progresi Satisfactory

| Lapisan | Isi | Fungsi desain |
|---|---|---|
| **Milestones (HUB Terminal)** | Tier 0 Onboarding → Tier 1–9 | Mendorong bahan yang diminta; membuka mesin & resep berikutnya. Tier 0 = iron/copper/limestone dasar; Tier 1 = fondasi + logistik + MAM; Tier 2 = Assembler (RIP, Rotor, Modular Frame, Smart Plating); Tier 3 = baja; Tier 5 = minyak; Tier 6 = Manufacturer (HMF, Computer); Tier 7 = aluminium; Tier 8–9 = nuklir/kuantum. |
| **MAM Research** | Pohon riset dari temuan dunia (slug, mycelia, quartz, caterium, sulfur) | Cabang opsional; memberi alasan eksplorasi. |
| **Hard Drives** | 113 alternate recipe, dipilih 1 dari 2 acak | Variasi & optimisasi pemain; bukan kebutuhan cerita. |
| **Space Elevator (Project Assembly)** | Fase pengiriman barang dalam jumlah besar (Smart Plating → Versatile Framework → … → fase 5) | Target jangka panjang; semua orang butuh barang *yang sama* di awal, lalu bercabang. |
| **AWESOME Sink** | Kebalikan dari prioritas quest | Semua kelebihan produksi punya nilai; tidak ada dead-end. |
| **Power grid** | Konsumsi daya, bahan bakar, generator | Lapisan ekonomi/optimasi sendiri. **Tidak ada di Bloomworks** (mesin sihir selalu jalan). |

**Yang penting:** milestone hampir selalu meminta barang yang baru di-unlock oleh resep sebelumnya.
Resep dan progresi saling mengunci, bukan dua tabel terpisah.

---

## 2. Pohon-pohon utama (angka nyata, 100% clock)

### 2.1 Trunk besi (Tier 0–2) — `1→1` dulu, lalu `2→1`

| Resep | Mesin | Input | Output | Waktu |
|---|---|---|---|---:|
| Iron Ingot | Smelter | Iron Ore ×1 | Iron Ingot ×1 | 2 s |
| Iron Plate | Constructor | Iron Ingot ×3 | Iron Plate ×2 | 6 s |
| Iron Rod | Constructor | Iron Ingot ×1 | Iron Rod ×1 | 4 s |
| Screws | Constructor | Iron Rod ×1 | Screws ×4 | 6 s |
| Reinforced Iron Plate (RIP) | Assembler | Iron Plate ×6 + Screws ×12 | RIP ×1 | 12 s |
| Rotor | Assembler | Iron Rod ×5 + Screws ×25 | Rotor ×1 | 15 s |
| Modular Frame | Assembler | RIP ×3 + Iron Rod ×12 | Modular Frame ×2 | 60 s |
| Smart Plating | Assembler | RIP ×1 + Rotor ×1 | Smart Plating ×1 | 30 s |

Pola: `1→1` mengajarkan rasio; `2→1` mulai menggabungkan dua cabang (`RIP`, `Rotor`); `Modular
Frame` menggabungkan RIP + rod (cabang dengan dirinya sendiri).

### 2.2 Cabang baja & mekanik (Tier 3–6) — `2→1` → `4→1`

```
Iron Ore + Coal ─(Foundry)→ Steel Ingot ×3
   ├─ Steel Beam  (4 Steel Ingot → 1)
   │     └─ + Concrete ─→ Encased Industrial Beam (3 Beam + 6 Concrete → 1)
   └─ Steel Pipe  (3 Steel Ingot → 2)
         ├─ + Wire (Copper trunk) ─→ Stator (3 Pipe + 8 Wire → 1)
         └─ dipakai Heavy Modular Frame
Rotor + Stator ─→ Motor (2 + 2 → 1)
RIP + (Steel Beam or Steel Pipe) + … ─→ HMF / Versatile Framework / Automated Wiring
```

| Resep | Mesin | Input | Output | Waktu |
|---|---|---|---|---:|
| Steel Ingot | Foundry | Iron Ore ×3 + Coal ×3 | Steel Ingot ×3 | 4 s |
| Steel Beam | Constructor | Steel Ingot ×4 | Steel Beam ×1 | 4 s |
| Steel Pipe | Constructor | Steel Ingot ×3 | Steel Pipe ×2 | 6 s |
| Encased Industrial Beam | Assembler | Steel Beam ×3 + Concrete ×6 | EIB ×1 | 10 s |
| Stator | Assembler | Steel Pipe ×3 + Wire ×8 | Stator ×1 | 12 s |
| Motor | Assembler | Rotor ×2 + Stator ×2 | Motor ×1 | 12 s |
| Versatile Framework | Assembler | Modular Frame ×1 + Steel Beam ×12 | Versatile Framework ×2 | 24 s |
| Automated Wiring | Assembler | Stator ×1 + Cable ×20 | Automated Wiring ×1 | 24 s |
| Heavy Modular Frame | Manufacturer (4 input) | MF ×5 + Steel Pipe ×20 + EIB ×5 + Screws ×120 | HMF ×1 | 30 s |

### 2.3 Elektronik & kuarsa (Tier 2–7) — pohon silang

```
Copper Ingot → Wire → Cable
Copper Ingot → Copper Sheet ─┐
Plastic (oil) ───────────────┴→ Circuit Board (2 Sheet + 4 Plastic → 1, 8 s)
Quickwire (Caterium) + Cable + Circuit Board → High-Speed Connector
Circuit Board + Cable + Plastic → Computer (4 + 8 + 16 → 1, 24 s)
Computer + AI Limiter + HSC + Plastic → Supercomputer (4 + 2 + 3 + 28 → 1, 32 s)
Quartz Crystal + Cable + RIP → Crystal Oscillator (36 + 28 + 5 → 2, 120 s)
```

Pola: item akhir butuh 2–3 cabang dari *sumber daya berbeda* (tembaga, minyak, katerium, kuarsa).
Inilah yang membuat pemain membangun "kota pabrik", bukan satu jalur lurus.

### 2.4 Minyak & loop by-product (Tier 5–6) — pelajaran paling penting

```
Crude Oil 3 ─→ Plastic 2 + Heavy Oil Residue 1        (Refinery, 6 s)
Crude Oil 3 ─→ Rubber 2 + Heavy Oil Residue 2         (Refinery, 6 s)
Crude Oil 6 ─→ Fuel 4 + Polymer Resin 3               (Refinery, 6 s)

Heavy Oil Residue 6 ─→ Fuel 4                         (Residual Fuel)
Polymer Resin 6 + Water 2 ─→ Plastic 2                (Residual Plastic)
Polymer Resin 4 + Water 4 ─→ Rubber 2                 (Residual Rubber)
Heavy Oil Residue 4 ─→ Petroleum Coke 12              (konsumsi lain)
Heavy Oil Residue 5 + Water 10 ─→ Fuel 10             (Diluted Fuel [Alt], Blender)
Fuel 6 + Compacted Coal 4 ─→ Turbofuel 5              (Refinery)
```

Lalu **loop tertutup** yang legendaris:

| Resep alt | Input | Output | Efek |
|---|---|---|---|
| Recycled Plastic | Rubber ×6 + Fuel ×6 | Plastic ×12 | Bolak-balik dengan Recycled Rubber |
| Recycled Rubber | Plastic ×6 + Fuel ×6 | Rubber ×12 | Menghasilkan 2× dari input, hanya butuh Fuel |

Pola: by-product bukan sampah — ia menjadi input resep lain, dan loop pendek (A↔B) membuat pemain
merasa pintar tanpa perlu tabel besar.

### 2.5 Aluminium (Tier 7) — cairan + gas + rantai 4 langkah

```
Bauxite 12 + Water 18 ─(Refinery)→ Alumina Solution 12 + Silica 5
Alumina Solution 4 + Coal 2 ─(Refinery)→ Aluminum Scrap 6 + Water 2
Aluminum Scrap 6 + Silica 5 ─(Foundry)→ Aluminum Ingot 4
Aluminum Ingot 3 ─(Constructor)→ Aluminum Casing 2   (atau + Copper → Alclad Sheet)
Alclad Sheet + Copper Sheet → Heat Sink
Heat Sink + Rubber + Water + Nitrogen Gas ─(Blender)→ Cooling System
Cooling System + Motor + Radio Control Unit ─→ Turbo Motor
```

### 2.6 Alternate recipe — contoh yang mewakili 4 pola

| Pola | Contoh | Default | Alternatif | Trade-off |
|---|---|---|---|---|
| Lewati satu langkah | **Cast Screws** | 1 rod → 4 screw | 5 ingot → 20 screw (24 s) | tak perlu Iron Rod; rasio per ingot beda |
| Tukar bahan | **Stitched Iron Plate** | 6 plate + 12 screw → 1 RIP | 10 plate + 20 wire → 3 RIP (32 s) | ganti screw (besi) dengan wire (tembaga) |
| Throughput tinggi, mesin besar | **Bolted Iron Plate** | 6 plate + 12 screw → 1 RIP (12 s) | 18 plate + 50 screw → 3 RIP (12 s) | butuh screw sangat banyak |
| Yield naik dengan air/cairan | **Pure Iron Ingot** | 1 ore → 1 ingot | 7 ore + 4 water → 13 ingot (Refinery) | butuh air + mesin cairan |
| Bahan mentah, tanpa proses | **Steel Screws** | 1 rod → 4 screw | 1 steel beam → 52 screw (12 s) | butuh baja; beam → screw sangat banyak |

Alternate bukan upgrade murni: selalu ada biaya (bahan lain, mesin lebih besar, langkah lebih
panjang). Ini yang membuat pilihan terasa bermakna.

### 2.7 Project Assembly (Space Elevator) — finisher yang mempertemukan semua pohon

- Fase awal: **Smart Plating** (RIP + Rotor) — sudah butuh 2 cabang.
- Fase tengah: **Versatile Framework** (+ baja), **Automated Wiring** (+ kabel/stator), **Modular
  Engine** (+ karet + smart plating).
- Fase akhir: **Adaptive Control Unit** (Automated Wiring + Circuit Board + HMF + Computer) — 4
  pohon sekaligus; lalu barang Tier 8–9.

---

## 3. Pelajaran struktural (yang mau kita ambil)

1. **Jumlah bahan mentah sedikit, item setengah jadi banyak.** Iron, copper, limestone, coal,
   caterium, quartz, sulfur, bauxite, crude oil, uranium, SAM + air/nitrogen. Hampir semua
   kerumitan berasal dari kombinasi, bukan dari menambah bahan mentah.
2. **Item trunk harus dipakai di banyak tempat.** Iron Plate/Rod/Screw/Wire/Cable/Steel Pipe
   muncul di puluhan resep dan bangunan. Satu item yang dipakai 6× lebih berharga daripada enam
   item yang masing-masing dipakai 1×.
3. **Rasio dibuat enak dihitung.** `3+3→3`, `1→4`, `5+10→10`, `6+6→12`, `3→2`. Angka kecil dan
   sering kali kelipatan membuat pemain bisa "kaget enak" tanpa kalkulator.
4. **Naik arity pelan-pelan.** `1→1` → `2→1` → `3–4→1`. Bloomworks bisa mengikuti urutan yang
   sama persis lewat mesin ROADMAP.
5. **Setiap item punya konsumen.** Resep lain, milestone, bangunan, peralatan, atau sink. Tidak ada
   item mati.
6. **Alternate = trade-off, dan jumlahnya kecil di awal.** Yang paling terasa justru alternate
   tier rendah (Cast Screws, Stitched Plate, Iron Wire) karena pemain masih kekurangan bahan.
7. **Gate bercerita lewat permintaan.** Milestone/Project Assembly menyebut barang konkret
   ("butuh 50 Modular Frame"), jadi pemain tahu apa yang harus dibangun tanpa membaca spreadsheet.
8. **Awal game sangat kecil.** Satu jam pertama hanya besi/tembaga/batu kapur. Kedalaman datang
   setelah pemain nyaman.

---

## 4. Yang tidak kita bawa

| Di Satisfactory | Di Bloomworks |
|---|---|
| 10 tier, 297 resep, 17 mesin produksi | 6 tier (Grimoire), ~10 mesin produksi, target 40–60 resep total |
| Power grid, bahan bakar, generator | Mesin sihir selalu jalan (aturan GDD) |
| Angka puluhan ribu untuk fase akhir | Paling besar puluhan item; cozy |
| Belt throughput & kalkulator rasio | Resep dirancang `2→2`, `2→3`, `1→4` agar rasio mudah |
| 4-input sejak tier menengah | `4→1` hanya di Enchanting Altar (T5) |
| Hard-drive RNG, 113 alternate | 4–6 alternate kurasi; lewat Research Bench, eksperimen, atau friendship NPC |
| Sink point | Request board, market, komisi warga, proyek kota |
| Bahan tidak bisa habis? (semua bisa di-sink) | Bahan bisa menumpuk; semua tetap punya jalur pemakaian/komisi |

**Aturan Bloomworks yang mengikat (dari GDD & keputusan terbaru):**
- Build pieces & kustomisasi (outfit, warna, dekorasi dasar) **gratis** — resep tidak boleh
  mengunci rumah, pakaian, atau warna.
- Yang butuh resource: mesin, potion/komponen, furnitur hasil craft, bahan quest, proyek/ritual.
- NPC quest membayar dari stash (`Factory.pay`).

---

## 5. Adaptasi konkret untuk Bloomworks

### 5.1 Pemetaan konsep

| Satisfactory | Bloomworks |
|---|---|
| Iron/Copper/Limestone trunk | Moonpetal, Sugar Crystal, Timber, Stone (+ Quartz, Glowcap, Spring Water, Clay, Cloudcotton, Honey) |
| Smelter / Constructor `1→1` | Bubbling Cauldron (T0), Kiln (T1), Spinning Wheel (T2) |
| Assembler / Foundry `2→1` | Alchemy Table (T2), Carpenter's Bench (T2), Loom (T3) |
| Refinery (cairan + by-product) | Grand Alembic (T4): `Moon Potion + Spring Water → Moon Dew + Petal Residue` |
| Manufacturer `4→1` | Enchanting Altar (T5): `Astral Elixir`, `Moon Gate Key` |
| Hard Drives → alternate recipe | Research Bench / eksperimen / friendship NPC |
| Space Elevator (Project Assembly) | Moon Gate (proyek multi-fase di Guild Hall) |
| AWESOME Sink | Request board + pasar (kelebihan potion tetap berguna) |
| MAM Research | Research Bench (cabang opsional: alternate, resep dekor) |

Nama mesin mengikuti `docs/ROADMAP.md` (bukan usulan Mortar/Ember Kiln/Cloud Loom di
`docs/BRAINSTORM_RECIPE.md`).

### 5.2 Bahan mentah (sedikit, satu per lapisan dunia)

| Bahan | Lokasi | Pengumpul / node | Tier |
|---|---|---|---:|
| Moonpetal | Meadow | Sprout Gatherer ✅ | 0 |
| Sugar Crystal | Crystal beds dekat town/cliff | Crystal Chipper | 0–1 |
| Timber | Grove | Sprout Gatherer ✅ | 0 |
| Stone | Batuan tersebar | Sprout Gatherer / tangan ✅ | 0 |
| Quartz | Crystal cliff (barat/laut) | Crystal Chipper | 1 |
| Glowcap | Shady forest | tangan → Mushroom Ring | 1–3 |
| Spring Water | Kolam/lake | tangan → Dew Collector | 1–3 |
| Clay | Tepi kolam | tangan | 1 |
| Cloudcotton | Cloud banks / sky | Cloud Spinner | 2 |
| Honey | Flower meadows | Beehive | 2 |
| Aether Mote | Sky island / puncak tinggi | tangan / gatherer khusus | 3+ |

### 5.3 Pohon A — Alkemi (potion trunk)

```
Moonpetal ──(Cauldron T0, 3s)──→ Moon Potion ─────┐
                                                    ├─(Alchemy Table T2, 4s)─→ Starlight Tonic ──┐
Quartz ×2 ──(Kiln T1, 4s)──→ Moon Glass ×1 ────────┘                                               │
                                                                                                   ├─(Enchanting Altar T5)─→ Astral Elixir
Sugar Crystal ──(Cauldron T0, 3s)──→ Sweet Elixir ─┐                                               │
                                                   ├─(Alchemy Table T2, 4s)─→ Faerie Cordial ─────┘
Glowcap ───────────────────────────────────────────┘
```

| Resep | Mesin (tier) | Input | Output | Waktu | Kegunaan |
|---|---|---|---|---:|---|
| Moon Potion ✅ | Cauldron (T0) | Moonpetal ×1 | Moon Potion ×1 | 3 s | trunk; quest Pim/Vesper/Odile; Moon Silk; Moon Dew |
| Sweet Elixir ✅ | Cauldron (T0) | Sugar Crystal ×1 | Sweet Elixir ×1 | 3 s | trunk; quest Pim/Wren; Faerie Cordial |
| Glowcap Salve | Cauldron (T1) | Glowcap ×2 | Glowcap Salve ×1 | 4 s | komisi/obat; bahan Lantern? (tidak, cukup quest) |
| Moon Glass | Kiln (T1) | Quartz ×2 | Moon Glass ×1 | 4 s | cabang kaca; Starlight Tonic; Glass Lens |
| Glass Lens | Kiln (T1) | Moon Glass ×2 | Glass Lens ×1 | 5 s | Lantern; Moon Gate Key |
| Starlight Tonic ✅* | Alchemy Table (T2) | Moon Potion ×1 + Moon Glass ×1 | Starlight Tonic ×1 | 4 s | quest; Astral Elixir |
| Faerie Cordial ✅* | Alchemy Table (T2) | Sweet Elixir ×1 + Glowcap ×1 | Faerie Cordial ×1 | 4 s | quest; Astral Elixir |

\* Sebelumnya 1→1; sekarang jadi `2→1` sehingga pohon kaca ikut terpakai.

**Sub-pohon by-product (T4) — pengganti loop minyak:**

| Resep | Mesin (tier) | Input | Output | Waktu |
|---|---|---|---|---:|
| Moon Dew | Grand Alembic (T4) | Moon Potion ×1 + Spring Water ×2 | Moon Dew ×2 + Petal Residue ×1 | 6 s |
| Petal Recycle | Cauldron (T4) | Petal Residue ×1 + Spring Water ×1 | Moonpetal ×2 | 4 s |
| Dew Tonic | Cauldron (T4) | Moon Dew ×1 + Glowcap ×1 | Dew Tonic ×1 | 3 s |

Loop: 1 Moon Potion + 2 air → 2 Moon Dew + 1 residu; residu + 1 air → 2 Moonpetal → 2 Moon Potion
(balik ke awal). Bersihnya: air + Glowcap → Dew Tonic, dengan Moonpetal sebagai "katalis" yang
kembali. Persis pola Residual Plastic/Rubber tapi versi cozy.

### 5.4 Pohon B — Kaca & Kayu (komponen)

```
Quartz ×2 ─(Kiln T1, 4s)→ Moon Glass ×1 ─(Kiln T1, 5s)→ Glass Lens ×1
Timber ×2 ─(Carpenter's Bench T2, 3s)→ Plank ×3
Plank ×2 + Timber ×1 ─(Carpenter's Bench T2, 4s)→ Timber Frame ×1
```

| Resep | Mesin (tier) | Input | Output | Waktu | Kegunaan |
|---|---|---|---|---:|---|
| Plank | Carpenter's Bench (T2) | Timber ×2 | Plank ×3 | 3 s | trunk kayu; Timber Frame; furnitur |
| Timber Frame | Carpenter's Bench (T2) | Plank ×2 + Timber ×1 | Timber Frame ×1 | 4 s | furnitur, proyek kota, komisi |
| Clay Brick | Kiln (T1) | Clay ×2 | Clay Brick ×1 | 4 s | dekor/komisi (bukan build piece — build bebas) |
| Glowing Lantern | Alchemy Table (T2) | Glass Lens ×1 + Moon Potion ×1 | Glowing Lantern ×1 | 4 s | dekor rumah, komisi, proyek kota |

### 5.5 Pohon C — Kain & Angin (fashion-adjacent, bukan gate kustomisasi)

```
Cloudcotton ×2 ─(Spinning Wheel T2, 3s)→ Cloud Thread ×2
Cloud Thread ×2 ─(Loom T3, 4s)→ Cloud Cloth ×1
Cloud Cloth ×1 + Moon Potion ×1 ─(Loom T3, 5s)→ Moon Silk ×1
Cloud Cloth ×1 + Aether Mote ×1 ─(Alchemy Table T4, 5s)→ Wind Charm ×1
```

| Resep | Mesin (tier) | Input | Output | Waktu | Kegunaan |
|---|---|---|---|---:|---|
| Cloud Thread | Spinning Wheel (T2) | Cloudcotton ×2 | Cloud Thread ×2 | 3 s | trunk kain |
| Cloud Cloth | Loom (T3) | Cloud Thread ×2 | Cloud Cloth ×1 | 4 s | Moon Silk, Wind Charm, komisi tailor |
| Moon Silk | Loom (T3) | Cloud Cloth ×1 + Moon Potion ×1 | Moon Silk ×1 | 5 s | komisi Odile, dekor, Moon Gate Key |
| Wind Charm | Alchemy Table (T4) | Cloud Cloth ×1 + Aether Mote ×1 | Wind Charm ×1 | 5 s | upgrade broom, puzzle, Moon Gate Key |
| Moon Dye | Dye Vat (T3) | Moon Dew ×1 + Moonpetal ×2 | Moon Dye ×2 | 4 s | cat dekor/furnitur & komisi (outfit tetap bebas diwarnai) |

> **Penting:** Moon Silk/Cloud Cloth **bukan** syarat memakai atau mewarnai outfit — kustomisasi
> tetap gratis. Item ini untuk komisi warga, dekorasi, furnitur, dan proyek Moon Gate.

### 5.6 Finisher — pertemuan ketiga pohon

| Resep | Mesin (tier) | Input | Output | Waktu | Fungsi |
|---|---|---|---|---:|---|
| Astral Elixir | Enchanting Altar (T5) | Starlight Tonic ×1 + Faerie Cordial ×1 + Moon Dew ×1 | Astral Elixir ×1 | 8 s | puncak alkemi; hadiah/ritual |
| Moon Gate Key | Enchanting Altar (T5) | Wind Charm ×1 + Moon Silk ×1 + Glass Lens ×1 + Moon Dew ×2 | Moon Gate Key ×1 | 8 s | `4→1` finisher; membuka fase sky/astral |

**Moon Gate phases (analog Project Assembly, disesuaikan cerita):**
1. `fountain_fixed` (sudah ada) — Vesper.
2. "Starlight Night" — Starlight Tonic ×3 + Glowing Lantern ×2 (pertemuan Alkemi + Kaca).
3. "Moonlit Cloth" — Moon Silk ×3 + Cloud Cloth ×4 (pohon Kain).
4. "Wake the Gate" — Moon Gate Key ×1 + Wind Charm ×2 + Astral Elixir ×1 (semua pohon).

### 5.7 Alternate recipes (kurasi kecil, 4 buah)

| Nama | Mesin (tier) | Input | Output | Waktu | Menggantikan | Trade-off |
|---|---|---|---|---:|---|---|
| Candied Elixir | Alchemy Table (T2) | Sugar Crystal ×1 + Honey ×1 | Sweet Elixir ×2 | 6 s | Sweet Elixir (1 crystal → 1, 3 s) | 2× yield per sugar; butuh Honey + mesin besar |
| Honeyed Tonic | Alchemy Table (T2) | Moon Potion ×2 + Honey ×1 | Starlight Tonic ×2 | 6 s | Starlight Tonic (Potion + Moon Glass) | lewati Kiln/Quartz; butuh 2 potion + honey |
| Sun-Baked Lens | Kiln (T1) | Quartz ×3 | Glass Lens ×1 | 5 s | Quartz×2 → Moon Glass → Glass Lens (4 quartz, 2 langkah) | hemat 1 quartz, tapi 1 langkah; skip Moon Glass |
| Rough-Weave Cloth | Loom (T3) | Cloudcotton ×4 | Cloud Cloth ×1 | 5 s | 2 cotton → 2 thread → 1 cloth (2 cotton) | lewati Spinning Wheel; butuh 2× cotton |

Cara membuka: **Research Bench** (biaya item + friendship), atau temuan di reruntuhan/dialog NPC.
Jangan pakai RNG hard-drive.

### 5.8 Keterkaitan quest yang sudah ada

| Quest / NPC | Sekarang | Setelah pohon resep |
|---|---|---|
| Pim — Sweet Delivery | Sweet Elixir ×1 | tetap; bahan Candied Elixir (Honey) masuk |
| Vesper — Moonwell Fountain | Stone ×10 + Moon Potion ×2 | tetap |
| Odile — Moonlit Hem | Moon Potion ×2 | bisa naik jadi Moon Silk ×1 (komisi tailor) |
| Wren — Ribbon Hat | Sweet Elixir ×2 | tetap; nanti Wind Charm / Moon Dye |
| Marlow — Market Crate | Moon Potion ×5 | tetap |
| Juniper — Garden Glow | Moonpetal ×6 | nanti Dew Tonic ×2 atau Glowcap Salve |
| Moon Gate (baru) | — | 3–4 fase di atas |

---

## 6. Perubahan data & sim yang dibutuhkan

`RECIPES` sekarang `machine -> {input: output}` (`1→1`). Usul skema:

```gdscript
const ITEMS := {
    "moon_potion": {"name": "Moon Potion", "color": Color("7b5cff"), "kind": "potion"},
    "moon_glass": {"name": "Moon Glass", "color": Color("bfe7ff"), "kind": "material"},
    "moon_dew": {"name": "Moon Dew", "color": Color("8fd3ff"), "kind": "liquid"},
    "petal_residue": {"name": "Petal Residue", "color": Color("b68ad9"), "kind": "solid"},
}

const RECIPES := {
    "starlight_tonic": {
        "machine": "alchemy_table",
        "in": {"moon_potion": 1, "moon_glass": 1},
        "out": {"starlight_tonic": 1},
        "time": 4.0, "tier": 2, "tags": ["potion"],
    },
    "moon_dew": {
        "machine": "grand_alembic",
        "in": {"moon_potion": 1, "spring_water": 2},
        "out": {"moon_dew": 2},
        "byproduct": {"petal_residue": 1},
        "time": 6.0, "tier": 4, "tags": ["liquid"],
    },
    "honeyed_tonic": {   # alternate
        "machine": "alchemy_table",
        "in": {"moon_potion": 2, "honey": 1},
        "out": {"starlight_tonic": 2},
        "time": 6.0, "tier": 2, "tags": ["potion", "alternate"],
        "replaces": "starlight_tonic",
    },
}
```

Perubahan sim minimal:
- **Buffer multi-input** per mesin: `in_items: Dictionary` (kapasitas total, misal 4). `accept()`
  menambah item jika masih ada resep mesin itu yang bisa cocok. Saat cukup, masukkan ke proses.
- **Waktu dari resep**, bukan dari `MACHINES[machine].time`.
- **Output ganda/by-product:** output utama di `output`; by-product di `byproduct_out`. Opsi termudah
  (disarankan untuk MVP): by-product langsung masuk stash (`totals`) saat resep selesai; nanti bisa
  diupgrade jadi port output kedua. Catat keputusan ini sebelum implementasi.
- **Alternate:** mesin menerima resep apa pun yang `in`-nya terpenuhi; urutan pengecekan
  default-dulu. Simpan pilihan resep per mesin kalau pemain mau memaksa (recipe picker M4).
- **Test:** perluas `tests/test_factory.gd` atau tambah `tests/test_recipes.gd`:
  `2→1` (Starlight), by-product + recycle (Moon Dew → Petal Recycle), alternate tidak mengganggu
  resep default, save/load mesin dengan buffer.
- **Tidak perlu** power grid, liquid network, atau belt throughput.

---

## 7. Rekomendasi MVP & pertanyaan

**Urutan MVP yang disarankan:**
1. Skema `RECIPES` baru + buffer multi-input + by-product + alternate + test.
2. T0–T2: Moon Potion, Sweet Elixir, Moon Glass, Glass Lens, Plank, Timber Frame, Starlight Tonic,
   Faerie Cordial (+ 1 alternate: Candied Elixir atau Sun-Baked Lens).
3. Resource dunia: Quartz (crystal cliff), Glowcap (forest), Spring Water (pond), Clay (tepian),
   Honey (meadow) + node gatherer untuk masing-masing.
4. Mesin visual: Kiln, Carpenter's Bench, Alchemy Table (3 GLB, pakai pipeline `make_machines.py`).
5. T3–T5: Cloud Thread/Cloth, Moon Silk, Grand Alembic + Moon Dew loop, Enchanting Altar,
   Moon Gate phases.
6. Quest board: update komisi Odile/Wren/Juniper + fase Moon Gate.

**Pertanyaan yang perlu diputuskan:**
1. Ikuti nama/tier mesin dari `ROADMAP.md` (Kiln, Carpenter's Bench, Spinning Wheel, Loom, Grand
   Alembic, Enchanting Altar) — atau dokumen ROADMAP perlu disinkronkan dulu?
2. By-product MVP: langsung masuk stash, atau tunggu port output kedua?
3. Rasio potion dasar: tetap `1 Moonpetal → 1 Moon Potion` (kompatibel test sekarang) atau ubah
   ke `2→1` seperti di `BRAINSTORM_RECIPE.md`?
4. Pakai Honey/Cloudcotton/Aether Mote sejak MVP, atau tunda ke T2–T3?
5. Apakah `Moon Gate Key` akan memakai 4 input (butuh Enchanting Altar dengan buffer ≥4) di MVP
   nanti, atau disederhanakan jadi 2–3 input dulu?
