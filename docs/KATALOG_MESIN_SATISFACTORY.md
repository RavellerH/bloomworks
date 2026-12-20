# Katalog Mesin — Semua Building Satisfactory → Versi Bloomworks

> **Tujuan:** memetakan **setiap building Satisfactory** (Special, Production, Power, Logistics,
> Transportation, Organization, Architecture) menjadi versi Bloomworks yang cozy, tanpa power grid,
> build/dekor bebas, dan craft butuh resource.
>
> **Sumber daftar building:** Satisfactory Wiki `Buildings` + template `BuildingNav` (diakses 20 Des 2026).
> **Dokumen terkait:** `docs/ROADMAP.md` (katalog & milestone), `docs/RESEARCH_RECIPE_TREES_SATISFACTORY.md`
> (pohon resep), `docs/BRAINSTORM_RECIPE.md` (skema resep), `docs/MASTER_PLAN.md` (aturan desain).

---

## 0. Aturan adaptasi

1. **Semua building dipetakan.** Tiap building Satisfactory punya versi Bloomworks atau pengganti
   yang setara fungsi/rasanya. Tidak ada yang hilang begitu saja.
2. **Sihir, bukan listrik.** Tidak ada power grid, bahan bakar, tegangan, atau kabel daya.
   Mesin selalu jalan. Building kategori Power dipetakan jadi **dekorasi/ambience** (gratis dibangun)
   plus mekanik `Starshard` (overclock) dan `Golden Sprout` (dobel output) yang sudah direncanakan.
   ROADMAP 2.4.
3. **Tingkat arity naik pelan-pelan:** `1→1` (T0–T2) → `2→1` (T2–T3) → `4→1` (T5) → cairan/by-product (T4–T5).
4. **Build & kustomisasi gratis.** Semua struktur, perabot, lampu, dan dekorasi gratis dibangun.
   Yang berbayar resource hanya mesin produksi/logistik, potion, bahan quest, dan proyek.
5. **Nama mengikuti `docs/ROADMAP.md`** bila sudah ada; nama baru di sini melengkapi yang belum.
6. **Tier Bloomworks 0–6** (Grimoire), dipetakan dari Tier Satisfactory 0–9.

### Peta tier

| Satisfactory | Bloomworks | Isi |
|---|---|---|
| Tier 0 (Onboarding) | **T0 First Sprout** | Cauldron, gatherer, ribbon Mk1, chest |
| Tier 1–2 | **T1 Warm Hearth** | Kiln, crystal, lift, splitter/merger, riset |
| Tier 3–4 | **T2 Buzzing Workshop** | Alchemy Table, Bench, Spinning Wheel, ribbon Mk2 |
| Tier 4–5 | **T3 Moonlit Craft** | Loom, Dye Vat, Ember Hearth, brook channels, sorter |
| Tier 5–6 | **T4 Alembic** | Grand Alembic, Jarring Table, sap/well, ribbon Mk3 |
| Tier 6–7 | **T5 Skyward** | Enchanting Altar, Whisking Basin, breeze chute, familiars |
| Tier 8–9 / endgame | **T6 Cloud Ferry & Astral** | Comet Carousel, Aether Sieve, Mirror, Cloud Ferry, ribbon Mk4–6 |

---

## 1. Special

| Satisfactory | Versi Bloomworks | Tier | Fungsi cozy |
|---|---|---:|---|
| The HUB | **Hearthstone** | 0 | Inti rumah: respawn, stash anchor, ringkasan pagi, titik awal build. Sudah ada sebagai base camp. |
| MAM | **Research Bench** | 1 | Belanjakan temuan/relic untuk alternate recipe & set dekor. Menggantikan MAM tanpa grind. |
| Space Elevator | **Moon Gate** | 4+ | Proyek multi-fase (di Guild Hall / padang tinggi) yang mempertemukan semua pohon resep. |
| AWESOME Sink | **Wishing Well** | 1 | Buang kelebihan produksi → **Stardust** (komisi/poin) + peluang trinket kosmetik. Cozy sink, bukan skor. |
| AWESOME Shop | **Peddler's Cart** | 1 | Tukar Stardust/koin dengan resep, dye, dekor di pasar kota. |
| Blueprint Designer | **Blueprint Table** | 5 | Simpan cetakan denah (footprint mesin/struktur) lalu cap sekali klik. Mesin tetap bayar resource. |
| Crafting Bench | **Workbench** | 0 | Craft tangan awal: komponen dasar, alat, perkakas. |
| Equipment Workshop | **Mortar & Pestle** | 0 | Craft tangan ramuan/peralatan: salep, tonik, bola jamu (sebelum diotomatiskan). |
| SPWN | **Waystone** | 1 | Batu penanda muncul; mulai dari Hearthstone, bisa ditanam ulang di eksplorasi. |

