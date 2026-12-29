"""Rotor del helicóptero (se repite sin corte), impacto de una caja y botiquín.

    python3 tools/gen_supply_sounds.py

Todo sintetizado, salvo la madera de la caja, que parte de tablon_roto*.wav (dominio público, ya en el juego).
"""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = "assets/sounds"
rng = np.random.default_rng(9)


def load(name):
    _, x = wavfile.read(f"{OUT}/{name}.wav")
    x = x.astype(np.float32) / 32768
    return x if x.ndim == 1 else x.mean(axis=1)


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=RATE, output="sos"), x)


def slow(x, k):
    return np.interp(np.linspace(0, len(x) - 1, int(len(x) * k)), np.arange(len(x)), x)


def mix(*parts):
    out = np.zeros(max(int(at * RATE) + len(x) for at, x in parts))
    for at, x in parts:
        out[int(at * RATE):int(at * RATE) + len(x)] += x
    return out


def save(name, x, level, fade=True):
    if fade:
        x[-500:] *= np.linspace(1, 0, 500)
    x = np.tanh(x * 1.4)
    x *= level / np.abs(x).max()
    wavfile.write(f"{OUT}/{name}.wav", RATE, (x * 32767).astype(np.int16))
    print(name, round(len(x) / RATE, 2), "s")


# Rotor: 16 golpes de pala en vueltas enteras; el ruido se genera en círculo para que el bucle no salte.
beat = int(RATE / 13.5)
n = beat * 16
t = np.arange(n)
u = (t % beat) / beat
noise = np.tile(rng.normal(size=n), 3)
air = band(noise, 140, 900)[n:2 * n]
hiss = band(noise, 1500, 4200)[n:2 * n]
chop = np.exp(-u * 7) * (1 - np.exp(-u * 60))
accent = 1 + 0.18 * np.sin(2 * np.pi * (t // beat) / 4)
thump = np.sin(2 * np.pi * 52 * u * beat / RATE) * np.exp(-u * 5)
k = [round(f * n / RATE) for f in (196, 392, 611)]
whine = sum(np.sin(2 * np.pi * f * t / n) / (i + 2) for i, f in enumerate(k))
save("helicoptero", accent * (0.95 * thump + 1.5 * air / np.abs(air).max() * chop) + 0.18 * hiss / np.abs(hiss).max() * (0.4 + chop) + 0.05 * whine, 0.75, False)

# Caja contra el suelo: peso grave, madera que cruje y tierra que cae.
m = np.arange(int(RATE * 0.8)) / RATE
low = 1.5 * np.sin(2 * np.pi * (58 * m - 26 * m * m)) * np.exp(-m * 7)
dirt = band(rng.normal(size=int(RATE * 0.9)), 300, 2600) * np.exp(-np.arange(int(RATE * 0.9)) / RATE * 5) * 0.5
save("caja_impacto", mix((0, low), (0, slow(load("tablon_roto1"), 1.6)), (0.05, slow(load("tablon_golpe2"), 1.8)), (0.06, dirt)), 0.95)

# Botiquín: cierre, clic del inyector y gas que sale.
c = np.arange(int(RATE * 0.05)) / RATE
click = np.sin(2 * np.pi * 2300 * c) * np.exp(-c * 110) + band(rng.normal(size=len(c)), 1800, 6000) * np.exp(-c * 140)
h = np.arange(int(RATE * 0.55)) / RATE
gas = band(rng.normal(size=len(h)), 2500, 7500) * np.minimum(h * 40, 1) * np.exp(-h * 7) * 0.7
save("botiquin", mix((0, click), (0.07, gas)), 0.6)
save("botiquin_abre", mix((0, click * 0.6), (0.09, click)), 0.5)
