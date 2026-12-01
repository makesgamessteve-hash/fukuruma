"""Builds data/people/human.bin, the crews' human figure, from MakeHuman's CC0 data (as shipped with MPFB 2).

usage: python3 tools/people/build_human.py <mpfb data dir> [out file]
    the data dir is mpfb/data of an MPFB 2 checkout (3dobjs/base.obj, targets/, rigs/standard/, textures/);
    needs numpy and bpy (pip install bpy) for the decimated levels of detail.

What it keeps (all in metres, Y up, the figure facing +Z, feet near y = 0 before the builder's scaling):
- the base mesh's body, tights and eyes, re-indexed;
- a 17-bone skeleton reduced from the default rig: each bone's head is the mean of some base vertices, so it follows
  the morphs; every vertex's four strongest bones and weights;
- the macro targets (sex, age: child, young, old; muscle; weight; three ancestries) and the face targets, as signed
  bytes times a scale per target;
- parts, each with three levels of detail: a list of base vertices, a byte per vertex (its paint: see PART_TAGS) and
  triangles. Coarser levels are Blender decimations snapped back onto base vertices, so the targets still apply.

The file layout is read by engine/src/assets/human.c.
"""
import gzip
import json
import os
import struct
import sys

import numpy as np

DATA = sys.argv[1]
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "..", "data", "people", "human.bin")
LODS = (1.0, 0.3, 0.1)
PRUNE = 0.0004  # metres: smaller target deltas are dropped (well under a pixel, even in a portrait)  # the share of triangles kept at each level of detail

# ------------------------------------------------------------------ the base mesh
verts, uvs, faces = [], [], []  # faces: (group, [vertex], [uv])
group = None
for line in open(os.path.join(DATA, "3dobjs/base.obj")):
    if line.startswith("v "):
        verts.append([float(v) for v in line.split()[1:4]])
    elif line.startswith("vt "):
        uvs.append([float(v) for v in line.split()[1:3]])
    elif line.startswith("g "):
        group = line.split()[1]
    elif line.startswith("f "):
        p = [x.split("/") for x in line.split()[1:]]
        faces.append((group, [int(x[0]) - 1 for x in p], [int(x[1]) - 1 for x in p]))
V = np.array(verts) * 0.1  # decimetres to metres
by_group = {}
for g, f, t in faces:
    by_group.setdefault(g, []).append((f, t))
JOINT_VERTS = {g: sorted({i for f, _ in fs for i in f}) for g, fs in by_group.items() if g.startswith("joint-")}

KEEP_GROUPS = ["body", "helper-tights", "helper-l-eye", "helper-r-eye"]
keep = sorted({i for g in KEEP_GROUPS for f, _ in by_group[g] for i in f})
NEW = {old: new for new, old in enumerate(keep)}
assert len(keep) < 65536
uv_of = {}
for g in KEEP_GROUPS:
    for f, t in by_group[g]:
        for i, k in zip(f, t):
            uv_of[i] = uvs[k]

# ------------------------------------------------------------------ the skeleton
RIG = json.load(open(os.path.join(DATA, "rigs/standard/rig.default.json")))
WEIGHTS = json.load(open(os.path.join(DATA, "rigs/standard/weights.default.json")))["weights"]
# Our bones: (name, parent, the rig bone whose head is ours, the rig bones (and all below them) that move with it)
BONES = [
    ("pelvis", None, "root", ["root", "pelvis.L", "pelvis.R", "spine05"]),
    ("spine", "pelvis", "spine04", ["spine04", "spine03"]),
    ("chest", "spine", "spine02", ["spine02", "spine01", "clavicle.L", "clavicle.R", "breast.L", "breast.R", "shoulder01.L", "shoulder01.R"]),
    ("neck", "chest", "neck01", ["neck01", "neck02", "neck03"]),
    ("head", "neck", "head", ["head"]),
]
for side in "LR":
    s = side.lower()
    BONES += [
        ("upperarm." + s, "chest", "upperarm01." + side, ["upperarm01." + side, "upperarm02." + side]),
        ("lowerarm." + s, "upperarm." + s, "lowerarm01." + side, ["lowerarm01." + side, "lowerarm02." + side]),
        ("hand." + s, "lowerarm." + s, "wrist." + side, ["wrist." + side]),
        ("upperleg." + s, "pelvis", "upperleg01." + side, ["upperleg01." + side, "upperleg02." + side]),
        ("lowerleg." + s, "upperleg." + s, "lowerleg01." + side, ["lowerleg01." + side, "lowerleg02." + side]),
        ("foot." + s, "lowerleg." + s, "foot." + side, ["foot." + side]),
    ]
