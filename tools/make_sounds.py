# Makes every sound effect in assets/sounds/*.ogg from nothing: noise, plucked tones and little bells,
# so they are all our own. Loops are built on a circle, so their ends always meet.
# Run: python tools/make_sounds.py [name ...]     (needs numpy, scipy and soundfile)
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import fftconvolve, sosfilt, butter

OUT = Path(__file__).resolve().parents[1] / "assets" / "sounds"
SR = 44100
rng = np.random.default_rng(7)


# ---- the smallest parts ----

def t_of(sec):
	return np.arange(int(sec * SR)) / SR


def noise(sec, lo, hi, tilt=0.0):
	"""Noise between two pitches that joins up with itself. tilt < 0 is darker."""
	n = int(sec * SR)
	f = np.fft.rfftfreq(n, 1 / SR)
	shape = 1 / (1 + (lo / np.maximum(f, 1e-6)) ** 6) / (1 + (f / hi) ** 6) * np.maximum(f, 20) ** tilt
	x = np.fft.irfft(shape * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)
	return x / np.std(x)


def fade(x, a=0.003, d=None, r=0.01):
	"""Attack, then falling away with time constant d, and a clean end."""
	t = np.arange(len(x)) / SR
	e = np.minimum(t / a, 1.0) * (np.exp(-t / d) if d else 1.0)
	tail = max(int(r * SR), 1)
	e[-tail:] *= np.linspace(1, 0, tail)
	return x * e


def tone(f, sec, d, partials=((1, 1.0),), a=0.003, bend=0.0):
	t = t_of(sec)
	x = np.zeros_like(t)
	for k, (ratio, amp) in enumerate(partials):
		g = f * ratio * (1 + bend * np.exp(-t / 0.03))
		x += amp * np.sin(2 * np.pi * np.cumsum(g) / SR) * np.exp(-t / (d / (1 + 0.55 * k)))
	return fade(x, a)


CELESTA = ((1, 1.0), (2.0, 0.28), (4.02, 0.16), (6.9, 0.05))
BELL = ((1, 1.0), (2.76, 0.45), (5.40, 0.22), (8.93, 0.08))
WOOD = ((1, 1.0), (2.57, 0.5), (4.95, 0.22))


def mix(sec, *parts):
	"""Sounds laid over one another: (when, how loud, sound)."""
	out = np.zeros(int(sec * SR))
	for at, amp, x in parts:
		i = int(at * SR)
		x = x[:max(len(out) - i, 0)]
		out[i:i + len(x)] += amp * x
	return out


def ring_mix(sec, parts):
	"""The same on a circle: what runs past the end comes in at the beginning."""
	n = int(sec * SR)
	out = np.zeros(n)
	for at, amp, x in parts:
		np.add.at(out, (int(at * SR) + np.arange(len(x))) % n, amp * x)
	return out


def room(x, size=0.9, wet=0.25, loop=False):
	ir = noise(size, 200, 6500, -0.4) * np.exp(-t_of(size) / (size / 4.5))
	ir /= np.sqrt(np.sum(ir ** 2))
	if loop:
		pad = np.zeros(len(x))
		pad[:min(len(ir), len(x))] = ir[:len(x)]
		return x + wet * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(pad), len(x))
	return np.concatenate([x, np.zeros(len(ir))]) + wet * fftconvolve(np.concatenate([x, np.zeros(1)]), ir)


def low(x, f):
	return sosfilt(butter(2, f, output="sos", fs=SR), x)


def slow(sec, cycles, lo, hi, phase=0.0):
	"""A swell that comes round a whole number of times."""
	t = t_of(sec) / sec
	return lo + (hi - lo) * (0.5 + 0.5 * np.sin(2 * np.pi * (cycles * t + phase)))


# ---- steps ----

def step(kind):
	v = rng.uniform(0.9, 1.1)
	thump = lambda f, d: tone(f * v, 0.16, d, bend=0.5)
	if kind == "grass":
		return mix(0.2, (0, 0.5, thump(85, 0.03)), (0, 0.35, fade(noise(0.13, 900 * v, 5200), 0.012, 0.035)), (0.04, 0.2, fade(noise(0.11, 1800, 7000), 0.015, 0.03)))
	if kind == "stone":
		return mix(0.16, (0, 0.5, thump(150, 0.02)), (0, 0.5, fade(noise(0.06, 1400 * v, 4800), 0.001, 0.012)), (0.035, 0.18, fade(noise(0.06, 2200, 6000), 0.004, 0.014)))
	if kind == "wood":
		return mix(0.2, (0, 0.8, tone(175 * v, 0.18, 0.045, WOOD, 0.001)), (0, 0.25, fade(noise(0.04, 900, 3500), 0.001, 0.01)))
	if kind == "snow":
		grains = [(rng.uniform(0, 0.11), rng.uniform(0.1, 0.4), fade(noise(0.03, 1500, 6500), 0.001, 0.007)) for _ in range(16)]
		return mix(0.22, (0, 0.4, thump(80, 0.03)), *grains)
	if kind == "sand":
		return mix(0.24, (0, 0.35, thump(75, 0.03)), (0, 0.4, fade(noise(0.2, 700, 3800, -0.3), 0.03, 0.05)))
	drops = [(rng.uniform(0.02, 0.16), rng.uniform(0.05, 0.16), tone(rng.uniform(500, 1300), 0.07, 0.02, bend=-0.4)) for _ in range(6)]
	return mix(0.32, (0, 0.5, fade(noise(0.26, 350, 3000, -0.4), 0.02, 0.07)), *drops)


# ---- short ones ----

def notes(seq, gap, d=0.5, kind=CELESTA, wet=0.35, last=1.0):
	parts = [(i * gap, 0.6, tone(440 * 2 ** (n / 12), d * 2.6, d, kind)) for i, n in enumerate(seq)]
	return room(mix(len(seq) * gap + d * 2.6 * last, *parts), 1.1, wet)


def pick():
	return mix(0.3, (0, 0.5, tone(620, 0.12, 0.035, bend=-0.45)), (0.05, 0.35, tone(930, 0.16, 0.05, CELESTA)), (0, 0.22, fade(noise(0.14, 1500, 6500), 0.01, 0.04)))


def place():
	return room(mix(0.5, (0, 0.8, tone(165, 0.2, 0.05, WOOD, 0.001)), (0.0, 0.3, fade(noise(0.05, 500, 3000), 0.001, 0.013)), (0.05, 0.16, tone(1568, 0.4, 0.12, CELESTA)), (0.10, 0.13, tone(2093, 0.4, 0.12, CELESTA))), 0.5, 0.15)


def remove():
	x = noise(0.38, 300, 4200, -0.3)
	return room(mix(0.45, (0, 0.4, fade(low(x, 2400), 0.02, 0.1)), (0, 0.4, tone(420, 0.25, 0.08, bend=0.9)), (0.05, 0.12, tone(1046, 0.3, 0.09, CELESTA))), 0.5, 0.15)


def brush():
	return fade(noise(0.34, 900, 5000, -0.3) * np.sin(np.pi * t_of(0.34) / 0.34) ** 1.4, 0.03)


def spell():
	parts = [(i * 0.028, 0.32, tone(440 * 2 ** ((n + 12) / 12), 0.5, 0.13, CELESTA)) for i, n in enumerate([3, 8, 10, 15, 20, 22, 27])]
	air = noise(0.5, 2500, 9000) * np.sin(np.pi * t_of(0.5) / 0.5) ** 2
	return room(mix(0.8, (0, 0.10, fade(air)), *parts), 0.9, 0.35)


def bolt():
	t = t_of(0.3)
	zip_ = np.sin(2 * np.pi * np.cumsum(1500 * np.exp(-t / 0.10) + 320) / SR)
	return room(mix(0.4, (0, 0.4, fade(zip_, 0.004, 0.08)), (0, 0.14, fade(noise(0.2, 1500, 7000), 0.004, 0.05))), 0.6, 0.25)


def tap():
	return mix(0.09, (0, 0.6, tone(880, 0.08, 0.013, WOOD, 0.001)), (0, 0.15, fade(noise(0.02, 1500, 5000), 0.001, 0.005)))


