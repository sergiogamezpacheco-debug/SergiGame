"""Retículas de las miras: reticulas.png, cinco celdas (punto rojo, holográfica, telescópica, lente apagada y la carita de la SMILE).

    python3 tools/gen_reticles.py        (necesita numpy y Pillow)
"""
import os

import numpy as np
from PIL import Image

N = 256
S = 4      # se dibuja a cuatro veces el tamaño y se reduce
y, x = np.mgrid[0:N * S, 0:N * S] / (N * S - 1) * 2 - 1
r = np.hypot(x, y)


def cell(layers):
    """Capas (color, opacidad) de atrás a delante."""
    rgb, a = np.zeros((N * S, N * S, 3)), np.zeros((N * S, N * S))
    for col, op in layers:
        out = op + a * (1 - op)
        rgb = (np.array(col) * op[..., None] + rgb * (a * (1 - op))[..., None]) / np.maximum(out, 1e-6)[..., None]
        a = out
    im = np.concatenate([rgb * a[..., None], a[..., None]], axis=-1).reshape(N, S, N, S, 4).mean((1, 3))
    # El color de lo transparente es el de su borde: así no salen halos oscuros.
    im[..., :3] = np.where(im[..., 3:] > 1e-4, im[..., :3] / np.maximum(im[..., 3:], 1e-4), np.array(layers[0][0]))
    return im


def glow(d, w):
    return np.clip(1 - d / w, 0, 1) ** 2 * 0.45


def on(m):
    return m.astype(float)


RED, GREEN, INK = (1.0, 0.10, 0.06), (0.25, 1.0, 0.35), (0.01, 0.01, 0.012)
glass = on(r < 0.99)
dot = cell([((0.35, 0.65, 0.75), glass * 0.07), (RED, glow(r, 0.16)), (RED, on(r < 0.052))])
ring = np.abs(r - 0.44)
ticks = ((np.abs(x) < 0.018) & (np.abs(y) > 0.44) & (np.abs(y) < 0.56)) | ((np.abs(y) < 0.018) & (np.abs(x) > 0.44) & (np.abs(x) < 0.56))
holo = cell([((0.45, 0.75, 0.55), np.full_like(r, 0.06)), (GREEN, glow(ring, 0.05)), (GREEN, on((ring < 0.016) | ticks | (r < 0.03)))])
ax, ay = np.abs(x), np.abs(y)
cross = ((ax < 0.005) | (ay < 0.005)) & (r < 0.62) & (r > 0.03) | ((ax < 0.016) | (ay < 0.016)) & (r >= 0.62)
mils = np.zeros_like(cross)
for k in range(1, 5):
    mils |= (np.abs(ax - k * 0.13) < 0.005) & (ay < 0.028) | (np.abs(ay - k * 0.13) < 0.005) & (ax < 0.028)
inside = on(r < 0.995)
scope = cell([((0.30, 0.40, 0.50), inside * 0.05), (INK, inside * np.clip((r - 0.86) / 0.12, 0, 1) ** 1.5), (INK, inside * on(cross | mils) * 0.92), (RED, on(r < 0.014))])
shine = np.clip(1 - np.hypot(x + 0.35, y + 0.4) / 0.7, 0, 1) ** 2
dark = cell([((0.012, 0.018, 0.035), inside), ((0.25, 0.30, 0.55), inside * shine * 0.5)])
# SMILE: círculo, dos ojos y sonrisa, dentro del cristal ochavado de su marco
face, up = 0.30, -y        # radio de la carita; y crece hacia abajo
pane = on((np.abs(x) < 0.995) & (np.abs(y) < 0.995) & (np.abs(x) + np.abs(y) < 1.56))
eyes = (np.hypot((np.abs(x) - face * 0.36) / 0.75, up - face * 0.30) < face * 0.15)
mouth = (np.abs(r - face * 0.58) < 0.022) & (up < -face * 0.12)
ends = np.hypot(np.abs(x) - face * 0.565, up + face * 0.13) < 0.024
lines = np.abs(r - face) < 0.022
BRIGHT, DIM = (1.0, 0.14, 0.09), (0.16, 0.0, 0.0)      # el cerco oscuro la separa de paredes rojas o naranjas
smile = cell([((0.35, 0.65, 0.75), pane * 0.07), (DIM, np.clip(1 - np.abs(r - face) / 0.07, 0, 1) * 0.5), (DIM, on(r < face) * 0.28), (BRIGHT, on(lines | eyes | mouth | ends))])
out = np.concatenate([dot, holo, scope, dark, smile], axis=1)
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "rifles", "reticulas.png")
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("uint8"), "RGBA").save(path)
