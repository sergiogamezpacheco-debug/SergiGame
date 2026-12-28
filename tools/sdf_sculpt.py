"""Escultura por campos de distancia para modelos orgánicos (la usa gen_zombies.py).

    pip install numpy scipy pillow scikit-image fast-simplification bpy

Una pieza (Part) es una lista de volúmenes que se funden entre sí. De ella sale una malla cerrada con pocas caras,
y su textura se pinta preguntando al propio campo qué material hay en cada punto, así que los detalles (ojos,
costuras, sangre, cuadros de la camisa) no dependen del número de triángulos.
"""
import numpy as np
from scipy.ndimage import map_coordinates

RNG = np.random.default_rng(7)
_LAT = RNG.random((32, 32, 32)).astype(np.float32)


def noise(p, cell, seed=0):
    """Ruido suave 0..1 con celdas de `cell` metros."""
    q = (np.asarray(p) / cell + np.array([3.1, 7.7, 5.3]) * (seed + 1)).T
    f = np.floor(q)
    t = q - f
    return map_coordinates(_LAT, f + t * t * (3 - 2 * t), order=1, mode="grid-wrap")


def fbm(p, cell, seed=0, octaves=3):
    out, amp, tot = 0.0, 1.0, 0.0
    for i in range(octaves):
        out = out + noise(p, cell / 2 ** i, seed + i * 11) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


def rot(rx=0.0, ry=0.0, rz=0.0):
    """Matriz de giro en grados (X, luego Y, luego Z)."""
    rx, ry, rz = np.radians([rx, ry, rz])
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    return np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])


# --------------------------------------------------------------------- volúmenes: devuelven f(P) -> distancia

def cone(a, b, ra, rb, squash=(1, 1, 1)):
    """Cápsula de `a` a `b` con radio distinto en cada punta. squash aplasta en x, y, z."""
    s = np.asarray(squash, float)
    a, b = np.asarray(a, float), np.asarray(b, float)
    mid = (a + b) / 2

    def f(p):
        q = (p - mid) / s
        aa, bb = (a - mid) / s, (b - mid) / s
        ab = bb - aa
        t = np.clip(((q - aa) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        return (np.linalg.norm(q - aa - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)) * s.min()
    lo = np.minimum(a, b) - max(ra, rb) * s
    hi = np.maximum(a, b) + max(ra, rb) * s
    return f, lo, hi


def ball(c, r, turn=None):
    c = np.asarray(c, float)
    r = np.broadcast_to(np.asarray(r, float), 3)
    m = np.eye(3) if turn is None else turn

    def f(p):
        q = (p - c) @ m
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))
    e = np.abs(m) @ r
    return f, c - e, c + e


def box(c, size, r=0.01, turn=None):
    """Caja de aristas redondeadas (size = medidas totales)."""
    c = np.asarray(c, float)
    h = np.asarray(size, float) / 2
    r = min(r, h.min() * 0.98)
    m = np.eye(3) if turn is None else turn

    def f(p):
        q = np.abs((p - c) @ m) - (h - r)
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - r
    e = np.abs(m) @ h
    return f, c - e, c + e


def ring(c, big, small, turn=None, squash=(1, 1)):
    """Aro tumbado en el plano XZ."""
    c = np.asarray(c, float)
    m = np.eye(3) if turn is None else turn

    def f(p):
        q = (p - c) @ m
        l = np.hypot(q[:, 0] / squash[0], q[:, 2] / squash[1]) - big
        return np.hypot(l * min(squash), q[:, 1]) - small
    e = np.abs(m) @ np.array([(big + small) * squash[0], small, (big + small) * squash[1]])
    return f, c - e, c + e


def disc(c, r, h, edge=0.006, turn=None, r2=None):
    """Cilindro a lo largo de Y (r abajo, r2 arriba) con el canto redondeado."""
    c = np.asarray(c, float)
    m = np.eye(3) if turn is None else turn
    r2 = r if r2 is None else r2

    def f(p):
        q = (p - c) @ m
        t = np.clip(q[:, 1] / h + 0.5, 0, 1)
        dx = np.hypot(q[:, 0], q[:, 2]) - (r + (r2 - r) * t) + edge
        dy = np.abs(q[:, 1]) - h / 2 + edge
        return np.minimum(np.maximum(dx, dy), 0) + np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) - edge
    e = np.abs(m) @ np.array([max(r, r2), h / 2, max(r, r2)])
    return f, c - e, c + e


def shell(vol, t):
    """Solo la piel del volumen, de grosor t."""
    f, lo, hi = vol
    return (lambda p: np.abs(f(p)) - t / 2), lo - t, hi + t


def clipped(vol, *planes):
    """Recorta por planos (punto, normal hacia lo que se quita)."""
    f, lo, hi = vol

    def g(p):
        d = f(p)
        for o, n in planes:
            n = np.asarray(n, float) / np.linalg.norm(n)
            d = np.maximum(d, (p - np.asarray(o, float)) @ n)
        return d
    return g, lo, hi