---

## 2. Production

### 2.1 Extractors (Satisfactory: Miner, Water/Oil Extractor, Resource Well)

| Satisfactory | Versi Bloomworks | Tier | Mengambil dari → menghasilkan |
|---|---|---:|---|
| Miner Mk.1 | **Sprout Gatherer** ✅ | 0 | Patch tanaman/kayu/batu |
| Miner Mk.2 | **Bountiful Gatherer Mk2** | 4 | Versi cepat (+50% laju) |
| Miner Mk.3 | **Abundant Gatherer Mk3** | 6 | Versi tercepat (+100% laju) |
| Water Extractor | **Dew Collector** | 3 | Kolam → Spring Water (cairan) |
| Oil Extractor | **Sap Tapper** | 4 | Pohon resin/amber → Tree Sap (cairan) |
| Resource Well Pressurizer | **Wellspring Waker** | 4 | Membangunkan mata air (ring 3 node Spring Water) |
| Resource Well Extractor | **Spring Syphon** | 4 | Satelit di ring Wellspring → Spring Water |
| (Bloomworks-only) | **Crystal Chipper / Facet Chipper Mk2 / Prism Chipper Mk3** | 1 / 4 / 6 | Crystal beds → Sugar Crystal, Quartz |
| (Bloomworks-only) | **Cloud Spinner** | 2 | Cloud banks → Cloudcotton |
| (Bloomworks-only) | **Beehive** | 2 | Flower meadows → Honey |
| (Bloomworks-only) | **Mushroom Ring** | 3 | Shady forest → Glowcap |

### 2.2 Smelters (Satisfactory: Smelter, Foundry)

| Satisfactory | Versi Bloomworks | Tier | Arity | Catatan |
|---|---|---:|---|---|
| Smelter | **Bubbling Cauldron** ✅ (T0) / **Kiln** (T1) | 0–1 | `1→1` | Cauldron = alkemi basah; Kiln = kaca, batu bata, keramik. |
| Foundry | **Ember Hearth** | 3 | `2→1` (atau `2→2`) | Tungku bara kecil untuk paduan: Quartz + Stone → Moon Glass/bahan keras; bijih + arang-kristal → Starmetal. |

### 2.3 Manufacturers (Constructor → Assembler → Manufacturer → khusus)

| Satisfactory | Versi Bloomworks | Tier | Arity | Catatan |
|---|---|---:|---|---|
| Constructor | **Kiln / Spinning Wheel / Carpenter's Bench** (keluarga `1→1`) | 1–2 | `1→1` | Satu peran Constructor dipecah per kepribadian mesin. |
| Assembler | **Alchemy Table** (T2), **Carpenter's Bench** (T2), **Loom** (T3) | 2–3 | `2→1` | Alchemy Table = potion/charms; Bench = kayu/furnitur; Loom = kain. |
| Manufacturer | **Enchanting Altar** | 5 | `4→1` | Barang akhir + assembly station proyek besar. |
| Packager | **Jarring Table** | 4 | `2→1` | Mengisi/mengosongkan **Glass Jar** dengan cairan → botol/rasion siap kirim (cozy canning). |
| Refinery | **Grand Alembic** | 4 | `2→1` + by-product | Input padat + cairan → 2 output. Loop `Moon Dew + Petal Residue`. |
| Blender | **Whisking Basin** | 5 | `3–4→1` | Mangkuk raksasa dengan pengocok putar: campur 2 cairan + 1–2 padat (mis. Aether Foam). |
| Particle Accelerator | **Comet Carousel** | 6 | `2–3→1` | Orrery kuningan berputar: kompresi/penempaan bintang (Starmetal, Celestial Ingot). |
| Quantum Encoder | **Aether Sieve** | 6 | `4→1` + residue | Ayakan aether: 3 padat + 1 gas → hasil + residu (Void Dew). |
| Converter | **Transmutation Mirror** | 6 | `1–2→1` | Cermin transmutasi: tukar satu bahan jadi bahan lain dengan katalis (resep terbatas). |

