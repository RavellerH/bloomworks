# Riset Aset & Konten — Bloomworks

> Dokumen riset/perencanaan untuk memperkaya aset 3D, konten, dan sistem.
> Melengkapi `MASTER_PLAN.md`. Status: draft riset, 20 December 2026.

## 0. Keputusan desain baru (dari arahan)

1. **Full customization tanpa requirement untuk membangun.**
   - Build rumah/struktur/dekor/furniture/fashion placement = **gratis, tanpa biaya material, tanpa unlock gate**.
   - Player bebas bereksperimen layout, warna, outfit, dan base kapan saja.
2. **Requirement hanya untuk Craft dan Pabrik.**
   - Resource dipakai untuk: resep crafting, produksi mesin, upgrade alat/pabrik, komisi/quest delivery, dan item konsumable.
   - Mesin/automation butuh biaya/komponen (progression Satisfactory-like), tapi penempatan bangunan visual tidak.
3. **Puzzle kustomisasi.**
   - Ada puzzle dunia yang solusinya adalah menyusun/mengkustom objek (bentuk, warna, urutan, simbol, material, aliran cairan/gas) untuk membuka jalur/hadiah.
4. **Open world lebih luas dari sekarang.**
   - Peta saat ini: 1 island heightmap 512x512 (`Island.SIZE = 512`) dengan meadow + town + hills.
   - Target: multi-zone / archipelago (tanah + sky/space), bisa dijelajah bebas dengan broom.

Implikasi ke sistem yang sudah ada:
- `scripts/build/build_system.gd` / `structures.gd`: pisahkan mode "creative build" (gratis) dari "factory/craft cost".
- `scripts/factory/factory_sim.gd`: biaya tetap untuk `build()` mesin/pabrik; resource gathering tetap relevan.
- UI perlu jelas: "Build = bebas", "Craft/Factory = butuh bahan".

## 1. Audit aset saat ini (baseline repo)

| Kategori | Aset saat ini | Catatan |
|---|---:|---|
| Karakter | 1 player VRM (`witch.vrm`) + 6 NPC VRM | Gaya belum 100% seragam |
| Aksesori | 1 witch hat + 5 NPC hats | Perlu set outfit modular besar |
| Animasi | 1 pack UAL (idle/walk/sit/jump/cast) | Cukup untuk dasar |
| Mesin | 6 GLB (gatherer/ribbon/splitter/cauldron/alchemy_table/chest) | Perlu banyak varian |
| Dunia | Terrain prosedural, sea, forest sederhana | Belum ada biome prop kaya |
| Bangunan | Piece prosedural (foundation/floor/wall/door/roof/stairs/block) | Belum ada furniture/dekor set |
| Item data | 8 item (moonpetal, sugar_crystal, wood, stone + 4 potion) | Terlalu sedikit untuk Satisfactory-like |

Target aset: naik dari prototype ke vertical slice yang "terasa penuh" tanpa melebihi budget (target 300-800 MB, hard limit 2 GB).

## 2. Riset kategori aset 3D yang perlu dibuat

### A. Karakter & kustomisasi (prioritas karena full customization)
**Tujuan:** player bisa mix-and-match tanpa gate.

Aset yang perlu:
- Body/base: 1 body player (sudah ada) + opsi bentuk rambut/wajah/skin tone.
- Rambut: 12-20 gaya (pendek, twin tail, braid, bob, long, ponytail).
- Outfit modular:
  - Top: 12
  - Bottom/skirt/pants: 12
  - Dress/robe (one-piece): 8
  - Outer/cape/coat: 8
  - Shoes: 8
  - Headwear: 10 (hat, ribbon, goggles, crown, headphones magic)
  - Aksesori: 12 (necklace, earrings, bag, belt, glasses)
- Broom: 6-10 model + trail VFX warna.
- Familiar (cosmetic): 4-6 (cat, owl, frog, spirit, fox).
- Animasi tambahan: sit chair, wave, photo pose, carry, gather, craft, sleep.