# --------------------------------------------------------------------- piezas

class Part:
    """Una pieza del cuerpo. `joint` es su articulación; las medidas van en el espacio del cuerpo entero."""

    def __init__(self, name, joint, tris, parent="", step=0.006):
        self.name, self.joint, self.tris, self.parent, self.step = name, np.asarray(joint, float), tris, parent, step
        self.ops = []
        self.bump = None        # f(P, mats) -> metros que sobresale (pliegues, tela arrugada)
        self.density = 1.0      # detalle de textura respecto al resto

    def add(self, vol, mat, k=0.02):
        self.ops.append(("+", vol, mat, k))
        return self

    def cut(self, vol, mat=None, k=0.008):
        self.ops.append(("-", vol, mat, k))
        return self

    def band(self, vol, mat, t=0.006):
        """Correa, cinta o parche: dentro del volumen `vol`, la superficie que ya hay sobresale t metros."""
        self.ops.append(("^", vol, mat, t))
        return self

    def field(self, p, mats=False):
        n = len(p)
        d = np.full(n, 1e3)
        near = np.full(n, 1e3)
        m = np.zeros(n, int)
        names = []
        for i, (op, (f, lo, hi), mat, k) in enumerate(self.ops):
            names.append(mat)
            v = f(p)
            if op == "+":
                if mats:
                    m = np.where(v < near, i, m)
                    near = np.minimum(near, v)
                h = np.clip(0.5 + 0.5 * (d - v) / k, 0, 1)
                d = d * (1 - h) + v * h - k * h * (1 - h)
            elif op == "^":
                inside = np.clip(-v / 0.004 + 0.5, 0, 1)
                if mats:
                    m = np.where((v < 0) & (np.abs(near) < 0.03), i, m)
                d = d - k * inside
                near = near - k * inside
            else:
                if mats and mat is not None:
                    m = np.where(-v > near - 0.0015, i, m)
                near = np.maximum(near, -v)
                h = np.clip(0.5 - 0.5 * (d + v) / k, 0, 1)
                d = d * (1 - h) - v * h + k * h * (1 - h)
        if mats:
            return d, m, names
        if self.bump is not None:
            band = np.abs(d) < 0.05
            if band.any():
                q = p[band]
                _, mm, nn = self.field(q, True)
                d[band] -= self.bump(q, np.array(nn, dtype=object)[mm])
        return d

    def mesh(self):
        from skimage.measure import marching_cubes
        import fast_simplification
        lo = np.min([o[1][1] for o in self.ops if o[0] == "+"], axis=0) - 0.03
        hi = np.max([o[1][2] for o in self.ops if o[0] == "+"], axis=0) + 0.03
        axes = [np.arange(a, b, self.step) for a, b in zip(lo, hi)]
        shape = tuple(len(a) for a in axes)
        vol = np.empty(shape, np.float32)
        yz = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
        for i in range(0, shape[0], 12):
            xs = axes[0][i:i + 12]
            p = np.concatenate([np.column_stack([np.full(len(yz), x), yz]) for x in xs])
            vol[i:i + 12] = self.field(p).reshape(len(xs), shape[1], shape[2])
        v, f, _, _ = marching_cubes(vol, 0.0, spacing=(self.step,) * 3)
        v += lo
        f = self._biggest(v, f)
        used, f = np.unique(f, return_inverse=True)
        v, f = v[used], f.reshape(-1, 3)
        if len(f) > self.tris:
            for agg in (4, 6, 8, 10):
                if len(f) > self.tris * 1.6 or agg == 4:
                    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=self.tris, agg=agg)
        n = self.normal(v)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        flip = (fn * n[f].sum(1)).sum(1).sum() < 0
        return v.astype(float), (f[:, ::-1] if flip else f), n

    @staticmethod
    def _biggest(v, f):
        """Quita migas sueltas de menos del 2 % de las caras."""
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        e = np.concatenate([f[:, :2], f[:, 1:]])
        _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(v),) * 2), directed=False)
        fl = lab[f[:, 0]]
        cnt = np.bincount(fl)
        return f[cnt[fl] > len(f) * 0.02]

    def normal(self, p, h=0.003):
        g = np.empty_like(p, dtype=float)
        for a in range(3):
            o = np.zeros(3)
            o[a] = h
            g[:, a] = self.field(p + o) - self.field(p - o)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    def ao(self, p, n):
        occ = np.zeros(len(p))
        for h, w in ((0.012, 0.9), (0.03, 0.7), (0.07, 0.5)):
            occ += w * np.clip((h - self.field(p + n * h)) / h, 0, 1)
        return np.clip(1.0 - occ * 0.55, 0.25, 1.0)


# --------------------------------------------------------------------- textura y exportación