def page(back=False):
	x = noise(0.3, 1200, 7500, -0.2) * (np.sin(np.pi * t_of(0.3) / 0.3) ** 1.2) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 24 * t_of(0.3))) * 0.4)
	x = low(x, 5200)
	return fade(x[::-1] if back else x, 0.01)


def coin():
	return room(mix(0.6, (0, 0.5, tone(1975, 0.5, 0.13, BELL, 0.001)), (0.075, 0.6, tone(2637, 0.5, 0.17, BELL, 0.001))), 0.4, 0.12)


def door():
	t = t_of(0.55)
	creak = np.sign(np.sin(2 * np.pi * np.cumsum(38 + 26 * np.sin(np.pi * t / 0.55)) / SR))
	creak = sosfilt(butter(2, [380, 1500], "band", output="sos", fs=SR), creak) * np.sin(np.pi * t / 0.55)
	return room(mix(0.75, (0, 0.5, tone(230, 0.1, 0.02, WOOD, 0.001)), (0.04, 0.35, fade(creak)), (0.58, 0.7, tone(125, 0.16, 0.04, WOOD, 0.001))), 0.5, 0.15)


def ding():
	return room(tone(1180, 2.2, 0.55, BELL, 0.001) * 0.6, 1.4, 0.25)


def whoosh():
	return fade(noise(0.4, 300, 2200, -0.5) * np.sin(np.pi * t_of(0.4) / 0.4) ** 2)


def wingbeat():
	"""Something large, being gentle with a lot of air."""
	sec = 0.9
	t = t_of(sec)
	x = noise(sec, 45, 520, -0.8) * np.exp(-((t - 0.26) / 0.13) ** 2) + 0.35 * noise(sec, 300, 1500, -0.6) * np.exp(-((t - 0.38) / 0.16) ** 2)
	return fade(x, 0.05, None, 0.2)


def land():
	return mix(0.25, (0, 0.8, tone(70, 0.2, 0.05, bend=0.6)), (0, 0.3, fade(noise(0.12, 500, 3500), 0.004, 0.03)))


def blip(vowel):
	t = t_of(0.085)
	saw = sum(np.sin(2 * np.pi * 240 * k * t) / k for k in range(1, 14))
	out = np.zeros_like(t)
	for f, amp in {"a": ((760, 1), (1250, 0.5)), "o": ((480, 1), (900, 0.4)), "e": ((420, 0.9), (1900, 0.35))}[vowel]:
		out += amp * sosfilt(butter(2, [f * 0.8, f * 1.25], "band", output="sos", fs=SR), saw)
	return fade(out, 0.012, None, 0.03)


def squeak():
	t = t_of(0.13)
	one = np.sin(2 * np.pi * np.cumsum(760 + 420 * np.sin(np.pi * t / 0.13)) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(760 + 420 * np.sin(np.pi * t / 0.13)) / SR)
	one = fade(one * np.sin(np.pi * t / 0.13) ** 0.8, 0.01)
	return room(mix(0.4, (0, 0.6, one), (0.15, 0.45, one[::-1])), 0.5, 0.2)


def groan():
	t = t_of(2.6)
	f = 58 + 16 * np.sin(np.pi * t / 2.6) + 1.5 * np.sin(2 * np.pi * 5 * t)
	x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k ** 1.3 for k in range(1, 9))
	return room(fade(low(x, 620) * np.sin(np.pi * t / 2.6) ** 1.2 + 0.12 * noise(2.6, 80, 400, -0.5) * np.sin(np.pi * t / 2.6) ** 2, 0.05), 1.6, 0.4)


def crack():
	parts = [(0, 0.9, fade(noise(0.09, 500, 5200, -0.2), 0.0005, 0.02)), (0.02, 0.5, tone(170, 0.2, 0.04, WOOD, 0.001, -0.3))]
	parts += [(0.04 + 0.03 * k, 0.32 - 0.04 * k, fade(noise(0.03, 1500, 7000), 0.0005, 0.008)) for k in range(6)]
	return room(mix(0.45, *parts), 0.9, 0.3)


def roll():
	t = t_of(1.1)
	x = noise(1.1, 45, 420, -0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * (6 + 5 * t) * t)) * np.sin(np.pi * t / 1.1) ** 0.7
	return room(fade(x, 0.05), 1.2, 0.3)


def breath():
	t = t_of(5.0)
	swell = np.sin(np.pi * np.minimum(t / 2.4, 1)) ** 1.5 * (t < 2.4) + 0.8 * np.sin(np.pi * np.clip((t - 2.7) / 2.3, 0, 1)) ** 1.5
	return room(fade(noise(5.0, 60, 520, -0.6) * swell + 0.25 * np.sin(2 * np.pi * 46 * t) * swell, 0.1), 2.0, 0.5)


def great_bell():
	t = t_of(6.0)
	x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in ((98, 0.5, 3.2), (196, 0.9, 2.6), (233, 0.45, 1.9), (294, 0.5, 1.6), (392, 0.55, 1.3), (523, 0.25, 0.8), (784, 0.16, 0.5)))
	return room(fade(x + 0.2 * fade(noise(6.0, 900, 5000), 0.0005, 0.03), 0.001), 2.2, 0.45)


def throat(sec, pitch, vowels, breath=0.05):
	"""A small voice: `pitch` and `vowels` are what it passes through, evenly, from start to end."""
	t = t_of(sec)
	k = t / sec
	f = np.interp(k, np.linspace(0, 1, len(pitch)), pitch) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
	phase = 2 * np.pi * np.cumsum(f) / SR
	buzz = sum(np.sin(phase * n) / n ** 1.15 for n in range(1, 22))
	air = noise(sec, 900, 5200, -0.3)
	shapes = {"a": (780, 1250, 2700), "e": (480, 1950, 2700), "i": (320, 2300, 3000), "o": (480, 880, 2600), "u": (340, 760, 2400), "m": (260, 1000, 2200)}
	out = np.zeros_like(t)
	marks = np.linspace(0, 1, len(vowels)) if len(vowels) > 1 else np.array([0.5])
	for j, v in enumerate(vowels):
		width = 1.0 / max(len(vowels) - 1, 1)
		share = np.clip(1 - np.abs(k - marks[j]) / width, 0, 1) if len(vowels) > 1 else np.ones_like(t)
		for n, c in enumerate(shapes[v]):
			band = sosfilt(butter(2, [c * 0.86, c * 1.16], "band", output="sos", fs=SR), buzz + breath * 6 * air)
			out += share * band * (1.0, 0.55, 0.22)[n] * (0.45 if v == "m" else 1.0)
	return out


def voice(what):
	if what == "hello":
		x = mix(0.62, (0, 0.8, fade(throat(0.22, (300, 330, 300), "ee", 0.3), 0.03, None, 0.05)), (0.20, 1.0, fade(throat(0.38, (380, 430, 330), "ou"), 0.03, None, 0.16)))
	elif what == "laugh":
		x = mix(0.95, *[(0.16 * n, 1.0 - 0.15 * n, fade(throat(0.13, (430 - 22 * n, 400 - 22 * n), "a", 0.35), 0.012, None, 0.06)) for n in range(5)])
	elif what == "sigh":
		s = 0.95
		t = t_of(s)
		x = fade(throat(s, (310, 280, 220, 190), "aou", 0.5) * (1 - t / s) ** 1.1 + 0.35 * noise(s, 500, 2600, -0.5) * np.sin(np.pi * np.minimum(t / s * 1.2, 1)) ** 2, 0.12, None, 0.25)
	elif what == "gasp":
		x = mix(0.5, (0, 0.5, fade(noise(0.16, 900, 4200, -0.2), 0.05, None, 0.05)), (0.12, 1.0, fade(throat(0.30, (420, 520, 470), "oo"), 0.03, None, 0.12)))
	elif what == "grumble":
		x = fade(throat(0.75, (190, 170, 200, 160, 150), "mumum", 0.15), 0.05, None, 0.2)
	else:
		x = fade(throat(0.42, (270, 260, 340), "mm", 0.05), 0.04, None, 0.14)
	return room(x, 0.35, 0.10)


