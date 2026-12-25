"""Textura de la ropa del Ronin carmesí (assets/textures/ronin.png). Un solo atlas de 1024x1024:
arriba la falda desplegada (el frente en el centro), abajo mangas, chaqueta, sombrero y colores lisos.
Uso: python3 tools/gen_ronin.py"""
import math, random
from PIL import Image, ImageDraw, ImageFilter

S = 2
N = 1024 * S
random.seed(7)
img = Image.new("RGB", (N, N), (214, 212, 216))
d = ImageDraw.Draw(img)

def box(x, y, w, h):
    return x * S, y * S, w * S, h * S

def strokes(x, y, w, h, n, cols, length, width, lean=0.12):
    """Pinceladas verticales de luz y sombra, como en la referencia."""
    for _ in range(n):
        c = random.choice(cols)
        px = x + random.random() * w
        py = y + random.random() * h
        l = length * random.uniform(0.4, 1.2)
        ww = width * random.uniform(0.4, 1.3)
        dx = l * random.uniform(-lean, lean)
        pts = [(px - ww / 2, py), (px + ww / 2, py + l * 0.05), (px + dx + ww * 0.25, py + l), (px + dx, py + l * 0.95)]
        pts = [(min(max(a, x), x + w), min(max(b, y), y + h)) for a, b in pts]
        d.polygon(pts, fill=c)

WHITE = [(236, 234, 238), (246, 245, 248), (224, 221, 228)]
SHADE = [(172, 168, 180), (188, 184, 194), (150, 146, 160)]
INK = (38, 34, 42)
RED = (178, 14, 20)

# ---- falda
x, y, w, h = box(0, 0, 1024, 512)
d.rectangle([x, y, x + w, y + h], fill=(218, 216, 222))
strokes(x, y, w, h, 260, SHADE, 420 * S, 26 * S, 0.05)
strokes(x, y, w, h, 260, WHITE, 380 * S, 26 * S, 0.05)
for i in range(18):      # pliegues
    px = x + w * (i + random.uniform(0.2, 0.8)) / 18
    d.line([(px, y), (px + random.uniform(-14, 14) * S, y + h)], fill=(120, 116, 130), width=2 * S)
# banda gris del bajo con rombos
by = y + h * 0.80
d.rectangle([x, by, x + w, y + h * 0.95], fill=(134, 130, 140))
d.rectangle([x, by, x + w, by + 5 * S], fill=INK)
d.rectangle([x, y + h * 0.94, x + w, y + h], fill=(70, 66, 76))
for i in range(32):
    cx = x + w * (i + 0.5) / 32
    cy = by + h * 0.075
    r = 13 * S
    d.polygon([(cx - r, cy), (cx, cy - r), (cx + r, cy), (cx, cy + r)], outline=(226, 224, 230), width=3 * S)
    if i % 2:
        d.polygon([(cx - r / 2, cy), (cx, cy - r / 2), (cx + r / 2, cy), (cx, cy + r / 2)], fill=INK)
# llamas negras que suben desde la banda (menos en el centro izquierda, donde va la sangre)
px = x
while px < x + w:
    ww = random.uniform(26, 52) * S
    u = (px - x) / w
    hh = random.uniform(0.10, 0.30) * h * (0.35 if 0.36 < u < 0.47 else 1.0)
    t = random.uniform(-0.9, 0.9) * ww
    pts = [(px, by + 2)]
    for k in range(1, 9):
        q = k / 8
        pts.append((px + ww * 0.5 * q + t * q * q, by - hh * q))
    for k in range(7, -1, -1):
        q = k / 8
        pts.append((px + ww * (1 - 0.35 * q) - ww * 0.15 * math.sin(q * 3.1) + t * q * q, by - hh * q * 0.96))
    d.polygon(pts, fill=INK)
    px += ww * 0.72
# sangre: tajos y goterones en el frente
def splash(cx, cy, r, n):
    for _ in range(n):
        a = random.uniform(-1.2, 0.5)
        l = r * random.uniform(0.3, 1.5)
        ww = r * random.uniform(0.05, 0.16)
        ex, ey = cx + math.cos(a) * l, cy + math.sin(a) * l
        nx, ny = -math.sin(a) * ww, math.cos(a) * ww
        d.polygon([(cx + nx, cy + ny), (cx - nx, cy - ny), (ex, ey)], fill=RED)
    for _ in range(n * 2):
        a, l, rr = random.uniform(0, 6.28), r * random.uniform(0.2, 1.4), r * random.uniform(0.02, 0.07)
        ex, ey = cx + math.cos(a) * l, cy + math.sin(a) * l
        d.ellipse([ex - rr, ey - rr, ex + rr, ey + rr], fill=RED)
