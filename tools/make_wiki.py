"""Builds the wiki (Indonesian and English) from the game's own data, and can put it on GitHub Pages.

	python tools/make_wiki.py             builds export/wiki
	python tools/make_wiki.py --publish   builds it and pushes it to the gh-pages branch
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from fontTools import subset
from PIL import Image

import wiki_text as W

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "export" / "wiki"
DATA = HERE / "export" / "wiki_data.json"
GODOT = os.path.expandvars(r"%LOCALAPPDATA%\Programs\Godot\bin\godot.cmd")
REPO = "https://github.com/RavellerH/bloomworks"
SITE = "https://ravellerh.github.io/bloomworks/"
NOT_OUT_YET = "0.9.1"    # the last release without the Gloomlings and swimming
esc = html.escape

DATA.parent.mkdir(exist_ok=True)
subprocess.run([GODOT, "--headless", "--path", str(HERE), "-s", "res://tools/wiki_data.gd", "--", str(DATA)], check=True, capture_output=True, timeout=300)
D = json.loads(DATA.read_text(encoding="utf-8"))
ITEMS, RECIPES = D["Factory"]["ITEMS"], D["Factory"]["RECIPES"]
MACHINES = {k: m for k, m in D["Factory"]["MACHINES"].items() if m["category"] != "none"}
CROP = (0.21, 0.205, 0.58)    # the part of the chart that is the island: left, top, how much of it


def on_island(v):
	"""The same places, on that part."""
	if isinstance(v, dict):
		return {k: on_island(x) for k, x in v.items()}
	if isinstance(v, list) and len(v) == 2 and all(isinstance(x, float) for x in v):
		return [(v[0] - CROP[0]) / CROP[2], (v[1] - CROP[1]) / CROP[2]]
	return [on_island(x) for x in v] if isinstance(v, list) else v


D["map"], D["sources"] = on_island(D["map"]), on_island(D["sources"])
SHOPS, WORTH, PEOPLE, SOURCES, MAP = D["Shops"]["LIST"], D["Shops"]["WORTH"], D["people"], D["sources"], D["map"]
DECOR, PIECES, GLOOMS, WEAR = D["Decor"]["ITEMS"], D["Structures"]["PIECES"], D["Gloomlings"]["KINDS"], D["wear"]
PIECES = {i: p for i, p in PIECES.items() if not p.get("hidden")}
SOON = D["version"] == NOT_OUT_YET
used_pictures = set()


class Tongue:
	"""Every page in one language."""

	def __init__(self, i):
		self.i = i
		self.code = ["id", "en"][i]
		self.search = []

	def t(self, id_, en):
		return [id_, en][self.i]

	def w(self, pair):
		return pair[self.i]

	def n(self, x):
		s = f"{x:.2f}".rstrip("0").rstrip(".")
		return s.replace(".", ",") if self.i == 0 else s

	# ---- pieces of a page ----

	def pic(self, name, cls=""):
		used_pictures.add(name)
		return f'<img src="{self.up}img/{name}.png" alt="" width="160" height="160" loading="lazy"{f" class={cls}" if cls else ""}>'

	def item(self, id_, n=None):
		return f'<a class="it" href="{self.here}items/{id_}.html">{self.pic("item_" + id_)}{f"{n} × " if n else ""}{esc(ITEMS[id_]["name"])}</a>'

	def items(self, what):
		return " ".join(self.item(k, n) for k, n in what.items())

	def machine(self, id_):
		return f'<a class="it" href="{self.here}machines/{id_}.html">{self.pic(id_)}{esc(MACHINES[id_]["name"])}</a>'

	def person(self, id_):
		return f'<a class="it" href="{self.here}people/{id_}.html">{self.pic("face_" + id_)}{esc(PEOPLE[id_]["name"])}</a>'

	def shop(self, id_):
		return f'<a href="{self.here}shops.html#{id_}">{esc(SHOPS[id_]["name"])}</a>'

	def region(self, id_):
		return self.w(W.BIOMES[id_][:2]) if W.BIOMES[id_][0] else MAP["biomes"][id_]["name"]

	def price(self, shop, n):
		return f'{n} {self.t("permohonan", "wishes") if shop == "well" else self.t("koin", "coins")}'

	def table(self, head, rows):
		"""head: names, with a leading > for a column of numbers."""
		num = [" class=n" if h.startswith(">") else "" for h in head]
		out = "".join(f'<th scope="col"{r}>{h.lstrip(">")}</th>' for h, r in zip(head, num))
		body = "".join("<tr>" + "".join(f"<td{r}>{c}</td>" for c, r in zip(row, num)) + "</tr>" for row in rows)
		return f'<div class="scroll"><table><thead><tr>{out}</tr></thead><tbody>{body}</tbody></table></div>'

	def facts(self, pairs):
		return "<dl>" + "".join(f"<dt>{k}</dt><dd>{v}</dd>" for k, v in pairs if v) + "</dl>"

	def tile(self, href, name, title, note="", cls=""):
		return f'<li><a href="{self.here}{href}">{self.pic(name, cls)}<b>{esc(title)}</b>{f"<small>{note}</small>" if note else ""}</a></li>'

	def still(self, name, title, note=""):
		return f'<li><div class="tile">{self.pic(name)}<b>{esc(title)}</b>{f"<small>{note}</small>" if note else ""}</div></li>'

	def spoiler(self, title, inside):
		return f'<details><summary>{title}</summary><div class="in">{inside}</div></details>'

	def back(self, slug):
		return f'<a class="back" href="{self.here}{slug}.html">← {self.w(dict(W.NAV)[slug])}</a>'

	def seen(self, name, kind, href, pic=None):
		if pic:
			used_pictures.add(pic)
		self.search.append([name, kind, href, f"img/{pic}.png" if pic else None])

	def page(self, path, title, about, make):
		"""`make` runs once the page knows how deep it lies, so its links come out right."""
		deep = path.count("/")
		self.here, self.up = "../" * deep, "../" * (deep + 1)
		body = make()
		at = path.split("/")[0].removesuffix(".html")
		nav = "".join(f'<a href="{self.here}{s}.html"{" aria-current=page" if s == at else ""}>{self.w(n)}</a>' for s, n in W.NAV)
		other = ["en", "id"][self.i]
		full = f"{title} · Bloomworks Wiki" if path != "index.html" else "Bloomworks: Witch of Moonwell · Wiki"
		text = f"""<!DOCTYPE html>
<html lang="{self.code}" data-root="{self.up}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(full)}</title>
<meta name="description" content="{esc(about)}">
<meta name="theme-color" content="#14111f">
<meta property="og:title" content="{esc(full)}">
<meta property="og:description" content="{esc(about)}">
<meta property="og:image" content="{SITE}shot/01_flight_moonwell.jpg">
<link rel="alternate" hreflang="{self.code}" href="{SITE}{self.code}/{path}">
<link rel="alternate" hreflang="{other}" href="{SITE}{other}/{path}">
<link rel="icon" href="{self.up}img/icon.png">
<link rel="stylesheet" href="{self.up}style.css">
<script src="{self.up}wiki.js" defer></script>
</head>
<body>
<a class="skip" href="#main">{self.t("Langsung ke isi", "Skip to the page")}</a>
<header>
<div class="bar">
<a class="brand" href="{self.here}index.html"><img src="{self.up}img/icon.png" alt="">Bloomworks Wiki</a>
<div class="find"><input type="search" id="find" autocomplete="off" aria-label="{self.t("Cari di wiki", "Search the wiki")}" placeholder="{self.t("Cari barang, mesin, warga…", "Search items, machines, people…")}" data-none="{self.t("Tidak ada yang cocok", "Nothing by that name")}"><div class="found" id="found"></div></div>
<a class="tongue" lang="{other}" hreflang="{other}" href="{self.up}{other}/{path}">{["English", "Bahasa Indonesia"][self.i]}</a>
</div>
<nav aria-label="{self.t("Bagian wiki", "Sections")}">{nav}</nav>
</header>
<main id="main">
{body}
</main>
<footer>
<p>{self.t("Dibuat dari data gamenya sendiri", "Made from the game's own data")}, {self.t("versi", "version")} {D["version"]}. {self.t("Nama barang dan tempat memakai bahasa Inggris, sama seperti di dalam game.", "Names are spelled the way the game spells them.")}</p>
<p><a href="{REPO}/releases">{self.t("Unduh gamenya", "Download the game")}</a> · <a href="{REPO}/issues">{self.t("Laporkan masalah atau kesalahan wiki", "Report a problem or a mistake here")}</a></p>
</footer>
</body>
</html>
"""
		file = OUT / self.code / path
		file.parent.mkdir(parents=True, exist_ok=True)
		file.write_text(text, encoding="utf-8", newline="\n")

	# ---- the pages ----

	def kind(self, id_):
		return "raw" if id_ in SOURCES or id_ in W.FAR else ITEMS[id_]["kind"]

	def write(self):
		t = self.t
		nav = {s: self.w(n) for s, n in W.NAV}
		self.page("index.html", "Bloomworks: Witch of Moonwell", t("Panduan lengkap Bloomworks, game otomasi alkimia yang santai: barang, resep, mesin, peta, dan warga kota.", "The full guide to Bloomworks, a cozy alchemy automation game: items, recipes, machines, the map and the townsfolk."), self.home)
		self.page("start.html", nav["start"], t("Pasang gamenya, kenali tombolnya, dan buat ramuan pertamamu.", "Install the game, learn the keys and brew your first potion."), self.start)
		self.page("items.html", nav["items"], t("Semua barang di Bloomworks.", "Every item in Bloomworks."), self.all_items)
		for id_, d in ITEMS.items():
			self.page(f"items/{id_}.html", d["name"], t(f"Cara mendapatkan dan memakai {d['name']}.", f"Where {d['name']} comes from and what it is for."), lambda: self.one_item(id_))
			self.seen(d["name"], self.w(W.KINDS[self.kind(id_)]), f"items/{id_}.html", f"item_{id_}")
		self.page("machines.html", nav["machines"], t("Semua mesin: biaya, kecepatan, dan resepnya.", "Every machine: cost, speed and recipes."), self.all_machines)
		for id_, d in MACHINES.items():
			self.page(f"machines/{id_}.html", d["name"], self.w(W.MACHINES[id_]), lambda: self.one_machine(id_))
			self.seen(d["name"], t("Mesin", "Machine"), f"machines/{id_}.html", id_)
		self.page("recipes.html", nav["recipes"], t("Semua resep dengan hasil per menit.", "Every recipe, with output per minute."), self.recipes)
		self.page("factory.html", nav["factory"], t("Cara menyusun, memilah, mengalirkan cairan, dan mengirim jauh.", "How to lay out lines, sort, pipe liquids and send things far."), self.factory)
		self.page("calculator.html", nav["calculator"], t("Hitung mesin dan bahan untuk produksi apa pun.", "Work out the machines and ingredients for anything."), self.calculator)
		self.page("world.html", nav["world"], t("Peta pulau, bioma, dan letak setiap bahan.", "A map of the island, its biomes and where everything grows."), self.world)
		for id_, d in MAP["biomes"].items():
			self.seen(d["name"], t("Bioma", "Biome"), f"world.html#{id_}")
		self.page("people.html", nav["people"], t("Warga Moonwell: kesukaan, jadwal, dan romansa.", "The people of Moonwell: what they love, where they are, and romance."), self.all_people)
		for id_, d in PEOPLE.items():
			self.page(f"people/{id_}.html", d["name"], t(f"Hadiah kesukaan dan jadwal {d['name']}.", f"What {d['name']} loves, and where to find them."), lambda: self.one_person(id_))
			if not d["later"]:
				self.seen(d["name"], self.role(id_), f"people/{id_}.html", f"face_{id_}")
		self.page("shops.html", nav["shops"], t("Apa yang dijual dan dibeli tiap toko.", "What every shop sells and buys."), self.shops)
		for id_, d in SHOPS.items():
			self.seen(d["name"], t("Toko", "Shop"), f"shops.html#{id_}")
		self.page("creatures.html", nav["creatures"], t("Gloomling dan cara menenangkannya.", "The Gloomlings, and how to soothe them."), self.creatures)
		for id_, d in GLOOMS.items():
			self.seen(d["name"], t("Makhluk", "Creature"), f"creatures.html#{id_}", "gloom_" + next(iter(d["who"])))
		self.page("calendar.html", nav["calendar"], t("Festival, kunjungan karavan, dan cuaca.", "Festivals, caravan visits and the weather."), self.calendar)
		for d in D["festivals"]:
			self.seen(d["name"], "Festival", f"calendar.html#{d['id']}")
		self.page("building.html", nav["building"], t("Bagian rumah, perabot, dan hiasan.", "House pieces, furniture and decorations."), self.building)
		for id_, d in DECOR.items():
			self.seen(d["name"], t("Dekor", "Decor"), "building.html", f"decor_{id_}")
		self.page("life.html", nav["life"], t("Wajah, kucing, foto, bunga, lahan rumah, dan cara bermain.", "Her face, the cat, photographs, flowers, the home plot and ways to play."), self.life)
		self.page("wardrobe.html", nav["wardrobe"], t("Semua pakaian dan setelan.", "Every garment and ready-made look."), self.wardrobe)
		self.page("story.html", nav["story"], t("Langkah cerita utama dan Rahasia Penjaga, tertutup di balik peringatan spoiler.", "The main story's steps and the Keepers' Secrets, behind spoiler warnings."), self.story)
		self.page("roadmap.html", nav["roadmap"], t("Apa yang akan datang di versi-versi berikutnya.", "What is coming in the next versions."), self.roadmap)
		(OUT / self.code / "search.json").write_text(json.dumps(self.search, ensure_ascii=False), encoding="utf-8")

	def home(self):
		t = self.t
		names = {s: self.w(n) for s, n in W.NAV}
		tiles = [("items", "item_moon_potion", len(ITEMS)), ("machines", "cauldron", len(MACHINES)), ("recipes", "item_astral_elixir", len(RECIPES)), ("factory", "ribbon_sorter", ""), ("calculator", "aether_sieve", ""), ("world", "item_moonbloom", t(f"{len(MAP['biomes'])} bioma", f"{len(MAP['biomes'])} biomes")),
			("people", "face_juniper", sum(not p["later"] for p in PEOPLE.values())), ("shops", "decor_cake_stand", len(SHOPS)), ("creatures", "gloom_button", ""), ("calendar", "item_glowing_lantern", ""),
			("building", "decor_bed", len(PIECES) + len(DECOR)), ("life", "item_sunflower", ""), ("wardrobe", "look_0", ""), ("story", "item_moon_gate_key", t("spoiler tertutup", "spoilers hidden"))]
		shots = [("04b_factory_close", t("Pabrik ramuan", "A potion factory")), ("02_plaza", t("Plaza Moonwell", "The plaza in Moonwell")), ("05_town_night", t("Kota pada malam hari", "The town at night")),
			("08_mossveil", "Mossveil Sanctum"), ("09_sky_islands", t("Pulau-pulau langit", "The sky islands")), ("03_talk_mayor", t("Berbicara dengan wali kota", "Talking to the mayor"))]
		return f"""<div class="hero"><img src="{self.up}shot/01_flight_moonwell.jpg" alt="{t("Penyihir muda terbang naik sapu di atas kota Moonwell", "The young witch on her broom above Moonwell")}">
