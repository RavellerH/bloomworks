"""Tests the launcher's updates on two tiny made-up releases. Run: python tools/test_update.py"""
import hashlib
import json
import os
import subprocess
import tempfile
import zipfile
from pathlib import Path

import make_update

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT") or str(Path(os.environ["LOCALAPPDATA"]) / "Programs/Godot/4.8/Godot_v4.8-stable_win64_console.exe")
MAKE = '''extends SceneTree
func _init():
	for v in ["0.1", "0.2"]:
		var p := PCKPacker.new()
		p.pck_start("HERE/" + v + ".pck")
		for i in 40:
			if v == "0.2" and i == 7: continue
			var f := FileAccess.open("user://bit%d" % i, FileAccess.WRITE)
			for k in 300 + i * 37: f.store_32(hash([i, k, v if i % 9 == 0 else ""]))
			f.close()
			p.add_file("res://dir/%d.bin" % i, "user://bit%d" % i)
		p.flush()
	quit()
'''
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
	t = Path(tmp)
	env = dict(os.environ, APPDATA=str(t / "data"))
	(t / "make.gd").write_text(MAKE.replace("HERE", t.as_posix()))
	subprocess.run([GODOT, "--headless", "--path", str(ROOT / "launcher"), "-s", (t / "make.gd").as_posix()], env=env, capture_output=True)
	for v in ("0.1", "0.2"):
		with zipfile.ZipFile(t / f"{v}.zip", "w") as z:
			z.write(t / f"{v}.pck", make_update.PACK)
			for name, text in {"game/version.json": json.dumps({"version": v}), "LICENSES.txt": f"words {v}", "Bloomworks.pck": f"launcher {v}", "Bloomworks.exe": "the same"}.items():
				z.writestr("Bloomworks/" + name, text)
	make_update.packet(t / "0.1.zip", t / "0.2.zip", t)
	zipfile.ZipFile(t / "0.1.zip").extractall(t / "a home with é")
	env |= {"BLOOM_HOME": (t / "a home with é" / "Bloomworks").as_posix() + "/", "PACKET": (t / "update-0.2-from-0.1.zip").as_posix(), "WANT": hashlib.sha256((t / "0.2.pck").read_bytes()).hexdigest()}
	done = subprocess.run([GODOT, "--headless", "--path", str(ROOT / "launcher"), "-s", "res://test_mender.gd"], env=env, capture_output=True, text=True, encoding="utf-8", errors="replace")
	print("\n".join(l for l in (done.stdout + done.stderr).splitlines() if l.startswith(("ok", "FAIL", "PASS", "SCRIPT"))))
	raise SystemExit(done.returncode)
