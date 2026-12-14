import math
# Animaux de la Toundra et leurs œufs (doc 05 §3, zone hors V0), avec le kit commun tools/stud/animal_kit.py :
# voir son en-tête pour le lancer (remplacer meadow_animals.py par tundra_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

LEMMING = dict(
    rust=fur("#C4703A"), cream=fur("#F6E3C0"), pale=fur("#FFF3DE"), stripe=fur("#4A3226"), pink=flat("#FF9DB5"),
    dark=flat("#2E2420"), berry=flat("#E8344E"), leaf=flat("#4CB050"),
)


def lemming():
    # Lemming (Rare) : petite boule de fourrure assise sur son arrière-train, qui tient une baie rouge dans
    # ses pattes avant, contre la poitrine. Grosse tête ronde (chibi) posée sur le corps, joues rondes et
    # claires, raie brun foncé du front à la nuque, toutes petites oreilles rondes presque cachées dans la
    # fourrure, pas de cou, queue minuscule. Dos roux, ventre et museau crème (et non blanc, pour trancher sur
    # la neige et avec le Harfang)
    m = new("Lemming", **LEMMING)
    # Corps : boule posée au sol, ventre crème arrondi
    m.box("Body__main", size=(5.4, 4.8, 5.0), at=(0, 0.4, 2.9), role="rust", chamfer=1.7)
    m.box("Body__belly", size=(3.8, 1.2, 3.6), at=(0, -1.45, 2.7), role="cream", chamfer=0.55)
    # Tête : grosse, ronde, enfoncée dans le corps (pas de cou) ; raie sombre du front à la nuque
    m.box("Head__main", size=(4.8, 4.0, 3.8), at=(0, -0.6, 6.5), role="rust", chamfer=1.3)
    m.box("Head__stripe", size=(0.8, 2.6, 0.22), at=(0, -0.3, 8.33), role="stripe", chamfer=0.08)
    m.box("Head__stripeBack", size=(0.8, 0.22, 1.4), at=(0, 1.3, 7.9), role="stripe", chamfer=0.08)
    # Museau crème, truffe rose, bouche ; joues rondes et claires de chaque côté
    m.box("Head__muzzle", size=(1.9, 1.0, 1.2), at=(0, -2.85, 6.0), role="cream", chamfer=0.4)
    m.box("Head__nose", size=(0.55, 0.3, 0.4), at=(0, -3.4, 6.45), role="pink", chamfer=0.1)
    m.box("Head__mouth", size=(0.55, 0.2, 0.15), at=(0, -3.37, 5.68), role="dark")
    eyes(m, 1.1, -2.6, 7.05, w=0.75, h=0.95)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.3, 1.1, 1.2), at=(s * 1.55, -2.25, 5.75), role="pale", chamfer=0.5)
        # Toutes petites oreilles rondes sur le haut de la tête
        m.box(f"Ear{side}__main", size=(1.2, 0.6, 1.1), at=(s * 1.65, -0.1, 8.45), role="rust", chamfer=0.42, rot=(0, s * 20, 0))
        m.box(f"Ear{side}__in", size=(0.7, 0.2, 0.65), at=(s * 1.66, -0.42, 8.45), role="pink", chamfer=0.22, rot=(0, s * 20, 0))
        # Pattes avant repliées vers la poitrine, qui tiennent la baie
        m.beam(f"Arm{side}__main", start=(s * 1.4, -1.5, 4.5), end=(s * 0.75, -2.65, 3.9), role="rust", width=0.85, depth=0.85, chamfer=0.25)
        m.box(f"Arm{side}__paw", size=(0.7, 0.7, 0.6), at=(s * 0.65, -2.85, 3.9), role="pale", chamfer=0.2)
        # Cuisses arrière rondes sur les côtés, petits pieds à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.6, 2.6, 2.0), at=(s * 2.45, 0.6, 1.2), role="rust", chamfer=0.7)
        m.box(f"LegB{side}__foot", size=(1.3, 2.0, 0.5), at=(s * 1.95, -1.4, 0.25), role="pale", chamfer=0.2)
    # La baie, tenue par la patte gauche (elle bouge avec elle) : ronde, rouge, une feuille dessus
    m.box("ArmL__berry", size=(1.2, 1.1, 1.2), at=(0, -3.25, 4.2), role="berry", chamfer=0.4)
    m.box("ArmL__leaf", size=(0.6, 0.3, 0.35), at=(0.15, -3.25, 4.9), role="leaf", chamfer=0.1, rot=(0, 25, 0))
    # Queue minuscule
    m.box("Tail__stub", size=(0.9, 1.0, 0.8), at=(0, 2.9, 1.15), role="rust", chamfer=0.3)
    return m


def lemming_egg():
    # Œuf du Lemming : bas crème, haut roux, zigzag brun foncé ; deux toutes petites oreilles rondes sur le
    # dessus, plus petites et plus inclinées que celles de la Gerboise
    m = new("LemmingEgg", **LEMMING)
    egg(m, low="cream", high="rust", zigzag="stripe", spot="cream")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.0, 0.45, 0.95), at=(s * 0.75, 0, 8.55), role="rust", chamfer=0.35, rot=(0, s * 32, 0))
        m.box(f"Shell__earIn{side}", size=(0.6, 0.2, 0.55), at=(s * 0.77, -0.25, 8.58), role="pink", chamfer=0.2, rot=(0, s * 32, 0))
    return m


BUILDERS = {
    "Lemming": lemming,
    "LemmingEgg": lemming_egg,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "Lemming": {
        "Body": (0, 0.4, 1.2),
        "Head": (0, -0.5, 4.9),
        "EarL": (1.6, -0.1, 8.0),
        "EarR": (-1.6, -0.1, 8.0),
        "ArmL": (1.4, -1.5, 4.5),
        "ArmR": (-1.4, -1.5, 4.5),
        "LegBL": (2.4, 0.6, 1.8),
        "LegBR": (-2.4, 0.6, 1.8),
        "Tail": (0, 2.6, 1.3),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Lemming": {"EarL": "Head", "EarR": "Head"},
}