def purr():
	sec = 2.8
	t = t_of(sec)
	beat = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(25 + 2.5 * np.sin(2 * np.pi * t / 1.4)) / SR)
	breath = 0.45 + 0.55 * np.sin(np.pi * ((t / 1.4) % 1.0)) ** 0.7
	x = noise(sec, 60, 420, -0.6) * beat ** 3 * breath + 0.5 * np.sin(2 * np.pi * 50 * t) * beat ** 2 * breath
	return fade(low(x, 700), 0.15, None, 0.5)


def mew():
	sec = 0.52
	t = t_of(sec)
	k = t / sec
	f = 560 + 330 * np.sin(np.pi * k ** 0.75) - 120 * k
	saw = sum(np.sin(2 * np.pi * np.cumsum(f * n) / SR) / n ** 1.25 for n in range(1, 12))
	mouth = np.sin(np.pi * np.clip(k * 1.05, 0, 1))
	out = sosfilt(butter(2, [650, 1500], "band", output="sos", fs=SR), saw) * mouth + 0.5 * sosfilt(butter(2, [2100, 3300], "band", output="sos", fs=SR), saw) * mouth ** 2 + 0.25 * low(saw, 700)
	return room(fade(out * np.minimum(k * 9, 1) * (1 - k) ** 0.6, 0.02, None, 0.06), 0.5, 0.15)


def moo():
	"""Low, round and not in a hurry."""
	s = 1.5
	return room(low(fade(throat(s, (118, 136, 142, 134, 112), "muoum", 0.12), 0.22, None, 0.5), 1100), 0.6, 0.18)


def bleat():
	s = 0.7
	t = t_of(s)
	return room(low(fade(throat(s, (330, 372, 360, 318), "meee", 0.2) * (0.72 + 0.28 * np.sin(2 * np.pi * 8.5 * t)), 0.05, None, 0.2), 2600), 0.4, 0.14)


def baa():
	"""Lower and softer than a goat, as if it came through a pillow."""
	s = 0.95
	t = t_of(s)
	return room(low(fade(throat(s, (232, 262, 254, 222), "maaa", 0.16) * (0.80 + 0.20 * np.sin(2 * np.pi * 6.2 * t)), 0.09, None, 0.35), 1700), 0.5, 0.18)


def cluck():
	made = [(0.0, 0.6, 0.10, 330), (0.20, 0.5, 0.09, 315), (0.38, 0.55, 0.09, 325), (0.60, 1.0, 0.24, 400)]
	return room(low(mix(1.0, *[(at, loud, fade(throat(sec, (f, f * 1.22, f * 0.86), "oa", 0.3), 0.012, None, sec * 0.55)) for at, loud, sec, f in made]), 2300), 0.35, 0.12)


# ---- loops: machines ----

def bubble():
	sec = 6.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.15, 0.6), tone(rng.uniform(170, 520), 0.12, rng.uniform(0.018, 0.045), bend=-rng.uniform(0.25, 0.5), a=0.006)) for _ in range(80)]
	return ring_mix(sec, parts) + 0.05 * noise(sec, 120, 700, -0.5)


def fire():
	sec = 7.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.1, 0.9) ** 2, fade(noise(0.03, rng.uniform(900, 2500), 7000), 0.0005, rng.uniform(0.002, 0.008))) for _ in range(90)]
	return ring_mix(sec, parts) * 0.6 + 0.16 * noise(sec, 60, 420, -0.6) * slow(sec, 3, 0.7, 1.0)


def loom():
	sec = 4.8
	parts = []
	for i in range(8):
		parts += [(i * 0.6, 0.5, tone(190 + 14 * (i % 2), 0.18, 0.035, WOOD, 0.001)), (i * 0.6 + 0.27, 0.32, tone(300, 0.14, 0.025, WOOD, 0.001)), (i * 0.6 + 0.05, 0.10, fade(noise(0.2, 900, 3800), 0.04, 0.06))]
	return ring_mix(sec, parts)


def saw():
	sec = 4.0
	parts = [(i * 0.5, 0.35 if i % 2 else 0.5, fade(low(noise(0.36, 700, 5200, -0.2), 3600) * np.sin(np.pi * t_of(0.36) / 0.36), 0.03)) for i in range(8)]
	return ring_mix(sec, parts)


def chip():
	sec = 4.5
	parts = []
	for i in range(6):
		parts += [(i * 0.75, 0.4, tone(2100 * rng.uniform(0.94, 1.08), 0.3, 0.05, BELL, 0.001)), (i * 0.75, 0.3, fade(noise(0.05, 1800, 7000), 0.001, 0.01))]
	return room(ring_mix(sec, parts), 0.5, 0.12, True)


def drip():
	sec = 6.0
	parts = [(at, 0.4, tone(f, 0.25, 0.05, bend=-0.35, a=0.004)) for at, f in ((0.2, 720), (1.1, 930), (1.9, 640), (3.1, 830), (3.9, 1040), (5.0, 700))]
	return room(ring_mix(sec, parts), 0.8, 0.4, True) + 0.03 * noise(sec, 200, 1200, -0.4)


def hum():
	sec = 8.0
	t = t_of(sec)
	x = np.zeros_like(t)
	for f, amp, c in ((110, 0.5, 2), (165, 0.32, 3), (220, 0.28, 5), (330, 0.14, 4), (440.0, 0.07, 7)):
		f = round(f * sec) / sec
		x += amp * np.sin(2 * np.pi * f * t) * slow(sec, c, 0.55, 1.0, c * 0.13)
	return x


def trickle():
	sec = 6.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.04, 0.2), tone(rng.uniform(600, 1900), 0.07, rng.uniform(0.01, 0.025), bend=-0.3, a=0.004)) for _ in range(170)]
	return ring_mix(sec, parts) + 0.09 * noise(sec, 700, 3600, -0.4)


def rustle():
	sec = 5.0
	parts = [(i * 1.25 + rng.uniform(0, 0.3), 0.25, fade(noise(0.4, 1500, 6000, -0.2) * np.sin(np.pi * t_of(0.4) / 0.4) ** 2)) for i in range(4)] + [(i * 1.25 + 0.7, 0.3, tone(760, 0.1, 0.03, bend=-0.4)) for i in range(4)]
	return ring_mix(sec, parts)


# ---- the house, and her own things ----

def cloth():
	"""A skirt going round."""
	return mix(0.55, (0, 0.8, fade(noise(0.5, 700, 4200, -0.4) * np.sin(np.pi * t_of(0.5) / 0.5) ** 1.5)), (0.16, 0.5, fade(noise(0.3, 1800, 7000, -0.3) * np.sin(np.pi * t_of(0.3) / 0.3) ** 2)))


def kiss():
	return room(mix(0.35, (0, 0.5, fade(noise(0.05, 1800, 5200, -0.1), 0.002, 0.018)), (0.03, 0.4, tone(980, 0.14, 0.035, bend=1.2))), 0.4, 0.12)


def hairbrush():
	"""Two long strokes."""
	stroke = lambda: noise(0.62, 2200, 8200, -0.25) * np.sin(np.pi * t_of(0.62) / 0.62) ** 1.3 * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 46 * t_of(0.62))))
	return mix(1.7, (0, 0.5, fade(stroke())), (0.85, 0.45, fade(stroke())))


def spray():
	return mix(0.9, (0, 0.35, tone(620, 0.05, 0.012, WOOD, 0.001)), (0.03, 0.7, fade(noise(0.5, 3200, 11000, 0.1), 0.02, 0.16)), (0.3, 0.16, tone(2100, 0.5, 0.16, BELL, 0.002)))


def cup():
	return room(mix(0.7, (0, 0.6, tone(2350, 0.5, 0.09, BELL, 0.001)), (0.012, 0.35, tone(3600, 0.3, 0.05, BELL, 0.001)), (0, 0.2, fade(noise(0.02, 2000, 8000), 0.001, 0.006))), 0.4, 0.15)


def pour():
	sec = 2.2
	t = t_of(sec)
	return 0.5 * fade(noise(sec, 500, 2600, -0.5) * np.sin(np.pi * t / sec) ** 0.6) + mix(sec, *[(0.1 + 0.085 * i, 0.14, tone(420 + 26 * i + rng.uniform(-40, 40), 0.12, 0.03, bend=0.5)) for i in range(22)])


