# Plan Produksi Aset 3D Baju & Rok (Blender)

> Tujuan: mendesain pipeline pembuatan aset pakaian 3D (fokus: **baju/atasan** dan **rok/bawahan**) untuk Bloomworks.
> Dokumen ini adalah **plan kerja** untuk dieksekusi oleh Claude/Codex. Belum ada aset pakaian baru yang dibuat di tahap ini.
> Status: draft perencanaan, 20 December 2026.

## 0. Konteks yang sudah dicek

- Folder desain sudah ada: `design study/` (13 gambar). Yang paling relevan:
  - `Apprentice_witch_character_desig._f4581131.jpg` (desain karakter)
  - `Witch_girl_fashion_lookbook_sheet_3b2726b8.jpg` (lookbook fashion)
  - `Witch_wardrobe_UI_mockup_be1399b6.jpg` (mockup wardrobe)
  - `Witch_girl_brewing_potions_edf01875.jpg` (pose/silhouette in-game feel)
- Catatan: saat audit ini, file gambar bisa di-list tetapi **tidak bisa dipreview secara visual** oleh model yang sedang berjalan (tool read image tidak didukung model ini). Karena itu plan ini memakai sumber yang bisa dibaca: `docs/GDD.md`, `docs/ROADMAP.md`, `docs/VISUAL_POLISH_PLAN.md`, kode player, dan script Blender existing.
- Baseline teknis saat ini:
  - Player: `assets/characters/witch.vrm` (`scripts/player/player.gd`)
  - Outfit saat ini: tint warna material VRM (slot top/bottom/shoes), bukan mesh modular.
  - Topi: mesh GLB terpisah ditempel ke bone head (`assets/characters/witch_hat.glb`).
  - Rok: dikontrol runtime oleh `scripts/player/skirt_follow.gd`; ada util Blender `tools/blender/fix_witch_skirt.py`.
  - Blender scripts existing: `tools/blender/make_witch_hat.py`, `make_npc_hats.py`, `make_machines.py`.

## 1. Tujuan & hasil yang diharapkan

Membuat pipeline Blender yang bisa menghasilkan aset pakaian modular, low-poly, toon-friendly, siap dipakai Godot 4.8:

- **Baju/atasan**: shirt/blouse/vest/jacket/robe-top.
- **Rok/bawahan**: skirt A-line/layered/pleated/apron-skirt (juga bisa dipakai sebagai dasar pants nanti).
- Aset bisa di-mix & match, bisa di-tint warna, tidak merusak animasi existing.
- Semua aset dibuat procedural/semi-procedural via script Blender (`tools/blender/*.py`) agar reproducible oleh Claude/Codex.

## 2. Prinsip desain (wajib)

1. **Silhouette dulu, detail belakangan.** Rok harus compact A-line (sesuai `VISUAL_POLISH_PLAN.md`), tidak melebar liar saat animasi.
2. **Satu skeleton sumber kebenaran.** Semua pakaian skinned wajib kompatibel dengan armature VRM witch (`GeneralSkeleton` / bone names VRM).
3. **Modular, bukan outfit utuh.** Satu file per piece (top/skirt/dress/accessory).
4. **Low-poly + 1 texture set kecil.** Default 1K/512 sesuai kebutuhan; hindari sculpt high-poly.
5. **Tanpa requirement build.** Aset pakaian untuk kustomisasi bebas (sesuai keputusan produk baru).
6. **Sim/view separation tetap.** Data outfit di table/script data; mesh/visual terpisah.

## 3. Style guide baju & rok (dari design study notes + GDD)

- Vibe: cozy witch apprentice, soft anime/toon, pastel hangat.
- Palet: lavender, mint, peach, cream, pink, gold accent (lihat `scripts/core/palette.gd` / design study).
- Baju: layer readable (kerah, pita, kancing, trim), lengan jelas, bentuk tidak noisy.
- Rok: A-line/layered, panjang menutup upper leg saat jalan/lari/jump, hem stabil.
- Hindari: cloth sim berat, fold noise berlebihan, material realistis PBR gelap.
- Skala: proporsional ke body VRM witch; test dengan animasi idle/jog/sprint/jump/sit broom/cast.

## 4. Inventaris aset pakaian v1 (target)

### Batch A — Rok (prioritas pertama)
| ID | Nama | Bentuk | Catatan |
|---|---|---|---|
| skirt_apron | Apron Skirt | A-line + apron layer | default apprentice, paling aman untuk animasi |
| skirt_pleat | Pleated Skirt | pleat sederhana | butuh cek clipping saat jog |
| skirt_layered | Layered Skirt | 2 layer ruffle kecil | ruffle halus, bukan simulasi |
| skirt_long | Long Witch Skirt | A-line panjang | untuk robe look, cek duduk/broom |

