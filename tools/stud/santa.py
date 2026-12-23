# Le Père Noël (doc 13 §5) : il remplace Kitsu pendant l'event, avec les MÊMES noms de pièces, pour garder tous ses
# gestes (QuestController, Config/QuestGiver). Création à nous : pilote de traîneau, lunettes sur le bonnet, moufles
# vertes, boucle en étoile, hotte rapiécée ; rien ne vient du Père Noël d'une marque (doc 03 §4 bis).
# Dans le Blender de Ropilot, après animal_kit.py, dans le MÊME espace de noms :
#   m = ns["santa"](); m.build(); print(ns["finish"]("Santa"))
# Unités du kit : même gabarit que Kitsu (22 de haut). Il regarde -Y, sa gauche est +X.
# Ce que deviennent les pièces de Kitsu : TailA et TailB = la pointe du bonnet et son pompon, qui se balancent ;
# EarL et EarR = les deux moitiés de la moustache, qui frétillent.

import math

SANTA = dict(
    coat=fur("#D8232F"), coatDark=fur("#A3142A"), coatLight=fur("#F0444A"), trim=fur("#FFF6E8"), trimFlat=flat("#FFF8EC"),  # noqa: F821
    beard=fur("#FFFFFF"), beardDark=fur("#DCE6F2"), skin=flat("#FFC79A"), skinDark=flat("#F0A070"), nose=flat("#FF7F66"), blush=flat("#FF8F7A"),  # noqa: F821
    green=fur("#1F8A4C"), greenDark=fur("#14663A"), boot=fur("#3A2A33"), sole=fur("#241A22"), belt=flat("#3A2A33"), gold=flat("#FFC21A"), goldDark=flat("#D98A00"),  # noqa: F821
    sack=fur("#A9713F"), sackDark=fur("#7D4E2A"), sackLight=fur("#C98F58"), lens=flat("#5AD8FF"), lensLight=flat("#C8F5FF"), iris=flat("#2E9BFF"),  # noqa: F821
    paper=flat("#FFF3D6"), blue=fur("#2E7BE8"), mouth=flat("#8A2030"),  # noqa: F821
)


