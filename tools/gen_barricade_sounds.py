"""Martillo, madera y voces de los civiles, a partir de grabaciones de dominio público (CC0) de OpenGameArt:
"100 CC0 metal and wood SFX", "35 wooden cracks/hits/destructions", "Female Hurt Grunts & Groans",
"15 vocal male strain/hurt/pain/jump sounds" y "grunts of male death and pain".

    python3 tools/gen_barricade_sounds.py <carpeta metal-wood> <carpeta wood_impact> <female.ogg> <carpeta slightscreams> <male.wav>
"""
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = "assets/sounds"


def load(path, a=0.0, b=None):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()[int(a * RATE):int(b * RATE) if b else None]


def save(name, x, level=0.75, low=60, high=9000, longest=1.2):
    on = np.where(np.abs(x) > 0.03 * np.abs(x).max())[0]
    x = x[max(on[0] - 40, 0):on[-1] + 300][:int(longest * RATE)]
    x = sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), x)
    fade = min(len(x) // 3, int(RATE * 0.06))
    x[-fade:] *= np.linspace(1, 0, fade)
    x *= level / np.abs(x).max()
    wavfile.write(f"{OUT}/{name}.wav", RATE, (x * 32767).astype(np.int16))
    print(name, round(len(x) / RATE, 2), "s")


def mixed(a, b, k):
    n = max(len(a), len(b))
    return np.pad(a, (0, n - len(a))) + np.pad(b, (0, n - len(b))) * k


def main():
    mw, wood, fem, vm, male = sys.argv[1:6]
    # Cada martillazo es el clavo de metal sobre un golpe de madera.
    for i, (w, m) in enumerate([("wood_hammer_01", "hammer_02"), ("wood_hammer_02", "hammer_03"), ("wood_hammer_01", "hammer_04")], 1):
        save(f"martillo{i}", mixed(load(f"{mw}/{w}.ogg"), load(f"{mw}/{m}.ogg"), 0.55), 0.85)
    save("tablon_coloca", load(f"{mw}/wood_close_01.ogg"), 0.7)
    save("tablon_quita", load(f"{mw}/wood_squeak_01.ogg"), 0.6)
    for i, n in enumerate(["wood_slam_01", "wood_slam_03", "wood_hit_02"], 1):
        save(f"tablon_golpe{i}", load(f"{mw}/{n}.ogg"), 0.8)
    for i, n in enumerate(["crack03", "crack07"], 1):
        save(f"tablon_roto{i}", load(f"{wood}/{n}.mp3.flac"), 0.9)
    save("civil_f_susto", load(fem, 2.0, 2.8), 0.7, 120)
    save("civil_f_dolor", load(fem, 0.35, 1.2), 0.75, 120)
    save("civil_f_muerte", load(fem, 11.3, 12.9), 0.8, 120)
    save("civil_m_susto", load(f"{vm}/slightscream-05.flac"), 0.65, 90)
    save("civil_m_dolor", load(f"{vm}/slightscream-09.flac"), 0.75, 90)
    save("civil_m_muerte", load(male, 3.8, 6.2), 0.8, 90, 9000, 2.2)


main()
