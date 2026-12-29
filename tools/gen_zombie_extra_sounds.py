"""Patadas a las puertas, puerta que salta y arañazos de los que trepan. Parte de las grabaciones de madera que ya usa
el juego (tablon_*.wav, dominio público), más graves y con el peso del golpe por debajo.

    python3 tools/gen_zombie_extra_sounds.py
"""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = "assets/sounds"
rng = np.random.default_rng(4)


def load(name):
    rate, x = wavfile.read(f"{OUT}/{name}.wav")
    x = x.astype(np.float32) / 32768
    return x if x.ndim == 1 else x.mean(axis=1)


def slow(x, k):
    n = int(len(x) * k)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def mix(*parts):
    out = np.zeros(max(int(at * RATE) + len(x) for at, x in parts))
    for at, x in parts:
        out[int(at * RATE):int(at * RATE) + len(x)] += x
    return out


def thump(f, t, level):
    n = np.arange(int(RATE * t)) / RATE
    return level * np.sin(2 * np.pi * f * (n - 0.35 * n * n)) * np.exp(-n * 13)


def save(name, x, level=0.8):
    x = np.tanh(x * 1.6)
    x[-400:] *= np.linspace(1, 0, 400)
    x *= level / np.abs(x).max()
    wavfile.write(f"{OUT}/{name}.wav", RATE, (x * 32767).astype(np.int16))
    print(name, round(len(x) / RATE, 2), "s")


for i, k in ((1, 1.7), (2, 1.45)):
    save(f"patada_puerta{i}", mix((0, slow(load(f"tablon_golpe{i}"), k)), (0, thump(62, 0.4, 1.0))), 0.85)
save("puerta_rota", mix((0, slow(load("tablon_roto1"), 1.5)), (0.03, slow(load("tablon_roto2"), 1.25)), (0, thump(48, 0.6, 1.3)),
    (0.35, slow(load("tablon_golpe3"), 1.9) * 0.6)), 0.95)
for i in (1, 2):
    n = int(RATE * 0.3)
    x = sosfilt(butter(2, [900, 5200], "band", fs=RATE, output="sos"), rng.normal(size=n))
    grain = np.abs(np.interp(np.linspace(0, 1, n), np.linspace(0, 1, 38), rng.random(38))) ** 2
    env = np.sin(np.linspace(0, np.pi, n)) ** 0.6
    save(f"trepar{i}", mix((0, x * grain * env), (0.02, slow(load(f"tablon_golpe{i}"), 1.2) * 0.35)), 0.6)