splash(x + w * 0.50, y + h * 0.66, 70 * S, 12)
splash(x + w * 0.41, y + h * 0.72, 62 * S, 14)
splash(x + w * 0.56, y + h * 0.40, 44 * S, 7)
for i in range(16):
    px = x + w * random.uniform(0.36, 0.47)
    py = y + h * random.uniform(0.56, 0.70)
    d.line([(px, py), (px + random.uniform(-5, 5) * S, py + random.uniform(40, 100) * S)], fill=random.choice([RED, (140, 10, 16), (196, 40, 40)]), width=int(random.uniform(3, 9) * S))

# ---- mangas (v=1 es el puño)
x, y, w, h = box(0, 512, 512, 256)
d.rectangle([x, y, x + w, y + h], fill=(220, 218, 224))
strokes(x, y, w, h, 90, SHADE, 200 * S, 20 * S)
strokes(x, y, w, h, 110, WHITE, 180 * S, 22 * S)
d.rectangle([x, y + h * 0.80, x + w, y + h * 0.985], fill=(196, 192, 200))
d.rectangle([x, y + h * 0.80, x + w, y + h * 0.83], fill=INK)
d.rectangle([x, y + h * 0.96, x + w, y + h], fill=INK)
for i in range(18):
    a, b = x + w * i / 18, x + w * (i + 1) / 18
    d.polygon([(a, y + h * 0.95), ((a + b) / 2, y + h * 0.845), (b, y + h * 0.95)], fill=INK)
# ---- chaqueta
x, y, w, h = box(512, 512, 512, 256)
d.rectangle([x, y, x + w, y + h], fill=(222, 220, 226))
strokes(x, y, w, h, 80, SHADE, 170 * S, 22 * S)
strokes(x, y, w, h, 110, WHITE, 150 * S, 24 * S)
d.rectangle([x, y + h * 0.93, x + w, y + h], fill=(104, 100, 112))
for i in range(26):
    a = x + w * i / 26
    d.line([(a, y + h * 0.99), (a + w / 52, y + h * 0.94), (a + w / 26, y + h * 0.99)], fill=(232, 230, 236), width=2 * S)
# ---- sombrero (v=0 la punta, v=1 el borde)
x, y, w, h = box(0, 768, 512, 256)
d.rectangle([x, y, x + w, y + h], fill=(170, 167, 174))
for i in range(170):
    a = x + random.random() * w
    c = random.choice([(206, 204, 210), (226, 224, 228), (142, 139, 148), (120, 117, 126), (190, 187, 194)])
    t0 = random.uniform(0, 0.7)
    d.polygon([(a, y + h * t0), (a + 9 * S, y + h * min(1, t0 + random.uniform(0.2, 0.6))), (a - 5 * S, y + h * min(1, t0 + 0.5))], fill=c)
for v, c, t in [(0.16, (78, 75, 84), 5), (0.42, (92, 88, 98), 7), (0.72, (84, 80, 90), 8)]:
    d.rectangle([x, y + h * v, x + w, y + h * v + t * S], fill=c)
d.rectangle([x, y + h * 0.94, x + w, y + h], fill=(60, 57, 66))
# ---- colores lisos: rejilla de 8x4
SW = [(30, 28, 34), (62, 61, 68), (104, 103, 112), (150, 150, 158), (196, 194, 196), (120, 12, 16), (190, 20, 24), (58, 50, 54),
      (232, 230, 236), (184, 180, 192), (92, 86, 92), (206, 204, 210), (18, 17, 21), (126, 132, 148), (44, 40, 46), (214, 40, 36)]
for i, c in enumerate(SW):
    cx, cy = 512 + (i % 8) * 64, 768 + (i // 8) * 64
    d.rectangle([cx * S, cy * S, (cx + 64) * S, (cy + 64) * S], fill=c)
img.resize((1024, 1024), Image.LANCZOS).save("assets/textures/ronin.png")