def bath():
	sec = 6.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.05, 0.2), tone(rng.uniform(300, 1100), 0.12, 0.028, bend=0.8)) for _ in range(70)]
	return ring_mix(sec, parts) + 0.10 * noise(sec, 2500, 9000, -0.2) * slow(sec, 2, 0.6, 1.0)


def roof_rain():
	"""Rain, heard from under a roof: dull drumming, and drops on the glass."""
	sec = 8.0
	drops = [(rng.uniform(0, sec), rng.uniform(0.03, 0.14), tone(rng.uniform(900, 2400), 0.05, 0.010, WOOD, 0.001)) for _ in range(150)]
	return 0.55 * noise(sec, 120, 900, -0.7) * slow(sec, 3, 0.75, 1.0) + ring_mix(sec, drops)


def hearth():
	sec = 7.0
	cracks = [(rng.uniform(0, sec), rng.uniform(0.1, 0.5) ** 1.5, fade(noise(0.03, 900, 5200), 0.0008, 0.006)) for _ in range(52)]
	return 0.42 * noise(sec, 60, 420, -0.6) * slow(sec, 4, 0.7, 1.0) + ring_mix(sec, cracks)


# ---- loops: getting about ----

def flight():
	sec = 7.0
	return 0.5 * noise(sec, 180, 1300, -0.7) * slow(sec, 3, 0.7, 1.0) + 0.12 * noise(sec, 1500, 5000, -0.3) * slow(sec, 5, 0.4, 1.0, 0.3)


def carriage():
	sec = 2.4
	parts = []
	for i in range(4):
		for off, amp in ((0.0, 0.5), (0.16, 0.36)):
			parts.append((i * 0.6 + off, amp, mix(0.12, (0, 0.8, tone(330, 0.1, 0.018, WOOD, 0.001)), (0, 0.2, fade(noise(0.04, 900, 3000), 0.001, 0.01)))))
	parts += [(i * 0.6 + 0.35, 0.1, tone(2350 + 90 * i, 0.3, 0.07, BELL, 0.001)) for i in range(4)]
	return ring_mix(sec, parts) + 0.12 * noise(sec, 90, 600, -0.5) * slow(sec, 8, 0.6, 1.0)


def train():
	sec = 2.0
	parts = []
	for i in range(4):
		parts += [(i * 0.5, 0.35, fade(noise(0.22, 250, 2200, -0.5), 0.012, 0.06)), (i * 0.5 + 0.08, 0.4, tone(140, 0.12, 0.025, WOOD, 0.001)), (i * 0.5 + 0.20, 0.3, tone(155, 0.12, 0.022, WOOD, 0.001))]
	return ring_mix(sec, parts) + 0.12 * noise(sec, 80, 500, -0.4)


def splash():
	drops = [(rng.uniform(0.12, 0.75), rng.uniform(0.04, 0.14), tone(rng.uniform(450, 1500), 0.08, 0.022, bend=-0.4)) for _ in range(22)]
	return mix(1.1, (0, 0.8, tone(95, 0.3, 0.07, bend=0.9)), (0.01, 0.55, fade(noise(0.9, 350, 5200, -0.35), 0.012, 0.16)), (0.05, 0.3, fade(noise(0.9, 1500, 8000, -0.2), 0.05, 0.22)), *drops)


def swim():
	v = rng.uniform(0.9, 1.12)
	push = fade(noise(0.7, 260 * v, 2100 * v, -0.55) * np.sin(np.pi * t_of(0.7) / 0.7) ** 1.6)
	drops = [(rng.uniform(0.3, 0.75), rng.uniform(0.03, 0.09), tone(rng.uniform(500, 1200), 0.07, 0.02, bend=-0.4)) for _ in range(7)]
	return mix(0.95, (0, 0.5, push), *drops)


def paddle():
	sec = 4.0
	parts = [(i * 1.0, 0.4, fade(noise(0.7, 280, 2200, -0.5) * np.sin(np.pi * t_of(0.7) / 0.7) ** 1.5)) for i in range(4)]
	return ring_mix(sec, parts) + 0.3 * trickle()[:int(sec * SR)] * slow(sec, 1, 0.8, 0.8)


# ---- the waltz behind the looking glass: one song in five coats, all the same length ----

BEAT = 60 / 92
BARS = 16
SONG = BEAT * 3 * BARS
CHORDS = "D Bm G A D F#m G A Bm G D A G A D D".split()
ROOTS = {"D": (-19, 4, 7), "Bm": (-22, 3, 7), "G": (-26, 4, 7), "A": (-24, 4, 7), "F#m": (-27, 3, 7)}
TUNE = [(9, 2), (7, 1), (5, 2), (2, 1), (2, 1), (5, 1), (10, 1), (9, 2), (7, 1), (9, 2), (12, 1), (16, 1), (14, 1), (12, 1), (14, 2), (10, 1), (7, 3),
	(14, 2), (12, 1), (10, 1), (9, 1), (7, 1), (9, 2), (5, 1), (4, 2), (7, 1), (10, 1), (9, 1), (5, 1), (7, 2), (4, 1), (5, 3), (0, 1), (2, 1), (4, 1)]
UNDER = [(5, 3), (2, 3), (-2, 3), (4, 3), (5, 3), (4, 3), (2, 3), (0, 3), (2, 3), (-2, 3), (5, 3), (0, 3), (-2, 3), (0, 3), (-3, 3), (-3, 3)]
pitch = lambda n: 440 * 2 ** (n / 12)


def song_box():
	"""The comb of a music box, never quite even."""
	parts, at = [], 0.0
	for n, beats in TUNE:
		wait = rng.uniform(-0.008, 0.012)
		loud = rng.uniform(0.85, 1.0)
		parts.append((at + 0.02 + wait, 0.55 * loud, tone(pitch(n + 12), 3.4, 1.25, ((1, 1.0), (3.01, 0.24), (6.1, 0.10), (9.7, 0.03)))))
		parts.append((at + 0.02 + wait, 0.05, fade(noise(0.05, 2500, 9000), 0.001, 0.008)))
		if beats >= 2:
			parts.append((at + 0.02 + BEAT, 0.16, tone(pitch(n), 2.6, 0.9, CELESTA)))
		at += beats * BEAT
	return room(ring_mix(SONG, parts), 1.3, 0.34, True)


def song_harp():
	parts = []
	for bar, name in enumerate(CHORDS):
		root, third, fifth = ROOTS[name]
		for k, up in enumerate((12, 12 + third, 12 + fifth, 24, 24 + third, 12 + fifth)):
			n = root + up
			parts.append((bar * 3 * BEAT + k * BEAT / 2 + 0.02, 0.42 if k == 0 else 0.30, tone(pitch(n), 2.8, 0.85, ((1, 1.0), (2, 0.42), (3, 0.17), (4, 0.07)), 0.002)))
	return room(ring_mix(SONG, parts), 1.4, 0.32, True)


def song_strings():
	parts = []
	for bar, name in enumerate(CHORDS):
		root, third, fifth = ROOTS[name]
		sec = 3 * BEAT + 1.1
		t = t_of(sec)
		swell = np.minimum(t / 0.75, 1) * np.minimum((sec - t) / 1.0, 1)
		for n in (root + 12, root + 12 + third, root + 12 + fifth, root + 24):
			x = np.zeros_like(t)
			for off in (-0.05, 0.0, 0.06):
				f = pitch(n + off) * (1 + 0.0022 * np.sin(2 * np.pi * (4.7 + off) * t + bar))
				phase = 2 * np.pi * np.cumsum(f) / SR
				x += sum(np.sin(phase * h) / h ** 1.75 for h in range(1, 7))
			parts.append((bar * 3 * BEAT, 0.075, low(x, 2100) * swell ** 1.4))
	return room(ring_mix(SONG, parts), 1.6, 0.36, True)


