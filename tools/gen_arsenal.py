"""Modelos y texturas de las diez armas convencionales de la v0.56.0 y la KRISS Vector, a partir de las fotos de Sergio.

    pip install bpy
    python3 tools/gen_arsenal.py            (todas; o "mp7", "scar"...)

Usa las piezas, materiales y horneado de gen_rifles.py. Las coordenadas son píxeles de cada foto, enderezada con el
cañón horizontal y ampliada a 1500 px de ancho; la recortada, sin foto, va en milímetros desde la empuñadura.
Las fotos llevan accesorios: aquí se modela solo el arma de serie, sin marcas ni textos.

Los nodos "x_<accesorio>" son accesorios que solo valen para esa arma (cargadores, cantoneras, tubos...). El juego
no los monta de serie: RifleModel los guarda y los pone en su sitio al equiparlos.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_accessories as A
import gen_pistol_shotgun  # noqa: F401  (materiales de la pistola y la escopeta)
import gen_rifles as G
from gen_rifles import Gun, Px, lerp

G.MATS.update({
    "arena": ((0.36, 0.265, 0.165), (0.43, 0.32, 0.205), 0.60, 0.0, 0.20),
    "arena_metal": ((0.40, 0.325, 0.175), (0.47, 0.385, 0.215), 0.42, 0.30, 0.40),
    "arena_goma": ((0.30, 0.225, 0.145), (0.36, 0.27, 0.18), 0.80, 0.0, 0.05),
    "blanco": ((0.56, 0.56, 0.55), (0.64, 0.64, 0.63), 0.46, 0.0, 0.22),
    "gris_claro": ((0.34, 0.34, 0.34), (0.40, 0.40, 0.40), 0.70, 0.0, 0.05),
    "gris": ((0.105, 0.100, 0.092), (0.135, 0.128, 0.118), 0.58, 0.0, 0.25),
    "corredera": ((0.040, 0.041, 0.043), (0.058, 0.059, 0.061), 0.38, 0.45, 0.55),
    "acero_viejo": ((0.115, 0.105, 0.095), (0.215, 0.165, 0.120), 0.46, 0.55, 0.6),
    "madera_vieja": ((0.200, 0.080, 0.030), (0.080, 0.028, 0.012), 0.50, 0.0, 0.6),
    "cinta": ((0.060, 0.052, 0.042), (0.095, 0.082, 0.064), 0.88, 0.0, 0.05),
})
G.WORN.update({"arena": (0.52, 0.42, 0.30), "arena_metal": (0.62, 0.57, 0.46), "gris": (0.30, 0.29, 0.27), "blanco": (0.36, 0.36, 0.36), "acero_viejo": (0.52, 0.50, 0.47)})

S = (-1, 1)


# ---------------------------------------------------------------- piezas repetidas

def hider(g, y, x0, x1, r, mat="pavonado", slots=6):
    """Bocacha apagallamas con ventanas, de x0 (arma) a x1 (boca)."""
    d = 1 if x1 > x0 else -1
    k = abs(x1 - x0)
    ob = g.lathe("canon", y, [(x0, r * 0.8), (x0 + d * k * 0.04, r), (x0 + d * k * 0.3, r), (x0 + d * k * 0.34, r * 0.9), (x0 + d * k * 0.38, r), (x1 - d * 3, r), (x1, r * 0.9), (x1, r * 0.5), (x1 - d * 6, r * 0.42)], mat, 22)
    f, _ = g.px((x0 + x1) / 2 + d * k * 0.14, y)
    _, u = g.px(0, y)
    from mathutils import Matrix
    for i in range(slots):
        bpy.ops.mesh.primitive_cube_add(size=1)
        c = bpy.context.object
        c.data.transform(Matrix.Translation((0, f, u)) @ Matrix.Rotation(math.tau * (i + 0.5) / slots, 4, "Y") @ Matrix.Translation((0, 0, r)) @ Matrix.Diagonal((r * 0.32, k * g.px.s * 0.42, r * 0.8, 1)))
        c.data.materials.append(G.material("hueco"))
        G.boolean(ob, c)
    g.lathe("canon", y, [(x1 - d * 5, r * 0.44), (x1 - d * 5.5, r * 0.44)], "hueco", 12)


def flip_sight(g, x, y, front, mat="pavonado"):
    """Mira abatible de hierro sobre el raíl, en (x, y): anillo atrás y punto con orejas delante."""
    s = 0.001 / g.px.s
    g.plate("mira", [(x - 13 * s, y), (x + 13 * s, y), (x + 13 * s, y - 8 * s), (x - 13 * s, y - 8 * s)], 0.0120, mat, 0.0014)
    g.pin("mira", (x, y - 4 * s), 0.0036, 0.0110, 0.0165, "acero", 10)
    if front:
        o = g.plate("mira", [(x - 6 * s, y - 6 * s), (x + 6 * s, y - 6 * s), (x + 4 * s, y - 27 * s), (x - 4 * s, y - 27 * s)], 0.0110, mat, 0.0010)
        g.cut(o, (x - 20 * s, y - 13 * s), (x + 20 * s, y - 40 * s), -0.0078, 0.0078)
        g.post("mira", (x, y - 9 * s), 0.0012, 0.0150, "acero")
    else:
        o = g.plate("mira", [(x - 5 * s, y - 6 * s), (x + 5 * s, y - 6 * s), (x + 3 * s, y - 29 * s), (x - 3 * s, y - 29 * s)], 0.0095, mat, 0.0010)
        g.cut(o, (x - 20 * s, y - 17 * s), (x + 20 * s, y - 25 * s), -0.0042, 0.0042)


def rail_top(g, node, x0, x1, y, mat):
    g.rail(node, x0, x1, "up", g.px(0, y)[1], 0.0104, -0.0020, 0.0060, mat)


def mags(g, front, rear, half, mat, bands, steps, long_by, base=True):
    """Cargador de serie y sus dos variantes: "x_cargador_ampliado" (más largo) y "x_cargador_rapido" (más corto y con lazo)."""
    def body(node, f, r, h, m, sides=7.0):
        g.loft(node, [(a, b, h, sides) for a, b in zip(f, r)], m, segs=18, smooth=40)

    def rib(node, f, r, h, m):
        for t0, t1, out in bands:
            g.loft(node, [(lerp(a, b, t0), lerp(a, b, t1), h + out, 6.0) for a, b in zip(f, r)], m, segs=12)

    unit = 0.001 / g.px.s
    body("cargador", front, rear, half, mat)
    rib("cargador", front[1:], rear[1:], half, mat)
    if base:
        A.floor_plate(g, "cargador", front[-1], rear[-1], half + 0.0010, "pavonado" if mat != "arena" else "arena", 5 * unit)
    # Ampliado: sigue la curva del último tramo
    f, r = list(front), list(rear)
    for _ in range(steps):
        da = (f[-1][0] - f[-2][0], f[-1][1] - f[-2][1])
        db = (r[-1][0] - r[-2][0], r[-1][1] - r[-2][1])
        la, lb = math.hypot(*da), math.hypot(*db)
        k = long_by * unit / steps
        f.append((f[-1][0] + da[0] / la * k, f[-1][1] + da[1] / la * k))
        r.append((r[-1][0] + db[0] / lb * k, r[-1][1] + db[1] / lb * k))
    n = "x_cargador_ampliado"
    body(n, f, r, half, mat)
    rib(n, f[1:], r[1:], half, mat)
    j = len(front) - 1
    g.loft(n, [(lerp(lerp(f[j], f[j + 1], t), lerp(r[j], r[j + 1], t), -0.03), lerp(lerp(f[j], f[j + 1], t), lerp(r[j], r[j + 1], t), 1.03), half + 0.0028, 7.0) for t in (0.0, 0.4)], "pavonado", segs=18)
    A.floor_plate(g, n, f[-1], r[-1], half + 0.0014, "pavonado", 8 * unit)
    # Rápido: polímero con lazo de goma para tirar de él
    n = "x_cargador_rapido"
    q = 0.75 if base else 1.0
    ff = [*front[:-1], lerp(front[-2], front[-1], q)]
    rr = [*rear[:-1], lerp(rear[-2], rear[-1], q)]
    body(n, ff, rr, half + 0.0004, "polimero", 6.0)
    out = A.floor_plate(g, n, ff[-1], rr[-1], half + 0.0012, "polimero", 9 * unit)
    a, b = ff[-1], rr[-1]
    path = [(0.12, 7), (0.16, 24), (0.34, 34), (0.66, 34), (0.84, 24), (0.88, 7)]
    g.strip(n, [(lerp(a, b, t)[0] + out.x * d * unit, lerp(a, b, t)[1] + out.y * d * unit) for t, d in path], 4.5 * unit, 0.0060, "goma")


def shell_part(g, at, x_len=62):
    """Cartucho de la recarga, tumbado bajo el arma en `at` (centro), con el culote hacia atrás."""
    d = g.px.flip
    k = 0.001 / g.px.s
    x, y = at
    g.lathe("cartucho", y, [(x - d * 14 * k, 0.0088), (x + d * 24 * k, 0.0092), (x + d * 27 * k, 0.0080), (x + d * 28 * k, 0.0030)], "vaina", 14)
    g.lathe("cartucho", y, [(x - d * 28 * k, 0.0050), (x - d * 28 * k, 0.0104), (x - d * 25 * k, 0.0104), (x - d * 24.5 * k, 0.0096), (x - d * 12 * k, 0.0096), (x - d * 11.5 * k, 0.0088)], "laton", 14)


def side_saddle(g, x, y, half, rows=5):
    """"x_portacartuchos": placa en el lado izquierdo con cartuchos en vertical."""
    k = 0.001 / g.px.s
    n = "x_portacartuchos"
    w = rows * 11.5 * k
    g.plate(n, [(x - w, y - 17 * k), (x + w, y - 17 * k), (x + w, y + 17 * k), (x - w, y + 17 * k)], 0.0014, "pavonado", 0.0006, (), -half - 0.0014)
    g.plate(n, [(x - w, y - 7 * k), (x + w, y - 7 * k), (x + w, y + 9 * k), (x - w, y + 9 * k)], 0.0062, "goma", 0.0020, (), -half - 0.0085)
    f0, _ = g.px(x, y)
    for i in range(rows):
        cx = x + (i - (rows - 1) / 2) * 22.6 * k
        f, u = g.px(cx, y)
        for r, z0, z1, m in ((0.0098, -0.026, 0.022, "vaina"), (0.0104, 0.018, 0.032, "laton")):
            verts, faces, segs = [], [], 12
            for z, rr in ((z0, r * 0.88), (z0 + 0.001, r), (z1 - 0.001, r), (z1, r * 0.9)):
                for j in range(segs):
                    t = math.tau * j / segs
                    verts.append((-half - 0.0120 + math.cos(t) * rr, f + math.sin(t) * rr, u + z))
            for q in range(3):
                for j in range(segs):
                    j2 = (j + 1) % segs
                    faces.append((q * segs + j, q * segs + j2, (q + 1) * segs + j2, (q + 1) * segs + j))
            faces += [tuple(range(segs)), tuple(range(3 * segs, 4 * segs))]
            g.mesh(n, verts, faces, m)


def recoil_pad(g, top, bottom, half):
    """"x_cantonera": goma gruesa sobre la cantonera de serie, entre dos puntos de la foto."""
    k = 0.001 / g.px.s * g.px.flip
    n = "x_cantonera"
    g.loft(n, [((top[0] + dx * k, top[1] + dy), (bottom[0] + dx * k, bottom[1] - dy), half + h, 2.8) for dx, dy, h in ((12, 0, 0.0008), (10, -2, 0.0024), (-4, -2, 0.0026), (-5, 0, 0.0016), (-7, 0, 0.0016), (-8, -2, 0.0026), (-22, 0, 0.0024), (-28, 9, 0.0004))], "goma", segs=24)
    for i in range(6):
        c = lerp(top, bottom, 0.14 + i * 0.145)
        g.pin(n, (c[0] - 15 * k, c[1]), 0.0036, -half - 0.0030, half + 0.0030, "hueco", 10, 0.0004)


# ---------------------------------------------------------------- subfusiles

def mp7():
    g = Gun("mp7", Px(655, 335, 0.00055, False))
    body = g.plate("cajon", [(376, 178), (398, 160), (1062, 160), (1106, 164), (1128, 215), (1146, 283), (1136, 296), (1118, 300), (870, 300), (866, 290), (738, 292), (712, 324), (383, 321), (378, 300), (366, 284), (366, 250), (376, 248)], 0.0205, "polimero", 0.0040)
    g.cut(body, (716, 204), (800, 238), 0.0070, 0.04)
    g.box("cajon", (714, 203), (802, 239), -0.004, 0.0066, "hueco")
    # Lomos y juntas: placa superior, faldón y morro con sus rebajes
    for s in S:
        g.plate("cajon", [(402, 166), (1056, 166), (1080, 172), (1096, 206), (708, 200), (700, 190), (402, 190)], 0.0012, "polimero", 0.0008, (), s * 0.0205)
        g.plate("cajon", [(388, 206), (700, 206), (722, 246), (722, 276), (700, 312), (388, 312)], 0.0012, "polimero", 0.0008, (), s * 0.0207)
        g.plate("cajon", [(545, 241), (712, 241), (715, 264), (545, 264)], 0.0004, "hueco", 0.0002, (), s * 0.0221)
        for x in (500, 612):
            g.box("cajon", (x - 11, 222), (x + 11, 233), s * 0.0212, s * 0.0224, "hueco", 0.0003)
        for at in ((410, 204), (410, 303), (1090, 247)):
            g.pin("cajon", at, 0.0042, s * 0.0205, s * 0.0232, "pavonado", 12)
            g.pin("cajon", at, 0.0020, s * 0.0226, s * 0.0238, "acero", 8, 0.0004)
        # Palanca de tiro, retén del cierre y del cargador
        g.pin("cajon", (716, 288), 0.0068, s * 0.0205, s * 0.0250, "pavonado", 16, 0.0010)
        g.plate("cajon", [(657, 264), (668, 262), (722, 284), (716, 294), (704, 291)], 0.0012, "acero", 0.0006, (), s * 0.0250)
        g.plate("cajon", [(765, 274), (820, 274), (826, 282), (818, 288), (762, 288)], 0.0020, "pavonado", 0.0008, (), s * 0.0212)
        g.plate("cajon", [(1062, 172), (1100, 172), (1134, 284), (1120, 284), (1092, 214)], 0.0010, "polimero", 0.0006, (), s * 0.0208)
    rail_top(g, "cajon", 402, 1056, 160, "pavonado")
    cy = g.px(0, 247)[1]
    for side in "lr":
        g.rail("guardamanos", 900, 1078, side, cy, 0.0104, 0.0200, 0.0268, "polimero")
    g.rail("guardamanos", 868, 1120, "down", g.px(0, 300)[1], 0.0104, -0.0020, 0.0060, "polimero")
    # Guardamontes y gatillo
    g.strip("cajon", [(712, 340), (718, 352), (732, 358), (816, 356), (828, 349), (834, 334), (842, 290)], [16, 13, 9, 9, 10, 9, 10], 0.0075, "polimero")
    g.strip("gatillo", [(744, 288), (746, 306), (754, 324), (772, 340)], [16, 11, 8, 5], 0.0042, "pavonado")
    # Palanca de montar, atrás, en T
    g.plate("palanca", [(358, 164), (374, 164), (378, 198), (360, 198)], 0.0170, "pavonado", 0.0014)
    g.box("palanca", (372, 170), (400, 184), -0.0060, 0.0060, "pavonado")
    # Cierre, por la ventana derecha
    g.lathe("cierre", 221, [(716, 0.0060), (717, 0.0098), (760, 0.0098), (761, 0.0088), (768, 0.0088), (769, 0.0098), (799, 0.0098), (800, 0.0060)], "acero", 16)
    # Empuñadura con alojamiento del cargador
    front = [(714, 316), (709, 350), (706, 390), (708, 430), (716, 470), (726, 500), (728, 512)]
    rear = [(586, 316), (594, 350), (596, 400), (596, 440), (598, 480), (602, 505), (604, 514)]
    g.loft("empunadura", [(a, b, w) for a, b, w in zip(front, rear, (0.0165, 0.0160, 0.0158, 0.0158, 0.0160, 0.0166, 0.0160))], "polimero", 3.2, 22)
    for s in S:
        for k in range(7):
            x = 616 + k * 12.5
            g.plate("empunadura", [(x, 340), (x + 5, 340), (x + 7, 470), (x + 2, 470)], 0.0008, "goma", 0.0003, (), s * 0.0160)
    # Cargador de 40
    mags(g, [(696, 330), (696, 500), (708, 560), (730, 630), (758, 690)], [(622, 330), (618, 510), (628, 580), (643, 650), (664, 706)], 0.0108, "pavonado", [(0.10, 0.18, 0.0012), (0.78, 0.86, 0.0012)], 3, 42)
    # Culata retráctil: dos varillas y cantonera
    for s in S:
        g.box("culata", (120, 226), (380, 247), s * 0.0125 - 0.0028, s * 0.0125 + 0.0028, "pavonado", 0.0010)
    g.plate("culata", [(30, 222), (42, 212), (122, 213), (138, 226), (138, 252), (134, 326), (106, 436), (96, 448), (60, 448), (50, 432), (32, 262)], 0.0170, "polimero", 0.0032, [[(104, 254), (128, 254), (124, 322), (104, 328)]])
    g.plate("culata", [(28, 226), (40, 216), (62, 444), (54, 440), (30, 262)], 0.0182, "goma", 0.0018)
    for s in S:
        g.pin("culata", (112, 375), 0.0040, s * 0.0160, s * 0.0176, "hueco", 12, 0.0004)
        g.plate("culata", [(56, 236), (92, 236), (88, 300), (66, 300)], 0.0008, "polimero", 0.0006, (), s * 0.0172)
    # Cañón y bocacha
    g.lathe("canon", 240, [(1100, 0.0075), (1142, 0.0075), (1143, 0.0092), (1150, 0.0092)], "pavonado", 16)
    hider(g, 240, 1150, 1222, 0.0112)
    g.lathe("canon", 194, [(1100, 0.0040), (1138, 0.0040), (1140, 0.0030)], "pavonado", 10)
    flip_sight(g, 470, 150, False)
    flip_sight(g, 1020, 150, True)
    g.anchor("mira", (640, 150))
    g.anchor("canon", (1222, 240))
    g.anchor("culata", (366, 236))
    g.anchor("cargador", (664, 512))
    g.anchor("empunadura", (655, 340))
    g.anchor("guardamanos", (985, 310))
    g.anchor("lateral", (990, 247), -0.0268)
    g.anchor("boca", (1228, 240))
    g.anchor("expulsion", (756, 221), 0.020)
    g.anchor("mano_izq", (990, 302))
    return g


def usc():
    g = Gun("usc", Px(1085, 290, 0.00076, True))
    # Cuerpo de polímero de una pieza
    body = g.plate("cajon", [(594, 112), (650, 104), (815, 112), (822, 106), (1110, 101), (1118, 96), (1148, 97), (1198, 150), (1198, 236), (1132, 246), (1122, 280), (1060, 284), (936, 282), (925, 262), (858, 262), (842, 238), (800, 214), (622, 206), (596, 202), (590, 160)], 0.0190, "polimero", 0.0034)
    g.cut(body, (905, 124), (988, 160), 0.0060, 0.03)
    g.box("cajon", (903, 123), (990, 161), -0.004, 0.0056, "hueco")
    for s in S:
        g.plate("cajon", [(600, 152), (1110, 146), (1112, 154), (604, 160)], 0.0010, "polimero", 0.0006, (), s * 0.0194)
        g.plate("cajon", [(830, 158), (1185, 158), (1185, 226), (1116, 236), (1108, 272), (944, 272), (936, 216), (846, 212)], 0.0014, "polimero", 0.0010, (), s * 0.0194)
        g.plate("cajon", [(1116, 100), (1146, 101), (1186, 146), (1186, 160), (1116, 160)], 0.0016, "polimero", 0.0010, (), s * 0.0192)
        for at in ((1176, 184), (612, 180), (800, 186), (822, 206)):
            g.pin("cajon", at, 0.0048, s * 0.0190, s * 0.0222, "pavonado", 14)
            g.pin("cajon", at, 0.0022, s * 0.0215, s * 0.0228, "acero", 6, 0.0004)
        g.pin("cajon", (1080, 240), 0.0090, s * 0.0195, s * 0.0235, "polimero", 16, 0.0012)
        g.plate("cajon", [(1072, 230), (1084, 228), (1098, 262), (1092, 268), (1076, 246)], 0.0014, "acero", 0.0006, (), s * 0.0240)
        g.plate("cajon", [(950, 206), (962, 206), (964, 256), (952, 258)], 0.0016, "pavonado", 0.0006, (), s * 0.0212)
    # Ranura y palanca de montar (izquierda)
    g.box("cajon", (668, 112), (815, 128), -0.0202, -0.0188, "hueco", 0.0003)
    g.plate("palanca", [(668, 108), (696, 108), (696, 132), (668, 132)], 0.0055, "pavonado", 0.0016, (), -0.0240)
    rail_top(g, "cajon", 822, 1108, 103, "pavonado")
    # Torre del punto de mira
    tower = g.plate("canon", [(594, 116), (600, 72), (610, 47), (636, 46), (644, 74), (668, 112)], 0.0125, "polimero", 0.0020)
    g.cut(tower, (580, 30), (680, 84), -0.0080, 0.0080)
    g.post("canon", (622, 84), 0.0014, 0.0230, "acero")
    flip_sight(g, 1084, 95, False)
    # Guardamanos con raíles laterales y abajo
    cy = g.px(0, 183)[1]
    for side in "lr":
        g.rail("guardamanos", 624, 794, side, cy, 0.0104, 0.0185, 0.0252, "polimero")
    g.rail("guardamanos", 620, 800, "down", g.px(0, 208)[1], 0.0104, -0.0020, 0.0062, "polimero")
    g.plate("guardamanos", [(592, 200), (620, 200), (620, 240), (612, 256), (594, 252)], 0.0150, "polimero", 0.0024)
    # Guardamontes, gatillo y alojamiento del cargador
    g.strip("cajon", [(932, 272), (938, 306), (962, 326), (1000, 330), (1044, 326), (1072, 306)], [14, 11, 9, 9, 10, 14], 0.0080, "polimero")
    g.strip("gatillo", [(1022, 278), (1022, 296), (1016, 310), (1002, 320)], [14, 10, 8, 5], 0.0042, "pavonado")
    g.plate("cajon", [(860, 220), (938, 220), (928, 306), (854, 299)], 0.0170, "polimero", 0.0024)
    g.plate("cajon", [(928, 292), (938, 292), (934, 330), (922, 330)], 0.0060, "pavonado", 0.0010)
    # Cierre
    g.lathe("cierre", 142, [(905, 0.0060), (906, 0.0118), (948, 0.0118), (949, 0.0105), (958, 0.0105), (959, 0.0118), (988, 0.0118), (989, 0.0070)], "acero", 16)
    # Empuñadura
    a = [(1056, 276), (1062, 300), (1070, 330), (1080, 372), (1090, 408), (1096, 424)]
    b = [(1126, 262), (1132, 290), (1140, 316), (1156, 352), (1171, 388), (1172, 400)]
    g.loft("empunadura", list(zip(a, b, (0.0150, 0.0158, 0.0160, 0.0162, 0.0164, 0.0150))), "polimero", 2.8, 20)
    for s in S:
        for k in range(8):
            p, q = lerp((1074, 316), (1096, 400), k / 8), lerp((1130, 296), (1158, 376), k / 8)
            g.plate("empunadura", [p, q, (q[0] + 1, q[1] + 5), (p[0] + 1, p[1] + 5)], 0.0008, "goma", 0.0003, (), s * 0.0160)
    # Cargador recto de 25
    mags(g, [(866, 236), (852, 312), (832, 410), (812, 510), (790, 612)], [(930, 236), (918, 316), (899, 414), (879, 514), (857, 622)], 0.0128, "pavonado", [(0.12, 0.20, 0.0014), (0.46, 0.54, 0.0014), (0.80, 0.88, 0.0014)], 3, 60)
    # Culata calada
    g.plate("culata", [(1196, 142), (1226, 166), (1290, 184), (1420, 192), (1448, 194), (1440, 354), (1424, 358), (1362, 334), (1292, 286), (1196, 236)], 0.0130, "polimero", 0.0034, [[(1328, 210), (1420, 212), (1414, 322), (1392, 332), (1322, 262)], [(1222, 214), (1292, 206), (1272, 234), (1262, 246)]])
    g.plate("culata", [(1194, 140), (1212, 148), (1212, 236), (1194, 238)], 0.0175, "polimero", 0.0024)
    g.plate("culata", [(1440, 188), (1458, 194), (1450, 358), (1432, 360)], 0.0180, "goma", 0.0026)
    # Cañón
    g.lathe("canon", 164, [(600, 0.0150), (592, 0.0170), (570, 0.0170), (568, 0.0135), (548, 0.0130), (547, 0.0090), (432, 0.0086), (431, 0.0098), (408, 0.0098), (406, 0.0090), (406, 0.0062), (412, 0.0060)], "pavonado", 22)
    g.lathe("canon", 164, [(411, 0.0060), (411.5, 0.0060)], "hueco", 12)
    g.anchor("mira", (965, 95))
    g.anchor("canon", (406, 164))
    g.anchor("culata", (1198, 178))
    g.anchor("cargador", (892, 300))
    g.anchor("empunadura", (1092, 282))
    g.anchor("guardamanos", (712, 216))
    g.anchor("lateral", (704, 183), -0.0252)
    g.anchor("boca", (400, 164))
    g.anchor("expulsion", (946, 142), 0.020)
    g.anchor("mano_izq", (706, 210))
    return g


# ---------------------------------------------------------------- fusiles

def ar_grip(g, pts, mat, goma):
    g.loft("empunadura", [(a, b, w) for a, b, w in pts], mat, 2.9, 20)
    a0, b0, _ = pts[1]
    a1, b1, _ = pts[-2]
    for s in S:
        for k in range(9):
            t = (k + 0.5) / 9
            p, q = lerp(lerp(a0, a1, t), lerp(b0, b1, t), 0.22), lerp(lerp(a0, a1, t), lerp(b0, b1, t), 0.80)
            g.plate("empunadura", [p, q, (q[0] - 1, q[1] + 5), (p[0] - 1, p[1] + 5)], 0.0007, goma, 0.0003, (), s * (pts[2][2] - 0.0002))


def hk416():
    g = Gun("hk416", Px(325, 330, 0.00064, False))
    up = g.loft("cajon", [((298, 186), (298, 262), 0.0140), ((304, 182), (304, 264), 0.0160), ((420, 181), (420, 264), 0.0166), ((560, 181), (560, 266), 0.0168), ((568, 184), (568, 264), 0.0155)], "anodizado", 3.6, 24)
    g.cut(up, (426, 208), (548, 248), 0.0060, 0.03)
    g.box("cajon", (424, 207), (550, 249), -0.004, 0.0056, "hueco")
    g.plate("cajon", [(426, 247), (548, 247), (548, 262), (426, 262)], 0.0010, "pavonado", 0.0004, (), 0.0176)      # tapa abierta
    g.plate("cajon", [(398, 204), (424, 200), (424, 236), (402, 226)], 0.0040, "anodizado", 0.0024, (), 0.0180)      # deflector
    g.pin("cajon", (352, 236), 0.0072, 0.0130, 0.0245, "anodizado", 14, 0.0012)      # ayuda de cierre
    rail_top(g, "cajon", 304, 566, 181, "anodizado")
    g.plate("palanca", [(288, 188), (306, 188), (306, 200), (288, 200)], 0.0225, "pavonado", 0.0016)
    # Cajón inferior
    g.plate("cajon", [(300, 258), (568, 258), (572, 282), (560, 292), (560, 330), (448, 334), (396, 330), (352, 332), (344, 306), (304, 296)], 0.0128, "anodizado", 0.0018)
    g.plate("cajon", [(450, 288), (558, 288), (562, 378), (448, 381)], 0.0165, "anodizado", 0.0022)
    for s in S:
        g.plate("cajon", [(462, 300), (546, 300), (549, 366), (460, 368)], 0.0008, "anodizado", 0.0006, (), s * 0.0168)
        for at in ((558, 278), (318, 272), (420, 274)):
            g.pin("cajon", at, 0.0040, s * 0.0125, s * 0.0150, "pavonado", 12)
        g.pin("cajon", (352, 296), 0.0052, s * 0.0125, s * 0.0158, "pavonado", 14)      # selector
        g.plate("cajon", [(350, 290), (382, 293), (382, 300), (350, 302)], 0.0012, "acero", 0.0005, (), s * 0.0164)
        g.pin("cajon", (438, 298), 0.0056, s * 0.0125, s * 0.0162, "pavonado", 14)
        g.plate("cajon", [(424, 262), (446, 262), (444, 290), (430, 286)], 0.0014, "pavonado", 0.0006, (), s * 0.0142)
    g.strip("cajon", [(352, 330), (366, 366), (384, 378), (396, 390), (432, 392), (450, 378)], [16, 9, 8, 7, 7, 10], 0.0062, "anodizado")
    g.strip("gatillo", [(398, 326), (402, 342), (408, 356), (424, 368)], [13, 9, 7, 5], 0.0038, "acero")
    # Guardamanos flotante con ventanas
    g.loft("guardamanos", [((566, 188), (566, 288), 0.0180, 4.4), ((569, 184), (569, 291), 0.0202, 4.4), ((1012, 184), (1012, 291), 0.0202, 4.4), ((1015, 188), (1015, 288), 0.0185, 4.4)], "anodizado", segs=24, smooth=32)
    rail_top(g, "guardamanos", 568, 1014, 184, "anodizado")
    for s in S:
        for k in range(6):
            x = 588 + k * 71
            for y0, y1, x0 in ((228, 242, 0.0196), (258, 268, 0.0196)):
                g.plate("guardamanos", [(x, (y0 + y1) / 2), (x + 6, y0), (x + 48, y0), (x + 54, (y0 + y1) / 2), (x + 48, y1), (x + 6, y1)], 0.0008, "hueco", 0.0003, (), s * 0.0202)
        g.plate("guardamanos", [(578, 196), (668, 196), (660, 216), (578, 216)], 0.0010, "anodizado", 0.0007, (), s * 0.0196)
    for k in range(6):
        g.box("guardamanos", (590 + k * 71, 289), (640 + k * 71, 292.5), -0.0036, 0.0036, "hueco", 0.0003)
    # Cañón, bloque de gases y bocacha
    g.lathe("canon", 236, [(1000, 0.0088), (1134, 0.0088), (1136, 0.0102), (1144, 0.0102)], "pavonado", 18)
    hider(g, 236, 1144, 1212, 0.0112)
    # Cierre
    g.lathe("cierre", 228, [(426, 0.0060), (427, 0.0112), (462, 0.0112), (463, 0.0100), (474, 0.0100), (475, 0.0112), (546, 0.0112), (547, 0.0070)], "acero", 16)
    # Empuñadura
    ar_grip(g, [((376, 326), (306, 296), 0.0122), ((370, 346), (314, 320), 0.0138), ((366, 372), (310, 350), 0.0148), ((360, 410), (293, 394), 0.0150), ((352, 452), (276, 440), 0.0152), ((347, 486), (264, 478), 0.0152), ((345, 498), (268, 492), 0.0136)], "polimero", "goma")
    # Culata regulable: tubo, cuerpo triangular y cantonera curva
    g.lathe("culata", 232, [(300, 0.0168), (298, 0.0184), (282, 0.0184), (280, 0.0150), (250, 0.0148), (60, 0.0148)], "pavonado", 20)
    g.loft("culata", [((268, 212), (268, 258), 0.0165), ((262, 206), (262, 262), 0.0182), ((200, 205), (200, 280), 0.0186), ((60, 203), (60, 284), 0.0186), ((44, 206), (44, 282), 0.0176)], "polimero", 3.2, 22)
    g.plate("culata", [(236, 262), (236, 316), (192, 318), (164, 336), (104, 398), (62, 404), (46, 390), (34, 330), (30, 262)], 0.0155, "polimero", 0.0034, [[(72, 292), (160, 292), (136, 322), (92, 366), (74, 370)]])
    g.loft("culata", [((36, 203), (62, 406), 0.0180), ((26, 201), (54, 409), 0.0196), ((8, 210), (36, 402), 0.0196), ((2, 224), (30, 388), 0.0180)], "goma", 3.0, 22)
    # Cargador de 30
    mags(g, [(554, 292), (555, 380), (560, 440), (570, 506), (582, 566)], [(456, 292), (457, 384), (462, 448), (471, 516), (482, 580)], 0.0116, "polimero", [(0.10, 0.17, 0.0014), (0.30, 0.46, 0.0016), (0.56, 0.72, 0.0016), (0.84, 0.91, 0.0014)], 3, 66)
    flip_sight(g, 336, 172, False)
    flip_sight(g, 985, 175, True)
    g.anchor("mira", (470, 171))
    g.anchor("canon", (1212, 236))
    g.anchor("culata", (299, 232))
    g.anchor("cargador", (506, 380))
    g.anchor("empunadura", (346, 312))
    g.anchor("guardamanos", (800, 293))
    g.anchor("lateral", (900, 210), -0.0202)
    g.anchor("boca", (1218, 236))
    g.anchor("expulsion", (486, 228), 0.019)
    g.anchor("mano_izq", (790, 290))
    return g


def scar():
    g = Gun("scar", Px(505, 310, 0.000677, False))
    # Cajón superior de aluminio, de una pieza, y raíles negros
    up = g.loft("cajon", [((446, 150), (446, 229), 0.0170), ((450, 146), (450, 230), 0.0186), ((700, 143), (700, 230), 0.0190), ((1080, 140), (1080, 226), 0.0190), ((1086, 144), (1086, 222), 0.0176)], "arena_metal", 5.0, 24, 32)
    g.cut(up, (656, 192), (802, 217), 0.0070, 0.03)
    g.box("cajon", (654, 191), (804, 218), -0.004, 0.0066, "hueco")
    rail_top(g, "cajon", 446, 1084, 142, "arena_metal")
    for s in S:
        g.plate("cajon", [(656, 157), (884, 154), (884, 166), (656, 170)], 0.0006, "hueco", 0.0003, (), s * 0.0189)
        g.pin("cajon", (873, 162), 0.0062, s * 0.0180, s * 0.0218, "pavonado", 14)
        for x in (902, 954, 1006):
            g.plate("cajon", [(x, 160), (x + 4, 156), (x + 36, 155), (x + 40, 159), (x + 36, 164), (x + 4, 165)], 0.0006, "hueco", 0.0003, (), s * 0.0189)
        g.plate("cajon", [(806, 204), (822, 194), (872, 194), (886, 203), (872, 214), (822, 214)], 0.0020, "pavonado", 0.0010, (), s * 0.0198)
        for at in ((460, 209), (478, 209), (822, 204), (838, 204), (856, 204), (1068, 155)):
            g.pin("cajon", at, 0.0032, s * 0.0186, s * (0.0226 if 800 < at[0] < 900 else 0.0204), "pavonado", 10)
        # Palanca de montar, a los dos lados
        g.plate("cierre", [(610, 206), (634, 196), (656, 196), (656, 214), (634, 216)], 0.0055, "pavonado", 0.0016, (), s * 0.0240)
    # Raíles laterales y de abajo
    g.plate("guardamanos", [(834, 222), (942, 220), (942, 190), (1094, 188), (1092, 238), (834, 246)], 0.0186, "pavonado", 0.0016)
    cy = g.px(0, 204)[1]
    for side in "lr":
        g.rail("guardamanos", 946, 1094, side, cy, 0.0104, 0.0180, 0.0252, "pavonado")
    g.rail("guardamanos", 834, 1090, "down", g.px(0, 240)[1], 0.0104, -0.0020, 0.0060, "pavonado")
    # Cajón inferior de polímero
    g.plate("cajon", [(450, 228), (832, 224), (830, 246), (808, 254), (804, 308), (788, 318), (666, 340), (664, 346), (592, 347), (570, 332), (524, 298), (456, 280)], 0.0165, "arena", 0.0028, [[(598, 299), (656, 296), (660, 334), (606, 338)]])
    for s in S:
        g.plate("cajon", [(674, 256), (796, 250), (794, 304), (676, 326)], 0.0014, "arena", 0.0010, (), s * 0.0166)
        g.plate("cajon", [(634, 250), (682, 248), (686, 282), (630, 284)], 0.0014, "arena", 0.0010, (), s * 0.0168)
        g.pin("cajon", (661, 268), 0.0070, s * 0.0170, s * 0.0202, "pavonado", 16)
        g.pin("cajon", (815, 239), 0.0068, s * 0.0160, s * 0.0186, "acero", 14)
        for at in ((545, 241), (600, 283), (640, 262), (660, 245)):
            g.pin("cajon", at, 0.0030, s * 0.0160, s * 0.0182, "pavonado", 10)
        g.pin("cajon", (569, 260), 0.0066, s * 0.0160, s * 0.0205, "pavonado", 14)
        g.plate("cajon", [(546, 258), (572, 254), (572, 266), (548, 266)], 0.0014, "pavonado", 0.0006, (), s * 0.0208)
    g.strip("gatillo", [(618, 296), (612, 308), (614, 322), (624, 334)], [12, 9, 7, 5], 0.0040, "pavonado")
    # Cañón, bloque de gases y freno
    g.lathe("canon", 197, [(1080, 0.0130), (1104, 0.0130), (1106, 0.0122), (1144, 0.0122), (1146, 0.0100), (1150, 0.0084), (1354, 0.0078), (1356, 0.0100), (1366, 0.0100)], "acero_viejo", 20)
    g.lathe("canon", 164, [(1086, 0.0075), (1140, 0.0075), (1142, 0.0062)], "pavonado", 14)
    g.plate("canon", [(1092, 160), (1138, 160), (1140, 190), (1092, 190)], 0.0070, "pavonado", 0.0012)
    hider(g, 195, 1366, 1462, 0.0112, "pavonado", 4)
    # Cierre
    g.lathe("cierre", 204, [(656, 0.0060), (657, 0.0116), (700, 0.0116), (701, 0.0104), (712, 0.0104), (713, 0.0116), (800, 0.0116), (801, 0.0070)], "acero", 16)
    # Empuñadura
    ar_grip(g, [((568, 300), (478, 274), 0.0130), ((566, 326), (492, 298), 0.0144), ((558, 358), (490, 332), 0.0150), ((545, 392), (474, 368), 0.0152), ((530, 424), (454, 406), 0.0154), ((520, 446), (438, 436), 0.0152), ((516, 452), (444, 446), 0.0136)], "arena", "arena_goma")
    # Culata plegable: bisagra, cuerpo, carrillera y cantonera
    g.plate("culata", [(408, 152), (440, 148), (448, 160), (452, 280), (440, 286), (404, 282)], 0.0195, "arena", 0.0026)
    g.plate("culata", [(440, 146), (452, 146), (456, 282), (442, 284)], 0.0200, "pavonado", 0.0014)
    for y in (194, 236):
        g.box("culata", (410, y), (436, y + 26), -0.0204, 0.0204, "arena", 0.0014)
    top = [(410, 156), (330, 168), (228, 180), (186, 186), (120, 190), (72, 192)]
    bot = [(410, 276), (330, 281), (232, 283), (188, 290), (120, 372), (76, 414)]
    g.loft("culata", list(zip(top, bot, (0.0166, 0.0176, 0.0178, 0.0174, 0.0172, 0.0172))), "arena", 4.4, 22, 34)
    for s in S:
        g.plate("culata", [(222, 184), (400, 168), (400, 232), (232, 256), (212, 236)], 0.0016, "arena", 0.0012, (), s * 0.0180)
        g.plate("culata", [(78, 196), (130, 197), (130, 204), (78, 204)], 0.0008, "hueco", 0.0003, (), s * 0.0172)
        for at in ((392, 184), (76, 299)):
            g.pin("culata", at, 0.0038, s * 0.0168, s * 0.0186, "pavonado", 12)
    for k in range(8):
        x, y = 176 - k * 8.6, 298 + k * 11
        g.box("culata", (x - 9, y), (x + 5, y + 5), -0.0140, 0.0140, "arena", 0.0008)
    g.loft("culata", [((74, 182), (82, 424), 0.0182), ((66, 178), (76, 430), 0.0196), ((42, 180), (52, 432), 0.0196), ((32, 192), (44, 420), 0.0178)], "goma", 3.2, 22)
    # Cargador de 20, recto
    mags(g, [(790, 256), (790, 330), (790, 380), (790, 444)], [(674, 256), (674, 336), (675, 388), (677, 452)], 0.0136, "arena", [(0.08, 0.13, 0.0012), (0.34, 0.39, 0.0014), (0.62, 0.67, 0.0014), (0.88, 0.93, 0.0012)], 3, 58)
    flip_sight(g, 484, 133, False)
    flip_sight(g, 1062, 131, True)
    g.anchor("mira", (610, 133))
    g.anchor("canon", (1462, 195))
    g.anchor("culata", (450, 200))
    g.anchor("cargador", (732, 330))
    g.anchor("empunadura", (540, 296))
    g.anchor("guardamanos", (962, 248))
    g.anchor("lateral", (1010, 204), -0.0252)
    g.anchor("boca", (1468, 195))
    g.anchor("expulsion", (730, 204), 0.020)
    g.anchor("mano_izq", (945, 242))
    return g


# ---------------------------------------------------------------- escopetas

def ksg():
    g = Gun("ksg", Px(840, 218, 0.000484, True))
    # Funda del cañón y raíl corrido
    g.loft("cajon", [((150, 50), (150, 100), 0.0150), ((156, 44), (156, 102), 0.0168), ((640, 42), (640, 102), 0.0172), ((652, 44), (652, 100), 0.0170)], "gris", 4.2, 22)
    g.plate("cajon", [(104, 38), (716, 38), (716, 46), (690, 50), (110, 48)], 0.0104, "pavonado", 0.0010)
    rail_top(g, "cajon", 104, 716, 38, "pavonado")
    for x in (170, 285, 410, 560, 690):
        g.pin("cajon", (x, 46), 0.0032, -0.0118, 0.0118, "acero", 8)
    # Cuerpo trasero, con el hueco de la culata
    g.plate("cajon", [(648, 44), (984, 42), (996, 32), (1340, 36), (1400, 48), (1452, 50), (1452, 296), (1398, 294), (1302, 206), (1212, 170), (996, 170), (968, 212), (890, 226), (800, 220), (658, 216), (650, 190), (560, 184), (560, 104), (648, 102)], 0.0215, "gris", 0.0040, [[(1356, 192), (1394, 190), (1398, 276), (1352, 232)]])
    for s in S:
        g.plate("cajon", [(660, 56), (976, 56), (976, 92), (660, 96)], 0.0010, "gris", 0.0008, (), s * 0.0216)
        g.plate("cajon", [(690, 104), (980, 100), (980, 158), (690, 160)], 0.0010, "pavonado", 0.0006, (), s * 0.0212)
        g.plate("cajon", [(660, 176), (948, 170), (944, 196), (890, 206), (664, 204)], 0.0014, "gris", 0.0010, (), s * 0.0216)
        g.plate("cajon", [(1018, 38), (1336, 40), (1350, 50), (1352, 110), (1090, 112), (1050, 92)], 0.0022, "goma", 0.0014, (), s * 0.0216)
        for at in ((657, 173), (690, 173), (830, 241), (850, 241), (900, 194), (1320, 194), (1300, 208), (1418, 66), (1425, 160), (1400, 286)):
            g.pin("cajon", at, 0.0034, s * 0.0205, s * 0.0238, "pavonado", 10)
        g.box("cajon", (820, 188), (840, 206), s * 0.0224, s * 0.0246, "pavonado")
        g.plate("cajon", [(590, 88), (646, 86), (646, 108), (594, 110)], 0.0010, "hueco", 0.0004, (), s * 0.0172)
    g.plate("cajon", [(1024, 30), (1336, 32), (1346, 44), (1026, 44)], 0.0190, "goma", 0.0040)
    g.box("cajon", (1010, 166), (1190, 173), -0.0190, 0.0190, "hueco", 0.0004)      # boca de carga y expulsión
    g.loft("culata", [((1452, 48), (1452, 298), 0.0205), ((1458, 47), (1458, 300), 0.0220), ((1476, 54), (1470, 298), 0.0220), ((1482, 66), (1474, 288), 0.0200)], "goma", 3.4, 22)
    # Los dos depósitos y el cañón
    for s in S:
        g.lathe("canon", 130, [(100, 0.0100), (102, 0.0122), (130, 0.0122), (131, 0.0114), (660, 0.0114)], "pavonado", 18, 40, s * 0.0125)
    g.lathe("canon", 68, [(150, 0.0128), (140, 0.0128), (138, 0.0112), (92, 0.0112), (88, 0.0104), (88, 0.0088), (96, 0.0084)], "pavonado", 22)
    g.lathe("canon", 68, [(95, 0.0084), (95.5, 0.0084)], "hueco", 14)
    g.plate("canon", [(112, 40), (142, 40), (146, 150), (134, 158), (116, 158), (108, 140)], 0.0140, "pavonado", 0.0020)
    # Corredera: guardamanos ancho con cuadrícula y raíl abajo
    g.loft("guardamanos", [((146, 108), (146, 178), 0.0240), ((152, 100), (152, 186), 0.0278), ((392, 100), (392, 186), 0.0282), ((402, 108), (402, 178), 0.0250)], "gris", 4.6, 26, 34)
    for s in S:
        for k in range(9):
            for j in range(2):
                x = 164 + k * 25
                g.plate("guardamanos", [(x, 108 + j * 22), (x + 20, 108 + j * 22), (x + 20, 126 + j * 22), (x, 126 + j * 22)], 0.0009, "gris", 0.0007, (), s * 0.0283)
        for x in (166, 272, 390):
            g.pin("guardamanos", (x, 166), 0.0034, s * 0.0270, s * 0.0296, "pavonado", 10)
        g.box("guardamanos", (396, 142), (600, 154), s * 0.0236, s * 0.0254, "acero", 0.0004)      # barras de acción
    g.rail("guardamanos", 150, 398, "down", g.px(0, 186)[1], 0.0104, -0.0020, 0.0058, "pavonado")
    # Guardamontes, gatillo y empuñadura
    g.strip("cajon", [(662, 212), (676, 240), (694, 270), (712, 277), (790, 276), (806, 262)], [22, 14, 11, 10, 11, 18], 0.0090, "gris")
    g.strip("gatillo", [(768, 218), (766, 234), (758, 250), (744, 262)], [15, 11, 8, 5], 0.0044, "pavonado")
    a = [(798, 214), (806, 256), (816, 300), (824, 340), (836, 380), (850, 420), (856, 442)]
    b = [(892, 222), (898, 262), (912, 300), (928, 344), (944, 384), (956, 418), (952, 440)]
    g.loft("empunadura", list(zip(a, b, (0.0165, 0.0172, 0.0178, 0.0180, 0.0182, 0.0180, 0.0162))), "goma", 2.7, 22)
    for k in range(4):
        p = lerp(a[2], a[5], k / 3.4)
        g.loft("empunadura", [((p[0] - 6, p[1]), (p[0] + 30, p[1] - 4), 0.0142, 2.2), ((p[0] - 7, p[1] + 14), (p[0] + 30, p[1] + 10), 0.0150, 2.2)], "goma", segs=14)
    # Cierre: pestaña de la corredera, a la vista por la ventana de la funda
    g.box("cierre", (604, 92), (640, 104), 0.0150, 0.0186, "acero", 0.0006)
    shell_part(g, (1110, 150))
    # Miras abatibles
    flip_sight(g, 160, 29, True)
    flip_sight(g, 672, 29, False)
    side_saddle(g, 800, 128, 0.0226, 5)
    recoil_pad(g, (1478, 48), (1472, 298), 0.0205)
    g.anchor("mira", (440, 28))
    g.anchor("canon", (88, 68))
    g.anchor("culata", (1478, 170))
    g.anchor("cargador", (1110, 168))
    g.anchor("empunadura", (845, 230))
    g.anchor("guardamanos", (275, 194))
    g.anchor("lateral", (610, 72), -0.0172)
    g.anchor("boca", (82, 68))
    g.anchor("expulsion", (1040, 168), 0.010)
    g.anchor("mano_izq", (275, 180))
    return g


def kral():
    g = Gun("kral", Px(105, 372, 0.00045, False))
    body = g.plate("cajon", [(186, 346), (190, 292), (250, 266), (340, 232), (420, 196), (440, 189), (690, 187), (694, 336), (640, 334), (560, 340), (470, 334), (390, 344)], 0.0165, "negro_mate", 0.0050)
    g.cut(body, (440, 198), (624, 243), 0.0060, 0.03)
    g.box("cajon", (438, 197), (626, 244), -0.004, 0.0056, "hueco")
    g.plate("cajon", [(322, 232), (424, 230), (424, 241), (326, 242)], 0.0005, "hueco", 0.0002, (), 0.0164)
    g.box("cajon", (470, 326), (620, 338), -0.0100, 0.0100, "hueco", 0.0006)
    for s in S:
        for at in ((250, 300), (372, 296)):
            g.pin("cajon", at, 0.0030, s * 0.0160, s * 0.0174, "acero", 10)
        g.box("cajon", (622, 288), (658, 306), s * 0.0160, s * 0.0176, "acero", 0.0006)
    g.strip("cajon", [(232, 342), (242, 372), (268, 402), (322, 414), (362, 402), (384, 374), (404, 340)], [18, 12, 10, 9, 10, 14, 22], 0.0074, "negro_mate")
    g.strip("gatillo", [(268, 342), (262, 360), (266, 378), (284, 394)], [15, 11, 8, 5], 0.0040, "acero")
    # Cierre
    g.lathe("cierre", 220, [(442, 0.0060), (443, 0.0106), (500, 0.0106), (501, 0.0098), (512, 0.0098), (513, 0.0106), (620, 0.0106), (621, 0.0080)], "acero", 18)
    g.pin("cierre", (570, 230), 0.0060, 0.0090, 0.0210, "acero", 14, 0.0012)
    # Cañón con banda ventilada y punto de mira
    g.lathe("canon", 204, [(690, 0.0140), (740, 0.0136), (760, 0.0118), (1474, 0.0112), (1480, 0.0104), (1480, 0.0084), (1470, 0.0082)], "negro_mate", 24)
    g.lathe("canon", 204, [(1471, 0.0081), (1470.5, 0.0081)], "hueco", 14)
    g.plate("canon", [(690, 172), (1384, 174), (1388, 181), (690, 180)], 0.0042, "negro_mate", 0.0006)
    for k in range(9):
        g.box("canon", (706 + k * 80, 178), (724 + k * 80, 186), -0.0030, 0.0030, "negro_mate", 0.0004)
    g.plate("mira", [(1436, 180), (1442, 168), (1456, 168), (1462, 180)], 0.0030, "negro_mate", 0.0008)
    g.pin("mira", (1449, 167), 0.0024, -0.0022, 0.0022, "laton", 10)
    # Depósito con tapón
    g.lathe("canon", 288, [(690, 0.0124), (1392, 0.0124), (1393, 0.0150), (1400, 0.0166), (1412, 0.0166), (1414, 0.0140), (1450, 0.0136), (1456, 0.0110)], "negro_mate", 22)
    g.plate("canon", [(1392, 188), (1414, 188), (1416, 300), (1394, 300)], 0.0080, "negro_mate", 0.0014)
    # Corredera larga: surcos inclinados, ventanas y raíl
    g.loft("guardamanos", [((862, 232), (862, 330), 0.0200), ((868, 220), (868, 350), 0.0232), ((900, 214), (900, 356), 0.0244), ((1040, 212), (1040, 354), 0.0246), ((1200, 210), (1200, 342), 0.0240), ((1372, 208), (1372, 332), 0.0230), ((1384, 218), (1384, 322), 0.0200)], "sintetico", 3.4, 26, 34)
    for s in S:
        for k in range(15):
            x = 886 + k * 21
            g.plate("guardamanos", [(x + 20, 296), (x + 30, 296), (x + 10, 338), (x, 338)], 0.0016, "sintetico", 0.0010, (), s * 0.0242)
        g.plate("guardamanos", [(884, 252), (1190, 246), (1194, 280), (880, 288)], 0.0012, "sintetico", 0.0010, (), s * 0.0244)
        for k in range(4):
            x = 1236 + k * 21
            g.plate("guardamanos", [(x + 8, 258), (x + 17, 258), (x + 9, 300), (x, 300)], 0.0008, "hueco", 0.0003, (), s * 0.0238)
        g.box("guardamanos", (640, 280), (872, 294), s * 0.0128, s * 0.0150, "acero", 0.0004)
    g.rail("guardamanos", 1142, 1370, "down", g.px(0, 338)[1], 0.0104, -0.0020, 0.0056, "negro_mate")
    # Empuñadura de pistola con anillos y bisagra de la culata
    g.plate("empunadura", [(30, 268), (56, 254), (96, 262), (160, 288), (192, 292), (194, 346), (212, 368), (206, 382), (60, 372), (28, 340)], 0.0180, "sintetico", 0.0040)
    a = [(206, 372), (168, 400), (142, 436), (124, 480), (116, 530), (128, 574), (124, 588)]
    b = [(54, 346), (56, 372), (38, 414), (16, 458), (2, 508), (-4, 560), (2, 580)]
    g.loft("empunadura", list(zip(a, b, (0.0160, 0.0166, 0.0168, 0.0172, 0.0176, 0.0180, 0.0164))), "sintetico", 2.6, 22)
    for k in range(9):
        t = k / 8
        p, q = lerp((140, 440), (118, 556), t), lerp((36, 420), (0, 544), t)
        w = 0.0172 + 0.0008 * t
        g.loft("empunadura", [(p, q, w, 2.6), ((p[0] - 1, p[1] + 3), (q[0] - 1, q[1] + 3), w + 0.0012, 2.6), ((p[0] - 2, p[1] + 7), (q[0] - 2, q[1] + 7), w + 0.0012, 2.6), ((p[0] - 3, p[1] + 10), (q[0] - 3, q[1] + 10), w, 2.6)], "sintetico", segs=18)
    # Culata metálica plegada por encima: dos pletinas, puente, cantonera y cinco cartuchos
    arm = [(98, 256), (112, 228), (146, 212), (210, 188), (300, 134), (360, 116), (460, 100), (800, 84), (806, 170), (620, 180), (420, 184), (310, 224), (210, 268), (160, 294), (118, 296), (100, 280)]
    for s in S:
        g.plate("culata", arm, 0.0014, "negro_mate", 0.0006, [[(118, 262), (124, 250), (138, 250), (144, 262), (138, 274), (124, 274)]], s * 0.0194)
        g.pin("culata", (131, 262), 0.0084, s * 0.0176, s * 0.0226, "acero", 18, 0.0012)
        g.plate("culata", [(806, 84), (850, 70), (930, 76), (1044, 104), (1048, 120), (940, 124), (806, 134)], 0.0014, "negro_mate", 0.0006, (), s * 0.0194)
        g.pin("culata", (852, 108), 0.0036, s * 0.0190, s * 0.0222, "acero", 10)
        g.pin("culata", (670, 131), 0.0050, s * 0.0190, s * 0.0212, "hueco", 14, 0.0004)
    g.box("culata", (462, 94), (800, 101), -0.0190, 0.0190, "negro_mate", 0.0008)
    g.strip("culata", [(778, 152), (810, 146), (940, 134), (1060, 126), (1092, 122)], [32, 18, 9, 10, 24], 0.0180, "negro_mate")
    for k in range(5):
        x, y = 490 + k * 70, 74 - k * 3
        g.pin("culata", (x, y), 0.0100, -0.0290, 0.0190, "vaina", 14, 0.0010)
        g.pin("culata", (x, y), 0.0106, 0.0170, 0.0300, "laton", 14, 0.0008)
        g.strip("culata", [(x - 27, y + 6), (x - 25, y + 22), (x + 25, y + 22), (x + 27, y + 6)], 4, 0.0090, "negro_mate")
    # Depósito ampliado: tramo más largo, con su tapón
    g.lathe("x_tubo_ampliado", 288, [(1408, 0.0150), (1410, 0.0170), (1428, 0.0170), (1430, 0.0142), (1578, 0.0142), (1580, 0.0160), (1604, 0.0160), (1608, 0.0130)], "negro_mate", 22)
    g.plate("x_tubo_ampliado", [(1448, 190), (1474, 190), (1474, 300), (1448, 300)], 0.0070, "negro_mate", 0.0014)
    shell_part(g, (545, 318))
    g.anchor("mira", (540, 187))
    g.anchor("canon", (1480, 204))
    g.anchor("culata", (110, 260))
    g.anchor("cargador", (545, 334))
    g.anchor("empunadura", (120, 370))
    g.anchor("guardamanos", (1255, 346))
    g.anchor("boca", (1486, 204))
    g.anchor("expulsion", (530, 218), 0.019)
    g.anchor("mano_izq", (1050, 346))
    return g


def m4():
    g = Gun("m4", Px(560, 190, 0.00060, False))
    body = g.plate("cajon", [(524, 142), (548, 96), (600, 72), (640, 53), (944, 52), (950, 60), (950, 150), (740, 153), (620, 152)], 0.0165, "negro_mate", 0.0046)
    g.cut(body, (802, 66), (926, 101), 0.0060, 0.03)
    g.box("cajon", (800, 65), (928, 102), -0.004, 0.0056, "hueco")
    g.box("cajon", (708, 86), (800, 96), 0.0158, 0.0169, "hueco", 0.0003)
    g.box("cajon", (770, 146), (900, 155), -0.0100, 0.0100, "hueco", 0.0005)
    for s in S:
        for at in ((566, 128), (708, 134)):
            g.pin("cajon", at, 0.0034, s * 0.0158, s * 0.0174, "acero", 10)
        g.plate("cajon", [(858, 116), (934, 116), (934, 140), (858, 140)], 0.0010, "goma", 0.0006, (), s * 0.0166)
    rail_top(g, "cajon", 700, 935, 52, "negro_mate")
    g.strip("cajon", [(628, 150), (638, 176), (656, 192), (682, 194), (704, 182), (722, 152)], [18, 10, 8, 7, 8, 14], 0.0070, "negro_mate")
    g.strip("gatillo", [(660, 150), (656, 164), (660, 176), (672, 186)], [12, 9, 7, 4], 0.0040, "acero")
    # Cierre con su maneta
    g.lathe("cierre", 83, [(804, 0.0060), (805, 0.0108), (850, 0.0108), (851, 0.0098), (858, 0.0098), (859, 0.0108), (922, 0.0108), (923, 0.0080)], "acero", 18)
    g.pin("cierre", (895, 92), 0.0052, 0.0090, 0.0270, "acero", 14, 0.0014)
    # Cañón, cilindros de gas y depósito
    g.lathe("canon", 80, [(944, 0.0138), (968, 0.0132), (980, 0.0114), (1476, 0.0110), (1482, 0.0102), (1482, 0.0084), (1472, 0.0082)], "negro_mate", 24)
    g.lathe("canon", 80, [(1473, 0.0081), (1472.5, 0.0081)], "hueco", 14)
    g.lathe("canon", 140, [(946, 0.0122), (1330, 0.0122), (1332, 0.0132), (1346, 0.0132), (1347, 0.0118), (1404, 0.0118), (1405, 0.0132), (1452, 0.0132), (1458, 0.0110)], "negro_mate", 22)
    for k in range(8):
        t = math.tau * k / 8
        g.lathe("canon", 140 - math.sin(t) * 0.0132 / 0.0006, [(1410, 0.0006), (1412, 0.0013), (1448, 0.0013), (1450, 0.0006)], "negro_mate", 6, 40, math.cos(t) * 0.0132)
    g.plate("canon", [(1262, 74), (1306, 74), (1312, 110), (1306, 148), (1262, 148)], 0.0105, "negro_mate", 0.0022)
    for s in S:
        g.lathe("canon", 112, [(1258, 0.0066), (1318, 0.0066), (1320, 0.0050)], "acero_viejo", 12, 40, s * 0.0090)
    # Guardamanos liso de serie, con estrías
    g.loft("guardamanos", [((952, 70), (952, 170), 0.0196), ((960, 64), (960, 178), 0.0222), ((1100, 63), (1100, 182), 0.0228), ((1240, 66), (1240, 176), 0.0218), ((1254, 72), (1254, 166), 0.0190)], "sintetico", 2.9, 26, 34)
    for s in S:
        for k in range(5):
            y = 104 + k * 13
            g.box("guardamanos", (992, y), (1212, y + 5), s * 0.0205, s * 0.0233, "sintetico", 0.0007)
        for k in range(4):
            g.box("guardamanos", (990 + k * 58, 78), (1024 + k * 58, 86), s * 0.0190, s * 0.0214, "hueco", 0.0003)
    # Miras de anillo
    g.plate("mira", [(634, 54), (640, 30), (650, 20), (664, 20), (674, 34), (716, 38), (720, 54)], 0.0095, "negro_mate", 0.0016)
    ring = g.plate("mira", [(648, 22), (664, 22), (662, -2), (650, -2)], 0.0085, "negro_mate", 0.0014)
    g.cut(ring, (630, 2), (690, 16), -0.0044, 0.0044)
    fs = g.plate("canon", [(1392, 66), (1396, 44), (1404, 40), (1428, 40), (1436, 66)], 0.0068, "negro_mate", 0.0012)
    g.cut(fs, (1380, 30), (1440, 55), -0.0040, 0.0040)
    g.post("canon", (1414, 58), 0.0012, 0.0150, "acero")
    # Empuñadura de pistola con anillos
    a = [(630, 148), (614, 172), (604, 200), (592, 236), (578, 276), (572, 306), (584, 328), (580, 338)]
    b = [(492, 152), (506, 176), (520, 200), (510, 232), (494, 268), (480, 300), (480, 318), (488, 326)]
    g.loft("empunadura", list(zip(a, b, (0.0150, 0.0152, 0.0152, 0.0156, 0.0160, 0.0164, 0.0166, 0.0150))), "goma", 2.7, 22)
    for k in range(10):
        t = k / 9
        p, q = lerp((602, 206), (576, 300), t), lerp((518, 206), (484, 292), t)
        w = 0.0153 + 0.0010 * t
        g.loft("empunadura", [(p, q, w, 2.7), ((p[0] - 1, p[1] + 2), (q[0] - 1, q[1] + 2), w + 0.0010, 2.7), ((p[0] - 2, p[1] + 6), (q[0] - 2, q[1] + 6), w + 0.0010, 2.7), ((p[0] - 2, p[1] + 8), (q[0] - 2, q[1] + 8), w, 2.7)], "goma", segs=16)
    # Culata telescópica: tubo inclinado, cuerpo con carrillera y cantonera
    g.loft("culata", [((546, 100), (538, 142), 0.0140), ((528, 106), (522, 146), 0.0134), ((520, 112), (516, 142), 0.0098), ((350, 148), (346, 180), 0.0098)], "negro_mate", 2.0, 18)
    top = [(404, 90), (372, 92), (260, 104), (120, 117), (100, 120), (52, 124)]
    bot = [(400, 104), (350, 142), (262, 192), (240, 212), (130, 242), (56, 330)]
    g.loft("culata", list(zip(top, bot, (0.0120, 0.0150, 0.0172, 0.0174, 0.0170, 0.0168))), "sintetico", 3.0, 22)
    g.loft("culata", [((360, 146), (356, 184), 0.0125), ((240, 172), (236, 214), 0.0132), ((110, 204), (104, 246), 0.0132)], "sintetico", 2.4, 18)
    for s in S:
        g.plate("culata", [(252, 146), (290, 142), (292, 172), (254, 184)], 0.0024, "negro_mate", 0.0014, (), s * 0.0166)
        g.plate("culata", [(118, 128), (360, 104), (330, 132), (246, 138), (238, 190), (124, 192)], 0.0010, "goma", 0.0008, (), s * 0.0172)
    g.loft("culata", [((58, 122), (56, 334), 0.0178), ((46, 120), (44, 340), 0.0192), ((18, 122), (22, 340), 0.0192), ((8, 136), (12, 328), 0.0174)], "goma", 3.0, 22)
    g.lathe("x_tubo_ampliado", 140, [(1450, 0.0122), (1452, 0.0140), (1466, 0.0140), (1468, 0.0122), (1590, 0.0122), (1592, 0.0136), (1622, 0.0136), (1626, 0.0110)], "negro_mate", 22)
    g.plate("x_tubo_ampliado", [(1456, 66), (1476, 66), (1476, 150), (1456, 150)], 0.0072, "negro_mate", 0.0014)
    side_saddle(g, 800, 102, 0.0170, 5)
    shell_part(g, (835, 136))
    g.anchor("mira", (815, 42))
    g.anchor("canon", (1482, 80))
    g.anchor("culata", (532, 122))
    g.anchor("cargador", (835, 152))
    g.anchor("empunadura", (560, 170))
    g.anchor("guardamanos", (1100, 180))
    g.anchor("boca", (1488, 80))
    g.anchor("expulsion", (862, 83), 0.019)
    g.anchor("mano_izq", (1100, 172))
    return g


def recortada():
    """Dos cañones en paralelo serrados y culata cortada en empuñadura. Milímetros: +x hacia la boca, y hacia abajo."""
    g = Gun("recortada", Px(0, 0, 0.001, False))
    # Báscula con llaves laterales
    g.loft("cajon", [((-22, -46), (-20, -14), 0.0150), ((-14, -54), (-12, -10), 0.0180), ((10, -60), (12, -8), 0.0205), ((40, -62), (40, -10), 0.0215), ((58, -61), (58, -12), 0.0215), ((60, -58), (60, -14), 0.0205)], "acero_viejo", 3.4, 24)
    for s in S:
        g.plate("cajon", [(-26, -40), (-8, -48), (34, -50), (54, -44), (50, -26), (20, -22), (-16, -24)], 0.0016, "acero_viejo", 0.0010, (), s * 0.0206)
        for at in ((44, -36), (4, -36), (-14, -34), (26, -30)):
            g.pin("cajon", at, 0.0030, s * 0.0214, s * 0.0230, "acero", 10)
        # Martillos a la vista
        g.pin("martillo", (0, -44), 0.0075, s * 0.0205, s * 0.0245, "acero_viejo", 16, 0.0010)
        g.strip("martillo", [(0, -44), (-6, -58), (-4, -70), (4, -74)], [10, 7, 6, 8], 0.0030, "acero_viejo", s * 0.0195)
        g.strip("martillo", [(-4, -66), (-14, -72), (-18, -80)], [6, 5, 4], 0.0026, "acero_viejo", s * 0.0195)
    g.plate("cajon", [(-30, -58), (14, -62), (14, -58), (-26, -52)], 0.0050, "acero_viejo", 0.0012)      # palanca de apertura
    g.plate("cajon", [(-34, -62), (-26, -63), (-24, -54), (-32, -52)], 0.0080, "acero_viejo", 0.0014)
    g.strip("cajon", [(42, -12), (40, 6), (30, 18), (6, 20), (-10, 14), (-18, -8)], [6, 3, 2.6, 2.6, 3, 6], 0.0060, "acero_viejo")
    g.strip("gatillo", [(26, -10), (26, -2), (22, 6), (15, 12)], [6, 4, 3, 2], 0.0030, "acero", -0.0050)
    g.strip("gatillo", [(12, -10), (12, -2), (8, 6), (1, 12)], [6, 4, 3, 2], 0.0030, "acero", 0.0050)
    # Cañones, banda, y el corte irregular de la boca
    for s in S:
        x = s * 0.0118
        g.lathe("canon", -42, [(60, 0.0136), (74, 0.0136), (110, 0.0124), (326, 0.0116), (328, 0.0112), (328, 0.0092), (300, 0.0090)], "acero_viejo", 22, 40, x)
        g.lathe("canon", -42, [(301, 0.0089), (300.5, 0.0089)], "hueco", 14, 40, x)
        g.lathe("canon", -42, [(60.2, 0.0104), (59.8, 0.0104)], "hueco", 14, 40, x)      # recámaras
        g.box("canon", (70 if s > 0 else 71, -30), (316, -27), s * 0.0040, s * 0.0068, "acero_viejo", 0.0006)
    g.plate("canon", [(62, -53), (322, -50), (322, -46), (62, -46)], 0.0044, "acero_viejo", 0.0008)
    g.plate("canon", [(60, -36), (84, -36), (84, -14), (66, -14), (60, -22)], 0.0095, "acero_viejo", 0.0012)
    g.pin("canon", (64, -20), 0.0070, -0.0208, 0.0208, "acero", 16, 0.0010)      # eje
    for x in (246, 268):      # abrazaderas de hierro
        g.loft("canon", [((x, -56), (x, -28), 0.0252, 3.0), ((x + 1, -57), (x + 1, -27), 0.0262, 3.0), ((x + 9, -57), (x + 9, -27), 0.0262, 3.0), ((x + 10, -56), (x + 10, -28), 0.0252, 3.0)], "acero_viejo", segs=22)
        g.pin("canon", (x + 5, -26), 0.0036, -0.0060, 0.0060, "acero", 8)
    g.plate("mira", [(300, -52), (304, -60), (310, -60), (314, -52)], 0.0020, "laton", 0.0006)
    # Guardamanos de madera con cinta
    g.loft("guardamanos", [((84, -34), (84, -14), 0.0200), ((92, -36), (92, -9), 0.0232), ((130, -36), (130, -7), 0.0242), ((190, -36), (190, -9), 0.0230), ((222, -36), (222, -14), 0.0200), ((232, -34), (232, -22), 0.0140)], "madera_vieja", 2.6, 22)
    g.loft("guardamanos", [((126, -34), (126, -5.6), 0.0246, 2.6), ((128, -35), (128, -4.8), 0.0256, 2.6), ((176, -35), (176, -5.6), 0.0250, 2.6), ((178, -34), (178, -6.6), 0.0238, 2.6)], "cinta", segs=22)
    # Culata serrada: queda la empuñadura, con cinta y un remache
    a = [(-14, -12), (-22, 2), (-34, 18), (-50, 36), (-66, 54), (-80, 70), (-88, 78)]
    b = [(-24, -50), (-46, -46), (-68, -30), (-86, -10), (-102, 12), (-116, 34), (-120, 46)]
    g.loft("empunadura", list(zip(a, b, (0.0160, 0.0168, 0.0164, 0.0160, 0.0166, 0.0176, 0.0178))), "madera_vieja", 2.3, 22)
    for k in range(7):
        t = 0.30 + k * 0.075
        i = t * 6
        j = int(i)
        p, q = lerp(a[j], a[j + 1], i - j), lerp(b[j], b[j + 1], i - j)
        d = (-3.4, 4.2)
        g.loft("empunadura", [(p, q, 0.0176, 2.3), ((p[0] + d[0], p[1] + d[1]), (q[0] + d[0], q[1] + d[1]), 0.0182, 2.3)], "cinta", segs=20)
    g.pin("empunadura", (-96, 44), 0.0042, -0.0184, 0.0184, "acero", 12)
    # Los dos cartuchos
    for s in S:
        g.lathe("cartucho", -42, [(60, 0.0050), (60, 0.0112), (63, 0.0112), (63.5, 0.0098), (76, 0.0098)], "laton", 14, 40, s * 0.0118)
        g.lathe("cartucho", -42, [(76, 0.0092), (116, 0.0092), (120, 0.0070)], "vaina", 14, 40, s * 0.0118)
    # Accesorios propios: funda de goma y portacartuchos sobre la empuñadura
    n = "x_cachas"
    g.loft(n, [(lerp(p, q, -0.05), lerp(p, q, 1.05), w + 0.0040, 2.4) for p, q, w in list(zip(a, b, (0.0160, 0.0168, 0.0164, 0.0160, 0.0166, 0.0176, 0.0178)))[1:]], "goma", segs=22)
    for k in range(4):
        i = 2.2 + k * 0.7
        j = int(i)
        p = lerp(a[j], a[j + 1], i - j)
        g.loft(n, [((p[0] + 5, p[1]), (p[0] - 14, p[1] - 9), 0.0150, 2.2), ((p[0] - 1, p[1] + 9), (p[0] - 20, p[1] + 0), 0.0156, 2.2)], "goma", segs=14)
    side_saddle(g, 24, -36, 0.0232, 2)
    g.anchor("mira", (30, -62))
    g.anchor("canon", (328, -42))
    g.anchor("culata", (-22, -30))
    g.anchor("cargador", (60, -42))
    g.anchor("empunadura", (-30, 0))
    g.anchor("guardamanos", (150, -6))
    g.anchor("boca", (334, -42))
    g.anchor("expulsion", (56, -46), 0.006)
    g.anchor("eje", (64, -20))
    g.anchor("mano_izq", (150, -14))
    return g


# ---------------------------------------------------------------- pistolas

def rubber_grip(g, a, b, w):
    """"x_cachas": goma envolvente con apoyos de dedos."""
    n = "x_cachas"
    g.loft(n, [(lerp(p, q, -0.025), lerp(p, q, 1.02), h + 0.0022, 3.0) for p, q, h in zip(a, b, w)], "goma", segs=24)
    for k in range(3):
        i = 0.35 + k * (len(a) - 1.9) / 3
        j = int(i)
        p, q = lerp(a[j], a[j + 1], i - j), lerp(b[j], b[j + 1], i - j)
        c = lerp(p, q, 0.16)
        e = lerp(p, q, -0.055)
        g.loft(n, [(e, c, w[j] * 0.86, 2.2), ((e[0] - 9, e[1] + 46), (c[0] - 9, c[1] + 46), w[j] * 0.90, 2.2)], "goma", segs=14)


def grip_mag(g, top, bottom, width, half, floor, base_mat):
    """Cargador dentro de la empuñadura, de `top` a `bottom` (centros), con su base. Y sus dos variantes."""
    unit = 0.001 / g.px.s
    dx, dy = bottom[0] - top[0], bottom[1] - top[1]
    n = math.hypot(dx, dy)
    d, side = (dx / n, dy / n), (width / 2, -width / 2 * dx / dy * 0.4)

    def rows(length):
        return [((top[0] + d[0] * t + side[0], top[1] + d[1] * t + side[1]), (top[0] + d[0] * t - side[0], top[1] + d[1] * t - side[1]), half, 6.0) for t in (0, length * 0.5, length)]

    def base(node, length, grow, tall, mat):
        c = (top[0] + d[0] * length, top[1] + d[1] * length)
        g.loft(node, [((c[0] + d[0] * t + side[0] * f, c[1] + d[1] * t + side[1] * f), (c[0] + d[0] * t - side[0] * f, c[1] + d[1] * t - side[1] * f), half + h, 5.0) for t, f, h in ((0, grow, 0.0018), (tall * 0.2, grow + 0.05, 0.0030), (tall * 0.8, grow + 0.05, 0.0030), (tall, grow, 0.0018))], mat, segs=18)
        return c

    g.loft("cargador", rows(n), "corredera", segs=16)
    base("cargador", n, 1.12, floor * unit, base_mat)
    g.lathe("cargador", top[1] - 8, [(top[0] - width * 0.42, 0.0022), (top[0] - width * 0.40, 0.0048), (top[0] + width * 0.18, 0.0048), (top[0] + width * 0.42, 0.0014)], "laton", 10)
    k = "x_cargador_ampliado"
    g.loft(k, rows(n + 34 * unit), "corredera", segs=16)
    base(k, n - 2 * unit, 1.10, 34 * unit, "polimero")
    base(k, n + 32 * unit, 1.16, 9 * unit, "pavonado")
    k = "x_cargador_rapido"
    g.loft(k, rows(n), "polimero", segs=16)
    c = base(k, n, 1.18, 9 * unit, "goma")
    p = [(c[0] + d[0] * t * unit + side[0] * f, c[1] + d[1] * t * unit + side[1] * f) for f, t in ((0.85, 7), (0.8, 20), (0.4, 27), (-0.4, 27), (-0.8, 20), (-0.85, 7))]
    g.strip(k, p, 4 * unit, 0.0060, "goma")


def slide_slits(g, xs, y0, y1, lean, half, w=9):
    for s in S:
        for x in xs:
            g.plate("cierre", [(x + lean, y0), (x + lean + w, y0), (x + w, y1), (x, y1)], 0.0006, "hueco", 0.0002, (), s * half)


def staccato():
    g = Gun("staccato", Px(330, 560, 0.00018, False))
    # Corredera
    slide = g.loft("cierre", [((222, 300), (222, 410), 0.0105), ((232, 268), (228, 411), 0.0116), ((640, 262), (640, 411), 0.0118), ((1190, 256), (1190, 411), 0.0118), ((1270, 262), (1276, 411), 0.0116), ((1284, 290), (1284, 408), 0.0108)], "corredera", 5.0, 24, 32)
    g.cut(slide, (652, 230), (866, 338), -0.0040, 0.03)
    g.box("cierre", (650, 300), (868, 340), -0.0060, 0.0060, "hueco")
    slide_slits(g, [330 + k * 46 for k in range(6)], 290, 384, 26, 0.0117)
    slide_slits(g, [1000 + k * 48 for k in range(4)], 284, 380, 24, 0.0117)
    for s in S:
        g.plate("cierre", [(300, 396), (1240, 396), (1240, 408), (300, 408)], 0.0008, "corredera", 0.0004, (), s * 0.0118)
    # Cañón a la vista por la ventana, y boca
    g.lathe("canon", 330, [(640, 0.0074), (872, 0.0074), (873, 0.0070), (1286, 0.0070), (1296, 0.0070), (1299, 0.0062), (1299, 0.0048), (1290, 0.0046)], "acero", 18)
    g.lathe("canon", 330, [(1291, 0.0046), (1290.5, 0.0046)], "hueco", 12)
    g.lathe("canon", 384, [(1270, 0.0040), (1287, 0.0040), (1289, 0.0030)], "pavonado", 12)
    # Armazón de acero con raíl, y cola de castor
    g.plate("cajon", [(214, 412), (1284, 412), (1286, 484), (1262, 490), (946, 492), (858, 520), (600, 522), (560, 508), (340, 508), (250, 500), (214, 470)], 0.0112, "corredera", 0.0016)
    for x in (1004, 1080, 1156, 1230):
        g.box("cajon", (x, 478), (x + 16, 494), -0.0106, 0.0106, "hueco", 0.0003)
    for s in S:
        g.plate("cajon", [(630, 420), (1200, 420), (1180, 448), (950, 456), (900, 486), (630, 486)], 0.0008, "corredera", 0.0006, (), s * 0.0114)
        g.pin("cajon", (750, 450), 0.0052, s * 0.0108, s * 0.0130, "pavonado", 14)
        g.plate("cajon", [(300, 424), (392, 420), (396, 436), (330, 446), (300, 470)], 0.0016, "pavonado", 0.0008, (), s * 0.0126)      # seguro
        g.plate("cajon", [(570, 420), (740, 432), (740, 446), (600, 446), (572, 440)], 0.0010, "pavonado", 0.0006, (), s * 0.0122)
        g.pin("cajon", (550, 640), 0.0050, s * 0.0120, s * 0.0150, "pavonado", 14)
    g.plate("cajon", [(62, 482), (72, 480), (140, 490), (200, 456), (290, 424), (330, 424), (340, 520), (340, 640), (270, 730), (214, 752), (180, 754), (166, 748), (196, 684), (232, 620), (226, 560), (196, 528), (120, 508), (68, 492)], 0.0078, "pavonado", 0.0024)
    # Empuñadura de polímero rugosa y brocal
    a = [(596, 470), (590, 560), (572, 640), (520, 730), (508, 800), (488, 900), (462, 1000), (452, 1040)]
    b = [(340, 470), (318, 540), (280, 640), (238, 720), (200, 800), (158, 900), (118, 990), (104, 1020)]
    w = (0.0128, 0.0138, 0.0144, 0.0148, 0.0150, 0.0152, 0.0154, 0.0152)
    g.loft("empunadura", list(zip(a, b, w)), "polimero", 3.4, 24)
    for s in S:
        g.plate("empunadura", [(372, 470), (500, 470), (524, 540), (470, 640), (452, 760), (470, 800), (424, 1000), (156, 980), (248, 760), (328, 600)], 0.0010, "cachas", 0.0008, (), s * 0.0148)
        g.pin("empunadura", (436, 512), 0.0040, s * 0.0145, s * 0.0164, "acero", 12)
    g.loft("empunadura", [((456, 1024), (100, 1000), 0.0156), ((468, 1050), (76, 1022), 0.0176), ((492, 1110), (46, 1072), 0.0190), ((488, 1128), (44, 1088), 0.0186)], "corredera", 4.0, 24)
    # Guardamontes y gatillo recto
    g.strip("cajon", [(592, 516), (590, 600), (604, 650), (640, 680), (720, 692), (816, 690), (848, 672), (846, 600), (850, 516)], [30, 24, 24, 22, 20, 20, 22, 22, 30], 0.0056, "corredera")
    g.plate("gatillo", [(618, 526), (690, 526), (674, 580), (680, 640), (702, 676), (656, 668), (622, 620), (612, 570)], 0.0034, "acero", 0.0008, [[(632, 552), (660, 552), (652, 600), (634, 600)]])
    # Martillo de anillo
    g.strip("martillo", [(222, 312), (190, 306), (170, 326), (180, 352), (222, 366)], 11, 0.0034, "acero")
    grip_mag(g, (402, 520), (262, 1096), 196, 0.0098, 14, "polimero")
    # Miras
    rs = g.plate("mira", [(244, 272), (250, 200), (300, 198), (306, 266)], 0.0100, "pavonado", 0.0010)
    g.cut(rs, (230, 180), (320, 222), -0.0018, 0.0018)
    g.plate("cierre", [(1196, 262), (1200, 204), (1268, 202), (1272, 262)], 0.0016, "pavonado", 0.0005)
    g.pin("cierre", (1202, 214), 0.0012, -0.0010, 0.0010, "laton", 8, 0.0002)
    rubber_grip(g, a[2:], b[2:], w[2:])
    g.anchor("mira", (430, 264))
    g.anchor("canon", (1299, 330))
    g.anchor("culata", (200, 500))
    g.anchor("cargador", (270, 1080))
    g.anchor("empunadura", (380, 640))
    g.anchor("guardamanos", (1110, 492))
    g.anchor("boca", (1304, 330))
    g.anchor("expulsion", (756, 300), 0.012)
    g.anchor("martillo", (240, 392))
    g.anchor("mano_izq", (330, 800))
    return g


def echelon():
    g = Gun("echelon", Px(420, 560, 0.000164, False))
    slide = g.loft("cierre", [((222, 282), (222, 366), 0.0112), ((232, 252), (228, 368), 0.0126), ((640, 250), (640, 368), 0.0129), ((1300, 246), (1300, 368), 0.0129), ((1374, 252), (1378, 368), 0.0126), ((1390, 278), (1390, 364), 0.0114)], "corredera", 5.4, 24, 32)
    g.cut(slide, (700, 220), (912, 306), -0.0040, 0.03)
    g.box("cierre", (698, 268), (914, 308), -0.0060, 0.0062, "hueco")
    for s in S:      # estrías anchas, delante y detrás
        for x in (352, 414, 478):
            g.plate("cierre", [(x + 48, 264), (x + 54, 264), (x + 6, 362), (x, 362)], 0.0006, "hueco", 0.0002, (), s * 0.0128)
        for k in range(4):
            x = 1010 + k * 66
            g.plate("cierre", [(x + 30, 262), (x + 66, 262), (x + 38, 312), (x + 8, 314), (x + 2, 304)], 0.0007, "hueco", 0.0004, (), s * 0.0127)
        g.plate("cierre", [(940, 262), (952, 326), (1230, 328), (1290, 320), (1230, 334), (948, 334), (936, 320)], 0.0006, "corredera", 0.0004, (), s * 0.0130)
        g.plate("cierre", [(596, 278), (700, 276), (700, 302), (604, 302)], 0.0006, "pavonado", 0.0003, (), s * 0.0129)
    g.plate("martillo", [(219, 262), (226, 262), (226, 358), (219, 358)], 0.0090, "pavonado", 0.0008)      # tapa trasera
    g.lathe("canon", 306, [(690, 0.0078), (914, 0.0078), (915, 0.0070), (1392, 0.0070), (1412, 0.0070), (1416, 0.0062), (1416, 0.0048), (1404, 0.0046)], "acero", 18)
    g.lathe("canon", 306, [(1405, 0.0046), (1404.5, 0.0046)], "hueco", 12)
    # Armazón de polímero
    g.plate("cajon", [(196, 402), (204, 382), (222, 370), (1386, 370), (1390, 466), (1376, 486), (1060, 488), (1030, 482), (760, 484), (700, 496), (668, 540), (640, 640), (500, 660), (318, 600), (318, 500), (296, 446), (244, 432), (204, 420)], 0.0132, "polimero", 0.0028)
    for x in (1064, 1160, 1230, 1300):
        g.box("cajon", (x, 474), (x + 40, 491), -0.0112, 0.0112, "hueco", 0.0003)
    for s in S:
        g.plate("cajon", [(1092, 376), (1376, 376), (1376, 418), (1060, 418)], 0.0010, "polimero", 0.0008, (), s * 0.0134)
        g.box("cajon", (1050, 424), (1380, 442), s * 0.0126, s * 0.0137, "hueco", 0.0004)
        g.plate("cajon", [(376, 426), (660, 428), (676, 444), (656, 490), (540, 536), (408, 520), (356, 480)], 0.0008, "cachas", 0.0006, (), s * 0.0134)
        g.plate("cajon", [(916, 380), (1062, 380), (1030, 430), (900, 430)], 0.0008, "cachas", 0.0006, (), s * 0.0134)
        g.pin("cajon", (846, 416), 0.0050, s * 0.0126, s * 0.0142, "acero", 16)
        g.plate("cajon", [(430, 372), (548, 372), (540, 392), (510, 396), (446, 392)], 0.0014, "pavonado", 0.0007, (), s * 0.0140)
        g.plate("cajon", [(536, 574), (552, 570), (606, 592), (612, 620), (596, 630), (540, 606)], 0.0024, "polimero", 0.0012, (), s * 0.0138)
        g.pin("cajon", (601, 553), 0.0016, s * 0.0126, s * 0.0140, "acero", 8, 0.0003)
    # Empuñadura rugosa y brocal
    a = [(640, 610), (600, 660), (560, 730), (520, 820), (482, 910), (452, 1000), (440, 1060), (436, 1078)]
    b = [(312, 560), (296, 620), (244, 710), (190, 800), (142, 900), (104, 990), (84, 1050), (82, 1072)]
    w = (0.0140, 0.0150, 0.0156, 0.0158, 0.0160, 0.0162, 0.0164, 0.0154)
    g.loft("empunadura", list(zip(a, b, w)), "cachas", 3.0, 26)
    g.loft("empunadura", [((446, 1046), (84, 1040), 0.0168), ((442, 1088), (74, 1080), 0.0172)], "polimero", 3.0, 24)
    # Guardamontes anguloso y gatillo
    g.strip("cajon", [(660, 520), (656, 590), (680, 648), (730, 680), (820, 694), (930, 698), (984, 692), (986, 600), (1000, 530), (1026, 470)], [48, 38, 30, 26, 22, 22, 28, 30, 44, 60], 0.0066, "polimero")
    g.plate("gatillo", [(700, 500), (760, 498), (754, 560), (780, 624), (812, 652), (770, 668), (736, 630), (714, 556)], 0.0038, "polimero", 0.0010)
    g.plate("gatillo", [(768, 560), (776, 560), (814, 648), (800, 648)], 0.0016, "pavonado", 0.0004)
    grip_mag(g, (470, 560), (268, 1080), 220, 0.0104, 11, "polimero")
    rs = g.plate("mira", [(252, 256), (264, 202), (312, 204), (326, 224), (376, 252)], 0.0102, "pavonado", 0.0010)
    g.cut(rs, (230, 180), (390, 222), -0.0020, 0.0020)
    g.plate("cierre", [(1304, 250), (1308, 210), (1374, 218), (1380, 250)], 0.0018, "pavonado", 0.0005)
    g.pin("cierre", (1312, 222), 0.0013, -0.0011, 0.0011, "laton", 8, 0.0002)
    rubber_grip(g, a[1:], b[1:], w[1:])
    g.anchor("mira", (480, 250))
    g.anchor("canon", (1416, 306))
    g.anchor("culata", (200, 420))
    g.anchor("cargador", (262, 1080))
    g.anchor("empunadura", (440, 660))
    g.anchor("guardamanos", (1220, 490))
    g.anchor("boca", (1422, 306))
    g.anchor("expulsion", (806, 270), 0.013)
    g.anchor("mano_izq", (370, 810))
    return g


def vector():
    """KRISS Vector, de la foto de Sergio (2027-01-01) girada 26,6° y ampliada tres veces. Sin silenciador, mira, asa ni emblemas."""
    g = Gun("vector", Px(1690, 1240, 0.00034, True))
    W = 0.0195
    # Cuerpo de una pieza: cajón largo arriba y el bloque del mecanismo, que baja en diagonal hasta el brocal
    body = g.plate("cajon", [(980, 1148), (1768, 1150), (1768, 1212), (1750, 1226), (1502, 1226), (1504, 1255), (1530, 1320), (1556, 1430), (1572, 1460), (1628, 1494), (1652, 1505), (1600, 1523), (1404, 1522), (1394, 1511), (1276, 1508), (1271, 1488), (1244, 1410), (1212, 1335), (1195, 1318), (1168, 1311), (1162, 1292), (968, 1290), (976, 1210)], W, "blanco", 0.0032)
    g.cut(body, (1226, 1236), (1330, 1292), 0.0070, 0.04)
    g.box("cajon", (1224, 1235), (1332, 1293), -0.004, 0.0066, "hueco")
    for s in S:
        o = s * W
        g.plate("cajon", [(1345, 1236), (1430, 1231), (1455, 1250), (1476, 1300), (1541, 1517), (1406, 1516), (1396, 1505), (1284, 1501), (1240, 1352), (1262, 1306), (1345, 1304)], 0.0013, "blanco", 0.0010, (), o)
        g.plate("cajon", [(1264, 1318), (1276, 1310), (1300, 1310), (1338, 1425), (1332, 1440), (1312, 1442), (1300, 1434)], 0.0010, "blanco", 0.0008, (), s * (W + 0.0013))
        g.plate("cajon", [(984, 1204), (1136, 1206), (1136, 1209), (984, 1207)], 0.0003, "hueco", 0.0001, (), o)
        # Cerrojo del mecanismo, respiraderos y ranuras
        for x, y in ((1428, 1418), (1433, 1436), (1439, 1454)):
            g.plate("cajon", [(x - 25, y + 6), (x - 18, y), (x + 18, y - 9), (x + 25, y - 8), (x + 18, y + 1), (x - 18, y + 9)], 0.0005, "hueco", 0.0002, (), s * (W + 0.0013))
        g.plate("cajon", [(1475, 1397), (1482, 1392), (1490, 1396), (1513, 1472), (1508, 1480), (1499, 1478)], 0.0005, "hueco", 0.0002, (), s * (W + 0.0013))
        g.plate("cajon", [(1224, 1334), (1238, 1332), (1252, 1362), (1248, 1374), (1238, 1374)], 0.0016, "pavonado", 0.0006, (), o)
        g.plate("cajon", [(1318, 1508), (1322, 1496), (1336, 1490), (1350, 1496), (1356, 1510)], 0.0022, "pavonado", 0.0008, (), s * (W + 0.0008))
        g.plate("cajon", [(1127, 1151), (1204, 1152), (1204, 1159), (1127, 1158)], 0.0005, "hueco", 0.0002, (), o)
        g.plate("cajon", [(1310, 1278), (1350, 1278), (1350, 1288), (1310, 1288)], 0.0016, "pavonado", 0.0006, (), o)
        for x, y, r in ((1138, 1178, 11), (1227, 1160, 8), (1313, 1187, 8), (1478, 1185, 12), (1181, 1273, 8), (1582, 1500, 12)):
            g.pin("cajon", (x, y), r * 0.00034, o - s * 0.001, o + s * 0.0011, "pavonado", 14, 0.0004)
        for x, y, r in ((1345, 1345, 7), (1385, 1466, 8), (1428, 1497, 12)):
            g.pin("cajon", (x, y), r * 0.00034, o, o + s * 0.0024, "pavonado", 14, 0.0004)
        for x in (1017, 1133):
            g.pin("cajon", (x, 1257), 0.0050, o - s * 0.001, o + s * 0.0012, "blanco", 16, 0.0006)
            g.pin("cajon", (x, 1257), 0.0017, o, o + s * 0.0016, "acero", 8, 0.0003)
        # Insignia propia: un hexágono con una V
        g.pin("cajon", (1390, 1188), 0.0088, o - s * 0.001, o + s * 0.0008, "pavonado", 6, 0.0003)
        g.plate("cajon", [(1375, 1176), (1382, 1176), (1390, 1196), (1398, 1176), (1405, 1176), (1393, 1206), (1387, 1206)], 0.0005, "blanco", 0.0002, (), s * (W + 0.0008))
        # Selector de tiro
        g.pin("cajon", (1650, 1177), 0.0050, o - s * 0.001, o + s * 0.0030, "pavonado", 16, 0.0008)
        g.plate("cajon", [(1640, 1176), (1658, 1168), (1680, 1208), (1674, 1216), (1666, 1213)], 0.0012, "pavonado", 0.0006, (), o + s * 0.0030)
    # Lado izquierdo: ventana ciega y carril de la palanca de montar, que es plegable
    g.box("cajon", (1228, 1238), (1326, 1290), -W - 0.0003, -W + 0.001, "hueco", 0.0002)
    g.plate("cajon", [(1236, 1242), (1318, 1242), (1318, 1256), (1298, 1258), (1298, 1284), (1236, 1284)], 0.0012, "pavonado", 0.0005, (), -W)
    g.box("cajon", (1136, 1208), (1328, 1224), -W - 0.0004, -W + 0.001, "hueco", 0.0002)
    g.plate("palanca", [(1014, 1188), (1040, 1188), (1150, 1196), (1158, 1203), (1158, 1218), (1136, 1218), (1126, 1212), (1028, 1212), (1014, 1206)], 0.0024, "pavonado", 0.0010, (), -W - 0.0026)
    g.plate("palanca", [(1016, 1187), (1040, 1187), (1040, 1209), (1016, 1209)], 0.0042, "pavonado", 0.0012, (), -W - 0.0046)
    rail_top(g, "cajon", 984, 1766, 1149, "pavonado")
    # Guardamonte, puente inferior y gatillo
    g.strip("cajon", [(1512, 1313), (1560, 1313), (1598, 1310), (1650, 1290)], [13, 12, 12, 14], 0.0062, "blanco")
    g.strip("cajon", [(1596, 1512), (1650, 1500), (1716, 1478)], [22, 18, 20], 0.0100, "blanco")
    g.strip("gatillo", [(1608, 1222), (1606, 1248), (1598, 1274), (1588, 1298)], [34, 30, 20, 9], 0.0042, "pavonado")
    # Empuñadura
    a = [(1632, 1214), (1640, 1250), (1650, 1290), (1668, 1350), (1686, 1415), (1702, 1474), (1707, 1485)]
    b = [(1762, 1210), (1745, 1242), (1758, 1282), (1785, 1338), (1800, 1400), (1807, 1444), (1804, 1454)]
    g.loft("empunadura", list(zip(a, b, (0.0160, 0.0152, 0.0158, 0.0164, 0.0165, 0.0162, 0.0146))), "blanco", 2.8, 22)
    for s in S:
        for k in range(9):
            p = lerp((1656, 1300), (1700, 1462), k / 9)
            g.plate("empunadura", [p, (p[0] + 26, p[1] - 5), (p[0] + 27, p[1] + 2), (p[0] + 2, p[1] + 7)], 0.0008, "gris_claro", 0.0003, (), s * 0.0152)
    g.plate("empunadura", [(1735, 1470), (1774, 1456), (1775, 1466), (1738, 1481)], 0.0120, "pavonado", 0.0010)
    # Cierre, por la ventana derecha
    g.lathe("cierre", 1264, [(1226, 0.0060), (1227, 0.0096), (1268, 0.0096), (1269, 0.0086), (1278, 0.0086), (1279, 0.0096), (1328, 0.0096), (1329, 0.0060)], "acero", 16)
    # Cargador: paralelo a la empuñadura
    mags(g, [(1257, 1400), (1293, 1512), (1331, 1630), (1385, 1795)], [(1366, 1400), (1401, 1512), (1436, 1630), (1478, 1768)], 0.0125, "blanco", [(0.90, 0.96, 0.0012)], 2, 46)
    for s in S:
        g.pin("cargador", (1380, 1640), 0.0112, s * 0.0118, s * 0.0131, "pavonado", 20, 0.0003)
        g.plate("cargador", [(1358, 1622), (1368, 1622), (1380, 1651), (1392, 1622), (1402, 1622), (1385, 1664), (1375, 1664)], 0.0005, "blanco", 0.0002, (), s * 0.0131)
        g.plate("cargador", [(1400, 1752), (1428, 1742), (1432, 1749), (1402, 1760)], 0.0004, "hueco", 0.0002, (), s * 0.0125)
    # Culata plegable: bisagra, brazo, apoyo de la cara y cantonera
    g.plate("culata", [(1768, 1142), (1808, 1143), (1858, 1160), (1888, 1182), (1902, 1185), (1910, 1214), (1918, 1224), (2088, 1226), (2112, 1238), (2130, 1257), (2268, 1266), (2276, 1280), (2270, 1318), (2256, 1328), (2220, 1338), (2203, 1355), (2232, 1440), (2256, 1450), (2270, 1466), (2270, 1502), (2262, 1556), (2210, 1540), (2195, 1506), (2122, 1300), (2106, 1254), (2086, 1240), (1812, 1232), (1768, 1214)], 0.0115, "blanco", 0.0024)
    g.plate("culata", [(1769, 1144), (1808, 1145), (1850, 1160), (1862, 1180), (1862, 1228), (1812, 1230), (1769, 1213)], 0.0165, "blanco", 0.0024)
    g.plate("culata", [(1903, 1183), (2130, 1187), (2154, 1204), (2172, 1258), (2132, 1258), (2110, 1238), (2088, 1224), (1918, 1221), (1909, 1212)], 0.0140, "goma", 0.0030)
    g.plate("culata", [(1776, 1232), (1812, 1230), (2088, 1238), (2102, 1250), (2092, 1254), (1820, 1248), (1776, 1238)], 0.0060, "pavonado", 0.0010)
    g.plate("culata", [(2207, 1350), (2226, 1337), (2274, 1326), (2274, 1454), (2236, 1442)], 0.0070, "pavonado", 0.0010)
    g.plate("culata", [(2276, 1262), (2300, 1257), (2346, 1268), (2339, 1350), (2334, 1450), (2341, 1550), (2330, 1572), (2290, 1576), (2263, 1564), (2270, 1502)], 0.0170, "goma", 0.0036)
    for k in range(9):
        y = 1288 + k * 31
        g.plate("culata", [(2322, y), (2346, y), (2346, y + 12), (2322, y + 12)], 0.0174, "goma", 0.0010)
    for s in S:
        g.pin("culata", (1802, 1188), 0.0078, s * 0.0150, s * 0.0182, "pavonado", 20, 0.0008)
        g.box("culata", (1770, 1179), (1800, 1197), s * 0.0156, s * 0.0172, "pavonado", 0.0005)
        for at in ((2253, 1291), (2251, 1477)):
            g.pin("culata", at, 0.0058, s * 0.0105, s * 0.0130, "blanco", 16, 0.0006)
            g.pin("culata", at, 0.0019, s * 0.0120, s * 0.0135, "pavonado", 8, 0.0003)
        g.plate("culata", [(2214, 1521), (2220, 1519), (2250, 1530), (2248, 1540), (2216, 1530)], 0.0005, "hueco", 0.0002, (), s * 0.0115)
    # Raíl de abajo, cañón corto y bocacha
    g.rail("guardamanos", 984, 1160, "down", g.px(0, 1290)[1], 0.0104, -0.0020, 0.0060, "pavonado")
    g.lathe("canon", 1240, [(990, 0.0150), (966, 0.0150), (962, 0.0138), (961, 0.0085), (932, 0.0085), (931, 0.0100), (926, 0.0100)], "pavonado", 20)
    hider(g, 1240, 926, 800, 0.0112)
    flip_sight(g, 1690, 1131, False)
    flip_sight(g, 1034, 1131, True)
    g.anchor("mira", (1230, 1131))
    g.anchor("canon", (800, 1240))
    g.anchor("culata", (1768, 1186))
    g.anchor("cargador", (1347, 1512))
    g.anchor("empunadura", (1690, 1230))
    g.anchor("guardamanos", (1066, 1307))
    g.anchor("lateral", (1068, 1254), -W - 0.0012)
    g.anchor("boca", (794, 1240))
    g.anchor("expulsion", (1278, 1262), 0.020)
    g.anchor("mano_izq", (1070, 1300))
    g.anchor("palanca", (1028, 1198), -W - 0.0046)
    return g


GUNS = {"vector": vector, "mp7": mp7, "usc": usc, "hk416": hk416, "scar": scar, "ksg": ksg, "kral": kral, "m4": m4, "recortada": recortada, "staccato": staccato, "echelon": echelon}


if __name__ == "__main__":
    for name in sys.argv[1:] or GUNS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        G._mats.clear()
        G.m_nodes.clear()
        G.finish(GUNS[name]())
