# Makes the game's music in assets/music/*.ogg from nothing: a small band of made-up instruments playing
# songs written down below, so all of these are our own. Every song is built on a circle, so it goes round
# without a seam, and all of them grow out of one tune (MOTIF). A
# recording of the same name put in assets/music/ takes the place of any of them: those in RECORDED were made
# with Suno, and are only written over when they are asked for by name.
# Run: python tools/make_music.py [name ...]     (needs numpy, scipy and soundfile)
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, sosfilt

OUT = Path(__file__).resolve().parents[1] / "assets" / "music"
SR = 44100
TAU = 2 * np.pi
RECORDED = {"theme", "meadow", "town_day", "town_night", "citadel"}
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)


# ---- the band ------------------------------------------------------------------------------------------------
# Every player takes (midi note, seconds, how hard 0..1) and gives back a sound that may ring on past its length.

def times(sec):
	return np.arange(int(sec * SR)) / SR


def soft(x, lo=None, hi=None, order=2):
	if hi:
		x = sosfilt(butter(order, min(hi, SR * 0.45), "low", fs=SR, output="sos"), x)
	if lo:
		x = sosfilt(butter(order, lo, "high", fs=SR, output="sos"), x)
	return x


def shape(t, sec, a, r):
	"""Up in `a`, held, and away in `r` after `sec`."""
	return np.minimum(t / a, 1.0) ** 1.3 * np.clip(1 - (t - sec) / r, 0, 1) ** 1.6