Pipeline disarankan:
- VRoid untuk body/pakaian dasar yang kompatibel skeleton.
- Blender untuk hat/cape/aksesori/broom/prop keras.
- Tint/pattern via shader/material (murah ukuran).

### B. Lingkungan & biome (untuk open world)
Set per biome (modular, reusable, low-poly):

| Biome | Prop wajib | Resource/node |
|---|---|---|
| Meadow (awal) | rumput tinggi, bunga, pohon bulat, batu kecil, pagar, signpost | Moonpetal, wood, stone, air |
| Forest | pohon besar, jamur, akar, log, semak, firefly spot | hardwood, glowcap, resin |
| Crystal cliff/mine | kristal cluster, ore vein, rail cart, lantern, cave entrance | copper, iron, crystal, gem |
| Lake/river coast | reed, lily, dermaga, jembatan, perahu kecil | water, clay, fish/algae (flavor) |
| Sky island | floating rock, cloud puff, wind ring, bridge, crystal spire | sky cotton, wind essence, aether shard |
| Astral/space | asteroid, low-gravity crystal, star debris, observatory parts | starmetal, void gas, starcore |

Target minimum per biome: 12-20 prop unik + 3-5 node resource + 1 landmark hero.

### C. Bangunan & arsitektur (build bebas)
Sistem snap sudah ada; perlu aset/variant visual:
- Struktur: wall variants, window/arch, door styles, roof trims, balcony, fence, gate, pillar, stairs spiral.
- Material set: wood, stone, brick, plaster, metal, glass, crystal, bamboo, cloudstone.
- Set kota: lamp, bench, fountain, kiosk, signboard, mailbox, flower pot, awning.
- Set rumah: bed, sofa, table, chair, shelf, wardrobe, mirror, kitchen, bath, rug, curtain, painting.
- Set workshop: tool rack, storage wall, workbench, blueprint board, display case.

### D. Pabrik & logistik (Satisfactory-like)
Mesin/alat baru (visual + data):
- Gathering: miner/chipper, water pump, gas collector, oil extractor, harvester.
- Logistics: belt mk1-3, lift, splitter, merger, sorter, valve/pipe junction, tank, buffer chest.
- Processing: smelter/furnace, crusher, press, assembler, mixer, refinery/alembic, centrifuge, packager.
- Utility: lamp, power-free overclock totem, beacon/waypoint, sign, floor marker.
- Transport: cart rail (opsional), familiar drone perch, ferry dock/portal pad.

Rule: setiap mesin harus punya siluet jelas, 1 animasi state (idle/working), dan warna state.

### E. Item pickup/ikon dunia
Per item penting butuh representasi 3D kecil (pickup/di belt):
- ore chunk, ingot, plank, fiber, bottle, crystal, gear, circuit-like charm, canister gas, bucket liquid.
- Gunakan bentuk sederhana + warna/material khas (hemat poly).

## 3. Riset resource & material (blok/bahan)

### 3.1 Prinsip
- Resource punya **wujud**: solid, block, liquid, gas, magical/energy.
- Setiap resource punya: sumber, alat ambil, metode transport, kegunaan, rarity, biome.
- Nama bisa tetap cozy/fantasy, tapi fungsi jelas (mirip Satisfactory).

### 3.2 Daftar resource usulan

#### Solid / block (ditambang/ditebang/dipanen)
| ID usul | Nama | Sumber | Fungsi utama |
|---|---|---|---|
| wood | Timber | pohon/log | struktur, fuel craft awal, furniture |
| hardwood | Hardwood | pohon besar | furniture bagus, gear kayu |
| stone | Stone | batu | pondasi, block, smelter |
| clay | Clay | tepi sungai | brick, pottery, decor |
| sand | Sand | pantai | glass |
| copper_ore | Copper Ore | vein tambang | wire, pipe dasar |
| iron_ore | Iron Ore | vein tambang | plate, frame, tool |
| coal | Coal Shard | tambang | smelting catalyst/fuel craft |
| bauxite | Bauxite | cliff | aluminum |
| quartz | Quartz | crystal cave | glass/lens/electronics-magic |
| moonpetal | Moonpetal | meadow | potion dasar |
| sugar_crystal | Sugar Crystal | crystal bed | elixir, decor |
| starmoss | Starmoss | forest malam | charm, dye |
| cloudcotton | Cloudcotton | sky island | fabric, filter |
| star_metal | Starmetal | astral asteroid | endgame machine |
| aether_shard | Aether Shard | sky/astral | overclock/teleport |

