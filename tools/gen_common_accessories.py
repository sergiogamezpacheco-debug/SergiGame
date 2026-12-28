"""Accesorios comunes de las armas de la v0.56.0: un solo juego de modelos que vale para todas.

    pip install bpy
    python3 tools/gen_common_accessories.py

Crea assets/models/rifles/accesorios_comun.glb. Cada accesorio se modela desde su punto de anclaje, así que el
mismo punto rojo sirve para cualquier raíl. Los que solo valen para un arma (cargadores, tubos, cantoneras) van en
el modelo de esa arma, como "x_<accesorio>" (gen_arsenal.py); los de la pistola pesada y la escopeta, que son
anteriores, están aquí con el nombre "<accesorio>__<arma>" y en las coordenadas de esa arma.

El AK-47 y el M16 conservan los suyos (gen_accessories.py).
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_accessories as A
import gen_arsenal as N
import gen_rifles as G
from gen_rifles import Gun, Px

AXIS = 34.0        # altura del eje de las miras sobre el raíl
SLEEVE = -38.0     # lo que abraza la bocacha


def micro_dot(g):
    """Punto rojo pequeño para pistolas: base baja y ventana."""
    n, a = "microrrojo", 17.0
    g.plate(n, [(-25, -1), (21, -1), (21, 5), (18, 8), (-12, 8), (-25, 6)], 0.0128, "polimero", 0.0014)
    o = g.plate(n, [(2, 5), (18, 5), (21, 14), (17, 28), (10, 30), (5, 28), (0, 12)], 0.0142, "polimero", 0.0016)
    g.cut(o, (-20, 7.2), (40, 26.6), -0.0112, 0.0112)
    for s in (-1, 1):
        g.pin(n, (11, 16), 0.0040, s * 0.0138, s * 0.0156, "goma", 12, 0.0008)
        g.pin(n, (-10, 6), 0.0024, s * 0.0120, s * 0.0136, "acero", 8, 0.0004)
    g.post(n, (-16, 5.6), 0.0046, 0.0018, "acero")
    g.anchor("ojo_" + n, (9, a))


def pistol_comp(g):
    """Bloque que prolonga la corredera, con dos salidas arriba."""
    n = "compensador_pistola"
    o = g.loft(n, [((1, 12), (1, -14), 0.0112, 5.0), ((3, 13), (3, -15), 0.0120, 5.0), ((29, 12), (29, -14), 0.0120, 5.0), ((33, 9), (33, -10), 0.0106, 5.0)], "acero", segs=22, smooth=32)
    g.lathe(n, 0, [(-5, 0.0052), (-5, 0.0080), (2, 0.0084)], "pavonado", 20)      # rosca que entra en el cañón
    for x in (9, 20):
        g.cut(o, (x, 3), (x + 6, 20), -0.0072, 0.0072)
        g.box(n, (x - 0.5, 3), (x + 6.5, 4), -0.0076, 0.0076, "hueco", 0.0003)
    for s in (-1, 1):
        g.plate(n, [(8, -2), (27, -2), (25, -9), (8, -9)], 0.0006, "hueco", 0.0003, (), s * 0.0120)
        g.pin(n, (5, 0), 0.0016, s * 0.0116, s * 0.0126, "pavonado", 8, 0.0003)
    g.lathe(n, 0, [(33.4, 0.0052), (33.0, 0.0052)], "hueco", 14)
    g.anchor("boca_" + n, (35, 0))


def pistol_suppressor(g):
    n, end = "silenciador_pistola", 132
    o = g.lathe(n, 0, [(-5, 0.0052), (-5, 0.0080), (0, 0.0084), (0, 0.0092), (6, 0.0092), (7, 0.0128), (10, 0.0142), (end - 3, 0.0142), (end, 0.0126), (end, 0.0056), (end - 6, 0.0050)], "pavonado", 28)
    A.slots(o, [(0, 0.030, 0.0143, math.tau * k / 10) for k in range(10)], (0.0030, 0.026, 0.0022), "pavonado")
    for x in (52, 82, 112):
        g.lathe(n, 0, [(x, 0.0142), (x + 0.5, 0.0146), (x + 3, 0.0146), (x + 3.5, 0.0142)], "anodizado", 28)
    g.lathe(n, 0, [(end - 5.5, 0.0050), (end - 6, 0.0050)], "hueco", 14)
    g.anchor("boca_" + n, (end + 2, 0))


def choke(g):
    """Estrechador: tubo moleteado que cierra el cono de perdigones."""
    n = "choke"
    g.lathe(n, 0, [(-9, 0.0112), (-9, 0.0130), (-7, 0.0136), (12, 0.0136), (13, 0.0128), (40, 0.0118), (42, 0.0108), (42, 0.0074), (34, 0.0070)], "acero", 28)
    for k in range(24):
        t = math.tau * k / 24
        g.lathe(n, math.sin(t) * 13.6, [(-5, 0.0004), (-4, 0.0009), (9, 0.0009), (10, 0.0004)], "acero", 5, 40, math.cos(t) * 0.0136)
    g.lathe(n, 0, [(35, 0.0070), (34.5, 0.0070)], "hueco", 14)
    g.anchor("boca_" + n, (44, 0))


def shotgun_brake(g):
    """Freno de boca ancho, con ventanas a los lados y dientes delante."""
    n = "freno_boca"
    o = g.lathe(n, 0, [(-9, 0.0112), (-9, 0.0132), (-7, 0.0140), (6, 0.0140), (8, 0.0154), (52, 0.0154), (55, 0.0142), (55, 0.0092), (44, 0.0088)], "pavonado", 28)
    A.slots(o, [(s * 0.0145, f, 0, 0) for s in (-1, 1) for f in (0.016, 0.028, 0.040)], (0.0100, 0.0072, 0.0170))
    A.slots(o, [(0, 0.056, 0.0135, math.tau * k / 8) for k in range(8)], (0.0050, 0.0110, 0.0090), "pavonado")
    g.lathe(n, 0, [(45, 0.0088), (44.5, 0.0088)], "hueco", 14)
    g.anchor("boca_" + n, (57, 0))


def laser_body(g, n, x0, w, y0, y1):
    """Caja del láser con su lente roja delante y el botón."""
    c = (y0 + y1) / 2
    g.plate(n, [(-30, y0), (28, y0), (32, y0 + 3), (32, y1 - 3), (28, y1), (-30, y1), (-33, y1 - 4), (-33, y0 + 4)], w, "polimero", 0.0020, (), x0)
    g.lathe(n, c, [(30, 0.0058), (35, 0.0058), (36, 0.0050), (36, 0.0036), (34, 0.0034)], "pavonado", 18, 40, x0)
    g.lathe(n, c, [(34.6, 0.0034), (34.2, 0.0034)], "vaina", 12, 40, x0)
    g.lathe(n, c, [(-35, 0.0040), (-34, 0.0050), (-31, 0.0050)], "acero", 14, 40, x0)


def lasers(g):
    n = "laser"        # en un raíl lateral izquierdo: x hacia fuera es negativo
    g.plate(n, [(-22, -9), (22, -9), (22, 9), (-22, 9)], 0.0035, "pavonado", 0.0010, (), -0.0025)
    laser_body(g, n, -0.0135, 0.0090, -13, 11)
    for x in (-14, 14):
        g.pin(n, (x, 0), 0.0026, -0.0240, -0.0215, "acero", 8, 0.0005)
    n = "laser_pistola"      # bajo el cañón
    g.plate(n, [(-20, 5), (20, 5), (20, -5), (-20, -5)], 0.0100, "pavonado", 0.0012)
    laser_body(g, n, 0.0, 0.0108, -22, -3)
    for s in (-1, 1):
        g.plate(n, [(-34, -8), (-26, -8), (-26, -16), (-34, -16)], 0.0012, "goma", 0.0006, (), s * 0.0112)


def old_guns(g):
    """Piezas propias de la pistola pesada y la escopeta de corredera, en las coordenadas de cada una."""
    g.px = Px(985, 640, 0.000222, True)
    N.grip_mag(g, (980, 640), (1016, 1006), 226, 0.0092, 9, "polimero")
    a = [(846, 590), (850, 680), (868, 780), (880, 880), (876, 950), (858, 992)]
    b = [(1106, 590), (1112, 660), (1142, 770), (1170, 870), (1180, 940), (1180, 978)]
    N.rubber_grip(g, a, b, [0.0172, 0.0176, 0.0178, 0.0178, 0.0178, 0.0176])
    del g.parts["cargador"]
    for k in ("cargador_ampliado", "cargador_rapido", "cachas"):
        g.parts[k + "__pistola"] = g.parts.pop("x_" + k)
    g.px = Px(438, 128, 1.0 / 1430, False)
    g.lathe("tubo_ampliado__escopeta", 88, [(1438, 0.0108), (1440, 0.0126), (1454, 0.0126), (1456, 0.0112), (1538, 0.0112), (1540, 0.0126), (1562, 0.0126), (1566, 0.0100)], "negro_mate", 22)
    g.plate("tubo_ampliado__escopeta", [(1424, 48), (1438, 48), (1440, 98), (1424, 98)], 0.0068, "negro_mate", 0.0012)
    N.recoil_pad(g, (20, 108), (40, 288), 0.0200)
    N.side_saddle(g, 725, 70, 0.0160, 5)
    for k in ("cantonera", "portacartuchos"):
        g.parts[k + "__escopeta"] = g.parts.pop("x_" + k)


def build():
    g = Gun("accesorios_comun", A.Mm())
    for f in (A.red_dot, A.holographic, A.scope):
        f(g, "m16", AXIS)
    for f in (A.compensator, A.suppressor, A.heavy_barrel):
        f(g, "m16", SLEEVE)
    for f in (A.stock_light, A.stock_tactical, A.stock_heavy, A.grip_vertical, A.grip_angled, A.grip_precision):
        f(g, "m16")
    for f in (micro_dot, pistol_comp, pistol_suppressor, choke, shotgun_brake, lasers, old_guns):
        f(g)
    return g


if __name__ == "__main__":
    G.TEX = 2048
    bpy.ops.wm.read_factory_settings(use_empty=True)
    G._mats.clear()
    G.m_nodes.clear()
    g = build()
    G.finish(g, {"sin_origen": Vector()})
