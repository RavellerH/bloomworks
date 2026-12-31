"""The wiki's own words, in Indonesian and English: (id, en) pairs. Numbers and names come from the game (wiki_data.gd)."""

NAV = [
    ("start", ("Mulai main", "Getting started")),
    ("items", ("Barang", "Items")),
    ("machines", ("Mesin", "Machines")),
    ("recipes", ("Resep", "Recipes")),
    ("factory", ("Pabrik", "Factory")),
    ("calculator", ("Kalkulator", "Calculator")),
    ("world", ("Dunia", "World")),
    ("people", ("Warga", "Townsfolk")),
    ("shops", ("Toko", "Shops")),
    ("creatures", ("Makhluk", "Creatures")),
    ("calendar", ("Kalender", "Calendar")),
    ("building", ("Rumah & dekor", "House & decor")),
    ("life", ("Keseharian", "Everyday life")), ("wardrobe", ("Busana", "Wardrobe")),
    ("story", ("Cerita", "Story")),
    ("roadmap", ("Rencana", "Roadmap")),
]

KEYS = {
    "Walk": "Jalan", "Run": "Lari", "Tiptoe, or dive": "Berjinjit, atau menyelam", "Jump": "Lompat", "Broom  (Space / Ctrl up, down)": "Sapu terbang (Space naik, Ctrl turun)",
    "Build catalog": "Katalog bangunan", "Hotbar": "Hotbar", "Rotate": "Putar", "Put the tool away": "Simpan alat", "Place, or cast": "Pasang, atau sihir",
    "Take down": "Bongkar", "Use, talk, gather": "Pakai, bicara, petik", "Paint brush  (T colours)": "Kuas cat (T untuk warna)", "Copy a piece of the factory": "Salin sebagian pabrik",
    "Undo, redo": "Batalkan, ulangi", "Bag": "Tas", "Journal and requests": "Jurnal dan permintaan", "World map": "Peta dunia", "Minimap": "Peta mini",
    "First or third person": "Sudut pandang pertama atau ketiga", "Wardrobe": "Lemari baju", "A hint, at a puzzle of the story": "Petunjuk, di teka-teki cerita", "Take a photograph": "Mengambil foto", "Curtsy, twirl, wave": "Gestur: membungkuk, berputar, melambai", "Hold: the wheel of small spells": "Tahan: roda mantra kecil", "Hold: look for something that grows": "Tahan: cari sesuatu yang tumbuh", "Save, load": "Simpan, muat", "Creative or Survival": "Creative atau Survival",
    "Picture quality": "Kualitas gambar", "Menu, settings": "Menu, pengaturan",
}

KINDS = {
    "raw": ("Bahan mentah", "Raw material"), "liquid": ("Cairan", "Liquid"), "potion": ("Ramuan", "Potion"), "material": ("Bahan olahan", "Material"), "solid": ("Hasil sampingan", "By-product"),
    "treat": ("Camilan", "Treat"), "flower": ("Bunga", "Flower"), "keepsake": ("Benda berharga", "Keepsake"), "key": ("Kunci", "Key"),
}

CATEGORIES = {"gathering": ("Pengumpul", "Gathering"), "logistics": ("Pengiriman", "Logistics"), "processing": ("Pengolahan", "Processing"), "storage": ("Penyimpanan", "Storage")}