#### Liquid
| ID usul | Nama | Sumber | Transport | Fungsi |
|---|---|---|---|---|
| water | Water | lake/river/pump | pipe, barrel | potion, farming, cooling |
| moonwater | Moonwater | moon pool | pipe, bottle | potion lanjutan |
| sap | Sap/Resin | tree tapper | pipe, can | glue, polish, coating |
| oil | Bloom Oil | underground seep | pipe, tank | plastic-like material, fuel craft |
| slime | Slime Gel | swamp | pipe, jar | alchemy binder |
| milk_cream | Cream | ranch/farm (opsional) | bottle | food/cafe request |

#### Gas
| ID usul | Nama | Sumber | Transport | Fungsi |
|---|---|---|---|---|
| steam | Steam | boiler/heat vent | pipe | processing, puzzle pressure |
| miasma | Miasma | swamp cave | sealed pipe/canister | advanced potion, hazard puzzle |
| aether_gas | Aether Gas | sky fissure | canister | lift/floating device, portal |
| helium_bloom | Bloom Gas | giant flower | canister | balloon, airship decor |

#### Produk olahan (contoh rantai)
- Wood -> Plank -> Furniture part / Frame
- Stone/Clay -> Brick / Ceramic
- Sand + Quartz -> Glass
- Copper Ore -> Copper Ingot -> Wire -> Magic circuit
- Iron Ore -> Iron Ingot -> Plate/Beam -> Machine frame
- Bauxite -> Aluminum Ingot -> Lightweight part
- Water + Moonpetal -> Moon Potion
- Oil + Fiber -> Polymer sheet (fantasy-safe name)
- Aether Gas + Starmetal -> Portal core

### 3.3 Aturan gameplay resource
- **Building bebas:** struktur/dekor tidak butuh resource.
- **Craft/pabrik butuh resource:** mesin, item, upgrade, quest delivery.
- Resource punya stack size, icon, warna, rarity, dan source tag.
- Node resource bisa respawn/regrow (cozy), bukan habis permanen.

## 4. Riset pabrik & crafting (kebutuhan konten)

### 4.1 Tier produksi
1. **Hand craft:** workbench, mortar, campfire (tanpa automation).
2. **Basic auto:** gatherer + belt + cauldron/chest.
3. **Workshop:** smelter, sawmill, press, assembler.
4. **Alchemy industry:** mixer, refinery, bottler, dye vat.
5. **Sky/astral:** gas handling, portal logistics, high-tier charm.

### 4.2 Kategori mesin minimum
- Gathering (solid/liquid/gas)
- Transport (solid item, liquid, gas)
- Storage (chest, tank, canister rack)
- Processing (1-in/1-out, 2-in/1-out, fluid+solid)
- Utility (split/sort/merge/buffer/overflow)
- Decoration-functional (lamp, sign, display) — tetap bisa ditempatkan gratis

### 4.3 Data schema yang perlu ditambah (sim data-only)
- `ITEMS`: tambah `type` (solid/liquid/gas), `stack`, `value`, `tags`.
- `MACHINES`: tambah `input_ports`, `output_ports`, `powerless`, `footprint`, `unlock`.
- `RECIPES`: dukung multi-input/output dan fluid/gas.
- `NODES`: definisi node dunia (biome, item, respawn, tool).
- `BUILD_PIECES`: tetap gratis; pisahkan dari cost factory.

## 5. Riset customisasi (full, no-build requirement)

