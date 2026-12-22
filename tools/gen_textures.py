#!/usr/bin/env python3
"""Genera las texturas de región de los niveles (assets/textures/*.png).

Cada PNG es una tira vertical de 8 capas de 512x512 que Godot importa como Texture2DArray
(una sola textura por región: todos los materiales del nivel la comparten).
  RGB = color    A = altura (relieve, juntas y grietas luminosas en el sombreador)
Todas las capas se repiten sin costura. Uso:  python3 tools/gen_textures.py
"""
import os
import numpy as np
from PIL import Image

S = 512
Y, X = np.mgrid[0:S, 0:S].astype(np.float32) / S
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(fx, fy, seed, octaves=4):
    """Ruido de valor periódico (fx, fy = celdas por repetición)."""
    out = np.zeros((S, S), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        r = np.random.default_rng(seed * 97 + o)
        gx, gy = fx * 2 ** o, fy * 2 ** o
        g = r.random((gy, gx), dtype=np.float32)
        u, v = X * gx, Y * gy
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        f, h = u - i, v - j
        f, h = f * f * (3 - 2 * f), h * h * (3 - 2 * h)
        a, b = g[j % gy, i % gx], g[j % gy, (i + 1) % gx]
        c, d = g[(j + 1) % gy, i % gx], g[(j + 1) % gy, (i + 1) % gx]
        out += amp * ((a * (1 - f) + b * f) * (1 - h) + (c * (1 - f) + d * f) * h)
        tot += amp
        amp *= 0.5
    return out / tot


def voronoi(nx, ny, seed, jitter=0.8, warp=0.0):
    """Piedras irregulares periódicas: (celda, distancia al borde, dx, dy al centro)."""
    r = np.random.default_rng(seed)
    px, py = X.copy(), Y.copy()
    if warp:
        px += (noise(5, 5, seed + 1) - 0.5) * warp
        py += (noise(5, 5, seed + 2) - 0.5) * warp
    pts = []
    for j in range(ny):
        for i in range(nx):
            off = 0.5 if j % 2 else 0.0
            pts.append(((i + 0.5 + off + (r.random() - 0.5) * jitter) / nx, (j + 0.5 + (r.random() - 0.5) * jitter) / ny))
    asp = nx / ny
    d1 = np.full((S, S), 9.0, np.float32)
    d2 = d1.copy()
    cid = np.zeros((S, S), int)
    dx = np.zeros((S, S), np.float32)
    dy = dx.copy()
    for k, (cx, cy) in enumerate(pts):
        ex = (px - cx + 0.5) % 1.0 - 0.5
        ey = ((py - cy + 0.5) % 1.0 - 0.5) / asp
        d = np.hypot(ex, ey)
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d))
        cid = np.where(near, k, cid)
        dx, dy = np.where(near, ex, dx), np.where(near, ey, dy)
        d1 = np.where(near, d, d1)
    return cid, (d2 - d1) * nx, dx * nx, dy * nx


def lum(col, k):
    return np.asarray(col, np.float32)[None, None, :] * k[..., None]


def mix(a, b, t):
    return a * (1 - t[..., None]) + np.asarray(b, np.float32) * t[..., None]


def light(h, k=1.0):
    """Luz horneada muy suave desde arriba a la izquierda, a partir de la altura."""
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    return np.clip(1.0 + (gx + gy) * k, 0.55, 1.5)