def song_voice():
	"""Somebody humming the other part, a long way off."""
	parts, at = [], 0.0
	for n, beats in UNDER:
		sec = beats * BEAT + 0.45
		t = t_of(sec)
		f = pitch(n) * (1 + 0.006 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / 0.8, 1))
		phase = 2 * np.pi * np.cumsum(f) / SR
		x = np.sin(phase) + 0.30 * np.sin(2 * phase) + 0.10 * np.sin(3 * phase) + 0.05 * low(rng.normal(size=len(t)), 1800)
		parts.append((at, 0.34, x * np.minimum(t / 0.28, 1) * np.minimum((sec - t) / 0.5, 1)))
		at += beats * BEAT
	return room(ring_mix(SONG, parts), 1.7, 0.45, True)


def song_floor():
	"""The one, two, three of it: a soft bass, and glass on the off beats."""
	parts = []
	for bar, name in enumerate(CHORDS):
		root, third, fifth = ROOTS[name]
		parts.append((bar * 3 * BEAT + 0.01, 0.75, tone(pitch(root), 2.0, 0.75, ((1, 1.0), (2, 0.22)), 0.012)))
		for k in (1, 2):
			for n in (root + 24 + third, root + 24 + fifth):
				parts.append(((bar * 3 + k) * BEAT + 0.01, 0.16, tone(pitch(n), 0.9, 0.22, CELESTA)))
		if bar % 4 == 3:
			for k in range(5):
				parts.append(((bar * 3 + 1 + k * 0.4) * BEAT, 0.07, tone(pitch(root + 36 + (0, third, fifth, 12, 12 + third)[k]), 2.2, 0.8, BELL)))
	return room(ring_mix(SONG, parts), 1.3, 0.28, True)


# ---- loops: what is in the air ----

def birds():
	sec = 26.0
	parts = [(0, 0, np.zeros(1))]
	for _ in range(15):   # each bird says its own thing twice or thrice
		at, base, amp = rng.uniform(0, sec), rng.uniform(2100, 4300), rng.uniform(0.05, 0.22)
		song = [(rng.uniform(-0.25, 0.3), rng.uniform(0.05, 0.13), rng.uniform(-0.25, 0.25)) for _ in range(rng.integers(2, 6))]
		for rep in range(rng.integers(1, 4)):
			when = at + rep * 0.9
			for lift, long, slide in song:
				t = t_of(long)
				f = base * (1 + lift) * (1 + slide * t / long + 0.02 * np.sin(2 * np.pi * 32 * t))
				parts.append((when, amp, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / long) ** 1.5))
				when += long + rng.uniform(0.02, 0.07)
	return room(ring_mix(sec, parts), 1.6, 0.5, True) + 0.012 * noise(sec, 200, 2500, -0.6)


def crickets():
	sec = 20.0
	t = t_of(sec)
	x = np.zeros_like(t)
	for f, rate, amp, c in ((4150, 2.4, 0.10, 2), (4620, 1.9, 0.07, 3), (3780, 2.9, 0.05, 5)):
		rate = round(rate * sec) / sec
		burst = (np.sin(2 * np.pi * rate * t) > 0.25) * (0.5 + 0.5 * np.sin(2 * np.pi * round(34 * sec) / sec * t)) ** 2
		x += amp * np.sin(2 * np.pi * round(f * sec) / sec * t) * low(burst, 300) * slow(sec, c, 0.35, 1.0, c * 0.2)
	owl = [(at, 0.10, np.sin(2 * np.pi * np.cumsum(np.full(int(0.42 * SR), 355.0)) / SR) * np.sin(np.pi * t_of(0.42) / 0.42) ** 1.3) for at in (6.0, 6.55, 7.4)]
	return room(x + ring_mix(sec, owl), 1.4, 0.3, True) + 0.01 * noise(sec, 150, 1200, -0.7)


def wind():
	sec = 22.0
	x = noise(sec, 120, 700, -0.6) * slow(sec, 2, 0.35, 1.0) + 0.5 * noise(sec, 420, 900, 0.0) * slow(sec, 3, 0.05, 0.6, 0.4) + 0.15 * noise(sec, 1200, 4000, -0.4) * slow(sec, 5, 0.1, 0.8, 0.2)
	return x * 0.4


def rain():
	sec = 14.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.03, 0.16), fade(noise(0.02, 1800, 8000), 0.0005, 0.003)) for _ in range(900)]
	parts += [(rng.uniform(0, sec), rng.uniform(0.03, 0.1), tone(rng.uniform(900, 2200), 0.05, 0.01, bend=-0.3)) for _ in range(130)]
	return ring_mix(sec, parts) + 0.13 * noise(sec, 900, 7000, -0.3) * slow(sec, 2, 0.8, 1.0)


def sea():
	sec = 24.0
	x = np.zeros(int(sec * SR))
	for k in range(3):
		swell = np.maximum(np.sin(np.pi * ((t_of(sec) / sec * 3 + k / 3) % 1.0)), 0) ** 3
		x += noise(sec, 150, 2600, -0.5) * swell * (0.5 if k % 2 else 0.7)
	return 0.35 * x + 0.05 * noise(sec, 100, 600, -0.5)


def frogs():
	sec = 21.0
	parts = []
	for who in range(7):
		f, gap, amp, at = rng.uniform(95, 210), rng.uniform(1.6, 3.1), rng.uniform(0.08, 0.28), rng.uniform(0, 3)
		while at < sec - 0.6:
			if rng.random() < 0.72:
				t = t_of(0.32)
				croak = sum(np.sin(2 * np.pi * f * k * t) / k ** 0.7 for k in range(2, 11)) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 27 * t))) * np.sin(np.pi * t / 0.32)
				parts.append((at, amp, low(croak, 1500) * 0.5))
			at += gap
	return room(ring_mix(sec, parts), 1.3, 0.35, True) + 0.012 * noise(sec, 200, 1500, -0.5)


def grove():
	sec = 24.0
	scale = [0, 3, 5, 7, 10, 12, 15, 17, 19]
	parts = [(rng.uniform(0, sec), rng.uniform(0.04, 0.13), tone(523.25 * 2 ** (scale[rng.integers(len(scale))] / 12), 2.4, 0.7, CELESTA, 0.02)) for _ in range(24)]
	t = t_of(sec)
	pad = sum(a * np.sin(2 * np.pi * round(f * sec) / sec * t) * slow(sec, c, 0.2, 1.0, c * 0.17) for f, a, c in ((196, 0.10, 2), (293.66, 0.08, 3), (392, 0.05, 4)))
	return room(ring_mix(sec, parts), 2.0, 0.6, True) + pad * 0.6


def deep():
	sec = 14.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.03, 0.10), tone(rng.uniform(260, 620), 0.12, 0.035, bend=-0.35)) for _ in range(34)]
	return ring_mix(sec, parts) + 0.5 * noise(sec, 40, 190, -0.7) * slow(sec, 1, 0.6, 1.0) + 0.09 * noise(sec, 300, 900, -0.5) * slow(sec, 2, 0.2, 1.0)


def crater():
	sec = 18.0
	pops = [(rng.uniform(0, sec), rng.uniform(0.1, 0.4), tone(rng.uniform(55, 110), 0.4, 0.09, bend=-0.3, a=0.02)) for _ in range(22)]
	return 0.32 * noise(sec, 35, 170, -0.4) * slow(sec, 2, 0.6, 1.0) + ring_mix(sec, pops) * 0.6 + 0.02 * noise(sec, 700, 3000, -0.4)

# ---- so that nothing in the island is mute ----

def glass_step():
	"""A foot on water that holds: a soft touch, and a ring going out."""
	v = rng.choice([1.0, 1.122, 1.335])
	return room(mix(0.9, (0, 0.35, tone(110, 0.14, 0.03, bend=0.4)), (0, 0.12, fade(noise(0.16, 500, 2600, -0.4), 0.02, 0.05)), (0.015, 0.22, tone(587 * v, 0.85, 0.22, CELESTA, 0.006)), (0.06, 0.08, tone(1174 * v, 0.6, 0.16, CELESTA, 0.01))), 1.2, 0.4)


def done():
	return room(mix(0.5, (0, 0.5, tone(520, 0.1, 0.03, bend=-0.35, a=0.004)), (0.05, 0.4, tone(1046, 0.4, 0.11, CELESTA)), (0.11, 0.3, tone(1568, 0.4, 0.12, CELESTA))), 0.5, 0.2)


