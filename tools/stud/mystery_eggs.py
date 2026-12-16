# Œuf des animaux mystère (kit tools/stud/egg_kit.py, à lancer après eggs.py). UN SEUL œuf pour les quatre : on ne sait
# pas qui va en sortir. Noir, marqué d'un point d'interrogation à l'envers, l'image décalée en franges cyan et rouges.


def mystery():
    # « ¿ » blanc en relief sur toute la face avant ; une de ses lignes a glissé de côté. Une frange cyan à droite et une
    # rouge à gauche, peintes à plat, comme un écran mal réglé. Sur les côtés, des bandes de coquille décalées d'une
    # brique et quelques pixels morts
    mark = [
        "...##...",
        "...##...",
        "........",
        "...##...",
        "...##...",
        "....##..",
        "..##....",
        ".##.....",
        "##......",
        "##....##",
        "###..###",
        ".######.",
        "..####..",
    ]
    left, top = -4, 16
    white = {(left + m, top - n) for n, row in enumerate(mark) for m, c in enumerate(row) if c == "#"}
    fringe = {}
    for i, k in white:
        for d, role in ((1, "cyan"), (-1, "red")):
            if (i + d, k) not in white:
                fringe[(i + d, k)] = role

    def band(k):
        # Bandes qui ont glissé : sens du décalage, 0 ailleurs
        return {4: 1, 5: 1, 10: -1, 11: -1, 15: 1}.get(k, 0)

    def paint(angle, h, i, j, k):
        hit = seen(fringe, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) > 52 and (i * 7 + j * 11 + k * 5) % 37 == 0:
            return ("white", "cyan", "red")[(i + k) % 3]
        if band(k):
            return "light"
        return "dark" if (k // 2) % 2 else "black"

    def slid(angle, h):
        side = band(int(h * LAYERS))  # noqa: F821
        return side != 0 and 58 < side * angle < 122

    def slab(angle, h):
        if abs(abs(angle) - 90) > 9:
            return "light"
        return "cyan" if angle > 0 else "red"

    sign = stamp(mark, left, top, {"#": "white"})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "black": "#15141C", "dark": "#1F1E29", "light": "#343346", "white": "#F2F4FF", "cyan": "#22D3EE", "red": "#FF2E57",
    }
    return egg("Mystery", colors, paint, {**bump(slid, slab), **sign})  # noqa: F821


EGGS.update({"Mystery": mystery})  # noqa: F821