MACHINES = {
    "gatherer": ("Rumah jamur kecil yang memetik sendiri. Pasang tepat di atas petak bahan apa pun.", "A little mushroom house that does the picking. Set it right on a patch of any resource."),
    "gatherer_mk2": ("Sama seperti Sprout Gatherer, tapi lebih cepat.", "The same as the Sprout Gatherer, only quicker."),
    "gatherer_mk3": ("Pengumpul serbabisa yang paling cepat.", "The quickest gatherer that takes anything."),
    "crystal_chipper": ("Memecah kristal. Hanya untuk Sugar Crystal dan Quartz.", "Chips away at crystals. Sugar Crystal and Quartz only."),
    "dew_collector": ("Menampung air dari mata air.", "Catches water from a spring."),
    "cloud_spinner": ("Menggulung kapas awan.", "Winds up cloudcotton."),
    "beehive": ("Lebahnya ramah. Hasilnya madu.", "The bees are friendly. The honey is honey."),
    "mushroom_ring": ("Lingkaran jamur untuk panen Glowcap.", "A ring of mushrooms that brings in Glowcaps."),
    "ribbon": ("Pita terbang yang membawa barang dari satu mesin ke mesin berikutnya.", "Carries things from one machine to the next."),
    "ribbon_mk2": ("Pita tingkat 2.", "Second-tier ribbon."), "ribbon_mk3": ("Pita tingkat 3.", "Third-tier ribbon."), "ribbon_mk4": ("Pita tingkat 4.", "Fourth-tier ribbon."),
    "ribbon_mk5": ("Pita tingkat 5.", "Fifth-tier ribbon."), "ribbon_mk6": ("Pita paling cepat.", "The quickest ribbon there is."),
    "ribbon_arc": ("Pita yang melengkung di udara, melewati sungai, jalan, atau pabrikmu sendiri. Pilih titik awal, lalu titik akhir.", "Arcs through the air over rivers, roads or your own factory. Choose where it starts, then where it ends."),
    "ribbon_splitter": ("Membagi barang bergiliran ke depan, kiri, dan kanan.", "Deals things out in turn: ahead, left and right."),
    "ribbon_sorter": ("Membagi barang menurut saringan. Tiap cabang bisa diatur untuk satu barang, apa saja, tidak ada, atau luapan saja.", "Sorts by filter. Each branch takes one item, anything, nothing, or only what overflows."),
    "waystone": ("Batu teleportasi. Pasang dua atau lebih, lalu berpindah di antaranya.", "A stone to travel by. Raise two or more and step from one to another."),
    "broom_post": ("Sapu kurir. Hubungkan dua pos, dan sapu akan bolak-balik membawa barang lewat udara.", "Broom couriers. Link two posts and a broom flies the goods between them."),
    "carriage_stop": ("Halte Kereta Labu. Kendarai keretanya sekali dari satu halte ke halte lain, lalu ia mengulang rute itu sendiri.", "A stop for the Pumpkin Carriage. Drive it once from one stop to another and it repeats the way by itself."),
    "raft_dock": ("Dermaga rakit teratai. Kendarai rakitnya sekali di atas air, lalu ia berjalan sendiri.", "A dock for the lily raft. Steer it once across the water and it goes on by itself."),
    "moonrail_station": ("Stasiun kereta bulan. Hubungkan dua stasiun dengan tiang, lalu tekan T di stasiun untuk ikut naik.", "Join two stations with posts for a moon-lit train. Press T at a station to ride along."),
    "moonrail_post": ("Tiang penyangga rel. Jarak antar tiang paling jauh 36 meter.", "Holds up the rail. Posts stand up to 36 metres apart."),
    "ribbon_lift": ("Membawa barang naik atau turun satu lantai. Tekan T untuk membalik arahnya.", "Carries things up or down one storey. Press T to turn it round."),
    "ribbon_merger": ("Menyatukan beberapa pita menjadi satu.", "Brings several ribbons together into one."),
    "brook_pipe": ("Pipa kaca untuk cairan. Mengalir sendiri ke mesin di sebelahnya.", "Glass pipe for liquids. It flows by itself into whatever stands beside it."),
    "brook_burrow": ("Pipa yang lewat bawah tanah, sampai 10 petak.", "Takes a pipe underground for up to 10 cells."),
    "brook_gate": ("Pintu air. Tekan E untuk membuka atau menutup.", "A little gate in the pipe. Press E to open or shut it."),
    "wishing_well": ("Lempar apa pun yang berlebih ke dalamnya. Sumur membalas dengan permohonan (wish) untuk dibelanjakan.", "Throw in whatever you have too much of. The well gives wishes back, to spend on rare things."),
    "giving_bowl": ("Mangkuk untuk mengembalikan apa saja. Di dekat Moon Gate, isinya menjadi Kehangatan. Dipakai di Bab Tujuh.", "A bowl for giving anything back. Near the Moon Gate it turns to warmth. Needed in Chapter Seven."),
    "cauldron": ("Mesin pertama setiap penyihir. Bahan masuk, ramuan keluar.", "Every witch's first machine. Ingredients in, potions out."),
    "kiln": ("Tungku untuk kaca dan bata.", "Bakes glass and bricks."),
    "spinning_wheel": ("Memintal kapas awan menjadi benang.", "Spins cloudcotton into thread."),
    "carpenter_bench": ("Papan dan rangka kayu.", "Planks and timber frames."),
    "alchemy_table": ("Mencampur dua bahan menjadi ramuan atau jimat.", "Mixes two things into a potion or a charm."),
    "ember_hearth": ("Tungku panas untuk logam dan kaca.", "A hot hearth for metal and glass."),
    "loom": ("Menenun kain.", "Weaves cloth."),
    "dye_vat": ("Bak pewarna.", "A vat for dyes."),
    "grand_alembic": ("Menyuling embun bulan. Hasil sampingannya keluar lewat sisi kiri.", "Distils moon dew. Its by-product leaves by the left side."),
    "jarring_table": ("Memasukkan embun ke dalam stoples.", "Puts dew into jars."),
    "whisking_basin": ("Mengocok ramuan menjadi busa.", "Whisks potions into foam."),
    "comet_carousel": ("Komidi putar yang melebur logam bintang.", "A carousel that melts starmetal together."),
    "aether_sieve": ("Mengayak debu aether.", "Sifts out aether dust."),
    "transmutation_mirror": ("Mengubah batu biasa menjadi kaca.", "Turns plain stone into glass."),
    "enchanting_altar": ("Altar untuk karya paling sulit.", "Where the hardest work is finished."),
    "moon_mill": ("Menggiling gandum menjadi tepung.", "Grinds wheat into flour."),
    "moon_churn": ("Mengocok susu sapi menjadi mentega, dan membuat keju dari susu kambing.", "Churns cow's milk into butter, and makes cheese of goat milk."),
    "hearth_oven": ("Memanggang roti dari tepung dan telur.", "Bakes bread out of flour and eggs."),
    "chest": ("Peti pertama. Kalau menghadap mesin, isinya diberikan ke mesin itu.", "Your first chest. Facing a machine, it hands over what it holds."),
    "big_trunk": ("Peti yang lebih besar.", "A bigger chest."),
    "rain_barrel": ("Penampung cairan.", "Holds liquids."),
    "cistern": ("Penampung cairan yang besar.", "Holds a great deal of liquid."),
}