<div><h1>Bloomworks: Witch of Moonwell</h1><p>{t("Bengkel alkimia nenek, sebuah pulau yang meredup, dan sapu terbang.", "Your grandmother's alchemy workshop, an island that has dimmed, and a broom.")}</p>
<a class="go" href="{REPO}/releases">{t("Unduh untuk Windows", "Download for Windows")}</a><a class="go quiet" href="start.html">{t("Mulai main", "Getting started")}</a></div></div>
<h2>{t("Cari apa?", "What are you looking for?")}</h2>
<ul class="tiles">{"".join(self.tile(s + ".html", p, names[s], n, "face" if s == "people" else "") for s, p, n in tiles)}</ul>
<h2>{t("Tentang gamenya", "About the game")}</h2>
<p>{t("Bloomworks: Witch of Moonwell adalah game otomasi tiga dimensi yang santai. Kamu memetik bahan, menyusun pita terbang dan kuali supaya ramuan dibuat sendiri, lalu membangun rumah, berteman dengan warga, dan mencari tahu kenapa pulau ini meredup. Tidak ada listrik, rasa lapar, atau kalah. Pertarungan kecil hanya ada di Hollowhearth, jauh di bawah gunung, dan bisa dimatikan di pengaturan.",
	"Bloomworks: Witch of Moonwell is a cozy 3D automation game. You gather ingredients, set out ribbons and cauldrons until the potions make themselves, build a house, make friends in town and find out why the island has dimmed. There is no power grid, no hunger and no losing. The only scuffles are in Hollowhearth, deep under the mountain, and a setting turns them off.")}</p>
<div class="shots">{"".join(f'<img src="{self.up}shot/{f}.jpg" alt="{esc(a)}" loading="lazy">' for f, a in shots)}</div>"""

	def roadmap(self):
		t = self.t
		body = f"""<h1>{t("Yang akan datang", "What’s coming")}</h1>
<p class="lead">{t("Rencana bisa berubah, dan lebih baik terlambat daripada terburu-buru. Simpananmu tetap terpakai di setiap versi.", "Plans can change, and late is better than rushed. Your saves carry over to every version.")}</p>
<p>{t("Yang bisa diunduh sekarang", "Out now")}: <a href="{REPO}/releases">{D["version"]}</a></p>"""
		for version, name, what in W.ROADMAP:
			body += f'<h2>{(version + ": ") if version else ""}{self.w(name)}</h2><ul>{"".join(f"<li>{self.w(k)}</li>" for k in what)}</ul>'
		return body

	def start(self):
		t = self.t
		keys = "".join(f"<tr><td><kbd>{esc(k)}</kbd></td><td>{esc(W.KEYS[v] if self.i == 0 else v)}</td></tr>" for k, v in D["help"] if not (SOON and v.startswith("Tiptoe")))
		return f"""<h1>{t("Mulai main", "Getting started")}</h1>
<p class="lead">{t("Dari mengunduh sampai ramuan pertama.", "From the download to your first potion.")}</p>
<h2 id="install">{t("Memasang", "Installing")}</h2>
<ol><li>{t("Unduh berkas zip terbaru dari", "Download the newest zip from the")} <a href="{REPO}/releases">{t("halaman rilis", "releases page")}</a>.</li>
<li>{t("Ekstrak <b>semua</b> isinya ke folder baru.", "Extract <b>all</b> of it into a new folder.")}</li>
<li>{t("Buka <b>Bloomworks.exe</b>, lalu klik <b>Main</b>.", "Open <b>Bloomworks.exe</b> and press <b>Play</b>.")}</li>
<li>{t("Kalau muncul “Windows protected your PC”, pilih <b>More info → Run anyway</b>. Peringatan itu muncul karena gamenya belum ditandatangani secara digital.", "If Windows says “Windows protected your PC”, choose <b>More info → Run anyway</b>. It says so because the game isn't code-signed.")}</li></ol>
<h3>{t("Memperbarui", "Updating")}</h3>
<p>{t("Mulai 0.9.9, zip cukup diunduh sekali. Kalau ada versi baru, jendela kecil sebelum game memberi tahu apa yang baru, dan tombol <b>Perbarui</b> hanya mengunduh bagian yang berubah. Tidak wajib, tetap bisa main tanpa internet, dan simpananmu tidak disentuh.", "From 0.9.9 on you download the zip only once. When there is a newer version, the small window before the game tells you what is new, and <b>Update</b> fetches only what changed. You don't have to, you can play without the internet, and your saves are never touched.")}</p>
<h3>{t("Gamenya langsung menutup?", "It closes at once?")}</h3>
<p>{t("Perbarui driver kartu grafis dulu. Kalau masih terjadi, coba buka <b>Bloomworks (DirectX 12).bat</b>, lalu <b>Bloomworks (ringan).bat</b>. Keduanya ada di folder yang sama.", "Update your graphics driver first. If it still happens, open <b>Bloomworks (DirectX 12).bat</b>, then <b>Bloomworks (ringan).bat</b>, both in the same folder.")}</p>
<h3>{t("Terasa berat?", "Running slowly?")}</h3>
<p>{t("Saat pertama dibuka, game memilih kualitas gambar yang cocok untuk komputermu. Kalau masih berat, tekan <kbd>F10</kbd> sampai tertulis <b>Light</b> atau <b>Feather</b>. Feather dibuat untuk laptop tanpa kartu grafis khusus.", "The first time it opens, the game picks the picture quality that suits your computer. If it is still slow, press <kbd>F10</kbd> until it says <b>Light</b> or <b>Feather</b>. Feather is made for laptops without a graphics card of their own.")}</p>
<h2 id="first">{t("Ramuan pertama", "Your first potion")}</h2>
<ol><li>{t("Petik beberapa", "Pick a few")} {self.item("moonpetal")}{t("di dekat bengkel dengan <kbd>E</kbd>.", "near the workshop with <kbd>E</kbd>.")}</li>
<li>{t("Pasang", "Set a")} {self.machine("gatherer")}{t("tepat di atas petak bunganya. Ia akan memetik sendiri.", "right on the flowers. It does the picking from now on.")}</li>
<li>{t("Sambungkan dengan", "Lead away from it with")} {self.machine("ribbon")}{t("dan tekan <kbd>R</kbd> untuk memutar arahnya. Topi penyihir kecil menunjukkan arahnya: emas keluar, ungu masuk, merah muda sisa.", "and press <kbd>R</kbd> to turn it. Little witch’s hats show the way: gold is out, lilac is in, pink is for leftovers.")}</li>
<li>{t("Di ujungnya, pasang", "At the end, put a")} {self.machine("cauldron")}{t("yang memilih resepnya sendiri.", "which works out the recipe by itself.")}</li>
<li>{t("Pasang dua pita lagi, lalu", "Two more ribbons, then a")} {self.machine("chest")}{t("untuk menampung", "to catch the")} {self.item("moon_potion")}</li></ol>
<h2 id="keys">{t("Tombol", "Keys")}</h2>
<div class="scroll narrow"><table><tbody>{keys}</tbody></table></div>
<h2 id="modes">{t("Creative dan Survival", "Creative and Survival")}</h2>
<p>{t("Game dimulai dalam <b>Creative</b>: semua bangunan gratis. Di <b>Survival</b>, mesin dibayar dengan bahan dari tasmu. Ganti kapan saja dengan <kbd>F8</kbd>. Permintaan warga selalu dibayar dari tas, di kedua mode.", "The game starts in <b>Creative</b>, where building is free. In <b>Survival</b>, machines are paid for out of your bag. Change whenever you like with <kbd>F8</kbd>. What the townsfolk ask for always comes out of your bag, in both.")}</p>
<h2 id="tips">{t("Yang sering ditanyakan", "Good to know")}</h2>
<ul><li>{t("<b>Tidur:</b> pasang <b>Cozy Bed</b> di rumahmu, atau sewa kamar di", "<b>Sleeping:</b> put down a <b>Cozy Bed</b> at home, or take a room at the")} {self.shop("inn")} {t("seharga 12 koin.", "for 12 coins.")}</li>
<li>{t(f"<b>Uang:</b> kamu mulai dengan {D['Shops']['START_COINS']} koin. Jual hasil pabrikmu di", f"<b>Money:</b> you begin with {D['Shops']['START_COINS']} coins. Sell what you make at the")} <a href="shops.html">{t("toko-toko", "shops")}</a>.</li>
<li>{t("<b>Lebih cepat:</b> tiap", "<b>Quicker machines:</b> each")} {self.item("starshard")}{t("di dalam mesin menambah kecepatan 50%, paling banyak tiga.", "in a machine makes it 50% quicker, up to three.")} {self.item("golden_sprout")}{t("menggandakan hasilnya.", "doubles what it makes.")}</li>
<li>{t("<b>Berenang:</b> masuk saja ke danau, sungai, atau laut. <kbd>Shift</kbd> lebih cepat, <kbd>Ctrl</kbd> menyelam tanpa batas napas, <kbd>Space</kbd> naik atau melompat ke tepi, <kbd>F</kbd> memanggil sapu.", "<b>Swimming:</b> just walk into a lake, a river or the sea. <kbd>Shift</kbd> goes faster, <kbd>Ctrl</kbd> dives for as long as you like, <kbd>Space</kbd> comes up or hops out onto a bank, and <kbd>F</kbd> calls your broom.")}{t(" (versi berikutnya)", " (next version)") if SOON else ""}</li>
<li>{t("<b>Mencari bahan:</b> tahan <kbd>U</kbd> dan pilih yang kamu perlukan. Lingkaran cahaya menunjukkan yang terdekat. Di game baru, bahan tersebar di seluruh pulau.", "<b>Looking for something that grows:</b> hold <kbd>U</kbd> and lean toward it. A ring of light shows you the nearest. In a new game they are spread over the whole island.")}</li>
<li>{t("<b>Gudang Kota</b> ada di luar gerbang, di tepi jalan. Antarkan yang dibutuhkan kota, dengan tangan atau lewat pita, dan plaza bertambah isinya sedikit demi sedikit. Tidak ada batas waktu.", "<b>The Town Storehouse</b> is outside the gate, beside the road. Bring what the town needs, by hand or by ribbon, and the plaza fills up a piece at a time. There is no hurry.")}</li>
<li>{t("<b>Salah pasang?</b> <kbd>Z</kbd> membatalkan, klik kanan membongkar.", "<b>Put it in the wrong place?</b> <kbd>Z</kbd> undoes it, right click takes it down.")}</li></ul>"""

	def all_items(self):
		t = self.t
		out = f"""<h1>{t("Barang", "Items")}</h1><p class="lead">{t("Pilih satu untuk melihat cara mendapatkannya, dipakai untuk apa, dan siapa yang menyukainya.", "Choose one to see where it comes from, what it goes into and who loves it.")}</p>