---

## 3. Power → dihapus, jadi dekorasi & ambience

Tidak ada power grid. Semua bangunan di bawah **gratis dibangun** dan murni kosmetik/ambience
(kecuali disebut lain). Overclock/dobel output tetap lewat Starshard & Golden Sprout.

| Satisfactory | Versi Bloomworks (dekor) | Tier | Rasa |
|---|---|---:|---|
| Biomass Burner | **Garden Brazier** | 0 | Panci api unggun kebun; nyala hangat saat senja. |
| Coal-Powered Generator | **Copper Kettle Stove** | 1 | Kompor ketel tembaga; bersiul tiap jam. |
| Fuel-Powered Generator | **Aromatherapy Lamp** | 3 | Lampu lavender yang mengepul aroma. |
| Geothermal Generator | **Hot Spring Pool** | 4 | Kolam air panas (self-care, screenshot). |
| Nuclear Power Plant | **Luminous Moonwell** | 5 | Air mancur bercahaya (versi dekor Moonwell Fountain). |
| Alien Power Augmenter | **Starshard Shrine** | 5 | Alas display Starshard; penguat visual mesin di dekatnya. |
| Power Pole | **Lantern Post** | 1 | Tiang lentera kayu. |
| Wall Outlet | **Wall Sconce** | 1 | Lampu dinding. |
| Power Tower | **Maypole** | 3 | Tiang pita festival. |
| Power Line | **String Lights** | 1 | Rentetan lampu tali antar tiang. |
| Power Switch | **String-Light Switch** | 1 | Saklar lampu tali (nyala/mati, kosmetik). |
| Priority Power Switch | **Mood Dimmer** | 2 | Lampu dua tingkat terang/redup. |
| Power Storage | **Glowjar Rack** | 2 | Rak toples bercahaya; makin terang saat malam. |

---

## 4. Logistics

### 4.1 Conveyors

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Conveyor Belt Mk.1 | **Floating Ribbon Mk1** ✅ | 0 | Pita melayang |
| Conveyor Belt Mk.2 | **Humming Ribbon Mk2** | 2 | Lebih cepat |
| Conveyor Belt Mk.3 | **Glimmer Ribbon Mk3** | 4 | Lebih cepat |
| Conveyor Belt Mk.4 | **Zephyr Ribbon Mk4** | 6 | Lebih cepat |
| Conveyor Belt Mk.5 | **Gale Ribbon Mk5** | 6 | Pasca-fase Moon Gate 2 |
| Conveyor Belt Mk.6 | **Tempest Ribbon Mk6** | 6 | Pasca-Moon Gate selesai |
| Conveyor Lift | **Ribbon Lift** | 1 | Naik/turun antar lantai |
| Conveyor Pole | **Ribbon Post** | 0 | Tiang pita bercabang |
| Conveyor Pole (Stackable) | **Stacked Ribbon Post** | 1 | Tiang bertumpuk |
| Conveyor Pole (Wall Mount) | **Wall Peg** | 1 | Pasak dinding |
| Conveyor Pole (Ceiling Mount) | **Ceiling Hook** | 1 | Kait langit-langit |
| Conveyor Pole (Wall Hole) | **Ribbon Wall Hole** | 1 | Lubang pita di dinding |
| Conveyor Pole (Floor Hole) | **Ribbon Floor Hole** | 1 | Lubang pita di lantai |
| Conveyor Throughput Monitor | **Counting Chime** | 2 | Lonceng kecil berdenting tiap item; tampilkan laju tanpa spreadsheet |

### 4.2 Pipelines → aliran brook

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Pipeline Mk.1 | **Brook Channel** | 3 | Selokan batu kecil berair (cairan) |
| Pipeline Mk.2 | **Rushing Channel** | 5 | Aliran lebih deras |
| Pipeline Support | **Channel Support** | 3 | Penyangga batu |
| Support (Stackable) | **Stacked Channel Support** | 3 | Bertumpuk |
| Support (Wall Support) | **Wall Spout** | 3 | Pancuran dinding |
| Support (Wall Hole) | **Channel Wall Hole** | 3 | Lubang saluran dinding |
| Support (Floor Hole) | **Channel Floor Hole** | 3 | Lubang saluran lantai |
| Pipeline Junction | **Channel Cross** | 3 | Persimpangan 4 arah |
| Pipeline T-Junction | **Channel Fork** | 3 | Percabangan 3 arah |
| Pipeline Pump Mk.1 | **Water Wheel** | 3 | Kincir air pendorong |
| Pipeline Pump Mk.2 | **Twin Water Wheel** | 5 | Kincir ganda |
| Valve | **Sluice Gate** | 4 | Gerbang air (buka/tutup aliran) |