def stones(nx, ny, seed, base, joint, jw=0.09, warp=0.02, facet=0.35, var=0.35, moss=None):
    """Piedras facetadas de estilo low-poly: cada una con su plano y su tono."""
    cid, e, dx, dy = voronoi(nx, ny, seed, 0.75, warp)
    r = np.random.default_rng(seed + 9)
    n = nx * ny
    tone = (1 - var / 2 + var * r.random(n)).astype(np.float32)[cid]
    tilt = (r.random((n, 2)) - 0.5).astype(np.float32)
    plane = (tilt[cid, 0] * dx + tilt[cid, 1] * dy) * facet * 2
    edge = smooth(jw * 0.4, jw, e)
    chamfer = smooth(jw, jw * 3.2, e)
    grain = noise(24, 24, seed + 3, 3)
    h = edge * (0.45 + 0.25 * chamfer + plane * 0.5 + 0.12 * (grain - 0.5))
    k = tone * (0.82 + 0.18 * chamfer) * (0.88 + 0.24 * grain) * (1 + plane * 0.6)
    col = lum(base, k)
    hue = r.random(n).astype(np.float32)[cid]
    col = col * (1 + (hue[..., None] - 0.5) * np.array([0.12, 0.02, -0.12], np.float32))
    col = mix(col, joint, 1 - edge)
    if moss is not None:
        m = smooth(0.52, 0.66, noise(4, 4, seed + 5) + (1 - chamfer) * 0.16) * (0.5 + 0.5 * grain)
        col = mix(col, moss, m)
    col *= light(h, 1.6)[..., None]
    return col, h


# ------------------------------------------------------------------ Japón

def plaster():
    n, g = noise(4, 4, 11, 5), noise(40, 40, 12, 3)
    streak = noise(26, 3, 13, 3)
    col = lum([0.70, 0.64, 0.54], 0.84 + 0.2 * n + 0.08 * g)
    col *= (1 - 0.22 * smooth(0.55, 0.8, streak))[..., None]
    crack = smooth(0.012, 0.0, np.abs(noise(3, 3, 14, 5) - 0.5)) * smooth(0.45, 0.6, noise(3, 3, 15, 2))
    clay = smooth(0.655, 0.68, noise(4, 4, 16, 5))
    straw = noise(8, 60, 17, 2)
    col = mix(col, lum([0.36, 0.23, 0.14], 0.8 + 0.4 * straw), clay)
    h = 0.62 + 0.08 * g - 0.3 * clay - 0.35 * crack
    col *= (1 - 0.55 * crack)[..., None] * light(h, 1.5)[..., None]
    return col, h


def planks(base=(0.34, 0.215, 0.125), seed=21, n=8):
    r = np.random.default_rng(seed)
    u = X * n
    i = np.floor(u).astype(int) % n
    f = u - np.floor(u)
    tone = (0.75 + 0.5 * r.random(n)).astype(np.float32)[i]
    shift = r.random(n).astype(np.float32)[i]
    # juntas a distinta altura en cada tabla
    v = (Y + shift) % 1.0
    cut = smooth(0.006, 0.002, np.minimum(v, 1 - v))
    gap = smooth(0.05, 0.02, np.minimum(f, 1 - f))
    grain = noise(72, 3, seed + 1, 3)
    rings = 0.5 + 0.5 * np.sin((noise(16, 2, seed + 2, 3) * 9 + f * 2) * 6.283)
    k = tone * (0.72 + 0.34 * grain + 0.14 * rings)
    col = lum(base, k)
    dark = np.maximum(gap, cut)
    h = (1 - dark) * (0.6 + 0.12 * grain + 0.06 * rings)
    nail = smooth(0.09, 0.06, np.hypot((f - 0.5), (np.minimum(np.abs(v - 0.03), np.abs(v - 0.97))) * n))
    col = mix(col, (0.06, 0.05, 0.045), np.maximum(dark * 0.9, nail * 0.8))
    return col * light(h, 1.4)[..., None], h


