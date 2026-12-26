# Bakes assets/textures/ground.png, the small things one sees of the ground close to: it repeats, and lies
# over the painted ground in terrain.gdshader. R is turf, G earth with little stones, B sand and snow as the
# wind leaves them, A how the growth thins and thickens. Each has its middle at a half.
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

N = 1024
rng = np.random.default_rng(4)


def soft(sigma, power=1.0):
    a = gaussian_filter(rng.standard_normal((N, N)), sigma, mode="wrap")
    return a / a.std() * power


def level(a, spread):
    a = (a - a.mean()) / a.std()
    return np.clip(0.5 + a * spread, 0, 1)


def turf():
    im = Image.new("L", (N, N), 50)
    d = ImageDraw.Draw(im)
    lay = soft(60)
    count = 30000
    for i in range(count):
        x, y = rng.random(2) * N
        way = lay[int(y), int(x)] * 0.9 + rng.normal(0, 1.0)
        long, wide = rng.uniform(24, 58), rng.uniform(1.6, 3.4)
        up = np.array([np.cos(way), np.sin(way)])
        side = np.array([-up[1], up[0]])
        bend = side * rng.normal(0, 7)
        tone = 58 + 120 * (i / count) ** 1.4 * rng.uniform(0.6, 1.0) + rng.normal(0, 16)
        a = np.array([x, y])
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4
            p0, p1 = a + up * long * t0 + bend * t0 * t0, a + up * long * t1 + bend * t1 * t1
            w0, w1 = wide * (1 - t0 * 0.8), wide * (1 - t1 * 0.8)
            quad = np.array([p0 - side * w0, p0 + side * w0, p1 + side * w1, p1 - side * w1])
            c = int(np.clip(tone * (0.62 + 0.55 * t1), 0, 255))
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    q = quad + (ox, oy)
                    if q[:, 0].max() >= 0 and q[:, 0].min() < N and q[:, 1].max() >= 0 and q[:, 1].min() < N:
                        d.polygon([tuple(v) for v in q], fill=c)
    return level(gaussian_filter(np.asarray(im, float), 0.6, mode="wrap"), 0.19)


def earth():
    high = soft(1.0, 0.35) + soft(5, 0.5) + soft(24, 0.5)
    yy, xx = np.mgrid[0:N, 0:N]
    for i in range(1500):
        cx, cy = rng.random(2) * N
        r = 3.0 + 13.0 * rng.random() ** 5
        lean, flat = rng.random() * np.pi, rng.uniform(0.6, 1.0)
        m = int(r * 1.4) + 2
        ix, iy = np.arange(int(cx) - m, int(cx) + m + 1), np.arange(int(cy) - m, int(cy) + m + 1)
        gx, gy = np.meshgrid(ix - cx, iy - cy)
        u, v = gx * np.cos(lean) + gy * np.sin(lean), (-gx * np.sin(lean) + gy * np.cos(lean)) / flat
        dome = np.clip(1 - (u * u + v * v) / (r * r), 0, 1) ** 0.5
        at = np.ix_(iy % N, ix % N)
        high[at] = np.where(dome > 0, high[at] * 0.35 + dome * (0.9 + r * 0.13), high[at])
    light = -(np.roll(high, -1, 0) - np.roll(high, 1, 0)) - (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * 0.7
    return level(np.clip(light, -2.2, 2.2) + soft(16, 0.35) + (high - gaussian_filter(high, 8, mode="wrap")) * 0.35, 0.15)


def drift():
    yy, xx = np.mgrid[0:N, 0:N] / N
    warp = soft(70, 0.55) + soft(24, 0.18)
    high = np.sin(2 * np.pi * (yy * 11 + xx * 2) + warp * 2.4)
    high = np.sign(high) * np.abs(high) ** 0.8 * (0.55 + 0.45 * np.clip(soft(80), -1, 1))
    light = -(np.roll(high, -2, 0) - np.roll(high, 2, 0)) * 5.0
    return level(light + soft(0.8, 0.30) + soft(9, 0.22), 0.13)


def growth():
    return level(soft(90, 1.0) + soft(34, 0.7) + soft(11, 0.45), 0.2)


path = Path(__file__).resolve().parents[1] / "assets" / "textures" / "ground.png"
Image.fromarray((np.dstack([turf(), earth(), drift(), growth()]) * 255).astype(np.uint8), "RGBA").save(path, optimize=True)
print(path, path.stat().st_size // 1024, "KB")