<input type="search" class="filter" data-rows=".tiles li" aria-label="{t("Saring barang", "Filter items")}" placeholder="{t("Saring…", "Filter…")}">"""
		for kind, name in W.KINDS.items():
			mine = [i for i in ITEMS if self.kind(i) == kind]
			if mine:
				out += f'<h2>{self.w(name)}</h2><ul class="tiles">' + "".join(self.tile(f"items/{i}.html", f"item_{i}", ITEMS[i]["name"]) for i in mine) + "</ul>"
		return out

	def one_item(self, id_):
		t = self.t
		it = ITEMS[id_]
		made = [r for r, v in RECIPES.items() if id_ in v["out"] or id_ in v.get("byproduct", {})]
		into = [r for r, v in RECIPES.items() if id_ in v["in"]]
		who = lambda taste: " ".join(self.person(p) for p, v in PEOPLE.items() if id_ in v[taste] and not v["later"])
		where = tools = ""
		if id_ in SOURCES:
			where = ", ".join(f'<a href="{self.here}world.html#{r or "meadow"}">{self.region(r)}</a>' for r in dict.fromkeys(r for r, _ in SOURCES[id_]))
			tools = t("tangan (E)", "hand (E)") + " " + " ".join(self.machine(m) for m, d in MACHINES.items() if "gathers" in d and (not d["gathers"] or id_ in d["gathers"]))
		if id_ == "starshard":
			where = t("Tersebar di seluruh pulau, beberapa di tiap bioma dan di pulau langit", "All over the island: a few in each biome, and some on the sky islands")
		if it["kind"] == "flower":
			land = D["Flowers"]["LANGUAGE"][id_][0]
			where = f'<a href="{self.here}world.html#{land}">{MAP["biomes"][land]["name"]}</a>'
			tools = t("tangan (E)", "hand (E)")
		if id_ == "moon_pearl":
			where = t("Kerang di dasar Starfall Lake dan di dasar laut sekeliling pulau", "Clams at the bottom of Starfall Lake, and on the sea bed all round the island")
		if id_ in W.FAR:
			where = self.w(W.FAR[id_][0])
			tools = self.w(W.FAR[id_][1])
			if id_ in ("copperbloom", "moonsilver"):
				tools += " " + self.machine("crystal_chipper")
		if id_ == "golden_sprout":
			where = t("Tersembunyi, satu di tiap bioma dan satu di pulau langit", "Well hidden: one in each biome and one on a sky island")
		sold = [f"{self.shop(s)} ({self.price(s, price)}, {n}×)" for s, v in SHOPS.items() for what, price, n in v["sells"] if what == "item:" + id_]
		buyers = [self.shop(s) for s, v in SHOPS.items() if id_ in v["buys"]]
		worth = ""
		if id_ in WORTH:
			coins = f"{WORTH[id_]} " + t("koin", "coin" if WORTH[id_] == 1 else "coins")
			worth = f"{coins} {t('di', 'at')} {', '.join(buyers)}" if buyers else f"{coins}, {t('sedikit kurang di', 'a little less at')} {self.shop('stall')}"
		body = f"""{self.back("items")}<div class="top">{self.pic("item_" + id_)}<div><h1>{esc(it["name"])}</h1><span class="chip">{self.w(W.KINDS[self.kind(id_)])}</span></div></div>"""
		body += self.facts([
			(t("Ditemukan di", "Found in"), where),
			(t("Dikumpulkan oleh", "Gathered by"), tools),
			(t("Dijual di", "Sold at"), ", ".join(sold)),
			(t("Harga jual", "Sells for"), worth),
			(t("Sangat disukai", "Loved by"), who("loved")),
			(t("Disukai", "Liked by"), who("liked") or (t("semua orang", "everybody") if it["kind"] in ("treat", "flower") else "")),
			(t("Kurang disukai", "Unwanted by"), who("unwanted")),
			(t("Disukai makhluk", "Creatures that like it"), " ".join(f'<a href="{self.here}creatures.html#{g}">{k["name"]}</a>' for g, k in GLOOMS.items() if id_ in k["likes"])),
		])
		if id_ == "starshard":
			body += f'<p>{t("Pasang di mesin mana pun yang mengumpulkan atau mengolah: arahkan ke mesinnya, tekan E. Tiap Starshard menambah kecepatan 50%, paling banyak tiga. Bongkar mesinnya, dan Starshard kembali ke tasmu.", "Put it in any machine that gathers or makes something: look at it and press E. Each one makes it 50% quicker, up to three. Take the machine down and they come back to your bag.")}</p>'
		if id_ == "golden_sprout":
			body += f'<p>{t("Satu per mesin. Mesin itu menghasilkan dua kali lipat dari bahan yang sama.", "One to a machine. It makes twice as much out of the same ingredients.")}</p>'
		if id_ in ("moon_ribbon", "promise_lantern"):
			body += f'<p>{t("Hadiah untuk", "A gift for")} <a href="{self.here}people.html#romance">{t("romansa", "romance")}</a>. {t("Resepnya harus dipilih sendiri di mesin, supaya jalur otomatis tidak membuatnya tanpa sengaja.", "Its recipe has to be chosen by hand, so that an automatic line never turns into one.")}</p>'
		if made:
			body += f"<h2>{t('Cara membuat', 'How it is made')}</h2>" + self.recipe_table(made)
			if any(id_ in RECIPES[r]["out"] for r in made):
				body += f'<p><a href="{self.here}calculator.html#{id_}">{t("Hitung mesin yang dibutuhkan", "Work out how many machines you need")}</a></p>'
		if into:
			body += f"<h2>{t('Dipakai untuk', 'Goes into')}</h2>" + self.recipe_table(into)
		builds = [m for m, d in MACHINES.items() if id_ in d["cost"]]
		if builds:
			body += f"<h2>{t('Untuk membangun', 'Needed to build')}</h2><p>" + " ".join(self.machine(m) for m in builds) + "</p>"
		return body

	def recipe_table(self, ids, machine=True):
		t = self.t
		head = ([t("Mesin", "Machine")] if machine else []) + [t("Bahan", "In"), t("Hasil", "Out"), ">" + t("Waktu", "Time"), ">" + t("Per menit", "Per minute")]
		rows = []
		for r in ids:
			v = RECIPES[r]
			extra = f' <small>+ {self.items(v["byproduct"])}</small>' if v.get("byproduct") else ""
			rows.append(([self.machine(v["machine"])] if machine else []) + [self.items(v["in"]), self.items(v["out"]) + extra, f'{self.n(v["time"])} {t("dtk", "s")}', self.n(next(iter(v["out"].values())) * 60 / v["time"])])
		return self.table(head, rows)

	def all_machines(self):
		t = self.t
		out = f'<h1>{t("Mesin", "Machines")}</h1><p class="lead">{t("Semuanya berjalan dengan sihir. Tidak perlu listrik.", "They all run on magic. There is no power to supply.")}</p>'
		for c, name in W.CATEGORIES.items():
			out += f'<h2>{self.w(name)}</h2><ul class="tiles">' + "".join(self.tile(f"machines/{m}.html", m, d["name"]) for m, d in MACHINES.items() if d["category"] == c) + "</ul>"
		return out

	def one_machine(self, id_):
		t = self.t
		m = MACHINES[id_]
		courier = {"broom": t("sapu", "broom"), "carriage": t("Kereta Labu", "Pumpkin Carriage"), "raft": t("rakit teratai", "lily raft"), "rail": t("kereta bulan", "moon train")}
		speed = ""
		if "speed" in m:
			speed = f'{self.n(m["speed"])} {t("petak per detik", "cells a second")}'
		elif "span" in m:
			speed = f'{self.n(m["span"])} {t("meter per detik", "metres a second")}'
		body = f"""{self.back("machines")}<div class="top">{self.pic(id_)}<div><h1>{esc(m["name"])}</h1><p class="lead">{self.w(W.MACHINES[id_])}</p><span class="chip">{self.w(W.CATEGORIES[m["category"]])}</span></div></div>"""
		body += self.facts([
			(t("Biaya (Survival)", "Cost (Survival)"), self.items(m["cost"])),
			(t("Mengumpulkan", "Gathers"), (" ".join(self.item(i) for i in m["gathers"]) or t("bahan apa pun", "anything that grows")) if "gathers" in m else ""),
			(t("Hasil", "Output"), f'{self.n(60 / m["interval"])} {t("per menit", "per minute")}' if "interval" in m else ""),
			(t("Kecepatan", "Speed"), speed),
			(t("Muat", "Holds"), f'{m["slots"]} {t("slot, 100 tiap slot", "slots, 100 in each")} ({m["capacity"]})' if "capacity" in m else ""),
			(t("Hanya menerima", "Only takes"), t("cairan", "liquids") if m.get("accepts_kind") == "liquid" else ""),
			(t("Kurir", "Courier"), t(f'{courier[m["courier"]]}, membawa sampai {m["load"]} barang, {self.n(m["pace"])} meter per detik', f'{courier[m["courier"]]}, up to {m["load"]} things at {self.n(m["pace"])} metres a second') if "courier" in m else ""),
		])
		mine = [r for r, v in RECIPES.items() if v["machine"] == id_]
		if mine:
			body += f"<h2>{t('Resep', 'Recipes')}</h2>" + self.recipe_table(mine, False)
			body += f'<p>{t("Mesin memilih resep sendiri dari bahan yang datang. Tekan E untuk menentukan satu resep.", "It chooses by itself from what arrives. Press E to settle on one recipe.")}</p>'
		if id_ == "wishing_well":
			body += f'<p>{t("Setiap permohonan butuh persembahan yang sedikit lebih besar dari sebelumnya, dihitung dari harga koinnya. Yang pertama 40 koin, lalu bertambah 15 tiap kali.", "Every wish wants a little more thrown in than the last, counted in coins. The first takes 40, and each one after that 15 more.")} <a href="{self.here}shops.html#well">{t("Lihat isi sumur", "See what the well gives")}</a>.</p>'
		return body

	def recipes(self):
		t = self.t
		order = list(MACHINES)
		ids = sorted(RECIPES, key=lambda r: order.index(RECIPES[r]["machine"]))
		return f"""<h1>{t("Resep", "Recipes")}</h1><p class="lead">{t("“Per menit” adalah hasil satu mesin tanpa Starshard.", "“Per minute” is what one machine makes without any Starshards.")}</p>
