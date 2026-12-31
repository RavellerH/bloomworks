# Builds the Windows game into export/Bloomworks/ and packs it as export/Bloomworks-<version>-windows.zip.
# Needs the Godot 4.8 export templates. Run: python tools/build_windows.py
import json
import os
import re
import shutil
import subprocess
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "export" / "Bloomworks"
GODOT = Path(os.environ["LOCALAPPDATA"]) / "Programs/Godot/4.8/Godot_v4.8-stable_win64_console.exe"
VERSION = re.search(r'config/version="(.+?)"', (ROOT / "project.godot").read_text(encoding="utf-8")).group(1)

README = f"""BLOOMWORKS: WITCH OF MOONWELL {VERSION} (Windows 64-bit)

CARA MAIN
1. Ekstrak seluruh isi zip ke satu folder. Jangan jalankan dari dalam zip.
2. Buka Bloomworks.exe. Jendela kecil muncul: klik Main.
   Kalau ada versi baru, di situ juga ada tombol Perbarui. Yang diunduh hanya yang berubah.
Layar judul butuh sekitar 10 sampai 30 detik untuk muncul, paling lama saat pertama kali.
Kalau muncul "Windows protected your PC": klik More info, lalu Run anyway.
Itu muncul karena game ini belum ditandatangani secara digital.

TOMBOL
W A S D  jalan          Shift  lari           Space  lompat / naik
F  sapu terbang         Ctrl  turun, selam    V  sudut pandang
E  bicara / pakai       Tab  menu bangun      Q  simpan alat
R  putar bangunan       P  cat                I  tas
J  jurnal               N  peta dunia         H  daftar tombol
X  salin bangunan       Z  batalkan           Y  ulangi
F5  simpan              F9  muat              F8  Creative / Survival
F10  kualitas gambar    C  lemari baju        Esc  menu
G  gestur               K  mode foto          Alt  tahan: mantra kecil
L  petunjuk cerita

SPEK (perkiraan)
Minimum     Windows 10 64-bit, CPU 4 core, RAM 8 GB, GTX 1050 Ti / RX 570 (4 GB)
Disarankan  CPU 6 core, RAM 16 GB, GTX 1660 Super / RTX 2060 / RX 5600 XT
Kualitas gambar dipilih sendiri menurut komputermu saat pertama dibuka. Kalau masih berat,
tekan F10 sampai muncul "Light" atau "Feather". "Smooth" memakai RAM 3 GB lebih banyak.
Resolusi: layar penuh, ukuran jendela dan ukuran tulisan ada di Settings > Picture.
Sudah dicoba dari 1280x720 sampai 3840x2160, termasuk 16:10 dan ultrawide 21:9.

SIMPANAN
%APPDATA%\\Godot\\app_userdata\\Bloomworks\\saves

Kalau game langsung menutup atau muncul "Application Error": perbarui driver kartu grafis dulu.
Kalau masih, buka "Bloomworks (DirectX 12).bat", lalu "Bloomworks (ringan).bat".

Kalau ada masalah, kirim file terbaru di folder "logs" di sebelah folder saves itu,
bersama nama kartu grafis dan FPS-mu (tekan F3).
Musik terlalu keras atau pelan? Settings > Sound.
"""


def godot(*args, window=False, project=ROOT):
	done = subprocess.run([str(GODOT), *([] if window else ["--headless"]), "--path", str(project), *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
	bad = [line for line in (done.stdout + done.stderr).splitlines() if re.search(r"ERROR|Parse Error", line) and not re.search(r"static string|leaked at exit|PagedAllocator", line)]
	print("\n".join(bad[:20]))
	assert done.returncode == 0, f"{args[:3]} ended with {done.returncode}"
	return done.returncode


if OUT.exists():
	shutil.rmtree(OUT)
(OUT / "game").mkdir(parents=True)
shutil.rmtree(ROOT / "assets" / "baked", ignore_errors=True)
godot("-s", "res://tools/bake_world.gd", window=True)
assert (ROOT / "assets" / "baked" / "world.res").exists() and len(list((ROOT / "assets" / "baked" / "bodies").glob("*.scn"))) == len(list((ROOT / "assets" / "characters" / "npcs").glob("*.vrm"))), "bake failed"
code = godot("--export-release", "Windows", str(OUT / "game" / "Moonwell.exe"))
assert (OUT / "game" / "Moonwell.exe").exists() and (OUT / "game" / "Moonwell.pck").exists(), f"export failed ({code})"
assert b"private/" not in (OUT / "game" / "Moonwell.pck").read_bytes(), "something from private/ is in the package"
(OUT / "game" / "version.json").write_text(json.dumps({"version": VERSION}), encoding="utf-8")
# What players open: a small project of its own that looks for updates and starts the game (launcher/).
godot("--import", project=ROOT / "launcher")
code = godot("--export-release", "Windows", str(OUT / "Bloomworks.exe"), project=ROOT / "launcher")
assert (OUT / "Bloomworks.exe").exists() and (OUT / "Bloomworks.pck").exists(), f"launcher export failed ({code})"
godot("-s", "res://tools/write_licences.gd", "--", str(OUT / "LICENSES.txt"))
(OUT / "BACA DULU.txt").write_text(README, encoding="utf-8-sig")
# Two other ways in, for graphics drivers that fall over on the first.
for name, how in {"Bloomworks (DirectX 12)": "--rendering-driver d3d12", "Bloomworks (ringan)": "--rendering-method mobile"}.items():
	(OUT / f"{name}.bat").write_text(f'@echo off\r\ncd /d "%~dp0"\r\nstart "" game\\Moonwell.exe {how}\r\n', encoding="ascii", newline="")
pack = ROOT / "export" / f"Bloomworks-{VERSION}-windows.zip"
with zipfile.ZipFile(pack, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
	for f in sorted(p for p in OUT.rglob("*") if p.is_file()):
		z.write(f, f"Bloomworks/{f.relative_to(OUT).as_posix()}")
for f in [*sorted(p for p in OUT.rglob("*") if p.is_file()), pack]:
	print(f"{f.stat().st_size / 1e6:8.1f} MB  {f.name}")