### 4.3 Sorting

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Conveyor Merger | **Ribbon Merger** | 1 | 3 → 1 |
| Priority Merger | **Courteous Merger** | 3 | Utamakan jalur A; isi jalur B saat A lowong |
| Conveyor Splitter | **Ribbon Splitter** ✅ | 1 | 1 → 3 bergiliran |
| Smart Splitter | **Charmed Sorter** | 3 | Filter per item + overflow |
| Programmable Splitter | **Enchanted Sorter** | 5 | Beberapa aturan filter per lengan |

---

## 5. Transportation

### 5.1 Kendaraan & pos (Satisfactory: vehicles, truck/drone stations)

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Factory Cart | **Handcart** | 0 | Kereta dorong pribadi 4 slot di Hearthstone |
| Tractor | **Meadow Tractor** | 2 | Traktor kebun mini, tunggangan santai |
| Truck | **Peddler's Wagon** | 3 | Gerobak barang rute antar pos |
| Cyber Wagon | **Enchanted Wagon** | 5 | Gerobak jalan sendiri sepanjang jalur |
| Explorer | **Broom** (sudah ada) + **Star Broom** | 0 / 3 | Eksplorasi sudah lewat sapu terbang; Star Broom = upgrade cepat + lentera |
| Truck Station | **Wagon Stop** | 3 | Pos muat/bongkar darat |
| Fluid Truck Station | **Watering Stop** | 4 | Pos muat cairan |
| Drone Port | **Familiar Perch** | 5 | Pos hinggap burung/kucing |
| Drone | **Familiar Courier** | 5 | Familiar terbang antar perch |

### 5.2 Railway → Cloud Ferry (transportasi antar pulau)

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Electric Locomotive | **Cloud Tug** | 6 | Tug awan penarik gondola |
| Freight Car | **Cloud Gondola** | 6 | Gondola kargo |
| Train Station | **Cloud Ferry Dock** | 6 | Dermaga utama (sudah direncanakan) |
| Freight Platform | **Cargo Landing** | 6 | Muat/bongkar barang |
| Fluid Freight Platform | **Nectar Landing** | 6 | Muat/bongkar cairan |
| Empty Platform | **Skyview Deck** | 6 | Dek pandang beratap (dekor + dudukan) |
| Railway | **Skyway** | 6 | Jalur awan antar dermaga |
| Railroad Switch Control | **Skyway Switch** | 6 | Pemilih jalur |
| Buffer Stop | **Cloud Bumper** | 6 | Bumper awan empuk |
| Train Signal (Block) | **Firefly Beacon** | 6 | Sinyal kunang-kunang |
| Train Signal (Path) | **Star Beacon** | 6 | Sinyal bintang |

### 5.3 Hypertubes → Breeze Chute

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Hypertube | **Breeze Chute** | 5 | Seluncur angin cepat antar titik |
| Hypertube Entrance | **Breeze Mouth** | 5 | Mulut seluncur |
| Hypertube Support | **Breeze Stand** | 5 | Penyangga |
| Support (Stackable/Wall/Floor Holes) | **Tall Breeze Stand / Wall Breeze Hook / Breeze Wall Ring / Breeze Floor Hatch** | 5 | Varian penyangga |
| Hypertube Junction / Branch | **Breeze Fork** | 5 | Percabangan angin |

### 5.4 Pioneer transport

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Jump Pad | **Springy Toadstool** | 2 | Jamur pantul lucu |
| U-Jelly Landing Pad | **Pillow Moss** | 2 | Bantal lumut empuk (tanpa fall damage) |
| Personnel Elevator | **Pulley Basket** | 3 | Keranjang katrol untuk pemain |
| Portal (Main) | **Moon Gate** | 4+ | Gerbang utama proyek |
| Portal (Satellite) | **Moon Arch** | 5 | Lengkungan pasangan menuju Moon Gate/Waystone |
| SPWN | **Waystone** | 1 | (sama dengan Special) titik respawn/teleport |

