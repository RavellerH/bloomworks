# Brainstorm Resep — Bloomworks

> Catatan ide (belum final). Acuan: `docs/MASTER_PLAN.md`, `docs/RESEARCH_ASSET_DAN_KONTEN.md`,
> `scripts/factory/factory_sim.gd` (saat ini 8 item, 4 resep 1→1 di Cauldron & Alchemy Table).
>
> **Riset lanjutan (Satisfactory):** lihat `docs/RESEARCH_RECIPE_TREES_SATISFACTORY.md`.
> Di sana nama mesin & tier mengikuti `docs/ROADMAP.md` (Kiln, Carpenter's Bench, Spinning Wheel,
> Loom, Grand Alembic, Enchanting Altar), menggantikan usulan Mortar / Ember Kiln / Cloud Loom
> dan pembagian tier di dokumen ini.

## 1. Prinsip desain resep

1. **Cozy dulu, bukan spreadsheet.** Rantai pendek-pendek (2–4 langkah) tapi banyak cabang samping,
   supaya pemain bisa bikin "pabrik kecil yang lucu" tanpa butuh kalkulator.
2. **Build = bebas, Craft = ber-resource.** Resep tidak pernah mengunci bangunan/dekor; resep
   menghasilkan barang konsumsi, komponen mesin, dan bahan quest/ritual.
3. **Semua bahan harus renewable.** Node dasar (tanaman, bijih, air, gas) bisa di-gather manual
   atau diotomatiskan lewat mesin pengumpul.
4. **Mesin = karakter.** Setiap mesin punya kepribadian sendiri (Cauldron = menggodok,
   Kiln = memanggang, Loom = menenun, Alembic = menyuling) supaya menambah mesin terasa
   menambah mainan, bukan menambah tabel.
5. **Satu bahan, banyak kegunaan; banyak bahan, satu hasil.** Bikin pemain mikir "Moonpetal
   dipakai untuk 4 resep berbeda" dan "Starlight Tonic butuh 2 jalur rantai".
6. **Resep = cara bercerita.** Quest NPC dan proyek kota minta item hasil resep tertentu, jadi
   resep baru ikut membuka cerita warga.

## 2. Skema data yang disarankan (sebelum isi resep)

`RECIPES` sekarang `machine -> {input: output}` (1→1). Untuk kedalaman, ubah ke definisi resep:

```gdscript
const ITEMS := {
    "moon_potion": {"name": "Moon Potion", "color": Color("7b5cff"), "kind": "potion", "tags": ["drink"]},
    "water": {"name": "Spring Water", "color": Color("8fd3ff"), "kind": "liquid", "tags": ["fluid"]},
    ...
}

const RECIPES := {
    "moon_potion": {
        "machine": "cauldron",
        "in": {"moonpetal": 2},
        "out": {"moon_potion": 1},
        "time": 3.0,
        "tier": 0,
        "tags": ["potion"],
    },
    "starlight_tonic": {
        "machine": "alchemy_table",
        "in": {"moon_potion": 1, "quartz_dust": 1},
        "out": {"starlight_tonic": 1},
        "time": 4.0,
        "tier": 1,
        "byproduct": {"moon_dew": 1},      # opsional
    },
}
```

Yang perlu ditambah di sim kalau mau multi-input:
- Mesin punya buffer input (`in_items: Dictionary`) + output, bukan satu `input` string.
- Resep dicek dari kombinasi isi buffer (urutan tidak penting).
- `byproduct` butuh output kedua (slot output 2) atau langsung masuk `totals`.
- Item punya `kind` (`solid`, `liquid`, `gas`, `potion`, `material`) untuk aturan transport/UI.

## 3. Keluarga item (biar dunia terasa luas)

