"""Marcas pintadas de la skin del unicornio, a partir de la imagen de referencia de Sergio.

    python3 tools/gen_unicornio.py <referencia.png>      (necesita Pillow y numpy)

Crea assets/textures/skins/unicornio_marcas.png (1024x1024 con transparencia). Casillas en UnicornMesh.MARKS.
La cabeza de unicornio, las letras PMC y el llavero se recortan de la referencia; los arcoíris, los corazones y las
estrellas se dibujan con sus mismos colores, porque en la imagen salen cortados por las placas.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "skins", "unicornio_marcas.png")
BANDS = [(246, 62, 122), (252, 158, 66), (250, 232, 74), (120, 214, 116), (44, 200, 242), (92, 108, 236)]
SS = 4


def cut(ref, box, scale, pts):
    """Recorte ampliado y afilado, con la silueta que marcan los puntos (en píxeles de la referencia)."""
    im = ref.crop(box)
    size = (round(im.width * scale), round(im.height * scale))
    im = im.resize(size, Image.LANCZOS).filter(ImageFilter.UnsharpMask(3, 90, 2))
    m = Image.new("L", (size[0] * 2, size[1] * 2), 0)
    ImageDraw.Draw(m).polygon([((x - box[0]) * scale * 2, (y - box[1]) * scale * 2) for x, y in pts], fill=255)
    out = im.convert("RGBA")
    out.putalpha(m.resize(size, Image.LANCZOS))
    return out


def canvas(w, h):
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def done(im):
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)


def outlined(pts, w, h, fill, line, width):
    im, d = canvas(w, h)
    p = [(x * SS, y * SS) for x, y in pts]
    d.polygon(p, fill=(*fill, 255))
    d.line(p + p[:2], fill=(*line, 255), width=width * SS, joint="curve")
    return im, d


def heart(w=128, h=120):
    pts = []
    for i in range(60):
        t = i / 60 * math.tau
        x, y = 16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((w / 2 + x * 3.55, h * 0.44 - y * 3.4))
    im, d = outlined(pts, w, h, (250, 62, 158), (206, 14, 112), 6)
    d.ellipse([34 * SS, 24 * SS, 52 * SS, 38 * SS], fill=(255, 128, 194, 255))
    return done(im)


def star(w=128, h=128):
    pts = []
    for i in range(10):
        r, a = (54 if i % 2 == 0 else 27), i / 10 * math.tau - math.pi / 2
        pts.append((w / 2 + math.cos(a) * r, h * 0.53 + math.sin(a) * r))
    im, _ = outlined(pts, w, h, (255, 224, 104), (236, 142, 72), 7)
    return done(im)


def cloud(d, x, y, k):
    puffs = [(-40, 6, 24), (-16, -10, 30), (18, -8, 28), (42, 8, 22), (10, 14, 26), (-18, 16, 24)]
    for grow, col in ((5, (46, 134, 196)), (0, (246, 250, 254))):
        for px, py, r in puffs:
            r = (r + grow) * k
            d.ellipse([(x + px * k - r) * SS, (y + py * k - r) * SS, (x + px * k + r) * SS, (y + py * k + r) * SS], fill=(*col, 255))


def rainbow(w=420, h=290):
    im, d = canvas(w, h)
    cx, cy, r = w / 2, 226, 166
    for i in range(7):
        a = r - i * 16
        col = (206, 24, 96, 255) if i < 0 else ((*BANDS[i], 255) if i < 6 else (0, 0, 0, 0))
        d.pieslice([(cx - a) * SS, (cy - a) * SS, (cx + a) * SS, (cy + a) * SS], 180, 360, fill=col)
    cloud(d, cx - 118, 236, 1.0)
    cloud(d, cx + 118, 236, 1.0)
    return done(im)


def band(w=300, h=180):
    im, d = canvas(w, h)
    for i, c in enumerate(BANDS):
        d.rectangle([0, i * 30 * SS, w * SS, (i * 30 + 30) * SS], fill=(*c, 255))
    return done(im)


def marks(ref):
    atlas = Image.new("RGBA", (1024, 1024), (240, 236, 246, 0))

    def put(im, x, y):
        atlas.paste(im, (x, y))
    put(cut(ref, (660, 380, 765, 525), 3.4, [
        (668, 387), (673, 388), (704, 420), (708, 409), (713, 413), (716, 418), (722, 417), (733, 423), (738, 433), (745, 446), (747, 454),
        (750, 463), (754, 472), (746, 478), (742, 494), (747, 507), (742, 512), (728, 516), (718, 521), (711, 516), (709, 505), (712, 484),
        (701, 483), (692, 486), (683, 482), (675, 473), (673, 463), (676, 456), (683, 450), (686, 440), (681, 434), (684, 427), (690, 424), (676, 402)]), 0, 0)
    put(rainbow(), 370, 0)
    word = ref.crop((459, 480, 541, 516)).resize((336, 148), Image.LANCZOS)
    a = np.asarray(word).astype(float)
    alpha = np.clip((a[..., 0] - a[..., 1] - 60) / 60, 0, 1)
    word = word.convert("RGBA")
    word.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    put(word, 370, 300)
    put(heart(), 720, 304)
    put(star(), 860, 300)
    put(cut(ref, (370, 750, 432, 895), 2.6, [
        (388, 762), (392, 754), (400, 751), (409, 754), (413, 762), (411, 773), (404, 778), (406, 787), (404, 800), (412, 804), (417, 812), (423, 826), (425, 838),
        (423, 847), (418, 851), (420, 862), (418, 876), (415, 884), (413, 893), (403, 890), (392, 892), (390, 882), (392, 872), (393, 860), (384, 858),
        (374, 851), (371, 843), (374, 834), (380, 830), (380, 822), (383, 814), (380, 806), (392, 800), (397, 800), (396, 780), (390, 774)]), 0, 510)
    put(band(), 200, 520)
    return atlas


if __name__ == "__main__":
    marks(Image.open(sys.argv[1]).convert("RGB")).save(OUT)