BIOMES = {
    "": ("Padang Bengkel (Workshop Meadow)", "Workshop Meadow", "Tempat kamu mulai. Semua bahan dasar ada di sini, dekat bengkel nenek.", "Where you begin. Every basic resource grows here, close to your grandmother's workshop."),
    "frost": (None, None, "Gunung salju di utara. Ada sumber air panas, biara, tambang tua, dan sesuatu yang sangat tua di punggung timurnya. Pondok api tua di dekat biara bisa dibangun lagi; warga datang ke sana untuk bekerja dan menghangatkan diri.", "The snowy mountain in the north, with hot springs, an abbey, an old mine, and something very old on the east ridge. The old fire hut near the abbey can be built again; people go there to work and to get warm."),
    "ember": (None, None, "Tanah hitam dan celah lava. Lebih panas dari kelihatannya. Di lereng yang menghadap Moonwell ada sisa tungku arang, yang bisa dibangun lagi; sebatang arang di sana menggambar sendiri di atas batu.", "Black ground and cracks of lava. Hotter than it looks. On the slope that faces Moonwell are the remains of a charcoal kiln, which can be built again; a stick of charcoal draws on a stone there, all by itself."),
    "grove": (None, None, "Hutan ungu yang selalu terasa seperti senja. Rumah para Gloomling. Rumah jamur tua di sana bisa dibangun lagi; pencari jamur datang malam hari dengan lentera.", "A violet wood where it always feels like dusk. Home of the Gloomlings. The old mushroom house there can be built again; pickers come at night with lanterns."),
    "elder": (None, None, "Hutan lumut tua. Pohon Tetua berdiri di tengahnya. Jembatan batu tua di atas sungainya bisa dibangun lagi, dan jadi jalan pintas ke Pohon Tua.", "An old, mossy forest with the Elder Tree at its heart. The old stone bridge over its river can be built again, and it's the short way to the Elder Tree."),
    "desert": (None, None, "Gurun dengan menara-menara batu pasir. Bengkel kaca tua di sisi laut bisa dibangun lagi; warga datang meniup kaca, dan kisi kaca warnanya menjatuhkan warna ke pasir.", "A desert of sandstone spires. The old glass workshop on the side by the sea can be built again; people come to blow glass, and its coloured screen throws its colours on the sand."),
    "lake": (None, None, "Danau tenang di barat kota. Di pantai timur lautnya ada sisa rumah perahu dan dermaga. Papan di sebelahnya menulis apa yang diperlukan untuk membangunnya lagi, dalam tiga tahap. Setelah buka, ada perahu yang mendayung sendiri dan membawamu keliling danau. Di ujung dermaga ada joran: talinya benang cahaya, tanpa kail. Ikan yang datang boleh dilepas, dipelihara di kolam rumahmu, atau, kalau ikan biasa, digoreng.", "A quiet lake to the west of town. On its north-eastern shore are the remains of a boathouse and a jetty. The sign beside them says what it takes to build them again, in three stages. Once it is open, there is a boat that rows itself and takes you once round the lake. There's a fishing rod at the end of the jetty too. Its line is a thread of light, with no hook. Let the fish go, keep it in a pond at home, or, if it's an ordinary one, fry it."),
    "fields": (None, None, "Padang bunga dan pohon sakura. Di antaranya ada lantai batu sebuah rumah teh lama. Papan di sebelahnya menulis apa yang diperlukan untuk membangunnya lagi, dalam tiga tahap. Setelah buka, warga datang memetik kelopak dan duduk minum teh.", "Meadows of flowers and cherry trees. Among them lies the stone floor of an old tea house. The sign beside it says what it takes to build it again, in three stages. Once it is open, people come to pick petals and to sit down with a cup of tea."),
    "coast": (None, None, "Pantai barat daya dengan mercusuar bergaris. Gubuk garam tua di teluk sebelah utaranya bisa dibangun lagi; kincir angin mengangkat air laut ke kolam-kolam, dan warga datang menggaruk garamnya.", "The south-west shore, with a striped lighthouse. The old salt hut in the cove to the north can be built again; a windmill lifts the sea into the pans, and people come to rake the salt."),
    "marsh": (None, None, "Rawa berkabut di selatan. Dengarkan kodoknya. Di sungainya masih ada tiang-tiang rumah pemotong alang-alang, yang bisa dibangun lagi; dari terasnya ada rakit yang menyeberang sendiri.", "A misty marsh in the south. Listen to the frogs. The posts of the reed cutters' house still stand in the river, and it can be built again; from its deck a raft goes over to the other bank by itself."),
    "bamboo": (None, None, "Hutan bambu dengan gerbang merah. Di teras yang menghadap laut ada lantai batu sebuah balai anyam, yang bisa dibangun lagi; di sana lampion menganyam dirinya sendiri, dan lonceng bambu berbunyi kalau kamu lewat di bawahnya.", "A bamboo forest with a red gate in it. On a terrace above the sea lies the stone floor of a weaving hall, which can be built again; lanterns weave themselves there, and bamboo chimes ring when you walk under them."),
    "reef": (None, None, "Pulau kecil di laut barat daya, dikelilingi laguna dan cincin karang. Karangnya memutih, dan di sebelahnya ada kota yang tenggelam.", "A small island in the south-western sea, inside a lagoon and a ring of reef. Its coral has gone white, and a drowned town lies beside it."),
    "sky": ("Pulau-pulau langit", "Sky islands", "Lima pulau terapung. Hanya bisa dicapai dengan sapu.", "Five floating islands. Only a broom will get you there."),
}

