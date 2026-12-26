# What makes a small thing look made by hand and used: a surface that isn't quite even, and salt that dried on it.
import math
import random

from mathutils import Vector, noise

import make_interiors as mi


def uneven(ob, much, fine=9.0, seed=0.0):
	"""Pushes a part's surface in and out a little, by `much` metres."""
	k = ob.scale
	for v in ob.data.vertices:
		at = Vector((v.co.x * k.x, v.co.y * k.y, v.co.z * k.z)) * fine + Vector((seed, seed * 1.7, seed * 0.6))
		v.co += v.normal * (noise.noise(at) * much + noise.noise(at * 3.1) * much * 0.35)
	return ob


def salt_ring(r, z, loc=(0, 0), squash=(1.0, 1.0), rot=None, much=1.0, seed=1):
	"""A tide mark: grains and flakes of salt that dried where the water stood, thick here and gone there."""
	rng = random.Random(seed)
	n = int(110 * max(r / 0.1, 0.35) * much)
	turn = rot or (0, 0, 0)
	from mathutils import Euler
	m = Euler([math.radians(a) for a in turn]).to_matrix()
	for i in range(n):
		a = (i + rng.random()) * math.tau / n
		if noise.noise(Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, seed * 3.3))) < -0.22:
			continue
		p = Vector((math.cos(a) * r * squash[0], math.sin(a) * r * squash[1], rng.gauss(0, 0.0035)))
		p = m @ p + Vector((loc[0], loc[1], z))
		s = rng.uniform(0.0018, 0.0046)
		mi.S(s, "f3f4ee" if rng.random() < 0.7 else "dfe4de", tuple(p), (rng.uniform(0.8, 1.7), rng.uniform(0.8, 1.7), rng.uniform(0.5, 0.9)), 5)


def salt_box(sx, sy, z, loc=(0, 0), seed=1):
	"""The same round something with corners."""
	rng = random.Random(seed)
	round_it = 2 * (sx + sy)
	for i in range(int(round_it / 0.0058)):
		d = (i + rng.random()) * 0.0058 % round_it
		if noise.noise(Vector((d * 22.0, seed * 2.1, 0.0))) < -0.24:
			continue
		if d < sx:
			p = (d - sx / 2, -sy / 2)
		elif d < sx + sy:
			p = (sx / 2, d - sx - sy / 2)
		elif d < 2 * sx + sy:
			p = (sx / 2 - (d - sx - sy), sy / 2)
		else:
			p = (-sx / 2, sy / 2 - (d - 2 * sx - sy))
		s = rng.uniform(0.0018, 0.0042)
		mi.S(s, "f3f4ee" if rng.random() < 0.7 else "dfe4de", (p[0] + loc[0], p[1] + loc[1], z + rng.gauss(0, 0.003)), (rng.uniform(0.8, 1.6), rng.uniform(0.8, 1.6), rng.uniform(0.5, 0.9)), 5)
