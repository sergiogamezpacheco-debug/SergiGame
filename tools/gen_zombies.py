"""Modelos de los enemigos del modo Zombis (assets/models/zombies/).

    python3 tools/gen_zombies.py [normal acorazado perro panzer quimico granjero explosivo]     (ver sdf_sculpt.py)

Cada uno tiene su propia escultura y su propia textura. Un .glb por enemigo, con un nodo por parte del cuerpo colocado
en su articulación (los mueve Zombie por código y se pueden desmembrar). Miran hacia -Z, con los pies en y = 0.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf_sculpt import (Part, bake, ball, box, clipped, cone, disc, fbm, mix, noise, ring, rot, shell, smooth)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "zombies")
V = np.array
BLOOD, DRY = (0.22, 0.018, 0.02), (0.11, 0.025, 0.02)


# ===================================================================== materiales: f(P, N) -> color, rugosidad, metal

def skin(base, vein=(0.28, 0.30, 0.36), sore=(0.40, 0.13, 0.12)):
    def f(p, n):
        c = mix(base, V(base) * 0.72, fbm(p, 0.05, 1))
        v = np.abs(fbm(p, 0.045, 5) - 0.5)
        c = mix(c, vein, smooth(0.035, 0.0, v) * 0.55)
        c = mix(c, sore, smooth(0.62, 0.76, fbm(p, 0.06, 9)) * 0.85)
        return c * (0.9 + 0.2 * noise(p, 0.006, 3))[:, None], 0.62, 0.0
    return f


def cloth(base, weave=0.0016, dirt=(0.17, 0.13, 0.09), wear=0.5):
    def f(p, n):
        c = np.tile(V(base, float), (len(p), 1)) * (0.86 + 0.28 * noise(p, weave, 2))[:, None]
        c = mix(c, dirt, smooth(0.45, 0.8, fbm(p, 0.11, 4)) * wear)
        c = mix(c, V(base) * 1.35 + 0.04, smooth(0.70, 0.86, fbm(p * [1, 0.4, 1], 0.03, 6)) * 0.35)
        return c, 0.95, 0.0
    return f


def plaid(a, b, c0):
    def f(p, n):
        ang = np.where(np.abs(n[:, 0]) > np.abs(n[:, 2]), p[:, 2], p[:, 0])
        s = lambda x, w, o=0.0: smooth(0.42, 0.5, np.abs(((x + o) / w) % 1.0 - 0.5) * 1.0)
        u, v = s(ang, 0.07), s(p[:, 1], 0.07)
        band = lambda x: (((x / 0.07) % 1.0) < 0.45).astype(float)
        c = mix(a, b, (band(ang) + band(p[:, 1])) * 0.5)
        c = mix(c, c0, np.maximum(u, v) * 0.7)
        c = mix(c, (0.17, 0.13, 0.09), smooth(0.45, 0.8, fbm(p, 0.1, 4)) * 0.55)
        return c * (0.86 + 0.28 * noise(p, 0.002, 2))[:, None], 0.95, 0.0
    return f


def paint_metal(base, bare=(0.42, 0.42, 0.43), rust=(0.26, 0.12, 0.05), chip=0.72, rusty=0.6):
    def f(p, n):
        w = fbm(p, 0.03, 8, 4)
        c = np.tile(V(base, float), (len(p), 1)) * (0.8 + 0.35 * fbm(p, 0.09, 3))[:, None]
        bared = smooth(chip, chip + 0.05, w)
        c = mix(c, bare, bared)
        r = smooth(rusty, rusty + 0.14, fbm(p, 0.06, 13)) * 0.8
        c = mix(c, rust, r)
        c = mix(c, V(base) * 0.45, smooth(0.016, 0.0, np.abs(fbm(p * [1, 0.25, 1], 0.02, 21) - 0.5)) * 0.4)
        return c, 0.5 + 0.35 * r - 0.12 * bared, np.clip(0.45 + 0.55 * bared - r * 0.6, 0, 1)
    return f


def plain(c, rough=0.8, metal=0.0, vary=0.3):
    def f(p, n):
        return np.tile(V(c, float), (len(p), 1)) * (1 - vary / 2 + vary * fbm(p, 0.02, 2))[:, None], rough, metal
    return f


def flesh(p, n):
    c = mix((0.36, 0.035, 0.035), (0.15, 0.01, 0.015), fbm(p, 0.018, 3))
    return mix(c, (0.55, 0.20, 0.15), smooth(0.66, 0.8, fbm(p * [1, 0.3, 1], 0.012, 7)) * 0.7), 0.4, 0.0


def eye(c=(0.60, 0.57, 0.44), iris=(0.40, 0.43, 0.38)):
    def f(p, n):
        front = -n[:, 2]
        k = mix(c, (0.30, 0.09, 0.07), smooth(0.95, 0.70, front) * 0.75)
        k = mix(k, iris, smooth(0.925, 0.945, front))
        return mix(k, (0.12, 0.12, 0.11), smooth(0.982, 0.988, front) * 0.8), 0.25, 0.0
    return f


def teeth(p, n):
    gap = np.abs(((np.arctan2(p[:, 0], -(p[:, 2] + 0.045)) / 0.24) % 1.0) - 0.5)
    c = mix((0.66, 0.58, 0.38), (0.36, 0.25, 0.12), fbm(p, 0.012, 4))
    return mix(c, (0.10, 0.02, 0.02), smooth(0.40, 0.49, gap)), 0.45, 0.0


def hair(c):
    def f(p, n):
        s = noise(p * [1, 0.12, 1], 0.004, 5)
        return np.tile(V(c, float), (len(p), 1)) * (0.45 + 0.95 * s)[:, None], 0.9, 0.0
    return f


def straw(p, n):
    a = np.arctan2(p[:, 0], p[:, 2])
    r = np.hypot(p[:, 0], p[:, 2])
    s = 0.5 + 0.5 * np.sin(r * 700) * np.sign(np.sin(a * 60))
    c = mix((0.50, 0.38, 0.18), (0.30, 0.21, 0.09), 0.55 * s + 0.45 * fbm(p, 0.05, 3))
    return c, 0.95, 0.0


COMMON = {"flesh": flesh, "bone": plain((0.70, 0.62, 0.46), 0.6, 0, 0.5), "socket": plain((0.16, 0.05, 0.05), 0.7), "mouth": plain((0.10, 0.01, 0.015), 0.35),
    "teeth": teeth, "eye": eye(), "rubber": plain((0.045, 0.045, 0.05), 0.7), "leather": plain((0.16, 0.10, 0.06), 0.75), "sole": plain((0.05, 0.045, 0.04), 0.9),
    "steel": plain((0.40, 0.40, 0.41), 0.38, 0.95, 0.5), "dark": plain((0.03, 0.03, 0.035), 0.6), "nail": plain((0.12, 0.10, 0.07), 0.6)}


def painter(mats, stains=(), grime=0.6):
    """stains: (centro, radio, fuerza) de sangre seca, además de la suciedad de abajo."""
    table = {**COMMON, **mats}

    def paint(p, n, m, part):
        col, rough, metal = np.zeros((len(p), 3)), np.zeros(len(p)), np.zeros(len(p))
        for name in set(m):
            at = m == name
            c, r, k = table[name](p[at], n[at])
            col[at], rough[at], metal[at] = c, r, k
        skipb = np.isin(m, ["eye"])
        wet = np.zeros(len(p))
        for c, r, s in stains:
            d = np.linalg.norm((p - V(c)) * [1, 0.62, 1], axis=1) / r
            wet = np.maximum(wet, smooth(1.15, 0.55, d + (fbm(p, r * 0.3, 17) - 0.5) * 2.6) * s)
        wet = np.maximum(wet, smooth(0.79, 0.84, fbm(p, 0.035, 23, 2)) * 0.7)
        wet[skipb] = 0
        col = mix(col, mix(DRY, BLOOD, fbm(p, 0.02, 30)), wet * 0.88)
        rough = rough * (1 - wet) + 0.42 * wet
        metal = metal * (1 - wet)
        mud = smooth(0.55, 0.0, p[:, 1] + (fbm(p, 0.08, 31) - 0.5) * 0.5) * grime
        col = mix(col, (0.12, 0.09, 0.06), mud * 0.8)
        return col, rough * (1 - mud) + 0.95 * mud, metal * (1 - mud)
    return paint


CLOTH = {"top", "pants", "under", "suit", "straps", "coat"}


def folds(amount=0.009, soft=CLOTH):
    def f(p, m):
        a = np.zeros(len(p))
        c = np.isin(m, list(soft))
        if c.any():
            q = p[c]
            a[c] = (fbm(q * [1.0, 0.55, 1.0], 0.055, 40, 2) - 0.5) * 2 * amount + (0.5 - np.abs(fbm(q * [0.8, 1.6, 0.8], 0.07, 44, 2) - 0.5) * 6).clip(0) * amount * 0.7
        s = np.isin(m, ["skin", "flesh"])
        if s.any():
            a[s] = (fbm(p[s], 0.02, 41, 2) - 0.5) * 0.0035
        return a
    return f


# ===================================================================== cuerpo humano

J = {"hips": (0, 0.96, 0), "torso": (0, 1.04, 0), "head": (0, 1.49, 0.01)}
for _s, _x in (("l", -1), ("r", 1)):
    J["arm_" + _s] = (_x * 0.195, 1.42, 0.0)
    J["forearm_" + _s] = (_x * 0.225, 1.14, 0.01)
    J["leg_" + _s] = (_x * 0.095, 0.93, 0)
    J["shin_" + _s] = (_x * 0.105, 0.50, -0.005)


def human(w=1.0, tris=1.0, sleeve=1.0, fat=0.0, top="top", pants="pants", shoes=("boot", "boot"), hands="skin", limb=1.0):
    """Cuerpo base. w = ancho del tronco, sleeve = hasta dónde llega la manga del antebrazo (0..1)."""
    t = lambda n: int(n * tris)
    P = {"hips": Part("hips", J["hips"], t(360)), "torso": Part("torso", J["torso"], t(1000), "hips"), "head": Part("head", J["head"], t(1500), "torso", 0.004)}
    P["head"].density = 2.6
    h = P["hips"]
    h.add(ball((0, 0.985, 0), (0.158 * w + fat * 0.5, 0.10, 0.112 + fat * 0.5)), pants, 0.03)
    for x in (-1, 1):
        h.add(cone((x * 0.075 * w, 0.95, 0.0), (x * 0.095, 0.87, 0), 0.088, 0.080), pants, 0.03)
    b = P["torso"]
    b.add(ball((0, 1.10, -fat * 0.35), (0.140 * w + fat * 0.7, 0.15, 0.100 + fat)), top, 0.04)
    b.add(ball((0, 1.29, 0.0), (0.168 * w, 0.19, 0.118)), top, 0.05)
    b.add(cone((-0.150 * w, 1.425, 0.005), (0.150 * w, 1.425, 0.005), 0.062, 0.062), top, 0.05)
    b.add(cone((0, 1.40, 0.012), (0, 1.52, 0.012), 0.066, 0.052), "skin", 0.02)
    for i, s in enumerate("lr"):
        x = -1 if s == "l" else 1
        a = P["arm_" + s] = Part("arm_" + s, J["arm_" + s], t(260), "torso")
        sh, el, wr = V(J["arm_" + s]), V(J["forearm_" + s]), V((x * 0.235, 0.89, -0.015))
        a.add(ball(sh, 0.064 * limb), top, 0.03).add(cone(sh, el, 0.056 * limb, 0.045 * limb), top, 0.03)
        f = P["forearm_" + s] = Part("forearm_" + s, el, t(640), "arm_" + s, 0.0045)
        f.density = 1.3
        f.add(cone(el, wr, 0.040, 0.026), "skin", 0.02)
        if sleeve > 0.02:
            f.add(cone(el, el + (wr - el) * sleeve, 0.047 * limb, 0.042 * limb), top, 0.004)
        hand(f, wr, x, hands)
        l = P["leg_" + s] = Part("leg_" + s, J["leg_" + s], t(340), "hips")
        hip, kn, an = V(J["leg_" + s]), V(J["shin_" + s]), V((x * 0.108, 0.09, 0.012))
        l.add(cone(hip - [0, 0.02, 0], kn, 0.086 * limb, 0.060 * limb), pants, 0.03).add(ball(kn, 0.060 * limb), pants, 0.03)
        c = P["shin_" + s] = Part("shin_" + s, kn, t(620), "leg_" + s, 0.005)
        c.add(cone(kn, an + [0, 0.05, 0], 0.057 * limb, 0.047 * limb), pants, 0.02).add(ball(kn - [0, 0.12, -0.02], (0.055 * limb, 0.10, 0.055 * limb)), pants, 0.03)
        foot(c, an, x, shoes[i])
    for p in P.values():
        p.bump = folds()
    return P


def hand(f, wr, x, mat):
    c = wr + V((0, -0.055, -0.006))
    f.add(cone(wr, c, 0.024, 0.026, (0.72, 1, 1.25)), mat, 0.015)
    f.add(ball(c - [0, 0.012, 0], (0.018, 0.040, 0.038)), mat, 0.012)
    for i in range(4):       # dedos en garra
        o = c + V((x * 0.002, -0.040 + abs(i - 1.4) * 0.004, -0.030 + i * 0.020))
        m = o + V((-x * 0.012, -0.036 + abs(i - 1.3) * 0.004, -0.004))
        e = m + V((-x * 0.026, -0.020, -0.006))
        f.add(cone(o, m, 0.0095, 0.0085), mat, 0.006).add(cone(m, e, 0.0085, 0.006), mat, 0.003)
        if mat == "skin":
            f.add(cone(e, e + V((-x * 0.008, -0.010, 0)), 0.0055, 0.002), "nail", 0.001)
    o = c + V((-x * 0.006, 0.006, -0.036))
    f.add(cone(o, o + V((-x * 0.018, -0.034, -0.020)), 0.011, 0.0075), mat, 0.008)


def foot(c, an, x, kind):
    y = an[1]
    if kind == "bare":
        c.add(cone(an + [0, 0.06, 0], an, 0.034, 0.032), "skin", 0.02).add(cone((an[0], 0.040, 0.030), (an[0] + x * 0.012, 0.028, -0.135), 0.036, 0.026, (1.15, 0.9, 1)), "skin", 0.03)
        for i in range(5):
            c.add(cone((an[0] + x * (-0.018 + i * 0.013), 0.018, -0.15), (an[0] + x * (-0.018 + i * 0.013), 0.012, -0.178 + i * 0.007), 0.0095, 0.008), "skin", 0.004)
        return
    c.add(cone((an[0], y + (0.12 if kind == "boot" else 0.02), 0.012), (an[0], y - 0.02, 0.014), 0.054, 0.050), kind, 0.01)
    c.add(cone((an[0], 0.052, 0.020), (an[0] + x * 0.012, 0.040, -0.150), 0.050, 0.043, (0.98, 0.95, 1)), kind, 0.03)
    c.add(clipped(box((an[0] + x * 0.006, 0.013, -0.062), (0.106, 0.028, 0.275), 0.013), ((0, 0.0, 0), (0, -1, 0))), "sole", 0.002)


def face(h, mouth=1.0, nose=True, ears=True):
    h.add(ball((0, 1.700, 0.006), (0.076, 0.088, 0.096)), "skin", 0.02)
    h.add(ball((0, 1.602, -0.042), (0.047, 0.036, 0.048)), "skin", 0.035)
    h.add(cone((0, 1.47, 0.012), (0, 1.60, 0.010), 0.053, 0.050), "skin", 0.03)
    for x in (-1, 1):
        h.add(cone((x * 0.052, 1.660, -0.045), (x * 0.034, 1.650, -0.080), 0.016, 0.013), "skin", 0.014)
        h.add(cone((x * 0.012, 1.695, -0.096), (x * 0.050, 1.694, -0.079), 0.0100, 0.0115), "skin", 0.012)
        if ears:
            h.add(ball((x * 0.079, 1.665, 0.012), (0.009, 0.027, 0.017), rot(0, x * 20, 0)), "skin", 0.006)
    if nose:
        h.add(cone((0, 1.692, -0.092), (0, 1.655, -0.112), 0.0075, 0.0125), "skin", 0.012)
        for x in (-1, 1):
            h.cut(ball((x * 0.006, 1.645, -0.116), 0.0045), "socket", 0.003)
    else:
        h.cut(cone((0, 1.68, -0.103), (0, 1.652, -0.105), 0.006, 0.013), "flesh", 0.004)
    for x in (-1, 1):
        h.cut(ball((x * 0.031, 1.679, -0.096), (0.020, 0.0108, 0.022)), "socket", 0.007)
        h.add(ball((x * 0.031, 1.679, -0.0765), 0.0145), "eye", 0.0015)
        h.cut(ball((x * 0.066, 1.622, -0.066), (0.016, 0.022, 0.026)), "skin", 0.022)
    h.cut(ball((0, 1.612, -0.098), (0.029, 0.0165 * mouth, 0.038)), "mouth", 0.007)
    h.add(clipped(ring((0, 1.612 + 0.0125 * mouth, -0.062), 0.0235, 0.0060, None, (1, 1)), ((0, 0, -0.058), (0, 0, 1))), "teeth", 0.0015)
    h.add(clipped(ring((0, 1.612 - 0.0125 * mouth, -0.060), 0.0225, 0.0058, None, (1, 1)), ((0, 0, -0.056), (0, 0, 1))), "teeth", 0.0015)


def ribs_open(b, c, r):
    """Costado abierto: carne, y las costillas asomando."""
    c = V(c)
    b.cut(ball(c, r), "flesh", 0.008)
    for i in range(4):
        y = c[1] + (i - 1.5) * r[1] * 0.42
        b.add(clipped(ring((0, y, 0.0), 0.128, 0.0085, rot(12, 0, 0), (1.05, 0.72)), (c - [np.sign(c[0]) * r[0] * 0.95, 0, 0], (-np.sign(c[0]), 0, 0)), (c + [0, 0, r[2] * 0.9], (0, 0, 1))), "bone", 0.003)


def bite(p, c, r, bone=None):
    p.cut(ball(c, r), "flesh", 0.006)
    if bone:
        p.add(cone(bone[0], bone[1], 0.0125, 0.0125), "bone", 0.002)


# ===================================================================== los seis

def normal():
    P = human(sleeve=0.0, shoes=("shoe", "bare"), top="top")
    h = P["head"]
    face(h, 1.25)
    h.add(clipped(ball((0, 1.708, 0.012), (0.081, 0.090, 0.097)), ((0, 1.735, -0.055), (0, -0.35, -1)), ((0, 1.68, 0), (0, -1, -0.45))), "hair", 0.003)
    bite(h, (0.062, 1.742, -0.035), (0.026, 0.030, 0.034))
    b = P["torso"]
    ribs_open(b, (-0.115, 1.215, -0.075), (0.085, 0.085, 0.075))
    b.cut(ball((0.05, 1.445, -0.10), (0.05, 0.05, 0.05)), "skin", 0.004)
    bite(P["forearm_r"], (0.262, 1.03, -0.01), (0.030, 0.055, 0.032), ((0.232, 1.10, 0.0), (0.236, 0.94, -0.008)))
    for s, x in (("l", -1), ("r", 1)):       # mangas cortas rotas
        P["arm_" + s].add(cone(J["arm_" + s], (x * 0.215, 1.27, 0.005), 0.068, 0.064), "top", 0.003)
        P["arm_" + s].ops[1] = ("+", cone(J["arm_" + s], J["forearm_" + s], 0.048, 0.041), "skin", 0.02)
    P["shin_r"].cut(ball((0.105, 0.33, -0.06), (0.05, 0.07, 0.035)), "flesh", 0.004)
    mats = {"skin": skin((0.47, 0.50, 0.40)), "top": cloth((0.44, 0.47, 0.49)), "pants": cloth((0.15, 0.19, 0.28)), "hair": hair((0.13, 0.09, 0.06)), "shoe": plain((0.13, 0.08, 0.05), 0.6)}
    return P, painter(mats, [((-0.10, 1.2, -0.1), 0.16, 1.0), ((0, 1.57, -0.09), 0.075, 1.0), ((0, 1.42, -0.12), 0.10, 0.9), ((0.24, 0.92, 0), 0.10, 0.8), ((-0.24, 0.82, 0), 0.07, 0.9), ((0.06, 1.75, -0.04), 0.05, 0.9)]), 1024, False


def granjero():
    P = human(w=1.12, fat=0.035, sleeve=0.30, shoes=("wader", "wader"))
    h = P["head"]
    face(h, 1.05, nose=False)
    # barba gris y sombrero de paja roto
    h.add(clipped(ball((0, 1.592, -0.030), (0.064, 0.066, 0.066)), ((0, 1.640, 0), (0, 1, 0.35)), ((0, 1.6, 0.012), (0, 0, 1))), "beard", 0.006)
    h.cut(ball((0, 1.612, -0.104), (0.027, 0.014, 0.030)), "mouth", 0.005)
    h.add(clipped(ring((0, 1.624, -0.067), 0.0235, 0.0060), ((0, 0, -0.060), (0, 0, 1))), "teeth", 0.0015)
    tilt = rot(-7, 0, 5)
    h.add(disc((0.004, 1.752, 0.012), 0.185, 0.016, 0.006, tilt), "straw", 0.004)
    h.add(disc((0.006, 1.800, 0.016), 0.094, 0.10, 0.026, tilt, 0.078), "straw", 0.010)
    h.add(ring((0.004, 1.768, 0.013), 0.092, 0.010, tilt), "band", 0.002)
    h.cut(ball((-0.155, 1.765, -0.095), (0.055, 0.05, 0.065)), "straw", 0.004)
    b = P["torso"]
    # peto y tirantes del mono vaquero
    b.add(clipped(ball((0, 1.10, -0.012), (0.196, 0.20, 0.145)), ((0, 1.155, 0), (0, 1, 0))), "pants", 0.004)
    b.add(clipped(ball((0, 1.21, -0.008), (0.180, 0.24, 0.140)), ((0, 1.315, 0), (0, 1, 0)), ((0, 0, -0.04), (0, 0, 1)), ((0.105, 0, 0), (1, 0, 0)), ((-0.105, 0, 0), (-1, 0, 0))), "pants", 0.004)
    b.add(box((0, 1.235, -0.143), (0.10, 0.085, 0.012), 0.006, rot(9)), "pants", 0.002)
    for x in (-1, 1):
        near = -0.5 if x < 0 else 0.0      # al derecho le falta la mitad de delante
        b.band(box((x * 0.086, 1.38, (near + 0.5) / 2), (0.036, 0.22, 0.5 - near), 0.004), "straps", 0.007)
        b.band(box((x * 0.060, 1.19, 0.25), (0.036, 0.26, 0.5), 0.004, rot(0, 0, -x * 14)), "straps", 0.007)
        b.add(disc((x * 0.082, 1.298, -0.138), 0.012, 0.010, 0.002, rot(90)), "steel", 0.001)
    b.add(cone((-0.05, 1.485, 0.0), (0.05, 1.485, 0.0), 0.066, 0.066, (1, 0.5, 1)), "top", 0.006)
    P["hips"].band(box((0, 1.02, 0), (0.5, 0.035, 0.5)), "pants", 0.006)
    bite(b, (0.150, 1.40, -0.075), (0.05, 0.055, 0.045))
    bite(P["forearm_l"], (-0.262, 1.00, -0.012), (0.026, 0.05, 0.030))
    P["leg_l"].cut(ball((-0.10, 0.60, -0.075), (0.045, 0.06, 0.035)), "skin", 0.004)
    P["leg_r"].add(box((0.105, 0.62, -0.068), (0.085, 0.095, 0.012), 0.005, rot(-3, 8)), "patch", 0.002)
    for s, x in (("l", -1), ("r", 1)):
        P["shin_" + s].add(cone((x * 0.106, 0.40, 0.008), (x * 0.108, 0.10, 0.012), 0.066, 0.055), "wader", 0.004)
        P["shin_" + s].add(ring((x * 0.106, 0.405, 0.008), 0.064, 0.008), "wader", 0.003)
    mats = {"skin": skin((0.50, 0.44, 0.35)), "top": plaid((0.42, 0.09, 0.07), (0.16, 0.05, 0.05), (0.60, 0.52, 0.42)), "pants": cloth((0.20, 0.27, 0.37)), "straps": cloth((0.17, 0.23, 0.32)),
        "patch": cloth((0.42, 0.33, 0.20)), "beard": hair((0.52, 0.49, 0.44)), "straw": straw, "band": plain((0.20, 0.07, 0.05), 0.9), "wader": plain((0.13, 0.15, 0.09), 0.55)}
    return P, painter(mats, [((0.13, 1.40, -0.09), 0.13, 1.0), ((0, 1.57, -0.09), 0.07, 0.9), ((0.02, 1.2, -0.15), 0.12, 0.7), ((-0.25, 0.95, 0), 0.10, 0.9), ((0.24, 0.80, 0), 0.07, 0.9)], 0.9), 1024, False


def acorazado():
    """Antidisturbios infectado: chaleco de placas, casco y protecciones; brazos, muslos y cara al aire."""
    P = human(w=1.12, limb=1.08, tris=1.1, sleeve=0.85)
    h = P["head"]
    face(h, 1.15, ears=False)
    helm = clipped(ball((0, 1.712, 0.016), (0.108, 0.112, 0.124)), ((0, 1.722, -0.075), (0, -1, -0.55)), ((0, 1.622, 0), (0, -1, -0.10)))
    h.add(helm, "shell", 0.003)
    h.add(clipped(ring((0, 1.722, 0.010), 0.110, 0.0085, rot(-10), (1, 1.13)), ((0, 0, 0.02), (0, 0, 1))), "rubber", 0.003)
    for x in (-1, 1):
        h.add(cone((x * 0.098, 1.66, 0.0), (x * 0.050, 1.572, -0.045), 0.0085, 0.0085), "leather", 0.002)
        h.add(disc((x * 0.110, 1.722, -0.012), 0.018, 0.016, 0.004, rot(0, 0, 90)), "steel", 0.002)
    h.add(cone((-0.03, 1.565, -0.062), (0.03, 1.565, -0.062), 0.012, 0.012), "leather", 0.003)
    # visera partida, levantada sobre la frente
    h.add(clipped(shell(ball((0, 1.735, -0.010), (0.128, 0.118, 0.142)), 0.007), ((0, 1.765, 0), (0, -1, 0)), ((0, 1.838, 0), (0, 1, 0.1)), ((0, 0, -0.045), (0, 0, 1)), ((0.055, 1.80, 0), (1, 0.8, 0))), "visor", 0.001)
    b = P["torso"]
    front = clipped(ball((0, 1.275, 0.0), (0.222, 0.245, 0.178)), ((0, 1.442, 0), (0, 1, 0)), ((0, 1.165, 0), (0, -1, 0)), ((0.165, 0, 0), (1, 0, 0)), ((-0.165, 0, 0), (-1, 0, 0)))
    b.add(front, "plate", 0.004)
    for i in range(3):       # lamas del vientre
        b.add(clipped(ball((0, 1.115 - i * 0.050, 0), (0.200 - i * 0.006, 0.075, 0.162 - i * 0.004)), ((0, 1.148 - i * 0.050, 0), (0, 1, 0)), ((0, 1.092 - i * 0.050, 0), (0, -1, 0))), "plate", 0.002)
    b.add(clipped(ring((0, 1.470, 0.006), 0.090, 0.030, rot(8), (1.05, 0.95)), ((0, 1.51, 0), (0, 1, 0))), "vest", 0.006)
    b.add(clipped(ball((0, 1.27, 0.0), (0.205, 0.225, 0.165)), ((0, 1.46, 0), (0, 1, 0)), ((0, 1.10, 0), (0, -1, 0))), "vest", 0.004)
    b.band(box((0, 1.365, -0.16), (0.19, 0.042, 0.14)), "label", 0.003)
    b.band(box((0, 1.350, 0.16), (0.23, 0.055, 0.14)), "label", 0.003)
    for x, y in ((-0.085, 1.215), (0.0, 1.215), (0.085, 1.215)):
        b.add(box((x, y, -0.178), (0.068, 0.095, 0.036), 0.010, rot(2, -x * 90)), "vest", 0.002)
        b.add(box((x, y + 0.036, -0.186), (0.070, 0.030, 0.034), 0.008, rot(2, -x * 90)), "vest", 0.001)
    P["hips"].band(box((0, 1.005, 0), (0.5, 0.05, 0.5)), "leather", 0.012)
    P["hips"].add(box((0.165, 0.95, -0.02), (0.045, 0.12, 0.085), 0.014), "leather", 0.004).add(box((-0.155, 0.965, -0.05), (0.05, 0.075, 0.06), 0.012), "vest", 0.004)
    for s, x in (("l", -1), ("r", 1)):
        a = P["arm_" + s]
        a.add(clipped(ball((x * 0.212, 1.420, 0), (0.086, 0.088, 0.088)), ((0, 1.385, 0), (-x * 0.2, -1, 0))), "plate", 0.003)
        a.add(clipped(ball((x * 0.222, 1.365, 0), (0.078, 0.080, 0.080)), ((0, 1.322, 0), (-x * 0.2, -1, 0)), ((x * 0.18, 0, 0), (-x, 0, 0))), "plate", 0.003)
        c = P["shin_" + s]
        c.add(clipped(ball((x * 0.106, 0.32, -0.012), (0.074, 0.23, 0.082)), ((0, 0.455, 0), (0, 1, 0)), ((0, 0.150, 0), (0, -1, 0)), ((0, 0, 0.012), (0, 0, 1))), "plate", 0.003)
        c.add(clipped(ball((x * 0.105, 0.50, -0.022), (0.066, 0.066, 0.066)), ((0, 0, -0.01), (0, 0, 1))), "plate", 0.003)
        for y in (0.22, 0.38):
            c.add(ring((x * 0.106, y, 0.004), 0.058, 0.009), "leather", 0.002)
    P["leg_r"].cut(ball((0.13, 0.75, -0.075), (0.05, 0.07, 0.035)), "flesh", 0.004)
    P["forearm_l"].cut(ball((-0.258, 1.01, -0.03), (0.026, 0.05, 0.030)), "flesh", 0.004)
    mats = {"skin": skin((0.44, 0.47, 0.42)), "top": cloth((0.075, 0.095, 0.15), wear=0.35), "pants": cloth((0.075, 0.095, 0.15), wear=0.5), "vest": cloth((0.06, 0.065, 0.075), 0.003, wear=0.4),
        "plate": paint_metal((0.085, 0.10, 0.13), (0.34, 0.35, 0.37), chip=0.70, rusty=0.72), "shell": paint_metal((0.07, 0.085, 0.12), chip=0.70, rusty=0.75), "visor": plain((0.22, 0.27, 0.30), 0.15, 0.3, 0.5),
        "label": plain((0.62, 0.62, 0.58), 0.8, 0, 0.7), "boot": plain((0.05, 0.05, 0.055), 0.6)}
    return P, painter(mats, [((0, 1.57, -0.09), 0.08, 1.0), ((0.05, 1.33, -0.17), 0.12, 0.85), ((0.13, 0.75, -0.07), 0.10, 0.9), ((-0.25, 0.92, 0), 0.10, 0.9), ((0.24, 0.80, 0), 0.07, 0.9)], 0.5), 1024, True


def panzer():
    """Infantería pesada infectada: abrigo militar, coraza remachada y un exoesqueleto de pistones que mueve la armadura."""
    P = human(w=1.22, limb=1.18, tris=1.35, sleeve=0.9)
    h = P["head"]
    face(h, 1.1, ears=False)
    # casco de acero cerrado con la visera rota: se le ve media cara
    dome = clipped(ball((0, 1.705, 0.018), (0.122, 0.130, 0.134)), ((0, 1.600, 0), (0, -1, 0)))
    h.add(clipped(shell(dome, 0.030), ((0, 1.565, 0), (0, -1, 0))), "iron", 0.003)
    h.cut(box((0.0, 1.677, -0.150), (0.160, 0.062, 0.14), 0.012), "iron", 0.003)
    h.cut(ball((0.040, 1.622, -0.165), (0.070, 0.062, 0.085)), "iron", 0.004)
    h.add(box((-0.052, 1.612, -0.118), (0.070, 0.070, 0.030), 0.008, rot(0, 26)), "iron", 0.004)
    for y in (1.595, 1.612, 1.629):
        h.cut(box((-0.058, y, -0.138), (0.045, 0.006, 0.03), 0.002, rot(0, 26)), "dark", 0.001)
    h.add(clipped(ball((0, 1.735, 0.010), (0.150, 0.052, 0.170)), ((0, 1.722, 0), (0, -1, 0)), ((0, 1.752, 0), (0, 1, 0))), "iron", 0.004)
    h.add(box((0, 1.815, 0.010), (0.022, 0.060, 0.200), 0.009), "iron", 0.004)
    for x in (-1, 1):
        h.add(disc((x * 0.134, 1.680, 0.012), 0.036, 0.034, 0.008, rot(0, 0, 90)), "iron", 0.003).add(disc((x * 0.150, 1.680, 0.012), 0.018, 0.014, 0.003, rot(0, 0, 90)), "steel", 0.001)
    b = P["torso"]
    b.tris = 2700
    b.add(clipped(ball((0, 1.270, -0.006), (0.262, 0.270, 0.212)), ((0, 1.470, 0), (0, 1, 0)), ((0, 1.105, 0), (0, -1, 0))), "iron", 0.006)
    b.add(clipped(ball((0, 1.300, -0.018), (0.222, 0.200, 0.226)), ((0, 1.430, 0), (0, 1, 0)), ((0, 1.180, 0), (0, -1, 0)), ((0, 0, -0.05), (0, 0, 1))), "iron", 0.003)
    b.add(ring((0, 1.482, 0.006), 0.150, 0.034, rot(9), (1.05, 0.95)), "iron", 0.008)
    b.add(box((0, 1.300, -0.228), (0.030, 0.230, 0.030), 0.008, rot(2)), "steel", 0.003)
    for x in (-1, 1):
        for y in (1.215, 1.300, 1.385):
            b.add(ball((x * 0.170, y, -0.165), 0.011), "steel", 0.002)
    # mochila con el motor, dos escapes y manguitos
    b.add(box((0, 1.310, 0.235), (0.300, 0.330, 0.130), 0.030), "motor", 0.006)
    for i in range(4):
        b.add(box((0, 1.215 + i * 0.052, 0.302), (0.220, 0.022, 0.030), 0.006), "steel", 0.002)
    for x in (-1, 1):
        b.add(cone((x * 0.115, 1.40, 0.250), (x * 0.125, 1.640, 0.285), 0.028, 0.026), "pipe", 0.004)
        b.cut(cone((x * 0.125, 1.640, 0.285), (x * 0.126, 1.70, 0.290), 0.018, 0.018), "dark", 0.002)
        pts = [(x * 0.150, 1.20, 0.20), (x * 0.235, 1.15, 0.10), (x * 0.222, 1.20, -0.06), (x * 0.150, 1.23, -0.185)]
        for q, r in zip(pts, pts[1:]):
            b.add(cone(q, r, 0.014, 0.014), "rubber", 0.004)
    g = P["hips"]
    g.band(box((0, 1.00, 0), (0.6, 0.09, 0.6)), "iron", 0.026)
    g.add(box((0, 0.895, -0.150), (0.150, 0.180, 0.022), 0.009, rot(-6)), "iron", 0.004)
    for x in (-1, 1):
        g.add(clipped(shell(cone((x * 0.09, 0.98, 0), (x * 0.115, 0.80, 0), 0.130, 0.150), 0.018), ((0, 0.795, 0), (0, -1, 0)), ((x * 0.03, 0, 0), (-x, 0, 0)), ((0, 0.99, 0), (0, 1, 0))), "coat", 0.004)
    for s, x in (("l", -1), ("r", 1)):
        a, f, l, c = P["arm_" + s], P["forearm_" + s], P["leg_" + s], P["shin_" + s]
        a.add(clipped(ball((x * 0.245, 1.440, 0), (0.142, 0.125, 0.145)), ((0, 1.385, 0), (-x * 0.25, -1, 0))), "iron", 0.004)
        a.add(clipped(ball((x * 0.250, 1.375, 0), (0.118, 0.105, 0.122)), ((0, 1.318, 0), (-x * 0.25, -1, 0)), ((x * 0.18, 0, 0), (-x, 0, 0))), "iron", 0.004)
        for z in (-0.07, 0.07):
            a.add(ball((x * 0.315, 1.475, z), 0.013), "steel", 0.002)
        a.add(cone((x * 0.290, 1.33, 0.062), (x * 0.285, 1.16, 0.060), 0.018, 0.012), "steel", 0.002)
        # guanteletes: el derecho, una maza hidráulica; el izquierdo, deja la mano podrida al aire
        el, wr = V(J["forearm_" + s]), V((x * 0.235, 0.89, -0.015))
        big = 1.0 if x > 0 else 0.86
        f.add(cone(el - [0, 0.045, 0], wr + [0, 0.045, 0], 0.076 * big, 0.092 * big), "iron", 0.004)
        f.add(ring(tuple(wr + [0, 0.050, 0]), 0.086 * big, 0.014, None), "steel", 0.003)
        f.add(cone(el + [x * 0.080, -0.01, 0.04], wr + [x * 0.098, 0.07, 0.04], 0.017, 0.013), "steel", 0.002)
        if x > 0:
            f.add(box((0.232, 0.800, -0.018), (0.125, 0.135, 0.160), 0.026), "iron", 0.004)
            for i in range(4):
                f.add(box((0.226, 0.738, -0.078 + i * 0.040), (0.120, 0.052, 0.032), 0.010), "steel", 0.002)
        l.add(clipped(ball((x * 0.112, 0.74, -0.018), (0.112, 0.17, 0.112)), ((0, 0.86, 0), (0, 1, 0)), ((0, 0.62, 0), (0, -1, 0)), ((0, 0, 0.02), (0, 0, 1))), "iron", 0.004)
        l.add(cone((x * 0.205, 0.86, 0.02), (x * 0.190, 0.56, 0.01), 0.020, 0.014), "steel", 0.002)
        l.add(disc((x * 0.170, 0.50, -0.004), 0.040, 0.050, 0.008, rot(0, 0, 90)), "steel", 0.003)
        c.add(cone((x * 0.106, 0.42, -0.004), (x * 0.108, 0.13, 0.008), 0.092, 0.104), "iron", 0.006)
        c.add(clipped(ball((x * 0.105, 0.50, -0.030), (0.090, 0.090, 0.090)), ((0, 0, -0.01), (0, 0, 1))), "iron", 0.004)
        c.add(cone((x * 0.200, 0.44, 0.012), (x * 0.198, 0.14, 0.016), 0.018, 0.012), "steel", 0.002)
        c.add(clipped(cone((x * 0.110, 0.060, 0.030), (x * 0.118, 0.050, -0.165), 0.084, 0.072), ((0, 0.0, 0), (0, -1, 0))), "iron", 0.006)
        for y in (0.20, 0.36):
            for dx in (-0.055, 0.055):
                c.add(ball((x * 0.107 + dx, y, -0.080), 0.009), "steel", 0.002)
    mats = {"skin": skin((0.45, 0.46, 0.38)), "top": cloth((0.24, 0.25, 0.20)), "pants": cloth((0.20, 0.21, 0.17)), "coat": cloth((0.24, 0.25, 0.20)), "iron": paint_metal((0.25, 0.265, 0.245), (0.47, 0.47, 0.46), chip=0.68, rusty=0.56),
        "motor": paint_metal((0.16, 0.165, 0.15), chip=0.7, rusty=0.5), "pipe": paint_metal((0.20, 0.15, 0.11), (0.4, 0.3, 0.22), chip=0.62, rusty=0.42), "boot": plain((0.06, 0.05, 0.045), 0.7)}
    return P, painter(mats, [((0.03, 1.60, -0.11), 0.07, 1.0), ((0.06, 1.38, -0.20), 0.13, 0.7), ((0.23, 0.78, 0), 0.13, 1.0), ((-0.24, 0.80, 0), 0.09, 0.9)], 0.6), 1024, True


def quimico():
    """Traje de protección química: capucha, máscara con dos visores y filtro, botella a la espalda y el traje rajado."""
    P = human(w=1.14, fat=0.012, limb=1.26, sleeve=0.80, top="suit", pants="suit", shoes=("gum", "gum"), hands="glove")
    h = P["head"]
    h.add(ball((0, 1.695, 0.012), (0.106, 0.112, 0.122)), "suit", 0.03)
    h.add(cone((0, 1.49, 0.012), (0, 1.62, 0.008), 0.094, 0.090), "suit", 0.04)
    h.add(clipped(ball((0, 1.662, -0.030), (0.084, 0.098, 0.100)), ((0, 0, -0.045), (0, 0, 1))), "rubber", 0.006)
    for x in (-1, 1):
        t = rot(80, 0, 0) @ np.eye(3)
        t = rot(0, x * 24, 0) @ rot(84)
        h.add(disc((x * 0.040, 1.690, -0.116), 0.036, 0.030, 0.006, t), "rim", 0.003)
        h.add(ball((x * 0.0445, 1.690, -0.127), (0.028, 0.028, 0.008), rot(0, x * 24, 0)), "lens", 0.001)
        h.add(cone((x * 0.070, 1.70, -0.075), (x * 0.112, 1.715, 0.02), 0.008, 0.008, (1, 1.6, 1)), "rubber", 0.003)
    h.add(cone((0, 1.632, -0.110), (0, 1.612, -0.150), 0.034, 0.030), "rubber", 0.006)
    h.add(disc((0, 1.603, -0.172), 0.040, 0.050, 0.007, rot(68)), "can", 0.002)
    h.add(disc((0, 1.594, -0.196), 0.030, 0.010, 0.003, rot(68)), "steel", 0.001)
    # capucha rota: asoma la sien podrida
    h.cut(ball((0.092, 1.735, -0.030), (0.034, 0.042, 0.044)), "skin", 0.003)
    b = P["torso"]
    b.add(cone((-0.035, 1.49, 0.01), (0.035, 1.49, 0.01), 0.098, 0.098, (1, 0.6, 1)), "suit", 0.03)
    b.add(cone((-0.17, 1.44, 0), (0.17, 1.44, 0), 0.074, 0.074), "suit", 0.05)
    b.band(box((0, 1.27, -0.2), (0.030, 0.50, 0.3)), "tape", 0.007)          # cremallera tapada
    b.add(disc((0, 1.285, 0.185), 0.072, 0.340, 0.034), "bottle", 0.004)
    b.add(cone((0, 1.45, 0.185), (0, 1.505, 0.185), 0.022, 0.020), "steel", 0.003).add(disc((0, 1.512, 0.185), 0.030, 0.016, 0.004), "valve", 0.001)
    b.add(box((0, 1.285, 0.128), (0.150, 0.300, 0.030), 0.010), "rubber", 0.004)
    for y in (1.19, 1.37):
        b.add(ring((0, y, 0.185), 0.074, 0.008), "rubber", 0.002)
    for x in (-1, 1):
        b.band(box((x * 0.098, 1.36, 0), (0.034, 0.44, 0.6), 0.004, rot(0, 0, x * 5)), "rubber", 0.011)
        b.add(box((x * 0.100, 1.33, -0.136), (0.044, 0.030, 0.014), 0.004), "steel", 0.002)
    b.band(box((0, 1.165, 0), (0.6, 0.034, 0.6)), "rubber", 0.010)
    b.cut(ball((-0.10, 1.13, -0.115), (0.065, 0.050, 0.045), rot(0, 0, 25)), "flesh", 0.003)
    b.cut(ball((0.13, 1.33, -0.10), (0.028, 0.065, 0.045), rot(0, 0, -15)), "skin", 0.003)
    b.band(box((-0.10, 1.235, -0.15), (0.17, 0.034, 0.2), 0.004, rot(0, 0, 18)), "tape", 0.004)
    P["hips"].band(box((0, 1.005, 0), (0.5, 0.045, 0.5)), "rubber", 0.012)
    P["hips"].add(box((-0.165, 0.955, -0.045), (0.06, 0.095, 0.08), 0.012), "can", 0.003)
    for s, x in (("l", -1), ("r", 1)):
        f, c = P["forearm_" + s], P["shin_" + s]
        f.add(cone((x * 0.232, 0.985, -0.006), (x * 0.235, 0.89, -0.015), 0.048, 0.034), "glove", 0.004).add(ring((x * 0.231, 0.990, -0.006), 0.049, 0.009), "tape", 0.002)
        c.add(cone((x * 0.106, 0.33, 0.006), (x * 0.108, 0.10, 0.012), 0.070, 0.060), "gum", 0.004).add(ring((x * 0.106, 0.335, 0.006), 0.070, 0.010), "tape", 0.002)
    P["leg_l"].cut(ball((-0.12, 0.70, -0.09), (0.045, 0.065, 0.040), rot(0, 0, 20)), "skin", 0.003)
    P["arm_r"].band(box((0.21, 1.27, 0), (0.3, 0.036, 0.3), 0.004, rot(0, 0, 9)), "tape", 0.004)
    s0 = cloth((0.47, 0.40, 0.13), 0.004, (0.17, 0.14, 0.07), 0.9)
    mats = {"skin": skin((0.40, 0.47, 0.33)), "suit": s0, "glove": plain((0.07, 0.10, 0.08), 0.5), "gum": plain((0.07, 0.085, 0.07), 0.5), "rim": plain((0.09, 0.09, 0.09), 0.5, 0.2), "lens": plain((0.10, 0.14, 0.10), 0.12, 0.0, 0.9),
        "can": plain((0.24, 0.28, 0.20), 0.6, 0.2, 0.5), "bottle": plain((0.42, 0.12, 0.08), 0.5, 0.2, 0.6), "valve": plain((0.45, 0.36, 0.12), 0.4, 0.4), "tape": plain((0.30, 0.31, 0.30), 0.7, 0, 0.6)}
    return P, painter(mats, [((-0.10, 1.12, -0.12), 0.12, 0.9), ((0.13, 1.33, -0.1), 0.08, 0.8), ((0.09, 1.735, -0.03), 0.05, 0.7), ((-0.12, 0.70, -0.08), 0.08, 0.8), ((0.24, 0.80, 0), 0.07, 0.8)], 0.9), 1024, False


def perro():
    """Pastor alemán infectado: costillas al aire, lomo pelado y la mandíbula suelta para morder. Cruz a 0,66 m."""
    P = {}
    b = P["body"] = Part("body", (0, 0.58, 0.05), 1500, "", 0.006)
    b.add(ball((0, 0.560, -0.150), (0.098, 0.140, 0.180)), "fur", 0.05)
    b.add(ball((0, 0.590, 0.080), (0.080, 0.092, 0.190)), "fur", 0.07)
    b.add(ball((0, 0.595, 0.270), (0.088, 0.105, 0.120)), "fur", 0.06)
    b.add(cone((0, 0.655, -0.20), (0, 0.655, 0.30), 0.040, 0.040), "fur", 0.04)
    b.add(cone((0, 0.62, -0.25), (0, 0.72, -0.36), 0.082, 0.070), "fur", 0.05)
    for i in range(6):       # vértebras marcadas
        b.add(ball((0, 0.700 - abs(i - 2) * 0.002, -0.06 + i * 0.058), (0.013, 0.012, 0.016)), "fur", 0.010)
    b.cut(ball((-0.10, 0.555, -0.03), (0.055, 0.080, 0.125)), "flesh", 0.008)
    for i in range(5):
        b.add(clipped(ring((0, 0.565, -0.115 + i * 0.044), 0.086, 0.0072, rot(82), (0.98, 1.32)), ((-0.03, 0, 0), (1, 0, 0)), ((0, 0.645, 0), (0, 1, 0)), ((0, 0.475, 0), (0, -1, 0))), "bone", 0.003)
    bite(b, (0.085, 0.64, 0.25), (0.035, 0.05, 0.06))
    h = P["head"] = Part("head", (0, 0.735, -0.365), 1300, "body", 0.004)
    h.density = 2.0
    h.add(cone((0, 0.70, -0.33), (0, 0.775, -0.42), 0.072, 0.062), "fur", 0.03)
    h.add(ball((0, 0.800, -0.445), (0.062, 0.058, 0.072)), "fur", 0.03)
    h.add(cone((0, 0.792, -0.49), (0, 0.774, -0.615), 0.038, 0.025, (1, 0.85, 1)), "fur", 0.03)
    h.add(ball((0, 0.785, -0.640), (0.015, 0.012, 0.012)), "nose", 0.004)
    for x in (-1, 1):
        e = cone((x * 0.038, 0.845, -0.425), (x * 0.052, 0.925, -0.410), 0.026, 0.006, (1, 1, 0.45))
        h.add(e, "fur", 0.010)
        h.cut(ball((x * 0.043, 0.880, -0.432), (0.012, 0.030, 0.010)), "inner", 0.004)
        h.cut(ball((x * 0.035, 0.814, -0.500), (0.013, 0.011, 0.013)), "socket", 0.005)
        h.add(ball((x * 0.032, 0.813, -0.494), 0.0125), "eye", 0.0015)
        h.cut(cone((x * 0.034, 0.763, -0.50), (x * 0.022, 0.765, -0.610), 0.010, 0.008), "flesh", 0.004)     # belfos recogidos
        h.add(cone((x * 0.017, 0.757, -0.605), (x * 0.018, 0.728, -0.609), 0.0065, 0.0015), "teeth_d", 0.001)
        for i in range(5):
            z = -0.585 + i * 0.019
            h.add(cone((x * (0.021 + i * 0.0018), 0.757, z), (x * (0.021 + i * 0.0018), 0.742, z), 0.0055, 0.002), "teeth_d", 0.001)
    h.cut(ball((-0.05, 0.835, -0.455), (0.018, 0.020, 0.028)), "bone", 0.004)
    j = P["jaw"] = Part("jaw", (0, 0.752, -0.465), 420, "head", 0.004)
    j.density = 1.6
    j.add(cone((0, 0.735, -0.47), (0, 0.733, -0.590), 0.026, 0.017, (1.15, 0.62, 1)), "fur", 0.01)
    j.add(cone((0, 0.744, -0.49), (0, 0.746, -0.600), 0.016, 0.011, (1.2, 0.4, 1)), "tongue", 0.003)
    for x in (-1, 1):
        j.add(cone((x * 0.014, 0.738, -0.592), (x * 0.015, 0.765, -0.597), 0.0055, 0.0015), "teeth_d", 0.001)
        for i in range(4):
            j.add(cone((x * (0.019 + i * 0.002), 0.740, -0.572 + i * 0.021), (x * (0.019 + i * 0.002), 0.756, -0.572 + i * 0.021), 0.005, 0.002), "teeth_d", 0.001)
    t = P["tail"] = Part("tail", (0, 0.655, 0.365), 220, "body")
    pts = [(0, 0.655, 0.355), (0, 0.60, 0.45), (0, 0.50, 0.51), (0.01, 0.40, 0.535)]
    for q, r, ra, rb in zip(pts, pts[1:], (0.030, 0.034, 0.030), (0.034, 0.030, 0.012)):
        t.add(cone(q, r, ra, rb), "fur", 0.02)
    for s, x in (("l", -1), ("r", 1)):
        a = P["leg_f" + s] = Part("leg_f" + s, (x * 0.085, 0.545, -0.205), 260, "body")
        a.add(ball((x * 0.085, 0.545, -0.205), (0.044, 0.080, 0.062)), "fur", 0.02).add(cone((x * 0.088, 0.50, -0.195), (x * 0.090, 0.330, -0.165), 0.042, 0.027), "fur", 0.02)
        f = P["shin_f" + s] = Part("shin_f" + s, (x * 0.090, 0.330, -0.165), 420, "leg_f" + s, 0.0045)
        f.add(cone((x * 0.090, 0.330, -0.165), (x * 0.090, 0.085, -0.185), 0.028, 0.019), "fur", 0.01)
        paw(f, x * 0.090, -0.185)
        a = P["leg_b" + s] = Part("leg_b" + s, (x * 0.080, 0.570, 0.270), 320, "body")
        a.add(ball((x * 0.080, 0.530, 0.275), (0.050, 0.110, 0.088)), "fur", 0.03).add(cone((x * 0.085, 0.47, 0.265), (x * 0.090, 0.355, 0.235), 0.052, 0.033), "fur", 0.02)
        f = P["shin_b" + s] = Part("shin_b" + s, (x * 0.090, 0.355, 0.235), 480, "leg_b" + s, 0.0045)
        f.add(cone((x * 0.090, 0.355, 0.235), (x * 0.090, 0.200, 0.345), 0.033, 0.021), "fur", 0.01).add(cone((x * 0.090, 0.200, 0.345), (x * 0.090, 0.070, 0.315), 0.021, 0.018), "fur", 0.01)
        paw(f, x * 0.090, 0.300)
    bite(P["shin_fr"], (0.110, 0.24, -0.175), (0.020, 0.05, 0.03), ((0.094, 0.30, -0.168), (0.094, 0.17, -0.178)))
    for p in P.values():
        p.bump = lambda q, m: np.where(np.isin(m, ["fur"]), (noise(q * [1, 1, 0.45], 0.012, 50) - 0.5) * 0.006, 0.0)

    def fur(p, n):
        back = smooth(0.60, 0.69, p[:, 1] + (fbm(p, 0.05, 3) - 0.5) * 0.12) * smooth(-0.42, -0.30, p[:, 2])
        c = mix((0.28, 0.20, 0.125), (0.055, 0.045, 0.040), back)
        muzzle = smooth(-0.50, -0.56, p[:, 2])
        c = mix(c, (0.07, 0.05, 0.045), muzzle * 0.8)
        c = c * (0.72 + 0.5 * noise(p * [1, 1, 0.22], 0.005, 6))[:, None]
        mange = smooth(0.60, 0.68, fbm(p, 0.085, 19))        # calvas
        return mix(c, mix((0.42, 0.29, 0.25), (0.30, 0.13, 0.12), fbm(p, 0.02, 8)), mange * 0.92), 0.9, 0.0
    mats = {"fur": fur, "nose": plain((0.03, 0.025, 0.025), 0.35), "inner": plain((0.28, 0.13, 0.11), 0.8), "tongue": plain((0.36, 0.08, 0.09), 0.35), "teeth_d": plain((0.72, 0.65, 0.46), 0.4, 0, 0.5),
        "eye": eye((0.50, 0.42, 0.24), (0.46, 0.42, 0.26)), "skin": plain((0.40, 0.28, 0.24), 0.7)}
    return P, painter(mats, [((-0.10, 0.55, -0.03), 0.17, 0.8), ((0, 0.75, -0.60), 0.075, 0.95), ((0, 0.62, -0.34), 0.09, 0.7), ((0.09, 0.64, 0.25), 0.10, 0.9)], 0.35), 1024, False


def hivis(p, n):
    """Chaleco reflectante: naranja con dos bandas grises."""
    c = np.tile(V((0.86, 0.26, 0.03)), (len(p), 1)) * (0.86 + 0.28 * noise(p, 0.002, 2))[:, None]
    band = np.maximum(smooth(0.021, 0.017, np.abs(p[:, 1] - 1.36)), smooth(0.021, 0.017, np.abs(p[:, 1] - 1.05)))
    c = mix(c, (0.72, 0.74, 0.70), band)
    return mix(c, (0.17, 0.12, 0.08), smooth(0.50, 0.85, fbm(p, 0.10, 4)) * 0.6), 0.9 - 0.4 * band, 0.0


def explosivo():
    """Obrero de cantera infectado: casco amarillo, chaleco reflectante y cartuchos atados al pecho con cinta y cables."""
    P = human(w=1.04, sleeve=0.75, tris=1.12)
    h = P["head"]
    face(h, 1.2, ears=True)
    tilt = rot(-6, 0, -4)
    h.add(clipped(ball((0, 1.722, 0.010), (0.101, 0.102, 0.116), tilt), ((0, 1.722, 0), (0, -1, -0.08))), "shell", 0.003)
    h.add(clipped(disc((0, 1.722, -0.055), 0.112, 0.012, 0.004, tilt), ((0, 0, -0.045), (0, 0, 1))), "shell", 0.005)
    h.add(cone((0, 1.822, -0.055), (0, 1.822, 0.075), 0.012, 0.012), "shell", 0.010)
    h.cut(ball((0.075, 1.80, -0.055), (0.034, 0.026, 0.030)), "shell", 0.004)
    for x in (-1, 1):
        h.add(cone((x * 0.090, 1.715, 0.0), (x * 0.046, 1.575, -0.045), 0.006, 0.006), "leather", 0.002)
    b = P["torso"]
    b.add(clipped(ball((0, 1.24, 0.0), (0.194, 0.27, 0.150)), ((0, 1.455, 0), (0, 1, 0)), ((0, 1.005, 0), (0, -1, 0))), "vest", 0.006)
    # cartuchos alrededor del cuerpo, en haces
    for ring_y, n0 in ((1.215, 11),):
        for i in range(n0):
            a = np.radians(-100 + 200 * i / (n0 - 1))
            x, z = np.sin(a) * 0.200, -np.cos(a) * 0.166
            y = ring_y + (i % 3 - 1) * 0.006
            b.add(cone((x, y - 0.088, z), (x * 0.985, y + 0.088, z * 0.985), 0.0205, 0.0205), "stick", 0.0015)
            b.add(cone((x * 0.985, y + 0.088, z * 0.985), (x * 0.96, y + 0.108, z * 0.95), 0.0065, 0.004), "wire", 0.001)
    for y in (1.165, 1.262):     # cinta americana
        b.add(clipped(ring((0, y, 0.0), 0.216, 0.0085, None, (1.0, 0.86)), ((0, 0, 0.10), (0, 0, 1))), "tape", 0.004)
    # caja del detonador, con su piloto
    b.add(box((0, 1.222, -0.200), (0.092, 0.072, 0.034), 0.006), "dark", 0.002)
    b.add(ball((0.024, 1.236, -0.219), 0.0105), "lamp", 0.001)
    b.add(box((-0.017, 1.236, -0.218), (0.036, 0.020, 0.006), 0.002), "screen", 0.001)
    for x0, x1, m in ((-0.03, -0.13, "wire_r"), (0.0, 0.06, "wire_y"), (0.035, 0.145, "wire_r")):
        b.add(cone((x0, 1.256, -0.198), ((x0 + x1) / 2, 1.345, -0.186), 0.0048, 0.0048), m, 0.001)
        b.add(cone(((x0 + x1) / 2, 1.345, -0.186), (x1, 1.318, -0.150), 0.0048, 0.0048), m, 0.001)
    # correas cruzadas a la espalda y mochila con el resto
    b.add(box((0, 1.27, 0.165), (0.20, 0.24, 0.085), 0.022), "bag", 0.004)
    for x in (-0.06, -0.02, 0.02, 0.06):
        b.add(cone((x, 1.33, 0.165), (x, 1.435, 0.170), 0.0195, 0.0195), "stick", 0.0015)
    for x in (-1, 1):
        b.add(clipped(ring((x * 0.098, 1.335, 0.0), 0.128, 0.0095, rot(0, 0, 90), (1.0, 1.0)), ((0, 1.36, 0), (0, -1, 0))), "bag", 0.003)
    P["hips"].band(box((0, 1.000, 0), (0.5, 0.045, 0.5)), "leather", 0.010)
    P["hips"].add(box((0.150, 0.955, -0.03), (0.045, 0.10, 0.075), 0.012), "leather", 0.004)
    bite(P["forearm_r"], (0.262, 1.00, -0.01), (0.026, 0.05, 0.030))
    P["leg_l"].cut(ball((-0.13, 0.72, -0.070), (0.045, 0.06, 0.035)), "flesh", 0.004)
    mats = {"skin": skin((0.50, 0.47, 0.38)), "top": cloth((0.30, 0.31, 0.33)), "pants": cloth((0.17, 0.18, 0.22)), "vest": hivis, "shell": plain((0.86, 0.60, 0.05), 0.45, 0, 0.45),
        "stick": plain((0.70, 0.055, 0.035), 0.65, 0, 0.3), "wire": plain((0.80, 0.74, 0.60), 0.7), "wire_r": plain((0.62, 0.05, 0.04), 0.5), "wire_y": plain((0.80, 0.62, 0.06), 0.5),
        "tape": plain((0.45, 0.46, 0.47), 0.4, 0, 0.35), "lamp": plain((1.0, 0.10, 0.05), 0.3), "screen": plain((0.35, 0.05, 0.03), 0.3), "bag": cloth((0.22, 0.24, 0.15)), "boot": plain((0.20, 0.13, 0.07), 0.7)}
    return P, painter(mats, [((0, 1.57, -0.09), 0.07, 1.0), ((0.05, 1.43, -0.10), 0.08, 0.7), ((0.25, 0.95, 0), 0.10, 0.9), ((-0.13, 0.72, -0.07), 0.09, 0.9), ((-0.24, 0.82, 0), 0.07, 0.8)], 0.7), 1024, False


def paw(f, x, z):
    f.add(ball((x, 0.040, z - 0.022), (0.029, 0.026, 0.040)), "fur", 0.015)
    for i in range(4):
        dx = (i - 1.5) * 0.0145
        f.add(ball((x + dx, 0.020, z - 0.054 + abs(i - 1.5) * 0.007), (0.0098, 0.015, 0.018)), "fur", 0.005)
        f.add(cone((x + dx, 0.018, z - 0.068 + abs(i - 1.5) * 0.007), (x + dx, 0.007, z - 0.082 + abs(i - 1.5) * 0.007), 0.0048, 0.0018), "nail", 0.001)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ["normal", "acorazado", "perro", "panzer", "quimico", "granjero", "explosivo"]:
        P, paint, size, orm = globals()[name]()
        path = os.path.join(OUT, name)
        n = bake(list(P.values()), paint, size, path + ".glb", path + "_color.png", path + "_orm.png" if orm else None, scale=1.14 if name == "panzer" else 1.0)
        print(name, "triángulos:", n, "partes:", len(P), flush=True)
