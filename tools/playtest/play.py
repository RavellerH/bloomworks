"""Lets a bot play the game and look for trouble. Your own saves are left alone.

python tools/playtest/play.py [--minutes 10] [--seeds 1 2 3] [--later] [--only mash] [--out folder]

Each seed is a different player. What went wrong is in <out>/<seed>/report.md, with pictures.
"""
import argparse
import sys
import os
import re
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument("--minutes", type=float, default=10)
ap.add_argument("--seeds", nargs="+", type=int, default=[1])
ap.add_argument("--later", action="store_true", help="start some way into the game")
ap.add_argument("--only", default="", help="one errand, over and over")
ap.add_argument("--out", default=str(Path(tempfile.gettempdir()) / "bloomworks_playtest"))
ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
a = ap.parse_args()
sys.stdout.reconfigure(encoding="utf-8")

for seed in a.seeds:
	out = Path(a.out) / str(seed)
	out.mkdir(parents=True, exist_ok=True)
	for old in list(out.glob("*.jpg")) + list(out.glob("report.md")):
		old.unlink()
	with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as saves:
		env = dict(os.environ, APPDATA=saves, XDG_DATA_HOME=saves, BLOOM_PLAYTEST=str(out), SEED=str(seed), MINUTES=str(a.minutes), LATER="1" if a.later else "0", ONLY=a.only)
		with open(out / "log.txt", "w", encoding="utf-8") as log:
			run = subprocess.run([a.godot, "--fixed-fps", "30", "--path", str(ROOT), "-s", "res://tools/playtest/bot.gd"], env=env, stdout=log, stderr=subprocess.STDOUT)
	log = (out / "log.txt").read_text(encoding="utf-8", errors="replace")
	errors = Counter()
	lines = log.splitlines()
	for i, line in enumerate(lines):
		if "Terrain3D" in line:
			continue
		if re.match(r"(SCRIPT ERROR|USER ERROR|ERROR|WARNING)", line):
			where = next((l.strip() for l in lines[i + 1:i + 8] if "res://" in l), "")
			errors[line[:160] + "  " + where[:120]] += 1
	print(f"seed {seed}: exit {run.returncode}, {out / 'report.md'}")
	print("\n".join(l for l in lines if "TROUBLE" in l or "kinds of trouble" in l))
	for text, n in errors.most_common(20):
		print(f"  {n}x {text}")
