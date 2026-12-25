# Bakes assets/textures/rock.png: broken stone that repeats. R is how high, G and B how it leans along
# U and V (0.5 is flat), A how open to the light. Used by scripts/world/rock.gdshaderinc.
# Run: python tools/make_rock.py
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(11)
u, v = np.meshgrid(np.arange(N, dtype=np.float32) / N, np.arange(N, dtype=np.float32) / N)


def wrap(d):
	return d - np.round(d)


def chips(count, lean, bowl):
	"""Flat faces that meet in edges: the lowest of many tilted, faintly cupped sheets."""
	out = np.full((N, N), 1e9, np.float32)
	k = int(np.sqrt(count))
	for i in range(k):
		for j in range(k):
			x, y = (i + rng.random()) / k, (j + rng.random()) / k
			dx, dy = wrap(u - x), wrap(v - y)
			a = rng.random() * (2 * np.pi)
			s = lean * rng.uniform(0.2, 1.0)
			p, q, r = float(s * np.cos(a)), float(s * np.sin(a)), float(rng.uniform(0, 0.35) / k)
			out = np.minimum(out, r + p * dx + q * dy + bowl * k * (dx * dx + dy * dy))
	return out


def cloud(power, low, high):
	f = np.fft.fftfreq(N) * N
	r = np.hypot(*np.meshgrid(f, f))
	keep = np.where((r >= low) & (r <= high), np.maximum(r, 1.0) ** -power, 0)
	n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * keep).real
	return n / n.std()


def blur(h, s):
	f = np.fft.fftfreq(N)
	g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
	return np.fft.ifft2(np.fft.fft2(h) * g).real


h = chips(100, 0.75, 0.42) * 0.8 - chips(25, 0.60, 0.42) + cloud(1.7, 5, 400) * 0.0035
line = np.abs(cloud(2.2, 2, 14))
h -= 0.016 * np.exp(-(line / 0.012) ** 2) * np.clip(cloud(2.0, 1, 8) * 0.8 + 0.3, 0, 1)
h = blur(h, 0.8)
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2
gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2
open_ = np.clip(0.62 + (h - blur(h, 9)) * 26 + (h - blur(h, 40)) * 7, 0, 1)
lo, hi = np.percentile(h, [0.5, 99.5])
out = np.stack([np.clip((h - lo) / (hi - lo), 0, 1), np.clip(gx * 0.5 + 0.5, 0, 1), np.clip(gy * 0.5 + 0.5, 0, 1), np.clip(open_, 0.02, 1)], 2)
path = Path(__file__).resolve().parents[1] / "assets" / "textures" / "rock.png"
Image.fromarray((out * 255).astype(np.uint8)).save(path, optimize=True)
print(path.stat().st_size // 1000, "KB", "lean", np.abs(gx).mean())