SIGHTS = {
    "shrine": ("Kuil puncak", "Summit shrine"), "watchtower": ("Menara jaga runtuh", "Ruined watchtower"), "hermitage": ("Biara Frostpeak", "Frostpeak abbey"), "springs": ("Pemandian air panas", "Hot springs"),
    "mine": ("Tambang kristal tua", "Old crystal mine"), "camp": ("Kemah karavan", "Caravan camp"), "station": ("Stasiun kereta gantung", "Cable car station"), "elder": ("Pohon Tetua", "Elder Tree"),
    "beacon": ("Mercusuar", "Lighthouse"), "forge": ("Bengkel tempa tua", "Old forge"), "bamboo": ("Gerbang merah", "Red gate"),
}

ROLES = {
    "Baker": "Tukang roti", "Engineer": "Insinyur", "Tailor": "Penjahit", "Merchant": "Pedagang", "Guildmaster": "Ketua serikat", "Milliner": "Pembuat topi", "Gardener": "Tukang kebun", "Mayor": "Wali kota",
    "Innkeeper": "Pemilik penginapan", "Apothecary": "Ahli obat", "Inventor": "Penemu", "Archivist": "Arsiparis", "Astronomer": "Ahli bintang", "Shopkeeper": "Penjaga toko", "Caravan Leader": "Pemimpin karavan",
    "Mapmaker": "Pembuat peta", "Lantern Bard": "Penyair lentera", "Your grandmother": "Nenekmu", "Baker, retired, supposedly": "Tukang roti, katanya sudah pensiun", "Miner": "Penambang", "Captain of the Gate": "Kapten gerbang",
    "Keeper of the Abbey": "Penjaga biara", "Fastest in Moonwell": "Tercepat di Moonwell", "Best at hiding": "Paling jago sembunyi",
}

