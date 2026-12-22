#!/usr/bin/env python3
"""Genera assets/textures/impactos.png: atlas 4x4 (celdas de 128) con las siluetas de manchas
y salpicaduras que usa scripts/game/gore.gd.

  RGB = sombreado en gris (el color lo pone el material)
  A   = distancia al borde: 0,3 en el contorno y sube hacia dentro. Subiendo el umbral de
        recorte, la mancha se encoge desde los hilos finos sin usar transparencias.

Celdas: 0-5 manchas · 6-7 chorretones de pared · 8-10 abanicos (salen hacia +x)
        11 corte · 12-13 descarga/chispazo · 14 espuma · 15 quemadura
Uso:  python3 tools/gen_gore.py
"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

C, SS = 128, 4
N = C * SS
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "impactos.png")


class Cell:
    def __init__(self, seed):
        self.r = random.Random(seed)
        self.im = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts):
        self.d.polygon([(N / 2 + x * N / 2, N / 2 - y * N / 2) for x, y in pts], fill=255)

    def blob(self, x, y, rad, sides=8, jitter=0.3, sx=1.0, rot=0.0):
        """Gota facetada (polígono irregular), estirada sx en la dirección rot."""
        pts = []
        for i in range(sides):
            a = i / sides * math.tau + self.r.uniform(-0.2, 0.2)
            k = rad * self.r.uniform(1 - jitter, 1 + jitter * 0.4)
            px, py = math.cos(a) * k * sx, math.sin(a) * k
            pts.append((x + px * math.cos(rot) - py * math.sin(rot), y + px * math.sin(rot) + py * math.cos(rot)))
        self.poly(pts)

    def ray(self, a, r0, r1, w, drop=True, x=0.0, y=0.0):
        """Hilo en punta que sale del centro, a veces con una gota suelta al final."""
        c, s = math.cos(a), math.sin(a)
        bend = self.r.uniform(-0.06, 0.06)
        mid = (r0 + r1) / 2
        self.poly([(x + c * r0 - s * w, y + s * r0 + c * w), (x + c * mid - s * (w * 0.55 + bend), y + s * mid + c * (w * 0.55 + bend)),
                   (x + c * r1, y + s * r1), (x + c * mid + s * (w * 0.55 - bend), y + s * mid - c * (w * 0.55 - bend)), (x + c * r0 + s * w, y + s * r0 - c * w)])
        if drop:
            rr = min(r1 + self.r.uniform(0.04, 0.12), 0.88)
            self.blob(x + c * rr, y + s * rr, w * self.r.uniform(0.5, 0.95), 6, 0.2, 1.5, a)


def splat(seed):
    c = Cell(seed)
    r = c.r
    c.blob(0, 0, r.uniform(0.34, 0.46), 11, 0.35, r.uniform(1.0, 1.35), r.uniform(0, 3))
    n = r.randint(8, 13)
    for i in range(n):
        a = i / n * math.tau + r.uniform(-0.25, 0.25)
        c.ray(a, 0.2, r.uniform(0.45, 0.84), r.uniform(0.05, 0.11), r.random() < 0.65)
    for _ in range(r.randint(6, 11)):
        a, d = r.uniform(0, math.tau), r.uniform(0.55, 0.86)
        c.blob(math.cos(a) * d, math.sin(a) * d, r.uniform(0.02, 0.05), 6)
    return c


def drip(seed):
    c = Cell(seed)
    r = c.r
    c.blob(0, 0.42, 0.34, 11, 0.35, 1.3)
    for i in range(9):
        c.ray(r.uniform(-0.2, math.pi + 0.2), 0.12, r.uniform(0.32, 0.5), r.uniform(0.04, 0.08), True, 0, 0.42)
    for _ in range(6):
        x, w, y1 = r.uniform(-0.38, 0.38), r.uniform(0.025, 0.05), r.uniform(-0.85, 0.0)
        c.poly([(x - w, 0.4), (x + w, 0.4), (x + w * 0.55, y1), (x - w * 0.55, y1)])
        c.blob(x, y1, w * 1.35, 7, 0.15)
    return c


def spray(seed):
    c = Cell(seed)
    r = c.r
    c.blob(-0.72, 0, 0.17, 8)
    for _ in range(12):
        a = r.gauss(0, 0.3)
        c.ray(a, 0.0, r.uniform(0.6, 1.45), r.uniform(0.045, 0.1), False, -0.75, 0)
    for _ in range(20):
        a, d = r.gauss(0, 0.32), r.uniform(0.7, 1.55)
        c.blob(min(-0.75 + math.cos(a) * d, 0.86), max(-0.86, min(0.86, math.sin(a) * d)), r.uniform(0.02, 0.06), 6, 0.3, 1.7, a)
    return c


def slash(seed):
    c = Cell(seed)
    r = c.r
    top, bot = [], []
    for i in range(15):
        x = -0.9 + i * 0.1286
        arc = 0.22 * (1 - x * x)
        w = 0.13 * (1 - (x / 0.92) ** 2) + 0.004
        top.append((x, arc + w * r.uniform(0.7, 1.3)))
        bot.append((x, arc - w * r.uniform(0.6, 1.2)))
    c.poly(top + bot[::-1])
    for _ in range(12):
        x = r.uniform(-0.7, 0.8)
        c.ray(r.uniform(0.3, 1.1), 0.0, r.uniform(0.2, 0.45), 0.035, True, x, 0.22 * (1 - x * x))
    return c


def bolt(seed):
    c = Cell(seed)
    r = c.r
    c.blob(0, 0, 0.17, 7, 0.4)
    n = 8
    for i in range(n):
        a, d, w = i / n * math.tau + r.uniform(-0.3, 0.3), 0.1, 0.055
        x, y = math.cos(a) * d, math.sin(a) * d
        end = r.uniform(0.6, 0.92)
        while d < end:
            step = r.uniform(0.12, 0.2)
            a2 = a + r.uniform(-0.75, 0.75)
            x2, y2 = x + math.cos(a2) * step, y + math.sin(a2) * step
            nx, ny = -math.sin(a2), math.cos(a2)
            w2 = max(w * 0.76, 0.014)
            if max(abs(x2), abs(y2)) > 0.9:
                break
            c.poly([(x + nx * w, y + ny * w), (x2 + nx * w2, y2 + ny * w2), (x2 - nx * w2, y2 - ny * w2), (x - nx * w, y - ny * w)])
            x, y, w, d = x2, y2, w2, d + step
    return c


def foam(seed):
    c = Cell(seed)
    r = c.r
    for _ in range(26):
        a, d = r.uniform(0, math.tau), abs(r.gauss(0, 0.33))
        c.blob(math.cos(a) * min(d, 0.68), math.sin(a) * min(d, 0.68), r.uniform(0.07, 0.19) * (1.15 - min(d, 0.7)), 9, 0.08)
    return c


def scorch(seed):
    c = Cell(seed)
    r = c.r
    c.blob(0, 0, 0.5, 14, 0.3)
    for i in range(22):
        c.ray(i / 22 * math.tau + r.uniform(-0.1, 0.1), 0.25, r.uniform(0.55, 0.9), r.uniform(0.04, 0.08), False)
    return c


def bake(cell, seed, depth):
    m = np.asarray(cell.im.resize((C, C), Image.BOX), np.float32) / 255.0
    m[[0, 1, 2, -1, -2, -3], :] = 0
    m[:, [0, 1, 2, -1, -2, -3]] = 0
    # Distancia hacia dentro: erosiones sucesivas de un píxel (contorno suavizado en la primera).
    ins = np.zeros_like(m)
    e = Image.fromarray((m * 255).astype(np.uint8))
    for _ in range(depth):
        ins += np.asarray(e, np.float32) / 255.0
        e = e.filter(ImageFilter.MinFilter(3))
    a = np.where(ins > 0.5, 0.3 + 0.7 * (ins - 0.5) / (depth - 0.5), 0.6 * ins)
    # Sombreado: facetas grandes, reborde oscuro y brillo arriba a la izquierda.
    rng = np.random.default_rng(seed)
    pts = rng.random((26, 2)) * C
    yy, xx = np.mgrid[0:C, 0:C]
    facet = rng.uniform(0.74, 1.0, 26)[np.argmin((xx[..., None] - pts[:, 0]) ** 2 + (yy[..., None] - pts[:, 1]) ** 2, axis=2)]
    soft = np.asarray(Image.fromarray((np.clip(ins / depth, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255
    gy, gx = np.gradient(soft)
    g = facet * (0.72 + 0.28 * np.clip(ins / 3.0, 0, 1)) + np.clip((gx + gy) * 2.2, -0.2, 0.3)
    g = np.clip(g, 0.35, 1.0)
    return np.dstack([g, g, g, np.clip(a, 0, 1)])


def main():
    cells = [splat(11 + i) for i in range(6)] + [drip(31), drip(32)] + [spray(41 + i) for i in range(3)] \
        + [slash(51), bolt(61), bolt(62), foam(71), scorch(81)]
    out = np.zeros((C * 4, C * 4, 4), np.float32)
    for i, c in enumerate(cells):
        y, x = i // 4 * C, i % 4 * C
        out[y:y + C, x:x + C] = bake(c, 100 + i, 12)
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(OUT)


if __name__ == "__main__":
    main()
