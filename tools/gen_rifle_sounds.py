"""Sonidos del AK-47 y el M16, recortados de grabaciones reales de dominio público (CC0).

    python3 tools/gen_rifle_sounds.py <carpeta con las grabaciones>      (necesita ffmpeg y numpy)

  - Disparos: "The Free Firearm Sound Library" (CC0), AK-47/C_28P.wav y AR-15/D_32P.wav.
    https://opengameart.org/content/the-free-firearm-sound-library
  - Recarga: "Gun reload sounds" (CC0), assaultriflereload1_0.wav y gunreload1.wav.
    https://opengameart.org/content/gun-reload-sounds

Quedan en assets/sounds/, en mono y cortos: a 12 disparos por segundo suenan pocas voces a la vez.
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")


def read(folder, name):
    path = next(os.path.join(d, name) for d, _, files in os.walk(folder) if name in files)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def cut(a, start, length, fade=0.4):
    """Trozo con entrada limpia y final apagado. fade: parte final que se va apagando."""
    s = a[int(start * RATE):int((start + length) * RATE)].copy()
    n = int(len(s) * fade)
    s[-n:] *= np.linspace(1, 0, n) ** 2
    s[:44] *= np.linspace(0, 1, 44)
    return s


def onset(a, near):
    """Momento exacto del golpe más cercano a `near` (s)."""
    i0 = int((near - 0.06) * RATE)
    w = np.abs(a[i0:i0 + int(0.16 * RATE)])
    return (i0 + int(np.argmax(w > 0.3 * w.max()))) / RATE - 0.002


def low(s, freq):
    """Paso bajo sencillo, para reforzar el golpe grave."""
    f = np.fft.rfftfreq(len(s), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(s) / (1 + (f / freq) ** 4), len(s))


def save(name, s, peak):
    s = s / np.abs(s).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(s, -1, 1) * 32767).astype("<i2").tobytes())
    print("%-14s %.2f s" % (name, len(s) / RATE))


def shot(a, near, length, bass, drive):
    s = cut(a, onset(a, near), length, 0.7)
    s /= np.abs(s).max()
    t = np.arange(len(s)) / RATE
    thump = np.sin(2 * np.pi * (52 * t + 60 * (1 - np.exp(-t * 28)) / 28)) * np.exp(-t * 17)
    return np.tanh((s + low(s, 180) * bass) * drive) + thump * bass * 0.5


def silenced(s, length):
    """El mismo disparo con silenciador: sin el estampido agudo, corto y con un soplido de gas."""
    s = s[:int(length * RATE)] / np.abs(s).max()
    t = np.arange(len(s)) / RATE
    air = np.random.default_rng(3).standard_normal(len(s))
    air = (low(air, 5200) - low(air, 900)) * np.exp(-t * 34) * np.minimum(t / 0.004, 1)
    return (low(s, 620) * np.exp(-t * 9) + 0.30 * air) * np.linspace(1, 0, len(s)) ** 0.7


if __name__ == "__main__":
    src = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    ak, m16 = shot(read(src, "C_28P.wav"), 0.61, 0.42, 0.9, 2.2), shot(read(src, "D_32P.wav"), 0.70, 0.34, 0.35, 1.8)
    save("ak47_shot", ak, 0.9)
    save("m16_shot", m16, 0.72)
    save("ak47_shot_sil", silenced(ak, 0.24), 0.8)
    save("m16_shot_sil", silenced(m16, 0.20), 0.7)
    r = read(src, "assaultriflereload1_0.wav")
    save("rifle_mag_out", cut(r, onset(r, 0.27), 0.22), 0.55)
    save("rifle_mag_in", cut(r, onset(r, 1.04), 0.30), 0.65)
    b = read(src, "gunreload1.wav")
    # Montar el arma: cierre atrás y, dos décimas después, cierre adelante.
    bolt = np.zeros(int(0.5 * RATE))
    for at, start, length, gain in ((0.0, 0.12, 0.18, 1.0), (0.2, 1.22, 0.28, 0.9)):
        c = cut(b, start, length) * gain
        bolt[int(at * RATE):int(at * RATE) + len(c)] += c
    save("rifle_bolt", bolt, 0.65)