PLACES = {
    "at home": "di rumah", "at a table outside Moonbean Cafe": "di meja luar Moonbean Cafe", "at the abbey on Frostpeak": "di biara Frostpeak", "at the caravan camp": "di kemah karavan", "at the market stalls": "di lapak pasar",
    "at the observatory": "di observatorium", "at the old mine": "di tambang tua", "at the south gate": "di gerbang selatan", "at the stargazing spot": "di tempat melihat bintang", "by the fountain": "di dekat air mancur",
    "by the stream": "di tepi parit", "in the citadel yard": "di halaman benteng", "in the citadel's east tower": "di menara timur benteng", "in the flower beds": "di petak bunga", "just inside the south gate": "di balik gerbang selatan",
    "on the citadel overlook": "di balkon pandang benteng", "on the middle terrace": "di teras tengah", "in the gatehouse": "di rumah gerbang",
}

SERVES = {"cocoa": ("Cokelat panas (jalan 25% lebih cepat selama 6 jam game)", "Hot cocoa (walk 25% faster for 6 game hours)"), "bed": ("Kamar semalam (tidur sampai pukul 06.00)", "A bed for the night (sleep until 06:00)")}
MAP_WARE = ("Peta rahasia (menandai satu Rahasia Penjaga)", "Secret map (marks one Keeper's Secret)")

