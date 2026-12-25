"""Finds pieces of a model that lie in exactly the same plane (they flicker) and moves the smaller one
1.5 mm outward, in the .glb itself. `python tools/part_faces.py [--dry] files or folders...`"""
import json, os, struct, sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
import numpy as np

NEAR = 0.0009      # closer than this and they fight
STEP = 0.0015
LEAST = 0.0004     # square metres of overlap worth caring about


def clip(p, q):
    out = list(p)
    for i in range(3):
        a, b = q[i], q[(i + 1) % 3]
        inp, out = out, []
        if not inp:
            return 0.0
        s = [(b[0] - a[0]) * (v[1] - a[1]) - (b[1] - a[1]) * (v[0] - a[0]) for v in inp]
        for j in range(len(inp)):
            if (s[j] >= 0) != (s[j - 1] >= 0):
                t = s[j - 1] / (s[j - 1] - s[j])
                out.append(inp[j - 1] + t * (inp[j] - inp[j - 1]))
            if s[j] >= 0:
                out.append(inp[j])
    if len(out) < 3:
        return 0.0
    o = np.array(out)
    return abs(np.dot(o[:, 0], np.roll(o[:, 1], 1)) - np.dot(o[:, 1], np.roll(o[:, 0], 1))) / 2


def matrix(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) @ np.diag(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def islands(v, tri):
    """Which piece each triangle belongs to: those that share an edge with one other are one piece. Boxes
    that only touch at a corner, or stand edge to edge, are two."""
    _, same = np.unique(np.round(v * 20000).astype(np.int64), axis=0, return_inverse=True)
    t = same.reshape(-1)[tri].astype(np.int64)
    edge = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
    who = np.tile(np.arange(len(t)), 3)
    key = edge[:, 0] * (int(t.max()) + 1) + edge[:, 1]
    order = np.argsort(key, kind="stable")
    key, who = key[order], who[order]
    _, first, count = np.unique(key, return_index=True, return_counts=True)
    first = first[count == 2]
    one, two = who[first], who[first + 1]
    root = np.arange(len(t))
    while True:
        low = np.minimum(root[one], root[two])
        new = root.copy()
        np.minimum.at(new, root[one], low)
        np.minimum.at(new, root[two], low)
        new = new[new]
        if (new == root).all():
            return root
        root = new


def fights(P, C, isle):
    """Pairs of islands that share a plane: {(i, j): [area, normal, ...]}."""
    N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    A = np.linalg.norm(N, axis=1) / 2
    ok = np.flatnonzero(A > LEAST)
    P, C, isle, A = P[ok], C[ok], isle[ok], A[ok]
    N = N[ok] / (2 * A[:, None])
    c = P.mean(1)
    r = np.linalg.norm(P - c[:, None], axis=2).max(1)
    D = (N * c).sum(1)
    found = defaultdict(lambda: [0.0, None])
    boxes = defaultdict(list)
    for i, k in enumerate(map(tuple, np.round(N * 8).astype(int))):
        boxes[k].append(i)
    for ids in boxes.values():
        o = np.array(ids)[np.argsort(D[ids])]
        dd = D[o]
        for a, i in enumerate(o):
            js = o[a + 1:np.searchsorted(dd, dd[a] + 0.003)]
            js = js[(isle[js] != isle[i]) & (np.abs(c[js] - c[i]).max(1) < r[js] + r[i])] if len(js) else js
            if not len(js):
                continue
            js = js[(N[js] @ N[i] > 0.9999) & (np.abs((c[js] - c[i]) @ N[i]) < NEAR) & (np.abs(C[js] - C[i]).max(1) > 0.02)]
            if not len(js):
                continue
            u = P[i, 1] - P[i, 0]
            u /= np.linalg.norm(u)
            f = np.stack([u, np.cross(N[i], u)], 1)
            pi = (P[i] - c[i]) @ f
            for j in js:
                area = clip(pi, (P[j] - c[i]) @ f)
                if area > LEAST:
                    e = found[tuple(sorted((isle[i], isle[j])))]
                    e[0] += area
                    e[1] = N[i]
    return found


KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


def mend(path, dry):
    raw = bytearray(open(path, "rb").read())
    size = struct.unpack_from("<I", raw, 12)[0]
    j = json.loads(raw[20:20 + size])
    if j.get("skins") or "extensionsRequired" in j:
        return path, None, 0.0, 0
    base = 20 + size + 8

    def look(i):
        a = j["accessors"][i]
        b = j["bufferViews"][a["bufferView"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        kind = KIND[a["componentType"]]
        step = b.get("byteStride", wide * np.dtype(kind).itemsize)
        return np.ndarray((a["count"], wide), kind, raw, base + b.get("byteOffset", 0) + a.get("byteOffset", 0), (step, np.dtype(kind).itemsize))

    parts, P, C, I = [], [], [], []
    many = 0
    used = defaultdict(int)

    def walk(n, up):
        nonlocal many
        node = j["nodes"][n]
        m = up @ matrix(node)
        if "mesh" in node:
            used[node["mesh"]] += 1
            for s, prim in enumerate(j["meshes"][node["mesh"]]["primitives"]):
                if prim.get("mode", 4) != 4 or used[node["mesh"]] > 1:
                    continue
                v = look(prim["attributes"]["POSITION"])
                tri = look(prim["indices"])[:, 0].astype(int).reshape(-1, 3) if "indices" in prim else np.arange(len(v)).reshape(-1, 3)
                if not len(tri):
                    continue
                isle = islands(np.array(v), tri)
                _, isle = np.unique(isle, return_inverse=True)
                isle = isle.reshape(-1)
                w = np.array(v, float) @ m[:3, :3].T + m[:3, 3]
                col = np.zeros((len(tri), 4))
                col[:, 3] = 10 * prim.get("material", 0) + 100 * n
                if "COLOR_0" in prim["attributes"]:
                    q = np.array(look(prim["attributes"]["COLOR_0"]))[:, :3]
                    col[:, :3] = q[tri[:, 0]] / (1.0 if q.dtype == np.float32 else np.iinfo(q.dtype).max)
                parts.append((v, tri, isle, m, many, prim["attributes"]["POSITION"]))
                P.append(w[tri]); C.append(col); I.append(isle + many)
                many += isle.max() + 1
        for k in node.get("children", []):
            walk(k, m)

    for n in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(n, np.eye(4))
    if not P:
        return path, 0.0, 0.0, 0
    P, C, I = np.concatenate(P), np.concatenate(C), np.concatenate(I)
    if len(P) > 400000:
        return path, None, 0.0, 0
    size_of = np.bincount(I, np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) / 2, many)
    first = fights(P, C, I)
    before = sum(e[0] for e in first.values())
    left, now = before, first
    push = np.zeros((many, 3))
    for _ in range(12):
        if not now or dry:
            break
        for (a, b), e in sorted(now.items()):
            small = a if (size_of[a], a) < (size_of[b], b) else b
            if abs(push[small] @ e[1]) < STEP * 8:
                push[small] += e[1] * STEP * (1 + small % 3 * 0.4)
        now = fights(P + push[I][:, None], C, I)
        left = sum(e[0] for e in now.values())
    if not dry and before > 0 and left < before:
        for v, tri, isle, m, start, acc in parts:
            back = np.linalg.inv(m[:3, :3]).T
            moved = push[start + isle] @ back
            seen = np.zeros(len(v), bool)
            for k in range(3):
                fresh = ~seen[tri[:, k]]
                at = tri[fresh, k]
                at, one = np.unique(at, return_index=True)
                v[at] = v[at] + moved[fresh][one].astype(np.float32)
                seen[at] = True
            j["accessors"][acc]["min"] = [float(x) for x in v.min(0)]
            j["accessors"][acc]["max"] = [float(x) for x in v.max(0)]
        text = json.dumps(j, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        body = bytes(raw[20 + size:])
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(body)) + struct.pack("<I4s", len(text), b"JSON") + text + body)
    return path, before, left, len(first)


if __name__ == "__main__":
    dry = "--dry" in sys.argv
    files = []
    for a in sys.argv[1:]:
        if os.path.isdir(a):
            files += [os.path.join(d, f) for d, _, fs in os.walk(a) for f in fs if f.endswith(".glb")]
        elif a.endswith(".glb"):
            files.append(a)
    with ProcessPoolExecutor(6) as pool:
        done = list(pool.map(mend, files, [dry] * len(files)))
    for path, before, left, pairs in sorted(done, key=lambda d: -(d[1] or 0)):
        if before is None:
            print("left alone (skinned, packed or very large):", path)
        elif before > 0.0005:
            print("%8.3f m2 -> %7.3f  %3d pairs  %s" % (before, left, pairs, path))
    print(len(files), "models,", round(sum(d[1] or 0 for d in done), 2), "m2 ->", round(sum(d[2] for d in done), 2))
