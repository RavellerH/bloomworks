"""Works out how a pen would write the chapter cards' words: for every pixel when it is reached, and where the pen is.

python tools/make_handwriting.py     (needs pillow, scipy, opencv-contrib)
Writes assets/ui/bloom/line_<n>.png (red: when, green: how much ink) and scripts/ui/pen_lines.gd.
"""
import sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
LINES = ["The Dimming Town", "Borrowed Warmth", "What the Roots Remember", "A Light of Our Own", "A Fair Share", "What Isolde Said", "The Other Way Round", "Good Evening",
	*("Chapter " + n for n in "One Two Three Four Five Six Seven Eight".split()), "Complete"]
SIZE, PAD, SCALE = 260, 90, 2      # drawn large, kept at half


def strokes(ink):
	"""The middle of the strokes, in the order that a pen goes along them: [(x, y, down)]."""
	bone = cv2.ximgproc.thinning((ink > 110).astype("uint8") * 255) > 0
	marks, n = ndimage.label(bone, np.ones((3, 3)))
	parts = sorted(range(1, n + 1), key=lambda k: -(marks == k).sum())
	out = []
	for k in parts:
		left = {(x, y) for y, x in zip(*np.nonzero(marks == k))}
		if len(left) < 6 and out:
			continue
		near = lambda p, r: [(p[0] + i, p[1] + j) for i in range(-r, r + 1) for j in range(-r, r + 1) if (i or j) and (p[0] + i, p[1] + j) in left]
		ends = [p for p in left if len(near(p, 1)) == 1] or list(left)
		at = min(ends, key=lambda p: p[0] + p[1] * 0.35)
		way = np.array([1.0, 0.0])
		trail = [at]
		left.discard(at)
		out.append((*at, False))
		while left:
			step = None
			for r in (1, 2, 5, 9, 14):
				seen = [(p, np.array([p[0] - at[0], p[1] - at[1]], float)) for p in near(at, r)]
				seen = [(p, float(d @ way) / np.hypot(*d), np.hypot(*d)) for p, d in seen]
				seen = [s for s in seen if s[1] > (-0.35 if r == 1 else 0.80)]
				if seen:
					step = max(seen, key=lambda s: s[1] - s[2] * 0.03)[0]
					break
			if step is None:
				ends = [p for p in left if len(near(p, 1)) <= 1] or list(left)
				step = min(ends, key=lambda p: np.hypot(p[0] - at[0], p[1] - at[1]))
				trail = []
				out.append((*step, False))
			else:
				out.append((*step, True))
				for p in near(at, 1):      # the inside of a corner isn't a stroke of its own
					if p != step and max(abs(p[0] - step[0]), abs(p[1] - step[1])) <= 1:
						left.discard(p)
			at = step
			left.discard(at)
			trail = (trail + [at])[-12:]
			if len(trail) > 3:
				d = np.array([trail[-1][0] - trail[0][0], trail[-1][1] - trail[0][1]], float)
				way = d / max(np.hypot(*d), 1e-6)
			else:
				way = np.array([0.6, 0.0]) if len(trail) < 2 else way
	return out


def write(text, font):
	wide, high = int(font.getlength(text)) + PAD * 2, int(SIZE * 1.5) + PAD
	when, ink = np.full((high, wide), np.inf), np.zeros((high, wide))
	clock, pen = 0.0, []
	for i, letter in enumerate(text):
		if letter == " ":
			clock += 60
			continue
		x = PAD + font.getlength(text[:i + 1]) - font.getlength(letter)
		one = Image.new("L", (wide, high))
		ImageDraw.Draw(one).text((x, PAD * 0.6), letter, font=font, fill=255)
		one = np.asarray(one, float)
		path = strokes(one)
		times, last = np.full(one.shape, np.nan), None
		for px, py, down in path:
			if last is not None:
				far = np.hypot(px - last[0], py - last[1])
				clock += far if down else min(far * 0.25, 30)
			times[py, px] = clock
			pen.append((clock, px, py))
			last = (px, py)
		where = ndimage.distance_transform_edt(np.isnan(times), return_distances=False, return_indices=True)
		here = times[where[0], where[1]]
		new = one > 4
		when = np.where(new, np.minimum(when, here), when)
		ink = np.maximum(ink, one)
	bare = np.isinf(when)
	where = ndimage.distance_transform_edt(bare, return_distances=False, return_indices=True)
	when = when[where[0], where[1]] / clock
	small = (wide // SCALE, high // SCALE)
	a = np.asarray(Image.fromarray(ink.astype("uint8")).resize(small, Image.LANCZOS))
	t = (np.asarray(Image.fromarray(when.astype("float32")).resize(small, Image.NEAREST)) * 255).round().astype("uint8")
	pen = np.array(pen)
	marks = np.linspace(0, clock, 160)
	at = [np.searchsorted(pen[:, 0], m).clip(0, len(pen) - 1) for m in marks]
	return Image.fromarray(np.dstack([t, a, np.zeros_like(a)])), [(round(pen[k, 1] / SCALE), round(pen[k, 2] / SCALE)) for k in at], clock


if __name__ == "__main__":
	font = ImageFont.truetype(str(ROOT / "assets/ui/fonts/GreatVibes-Regular.ttf"), SIZE)
	out = ["class_name PenLines", "## Where the pen is while it writes each line of a chapter's card, and how long that is in pixels. Made by tools/make_handwriting.py.", "", "const WAYS := ["]
	longs = []
	for i, text in enumerate(LINES):
		image, pen, far = write(text, font)
		image.save(ROOT / f"assets/ui/bloom/line_{i}.png", optimize=True)
		out.append("\t[" + ", ".join(f"{x}, {y}" for x, y in pen) + "],      # " + text)
		longs.append(round(far / SCALE))
	(ROOT / "scripts/ui/pen_lines.gd").write_text("\n".join(out + ["]", f"const LONG := {longs}", ""]), encoding="utf-8", newline="\n")
	print(longs)
