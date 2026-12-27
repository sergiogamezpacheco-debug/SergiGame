"""Modelos y texturas de los accesorios del AK-47 y el M16.

    pip install bpy
    python3 tools/gen_accessories.py            (los de los dos; o "ak47" / "m16")

Crea assets/models/rifles/accesorios_<arma>.glb, con un nodo por accesorio, y sus dos texturas compartidas.

El origen de cada accesorio es el punto de anclaje de su hueco (ancla_* del fusil), así que basta con colgarlo
de él. Casi todo se modela en milímetros desde el ancla, como (avance, altura); los cargadores usan los píxeles
de la foto de su arma para seguir su curva. Puntos que usa el juego, también desde el ancla:
  ancla_ojo_<mira>      centro de la lente, por donde se mira
  ancla_boca_<cañón>    de dónde sale el fogonazo
  ancla_mano_<empuñadura>  centro de la mano izquierda
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector

import gen_rifles as base
from gen_rifles import Gun, Px, boolean, material


class Mm:
    """Milímetros desde el ancla: (avance, altura)."""

    def __call__(self, x, y):
        return x * 0.001, y * 0.001


# Lo que cambia de un fusil a otro.
FIT = {
    "ak47": {
        "px": Px(343, 258, 0.88 / 1056, False), "mag": (513, 214),
        "axis": 31.0,                 # altura del eje de las miras
        "metal": "pavonado", "body": "pavonado", "stock": "madera", "grip": "madera",
        "muzzle": -14.0,              # hasta dónde abraza la bocacha
        "barrel": (-107.0, -48.0),    # tramo de cañón a la vista, para el cañón pesado
    },
    "m16": {
        "px": Px(718, 345, 1.0 / 982, True), "mag": (601, 334),
        "axis": 47.0,
        "metal": "anodizado", "body": "polimero", "stock": "polimero", "grip": "polimero",
        "muzzle": -38.0,
        "barrel": (-157.0, -50.0),
    },
}


def shell(g, node, y, prof, mat, segs=28, x=0.0):
    """Tubo sin tapas ni pared interior: por dentro no se dibuja, así que se puede mirar a través."""
    verts, faces = [], []
    for fx, r in prof:
        f, u = g.px(fx, y)
        for k in range(segs):
            t = math.tau * k / segs
            verts.append((x + math.cos(t) * r, f, u + math.sin(t) * r))
    for i in range(len(prof) - 1):
        for k in range(segs):
            k2 = (k + 1) % segs
            faces.append((i * segs + k, i * segs + k2, (i + 1) * segs + k2, (i + 1) * segs + k))
    return g.mesh(node, verts, faces, mat, 40.0)


def disc(g, node, x, y, r, mat, segs=28):
    """Lente delantera: solo se ve desde delante."""
    f, u = g.px(x, y)
    me = bpy.data.meshes.new(node)
    me.from_pydata([(-math.cos(math.tau * k / segs) * r, f, u + math.sin(math.tau * k / segs) * r) for k in range(segs)], [], [tuple(range(segs))])
    if me.polygons[0].normal.y < 0:
        me.flip_normals()
    ob = bpy.data.objects.new(node, me)
    bpy.context.collection.objects.link(ob)
    return g._add(node, ob, mat)


def slots(ob, places, size, mat="hueco"):
    """Ventanas o estrías: cajas restadas. places: [(x, avance, altura, giro alrededor del cañón)] en metros."""
    for x, f, u, turn in places:
        bpy.ops.mesh.primitive_cube_add(size=1)
        c = bpy.context.object
        c.data.transform(Matrix.Translation((0, f, 0)) @ Matrix.Rotation(turn, 4, "Y") @ Matrix.Translation((x, 0, u)) @ Matrix.Diagonal((*size, 1)))
        c.data.materials.append(material(mat))
        boolean(ob, c)


# ---------------------------------------------------------------- miras

def mount(g, node, gun, x0, x1):
    """Base de la mira entre x0 y x1. Devuelve la altura donde se apoya."""
    if gun == "m16":     # abrazadera directa al raíl
        g.plate(node, [(x0, -4), (x1, -4), (x1, 7), (x1 - 3, 9), (x0 + 3, 9), (x0, 7)], 0.0125, "anodizado", 0.0012)
        for x in (x0 + 9, x1 - 9):
            g.pin(node, (x, 0), 0.0044, 0.0120, 0.0175, "acero", 12, 0.0008)
            g.pin(node, (x, 0), 0.0050, -0.0150, -0.0120, "pavonado", 6, 0.0006)
        return 9.0
    # AK: placa atornillada al lado izquierdo del cajón y brazo que pasa por encima de la tapa
    g.plate(node, [(-52, -30), (30, -30), (30, -48), (22, -53), (-44, -53), (-52, -48)], 0.0024, "pavonado", 0.0008, (), -0.0178)
    g.plate(node, [(-40, -44), (20, -44), (24, -20), (24, 3), (-44, 3), (-44, -20)], 0.0022, "pavonado", 0.0010,
            [[(-28, -30), (8, -30), (11, -12), (-31, -12)]], -0.0212)
    for x in (-34, 13):
        g.pin(node, (x, -40), 0.0040, -0.0262, -0.0220, "acero", 12, 0.0008)
    g.plate(node, [(x0, 2.2), (x1, 2.2), (x1, 5.6), (x0, 5.6)], 0.0108, "pavonado", 0.0008)
    g.box(node, (-44, 0.5), (24, 5.6), -0.0234, -0.0090, "pavonado", 0.0010)
    g.rail(node, x0, x1, "up", 0.0050, 0.0104, 0.0, 0.0050, "pavonado")
    return 9.0


def red_dot(g, gun, a):
    n = "punto_rojo"
    y = mount(g, n, gun, -24, 24)
    # Tubo corto con parasol, torretas y tapa de la pila
    shell(g, n, a, [(-31, 0.0148), (-31, 0.0172), (-29, 0.0180), (-22, 0.0180), (-21, 0.0172), (20, 0.0172), (21, 0.0180), (33, 0.0180), (34, 0.0174), (34, 0.0152)], "pavonado")
    shell(g, n, a, [(34, 0.0152), (-31, 0.0148)], "hueco")
    g.plate(n, [(-21, y - 2), (21, y - 2), (17, a - 15.5), (-17, a - 15.5)], 0.0085, "pavonado", 0.0014)
    g.post(n, (0, a + 16), 0.0062, 0.0065, "pavonado")
    g.post(n, (0, a + 22), 0.0046, 0.0022, "acero")
    g.pin(n, (0, a), 0.0070, 0.0160, 0.0250, "pavonado", 16, 0.0010)
    g.pin(n, (0, a), 0.0050, 0.0245, 0.0265, "acero", 12, 0.0006)
    g.anchor("ojo_" + n, (-26, a))


def holographic(g, gun, a):
    n = "holografica"
    y = mount(g, n, gun, -40, 40)
    w = 0.0205
    # Caja baja con la electrónica y ventana con capota
    g.plate(n, [(-42, y - 2), (40, y - 2), (42, a - 18), (36, a - 14), (-38, a - 14), (-42, a - 18)], w, "polimero", 0.0020)
    g.plate(n, [(-10, a - 15), (30, a - 15), (33, a + 14), (28, a + 19), (-2, a + 19), (-7, a + 14)], 0.0018, "anodizado", 0.0008, (), -w + 0.0012)
    g.plate(n, [(-10, a - 15), (30, a - 15), (33, a + 14), (28, a + 19), (-2, a + 19), (-7, a + 14)], 0.0018, "anodizado", 0.0008, (), w - 0.0012)
    g.plate(n, [(-6, a + 16.5), (32, a + 16.5), (28, a + 20.5), (-2, a + 20.5)], w, "anodizado", 0.0010)
    for x in (-32, -24, -16):      # botones de atrás
        g.pin(n, (x, a - 18), 0.0026, w - 0.0006, w + 0.0016, "goma", 10, 0.0006)
    g.pin(n, (26, a - 20), 0.0062, w - 0.0008, w + 0.0030, "pavonado", 16, 0.0010)
    for s in (-1, 1):
        g.box(n, (-36, a - 23), (4, a - 20), s * (w - 0.0004), s * (w + 0.0008), "hueco", 0.0003)
    g.anchor("ojo_" + n, (4, a + 1))


def scope(g, gun, a):
    n = "telescopica"
    y = mount(g, n, gun, -46, 46)
    # El ocular va aparte: al apuntar solo se ve él, y a través de la lente no estorba el resto.
    shell(g, "telescopica_ocular", a, [(-98, 0.0160), (-98, 0.0186), (-96, 0.0194), (-84, 0.0194), (-83, 0.0186), (-80, 0.0186), (-79, 0.0192), (-66, 0.0188), (-56, 0.0140)], "pavonado", 32)
    shell(g, "telescopica_ocular", a, [(-90, 0.0156), (-98, 0.0160)], "hueco", 32)
    shell(g, n, a, [(-60, 0.0136), (-14, 0.0132), (-13, 0.0156), (13, 0.0156), (14, 0.0132), (40, 0.0132), (56, 0.0190), (60, 0.0205), (82, 0.0205), (84, 0.0198), (84, 0.0176), (74, 0.0174)], "pavonado", 28)
    disc(g, n, 74, a, 0.0175, "cristal")
    for x in (-34, 30):            # anillas con sus tornillos
        g.lathe(n, a, [(x - 6, 0.0134), (x - 6, 0.0160), (x - 5, 0.0168), (x + 5, 0.0168), (x + 6, 0.0160), (x + 6, 0.0134)], g_metal(gun), 24)
        g.plate(n, [(x - 6, y - 2), (x + 6, y - 2), (x + 6, a - 12), (x - 6, a - 12)], 0.0090, g_metal(gun), 0.0010)
        for s in (-1, 1):
            g.box(n, (x - 5, a - 3), (x + 5, a + 3), s * 0.0150, s * 0.0195, g_metal(gun), 0.0008)
            g.pin(n, (x, a), 0.0020, s * 0.0190, s * 0.0205, "acero", 8, 0.0004)
    # Torretas de ajuste
    g.post(n, (0, a + 14), 0.0098, 0.0060, "pavonado")
    g.post(n, (0, a + 20), 0.0082, 0.0085, "pavonado")
    g.post(n, (0, a + 28), 0.0060, 0.0012, "acero")
    g.pin(n, (0, a), 0.0090, 0.0140, 0.0290, "pavonado", 18, 0.0012)
    g.pin(n, (0, a), 0.0062, 0.0285, 0.0302, "acero", 14, 0.0005)
    g.anchor("ojo_" + n, (-91, a))


def g_metal(gun):
    return FIT[gun]["metal"]


# ---------------------------------------------------------------- cañones

def compensator(g, gun, back):
    n = "compensador"
    end = 40
    ob = g.lathe(n, 0, [(back, 0.0100), (back, 0.0118), (back + 2, 0.0126), (back + 10, 0.0126), (back + 11, 0.0116), (back + 13, 0.0116), (back + 14, 0.0128), (end - 2, 0.0128), (end, 0.0116), (end, 0.0052), (end - 6, 0.0046)], "pavonado", 24)
    # Dos cámaras laterales abiertas y tres salidas arriba, que son las que bajan la boca
    slots(ob, [(s * 0.0115, f, 0, 0) for s in (-1, 1) for f in (0.010, 0.026)], (0.0100, 0.0095, 0.0125))
    slots(ob, [(0, f, 0.0120, t) for f in (0.006, 0.015, 0.024) for t in (-0.45, 0.45)], (0.0030, 0.0045, 0.0070))
    g.lathe(n, 0, [(end - 5.5, 0.0046), (end - 6, 0.0046)], "hueco", 12)
    for k in range(6):
        t = math.tau * k / 6
        g.lathe(n, math.sin(t) * 11.6, [(back + 3, 0.0008), (back + 9, 0.0008)], "hueco", 6, 40, math.cos(t) * 0.0116)
    g.anchor("boca_" + n, (end + 2, 0))


def suppressor(g, gun, back):
    n = "silenciador"
    if gun == "ak47":     # escalonado, con cuello estrecho y moleteado
        end = 158
        prof = [(back, 0.0100), (back, 0.0122), (back + 2, 0.0130), (6, 0.0130), (8, 0.0150), (18, 0.0172), (20, 0.0178), (58, 0.0178), (59, 0.0170), (62, 0.0170), (63, 0.0178), (end - 14, 0.0178), (end - 13, 0.0168), (end - 10, 0.0168), (end - 9, 0.0176), (end - 2, 0.0176), (end, 0.0160), (end, 0.0056), (end - 6, 0.0050)]
    else:                 # recto, con estrías a lo largo
        end = 146
        prof = [(back, 0.0100), (back, 0.0126), (back + 2, 0.0140), (back + 14, 0.0140), (back + 16, 0.0172), (back + 18, 0.0180), (end - 3, 0.0180), (end, 0.0160), (end, 0.0056), (end - 6, 0.0050)]
    ob = g.lathe(n, 0, prof, "anodizado" if gun == "m16" else "pavonado", 32)
    if gun == "m16":
        slots(ob, [(0, 0.062, 0.0182, math.tau * k / 8) for k in range(8)], (0.0042, 0.128, 0.0036), "anodizado")
    g.lathe(n, 0, [(end - 5.5, 0.0050), (end - 6, 0.0050)], "hueco", 14)
    for k in range(20):   # moleteado del cuello
        t = math.tau * k / 20
        r = 13.0 if gun == "ak47" else 14.0
        g.lathe(n, math.sin(t) * r, [(back + 3, 0.0007), (back + 11, 0.0007)], "pavonado", 5, 40, math.cos(t) * r * 0.001)
    g.anchor("boca_" + n, (end + 2, 0))


def heavy_barrel(g, gun, back):
    n = "canon_precision"
    b0, b1 = FIT[gun]["barrel"]
    # Tramo grueso entre el bloque de gases y la boca, y prolongación estriada con corona
    ob = g.lathe(n, 0, [(b0, 0.0080), (b0, 0.0098), (b0 + 2, 0.0106), (b1 - 2, 0.0106), (b1, 0.0098), (b1, 0.0080)], "acero" if gun == "ak47" else "pavonado", 24)
    slots(ob, [(0, (b0 + b1) * 0.0005, 0.0112, math.tau * (k + 0.5) / 6) for k in range(6)], (0.0032, (b1 - b0 - 16) * 0.001, 0.0034), "pavonado")
    end = 86
    ob = g.lathe(n, 0, [(back, 0.0100), (back, 0.0116), (back + 2, 0.0124), (back + 12, 0.0124), (back + 14, 0.0112), (end - 12, 0.0108), (end - 11, 0.0120), (end - 2, 0.0120), (end, 0.0110), (end, 0.0060), (end - 3, 0.0044)], "acero" if gun == "ak47" else "pavonado", 24)
    slots(ob, [(0, (back + 14 + end - 12) * 0.0005, 0.0118, math.tau * (k + 0.5) / 6) for k in range(6)], (0.0032, (end - back - 40) * 0.001, 0.0036), "pavonado")
    g.lathe(n, 0, [(end - 2.5, 0.0044), (end - 3, 0.0044)], "hueco", 14)
    g.anchor("boca_" + n, (end + 2, 0))


# ---------------------------------------------------------------- culatas

def stock_base(g, n, gun, length):
    """Unión con el cajón y tubo. El AK necesita una pieza que tape el hueco de la culata de madera."""
    if gun == "ak47":
        g.plate(n, [(6, 22), (-2, 24), (-16, 16), (-18, -13), (-8, -20), (5, -21)], 0.0136, "pavonado", 0.0016)
        for at in ((-4, 12), (-4, -10)):
            g.pin(n, at, 0.0030, -0.0146, 0.0146, "acero", 10)
        g.lathe(n, 0, [(-14, 0.0130), (-15, 0.0152), (-23, 0.0152), (-24, 0.0128)], "pavonado", 20)
    else:
        g.lathe(n, 0, [(2, 0.0140), (1, 0.0166), (-8, 0.0166), (-9, 0.0140)], "pavonado", 20)
        for k in range(4):
            t = math.tau * (k + 0.5) / 4
            g.lathe(n, math.sin(t) * 16.4, [(-1, 0.0016), (-7, 0.0016)], "hueco", 6, 40, math.cos(t) * 0.0164)
    g.lathe(n, 0, [(-6, 0.0120), (-7, 0.0126), (-length, 0.0126), (-length - 2, 0.0116)], "anodizado" if gun == "m16" else "pavonado", 20)


def stock_light(g, gun):
    n = "culata_ligera"
    stock_base(g, n, gun, 150)
    # Armazón calado de aluminio y cantonera fina
    g.plate(n, [(-112, 14), (-214, 14), (-222, 10), (-226, -92), (-219, -98), (-208, -96), (-150, -40), (-118, -16), (-108, -14)], 0.0062, g_metal(gun), 0.0018,
            [[(-150, -13), (-204, -13), (-208, -78), (-160, -34)], [(-160, 7), (-205, 7), (-206, -6), (-160, -6)]])
    g.lathe(n, 0, [(-106, 0.0130), (-107, 0.0152), (-150, 0.0152), (-152, 0.0130)], g_metal(gun), 20)
    g.loft(n, [((-220, 16), (-224, -100), 0.0130), ((-223, 17), (-227, -101), 0.0142), ((-229, 16), (-233, -100), 0.0142), ((-232, 12), (-236, -96), 0.0128)], "goma", 3.0, 16)
    for k in range(6):
        y = 4 - k * 18
        g.box(n, (-231.5 - k * 0.7, y), (-234.5 - k * 0.7, y - 6), -0.0110, 0.0110, "goma", 0.0006)
    g.pin(n, (-128, -14), 0.0042, -0.0100, 0.0100, "acero", 12)


def stock_tactical(g, gun):
    n = "culata_tactica"
    stock_base(g, n, gun, 196)
    # Cuerpo regulable: caña sobre el tubo, apoyo de cara, palanca de ajuste y ranuras para la correa
    top = [(-78, 17), (-90, 20), (-150, 21), (-214, 21), (-228, 19)]
    bot = [(-84, -17), (-96, -20), (-140, -30), (-190, -72), (-230, -100)]
    g.loft(n, list(zip(top, bot, [0.0160, 0.0184, 0.0190, 0.0172, 0.0172])), "polimero", 3.2, 24)
    body = g.plate(n, [(-150, -22), (-224, -22), (-228, -86), (-206, -80), (-176, -52)], 0.0186, "polimero", 0.0030, [[(-186, -34), (-212, -34), (-215, -68), (-196, -58)]])
    del body
    for s in (-1, 1):     # apoyo de cara, compartimentos y estrías
        g.loft(n, [((-104, 14), (-104, -8), 0.0030, 3.0), ((-112, 17), (-112, -12), 0.0046, 3.0), ((-206, 17), (-206, -12), 0.0046, 3.0), ((-214, 14), (-214, -8), 0.0030, 3.0)], "polimero", segs=12)
        for v in g.parts[n][-1].data.vertices:
            v.co.x += s * 0.0178
        for k in range(5):
            g.box(n, (-116 - k * 7, -6), (-119 - k * 7, 10), s * 0.0216, s * 0.0229, "hueco", 0.0003)
        g.pin(n, (-196, 2), 0.0060, s * 0.0205, s * 0.0236, "pavonado", 16, 0.0010)
    g.plate(n, [(-96, -20), (-132, -26), (-136, -34), (-128, -36), (-98, -29)], 0.0070, "pavonado", 0.0014)
    g.loft(n, [((-227, 21), (-229, -102), 0.0180), ((-230, 23), (-232, -104), 0.0192), ((-242, 22), (-244, -103), 0.0192), ((-247, 16), (-248, -97), 0.0172)], "goma", 3.0, 20)
    for k in range(7):
        y = 10 - k * 16
        g.box(n, (-245.5, y), (-249, y - 7), -0.0150, 0.0150, "goma", 0.0008)


def stock_heavy(g, gun):
    n = "culata_pesada"
    m = FIT[gun]["stock"]
    if gun == "ak47":     # maciza de madera, con carrillera alta
        g.plate(n, [(6, 22), (-2, 25), (-4, -22), (5, -21)], 0.0140, "pavonado", 0.0010)
        top = [(2, 23), (-20, 20), (-60, 13), (-84, 12), (-96, 22), (-108, 27), (-150, 27), (-200, 24), (-226, 21)]
        bot = [(5, -21), (-18, -28), (-52, -40), (-76, -48), (-92, -53), (-106, -58), (-150, -74), (-200, -93), (-226, -103)]
        half = [0.0134, 0.0150, 0.0166, 0.0174, 0.0184, 0.0194, 0.0208, 0.0216, 0.0216]
        end = -226
    else:                 # de tirador, con carrillera regulable
        stock_base(g, n, gun, 60)
        top = [(-8, 16), (-24, 19), (-80, 19), (-150, 19), (-210, 19), (-262, 19)]
        bot = [(-8, -34), (-24, -38), (-80, -54), (-150, -78), (-210, -100), (-262, -118)]
        half = [0.0156, 0.0176, 0.0190, 0.0204, 0.0212, 0.0212]
        end = -262
    g.loft(n, list(zip(top, bot, half)), m, 3.0, 26)
    if gun == "m16":
        g.loft(n, [((-92, 22), (-92, 6), 0.0150), ((-98, 31), (-98, 6), 0.0186), ((-196, 31), (-196, 6), 0.0190), ((-204, 22), (-204, 6), 0.0156)], "polimero", 2.6, 20)
        for x in (-116, -176):
            g.pin(n, (x, 6), 0.0064, -0.0226, 0.0226, "pavonado", 16, 0.0012)
    # Contrapeso de acero, cantonera gruesa y enganche
    cx = end + 60
    g.plate(n, [(cx + 34, -52), (cx - 34, -76), (cx - 34, -52), (cx + 34, -30)], half[-1] + 0.0016, "pavonado", 0.0020)
    for x, y in ((cx + 24, -45), (cx - 24, -63)):
        g.pin(n, (x, y), 0.0036, -half[-1] - 0.0030, half[-1] + 0.0030, "acero", 6, 0.0006)
    t, b = top[-1][1], bot[-1][1]
    g.loft(n, [((end + 1, t), (end + 1, b), half[-1] - 0.0004), ((end - 1, t + 1.5), (end - 1, b - 1.5), 0.0224), ((end - 7, t + 1.5), (end - 7, b - 1.5), 0.0224), ((end - 8, t), (end - 8, b), 0.0214)], "pavonado", 3.0, 22)
    g.loft(n, [((end - 7, t), (end - 7, b), 0.0210), ((end - 9, t + 1), (end - 9, b - 1), 0.0222), ((end - 21, t), (end - 21, b), 0.0222), ((end - 26, t - 7), (end - 26, b + 7), 0.0196)], "goma", 3.0, 22)
    for k in range(6):
        y = t - 18 - k * (t - b - 30) / 6
        g.pin(n, (end - 15, y), 0.0038, -0.0226, 0.0226, "hueco", 10, 0.0004)
    g.strip(n, [(cx + 52, -58 if gun == "ak47" else -66), (cx + 40, -66 if gun == "ak47" else -74), (cx + 36, -76 if gun == "ak47" else -84), (cx + 46, -78 if gun == "ak47" else -86), (cx + 56, -68 if gun == "ak47" else -76)], 2.6, 0.0085, "acero", closed=True)


# ---------------------------------------------------------------- cargadores (en píxeles de la foto)

MAGS = {
    "ak47": ([(549, 200), (552, 216), (558, 240), (568, 265), (583, 290), (603, 315), (628, 340), (650, 357)],
             [(478, 206), (476, 222), (483, 258), (498, 296), (519, 334), (548, 372), (579, 399), (611, 418)], 0.0112),
    "m16": ([(570, 318), (570, 333), (571, 352), (570, 372), (566, 395), (561, 411), (555, 427)],
            [(632, 326), (633, 345), (632, 362), (629, 384), (623, 409), (618, 425), (612, 440)], 0.0108),
}


def extend(front, rear, steps):
    """Sigue la curva: repite el giro y el avance del último tramo."""
    front, rear = list(front), list(rear)
    for _ in range(steps):
        a, b = Vector(front[-2]) - Vector(rear[-2]), Vector(front[-1]) - Vector(rear[-1])
        turn = math.atan2(a.x * b.y - a.y * b.x, a.dot(b)) * 0.5
        move = (Vector(front[-1]) + Vector(rear[-1]) - Vector(front[-2]) - Vector(rear[-2])) * 0.5
        c, s = math.cos(turn), math.sin(turn)
        rot = lambda v: Vector((v.x * c - v.y * s, v.x * s + v.y * c))
        mid = (Vector(front[-1]) + Vector(rear[-1])) * 0.5 + rot(move)
        half = rot(b) * 0.5
        front.append(tuple(mid + half))
        rear.append(tuple(mid - half))
    return front, rear


def floor_plate(g, n, a, b, half, mat, thick):
    d = (Vector(a) - Vector(b)).normalized()
    out = Vector((-d.y, d.x))
    if out.y < 0:
        out = -out
    rows = [(0.0, 0.0008), (0.25, 0.0016), (0.8, 0.0016), (1.0, 0.0008)]
    g.loft(n, [(tuple(Vector(a) + d * 3 + out * thick * t), tuple(Vector(b) - d * 3 + out * thick * t), half + o, 7.0) for t, o in rows], mat, segs=18)
    return out


def ribs(g, n, front, rear, half, bands, mat):
    for t0, t1, out in bands:
        g.loft(n, [(base.lerp(a, b, t0), base.lerp(a, b, t1), half + out, 6.0) for a, b in zip(front, rear)], mat, segs=12)


def mag_extended(g, gun):
    n = "cargador_ampliado"
    f0, r0, half = MAGS[gun]
    front, rear = extend(f0, r0, 3 if gun == "ak47" else 4)
    mat = "cargador_ak" if gun == "ak47" else "pavonado"
    g.loft(n, [(a, b, half, 7.0) for a, b in zip(front, rear)], mat, segs=20, smooth=40)
    ribs(g, n, front[1:], rear[1:], half, [(0.05, 0.15, 0.0020), (0.33, 0.40, 0.0022), (0.56, 0.63, 0.0022), (0.80, 0.92, 0.0022)], mat)
    # Refuerzo donde empieza el tramo añadido
    k = len(f0) - 1
    g.loft(n, [(base.lerp(base.lerp(front[k], front[k + 1], t), base.lerp(rear[k], rear[k + 1], t), -0.03), base.lerp(base.lerp(front[k], front[k + 1], t), base.lerp(rear[k], rear[k + 1], t), 1.03), half + 0.0032, 7.0) for t in (0.0, 0.35)], "pavonado", segs=18)
    floor_plate(g, n, front[-1], rear[-1], half + 0.0012, "pavonado", 9)


def mag_fast(g, gun):
    n = "cargador_rapido"
    f0, r0, half = MAGS[gun]
    front, rear = f0[:-1], r0[:-1]
    g.loft(n, [(a, b, half + 0.0004, 6.0) for a, b in zip(front, rear)], "polimero", segs=20, smooth=40)
    # Polímero con dibujo de cuadros
    for i in range(1, len(front) - 1):
        for t0, t1 in ((0.12, 0.34), (0.40, 0.62), (0.68, 0.90)):
            a0, a1, b0, b1 = front[i], front[i + 1], rear[i], rear[i + 1]
            g.loft(n, [(base.lerp(base.lerp(a0, a1, t), base.lerp(b0, b1, t), t0), base.lerp(base.lerp(a0, a1, t), base.lerp(b0, b1, t), t1), half + 0.0020, 6.0) for t in (0.14, 0.86)], "polimero", segs=8)
    a, b = front[-1], rear[-1]
    out = floor_plate(g, n, a, b, half + 0.0010, "polimero", 11)
    # Lazo de goma para tirar de él
    a, b = Vector(a) + out * 9, Vector(b) + out * 9
    p = [base.lerp(a, b, 0.12), base.lerp(a, b, 0.16), base.lerp(a, b, 0.34), base.lerp(a, b, 0.66), base.lerp(a, b, 0.84), base.lerp(a, b, 0.88)]
    depth = [0, 18, 30, 30, 18, 0]
    g.strip(n, [tuple(Vector(q) + out * d) for q, d in zip(p, depth)], 5.5, 0.0065, "goma")


# ---------------------------------------------------------------- empuñaduras

def foregrip_mount(g, n, gun, x0, x1):
    if gun == "m16":     # garras a los lados del raíl
        g.plate(n, [(x0, 6), (x1, 6), (x1, -7), (x0, -7)], 0.0134, "polimero", 0.0014)
    else:                # abrazadera que rodea la madera
        for x in (x0 + 5, x1 - 5):
            g.loft(n, [((x - 5, 30), (x - 5, -4), 0.0206, 2.9), ((x - 4, 31), (x - 4, -5), 0.0216, 2.9), ((x + 4, 31), (x + 4, -5), 0.0216, 2.9), ((x + 5, 30), (x + 5, -4), 0.0206, 2.9)], "pavonado", segs=22)
            for s in (-1, 1):
                g.pin(n, (x, 8), 0.0030, s * 0.0205, s * 0.0236, "acero", 8, 0.0006)
        g.plate(n, [(x0, 0), (x1, 0), (x1, -8), (x0, -8)], 0.0125, "pavonado", 0.0014)
    for x in (x0 + 7, x1 - 7):
        g.pin(n, (x, -3), 0.0032, -0.0152, 0.0152, "acero", 8, 0.0006)


def grip_vertical(g, gun):
    n = "vertical"
    foregrip_mount(g, n, gun, -26, 26)
    ys = [-5, -10, -18, -26, -34, -42, -50, -58, -66, -76, -84, -88]
    r = [17.5, 15.6, 13.8, 14.6, 13.6, 14.6, 13.6, 14.6, 13.8, 14.8, 15.8, 14.4]
    g.loft(n, [((q, y), (-q, y), q * 0.00092, 2.3) for y, q in zip(ys, r)], "polimero", segs=22, smooth=60)
    g.loft(n, [((15.6, -86), (-15.6, -86), 0.0146, 2.3), ((16.2, -88), (-16.2, -88), 0.0152, 2.3), ((16.2, -93), (-16.2, -93), 0.0152, 2.3), ((14.4, -95), (-14.4, -95), 0.0134, 2.3)], "goma", segs=22)
    for s in (-1, 1):
        for k in range(6):
            g.box(n, (-7, -22 - k * 9), (7, -25 - k * 9), s * 0.0110, s * 0.0143, "goma", 0.0005)
    g.anchor("mano_" + n, (0, -48))


def grip_angled(g, gun):
    n = "angular"
    foregrip_mount(g, n, gun, -44, 40)
    # Cuña: baja despacio desde delante y acaba en un talón
    fr = [(56, -5), (50, -9), (30, -19), (8, -30), (-14, -40), (-30, -45), (-40, -42), (-47, -30), (-50, -12), (-50, -5)]
    ob = g.plate(n, fr, 0.0150, "polimero", 0.0050, [[(-18, -11), (-38, -11), (-36, -30), (-28, -34), (-14, -27)]])
    del ob
    for k in range(6):
        x = 38 - k * 10
        y = -15 - k * 4.9
        g.box(n, (x, y - 0.4), (x - 5, y - 3.4), -0.0112, 0.0112, "goma", 0.0010)
    g.anchor("mano_" + n, (8, -22))


def grip_precision(g, gun):
    n = "precision"
    if gun == "ak47":
        a = [(30, 3), (31, -3), (27, -10), (17, -22), (12, -38), (6, -55), (1, -72), (-3, -84), (-8, -90)]
        b = [(-30, 4), (-31, 0), (-27, -9), (-26, -21), (-32, -38), (-39, -54), (-45, -69), (-46, -80), (-40, -88)]
    else:
        a = [(18, -6), (17, -15), (12, -25), (10, -33), (3, -44), (-4, -56), (-9, -68), (-13, -78), (-18, -84)]
        b = [(-18, 16), (-23, 3), (-31, -9), (-37, -20), (-44, -32), (-54, -44), (-62, -56), (-66, -66), (-62, -73)]
    w = [0.0118, 0.0136, 0.0146, 0.0154, 0.0160, 0.0162, 0.0160, 0.0156, 0.0138]
    g.loft(n, list(zip(a, b, w)), FIT[gun]["grip"], 2.6, 22)
    for i in (3, 4, 5):   # apoyos de los dedos
        p, q = base.lerp(a[i], a[i + 1], 0.0), base.lerp(a[i], a[i + 1], 0.55)
        g.loft(n, [((p[0] + 3.0, p[1]), (p[0] - 10, p[1] - 2), 0.0120, 2.2), ((q[0] + 5.0, q[1]), (q[0] - 10, q[1] - 2), 0.0132, 2.2)], FIT[gun]["grip"], segs=14)
    # Repisa regulable para la palma y su tornillo
    c = base.lerp(a[-2], b[-2], 0.5)
    g.loft(n, [((c[0] + 27, c[1] + 0), (c[0] - 29, c[1] + 5), 0.0200, 2.5), ((c[0] + 29, c[1] - 3), (c[0] - 31, c[1] + 2), 0.0214, 2.5), ((c[0] + 28, c[1] - 7), (c[0] - 31, c[1] - 2), 0.0212, 2.5), ((c[0] + 24, c[1] - 9), (c[0] - 27, c[1] - 4), 0.0190, 2.5)], "goma", segs=22)
    g.pin(n, base.lerp(a[4], b[4], 0.72), 0.0034, -0.0172, 0.0172, "acero", 10, 0.0008)


# ---------------------------------------------------------------- todo junto

def build(gun):
    fit = FIT[gun]
    g = Gun("accesorios_" + gun, Mm())
    for f in (red_dot, holographic, scope):
        f(g, gun, fit["axis"])
    for f in (compensator, suppressor, heavy_barrel):
        f(g, gun, fit["muzzle"])
    for f in (stock_light, stock_tactical, stock_heavy, grip_vertical, grip_angled, grip_precision):
        f(g, gun)
    g.px = fit["px"]
    mag_extended(g, gun)
    mag_fast(g, gun)
    f, u = g.px(*fit["mag"])
    return g, {"cargador_ampliado": Vector((0, f, u)), "cargador_rapido": Vector((0, f, u))}


if __name__ == "__main__":
    for name in sys.argv[1:] or ["ak47", "m16"]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        base._mats.clear()
        base.m_nodes.clear()
        base.finish(*build(name))