def shutter():
	return mix(0.5, (0, 0.6, fade(noise(0.03, 1500, 7000), 0.0005, 0.005)), (0.07, 0.5, fade(noise(0.04, 900, 5000), 0.0005, 0.008)), (0.07, 0.4, tone(260, 0.07, 0.015, WOOD, 0.001)), (0.12, 0.12, tone(1975, 0.35, 0.10, BELL)))


def umbrella():
	return mix(0.45, (0, 0.45, fade(noise(0.18, 400, 3000, -0.4) * np.linspace(0, 1, int(0.18 * SR)) ** 2, 0.02)), (0.17, 0.8, tone(150, 0.14, 0.03, bend=0.8)), (0.17, 0.45, fade(noise(0.2, 700, 4500, -0.3), 0.001, 0.035)), (0.20, 0.25, tone(1300, 0.05, 0.008, WOOD, 0.001)))


def shop_bell():
	return room(mix(1.4, *[(at, amp, tone(f, 1.1, 0.24, BELL, 0.001)) for at, amp, f in ((0, 0.5, 1760), (0.11, 0.35, 2217), (0.23, 0.4, 1760), (0.38, 0.2, 2217), (0.55, 0.1, 1760))]), 0.5, 0.18)


def chest():
	t = t_of(0.4)
	creak = sosfilt(butter(2, [300, 1200], "band", output="sos", fs=SR), np.sign(np.sin(2 * np.pi * np.cumsum(30 + 34 * t / 0.4) / SR))) * np.sin(np.pi * t / 0.4)
	return room(mix(0.65, (0, 0.6, tone(210, 0.1, 0.02, WOOD, 0.001)), (0.05, 0.3, fade(creak)), (0.45, 0.6, tone(105, 0.16, 0.04, WOOD, 0.001))), 0.4, 0.15)


def whistle():
	"""A small train that is pleased to see somebody: two notes, mostly air."""
	def toot(sec, up):
		t = t_of(sec)
		shape = np.minimum(t / 0.05, 1) * np.minimum((sec - t) / 0.12, 1)
		x = sum(a * np.sin(2 * np.pi * np.cumsum(f * up * (1 - 0.03 * np.exp(-t / 0.06))) / SR + k) for k, (f, a) in enumerate(((587.3, 0.4), (740.0, 0.35), (880.0, 0.3), (1174.7, 0.08))))
		return (x + 0.16 * noise(sec, 900, 4000, -0.4)) * shape
	return room(mix(1.35, (0, 0.5, toot(0.28, 1.0)), (0.38, 0.6, toot(0.85, 1.0))), 1.8, 0.45)


def mount():
	t = t_of(0.7)
	air = noise(0.7, 260, 2600, -0.5) * np.sin(np.pi * (t / 0.7) ** 0.7) ** 2
	return room(mix(1.1, (0, 0.45, fade(air)), *[(0.10 + 0.07 * i, 0.16, tone(440 * 2 ** (n / 12), 0.6, 0.18, CELESTA)) for i, n in enumerate((5, 9, 12, 17))]), 0.8, 0.25)


def chirp():
	"""The young dragon, saying whatever it is that she says."""
	def one(sec, a, b, c):
		t = t_of(sec)
		k = t / sec
		f = a + (b - a) * np.sin(np.pi * k * 0.5) + c * np.sin(np.pi * k) + 14 * np.sin(2 * np.pi * 31 * t)
		p = 2 * np.pi * np.cumsum(f) / SR
		return (np.sin(p) + 0.35 * np.sin(2 * p) + 0.15 * np.sin(3 * p) + 0.10 * noise(sec, 900, 4000, -0.3)) * np.sin(np.pi * k) ** 0.8
	return room(mix(0.9, (0, 0.5, one(0.16, 620, 820, 90)), (0.21, 0.6, one(0.34, 760, 560, 330))), 1.4, 0.4)


def swell():
	"""Something large coming awake, and light with it."""
	sec = 4.2
	t = t_of(sec)
	k = t / sec
	rise = k ** 2.2 * np.minimum((sec - t) / 1.0, 1)
	x = sum(a * np.sin(2 * np.pi * f * t + i) for i, (f, a) in enumerate(((146.8, 0.4), (220, 0.35), (293.7, 0.3), (440, 0.22), (587.3, 0.14), (880, 0.07)))) * rise
	parts = [(rng.uniform(0.8, 3.6), rng.uniform(0.04, 0.12), tone(587.3 * 2 ** (rng.choice([0, 4, 7, 12, 16, 19]) / 12), 1.4, 0.4, CELESTA)) for _ in range(26)]
	return room(mix(sec + 1.2, (0, 0.5, x), (0, 0.10, noise(sec, 400, 5000, -0.4) * rise), *parts), 2.2, 0.55)


def stone():
	"""A very large wheel, turning on a very old floor."""
	sec = 7.0
	t = t_of(sec)
	shape = np.minimum(t / 0.8, 1) * np.minimum((sec - t) / 0.9, 1)
	grit = [(rng.uniform(0.3, 6.2), rng.uniform(0.05, 0.22), fade(noise(0.08, 200, 1800, -0.4), 0.002, 0.02)) for _ in range(90)]
	return room(mix(sec + 0.6, (0, 0.5, noise(sec, 35, 230, -0.5) * shape * (0.7 + 0.3 * np.sin(2 * np.pi * 2.3 * t))), (0, 0.16, noise(sec, 200, 900, -0.5) * shape * (0.6 + 0.4 * np.sin(2 * np.pi * 3.1 * t))), (6.1, 1.6, tone(48, 0.9, 0.22, bend=0.4)), *grit), 2.0, 0.4)


def heart():
	beat = lambda: mix(0.6, (0, 0.9, tone(52, 0.35, 0.09, bend=0.5, a=0.012)), (0.24, 0.6, tone(46, 0.35, 0.08, bend=0.4, a=0.012)))
	return room(mix(5.6, (0, 0.5, beat()), (1.6, 0.8, beat()), (3.2, 1.0, beat())), 1.6, 0.35)


def dragon():
	"""One word, from somebody who has not said one for three hundred years."""
	sec = 3.4
	t = t_of(sec)
	k = t / sec
	f = 62 + 26 * np.sin(np.pi * k) + 1.2 * np.sin(2 * np.pi * 4.2 * t)
	x = sum(np.sin(2 * np.pi * np.cumsum(f * n) / SR) / n for n in range(1, 16))
	a, b = low(x, 380), sosfilt(butter(2, [420, 900], "band", output="sos", fs=SR), x)
	return room(fade((a + b * np.sin(np.pi * k) ** 2 + 0.22 * noise(sec, 70, 600, -0.6)) * np.sin(np.pi * k) ** 0.9, 0.15, None, 0.4), 2.6, 0.55)


def thunder():
	"""A long way off, over the sea, and not cross with anybody."""
	sec = 5.0
	t = t_of(sec)
	x = sum(a * np.exp(-((t - at) / w) ** 2) for at, a, w in ((0.6, 0.7, 0.35), (1.3, 1.0, 0.5), (2.3, 0.6, 0.6), (3.2, 0.3, 0.7)))
	return room(fade(noise(sec, 28, 170, -0.6) * x, 0.1, None, 0.5), 2.4, 0.5)


def anvil():
	return room(mix(1.6, *[(at, amp, mix(0.6, (0, 0.5, tone(1420 * v, 0.55, 0.10, BELL, 0.001)), (0, 0.3, fade(noise(0.03, 1500, 6000), 0.0005, 0.005)))) for at, amp, v in ((0, 1.0, 1.0), (0.34, 0.35, 1.06), (0.62, 0.95, 0.99), (0.96, 0.3, 1.06))]), 1.0, 0.35)