---

## 6. Organization

| Satisfactory | Versi Bloomworks | Tier | Catatan |
|---|---|---:|---|
| Lights | **Lantern Set**: Paper Lantern (T0), Hanging Lamp (T1), Moon Globe Lamp (T2), Flower Fairy Lights (T3) | 0–3 | Semua lampu dekor, gratis |
| Signs | **Chalkboard Sign** | 0 | Papan tulis kapur: ikon + label pendek |
| Crate | **Picnic Crate** | 0 | Peti temuan; skin chest |
| Personal Storage Box | **Satchel Locker** | 0 | 8 slot awal |
| Personal Storage Box (Medical) | **Herbal Tin** | 0 | Kotak salep/obat; label hijau |
| Personal Storage Box (Hazard) | **Hazard Chest** | 1 | Kotak kristal/panas; label peringatan lucu |
| Basic Shelf Unit | **Open Shelf** | 0 | Rak pajangan terbuka |
| Storage Container | **Witch's Chest** ✅ | 0 | 24 slot |
| Storage Container (Industrial) | **Big Trunk** | 2 | 48 slot |
| Dimensional Depot Uploader | **Bottomless Basket** | 5 | Unggah kelebihan dari peti tertaut ke stash |
| Fluid Buffer | **Rain Barrel** | 3 | Buffer cairan kecil |
| Fluid Buffer (Industrial) | **Cistern** | 4 | Buffer cairan besar |
| Lookout Tower | **Stargazer Tower** | 2 | Menara pandang; membuka node/POI sekitar di peta |
| Radar Tower | **Scrying Tower** | 4 | Bola kristal di tiang; memindai resource/peti sekitar ke minimap |

---

## 7. Architecture → struktur gratis

Semua dipetakan ke set build piece gratis (lihat ROADMAP 2.6).

| Satisfactory | Versi Bloomworks |
|---|---|
| Foundations (+ ramps, inverted ramps, quarter-pipes, half) | **Cottage Platform Set**: 4×4, 4×2, ramp, corner ramp, inverted ramp, quarter-pipe, half — kayu/batu/bata |
| Walls (+ ramp, inverted ramp, tilted, windows, doors, conveyor walls) | **Wall Set**: polos, jendela, pintu, lengkung, setengah tinggi, ramp wall, inverted ramp wall, tilted wall, **Ribbon Wall Opening** |
| Frame Structures | **Timber Lattice** (rangka dekor) |
| Roofs | **Roof Set**: miring, datar, sudut, ridge — jerami/sirap/slate |
| Beams | **Beam Set**: bulat, kotak, ukir |
| Pillars | **Pillar Set**: bulat, kotak, ukir |
| Walkways | **Walkway Set**: lurus, sudut, T-junction |
| Railings | **Railing Set**: kayu, besi tempa, pagar tanaman |
| Stairs | **Stair Set**: lurus, L-turn, spiral |
| Ladders | **Ladder**: kayu/kuningan |
| Large Fan / Vent | **Breeze Wheel** (T2, dekor: kincir angin kecil berputar sihir) |
| Doors / Windows / Lighting | sudah ada di ROADMAP 2.6 |

---

## 8. Urutan tier Bloomworks (ringkasan implementasi)

