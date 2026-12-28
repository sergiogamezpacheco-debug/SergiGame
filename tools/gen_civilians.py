"""Modelos de los civiles del modo Zombis (assets/models/civiles/).

    python3 tools/gen_civilians.py [marta nadia julian tomas]     (ver sdf_sculpt.py y gen_zombies.py)

Mismo esqueleto por partes que los zombis de dos piernas, con caras, manos y ropa de personas vivas. Miran hacia -Z,
con los pies en y = 0. Los mueve Civilian por código.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_zombies as Z
from gen_zombies import CLOTH, J, cloth, folds, hair, plaid, plain
from sdf_sculpt import Part, bake, ball, box, clipped, cone, disc, fbm, mix, noise, ring, rot, smooth

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "civiles")
V = np.array
CLOTH |= {"knit", "hood", "cuff", "collar", "vest"}


# ===================================================================== materiales

def alive(base, flush=(0.62, 0.30, 0.24)):
    """Piel sana: rojez suave en mejillas, nariz, orejas y nudillos."""
    def f(p, n):
        c = mix(base, V(base) * 0.88, fbm(p, 0.05, 1))
        cheek = np.maximum(smooth(0.030, 0.008, np.linalg.norm(p - V((0.044, 1.650, -0.075)), axis=1)), smooth(0.030, 0.008, np.linalg.norm(p - V((-0.044, 1.650, -0.075)), axis=1)))
        tip = smooth(0.022, 0.006, np.linalg.norm(p - V((0, 1.655, -0.112)), axis=1))
        c = mix(c, flush, np.maximum(cheek * 0.30, tip * 0.25))
        return c * (0.95 + 0.1 * noise(p, 0.004, 3))[:, None], 0.6, 0.0
    return f


def living_eye(lid):
    """El ojo y, pintados sobre él, los párpados: la abertura tiene forma de almendra."""
    skin = alive(lid)

    def f(p, n):
        front = -n[:, 2]
        k = mix((0.80, 0.77, 0.72), (0.62, 0.44, 0.39), smooth(0.92, 0.60, front) * 0.6)
        k = mix(k, (0.23, 0.14, 0.075), smooth(0.880, 0.910, front))
        k = mix(k, (0.02, 0.015, 0.015), smooth(0.968, 0.978, front))
        dx, dy = (np.abs(p[:, 0]) - 0.0315) / 0.0150, p[:, 1] - 1.6795
        half = 0.0074 * np.clip(1 - dx * dx, 0, 1)
        out = np.where(dy > 0, dy - half, -dy - half * 0.80)
        s, _, _ = skin(p, n)
        k = mix(k, s * 0.92, smooth(0.0, 0.0008, out))
        k = mix(k, (0.045, 0.03, 0.025), smooth(0.0012, 0.0004, np.abs(out)) * np.where(dy > 0, 0.95, 0.35))
        return k, 0.35, 0.0
    return f


def knit(base):
    def f(p, n):
        ang = np.where(np.abs(n[:, 0]) > np.abs(n[:, 2]), p[:, 2], p[:, 0])
        rib = 0.5 + 0.5 * np.cos(ang / 0.011 * 2 * np.pi)
        row = 0.5 + 0.5 * np.cos(p[:, 1] / 0.006 * 2 * np.pi + rib * 2)
        c = np.tile(V(base, float), (len(p), 1)) * (0.68 + 0.28 * rib + 0.14 * row)[:, None]
        return mix(c, (0.20, 0.16, 0.11), smooth(0.58, 0.85, fbm(p, 0.12, 4)) * 0.35), 0.95, 0.0
    return f


def painter(mats, lid, grime=0.45):
    base = {"lip": plain((0.52, 0.29, 0.25), 0.5), "nail": plain((0.68, 0.48, 0.41), 0.4), "socket": plain((0.20, 0.09, 0.07), 0.7),
        "sole": plain((0.10, 0.09, 0.08), 0.9), "leather": plain((0.22, 0.13, 0.07), 0.65), "steel": plain((0.45, 0.45, 0.46), 0.35, 0.9), "dark": plain((0.035, 0.035, 0.04), 0.4)}
    table = {**base, "eye": living_eye(lid), **mats}

    def paint(p, n, m, part):
        col, rough, metal = np.zeros((len(p), 3)), np.zeros(len(p)), np.zeros(len(p))
        for name in set(m):
            at = m == name
            c, r, k = table[name](p[at], n[at])
            col[at], rough[at], metal[at] = c, r, k
        mud = smooth(0.42, 0.0, p[:, 1] + (fbm(p, 0.08, 31) - 0.5) * 0.4) * grime
        dust = smooth(0.62, 0.80, fbm(p, 0.07, 23)) * 0.22 * (p[:, 1] < 1.5)      # llevan días escondidos
        col = mix(col, (0.20, 0.15, 0.10), np.maximum(mud * 0.7, dust))
        return col, rough * (1 - mud) + 0.95 * mud, metal * (1 - mud)
    return paint


# ===================================================================== cuerpo

def hand(f, wr, x, mat):
    """Mano relajada: dedos juntos y algo doblados."""
    c = wr + V((0, -0.052, -0.006))
    f.add(cone(wr, c, 0.022, 0.025, (0.72, 1, 1.25)), mat, 0.015)
    f.add(ball(c - [0, 0.010, 0], (0.016, 0.038, 0.036)), mat, 0.012)
    for i in range(4):
        o = c + V((x * 0.001, -0.038 + abs(i - 1.4) * 0.004, -0.026 + i * 0.0175))
        m = o + V((-x * 0.005, -0.030 + abs(i - 1.3) * 0.003, -0.002))
        e = m + V((-x * 0.013, -0.022 + abs(i - 1.3) * 0.002, -0.001))
        f.add(cone(o, m, 0.0088, 0.0080), mat, 0.005).add(cone(m, e, 0.0080, 0.0066), mat, 0.003)
    o = c + V((-x * 0.004, 0.008, -0.034))
    f.add(cone(o, o + V((-x * 0.010, -0.040, -0.014)), 0.0105, 0.0078), mat, 0.008)


def human(**k):
    old, Z.hand = Z.hand, hand
    joints = dict(J)
    w = k.get("w", 1.0)
    for s, x in (("l", -1), ("r", 1)):       # hombros más recogidos que los de los zombis
        J["arm_" + s] = (x * 0.182 * (0.5 + w / 2), 1.405, 0.0)
        J["forearm_" + s] = (x * 0.210 * (0.5 + w / 2), 1.135, 0.01)
    P = Z.human(**k)
    Z.hand = old
    top = k.get("top", "top")
    for s, x in (("l", -1), ("r", 1)):
        sh = V(J["arm_" + s])
        P["arm_" + s].ops[0] = ("+", ball(sh, 0.053 * k.get("limb", 1.0)), top, 0.03)
        P["torso"].add(cone((x * 0.045, 1.478, 0.010), sh - [x * 0.02, -0.012, 0], 0.030, 0.045), top, 0.03)
    J.update(joints)
    for p in P.values():
        p.bump = folds(0.007)
    P["head"].tris = 2100
    return P


def face(h, jaw=1.0, old=0.0, brow="brow", nose=1.0):
    h.add(ball((0, 1.702, 0.008), (0.075, 0.089, 0.095)), "skin", 0.02)
    h.add(ball((0, 1.606, -0.040), (0.045 * jaw, 0.036, 0.047)), "skin", 0.04)
    h.add(ball((0, 1.581, -0.074), (0.016 * jaw, 0.012, 0.012)), "skin", 0.02)
    h.add(cone((0, 1.47, 0.012), (0, 1.60, 0.010), 0.044 * jaw, 0.043 * jaw), "skin", 0.03)
    for x in (-1, 1):
        h.add(ball((x * 0.040, 1.652, -0.058), (0.017, 0.014, 0.018)), "skin", 0.03)
        h.add(cone((x * 0.014, 1.699, -0.092), (x * 0.048, 1.700, -0.078), 0.0085, 0.0085), "skin", 0.014)
        h.add(ball((x * 0.077, 1.668, 0.012), (0.008, 0.026, 0.016), rot(0, x * 22, 0)), "skin", 0.005)
        h.cut(ball((x * 0.081, 1.670, 0.006), (0.004, 0.014, 0.007)), "skin", 0.004)
    h.add(cone((0, 1.690, -0.094), (0, 1.656, -0.1115), 0.0070, 0.0105 * nose), "skin", 0.012)
    for x in (-1, 1):
        h.add(ball((x * 0.0095 * nose, 1.6525, -0.1050), 0.0066 * nose), "skin", 0.006)
        h.cut(ball((x * 0.0055, 1.6460, -0.1115), 0.0028), "socket", 0.002)
        # párpados: la cuenca se abre y el ojo asoma entre dos pliegues
        h.cut(ball((x * 0.0315, 1.6795, -0.0965), (0.0180, 0.0105, 0.020)), "skin", 0.006)
        h.add(ball((x * 0.0315, 1.6792, -0.0790), 0.0150), "eye", 0.0008)
        h.add(cone((x * 0.0150, 1.7025, -0.1005), (x * 0.0340, 1.7075, -0.0965), 0.0032, 0.0034, (1, 1, 0.8)), brow, 0.002)
        h.add(cone((x * 0.0340, 1.7075, -0.0965), (x * 0.0490, 1.7030, -0.0840), 0.0034, 0.0020, (1, 1, 0.8)), brow, 0.002)
        if old:
            h.cut(cone((x * 0.017, 1.650, -0.104), (x * 0.030, 1.618, -0.092), 0.0020, 0.0020), "skin", 0.006)
    # boca cerrada, con labios
    for y, r in ((1.6215, 0.0044), (1.6135, 0.0052)):
        h.add(cone((-0.016, y - 0.001, -0.0885), (0, y, -0.0945), r * 0.55, r), "lip", 0.004).add(cone((0, y, -0.0945), (0.016, y - 0.001, -0.0885), r, r * 0.55), "lip", 0.004)
    h.cut(cone((-0.021, 1.6165, -0.0900), (0, 1.6178, -0.0995), 0.0011, 0.0013), "socket", 0.002).cut(cone((0, 1.6178, -0.0995), (0.021, 1.6165, -0.0900), 0.0013, 0.0011), "socket", 0.002)


def scalp(h, r=(0.081, 0.094, 0.101), line=1.742, back=1.60, mat="hair"):
    """Casco de pelo: deja libre la cara y baja por la nuca."""
    h.add(clipped(ball((0, 1.708, 0.013), r), ((0, line, -0.050), (0, -0.55, -1)), ((0, back, 0.03), (0, -1, 0)), ((0, 1.690, -0.018), (0, -0.7, -1))), mat, 0.004)


# ===================================================================== los cuatro

def marta():
    P = human(w=0.92, limb=0.93, sleeve=0.85, top="knit", pants="pants", shoes=("boot", "boot"))
    h, b = P["head"], P["torso"]
    face(h, 0.93, nose=0.92)
    scalp(h, line=1.752)
    for x in (-1, 1):      # raya al lado y mechones junto a la cara
        h.add(cone((x * 0.040, 1.775, -0.058), (x * 0.077, 1.690, -0.028), 0.016, 0.009, (1, 1, 1)), "hair", 0.012)
        h.add(cone((x * 0.077, 1.690, -0.028), (x * 0.074, 1.625, -0.030), 0.008, 0.003), "hair", 0.006)
    h.add(ball((0, 1.735, 0.118), (0.026, 0.024, 0.022)), "hair", 0.010).add(ring((0, 1.732, 0.112), 0.018, 0.006, rot(80)), "band", 0.002)
    h.add(cone((0, 1.735, 0.135), (0, 1.660, 0.160), 0.026, 0.031), "hair", 0.010).add(cone((0, 1.660, 0.160), (0.010, 1.545, 0.130), 0.031, 0.010), "hair", 0.010)
    for x in (-1, 1):
        b.add(ball((x * 0.066, 1.275, -0.078), (0.062, 0.062, 0.050)), "knit", 0.05)
    b.add(ring((0, 1.468, 0.004), 0.066, 0.014, rot(-14)), "knit", 0.008)
    b.add(ball((0, 1.045, 0), (0.152, 0.055, 0.118)), "knit", 0.03).add(ring((0, 1.005, 0), 0.138, 0.010, None, (1.0, 0.76)), "cuff", 0.006)
    P["hips"].add(ball((0, 0.955, 0.02), (0.160, 0.095, 0.112)), "pants", 0.04)
    for s, x in (("l", -1), ("r", 1)):
        P["forearm_" + s].add(ring((x * 0.2335, 0.925, -0.011), 0.034, 0.0075), "cuff", 0.004)
        P["shin_" + s].add(cone((x * 0.106, 0.31, 0.004), (x * 0.108, 0.12, 0.012), 0.056, 0.055), "boot", 0.004)
    mats = {"skin": alive((0.72, 0.50, 0.40)), "knit": knit((0.26, 0.40, 0.33)), "cuff": knit((0.21, 0.33, 0.27)), "pants": cloth((0.17, 0.23, 0.35), wear=0.25), "hair": hair((0.24, 0.13, 0.07)), "brow": hair((0.17, 0.09, 0.05)),
        "band": plain((0.50, 0.12, 0.12), 0.8), "boot": plain((0.23, 0.13, 0.07), 0.6)}
    return P, painter(mats, (0.72, 0.50, 0.40)), 1024


def nadia():
    P = human(w=0.88, limb=0.88, sleeve=0.92, top="top", pants="pants", shoes=("shoe", "shoe"))
    h, b = P["head"], P["torso"]
    face(h, 0.90, nose=0.98)
    scalp(h, r=(0.084, 0.095, 0.105), line=1.762, back=1.565)
    # media melena suelta, con la raya en medio
    for x in (-1, 1):
        h.add(cone((x * 0.012, 1.792, -0.050), (x * 0.066, 1.742, -0.052), 0.013, 0.018), "hair", 0.012)
        h.add(cone((x * 0.070, 1.742, -0.044), (x * 0.084, 1.620, -0.012), 0.018, 0.022), "hair", 0.016)
        h.add(cone((x * 0.084, 1.620, -0.012), (x * 0.070, 1.525, -0.018), 0.022, 0.012), "hair", 0.014)
        h.add(cone((x * 0.060, 1.690, 0.070), (x * 0.052, 1.535, 0.066), 0.040, 0.024), "hair", 0.022)
    # sudadera con capucha caída, bolsillo y cordones
    b.add(cone((-0.075, 1.462, 0.060), (0.075, 1.462, 0.060), 0.036, 0.036), "hood", 0.02).add(ball((0, 1.425, 0.098), (0.090, 0.060, 0.040)), "hood", 0.02)
    for x in (-1, 1):
        b.add(cone((x * 0.078, 1.462, 0.050), (x * 0.030, 1.425, -0.092), 0.030, 0.017), "hood", 0.012)
        b.add(cone((x * 0.026, 1.420, -0.110), (x * 0.032, 1.300, -0.134), 0.0035, 0.0035), "cord", 0.001)
        b.add(ball((x * 0.058, 1.285, -0.078), (0.052, 0.054, 0.042)), "top", 0.05)
    b.add(clipped(box((0, 1.125, -0.105), (0.200, 0.110, 0.045), 0.02), ((0.105, 1.18, 0), (1, 0.8, 0)), ((-0.105, 1.18, 0), (-1, 0.8, 0))), "top", 0.006)
    b.add(ball((0, 1.045, 0), (0.150, 0.060, 0.118)), "top", 0.03).add(ring((0, 1.000, 0), 0.134, 0.011, None, (1.0, 0.78)), "cuff", 0.005)
    P["hips"].add(ball((0, 0.955, 0.018), (0.152, 0.090, 0.106)), "pants", 0.04)
    for s, x in (("l", -1), ("r", 1)):
        P["forearm_" + s].add(ring((x * 0.2345, 0.908, -0.013), 0.032, 0.0085), "cuff", 0.004)
        P["shin_" + s].band(box((x * 0.110, 0.045, -0.055), (0.2, 0.012, 0.4)), "white", 0.002)
    mats = {"skin": alive((0.45, 0.28, 0.19), (0.48, 0.20, 0.15)), "top": cloth((0.66, 0.42, 0.11), wear=0.2), "hood": cloth((0.60, 0.38, 0.10), wear=0.2), "cuff": knit((0.52, 0.33, 0.09)), "cord": plain((0.80, 0.76, 0.68), 0.9),
        "pants": cloth((0.10, 0.10, 0.12), wear=0.3), "hair": hair((0.055, 0.040, 0.035)), "brow": hair((0.05, 0.035, 0.03)), "shoe": plain((0.55, 0.16, 0.14), 0.7), "white": plain((0.75, 0.73, 0.68), 0.8)}
    return P, painter(mats, (0.45, 0.28, 0.19)), 1024


def julian():
    P = human(w=0.98, fat=0.022, limb=0.98, sleeve=0.88, top="top", pants="pants", shoes=("shoe", "shoe"))
    h, b = P["head"], P["torso"]
    face(h, 1.0, old=1.0, nose=1.18)
    # canas con entradas y bigote
    h.add(clipped(ball((0, 1.703, 0.016), (0.081, 0.088, 0.100)), ((0, 1.765, -0.040), (0, -0.35, -1)), ((0, 1.615, 0.03), (0, -1, 0)), ((0, 1.690, -0.018), (0, -0.7, -1))), "hair", 0.004)
    for x in (-1, 1):
        h.add(cone((x * 0.004, 1.632, -0.108), (x * 0.030, 1.622, -0.092), 0.0078, 0.0040), "hair", 0.004)
        h.add(cone((x * 0.077, 1.690, -0.018), (x * 0.075, 1.650, -0.016), 0.008, 0.005), "hair", 0.004)
    # camisa y chaleco de punto con botones
    b.add(clipped(ball((0, 1.10, -0.010), (0.172, 0.20, 0.140)), ((0, 1.22, 0), (0, 1, 0))), "vest", 0.02)
    b.add(clipped(ball((0, 1.29, 0.002), (0.176, 0.196, 0.127)), ((0, 1.447, 0), (0, 1, 0))), "vest", 0.02)
    for x in (-1, 1):
        b.cut(cone((x * 0.0, 1.300, -0.150), (x * 0.060, 1.470, -0.105), 0.010, 0.030), "top", 0.004)
        b.add(clipped(cone((x * 0.012, 1.445, -0.066), (x * 0.060, 1.480, -0.020), 0.018, 0.020), ((0, 1.500, 0), (0, 1, 0))), "collar", 0.004)
    for i in range(4):
        b.add(ball((0.004, 1.265 - i * 0.055, -0.139 - (0.007 if i > 1 else 0)), (0.006, 0.006, 0.004)), "button", 0.001)
    b.add(ring((0, 1.000, -0.004), 0.150, 0.011, None, (1.05, 0.86)), "vest", 0.005)
    for s, x in (("l", -1), ("r", 1)):
        P["forearm_" + s].add(ring((x * 0.2340, 0.917, -0.012), 0.033, 0.0060), "collar", 0.003)
    mats = {"skin": alive((0.70, 0.50, 0.41), (0.62, 0.32, 0.27)), "top": plaid((0.62, 0.62, 0.58), (0.36, 0.45, 0.55), (0.24, 0.32, 0.45)), "collar": plaid((0.62, 0.62, 0.58), (0.36, 0.45, 0.55), (0.24, 0.32, 0.45)), "vest": knit((0.40, 0.23, 0.15)),
        "button": plain((0.10, 0.06, 0.04), 0.4), "pants": cloth((0.30, 0.26, 0.20), wear=0.25), "hair": hair((0.66, 0.65, 0.63)), "brow": hair((0.55, 0.54, 0.52)), "shoe": plain((0.15, 0.09, 0.055), 0.45)}
    return P, painter(mats, (0.70, 0.50, 0.41)), 1024


def tomas():
    P = human(w=1.06, limb=1.03, sleeve=0.32, top="top", pants="pants", shoes=("boot", "boot"))
    h, b = P["head"], P["torso"]
    face(h, 1.08, nose=1.05)
    # barba corta y gorra
    h.add(clipped(ball((0, 1.600, -0.038), (0.054, 0.046, 0.058)), ((0, 1.632, -0.03), (0, 1, 0.55)), ((0, 1.6, 0.010), (0, 0, 1))), "beard", 0.006)
    for x in (-1, 1):
        h.add(cone((x * 0.070, 1.660, -0.020), (x * 0.054, 1.610, -0.038), 0.009, 0.014), "beard", 0.008)
        h.add(cone((x * 0.003, 1.6315, -0.1035), (x * 0.026, 1.6200, -0.0910), 0.0050, 0.0042), "beard", 0.003)
    h.add(clipped(ball((0, 1.700, 0.014), (0.080, 0.085, 0.098)), ((0, 1.72, -0.02), (0, -0.2, -1)), ((0, 1.625, 0), (0, -1, 0))), "beard", 0.004)
    h.add(clipped(ball((0, 1.722, 0.008), (0.087, 0.088, 0.105)), ((0, 1.728, 0), (0, -1, 0.12))), "cap", 0.003)
    h.add(clipped(ball((0, 1.722, -0.088), (0.076, 0.024, 0.086), rot(-9)), ((0, 1.7215, -0.088), (0, -1, 0.16)), ((0, 0, -0.080), (0, 0, 1))), "cap", 0.004)
    h.add(ball((0, 1.808, 0.008), (0.007, 0.005, 0.007)), "cap", 0.001).band(box((0, 1.762, -0.10), (0.056, 0.034, 0.06), 0.004), "patch", 0.002)
    # camisa abierta de cuadros sobre camiseta
    b.add(clipped(ball((0, 1.10, -0.002), (0.166, 0.215, 0.128)), ((0, 1.24, 0), (0, 1, 0))), "top", 0.02)
    b.cut(cone((0, 1.43, -0.150), (0, 1.00, -0.158), 0.052, 0.050, (0.72, 1, 1)), "under", 0.004)
    for x in (-1, 1):
        b.add(cone((x * 0.052, 1.452, -0.066), (x * 0.052, 1.345, -0.124), 0.014, 0.010), "top", 0.004)
        b.add(clipped(cone((x * 0.030, 1.450, -0.060), (x * 0.072, 1.478, 0.010), 0.020, 0.020), ((0, 1.503, 0), (0, 1, 0))), "top", 0.004)
    b.add(ring((0, 1.462, 0.0), 0.060, 0.008, rot(-18)), "under", 0.004)
    P["hips"].band(box((0, 1.012, 0), (0.5, 0.032, 0.5)), "leather", 0.006).add(box((0, 1.012, -0.122), (0.042, 0.032, 0.012), 0.004), "steel", 0.001)
    for s, x in (("l", -1), ("r", 1)):
        P["forearm_" + s].add(cone((x * 0.2275, 1.075, 0.002), (x * 0.2290, 1.050, -0.001), 0.052, 0.050), "top", 0.004)
        P["leg_" + s].add(box((x * 0.172, 0.68, 0.0), (0.030, 0.13, 0.11), 0.012), "pants", 0.006)
    mats = {"skin": alive((0.64, 0.43, 0.32)), "top": plaid((0.17, 0.26, 0.40), (0.07, 0.10, 0.17), (0.62, 0.60, 0.55)), "under": cloth((0.62, 0.61, 0.58), wear=0.25), "pants": cloth((0.31, 0.29, 0.20), wear=0.3), "beard": hair((0.14, 0.085, 0.05)),
        "brow": hair((0.12, 0.07, 0.04)), "cap": cloth((0.42, 0.12, 0.09), wear=0.3), "patch": cloth((0.74, 0.70, 0.60), wear=0.2), "boot": plain((0.28, 0.18, 0.10), 0.7)}
    return P, painter(mats, (0.64, 0.43, 0.32)), 1024


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ["marta", "nadia", "julian", "tomas"]:
        P, paint, size = globals()[name]()
        path = os.path.join(OUT, name)
        n = bake(list(P.values()), paint, size, path + ".glb", path + "_color.png", scale={"marta": 0.96, "nadia": 0.93, "julian": 0.97, "tomas": 1.03}[name])
        print(name, "triángulos:", n, "partes:", len(P), flush=True)