<input type="search" class="filter" data-rows="tbody tr" aria-label="{t("Saring resep", "Filter recipes")}" placeholder="{t("Saring bahan atau hasil…", "Filter by ingredient or product…")}">{self.recipe_table(ids)}"""

	def photo(self, name, id_, en, words=True):
		alt = esc(self.t(id_, en))
		return f'<figure><img src="{self.up}shot/{name}.jpg" alt="{"" if words else alt}" width="1200" height="675" loading="lazy">{f"<figcaption>{alt}</figcaption>" if words else ""}</figure>'

	def factory(self):
		t, m = self.t, self.machine
		load = {k: MACHINES[k] for k in ["broom_post", "carriage_stop", "raft_dock", "moonrail_station"]}
		needs = {"broom_post": t("Dua pos. Terbang di atas apa saja.", "Two posts. It flies over anything."), "carriage_stop": t("Dua halte dan satu kali perjalanan yang kamu kendarai sendiri.", "Two stops, and one trip that you drive yourself."),
			"raft_dock": t("Dua dermaga di tepi air dan satu kali perjalanan yang kamu kemudikan.", "Two docks by the water, and one trip that you steer."), "moonrail_station": t("Dua stasiun yang dihubungkan dengan Moonrail Post, paling jauh 36 meter antar tiang.", "Two stations joined by Moonrail Posts, up to 36 metres apart.")}
		way = {"broom_post": t("Sapu", "Broom"), "carriage_stop": t("Kereta Labu", "Pumpkin Carriage"), "raft_dock": t("Rakit teratai", "Lily raft"), "moonrail_station": t("Kereta bulan", "Moon train")}
		return f"""<h1>{t("Pabrik", "Factory")}</h1><p class="lead">{t("Dari satu kuali sampai jalur yang melintasi seluruh pulau. Tidak ada yang rusak atau meledak kalau salah, jadi coba saja.", "From one cauldron to lines that cross the island. Nothing breaks or blows up when you get it wrong, so try things.")}</p>
{self.photo("line", "Jalur paling sederhana: pengumpul, pita, kuali, pita, peti", "The simplest line: a gatherer, ribbons, a cauldron, more ribbons and a chest")}
<h2 id="line">{t("Menyusun jalur", "Laying out a line")}</h2>
<ul><li>{t("Setiap mesin mengeluarkan hasilnya ke arah ia menghadap. Putar dengan <kbd>R</kbd> sebelum dipasang.", "Every machine hands on what it makes in the direction it faces. Turn it with <kbd>R</kbd> before you set it down.")}</li>
<li>{t("Mesin yang butuh dua bahan boleh diisi dari sisi mana saja. Bahan yang tidak dibutuhkan akan menunggu di pita.", "A machine that needs two ingredients takes them from any side. What it can't use waits on the ribbon.")}</li>
<li>{t("Peti yang menghadap mesin atau pita mengeluarkan isinya sendiri. Buka petinya dengan <kbd>E</kbd> untuk memilih apa yang boleh keluar.", "A chest facing a machine or a ribbon hands its things on by itself. Open it with <kbd>E</kbd> to choose what may leave.")}</li>
<li>{t("Hasil sampingan, seperti", "By-products, such as")} {self.item("petal_residue")}{t("keluar lewat sisi kiri mesin. Kalau di sana tidak ada yang bisa membawanya, langsung masuk tasmu.", "leave by the machine's left side. If nothing there can carry them off, they go into your bag.")}</li>
<li>{t("<kbd>X</kbd> menyalin sebagian pabrik yang sudah jadi.", "<kbd>X</kbd> copies a piece of a factory that already works.")}</li></ul>
<h2 id="sort">{t("Membagi dan memilah", "Sharing out and sorting")}</h2>
{self.photo("sorter", "Smart Splitter memilah tiga barang ke tiga peti", "A Smart Splitter sorting three things into three chests")}
<ul><li>{m("ribbon_splitter")}{t("membagi bergiliran ke depan, kiri, dan kanan. Cocok untuk memberi makan beberapa mesin sekaligus.", "deals things out in turn, ahead, left and right. Good for feeding several machines at once.")}</li>
<li>{m("ribbon_sorter")}{t("menyaring. Tiap cabang diatur untuk satu barang, apa saja, tidak ada, atau luapan. Cabang luapan hanya dipakai saat cabang lain penuh.", "sorts. Set each branch to one item, anything, nothing or overflow. An overflow branch is only used while the others are full.")}</li>
<li>{m("ribbon_merger")}{t("menerima dari belakang, kiri, dan kanan, lalu menyatukannya.", "takes from behind, left and right and makes one ribbon of it.")}</li>
<li>{m("ribbon_lift")}{t("dan", "and")} {m("ribbon_arc")}{t("untuk naik lantai dan melompati jalan atau sungai.", "go up a storey, or leap over roads and rivers.")}</li></ul>
<ul><li>{t("<b>Mesin besar:</b> mesin yang butuh dua bahan atau lebih menempati beberapa petak. Pita masuk lewat pintu-pintu di belakang, dan hasilnya keluar dari pintu depan.", "<b>Large machines:</b> those that take two things or more stand on several squares. Ribbons go in by the doors at the back, and what is made comes out at the front.")}</li>
<li>{t("<b>Menumpuk:</b> peti, koper, tong, dan tangki bisa ditumpuk sampai empat. Yang tidak muat di bawah masuk ke atasnya, dan semuanya keluar dari depan yang paling bawah.", "<b>Stacking:</b> chests, trunks, barrels and cisterns can stand on one another, up to four high. What doesn’t fit below goes into the next one up, and all of it leaves by the front of the lowest.")}</li>
<li>{t("<b>Tanda macet:</b> tanda di atas mesin berarti mesinnya berhenti. Arahkan pandangan ke mesinnya untuk tahu sebabnya.", "<b>Signs:</b> a sign over a machine says that it has stopped. Point at the machine to see why.")}</li></ul>
<h2 id="liquid">{t("Cairan", "Liquids")}</h2>
{self.photo("pipes", "Air dari Cistern lewat pipa kaca, pintu air, dan lorong bawah tanah di bawah pita", "Water from a Cistern, through glass pipe and a sluice gate, then underground beneath a ribbon")}
<p>{t("Cairan boleh naik pita seperti barang lain, tapi", "Liquids may ride a ribbon like anything else, but a")} {m("brook_pipe")}{t("lebih cepat. Pipa yang bersebelahan tersambung sendiri dan mengalir ke arah mana pun yang membutuhkan. Satu saluran hanya untuk satu cairan. Simpan cadangannya di", "is quicker. Pipes side by side join up and run whichever way they are needed. One run of pipe holds one liquid. Keep some by in a")} {m("rain_barrel")}{t("atau", "or a")} {m("cistern")}</p>
<h2 id="far">{t("Mengirim jauh", "Sending things far")}</h2>
<div class="shots">{"".join(f'<img src="{self.up}shot/{f}.jpg" alt="{esc(a)}" loading="lazy">' for f, a in [("carriage", way["carriage_stop"]), ("raft", way["raft_dock"]), ("rail", way["moonrail_station"])])}</div>
{self.table([t("Kurir", "Courier"), t("Bangunan", "Build"), ">" + t("Muatan", "Load"), ">" + t("Kecepatan", "Speed"), t("Yang diperlukan", "What it takes")], [[way[k], m(k), v["load"], f"{self.n(v['pace'])} m/{t('dtk', 's')}", needs[k]] for k, v in load.items()])}
<ul><li>{t("Buka pos, halte, dermaga, atau stasiun dengan <kbd>E</kbd> untuk memilih tujuan dan barang yang dibawa.", "Open a post, stop, dock or station with <kbd>E</kbd> to choose where it goes and what it carries.")}</li>
<li>{t("Bahan khas tiap bioma hanya tumbuh di biomanya, jadi pabrik besar biasanya butuh beberapa kurir.", "Each biome's own resource grows only there, so a big factory will want a few couriers.")}</li>
<li>{t("Untuk dirimu sendiri, pasang dua", "For yourself, raise two")} {m("waystone")}{t("dan berpindah seketika.", "and be there at once.")}</li></ul>
<h2 id="quicker">{t("Lebih cepat, lebih banyak", "Quicker, and more of it")}</h2>
{self.table([t("Cara", "What"), t("Efek", "What it does")], [[self.item("starshard"), t("+50% kecepatan tiap buah, paling banyak tiga per mesin", "50% quicker each, up to three to a machine")], [self.item("golden_sprout"), t("Hasil dua kali lipat, satu per mesin", "Twice as much, one to a machine")],
	[f'<a href="creatures.html">{t("Gloomling yang membantu", "A Gloomling lending a hand")}</a>', t("+25% kecepatan", "25% quicker") + (t(" (versi berikutnya)", " (next version)") if SOON else "")], [t("Pengumpul dan pita tingkat lanjut", "Later gatherers and ribbons"), f'{m("gatherer_mk2")} {m("gatherer_mk3")} {m("ribbon_mk2")} {m("ribbon_mk6")}']])}
<p>{t("Butuh berapa mesin?", "How many machines do you need?")} <a href="calculator.html">{t("Hitung di kalkulator", "Work it out in the calculator")}</a>.</p>"""

	def calculator(self):
		t = self.t
		raw = {}
		for id_ in SOURCES:
			best = next((k for k, d in MACHINES.items() if id_ in d.get("gathers", [])), "gatherer")
			raw[id_] = [best, 60 / MACHINES[best]["interval"]]
		for id_ in [i for r in RECIPES.values() for i in [*r["in"], *r["out"]]]:
			used_pictures.add("item_" + id_)
		data = {"items": {k: v["name"] for k, v in ITEMS.items()}, "machines": {k: v["name"] for k, v in MACHINES.items()}, "recipes": {k: {x: v[x] for x in ["machine", "in", "out", "time"]} for k, v in sorted(RECIPES.items(), key=lambda r: "alternate" in r[1]["tags"])}, "raw": raw,
			"words": {"recipe": t("Resep untuk", "Recipe for"), "left": t("hasil sampingan", "a by-product")}}
		return f"""<h1>{t("Kalkulator produksi", "Production calculator")}</h1><p class="lead">{t("Pilih barang dan jumlahnya per menit. Kalkulator menghitung mesin dan bahan yang dibutuhkan.", "Choose what you want and how much of it a minute. It works out the machines and the ingredients.")}</p>
<div class="sum"><label>{t("Barang", "Item")}<select id="what"></select></label><label>{t("Per menit", "Per minute")}<input type="number" id="rate" min="0" step="1" value="15"></label>
<label>{t("Starshard per mesin", "Starshards in each")}<select id="shards"><option>0</option><option>1</option><option>2</option><option>3</option></select></label><label class="tick"><input type="checkbox" id="sprout">{t("Golden Sprout di semua mesin", "A Golden Sprout in each")}</label></div>
<noscript><p class="note">{t("Kalkulator butuh JavaScript.", "The calculator needs JavaScript.")}</p></noscript>
<h2>{t("Mesin", "Machines")}</h2><div class="scroll"><table><thead><tr><th>{t("Membuat", "Makes")}</th><th class="n">{t("Per menit", "Per minute")}</th><th>{t("Mesin", "Machine")}</th><th class="n">{t("Tepatnya", "Exactly")}</th><th>{t("Dari", "From")}</th></tr></thead><tbody id="made" aria-live="polite"></tbody></table></div>
<h2>{t("Bahan mentah", "Raw materials")}</h2><div class="scroll"><table><thead><tr><th>{t("Bahan", "Material")}</th><th class="n">{t("Per menit", "Per minute")}</th><th>{t("Pengumpul", "Gatherers")}</th></tr></thead><tbody id="bare" aria-live="polite"></tbody></table></div>
<script type="application/json" id="data">{json.dumps(data, ensure_ascii=False)}</script><script src="{self.up}calculator.js" defer></script>"""

	def pin(self, uv, layer, label, inside="", dot=""):
		style = f"left:{uv[0] * 100:.2f}%;top:{uv[1] * 100:.2f}%" + (f";--dot:{dot}" if dot else "")
		return f'<button type="button" class="pin{" dot" if dot else ""}" data-layer="{layer}" style="{style}" aria-label="{esc(label)}">{inside}<span>{esc(label)}</span></button>'

	def world(self):
		t = self.t
		pins = "".join(self.pin(uv, "things", ITEMS[i]["name"], self.pic("item_" + i)) for i, spots in SOURCES.items() for r, uv in spots if "biome" in ITEMS[i] or r == "sky")
		pins += "".join(self.pin(MAP["sights"][k], "sights", self.w(n), dot="#5f8fb0") for k, n in W.SIGHTS.items())
		pins += "".join(self.pin(uv, "finds", ITEMS[k.split(":")[0]]["name"], self.pic("item_" + k.split(":")[0])) for k, uv in MAP["finds"].items() if k.split(":")[0] in ITEMS and not k.startswith("diary_page"))
		pins += "".join(self.pin(uv, "secrets", W.SECRET_NAMES[k] if self.i == 0 else D["Secrets"]["ALL"][k]["name"], dot="#e0668f") for k, uv in MAP["secrets"].items())
		pins += "".join(self.pin(uv, "glooms", next(g["who"][k][0] for g in GLOOMS.values() if k in g["who"]), self.pic("gloom_" + k)) for k, uv in MAP["gloomlings"].items())
		marks = [uv for i, spots in SOURCES.items() for r, uv in spots if "biome" in ITEMS[i] or r == "sky"] + list(MAP["sights"].values()) + list(MAP["places"].values())
		names = ""
		for b in MAP["biomes"].values():
			x, y = b["uv"][0], b["uv"][1] - 0.05
			y = next((v for v in sorted((y + k * 0.004 for k in range(-250, 251)), key=lambda v: abs(v - y)) if not any(abs(m[0] - x) < 0.085 and abs(m[1] - v) < 0.036 for m in marks)), y)
			marks.append([x, y])
			names += f'<div class="name" data-layer="names" style="left:{x * 100:.2f}%;top:{max(y, 0.03) * 100:.2f}%">{b["name"]}</div>'
		names += "".join(f'<div class="name" data-layer="names" style="left:{uv[0] * 100:.2f}%;top:{uv[1] * 100:.2f}%">{n}</div>' for n, uv in MAP["places"].items())
		layers = [("names", t("Nama tempat", "Place names"), 1), ("things", t("Bahan khas bioma", "Biome resources"), 1), ("sights", t("Tempat menarik", "Sights"), 1), ("finds", t("Starshard, Golden Sprout & Moon Pearl (spoiler)", "Starshards, Golden Sprouts & Moon Pearls (spoiler)"), 0),
			("glooms", t("Gloomling (spoiler)", "Gloomlings (spoiler)"), 0), ("secrets", t("Rahasia Penjaga (spoiler)", "Keepers' Secrets (spoiler)"), 0)]
		boxes = "".join(f'<label><input type="checkbox" value="{v}"{" checked" if on else ""}>{n}</label>' for v, n, on in layers)
		body = f"""<h1>{t("Dunia", "World")}</h1><p class="lead">{t("Arahkan penunjuk ke tanda, atau ketuk, untuk melihat namanya.", "Point at a mark, or tap it, to see what it is.")}</p>