def kawara():
    n, m = 8, 6
    u, v = X * n, Y * m
    f, g = u - np.floor(u), v - np.floor(v)
    r = np.random.default_rng(31)
    tone = (0.78 + 0.44 * r.random((m, n))).astype(np.float32)[np.floor(v).astype(int) % m, np.floor(u).astype(int) % n]
    a = np.abs(f - 0.5) * 2
    rib = np.sqrt(np.clip(1 - (a / 0.42) ** 2, 0, 1))        # teja cilíndrica
    pan = smooth(0.42, 1.0, a) * 0.28                          # canal cóncavo
    lap = smooth(0.0, 0.16, g)                                  # solape entre filas
    h = np.clip(np.maximum(rib * 0.75, pan) * (0.72 + 0.28 * g) * (0.6 + 0.4 * lap) + 0.1, 0, 1)
    n1 = noise(20, 20, 32, 3)
    k = tone * (0.55 + 0.75 * h) * (0.85 + 0.3 * n1) * (0.55 + 0.45 * lap)
    col = lum([0.245, 0.27, 0.32], k)
    moss = smooth(0.6, 0.72, noise(4, 4, 33, 4)) * (1 - rib * 0.6)
    col = mix(col, (0.17, 0.22, 0.10), moss * 0.7)
    return col, h


def charred():
    cid, e, dx, dy = voronoi(9, 14, 51, 0.7, 0.03)
    edge = smooth(0.05, 0.22, e)
    g = noise(60, 6, 52, 3)
    r = np.random.default_rng(53)
    tone = (0.7 + 0.6 * r.random(9 * 14)).astype(np.float32)[cid]
    h = edge * (0.55 + 0.25 * g)
    ash = smooth(0.6, 0.72, noise(5, 5, 54, 4))
    col = lum([0.125, 0.105, 0.098], tone * (0.65 + 0.6 * g) * (0.5 + 0.5 * edge))
    col = mix(col, lum([0.34, 0.32, 0.31], 0.7 + 0.5 * g), ash * 0.6)
    return col * light(h, 1.4)[..., None], h


def grass(seed=61, a=(0.21, 0.255, 0.12), b=(0.30, 0.24, 0.15)):
    n = noise(5, 5, seed, 5)
    blades = noise(70, 26, seed + 1, 2)
    blades2 = noise(26, 70, seed + 2, 2)
    bl = np.maximum(blades, blades2)
    earth = smooth(0.52, 0.62, n)
    col = mix(lum(a, 0.45 + 1.0 * bl), lum(b, 0.7 + 0.6 * noise(30, 30, seed + 3, 3)), earth)
    h = 0.35 + 0.5 * bl * (1 - earth * 0.7)
    return col * light(h, 0.7)[..., None], h


def shoji():
    n, m = 4, 3
    f, g = (X * n) % 1, (Y * m) % 1
    ex, ey = np.minimum(f, 1 - f) / n, np.minimum(g, 1 - g) / m
    wood = np.maximum(smooth(0.017, 0.012, ex), smooth(0.017, 0.012, ey))
    frame = smooth(0.034, 0.028, np.minimum(X, 1 - X))
    wood = np.maximum(wood, frame)
    fib = noise(30, 30, 71, 4)
    stain = noise(4, 4, 72, 4)
    r = np.random.default_rng(73)
    cell = np.floor(Y * m).astype(int) * n + np.floor(X * n).astype(int)
    torn = (r.random(n * m) < 0.12)[cell] * smooth(0.55, 0.58, noise(9, 9, 74, 3))
    paper = lum([0.93, 0.76, 0.50], 0.72 + 0.2 * fib + 0.22 * stain)
    paper = mix(paper, (0.05, 0.035, 0.03), torn.astype(np.float32))
    col = mix(paper, lum([0.12, 0.075, 0.05], 0.8 + 0.5 * noise(6, 60, 75, 2)), wood)
    return col, 0.35 + 0.5 * wood


# ------------------------------------------------------------------ México

