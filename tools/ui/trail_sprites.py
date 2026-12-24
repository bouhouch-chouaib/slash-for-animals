"""Petits objets en briques semés par les traînées de personnage (doc 07 §3 ter, Config/TrailLooks).

  python tools/ui/trail_sprites.py <sortie>

Les traînées des events (EVENTS, doc 13) ont leur planche et leur icône à part : <Event>.png et <Event>_icon.png.

Écrit <Biome>.png : 2 × 2 objets de 256 px (Grid2x2 d'un ParticleEmitter, un objet au hasard par particule), et
planche.png pour tout voir d'un coup. Écrit aussi index_trails.png, les icônes de l'Index (5 × 4 cases de 204, dans
l'ordre de Config/Zones) : les objets du biome à la file, du plus petit au plus grand, comme semés derrière le joueur. Chaque objet est un dessin en pixels : une lettre = une brique de cette couleur.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

INK = (11, 14, 26)
CELL, OVER = 256, 3

COLORS = {
    "w": "#FFFFFF", "W": "#DCE6F5", "k": "#2A2E3F", "K": "#14172A", "n": "#8B93A7", "N": "#5C6478",
    "r": "#FF4B4B", "R": "#B81F33", "o": "#FF9A2E", "O": "#E0631A", "y": "#FFE04A", "Y": "#F2B01E",
    "g": "#6BE04A", "G": "#2E9E3C", "b": "#5AB8FF", "B": "#2566D9", "c": "#8BF3FF", "C": "#2FC4E0",
    "p": "#FF9AD5", "P": "#F0559F", "v": "#B57BFF", "V": "#6A32C9", "t": "#C98A4B", "T": "#8A5428",
    "s": "#F5DFA4", "S": "#D9AF62", "m": "#CFF2C4", "l": "#C7F25A",
}

SPRITES = {
    "Meadow": [
        [".pp.pp.", "ppppppp", "ppyyypp", ".pyYyp.", "ppyyypp", "ppppppp", ".pp.pp."],
        ["..ww...", ".wwwww.", "wwyyww.", ".wyYyww", "..wyyww", ".wwwww.", "...ww.."],
        [".....g", "...ggg", "..gGgg", ".gGgg.", "gGgg..", "Ggg...", "G....."],
        ["..pp..", ".pppp.", "pppPp.", "ppPpp.", "pPpp..", ".pp..."],
    ],
    "Savanna": [
        ["...g...", ".ggggg.", "ggGgggg", "gGggGgg", "...T...", "...T...", "..TT..."],
        ["y...y..", "y..y..y", ".y.y.y.", ".YyyYy.", "..YYY..", "..YYY..", "...Y..."],
        ["..o.o..", "o.yyy.o", ".yyyyy.", "oyyYyyo", ".yyyyy.", "o.yyy.o", "..o.o.."],
        ["....oo", "..oooo", ".ooOo.", ".oOoo.", "oOoo..", "O....."],
    ],
    "Jungle": [
        ["..gg...", ".gggg..", "ggGgggg", "gGGGgg.", "ggGgggg", ".gggg..", "..gg..."],
        [".r...r.", "rrr.rrr", ".rroorr", "..oyyo.", ".rroorr", "rrr.rrr", ".r...r."],
        ["T......", "yy.....", "yyy....", "yyyy..T", ".yyyyyy", "..YyyY.", "...YY.."],
        ["....lll", "..lllGl", ".llGll.", "llGll..", "lGll...", "Gl.....", "G......"],
    ],
    "Desert": [
        ["..gg...", "..gg.g.", "g.gg.g.", "g.gggg.", "gggg...", "..gg...", "..GG..."],
        ["ss..ss.", "sssssss", ".sssss.", "..sss..", ".sssss.", "sssssss", "ss..ss."],
        ["..pp...", ".pPPp..", "pPyyPp.", "pPyyPp.", ".pPPp..", "..pp..."],
        ["..SS..", ".SssS.", "SsssSS", "SssSSS", ".SSSS."],
    ],
    "Tundra": [
        ["...c...", "c.cwc.c", ".ccwcc.", "wwwbwww", ".ccwcc.", "c.cwc.c", "...c..."],
        ["...w..", "..wcC.", ".wcCC.", ".wcCb.", "wccCb.", "wcCCb.", ".cCb.."],
        [".www..", "wwwww.", "wwwwWW", "wwwwWW", ".wwWW."],
        ["c...c", ".cwc.", ".www.", ".cwc.", "c...c"],
    ],
    "Swamp": [
        [".ggg.g.", "ggggG.g", "gggG.gg", "ggGggGg", "gggggGg", ".ggggg."],
        ["...t...", "..tTt..", "..tTt..", "..tTt..", "...g...", ".g.g...", "..gg..."],
        ["..lll..", ".lwwll.", "lwlllll", "llllllg", "lllllgg", ".llllg.", "..lgg.."],
        ["...p...", ".p.p.p.", ".ppppp.", "ppPyPpp", ".pPyPp.", "ggggggg"],
    ],
    "Reef": [
        ["..ccc..", ".cwwcc.", "cwccccc", "ccccccC", "cccccCC", ".ccccC.", "..cCC.."],
        ["r..r..r", "rr.r.rr", ".rrrrr.", "r.rrr.r", "rrrrrrr", "..rRr..", "..RRR.."],
        ["...o...", "...o...", "ooooooo", ".oyoyo.", "..ooo..", ".oo.oo.", "oo...oo"],
        ["..pppp..", ".pPppPp.", "ppPppPpp", "ppPppPpp", ".pPppPp.", "..PPPP..", "...PP..."],
    ],
    "Volcano": [
        [".KKKK.", "KKoKKK", "KoyoKK", "KKyooK", "KoyKKK", ".KKoK."],
        ["...o...", "..oo...", "..ooo..", ".oyyoo.", ".oyyyo.", "ooyyyoo", ".oyyyo."],
        ["...V..", "..kK..", ".VkKK.", ".kkKK.", "VkkKKK", "kkKKK."],
        [".oo.", "oyyo", "oyyo", ".oo."],
    ],
    "AncientRuins": [
        [".yyyyy.", "yYYYYYy", "yYyyyYy", "yYyYYYy", "yYyyYYy", "yYYYYYy", ".yyyyy."],
        ["..ttt..", "...T...", "..ttt..", ".tssst.", "tttttt.", ".TTTT..", "..TT..."],
        ["SsSsSsS", "sssssss", ".sSsSs.", ".sSsSs.", ".sSsSs.", "sssssss", "SSSSSSS"],
        ["CCssCC", "CcscCC", "ssccss", "ssccss", "CCscCC", "CCssCC"],
    ],
    "SkyPeaks": [
        ["...www...", ".wwwwww..", "wwwwwwwww", "wwwwwwwww", ".WWWWWWW."],
        [".....ww", "...wwww", "..wwbw.", ".wwbww.", ".wbww..", "wbww...", "b......"],
        ["...c...", "..cwC..", ".cwcCC.", "cwccCCb", ".cccCb.", "..cCb..", "...b..."],
        ["..bbb.", ".b...b", "....bb", "bbbbb.", "......", ".bbbbb"],
    ],
    "ShadowRealm": [
        ["...v...", "..vpV..", "..vpV..", ".vpvVV.", ".vpvVV.", "vpvvVVV", ".vvVVV."],
        ["..www..", ".wwwww.", "wwKwKww", "wwKwKww", "wwwwwww", "wwwwwww", "w.ww.ww"],
        ["V..V.V..V", "VVVVVVVVV", "VVVrVrVVV", ".VVVVVVV.", "..V.V.V.."],
        ["...v...", ".v.vv..", ".vvvv.v", ".vpppvv", "vvpwpv.", ".vpwpv.", "..vvv.."],
    ],
    "Cosmos": [
        ["....y....", "...yyy...", "yyyyyyyyy", ".yyyYyyy.", "..yyyyy..", ".yyy.yyy.", ".yy...yy."],
        ["...oooo..y", "..ooOOooy.", ".oooooyyo.", ".OOoyyOOo.", "..yyooooo.", "yy.OOOOo..", "...oooo..."],
        ["..yyy..", ".yyy...", "yyY....", "yyY....", "yyyY..y", ".yyyyyy", "..yyy.."],
        ["..wr.", ".wwrr", ".bbw.", ".wwW.", "rwwWr", "r.o.r", "..y.."],
    ],
    "Castle": [
        ["y..y..y", "yy.y.yy", "yyyyyyy", "yryByry", "YYYYYYY"],
        ["WWWWWWW", "WbbWBBW", "WbbWBBW", "WWWWWWW", "WBBWbbW", ".WBWbW.", "..WWW.."],
        ["TT.....", "Tbbbb..", "Tbbybbb", "Tbyyybb", "Tbbybbb", "Tbbbb..", "T......", "T......"],
        ["......Ww", ".....WwW", "....WwW.", "y..WwW..", ".yWwW...", "..yW....", ".T.y....", "T......."],
    ],
    "FeudalJapan": [
        [".pp.pp.", "ppp.ppp", "pppPppp", "..PyP..", ".ppPpp.", "ppppppp", ".pp.pp."],
        [".p..p.", "pppppp", "pppppp", ".ppPp.", "..PP.."],
        [".kkk.", "rrrrr", "ryyyr", "ryyyr", "rrrrr", ".kkk.", "..y.."],
        ["...pp", ".pppp", "ppPp.", "pPpp.", ".pp.."],
    ],
    "PirateCove": [
        ["..yyyy..", ".yYYYYy.", "yYyYYyYy", "yYYyyYYy", "yYYyyYYy", "yYyYYyYy", ".yYYYYy.", "..yyyy.."],
        [".wwwww.", "wwwwwww", "wKKwKKw", "wKKwKKw", "wwwKwww", ".wwwww.", ".w.w.w."],
        [".rrrrr.", "rprrrRr", "rrrrrRR", ".rrrRR.", "..rRR..", "...R..."],
        ["...NN...", "..N..N..", "...NN...", ".NNNNNN.", "...NN...", "N..NN..N", "NN.NN.NN", ".NNNNNN."],
    ],
    "CandyKingdom": [
        ["..ppp..", ".pwwPp.", "pwPPwPp", "pPwpPwp", ".pPwwp.", "..ppp..", "...w...", "...w..."],
        ["c.....c", "cccccc.", ".cwcwcc", ".cwcwcc", "cccccc.", "c.....c"],
        ["..gg..", ".gwgg.", ".gggg.", "gggggG", "ggggGG"],
        [".ppppp.", "ppyppcp", "pppttpp", "pct.tpp", "ppttppp", "ypppgpp", ".ttttt."],
    ],
    "DinoValley": [
        [".ww...ww.", "wwww.wwww", "wwwwwwwww", ".wwwwwww.", "WWWW.WWWW", ".WW...WW."],
        ["..mm..", ".mmmm.", ".mGmm.", "mmmmGm", "mGmmmm", "mmmGmm", ".mmmm."],
        [".gg....", "gggg.g.", ".gggggg", "..Gggg.", ".g.Gggg", "gggg.Gg", ".g...G."],
        ["sss..", "ssss.", ".ssS.", ".ssS.", "..sS.", "...S."],
    ],
    "NeonCity": [
        [".PP.PP.", "PppPPPP", "PpPPPPP", "PPPPPPP", ".PPPPP.", "..PPP..", "...P..."],
        ["...yy", "..yy.", ".yyyy", "...yy", "..yy.", ".yy..", ".y..."],
        ["CCCCCC", "CcccCC", "CckkcC", "CckkcC", "CCccCC", "CCCCCC"],
        ["P.P..", "PPPP.", ".cccc", "cc...", "..PPP"],
    ],
    "Inferno": [
        ["...r...", "..rr..r", ".rroor.", "rroyyor", "rroyyor", ".royyor", "..roor."],
        ["R.....R", "RR...RR", "RrrrrrR", "ryKrKyr", ".rrrrr.", ".rwrwr.", "..rrr.."],
        ["Y.Y.Y", "Y.Y.Y", "YYYYY", "..Y..", "..Y..", "..Y..", "..Y.."],
        [".oy.", "oyyo", "royo", ".rr."],
    ],
    "Paradise": [
        ["......yy", "....yyyy", "...yyYy.", "..yyYyy.", ".yyYyy..", ".yYyy...", "yYy.....", "Y......."],
        [".yyyyyy.", "yyY..Yyy", "yY....Yy", "yyY..Yyy", ".yyyyyy."],
        ["......ww.", "www..wKw.", "wwwwwwwwo", ".wwwwwww.", "...WWWW..", "..W......"],
        ["...y...", "...y...", "..yyy..", "yyywyyy", "..yyy..", "...y...", "...y..."],
    ],
}

# Une traînée d'event n'est pas dans la planche de l'Index : elle garde ses propres images
EVENTS = {
    "Christmas": [
        ["...ww..", "..rr.w.", "..w..r.", ".....w.", "....rr.", "...ww..", "..rr...", ".ww...."],
        [".gg.gg.", "ggGgGgg", ".ggggg.", "rrrgrrr", "rRrgrRr", "ggggggg", "rRrgrRr", "rrrgrrr"],
        ["....y....", "...yyy...", "yyyywyyyy", ".yywwwyy.", "..yywyy..", ".yyyYyyy.", ".yY...Yy."],
        [".rr.rr.", "..rRr..", "..yyy..", ".yywyY.", ".yywyY.", ".yywyY.", "yyyyyYY", "...R..."],
    ],
}


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (1, 3, 5))


def mix(color, other, part):
    return tuple(round(a + (b - a) * part) for a, b in zip(color, other))


def sprite(rows):
    """Briques vues de face, un peu d'en haut et de droite : dessus clair, côté sombre, tenon sur la face."""
    n = CELL * OVER
    high, wide = len(rows), max(len(row) for row in rows)
    depth = 0.55
    unit = n * 0.82 / (max(high, wide) + depth)
    left = (n - (wide + depth) * unit) / 2
    top = (n - (high + depth) * unit) / 2 + depth * unit
    image = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    push = depth * unit

    def solid(x, y):
        return 0 <= y < high and 0 <= x < len(rows[y]) and rows[y][x] != "."

    for y in range(high):
        for x in range(len(rows[y]) - 1, -1, -1):
            if not solid(x, y):
                continue
            color = rgb(COLORS[rows[y][x]])
            a, b = left + x * unit, top + y * unit
            c, d = a + unit, b + unit
            if not solid(x, y - 1):
                draw.polygon([(a, b), (a + push, b - push), (c + push, b - push), (c, b)], fill=mix(color, (255, 255, 255), 0.45) + (255,))
            if not solid(x + 1, y):
                draw.polygon([(c, b), (c + push, b - push), (c + push, d - push), (c, d)], fill=mix(color, INK, 0.38) + (255,))
    for y in range(high):
        for x in range(len(rows[y])):
            if not solid(x, y):
                continue
            color = rgb(COLORS[rows[y][x]])
            a, b = left + x * unit, top + y * unit
            draw.rectangle([a, b, a + unit + 1, b + unit + 1], fill=color + (255,))
            g = unit * 0.24
            draw.rectangle([a + g, b + g, a + unit - g, b + unit - g], fill=mix(color, (255, 255, 255), 0.22) + (255,))
            draw.rectangle([a + g, b + unit - g, a + unit - g, b + unit - g * 0.55], fill=mix(color, INK, 0.2) + (255,))
    alpha = image.getchannel("A")
    edge = alpha.filter(ImageFilter.MaxFilter(2 * 4 * OVER + 1)).filter(ImageFilter.GaussianBlur(1.5))
    page = Image.new("RGBA", (n, n), INK + (255,))
    page.putalpha(edge)
    page.alpha_composite(image)
    return page.resize((CELL, CELL), Image.LANCZOS)


