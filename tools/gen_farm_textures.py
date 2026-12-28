#!/usr/bin/env python3
"""Genera assets/textures/granja.png, la textura del mapa GRANJA del modo Zombis.

Tira vertical de 12 capas de 512x512 (color + altura en alfa), igual que las de gen_textures.py.
Uso:  python3 tools/gen_farm_textures.py
"""
import numpy as np

from gen_textures import S, X, Y, light, lum, mix, noise, sheet, smooth, stones


def boards(n, seed, base, var=0.18, gap=0.035, across=False, grain_k=0.3):
    """Tablas a lo largo de Y (o de X con across)."""
    u, v = (Y, X) if across else (X, Y)
    r = np.random.default_rng(seed)
    k = np.floor(u * n).astype(int) % n
    f = u * n % 1
    tone = (1 - var / 2 + var * r.random(n))[k].astype(np.float32)
    g = noise(6, 90, seed + 1, 3) if across else noise(90, 6, seed + 1, 3)
    # testas: cada tabla se corta a una altura distinta
    cut = np.abs(((v + r.random(n)[k]) % 1) - 0.5)
    edge = smooth(0, gap, np.minimum(f, 1 - f)) * smooth(0.0015, 0.005, cut)
    h = (0.6 + 0.2 * (g - 0.5)) * edge
    col = lum(base, tone * (1 - grain_k / 2 + grain_k * g) * (0.35 + 0.65 * edge))
    return col.astype(np.float32), h.astype(np.float32), edge


def siding():
    """Tablillas horizontales pintadas de blanco, con la pintura saltada y suciedad."""
    n = 10
    f = Y * n % 1
    k = np.floor(Y * n).astype(int) % n
    tone = (0.94 + 0.1 * np.random.default_rng(5).random(n))[k]
    g = noise(8, 80, 201, 3)
    paint = lum([0.80, 0.79, 0.73], tone * (0.92 + 0.12 * g) * (0.9 + 0.18 * noise(4, 4, 202, 4)))
    wood = lum([0.47, 0.41, 0.35], 0.7 + 0.6 * noise(8, 100, 203, 3))
    peel = smooth(0.62, 0.66, noise(6, 14, 204, 5) + 0.10 * smooth(0.6, 1.0, f))
    col = mix(paint, wood, peel)
    col = mix(col, lum([0.30, 0.25, 0.18], np.ones((S, S))), 0.35 * smooth(0.5, 0.8, noise(30, 3, 205, 3)))
    shadow = smooth(0.0, 0.10, f)      # sombra de la tablilla de encima
    col = col * (0.45 + 0.55 * shadow)[..., None]
    h = shadow * (0.45 + 0.35 * f) - 0.12 * peel
    return col * light(h, 0.7)[..., None], h


def wood_floor():
    col, h, _ = boards(7, 211, [0.47, 0.31, 0.18], 0.35, 0.02)
    worn = smooth(0.5, 0.75, noise(3, 3, 212, 4))
    return mix(col, col * 0.62, worn), h


def shingles():
    nx, ny = 10, 10
    row = np.floor(Y * ny).astype(int)
    u = X * nx + 0.5 * (row % 2)
    r = np.random.default_rng(221)
    cell = r.random((ny, nx))[row % ny, np.floor(u).astype(int) % nx].astype(np.float32)
    fx, fy = u % 1, (Y * ny + (cell - 0.5) * 0.12) % 1
    e = smooth(0.0, 0.05, np.minimum(fx, 1 - fx)) * smooth(0.0, 0.14, fy)
    g = noise(60, 60, 222, 3)
    col = lum([0.29, 0.26, 0.25], (0.7 + 0.55 * cell) * (0.8 + 0.4 * g) * (0.35 + 0.65 * e))
    col = mix(col, lum([0.22, 0.25, 0.13], 0.7 + 0.5 * g), 0.75 * smooth(0.58, 0.7, noise(5, 5, 223, 5)))
    h = e * (0.4 + 0.4 * fy)
    return col * light(h, 1.0)[..., None], h


def grass():
    a, b = noise(70, 70, 231, 3), noise(110, 26, 232, 2)
    n = noise(4, 4, 233, 5)
    col = lum([0.30, 0.33, 0.13], 0.55 + 0.55 * a + 0.35 * b)
    col = mix(col, lum([0.47, 0.40, 0.20], 0.6 + 0.7 * b), smooth(0.45, 0.68, n))
    col = mix(col, lum([0.25, 0.19, 0.12], 0.7 + 0.6 * a), smooth(0.63, 0.7, noise(6, 6, 234, 4)))
    h = 0.35 + 0.5 * a
    return col * light(h, 0.7)[..., None], h


def dirt():
    n, g = noise(5, 5, 241, 5), noise(80, 80, 242, 3)
    col = lum([0.41, 0.31, 0.205], 0.65 + 0.35 * n + 0.35 * g)
    peb = smooth(0.70, 0.76, noise(48, 48, 243, 2))
    col = mix(col, lum([0.50, 0.46, 0.40], 0.7 + 0.5 * g), peb)
    h = 0.3 + 0.25 * g + 0.4 * peb
    return col * light(h, 1.0)[..., None], h