def ashlar():
    """Sillería: hiladas de alturas distintas con bloques de anchos distintos."""
    r = np.random.default_rng(101)
    rows = [0.0, 0.17, 0.31, 0.50, 0.64, 0.83, 1.0]
    h = np.zeros((S, S), np.float32)
    k = np.ones((S, S), np.float32)
    wx = X + (noise(6, 6, 102) - 0.5) * 0.012
    wy = (Y + (noise(6, 6, 103) - 0.5) * 0.012) % 1.0
    for a, b in zip(rows[:-1], rows[1:]):
        cuts = np.cumsum(r.uniform(0.16, 0.34, 9))
        cuts = cuts[cuts < 0.93]
        off = r.random()
        x = (wx + off) % 1.0
        xs = [0.0, *cuts, 1.0]
        for c, d in zip(xs[:-1], xs[1:]):
            m = (wy >= a) & (wy < b) & (x >= c) & (x < d)
            e = np.minimum(np.minimum(x - c, d - x), np.minimum(wy - a, b - wy))
            tx, ty = (r.random(2) - 0.5) * 1.2
            pl = tx * (x - (c + d) / 2) + ty * (wy - (a + b) / 2)
            hh = smooth(0.003, 0.009, e) * (0.5 + 0.22 * smooth(0.009, 0.03, e) + pl)
            h[m] = hh[m]
            k[m] = ((0.8 + 0.4 * r.random()) * (0.8 + 0.2 * smooth(0.006, 0.03, e)) * (1 + pl))[m]
    g = noise(36, 36, 104, 3)
    pits = smooth(0.66, 0.74, noise(24, 24, 105, 2))
    h = np.clip(h + (g - 0.5) * 0.1 - pits * 0.12 * (h > 0.3), 0, 1)
    col = lum([0.60, 0.49, 0.345], k * (0.82 + 0.3 * g) * (1 - 0.2 * pits))
    col = mix(col, (0.16, 0.12, 0.085), 1 - smooth(0.05, 0.3, h))
    moss = smooth(0.6, 0.7, noise(4, 4, 106, 4) + (1 - smooth(0.3, 0.6, h)) * 0.1)
    col = mix(col, lum([0.26, 0.30, 0.13], 0.7 + 0.6 * g), moss * 0.65)
    return col * light(h, 1.5)[..., None], h


GRECA = [  # greca escalonada (xicalcoliuhqui), 16x12: 1 = relieve
    "1111111111111111",
    "0000000000000000",
    "1000001111111111",
    "1100001000000001",
    "1110001011111101",
    "1111001010000101",
    "1111101010110101",
    "1111111010111101",
    "1111111010000001",
    "1111111011111111",
    "0000000000000000",
    "1111111111111111",
]


def raster(pattern, reps_x, reps_y):
    p = np.array([[int(c) for c in row] for row in pattern], np.float32)
    big = np.tile(p, (reps_y, reps_x))
    j = np.floor(Y * big.shape[0]).astype(int)
    i = np.floor(X * big.shape[1]).astype(int)
    m = big[j, i]
    # bisel: media de vecinos para suavizar el borde del relieve
    b = m.copy()
    for s in (1, 2, 3):
        b = b + np.roll(m, s, 0) + np.roll(m, -s, 0) + np.roll(m, s, 1) + np.roll(m, -s, 1)
    return m, b / 13


def carved(pattern, rx, ry, seed, hi, lo):
    m, b = raster(pattern, rx, ry)
    g, w = noise(40, 40, seed, 3), noise(5, 5, seed + 1, 4)
    worn = smooth(0.62, 0.72, w)
    h = np.clip(0.2 + 0.55 * b * (1 - 0.5 * worn) + 0.12 * (g - 0.5), 0, 1)
    col = mix(lum(lo, 0.75 + 0.5 * g), lum(hi, 0.78 + 0.35 * g + 0.12 * w), b * (1 - 0.35 * worn))
    return col * light(h, 1.3)[..., None], h