BONE_INDEX = {b[0]: i for i, b in enumerate(BONES)}
OWNER = {}
for i, (_, _, _, roots) in enumerate(BONES):
    for r in roots:
        OWNER[r] = i
def owner(rb):  # a rig bone's bone of ours: its own, or its nearest ancestor's
    while rb not in OWNER:
        rb = RIG[rb]["parent"]
    return OWNER[rb]

def head_verts(rb):
    h = RIG[rb]["head"]
    if h["strategy"] == "CUBE":
        return JOINT_VERTS[h["cube_name"]]
    if h["strategy"] == "MEAN":
        return h["vertex_indices"]
    return [h["vertex_index"]]

# Bone heads are means of base vertices that may be helpers we drop: keep them as extra, unpainted vertices.
extra = sorted({i for b in BONES for i in head_verts(b[2])} - set(keep))
for i in extra:
    NEW[i] = len(keep)
    keep.append(i)
assert len(keep) < 65536

acc = np.zeros((len(V), len(BONES)))
for rb, pairs in WEIGHTS.items():
    b = owner(rb)
    for i, w in pairs:
        acc[i, b] += w
JOINTS = np.zeros((len(keep), 4), np.uint8)
WTS = np.zeros((len(keep), 4), np.uint8)
for n, i in enumerate(keep):
    a = acc[i]
    top = np.argsort(-a)[:4]
    w = a[top]
    if w.sum() <= 0:
        top, w = np.array([BONE_INDEX["head"], 0, 0, 0]), np.array([1.0, 0, 0, 0])
    w = w / w.sum()
    q = np.round(w * 255).astype(int)
    q[0] += 255 - q.sum()
    JOINTS[n], WTS[n] = top, q

# ------------------------------------------------------------------ targets
def read_target(path):
    d = {}
    with gzip.open(os.path.join(DATA, "targets", path), "rt") as f:
        for line in f:
            p = line.split()
            if len(p) == 4 and not line.startswith("#"):
                i, dx, dy, dz = int(p[0]), float(p[1]), float(p[2]), float(p[3])
                if i in NEW and max(abs(dx), abs(dy), abs(dz)) * 0.1 >= PRUNE:
                    d[NEW[i]] = (float(p[1]) * 0.1, float(p[2]) * 0.1, float(p[3]) * 0.1)
    return d

targets = []  # (name, {index: delta})
for e in ("african", "asian", "caucasian"):
    for s in ("female", "male"):
        for a in ("child", "young", "old"):
            targets.append(("%s-%s-%s" % (e, s, a), read_target("macrodetails/%s-%s-%s.target.gz" % (e, s, a))))
for s in ("female", "male"):
    for a in ("child", "young", "old"):
        for m in ("min", "average", "max"):
            for w in ("min", "average", "max"):
                name = "universal-%s-%s-%smuscle-%sweight" % (s, a, m, w)
                targets.append((name, read_target("macrodetails/%s.target.gz" % name)))
FACE_DIRS = ["head", "nose", "mouth", "eyes", "chin", "cheek", "eyebrows", "ears", "forehead", "neck"]
for d in FACE_DIRS:
    for f in sorted(os.listdir(os.path.join(DATA, "targets", d))):
        if f.endswith(".target.gz"):
            targets.append((d + "/" + f[:-len(".target.gz")], read_target(d + "/" + f)))

# ------------------------------------------------------------------ parts and their paint
P = V  # base positions, metres, MakeHuman axes (Y up, facing +Z)
def mean(idx):
    return P[list(idx)].mean(axis=0)