def bake(parts, paint, size, out_glb, out_png, orm_png=None, margin=0.004, scale=1.0):
    """Une las mallas en un despliegue común, pinta la textura y guarda un .glb con un nodo por pieza.

    paint(P, N, mats, part) -> (color sRGB 0..1, rugosidad, metal)
    """
    import bpy
    from PIL import Image
    bpy.ops.wm.read_factory_settings(use_empty=True)
    vs, fs, ns, owner, base, meshes = [], [], [], [], 0, []
    for i, pt in enumerate(parts):
        v, f, n = pt.mesh()
        meshes.append((v, f, n))
        k = np.sqrt(pt.density)
        vs.append((v - pt.joint) * k + [i * 5.0, 0, 0])
        fs.append(f + base)
        owner += [i] * len(f)
        base += len(v)
    v, f = np.concatenate(vs), np.concatenate(fs)
    me = bpy.data.meshes.new("todo")
    me.from_pydata(v.tolist(), [], f.tolist())
    ob = bpy.data.objects.new("todo", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=margin, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)
    order = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", order)
    assert (order.reshape(-1, 3) == f).all()
    bpy.data.objects.remove(ob)
    owner = np.array(owner)

    # rasterizar: qué triángulo y qué punto del cuerpo hay en cada téxel
    tri = np.full((size, size), -1, np.int32)
    bar = np.zeros((size, size, 3), np.float32)
    for t, q in enumerate(uv):
        px = q * [size, size]
        px[:, 1] = size - px[:, 1]
        x0, y0 = np.maximum(np.floor(px.min(0) - 1.5), 0).astype(int)
        x1, y1 = np.minimum(np.ceil(px.max(0) + 1.5), size).astype(int)
        if x1 <= x0 or y1 <= y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        (ax, ay), (bx, by), (cx, cy) = px
        det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(det) < 1e-9:
            continue
        a = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / det
        b = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / det
        c = 1 - a - b
        inside = np.minimum(np.minimum(a, b), c)
        old = tri[y0:y1, x0:x1]
        ob_ = bar[y0:y1, x0:x1]
        slack = 1.6 / max(np.sqrt(abs(det)), 1.0)
        put = (inside >= 0) | ((inside > -slack) & (old < 0))
        old[put] = t
        ob_[put] = np.stack([a, b, c], -1)[put]
    color = np.zeros((size, size, 3), np.float32)
    orm = np.zeros((size, size, 3), np.float32)
    off = 0
    for i, pt in enumerate(parts):
        mv, mf, _ = meshes[i]
        ys, xs = np.nonzero((tri >= 0) & (owner[np.maximum(tri, 0)] == i))
        t = tri[ys, xs] - off
        w = np.clip(bar[ys, xs], 0, 1)
        w /= w.sum(1, keepdims=True)
        p = (mv[mf[t]] * w[..., None]).sum(1)
        n = pt.normal(p)
        for _ in range(2):
            p = p - n * np.clip(pt.field(p), -0.01, 0.01)[:, None]
        n = pt.normal(p)
        _, m, names = pt.field(p, True)
        col, rough, metal = paint(p, n, np.array(names, dtype=object)[m], pt)
        ao = pt.ao(p, n)
        color[ys, xs] = np.clip(col, 0, 1) * (0.42 + 0.58 * ao)[:, None]
        orm[ys, xs] = np.stack([ao, rough, metal], -1)
        off += len(mf)
    # rellenar los huecos con el color más cercano (sin costuras al reducir)
    from scipy.ndimage import distance_transform_edt
    idx = distance_transform_edt(tri < 0, return_distances=False, return_indices=True)
    color, orm = color[idx[0], idx[1]], orm[idx[0], idx[1]]
    Image.fromarray((color * 255).astype(np.uint8)).save(out_png)
    if orm_png:
        Image.fromarray((orm * 255).astype(np.uint8)).resize((size // 2, size // 2)).save(orm_png)

    nodes, off = {}, 0
    for i, pt in enumerate(parts):
        mv, mf, mn = meshes[i]
        me = bpy.data.meshes.new(pt.name)
        loc = (mv - pt.joint) * scale
        # Blender usa Z hacia arriba; el exportador lo devuelve a Y arriba
        me.from_pydata(np.column_stack([loc[:, 0], -loc[:, 2], loc[:, 1]]).tolist(), [], mf.tolist())
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[off:off + len(mf)].reshape(-1))
        me.polygons.foreach_set("use_smooth", [True] * len(mf))
        me.normals_split_custom_set_from_vertices(np.column_stack([mn[:, 0], -mn[:, 2], mn[:, 1]]).tolist())
        off += len(mf)
        o = bpy.data.objects.new(pt.name, me)
        bpy.context.collection.objects.link(o)
        par = np.zeros(3)
        if pt.parent:
            o.parent = nodes[pt.parent][0]
            par = nodes[pt.parent][1]
        d = (pt.joint - par) * scale
        o.location = (d[0], -d[2], d[1])
        nodes[pt.name] = (o, pt.joint)
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_materials="NONE", export_yup=True, export_animations=False)
    return sum(len(m[1]) for m in meshes)