<fieldset class="layers" aria-label="{t("Yang ditampilkan di peta", "What the map shows")}">{boxes}</fieldset>
<div class="chart" tabindex="0" role="group" aria-label="{t("Peta pulau", "Map of the island")}"><div class="sheet"><img src="{self.up}shot/island.jpg" alt="{t("Peta pulau dari atas", "The island from above")}" width="1800" height="1200">{names}{pins}</div></div>
<h2>{t("Bioma", "Biomes")}</h2>"""
		for id_, about in W.BIOMES.items():
			mine = [i for i, spots in SOURCES.items() if any(r == id_ for r, _ in spots)]
			body += f'<h3 id="{id_ or "meadow"}">{self.region(id_)}</h3>{self.photo(id_ or "meadow", self.region(id_), self.region(id_), False)}<p>{self.w(about[2:])}</p>' + (f"<p>{' '.join(self.item(i) for i in mine)}</p>" if mine else "")
			if id_ == "sky":
				body += f'<p>{t("Tinggi pulau", "How high they are")}: ' + ", ".join(f'{int(s["y"])} m ({ITEMS[s["resource"]]["name"]})' for s in MAP["sky"].values()) + "</p>"
			if id_ == "grove":
				body += f'<p>{t("Makhluk", "Creatures")}: <a href="creatures.html">{", ".join(k["name"] for k in GLOOMS.values())}</a></p>'
		body += f'''<h2 id="under">{t("Di bawah air", "Under the water")}</h2>{self.photo("under", "Dasar Starfall Lake", "The bottom of Starfall Lake")}
<p>{t("Starfall Lake dan laut di sekeliling pulau bisa diselami. Ada ikan, kebun karang, rumput laut, dan", "Starfall Lake and the sea round the island can be dived. There are fish, coral gardens, kelp, and")} {self.item("moon_pearl")}{t("di dalam kerang yang terbuka.", "lying in open clams.")}</p>'''
		body += self.fishing()
		body += self.spoiler(t("Spoiler: yang tersembunyi di bawah air", "Spoiler: what is hidden down there"), f'''<ul><li>{t("Ada tiga lengkung batu di dasar Starfall Lake. Berenanglah menembus ketiganya, dan danau memberimu", "Three stone arches stand on the bottom of Starfall Lake. Swim through all three, and the lake gives you")} {self.items({"golden_sprout": 1, "starshard": 2})}</li>
<li>{t("Di sebelah barat daya, dekat mercusuar Azure Coast, ada perahu yang tenggelam dengan sebuah peti di sampingnya.", "To the south-west, off the lighthouse on the Azure Coast, lies a sunken boat with a chest beside it.")}</li></ul>{self.photo("boat", "", "", False)}''')
		body += self.spoiler(t("Spoiler: Lonceng Arus di Pearlhaven", "Spoiler: the Tide Bells at Pearlhaven"), f'''<p>{t("Di laguna sebelah barat, sebuah kerang mengembuskan benang cahaya. Tembak loncengnya dengan percikan sihir, atau tekan E, untuk memutar arahnya. Bawa cahayanya melewati ketiga lampu kristal sampai ke anemon. Dari kerang: ke selatan, timur, utara, timur, selatan, lalu selatan lagi.", "In the lagoon to the west a shell breathes out a thread of light. Strike the bells with a spark, or press E, to turn them. Take the light through all three crystal lamps to the anemone. From the shell: south, east, north, east, south, and south again.")}</p>''')
		body += self.spoiler(t("Spoiler: Hutan Gelap di Pearlhaven", "Spoiler: the Dark Forest at Pearlhaven"), f'''<p>{t("Di laguna sebelah utara, tiga ikan cahaya tersesat. Tuntun masing-masing ke kristal yang sewarna.", "In the lagoon to the north three small lights are lost. Lead each to the crystal of its own colour.")}</p><ul>
<li>{t("<b>Emas</b> mengejar percikan sihir. Lempar sedikit di depannya.", "<b>Gold</b> goes after sparks. Throw them a little ahead of it.")}</li><li>{t("<b>Merah muda</b> pemalu. Jaga jarak sekitar enam meter, baru lempar percikan.", "<b>Rose</b> is shy. Keep about six metres away, and then throw your sparks.")}</li>
<li>{t("<b>Biru</b> hanya mengikuti cahaya yang tetap menyala. Bawa", "<b>Blue</b> only follows a light that stays lit. Carry a")} {self.item("glowing_lantern")}{t("di dalam tas.", "in your bag.")}</li></ul>''')
		body += self.spoiler(t("Spoiler: Gerbang Garam", "Spoiler: the Salt Gate"), f'''<p>{t("Pintu Pearl Hall di kota tenggelam dikunci garam. Tiap batu bertulis menggambarkan satu ramuan. Dari kiri ke kanan:", "The doors of the Pearl Hall in the drowned town are held shut by salt. Each stone describes a potion. From left to right:")} {self.item("moon_potion")}{self.item("glowcap_salve")}{self.item("dew_tonic")}</p>''')
		body += self.spoiler(t("Spoiler: Kuali Laut", "Spoiler: the Sea Cauldron"), f'''<p>{t("Setelah ketiga taman berwarna lagi, tuangkan tiga takar dari tiap pewarna ke kuali di dalam Pearl Hall, lalu lempar percikan sihir.", "Once all three gardens have their colour back, pour three measures of each dye into the cauldron inside the Pearl Hall, then throw it a spark.")} {self.item("rose_dye", 3)}{self.item("gold_dye", 3)}{self.item("tide_dye", 3)}</p><p>{t("Sesudahnya kamu berenang 35% lebih cepat, di mana pun.", "After that you swim 35% faster, anywhere.")}</p>''')
		body += self.spoiler(t("Spoiler: Taman Putih di Pearlhaven", "Spoiler: the White Garden at Pearlhaven"), f'''<p>{t("Di laguna sebelah selatan dermaga ada lima karang besar dan sebuah mosaik. Tuangkan pewarna sesuai mosaik. Dua pewarna di satu karang menjadi warna ketiga. Salah tuang tidak apa-apa: Shift+E membilasnya dan mengembalikan pewarnanya.", "In the lagoon south of the pier stand five great corals and a mosaic. Pour the dyes the mosaic shows. Two in one coral make a third colour. A wrong one is no matter: Shift+E rinses it and gives the dye back.")}</p>
{self.table([t("Karang", "Coral"), t("Pewarna", "Dyes")], [[t("Kubah", "The dome"), self.item("rose_dye")], [t("Ranting", "The branches"), self.item("gold_dye")], [t("Pipa", "The pipes"), self.item("gold_dye") + self.item("tide_dye")], [t("Kipas", "The fan"), self.item("rose_dye") + self.item("gold_dye")], [t("Cawan", "The cups"), self.item("rose_dye") + self.item("tide_dye")]])}''')
		body += f'''<h2 id="hollowhearth">{t("Hollowhearth, di bawah gunung", "Hollowhearth, under the mountain")}</h2>
<p>{t("Di balik tambang tua Garrick ada empat lantai. Kuncinya didapat setelah punya", "Behind Garrick's old mine there are four floors. He hands over the key once you have a")} {self.item("storm_lamp")}. {t("Tidak ada yang bisa hilang di bawah sana: kalau lampumu padam, kamu terbangun di lentera terakhir.", "Nothing can be lost down there: if your lamp goes out, you wake by the last lantern.")}</p>
<ul><li>{t("<b>Klik kiri</b> melempar percikan. <b>Tahan klik kanan</b> membuat gelembung.", "<b>Left click</b> throws a spark. <b>Hold right click</b> for a bubble.")}</li>
<li>{t("<b>Pebbler</b> menggelinding. Pantulkan dengan gelembung, atau percik sampai retak.", "<b>Pebblers</b> roll. Bounce them off a bubble, or spark them till they crack.")}</li>
<li>{t("<b>Shellback</b> kebal di punggung. Biarkan menabrak tiang, lalu percik perutnya.", "<b>Shellbacks</b> are hard on top. Let one run into a pillar, then spark it underneath.")}</li>
<li>{t("<b>Drip</b> memadamkan lentera. Nyalakan lagi, dan mereka menghangat.", "<b>Drips</b> put lanterns out. Light them again, and the drips warm up.")}</li>
<li>{t("Di Pengaturan, <b>Quiet caves</b> membuat semuanya jinak.", "In Settings, <b>Quiet caves</b> makes everybody down there friendly.")}</li></ul>'''
		body += f'''<h2 id="mirror">{t("Cermin yang terlambat", "The glass that runs late")}</h2>
<p>{t("Setelah Bab Enam, Odile punya cermin yang memantulkan malam milik orang lain. Terima permintaannya, lalu lihat ke dalam cermin tinggi di dinding kanan Thimble & Thread. Retaknya butuh", "After Chapter Six, Odile has a mirror with somebody else's evening in it. Take her request, then look into the tall glass on the right-hand wall at Thimble & Thread. The crack wants")} {self.item("glass_lens", 2)}{self.item("moon_dew", 4)}{self.item("moon_silk")}.</p>
<p>{t("Ceritanya sekitar satu jam. Tidak ada yang bisa hilang atau habis waktunya, dan kamu boleh pulang lewat cermin kapan saja. Lebih indah kalau dimainkan tanpa membaca petunjuk di bawah.", "The story takes about an hour. Nothing in it can be lost or run out, and the glass will take you home at any time. It is better played without the hints below.")}</p>'''
		body += self.spoiler(t("Petunjuk: di balik cermin", "Hints: behind the glass"), f'''<ul><li>{t("Jalan renda: lihat ke bawah. Yang berwarna emas di air itulah yang kuat diinjak, seperti apa pun rupanya di atas. Jatuh tidak apa-apa.", "The way of lace: look down. What is gold in the water will hold you, whatever it looks like up here. Falling does no harm.")}</li>
<li>{t("Kotak musik: tekan G, lalu tirukan gerakannya sesuai urutan. Di akhir, giliranmu menari apa saja.", "The music box: press G and answer with the same steps, in order. At the end it is your turn, and anything will do.")}</li>
<li>{t("Surat: baca dulu, lalu pilih bunga yang artinya menjawab isi surat itu. Tiap surat punya beberapa jawaban.", "The letters: read them first, then choose a flower whose meaning answers. Each letter has several answers.")}</li>
<li>{t("Gaun: tidak ada warna yang salah. Tanyakan saja kepadanya.", "The dress: no colour is wrong. Ask her.")}</li>
<li>{t("Tengah laut: duduk, dan jangan lakukan apa-apa.", "The middle of the water: sit down, and do nothing.")}</li></ul>''')
		body += self.spoiler(t("Spoiler: kembali ke Cloudmere", "Spoiler: back to Cloudmere"), f'''<ol><li>{t("Setelah Bab Satu, pintu besar sekolah terbuka. Baca nama di samping ranjang lamamu, tanya Tansy, lalu tarik panel yang longgar.", "After Chapter One the great doors open. Read the names by your old bed, ask Tansy, then pull the loose panel.")}</li>
<li>{t("Tanya Hollis, lalu pergi ke rumah kaca. Berdiri di belakang tiap awan dan percik ke arah potnya: abu-abu ke pakis, putih ke lili, kuning ke bunga matahari.", "Ask Hollis, then go to the glasshouse. Stand behind each cloud and spark it toward its pot: grey to the fern, white to the lily, yellow to the sunflowers.")}</li>
<li>{t("Di kelas ramuan, masukkan", "In the potions room, put in")} {self.item("stormglass", 2)}{self.item("moon_dew")}{self.item("moonpetal")}{self.item("glass_jar")}{t(", dengan urutan itu.", ", in that order.")}</li></ol>''')
		body += self.spoiler(t("Spoiler: teka-teki Hollowhearth", "Spoiler: the puzzles of Hollowhearth"), f'''<ol><li>{t("Batu besar berlumut: tuang", "The mossy stone: pour out a")} {self.item("glowcap_salve")}.</li>
<li>{t("Dua lensa: yang pertama diputar tiga kali, yang kedua lima kali.", "The two lenses: turn the first three times, and the second five.")}</li>
<li>{t("Lonceng di depan pintu bundar, dari kiri: 3, 1, 5, 2, 4.", "The bells before the round door, from the left: 3, 1, 5, 2, 4.")}</li>
<li>{t("Batu di tepi air: bicara ke salah satunya, lalu selalu pergi ke batu yang menjawab.", "The stones by the water: speak to any one, then always go to the one that answers.")}</li>
<li>{t("Old Stubborn: percik retakan yang menyala dan lompati gelombangnya, lalu biarkan menabrak dinding, lalu nyalakan keempat tungku.", "The Old Stubborn: spark the glowing cracks and jump its waves, then let it roll into a wall, then light all four braziers.")}</li>
<li>{t("Lantai terakhir baru terbuka setelah halaman terakhir jurnal Moira dibacakan.", "The last floor only opens once the last page of Moira's journal has been read out.")}</li></ol>''')
		return body

	def role(self, id_):
		r = PEOPLE[id_]["role"]
		return W.ROLES[r] if self.i == 0 else r

	def all_people(self):
		t = self.t

		def tiles(ids):
			return '<ul class="tiles">' + "".join(self.tile(f"people/{p}.html", f"face_{p}", PEOPLE[p]["name"], esc(self.role(p)), "face") for p in ids) + "</ul>"
		town = [p for p, v in PEOPLE.items() if not v["caravan"] and not v["later"]]
		return f"""<h1>{t("Warga", "Townsfolk")}</h1><p class="lead">{t("Moonwell punya banyak pembuat, dan semuanya punya kesukaan sendiri.", "Moonwell is a town of makers, and they all have their tastes.")}</p>