def _people(sec, many, laughs):
	"""Folk talking all at once, too far off for any of the words."""
	parts = []
	for _ in range(many):
		at, base = rng.uniform(0, sec), rng.choice([rng.uniform(105, 150), rng.uniform(190, 270)])
		amp = rng.uniform(0.05, 0.22)
		for _ in range(rng.integers(3, 8)):
			long = rng.uniform(0.11, 0.26)
			parts.append((at, amp, fade(throat(long, base * rng.uniform(0.88, 1.2, 2), "".join(rng.choice(list("aeiou"), 2)), 0.2), 0.03, None, 0.05)))
			at += long + rng.uniform(0.0, 0.07)
	for _ in range(laughs):
		at, base = rng.uniform(0, sec), rng.uniform(230, 400)
		parts += [(at + 0.16 * n, 0.12 - 0.015 * n, fade(throat(0.13, (base - 12 * n, base - 26 * n), "a", 0.35), 0.012, None, 0.06)) for n in range(5)]
	return parts


def cheer():
	sec = 3.0
	t = t_of(sec)
	calls = [(rng.uniform(0, 0.7), rng.uniform(0.1, 0.3), fade(throat(rng.uniform(0.7, 1.3), np.array([1.0, 1.35, 1.1]) * rng.uniform(170, 420), rng.choice(["ae", "eia", "oa"]), 0.3), 0.08, None, 0.4)) for _ in range(20)]
	claps = [(rng.uniform(0.2, 2.6), rng.uniform(0.05, 0.2) , fade(noise(0.03, 800, 3800), 0.0005, 0.007)) for _ in range(150)]
	return room(fade(mix(sec, *calls, *claps) * np.minimum((sec - t) / 1.4, 1), 0.02), 1.4, 0.4)


def town():
	sec = 24.0
	parts = _people(sec, 46, 3)
	parts += [(rng.uniform(0, sec), rng.uniform(0.03, 0.09), tone(rng.uniform(1900, 2900), 0.3, 0.05, BELL, 0.001)) for _ in range(9)]
	parts += [(rng.uniform(0, sec), rng.uniform(0.05, 0.14), tone(rng.uniform(140, 260), 0.14, 0.03, WOOD, 0.001)) for _ in range(16)]
	return low(room(ring_mix(sec, parts), 1.6, 0.6, True), 2600) + 0.02 * noise(sec, 150, 900, -0.5)


def feast():
	sec = 24.0
	parts = _people(sec, 120, 14)
	parts += [(rng.uniform(0, sec), rng.uniform(0.03, 0.10), fade(noise(0.03, 900, 3500), 0.0005, 0.007)) for _ in range(60)]
	parts += [(rng.uniform(0, sec), rng.uniform(0.03, 0.09), tone(rng.uniform(1700, 2900), 0.4, 0.07, BELL, 0.001)) for _ in range(22)]
	return low(room(ring_mix(sec, parts), 1.6, 0.6, True), 3200)


def river():
	sec = 12.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.03, 0.15), tone(rng.uniform(320, 1300), 0.1, rng.uniform(0.014, 0.035), bend=-0.3, a=0.005)) for _ in range(300)]
	return ring_mix(sec, parts) + 0.22 * noise(sec, 250, 2400, -0.5) * slow(sec, 3, 0.75, 1.0) + 0.06 * noise(sec, 1800, 6000, -0.3) * slow(sec, 5, 0.5, 1.0, 0.3)


def cave():
	sec = 22.0
	parts = [(rng.uniform(0, sec), rng.uniform(0.05, 0.2), tone(rng.uniform(620, 1500), 0.3, 0.05, bend=-0.3, a=0.004)) for _ in range(13)]
	parts += [(rng.uniform(0, sec), 0.10, tone(rng.uniform(60, 90), 1.2, 0.3, bend=-0.2, a=0.05)) for _ in range(3)]
	return room(ring_mix(sec, parts), 2.6, 0.9, True) + 0.10 * noise(sec, 40, 240, -0.6) * slow(sec, 2, 0.4, 1.0) + 0.02 * noise(sec, 300, 900, -0.4) * slow(sec, 3, 0.1, 1.0, 0.4)


def mere():
	"""A sea with nothing in it but the sky: glass, humming, and a very slow breath."""
	sec = 26.0
	t = t_of(sec)
	pad = sum(a * np.sin(2 * np.pi * round(f * (1 + d) * sec) / sec * t) * slow(sec, c, 0.15, 1.0, c * 0.21) for f, a, c in ((293.7, 0.10, 2), (440, 0.08, 3), (587.3, 0.05, 5), (880, 0.02, 4)) for d in (0.0, 0.0012))
	parts = [(rng.uniform(0, sec), rng.uniform(0.02, 0.07), tone(1174.7 * 2 ** (rng.choice([0, 2, 4, 7, 9, 12]) / 12), 2.4, 0.6, CELESTA, 0.02)) for _ in range(12)]
	return room(ring_mix(sec, parts), 2.6, 0.8, True) + 0.7 * pad + 0.05 * noise(sec, 150, 900, -0.6) * slow(sec, 2, 0.1, 1.0)


def silk():
	"""A ribbon carrying things along, a hand's breadth over the grass."""
	sec = 6.0
	parts = [(i * 0.75 + rng.uniform(0, 0.2), 0.10, tone(rng.choice([880, 987.8, 1174.7, 1318.5]), 0.6, 0.15, CELESTA)) for i in range(8)]
	return ring_mix(sec, parts) + 0.10 * noise(sec, 700, 3800, -0.4) * slow(sec, 4, 0.4, 1.0)


def cable():
	sec = 4.0
	t = t_of(sec)
	parts = [(i * 1.0, 0.3, mix(0.16, (0, 0.8, tone(210, 0.14, 0.025, WOOD, 0.001)), (0.07, 0.5, tone(180, 0.08, 0.02, WOOD, 0.001)))) for i in range(4)]
	return ring_mix(sec, parts) + 0.12 * noise(sec, 120, 900, -0.5) * slow(sec, 4, 0.6, 1.0) + 0.05 * np.sin(2 * np.pi * 98 * t) + 0.03 * np.sin(2 * np.pi * 147 * t)


# ---- what "ding" and "wish" used to say all by themselves ----

GLASS = ((1, 1.0), (2.32, 0.30), (4.25, 0.12))
HUM = ((1, 1.0), (2.0, 0.35), (3.0, 0.10))


def semi(n):
	return 440 * 2 ** (n / 12)


def pad(seq, sec, rise, amp=0.3):
	"""A held chord that comes up out of nothing and goes back there."""
	t = t_of(sec)
	x = sum(np.sin(2 * np.pi * semi(n) * d * t + k) for k, n in enumerate(seq) for d in (0.9985, 1.0015)) / len(seq)
	return amp * x * np.minimum(t / rise, 1.0) ** 1.5 * np.cos(np.pi / 2 * np.clip((t - rise) / (sec - rise), 0, 1)) ** 2


def hand_bell():
	return room(mix(2.4, (0, 0.55, tone(880, 2.3, 0.75, BELL, 0.002)), (0, 0.25, tone(440, 2.3, 0.9, HUM, 0.01))), 1.3, 0.25)


def sea_bell():
	return room(mix(3.6, (0, 0.6, tone(392, 3.5, 1.3, BELL, 0.004)), (0, 0.4, tone(196, 3.5, 1.5, HUM, 0.02))), 2.2, 0.4)


def note():
	return room(tone(1180, 1.6, 0.42, CELESTA, 0.002) * 0.6, 1.2, 0.28)


def glass():
	return room(mix(1.4, (0, 0.5, tone(1568, 1.3, 0.34, GLASS, 0.002)), (0.05, 0.22, tone(2349, 1.2, 0.28, GLASS, 0.002))), 1.0, 0.25)


def lamp():
	return room(mix(1.4, (0, 0.5, pad([3, 10], 1.3, 0.22, 0.5)), (0.10, 0.28, tone(semi(15), 1.1, 0.32, CELESTA, 0.012)), (0, 0.10, fade(noise(0.4, 400, 2200, -0.5), 0.12, 0.10))), 0.9, 0.25)


def made():
	return room(mix(1.5, (0, 0.4, tone(semi(3), 0.7, 0.16, WOOD, 0.002)), (0.07, 0.5, tone(semi(10), 1.2, 0.34, CELESTA)), (0.16, 0.5, tone(semi(15), 1.3, 0.42, CELESTA))), 0.9, 0.25)


