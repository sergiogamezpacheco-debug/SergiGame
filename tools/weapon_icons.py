"""Convierte los perfiles de tools/weapon_icons.gd en siluetas blancas con contorno para el HUD (assets/ui/weapons)."""
import glob, os, sys
import numpy as np
from PIL import Image, ImageFilter

src = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.local/share/godot/app_userdata/*/weapon_icons")
out = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "weapons")
os.makedirs(out, exist_ok=True)
for f in sorted(glob.glob(os.path.join(src, "*.png"))):
    im = Image.open(f).convert("RGBA")
    a = im.getchannel("A").point(lambda v: 255 if v > 100 else 0)
    box = a.getbbox()
    if not box:
        print("VACÍA", f)
        continue
    pad = 12
    box = (box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad)
    a, rgb = a.crop(box), im.convert("RGB").crop(box)
    solid = np.asarray(a) / 255.0
    inner = np.asarray(a.filter(ImageFilter.MinFilter(9))) / 255.0
    # Detalle de dentro: los bordes entre piezas quedan más oscuros que el relleno.
    g = rgb.convert("L").filter(ImageFilter.GaussianBlur(2))
    edges = np.clip(np.asarray(g.filter(ImageFilter.FIND_EDGES), float) / 40.0, 0, 1)
    alpha = np.where(inner > 0, 0.78 - 0.5 * edges, solid)
    px = np.full(solid.shape + (4,), 255, np.uint8)
    px[..., 3] = (alpha * 255).astype(np.uint8)
    pic = Image.fromarray(px, "RGBA")
    k = min(256 / pic.width, 96 / pic.height)
    pic.resize((round(pic.width * k), round(pic.height * k)), Image.LANCZOS).save(os.path.join(out, os.path.basename(f)), optimize=True)