<h2>Moonwell</h2>{tiles(town)}
<h2>{t("Karavan Lentera", "The Lantern Caravan")}</h2>{tiles([p for p, v in PEOPLE.items() if v["caravan"]])}
{self.spoiler(t("Spoiler: seseorang yang datang di akhir cerita", "Spoiler: somebody who comes at the end of the story"), tiles([p for p, v in PEOPLE.items() if v["later"]]))}
<h2 id="happenings">{t("Yang terjadi begitu saja", "Things that just happen")}</h2>
<p>{t("Setiap hari ada dua kejadian kecil di kota: layang-layang yang diterbangkan, apel yang tumpah, dua orang yang bermain kartu, seorang pelukis, dan lainnya. Tidak ada tandanya di peta dan tidak ada hadiahnya. Lewati saja, atau berhenti dan tekan E untuk ikut. Saat hujan dan menjelang festival, semuanya tinggal di rumah. Di hari lain ada juga warga yang keluar dari kebiasaannya: toko buku buka siang, penjahit lembur, atau rapat dewan pindah ke air mancur. Tanyakan alasannya. Kamu tetap bisa berbelanja; di meja ada catatan.", "Every day two small things go on in town: somebody has a kite up, somebody has dropped their apples, two people are playing cards, somebody is painting, and more. They aren't marked on the map and nothing is given for them. Walk past, or stop and press E to join in. When it rains, and when a festival is near, everybody stays in. On some days somebody leaves their usual round, too: the bookshop opens late, the tailor works into the night, or the council meets by the fountain. Ask them why. You can still shop; there's a note on the counter.")}</p>
<h2 id="carts">{t("Gerobak dari luar kota", "Carts from out of town")}</h2>
<p>{t("Kalau sebuah bangunan di luar kota sudah kamu bangun lagi, orang dari sana membawa hasilnya ke Moonwell dengan berjalan kaki, dan gerobaknya ikut sendiri di belakang. Mereka berangkat pagi. Kamu boleh duduk di belakang gerobak (E) dan ikut sampai gerbang selatan; berjalan saja untuk turun. Yang datang dari barat lewat jembatan kayu di sungai. Pondok api dan tungku arang terlalu curam untuk gerobak.", "Once you have built up one of the places out in the biomes, somebody from there walks to Moonwell with what they make, and the cart comes along behind by itself. They set out in the morning. You can sit on the back of the cart (E) and ride to the south gate; just walk to get off. Those from the west come over the wooden bridge across the river. The Fire Hut and the Charcoal Kiln are too steep for a cart.")}</p>
<h2 id="friends">{t("Persahabatan", "Friendship")}</h2>
<ul><li>{t("Berbicara menambah sedikit kedekatan sekali sehari.", "Talking warms them a little, once a day.")}</li>
<li>{t("Beri satu hadiah sehari ke tiap orang. Yang <b>sangat disukai</b> bernilai 3, <b>disukai</b> 2, biasa saja 1, dan yang kurang disukai 0. Tidak ada hadiah yang mengurangi persahabatan.", "Give each of them one gift a day. A <b>loved</b> one counts for 3, a <b>liked</b> one 2, anything else 1, and an unwanted one 0. No gift ever costs you a friend.")}</li>
<li>{t("Camilan dari toko disukai semua orang.", "Everybody likes a treat from the shops.")}</li>
<li>{t("Pada 2, 5, dan 8 hati, mereka punya cerita untukmu.", "At 2, 5 and 8 hearts they have something to tell you.")}</li></ul>
<h2 id="romance">{t("Romansa", "Romance")}</h2>
<p>{t("Tidak wajib. Enam pria Moonwell bisa didekati:", "Entirely up to you. Six of Moonwell's men can be courted:")}</p>{tiles(D["Hearts"]["CANDIDATES"])}
<ol><li>{t("Capai 8 hati dan dengarkan cerita ketiganya.", "Reach 8 hearts and hear their third story.")}</li>
<li>{t("Berikan", "Give them a")} {self.item("moon_ribbon")}{t("untuk mulai berpacaran. Setelah itu kalian bisa pergi berdua sekali sehari, sebelum pukul 21.00.", "to begin courting. After that you can go out together once a day, before 21:00.")}</li>
<li>{t("Pada 10 hati, berikan", "At 10 hearts, give them a")} {self.item("promise_lantern")}{t("untuk menikah.", "to marry.")}</li>
<li>{t("Setiap pagi pasanganmu menyiapkan sesuatu yang kecil untukmu.", "Each morning they will have put some little thing aside for you.")}</li></ol>"""

	def fishing(self):
		t = self.t
		rows = "".join(f'<tr><td>{f["name"]}</td><td>{W.WATERS[f["water"]][self.code == "en"]}{t(", dan sungai atau laut lainnya", ", and other rivers or shores") if "also" in f else ""}</td><td>{self.when(f)}</td><td>{t("biasa", "ordinary") if "plain" in f else t("ajaib", "magical")}</td></tr>' for f in D["Fishing"]["KINDS"].values())
		return f'''<h2 id="fishing">{t("Memancing", "Fishing")}</h2>
<p>{t("Ada joran di ujung dermaga rumah perahu, dan sembilan dermaga tua dengan bangku dan joran di sungai dan pantai lain. Duduk dengan E, lempar dengan LMB, dan tunggu pelampungnya tenggelam. Tahan LMB, lalu gerakkan tetikus ke arah ikan berenang supaya ia lebih cepat mendekat. Tidak bisa gagal: ikan yang pergi akan kembali. Tekan R kalau ingin duduk saja dan membiarkan mereka datang sendiri.", "There is a rod at the end of the Boathouse jetty, and nine old landings with a stool and a rod by the other rivers and shores. Sit down with E, cast with LMB, and wait for the ball to go under. Hold LMB, and move the mouse the way the fish is swimming to bring it closer sooner. You can't fail: a fish that swims off comes back. Press R if you would rather just sit there and let them come.")}</p>
<p>{t("Lepaskan ikannya, atau beri nama dan pelihara di Fish Pond atau Aquarium (Tab, Decor). Ikan biasa boleh digoreng di Wood Stove. Ikan ajaib tidak pernah dimakan. Buku ikan ada di jurnal, di bagian Creatures.", "Let it go, or give it a name and keep it in a Fish Pond or an Aquarium (Tab, Decor). An ordinary fish may be fried on a Wood Stove. A magical one is never eaten. The fish book is in the journal, under Creatures.")}</p>
<div class="scroll"><table><tr><th>{t("Ikan", "Fish")}</th><th>{t("Tempat", "Where")}</th><th>{t("Jam", "Hours")}</th><th>{t("Jenis", "Kind")}</th></tr>{rows}</table></div>'''

	def when(self, f):
		a, b = f["hours"]
		clock = lambda h: f"{int(h) % 24:02d}.{int(h % 1 * 60):02d}" if self.code == "id" else f"{int(h) % 24:02d}:{int(h % 1 * 60):02d}"
		hours = self.t("kapan saja", "any time") if (a, b) == (0, 24) else f"{clock(a)}–{clock(b)}"
		return hours + (self.t(", juga saat hujan", ", and when it rains") if "rain" in f else "")

	def one_person(self, id_):
		t = self.t
		p = PEOPLE[id_]
		day = []
		for h, place in p["day"]:
			words = (W.PLACES.get(place) or place.replace("at ", "di ", 1)) if self.i == 0 else place
			if not day or day[-1][1] != words:
				day.append([f"{h:02d}{t('.', ':')}00", words])
		shop = next((s for s, v in SHOPS.items() if v["keeper"] == id_), None)
		quests = [q for q in D["Quests"]["QUESTS"].values() if q["giver"] == id_]
		chips = [self.role(id_)] + ([t("Bisa didekati", "Can be courted")] if id_ in D["Hearts"]["CANDIDATES"] else []) + ([t("Karavan", "Caravan")] if p["caravan"] else [])
		quote = "" if p["later"] else f'<p class="lead" lang="en">“{esc(p["line"])}”</p>'
		body = f"""{self.back("people")}<div class="top">{self.pic("face_" + id_)}<div><h1>{esc(p["name"])}</h1>{quote}{"".join(f'<span class="chip">{esc(c)}</span>' for c in chips)}</div></div>
<h2>{t("Hadiah", "Gifts")}</h2>"""
		body += self.facts([(t("Sangat disukai", "Loves"), " ".join(self.item(i) for i in p["loved"])), (t("Disukai", "Likes"), " ".join(self.item(i) for i in p["liked"])),
			(t("Kurang disukai", "Doesn't want"), " ".join(self.item(i) for i in p["unwanted"])), (t("Toko", "Shop"), self.shop(shop) if shop else "")])
		body += f'<h2>{t("Jadwal harian", "Where to find them")}</h2>'
		if p["caravan"]:
			body += f'<p>{t("Hanya saat karavan berkemah. Lihat", "Only while the caravan is camped here. See the")} <a href="{self.here}calendar.html#caravan">{t("kalender", "calendar")}</a>.</p>'
		body += self.table([t("Mulai", "From"), t("Tempat", "Place")], day)
		if quests:
			again = f' <span class="chip">{t("berulang", "repeatable")}</span>'
			body += f'<h2>{t("Permintaan", "Requests")}</h2>' + self.table([t("Permintaan", "Request"), t("Yang dibutuhkan", "Needs")], [[esc(q["title"]) + (again if q["repeatable"] else ""), self.items(q.get("parts") or q["need"]) or t("Dicari, bukan dikumpulkan", "Something to be found")] for q in quests])
		if id_ in D["Hearts"]["KEEPSAKES"]:
			body += f'<h2>{t("Hadiah pagi setelah menikah", "In the morning, once married")}</h2><p>{self.items(D["Hearts"]["KEEPSAKES"][id_])}</p>'
		return body

	def ware(self, what):
		kind, id_ = what.split(":", 1)
		if kind == "item":
			return self.item(id_)
		if kind == "decor":
			return f'<span class="it">{self.pic("decor_" + id_)}{esc(DECOR[id_]["name"])}</span>'
		if kind == "wear":
			slot, piece = id_.split(":")
			return f'<span class="it">{self.pic(f"wear_{slot}_{piece}")}{esc(WEAR["slots"][slot][1][piece][0])}</span>'
		if kind == "look":
			return f'<span class="it">{self.pic("look_" + id_)}{esc(WEAR["looks"][int(id_)][0])}</span>'
		if kind == "dyes":
			return f'{esc(D["Shops"]["DYES"][id_][0])} ({self.t("tujuh warna untuk lemari baju", "seven colours for the wardrobe")})'
		return self.w(W.SERVES[id_]) if kind == "serve" else self.w(W.MAP_WARE)

	def shops(self):
		t = self.t
		fresh = D["Shops"]["FRESH"]
		body = f"""<h1>{t("Toko", "Shops")}</h1><p class="lead">{t("Kalau penjaganya sedang pergi, tinggalkan saja koinnya di meja.", "If the keeper is out, leave your coins on the counter.")}</p>
<ul><li>{t(f"Tiap toko membayar penuh untuk {fresh} buah pertama dari satu jenis barang per hari. Setelah itu setengahnya.", f"A shop pays in full for the first {fresh} of one thing each day, and half after that.")}</li>
<li>{t("Lapak Marlow membeli apa saja, dengan 75% harga.", "Marlow's barrow buys anything at all, for 75% of the price.")}</li>
<li>{t("Bibit, pola perabot, topi, setelan, dan pewarna cukup dibeli sekali.", "Seeds, furniture patterns, hats, looks and dyes are bought once and yours for good.")}</li></ul>"""
		for id_, s in SHOPS.items():
			body += f'<h2 id="{id_}">{esc(s["name"])}</h2>'
			body += f'<p>{t("Penjaga", "Keeper")}: {self.person(s["keeper"])}</p>' if s["keeper"] else f'<p>{t("Dibayar dengan permohonan dari", "Paid for with wishes from a")} {self.machine("wishing_well")}</p>'
			coin = t("Permohonan", "Wishes") if id_ == "well" else t("Koin", "Coins")
			body += self.table([t("Dijual", "For sale"), ">" + t("Jumlah", "How many"), ">" + coin], [[self.ware(w), n, p] for w, p, n in s["sells"]])
			if s["buys"]:
				body += f'<p><b>{t("Membeli", "Buys")}:</b> ' + " ".join(self.item(i) for i in s["buys"]) + "</p>"
		return body

	def creatures(self):
		t = self.t
		body = f'<h1>{t("Makhluk", "Creatures")}</h1><p class="lead">{t("Gloomling adalah gumpalan kehangatan yang terlepas saat pulau meredup. Mereka tidak jahat, hanya kedinginan dan tersesat. Mereka ditenangkan, bukan dilawan.", "Gloomlings are clumps of warmth that came loose when the island dimmed. They aren’t bad, only cold and lost. They are soothed, never fought.")}</p>'
		if SOON:
			body += f'<p class="note">{t(f"Gloomling belum ada di versi {NOT_OUT_YET} yang bisa diunduh. Mereka datang di versi berikutnya.", f"The Gloomlings aren’t in version {NOT_OUT_YET}, the one you can download now. They come with the next one.")}</p>'
		body += f'<p>{t("Mereka muncul setelah Bab 1 selesai. Semuanya boleh dilewati.", "They come out once Chapter One is over, and you can leave them be if you like.")}</p>'
		for id_, k in GLOOMS.items():
			nature, how = W.CREATURES[id_] if self.i == 0 else (k["nature"], k["how"])
			body += f'<h2 id="{id_}">{k["name"]}</h2><p>{nature}</p>'
			body += self.facts([(t("Tempat", "Lives in"), f'<a href="world.html#{k["biome"]}">{MAP["biomes"][k["biome"]]["name"]}</a>'), (t("Kesukaan", "Likes"), " ".join(self.item(i) for i in k["likes"]))])
			if id_ in ("old_hush", "long_tide"):
				body += self.spoiler(t("Lihat rupanya setelah tenang", "See it once it has been soothed"), self.photo(id_, "", "", False))
			body += self.spoiler(t("Cara menenangkannya", "How to soothe it"), f"<p>{how}</p>")
			body += '<ul class="tiles">' + "".join(self.still("gloom_" + w, n) for w, (n, _) in k["who"].items()) + "</ul>"
		return body + f"""<h2>{t("Setelah menjadi teman", "Once you are friends")}</h2>
{self.photo("friend_broom", "Button ikut naik sapu", "Button along for the ride")}
<ul><li>{t("<b>Pulang bersamamu:</b> tekan E, dan ia menunggu di dekat tempat tidurmu.", "<b>Home with you:</b> press E, and it will be waiting by your bed.")}</li>
<li>{t("<b>Ikut jalan-jalan:</b> tekan Shift+E. Satu teman sekali jalan, dan ia juga ikut naik sapu.", "<b>Along for the walk:</b> press Shift+E. One friend at a time, and yes, on the broom.")}</li>
<li>{t("<b>Membantu mesin:</b> buka mesin dengan E dan pilih teman. Mesin itu bekerja 25% lebih cepat.", "<b>A hand at the machines:</b> open a machine with E and choose a friend. It works 25% quicker.")}</li></ul>"""

	def calendar(self):
		t = self.t
		first, every, c = D["Festival"]["FIRST"], D["Festival"]["EVERY"], D["Caravan"]
		clock = lambda h: f"{int(h):02d}{t('.', ':')}{int(h % 1 * 60):02d}"
		rows = [[f'<a href="#{f["id"]}">{f["name"]}</a>', ", ".join(str(first + every * (k + 4 * n)) for n in range(3)) + "…", f'{clock(f["opens"])}–{clock(f["closes"])}'] for k, f in enumerate(D["festivals"])]
		body = f"""<h1>{t("Kalender", "Calendar")}</h1><p class="lead">{t("Satu hari di pulau berlangsung 20 menit.", "A day on the island lasts 20 minutes.")}</p>