# found where no gatherer stands: (where, how)
FAR = {
	"stormglass": (("Rumah kaca di Cloudmere, sekolah di atas awan, empat batang sehari", "The glasshouse at Cloudmere, the school above the clouds: four strokes a day"), ("tangan (E)", "hand (E)")),
	"copperbloom": (("Hollowhearth, lantai pertama. Setelah relnya jalan, juga di tambang tua di atas", "Hollowhearth, the first floor. Once the rails run, at the old mine up top as well"), ("ketuk di bagian yang bernyanyi (E)", "knock where it sings (E)")),
	"moonsilver": (("Hollowhearth, lantai kedua. Setelah relnya jalan, juga di tambang tua di atas", "Hollowhearth, the second floor. Once the rails run, at the old mine up top as well"), ("ketuk di bagian yang bernyanyi (E)", "knock where it sings (E)")),
	"echo_crystal": (("Hollowhearth, lantai ketiga, di tepi air", "Hollowhearth, the third floor, by the water"), ("ketuk di bagian yang bernyanyi (E)", "knock where it sings (E)")),
	"hearthgem": (("Dasar Hollowhearth. Tidak bisa diambil, hanya diberikan", "The bottom of Hollowhearth. It can't be taken, only given"), ("dengan tangan kosong", "with your hands empty")),
}
CREATURES = {
    "hushcap": ("Kecil, bulat, dan sangat pemalu. Begitu ada langkah cepat, topinya ditarik menutupi telinga dan ia menjadi jamur. Tidak ada yang bisa membuktikan sebaliknya.",
        "Berjinjitlah (Ctrl), lalu berdiri diam dan biarkan ia mendekat. Atau ulurkan sesuatu yang disukainya."),
    "wick": ("Dulu tinggal di dalam lentera, sampai lenteranya padam. Sekarang ia mengejar apa pun yang bersinar dan selalu lupa jalan pulang.",
        "Ia mengikuti cahaya. Lempar percikan sihir (klik kiri dengan tangan kosong) sedikit di depannya, berulang-ulang, sampai ia tiba di lenteranya sendiri yang gelap."),
    "old_hush": ("Sudah tidur di bawah hutan ini sejak sebelum menjadi hutan. Saat pulau meredup ia terbangun kedinginan, dan belum bisa tidur lagi.",
        "Terlalu besar untuk dihangatkan satu penyihir. Bawa empat teman Gloomling untuk bersandar padanya. Lalu bernapaslah bersamanya: tekan E saat lingkaran cahaya paling lebar, lima kali."),
    "umbrel": ("Melayang di laguna Pearlhaven, ikut ke mana pun air mengalir. Ia kehilangan orang-orangnya saat hujan itu, dan sejak saat itu terus terbuka, siapa tahu mereka kembali.",
        "Tidak bisa ditangkap, dan tidak ada yang diinginkannya. Menyelamlah dan temani dia: melayang di sampingnya tanpa terburu-buru sampai ia percaya."),
    "long_tide": ("Setiap musim semi ia datang ke Pearlhaven untuk mendengar lonceng. Lalu loncengnya berhenti. Ia berbaring di dasar laut lepas di timur pulau itu untuk menunggu, dan dingin menyelimutinya seperti salju.",
        "Bertemanlah dengan ketiga umbrel; mereka akan datang menahan kehangatannya. Lalu lempar percikan sihir ke lapisan dingin di punggungnya. Ada lima tempat."),
}

FESTIVALS = {
    "lantern": ("Malam ketika seluruh kota menggantung lentera di sekeliling air mancur.", "The night the whole town hangs lanterns round the fountain."),
    "bloom": ("Bunga-bunga bulan mekar di plaza, dan semua orang memakai mahkota bunga.", "The moonblooms open on the plaza, and everybody wears a crown of flowers."),
    "harvest": ("Pesta ramuan dan jamur.", "A feast of potions and mushrooms."),
    "stars": ("Malam bintang jatuh. Bawa Star Ore.", "The night the stars come down. Bring Star Ore."),
}
GAMES = {"Wisps": "Cahaya kecil", "Petals": "Kelopak", "Mushrooms": "Jamur", "Stars": "Bintang"}
WEATHER = {"clear": ("Cerah", "Clear"), "clouds": ("Berawan", "Cloudy"), "rain": ("Hujan", "Rain"), "breeze": ("Angin kelopak", "Petal wind")}