| Keluarga | Contoh item | Fungsi |
|---|---|---|
| Potion / minuman | Moon Potion, Sweet Elixir, Starlight Tonic, Faerie Cordial, Dew Tonic | konsumsi, quest, hadiah NPC |
| Herbal / organik | Moonpetal, Glowcap, Cloud Cotton, Hardwood | input rantai awal |
| Mineral | Stone, Clay, Sand, Copper, Iron, Quartz, Coal Shard | bahan mesin, kaca, logam |
| Liquid | Spring Water, Moon Dew, Syrup | campuran resep, transport pipa nanti |
| Gas / esensi | Aether Gas, Wind Essence | akhir tier sky/astral, puzzle portal |
| Komponen | Plank, Copper Ingot, Iron Frame, Glass Lens, Cloud Cloth, Ribbon Spool | setengah jadi untuk mesin & quest |

## 4. Usulan set resep per tier

### Tier 0 — Meadow (sudah ada, dirapikan)
| Resep | Mesin | Input | Output | Catatan |
|---|---|---|---|---|
| Moon Potion | Cauldron | Moonpetal ×2 | Moon Potion ×1 | tetap, tapi rasio 2:1 bikin petal selalu berharga |
| Sweet Elixir | Cauldron | Sugar Crystal ×2 | Sweet Elixir ×1 | tetap |
| Dew Tonic | Cauldron | Moonpetal ×1 + Spring Water ×1 | Dew Tonic ×1 | perkenal cairan pertama, buff/quest ringan |
| Glowcap Salve | Cauldron | Glowcap ×2 | Glowcap Salve ×1 | bahan samping, dipakai di resep lanjut |

### Tier 1 — Hills / Lake / Mine (ekspansi kecil, dampak besar)
| Resep | Mesin | Input | Output | Catatan |
|---|---|---|---|---|
| Starlight Tonic | Alchemy Table | Moon Potion ×1 + Quartz Dust ×1 | Starlight Tonic ×1 | naik dari 1→1 jadi 2 input |
| Faerie Cordial | Alchemy Table | Sweet Elixir ×1 + Glowcap ×1 | Faerie Cordial ×1 | pakai bahan forest |
| Quartz Dust | Mortar | Quartz ×1 | Quartz Dust ×2 | resep penghancur pertama |
| Copper Ingot | Ember Kiln | Copper Ore ×2 | Copper Ingot ×1 | dasar logam |
| Iron Frame | Ember Kiln | Iron Ore ×2 + Copper Ingot ×1 | Iron Frame ×1 | setengah jadi mesin tier 2 |
| Glass Lens | Ember Kiln | Sand ×2 | Glass Lens ×1 | bahan jendela mesin/observatory |
| Clay Brick | Ember Kiln | Clay ×2 | Clay Brick ×1 | bahan bangunan mesin (bukan blok rumah) |
| Paper | Mortar | Hardwood ×1 + Spring Water ×1 | Paper ×2 | bahan resep buku/quest |

### Tier 2 — Sky / Cloud (naik broom & eksplorasi)
| Resep | Mesin | Input | Output | Catatan |
|---|---|---|---|---|
| Cloud Cloth | Cloud Loom | Cloud Cotton ×2 | Cloud Cloth ×1 | kain untuk Wren/Odile |
| Moon Silk | Cloud Loom | Cloud Cloth ×1 + Moon Potion ×1 | Moon Silk ×1 | hadiah tailor, bahan komisi |
| Wind Charm | Enchanter | Cloud Cloth ×1 + Wind Essence ×1 | Wind Charm ×1 | bahan upgrade broom / puzzle |
| Aether Canister | Alembic | Aether Gas ×2 + Iron Frame ×1 | Aether Canister ×1 | gas tier akhir, buka sky island |
| Moon Glass | Ember Kiln | Sand ×2 + Moonpetal ×1 | Moon Glass ×1 | dekor/quest |

### Tier 3 — Astral (untuk cerita Moon Gate, jangan kebanyakan dulu)
| Resep | Mesin | Input | Output | Catatan |
|---|---|---|---|---|
| Astral Elixir | Enchanter | Starlight Tonic ×1 + Faerie Cordial ×1 | Astral Elixir ×1 | "resep mimpi" gabungan dua elixir |
| Star Fragment | Alembic | Aether Canister ×1 + Quartz Dust ×1 | Star Fragment ×1 | bahan puzzle gerbang |
| Gate Key | Enchanter | Star Fragment ×1 + Moon Glass ×1 + Wind Charm ×1 | Gate Key ×1 | payoff main quest |