<h2>{t("Festival", "Festivals")}</h2><p>{t(f"Festival pertama jatuh pada hari ke-{first}, lalu setiap {every} hari. Keempatnya bergiliran.", f"The first festival falls on day {first}, then there is one every {every} days. The four take turns.")}</p>
{self.table(["Festival", t("Hari ke-", "Days"), t("Jam", "Hours")], rows)}"""
		for f in D["festivals"]:
			n = f["offer"].get("amount", 1)
			word = W.GAMES[f["game"]["word"]] if self.i == 0 else f["game"]["word"]
			body += f'<h3 id="{f["id"]}">{f["name"]}</h3><p>{self.w(W.FESTIVALS[f["id"]])} {t("Bawa", "Bring")} {self.item(f["offer"]["item"], n if n > 1 else None)}</p>'
			body += self.table([t("Berapa kali diberikan", "Times given"), t("Hadiah", "Gift")], [[k, self.items(v)] for k, v in f["offer"]["gifts"].items()])
			body += self.table([t("Permainan: tangkap ", "The game: catch ") + word.lower(), t("Hadiah", "Gift")], [[k, self.items(v)] for k, v in f["game"]["gifts"].items()])
		visits = ", ".join(f'{c["FIRST_DAY"] + c["EVERY"] * k}–{c["FIRST_DAY"] + c["EVERY"] * k + c["STAY"] - 1}' for k in range(4))
		body += f"""<h2 id="caravan">{t("Karavan Lentera", "The Lantern Caravan")}</h2><p>{t(f"Berkemah di luar gerbang selatan pada hari ke-{visits}, dan seterusnya. Datang pukul {clock(c['ARRIVES'])} dan pergi pukul {clock(c['LEAVES'])} di hari terakhir. Mereka menukar barang, bukan memakai koin.", f"Camps outside the south gate on days {visits}, and so on. They arrive at {clock(c['ARRIVES'])} and leave at {clock(c['LEAVES'])} on the last day. They barter; they don't take coins.")}</p>
{self.facts([(t("Mereka mencari", "They want"), " ".join(self.item(i) for i in c["WANTS"])), (t("Mereka membawa", "They carry"), " ".join(self.item(i) for i in c["WARES"])), (t("Harga peta Kito", "Kito's maps cost"), self.items(c["MAP_PRICE"]))])}
<h3>{t("Pesanan besar", "Big orders")}</h3>{self.table([t("Pesanan", "Order"), t("Yang diminta", "Wants"), t("Balasannya", "Gives")], [[esc(o["title"]), self.items(o["need"]), self.items(o["gives"])] for o in c["ORDERS"]])}
<h2 id="weather">{t("Cuaca", "Weather")}</h2><p>{t("Cuaca berganti tiap empat jam game dan tidak pernah mengganggu pabrik. Pagi hari kadang berkabut, dan hari festival tidak pernah hujan.", "The weather turns every four game hours and never troubles a factory. Some mornings are misty, and it has never rained on a festival.")}</p>
{self.table([t("Cuaca", "Weather"), ">" + t("Peluang", "Chance")], [[self.w(W.WEATHER[k]), f"{round(v * 100)}%"] for k, v in D["Weather"]["CHANCE"].items()])}"""
		return body

	def building(self):
		t = self.t
		sold = {w.split(":")[1]: f"{self.shop(s)}, {self.price(s, p)}" for s, v in SHOPS.items() for w, p, _ in v["sells"] if w.startswith("decor:")}
		tiles = lambda what, prefix: '<ul class="tiles">' + "".join(self.still(prefix + id_, d["name"], sold.get(id_, "") if prefix else "") for id_, d in what) + "</ul>"
		mats = ", ".join(m["name"] for m in D["Structures"]["MATERIALS"].values())
		return f"""<h1>{t("Rumah & dekor", "House & decor")}</h1><p class="lead">{t("Semua bagian rumah dan hiasan gratis dipasang, juga di Survival. Buka katalog dengan Tab.", "House pieces and decorations are free to put down, in Survival as well. Open the catalog with Tab.")}</p>
<ul><li>{t(f"Bahan dinding: {mats}. Warna dan motifnya bisa dicat dengan <kbd>P</kbd>.", f"Walls come in {mats}. Paint them, and give them patterns, with <kbd>P</kbd>.")}</li>
<li>{t("<b>House</b> di katalog mendirikan satu rumah utuh: tahan, tarik persegi di tanah, lalu lepas. Pintunya menghadap jalan (<kbd>R</kbd> memindahkannya), dan tangga batu muncul sendiri di lereng. Setiap bagiannya masih bisa diubah.", "<b>House</b> in the catalog puts up a whole house: hold, drag a rectangle on the ground, and let go. Its door faces the path (<kbd>R</kbd> moves it), and on a slope it gets stone stairs. Every part can still be changed.")}</li>
<li>{t("<kbd>X</kbd> menyalin sebagian pabrik, <kbd>Z</kbd> membatalkan.", "<kbd>X</kbd> copies a piece of a factory, and <kbd>Z</kbd> undoes.")}</li>
<li>{t("Kursi bisa diduduki, dan Cozy Bed bisa dipakai tidur.", "Chairs are for sitting on, and the Cozy Bed is for sleeping in.")}</li>
<li>{t("Banyak benda lain bisa dipakai dengan <kbd>E</kbd>: baca buku, putar piringan hitam, hangatkan tangan, buat minuman hangat. <kbd>Shift</kbd>+<kbd>E</kbd> untuk memindahkan.", "A good many other things can be used with <kbd>E</kbd>: read a book, put a record on, warm your hands, make something hot. <kbd>Shift</kbd>+<kbd>E</kbd> moves them.")}</li>
<li>{t("Teman dengan 3 hati atau lebih bisa bertamu. Ajak saat mengobrol dengan <kbd>V</kbd>, atau undang beberapa sekaligus lewat Mailbox. Cukup sediakan kursi atau sofa.", "Friends with 3 hearts or more will come over. Ask them while you talk, with <kbd>V</kbd>, or write to a few at once from a Mailbox. All they need is a chair or a sofa.")}</li></ul>
<h2>{t("Bagian rumah", "House pieces")}</h2>{tiles(PIECES.items(), "")}
<h2>{t("Perabot dan hiasan", "Furniture and decorations")}</h2>{tiles([(k, v) for k, v in DECOR.items() if k not in sold], "decor_")}
<h2>{t("Dari toko", "From the shops")}</h2><p>{t("Beli polanya sekali, lalu pasang sebanyak yang kamu mau. Petak bunga tumbuh dari bibit dalam sekitar sehari.", "Buy the pattern once and put down as many as you like. Flower beds come up from seed in about a day.")}</p>{tiles([(k, v) for k, v in DECOR.items() if k in sold], "decor_")}"""

	def life(self):
		t = self.t
		mean = {"lavender": "Istirahatlah. Tidak apa-apa.", "sunflower": "Aku bangga padamu.", "rose": "Kamu berarti bagiku.", "snowdrop": "Nanti akan membaik.", "sea_thrift": "Aku tidak akan ke mana-mana.",
			"forget_me_not": "Aku ingat. Kamu tidak perlu mengulangnya.", "poppy": "Terima kasih. Untuk semuanya.", "blossom": "Mari mulai lagi dari sini.", "moonpetal": "Aku mendengarkan.", "moonbloom": "Rahasiamu aman denganku."}
		rows = "".join(f'<tr><td>{self.item(f)}</td><td>{esc(mean[f] if self.i == 0 else v[2])}</td></tr>' for f, v in D["Flowers"]["LANGUAGE"].items())
		return f"""<h1>{t("Keseharian", "Everyday life")}</h1>
