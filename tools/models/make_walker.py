"""Turns the Walker's CAD parts (tools/models/walker/, built in a 3D Builds artifact) into data/models/walker.glb.

usage: python3 tools/models/make_walker.py DIR   (needs numpy, Pillow and fast-simplification)

DIR holds one STL per part, exported from the CAD files in millimetres and each part's own axes (Z up, front to -Y):
chassis.stl, leg_fr.hip.stl, arm_r.upper.stl, ... The model is one mesh skinned rigidly to the moving parts, in metres,
Y up, front to +Z. The bones have no rotation at rest and are named after the parts: dolls/rig.lua poses them.
"""
import os
import sys

import fast_simplification
import numpy as np

from gltf import Gltf, merge
from make_models import OUT, panel_textures

DARK, HULL, PANEL, DECK, ORANGE = "5b6169", "e4e6e6", "a9afb6", "8b9199", "d8641c"
PANEL_M = 16.0  # metres one repeat of the panel texture covers: 4 m panels
CREASE = np.cos(np.radians(32))  # faces that meet at less than this share a smooth normal

# part: colour, the share of its triangles kept, material
LOOK = {
    "chassis": (DARK, 0.5), "hull": (HULL, 0.5), "cockpit": (HULL, 1), "glass": ("26323d", 1, "glass"),
    "lamps": ("fff1c9", 1, "lamp"), "pod": (PANEL, 0.4), "deck": (DECK, 0.42), "mast": (DARK, 1), "antenna": (DARK, 1),
    "dock": (PANEL, 1), "door": (ORANGE, 1), "hip": (DARK, 0.4), "thigh": (DARK, 0.46), "thigh_armour": (HULL, 1),
    "shin": (DARK, 1), "shin_armour": (HULL, 1), "foot": (DARK, 0.25), "upper": (PANEL, 0.53), "fore": (HULL, 0.72),
    "grip": (ORANGE, 1),
}

# Parts whose own origin is not their bone's (metres): the foot's is on the ground, its bone at the ankle.
SHIFT = {"pod": (0, 0, 49.7), "mast": (6.5, -3, 0), "antenna": (-7, -4, 0), "foot": (0, 0, -2.8)}


def turn(axis, degrees):
    a = np.radians(degrees)
    x, y, z = axis
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


def place(x, z=(0, 0, 1)):
    """A frame's axes as columns, from its x and z axes."""
    return np.stack([x, np.cross(z, x), z], -1).astype(float)


def placements():
    """[(bone, parent bone, [(part, file)], origin (m), axes)]: main.asm, leg.asm and arm.asm at rest."""
    out = [("body", None, [(p, p) for p in ("chassis", "hull", "pod", "deck", "mast", "antenna", "dock")], (0, 0, 0), np.eye(3)),
           ("cockpit", "body", [(p, p) for p in ("cockpit", "glass", "lamps")], (0, 0, 0), np.eye(3)),
           ("door", "body", [("door", "door")], (0, 9.3, 34.9), place((0, -1, 0)))]
    splay, down = np.radians(43.8), np.array([0, 1, 0])
    for name, sx, sy in (("leg_fr", 1, -1), ("leg_fl", -1, -1), ("leg_br", 1, 1), ("leg_bl", -1, 1)):
        yaw = place((sx * np.cos(splay), sy * np.sin(splay), 0))
        at = np.array([sx * 16.5, sy * 16, 46])
        thigh, shin = yaw @ turn(down, -45), yaw @ turn(down, -45 + 38.99)
        hip = at + yaw @ (3.3, 0, 0.5)
        knee = hip + thigh @ (12.021, 0, 0)
        ankle = knee + shin @ (0, 0, -52.489)
        out += [(f"{name}.hip", "body", [("hip", "leg_fr.hip")], at, yaw),
                (f"{name}.thigh", f"{name}.hip", [(p, f"leg_fr.{p}") for p in ("thigh", "thigh_armour")], hip, thigh),
                (f"{name}.shin", f"{name}.thigh", [(p, f"leg_fr.{p}") for p in ("shin", "shin_armour")], knee, shin),
                (f"{name}.foot", f"{name}.shin", [("foot", "leg_fr.foot")], ankle, yaw)]
    for name, sx in (("arm_r", 1), ("arm_l", -1)):
        at, tilt, parent = np.array([sx * 7.5, -20.6, 42.2]), 30, "body"
        for part, bend, reach in (("upper", 10, 7), ("fore", 25, 5), ("grip", 0, 0)):
            axes = place((0, -1, 0)) @ turn(down, tilt)
            out.append((f"{name}.{part}", parent, [(part, f"arm_r.{part}")], at, axes))
            parent, at, tilt = f"{name}.{part}", at + axes @ (reach, 0, 0), tilt + bend
    return out


def stl(path):
    raw = np.fromfile(path, np.uint8)
    n = int(raw[80:84].view("<u4")[0])
    corners = raw[84:84 + 50 * n].reshape(n, 50)[:, 12:48].copy().view("<f4").reshape(-1, 3)
    points, index = np.unique(np.round(corners, 1), axis=0, return_inverse=True)
    faces = index.reshape(-1, 3)
    whole = (faces[:, 0] != faces[:, 1]) & (faces[:, 1] != faces[:, 2]) & (faces[:, 2] != faces[:, 0])
    return points / 1000, faces[whole]


