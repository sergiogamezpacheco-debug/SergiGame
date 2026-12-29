"""Marcas pintadas y tela de la skin Reactor Nuclear, según la imagen de referencia de Sergio.

    python3 tools/gen_reactor.py      (necesita Pillow y numpy)

Crea assets/textures/skins/reactor_marcas.png (1024x1024 con transparencia). Casillas en ReactorMesh.MARKS.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "skins", "reactor_marcas.png")
GREEN = (163, 255, 0)
DARK = (13, 14, 13)
YELLOW = (246, 190, 14)
SS = 4
rnd = random.Random(11)


def layer(w, h, fill=(0, 0, 0, 0)):
    im = Image.new("RGBA", (w * SS, h * SS), fill)
    return im, ImageDraw.Draw(im)


def done(im):
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)


def worn(im, amount=26, size=5):
    """Desconchones: quita motas del borde de la pintura."""
    a = im.getchannel("A")
    d = Image.new("L", im.size, 255)
    dr = ImageDraw.Draw(d)
    for _ in range(amount):
        x, y = rnd.randrange(im.width), rnd.randrange(im.height)
        r = rnd.uniform(0.3, 1.0) * size * SS
        pts = [(x + math.cos(t) * r * rnd.uniform(0.3, 1), y + math.sin(t) * r * rnd.uniform(0.3, 1)) for t in [k * math.tau / 7 for k in range(7)]]
        dr.polygon(pts, fill=0)
    im.putalpha(ImageChops.multiply(a, d))
    return im


def trefoil(size, col, drips=False, wear=22):
    h = int(size * 1.2) if drips else size
    im, d = layer(size, h)
    c = size * SS / 2
    r = c * 0.96
    for k in range(3):
        a = 90 + k * 120                       # una pala abajo y dos arriba, como en la imagen
        d.pieslice([c - r, c - r, c + r, c + r], a - 30, a + 30, fill=(*col, 255))
    hole = r * 0.3
    d.ellipse([c - hole, c - hole, c + hole, c + hole], fill=(0, 0, 0, 0))
    dot = r * 0.19
    d.ellipse([c - dot, c - dot, c + dot, c + dot], fill=(*col, 255))
    im = worn(im, wear, size * 0.022)
    if drips:
        d = ImageDraw.Draw(im)
        for x, y0, l in [(0.42, 0.93, 0.13), (0.5, 0.95, 0.22), (0.58, 0.93, 0.09), (0.2, 0.42, 0.24), (0.84, 0.4, 0.18)]:
            w = size * SS * 0.012
            x, y0, y1 = x * size * SS, y0 * size * SS, (y0 + l) * size * SS
            d.line([x, y0, x, y1], fill=(*col, 255), width=int(w * 1.6))
            d.ellipse([x - w * 1.3, y1 - w, x + w * 1.3, y1 + w * 2.2], fill=(*col, 255))
    return done(im)


def pmc(w, h):
    """Letras anchas de esquinas cortadas."""
    im, d = layer(w, h)
    u = w * SS / 11.0
    t = u * 0.95
    y0, y1 = 0.06 * h * SS, 0.94 * h * SS
    m = (y0 + y1) / 2 + t * 0.35
    cut = u * 0.55
    f = (*GREEN, 255)
    x = 0.1 * u
    e = x + 3.1 * u
    d.polygon([(x, y0), (e - cut, y0), (e, y0 + cut), (e, m - cut), (e - cut, m), (x + t, m), (x + t, y1), (x, y1)], fill=f)
    d.rectangle([x + t, y0 + t * 0.85, e - t, m - t * 0.85], fill=(0, 0, 0, 0))
    x = 3.75 * u
    e = x + 3.7 * u
    c = (x + e) / 2
    d.polygon([(x, y1), (x, y0), (x + t, y0), (c, y0 + 1.5 * u), (e - t, y0), (e, y0), (e, y1), (e - t, y1), (e - t, y0 + 1.55 * u), (c, y0 + 2.9 * u), (x + t, y0 + 1.55 * u), (x + t, y1)], fill=f)
    x = 8.0 * u
    e = x + 2.9 * u
    d.polygon([(x + cut, y0), (e, y0), (e, y0 + t), (x + t, y0 + t), (x + t, y1 - t), (e, y1 - t), (e, y1), (x + cut, y1), (x, y1 - cut), (x, y0 + cut)], fill=f)
    return done(worn(im, 16, 2.2))


def hazard(w, h):
    im, d = layer(w, h, (*DARK, 255))
    step = h * SS * 0.92
    x = -h * SS
    while x < w * SS + h * SS:
        d.polygon([(x, h * SS), (x + step * 0.5, h * SS), (x + step * 0.5 + h * SS * 0.8, 0), (x + h * SS * 0.8, 0)], fill=(*YELLOW, 255))
        x += step
    d = ImageDraw.Draw(im)
    for _ in range(90):
        x, y, r = rnd.randrange(im.width), rnd.randrange(im.height), rnd.uniform(1, 5) * SS
        d.line([x, y, x + r * rnd.uniform(-2, 2), y + r], fill=(38, 34, 22, 255), width=int(rnd.uniform(0.6, 1.6) * SS))
    return done(im)


def cloth(w, h):
    """Tela rota: gris muy oscuro con pliegues, símbolo que chorrea y el borde roto encendido en verde."""
    k = 2
    W, H = w * k, h * k
    pts = [(0.03 * W, 0), (0.97 * W, 0), (0.985 * W, 0.3 * H)]
    n = 15
    for i in range(n + 1):
        t = i / n
        x = (1.0 - t) * W * 0.99 + W * 0.005
        base = 0.985 - 0.2 * abs(t - 0.62) - 0.05 * math.sin(t * 9)
        pts.append((x, H * (base - (0.13 if i % 2 else 0.0) * rnd.uniform(0.6, 1.25))))
    pts += [(0.05 * W, 0.62 * H), (0.0, 0.5 * H), (0.035 * W, 0.36 * H)]
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.polygon(pts, fill=255)
    for x, y, r in [(0.17, 0.74, 0.03), (0.77, 0.79, 0.026), (0.9, 0.62, 0.018)]:
        d.polygon([((x + math.cos(a) * r * rnd.uniform(0.5, 1.3)) * W, (y + math.sin(a) * r * 1.7 * rnd.uniform(0.6, 1.2)) * H) for a in [j * math.tau / 9 for j in range(9)]], fill=0)
    xx, yy = np.meshgrid(np.linspace(0, 1, W), np.linspace(0, 1, H))
    fold = np.sin(xx * 23 + yy * 2.2) * 0.5 + np.sin(xx * 41 - yy * 3.0) * 0.25
    noise = np.random.default_rng(4).normal(0, 1, (H, W))
    v = 34 + 9 * fold + 2.6 * noise - 6 * yy
    rgb = np.stack([v, v * 1.0, v * 1.02], -1)
    # Cerca del borde de abajo y de los lados la tela arde en verde.
    pad = Image.new("L", (W, H + 60 * k), 255)
    pad.paste(mask, (0, 60 * k))
    near = 1.0 - np.asarray(pad.filter(ImageFilter.GaussianBlur(7 * k)).crop((0, 60 * k, W, H + 60 * k)), float) / 255.0
    rough = np.asarray(Image.fromarray((np.random.default_rng(8).random((h // 6, w // 6)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC), float) / 255.0
    g = np.clip((near * (0.7 + 0.9 * rough) - 0.17) * 5.0, 0, 1) * np.clip((yy - 0.12) * 5, 0.0, 1)
    rgb = rgb * (1 - g[..., None]) + np.array(GREEN) * g[..., None]
    im = Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).convert("RGBA")
    im.putalpha(mask)
    im = im.resize((w, h), Image.LANCZOS)
    s = trefoil(int(w * 0.5), GREEN, True, 34)
    im.alpha_composite(s, (int(w * 0.25), int(h * 0.36)))
    return im


def glass(w, h):
    """Líquido del reactor: más claro en el centro, con vetas y burbujas (sigue al dar la vuelta)."""
    xx, yy = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    v = 0.8 + 0.1 * np.sin(xx * math.tau * 3 + np.sin(yy * 9) * 1.3) + 0.07 * np.sin(xx * math.tau * 7 - yy * 13)
    v *= 1.0 - 0.3 * np.abs(yy - 0.5) ** 1.5 * 2
    rgb = np.stack([163 * v + 26 * np.clip(v - 0.8, 0, 1) * 4, 255 * np.clip(v * 1.06, 0, 1), 26 * v], -1)
    im = Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).convert("RGBA")
    d = ImageDraw.Draw(im)
    for _ in range(46):
        x, y, r = rnd.randrange(8, w - 8), rnd.randrange(6, h - 6), rnd.uniform(1.2, 4.5)
        d.ellipse([x - r, y - r, x + r, y + r], outline=(226, 255, 150, 255))
    for cx in (w // 4, 3 * w // 4):
        s = trefoil(int(h * 0.62), DARK, False, 8)
        im.alpha_composite(s, (cx - s.width // 2, h // 2 - s.height // 2))
    return im


atlas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
for (x, y), im in {
    (8, 8): trefoil(240, GREEN), (264, 8): trefoil(240, GREEN, True), (520, 8): trefoil(240, DARK), (776, 8): pmc(240, 92),
    (8, 312): hazard(496, 112), (8, 440): glass(496, 200), (520, 312): cloth(420, 690),
}.items():
    atlas.paste(im, (x, y))
# El color sigue por debajo del borde transparente, para que no salga un reborde negro.
a = np.asarray(atlas).copy()
solid = Image.fromarray(a).convert("RGBA")
wide = solid
for _ in range(4):
    wide = Image.alpha_composite(wide.filter(ImageFilter.BoxBlur(2)), solid)
w = np.asarray(wide).astype(float)
m = a[..., 3:4] / 255.0
a[..., :3] = (w[..., :3] * (1 - m) + a[..., :3] * m).astype("uint8")
Image.fromarray(a).save(OUT, optimize=True)
print(OUT, os.path.getsize(OUT) // 1024, "KB")
