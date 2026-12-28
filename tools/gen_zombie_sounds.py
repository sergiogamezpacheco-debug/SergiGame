"""Voces de los zombis y del perro infectado a partir de grabaciones de dominio público (CC0) de OpenGameArt:
"Zombies Sound Pack" y "Dog sounds" / "Dog growl". Recorta, filtra, iguala el volumen y guarda en mono a 22 kHz.

    python3 tools/gen_zombie_sounds.py <carpeta zombies> <carpeta Dog> <dog-growl.ogg>
"""
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = "assets/sounds"


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def trim(x, floor=0.03):
    on = np.where(np.abs(x) > floor * np.abs(x).max())[0]
    return x[max(on[0] - 60, 0):on[-1] + 400]


def slow(x, k):
    """Más grave y más largo, como si la garganta fuera mayor."""
    n = int(len(x) * k)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def save(name, x, level=0.7, low=70, high=7500):
    x = sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), trim(x))
    fade = min(len(x) // 4, int(RATE * 0.05))
    x[-fade:] *= np.linspace(1, 0, fade)
    x *= level / np.abs(x).max()
    wavfile.write(f"{OUT}/{name}.wav", RATE, (x * 32767).astype(np.int16))
    print(name, round(len(x) / RATE, 2), "s")


def main():
    z, dog, growl = sys.argv[1:4]
    groups = {"zombi_gemido": [16, 17, 18, 21], "zombi_alerta": [19, 20], "zombi_ataque": [1, 8, 15], "zombi_dolor": [11, 13], "zombi_muerte": [9, 23]}
    for name, ids in groups.items():
        for i, n in enumerate(ids, 1):
            k = {"zombi_gemido": 1.15, "zombi_muerte": 1.45}.get(name, 1.05)
            save(f"{name}{i}", slow(load(f"{z}/zombie-{n}.wav"), k), 0.5 if name == "zombi_gemido" else 0.75)
    bark = trim(load(f"{dog}/Dog Bark.wav"))
    save("perro_ladrido", slow(bark[:int(RATE * 0.6)], 1.2), 0.8)
    sad = trim(load(f"{dog}/Sad Dog.wav"))
    save("perro_quejido", slow(sad[:int(RATE * 0.7)], 1.1), 0.6)
    g = trim(load(growl))
    save("perro_grunido", slow(g[:int(RATE * 0.8)], 1.2), 0.8)
    save("perro_jadeo", slow(g[:int(RATE * 0.9)], 1.5), 0.4)


main()
