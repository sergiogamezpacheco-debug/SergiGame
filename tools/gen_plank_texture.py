"""Textura de los tablones de las barricadas (modo Zombis): tres tablas de madera vieja, una por fila, con la veta a lo
largo, nudos, grietas finas y suciedad. Uso: python3 tools/gen_plank_texture.py"""
import numpy as np
from PIL import Image

W, H = 512, 384          # 3 filas de 128
rng = np.random.default_rng(12)


def noise(w, h, fx, fy):
    """Ruido suave que se repite a lo ancho."""
    g = rng.random((fy + 2, fx))
    g = np.concatenate([g, g[:, :1]], axis=1)
    x = np.linspace(0, fx, w, endpoint=False)
    y = np.linspace(0, fy, h, endpoint=False)
    xi, yi = x.astype(int), y.astype(int)
    a, b = x - xi, (y - yi)[:, None]
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    top = g[yi][:, xi] * (1 - a) + g[yi][:, xi + 1] * a
    low = g[yi + 1][:, xi] * (1 - a) + g[yi + 1][:, xi + 1] * a
    return top * (1 - b) + low * b


out = np.zeros((H, W, 3), np.float32)
tones = [(150, 104, 62), (132, 96, 64), (160, 116, 74)]
for r in range(3):
    h = H // 3
    yy, xx = np.mgrid[0:h, 0:W].astype(np.float32)
    bend = noise(W, h, 5, 2) * 22
    knots = [(rng.uniform(60, 450), rng.uniform(30, 98), rng.uniform(7, 12)) for _ in range(2)]
    dark = np.zeros((h, W), np.float32)
    for kx, ky, kr in knots:
        d = np.hypot((xx - kx) / 2.1, yy - ky)
        bend += np.sign(yy - ky) * np.exp(-(d / (kr * 2.6)) ** 2) * kr * 1.5
        dark += np.exp(-(d / kr) ** 4) * 0.55 + 0.18 * np.exp(-((d - kr * 1.15) / 2.0) ** 2)
    v = yy + bend
    rings = 0.5 + 0.5 * np.sin(v * 0.42 + 3 * np.sin(v * 0.09))
    fine = noise(W, h, 10, 60) * 0.6 + noise(W, h, 24, 110) * 0.4
    k = 0.72 + 0.20 * rings + 0.32 * (fine - 0.5) + 0.22 * (noise(W, h, 4, 3) - 0.5) - dark
    for _ in range(5):
        cy, cx, cl = rng.uniform(8, h - 8), rng.uniform(0, W), rng.uniform(40, 130)
        line = np.exp(-((yy - cy - 3 * np.sin(xx * 0.02 + cy)) / 0.9) ** 2) * (np.abs((xx - cx + W / 2) % W - W / 2) < cl)
        k -= line * 0.4
    k -= 0.28 * np.exp(-np.minimum(yy, h - 1 - yy) / 5.0)          # cantos gastados
    grey = (noise(W, h, 6, 4) * 0.35)[..., None]
    c = np.array(tones[r], np.float32) * np.clip(k, 0.12, 1.25)[..., None]
    out[r * h:(r + 1) * h] = c * (1 - grey) + c.mean(axis=2, keepdims=True) * 1.12 * grey
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save("assets/textures/tablon.png")