def linear(colour):
    c = np.array([int(colour[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def primitive(points, faces, part, colour, axes=np.eye(3), origin=(0, 0, 0), panel_m=PANEL_M):
    """Corners with creased normals, the panel texture projected along each face's main axis, and the part's colour."""
    corners = points[faces]
    normal = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    area = np.linalg.norm(normal, axis=1)
    faces, corners, normal, area = faces[area > 1e-9], corners[area > 1e-9], normal[area > 1e-9], area[area > 1e-9]
    unit = normal / area[:, None]
    around = [[] for _ in points]
    for f, tri in enumerate(faces):
        for v in tri:
            around[v].append(f)
    smooth = np.empty_like(corners)
    for f, tri in enumerate(faces):
        for k, v in enumerate(tri):
            near = [g for g in around[v] if unit[g] @ unit[f] > CREASE]
            smooth[f, k] = normal[near].sum(0)
    smooth /= np.linalg.norm(smooth, axis=2, keepdims=True)
    side = np.abs(unit).argmax(1)
    uv = np.stack([corners[np.arange(len(faces)), :, (side == 0).astype(int)],
                   corners[np.arange(len(faces)), :, np.where(side == 2, 1, 2)]], -1) / panel_m
    tint = np.tile(linear(colour), (len(faces), 1))
    centre = corners.mean(1)
    if part == "thigh":  # the knee's bearing caps
        tint[(np.hypot(centre[:, 0] - 12.021, centre[:, 2]) < 1.36) & (np.abs(centre[:, 1]) > 2.61)] = linear(ORANGE)
    if part == "chassis":  # the caps on the hip drums
        off = np.hypot(np.abs(centre[:, 0]) - 16.5, np.abs(centre[:, 1]) - 16)
        tint[(off < 1.65) & (np.abs(centre[:, 2] - 46) > 3.6)] = linear(ORANGE)
    world = corners.reshape(-1, 3) @ axes.T + origin
    turned = smooth.reshape(-1, 3) @ axes.T
    y_up = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], -1)
    rows = np.concatenate([y_up(world), y_up(turned), uv.reshape(-1, 2), np.repeat(tint, 3, 0)], 1).round(4)
    rows, index = np.unique(rows, axis=0, return_inverse=True)
    return {"positions": rows[:, :3], "normals": rows[:, 3:6], "uvs": rows[:, 6:8],
            "colors": np.concatenate([rows[:, 8:], np.ones((len(rows), 1))], 1) * 255, "indices": index.reshape(-1)}


def walker(directory):
    g = Gltf()
    base, mr, normal = (g.image(p) for p in panel_textures())
    mats = {"paint": g.material("paint", metal=0.25, rough=1.0, base_tex=base, mr_tex=mr, normal_tex=normal, normal_scale=0.6),
            "glass": g.material("glass", metal=0.1, rough=0.12), "lamp": g.material("lamp", rough=0.3, emission=(3, 2.6, 1.8))}
    bones, prims, nodes, triangles = placements(), {}, {}, 0
    root = g.node("Walker")
    at = {name: np.array([o[0], o[2], -o[1]], float) for name, _, _, o, _ in bones}
    for b, (name, parent, parts, origin, axes) in enumerate(bones):
        nodes[name] = g.node(name, parent=nodes[parent] if parent else root, translation=at[name] - (at[parent] if parent else 0))
        for part, file in parts:
            colour, keep, *material = LOOK[part]
            points, faces = stl(os.path.join(directory, file + ".stl"))
            points = points + SHIFT.get(part, (0, 0, 0))
            if keep < 1:
                points, faces = fast_simplification.simplify(points.astype(np.float32), faces.astype(np.int32), 1 - keep)
            p = primitive(points.astype(float), faces, part, colour, axes, origin)
            n = len(p["positions"])
            p["joints"], p["weights"] = np.tile([b, 0, 0, 0], (n, 1)), np.tile([1.0, 0, 0, 0], (n, 1))
            prims.setdefault(material[0] if material else "paint", []).append(p)
            triangles += len(p["indices"]) // 3
    mesh = g.mesh("walker", [{**merge(ps), "material": mats[m]} for m, ps in prims.items()])
    inverse_bind = []
    for name, *_ in bones:
        m = np.eye(4)
        m[:3, 3] = -at[name]
        inverse_bind.append(m.T.flatten())
    g.node("hull", parent=root, mesh=mesh, skin=g.skin([nodes[name] for name, *_ in bones], inverse_bind))
    points = np.concatenate([p["positions"] for ps in prims.values() for p in ps])
    print(f"{triangles} triangles, {len(points)} vertices, from {points.min(0).round(2)} to {points.max(0).round(2)} m")
    return g.glb()


if __name__ == "__main__":
    data = walker(sys.argv[1])
    with open(os.path.join(OUT, "walker.glb"), "wb") as f:
        f.write(data)
    print(f"data/models/walker.glb: {len(data) // 1024} KiB")