def wallpaper():
    """Yeso claro con rayas desvaídas, humedades y desconchones: se tiñe en cada habitación."""
    g, n = noise(60, 60, 251, 3), noise(4, 4, 252, 5)
    col = lum([0.80, 0.78, 0.72], 0.88 + 0.12 * n + 0.08 * g)
    stripe = smooth(0.32, 0.3, np.abs(X * 12 % 1 - 0.5))
    col = col * (1 - 0.10 * stripe)[..., None]
    col = mix(col, lum([0.42, 0.33, 0.20], np.ones((S, S))), 0.45 * smooth(0.55, 0.75, noise(5, 3, 253, 5)))
    peel = smooth(0.685, 0.70, noise(5, 5, 254, 5))
    col = mix(col, lum([0.55, 0.50, 0.44], 0.8 + 0.3 * g), peel)
    h = 0.7 + 0.05 * g - 0.3 * peel
    return col * light(h, 1.2)[..., None], h


def tiles():
    n = 8
    fx, fy = X * n % 1, Y * n % 1
    r = np.random.default_rng(261)
    c = r.random((n, n))[np.floor(Y * n).astype(int) % n, np.floor(X * n).astype(int) % n].astype(np.float32)
    e = smooth(0.0, 0.05, np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)))
    check = (np.floor(X * n) + np.floor(Y * n)) % 2
    g = noise(20, 20, 262, 4)
    col = lum([0.78, 0.79, 0.74], (0.9 + 0.12 * c) * (0.9 + 0.15 * g))
    col = mix(col, lum([0.42, 0.52, 0.50], (0.85 + 0.2 * c) * (0.9 + 0.15 * g)), check)
    crack = smooth(0.012, 0.0, np.abs(noise(4, 4, 263, 5) - 0.5)) * smooth(0.5, 0.6, noise(3, 3, 264, 2))
    col = mix(col, lum([0.22, 0.19, 0.15], np.ones((S, S))), np.clip((1 - e) + 0.7 * crack, 0, 1))
    col = mix(col, lum([0.33, 0.27, 0.18], np.ones((S, S))), 0.4 * smooth(0.5, 0.75, noise(4, 4, 265, 5)))
    h = e * 0.7 - 0.3 * crack
    return col * light(h, 0.7)[..., None], h


def metal():
    """Chapa pintada en gris claro (se tiñe) con óxido."""
    g, n = noise(50, 50, 271, 3), noise(5, 5, 272, 5)
    col = lum([0.74, 0.74, 0.74], 0.88 + 0.14 * n + 0.06 * g)
    rust = smooth(0.56, 0.64, noise(6, 6, 273, 6) + 0.05 * (g - 0.5))
    col = mix(col, lum([0.40, 0.20, 0.10], 0.6 + 0.8 * noise(40, 40, 274, 3)), rust)
    col = col * (1 - 0.15 * smooth(0.55, 0.8, noise(40, 3, 275, 3)))[..., None]
    h = 0.6 + 0.1 * g * rust - 0.12 * rust
    return col * light(h, 1.4)[..., None], h


def brick():
    nx, ny = 5, 12
    row = np.floor(Y * ny).astype(int)
    u = X * nx + 0.5 * (row % 2)
    c = np.random.default_rng(281).random((ny, nx))[row % ny, np.floor(u).astype(int) % nx].astype(np.float32)
    fx, fy = u % 1, Y * ny % 1
    e = smooth(0.015, 0.05, np.minimum(fx, 1 - fx)) * smooth(0.05, 0.14, np.minimum(fy, 1 - fy))
    g = noise(50, 50, 282, 3)
    col = lum([0.50, 0.23, 0.16], (0.65 + 0.6 * c) * (0.75 + 0.5 * g))
    col = mix(col, lum([0.50, 0.47, 0.42], 0.7 + 0.4 * g), 1 - e)
    h = e * (0.6 + 0.2 * g)
    return col * light(h, 1.0)[..., None], h


def straw():
    a, b, c = noise(8, 120, 291, 2), noise(120, 10, 292, 2), noise(60, 90, 293, 2)
    k = np.maximum(a, b * 0.95)
    col = lum([0.72, 0.56, 0.26], 0.35 + 0.75 * k + 0.25 * c)
    h = k
    return np.clip(col * light(h, 0.6)[..., None], 0, 1), h


def leaves():
    """Follaje: manchas de hojas claras sobre fondo oscuro."""
    col, h = stones(26, 26, 301, [0.30, 0.34, 0.13], (0.05, 0.07, 0.03), 0.10, 0.03, 1.1, 0.7)
    dry = smooth(0.5, 0.65, noise(9, 9, 302, 4))
    return mix(col, col * np.array([1.7, 1.05, 0.7], np.float32), dry), h


def fabric():
    w = 0.5 + 0.25 * np.sin(X * np.pi * 2 * 64) * np.sin(Y * np.pi * 2 * 64)
    n = noise(5, 5, 311, 5)
    col = lum([0.75, 0.73, 0.70], (0.75 + 0.35 * w) * (0.75 + 0.4 * n))
    col = mix(col, lum([0.30, 0.22, 0.15], np.ones((S, S))), 0.55 * smooth(0.6, 0.72, noise(4, 4, 312, 5)))
    return col, (0.4 + 0.4 * w).astype(np.float32)


if __name__ == "__main__":
    sheet("granja", [siding(), wood_floor(), shingles(), grass(), dirt(), wallpaper(), tiles(), metal(), brick(),
                     straw(), leaves(), fabric()])