def wake():
	run = [(0.15 + i * 0.13, 0.22 + 0.05 * i, tone(semi(n), 1.8, 0.6, CELESTA, 0.006)) for i, n in enumerate([-9, -2, 3, 7, 10, 15])]
	return room(mix(3.0, (0, 0.9, pad([-9, -2, 3, 7], 2.9, 1.1)), *run), 1.8, 0.35)


def reward():
	chord = [(0.42, 0.34, tone(semi(n), 1.8, 0.7, CELESTA, 0.008)) for n in (3, 7, 10, 15)]
	return room(mix(2.4, (0, 0.42, tone(semi(-2), 1.0, 0.4, CELESTA, 0.004)), (0.14, 0.42, tone(semi(3), 1.0, 0.4, CELESTA, 0.004)), (0.28, 0.42, tone(semi(7), 1.0, 0.4, CELESTA, 0.004)), *chord), 1.3, 0.3)


def memory():
	seq = [(0.35 + i * 0.30, 0.34, tone(semi(n), 1.6, 0.55, CELESTA, 0.010)) for i, n in enumerate([14, 10, 7, 9])]
	return room(mix(3.0, (0, 0.6, pad([-5, 2, 7], 2.9, 0.9)), (0, 0.14, fade(noise(0.9, 500, 2600, -0.6) * np.linspace(0, 1, int(0.9 * SR)) ** 2, 0.01, None, 0.08)), *seq), 2.0, 0.45)


def crossing():
	run = [(i * 0.052, 0.12 + 0.02 * i, tone(semi(n), 1.3, 0.38, CELESTA, 0.004)) for i, n in enumerate([-2, 0, 3, 5, 7, 10, 12, 15, 17, 19, 22])]
	return room(mix(2.4, (0, 0.5, pad([3, 10, 17], 2.2, 0.5)), *run), 1.7, 0.4)


def tender():
	low_ = [(0.0, 0.8, pad([-9, -2, 5], 1.9, 0.5)), (1.0, 0.8, pad([-7, 0, 3], 2.3, 0.6))]
	return room(mix(3.4, *low_, (0.25, 0.32, tone(semi(12), 1.7, 0.6, CELESTA, 0.012)), (1.15, 0.36, tone(semi(10), 2.0, 0.8, CELESTA, 0.012))), 1.8, 0.35)


def firework():
	bits = [(rng.uniform(0.0, 0.9) ** 1.4, 0.10, tone(semi(rng.choice([15, 19, 22, 24, 27])), 0.6, 0.12, CELESTA, 0.002)) for _ in range(16)]
	return room(mix(1.8, (0, 0.5, tone(98, 0.5, 0.10, bend=0.5, a=0.006)), *bits), 1.4, 0.35)


SHORT = {f"step_{k}_{i}": (lambda k=k: step(k), 0.42) for k in ("grass", "stone", "wood", "snow", "sand", "water") for i in range(3)}
SHORT |= {f"step_glass_{i}": (glass_step, 0.42) for i in range(3)}
SHORT |= {
	"done": (done, 0.4), "shutter": (shutter, 0.5), "umbrella": (umbrella, 0.45), "shop_bell": (shop_bell, 0.4), "chest": (chest, 0.45), "whistle": (whistle, 0.45), "mount": (mount, 0.45), "chirp": (chirp, 0.45),
	"swell": (swell, 0.6), "stone": (stone, 0.6), "heart": (heart, 0.65), "dragon": (dragon, 0.65), "thunder": (thunder, 0.55), "anvil": (anvil, 0.4), "cheer": (cheer, 0.5),
	"pick": (pick, 0.55), "place": (place, 0.7), "remove": (remove, 0.55), "brush": (brush, 0.35), "spell": (spell, 0.5), "bolt": (bolt, 0.45),
	"tap": (tap, 0.35), "page": (page, 0.35), "page_back": (lambda: page(True), 0.3), "coin": (coin, 0.45), "door": (door, 0.5), "ding": (ding, 0.55),
	"hand_bell": (hand_bell, 0.5), "sea_bell": (sea_bell, 0.55), "note": (note, 0.5), "glass": (glass, 0.42), "lamp": (lamp, 0.42), "made": (made, 0.45), "wake": (wake, 0.5), "reward": (reward, 0.5),
	"memory": (memory, 0.42), "crossing": (crossing, 0.45), "tender": (tender, 0.45), "firework": (firework, 0.5),
	"whoosh": (whoosh, 0.35), "land": (land, 0.5), "wingbeat": (wingbeat, 0.5), "blip_a": (lambda: blip("a"), 0.4), "blip_o": (lambda: blip("o"), 0.4), "blip_e": (lambda: blip("e"), 0.4),
	"splash": (splash, 0.6), "swim_0": (swim, 0.4), "swim_1": (swim, 0.4), "swim_2": (swim, 0.4),
	"great_bell": (great_bell, 0.6), "crack": (crack, 0.5), "roll": (roll, 0.55), "breath": (breath, 0.5), "squeak": (squeak, 0.45), "groan": (groan, 0.6), "purr": (purr, 0.5), **{f"voice_{w}": (lambda w=w: voice(w), 0.42) for w in ("hello", "laugh", "sigh", "gasp", "grumble", "hm")}, "mew": (mew, 0.4), "moo": (moo, 0.4), "bleat": (bleat, 0.32), "baa": (baa, 0.30), "cluck": (cluck, 0.3), "cloth": (cloth, 0.35), "kiss": (kiss, 0.35), "hairbrush": (hairbrush, 0.35), "spray": (spray, 0.35), "cup": (cup, 0.4), "pour": (pour, 0.4),
	"wish": (lambda: notes([3, 7, 10, 14, 19], 0.10, 0.5), 0.6), "found": (lambda: notes([7, 12, 16], 0.09, 0.45), 0.55),
	"quest": (lambda: notes([0, 4, 7, 12, 7, 12], 0.13, 0.55), 0.6), "saved": (lambda: notes([12, 19], 0.11, 0.3), 0.35), "page_found": (lambda: notes([3, 10, 8], 0.2, 0.8), 0.45),
}
LOOPS = {**{f"song_{k}": (v, 0.42) for k, v in (("box", song_box), ("harp", song_harp), ("strings", song_strings), ("voice", song_voice), ("floor", song_floor))}, "bath": (bath, 0.35), "air_roof": (roof_rain, 0.45), "hearth": (hearth, 0.45), "bubble": (bubble, 0.5), "fire": (fire, 0.5), "loom": (loom, 0.45), "saw": (saw, 0.4), "chip": (chip, 0.35), "drip": (drip, 0.4), "hum": (hum, 0.4), "trickle": (trickle, 0.4), "rustle": (rustle, 0.35),
	"flight": (flight, 0.5), "silk": (silk, 0.35), "cable": (cable, 0.45), "carriage": (carriage, 0.5), "train": (train, 0.5), "paddle": (paddle, 0.45),
	"air_town": (town, 0.4), "air_feast": (feast, 0.45), "air_river": (river, 0.45), "air_cave": (cave, 0.45), "air_mere": (mere, 0.4),
	"air_birds": (birds, 0.4), "air_crickets": (crickets, 0.35), "air_wind": (wind, 0.5), "air_rain": (rain, 0.5), "air_sea": (sea, 0.5), "air_frogs": (frogs, 0.4), "air_grove": (grove, 0.4), "air_crater": (crater, 0.5), "air_deep": (deep, 0.5)}

if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	only = sys.argv[1:]
	for name, (make, peak) in (SHORT | LOOPS).items():
		if only and name not in only:
			continue
		rng = np.random.default_rng(abs(sum(ord(c) * 31 ** i for i, c in enumerate(name))) % 2 ** 32)
		x = make()
		x = x - np.mean(x)
		x = x / np.max(np.abs(x)) * peak
		with sf.SoundFile(OUT / f"{name}.ogg", "w", SR, 1, format="OGG", subtype="VORBIS") as f:
			for i in range(0, len(x), 8192):   # libsndfile falls over on one long piece
				f.write(x[i:i + 8192].astype(np.float32))
		seam = abs(x[0] - x[-1]) if name in LOOPS else abs(x[-1])
		print(f"{name:14} {len(x) / SR:5.2f}s  rms {20 * np.log10(np.sqrt(np.mean(x ** 2))):6.1f} dB  seam {seam:.4f}")