def glyphs():
    """Losas talladas 2x2: sol, ojo de serpiente, escalera y quincunce."""
    h = np.zeros((S, S), np.float32)
    for q in range(4):
        i, j = q % 2, q // 2
        x, y = X * 2 - i, Y * 2 - j
        m = (x >= 0) & (x < 1) & (y >= 0) & (y < 1)
        cx, cy = x - 0.5, y - 0.5
        rad, ang = np.hypot(cx, cy), np.arctan2(cy, cx)
        sq = np.maximum(np.abs(cx), np.abs(cy))
        fr = smooth(0.40, 0.41, sq) * smooth(0.465, 0.455, sq)
        if q == 0:
            ray = (np.abs((ang * 8 / np.pi) % 2 - 1) < (0.40 - rad) * 5) & (rad > 0.22) & (rad < 0.38)
            g = np.maximum(ray * 1.0, smooth(0.20, 0.19, rad) - smooth(0.13, 0.12, rad) + smooth(0.07, 0.06, rad))
        elif q == 1:
            eye = np.abs(cy) < 0.2 * np.cos(np.clip(cx * 4.2, -1.57, 1.57))
            pupil = np.abs(cx) < 0.05 * np.cos(np.clip(cy * 7, -1.57, 1.57))
            brow = (np.abs(cy + 0.29) < 0.04) & (np.abs(cx) < 0.32)
            jaw = (np.abs(cy - 0.29) < 0.05) & (np.abs(cx) < 0.32) & ((cx * 10) % 1 < 0.6)
            g = (eye & ~pupil) * 1.0 + brow + jaw
        elif q == 2:
            st = np.floor((np.abs(cx)) * 14) / 14
            g = ((cy > st - 0.30) & (cy < st - 0.18)) * 1.0 + ((cy > st - 0.08) & (cy < st + 0.04)) + ((cy > st + 0.12) & (cy < 0.33))
        else:
            g = np.zeros_like(h)
            for ox, oy in ((0, 0), (-.23, -.23), (.23, -.23), (-.23, .23), (.23, .23)):
                s = np.maximum(np.abs(cx - ox), np.abs(cy - oy))
                g = g + (s < 0.095) - (s < 0.04)
        g = np.clip(g, 0, 1) * (sq < 0.38)
        val = np.where(sq > 0.485, 0.0, 0.3 + 0.45 * np.clip(g + fr, 0, 1))
        h[m] = val[m]
    b = h.copy()
    for s in (1, 2):
        b = b + np.roll(h, s, 0) + np.roll(h, -s, 0) + np.roll(h, s, 1) + np.roll(h, -s, 1)
    h = b / 9
    g = noise(40, 40, 141, 3)
    w = noise(5, 5, 142, 4)
    col = lum([0.52, 0.43, 0.31], (0.42 + 0.85 * h) * (0.82 + 0.32 * g) * (0.85 + 0.3 * w))
    paint = smooth(0.5, 0.62, noise(6, 6, 143, 4)) * smooth(0.42, 0.34, h)
    col = mix(col, lum([0.10, 0.34, 0.30], 0.7 + 0.5 * g), paint * 0.75)
    h = np.clip(h + 0.1 * (g - 0.5), 0, 1)
    return col * light(h, 1.3)[..., None], h