## 5. Mekanik resep yang bikin seru (pilih 1–2 untuk MVP)

1. **Resep alternatif (efisien vs cepat).**
   Contoh: `Sweet Elixir` A = Sugar Crystal ×2 (Cauldron, cepat); B = Sugar Crystal ×1 + Moonpetal ×1
   (Alchemy Table, hasil 2). Pemain menyesuaikan dengan stok.
2. **By-product.** Cauldron `Moon Potion` menghasilkan `Moon Dew` sampingan; `Moon Dew + Moonpetal`
   jadi `Dew Tonic` (loop tertutup yang memuaskan).
3. **Katalis (tidak habis).** Misal `Stirring Rod` (1x craft) wajib ada di mesin untuk resep tier 2,
   tapi tidak dikonsumsi. Menambah item "tool" tanpa menggandakan konsumsi.
4. **Resep penemuan (discovery).** Pemain menaruh kombinasi bahan di Cauldron dan melihat hasilnya
   "terungkap" (log resep). Cocok dengan tema alkimia; resep gagal berubah jadi `Sludge` (bisa dibuang).
   Bisa dipakai untuk puzzle: kombinasi tepat membuka `Moonwell Water`.
5. **Kualitas / bintang.** Bahan segar (dari node, bukan storage lama) memberi +1 bintang.
   Ditunda dulu; butuh state umur item.
6. **Resep musiman / event.** Misal `Pumpkin Brew` saat festival. Murah secara data, bagus untuk live.
7. **Resep NPC.** Warga punya "resep rahasia" yang diberikan setelah friendship tinggi atau quest
   selesai (misal Odile memberi `Moon Silk`, Wren memberi `Wind Charm`).

## 6. Kaitan dengan quest & ekonomi

- Quest MVP sekarang minta: `sweet_elixir`, `moon_potion`, `stone`, `moonpetal`. Setelah resep baru masuk:
  - Odile: `Moon Silk` ×1 (butuh Cloud Loom + Moon Potion).
  - Wren: `Wind Charm` ×1 atau `Sweet Elixir` ×2.
  - Juniper: `Dew Tonic` ×2 (butuh Spring Water).
  - Vesper: `Iron Frame` ×4 untuk proyek jembatan/gerbang berikutnya.
- Toko/koin (kalau nanti ada): harga jual potion > harga bahan mentah, supaya craft selalu untung.
- Jangan jadikan item resep sebagai syarat build rumah — hanya mesin/factory/quest/puzzle.

## 7. Usulan MVP berikutnya (urutan pengerjaan)

1. Upgrade schema `RECIPES` ke multi-input + `kind` item + `byproduct` (opsional).
2. Tambah 3 resource dunia + node-nya: `water` (spring di lake), `clay` (tepian), `quartz` (crystal cliff/meadow barat).
3. Tambah 3 mesin: **Mortar** (grind), **Ember Kiln** (smelt/fire), **Cloud Loom** (weave) — 1 visual tiap mesin.
4. Tambah resep tier 0–1 (6–8 resep): Dew Tonic, Starlight Tonic (2 input), Faerie Cordial (2 input),
   Quartz Dust, Copper Ingot, Glass Lens, Clay Brick.
5. Tambah 2 mekanik kecil: by-product Moon Dew + 1 resep alternatif Sweet Elixir.
6. Test: update `tests/test_factory.gd` untuk multi-input, by-product, dan resep alternatif.

## 8. Pertanyaan untuk diputuskan

1. Rework resep lama (Starlight/Faerie jadi multi-input) atau simpan versi 1→1 sebagai versi cepat?
2. Mulai dari **potion-only** (resep minuman dulu, mesin sedikit) atau langsung campur **material**
   (ingot,glass,cloth)?
3. Discovery/resep rahasia masuk MVP atau nanti setelah schema stabil?
4. Mau by-product/alternatif di MVP atau tunda?