EYE = mean(JOINT_VERTS["joint-l-eye"])
NECK = mean(JOINT_VERTS["joint-neck"])
ELBOW = mean(JOINT_VERTS["joint-l-elbow"])
WRIST = mean(JOINT_VERTS["joint-l-hand"])
ANKLE = mean(JOINT_VERTS["joint-l-ankle"])
PELVIS = mean(JOINT_VERTS["joint-pelvis"])
ey, ez = EYE[1], EYE[2]

def owner_of(i):
    return int(np.argmax(acc[i]))
HEADISH = {BONE_INDEX["head"], BONE_INDEX["neck"]}
HANDS = {BONE_INDEX["hand.l"], BONE_INDEX["hand.r"]}
FOREARMS = {BONE_INDEX["lowerarm.l"], BONE_INDEX["lowerarm.r"]}

def tris(fs):
    out = []
    for f in fs:
        out += [(f[0], f[1], f[2])] + ([(f[0], f[2], f[3])] if len(f) == 4 else [])
    return out

body = [f for f, _ in by_group["body"]]
tights = [f for f, _ in by_group["helper-tights"]]
def most(f, bones):
    return sum(owner_of(i) in bones for i in f) * 2 > len(f)
def forearm(f):  # below the elbow, above the wrist
    return all(abs(P[i][0]) > abs(ELBOW[0]) - 0.02 and P[i][1] > ANKLE[1] + 0.3 for i in f) and not most(f, HANDS)

def below_collar(f):  # a straight neckline rather than the bones' ragged edge
    return sum(P[i][1] for i in f) / len(f) < NECK[1] - 0.005


def scalp(low):
    def test(f):
        for i in f:
            v = P[i]
            if v[1] < NECK[1] + 0.02 or abs(v[0]) > 0.11:
                return False
            if v[1] > ey + 0.035:
                continue
            if v[2] < ez - 0.06 and v[1] > low:
                continue
            return False
        return True
    return test

def brow(f):
    return all(ey + 0.013 < P[i][1] < ey + 0.024 and 0.014 < abs(P[i][0]) < 0.058 and P[i][2] > ez - 0.012 for i in f)

def beard(f):  # the jaw and chin up to the cheeks, and the upper lip
    for i in f:
        x, y, z = P[i]
        if not (y < ey - 0.035 and y > NECK[1] + 0.035 and z > ez - 0.075 and abs(x) < 0.07):
            return False
        if y > ey - 0.065 and abs(x) < 0.03 and y > ey - 0.075:  # not the nose
            return False
    return True

# Paint tags: skin 0..255 = lip weight; suit 0 cloth, 1 shoe, 3 belt, 4 cuff (2: unused); eyes 0 white, 1 iris, 2 pupil.
lips_img = None
try:
    import bpy
    img = bpy.data.images.load(os.path.join(DATA, "textures/mpfb_lips.jpg"))
    w, h = img.size
    lips_img = (np.array(img.pixels[:]).reshape(h, w, 4)[:, :, 0], w, h)
except ImportError:
    pass

def lip(i):
    if lips_img is None or i not in uv_of:
        return 0
    a, w, h = lips_img
    u, v = uv_of[i]
    return int(np.clip(a[int(np.clip(v * h, 0, h - 1)), int(np.clip(u * w, 0, w - 1))], 0, 1) * 255)

def suit_tag(i):
    x, y, z = P[i]
    if y < ANKLE[1] + 0.03:
        return 1
    if abs(y - (PELVIS[1] + 0.1)) < 0.013:
        return 3
    if abs(abs(x) - abs(WRIST[0])) < 0.03 and abs(y - WRIST[1]) < 0.06:
        return 4
    return 0

def eye_tag(i):
    c = mean([j for f, _ in by_group["helper-l-eye" if P[i][0] > 0 else "helper-r-eye"] for j in f])
    d = P[i] - c
    r = np.linalg.norm(d)
    cos = d[2] / r if r else 0
    return 2 if cos > 0.97 else 1 if cos > 0.86 else 0

