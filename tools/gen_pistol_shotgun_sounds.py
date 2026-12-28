"""Sonidos de la pistola pesada y la escopeta, recortados de grabaciones reales de dominio público (CC0).

    python3 tools/gen_pistol_shotgun_sounds.py <carpeta con las grabaciones>      (necesita ffmpeg y numpy)

  - Disparos: "The Free Firearm Sound Library" (CC0), 1911/A_34P.wav y Mossberg/N_26P.wav.
    https://opengameart.org/content/the-free-firearm-sound-library
  - Corredera y cartuchos: "Shotgun reload sound effects" (CC0), Rack.mp3 y Subsequent Shells.mp3.
    https://opengameart.org/content/shotgun-reload-sound-effects
  - Cargador de la pistola: "Gun reload sounds" (CC0), clipload1.wav, clipload2.wav y gunreload1.wav.
    https://opengameart.org/content/gun-reload-sounds
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_rifle_sounds import cut, onset, read, save, shot

if __name__ == "__main__":
    src = sys.argv[1]
    save("pistola_shot", shot(read(src, "A_34P.wav"), 1.55, 0.50, 1.1, 1.9), 0.9)
    save("escopeta_shot", shot(read(src, "N_26P.wav"), 0.75, 0.75, 1.5, 2.3), 0.97)
    save("escopeta_pump", cut(read(src, "Rack.mp3"), 0.59, 0.50, 0.25), 0.75)
    save("escopeta_shell", cut(read(src, "Subsequent Shells.mp3"), 0.64, 0.36, 0.3), 0.6)
    save("pistola_mag_out", cut(read(src, "clipload2.wav"), 0.0, 0.2, 0.3), 0.55)
    save("pistola_mag_in", cut(read(src, "clipload1.wav"), 0.0, 0.25, 0.3), 0.65)
    b = read(src, "gunreload1.wav")
    save("pistola_slide", cut(b, 1.22, 0.24), 0.7)