### 5.1 Yang harus bisa dikustom bebas
- Outfit, warna, pattern, aksesoris, broom, familiar.
- Rumah: layout, material, furniture, warna, lighting.
- Pabrik: layout mesin, jalur belt, warna/skin mesin (kosmetik).
- Town contribution cosmetic (flag, lamp style, garden) saat fitur dibuka.

### 5.2 Sistem kustomisasi yang perlu
- Wardrobe UI: slot, dye, preset, randomize, favorite.
- Build mode: grid snap on/off, rotate, mirror, copy/paste, eyedropper material.
- Paint tool: ganti material/warna object yang sudah ditempatkan.
- Photo mode: pose, time-of-day slider (foto only), frame.

## 6. Riset puzzle "custom to unlock"

Puzzle harus cocok dengan dunia cozy dan sistem build/dekor:

| Tipe puzzle | Cara kustom/solve | Reward |
|---|---|---|
| Pattern door | susun block warna/simbol sesuai pola | chest kosmetik, shortcut |
| Music/bell | atur urutan nada/lampu | unlock area kecil |
| Light mirror | putar cermin/kristal arahkan cahaya | buka shrine/gate |
| Fluid pipe | sambung pipa/valve isi wadah ke level tertentu | aktifkan jembatan/mesin kuno |
| Pressure gas | isi canister/gas untuk angkat platform | akses sky island |
| Weight/shape | tempatkan furniture/block dengan berat/ukuran tepat | buka ruang rahasia |
| Outfit/social | pakai outfit tertentu untuk event/NPC | quest/cosmetic |

Aturan puzzle:
- Tidak fail-state keras; bisa reset.
- Solusi bisa dicoba bebas (karena build/custom gratis).
- Resource mahal tidak dipakai untuk puzzle dasar.

## 7. Riset open world (lebih luas)

### 7.1 Struktur map usulan
- **Home Island:** 1.5x-2x area playable saat ini (meadow + workshop + farm).
- **Town Island/zone:** area sosial padat.
- **2 biome liar:** forest + crystal mine/lake.
- **1 sky island:** proof of "bisa di angkasa".
- Total MVP map: setara 4-6x area prototype saat ini, tapi dibagi zone agar performa aman.

### 7.2 Kenapa bukan satu terrain raksasa langsung
- Lebih mudah streaming/optimasi.
- Bisa kontrol art direction per zone.
- Cocok untuk transisi darat -> sky -> astral.

### 7.3 Kebutuhan teknis map
- Chunk/zone streaming (load/unload props/NPC).
- Landmark untuk navigasi.
- Fast travel waypoint (unlock by discovery).
- Minimap/map screen + compass.
- Batas dunia diegetic (awan/laut/angin), bukan invisible wall keras.

## 8. Prioritas produksi aset (biar realistis)

### Phase A — Vertical slice (paling penting)
- 1 biome polish (meadow) + 1 town + 1 sky island kecil.
- 20 prop alam, 20 prop town, 20 furniture, 10 mesin baru.
- 20 outfit pieces modular + 6 dye/pattern.
- 6 resource solid + 2 liquid + 1 gas.

### Phase B — Depth
- +2 biome (forest, crystal/lake).
- +20 mesin/logistics, +30 furniture/decor.
- +liquid/gas chain lengkap.

### Phase C — Expansion
- Astral zone, transport lintas zona, puzzle besar, festival props.

## 9. Checklist riset lanjutan (next)

1. Kunci aturan final: build gratis vs factory butuh resource (tulis di GDD/MASTER_PLAN).
2. Buat `docs/CONTENT_TABLES.md`: schema item/resource/machine/recipe/piece/NPC/quest.
3. Buat `docs/WORLD_BIBLE.md`: biome, landmark, tone, warna, lore singkat.
4. Buat daftar aset prioritas (CSV/table) dengan estimasi poly/texture/owner.
5. Tentukan pipeline aset: VRoid/Blender/Quaternius/Kenney (cek lisensi sebelum import).
6. Prototipe 1 puzzle custom + 1 resource cair + 1 resource gas untuk validasi sistem.