| Tier | Processing | Gathering | Logistics | Storage/Special/Transport | Org/Dekor |
|---|---|---|---|---|---|
| **T0** | Bubbling Cauldron ✅ | Sprout Gatherer ✅ | Floating Ribbon Mk1 ✅, Ribbon Post | Witch's Chest ✅, Satchel Locker, Open Shelf, Hearthstone, Workbench, Mortar & Pestle, Handcart | Paper Lantern, Chalkboard Sign, Picnic Crate, Garden Brazier |
| **T1** | Kiln | Crystal Chipper | Ribbon Lift, Ribbon Merger, Ribbon Splitter ✅, Ribbon Post varian, String Lights + Switch | Hazard Chest, Research Bench, Waystone, Wishing Well, Peddler's Cart | Lantern Post, Wall Sconce, Hanging Lamp, Copper Kettle Stove |
| **T2** | Alchemy Table ✅, Carpenter's Bench, Spinning Wheel | Cloud Spinner, Beehive | Humming Ribbon Mk2, Counting Chime | Big Trunk | Springy Toadstool, Pillow Moss, Meadow Tractor, Stargazer Tower, Moon Globe Lamp, Glowjar Rack, Mood Dimmer, Breeze Wheel |
| **T3** | Loom, Dye Vat, Ember Hearth | Dew Collector, Mushroom Ring | Charmed Sorter, Courteous Merger, Brook Channel, Water Wheel + support/junction | Rain Barrel, Peddler's Wagon, Wagon Stop, Pulley Basket, Star Broom | Maypole, Aromatherapy Lamp, Flower Fairy Lights |
| **T4** | Grand Alembic, Jarring Table | Sap Tapper, Wellspring Waker, Spring Syphon, Bountiful Gatherer Mk2, Facet Chipper Mk2 | Glimmer Ribbon Mk3, Sluice Gate | Cistern, Watering Stop, Scrying Tower, Hot Spring Pool | — |
| **T5** | Enchanting Altar, Whisking Basin | — | Enchanted Sorter, Rushing Channel, Twin Water Wheel, Breeze Chute family (5 varian) | Bottomless Basket, Familiar Perch + Courier, Moon Arch, Blueprint Table | Starshard Shrine, Luminous Moonwell |
| **T6** | Comet Carousel, Aether Sieve, Transmutation Mirror | Abundant Gatherer Mk3, Prism Chipper Mk3 | Zephyr Mk4 / Gale Mk5 / Tempest Mk6 | Cloud Ferry (Tug, Gondola, Dock, Cargo/Nectar Landing, Skyview Deck, Skyway, Switch, Bumper, 2 Beacon) | Moon Gate selesai |

---

## 9. Dampak ke data & sim (belum diimplementasikan)

Usulan perubahan minimal di `scripts/factory/factory_sim.gd`:

```gdscript
const CATEGORIES := ["gathering", "logistics", "processing", "storage", "special", "transport"]

const MACHINES := {
    # bentuk ringkas
    "kiln": {"name": "Kiln", "category": "processing", "cost": {...}, "color": Color(...), "arity": 1, "role": "1to1"},
    "alchemy_table": {"name": "Alchemy Table", "category": "processing", "cost": {...}, "color": Color(...), "arity": 2},
    "chest": {"name": "Witch's Chest", "category": "storage", "cost": {...}, "slots": 24},
}
```

- **Tidak perlu** field power/fuel.
- Mesin `special` (Hearthstone, Research Bench, Wishing Well, Peddler's Cart, Blueprint Table,
  Moon Gate, Waystone) lebih dulu berupa prop/bangunan atau data saja; jangan paksa masuk
  loop produksi sebelum mekaniknya ada.
- `transport` (Cloud Ferry, Familiar Perch/Courier, Wagon Stop, Breeze Chute) masuk setelah
  logistik dasar & multi-pulau siap (M7–M8).
- **Dekorasi & arsitektur** tetap di `scripts/build/build_system.gd` (gratis), bukan di `MACHINES`.
- **Urutan implementasi aman (tidak merusak test):**
  1. Schema multi-input + by-product + alternate (lihat `BRAINSTORM_RECIPE.md`).
  2. Mesin processing inti T0–T2: Kiln, Carpenter's Bench, Spinning Wheel, Alchemy Table (2→1).
  3. Logistik T1–T2: Ribbon Lift, Merger, Splitter (sim sudah punya splitter; tambah merger), Big Trunk.
  4. Gathering + resource: Quartz, Glowcap, Spring Water, Clay, Honey, Cloudcotton.
  5. T3–T4: Loom, Ember Hearth, Dye Vat, Grand Alembic, Jarring Table + by-product loop.
  6. T5–T6: Enchanting Altar, Whisking Basin, Comet Carousel, Aether Sieve, Transmutation Mirror,
     Cloud Ferry (paling akhir, setelah peta multi-pulau).

---

## 10. Cek cakupan building Satisfactory

- **Special:** HUB ✅, MAM ✅, Space Elevator ✅, AWESOME Sink ✅, AWESOME Shop ✅, Blueprint Designer ✅,
  Crafting Bench ✅, Equipment Workshop ✅, SPWN ✅.