SECRETS = {
    "grove": ("Tekan E pada jamur besar untuk mendengar lagunya, lalu injak jamur dengan urutan warna yang sama. Lagunya bertambah panjang dua kali. Kalau salah, mereka merajuk sebentar, lalu bisa dicoba lagi.",
        "Press E at the large mushrooms to hear their tune, then tread on them in the same order of colours. It grows longer twice. Get it wrong and they sulk for a moment, then you can try again."),
    "desert": ("Putar cermin satu per satu. Mulai dari yang terkena cahaya, arahkan ke cermin berikutnya, sampai cahayanya jatuh di jam matahari.",
        "Turn the mirrors one at a time. Begin with the one the light already touches, send it on to the next, until it falls on the dial."),
    "lake": ("Naiki batu pijakan pertama di tepi danau, lalu berdiri diam. Batu berikutnya muncul satu per satu selama kamu tenang.", "Step onto the first stone by the shore and stand still. The next ones come up one at a time while you wait on each."),
    "fields": ("Masuk ke lingkaran bunga dan jangan bergerak selama sekitar sembilan detik.", "Step into the ring of flowers and don't move for about nine seconds."),
    "marsh": ("Dengarkan urutan nyanyian kodok, lalu bunyikan lonceng: hijau, merah muda, ungu, emas, biru.", "Listen to the order the frogs sing in, then ring the bells: green, pink, violet, gold, blue."),
}
SECRET_NAMES = {"grove": "Jamur yang mengingat", "desert": "Jam matahari tanpa matahari", "lake": "Batu yang datang kalau kamu menunggu", "fields": "Lingkaran yang membuka untuk yang tenang", "marsh": "Kodok yang bernyanyi berurutan"}

CHAPTERS = ["Kota yang Meredup", "Kehangatan Pinjaman", "Yang Diingat Akar", "Cahaya Milik Kita", "Bagi Rata", "Kata Isolde", "Arah Sebaliknya", "Selamat Malam"]
STEPS = [
    "Tanyakan soal air mancur yang kering di papan serikat, atau tempelkan telingamu ke sana", "Wali kota melihat air mancur menyala. Bicaralah dengan Isolde", "Tanyakan kamar Moira kepada Barnaby di Crescent Inn",
    "Buka peti di kamar Moira, di bagian belakang Crescent Inn", "Tunjukkan jurnal yang robek kepada Thessaly di Quill & Candle", "Pergilah ke pemandian air panas di sisi barat Frostpeak. Tiga batunya bertuliskan Dawn, Noon, dan Night: beri setiap kristal warna langit pada waktu itu",
    "Ambil yang disembunyikan batu-batu itu", "Tunjukkan halaman pertama kepada Isolde",
    "Masih ada empat halaman yang hilang. Tunjukkan yang pertama kepada Thessaly", "Tanyakan 'dengarkan dulu' kepada Fennick di Copper Kettle Lab", "Bawakan Fennick bahan untuk corong pendengar",
    "Temukan bengkel tempa tua di tepi timur Ember Crater. Perhatikan celah-celah yang bernapas, lalu bunyikan lonceng dengan urutan yang sama", "Bengkelnya terbuka. Ambil yang disimpan di dalamnya",
    "Kamu berjanji menceritakan isinya kepada Fennick", "Tuang Moon Potion ke baskom di bengkel tempa tua",
    "Ada yang tumbuh di petak bunga Juniper. Lihatlah", "Tanyakan kepada Sorrel di Starlight Apothecary apa yang menolong akar yang haus", "Buat balsemnya bersama Sorrel, di mejanya di Starlight Apothecary",
    "Temukan Pohon Tetua di Mossveil. Putar batu-batu di depannya sampai cahaya mengalir lewat akar ke pohon", "Rongganya terbuka. Ambil yang digenggam pohon itu", "Tunjukkan halaman ketiga kepada Thessaly di Quill & Candle",
    "Dirikan Waystone di tanah lapang dekat Pohon Tetua",
    "Ucapkan selamat malam di Waystone yang baru", "Orin melihat sesuatu di atas Azure Coast. Cari tahu apa", "Tanyakan kepada Marlow cara masuk ke mercusuar", "Bawakan Marlow bahan untuk minyak lampunya",
    "Nyalakan kesembilan lampu di depan mercusuar. Menyentuh satu lampu mengubah lampu di sebelahnya", "Pintu penjaga terbuka. Ambil yang ditinggalkan di anak tangga", "Orin sebaiknya mendengar ini darimu",
    "Beri mercusuar cahaya buatanmu sendiri",
    "Nettie di Odds & Ends berteriak soal sebuah kotak", "Tanyakan kepada Pim apa yang biasa dibawa ke kuil", "Buat kuenya bersama Pim, di meja toko roti Nan",
    "Temukan gerbang merah di Verdant Bamboo. Tuang air dari cawan ke cawan sampai dua cawan besar masing-masing berisi empat", "Sekarang ada sesuatu di altar. Ambillah", "Bacakan halaman terakhir kepada Isolde",
    "Pergi ke tulang-tulang tua di punggung timur Frostpeak, dan letakkan tanganmu pada kristalnya",
    "Isolde sudah menemukan tongkatnya. Temuilah", "Tanyakan kepada Vesper secepat apa Lantern Festival bisa diadakan", "Bawakan Vesper lentera untuk barisan depan", "Berdirilah bersama Isolde di Lantern Festival",
    "Fennick punya gambar. Isinya kebanyakan panah", "Putar roda di Moon Gate, di bukit sebelah timur padang, sampai ketiga bulan berada di atas", "Ada lubang kunci di bawah cincinnya. Tanyakan kepada Thessaly apa yang cocok",
    "Buat Moon Gate Key di Enchanting Altar dan masukkan ke lubangnya", "Bangun Giving Bowl di samping Moon Gate", "Beri 60 barang untuk Moon Gate. Berdiri di Giving Bowl dan tekan E, atau alirkan dengan pita. Apa saja boleh",
    "Gerbangnya penuh. Isolde yang memegang lentera saat gerbang ditidurkan. Jemputlah",
    "Terbang ke pulau langit terkecil, melewati Ember Crater. Ada yang mengetuk di atas sana", "Suratnya bilang telur itu selalu kedinginan. Odile sedang membuat selimut", "Bawakan Odile bahan untuk selimut yang sangat kecil",
    "Bawa selimut ke telur itu, dengan Ember Coal untuk diselipkan di sekelilingnya", "Ia mengetuk. Sopanlah: ketuk balik sebanyak ketukannya", "Seseorang baru saja meletakkan ember di belakangmu. Berbaliklah",
]

