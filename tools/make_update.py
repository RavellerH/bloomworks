"""Makes what the launcher fetches: for each older release that has a launcher, a packet with only what changed.

python tools/make_update.py [--notes export/notes.json] [--old zip ...] [--new zip] [--out folder]

Upload everything in export/update/<version>/ to the release beside the full zip. The notes file is
{"en": ["..."], "id": ["..."]}: what the launcher shows as new.
"""
import argparse
import hashlib
import json
import re
import struct
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACK = "Bloomworks/game/Moonwell.pck"
EXTRA = re.findall(r'"([^"]+)"', re.search(r"MAY_WRITE := \[(.*?)\]", (ROOT / "launcher/mender.gd").read_text(encoding="utf-8")).group(1))
sha = lambda data: hashlib.sha256(data).hexdigest()
order = lambda v: tuple(int(x) for x in v.split("."))


def table(d):
	"""Where the pack's list begins, and its files in the order they lie: [where, how long, md5]."""
	assert d[:4] == b"GDPC"
	base, at = struct.unpack_from("<QQ", d, 24)
	p, out = at + 4, []
	for _ in range(struct.unpack_from("<I", d, at)[0]):
		p += 4 + struct.unpack_from("<I", d, p)[0]
		where, size = struct.unpack_from("<QQ", d, p)
		out.append([base + where, size, d[p + 16:p + 32].hex()])
		p += 36
	return at, sorted(out)


def release(path):
	z = zipfile.ZipFile(path)
	return json.loads(z.read("Bloomworks/game/version.json"))["version"], z


def packet(old_zip, new_zip, out):
	old_v, old = release(old_zip)
	new_v, new = release(new_zip)
	a, b = old.read(PACK), new.read(PACK)
	have = {}
	for where, size, md5 in table(a)[1]:
		if hashlib.md5(a[where:where + size]).hexdigest() == md5:
			have[md5] = (where, size)
	at, files = table(b)
	first = min(f[0] for f in files)
	assert at >= max(f[0] + f[1] for f in files), "the pack's list is not at its end"
	path = out / f"update-{new_v}-from-{old_v}.zip"
	made = bytearray(b[:first])
	with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
		plan, sent = [], {}
		for where, size, md5 in files:
			data = b[where:where + size]
			which = -1
			if have.get(md5, (0, -1))[1] != size:
				if md5 not in sent:
					sent[md5] = len(sent)
					z.writestr(f"f/{sent[md5]}", data)
				which = sent[md5]
			plan.append([where, size, md5, which])
			made += bytes(where - len(made)) + (data if which >= 0 else a[have[md5][0]:have[md5][0] + size])
		made += bytes(at - len(made)) + b[at:]
		assert bytes(made) == b, "putting it together does not give the new pack"
		z.writestr("head.bin", b[:first])
		z.writestr("dir.bin", b[at:])
		extra = []
		for name in EXTRA:
			inside = f"Bloomworks/{name}"
			if inside in new.namelist() and (inside not in old.namelist() or old.read(inside) != new.read(inside)):
				data = new.read(inside)
				extra.append({"path": name, "name": f"x/{len(extra)}", "sha256": sha(data)})
				z.writestr(extra[-1]["name"], data)
		z.writestr("plan.json", json.dumps({"from": old_v, "to": new_v, "size": len(b), "sha256": sha(b), "dir_at": at, "files": plan, "extra": extra}))
	data = path.read_bytes()
	print(f"{path.name}: {len(data) / 1e6:.2f} MB, {len(sent)} of {len(files)} files, besides the pack: {[e['path'] for e in extra]}")
	return old_v, {"size": len(data), "sha256": sha(data)}


if __name__ == "__main__":
	ap = argparse.ArgumentParser()
	ap.add_argument("--notes", default=str(ROOT / "export/notes.json"))
	ap.add_argument("--old", nargs="*")
	ap.add_argument("--new")
	ap.add_argument("--out")
	a = ap.parse_args()
	version = re.search(r'config/version="(.+?)"', (ROOT / "project.godot").read_text(encoding="utf-8")).group(1)
	new = Path(a.new or ROOT / f"export/Bloomworks-{version}-windows.zip")
	version = release(new)[0]
	olds = a.old if a.old is not None else [p for p in [*(ROOT / "export").glob("Bloomworks-*-windows.zip"), *Path("D:/Bloomworks_arsip").glob("Bloomworks-*-windows.zip")] if PACK in zipfile.ZipFile(p).namelist() and order(release(p)[0]) < order(version)]
	out = Path(a.out or ROOT / "export/update" / version)
	out.mkdir(parents=True, exist_ok=True)
	patches = dict(packet(o, new, out) for o in olds)
	(out / "update.json").write_text(json.dumps({"version": version, "notes": json.loads(Path(a.notes).read_text(encoding="utf-8")), "patches": patches}, ensure_ascii=False, indent=1), encoding="utf-8")
	print(out)