def santa():
    m = new("Santa", **SANTA)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"Leg{side}__"
        # Grosse botte à boucle, revers de fourrure, pantalon bouffant
        m.box(leg + "sole", size=(3.0, 4.7, 0.8), at=(s * 2.25, -0.5, 0.4), role="sole", chamfer=0.18)
        m.box(leg + "toe", size=(2.8, 2.7, 1.7), at=(s * 2.25, -1.4, 1.4), role="boot", chamfer=0.55)
        m.box(leg + "shaft", size=(2.6, 2.7, 3.0), at=(s * 2.2, 0.4, 2.1), role="boot", chamfer=0.4)
        m.box(leg + "strap", size=(2.75, 2.85, 0.5), at=(s * 2.2, 0.4, 2.55), role="sole", chamfer=0.12)
        m.box(leg + "buckle", size=(0.9, 0.35, 0.8), at=(s * 2.2, -1.1, 2.6), role="gold", chamfer=0.12)
        m.box(leg + "cuff", size=(3.2, 3.4, 1.0), at=(s * 2.2, 0.4, 3.85), role="trim", chamfer=0.32)
        m.box(leg + "pants", size=(3.3, 3.7, 2.8), at=(s * 2.1, 0.2, 5.5), role="coatDark", chamfer=0.6)

    # Tronc : gros ventre, manteau ouvert en bas, fourrure, ceinture à étoile
    m.box("Body__hips", size=(7.4, 5.2, 1.8), at=(0, 0.1, 7.0), role="coatDark", chamfer=0.5)
    m.box("Body__belly", size=(8.4, 6.2, 4.0), at=(0, -0.2, 8.9), role="coat", chamfer=1.1)
    m.box("Body__chest", size=(7.6, 5.0, 3.0), at=(0, 0.1, 11.6), role="coat", chamfer=0.8)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__skirt{side}", size=(4.1, 6.3, 2.3), at=(s * 2.45, 0.0, 6.6), role="coat", chamfer=0.4, rot=(0, s * -7, 0))
        m.box(f"Body__hem{side}", size=(4.4, 6.7, 0.95), at=(s * 2.62, 0.0, 5.35), role="trim", chamfer=0.3, rot=(0, s * -7, 0))
        m.box(f"Body__pocket{side}", size=(1.7, 0.4, 0.6), at=(s * 2.9, -3.2, 7.0), role="coatDark", chamfer=0.12, rot=(0, s * -7, 0))
        m.box(f"Body__shoulder{side}", size=(2.6, 4.6, 0.7), at=(s * 2.7, 0.1, 13.0), role="coatLight", chamfer=0.25)
    m.box("Body__front", size=(1.5, 0.7, 5.6), at=(0, -3.2, 9.2), role="trim", chamfer=0.25)
    m.box("Body__belt", size=(8.65, 6.45, 1.25), at=(0, -0.2, 8.3), role="belt", chamfer=0.9)
    # Boucle : une étoile à cinq branches sur une plaque ronde
    m.prism("Body__plate", radius=1.75, height=0.5, at=(0, -3.6, 8.05), role="belt", sides=8, turn=22.5, rot=(90, 0, 0))
    m.box("Body__starCore", size=(1.2, 0.5, 1.2), at=(0, -3.9, 8.05), role="gold", chamfer=0.25)
    for k in range(5):
        t = math.radians(90 + 72 * k)
        m.beam(f"Body__star{k}", start=(math.cos(t) * 0.3, -4.0, 8.05 + math.sin(t) * 0.3), end=(math.cos(t) * 1.6, -4.0, 8.05 + math.sin(t) * 1.6), role="gold", width=1.05, depth=0.4, taper=0.12)
    m.box("Body__scarf", size=(6.6, 5.2, 1.2), at=(0, 0.1, 13.2), role="green", chamfer=0.4)

    # Hotte de toile rapiécée dans le dos, pleine à craquer
    m.box("Body__sack0", size=(6.6, 4.4, 3.6), at=(0, 5.0, 7.0), role="sack", chamfer=1.1)
    m.box("Body__sack1", size=(7.6, 5.0, 4.4), at=(0, 5.1, 9.8), role="sack", chamfer=1.2)
    m.box("Body__sack2", size=(6.4, 4.2, 2.0), at=(0, 5.0, 12.6), role="sackLight", chamfer=0.6)
    m.box("Body__sackRope", size=(6.0, 3.9, 0.7), at=(0, 5.0, 13.4), role="gold", chamfer=0.25)
    m.box("Body__sackLip", size=(7.0, 4.6, 0.9), at=(0, 5.0, 14.1), role="sackLight", chamfer=0.3)
    m.box("Body__patchA", size=(2.4, 0.4, 2.2), at=(-1.6, 7.55, 9.4), role="green", chamfer=0.1, rot=(0, 9, 0))
    m.box("Body__patchB", size=(1.8, 0.4, 1.7), at=(1.7, 7.55, 11.0), role="coat", chamfer=0.1, rot=(0, -8, 0))
    for k, (x, z, a) in enumerate(((-2.9, 9.4, 90), (-0.3, 9.4, 90), (-1.6, 10.65, 0), (-1.6, 8.15, 0), (0.75, 11.0, 90), (2.65, 11.0, 90))):
        m.box(f"Body__stitch{k}", size=(0.6, 0.25, 0.22), at=(x, 7.75, z), role="trimFlat", rot=(0, 0, 0))
    # Ce qui dépasse : un cadeau, un paquet bleu, un sucre d'orge
    m.box("Body__giftA", size=(2.9, 2.9, 2.6), at=(-1.7, 5.0, 15.4), role="green", chamfer=0.2, rot=(0, -10, 0))
    m.box("Body__giftAx", size=(0.7, 3.05, 2.75), at=(-1.7, 5.0, 15.4), role="gold", rot=(0, -10, 0))
    m.box("Body__giftAy", size=(3.05, 0.7, 2.75), at=(-1.7, 5.0, 15.4), role="gold", rot=(0, -10, 0))
    for k, dx in enumerate((-0.65, 0.65)):
        m.box(f"Body__bowA{k}", size=(1.1, 0.8, 0.8), at=(-1.93 + dx, 5.0, 17.0), role="gold", chamfer=0.2, rot=(0, -10 + (28 if k else -28), 0))
    m.box("Body__giftB", size=(2.2, 2.4, 1.9), at=(1.0, 5.6, 14.9), role="blue", chamfer=0.2, rot=(0, 12, 0))
    m.box("Body__giftBx", size=(0.6, 2.55, 2.05), at=(1.0, 5.6, 14.9), role="trimFlat", rot=(0, 12, 0))
    cane = [(-4.0, 4.4, 12.0), (-4.5, 4.4, 13.7), (-5.0, 4.4, 15.4), (-5.5, 4.4, 17.1), (-6.2, 4.4, 18.1), (-7.2, 4.4, 18.3), (-8.0, 4.4, 17.6), (-8.1, 4.4, 16.6)]
    for k in range(len(cane) - 1):
        m.beam(f"Body__cane{k}", start=cane[k], end=cane[k + 1], role="coatLight" if k % 2 else "trimFlat", width=1.0, depth=1.0, chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__strap{side}", start=(s * 2.9, -2.65, 9.9), end=(s * 2.8, -2.55, 13.2), role="sackDark", width=0.9, depth=0.45, chamfer=0.1)
        m.beam(f"Body__strapTop{side}", start=(s * 2.8, -2.6, 13.25), end=(s * 2.8, 3.4, 13.45), role="sackDark", width=0.9, depth=0.45, chamfer=0.1)

    # Tête : visage rond, joues roses, sourcils décidés, barbe en étages
    m.box("Head__skull", size=(6.8, 5.4, 5.0), at=(0, 0.3, 15.6), role="skin", chamfer=0.9)
    m.box("Head__hair", size=(7.3, 3.8, 4.4), at=(0, 1.6, 15.4), role="beard", chamfer=0.8)
    m.box("Head__nose", size=(1.7, 1.6, 1.4), at=(0, -3.1, 15.2), role="nose", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(1.75, 0.4, 1.6), at=(s * 1.85, -2.45, 16.2), role="white", chamfer=0.35)
        m.box(f"Head__iris{side}", size=(1.15, 0.35, 1.4), at=(s * 1.7, -2.65, 16.1), role="iris", chamfer=0.25)
        m.box(f"Head__pupil{side}", size=(0.6, 0.3, 1.15), at=(s * 1.62, -2.8, 16.1), role="ink", chamfer=0.14)
        m.box(f"Head__shine{side}", size=(0.38, 0.2, 0.42), at=(s * 1.62 - 0.28, -2.94, 16.5), role="white")
        # Sourcils bienveillants, le droit levé d'un cran : malicieux
        lift = 0.0 if s > 0 else 0.35
        m.beam(f"Head__brow{side}", start=(s * 0.8, -3.0, 17.1 + lift * 0.3), end=(s * 3.3, -2.8, 17.3 + lift), role="beard", width=0.9, depth=0.95, chamfer=0.25)
        m.box(f"Head__blush{side}", size=(1.4, 0.5, 0.85), at=(s * 2.55, -2.5, 14.75), role="blush", chamfer=0.25)
        m.box(f"Head__sideburn{side}", size=(1.4, 3.0, 3.4), at=(s * 3.35, -0.9, 14.0), role="beard", chamfer=0.45)
        m.beam(f"Head__lockA{side}", start=(s * 3.0, -1.8, 13.6), end=(s * 3.9, -2.6, 10.9), role="beard", width=2.0, depth=1.9, chamfer=0.4, taper=0.45)
    m.box("Head__beard0", size=(6.4, 2.6, 2.4), at=(0, -2.3, 12.9), role="beard", chamfer=0.7)
    m.box("Head__beard1", size=(5.4, 2.4, 2.3), at=(0, -3.2, 11.5), role="beard", chamfer=0.7)
    for k, (x, z0, z1, w, role) in enumerate(((-1.7, 11.6, 9.9, 1.9, "beardDark"), (1.7, 11.6, 9.9, 1.9, "beardDark"), (0, 11.4, 9.6, 2.3, "beard"))):
        m.beam(f"Head__lock{k}", start=(x, -3.7, z0), end=(x * 0.8, -4.55, z1), role=role, width=w, depth=1.6, chamfer=0.4, taper=0.35)
    m.box("Head__mouth", size=(2.6, 0.5, 0.95), at=(0, -3.45, 13.2), role="mouth", chamfer=0.2)
    m.box("Head__teeth", size=(2.1, 0.3, 0.34), at=(0, -3.65, 13.45), role="white")

    # Moustache en deux moitiés (EarL, EarR), relevée au bout
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Ear{side}__a", start=(s * -0.05, -3.55, 14.35), end=(s * 1.9, -3.75, 14.0), role="beard", width=1.3, depth=1.2, chamfer=0.32)
        m.beam(f"Ear{side}__b", start=(s * 1.6, -3.75, 14.0), end=(s * 3.5, -3.2, 14.5), role="beard", width=1.2, depth=1.1, chamfer=0.3, taper=0.7)
        m.beam(f"Ear{side}__c", start=(s * 3.3, -3.25, 14.4), end=(s * 4.2, -2.9, 15.4), role="beard", width=0.8, depth=0.75, chamfer=0.18, taper=0.45)

    # Bonnet : bandeau de fourrure et lunettes de pilote, base du cône
    m.box("Head__band", size=(8.0, 6.7, 1.7), at=(0, 0.3, 18.2), role="trim", chamfer=0.55)
    m.box("Head__hat", size=(6.9, 5.7, 1.9), at=(0, 0.4, 19.7), role="coat", chamfer=0.5, taper=(0.8, 0.8))
    m.box("Head__gogBand", size=(7.35, 6.15, 0.75), at=(0, 0.35, 19.3), role="sackDark", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__rim{side}", radius=1.55, height=0.9, at=(s * 1.6, -2.95, 19.5), role="gold", sides=8, turn=22.5, rot=(80, 0, 0))
        m.prism(f"Head__lens{side}", radius=1.12, height=0.35, at=(s * 1.6, -3.4, 19.42), role="lens", sides=8, turn=22.5, rot=(80, 0, 0))
        m.beam(f"Head__glint{side}", start=(s * 1.6 - 0.5, -3.6, 19.35), end=(s * 1.6 + 0.15, -3.62, 19.95), role="lensLight", width=0.32, depth=0.16)
    m.box("Head__bridge", size=(0.8, 0.6, 0.55), at=(0, -3.1, 19.5), role="goldDark", chamfer=0.1)

    # Pointe du bonnet (TailA, TailB) : elle retombe derrière sa gauche, pompon au bout
    m.beam("TailA__a", start=(0.2, 0.5, 20.0), end=(1.5, 1.2, 21.6), role="coat", width=4.7, depth=4.2, chamfer=0.7, taper=0.72)
    m.beam("TailA__b", start=(1.0, 1.1, 21.2), end=(3.5, 2.1, 21.4), role="coatLight", width=3.2, depth=2.9, chamfer=0.55, taper=0.8)
    m.beam("TailB__a", start=(3.0, 2.0, 21.4), end=(5.2, 2.8, 20.0), role="coat", width=2.5, depth=2.3, chamfer=0.45, taper=0.8)
    m.beam("TailB__b", start=(4.9, 2.7, 20.4), end=(5.8, 3.0, 17.9), role="coatDark", width=1.95, depth=1.9, chamfer=0.35, taper=0.7)
    m.box("TailB__pom", size=(2.6, 2.6, 2.6), at=(5.9, 3.0, 16.9), role="trim", chamfer=0.8)

    # Bras : le droit tient une cloche, qui sonne quand il salue (Wave) ; le gauche a le poing à la ceinture. Mains
    # basses et peu avancées : levées par un tour d'épaule, elles passent à côté du visage, pas devant
    for side, s in (("L", 1), ("R", -1)):
        elbow = (6.9, 0.5, 9.9) if s > 0 else (-6.1, 0.3, 9.3)
        hand = (5.0, -2.5, 8.7) if s > 0 else (-6.3, -2.8, 7.9)
        arm = f"Arm{side}__"
        m.box(arm + "shoulder", size=(3.3, 3.6, 3.0), at=(s * 4.5, 0.2, 11.8), role="coatLight", chamfer=0.8)
        m.beam(arm + "upper", start=(s * 4.6, 0.1, 11.7), end=elbow, role="coat", width=2.7, depth=2.8, chamfer=0.6)
        lerp = lambda t: tuple(elbow[q] + (hand[q] - elbow[q]) * t for q in range(3))  # noqa: E731, B023
        m.beam(arm + "sleeve", start=lerp(-0.2), end=lerp(0.62), role="coat", width=2.6, depth=2.7, chamfer=0.5)
        m.beam(arm + "cuff", start=lerp(0.5), end=lerp(0.78), role="trim", width=3.0, depth=3.1, chamfer=0.4)
        m.box(arm + "mitten", size=(2.2, 2.2, 2.1), at=hand, role="green", chamfer=0.6)
    m.box("ArmL__thumb", size=(0.9, 0.8, 1.2), at=(4.4, -3.3, 9.2), role="greenDark", chamfer=0.25)
    m.box("ArmR__thumb", size=(1.0, 0.9, 1.1), at=(-5.4, -3.8, 8.0), role="greenDark", chamfer=0.25)
    m.prism("ArmR__handle", radius=0.5, height=3.6, at=(-6.3, -2.9, 8.2), role="sackDark", sides=8, turn=22.5)
    m.prism("ArmR__knob", radius=0.75, height=0.6, at=(-6.3, -2.9, 9.8), role="gold", sides=8, turn=22.5)
    for k, (z, h, a, b, role) in enumerate(((6.35, 0.6, 1.15, 0.7, "goldDark"), (5.45, 1.3, 1.45, 1.1, "gold"), (4.5, 0.7, 1.95, 1.45, "gold"), (4.05, 0.35, 2.0, 2.0, "goldDark"))):
        m.prism(f"ArmR__bell{k}", radius=a, height=h, at=(-6.3, -2.9, z), role=role, sides=8, turn=22.5, taper=b / a)
    m.box("ArmR__clapper", size=(0.9, 0.9, 0.9), at=(-6.3, -2.9, 3.7), role="boot", chamfer=0.25)
    for k, dx in enumerate((-0.6, 0.6)):
        m.box(f"ArmR__bow{k}", size=(1.1, 0.5, 0.8), at=(-6.3 + dx, -4.05, 6.35), role="coat", chamfer=0.18, rot=(0, 24 if k else -24, 0))
    # Liste des quêtes passée dans la ceinture, qui se déroule sur le manteau
    m.beam("Body__roll", start=(-4.0, -3.75, 8.6), end=(-1.9, -3.75, 8.6), role="paper", width=1.0, depth=1.0, chamfer=0.28)
    for k, x in enumerate((-4.15, -1.75)):
        m.box(f"Body__rollKnob{k}", size=(0.4, 0.7, 0.7), at=(x, -3.75, 8.6), role="gold", chamfer=0.15)
    m.box("Body__sheet", size=(1.9, 0.3, 3.9), at=(-2.95, -3.85, 6.5), role="paper", chamfer=0.08)
    m.box("Body__curl", size=(1.9, 0.6, 0.6), at=(-2.95, -3.95, 4.5), role="paper", chamfer=0.2)
    for k in range(3):
        m.box(f"Body__line{k}", size=(0.8, 0.2, 0.26), at=(-2.6, -4.04, 7.4 - k * 0.95), role="sackDark")
        m.box(f"Body__tick{k}", size=(0.45, 0.2, 0.45), at=(-3.45, -4.04, 7.4 - k * 0.95), role="green" if k < 2 else "coat", chamfer=0.08)
    return m


# Articulations : les noms de Kitsu (quest_giver.py). La pointe du bonnet est tenue par la tête, pas par le tronc
SANTA_PIVOTS = dict(Body=(0, 0.1, 7.2), Head=(0, 0.4, 13.0), ArmL=(4.6, 0.1, 11.8), ArmR=(-4.6, 0.1, 11.8), LegL=(2.1, 0.2, 6.6), LegR=(-2.1, 0.2, 6.6),
                    TailA=(0.2, 0.5, 20.2), TailB=(3.1, 2.0, 21.3), EarL=(0.1, -3.4, 14.3), EarR=(-0.1, -3.4, 14.3))
SANTA_PARENTS = dict(TailA="Head", TailB="TailA", EarL="Head", EarR="Head")
