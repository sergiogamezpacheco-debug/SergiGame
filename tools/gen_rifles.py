"""Modelos y texturas del AK-47 y el M16, hechos a partir de las fotos de referencia de Sergio.

    pip install bpy
    python3 tools/gen_rifles.py            (los dos; o "ak47" / "m16")

Crea assets/models/rifles/<arma>.glb, <arma>_color.png y <arma>_orm.png (R sombra, G rugosidad, B metal).

Los perfiles están en píxeles de cada foto (x, y): `Px` los pasa a metros. Dentro del juego el cañón
apunta a -Z, +X es la derecha y el origen es la empuñadura.

Cada pieza que se puede cambiar o mover es un nodo aparte (cajón, cañón, guardamanos, culata, empuñadura,
mira, cargador, cierre, gatillo). Los nodos vacíos "ancla_*" marcan dónde irán los accesorios.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "rifles")
TEX = 1024
SAMPLES = 24

# material: color, segundo color (vetas o manchas), rugosidad, metal, desgaste de aristas (0..1)
MATS = {
    "pavonado": ((0.035, 0.037, 0.042), (0.060, 0.061, 0.066), 0.42, 0.45, 0.55),
    "acero": ((0.30, 0.29, 0.28), (0.42, 0.41, 0.39), 0.32, 0.55, 0.3),
    "cargador_ak": ((0.070, 0.071, 0.070), (0.115, 0.110, 0.100), 0.44, 0.45, 0.6),
    "madera": ((0.30, 0.082, 0.026), (0.105, 0.024, 0.009), 0.42, 0.0, 0.5),
    "madera_clara": ((0.46, 0.135, 0.028), (0.22, 0.050, 0.012), 0.34, 0.0, 0.3),
    "anodizado": ((0.062, 0.060, 0.060), (0.085, 0.082, 0.080), 0.52, 0.35, 0.45),
    "polimero": ((0.022, 0.022, 0.024), (0.034, 0.034, 0.036), 0.62, 0.0, 0.12),
    "goma": ((0.014, 0.014, 0.015), (0.022, 0.022, 0.022), 0.85, 0.0, 0.0),
    "cristal": ((0.020, 0.040, 0.075), (0.050, 0.030, 0.085), 0.08, 0.6, 0.0),
    "hueco": ((0.006, 0.006, 0.007), (0.008, 0.008, 0.008), 0.9, 0.0, 0.0),
}

WORN = {}     # color de las aristas gastadas de un material, si no es el gris de siempre


class Px:
    """Píxel de la foto -> (avance, altura) en metros respecto a la empuñadura."""

    def __init__(self, x0, y0, scale, flip):
        self.x0, self.y0, self.s, self.flip = x0, y0, scale, -1.0 if flip else 1.0

    def __call__(self, x, y):
        return (x - self.x0) * self.s * self.flip, (self.y0 - y) * self.s


class Gun:
    def __init__(self, name, px):
        self.name, self.px = name, px
        self.parts = {}      # nodo -> lista de objetos

    # ------------------------------------------------------------ piezas
    def _add(self, node, ob, mat, smooth=35.0):
        ob.data.materials.clear()
        ob.data.materials.append(material(mat))
        for p in ob.data.polygons:
            p.material_index = 0
        bpy.context.view_layer.update()
        ob.data.transform(ob.matrix_world)
        ob.matrix_world = Matrix.Identity(4)
        ob.data.shade_smooth()
        ob.data.set_sharp_from_angle(angle=math.radians(smooth))
        self.parts.setdefault(node, []).append(ob)
        return ob

    def mesh(self, node, verts, faces, mat, smooth=35.0):
        me = bpy.data.meshes.new(node)
        me.from_pydata([Vector(v) for v in verts], [], faces)
        me.validate()
        ob = bpy.data.objects.new(node, me)
        bpy.context.collection.objects.link(ob)
        fix_normals(ob)
        return self._add(node, ob, mat, smooth)

    def plate(self, node, pts, half, mat, bevel=0.0012, holes=(), x=0.0):
        """Silueta (con agujeros) extruida a lo ancho y con las aristas biseladas."""
        cu = bpy.data.curves.new(node, "CURVE")
        cu.dimensions = "2D"
        cu.fill_mode = "BOTH"
        bevel = min(bevel, half * 0.9)
        cu.extrude = max(half - bevel, 0.0)
        cu.bevel_depth = bevel
        cu.bevel_resolution = 0
        cu.offset = -bevel
        for loop in [pts, *holes]:
            sp = cu.splines.new("POLY")
            sp.points.add(len(loop) - 1)
            for p, (a, b) in zip(sp.points, loop):
                f, u = self.px(a, b)
                p.co = (f, u, 0, 1)
            sp.use_cyclic_u = True
        ob = bpy.data.objects.new(node, cu)
        bpy.context.collection.objects.link(ob)
        ob = to_mesh(ob)
        # (avance, altura, ancho) -> Blender (derecha, avance, arriba)
        ob.data.transform(Matrix(((0, 0, 1, x), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))))
        fix_normals(ob)
        return self._add(node, ob, mat)

    def strip(self, node, path, thick, half, mat, x=0.0, closed=False):
        """Pletina doblada que sigue un recorrido (guardamontes, gatillo, anillas)."""
        n = len(path)
        a, b = [], []
        for i in range(n):
            p0 = Vector(path[(i - 1) % n] if closed or i else path[0])
            p1 = Vector(path[(i + 1) % n] if closed or i < n - 1 else path[-1])
            d = (p1 - p0).normalized()
            k = thick if isinstance(thick, (int, float)) else thick[i]
            o = Vector((-d.y, d.x)) * k * 0.5
            a.append(tuple(Vector(path[i]) + o))
            b.append(tuple(Vector(path[i]) - o))
        if closed:
            return self.plate(node, a, half, mat, 0.0005, [b], x)
        return self.plate(node, a + b[::-1], half, mat, 0.0006, (), x)

    def loft(self, node, sections, mat, n=3.0, segs=16, smooth=50.0):
        """Une secciones [punto a, punto b, medio ancho]: la forma cambia de grosor a lo largo de la pieza.
        n = 2 es una elipse y cuanto mayor, más rectangular."""
        verts, faces = [], []
        for a, b, half, *rest in sections:
            e = rest[0] if rest else n
            fa, ua = self.px(*a)
            fb, ub = self.px(*b)
            for k in range(segs):
                t = math.tau * (k + 0.5) / segs
                c, s = math.cos(t), math.sin(t)
                c = math.copysign(abs(c) ** (2.0 / e), c)
                s = math.copysign(abs(s) ** (2.0 / e), s)
                m = 0.5 + 0.5 * c
                verts.append((s * half, fb + (fa - fb) * m, ub + (ua - ub) * m))
        rows = len(sections)
        for i in range(rows - 1):
            for k in range(segs):
                k2 = (k + 1) % segs
                faces.append((i * segs + k, i * segs + k2, (i + 1) * segs + k2, (i + 1) * segs + k))
        faces.append(tuple(range(segs)))
        faces.append(tuple(range((rows - 1) * segs, rows * segs)))
        return self.mesh(node, verts, faces, mat, smooth)

    def lathe(self, node, y, prof, mat, segs=16, smooth=40.0, x=0.0):
        """Torneado a lo largo del cañón: [(x de la foto, radio en m)]. Los extremos quedan cerrados."""
        verts, faces = [], []
        for px, r in prof:
            f, u = self.px(px, y)
            for k in range(segs):
                t = math.tau * k / segs
                verts.append((x + math.cos(t) * r, f, u + math.sin(t) * r))
        for i in range(len(prof) - 1):
            for k in range(segs):
                k2 = (k + 1) % segs
                faces.append((i * segs + k, i * segs + k2, (i + 1) * segs + k2, (i + 1) * segs + k))
        faces.append(tuple(range(segs)))
        faces.append(tuple(range((len(prof) - 1) * segs, len(prof) * segs)))
        return self.mesh(node, verts, faces, mat, smooth)

    def pin(self, node, at, r, x0, x1, mat, segs=10, bevel=0.0006):
        """Pasador, remache o botón: cilindro a lo ancho entre x0 y x1."""
        f, u = self.px(*at)
        verts, faces = [], []
        lo, hi = min(x0, x1), max(x0, x1)
        for xx, rr in ((lo, r - bevel), (lo + bevel, r), (hi - bevel, r), (hi, r - bevel)):
            for k in range(segs):
                t = math.tau * k / segs
                verts.append((xx, f + math.cos(t) * rr, u + math.sin(t) * rr))
        for i in range(3):
            for k in range(segs):
                k2 = (k + 1) % segs
                faces.append((i * segs + k, i * segs + k2, (i + 1) * segs + k2, (i + 1) * segs + k))
        faces.append(tuple(range(segs)))
        faces.append(tuple(range(3 * segs, 4 * segs)))
        return self.mesh(node, verts, faces, mat)

    def post(self, node, at, r, height, mat, x=0.0):
        """Cilindro vertical (punto de mira)."""
        f, u = self.px(*at)
        segs = 8
        verts = [(x + math.cos(math.tau * k / segs) * r, f + math.sin(math.tau * k / segs) * r, u + h) for h in (0, height) for k in range(segs)]
        faces = [(k, (k + 1) % segs, segs + (k + 1) % segs, segs + k) for k in range(segs)] + [tuple(range(segs)), tuple(range(segs, 2 * segs))]
        return self.mesh(node, verts, faces, mat)

    def box(self, node, a, b, x0, x1, mat, bevel=0.0008):
        """Caja entre dos esquinas de la foto y dos posiciones a lo ancho."""
        half = abs(x1 - x0) * 0.5
        return self.plate(node, [(a[0], a[1]), (b[0], a[1]), (b[0], b[1]), (a[0], b[1])], half, mat, bevel, (), (x0 + x1) * 0.5)

    def cut(self, ob, a, b, x0, x1):
        """Vacía una caja de una pieza."""
        f0, u0 = self.px(*a)
        f1, u1 = self.px(*b)
        bpy.ops.mesh.primitive_cube_add(size=1)
        c = bpy.context.object
        c.data.transform(Matrix.Translation(((x0 + x1) / 2, (f0 + f1) / 2, (u0 + u1) / 2)) @ Matrix.Diagonal((abs(x1 - x0), abs(f1 - f0), abs(u1 - u0), 1)))
        c.data.materials.append(ob.data.materials[0])
        boolean(ob, c)

    def rail(self, node, x0, x1, side, center_y, half_h, out0, out1, mat, pitch=0.01):
        """Raíl Picatinny entre x0 y x1. side: "up", "down", "l" o "r"."""
        f0, _ = self.px(x0, 0)
        f1, _ = self.px(x1, 0)
        lo, hi = min(f0, f1), max(f0, f1)
        n = max(1, int((hi - lo) / pitch))
        lo += ((hi - lo) - n * pitch + pitch * 0.45) / 2
        pts = [(lo, out0)]
        for i in range(n):
            a = lo + i * pitch
            pts += [(a, out1), (a + pitch * 0.55, out1)]
            if i < n - 1:
                pts += [(a + pitch * 0.55, (out0 * 0.45 + out1 * 0.55)), (a + pitch, (out0 * 0.45 + out1 * 0.55))]
        pts.append((lo + (n - 1) * pitch + pitch * 0.55, out0))
        verts, faces = [], []
        m = len(pts)
        for w in (-half_h, half_h):
            for f, o in pts:
                k = w * (1.0 if o == out1 else 0.8)
                if side == "up":
                    verts.append((k, f, center_y + o))
                elif side == "down":
                    verts.append((k, f, center_y - o))
                else:
                    verts.append((o if side == "r" else -o, f, center_y + k))
        for i in range(m):
            j = (i + 1) % m
            faces.append((i, j, m + j, m + i))
        # tapas laterales: base y cada diente
        for off in (0, m):
            for i in range(n):
                q = 1 + i * 4
                faces.append((off + q, off + q + 1, off + (q + 2 if i < n - 1 else m - 1), off + (q - 1)))
            low = [off] + [off + 1 + i * 4 + j for i in range(n - 1) for j in (2, 3)] + [off + m - 1]
            faces.append(tuple(low))
        return self.mesh(node, verts, faces, mat, 20.0)

    def anchor(self, name, at, x=0.0):
        e = bpy.data.objects.new("ancla_" + name, None)
        f, u = self.px(*at)
        e.location = (x, f, u)
        bpy.context.collection.objects.link(e)
        self.parts.setdefault("_anclas", []).append(e)


# ---------------------------------------------------------------- utilidades de Blender

def fix_normals(ob):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def to_mesh(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    out = bpy.data.objects.new(ob.name, me)
    bpy.context.collection.objects.link(out)
    bpy.data.objects.remove(ob)
    return out


def boolean(ob, cutter):
    m = ob.modifiers.new("corte", "BOOLEAN")
    m.object = cutter
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    ob.data = me
    bpy.data.objects.remove(cutter)
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(35))


_mats = {}


def material(name):
    """Material procedural: color con vetas o manchas, aristas gastadas y suciedad en los huecos.
    Dos salidas de emisión (color y ORM) que se hornean a textura."""
    if name in _mats:
        return _mats[name]
    c1, c2, rough, metal, wear = MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N = nt.nodes.new
    L = nt.links.new

    def math_node(op, a, b=0.0, clamp=False):
        n = N("ShaderNodeMath")
        n.operation = op
        n.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L(v, n.inputs[i])
        return n.outputs[0]

    def mix(f, a, b):
        n = N("ShaderNodeMix")
        n.data_type = "RGBA"
        socks = [s for s in n.inputs if s.type == "RGBA"]
        if isinstance(f, (int, float)):
            n.inputs[0].default_value = f
        else:
            L(f, n.inputs[0])
        for s, v in zip(socks, (a, b)):
            if isinstance(v, tuple):
                s.default_value = (*v, 1)
            else:
                L(v, s)
        return [o for o in n.outputs if o.type == "RGBA"][0]

    geo = N("ShaderNodeNewGeometry")
    mp = N("ShaderNodeMapping")
    L(geo.outputs["Position"], mp.inputs["Vector"])
    wood = name.startswith("madera")
    # Vetas a lo largo del arma (eje Y de Blender) o manchas suaves en el metal.
    mp.inputs["Scale"].default_value = (150, 7, 150) if wood else (28, 28, 28)
    big = N("ShaderNodeTexNoise")
    big.inputs["Scale"].default_value = 1.0
    big.inputs["Detail"].default_value = 5.0
    if wood:
        big.inputs["Distortion"].default_value = 0.7
    L(mp.outputs[0], big.inputs["Vector"])
    fine = N("ShaderNodeTexNoise")
    fine.inputs["Scale"].default_value = 420.0
    fine.inputs["Detail"].default_value = 3.0
    L(geo.outputs["Position"], fine.inputs["Vector"])
    pattern = math_node("MULTIPLY", math_node("SUBTRACT", big.outputs[0], 0.36), 3.4, True)
    col = mix(pattern, c1, c2)
    # Aristas: donde la normal redondeada se aparta de la real.
    bev = N("ShaderNodeBevel")
    bev.samples = 8
    bev.inputs["Radius"].default_value = 0.0016
    dot = N("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    L(bev.outputs[0], dot.inputs[0])
    L(geo.outputs["Normal"], dot.inputs[1])
    edge = math_node("MULTIPLY", math_node("SUBTRACT", 1.0, dot.outputs["Value"]), 9.0, True)
    scratch = math_node("MULTIPLY", math_node("SUBTRACT", fine.outputs[0], 0.42), 5.0, True)
    edge = math_node("MULTIPLY", math_node("MULTIPLY", edge, scratch), wear)
    worn = (0.62, 0.33, 0.13) if wood else WORN.get(name, (0.33, 0.32, 0.31))
    col = mix(edge, col, worn)
    # Arañazos sueltos en superficies planas.
    sc = N("ShaderNodeTexNoise")
    sc.inputs["Scale"].default_value = 1.0
    sc.inputs["Detail"].default_value = 2.0
    mp2 = N("ShaderNodeMapping")
    mp2.inputs["Scale"].default_value = (900, 60, 260)
    mp2.inputs["Rotation"].default_value = (0.5, 0.2, 0.1)
    L(geo.outputs["Position"], mp2.inputs["Vector"])
    L(mp2.outputs[0], sc.inputs["Vector"])
    lines = math_node("MULTIPLY", math_node("MULTIPLY", math_node("SUBTRACT", sc.outputs[0], 0.70), 14.0, True), wear * 0.55)
    col = mix(lines, col, worn)
    ao = N("ShaderNodeAmbientOcclusion")
    ao.samples = 12
    ao.inputs["Distance"].default_value = 0.022
    shade = math_node("ADD", math_node("MULTIPLY", math_node("POWER", ao.outputs["AO"], 1.4), 0.78), 0.22)
    if name.startswith("cromo"):     # reflejo pintado: el móvil no tiene un entorno que reflejar y el pulido saldría gris plano
        up = N("ShaderNodeSeparateXYZ")
        L(geo.outputs["Normal"], up.inputs[0])
        ramp = N("ShaderNodeValToRGB")
        for i, (at, v) in enumerate(((0.0, 0.30), (0.36, 0.42), (0.47, 0.86), (0.56, 1.0), (0.72, 0.58), (1.0, 0.95))):
            e = ramp.color_ramp.elements[i] if i < 2 else ramp.color_ramp.elements.new(at)
            e.position, e.color = at, (v, v, v, 1)
        L(math_node("ADD", math_node("MULTIPLY", up.outputs[2], 0.5), 0.5), ramp.inputs[0])
        col = mix(ramp.outputs[0], (0.03, 0.03, 0.035), col)
    col = mix(shade, (0.002, 0.002, 0.002), col)
    rg = math_node("ADD", rough, math_node("MULTIPLY", math_node("SUBTRACT", fine.outputs[0], 0.5), 0.35))
    rg = math_node("SUBTRACT", rg, math_node("MULTIPLY", edge, 0.15), True)
    orm = N("ShaderNodeCombineColor")
    L(shade, orm.inputs[0])
    L(rg, orm.inputs[1])
    orm.inputs[2].default_value = metal
    e1, e2 = N("ShaderNodeEmission"), N("ShaderNodeEmission")
    L(col, e1.inputs[0])
    L(orm.outputs[0], e2.inputs[0])
    out = N("ShaderNodeOutputMaterial")
    L(e1.outputs[0], out.inputs[0])
    img = N("ShaderNodeTexImage")
    nt.nodes.active = img
    _mats[name] = m
    m_nodes[name] = (nt, e1, e2, out, img)
    return m


m_nodes = {}


# ---------------------------------------------------------------- AK-47 (foto: lado derecho, cañón a la derecha)

def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def mag_ribs(g, front, rear, half, bands, mat):
    """Nervios del cargador: bandas en relieve que siguen su curva."""
    for t0, t1, out in bands:
        g.loft("cargador", [(lerp(a, b, t0), lerp(a, b, t1), half + out, 6.0) for a, b in list(zip(front, rear))], mat, segs=12)


def ak47():
    g = Gun("ak47", Px(343, 258, 0.88 / 1056, False))
    # Cajón de mecanismos
    body = g.plate("cajon", [(298, 180), (304, 228), (384, 224), (470, 220), (476, 217), (612, 212), (614, 160), (582, 160), (320, 160), (308, 166)], 0.0155, "pavonado", 0.0016)
    for s in (-1, 1):   # hundido sobre el cargador
        g.cut(body, (512, 188), (604, 206), s * 0.0142, s * 0.03)
    g.plate("cajon", [(516, 192), (600, 189), (600, 202), (516, 204)], 0.0147, "pavonado", 0.0008)
    # Tapa: media caña con la caída trasera
    cover = g.loft("cajon", [((303, 172), (303, 182), 0.0120), ((312, 160), (312, 180), 0.0142), ((323, 146), (323, 178), 0.0148), ((332, 138), (332, 178), 0.0150),
                             ((420, 136), (420, 178), 0.0150), ((500, 135), (500, 178), 0.0150), ((588, 134), (588, 178), 0.0150)], "pavonado", 2.6, 24)
    g.cut(cover, (490, 143), (586, 162), 0.004, 0.03)
    for x in (350, 385, 420, 455):   # nervios de la tapa
        g.loft("cajon", [((x - 3, 136.5), (x - 3, 178), 0.0151), ((x, 134.6), (x, 178), 0.0158), ((x + 3, 136.5), (x + 3, 178), 0.0151)], "pavonado", 2.6, 24)
    g.box("cajon", (488, 144), (588, 160), -0.004, 0.0035, "hueco")
    g.box("cajon", (301, 156), (314, 164), -0.0045, 0.0045, "acero")      # botón de la tapa
    # Palanca selectora (derecha)
    g.pin("cajon", (367, 191), 0.0085, 0.015, 0.0195, "pavonado", 16)
    g.pin("cajon", (367, 191), 0.0042, 0.019, 0.0212, "acero", 12)
    g.plate("cajon", [(358, 182), (388, 181), (402, 167), (484, 168), (485, 178), (430, 188), (378, 203), (364, 202)], 0.0011, "pavonado", 0.0005, (), 0.0175)
    g.plate("cajon", [(470, 162), (484, 162), (485, 178), (474, 178)], 0.0022, "pavonado", 0.0006, (), 0.0185)
    # Remaches y pasadores
    for at in [(398, 216), (421, 214), (446, 206), (464, 210), (594, 169), (500, 176), (500, 196), (318, 214), (318, 186)]:
        g.pin("cajon", at, 0.0029, -0.0166, 0.0166, "acero" if at[0] in (421, 398) else "pavonado", 8)
    # Guardamontes, retén del cargador y base de la empuñadura
    g.strip("cajon", [(382, 224), (383, 248), (391, 258), (402, 262), (438, 260), (446, 254), (448, 222)], 2.6, 0.0062, "pavonado")
    g.plate("cajon", [(446, 220), (472, 218), (471, 240), (466, 262), (461, 262), (459, 250), (449, 250)], 0.0052, "pavonado", 0.0008)
    g.pin("cajon", (463, 242), 0.0026, -0.0064, 0.0064, "acero", 8)
    g.plate("cajon", [(313, 224), (380, 222), (380, 240), (313, 238)], 0.0105, "pavonado", 0.0008)
    g.strip("gatillo", [(398, 222), (400, 232), (406, 243), (417, 250)], [7, 5, 4, 2.6], 0.0034, "acero")
    # Cierre (se mueve al disparar y al montar): portacierre y maneta
    g.lathe("cierre", 151, [(489, 0.004), (490, 0.0085), (586, 0.0085), (587, 0.004)], "acero", 14)
    g.box("cierre", (540, 147), (584, 158), 0.004, 0.0125, "acero")
    g.lathe("cierre", 152, [(570, 0.002), (571, 0.0036), (577, 0.0036), (578, 0.002)], "acero", 8, 40, 0.0125)
    g.pin("cierre", (574, 152), 0.0034, 0.012, 0.031, "acero", 10, 0.0012)
    g.pin("cierre", (574, 151), 0.0046, 0.027, 0.033, "acero", 10, 0.0016)
    # Alza
    g.plate("mira", [(585, 128), (600, 122), (652, 119), (662, 128), (663, 160), (586, 161)], 0.0125, "pavonado", 0.0014)
    g.plate("mira", [(578, 116), (584, 116), (590, 118), (648, 118), (648, 122), (580, 122)], 0.0058, "pavonado", 0.0005)
    leaf = g.box("mira", (577, 111), (583, 122), -0.0068, 0.0068, "pavonado", 0.0005)
    g.cut(leaf, (570, 105), (590, 114.5), -0.0014, 0.0014)
    g.box("mira", (596, 114), (607, 125), -0.0088, 0.0088, "pavonado", 0.0008)
    for s in (-1, 1):
        g.pin("mira", (655, 126), 0.0048, s * 0.011, s * 0.0150, "acero", 10)
    # Guardamanos de madera con sus abrazaderas
    g.loft("guardamanos", [((676, 124), (676, 153), 0.0150), ((680, 122), (680, 154), 0.0162), ((735, 121.5), (735, 155), 0.0166), ((788, 122), (788, 154), 0.0162), ((794, 124), (794, 153), 0.0150)], "madera_clara", 2.4, 18)
    g.loft("guardamanos", [((620, 160), (620, 207), 0.0165), ((628, 160), (628, 213), 0.0190), ((640, 160), (640, 215.5), 0.0204), ((652, 160), (652, 213), 0.0205), ((668, 160), (668, 207), 0.0200),
                           ((690, 160), (690, 203.5), 0.0196), ((750, 160), (750, 202), 0.0190), ((785, 160), (785, 200), 0.0178), ((798, 160), (798, 196), 0.0165)], "madera", 2.9, 20)
    for x in (683, 742):     # ventilaciones
        g.box("guardamanos", (x, 154), (x + 34, 161), -0.0162, 0.0162, "hueco")
    g.loft("guardamanos", [((664, 121), (664, 159), 0.0140), ((665, 120), (665, 159), 0.0150), ((676, 120), (676, 159), 0.0155), ((677, 121), (677, 159), 0.0148)], "pavonado", 2.5, 18)
    g.loft("guardamanos", [((794, 121), (794, 157), 0.0152), ((795, 120), (795, 157), 0.0160), ((805, 122), (805, 157), 0.0155), ((806, 124), (806, 156), 0.0145)], "pavonado", 2.5, 18)
    g.loft("guardamanos", [((611, 158), (611, 211), 0.0160), ((612, 157), (612, 212), 0.0170), ((620, 157), (620, 210), 0.0172), ((621, 158), (621, 208), 0.0165)], "pavonado", 3.4, 18)
    g.loft("guardamanos", [((797, 157), (797, 197), 0.0168), ((798, 156), (798, 198), 0.0176), ((807, 157), (807, 196), 0.0172), ((808, 158), (808, 194), 0.0160)], "pavonado", 3.0, 18)
    # Cañón, tubo de gases, bloque de gases y baqueta
    g.lathe("canon", 169, [(612, 0.0085), (806, 0.0085), (807, 0.0098), (818, 0.0098), (819, 0.0076), (893, 0.0076), (893, 0.0094), (937, 0.0094), (938, 0.0073), (1012, 0.0073), (1012, 0.0094), (1050, 0.0094), (1050, 0.0078),
                         (1053, 0.0078), (1053, 0.0088), (1066, 0.0088), (1068, 0.0080), (1068, 0.0046), (1056, 0.0044)], "pavonado", 18)
    g.lathe("canon", 169, [(1057, 0.0043), (1056.5, 0.0043)], "hueco", 10)
    g.lathe("canon", 141, [(800, 0.0078), (822, 0.0082), (823, 0.0086), (872, 0.0086), (873, 0.0092), (903, 0.0092), (904, 0.0080)], "pavonado", 16)
    for x in (832, 842, 852, 862):
        g.pin("canon", (x, 137), 0.0013, -0.0090, 0.0090, "hueco", 6, 0.0002)
    g.plate("canon", [(890, 131), (902, 130), (908, 140), (918, 151), (938, 160), (938, 178), (905, 182), (902, 190), (895, 190), (892, 180), (892, 158)], 0.0078, "pavonado", 0.0016)
    g.lathe("canon", 186.5, [(806, 0.0021), (1040, 0.0021), (1041, 0.0028), (1049, 0.0028)], "acero", 8)
    fs = g.plate("canon", [(1012, 176), (1012, 152), (1028, 122), (1028, 107), (1033, 104.5), (1046, 104.5), (1051, 108), (1051, 178), (1046, 188), (1034, 188)], 0.0072, "pavonado", 0.0012,
                 [[(1024, 146), (1027, 139), (1040, 138), (1043, 142), (1043, 152), (1024, 152)]])
    g.cut(fs, (1020, 98), (1060, 119), -0.0042, 0.0042)
    g.post("canon", (1040, 120), 0.0012, 0.0115, "acero")
    # Culata, cantonera y anilla
    top = [(294, 175), (276, 179), (250, 185), (225, 190), (205, 193), (192, 192), (183, 188), (174, 185), (140, 189), (100, 194), (60, 200), (22, 206)]
    bot = [(302, 229), (283, 236), (256, 246), (232, 254), (212, 262), (199, 268), (190, 271), (181, 275), (148, 287), (112, 298), (76, 312), (45, 325)]
    w = [0.0130, 0.0142, 0.0150, 0.0156, 0.0160, 0.0164, 0.0168, 0.0172, 0.0182, 0.0190, 0.0196, 0.0196]
    g.loft("culata", list(zip(top, bot, w)), "madera", 2.7, 20)
    g.loft("culata", [((23, 206), (46, 325.5), 0.0192), ((20, 205), (43, 326), 0.0200), ((13, 208), (38, 326), 0.0198), ((11, 212), (35, 323), 0.0185)], "pavonado", 2.8, 20)
    g.plate("culata", [(296, 174), (290, 178), (296, 231), (304, 229)], 0.0136, "pavonado", 0.0010)
    for at in [(264, 195), (288, 215), (244, 231)]:
        g.pin("culata", at, 0.0026, -0.0153, 0.0153, "acero", 8)
    g.strip("culata", [(103, 304), (112, 301), (117, 308), (113, 318), (104, 323), (102, 314)], 3.0, 0.0085, "acero", closed=True)
    # Empuñadura
    g.loft("empunadura", [((383, 236), (311, 235), 0.0118), ((385, 243), (312, 240), 0.0132), ((380, 251), (317, 250), 0.0142), ((368, 266), (317, 265), 0.0146), ((360, 285), (309, 287), 0.0147),
                          ((352, 305), (301, 307), 0.0148), ((346, 325), (295, 323), 0.0148), ((343, 338), (297, 334), 0.0142), ((336, 346), (308, 343), 0.0120), ((330, 348), (318, 347), 0.0070)], "madera", 2.7, 18)
    g.pin("empunadura", (330, 346), 0.0036, -0.0036, 0.0036, "acero", 10)
    # Cargador curvo con nervios
    front = [(549, 200), (552, 216), (558, 240), (568, 265), (583, 290), (603, 315), (628, 340), (650, 357)]
    rear = [(478, 206), (476, 222), (483, 258), (498, 296), (519, 334), (548, 372), (579, 399), (611, 418)]
    g.loft("cargador", [(a, b, 0.0112, 7.0) for a, b in zip(front, rear)], "cargador_ak", segs=20, smooth=40)
    mag_ribs(g, front[1:], rear[1:], 0.0112, [(0.05, 0.15, 0.0020), (0.33, 0.40, 0.0022), (0.80, 0.92, 0.0022)], "cargador_ak")
    a, b = front[-1], rear[-1]
    g.loft("cargador", [((a[0] + 1 - 3, a[1] - 1 - 3), (b[0] - 2 - 3, b[1] - 3), 0.0126, 7.0), ((a[0] + 2, a[1]), (b[0] - 1, b[1] + 1), 0.0132, 7.0), ((a[0] + 3, a[1] + 4), (b[0] + 1, b[1] + 3), 0.0126, 7.0)], "pavonado", segs=16)
    # Dónde irán los accesorios y de dónde salen el fogonazo y los casquillos
    g.anchor("mira", (460, 133))
    g.anchor("canon", (1068, 169))
    g.anchor("culata", (296, 203))
    g.anchor("cargador", (513, 214))
    g.anchor("empunadura", (347, 240))
    g.anchor("guardamanos", (735, 203))
    g.anchor("boca", (1072, 169))
    g.anchor("expulsion", (545, 150), 0.016)
    g.anchor("mano_izq", (712, 200))
    return g


# ---------------------------------------------------------------- M16 (foto: lado izquierdo, cañón a la izquierda)

def m16():
    g = Gun("m16", Px(718, 345, 1.0 / 982, True))
    # Cañón, apagallamas y bloque del punto de mira
    hider = g.lathe("canon", 256, [(44, 0.0052), (41, 0.0060), (41, 0.0090), (43, 0.0101), (74, 0.0101), (75, 0.0092), (77, 0.0092)], "pavonado", 20)
    f, u = g.px(58, 256)
    for k in range(5):
        a = math.radians(90 + 60 * (k - 2))
        bpy.ops.mesh.primitive_cube_add(size=1)
        c = bpy.context.object
        c.data.transform(Matrix.Translation((0, f, u)) @ Matrix.Rotation(-(a - math.pi / 2), 4, "Y") @ Matrix.Translation((0, 0, 0.0095)) @ Matrix.Diagonal((0.0030, 0.021, 0.008, 1)))
        c.data.materials.append(material("hueco"))
        boolean(hider, c)
    g.lathe("canon", 256, [(76, 0.0085), (77, 0.0108), (81, 0.0108), (82, 0.0088), (84, 0.0088), (85, 0.0104), (89, 0.0104), (90, 0.0079), (196, 0.0079), (196, 0.0112), (208, 0.0112), (209, 0.0088), (228, 0.0088), (229, 0.0112), (240, 0.0112), (241, 0.0090), (560, 0.0090)], "pavonado", 18)
    fs = g.plate("canon", [(197, 256), (197, 199), (201, 194), (211, 194), (241, 231), (241, 256), (236, 256), (235, 243), (205, 243), (205, 256)], 0.0058, "pavonado", 0.0012,
                 [[(205, 212), (213, 210), (234, 236), (234, 238), (205, 238)]])
    g.cut(fs, (190, 188), (209.5, 205), -0.0032, 0.0032)
    g.post("canon", (203, 206), 0.0011, 0.0105, "acero")
    g.plate("canon", [(192, 268), (200, 266), (209, 266), (209, 279), (203, 279), (202, 275), (192, 275)], 0.0040, "pavonado", 0.0008)
    g.strip("canon", [(234, 266), (240, 268), (241, 276), (236, 279), (232, 274)], 2.4, 0.0075, "pavonado", closed=True)
    g.lathe("canon", 245, [(204, 0.0021), (246, 0.0021)], "acero", 8)
    # Guardamanos de raíles
    cy = g.px(0, 259)[1]
    g.loft("guardamanos", [((246, 240), (246, 278), 0.0185, 3.4), ((248, 238.5), (248, 279.5), 0.0200, 3.4), ((533, 238.5), (533, 279.5), 0.0200, 3.4), ((535, 240), (535, 278), 0.0185, 3.4)], "polimero", segs=20)
    g.rail("guardamanos", 246, 535, "up", cy, 0.0104, 0.0190, 0.0278, "polimero")
    g.rail("guardamanos", 246, 535, "down", cy, 0.0104, 0.0190, 0.0272, "polimero")
    for side, s in (("l", -1), ("r", 1)):
        g.rail("guardamanos", 288, 376, side, cy, 0.0100, 0.0180, 0.0258, "polimero")
        for k in range(3):     # ventilaciones
            x = 252 + k * 11
            g.box("guardamanos", (x, 251), (x + 7, 267), s * 0.0190, s * 0.0204, "hueco", 0.0003)
    ribs = []     # cubierta con costillas, a los dos lados
    for k in range(16):
        x = 379 + k * 9.6
        ribs += [((x, 246), (x, 272), 0.0225), ((x + 0.8, 245), (x + 0.8, 273), 0.0248), ((x + 6.8, 245), (x + 6.8, 273), 0.0248), ((x + 7.6, 246), (x + 7.6, 272), 0.0225)]
    g.loft("guardamanos", ribs, "polimero", 5.0, 12, 30)
    g.lathe("guardamanos", 258, [(535, 0.0190), (536, 0.0222), (541, 0.0250), (553, 0.0262), (555, 0.0250), (556, 0.0180)], "pavonado", 24)
    # Cajón superior: cuerpo, raíl, ventana de expulsión (derecha), deflector y ayuda de cierre
    up = g.loft("cajon", [((557, 239), (557, 280), 0.0150), ((559, 236), (559, 281), 0.0162), ((640, 236), (640, 281), 0.0164), ((725, 237), (725, 281), 0.0162), ((740, 243), (740, 281), 0.0156), ((752, 245), (752, 279), 0.0150)], "anodizado", 3.0, 24)
    g.cut(up, (588, 248), (652, 267), 0.0050, 0.03)
    g.box("cajon", (586, 247), (654, 268), -0.004, 0.0048, "hueco")
    g.plate("cajon", [(588, 269), (652, 269), (652, 285), (588, 285)], 0.0010, "pavonado", 0.0004, (), 0.0172)
    g.pin("cajon", (620, 268), 0.0014, 0.0150, 0.0182, "acero", 6)
    g.plate("cajon", [(655, 247), (661, 246), (676, 252), (676, 266), (655, 268)], 0.0034, "anodizado", 0.0024, (), 0.0182)
    g.pin("cajon", (706, 259), 0.0066, 0.0130, 0.0250, "anodizado", 14, 0.0012)
    g.pin("cajon", (706, 259), 0.0046, 0.0240, 0.0290, "pavonado", 12, 0.0010)
    g.box("cajon", (581, 243), (606, 253), -0.0176, -0.0140, "anodizado", 0.0010)
    ry = g.px(0, 236)[1]
    g.rail("cajon", 560, 730, "up", ry, 0.0104, -0.0020, 0.0062, "anodizado")
    # Palanca de montar (en T)
    g.plate("palanca", [(728, 238), (746, 238), (746, 243), (728, 243)], 0.0060, "pavonado", 0.0006)
    g.plate("palanca", [(736, 236), (748, 236), (749, 244), (737, 244)], 0.0215, "pavonado", 0.0014)
    g.box("palanca", (731, 237), (739, 243), -0.0245, -0.0120, "pavonado", 0.0010)
    # Cierre, visible por la ventana de expulsión
    g.lathe("cierre", 257, [(589, 0.0050), (590, 0.0098), (604, 0.0098), (604, 0.0088), (610, 0.0088), (610, 0.0102), (651, 0.0102), (652, 0.0060)], "acero", 16)
    # Cajón inferior
    g.plate("cajon", [(558, 279), (560, 290), (568, 297), (568, 330), (566, 334), (634, 345), (635, 318), (641, 312), (684, 312), (690, 317), (692, 344), (712, 344), (728, 330), (728, 311), (733, 302), (741, 297), (752, 296), (752, 279)], 0.0118, "anodizado", 0.0015)
    g.plate("cajon", [(569, 296), (632, 291), (634, 344), (566, 333)], 0.0148, "anodizado", 0.0018)
    g.plate("cajon", [(605, 284), (623, 284), (623, 338), (605, 335)], 0.0160, "anodizado", 0.0012)
    g.lathe("cajon", 262, [(738, 0.0150), (739, 0.0166), (751, 0.0166), (753, 0.0155)], "anodizado", 20)
    g.strip("cajon", [(633, 341), (640, 341.5), (684, 341.5), (692, 341)], 4.5, 0.0060, "anodizado")
    for at in [(561, 284), (725, 285), (687, 295), (714, 295)]:
        g.pin("cajon", at, 0.0034, -0.0130, 0.0130, "pavonado", 10)
    # Retén del cierre, selector de tiro (izquierda) y botón del cargador (derecha)
    g.plate("cajon", [(634, 268), (645, 268), (646, 278), (643, 290), (637, 290), (634, 280)], 0.0018, "pavonado", 0.0007, (), -0.0165)
    g.plate("cajon", [(609, 295), (644, 295), (644, 300), (609, 300)], 0.0012, "pavonado", 0.0005, (), -0.0168)
    g.pin("cajon", (614, 297), 0.0058, -0.0182, -0.0150, "pavonado", 14)
    g.pin("cajon", (700, 297), 0.0060, -0.0156, -0.0110, "pavonado", 14)
    g.pin("cajon", (700, 297), 0.0060, 0.0110, 0.0140, "pavonado", 14)
    g.plate("selector", [(696, 294), (704, 294), (703, 316), (697, 316)], 0.0014, "pavonado", 0.0006, (), -0.0165)
    g.pin("cajon", (614, 297), 0.0048, 0.0150, 0.0190, "pavonado", 12)
    g.strip("gatillo", [(667, 311), (670, 319), (668, 328), (660, 335)], [7, 5, 4, 2.6], 0.0034, "acero")
    # Asa de transporte con el alza (pieza desmontable)
    g.plate("mira", [(559, 233), (559, 215), (565, 207), (577, 202.5), (690, 193), (706, 191), (716, 193), (721, 199), (723, 212), (729, 233)], 0.0078, "anodizado", 0.0018,
            [[(564, 225), (564, 217), (569, 210), (580, 207), (672, 206), (680, 211), (682, 219), (678, 225)]])
    g.plate("mira", [(560, 226), (729, 226), (731, 234), (560, 234)], 0.0118, "anodizado", 0.0012)
    g.plate("mira", [(692, 193), (706, 190.5), (716, 192.5), (721, 199), (723, 210), (692, 210)], 0.0135, "anodizado", 0.0016)
    g.box("mira", (584, 199), (688, 206), -0.0058, 0.0058, "anodizado", 0.0008)
    g.pin("mira", (708, 203), 0.0050, -0.0155, 0.0190, "pavonado", 14)
    g.pin("mira", (708, 217), 0.0076, -0.0084, 0.0084, "pavonado", 16)
    ears = g.plate("mira", [(696, 192), (712, 190), (720, 196), (720, 184), (712, 181), (700, 184)], 0.0135, "anodizado", 0.0012)
    g.cut(ears, (690, 175), (725, 191), -0.0098, 0.0098)
    g.pin("mira", (708, 187), 0.0008, -0.0099, 0.0099, "acero", 6, 0.0002)
    g.lathe("mira", 187, [(706, 0.0030), (705.5, 0.0044), (709.5, 0.0044), (709, 0.0030)], "pavonado", 12)
    for x in (571, 683):
        g.pin("mira", (x, 231), 0.0078, -0.0205, -0.0110, "pavonado", 14, 0.0014)
        g.pin("mira", (x, 231), 0.0040, -0.0222, -0.0190, "acero", 10)
    # Empuñadura con resalte para el dedo
    g.loft("empunadura", [((692, 336), (727, 314), 0.0112), ((694, 345), (731, 326), 0.0122), ((699, 356), (738, 340), 0.0132), ((699, 361), (742, 347), 0.0133), ((707, 367), (747, 356), 0.0131), ((713, 380), (756, 371), 0.0134),
                          ((720, 394), (766, 386), 0.0142), ((722, 402), (772, 394), 0.0146), ((727, 407), (772, 398), 0.0138)], "polimero", 3.0, 18)
    for k in range(7):     # rayado antideslizante
        t0 = 0.10 + k * 0.115
        a, b = lerp((709, 366), (727, 399), t0), lerp((733, 353), (757, 389), t0)
        g.loft("empunadura", [(lerp(a, b, 0.0), (a[0] + 1.2, a[1] + 2.4), 0.0137 + 0.0012 * t0, 6.0), (lerp(a, b, 1.0), (b[0] + 1.2, b[1] + 2.4), 0.0137 + 0.0012 * t0, 6.0)], "goma", segs=8)
    # Culata fija y cantonera
    top = [(752, 247), (775, 246.5), (850, 247), (930, 247.5), (1000, 248), (1008, 248)]
    bot = [(752, 296), (775, 299), (850, 321), (930, 349), (998, 371), (1003, 371.5)]
    g.loft("culata", list(zip(top, bot, [0.0140, 0.0150, 0.0165, 0.0182, 0.0194, 0.0194])), "polimero", 3.0, 20)
    g.loft("culata", [((1007, 248), (1002, 371.5), 0.0188), ((1009, 246.5), (1004, 373), 0.0201), ((1019, 248), (1009, 372), 0.0201), ((1024, 254), (1012, 366), 0.0186)], "goma", 3.0, 20)
    g.strip("culata", [(960, 376), (966, 368), (980, 364), (983, 370), (973, 378)], 2.6, 0.0080, "acero", closed=True)
    # Cargador STANAG
    front = [(570, 318), (570, 333), (571, 352), (570, 372), (566, 395), (561, 411), (555, 427)]
    rear = [(632, 326), (633, 345), (632, 362), (629, 384), (623, 409), (618, 425), (612, 440)]
    g.loft("cargador", [(a, b, 0.0108, 7.0) for a, b in zip(front, rear)], "pavonado", segs=20, smooth=40)
    mag_ribs(g, front[1:], rear[1:], 0.0108, [(0.07, 0.14, 0.0015), (0.25, 0.40, 0.0020), (0.52, 0.67, 0.0020), (0.80, 0.90, 0.0015)], "pavonado")
    g.loft("cargador", [((554, 424), (613.5, 437.5), 0.0118, 7.0), ((553, 427), (613, 441), 0.0124, 7.0), ((552.5, 430), (611.5, 444), 0.0118, 7.0)], "pavonado", segs=16)
    g.anchor("mira", (645, 230))
    g.anchor("canon", (41, 256))
    g.anchor("culata", (752, 262))
    g.anchor("cargador", (601, 334))
    g.anchor("empunadura", (710, 330))
    g.anchor("guardamanos", (415, 286))
    g.anchor("boca", (37, 256))
    g.anchor("expulsion", (620, 257), 0.018)
    g.anchor("mano_izq", (440, 284))
    return g


# ---------------------------------------------------------------- unir, texturizar y exportar

def finish(g, origins=None):
    """origins: {nodo: punto} para piezas que comparten sitio (accesorios). Se separan mientras se hornean, para
    que no se den sombra entre sí, y cada una se exporta con ese punto como origen."""
    objs, tris = [], 0
    for node, parts in g.parts.items():
        if node == "_anclas":
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = node
        m = ob.modifiers.new("tri", "TRIANGULATE")
        bpy.ops.object.modifier_apply(modifier="tri")
        tris += len(ob.data.polygons)
        if origins is not None:
            ob.data.transform(Matrix.Translation(-origins.get(node, Vector())))
            ob.location = (len(objs) * 2.0, 0, 0)
        elif node.startswith("x_"):      # accesorio propio del arma: ocupa el sitio de otra pieza, se hornea aparte
            ob.location = (len(objs) * 2.0, 0, 0)
        objs.append(ob)
    # UV compartidas: una sola textura por arma
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        while o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="UVMap")
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.005, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = False
    sc.render.bake.margin = 2
    sc.view_settings.view_transform = "Standard"
    for kind in ("color", "orm"):
        img = bpy.data.images.new(g.name + "_" + kind, TEX, TEX, alpha=False)
        if kind == "orm":
            img.colorspace_settings.name = "Non-Color"
        for nt, e1, e2, out, node in m_nodes.values():
            node.image = img
            nt.nodes.active = node
            nt.links.new((e1 if kind == "color" else e2).outputs[0], out.inputs[0])
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.bake(type="EMIT")
        img.filepath_raw = os.path.join(ROOT, "%s_%s.png" % (g.name, kind))
        img.file_format = "PNG"
        img.save()
    # El juego pone su propio material: el .glb solo lleva mallas y anclas
    for o in objs:
        o.data.materials.clear()
        o.location = (0, 0, 0)
    for o in g.parts["_anclas"]:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, g.name + ".glb"), export_format="GLB", use_selection=True, export_materials="NONE", export_animations=False, export_yup=True)
    print("%s: %d triángulos, %d piezas" % (g.name, tris, len(objs)))


def flash():
    """Fogonazo: estrella de frente (mitad izquierda) y lengua de fuego (mitad derecha), sobre negro."""
    import numpy as np
    n = 256
    rng = np.random.default_rng(7)
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    spikes = np.zeros_like(r)
    for k in range(9):
        a0, w, l = math.tau * k / 9 + rng.uniform(-0.2, 0.2), rng.uniform(0.10, 0.2), rng.uniform(0.6, 0.98)
        d = np.abs((a - a0 + math.pi) % math.tau - math.pi)
        spikes = np.maximum(spikes, np.clip(1 - d / (w * np.clip(1.15 - r / l, 0.02, 1)), 0, 1) * np.clip(1 - r / l, 0, 1) ** 0.7)
    star = np.clip(spikes * 1.1 + np.clip(1 - r / 0.42, 0, 1) ** 1.3 * 1.5, 0, 1.6)
    u = (x + 1) / 2      # 0 en la boca, 1 en la punta
    width = 0.75 * np.sin(np.clip(u * 1.15 + 0.12, 0, 1) * math.pi) ** 0.8 * (1 - 0.45 * u) + 0.02
    tongue = np.clip(1 - np.abs(y + 0.08 * np.sin(u * 14)) / width, 0, 1) * np.clip(1.05 - u, 0, 1) ** 0.8 * 1.5
    v = np.concatenate([star, tongue], axis=1)
    rgb = np.stack([np.clip(v * 1.5, 0, 1), np.clip(v * 1.15 - 0.12, 0, 1), np.clip(v * 0.95 - 0.42, 0, 1)], axis=-1)
    px = np.concatenate([rgb, np.ones((n, 2 * n, 1))], axis=-1)[::-1].astype(np.float32)
    img = bpy.data.images.new("fogonazo", 2 * n, n, alpha=False)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(ROOT, "fogonazo.png")
    img.file_format = "PNG"
    img.save()


if __name__ == "__main__":
    os.makedirs(ROOT, exist_ok=True)
    flash()
    for name in sys.argv[1:] or ["ak47", "m16"]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        _mats.clear()
        m_nodes.clear()
        finish({"ak47": ak47, "m16": m16}[name]())
