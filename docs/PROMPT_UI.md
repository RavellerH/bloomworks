# Prompt mockup UI/UX

Gaya dasar sudah ada di folder `design study`: *build mode*, *wardrobe*, *grimoire* dan *icon set*.
Prompt di bawah hanya untuk layar yang belum punya contoh.

**Cara pakai:** lampirkan `Witch_wardrobe_UI_mockup` dan `Magical_game_icon_set_items` sebagai gambar
acuan, tempel **Gaya bersama**, lalu tambahkan satu prompt layar. Rasio 16:9, minimal 1920×1080.
Tulisan di gambar boleh salah eja; yang saya pakai adalah tata letak, bentuk panel, warna dan ikon.

## Yang salah sekarang
- HUD menampilkan daftar tombol dan isi tas sebagai teks panjang yang menutupi pemandangan.
- Tidak ada ikon: mesin dan barang hanya nama dan angka.
- Tombol abu-abu bawaan engine bercampur dengan panel krem.
- Katalog bangunan memenuhi seluruh layar, jadi pemain kehilangan dunia di belakangnya.
- Papan permintaan dan jurnal cerita tercampur di satu layar.

## Gaya bersama
```
Cozy fantasy game UI, cream parchment panels with thin gold filigree borders and soft lilac outer rim, rounded corners, small moon and star ornaments, muted plum text, elegant storybook small-caps headings with a clean rounded sans for body text, hand-painted item icons in rounded cream tiles, soft drop shadows, pastel accents of lilac, rose, mint and honey, readable, uncluttered, plenty of empty space, consistent with a witch alchemy factory game, 16:9 game screenshot mockup
```

## 1. HUD saat bermain (paling penting)
```
Minimal in-game HUD over a sunny stylized meadow with a pink-haired witch seen from behind. Top left: small round moon-phase clock with day and time, beneath it a slim quest ribbon with one objective line and a distance arrow. Top right: round minimap with a gold compass ring. Bottom center: hotbar of 9 rounded cream tiles with painted machine icons and tiny number tabs, the selected one raised and glowing gold. Right side: small pop-up toasts of gained items with icon and count. One contextual key prompt pill near the character, "E Talk". No text walls, 80 percent of the screen is clear scenery
```

## 2. Katalog bangunan (Tab)
```
Build catalog as a side drawer covering only the left 40 percent of the screen, the 3D world still visible on the right with a glowing mint ghost of a cauldron. Vertical category tabs with icons: Gather, Transport, Brew, Craft, Store, Build, Decor. Grid of square cards each with a painted machine icon and name. Bottom of the drawer: detail card with large icon, one-line description, recipe shown as icon arrow icon with a time, and cost as small ingredient icons with counts, green when affordable and rose when short. Search field with a magnifier
```

## 3. Dialog dengan warga
```
Conversation screen, over-the-shoulder view of an old silver-haired mayor in a blue robe, soft blurred town behind. Lower third: wide cream speech panel with gold filigree, a name plate tab on its top left reading a name and role, a row of ten small hearts on the top right, two lines of text, a small bouncing gold star as the continue cue. To the right above the panel: two or three stacked reply buttons shaped like ribbon tags with icons for talk, gift and trade
```

## 4. Jurnal Moira dan tugas (J)
```
Open leather journal UI on a dark wood desk with a candle, left page a list of current quests as small wax-sealed notes with progress icons, right page a handwritten diary page with a pressed flower and a sketch of a mountain, torn page edges, side bookmarks for Story, Requests, Letters and People, a progress row of five page silhouettes with one filled in
```

## 5. Peta dunia (N)
```
Illustrated parchment map of a round fantasy island, painted biomes with tiny landmarks: snowy mountain with a shrine, ember crater, moonlight grove, desert mesas, blossom fields, bamboo forest, marsh, coast with lighthouse, walled town in the middle, small floating islands around the edge with height tags. Gold compass rose, a slim legend panel on the right with toggle icons for resources, waystones, people and story, one pink glowing story marker, player shown as a small witch hat
```

## 6. Peti dan tas
```
Storage UI with two cream panels side by side, left the witch's bag as a leather satchel frame, right an opened wooden chest frame, both with grids of rounded item tiles with painted icons and counts, arrows between them for move one, move stack and move all, sort and filter icons on top, one tile hovered with a small tooltip card
```

## 7. Karavan Lentera
```
Barter screen styled like a caravan counter, warm lantern light, crimson and teal cloth trim over cream panels, five trade rows each showing item icons, a double arrow, and item icons with counts and a round Trade button, below a larger order scroll with a wax seal and progress bars, a small map card for sale, a portrait of a cheerful caravan leader on the left side
```

## 8. Layar judul
```
Game title screen, a witch on a broom flying over a round walled hill town with a crystal citadel, snowy mountain and floating islands at golden hour, logo area in the upper left with room for lettering, below it a slim vertical menu of ribbon-shaped buttons: Continue, New Game, Load, Settings, Quit, tiny drifting petals and sparkles, soft vignette, no clutter
```

## 9. Pengaturan
```
Settings screen, single centered cream panel with gold corners, left icon tabs for Graphics, Sound, Controls and Language, right side simple rows with round sliders, moon-shaped toggles and a three-way selector reading Smooth, Sharp, Light, blurred game world behind
```

## 10. Lembar ikon mesin (dipakai langsung di hotbar dan katalog)
```
Icon sheet, 6 by 5 grid on plain white, each icon a hand-painted magical machine in a rounded cream tile with lilac rim, same lighting and angle: mushroom gatherer, crystal chipper, dew collector, cloud spinner, beehive, floating ribbon conveyor, ribbon splitter, ribbon lift, waystone, broom post, cauldron, kiln, spinning wheel, loom, carpenter bench, alchemy table, dye vat, alembic, jarring table, whisking basin, comet carousel, sieve, mirror, enchanting altar, wooden chest, big trunk, rain barrel, cistern, foundation, wall
```

## Urutan kerja setelah gambar ada
1. Tema bersama (panel, tombol, tab, font, ikon) dan HUD.
2. Katalog bangunan dan peti.
3. Dialog, jurnal, papan permintaan.
4. Peta, karavan, judul, pengaturan.

Ikon bisa saya render sendiri dari model 3D yang ada kalau lembar ikon (nomor 10) tidak dibuat.
