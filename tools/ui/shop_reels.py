"""Petite machine à sous des cartes du Blade Shop (doc 04 §2, SlotReels) : la machine de la capture en miniature.

blender -b --python tools/ui/shop_reels.py -- <dossier>   -> reel_shopcase.png, reel_shopbezel.png (rendus bruts)
python tools/ui/shop_reels.py <dossier>                    -> shop_reels.png (atlas) et ses rectangles

Mesures : 1 = 100 px de la maquette, comme reel_machine.py. Elles vont avec Theme.ShopReels.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "vfx"))
PPU = 300  # pixels rendus par unité : 3 par pixel de la maquette
CASE = (2.72, 0.84)  # boîtier, centré sur 0
BAY = (2.46, 0.6, -0.04)  # logement des rouleaux : largeur, hauteur, centre
TAB = (1.62, 0.36, 0.47)  # écran de la chance, à cheval sur le haut
FRAME = (2.86, 1.4, 0.21)  # image : largeur, hauteur, centre
BEZEL = (0.5, 0.6)  # cadre d'or d'un rouleau, étiré en neuf morceaux


def render():
    import bpy
    from mathutils import Vector

    import reel_machine as rm

    rm.PPU = PPU

    def materials():
        m = rm.palette()
        m["ink"] = rm.material("Laque", "#4658C0", 0.28, 0.0, 1.0, ("#1B2156", -0.45, 0.45))
        m["tab"] = rm.material("Laque2", "#5468D6", 0.28, 0.0, 1.0, ("#28307A", 0.28, 0.66))
        m["deep"] = rm.material("Fond", "#0B0E26", 1.0)
        node = next(n for n in m["deep"].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        node.inputs["Specular IOR Level"].default_value = 0  # mat : un reflet le rendrait gris
        return m

    scene = rm.reset()
    m = materials()
    w, h = CASE
    rm.plate("Corps", [rm.outline(w, h, 0.2)], 0.3, m["ink"], bevel=0.06)
    rm.tube("Filet", rm.outline(w - 0.1, h - 0.1, 0.16), 0.028, m["gold"], y=-0.2)
    rm.plate("Logement", [rm.outline(BAY[0], BAY[1], 0.12, cz=BAY[2])], 0.04, m["deep"], y=-0.2, bevel=0.015)

    for side in (-1, 1):
        def tri(scale, dz):
            raw = [(-0.27, 0), (0.07 * side, 0.46), (0.27, 0)]
            pts = []
            for i, corner in enumerate(raw):
                a, b, p = Vector(raw[i - 1]), Vector(raw[(i + 1) % 3]), Vector(corner)
                p1, p2 = p.lerp(a, 0.27), p.lerp(b, 0.27)
                for k in range(9):
                    t = k / 8
                    q = p1 * (1 - t) ** 2 + p * 2 * t * (1 - t) + p2 * t * t
                    pts.append((side * 1.05 + q.x * scale, 0.37 + dz + q.y * scale))
            return pts[::-1]

        rm.plate("Oreille", [tri(1.0, 0)], 0.2, m["orange"], y=0.1, bevel=0.06)
        rm.plate("Dedans", [tri(0.56, 0.07)], 0.05, m["pink"], y=-0.04, bevel=0.03)

    tw, th, tz = TAB
    rm.plate("Ecran", [rm.outline(tw, th, 0.17, cz=tz)], 0.3, m["tab"], y=-0.14, bevel=0.05)
    rm.tube("FiletEcran", rm.outline(tw - 0.06, th - 0.06, 0.15, cz=tz), 0.024, m["gold"], y=-0.32)
    rm.shoot(scene, "shopcase", 0, FRAME[2], FRAME[0], FRAME[1])

    scene = rm.reset()
    m = materials()
    w, h = BEZEL
    rm.tube("Jonc", rm.outline(w - 0.055, h - 0.055, 0.085), 0.0275, m["gold"])
    rm.shoot(scene, "shopbezel", 0, 0, w, h)


def atlas(folder):
    from PIL import Image

    sys.argv = [sys.argv[0], folder]
    source = open(os.path.join(HERE, "..", "vfx", "reel_atlas.py"), encoding="utf-8").read()
    tools = {}
    exec(source[: source.index("\ndef glass(")], tools)  # inked() et bleed(), sans lancer l'autre atlas
    case = tools["inked"](tools["load"]("shopcase"), 10)
    bezel = tools["load"]("shopbezel")
    sheet = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
    sheet.paste(case, (0, 0))
    sheet.paste(bezel, (case.width + 2, 0))
    tools["bleed"](sheet).save(os.path.join(folder, "shop_reels.png"))
    print("Case", (0, 0, *case.size), "Bezel", (case.width + 2, 0, *bezel.size))


if "--" in sys.argv:
    render()
else:
    atlas(sys.argv[1])