- **Production:** Miner Mk1/2/3 ✅, Water Extractor ✅, Oil Extractor ✅, Resource Well Pressurizer ✅
  (+ Extractor) ✅, Smelter ✅, Foundry ✅, Constructor ✅, Assembler ✅, Manufacturer ✅, Packager ✅,
  Refinery ✅, Blender ✅, Particle Accelerator ✅, Quantum Encoder ✅, Converter ✅.
- **Power:** 6 generator ✅, 7 grid (poles, outlets, tower, line, switch, priority switch, storage) ✅ → dekor.
- **Logistics:** belts Mk1–6 ✅, lift ✅, poles + 5 varian ✅, throughput monitor ✅, pipelines Mk1–2 ✅,
  supports + varian ✅, junction/T ✅, pumps ✅, valve ✅, merger/priority merger ✅, splitter/smart/programmable ✅.
- **Transportation:** Tractor/Truck/Cyber Wagon/Explorer/Factory Cart ✅, Truck Station/Fluid ✅,
  Drone Port/Drone ✅, lokomotif/freight car/station/platform/freight platform/fluid platform/empty platform ✅,
  railway/switch control/buffer stop ✅, signals block/path ✅, hypertube + entrance + supports + junction ✅,
  jump pad/U-Jelly/personnel elevator/portal main/satellite ✅.
- **Organization:** Lights ✅, Signs ✅, Crate ✅, Personal Storage Box (+Medical/Hazard) ✅, Basic Shelf Unit ✅,
  Storage Container (+Industrial) ✅, Dimensional Depot Uploader ✅, Fluid Buffer (+Industrial) ✅,
  Lookout Tower ✅, Radar Tower ✅.
- **Architecture:** Foundations + ramps + inverted + quarter-pipe + half ✅, walls + varian + windows/doors/
  conveyor ✅, frames ✅, roofs ✅, beams ✅, pillars ✅, walkways ✅, railings ✅, stairs ✅, ladders ✅, large fan ✅.

**Status implementasi kode (20 Des 2026):** dokumen ini tetap katalog desain; sebagian sudah masuk
`scripts/factory/factory_sim.gd`, `factory_view.gd`, `main.gd`, `tests/test_factory.gd`.

- **Schema resep:** multi-input + buffer (`in_items`), output count, `byproduct` (masuk stash),
  resep alternate (urutan default dulu), save v2 + migrasi v1.
- **Mesin di `MACHINES`:** Sprout Gatherer, Bountiful Gatherer Mk2, Abundant Gatherer Mk3,
  Crystal Chipper, Dew Collector, Cloud Spinner, Beehive, Mushroom Ring; Floating Ribbon Mk1,
  Humming Mk2, Glimmer Mk3, Zephyr Mk4, Gale Mk5, Tempest Mk6, Ribbon Splitter, Ribbon Merger;
  Bubbling Cauldron, Kiln, Spinning Wheel, Carpenter's Bench, Alchemy Table, Ember Hearth, Loom,
  Dye Vat, Grand Alembic, Jarring Table, Whisking Basin, Comet Carousel, Aether Sieve,
  Transmutation Mirror, Enchanting Altar; Witch's Chest, Big Trunk, Rain Barrel, Cistern
  (dua terakhir khusus item `liquid`).
- **Item & node baru:** quartz, glowcap, spring_water, clay, honey, cloudcotton, aether_mote;
  bahan antara/potion lengkap untuk semua resep di atas.
- **Visual:** GLB lama dipakai bila ada; mesin baru memakai fallback prosedural `Palette`
  di `factory_view.gd` (belum dibuat GLB Blender).
- **Belum di kode (masih desain):** Ribbon Lift (butuh grid vertikal), Counting Chime/Charmed &
  Enchanted Sorter/Courteous Merger (butuh UI konfigurasi filter), channel/pipa cairan & pompa,
  Sap Tapper/Wellspring Waker/Spring Syphon, storage dekor (Satchel Locker/Open Shelf/Bottomless
  Basket), special (Hearthstone/Research Bench/Wishing Well/Peddler's Cart/Blueprint Table/
  Waystone/Moon Gate), transport (Breeze Chute, Cloud Ferry, wagon, familiar), power→dekor,
  resep discovery/katalis/kualitas, dan tier unlock via Grimoire.
