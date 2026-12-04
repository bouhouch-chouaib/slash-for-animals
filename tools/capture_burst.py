"""Rafale de captures de la fenêtre de jeu de Studio pendant une cinématique.

Les appels d'outils successifs ont plusieurs secondes de latence : impossible de capturer un
moment précis d'une cinématique avec eux. Ce script, lancé en arrière-plan AVANT de déclencher
le lancer, attend l'apparition des bandes cinéma, puis capture l'écran à intervalle fixe et
range les images en planches horodatées (secondes depuis les bandes).

usage : python tools/capture_burst.py <préfixe de sortie> <durée s> <intervalle s> [attente max s]

Le cadrage (VIEW, VISIBLE) correspond à la disposition de l'écran de Chouaib : fenêtre Studio
en plein écran 1920x1080, vue de jeu à gauche. À ajuster si la disposition change.
"""
import sys, time
from PIL import ImageGrab, Image, ImageDraw
prefix, duration, every = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
max_wait = float(sys.argv[4]) if len(sys.argv) > 4 else 40
VIEW = (0, 196 / 819, 1210 / 1456, 600 / 819)  # vue de jeu, en parts de l'écran
VISIBLE = 0.78  # part gauche de la vue qui n'est cachée par aucune autre fenêtre


def view():
    im = ImageGrab.grab()
    w, h = im.size
    v = im.crop((int(VIEW[0] * w), int(VIEW[1] * h), int(VIEW[2] * w), int(VIEW[3] * h)))
    return v.crop((0, 0, int(v.size[0] * VISIBLE), v.size[1]))
def dark(p):
    return p[0] < 45 and p[1] < 45 and p[2] < 70
start = time.time()
while time.time() - start < max_wait:
    v = view()
    w, h = v.size
    if dark(v.getpixel((int(w * 0.45), int(h * 0.975)))) and dark(v.getpixel((int(w * 0.6), int(h * 0.03)))):
        break
    time.sleep(0.03)
t0 = time.time()
frames = []
while time.time() - t0 < duration:
    t = time.time() - t0
    frames.append((t, view().resize((416, 178))))
    rest = every - ((time.time() - t0) - t)
    if rest > 0:
        time.sleep(rest)
cols, rows = 3, 5
per = cols * rows
for s in range(0, len(frames), per):
    sheet = Image.new("RGB", (cols * 420, rows * 182), (30, 30, 30))
    d = ImageDraw.Draw(sheet)
    for i, (t, f) in enumerate(frames[s:s + per]):
        x, y = (i % cols) * 420, (i // cols) * 182
        sheet.paste(f, (x + 2, y + 2))
        d.rectangle((x + 2, y + 2, x + 62, y + 16), fill=(0, 0, 0))
        d.text((x + 5, y + 3), "+%.2f" % t, fill=(255, 255, 0))
    sheet.save("%s_%d.jpg" % (prefix, s // per + 1), quality=80)
print("frames", len(frames), "waited %.1f" % (t0 - start))