# Place dans l'icône : centre (parts de la case), taille, penché (degrés) ; du fond vers l'avant
QUEUE = ((0.15, 0.8, 0.3, 14), (0.4, 0.74, 0.4, -12), (0.3, 0.36, 0.5, 10), (0.66, 0.42, 0.72, -6))


def icon(items, size):
    over = 4
    n = size * over
    cell = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    for rows, (x, y, part, angle) in zip(reversed(items), QUEUE):
        piece = sprite(rows).resize((round(n * part), round(n * part)), Image.LANCZOS).rotate(angle, Image.BICUBIC, expand=True)
        ink = Image.new("RGBA", piece.size, INK + (255,))
        ink.putalpha(piece.getchannel("A").filter(ImageFilter.MaxFilter(2 * over + 1)).filter(ImageFilter.GaussianBlur(1)))
        ink.alpha_composite(piece)
        left = min(max(0, round(x * n - ink.width / 2)), n - ink.width)
        top = min(max(0, round(y * n - ink.height / 2)), n - ink.height)
        cell.alpha_composite(ink, (left, top))
    return cell.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    board = Image.new("RGB", (10 * 260, 2 * 260 + 40), (96, 120, 150))
    for index, (name, items) in enumerate(SPRITES.items()):
        page = Image.new("RGBA", (CELL * 2, CELL * 2), (0, 0, 0, 0))
        for i, rows in enumerate(items):
            page.paste(sprite(rows), (i % 2 * CELL, i // 2 * CELL))
        page.save(out / f"{name}.png")
        small = page.resize((256, 256), Image.LANCZOS)
        board.paste(small, (index % 10 * 260, index // 10 * 280), small)
    board.save(out / "planche.png")
    icons = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for index, items in enumerate(SPRITES.values()):
        icons.paste(icon(items, 204), (index % 5 * 204, index // 5 * 204))
    icons.save(out / "index_trails.png")
    for name, items in EVENTS.items():
        page = Image.new("RGBA", (CELL * 2, CELL * 2), (0, 0, 0, 0))
        for i, rows in enumerate(items):
            page.paste(sprite(rows), (i % 2 * CELL, i // 2 * CELL))
        page.save(out / f"{name}.png")
        icon(items, 512).save(out / f"{name}_icon.png")
