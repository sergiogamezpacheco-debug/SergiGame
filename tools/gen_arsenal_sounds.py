"""Sonidos de las diez armas de la v0.56.0 y de la KRISS Vector, recortados de grabaciones reales de dominio público (CC0).

    python3 tools/gen_arsenal_sounds.py <carpeta con las grabaciones> [vector...]      (necesita ffmpeg y numpy)

  - Disparos: "The Free Firearm Sound Library" (CC0): Carl Gustav M45, PPSh, AR-15, Savage 10, Nova, Charles Daly,
    Model 12, Walther PPQ y 1911. https://opengameart.org/content/the-free-firearm-sound-library
  - Recargas: las mismas grabaciones que los fusiles, la pistola y la escopeta, con otro tono y otro corte.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_rifle_sounds import RATE, cut, onset, read, save, shot, silenced


def first(a):
    """Segundo del primer disparo de la toma."""
    n = RATE // 100
    env = np.abs(a[:len(a) // n * n]).reshape(-1, n).max(1)
    return float(np.argmax(env > 0.5 * env.max())) / 100 + 0.01


def pitch(s, k):
    """Más agudo (k > 1) o más grave (k < 1), acortando o alargando."""
    return np.interp(np.arange(0, len(s) - 1, k), np.arange(len(s)), s)


# arma: toma, tono, duración, refuerzo grave, pegada, volumen, volumen con silenciador (0 = no admite)
SHOTS = {
    "usc": ("G_31P.wav", 0.94, 0.34, 0.55, 1.8, 0.74, 0.66),
    "mp7": ("P_30P.wav", 1.16, 0.24, 0.22, 1.7, 0.66, 0.60),
    "vector": ("A_34P.wav", 1.12, 0.20, 0.45, 2.0, 0.66, 0.58),      # seca y corta: a 16 por segundo se pisan unas a otras
    "hk416": ("D_24P.wav", 0.97, 0.36, 0.55, 2.0, 0.78, 0.70),
    "scar": ("T_27P.wav", 0.93, 0.50, 1.10, 2.3, 0.94, 0.80),
    "ksg": ("O_21P.wav", 1.00, 0.62, 1.20, 2.2, 0.93, 0),
    "kral": ("H_21P.wav", 0.94, 0.70, 1.40, 2.3, 0.96, 0),
    "m4": ("O_17P.wav", 1.08, 0.50, 1.00, 2.1, 0.90, 0),
    "recortada": ("K_22P.wav", 0.86, 0.85, 1.80, 2.7, 1.00, 0),
    "echelon": ("X_39P.wav", 1.00, 0.34, 0.50, 1.8, 0.76, 0.62),
    "staccato": ("A_42P.wav", 1.12, 0.32, 0.45, 1.9, 0.78, 0.62),
}

if __name__ == "__main__":
    src = sys.argv[1]
    only = sys.argv[2:]                # nombres de armas, para no rehacerlas todas
    for name, (take, k, length, bass, drive, peak, quiet) in SHOTS.items():
        if only and name not in only:
            continue
        a = pitch(read(src, take), k)
        s = shot(a, first(a), length, bass, drive)
        save(name + "_shot", s, peak)
        if quiet:
            save(name + "_shot_sil", silenced(s, 0.18 if name in ["mp7", "vector"] else 0.22), quiet)
    r, b = read(src, "assaultriflereload1_0.wav"), read(src, "gunreload1.wav")
    # Subfusiles: cargador y cierre más ligeros
    save("subfusil_mag_out", pitch(cut(r, onset(r, 0.27), 0.22), 1.22), 0.5)
    save("subfusil_mag_in", pitch(cut(r, onset(r, 1.04), 0.30), 1.22), 0.6)
    bolt = np.zeros(int(0.5 * RATE))
    for at, start, length, gain in ((0.0, 0.12, 0.18, 1.0), (0.2, 1.22, 0.28, 0.9)):
        c = cut(b, start, length) * gain
        bolt[int(at * RATE):int(at * RATE) + len(c)] += c
    save("subfusil_bolt", pitch(bolt, 1.25), 0.6)
    # Vector: cargador de pistola, hueco de polímero y palanca que va y vuelve
    save("vector_mag_out", pitch(cut(r, onset(r, 0.27), 0.20), 1.42), 0.5)
    tap = pitch(cut(r, onset(r, 1.04), 0.26), 1.36)
    tap[int(0.045 * RATE):] += 0.45 * tap[:-int(0.045 * RATE)]
    save("vector_mag_in", tap, 0.6)
    pull = np.zeros(int(0.42 * RATE))
    for at, start, length, k, gain in ((0.0, 0.12, 0.16, 1.45, 0.8), (0.15, 1.22, 0.26, 1.38, 1.0)):
        c = pitch(cut(b, start, length), k) * gain
        pull[int(at * RATE):int(at * RATE) + len(c)] += c
    save("vector_bolt", pull, 0.6)
    if only:
        sys.exit()
    save("batalla_mag_out", pitch(cut(r, onset(r, 0.27), 0.22), 0.86), 0.6)
    save("batalla_mag_in", pitch(cut(r, onset(r, 1.04), 0.30), 0.86), 0.7)
    save("batalla_bolt", pitch(bolt, 0.88), 0.7)
    # Recortada: abrir la báscula, meter los dos cartuchos y cerrar de golpe
    rack, shells = read(src, "Rack.mp3"), read(src, "Subsequent Shells.mp3")
    save("recortada_open", pitch(cut(r, onset(r, 0.27), 0.22), 0.72), 0.65)
    one = cut(shells, 0.64, 0.30, 0.4)
    two = np.zeros(int(0.42 * RATE))
    two[:len(one)] += one
    second = pitch(one, 1.06)
    two[int(0.10 * RATE):int(0.10 * RATE) + len(second)] += second
    save("recortada_shells", two, 0.6)
    save("recortada_close", pitch(cut(rack, 0.59, 0.30, 0.4), 0.80), 0.8)
