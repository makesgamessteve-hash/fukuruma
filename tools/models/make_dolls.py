"""Turns the dolls' CAD parts (tools/models/<doll>/, each designed in a 3D Builds artifact) into data/models/<doll>.glb.

usage: python3 tools/models/make_dolls.py DIR [doll ...]   (needs numpy, Pillow and fast-simplification)

DIR/<doll>/ holds one STL per part, exported from the CAD files in the assembly's axes at rest (millimetres, Z up, front to
-Y), and parts.json: its bones and each part's bone, colour and material. Every doll but the Exosuit is drawn at
100,000 mm to its size; the models are in metres, Y up, front to +Z, one mesh skinned rigidly to bones that have no
rotation at rest (dolls/rig.lua poses them). The Walker has its own make_walker.py.
"""
import json
import os
import sys

import fast_simplification
import numpy as np

from gltf import Gltf, merge
from make_models import JOINTS, OUT, exosuit_clips, panel_textures
from make_walker import primitive, stl

# doll: size (m; size_m in its Lua file), triangles at most (the station and Harbour stay whole: their thin plates tear)
DOLLS = {
    "exosuit": (3.6, 15000), "land_explorer": (1440, 45000), "continental_explorer": (6700, 40000), "drop_ship": (12000, 25000),
    "space_station": (31000, 50000), "space_station_far": (31000, 7000), "jump_ship": (220000, 40000), "harbour": (2880000, 55000),
}
FOLDED = 0.75  # how far the bone "fold" comes in (space_station.lua)
BAYS = {"space_station": (0.709, 1.036, 0.709), "space_station_far": (0.709, 1.036, 0.709), "drop_ship": (1.136, 0.775, 0.826)}  # the room each has in its carrier, in its own sizes
HOLD = 3390  # m: the ball the Drop Ship keeps clear inside, and that holds the Continental Explorer
HOLDS = {"drop_ship": (0, 4800, 0), "continental_explorer": (0, 244, 0)}  # the middle of that ball, in each one's own metres
LIFT = 7980  # m: how far the Drop Ship's bone "lid" rises in its clip "open" (1 s; dolls/rig.lua)
PANELS = 40  # how often the panel texture repeats along a doll
SMALL = 150  # parts of fewer triangles are kept whole
WHOLE = {"ring.stl", "ring_windows.stl", "spine.stl", "spine_windows.stl", "tower.stl"}  # the Jump Ship's: people walk inside, and look out over the tower
LIT = {"window": (2.4, 2.1, 1.6), "engine": (0.9, 2.4, 3.2), "ring": (3.0, 1.4, 0.4), "beacon": (3.0, 0.5, 0.2)}