<p class="lead">{t("Semua yang bukan pabrik.", "Everything that isn’t the factory.")}</p>
<h2 id="ways">{t("Dua cara bermain", "Two ways to play")}</h2>
<ul><li>{t("<b>At my ease:</b> membangun gratis, dan semua mesin terbuka dari awal.", "<b>At my ease:</b> building is free, and every machine is there from the start.")}</li>
<li>{t("<b>Step by step:</b> membangun memakai bahan dari tas, dan mesin yang lebih bagus terbuka seiring cerita.", "<b>Step by step:</b> building costs what is in your bag, and finer machines open up as the story goes on.")}</li></ul>
<h2 id="cloudmere">{t("Cloudmere", "Cloudmere")}</h2>
<p>{t("Permainan baru dimulai di sekolah sihir di atas awan, pada hari kelulusanmu. Temui kepala sekolah, ambil sapumu di teras peluncuran, lalu ikuti lima cincin cahaya ke bawah. Tekan Backspace untuk langsung ke Moonwell. Setelah itu, cincin cahaya di atas lahan rumahmu membawamu kembali ke atas; untuk pulang, terbanglah menembus awan.", "A new game begins at a school of magic above the clouds, on the day you finish. See the headmistress, fetch your broom from the landing terrace, and follow five rings of light down. Backspace goes straight to Moonwell. Afterwards the ring of light over your plot takes you back up; to go home, fly down through the clouds.")}</p>
<h2 id="home">{t("Lahan rumahmu", "Your own plot")}</h2>
<p>{t("Di antara padang bengkel dan danau ada lahan berpagar dengan namamu di gerbangnya. Rumah boleh dibangun di mana saja, tapi di sini mesin tidak bisa masuk, kecuali peti.", "Between the workshop meadow and the lake there is a plot with a fence round it and your name by the gate. You can build a house anywhere, but no machine can stand here, except for chests.")}</p>
<h2 id="cat">{t("Kucing", "The cat")}</h2>
<p>{t("Setelah ramuan pertamamu, seekor kucing muncul di dekat kotak surat. Ulurkan tangan (E) tiga kali, dan ia akan memilihmu. Ia ikut berjalan, naik di depan sapu, dan kadang berhenti menatap sesuatu yang tersembunyi. Nama, bulu, dan pakaiannya diatur lewat lemari (C).", "After your first potion a cat turns up by the letterbox. Hold out your hand (E) three times and it will make up its mind. It walks with you, rides on the front of the broom, and now and then stops to look at something that is hidden. Its name, coat and clothes are in the wardrobe (C).")}</p>
<h2 id="meetings">{t("Janji bertemu", "Being asked along")}</h2>
<p>{t("Sepuluh warga akan mengajakmu bertemu, pada 3 dan 6 hati. Tempat dan jamnya tertulis di jurnal, dan ajakan itu tidak pernah kedaluwarsa. Tidak ada jawaban yang salah, tapi mereka mengingatnya.", "Ten of the townsfolk will ask you to come and meet them, at 3 and at 6 hearts. The place and the hours are in your journal, and an invitation never runs out. No answer is wrong, but they remember it.")}</p>
<h2 id="friends">{t("Perhatian teman", "What friends do")}</h2>
<p>{t("Teman memperhatikan baju barumu (2 hati), menanyakan kabarmu dan mengingat jawabannya (3 hati), dan sesekali menyimpankan sesuatu untukmu (5 hati). Tidak ada yang diminta kembali.", "Friends notice when you have something new on (2 hearts), ask how you are and remember what you said (3 hearts), and now and then put something by for you (5 hearts). None of it asks for anything back.")}</p>
<h2 id="wand">{t("Tongkat di rumah", "The wand about the house")}</h2>
<ul><li>{t("Tanpa alat di tangan, klik kiri ke lampu atau perapian untuk memadamkan dan menyalakannya.", "With no tool in hand, left-click a lamp or a fire to put it out or light it.")}</li><li>{t("Klik kiri ke petak bunga untuk menyiramnya. Sekali sehari, tanamannya tumbuh enam jam lebih cepat.", "Left-click a flower bed to water it. Once a day it gets six hours ahead.")}</li><li>{t("Klik kiri ke tempat tidur, dan seluruh kamar merapikan diri.", "Left-click the bed, and the whole room tidies itself.")}</li></ul>
<h2 id="wheel">{t("Roda sihir", "The wheel of small spells")}</h2>
<p>{t("Tahan <kbd>Alt</kbd>, arahkan mouse, lalu lepas: cahaya, camilan, hujan kelopak, kembang api, kupu-kupu, lagu, payung, atau memanggil kucing. Tidak ada yang wajib. Sesekali ia ingin sesuatu yang hangat atau manis; kalau dituruti, langkahnya jadi ringan, dan kalau tidak, tidak apa-apa.", "Hold <kbd>Alt</kbd>, lean the mouse, let go: a light, a snack, petals, a firework, butterflies, a tune, an umbrella, or the cat. None of it is needed. Now and then she fancies something warm or sweet; see to it and her feet feel light, or don’t, and nothing comes of it.")}</p>
<p>{t("Mantra besar dipelajari di tempat-tempat yang jauh. Begitu dikuasai, ia muncul sendiri di roda ini.", "The great spells are learned in places a long way off. Once she has one, it joins the wheel by itself.")}</p>
<h2 id="graces">{t("Gestur dan waktu untuk diri sendiri", "Graces, and time to herself")}</h2>
<p>{t("<kbd>G</kbd> membuka gestur: membungkuk anggun, berputar, melambai, meniup ciuman, dan cara berdiri. Warga di dekatnya membalas. Meja rias (sisir, riasan, parfum, baju malam) dan bak busa ada di bagian Decor, begitu juga teko teh untuk mengundang sampai tiga teman, sekali sehari.", "<kbd>G</kbd> opens the graces: a curtsy, a twirl, a wave, a kiss blown, and how she stands. Whoever is near answers. The dressing table (brush, make-up, scent, night things) and the bubble bath are under Decor, and so is the tea set, for asking up to three friends, once a day.")}</p>
<h2 id="seasons">{t("Musim", "Seasons")}</h2>
<p>{t("Ada empat musim: Lantern, Blossom, Harvest, dan Starlight. Masing-masing berakhir dengan festivalnya. Pohon, hiasan pintu, baju warga, dan cahaya ikut berganti; pabrik tidak terpengaruh.", "There are four: Lantern, Blossom, Harvest and Starlight Season, each ending with its festival. The trees, what stands by the doors, people’s clothes and the light all change with them; the factory doesn’t mind.")}</p>
<h2 id="flowers">{t("Bunga dan buket", "Flowers and bouquets")}</h2>
<p>{t("Bunga liar dipetik dengan tangan dan tumbuh lagi keesokan paginya. Tiga tangkai menjadi buket: bicaralah dengan seseorang, pilih hadiah (G), lalu Tie a bouquet. Tiap warga punya satu kalimat yang paling ingin mereka dengar.", "Wild flowers are picked by hand and are back the next morning. Three stems make a bouquet: talk to somebody, choose a gift (G), then Tie a bouquet. Everybody has one thing they most need to be told.")}</p>
<table><tr><th>{t("Bunga", "Flower")}</th><th>{t("Artinya", "What it says")}</th></tr>{rows}</table>
<h2 id="photos">{t("Foto dan buku kenangan", "Photographs and the scrapbook")}</h2>
<p>{t("Tekan K untuk memotret: pilih pose, ekspresi, dan cahaya. Hasilnya masuk ke Scrapbook di jurnal (J), bersama foto malam-malam penting yang tersimpan sendiri, surat, dan bunga pertama dari tiap jenis.", "Press K for the camera: choose a pose, a face and a light. The pictures go into the Scrapbook in your journal (J), with the evenings that keep themselves, your letters, and the first of every flower.")}</p>"""

	def wardrobe(self):
		t = self.t
		sold = {w.split(":", 1)[1]: f"{self.shop(s)}, {self.price(s, p)}" for s, v in SHOPS.items() for w, p, _ in v["sells"] if w.startswith(("wear:", "look:"))}
		sold["hat:pearl"] = t("dibuat Wren dari Moon Pearl", "made by Wren, from Moon Pearls")
		body = f"""<h1>{t("Busana", "Wardrobe")}</h1><p class="lead">{t("Tekan C kapan saja. Semua potongan bisa dipadukan, dan tiap potong punya dua warna.", "Press C whenever you like. Everything goes with everything, and each garment is dyed in two colours.")}</p>
<p>{t("Di sini juga wajahnya diatur: warna kulit, mata, alis, ekspresi, riasan, bintik, dan namanya. Permainan baru dimulai dari sini.", "Her face is here too: skin, eyes, brows, expression, make-up, freckles and her name. A new game begins here.")}</p>
<h2>{t("Setelan jadi", "Ready-made looks")}</h2><ul class="tiles">{"".join(self.still(f"look_{i}", l[0], sold.get(str(i), "")) for i, l in enumerate(WEAR["looks"]) if i < 21 or l[0] == "School Robe")}</ul>"""   # from 21 on, each is the end of a story
		for slot, (name, pieces) in WEAR["slots"].items():
			mine = [self.still(f"wear_{slot}_{p}", v[0], sold.get(f"{slot}:{p}", "")) for p, v in pieces.items() if p not in ("bloom", "dusk", "shawl", "fall", "rider", "leaf", "feather", "quince", "every") and (HERE / f"assets/ui/icons/wear_{slot}_{p}.png").exists()]
			body += f'<h2>{esc(W.SLOTS[slot] if self.i == 0 else name)}</h2><ul class="tiles">{"".join(mine)}</ul>'
		return body

	def story(self):
		t = self.t
		steps = D["Chapter"]["STEPS"]
		assert len(steps) == len(W.STEPS), "a story step has no translation"
		body = f"""<h1>{t("Cerita", "Story")}</h1><p class="note">{t("Halaman ini berisi <b>spoiler</b>. Semuanya tertutup sampai kamu membukanya, jadi buka hanya bagian yang membuatmu buntu.", "This page holds <b>spoilers</b>. Everything stays shut until you open it, so open only the part you are stuck on.")}</p>
<p>{t("Langkah berikutnya selalu tertulis di bawah jam, dan tanda merah muda di peta dunia (<kbd>N</kbd>) menunjukkan tempatnya.", "Your next step is always written below the clock, and a rose-coloured mark on the world map (<kbd>N</kbd>) shows you where.")}</p><h2>{t("Bab demi bab", "Chapter by chapter")}</h2>"""
		for k, ch in enumerate(D["Chapter"]["CHAPTERS"]):
			lines = ""
			for n, s in enumerate(steps):
				if s.get("chapter", 0) == k:
					lines += f'<li>{W.STEPS[n] if self.i == 0 else esc(s["goal"])}'
					lines += f'<br>{t("Bawa", "Bring")}: {self.items(s["need"])}' if s.get("need") else ""
					lines += f'<br>{t("Dapat", "You get")}: {self.items(s["gives"])}' if s.get("gives") else ""
					lines += "</li>"
			body += self.spoiler(f"Bab {k + 1}" if self.i == 0 else ch["title"], f"<h3>{W.CHAPTERS[k] if self.i == 0 else ch['name']}</h3><ol>{lines}</ol>")
		body += f'<h2 id="secrets">{t("Rahasia Penjaga", "The Keepers’ Secrets")}</h2><p>{t("Lima teka-teki kecil di luar cerita utama. Masing-masing dijaga telur batu yang terkunci. Peta di", "Five small puzzles outside the main story, each kept by a stone egg that won’t open. The maps at")} {self.shop("books")} {t("menandai tempatnya.", "mark where they are.")}</p>'
		for id_, s in D["Secrets"]["ALL"].items():
			body += self.spoiler(f'{MAP["biomes"][id_]["name"]}: {W.SECRET_NAMES[id_] if self.i == 0 else esc(s["name"])}', f'<p>{self.w(W.SECRETS[id_])}</p><p>{t("Dapat", "You get")}: {self.items(s["gives"])}</p>')
		return body + self.spoiler(t("Kalau kelimanya sudah ditemukan", "Once all five are found"), f'<p>{t("Dapat", "You get")}: {self.items(D["Secrets"]["LAST_GIFT"])}</p>')


def pictures():
	for folder in ["img", "shot", "font"]:
		(OUT / folder).mkdir()
	for name in used_pictures:
		src = HERE / (f"assets/ui/faces/{name[5:]}.png" if name.startswith("face_") else f"assets/ui/icons/{name}.png")
		im = Image.open(src).convert("RGBA")
		im.thumbnail((160, 160), Image.LANCZOS)
		im.quantize(200, method=Image.Quantize.FASTOCTREE).save(OUT / "img" / f"{name}.png", optimize=True)
	icon = Image.open(HERE / "assets/ui/icon.png").convert("RGBA")
	icon.thumbnail((96, 96), Image.LANCZOS)
	icon.save(OUT / "img/icon.png", optimize=True)
	for f in ["01_flight_moonwell", "02_plaza", "03_talk_mayor", "04b_factory_close", "05_town_night", "08_mossveil", "09_sky_islands"]:
		im = Image.open(HERE / f"docs/img/promo/{f}.jpg").convert("RGB")
		im.thumbnail((1600, 1600) if f.startswith("01") else (900, 900), Image.LANCZOS)
		im.save(OUT / "shot" / f"{f}.jpg", quality=82, optimize=True, progressive=True)
	for src in (HERE / "docs/img/wiki").glob("*.jpg"):
		shutil.copy(src, OUT / "shot" / src.name)
	im = Image.open(HERE / "assets/ui/map/island.jpg").convert("RGB")
	im = im.crop([round(s * k) for s, k in ((im.width, CROP[0]), (im.height, CROP[1]), (im.width, CROP[0] + CROP[2]), (im.height, CROP[1] + CROP[2]))]).resize((1800, 1200), Image.LANCZOS)
	im.save(OUT / "shot/island.jpg", quality=80, optimize=True, progressive=True)
	for src, to in [("MarcellusSC-Regular.ttf", "marcellus.woff"), ("Nunito.ttf", "nunito.woff")]:
		subset.main([str(HERE / "assets/ui/fonts" / src), "--unicodes=U+0020-024F,U+2010-2026,U+2190-2193", "--flavor=woff", "--layout-features=*", f"--output-file={OUT / 'font' / to}"])
	for f in ["MarcellusSC-OFL.txt", "Nunito-OFL.txt"]:
		shutil.copy(HERE / "assets/ui/fonts" / f, OUT / "font" / f)


def broken():
	"""Links and pictures that lead nowhere."""
	bad = []
	for page in OUT.rglob("*.html"):
		for link in re.findall(r'(?:href|src)="([^"]+)"', page.read_text(encoding="utf-8")):
			if link.startswith("http"):
				continue
			path, _, part = link.partition("#")
			to = (page.parent / path).resolve() if path else page
			if not to.is_file() or (part and to.name != "calculator.html" and f'id="{part}"' not in to.read_text(encoding="utf-8")):
				bad.append(f"{page.relative_to(OUT)} -> {link}")
	return bad


def publish():
	ask = lambda *a: subprocess.run(["git", *a], cwd=HERE, capture_output=True, text=True, check=True).stdout.strip()
	run = lambda *a: subprocess.run(["git", *a], cwd=OUT, check=True)
	remote, name, mail = ask("remote", "get-url", "origin"), ask("config", "user.name"), ask("config", "user.email")
	run("init", "-q", "-b", "gh-pages")
	run("add", "-A")
	run("-c", f"user.name={name}", "-c", f"user.email={mail}", "commit", "-qm", f"Wiki for {D['version']}\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>")
	run("push", "-qf", remote, "gh-pages")


def main():
	if OUT.exists():
		shutil.rmtree(OUT, onexc=lambda f, p, _: (os.chmod(p, 0o700), f(p)))
	OUT.mkdir(parents=True)
	for i in range(2):
		Tongue(i).write()
	pictures()
	for f in ["style.css", "wiki.js", "calculator.js"]:
		shutil.copy(HERE / "tools/wiki" / f, OUT / f)
	(OUT / ".nojekyll").write_text("")
	(OUT / "index.html").write_text(f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Bloomworks Wiki</title>
<meta name="description" content="Bloomworks Wiki, dalam bahasa Indonesia dan Inggris. In Indonesian and English."><meta property="og:image" content="{SITE}shot/01_flight_moonwell.jpg"><link rel="icon" href="img/icon.png"><style>body {{ background: #14111f; color: #e6dcec; }} a {{ color: #c9a6f5; }}</style>
<script>let t; try {{ t = localStorage.tongue; }} catch {{}} location.replace((t || (/^(id|ms|jv|su)/.test(navigator.language) ? "id" : "en")) + "/index.html");</script></head>
<body><p><a href="id/index.html">Bahasa Indonesia</a> · <a href="en/index.html">English</a></p></body></html>
""", encoding="utf-8")
	bad = broken()
	print(f"{sum(1 for _ in OUT.rglob('*.html'))} pages, {sum(f.stat().st_size for f in OUT.rglob('*') if f.is_file()) / 1e6:.1f} MB, {len(bad)} broken links")
	for line in bad[:20]:
		print(" ", line)
	if "--publish" in sys.argv and not bad:
		publish()
		print(f"published to {SITE}")


main()
