# Draws the game's icon (a witch's hat with the star over it) into assets/ui/icon.png and icon.ico.
# Run: python tools/make_icon.py
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "ui"
N = 1024


def blend(a, b, t):
	return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def curve(p0, p1, p2, steps=40):
	return [tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c for a, b, c in zip(p0, p1, p2)) for t in (i / steps for i in range(steps + 1))]


def star(cx, cy, r, turn=0.0):
	from math import cos, pi, sin
	return [(cx + sin(turn + k * pi / 5) * (r if k % 2 == 0 else r * 0.46), cy - cos(turn + k * pi / 5) * (r if k % 2 == 0 else r * 0.46)) for k in range(10)]


def draw():
	sky = Image.new("RGB", (N, N))
	d = ImageDraw.Draw(sky)
	for y in range(N):
		t = y / N
		d.line([(0, y), (N, y)], fill=blend((142, 118, 214), (255, 183, 206), min(t * 1.35, 1)) if t < 0.74 else blend((255, 183, 206), (255, 226, 190), (t - 0.74) / 0.26))
	glow = Image.new("L", (N, N), 0)
	ImageDraw.Draw(glow).ellipse([590, 60, 990, 460], fill=150)
	sky.paste((255, 240, 200), mask=glow.filter(ImageFilter.GaussianBlur(70)))
	d = ImageDraw.Draw(sky)
	brim = [150, 660, 874, 880]
	d.ellipse([brim[0] + 10, brim[1] + 34, brim[2] - 10, brim[3] + 40], fill=(120, 80, 140))
	d.ellipse(brim, fill=(76, 58, 140))
	d.ellipse([188, 672, 836, 850], fill=(98, 77, 172))
	cone = curve((286, 770), (360, 560), (440, 330)) + curve((440, 330), (500, 190), (300, 170)) + curve((300, 170), (560, 80), (612, 330)) + curve((612, 330), (660, 560), (738, 770)) + curve((738, 770), (512, 860), (286, 770))
	d.polygon(cone, fill=(98, 77, 172))
	light = curve((286, 770), (360, 560), (440, 330)) + curve((440, 330), (500, 190), (300, 170)) + curve((300, 170), (500, 120), (520, 330)) + curve((520, 330), (470, 580), (430, 812)) + [(286, 770)]
	d.polygon(light, fill=(126, 104, 204))
	band = curve((312, 690), (512, 780), (712, 690)) + curve((738, 770), (512, 866), (286, 770))
	d.polygon(band, fill=(255, 150, 186))
	d.polygon(star(512, 768, 62), fill=(255, 224, 140))
	d.polygon(star(790, 250, 128, 0.2), fill=(255, 226, 140))
	d.polygon(star(200, 420, 44, -0.2), fill=(255, 244, 214))
	d.polygon(star(860, 540, 34, 0.1), fill=(255, 244, 214))
	mask = Image.new("L", (N, N), 0)
	ImageDraw.Draw(mask).rounded_rectangle([12, 12, N - 12, N - 12], 210, fill=255)
	icon = Image.new("RGBA", (N, N), (0, 0, 0, 0))
	icon.paste(sky, mask=mask)
	return icon


icon = draw()
icon.resize((256, 256), Image.LANCZOS).save(OUT / "icon.png")
icon.resize((256, 256), Image.LANCZOS).save(OUT / "icon.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
print("icon written")