SLOTS = {"hair": "Rambut", "hat": "Topi", "top": "Atasan", "skirt": "Rok & celana", "back": "Jubah", "legs": "Stoking", "feet": "Sepatu", "hands": "Sarung tangan", "neck": "Leher", "eyes": "Kacamata", "extra": "Tambahan"}

# What players may look forward to: [version, name, [what]]. No dates, no story.
ROADMAP = [
    ("0.15", ("Kota yang Bekerja", "A Town at Work"), [
        ("Lebih banyak bagian kota yang bisa dihidupkan lagi lewat Gudang Kota", "More of the town to bring back to life through the Storehouse"),
        ("Menu yang lebih sederhana dan wajah yang lebih hidup", "Simpler menus and livelier faces"),
        ("Ikuti perjalanan kain, dari domba sampai baju festival", "Follow cloth all the way from the sheep to the festival clothes"),
        ("Jalan-jalan baru di Kota Bawah", "More streets in the Lower Town"),
        ("Teman mampir ke rumahmu dan memakai perabotmu", "Friends drop by your house and use your furniture")]),
    ("", ("Nanti", "Later"), [
        ("Tempat baru untuk didatangi, di luar Moonwell", "Somewhere new to travel to, beyond Moonwell"),
        ("Sesudah itu pulau-pulau lain, satu per satu", "After that, more islands, one at a time")]),
]

# Where one can fish (Fishing.WATERS): Indonesian, English
WATERS = {
    "lake": ("Starfall Lake", "Starfall Lake"),
    "river": ("Sungai di dekat Moonwell", "The river by Moonwell"),
    "grove": ("Sungai di dekat Moonlight Grove", "The river by Moonlight Grove"),
    "marsh": ("Misty Marsh", "The Misty Marsh"),
    "fields": ("Muara sungai di dekat Blooming Fields", "The river mouth by the Blooming Fields"),
    "elder": ("Sungai di Mossveil", "The river in Mossveil"),
    "frost": ("Sungai di kaki Frostpeak", "The river below Frostpeak"),
    "coast": ("Azure Coast", "The Azure Coast"),
    "ember": ("Pantai di bawah Ember Crater", "The shore below Ember Crater"),
    "bamboo": ("Pantai di dekat Verdant Bamboo", "The shore by the Verdant Bamboo"),
}
