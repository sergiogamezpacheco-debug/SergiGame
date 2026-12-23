#!/usr/bin/env python3
"""Genera assets/textures/heridas.png: atlas 8x4 (celdas de 192) con las heridas y daños que
scripts/game/wounds.gd proyecta sobre los enemigos.

  RGB = color propio de la marca
  A   = 0 fuera, 0,62 dentro y 1 en las zonas que pueden brillar (brasas, filo caliente, veneno)

Carne:  0-2 bala · 3-4 corte · 5 sierra · 6-7 explosión · 8 mordedura · 9 descarga
        10-11 quemadura · 12 espuma · 13-14 salpicadura · 15 chorretón
Metal:  16-17 bala · 18 arañazos · 19 corte · 20 sierra · 21-22 placa reventada · 23 mordedura
        24 descarga · 25 quemadura · 26 espuma · 27 metal expuesto · 28 grietas · 29 aceite
        30 chorretón de aceite · 31 cables a la vista
Uso:  python3 tools/gen_wounds.py
"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw

C, SS = 192, 3
N = C * SS
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "heridas.png")
SOLID, HOT = 158, 255

HOLE = (16, 3, 4)
DARK = (74, 5, 8)
BLOOD = (122, 8, 11)
FLESH = (168, 24, 24)
RAW = (205, 62, 50)
BONE = (214, 196, 160)
CHAR = (20, 16, 15)
SOOT = (38, 32, 29)
EMBER = (255, 120, 30)
VENOM = (110, 215, 35)
VENOM_D = (42, 92, 18)
FOAM = (244, 226, 196)
COLA = (196, 92, 24)
BRUISE = (78, 14, 38)
PIT = (13, 13, 16)
STEEL = (176, 180, 188)
STEEL_D = (98, 101, 110)
SHINE = (222, 226, 232)
OIL = (14, 12, 15)
OIL_L = (34, 30, 38)
CABLES = [(176, 34, 24), (196, 118, 34), (44, 92, 132), (24, 24, 28), (190, 170, 60)]


def tone(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


class Cell:
    def __init__(self, seed):
        self.r = random.Random(seed)
        self.seed = seed
        self.rgb = Image.new("RGB", (N, N))
        self.a = Image.new("L", (N, N), 0)
        self.d, self.da = ImageDraw.Draw(self.rgb), ImageDraw.Draw(self.a)

    def poly(self, pts, col, hot=False):
        p = [(N / 2 + x * N / 2, N / 2 - y * N / 2) for x, y in pts]
        self.d.polygon(p, fill=col)
        self.da.polygon(p, fill=HOT if hot else SOLID)

    def blob(self, x, y, rad, col, sides=9, jit=0.25, sx=1.0, rot=0.0, hot=False):
        pts = []
        for i in range(sides):
            a = i / sides * math.tau + self.r.uniform(-0.2, 0.2)
            k = rad * self.r.uniform(1 - jit, 1 + jit * 0.5)
            px, py = math.cos(a) * k * sx, math.sin(a) * k
            pts.append((x + px * math.cos(rot) - py * math.sin(rot), y + px * math.sin(rot) + py * math.cos(rot)))
        self.poly(pts, col, hot)

    def ray(self, a, r0, r1, w, col, x=0.0, y=0.0, drop=False, hot=False):
        c, s = math.cos(a), math.sin(a)
        m, b = (r0 + r1) / 2, self.r.uniform(-0.03, 0.03)
        self.poly([(x + c * r0 - s * w, y + s * r0 + c * w), (x + c * m - s * (w * .55 + b), y + s * m + c * (w * .55 + b)),
                   (x + c * r1, y + s * r1), (x + c * m + s * (w * .55 - b), y + s * m - c * (w * .55 - b)),
                   (x + c * r0 + s * w, y + s * r0 - c * w)], col, hot)
        if drop:
            q = min(r1 + self.r.uniform(.03, .1), .9)
            self.blob(x + c * q, y + s * q, w * self.r.uniform(.5, .9), col, 6, .2, 1.5, a)

    def star(self, r0, r1, n, col, jit=0.3, x=0.0, y=0.0):
        """Contorno desgarrado: alterna puntas y entrantes."""
        pts = []
        for i in range(n * 2):
            a = i / (n * 2) * math.tau + self.r.uniform(-.1, .1)
            k = (r1 if i % 2 == 0 else r0) * self.r.uniform(1 - jit, 1 + jit * .3)
            pts.append((x + math.cos(a) * k, y + math.sin(a) * k))
        self.poly(pts, col)
        return pts

    def lens(self, y0, half, w, col, bend=0.0, jag=0.3, hot=False, n=17):
        top, bot = [], []
        for i in range(n):
            t = -1 + 2 * i / (n - 1)
            yy = y0 + bend * (1 - t * t)
            k = w * (1 - abs(t) ** 2.2) + .002
            top.append((t * half, yy + k * self.r.uniform(1 - jag, 1 + jag)))
            bot.append((t * half, yy - k * self.r.uniform(1 - jag, 1 + jag)))
        self.poly(top + bot[::-1], col, hot)

    def branch(self, a, d0, d1, w, col, hot=False, wild=0.6, fork=0.25):
        x, y, d = math.cos(a) * d0, math.sin(a) * d0, d0
        while d < d1:
            st = self.r.uniform(.08, .15)
            b = a + self.r.uniform(-wild, wild)
            x2, y2 = x + math.cos(b) * st, y + math.sin(b) * st
            if max(abs(x2), abs(y2)) > .92:
                return
            w2 = max(w * .84, .009)
            nx, ny = -math.sin(b), math.cos(b)
            self.poly([(x + nx * w, y + ny * w), (x2 + nx * w2, y2 + ny * w2), (x2 - nx * w2, y2 - ny * w2), (x - nx * w, y - ny * w)], col, hot)
            if self.r.random() < fork:
                self.ray(b + self.r.choice([-1, 1]) * .8, 0, self.r.uniform(.1, .22), w2 * .8, col, x2, y2, False, hot)
            x, y, w, d = x2, y2, w2, d + st

    def specks(self, n, d0, d1, size, cols, sx=1.4):
        for _ in range(n):
            a, d = self.r.uniform(0, math.tau), self.r.uniform(d0, d1)
            self.blob(math.cos(a) * d, math.sin(a) * d, size * self.r.uniform(.5, 1.3), self.r.choice(cols), 6, .3, sx, a)


def bullet(s):
    c = Cell(s); r = c.r
    n = r.randint(6, 9)
    for i in range(n):
        c.ray(i / n * math.tau + r.uniform(-.3, .3), .2, r.uniform(.5, .86), r.uniform(.05, .1), r.choice([DARK, BLOOD]), drop=r.random() < .5)
    c.blob(0, 0, .5, DARK, 11, .3)
    c.star(.3, .44, 7, FLESH)
    c.star(.24, .33, 6, RAW)
    c.blob(r.uniform(-.03, .03), r.uniform(-.03, .03), .2, HOLE, 8, .25)
    c.specks(7, .5, .85, .03, [DARK, BLOOD])
    return c


def cut(s):
    c = Cell(s); r = c.r
    b = r.uniform(-.12, .12)
    for _ in range(12):
        x = r.uniform(-.65, .65)
        c.ray(-math.pi / 2 + r.uniform(-.7, .7) + (math.pi if r.random() < .3 else 0), 0, r.uniform(.16, .42), .035, r.choice([DARK, BLOOD]), x, b * (1 - x * x), True)
    c.lens(0, .94, .17, DARK, b, .35)
    c.lens(.012, .9, .12, FLESH, b, .2)
    c.lens(.03, .84, .075, RAW, b, .25)
    c.lens(0, .8, .05, HOLE, b, .3, True)
    return c


def saw(s):
    c = Cell(s); r = c.r
    for y, h in ((.3, .74), (0, .9), (-.3, .7)):
        y += r.uniform(-.04, .04)
        c.lens(y, h, .15, DARK, .05, .5)
        c.lens(y, h * .95, .1, FLESH, .05, .55, n=23)
        c.lens(y, h * .86, .05, HOLE, .05, .7, n=23)
        for i in range(8):
            c.ray(r.choice([1, -1]) * r.uniform(1.1, 1.9), .02, r.uniform(.12, .24), .025, r.choice([BLOOD, RAW]), r.uniform(-h, h) * .8, y)
    c.specks(16, .4, .88, .035, [DARK, BLOOD])
    return c


def blast(s):
    c = Cell(s); r = c.r
    for i in range(18):
        c.ray(i / 18 * math.tau + r.uniform(-.12, .12), .3, r.uniform(.62, .93), r.uniform(.05, .1), r.choice([CHAR, SOOT, DARK]))
    c.star(.52, .7, 11, CHAR)
    c.star(.42, .58, 10, DARK)
    c.star(.32, .5, 9, FLESH)
    c.star(.22, .36, 8, RAW)
    c.star(.17, .28, 7, HOLE)
    for _ in range(4):
        a = r.uniform(0, math.tau)
        c.blob(math.cos(a) * .3, math.sin(a) * .3, .055, BONE, 5, .3, 1.7, a)
    for _ in range(7):
        c.ray(r.uniform(0, math.tau), .5, .72, .02, EMBER, hot=True)
    c.specks(16, .6, .92, .035, [CHAR, DARK])
    return c


def bite(s, metal=False):
    c = Cell(s); r = c.r
    for x, y, q in ((-.36, .3, .19), (.36, .3, .19), (-.22, -.36, .12), (.22, -.36, .12)):
        for i in range(6):
            a = i / 6 * math.tau + r.uniform(-.4, .4)
            px, py = x, y
            for _ in range(3):
                l = r.uniform(.07, .13)
                b = a + r.uniform(-.6, .6)
                c.ray(b, 0, l * 1.5, .022, VENOM_D if r.random() < .6 else VENOM, px, py, hot=True)
                px, py = px + math.cos(b) * l, py + math.sin(b) * l
        c.blob(x, y, q * 1.25, VENOM_D, 9, .25)
        c.blob(x, y, q * .98, STEEL_D if metal else FLESH, 8, .25)
        c.blob(x, y - .01, q * .74, VENOM, 8, .2, hot=True)
        c.blob(x, y + .01, q * .52, PIT if metal else HOLE, 7, .2, .8)
        if not metal:
            c.ray(-math.pi / 2, q * .5, q * .5 + r.uniform(.2, .34), .035, BLOOD, x, y)
    return c


def volt(s, metal=False):
    c = Cell(s); r = c.r
    n = 9
    for i in range(n):
        c.branch(i / n * math.tau + r.uniform(-.25, .25), .15, r.uniform(.7, 1.0), .06, CHAR if not metal else PIT)
    c.star(.3, .46, 10, CHAR)
    c.star(.22, .34, 8, STEEL_D if metal else DARK)
    st = r.getstate()
    for i in range(7):
        c.branch(i / 7 * math.tau + r.uniform(-.25, .25), .1, r.uniform(.45, .85), .02, (150, 190, 205) if metal else (150, 60, 50), True)
    r.setstate(st)
    c.blob(0, 0, .15, (190, 215, 225) if metal else RAW, 8, .3, hot=True)
    c.blob(0, 0, .09, PIT, 7, .3)
    return c


def burn(s, metal=False):
    c = Cell(s); r = c.r
    for i in range(16):
        c.ray(i / 16 * math.tau + r.uniform(-.15, .15), .35, r.uniform(.68, .94), r.uniform(.07, .13), SOOT)
    c.star(.62, .78, 11, SOOT, .2)
    if metal:
        c.star(.52, .66, 10, (62, 52, 74), .2)      # acero azulado por el calor
        c.star(.42, .56, 9, (84, 66, 46), .2)
    else:
        c.star(.5, .64, 10, (58, 20, 16), .2)
    c.star(.4, .52, 9, CHAR, .2)
    # Costra cuarteada con brasas entre las placas.
    for i in range(9):
        c.branch(r.uniform(0, math.tau), r.uniform(0, .15), r.uniform(.4, .62), .022, (120, 44, 20), True, .9, .35)
    c.specks(9, .15, .6, .06, [CHAR, SOOT], 1.2)
    c.specks(12, .65, .92, .03, [SOOT, CHAR])
    return c


def foam(s, metal=False):
    c = Cell(s); r = c.r
    if metal:
        c.star(.5, .62, 9, STEEL_D, .15)
        c.star(.36, .46, 8, PIT, .2)
    else:
        c.star(.55, .7, 10, BRUISE, .2)
        c.star(.4, .5, 9, FLESH, .2)
        c.star(.22, .3, 7, HOLE, .2)
    for _ in range(9):
        a = r.uniform(0, math.tau)
        c.ray(a, .4, r.uniform(.65, .9), .05, COLA, drop=True)
    for _ in range(26):
        a, d = r.uniform(0, math.tau), r.uniform(.34, .72)
        q = r.uniform(.05, .12)
        x, y = math.cos(a) * d, math.sin(a) * d
        c.blob(x, y, q, tone(FOAM, .72), 9, .08)
        c.blob(x - q * .15, y + q * .18, q * .72, FOAM, 8, .08)
    return c


def splat(s, cols):
    c = Cell(s); r = c.r
    for i in range(12):
        c.ray(i / 12 * math.tau + r.uniform(-.25, .25), .2, r.uniform(.45, .88), r.uniform(.05, .11), r.choice(cols[:2]), drop=r.random() < .6)
    c.blob(0, 0, .44, cols[0], 12, .35, r.uniform(1, 1.25), r.uniform(0, 3))
    c.blob(.02, .02, .27, cols[1], 10, .35)
    c.specks(16, .5, .9, .04, cols)
    return c


def drip(s, cols):
    c = Cell(s); r = c.r
    for i in range(8):
        c.ray(r.uniform(0, math.pi), .1, r.uniform(.3, .46), .06, cols[0], 0, .46)
    c.blob(0, .46, .33, cols[0], 11, .35, 1.35)
    for i in range(6):
        x, w, y1 = -.4 + i * .16 + r.uniform(-.04, .04), r.uniform(.028, .055), r.uniform(-.88, .05)
        c.poly([(x - w, .5), (x + w, .5), (x + w * .5, y1), (x - w * .5, y1)], cols[i % 2])
        c.blob(x, y1, w * 1.25, cols[i % 2], 7, .15)
    c.blob(0, .46, .2, cols[1], 9, .35, 1.4)
    return c


def dent(s):
    c = Cell(s); r = c.r
    for i in range(9):
        c.ray(i / 9 * math.tau + r.uniform(-.3, .3), .25, r.uniform(.5, .88), r.uniform(.025, .05), r.choice([STEEL, STEEL_D, SHINE]))
    c.star(.36, .52, 8, STEEL_D)
    c.star(.32, .42, 8, STEEL)
    c.poly([(-.3, .1), (-.12, .34), (.1, .36), (-.02, .22)], SHINE)
    c.blob(0, 0, .25, PIT, 8, .22)
    return c


def scratches(s):
    c = Cell(s); r = c.r
    for i in range(10):
        y = -.7 + i * .155 + r.uniform(-.05, .05)
        h, x, t = r.uniform(.25, .72), r.uniform(-.2, .2), r.uniform(-.12, .12)
        w = r.uniform(.014, .032)
        for k, col in ((1.8, PIT), (1.0, r.choice([STEEL, SHINE]))):
            c.poly([(x - h, y - t), (x, y + w * k), (x + h, y + t), (x, y - w * k)], col)
    return c


def gouge(s):
    c = Cell(s); r = c.r
    b = r.uniform(-.1, .1)
    c.lens(0, .94, .15, PIT, b, .25)
    c.lens(.03, .92, .11, STEEL, b, .2)
    c.lens(.06, .8, .04, SHINE, b, .3)
    c.lens(-.01, .86, .06, PIT, b, .25, True)
    for _ in range(12):
        x = r.uniform(-.7, .7)
        c.ray(r.uniform(-.3, .3) + r.choice([0, math.pi]), .05, r.uniform(.2, .4), .014, STEEL, x, r.uniform(-.25, .25))
    return c


def grind(s):
    c = Cell(s); r = c.r
    for i in range(9):
        y = -.42 + i * .105
        h = r.uniform(.55, .9)
        c.lens(y, h, .045, PIT, .04, .3)
        c.lens(y + .015, h * .95, .02, r.choice([STEEL, SHINE]), .04, .5)
    for _ in range(14):
        c.ray(r.uniform(-.6, .6), 0, r.uniform(.1, .3), .015, STEEL, r.uniform(.2, .6), r.uniform(-.5, .5))
    return c


def torn(s, soot=True):
    c = Cell(s); r = c.r
    if soot:
        for i in range(18):
            c.ray(i / 18 * math.tau + r.uniform(-.12, .12), .35, r.uniform(.64, .94), r.uniform(.05, .1), r.choice([CHAR, SOOT]))
        c.star(.6, .74, 12, CHAR, .2)
    c.star(.44, .66, 9, STEEL_D, .2)
    c.star(.4, .58, 9, STEEL, .25)
    c.star(.33, .43, 9, PIT, .2)
    for i in range(6):          # labios de chapa doblada
        a = i / 6 * math.tau + r.uniform(-.3, .3)
        c.ray(a, .34, r.uniform(.5, .66), .055, r.choice([SHINE, STEEL]))
    for i in range(5):          # mecanismo y cables
        a = r.uniform(0, math.pi)
        x, y = r.uniform(-.12, .12), r.uniform(-.12, .12)
        w, col = .032, CABLES[i]
        c.poly([(x - math.cos(a) * .27 - math.sin(a) * w, y - math.sin(a) * .27 + math.cos(a) * w), (x + math.cos(a) * .27 - math.sin(a) * w, y + math.sin(a) * .27 + math.cos(a) * w),
                (x + math.cos(a) * .27 + math.sin(a) * w, y + math.sin(a) * .27 - math.cos(a) * w), (x - math.cos(a) * .27 + math.sin(a) * w, y - math.sin(a) * .27 - math.cos(a) * w)], col)
    c.blob(.06, -.05, .07, EMBER, 6, .3, hot=True)
    return c


def bare(s):
    c = Cell(s); r = c.r
    c.star(.62, .84, 9, PIT, .25)
    c.star(.57, .77, 9, STEEL_D, .25)
    c.star(.42, .6, 8, STEEL, .25)
    for _ in range(9):
        x, y = r.uniform(-.35, .35), r.uniform(-.4, .4)
        c.ray(.5 + r.uniform(-.2, .2), 0, r.uniform(.2, .45), .014, r.choice([SHINE, STEEL_D]), x, y)
    for x, y in ((-.36, .3), (.34, -.32)):
        c.blob(x, y, .075, PIT, 8, .1)
        c.blob(x - .01, y + .01, .045, STEEL, 6, .1)
    return c


def crack(s):
    c = Cell(s); r = c.r
    for i in range(7):
        a = i / 7 * math.tau + r.uniform(-.3, .3)
        st = r.getstate(); c.branch(a, .04, r.uniform(.7, 1.0), .05, STEEL_D, wild=.45, fork=.3)
        r.setstate(st); c.branch(a, .04, r.uniform(.7, 1.0), .03, PIT, wild=.45, fork=.3)
    c.star(.12, .2, 6, PIT)
    return c


def blur(m, sigma):
    q = int(sigma * 3)
    k = np.exp(-np.arange(-q, q + 1) ** 2 / (2.0 * sigma * sigma))
    k /= k.sum()
    for ax in (0, 1):
        m = np.apply_along_axis(lambda v: np.convolve(np.pad(v, q), k, "valid"), ax, m)
    return m


def bake(c):
    a = np.asarray(c.a, np.uint8)
    solid = Image.fromarray(np.where(a > 0, 255, 0).astype(np.uint8))
    m = np.asarray(solid.resize((C, C), Image.BOX), np.float32) / 255
    # El color se extiende fuera del contorno para que no salgan cercos al reducir.
    rgb = np.asarray(c.rgb, np.float32) * (a > 0)[..., None]
    small = np.stack([np.asarray(Image.fromarray(rgb[..., k]).resize((C, C), Image.BOX)) for k in range(3)], -1)
    col, w = small.copy(), m.copy()
    for rad in (2, 5, 12, 40):
        bw = blur(m, rad)
        bc = np.stack([blur(small[..., k], rad) for k in range(3)], -1)
        hole = w < .02
        col[hole] = bc[hole]
        w[hole] = bw[hole]
    col = col / np.maximum(w, 1e-4)[..., None]
    # Relieve suave y grano por facetas, para que no quede plano.
    lum = blur(col.mean(-1) * m, 1.6)
    gy, gx = np.gradient(lum)
    rng = np.random.default_rng(c.seed)
    pts = rng.random((60, 2)) * C
    yy, xx = np.mgrid[0:C, 0:C]
    facet = rng.uniform(.82, 1.12, 60)[np.argmin((xx[..., None] - pts[:, 0]) ** 2 + (yy[..., None] - pts[:, 1]) ** 2, axis=2)]
    col = col * facet[..., None] + ((gx + gy) * .9).clip(-24, 30)[..., None]
    al = np.asarray(c.a.resize((C, C), Image.BOX), np.float32)
    al[[0, 1, -1, -2], :] = 0
    al[:, [0, 1, -1, -2]] = 0
    return np.dstack([col.clip(0, 255), al]).astype(np.uint8)


def main():
    red, oil = [DARK, BLOOD, FLESH], [OIL, OIL_L, OIL]
    cells = [bullet(1), bullet(2), bullet(3), cut(4), cut(5), saw(6), blast(7), blast(8), bite(9), volt(10), burn(11), burn(12), foam(13),
             splat(14, red), splat(15, red), drip(16, red), dent(17), dent(18), scratches(19), gouge(20), grind(21), torn(22), torn(23),
             bite(24, True), volt(25, True), burn(26, True), foam(27, True), bare(28), crack(29), splat(30, oil), drip(31, oil), torn(32, False)]
    out = np.zeros((C * 4, C * 8, 4), np.uint8)
    for i, c in enumerate(cells):
        y, x = i // 8 * C, i % 8 * C
        out[y:y + C, x:x + C] = bake(c)
    Image.fromarray(out, "RGBA").save(OUT)


if __name__ == "__main__":
    main()
