"""Mirilla SMILE: réflex compacta de ventana ochavada, como la de la imagen de Sergio (2027-01-01).

    pip install bpy
    python3 tools/gen_smile.py

Crea assets/models/rifles/accesorios_smile.glb con tres formas de la misma mira: "smile" (raíl), "smile_ak47" (con el
brazo lateral del AK-47) y "smile_pistola" (base baja, sobre la corredera). Va en su propio juego para no volver a
hornear los demás accesorios. La carita es una celda de reticulas.png (gen_reticles.py).
"""
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_accessories as A
import gen_pistol_shotgun  # noqa: F401  (el material rojo del emisor)
import gen_rifles as G
from gen_rifles import Gun

OUT, IN, CHAMFER = 15.6, 13.2, 0.44      # medio lado por fuera y por dentro (mm) y esquina cortada


def octagon(h):
    c = h * (1 - CHAMFER)
    return [(h, -c), (h, c), (c, h), (-c, h), (-h, c), (-h, -c), (-c, -h), (c, -h)]


def frame(g, n, a, x0, x1, mat):
    """Marco hueco: se ve a través. a = altura del centro; x0 (atrás) y x1 (delante)."""
    rings = [(x0, OUT - 0.7), (x0 + 0.8, OUT), (x1 - 0.8, OUT), (x1, OUT - 0.7), (x1, IN + 0.5), (x1 - 0.6, IN), (x0 + 0.6, IN), (x0, IN + 0.5)]
    verts, faces = [], []
    for x, h in rings:
        verts += [(p * 0.001, x * 0.001, (a + q) * 0.001) for p, q in octagon(h)]
    m = len(rings)
    for i in range(m):
        for k in range(8):
            k2, j = (k + 1) % 8, (i + 1) % m
            faces.append((i * 8 + k, i * 8 + k2, j * 8 + k2, j * 8 + k))
    return g.mesh(n, verts, faces, mat, 30.0)


def smile(g, n, a, floor):
    """a: altura del eje. floor: dónde apoya el cuerpo."""
    top = a - OUT + 1.6
    frame(g, n, a, -5.0, 9.0, "pavonado")
    # Cuerpo bajo con la electrónica, costillas que refuerzan el marco y mandos
    g.plate(n, [(-22, floor), (18, floor), (20, floor + 2.5), (16, top), (-16, top), (-22, max(top - 3.0, floor + 2.5))], 0.0128, "polimero", 0.0014)
    for s in (-1, 1):
        g.plate(n, [(-17, top - 1.5), (12, top - 1.5), (11, a - 5), (7.5, a + 4), (-3.5, a + 4), (-5, a - 5)], 0.0009, "polimero", 0.0006, (), s * (OUT * 0.001 + 0.0002))
        g.pin(n, (2.5, a - 3.0), 0.0024, s * 0.0160, s * 0.0174, "acero", 10, 0.0004)
    g.pin(n, (-10, (floor + top) / 2 + 0.6), 0.0036, 0.0120, 0.0152, "goma", 14, 0.0008)
    g.pin(n, (0, (floor + top) / 2 + 0.6), 0.0036, 0.0120, 0.0146, "pavonado", 14, 0.0008)
    g.pin(n, (-5, (floor + top) / 2 + 0.6), 0.0048, -0.0146, -0.0120, "pavonado", 18, 0.0008)
    g.post(n, (-12, top - 0.6), 0.0030, 0.0022, "vaina")        # emisor que proyecta la carita
    g.anchor("ojo_" + n, (2, a))


def build():
    g = Gun("accesorios_smile", A.Mm())
    A.mount(g, "smile", "m16", -22, 18)
    smile(g, "smile", 34.0, 7.0)
    g.plate("smile", [(-18, 6), (14, 6), (11, 20), (-14, 20)], 0.0105, "anodizado", 0.0014)
    A.mount(g, "smile_ak47", "ak47", -22, 18)
    smile(g, "smile_ak47", 31.0, 8.0)
    g.plate("smile_pistola", [(-23, -1), (18, -1), (18, 4.5), (-23, 4.5)], 0.0124, "pavonado", 0.0012)
    smile(g, "smile_pistola", 20.5, 3.0)
    return g


if __name__ == "__main__":
    G.TEX = 512
    bpy.ops.wm.read_factory_settings(use_empty=True)
    G._mats.clear()
    G.m_nodes.clear()
    G.finish(build(), {"sin_origen": Vector()})
