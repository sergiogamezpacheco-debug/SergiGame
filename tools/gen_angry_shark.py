"""Marcas pintadas y textura de blindaje de la skin Angry Shark, a partir de la imagen de referencia de Sergio.

    python3 tools/gen_angry_shark.py <referencia.png>      (necesita Pillow y numpy)

Crea en assets/textures/skins/:
  angry_shark_marcas.png    1024x1024 con transparencia: fauces, letras, tiburón de la espalda, triángulo...
                            Las casillas están en AngryShark.MARKS.
  angry_shark_blindaje.png  512x512, gris: arañazos y manchas que se multiplican por el color de cada placa.
Las fauces, las letras y el tiburón se recortan de la propia referencia; el resto se dibuja con el mismo desgaste.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "skins")
rng = np.random.default_rng(11)
WHITE, RED, BLACK = (214, 214, 210), (168, 26, 30), (15, 15, 17)


def crop(ref, box, size, turn=0.0):
    im = ref.crop(box)
    k = max(size[0] / im.width, size[1] / im.height) * 1.0
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    return im.rotate(turn, Image.BICUBIC) if turn else im


def paint_mask(im):
    """Pintura blanca o roja sobre la placa verde oscura."""
    a = np.asarray(im).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    white = np.clip((a.min(axis=2) - 88) / 50, 0, 1)
    red = np.clip((r - np.maximum(g, b) - 38) / 34, 0, 1)
    return np.maximum(white, red)


def with_alpha(im, alpha):
    out = im.convert("RGBA")
    out.putalpha(Image.fromarray((np.clip(alpha, 0, 1) * 255).astype(np.uint8)))
    return out


def polygon_mask(size, pts, ss=4):
    m = Image.new("L", (size[0] * ss, size[1] * ss), 0)
    ImageDraw.Draw(m).polygon([(x * ss, y * ss) for x, y in pts], fill=255)
    return np.asarray(m.resize(size, Image.LANCZOS)) / 255.0


def noise(h, w, cell):
    g = rng.random((h // cell + 2, w // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC))


def worn(im, amount=0.5):
    """Desconchones y manchas en una marca dibujada."""
    a = np.asarray(im).astype(float)
    h, w = a.shape[:2]
    n = noise(h, w, 6) * 0.6 + noise(h, w, 2) * 0.4
    dirt = noise(h, w, 24)
    a[..., :3] *= (0.80 + 0.20 * dirt + 0.10 * (n - 0.5))[..., None]
    a[..., 3] *= np.clip((n - 0.24 * amount - 0.06) * 14, 0, 1)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def drawn(size, polys, ss=4):
    im = Image.new("RGBA", (size[0] * ss, size[1] * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for pts, col in polys:
        d.polygon([(x * ss, y * ss) for x, y in pts], fill=(*col, 255))
    return im.resize(size, Image.LANCZOS)


def jaw():
    """Mascarilla del casco desplegada, de oreja a oreja: dientes de arriba, garganta negra, encía y dientes de abajo."""
    w, h = 512, 224
    polys = [([(0, 0), (w, 0), (w, h), (0, h)], BLACK)]
    # Encía roja, más alta en el centro de cada lado
    gum = [(0, 150)] + [(x, 128 + 14 * np.cos(x / w * np.pi * 4) + rng.uniform(-4, 4)) for x in range(16, w, 16)] + [(w, 150), (w, h), (0, h)]
    polys.append((gum, RED))
    up = [0, 46, 92, 140, 190, 256, 322, 372, 420, 466, 512]
    deep = [44, 58, 70, 84, 112, 112, 84, 70, 58, 44]
    for i in range(10):
        a, b = up[i], up[i + 1]
        lean = (256 - (a + b) / 2) * 0.05
        polys.append(([(a, 0), (b, 0), (b, 16), ((a + b) / 2 + lean, deep[i]), (a, 16)], WHITE))
        polys.append(([(a - 1, 14), (a + 1, 14), (a + 1, 0), (a - 1, 0)], BLACK))
    low = [0, 40, 84, 130, 178, 224, 288, 334, 382, 428, 472, 512]
    tall = [150, 144, 138, 134, 136, 158, 136, 134, 138, 144, 150]
    for i in range(11):
        a, b = low[i], low[i + 1]
        polys.append(([(a, h), (a, 200), ((a + b) / 2, tall[i] + 8), (b, 200), (b, h)], WHITE))
    im = np.asarray(worn(drawn((w, h), polys), 0.0)).copy()
    # Desconchones: se ve el negro de debajo, no se transparenta
    n = noise(h, w, 5) * 0.6 + noise(h, w, 2) * 0.4
    k = np.clip((n - 0.2) * 12, 0.12, 1)[..., None]
    im[..., :3] = im[..., :3] * k + np.array(BLACK) * (1 - k)
    im[..., 3] = 255
    return Image.fromarray(im, "RGBA")


def marks(ref):
    atlas = Image.new("RGBA", (1024, 1024), (*BLACK, 0))

    def put(im, x, y):
        atlas.paste(im, (x, y))
    # Fauces (640x360): la forma entera, con la garganta negra y su borde.
    maw = crop(ref, (1335, 250, 1655, 430), (640, 360))
    shape = [(50, 270), (84, 222), (150, 166), (240, 108), (330, 66), (420, 34), (500, 18), (546, 14), (566, 24), (632, 40), (634, 56), (600, 92), (560, 132), (500, 180), (420, 258), (346, 334), (300, 334), (210, 334), (140, 354), (104, 352), (80, 300)]
    a = polygon_mask(maw.size, shape)
    a[:, 628:] = 0
    put(with_alpha(maw, a), 0, 0)
    # Letras, enderezadas. Se deja un margen y se recorta lo que no es pintura.
    txt = crop(ref, (1398, 48, 1586, 190), (376, 284), -6.5)
    m = paint_mask(txt)
    keep = polygon_mask(txt.size, [(18, 20), (340, 16), (345, 250), (18, 262)])
    put(with_alpha(txt, m * keep), 644, 0)
    pmc = crop(ref, (1432, 505, 1558, 565), (252, 120))
    m = paint_mask(pmc)
    m[:14, :40] = 0
    put(with_alpha(pmc, m), 644, 290)
    # Tiburón de la espalda (se amplía y se afila)
    sh = crop(ref, (688, 165, 814, 285), (378, 360)).filter(ImageFilter.UnsharpMask(4, 120, 2))
    m = paint_mask(sh)
    body = polygon_mask(sh.size, [(8, 168), (110, 100), (140, 70), (186, 90), (270, 40), (345, 14), (340, 90), (300, 170), (230, 190), (215, 330), (150, 300), (100, 240), (90, 190)])
    mouth = polygon_mask(sh.size, [(126, 170), (160, 150), (230, 130), (262, 100), (290, 96), (300, 130), (262, 190), (206, 262), (190, 270), (166, 226), (132, 214)])
    red = polygon_mask(sh.size, [(160, 330), (180, 290), (330, 130), (372, 120), (372, 190), (240, 330)])
    put(with_alpha(sh, np.maximum(m * np.maximum(body, red), mouth)), 0, 372)
    put(jaw(), 384, 372 + 40)
    # Triángulo (contorno), galones y rayas rojas
    tri = drawn((120, 120), [([(60, 6), (114, 108), (6, 108)], WHITE)])
    hole = polygon_mask((120, 120), [(60, 42), (86, 92), (34, 92)])
    t = np.asarray(tri).copy()
    t[..., 3] = (t[..., 3] * (1 - hole)).astype(np.uint8)
    put(worn(Image.fromarray(t, "RGBA"), 0.6), 900, 290)
    put(worn(drawn((180, 260), [([(0, 90 + k * 62), (0, 58 + k * 62), (180, -40 + k * 62), (180, -8 + k * 62)], WHITE) for k in range(4)]), 0.7), 0, 740)
    put(worn(drawn((200, 200), [([(10 + k * 66, 196), (110 + k * 66, 4), (146 + k * 66, 4), (46 + k * 66, 196)], RED) for k in range(2)]), 0.9), 190, 740)
    return atlas


def armour():
    n = 512
    v = np.full((n, n), 0.86)
    for cell, amp in ((64, 0.16), (16, 0.10), (4, 0.10), (2, 0.05)):
        g = rng.random((n // cell, n // cell))
        g = np.pad(g, 1, mode="wrap").astype(np.float32)        # que encaje al repetirse
        big = np.asarray(Image.fromarray(g).resize(((n // cell + 2) * cell,) * 2, Image.BICUBIC))[cell:-cell, cell:-cell]
        v += (big - 0.5) * amp * 2
    im = Image.new("L", (n * 2, n * 2), 0)
    d = ImageDraw.Draw(im)
    dark = Image.new("L", (n * 2, n * 2), 0)
    dd = ImageDraw.Draw(dark)
    for _ in range(150):
        x, y = rng.integers(40, n * 2 - 40, 2)
        a, l = rng.uniform(0, np.pi * 2), rng.uniform(6, 60) * rng.random()
        pts = [(x, y), (x + np.cos(a) * l, y + np.sin(a) * l), (x + np.cos(a + 0.3) * l * 1.5, y + np.sin(a + 0.3) * l * 1.5)]
        (d if rng.random() < 0.6 else dd).line(pts, fill=int(rng.uniform(90, 230)), width=int(rng.integers(1, 4)))
    for _ in range(70):
        x, y = rng.integers(20, n * 2 - 20, 2)
        r = rng.uniform(2, 7)
        dd.polygon([(x + np.cos(t) * r * rng.uniform(0.5, 1.4), y + np.sin(t) * r * rng.uniform(0.5, 1.4)) for t in np.linspace(0, 6.0, 7)], fill=200)
    small = lambda q: np.asarray(q.resize((n, n), Image.LANCZOS)) / 255.0
    v = v * (1 - 0.6 * small(dark)) + small(im) * 0.75
    return Image.fromarray((np.clip(v / 1.7, 0, 1) * 255).astype(np.uint8)).convert("RGB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    marks(Image.open(sys.argv[1]).convert("RGB")).save(os.path.join(OUT, "angry_shark_marcas.png"))
    armour().save(os.path.join(OUT, "angry_shark_blindaje.png"))