def model(directory, doll, triangles):
    size = DOLLS[doll][0]
    with open(os.path.join(directory, doll, "parts.json")) as f:
        spec = json.load(f)
    metres = 1 if doll == "exosuit" else size / 100  # (stl() turns the CAD's millimetres into metres)
    g = Gltf()
    base, mr, normal = (g.image(p) for p in panel_textures())
    mats = {"paint": g.material("paint", metal=0.25, rough=1.0, base_tex=base, mr_tex=mr, normal_tex=normal, normal_scale=0.6),
            "glass": g.material("glass", metal=0.1, rough=0.12)}
    root, nodes, at, prims = g.node("Exosuit" if doll == "exosuit" else doll), {}, {}, {}
    if doll == "exosuit":  # (its clips turn these joints)
        at = {name: np.array(pos, float) for name, _, pos in JOINTS}
        bones = [(name, parent) for name, parent, _ in JOINTS]
    else:
        at = {b["name"]: np.array([b["at"][0], b["at"][2], -b["at"][1]], float) / 1000 * metres for b in spec["bones"]}
        bones = [(b["name"], b["parent"]) for b in spec["bones"]]
    for name, parent in bones:
        nodes[name] = g.node(name, parent=nodes[parent] if parent else root, translation=at[name] - (at[parent] if parent else 0))
    loaded = [(p, *stl(os.path.join(directory, doll, p["file"]))) for p in spec["parts"]]
    whole = lambda part, faces: len(faces) < SMALL or doll == "jump_ship" and part["file"] in WHOLE
    small = sum(len(f) for p, _, f in loaded if whole(p, f))
    keep = min(1, (triangles - small) / max(1, sum(len(f) for _, _, f in loaded) - small))
    index = {name: i for i, (name, _) in enumerate(bones)}
    for part, points, faces in loaded:
        if keep < 1 and not whole(part, faces):
            points, faces = fast_simplification.simplify(points.astype(np.float32), faces.astype(np.int32), 1 - keep)
        across = 2 if doll == "exosuit" else 100 / PANELS
        p = primitive(points.astype(float), faces, part["file"], part["color"].lstrip("#"), panel_m=across)
        p["positions"] = p["positions"] * metres
        n = len(p["positions"])
        p["joints"], p["weights"] = np.tile([index[part["bone"]], 0, 0, 0], (n, 1)), np.tile([1.0, 0, 0, 0], (n, 1))
        name = part.get("material", "paint")
        if name not in mats:
            mats[name] = g.material(name, base=(0.05, 0.05, 0.05, 1), rough=0.3, emission=LIT[name])
        prims.setdefault(name, []).append(p)
    mesh = g.mesh(doll, [{**merge(ps), "material": mats[m], "small": True} for m, ps in prims.items()])
    inverse_bind = []
    for name, _ in bones:
        m = np.eye(4)
        m[:3, 3] = -at[name]
        inverse_bind.append(m.T.flatten())
    g.node("hull", parent=root, mesh=mesh, skin=g.skin([nodes[name] for name, _ in bones], inverse_bind))
    if doll == "exosuit":
        exosuit_clips(g, nodes)
    if "lid" in nodes:
        shut = at["lid"] - at[dict(bones)["lid"]]
        g.animation("open", [(nodes["lid"], "translation", np.array([0.0, 1.0]), np.array([shut, shut + (0, LIFT, 0)]), "LINEAR")])
    points = np.concatenate([p["positions"] for ps in prims.values() for p in ps])
    if doll in BAYS:
        folding = [index[name] for name, parent in bones if "fold" in (name, parent)]
        folds = np.concatenate([np.isin(p["joints"][:, 0], folding) for ps in prims.values() for p in ps])
        extent = np.ptp(np.where(folds[:, None], points * (FOLDED, 1, FOLDED), points), axis=0) / size
        assert (extent <= BAYS[doll]).all(), f"{doll} does not fit its bay: {extent}"
    if doll in HOLDS:
        corners = [p["positions"][p["indices"].reshape(-1, 3)] - HOLDS[doll] for ps in prims.values() for p in ps]
        steps = [(i / 8, j / 8, 1 - (i + j) / 8) for i in range(9) for j in range(9 - i)]  # (points all over each triangle)
        away = np.linalg.norm(np.einsum("sc,tcx->stx", steps, np.concatenate(corners)), axis=-1)
        near, far = away.min(), away.max()
        assert near >= HOLD if doll == "drop_ship" else far <= HOLD, f"{doll}: the hold is {HOLD} m, not {near:.0f} or {far:.0f}"
    count = sum(len(p["indices"]) for ps in prims.values() for p in ps) // 3
    print(f"{doll}: {count} of {sum(len(f) for _, _, f in loaded)} triangles, {len(points)} vertices, "
          f"from {(points.min(0) / size).round(3)} to {(points.max(0) / size).round(3)} sizes")
    return g.glb()


if __name__ == "__main__":
    for doll in sys.argv[2:] or DOLLS:
        data = model(sys.argv[1], doll, DOLLS[doll][1])
        with open(os.path.join(OUT, doll + ".glb"), "wb") as f:
            f.write(data)
        print(f"data/models/{doll}.glb: {len(data) // 1024} KiB")
