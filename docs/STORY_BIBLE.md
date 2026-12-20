# Story Bible — Bloomworks

> Draft kerja untuk narasi/quest. Selaras dengan `STORY_PLAN.md`.
> Status: draft v1 (slice implementable). Tanggal: 2026-12-20.

## Premis
Mika (nama default, bisa diganti) mewarisi **Bloomworks**, workshop alkimia milik neneknya, Moira, di pulau terapung. Bloomflow (aliran magic) melemah, Moon Gate tertidur, dan kota kecil mulai redup. Pemain memulihkan tempat ini lewat eksplorasi, craft/pabrik, dan bantuan ke warga.

## Tone
- Cozy, hangat, whimsical, hopeful.
- Konflik kecil & solutif (bukan tragedi berat, bukan combat wajib).
- Humor ringan, dialog pendek, reaktif.

## Aturan narasi (lock)
- **Build/customization bebas** (tanpa resource gate).
- **Craft/pabrik punya requirement resource** (delivery, ritual, repair, unlock jalur).
- Puzzle dibuka dengan **kustomisasi/susun/atur mekanik**.
- Tidak ada fail-state keras; quest bisa diulang.

## Tokoh utama
### Mika (player)
- Peran: apprentice witch / pewaris workshop.
- Motivasi: belajar alkimia, bikin tempat tinggal sendiri, bantu kota, cari jejak nenek.
- Suara: curious, kind, playful.

### Nenek Moira (off-screen)
- Pendiri Bloomworks, penjaga Bloomflow.
- Meninggalkan grimoire, catatan, blueprint, dan relic.
- Status: pergi menjaga jalur langit / berkelana (misteri cozy, bukan kematian tragis).

## NPC (MVP)
- **Pim Bramblecake (Baker/Cafe)**: butuh supply potion/sweet goods; hangat.
- **Odile Thimbleworth (Tailor)**: fashion/self-expression; minta bahan craft.
- **Marlow Finch (Merchant)**: logistik/jual-beli/krate delivery.
- **Vesper Vale (Guildmaster)**: town project & request board.
- **Wren Pepperpot (Milliner)**: aksesori/topi, event gaya.
- **Juniper Moss (Gardener)**: bibit, biome, puzzle alam.

## Lokasi & fungsi story
- **Home Meadow**: workshop tua, tutorial, pabrik pertama.
- **Moonwell Town (Tier 0-2)**: plaza/fountain, market, cafe, guild, rumah NPC.
- **Wild edge**: resource nodes, shrine kecil, relic.
- **Sky Island (post-slice)**: material langit + puzzle wind/light.
- **Moon Gate**: gerbang cerita besar, tidur saat awal.

## Main quest spine (MVP)
1. **The Old Workshop** — baca catatan Moira, aktifkan grimoire.
2. **First Brew** — jalankan line pertama (gather -> cauldron -> chest), buat Moon Potion.
3. **Sweet Delivery** — kirim Sweet Elixir ke Pim.
4. **Town Request** — ambil request Vesper, bantu satu proyek kecil.
5. **Fix the Fountain** — suplai item craft untuk perbaiki fountain.
6. **The Sleeping Gate** — temukan Moon Gate, selesaikan puzzle custom-unlock (slice berikutnya).

## Side quest themes
- Cafe supply, tailor material, merchant crate, hat order, garden restoration.

## Reward philosophy
- Utama: resep, kosmetik, dekor, akses area, NPC scene.
- Hindari: stat power keras, combat advantage.

## World-state flags (awal)
- `intro_seen`
- `grimoire_read`
- `first_potion_brewed`
- `pim_delivery_done`
- `guild_request_taken`
- `fountain_fixed`
- `moon_gate_found`
- `sky_route_unlocked`

## Catatan implementasi
- Simpan flag quest/world-state di save (versioned).
- Dialog NPC baca flag + friendship + outfit.
- Semua quest item harus renewable.