### Batch B — Baju/atasan
| ID | Nama | Bentuk | Catatan |
|---|---|---|---|
| top_apprentice | Apprentice Blouse | blouse + kerah | pasangan skirt_apron |
| top_vest | Herbalist Vest | vest + shirt dalam | layer tipis |
| top_moon_jacket | Moon Jacket | jacket pendek | sleeve harus rapi saat cast |
| top_strawberry | Strawberry Cardigan | cardigan | pastel accent |

### Batch C — Dress (gabungan, phase setelah A/B stabil)
| ID | Nama | Catatan |
|---|---|---|
| dress_moonlit | Moonlit Dress | one-piece, test overlap dengan sistem top/bottom |
| dress_festival | Festival Dress | variant warna/pattern |

## 5. Struktur file yang direncanakan

```text
assets/
  characters/
    witch.vrm                         # existing base
    clothes/
      tops/
        top_apprentice.glb
        top_vest.glb
      bottoms/
        skirt_apron.glb
        skirt_pleat.glb
      dresses/
        dress_moonlit.glb
      _src/                           # optional .blend source (jika dipakai)
tools/
  blender/
    make_witch_hat.py                 # existing pattern
    fix_witch_skirt.py                # existing
    clothing/
      common.py                       # helper: clean scene, material, export, naming
      make_skirt_apron.py
      make_skirt_pleated.py
      make_top_apprentice.py
      export_clothing_glb.py
docs/
  PLAN_ASSET_3D_BAJU_ROK.md           # dokumen ini
```

Konvensi:
- Nama file: `snake_case`, prefix `top_` / `skirt_` / `dress_`.
- Satu script = satu aset (reproducible).
- GLB export: +Y up, apply transforms, hanya mesh+armature/skin yang dibutuhkan.

## 6. Pipeline Blender (standar kerja Claude/Codex)

### 6.1 Persiapan (sekali)
1. Pastikan Blender tersedia (CLI `blender -b`).
2. Gunakan VRM base sebagai referensi ukuran:
   - `assets/characters/witch.vrm`
3. Jangan edit VRM asli kecuali task khusus; output clothing sebagai GLB terpisah.
4. Gunakan palette/material sederhana (toon-friendly) selaras `Palette`.

### 6.2 Langkah pembuatan per aset rok
1. **Reference**
   - Import/append armature & body mesh witch sebagai reference (hidden saat export).
   - Tentukan bone anchor: hips/pelvis/upper leg bones VRM.
2. **Blockout**
   - Mulai dari cylinder/cone sederhana; bentuk A-line.
   - Pastikan hem melewati area paha saat pose netral.
3. **Layering**
   - Tambah layer apron/ruffle sebagai mesh terpisah atau part mesh.
   - Jaga ketebalan (solidify tipis/modifier apply saat perlu) agar tidak tembus.
4. **Topology low-poly**
   - Target 800-3000 tris per rok (awal), ring loops cukup untuk deform.
   - Tambah loop di pinggang, hip, lutut/hem untuk bending.
5. **UV & material**
   - UV sederhana; 1 material utama + 1 trim opsional.
   - Warna base netral yang enak di-tint (atau atlas kecil).
6. **Skinning/weights**
   - Bind ke armature VRM (bone names sama).
   - Weight utama: hips/spine/lower body; pengaruh upper leg dibatasi agar tidak "ketarik" berlebihan.
   - Untuk rok, pertimbangkan vertex group mengikuti pola VRM skirt (`SkirtFront/Side/Back`) bila memakai sistem skirt follow.
7. **Pose test (Blender)**
   - Test pose: idle, walk/jog, sprint, jump, sit, broom-sit.
   - Cek clipping: paha, lutut, tangan saat cast.
8. **Export**
   - Export GLB ke `assets/characters/clothes/bottoms/`.
   - Apply transform, triangulate bila perlu, jangan export kamera/lamp.

### 6.3 Langkah pembuatan per aset baju
1. Reference body + armature VRM.
2. Blockout dari body duplicate/shrinkwrap lalu bentuk siluet (jangan nempel terlalu tipis).
3. Tambah detail readable: kerah, lengan, hem, kancing/pita.
4. Topology low-poly (1000-4000 tris awal).
5. Weight ke spine/chest/shoulder/upperarm/lowerarm; test pose cast/walk.
6. Export GLB ke `assets/characters/clothes/tops/`.

## 7. Rencana khusus rok (karena risiko clipping/animasi)

Rok adalah aset paling berisiko. Plan khusus:

1. **Gunakan A-line compact sebagai default.** Hindari rok lebar realistis.
2. **Jangan andalkan cloth sim runtime.** Godot/VRM pipeline saat ini tidak butuh cloth sim; gunakan skinning + modifier runtime.
3. **Kompatibel dengan `skirt_follow.gd`.**
   - Jika rok baru memakai bone skirt VRM: pertahankan naming `J_Sec_*_Skirt*`.
   - Jika rok baru skinned ke leg/hip biasa: pastikan weight halus dan test `skirt_follow.gd` tidak merusak.
4. **Perbaiki di source, bukan hack visual.** Jika ada clipping, perbaiki weight/topology; script fix seperti `fix_witch_skirt.py` jadi pola.
5. **Tes wajib rok:** idle, jog, sprint, jump, cast, sit, broom mount/sit/dismount.

Kriteria lulus rok:
- Tidak tembus paha saat sprint.
- Tidak "meledak" horizontal.
- Tidak menutup torso saat duduk.
- Hem tetap terbaca dari third-person camera.

## 8. Integrasi ke Godot (rencana implementasi)

> Implementasi kode dilakukan setelah aset pertama siap; plan ini menyiapkan kontraknya.

### 8.1 Data outfit
Tambahkan data outfit modular (ID, slot, nama, file, tint channels, preview icon):
- Slot: `hat, hair, top, bottom, dress, shoes, accessory, broom`.
- Dress menempati top+bottom.

### 8.2 Runtime attach (target)
- Rigid accessory (hat/broom charm): `BoneAttachment3D` (sudah ada pola hat).
- Skinned clothes (baju/rok): load GLB, ambil mesh+skin, bind ke `GeneralSkeleton` witch yang sama.
- Sediakan fallback: jika bind gagal, hide piece dan log warning.

### 8.3 Material/tint
- Pertahankan sistem tint (`player.gd` saat ini) tapi pindah ke metadata slot yang jelas.
- Aset baru pakai material naming/metadata konsisten: `Top`, `Bottom`, `Trim`, `Accent`.

### 8.4 Save/load
- Simpan ID piece per slot + warna tint/pattern.
- Versioned schema (lanjutkan pola `SAVE_VERSION`).

## 9. Task breakdown untuk Claude/Codex

### Task 1 — Setup pipeline
- [ ] Buat folder `assets/characters/clothes/{tops,bottoms,dresses}`.
- [ ] Buat `tools/blender/clothing/common.py` (helper scene clean, material, export).
- [ ] Dokumentasikan command run Blender.

### Task 2 — Rok pertama (paling aman)
- [ ] Script `make_skirt_apron.py` menghasilkan `skirt_apron.glb`.
- [ ] Bind ke armature VRM reference.
- [ ] Test pose di Blender (screenshot/render preview).

### Task 3 — Baju pertama
- [ ] Script `make_top_apprentice.py` menghasilkan `top_apprentice.glb`.
- [ ] Pastikan sleeve tidak clipping saat cast pose.

### Task 4 — Integrasi Godot proof
- [ ] Load 1 top + 1 skirt di `player.gd` sebagai pilot modular.
- [ ] Tambah toggle/select ID (sementara debug key/UI).
- [ ] Test animasi in-game.

### Task 5 — Batch produksi
- [ ] 3 rok + 3 top + 1 dress.
- [ ] Buat preview sheet (render grid) untuk review style.

### Task 6 — QA & optimasi
- [ ] Cek ukuran file, tris, material count.
- [ ] Cek clipping semua animasi.
- [ ] Cek performa dan kompatibilitas save.

## 10. Acceptance criteria

Aset dianggap lolos jika:
- Terlihat cocok dengan style cozy witch pastel.
- Tidak clipping parah pada animasi utama.
- Ukuran file wajar (target per piece kecil; total tetap sesuai budget proyek).
- Bisa dipakai ulang lewat script Blender (reproducible).
- Bisa dipasang ke witch VRM di Godot tanpa error skeleton/material.

## 11. Risiko & mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Bone VRM/skinning tidak cocok | Mesh tidak ikut animasi | Pakai armature VRM yang sama; test bind per piece |
| Rok tembus kaki saat sprint | Visual rusak | A-line compact, weight halus, test sprint/jump/sit |
| Pipeline modular Godot rumit | Implementasi lama | Pilot 1 top + 1 skirt dulu sebelum batch |
| Style tidak konsisten dengan design study | Asset terasa asing | Review lawan `design study` fashion/lookbook + palette |
| File terlalu besar | Budget bengkak | Low-poly, 1K texture, reuse material/pattern |

## 12. Next action (disarankan)

1. Konfirmasi batch v1: mulai dari `skirt_apron` + `top_apprentice`.
2. Buat script Blender pilot untuk rok apron dulu (paling berisiko).
3. Setelah rok lolos animasi, lanjut baju, lalu integrasi Godot modular.