def scales():
    n, m = 6, 8
    best = np.zeros((S, S), np.float32)
    tone = np.ones((S, S), np.float32)
    r = np.random.default_rng(151)
    t = (0.72 + 0.56 * r.random((m, n))).astype(np.float32)
    # filas solapadas como tejas: gana la fila de más arriba en cada punto
    done = np.zeros((S, S), bool)
    v = Y * m
    for k in (1, 0):
        row = np.floor(v).astype(int) - k
        off = 0.5 * (row % 2)
        u = X * n + off
        fx = u - np.floor(u) - 0.5
        fy = (v - row) / 1.45                      # 0 arriba .. 1 punta
        w = 0.5 * np.sqrt(np.clip(1 - np.clip((fy - 0.35) / 0.65, 0, 1) ** 2, 0, 1))
        inside = (fy < 1) & (np.abs(fx) < w) & ~done
        rim = smooth(0.0, 0.12, w - np.abs(fx)) * smooth(1.0, 0.9, fy)
        keel = smooth(0.06, 0.0, np.abs(fx)) * 0.15
        hh = rim * (0.35 + 0.4 * fy + keel)
        best = np.where(inside, hh, best)
        tone = np.where(inside, t[row % m, np.floor(u).astype(int) % n], tone)
        done |= inside
    g = noise(36, 36, 152, 3)
    col = lum([0.24, 0.40, 0.30], tone * (0.35 + 0.95 * best) * (0.8 + 0.4 * g))
    gold = smooth(0.62, 0.7, best) * smooth(0.5, 0.6, noise(4, 4, 153, 3))
    col = mix(col, lum([0.60, 0.46, 0.20], 0.7 + 0.4 * g), gold * 0.7)
    return col * light(best, 1.0)[..., None], np.clip(best + 0.08 * (g - 0.5), 0, 1)


def stucco():
    n, g = noise(4, 4, 161, 5), noise(44, 44, 162, 3)
    m, b = raster(GRECA, 2, 1)
    band = smooth(0.36, 0.355, np.abs(Y - 0.5) * 1.0) * 0
    red = lum([0.47, 0.13, 0.085], 0.75 + 0.35 * n + 0.15 * g)
    stripe = ((Y > 0.44) & (Y < 0.56)).astype(np.float32)
    zig = (np.abs(((X * 8) % 1) - 0.5) * 2 < 1 - (np.abs(Y - 0.5) / 0.06)).astype(np.float32)
    red = mix(red, lum([0.70, 0.56, 0.36], 0.8 + 0.3 * g), stripe * (1 - zig))
    red = mix(red, lum([0.10, 0.33, 0.31], 0.8 + 0.3 * g), stripe * zig)
    peel = smooth(0.565, 0.585, noise(4, 4, 163, 5))
    col = mix(red, lum([0.55, 0.45, 0.33], 0.72 + 0.4 * noise(20, 20, 164, 3)), peel)
    h = 0.65 + 0.08 * g - 0.3 * peel
    return col * light(h, 1.4)[..., None], h


def sheet(name, layers):
    rows = []
    for col, h in layers:
        a = np.concatenate([np.clip(col, 0.02, 0.96), np.clip(h, 0.02, 1.0)[..., None]], 2)
        rows.append((a * 255 + 0.5).astype(np.uint8))
    img = Image.fromarray(np.concatenate(rows, 0), "RGBA")
    img.save(os.path.join(OUT, name + ".png"))
    print(name, img.size, os.path.getsize(os.path.join(OUT, name + ".png")) // 1024, "KB")
    return img


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet("japon", [
        plaster(), planks(), kawara(),
        stones(5, 6, 41, [0.40, 0.385, 0.365], (0.10, 0.10, 0.075), 0.08, moss=(0.17, 0.21, 0.09)),
        stones(4, 4, 45, [0.33, 0.315, 0.31], (0.07, 0.065, 0.065), 0.07, facet=0.6, var=0.5),
        charred(), grass(), shoji()])
    sheet("mexico", [
        ashlar(), carved(GRECA, 2, 2, 111, [0.62, 0.50, 0.34], [0.20, 0.12, 0.08]),
        stones(4, 5, 121, [0.52, 0.44, 0.33], (0.12, 0.11, 0.06), 0.06, moss=(0.24, 0.28, 0.11)),
        stones(5, 5, 131, [0.175, 0.165, 0.175], (0.035, 0.03, 0.035), 0.05, facet=0.8, var=0.5),
        glyphs(), scales(),
        stones(3, 3, 171, [0.27, 0.245, 0.225], (0.10, 0.09, 0.085), 0.03, warp=0.1, facet=1.0, var=0.4),
        stucco()])
