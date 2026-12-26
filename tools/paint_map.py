"""Turns tools/render_map.gd's picture of the island into the parchment world map.
    python tools/paint_map.py <render.png> assets/ui/map/island.jpg
Needs numpy, scipy and Pillow. PITCH, SPAN and CENTRE match render_map.gd."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

PITCH = np.radians(52.0)
SPAN = (2100.0, 1400.0)
CENTRE = (0.0, 20.0, -5.0)
SEA = -1.0
SKY = [(140, -410, 70, 20), (230, -380, 95, 15), (320, -345, 120, 17.5), (375, -275, 85, 12.5), (-335, -325, 75, 10)]

img = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32) / 255.0
H, W = img.shape[:2]
K = W / 2400.0 * 1290.0 / SPAN[0]   # lengths below were chosen on a 2400 px picture


def project(x, y, z):
    u = (x - CENTRE[0]) / SPAN[0] + 0.5
    v = ((z - CENTRE[2]) * np.sin(PITCH) - (y - CENTRE[1]) * np.cos(PITCH)) / SPAN[1] + 0.5
    return u * W, v * H


def hexed(c):
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


# Land: every height sample above the sea, dropped onto the picture, holes (lakes, rivers) filled.
h = np.fromfile(sys.argv[1] + ".heights", np.float32).reshape(1024, 1024)
h = nd.zoom(h, 4, order=1)
zz, xx = np.mgrid[0:h.shape[0], 0:h.shape[1]] / 4.0 - 512.0
dry = h > SEA + 0.3
u, v = project(xx[dry], h[dry], zz[dry])
land = np.zeros((H, W), bool)
land[np.clip(v, 0, H - 1).astype(int), np.clip(u, 0, W - 1).astype(int)] = True
land = nd.binary_closing(land, iterations=int(12 * K))
land = nd.binary_fill_holes(land)
names, n = nd.label(land)
size = nd.sum(land, names, range(1, n + 1))
land = np.isin(names, 1 + np.flatnonzero(size > size.max() * 0.004))
land = nd.gaussian_filter(land.astype(np.float32), 2.5) > 0.5
isles = np.zeros((H, W), bool)
yy, xx = np.mgrid[0:H, 0:W]
clouds = np.zeros((H, W), np.float32)
for x, z, y, r in SKY:
    cu, cv = project(x, y, z)
    rr = r / SPAN[0] * W
    near = np.hypot(xx - cu, (yy - cv) / np.sin(PITCH)) < rr * 1.5
    green = (img[..., 1] - img[..., 2] > 0.13) | (img[..., 0] > 0.8)
    isles |= nd.binary_fill_holes(nd.binary_opening(near & green & ~land, iterations=2))
    for k, (ox, oy, s) in enumerate([(-0.9, 0.9, 0.55), (-0.3, 1.15, 0.7), (0.4, 1.05, 0.65), (0.95, 0.8, 0.5)]):
        d = np.hypot(xx - cu - ox * rr, (yy - cv - oy * rr) * 1.35) / (rr * s)
        clouds = np.maximum(clouds, np.clip((1.0 - d) * 6.0, 0, 1))
shape = land | isles

# Brush strokes: each pixel takes the calmest of its four neighbouring patches (Kuwahara).
R = 3
best = np.full((H, W), 9.0, np.float32)
paint = np.zeros_like(img)
grey = img.mean(2)
for dy in (-R, R):
    for dx in (-R, R):
        shift = lambda a: nd.shift(a, (dy, dx), order=0, mode="nearest")
        m = nd.uniform_filter(grey, 2 * R + 1)
        var = shift(nd.uniform_filter(grey * grey, 2 * R + 1) - m * m)
        pick = var < best
        best = np.where(pick, var, best)
        for c in range(3):
            paint[..., c] = np.where(pick, shift(nd.uniform_filter(img[..., c], 2 * R + 1)), paint[..., c])

# Watercolour: lifted shadows, gentler colour, a warm paper showing through.
paint = np.clip(paint, 0, 1) ** 0.8
grey = paint.mean(2, keepdims=True)
paint = grey + (paint - grey) * 0.78
paint = paint * 0.80 + hexed("fff0d2") * 0.20
edges = nd.gaussian_gradient_magnitude(nd.gaussian_filter(img.mean(2), 1.2), 1.2)
paint *= 1.0 - 0.45 * np.clip(edges * 7.0 - 0.25, 0, 1)[..., None]

# The sea: pale wash by the shore, bare parchment further out, ripples in ink.
off = nd.distance_transform_edt(~land) / K
sea = hexed("f6e8ca") + (hexed("b4d9d6") - hexed("f6e8ca")) * (np.exp(-off / 95.0) * 0.95)[..., None]
wobble = nd.gaussian_filter(np.random.default_rng(4).standard_normal((H, W)), 14 * K)
wobble /= np.abs(wobble).max()
for at, strength in ((13, 0.5), (29, 0.34), (50, 0.2), (76, 0.1)):
    line = np.clip(1.3 - np.abs(off + wobble * 7.0 - at), 0, 1) * strength
    line *= np.clip(wobble * 5.0 + 1.1, 0, 1)
    sea += (hexed("5f8f9b") - sea) * line[..., None]

# The rim (WorldRim.reach): the wash goes on as far as that, and falls in threads into the clouds.
def reach(a):
    return 820 + 24 * np.sin(3 * a + 1) + 13 * np.sin(7 * a + 2) + 6 * np.sin(17 * a) + 2.5 * np.sin(41 * a + 0.6)


def beyond(drop):
    gx = (xx / W - 0.5) * SPAN[0] + CENTRE[0]
    gz = ((yy / H - 0.5) * SPAN[1] + (SEA - drop - CENTRE[1]) * np.cos(PITCH)) / np.sin(PITCH) + CENTRE[2]
    return np.hypot(gx, gz) - reach(np.arctan2(gz, gx)), np.arctan2(gz, gx)


past, way = beyond(0.0)
foot, _ = beyond(62.0)
sea += (hexed("b9dedc") - sea) * ((0.42 + 0.35 * np.clip(1 - past / -260.0, 0, 1)) * (past < 0))[..., None]
sky = np.zeros((H, W, 3), np.float32) + hexed("e9dfe9")
rng = np.random.default_rng(12)
heaps = np.zeros((H, W), np.float32)
low = np.zeros((H, W), np.float32)
order = []
for k in range(1500):
    a, r = rng.random() * 2 * np.pi, 840 + 640 * rng.random() ** 0.9
    order.append((*project(np.cos(a) * r, -50.0, np.sin(a) * r), rng.uniform(16, 52)))
for cu, cv, big in sorted(order, key=lambda o: o[1]):
    rr = big / SPAN[0] * W
    x0, x1, y0, y1 = int(max(cu - rr - 2, 0)), int(min(cu + rr + 2, W)), int(max(cv - rr - 2, 0)), int(min(cv + rr + 2, H))
    if x0 >= x1 or y0 >= y1:
        continue
    bx, by = (xx[y0:y1, x0:x1] - cu) / rr, (yy[y0:y1, x0:x1] - cv) / rr
    d = np.hypot(bx, by * 1.25)
    ink_ = np.clip(1 - np.abs(d - 0.96) * rr / 1.8, 0, 1) * np.clip(0.1 - by, 0, 1) * 0.55
    body = np.clip((1 - d) * rr / 1.5, 0, 1) * np.clip(1.15 - (by + 0.1) * 1.5, 0, 1)
    tone = hexed("fffaf0") + (hexed("d9cfe6") - hexed("fffaf0")) * np.clip(by * 1.1 + 0.25, 0, 1)[..., None]
    cut = sky[y0:y1, x0:x1]
    cut += (tone - cut) * (body * 0.92)[..., None]
    cut += (hexed("a893bd") - cut) * ink_[..., None]
threads = nd.gaussian_filter1d(rng.standard_normal(4096), 1.2, mode="wrap")
fall = np.interp(way, np.linspace(-np.pi, np.pi, 4096), threads / np.abs(threads).max())
water = hexed("a9d5d6") + (hexed("fffdf6") - hexed("a9d5d6")) * np.clip(fall * 1.6 + 0.45, 0, 1)[..., None]
south = (past >= 0) & (foot < 0)
depth = np.clip(past / (past - foot + 1e-3), 0, 1)
sky = np.where(south[..., None], sky + (water - sky) * (1 - depth ** 2.2)[..., None], sky)
edge = np.clip(past * W / SPAN[0] + 0.5, 0, 1)[..., None]
sea = sea * (1 - edge) + sky * edge
sea += (hexed("6b8f9b") - sea) * (np.clip(1.4 - np.abs(past * W / SPAN[0]) / 1.6, 0, 1) * 0.65)[..., None]
sea += (hexed("fffaf0") - sea) * (clouds * 0.9)[..., None]
rim = np.clip(clouds, 0, 1) - nd.minimum_filter(clouds, 5)
sea += (hexed("b7a5cf") - sea) * np.clip(rim, 0, 1)[..., None] * 0.6

mask = nd.gaussian_filter(shape.astype(np.float32), 0.9)[..., None]
out = sea * (1 - mask) + paint * mask
ink = nd.gaussian_filter((nd.binary_dilation(shape, iterations=2) & ~nd.binary_erosion(shape, iterations=1)).astype(np.float32), 0.7)
out += (hexed("6b4a5e") - out) * (ink * 0.8)[..., None]

# Paper: fibres, blotches and browned edges.
rng = np.random.default_rng(7)
grain = nd.gaussian_filter(rng.standard_normal((H, W)), 0.8) * 0.018
blotch = nd.gaussian_filter(rng.standard_normal((H, W)), 60 * K)
out += (grain + blotch / np.abs(blotch).max() * 0.022)[..., None]
border = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / K + wobble * 30
brown = np.exp(-np.clip(border, 0, None) / 45.0) * 0.4
out += (hexed("cfa56b") - out) * brown[..., None]
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(sys.argv[2], quality=90)
