"""Marcas pintadas de las skins Payaso, Peaky y Alien, según las imágenes de referencia de Sergio.

    python3 tools/gen_skins_pmc.py      (necesita Pillow, numpy y las letras DejaVu)

Crea payaso_marcas.png, peaky_marcas.png y alien_marcas.png (1024x1024 con transparencia; la de Peaky, 512x512) en assets/textures/skins/.
Casillas en MARKS de ClownMesh, PeakyMesh y AlienMesh.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "skins")
FONTS = "/usr/share/fonts/truetype/dejavu/"
SS = 3
RED, WHITE, BLUE, YELLOW, INK = (200, 24, 26), (226, 223, 216), (26, 78, 190), (240, 176, 22), (16, 16, 19)
GOLD, LIME = (214, 166, 74), (92, 255, 18)
rnd = random.Random(5)


class Cell:
    """Lienzo con coordenadas de 0 a 1 en el ancho (y, hasta h/w)."""

    def __init__(self, w, h, fill=None):
        self.w, self.h, self.k = w, h, w * SS
        self.im = Image.new("RGBA", (w * SS, h * SS), (*fill, 255) if fill else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def p(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def poly(self, pts, col):
        self.d.polygon(self.p(pts), fill=(*col, 255) if col else (0, 0, 0, 0))

    def dot(self, x, y, rx, col, ry=None):
        ry = ry or rx
        self.d.ellipse([(x - rx) * self.k, (y - ry) * self.k, (x + rx) * self.k, (y + ry) * self.k], fill=(*col, 255) if col else (0, 0, 0, 0))

    def line(self, pts, width, col):
        self.d.line(self.p(pts), fill=(*col, 255), width=max(1, int(width * self.k)), joint="curve")
        for x, y in (pts[0], pts[-1]):
            self.dot(x, y, width / 2, col)

    def text(self, s, font, box, col):
        """Texto estirado hasta llenar la caja (x0, y0, x1, y1)."""
        f = ImageFont.truetype(FONTS + font, 300)
        x0, y0, x1, y1 = f.getbbox(s)
        t = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(t).text((-x0, -y0), s, font=f, fill=255)
        a, b, c, e = [int(v * self.k) for v in box]
        t = t.resize((c - a, e - b), Image.LANCZOS)
        self.im.paste(Image.new("RGBA", t.size, (*col, 255)), (a, b), t)

    def wear(self, n, size=0.012, hole=False):
        """Roces: motas oscuras, o agujeros en la pintura."""
        for _ in range(n):
            x, y, r = rnd.random(), rnd.random() * self.h / self.w, rnd.uniform(0.3, 1) * size
            pts = [(x + math.cos(j) * r * rnd.uniform(0.3, 1.2), y + math.sin(j) * r * rnd.uniform(0.3, 1.2)) for j in range(6)]
            self.poly(pts, None if hole else (74, 72, 72))
        return self

    def out(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def star(c, x, y, r, col, turn=0.0):
    c.poly([(x + math.sin(turn + math.pi * i / 5) * r * (1 if i % 2 == 0 else 0.42), y - math.cos(turn + math.pi * i / 5) * r * (1 if i % 2 == 0 else 0.42)) for i in range(10)], col)


def arc(x, y, rx, ry, a0, a1, n=24):
    return [(x + math.cos(a0 + (a1 - a0) * i / n) * rx, y + math.sin(a0 + (a1 - a0) * i / n) * ry) for i in range(n + 1)]


def face(c, x, y, w):
    """Cara pintada, sin la forma de la máscara: cuencas negras, rombos azules y sonrisa."""
    for s in (-1, 1):
        q = lambda pts: [(x + s * px * w, y + py * w) for px, py in pts]
        c.poly(q([(0.26, -0.5), (0.34, -0.3), (0.19, -0.24)]), BLUE)
        c.poly(q([(0.26, 0.24), (0.31, 0.06), (0.21, 0.06)]), BLUE)
        c.poly(q([(0.06, -0.1), (0.13, -0.16), (0.42, -0.3), (0.46, -0.17), (0.4, -0.05), (0.28, 0.02), (0.14, 0.0)]), INK)
        c.line(q([(0.04, -0.26), (0.09, -0.17)]), 0.012 * w, (120, 116, 114))
    up = arc(x, y + 0.02 * w, 0.44 * w, 0.42 * w, 0.28, math.pi - 0.28)
    low = arc(x, y + 0.03 * w, 0.43 * w, 0.56 * w, math.pi - 0.3, 0.3)
    c.poly(up + low, RED)
    mid = arc(x, y + 0.03 * w, 0.4 * w, 0.475 * w, 0.42, math.pi - 0.42)
    c.line(mid, 0.016 * w, INK)
    for s in (-1, 1):
        c.line([(x + s * 0.41 * w, y + 0.15 * w), (x + s * 0.47 * w, y + 0.02 * w)], 0.035 * w, RED)


def mini(size):
    """Cabeza de payaso entera, con peluca: hombrera, llavero e icono."""
    c = Cell(size, size)
    for x, y, r, col in [(0.17, 0.5, 0.14, BLUE), (0.83, 0.5, 0.14, BLUE), (0.2, 0.66, 0.1, BLUE), (0.8, 0.66, 0.1, BLUE), (0.19, 0.3, 0.14, YELLOW), (0.81, 0.3, 0.14, YELLOW),
                         (0.34, 0.18, 0.15, RED), (0.66, 0.18, 0.15, RED), (0.5, 0.14, 0.14, RED)]:
        c.dot(x, y, r, col)
        c.d.arc([(x - r * 0.6) * c.k, (y - r * 0.6) * c.k, (x + r * 0.6) * c.k, (y + r * 0.6) * c.k], 150, 330, fill=tuple(v // 2 for v in col) + (255,), width=int(0.018 * c.k))
    c.poly(arc(0.5, 0.46, 0.3, 0.27, math.pi, math.tau) + [(0.79, 0.62), (0.66, 0.86), (0.56, 0.95), (0.44, 0.95), (0.34, 0.86), (0.21, 0.62)], WHITE)
    face(c, 0.5, 0.53, 0.56)
    c.dot(0.5, 0.58, 0.065, RED)
    c.dot(0.48, 0.56, 0.018, (255, 170, 160))
    return c.out()


def stripes(w, h, a, b, n, slant=0.0):
    c = Cell(w, h, a)
    t = h / w
    for i in range(-n, n * 2):
        x = (i + 0.25) / n
        c.poly([(x, 0), (x + 0.5 / n, 0), (x + 0.5 / n + slant, t), (x + slant, t)], b)
    return c.wear(26).out()


def diamonds(w, h):
    c = Cell(w, h, WHITE)
    t = h / w
    rw, rh = 1 / 3, t / 3
    for j in range(-1, 8):
        for i in range(-1, 5):
            x, y = (i + 0.5 * (j % 2)) * rw, j * rh * 0.5 + rh * 0.25
            c.poly([(x, y - rh * 0.46), (x + rw * 0.44, y), (x, y + rh * 0.46), (x - rw * 0.44, y)], RED if j % 2 else BLUE)
    return c.wear(26).out()


def spiral(size):
    c = Cell(size, size)
    c.dot(0.5, 0.5, 0.49, WHITE)
    pts = [(0.5 + math.cos(i * 0.06) * i * 0.00115, 0.5 + math.sin(i * 0.06) * i * 0.00115) for i in range(400)]
    for i, p in enumerate(pts):
        c.dot(*p, 0.012 + 0.00006 * i, RED)
    return c.wear(18).out()


def polka(w, h):
    """Faldón amarillo de lunares, roto por abajo."""
    c = Cell(w, h, YELLOW)
    t = h / w
    for j in range(9):
        for i in range(5):
            c.dot((i + 0.5 * (j % 2)) / 4, (j + 0.4) / 8 * t, 0.075, RED if (i + j) % 2 else BLUE, 0.088)
    c.poly([(0, 0), (0.07, 0), (0.05, t), (0, t)], RED)
    c.poly([(1, 0), (0.93, 0), (0.95, t), (1, t)], RED)
    yy, xx = np.mgrid[0:c.im.height, 0:c.im.width] / c.k
    a = np.asarray(c.im).astype(float)
    shade = 0.86 + 0.12 * np.sin(xx * 24 + yy * 1.4) + 0.05 * np.sin(xx * 51) - 0.16 * yy / t
    a[..., :3] = np.clip(a[..., :3] * shade[..., None], 0, 255)
    im = Image.fromarray(a.astype("uint8"))
    m = Image.new("L", im.size, 0)
    edge = [(1, 0), (0, 0)]
    for i in range(20):
        edge.append((i / 19, t * (0.98 - 0.13 * abs(i / 19 - 0.4) - (rnd.uniform(0.05, 0.14) if i % 2 else 0))))
    d = ImageDraw.Draw(m)
    d.polygon(c.p(edge), fill=255)
    for x, y in [(0.2, 0.74), (0.72, 0.68), (0.5, 0.82)]:
        d.polygon(c.p([(x + math.cos(j) * 0.03 * rnd.uniform(0.5, 1.3), (y + math.sin(j) * 0.03 * rnd.uniform(0.6, 1.4)) * t) for j in range(6)]), fill=0)
    im.putalpha(ImageChops.multiply(im.getchannel("A"), m))
    return im.resize((w, h), Image.LANCZOS)


def mask(w, h):
    c = Cell(w, h, WHITE)
    face(c, 0.5, 0.56, 0.72)
    return c.wear(16, 0.008).out()


def single(size, fn):
    c = Cell(size, size)
    fn(c)
    return c.wear(7, 0.014, True).out()


def words(w, h, font, col, holes=10):
    c = Cell(w, h)
    c.text("PMC", font, (0.02, 0.02, 0.98, h / w - 0.02), col)
    return c.wear(holes, 0.006, True).out()


def crown(w, h):
    """Corona dorada con las letras debajo, como en la espalda del abrigo."""
    c = Cell(w, h)
    for s in (-1, 1):
        c.line([(0.5 + s * x, y) for x, y in [(0.25, 0.4), (0.36, 0.3), (0.35, 0.19), (0.24, 0.16), (0.12, 0.24), (0.1, 0.4)]], 0.032, GOLD)
        for x, y in [(0.37, 0.26), (0.31, 0.165), (0.18, 0.18)]:
            c.dot(0.5 + s * x, y, 0.028, GOLD)
    c.line([(0.5, 0.14), (0.5, 0.4)], 0.05, GOLD)
    c.dot(0.5, 0.15, 0.04, GOLD)
    c.line([(0.5, 0.03), (0.5, 0.13)], 0.026, GOLD)
    c.line([(0.455, 0.07), (0.545, 0.07)], 0.026, GOLD)
    c.poly([(0.22, 0.4), (0.5, 0.375), (0.78, 0.4), (0.76, 0.5), (0.5, 0.475), (0.24, 0.5)], GOLD)
    for x in (0.32, 0.5, 0.68):
        c.dot(x, 0.447 if x != 0.5 else 0.43, 0.02, (40, 30, 14))
    c.text("PMC", "DejaVuSerif-Bold.ttf", (0.1, 0.58, 0.9, 0.9), GOLD)
    return c.out()


def alien(w, h, drips=False, hollow=False):
    c = Cell(w, h)
    head = arc(0.5, 0.42, 0.42, 0.39, math.pi * 1.06, math.pi * 1.94) + [(0.9, 0.52), (0.78, 0.76), (0.6, 0.97), (0.5, 1.02), (0.4, 0.97), (0.22, 0.76), (0.1, 0.52)]
    c.poly(head, LIME)
    if hollow:
        c.poly([(0.5 + (x - 0.5) * 0.83, 0.53 + (y - 0.53) * 0.85) for x, y in head], (10, 12, 10))
    for s in (-1, 1):
        q = [(0.5 + s * x, y) for x, y in [(0.06, 0.74), (0.1, 0.6), (0.2, 0.5), (0.33, 0.47), (0.32, 0.58), (0.24, 0.69), (0.13, 0.75)]]
        c.poly(q, LIME if hollow else None)
    if drips:
        for x, y, l in [(0.5, 1.0, 0.24), (0.38, 0.94, 0.13), (0.63, 0.92, 0.1)]:
            c.line([(x, y), (x, y + l)], 0.035, LIME)
            c.dot(x, y + l, 0.027, LIME, 0.04)
    return c.out()


def space(w, h):
    """Cristal del casco: negro con estrellas."""
    c = Cell(w, h, (5, 6, 9))
    t = h / w
    for _ in range(330):
        v = rnd.randrange(90, 240)
        c.dot(rnd.random(), rnd.random() * t, rnd.uniform(0.0007, 0.002), (v, v, min(255, v + 12)))
    for x, y, r in [(0.43, 0.2, 0.05), (0.55, 0.35, 0.026), (0.36, 0.42, 0.022), (0.62, 0.16, 0.02), (0.7, 0.3, 0.024), (0.28, 0.25, 0.02), (0.49, 0.5, 0.016)]:
        for a, b in ((r, r * 0.09), (r * 0.09, r)):
            c.poly([(x - a, y), (x, y - b), (x + a, y), (x, y + b)], (244, 246, 255))
        c.dot(x, y, r * 0.16, (255, 255, 255))
    return c.out()


def save(name, cells, size=1024):
    atlas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for (x, y), im in cells.items():
        atlas.paste(im, (x, y))
    # El color sigue por debajo del borde transparente, para que no salga un reborde negro.
    a = np.asarray(atlas).astype(float)
    rgb, al = a[..., :3] * (a[..., 3:] / 255), a[..., 3] / 255
    for _ in range(4):
        w = al.copy()
        s = rgb.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            w += np.roll(al, (dy, dx), (0, 1))
            s += np.roll(rgb, (dy, dx), (0, 1))
        n = al < 0.99
        rgb[n] = (s / np.maximum(w, 1e-4)[..., None])[n] * np.minimum(w, 1)[n][:, None]
        al = np.where(n, np.minimum(w, 1), al)
    a[..., :3] = np.clip(rgb / np.maximum(al, 1e-4)[..., None], 0, 255)
    path = os.path.join(OUT, name)
    Image.fromarray(a.astype("uint8")).save(path, optimize=True)
    print(path, os.path.getsize(path) // 1024, "KB")


save("payaso_marcas.png", {
    (8, 8): mask(360, 400), (376, 8): mini(256), (640, 8): single(160, lambda c: star(c, 0.5, 0.54, 0.5, RED)), (808, 8): single(160, lambda c: star(c, 0.5, 0.54, 0.5, BLUE)),
    (640, 176): words(200, 84, "DejaVuSans-Bold.ttf", INK), (848, 176): single(120, lambda c: c.poly([(0.5, 0), (0.86, 0.5), (0.5, 1), (0.14, 0.5)], RED)),
    (376, 272): spiral(256), (640, 312): stripes(240, 200, YELLOW, RED, 5), (8, 416): stripes(240, 280, WHITE, RED, 4, 0.12), (256, 536): stripes(240, 280, WHITE, BLUE, 4, -0.1),
    (8, 704): diamonds(240, 300), (504, 536): polka(400, 480),
})
save("peaky_marcas.png", {(8, 8): crown(400, 376)}, 512)
save("alien_marcas.png", {
    (8, 8): alien(240, 250), (256, 8): alien(240, 310, True), (504, 8): alien(240, 250, False, True), (752, 8): words(240, 84, "DejaVuSans-Bold.ttf", LIME), (8, 336): space(1000, 420),
})