PARTS = [
    ("skin", tris([f for f in body if most(f, HEADISH | HANDS | FOREARMS)]), lip),
    ("suit", tris([f for f in tights if not forearm(f) and not most(f, HANDS) and below_collar(f)]), suit_tag),
    ("sleeves", tris([f for f in tights if forearm(f)]), suit_tag),
    ("eyes", tris([f for f, _ in by_group["helper-l-eye"] + by_group["helper-r-eye"]]), eye_tag),
    ("brows", tris([f for f in body if brow(f)]), lambda i: 0),
    ("beard", tris([f for f in body if beard(f)]), lambda i: 0),
]
for style, low in (("crop", ey + 0.03), ("short", ey - 0.01), ("bun", ey - 0.03), ("bob", ey - 0.085)):
    PARTS.append(("hair_" + style, tris([f for f in body if scalp(low)(f)]), lambda i: 0))

def decimate(tri, ratio):
    """Blender's collapse decimation of the triangles, each corner snapped back to the nearest original vertex."""
    if ratio >= 1:
        return tri
    import bpy
    from mathutils.kdtree import KDTree
    used = sorted({i for t in tri for i in t})
    local = {i: n for n, i in enumerate(used)}
    me = bpy.data.meshes.new("part")
    me.from_pydata([tuple(P[i]) for i in used], [], [tuple(local[i] for i in t) for t in tri])
    ob = bpy.data.objects.new("part", me)
    bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg).to_mesh()
    kd = KDTree(len(used))
    for n, i in enumerate(used):
        kd.insert(P[i], n)
    kd.balance()
    snap = [used[kd.find(v.co)[1]] for v in ev.vertices]
    out, seen = [], set()
    for poly in ev.polygons:
        t = tuple(snap[k] for k in poly.vertices)
        if len(set(t)) == 3 and frozenset(t) not in seen:
            seen.add(frozenset(t))
            out.append(t)
    ob.evaluated_get(dg).to_mesh_clear()
    bpy.data.objects.remove(ob)
    return out

# ------------------------------------------------------------------ writing
def to_game(p):  # MakeHuman's axes are the game's already (Y up, facing +Z)
    return p

out = bytearray(b"FKH1")
out += struct.pack("<I", len(keep))
out += np.array([to_game(P[i]) for i in keep], "<f4").tobytes()
out += JOINTS.tobytes() + WTS.tobytes()
out += struct.pack("<I", len(BONES))
for name, parent, rb, _ in BONES:
    hv = [NEW[i] for i in head_verts(rb)]
    nb = name.encode()
    out += struct.pack("<B", len(nb)) + nb + struct.pack("<BH", 255 if parent is None else BONE_INDEX[parent], len(hv))
    out += struct.pack("<%dH" % len(hv), *hv)
out += struct.pack("<I", len(targets))
for name, d in targets:
    nb = name.encode()
    idx = sorted(d)
    delta = np.array([d[i] for i in idx], "<f8").reshape(-1, 3) if idx else np.zeros((0, 3))
    scale = float(np.abs(delta).max()) / 127 if idx else 1.0  # bytes: at most half a step (about a millimetre) off
    scale = scale or 1.0
    q = np.round(delta / scale).astype("i1")
    out += struct.pack("<B", len(nb)) + nb + struct.pack("<fI", scale, len(idx))
    out += np.array(idx, "<u2").tobytes() + q.tobytes()
out += struct.pack("<I", len(PARTS))
counts = []
for name, tri, tag in PARTS:
    nb = name.encode()
    out += struct.pack("<B", len(nb)) + nb + struct.pack("<B", len(LODS))
    for ratio in LODS:
        t = decimate(tri, ratio)
        used = sorted({i for x in t for i in x})
        local = {i: n for n, i in enumerate(used)}
        out += struct.pack("<I", len(used)) + np.array([NEW[i] for i in used], "<u2").tobytes()
        out += bytes(tag(i) for i in used)
        out += struct.pack("<I", len(t)) + np.array([[local[i] for i in x] for x in t], "<u2").tobytes()
        counts.append("%s %.2f: %d triangles" % (name, ratio, len(t)))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "wb").write(bytes(out))
print("\n".join(counts))
print("%d vertices, %d bones, %d targets, %d bytes" % (len(keep), len(BONES), len(targets), len(out)))