def level(x, to):
	return x * to / (np.sqrt(np.mean(x[: max(len(x) // 2, 1)] ** 2)) + 1e-9)


def struck(m, sec, v, partials, d, click=0.0, a=0.0015):
	f = hz(m)
	t = times(min(d * 5.5, 7.0))
	x = np.zeros_like(t)
	for k, (ratio, amp, long) in enumerate(partials):
		if f * ratio < SR * 0.45:
			x += amp * (0.55 + 0.45 * v) ** (k * 0.8) * np.sin(TAU * f * ratio * t + k * 1.3) * np.exp(-t / (d * long))
	if click:
		x += click * soft(np.random.default_rng(m).normal(size=len(t)), 1500, 7000) * np.exp(-t / 0.006)
	x *= np.minimum(t / a, 1)
	x[-800:] *= np.linspace(1, 0, 800)
	return x


def celesta(m, sec, v): return 0.30 * struck(m, sec, v, ((1, 1, 1), (2.0, .20, .55), (4.02, .16, .30), (6.9, .05, .12)), 0.85, 0.05)
def musicbox(m, sec, v): return 0.28 * struck(m, sec, v, ((1, 1, 1), (3.01, .24, .5), (6.1, .10, .25), (9.7, .04, .12)), 1.1, 0.10)
def marimba(m, sec, v): return 0.42 * struck(m, sec, v, ((1, 1, 1), (3.93, .22, .28), (9.5, .05, .10)), 0.30, 0.07)
def xylophone(m, sec, v): return 0.26 * struck(m, sec, v, ((1, 1, 1), (3.0, .34, .5), (6.1, .12, .25)), 0.17, 0.16)
def kalimba(m, sec, v): return 0.36 * struck(m, sec, v, ((1, 1, 1), (2.0, .12, .5), (5.4, .20, .12), (6.8, .07, .08)), 0.55, 0.10)
def bell(m, sec, v): return 0.20 * struck(m, sec, v, ((.5, .35, 1.5), (1, 1, 1), (1.19, .45, .8), (1.56, .25, .6), (2.0, .5, .6), (2.74, .28, .4), (5.4, .10, .2)), 2.2, 0.02)
def chime(m, sec, v): return 0.16 * struck(m, sec, v, ((1, 1, 1), (2.76, .5, .6), (5.4, .25, .35), (8.9, .10, .2)), 1.6, 0.03)


def piano(m, sec, v):
	f = hz(m)
	t = times(min(sec + 1.6, 7.0))
	x = np.zeros_like(t)
	stiff = 0.00035
	for h in range(1, 13):
		p = f * h * np.sqrt(1 + stiff * h * h)
		if p > SR * 0.4:
			break
		amp = np.exp(-0.42 * (h - 1) * (1.45 - 0.65 * v)) * (0.8 if h % 7 == 0 else 1)
		d = 2.6 * (261 / f) ** 0.45 / (1 + 0.30 * h)
		x += amp * (np.sin(TAU * p * t) + 0.5 * np.sin(TAU * p * 1.0009 * t + 0.6)) * np.exp(-t / d)
	x += 0.05 * soft(np.random.default_rng(m).normal(size=len(t)), 200, 1800) * np.exp(-t / 0.02)
	return 0.17 * x * np.minimum(t / 0.002, 1) * np.clip(1 - (t - sec) / 1.5, 0, 1) ** 2


def string(m, sec, v, ring, bright, body=(180, 0.25), pick=0.18, seed=0):
	"""A plucked string: a burst of noise going round and round (Karplus and Strong)."""
	f = hz(m)
	n = int(min(ring * 3.5, 6.0) * SR)
	period = SR / f - 0.5
	whole = int(period)
	part = period - whole
	rng = np.random.default_rng(m * 7 + seed)
	burst = soft(rng.uniform(-1, 1, whole + 1), None, bright * (0.55 + 0.6 * v))
	comb = max(int(whole * pick), 1)
	burst = burst - np.concatenate([np.zeros(comb), burst[:-comb]]) * 0.8
	x = np.zeros(n)
	x[: len(burst)] = burst / (np.max(np.abs(burst)) + 1e-9)
	keep = np.exp(-6.9 / (ring * f)) if ring else 0.99
	a = np.zeros(whole + 3)
	a[0] = 1.0
	a[whole] -= keep * 0.5 * (1 - part)
	a[whole + 1] -= keep * 0.5
	a[whole + 2] -= keep * 0.5 * part
	y = lfilter([1.0], a, x)
	y = y + body[1] * soft(y, body[0] * 0.7, body[0] * 1.6) if body[1] else y
	y[-1500:] *= np.linspace(1, 0, 1500)
	return y


def harp(m, sec, v): return 0.42 * string(m, sec, v, 2.6, 3600, (160, .3), 0.35)
def guitar(m, sec, v): return 0.42 * string(m, sec, v, 1.9, 2700, (115, .6), 0.16, 1)
def steel(m, sec, v): return 0.38 * string(m, sec, v, 2.2, 5200, (140, .35), 0.12, 2)
def mandolin(m, sec, v): return 0.36 * string(m, sec, v, 0.75, 6500, (300, .3), 0.10, 3)
def ukulele(m, sec, v): return 0.42 * string(m, sec, v, 0.8, 3100, (260, .5), 0.22, 4)
def banjo(m, sec, v): return 0.34 * string(m, sec, v, 0.50, 7500, (420, .5), 0.08, 5)
def oud(m, sec, v): return 0.46 * string(m, sec, v, 0.95, 2300, (150, .7), 0.11, 6)
def zither(m, sec, v): return 0.38 * string(m, sec, v, 1.8, 5600, (220, .3), 0.07, 7)
def harpsichord(m, sec, v): return 0.26 * string(m, sec, 1.0, 1.3, 9000, (300, .2), 0.06, 8)
def pizz(m, sec, v): return 0.52 * string(m, sec, v, 0.32, 1900, (200, .7), 0.24, 9)
def bass(m, sec, v): return 0.70 * soft(string(m, sec, v, 0.75, 900, (90, .8), 0.22, 10), None, 900)


def sung(m, sec, v, harmonics, a, r, vib=(5.2, 0.006, 0.25), breath=0.0, hi=None, bloom=0.0, drift=0.0):
	"""Anything blown, bowed or sung: held as long as it is wanted."""
	f = hz(m)
	t = times(sec + r)
	wob = vib[1] * np.sin(TAU * vib[0] * t + m) * np.clip((t - vib[2]) / 0.4, 0, 1)
	phase = TAU * np.cumsum(f * (1 + wob + drift * np.exp(-t / 0.05))) / SR
	x = np.zeros_like(t)
	for h, amp in harmonics:
		if f * h < SR * 0.42:
			late = np.clip(t / (0.02 + bloom * h), 0, 1) if bloom else 1.0
			x += amp * (0.45 + 0.55 * v) ** (0.35 * h) * late * np.sin(h * phase + h * 0.7)
	if breath:
		x += breath * soft(np.random.default_rng(m).normal(size=len(t)), f * 0.8, f * 3.5) * (0.5 + np.exp(-t / 0.08))
	if hi:
		x = soft(x, None, hi)
	return x * shape(t, sec, a, r)


def flute(m, sec, v): return 0.21 * sung(m, sec, v, ((1, 1), (2, .32), (3, .10), (4, .03)), 0.055, 0.14, breath=0.05)
def whistle(m, sec, v): return 0.17 * sung(m, sec, v, ((1, 1), (2, .10), (3, .05)), 0.035, 0.10, (5.8, .009, .18), 0.04, drift=-0.02)
def ocarina(m, sec, v): return 0.20 * sung(m, sec, v, ((1, 1), (2, .06), (3, .09)), 0.05, 0.10, (5.0, .007, .2), 0.03)
def bamboo(m, sec, v): return 0.19 * sung(m, sec, v, ((1, 1), (2, .22), (3, .16), (5, .04)), 0.07, 0.22, (4.6, .011, .3), 0.13, drift=-0.035)
def clarinet(m, sec, v): return 0.17 * sung(m, sec, v, ((1, 1), (2, .05), (3, .62), (4, .04), (5, .32), (7, .16), (9, .07)), 0.035, 0.09, (4.8, .003, .3), 0.01, 4200)
def bassoon(m, sec, v): return 0.15 * sung(m, sec, v, ((1, .55), (2, 1), (3, .85), (4, .5), (5, .28), (6, .2), (7, .1), (8, .08)), 0.03, 0.08, (4.6, .004, .3), 0.01, 2600)
def accordion(m, sec, v):
	one = lambda off: sung(m + off, sec, v, tuple((h, h ** -1.05 * (1 if h % 2 else .7)) for h in range(1, 13)), 0.045, 0.09, (0, 0, 0), 0, 3600)
	return 0.075 * (one(-0.05) + one(0.05) + 0.35 * one(12.0))
def horn(m, sec, v): return 0.15 * sung(m, sec, v, tuple((h, h ** -0.8 * np.exp(-h * 0.22)) for h in range(1, 11)), 0.075, 0.20, (4.6, .003, .5), 0.008, 1500 + 1500 * v, 0.018)
def brass(m, sec, v): return 0.12 * sung(m, sec, v, tuple((h, h ** -0.55 * np.exp(-h * 0.16)) for h in range(1, 13)), 0.045, 0.13, (5.0, .004, .4), 0.006, 3400, 0.010)
def tuba(m, sec, v): return 0.24 * sung(m, sec, v, ((1, 1), (2, .7), (3, .38), (4, .18), (5, .08)), 0.035, 0.09, (0, 0, 0), 0.01, 900, 0.01)
def violin(m, sec, v): return 0.105 * sung(m, sec, v, tuple((h, h ** -0.95 * (1.5 if h in (2, 3, 5) else 1)) for h in range(1, 15)), 0.085, 0.16, (5.7, .007, .16), 0.012, 5200)
def erhu(m, sec, v): return 0.10 * sung(m, sec, v, tuple((h, h ** -0.75 * (1.7 if h in (3, 4) else 1)) for h in range(1, 14)), 0.09, 0.18, (5.9, .012, .12), 0.02, 3600, drift=-0.03)
def cello(m, sec, v): return 0.13 * sung(m, sec, v, tuple((h, h ** -1.05 * (1.4 if h in (2, 4) else 1)) for h in range(1, 15)), 0.11, 0.24, (5.0, .005, .3), 0.012, 2600)
def glass(m, sec, v): return 0.15 * sung(m, sec, v, ((1, 1), (2.01, .10), (3.02, .04)), 0.22, 0.65, (4.0, .003, .4), 0.006)
def crystal(m, sec, v): return 0.10 * sung(m, sec, v, ((1, 1), (2.76, .22), (5.4, .07)), 0.5, 1.1, (3.1, .002, .1), 0.004)
def gurdy(m, sec, v): return 0.075 * sung(m, sec, v, tuple((h, h ** -0.7) for h in range(1, 16)), 0.06, 0.10, (6.2, .004, .1), 0.03, 3000)


def strings(m, sec, v):
	"""Several at once, none of them quite together."""
	r = 0.55
	t = times(sec + r)
	x = np.zeros_like(t)
	for off, rate, start in ((-.07, 4.7, 0), (-.02, 5.3, 1.7), (.03, 5.0, 3.1), (.08, 5.6, 4.4)):
		phase = TAU * np.cumsum(hz(m + off) * (1 + 0.0028 * np.sin(TAU * rate * t + start))) / SR + start
		x += sum(np.sin(h * phase) / h ** 1.25 for h in range(1, 10) if hz(m) * h < 9000)
	return 0.034 * soft(x, None, 1500 + 1700 * v) * shape(t, sec, 0.32, r)


def pad(m, sec, v):
	r = 1.1
	t = times(sec + r)
	x = sum(np.sin(TAU * hz(m + off) * t + p) + 0.28 * np.sin(TAU * hz(m + off) * 2 * t + p) for off, p in ((-.05, 0), (.04, 2), (.0, 4)))
	return 0.055 * x * shape(t, sec, 0.9, r)


def choir(m, sec, v):
	"""No words, only ah."""
	r = 0.8
	t = times(sec + r)
	f = hz(m)
	x = np.zeros_like(t)
	for off, rate in ((-.06, 5.1), (.05, 5.6), (.0, 4.7)):
		phase = TAU * np.cumsum(hz(m + off) * (1 + 0.005 * np.sin(TAU * rate * t + rate))) / SR
		for h in range(1, 14):
			p = f * h
			if p < 5000:
				near = sum(g * np.exp(-((p - c) / w) ** 2) for c, w, g in ((700, 170, 1.0), (1150, 190, .55), (2700, 380, .18)))
				x += (near + 0.05) / h ** 0.35 * np.sin(h * phase)
	return 0.045 * x * shape(t, sec, 0.45, r)


# ---- what is hit ----

def hit(sec, make):
	t = times(sec)
	return make(t, np.random.default_rng(int(sec * 1000)).normal(size=len(t)))


DRUMS = {
	"shaker": hit(.10, lambda t, n: .16 * soft(n, 5200) * np.minimum(t / .02, 1) * np.exp(-t / .022)),
	"brush": hit(.22, lambda t, n: .13 * soft(n, 1600, 8000) * np.minimum(t / .012, 1) * np.exp(-t / .055)),
	"tamb": hit(.28, lambda t, n: .13 * (soft(n, 6500) * np.exp(-t / .05) + .25 * sum(np.sin(TAU * f * t) for f in (5300, 6700, 8100)) * np.exp(-t / .07))),
	"wood": hit(.12, lambda t, n: .34 * (np.sin(TAU * 890 * t) + .5 * np.sin(TAU * 1420 * t)) * np.exp(-t / .018)),
	"wood2": hit(.12, lambda t, n: .34 * (np.sin(TAU * 640 * t) + .5 * np.sin(TAU * 1050 * t)) * np.exp(-t / .022)),
	"hand": hit(.35, lambda t, n: .50 * np.sin(TAU * (92 * t + 5.5 * (1 - np.exp(-t / .03)))) * np.exp(-t / .10) + .05 * soft(n, 300, 2500) * np.exp(-t / .012)),
	"slap": hit(.20, lambda t, n: .26 * np.sin(TAU * (210 * t + 2 * (1 - np.exp(-t / .015)))) * np.exp(-t / .045) + .10 * soft(n, 900, 5000) * np.exp(-t / .018)),
	"taiko": hit(1.1, lambda t, n: .62 * np.sin(TAU * (58 * t + 3.2 * (1 - np.exp(-t / .05)))) * np.exp(-t / .30) + .04 * soft(n, 100, 900) * np.exp(-t / .03)),
	"clap": hit(.22, lambda t, n: .20 * soft(n, 900, 3800) * (np.exp(-t / .008) + np.exp(-np.maximum(t - .012, 0) / .035) * (t > .012))),
	"sleigh": hit(.30, lambda t, n: .055 * sum(np.sin(TAU * f * t + f) for f in (4100, 5230, 6120, 7350, 8470)) * np.exp(-t / .07)),
	"drop": hit(.45, lambda t, n: .16 * np.sin(TAU * (900 * t + 30 * t ** 2 * 60)) * np.exp(-t / .035)),
	"frog": hit(.16, lambda t, n: .24 * np.sin(TAU * 310 * t) * (np.sin(TAU * 46 * t) > 0) * np.exp(-t / .06)),
	"clack": hit(.30, lambda t, n: .40 * (np.sin(TAU * 430 * t) + .6 * np.sin(TAU * 1130 * t)) * np.exp(-t / .03)),
	"steam": hit(1.6, lambda t, n: .035 * soft(n, 900, 5000) * np.sin(np.pi * np.clip(t / 1.6, 0, 1)) ** 2),
}


# ---- how a song is put together ---------------------------------------------------------------------------------

MODES = {"major": (0, 2, 4, 5, 7, 9, 11), "minor": (0, 2, 3, 5, 7, 8, 10), "dorian": (0, 2, 3, 5, 7, 9, 10), "phrygian": (0, 1, 4, 5, 7, 8, 10), "lydian": (0, 2, 4, 6, 7, 9, 11), "penta": (0, 3, 5, 7, 10)}

## The tune everything grows from: up a fourth, on up, and home again by another way. (step of the scale, share of two bars)
MOTIF = [(4, 2), (7, 2), (9, 3), (8, 1), (7, 2), (5, 2), (4, 4)]
REPLY = [(4, 2), (7, 2), (9, 2), (11, 2), (10, 2), (8, 2), (7, 4)]
TURN = [(11, 3), (10, 1), (9, 2), (7, 2), (8, 3), (7, 1), (5, 4)]
AWAY = [(9, 2), (8, 2), (7, 2), (5, 2), (6, 2), (4, 2), (2, 4)]
HOME = [(4, 2), (7, 2), (9, 3), (8, 1), (7, 6), (None, 2)]
## Where each player sounds like itself: the middle of what it is asked to play is put in the middle of this.
RANGE = {"celesta": 81, "musicbox": 83, "flute": 76, "whistle": 80, "ocarina": 76, "bamboo": 72, "clarinet": 69, "bassoon": 53, "accordion": 71, "horn": 60, "brass": 64, "violin": 73, "erhu": 72, "cello": 55,
	"glass": 76, "piano": 71, "oud": 60, "zither": 70, "kalimba": 74, "xylophone": 81, "banjo": 67, "gurdy": 66, "strings": 66, "marimba": 66}
## How loud each part is to the ear beside the tune, in decibels.
ROLE = {"lead": 0, "second": -8.5, "arp": -6.5, "fast": -10, "pad": -7, "open": -9.5, "strum": -8, "chop": -9, "tick": -9, "sparkle": -15, "long": -9, "bass": -5, "walk": -5.5, "oom": -6, "drone": -9.5, "pulse": -7, "drums": -11}
FORM = {"A": [MOTIF, REPLY], "B": [TURN, AWAY], "C": [MOTIF, HOME]}
QUICK = {2: [1, 1], 3: [2, 1], 4: [1, 1, 2], 6: [2, 1, 1, 2]}


class Song:
	def __init__(self, s):
		self.s = s
		self.beats = s.get("meter", 4)
		self.beat = 60 / s["bpm"]
		self.scale = MODES[s["mode"]]
		self.root = s["root"]
		self.form = s.get("form", "AABC")
		self.players = list(s["lead"])
		self.players = [self.players[b % len(self.players)] for b in range(len(self.form))]
		if len(self.form) * 4 * self.beats * self.beat < 62:   # twice through, the tune going round the band
			self.players += self.players[1:] + self.players[:1]
			self.form += self.form
		self.bars = 4 * len(self.form)
		self.n = int(self.bars * self.beats * self.beat * SR)
		self.parts = {}
		self.far = {}
		self.now = ""
		self.rng = np.random.default_rng(sum(ord(c) * 31 ** i for i, c in enumerate(s["name"])) % 2 ** 32)

	def note(self, step):
		"""A step of the scale as a midi note. Five-note scales fold the seven steps in."""
		k = len(self.scale)
		if k == 5:
			step = {0: 0, 1: 1, 2: 1, 3: 2, 4: 3, 5: 4, 6: 4}[step % 7] + 5 * (step // 7)
		return self.root + self.scale[step % k] + 12 * (step // k)

	def chord(self, bar):
		"""The steps in the chord of a bar."""
		part = self.form[(bar // 4) % len(self.form)]
		line = self.s["b"] if part == "B" and "b" in self.s else self.s["a"]
		root = line[bar % len(line)] if part != "C" or bar % 4 != 3 else self.s["a"][0]
		return (root, root + 2, root + 4)

	def place(self, who, step_or_midi, at, long, v, pan=0.0, gain=1.0, far=0.35, midi=False):
		m = step_or_midi if midi else self.note(step_or_midi)
		gain *= self.grown(at)
		sound = play(who, int(m), round(max(long, 0.05) * self.beat, 3), round(v * 8) / 8) * gain
		i = int((at * self.beat + self.rng.normal(0, 0.006 * self.s.get("loose", 1.0))) * SR)
		self.lay(sound, i, pan, far)

	def grown(self, at):
		"""How full the band is by now, for a song that builds: a share for every four bars."""
		grow = self.s.get("grow")
		if not grow:
			return 1.0
		x = min(max(at / (4 * self.beats) - 0.5, 0), len(grow) - 1)
		k = int(x)
		return grow[k] + (grow[min(k + 1, len(grow) - 1)] - grow[k]) * (x - k)

	def lay(self, sound, i, pan, far):
		where = (i + np.arange(len(sound))) % self.n
		left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
		if self.now not in self.parts:
			self.parts[self.now] = np.zeros((2, self.n))
			self.far[self.now] = far
		for side, amp in enumerate((left, right)):
			np.add.at(self.parts[self.now][side], where, sound * amp)

	# ---- the tune ----

	def tune(self):
		for b, part in enumerate(self.form):
			who = self.players[b]
			second = self.s.get("second")
			at = b * 4 * self.beats
			for half, phrase in enumerate(FORM[part]):
				self.now = "lead:" + who[0]
				self.phrase(phrase, at + half * 2 * self.beats, who, b)
				if second and (b % 2 == 1 or part == "B") and second[0] != who[0]:
					self.now = "second:" + second[0]
					self.under(phrase, at + half * 2 * self.beats, second)

	def spread_out(self, phrase, at):
		"""The shares of a phrase laid over two bars of whatever length these are."""
		unit = 2 * self.beats / 16
		t = 0.0
		out = []
		for step, share in phrase:
			out.append((at + t, share * unit, step))
			t += share * unit
		return out

	def snap(self, step, at, strong):
		"""On a strong beat the tune leans on the chord."""
		if not strong:
			return step
		tones = [c + 7 * o for c in self.chord(int(at // self.beats) % self.bars) for o in range(-1, 4)]
		best = min(tones, key=lambda c: (abs(c - step), c))
		return best if abs(best - step) <= 1 else step

	def fitted(self, who, down=0):
		name, up, gain, pan = who
		middle = self.note(7 - down)
		want = RANGE.get(name, 72)
		return name, min(range(-3, 4), key=lambda o: abs(middle + 12 * o - want)), gain, pan

	def phrase(self, phrase, at, who, b):
		name, up, gain, pan = self.fitted(who)
		lively = self.s.get("lively", 0)
		for t, long, step in self.spread_out(phrase, at):
			if step is None:
				continue
			grid = 0.5 if self.beats == 4 else 0.25 if self.beats == 3 else 0.5
			t = round(t / grid) * grid
			step = self.snap(step, t, abs(t - round(t)) < 0.01 and int(round(t)) % self.beats == 0) + up * 7
			v = 0.62 + 0.18 * (int(round(t)) % self.beats == 0) + self.rng.normal(0, 0.05)
			if lively and long >= 1.0 and self.rng.random() < lively:   # broken up into something to skip to
				cut = [1, 1] if long < 1.9 else [1, 1, 2]
				near = [step, step + self.rng.choice([1, -1]), step]
				u = 0.0
				for k, share in enumerate(cut):
					piece = long * share / sum(cut)
					self.place(name, near[k], t + u, piece * 0.85, v - 0.06 * k, pan, gain)
					u += piece
			else:
				self.place(name, step, t, long * self.s.get("legato", 0.95), v, pan, gain)
				if self.s.get("grace") and long >= 1.4 and self.rng.random() < self.s["grace"]:
					self.place(name, step + 1, t - 0.11, 0.10, v * 0.6, pan, gain * 0.7)

	def under(self, phrase, at, who):
		"""A second voice: a third or so below, and only on the long notes."""
		name, up, gain, pan = self.fitted(who, 2)
		for t, long, step in self.spread_out(phrase, at):
			if step is None or long < 0.9:
				continue
			t = round(t * 2) / 2
			self.place(name, self.snap(step - 2, t, True) + up * 7, t, long * 0.95, 0.5, pan, gain)

	# ---- what goes on under it ----

	def patterns(self):
		for i, (who, how, up, gain, pan) in enumerate(self.s.get("with", [])):
			self.now = "%s:%s%d" % (how, who, i)
			for bar in range(self.bars):
				c = self.chord(bar)
				at = bar * self.beats
				quiet = 0.82 if self.form[bar // 4] == "A" and bar < 4 else 1.0
				getattr(self, "p_" + how)(who, c, at, up, gain * quiet, pan, bar)

	def tone(self, c, k):
		return c[k % 3] + 7 * (k // 3)

	def low(self, step, up):
		"""Keeps an accompaniment from climbing out of its place as the chords go up."""
		return step - 7 if step % 7 > 4 and step >= 4 else step

	def p_arp(self, who, c, at, up, gain, pan, bar):
		order = (0, 1, 2, 3, 4, 3, 2, 1) if self.beats == 4 else (0, 2, 3, 4, 3, 2)
		for k, i in enumerate(order):
			self.place(who, self.low(c[0], up) - c[0] + self.tone(c, i) + up * 7, at + k * 0.5, 0.9, 0.62 if k == 0 else 0.46, pan + 0.10 * ((k % 3) - 1), gain)

	def p_fast(self, who, c, at, up, gain, pan, bar):
		for k in range(self.beats * 4):
			i = (0, 2, 1, 3, 2, 4, 3, 2)[k % 8]
			self.place(who, self.low(c[0], up) - c[0] + self.tone(c, i) + up * 7, at + k * 0.25, 0.4, 0.55 if k % 4 == 0 else 0.36, pan + 0.2 * np.sin(k), gain)

	def p_pad(self, who, c, at, up, gain, pan, bar):
		for k, i in enumerate((0, 1, 2)):
			self.place(who, self.low(c[0], up) - c[0] + c[i] + up * 7, at, self.beats * 1.02, 0.5, pan + 0.35 * (k - 1), gain, 0.6)

	def p_open(self, who, c, at, up, gain, pan, bar):
		if bar % 2 == 0:
			for k, i in enumerate((0, 2)):
				self.place(who, self.low(c[0], up) - c[0] + c[i] + up * 7, at, self.beats * 2.02, 0.45, pan + 0.4 * (k - 0.5), gain, 0.7)

	def p_strum(self, who, c, at, up, gain, pan, bar):
		beats = ((0, 0.75), (1.5, 0.45), (2, 0.6), (3, 0.5), (3.5, 0.4)) if self.beats == 4 else ((0, 0.75), (1, 0.45), (2, 0.5))
		for t, v in beats:
			for k in range(4):
				self.place(who, self.low(c[0], up) - c[0] + self.tone(c, k) + up * 7, at + t + 0.022 * (k if t != 1.5 else 3 - k), 0.9, v * (0.95 - 0.08 * k), pan, gain * 0.7)

	def p_chop(self, who, c, at, up, gain, pan, bar):
		for t in range(self.beats):
			if self.beats == 4 and t % 2 == 0 or self.beats == 3 and t == 0:
				continue
			for k in (1, 2, 3):
				self.place(who, self.low(c[0], up) - c[0] + self.tone(c, k) + up * 7, at + t, 0.35, 0.5, pan, gain * 0.8)

	def p_tick(self, who, c, at, up, gain, pan, bar):
		"""Little machines."""
		for k in range(self.beats * 2):
			if (k * 5 + bar) % 8 in (1, 6):
				continue
			self.place(who, self.low(c[0], up) - c[0] + self.tone(c, (0, 2, 1, 2, 3, 2, 1, 2)[k % 8]) + up * 7, at + k * 0.5, 0.3, 0.60 if k % 4 == 0 else 0.40, pan, gain)

	def p_sparkle(self, who, c, at, up, gain, pan, bar):
		if bar % 2 == 1:
			for k in range(3 + bar % 3):
				self.place(who, self.tone(c, 1 + (k * 2) % 5) + up * 7, at + self.beats - 2 + k * 0.5, 0.8, 0.38, pan + 0.25 * np.cos(k * 2.0), gain, 0.7)

	def p_long(self, who, c, at, up, gain, pan, bar):
		"""A slow line of its own in the middle."""
		self.place(who, self.low(c[(bar // 2) % 3 if bar % 2 else 0], up) + up * 7, at, self.beats * 0.98, 0.5, pan, gain, 0.5)

	def p_bass(self, who, c, at, up, gain, pan, bar):
		r = self.low(c[0], 0) + up * 7
		self.place(who, r, at, self.beats * (0.5 if self.beats == 4 else 0.9), 0.7, pan, gain, 0.12)
		if self.beats == 4:
			self.place(who, r + (4 if bar % 2 == 0 else 2), at + 2, 1.6, 0.55, pan, gain, 0.12)
			if bar % 4 == 3:
				self.place(who, r + 1, at + 3.5, 0.45, 0.45, pan, gain, 0.12)

	def p_walk(self, who, c, at, up, gain, pan, bar):
		r = self.low(c[0], 0) + up * 7
		for t in range(self.beats):
			self.place(who, r + (0, 2, 4, 3)[t % 4], at + t, 0.7, 0.62 if t == 0 else 0.5, pan, gain, 0.12)

	def p_oom(self, who, c, at, up, gain, pan, bar):
		r = self.low(c[0], 0) + up * 7
		for t in (0, 2) if self.beats == 4 else (0,):
			self.place(who, r + (0 if t == 0 else -3), at + t, 0.6, 0.65, pan, gain, 0.12)

	def p_drone(self, who, c, at, up, gain, pan, bar):
		if bar % 4 == 0:
			for k, step in enumerate((0, 4)):
				self.place(who, step + up * 7, at, self.beats * 4.02, 0.45, pan + 0.3 * (k - 0.5), gain, 0.5)

	def p_pulse(self, who, c, at, up, gain, pan, bar):
		"""Under everything, over and over."""
		r = self.low(c[0], 0) + up * 7
		for k, t in enumerate((0, 0.75, 1.5, 2, 2.75, 3.5) if self.beats == 4 else (0, 1, 2)):
			self.place(who, r + (0, 0, 4, 0, 0, 2)[k], at + t, 0.55, 0.6 if k in (0, 3) else 0.42, pan, gain, 0.2)

	def drums(self):
		per_beat = 4
		self.now = "drums:"
		for what, line, gain, pan in self.s.get("drums", []):
			for bar in range(self.bars):
				if bar < 2 and self.s.get("late", True) and what not in ("shaker", "steam", "drop"):
					continue
				for k in range(self.beats * per_beat):
					mark = line[(k + bar * self.beats * per_beat) % len(line)]
					if mark == ".":
						continue
					loud = {"x": 0.8, "X": 1.0, "o": 0.45}[mark] * self.rng.uniform(0.88, 1.05)
					i = int((bar * self.beats + k / per_beat) * self.beat * SR + self.rng.normal(0, 0.004) * SR)
					self.lay(DRUMS[what] * loud * gain * self.grown(bar * self.beats) ** 1.6, i, pan, 0.2)

	def made(self):
		self.tune()
		self.patterns()
		self.drums()
		room = self.s.get("room", 1.8)
		t = times(min(room * 2.2, self.n / SR * 0.9))
		rng = np.random.default_rng(3)
		f = np.fft.rfftfreq(self.n, 1 / SR)
		ear = (12194 ** 2 * f ** 4) / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.26
		ear = np.sqrt(ear)   # between what a meter hears and what an ear does, at this loudness
		dry, wet = np.zeros((2, self.n)), np.zeros((2, self.n))
		asked = {}
		for who, how, up, gain, pan in self.s.get("with", []):
			asked.setdefault(how, []).append(gain)
		for part, x in self.parts.items():
			role = part.split(":")[0]
			heard = np.fft.irfft(np.fft.rfft(x[0] + x[1]) * ear, self.n)
			block = heard[: self.n // 2205 * 2205].reshape(-1, 2205)
			loud = np.sqrt(np.mean(block ** 2, axis=1))
			loud = np.sqrt(np.mean(loud[loud > loud.max() * 0.12] ** 2))   # only while it plays
			amp = 10 ** (ROLE[role] / 20) / loud
			dry += x[:2] * amp
			wet += x[:2] * amp * {"lead": 0.35, "second": 0.45, "pad": 0.6, "open": 0.7, "drone": 0.5, "sparkle": 0.7, "bass": 0.10, "walk": 0.10, "oom": 0.12, "drums": 0.18}.get(role, 0.35)
		self.dry, self.wet = dry, wet
		out = np.zeros((2, self.n))
		for side in range(2):   # a room with two different walls, and the end of the song still in it at the start
			ir = soft(rng.normal(size=len(t)), 180, 5200) * np.exp(-t * 6.9 / (room * 2)) * np.minimum(t / 0.012, 1)
			ir /= np.sqrt(np.sum(ir ** 2))
			whole = np.zeros(self.n)
			whole[: len(ir)] = ir
			out[side] = self.dry[side] + self.s.get("wet", 0.55) * np.fft.irfft(np.fft.rfft(self.wet[side]) * np.fft.rfft(whole), self.n)
		out = np.stack([np.fft.irfft(np.fft.rfft(x) * tone_curve(self.n), self.n) for x in out])
		out *= 10 ** (self.s.get("loud", -20) / 20) / np.sqrt(np.mean(out ** 2))
		return np.tanh(out * 1.05) / 1.05


@lru_cache(maxsize=4)
def tone_curve(n):
	"""Nothing under 35 Hz, a little less in the box, a little air."""
	f = np.fft.rfftfreq(n, 1 / SR)
	db = -2.0 * np.exp(-((np.log2(np.maximum(f, 1) / 380)) / 0.9) ** 2) + 1.5 * (f > 4000) * np.minimum((f - 4000) / 6000, 1)
	return 10 ** (db / 20) / np.sqrt(1 + (35 / np.maximum(f, 1e-3)) ** 6)


@lru_cache(maxsize=6000)
def play(who, m, sec, v):
	return globals()[who](m, sec, v)


# ---- the songs -----------------------------------------------------------------------------------------------------
# a, b: a chord (a step of the scale) to a bar. lead, second: (who, octaves up, how loud, left or right).
# with: (who, how they play, octaves up, how loud, left or right). drums: a mark to a quarter of a beat.

I, II, III, IV, V, VI, VII = range(7)
S = {
	"theme": dict(bpm=92, meter=3, root=62, mode="major", a=[I, VI, IV, V], b=[IV, III, II, V], form="AABCAC", lead=[("celesta", 1, .9, .1), ("celesta", 1, .8, .1), ("flute", 1, .8, -.2), ("celesta", 1, .9, .1), ("violin", 0, 1, -.25), ("celesta", 1, .9, .1)], second=("horn", 0, .55, .3),
		**{"with": [("harp", "arp", 0, .65, -.35), ("strings", "pad", -1, .85, 0), ("bass", "oom", -2, .7, 0), ("chime", "sparkle", 2, .35, .5)]}, room=2.4, wet=.7),
	"meadow": dict(bpm=96, root=67, mode="major", a=[I, V, VI, IV], b=[II, V, III, VI], lead=[("celesta", 0, .9, .15), ("flute", 0, .75, -.2), ("celesta", 0, .85, .15), ("celesta", 0, .9, .15)], second=("clarinet", -1, .5, .35), lively=.25,
		**{"with": [("pizz", "tick", -1, .75, -.35), ("marimba", "tick", 0, .42, .4), ("guitar", "arp", -1, .55, .15), ("bass", "bass", -2, .65, 0), ("harp", "sparkle", 1, .4, -.5)]}, drums=[("shaker", "x.o.x.o.x.o.x.oo", .55, .3), ("hand", "x.......x..x....", .45, 0), ("wood", "......o.......o.", .35, -.4)], room=1.5),
	"town_day": dict(bpm=104, root=65, mode="major", a=[I, VI, II, V], b=[IV, I, II, V], lead=[("accordion", 0, .9, -.2), ("clarinet", 0, .9, .25), ("accordion", 0, .85, -.2), ("clarinet", 0, .9, .25)], second=("celesta", 1, .45, .1), lively=.4,
		**{"with": [("mandolin", "chop", 0, .8, .4), ("guitar", "strum", -1, .4, -.4), ("bass", "bass", -2, .7, 0), ("celesta", "sparkle", 1, .4, 0)]}, drums=[("brush", "x...o...x...o.o.", .6, .2), ("hand", "x.......x.......", .4, 0), ("tamb", "....o.......o...", .4, -.35)], room=1.3),
	"town_night": dict(bpm=66, root=62, mode="minor", a=[I, VI, III, VII], b=[IV, VII, III, V], lead=[("celesta", 1, .8, .1), ("musicbox", 1, .7, -.2), ("cello", -1, .9, -.1), ("celesta", 1, .8, .1)], legato=1.1,
		**{"with": [("guitar", "arp", -1, .75, -.25), ("cello", "long", -1, .45, .25), ("pad", "pad", -1, .5, 0), ("bass", "oom", -2, .35, 0)]}, room=2.8, wet=.8, loud=-22),
	"citadel": dict(bpm=76, root=58, mode="major", a=[I, V, VI, III], b=[IV, II, VI, V], lead=[("violin", 1, .8, -.3), ("violin", 1, .8, -.3), ("horn", 0, .8, .25), ("violin", 1, .8, -.3)], second=("cello", -1, .7, .3), grace=.2,
		**{"with": [("harpsichord", "arp", 0, .55, .3), ("strings", "pad", 0, .75, 0), ("harp", "sparkle", 1, .4, -.4), ("cello", "oom", -1, .7, .1)]}, room=2.4, wet=.65),
	"frost": dict(bpm=60, root=64, mode="minor", a=[I, VI, III, VII], b=[IV, I, VI, V], lead=[("flute", 0, .75, -.15), ("celesta", 1, .7, .2), ("flute", 0, .75, -.15), ("glass", 1, .7, .1)], legato=1.15,
		**{"with": [("crystal", "open", 1, .8, 0), ("strings", "pad", -1, .8, 0), ("bell", "sparkle", 0, .4, .4), ("cello", "drone", -2, .8, 0), ("harp", "arp", 0, .28, -.4)]}, room=4.0, wet=1.0, loud=-22),
	"ember": dict(bpm=84, root=60, mode="minor", a=[I, I, VI, VII], b=[IV, I, VI, V], lead=[("bassoon", -1, .9, -.2), ("kalimba", 1, .9, .2), ("cello", 0, .8, -.1), ("kalimba", 1, .9, .2)],
		**{"with": [("cello", "pulse", -1, .6, .2), ("kalimba", "arp", 0, .5, .4), ("pad", "pad", -1, .6, 0), ("chime", "sparkle", 0, .4, -.5)]}, drums=[("taiko", "X.......o..o....", .55, 0), ("slap", "......o.....o...", .35, .35)], room=2.8, wet=.75, loud=-21),
	"grove": dict(bpm=70, root=59, mode="minor", a=[I, III, VI, IV], b=[VI, VII, I, V], lead=[("glass", 1, .9, .1), ("flute", 0, .7, -.25), ("glass", 1, .9, .1), ("celesta", 1, .7, .2)], legato=1.15,
		**{"with": [("celesta", "arp", 1, .42, .3), ("pad", "pad", 0, .85, 0), ("harp", "sparkle", 1, .4, -.4), ("cello", "drone", -1, .5, 0)]}, drums=[("drop", "......o.............o...........", .7, .4), ("drop", "...................o....", .5, -.5)], room=3.6, wet=.95, loud=-22),
	"elder": dict(bpm=64, root=62, mode="dorian", a=[I, VII, IV, I], b=[III, VII, IV, V], lead=[("cello", -1, .85, -.15), ("whistle", 1, .75, .2), ("cello", -1, .85, -.15), ("whistle", 1, .75, .2)], legato=1.05, grace=.35,
		**{"with": [("harp", "arp", 0, .65, .35), ("choir", "pad", 0, .75, 0), ("cello", "drone", -1, .6, 0)]}, drums=[("taiko", "o...............................", .5, 0), ("wood2", "..........o.....", .3, -.35)], room=3.6, wet=.9, loud=-22),
	"desert": dict(bpm=90, root=62, mode="phrygian", a=[I, I, II, I], b=[IV, III, II, I], lead=[("oud", 0, 1.1, -.15), ("zither", 1, .8, .25), ("violin", 0, .8, .1), ("oud", 0, 1.1, -.15)], lively=.3, grace=.4,
		**{"with": [("strings", "open", -1, .8, 0), ("celesta", "sparkle", 1, .4, .4), ("oud", "pulse", -1, .5, .25), ("cello", "drone", -2, .6, 0)]}, drums=[("hand", "x..x..x.x...x...", .55, 0), ("slap", "..o..o....x...oo", .45, .3), ("shaker", "o.o.o.o.o.o.o.o.", .35, -.3)], room=2.2, wet=.6),
	"lake": dict(bpm=72, root=57, mode="major", a=[I, III, IV, I], b=[VI, III, IV, V], lead=[("piano", 1, .85, .1), ("violin", 1, .7, -.25), ("celesta", 2, .55, .2), ("piano", 1, .85, .1)], legato=1.2,
		**{"with": [("piano", "arp", 0, .42, -.1), ("harp", "sparkle", 1, .5, -.4), ("strings", "pad", 0, .55, 0), ("bass", "oom", -2, .4, 0)]}, room=3.0, wet=.8, loud=-21),
	"fields": dict(bpm=112, meter=3, root=60, mode="major", a=[I, IV, I, V], b=[VI, II, IV, V], form="AABCAC", lead=[("flute", 1, .85, -.2), ("violin", 1, .8, .25), ("flute", 1, .85, -.2)], second=("violin", 0, .5, .25), lively=.35,
		**{"with": [("guitar", "strum", -1, .55, .3), ("celesta", "sparkle", 1, .45, 0), ("bass", "oom", -1, .65, 0), ("strings", "pad", 0, .4, 0)]}, drums=[("tamb", "x...o...o...", .45, .3), ("hand", "x...........", .4, 0)], room=1.8),
	"coast": dict(bpm=100, root=67, mode="major", a=[I, IV, I, V], b=[VI, IV, II, V], lead=[("ocarina", 0, .9, .1), ("accordion", 0, .75, -.2), ("ocarina", 0, .9, .1), ("whistle", 0, .8, .1)], second=("marimba", 0, .45, .4), lively=.25,
		**{"with": [("ukulele", "strum", 0, .65, -.35), ("marimba", "tick", 0, .4, .4), ("bass", "bass", -2, .7, 0)]}, drums=[("shaker", "x.oox.oox.oox.oo", .55, .3), ("hand", "x.....x.x.......", .4, 0), ("steam", "X...............................", 1.0, -.3)], room=1.5),
	"marsh": dict(bpm=78, root=55, mode="minor", a=[I, IV, I, V], b=[VI, II, IV, V], lead=[("bassoon", 0, .95, -.15), ("brass", 0, .6, .3), ("bassoon", 0, .95, -.15), ("clarinet", 0, .8, .2)], lively=.45, legato=.7, grace=.3,
		**{"with": [("pizz", "walk", -1, .8, 0), ("glass", "pad", 1, .35, 0), ("celesta", "sparkle", 1, .35, .4)]}, drums=[("frog", "....x.......x.x.", .5, .4), ("frog", "..........x.....................", .4, -.5), ("wood2", "x.......x.......", .35, -.2), ("drop", ".....................o..", .5, .2)], room=2.4, wet=.65),
	"bamboo": dict(bpm=68, root=57, mode="penta", a=[I, IV, I, V], b=[III, IV, V, I], lead=[("bamboo", 0, .95, -.1), ("zither", 1, .8, .25), ("bamboo", 1, .8, -.1), ("bamboo", 0, .95, -.1)], legato=1.1, grace=.4,
		**{"with": [("zither", "arp", 0, .42, .35), ("pad", "open", -1, .7, 0), ("celesta", "sparkle", 1, .4, -.4)]}, drums=[("clack", "X...............................................................", .6, -.35), ("wood", "............o.o.................", .3, .3), ("drop", "....................o...........", .5, .45)], room=3.0, wet=.8, loud=-22),
	"sky": dict(bpm=126, root=64, mode="major", a=[I, V, VI, IV], b=[IV, V, III, VI], form="AABCAABC", lead=[("celesta", 0, .8, .15), ("horn", 0, 1, -.2), ("flute", 1, .8, .2), ("horn", 0, 1, -.2)], second=("strings", 0, .9, .2), legato=1.0,
		**{"with": [("pizz", "fast", 0, .32, -.3), ("harp", "fast", 0, .30, .35), ("strings", "pad", 0, .85, 0), ("bass", "pulse", -2, .55, 0), ("chime", "sparkle", 1, .3, .5)]}, drums=[("hand", "x..xx...x..xx...", .42, 0), ("shaker", "xoxoxoxoxoxoxoxo", .4, .3), ("tamb", "....x.......x...", .35, -.3)], room=2.6, wet=.65),
	"fest_moonbloom": dict(bpm=120, root=62, mode="major", a=[I, IV, V, I], b=[VI, IV, II, V], form="AABCAABC", lead=[("violin", 1, .9, -.2), ("whistle", 1, .85, .2), ("accordion", 0, .85, 0), ("violin", 1, .9, -.2)], second=("flute", 0, .5, .3), lively=.55, legato=.8, grace=.35,
		**{"with": [("guitar", "strum", -1, .55, .35), ("accordion", "chop", 0, .5, -.35), ("bass", "bass", -2, .75, 0), ("celesta", "sparkle", 1, .45, .1)]}, drums=[("clap", "....x.......x...", .5, .15), ("hand", "x..x..x.x..x....", .5, 0), ("tamb", "o.o.x.o.o.o.x.o.", .38, -.3)], room=1.6),
	"fest_lantern": dict(bpm=72, root=65, mode="major", a=[I, VI, IV, V], b=[II, III, IV, V], form="AABCAC", lead=[("erhu", 0, .95, -.1), ("erhu", 0, .95, -.1), ("celesta", 1, .8, .15), ("erhu", 1, .8, -.1)], legato=1.1, grace=.3,
		**{"with": [("harp", "arp", 0, .65, .3), ("strings", "pad", 0, .8, 0), ("choir", "open", 0, .8, 0), ("bass", "oom", -2, .45, 0), ("celesta", "sparkle", 1, .4, -.3)]}, room=3.4, wet=.85, loud=-21),
	"fest_harvest": dict(bpm=116, root=58, mode="major", a=[I, I, IV, V], b=[VI, II, V, I], form="AABCAABC", lead=[("clarinet", 0, .95, .2), ("banjo", 1, .9, -.25), ("clarinet", 1, .8, .2), ("bassoon", 0, .9, -.1)], lively=.5, legato=.7, grace=.25,
		**{"with": [("tuba", "oom", -1, .9, 0), ("banjo", "chop", 0, .8, -.35), ("accordion", "chop", 0, .4, .35)]}, drums=[("wood", "x...o.x...x.o...", .42, .35), ("hand", "x.......x.......", .5, 0), ("clap", "....o.......o...", .4, -.2), ("drop", "..o.......o.....", .5, .4)], room=1.3),
	"fest_star": dict(bpm=80, root=63, mode="major", a=[I, VI, II, V], b=[IV, III, VI, V], form="AABCAC", lead=[("musicbox", 1, .9, .1), ("celesta", 1, .8, .1), ("brass", 0, .75, -.2), ("violin", 1, .8, -.2)], second=("horn", 0, .5, .3), legato=1.05,
		**{"with": [("strings", "pad", 0, .9, 0), ("harp", "arp", 0, .5, -.35), ("bass", "oom", -1, .45, 0), ("bell", "sparkle", 0, .3, .4)]}, drums=[("sleigh", "x...o...o...o...", .55, .25)], room=2.8, wet=.75, loud=-21),
	"caravan": dict(bpm=98, root=57, mode="minor", a=[I, VII, VI, V], b=[IV, I, VII, I], lead=[("violin", 1, .9, -.15), ("gurdy", 0, .9, .2), ("violin", 1, .9, -.15), ("violin", 1, .9, -.15)], lively=.35, grace=.45,
		**{"with": [("guitar", "strum", 0, .6, .3), ("gurdy", "drone", 0, .5, -.3), ("bass", "bass", -1, .7, 0)]}, drums=[("hand", "x..x..x...x.x...", .55, 0), ("slap", "....o..o....o...", .4, .3), ("tamb", "..o...o...o...o.", .35, -.3)], room=1.8),
	"market": dict(bpm=128, root=60, mode="major", a=[I, VI, IV, V], b=[II, V, I, VI], form="AABCAABC", lead=[("clarinet", 1, .85, .2), ("xylophone", 1, .85, -.2), ("clarinet", 1, .85, .2), ("xylophone", 1, .85, -.2)], second=("celesta", 0, .45, 0), lively=.5, legato=.65,
		**{"with": [("pizz", "walk", -1, .8, 0), ("mandolin", "chop", 0, .7, .4), ("guitar", "strum", -1, .3, -.4)]}, drums=[("tamb", "o.x.o.x.o.x.o.x.", .42, .3), ("wood", "x..x....x.......", .35, -.35), ("hand", "x.......x.......", .45, 0)], room=1.1),
	"mystery": dict(bpm=60, root=62, mode="minor", a=[I, VI, II, V], b=[VI, IV, II, V], form="AB", lead=[("celesta", 1, .8, .15), ("celesta", 1, .7, .15)], legato=1.3,
		**{"with": [("cello", "drone", -1, .9, 0), ("strings", "open", -1, .8, 0), ("glass", "sparkle", 1, .7, -.4), ("harp", "sparkle", 0, .5, .4)]}, room=4.0, wet=1.0, loud=-23),
	"heart": dict(bpm=68, root=61, mode="major", a=[I, V, VI, IV], b=[II, III, IV, V], lead=[("piano", 1, .95, 0), ("violin", 1, .75, -.25), ("piano", 1, .95, 0), ("violin", 1, .75, -.25)], second=("celesta", 1, .4, .3), legato=1.2,
		**{"with": [("piano", "arp", -1, .62, .05), ("strings", "pad", 0, .5, 0), ("cello", "long", -1, .4, .25)]}, room=2.8, wet=.75, loud=-21),
	"gate": dict(bpm=88, root=62, mode="minor", a=[I, VI, III, VII], b=[IV, VI, VII, V], form="AABBCC", lead=[("celesta", 1, .8, .1), ("cello", 0, .8, -.15), ("horn", 0, 1.1, .2), ("violin", 1, 1.0, -.2), ("horn", 1, 1.0, .2), ("celesta", 1, .9, .1)], second=("horn", 0, .8, .3), legato=1.1,
		**{"with": [("strings", "pad", 0, 1.0, 0), ("strings", "pad", -1, .8, 0), ("choir", "pad", 0, .85, 0), ("harp", "fast", 0, .35, -.35), ("bass", "oom", -1, .7, 0), ("bell", "sparkle", 0, .4, .4)]}, drums=[("taiko", "X.......o.......", .55, 0)], room=3.8, wet=.85, loud=-19),
	"stillgarden": dict(bpm=70, meter=3, root=65, mode="major", a=[I, VI, II, V], b=[IV, III, II, V], form="AABCAC", lead=[("musicbox", 1, .8, .1), ("flute", 0, .7, -.2), ("musicbox", 1, .8, .1), ("celesta", 1, .75, .15)], legato=1.15,
		**{"with": [("harp", "arp", 0, .55, -.3), ("strings", "pad", 0, .6, 0), ("chime", "sparkle", 1, .4, .45), ("cello", "long", -1, .4, .2)]}, room=3.2, wet=.85, loud=-22),
	"spring_ride": dict(bpm=132, meter=3, root=67, mode="lydian", a=[I, II, I, V], b=[VI, II, IV, V], form="AABCAABC", lead=[("flute", 0, .9, -.2), ("violin", 1, .9, .2), ("whistle", 0, .8, .1), ("violin", 1, .9, .2)], second=("horn", 0, .7, -.1), lively=.4, grace=.25,
		**{"with": [("harp", "fast", 0, .4, .35), ("strings", "pad", 0, .8, 0), ("bass", "oom", -1, .7, 0), ("celesta", "sparkle", 1, .4, -.4)]}, drums=[("hand", "x...o.x...o.", .45, 0), ("tamb", "....x...x...", .35, .3), ("sleigh", "x...........", .3, -.2)], room=2.4, wet=.65),
	"evermere": dict(bpm=62, root=57, mode="dorian", a=[I, IV, VII, I], b=[III, VII, IV, V], lead=[("glass", 1, .85, .1), ("celesta", 1, .7, -.15), ("violin", 1, .7, -.25), ("glass", 1, .85, .1)], legato=1.25,
		**{"with": [("choir", "pad", 0, .85, 0), ("harp", "arp", 0, .5, .35), ("bell", "sparkle", 0, .35, -.4), ("cello", "drone", -1, .6, 0)]}, room=4.4, wet=1.0, loud=-22),
	"night_ball": dict(bpm=104, meter=3, root=61, mode="major", a=[I, VI, IV, V], b=[II, V, III, VI], form="AABCAABC", lead=[("violin", 1, .9, -.25), ("celesta", 1, .85, .15), ("violin", 1, .9, -.25), ("flute", 1, .85, .2)], second=("cello", 0, .6, .25), legato=1.05, grace=.2, lively=.2,
		**{"with": [("strings", "pad", 0, .8, 0), ("harp", "arp", 0, .5, .35), ("bass", "oom", -1, .75, 0), ("choir", "open", 0, .5, 0), ("chime", "sparkle", 1, .3, .5)]}, room=3.0, wet=.8, loud=-20),
	"first_star": dict(bpm=112, root=62, mode="lydian", a=[I, II, VI, V], b=[IV, I, II, V], form="AABCAABC", lead=[("horn", 0, 1.0, -.15), ("violin", 1, 1.0, .2), ("horn", 0, 1.1, -.15), ("choir", 1, .8, 0)], second=("strings", 1, .9, .2), legato=1.1,
		**{"with": [("strings", "pad", 0, 1.0, 0), ("strings", "pad", -1, .7, 0), ("harp", "fast", 0, .4, -.35), ("cello", "pulse", -1, .7, .15), ("bass", "oom", -1, .7, 0), ("celesta", "sparkle", 1, .4, .4)]}, drums=[("taiko", "X...o...x.o.....", .55, 0), ("tamb", "....x.......x...", .3, -.3)], room=3.6, wet=.8, loud=-19),
	"long_song": dict(bpm=66, root=62, mode="major", a=[I, V, VI, IV], b=[II, IV, I, V], form="AABBCCC", lead=[("flute", 0, .6, 0), ("celesta", 1, .7, .15), ("violin", 1, .85, -.2), ("choir", 0, 1.0, 0), ("horn", 0, 1.0, .2), ("choir", 1, 1.1, 0), ("celesta", 1, .7, .1)], second=("strings", 0, .8, .2), legato=1.2,
		**{"with": [("harp", "arp", 0, .55, -.3), ("strings", "pad", 0, .9, 0), ("choir", "pad", 0, .8, 0), ("cello", "long", -1, .6, .2), ("bell", "sparkle", 0, .4, .4)]}, drums=[("taiko", "o...............................", .5, 0)], room=4.2, wet=.95, loud=-20),
	# For the short scenes: each begins with one player and ends with all of them.
	"cine_wonder": dict(bpm=78, root=62, mode="lydian", a=[I, II, VI, V], b=[IV, I, II, V], form="ABACC", grow=[.45, .95, 1.0, 1.0, 1.0], lead=[("celesta", 1, .9, .1), ("flute", 1, .9, -.2), ("violin", 1, 1.0, -.2), ("horn", 0, 1.1, .15), ("choir", 1, .9, 0)], second=("strings", 0, .8, .2), legato=1.15,
		**{"with": [("harp", "arp", 0, .7, -.35), ("strings", "pad", 0, 1.0, 0), ("cello", "long", -1, .7, .2), ("choir", "pad", 0, .5, 0), ("chime", "sparkle", 1, .45, .45)]}, drums=[("taiko", "o...............................", .45, 0)], room=4.0, wet=.9, loud=-20),
	"cine_awe": dict(bpm=80, root=62, mode="minor", a=[I, VI, III, VII], b=[IV, VI, VII, V], form="ABACC", grow=[.4, .95, 1.0, 1.0, 1.0], lead=[("cello", 0, 1.0, -.15), ("horn", 0, 1.0, .2), ("violin", 1, 1.0, -.2), ("horn", 1, 1.15, .15), ("choir", 1, 1.0, 0)], second=("horn", 0, .8, .3), legato=1.15,
		**{"with": [("strings", "pad", 0, 1.0, 0), ("strings", "pad", -1, .9, 0), ("choir", "pad", 0, .8, 0), ("cello", "pulse", -1, .7, .15), ("harp", "fast", 0, .35, -.35), ("bell", "sparkle", 0, .4, .4)]}, drums=[("taiko", "X.......o...o...", .6, 0)], room=4.4, wet=.95, loud=-19),
	"cine_tender": dict(bpm=60, root=65, mode="major", a=[I, VI, IV, V], b=[II, III, IV, V], form="ABAC", grow=[.55, .95, 1.0, 1.0], lead=[("piano", 1, .9, .05), ("flute", 0, .8, -.2), ("violin", 1, .9, -.2), ("celesta", 1, .85, .1)], second=("cello", -1, .6, .2), legato=1.2,
		**{"with": [("harp", "arp", 0, .5, -.3), ("strings", "pad", 0, .8, 0), ("cello", "long", -1, .55, .2)]}, room=3.6, wet=.85, loud=-22),
}


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	for name in sys.argv[1:] or [n for n in S if n not in RECORDED]:
		song = Song(S[name] | {"name": name})
		x = song.made()
		peak = np.max(np.abs(x))
		if peak > 0.92:
			x *= 0.92 / peak
		with sf.SoundFile(OUT / f"{name}.ogg", "w", SR, 2, format="OGG", subtype="VORBIS") as f:
			for i in range(0, x.shape[1], 8192):   # libsndfile falls over on one long piece
				f.write(x[:, i:i + 8192].T.astype(np.float32))
		spec = np.abs(np.fft.rfft(x.mean(0))) ** 2
		hzs = np.fft.rfftfreq(x.shape[1], 1 / SR)
		share = [spec[(hzs >= a) & (hzs < b)].sum() / spec.sum() * 100 for a, b in ((0, 150), (150, 600), (600, 2500), (2500, 20000))]
		print(f"{name:15} {x.shape[1] / SR:6.1f}s  rms {20 * np.log10(np.sqrt(np.mean(x ** 2))):6.1f}  peak {peak:.2f}  seam {np.max(np.abs(x[:, 0] - x[:, -1])):.3f}  low/mid/high/air {' '.join(f'{s:3.0f}' for s in share)}  {(OUT / f'{name}.ogg').stat().st_size // 1000} KB", flush=True)
