"""Fabrique les bruitages du jeu à partir de packs CC0 (doc 07 §4).

Sources : « 400+ Sounds Pack » de Chequered Ink (https://ci.itch.io/400-sounds-pack, CC0), décompressé
dans refs/sons/packs/ (hors dépôt). Chaque son est un assemblage de morceaux : silence de début coupé,
hauteur, filtres, décalage, puis niveau sonore commun. Sortie : refs/sons/pret/<nom>.wav (mono, 44,1 kHz).

    python tools/sfx/build_sounds.py            fabrique tout et affiche les mesures
    python tools/sfx/build_sounds.py ui_click   un seul son
"""

import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parents[2]
PACKS = ROOT / "refs" / "sons" / "packs"
OUT = ROOT / "refs" / "sons" / "pret"
MAIN = "400 Sounds Pack"
EXTRA = "96 Extra SFX"
FREESOUND = "Freesound"  # enregistrements CC0 de freesound.org, convertis en wav mono
PEAK = 10 ** (-1 / 20)  # crête maximale : -1 dB
BOOST = 6  # dB ajoutés à tous les niveaux : les volumes fins se règlent dans Config/Sounds


def read(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as file:
        assert file.getframerate() == RATE and file.getsampwidth() in (2, 3), path
        raw = np.frombuffer(file.readframes(file.getnframes()), np.uint8)
        width, channels = file.getsampwidth(), file.getnchannels()
    octets = raw.reshape(-1, width).astype(np.int64)
    value = sum(octets[:, i] << (8 * i) for i in range(width))
    top = 1 << (8 * width - 1)
    value = np.where(value >= top, value - 2 * top, value) / top
    return value.reshape(-1, channels).mean(axis=1)


def band(x: np.ndarray, low: float, high: float) -> np.ndarray:
    """Garde les fréquences entre `low` et `high` (pentes douces)."""
    pad = np.concatenate([x, np.zeros(RATE // 5)])
    f = np.fft.rfftfreq(len(pad), 1 / RATE)
    gain = np.ones_like(f)
    if low > 0:
        gain /= np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** 6)
    if high > 0:
        gain /= np.sqrt(1 + (f / high) ** 6)
    return np.fft.irfft(np.fft.rfft(pad) * gain, len(pad))


def piece(
    name: str,
    at: float = 0,
    gain: float = 0,
    pitch: float = 1,
    low: float = 60,
    high: float = 0,
    start: float = 0,
    length: float = 9,
    fade: float = 0.03,
    pack: str = MAIN,
    to: float = 0,
    rise: float = 0.001,
    beat: float = 0,
    last: float = 9,
    tight: bool = False,
) -> tuple[float, np.ndarray]:
    """Un morceau : `start` et `length` (s) après l'attaque, `gain` (dB) une fois la crête à 0 dB.

    `to` : hauteur à la fin (glissé depuis `pitch`) ; `rise` : montée douce (s) ; `beat` : battements
    par seconde, pour une lame qui tournoie ; `last` : durée finale au plus (s), une fois la hauteur changée ;
    `tight` : le fondu tombe sur la fin du morceau, sans la traîne des filtres (voir `clip`).
    """
    x = read(PACKS / pack / f"{name}.wav")
    attack = np.nonzero(np.abs(x) > np.abs(x).max() * 0.04)[0][0]
    first = max(0, attack - int(0.002 * RATE)) + int(start * RATE)
    x = x[first : first + int(length * RATE)].copy()
    to = to or pitch
    if tight:
        last = min(last, len(x) / RATE / ((pitch + to) / 2))
    x = band(x, low, min(high or 1e9, RATE / 2 / max(pitch, to, 1) * 0.95))
    if to != pitch:
        step = np.linspace(pitch, to, int(2 * len(x) / (pitch + to)))
        x = np.interp(np.cumsum(step) - step[0], np.arange(len(x)), x)
    elif pitch != 1:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.006)[0][-1]
    x = x[: min(loud + 1, int(last * RATE))]
    ramp = min(len(x), int(fade * RATE))
    x[-ramp:] *= np.linspace(1, 0, ramp) ** 2
    up = min(len(x), int(rise * RATE))
    x[:up] *= np.linspace(0, 1, up)
    if beat:
        x *= 0.15 + 0.85 * np.sin(np.pi * beat * np.arange(len(x)) / RATE) ** 2
    return at, x / np.abs(x).max() * 10 ** (gain / 20)


def clip(name: str, **options) -> tuple[float, np.ndarray]:
    return piece(name, tight=True, **options)


def cut(name: str, at: float, length: float = 0.26, fade: float = 0.12) -> tuple[float, np.ndarray]:
    """Un pas pris dans un long enregistrement : `at` = moment de l'appui (s)."""
    x = read(PACKS / FREESOUND / f"{name}.wav")
    first = int((at - 0.012) * RATE)
    x = x[first : first + int(length * RATE)].copy()
    x[:130] *= np.linspace(0, 1, 130)
    ramp = int(fade * RATE)
    x[-ramp:] *= np.linspace(1, 0, ramp) ** 2
    return 0, x / np.abs(x).max()


def thump(start: float, end: float, length: float, gain: float = 0, at: float = 0) -> tuple[float, np.ndarray]:
    """Coup grave fabriqué : une note qui tombe très vite de `start` à `end` (Hz) et s'éteint."""
    t = np.arange(int(length * RATE)) / RATE
    pitch = end + (start - end) * np.exp(-t / 0.018)
    x = np.tanh(2.2 * np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / (length / 4)))
    x[: RATE // 1000] *= np.linspace(0, 1, RATE // 1000)
    ramp = len(x) // 3
    x[-ramp:] *= np.linspace(1, 0, ramp) ** 2
    return at, x / np.abs(x).max() * 10 ** (gain / 20)


def crack(low: float, high: float, length: float, gain: float, at: float = 0) -> tuple[float, np.ndarray]:
    """Claquement fabriqué : bouffée de bruit très courte entre `low` et `high` (Hz)."""
    noise = np.random.default_rng(7).standard_normal(int(length * RATE))
    x = band(noise * np.exp(-np.arange(len(noise)) / RATE / (length / 5)), low, high)[: len(noise)]
    x[-RATE // 200 :] *= np.linspace(1, 0, len(x[-RATE // 200 :]))
    return at, x / np.abs(x).max() * 10 ** (gain / 20)


def weighted(x: np.ndarray) -> float:
    """Niveau perçu (dB, pondération A) du moment le plus fort, sur 60 ms."""
    pad = np.concatenate([x, np.zeros(RATE // 10)])
    f2 = np.fft.rfftfreq(len(pad), 1 / RATE) ** 2
    a = 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2))
    y = np.fft.irfft(np.fft.rfft(pad) * a * 1.2589, len(pad)) ** 2
    window = int(0.06 * RATE)
    total = np.cumsum(np.concatenate([[0], y]))
    return 10 * np.log10((total[window:] - total[:-window]).max() / window + 1e-12)


def mix(pieces: list[tuple[float, np.ndarray]], level: float) -> np.ndarray:
    size = max(int(at * RATE) + len(x) for at, x in pieces)
    out = np.zeros(size)
    for at, x in pieces:
        first = int(at * RATE)
        out[first : first + len(x)] += x
    for _ in range(3):  # la saturation douce change un peu le niveau
        out *= 10 ** ((level - weighted(out)) / 20)
        if np.abs(out).max() > PEAK:
            out = np.tanh(out / PEAK) * PEAK
    return out


# Nom du son = (niveau perçu en dB, morceaux). Plus un son revient souvent, plus il est discret.
# Versions choisies à l'écoute par Chouaib. Un nom en _2 est joué en alternance avec le premier.
SOUNDS = {
    "ui_click": (-21, lambda: [piece("UI/pop_1", pitch=1.2, high=6000, length=0.09)]),
    "ui_hover": (-31, lambda: [piece("UI/pop_3", pitch=1.9, high=5000, length=0.07)]),
    "ui_open": (
        -24,
        lambda: [
            piece("sweep_quick_1", pack=EXTRA, gain=-6, pitch=1.15, low=500, high=9000),
            piece("UI/pop_4", at=0.10, gain=-3, pitch=0.9, length=0.1),
            piece("UI/pop_2", at=0.17, gain=0, pitch=1.35, length=0.1),
        ],
    ),
    "ui_close": (
        -26,
        lambda: [
            piece("UI/pop_2", gain=-2, pitch=1.2, length=0.1),
            piece("UI/pop_4", at=0.07, gain=0, pitch=0.8, length=0.1),
            piece("sweep_quick_3", pack=EXTRA, gain=-9, pitch=1.3, low=500, high=7000),
        ],
    ),
    "mode_switch": (
        -21,
        lambda: [
            piece("socket_switch_on", pack=EXTRA, gain=0, low=120, length=0.09),
            piece("UI/pop_1", at=0.03, gain=-5, pitch=1.5, length=0.08),
        ],
    ),
    "purchase_success": (
        -18,
        lambda: [
            piece("Items/coins_gather_quick", gain=-5, low=300, high=12000),
            piece("Musical Effects/xylophone_chime_positive", at=0.12, gain=0, length=0.75, fade=0.2),
            piece("Musical Effects/steel_drums_chime_positive", at=0.12, gain=-8, length=0.75, fade=0.2),
        ],
    ),
    "error_buzz": (
        -22,
        lambda: [piece("Musical Effects/synth_bass_negative_quick", pitch=0.85, high=2500, length=0.36, fade=0.08)],
    ),
    "toast": (
        -24,
        lambda: [
            piece("UI/pop_4", gain=-2, pitch=0.85, length=0.1),
            piece("UI/pop_1", at=0.08, gain=0, pitch=1.15, length=0.1),
        ],
    ),
    "unlock_popup": (
        -18,
        lambda: [
            piece("Weapons/weapon_upgrade", gain=-13, low=500, high=12000),
            piece("Musical Effects/brass_positive_long", gain=-3, high=6000, length=1.2, fade=0.1),
            piece("Musical Effects/xylophone_positive_long", gain=-3, length=1.35, fade=0.3),
        ],
    ),
    "coin_tick": (-33, lambda: [piece("Items/coin_jingle_small", low=800, high=10000, length=0.14, fade=0.06)]),
    "place_animal": (
        -20,
        lambda: [
            piece("land_in_grass", pack=EXTRA, gain=-3, high=4500, length=0.2, fade=0.08),
            piece("UI/pop_4", at=0.015, gain=-1, pitch=0.6, length=0.14),
            piece("Musical Effects/xylophone_chime_quick", at=0.10, gain=-10, length=0.4, fade=0.2),
        ],
    ),
    "sell": (
        -19,
        lambda: [
            piece("Card and Board/chips_in_sack_short", gain=-2, low=150, high=9000),
            piece("Items/coins_gather_small", at=0.16, gain=0, low=300, high=11000),
        ],
    ),
    # Mannequins : `slash_light` et `dummy_hit_*` partent ensemble, jusqu'à toutes les 0,1 s. La lame
    # occupe les aigus, le choc les médiums.
    "slash_light": (
        -28,
        lambda: [
            clip("sweep_quick_1", pack=EXTRA, pitch=1.9, to=2.6, low=900, high=8000, rise=0.015, length=0.4),
            clip("Weapons/sword_light", at=0.01, gain=-7, pitch=0.9, low=2000, high=9000, length=0.12, fade=0.06),
        ],
    ),
    "dummy_hit_Straw": (
        -25,
        lambda: [
            clip("hit_muffled_2", pack=EXTRA, pitch=1.25, low=90, high=3000, length=0.14),
            clip("leaves_chop", pack=EXTRA, gain=-5, low=500, high=7000, length=0.2, fade=0.1),
        ],
    ),
    "dummy_hit_Straw_2": (
        -25,
        lambda: [
            clip("football_kicked_4", pack=EXTRA, low=90, high=2500, length=0.12),
            clip("Items/broom_sweep_1", gain=-6, pitch=1.2, low=400, high=6500, length=0.22, fade=0.12),
        ],
    ),
    "dummy_hit_Wood": (
        -25,
        lambda: [
            clip("baseball_bat_on_wood", pack=EXTRA, pitch=0.85, low=120, high=5000, length=0.18, fade=0.08),
            clip("hit_muffled", pack=EXTRA, gain=-7, pitch=1.3, high=900, length=0.12),
        ],
    ),
    "dummy_hit_Wood_2": (
        -25,
        lambda: [
            clip("wood_2", pack=EXTRA, pitch=0.9, low=150, high=5000, length=0.2, fade=0.1),
            clip("Combat and Gore/punch_2", gain=-4, pitch=1.1, high=1500, length=0.12),
        ],
    ),
    "dummy_hit_Bamboo": (
        -25,
        lambda: [
            clip("Materials/wood_small_hollow", pitch=0.8, low=250, high=6000, length=0.16, fade=0.08),
            clip("bamboo_canes_2", pack=EXTRA, at=0.02, gain=-8, pitch=0.9, low=500, high=6000, length=0.2, fade=0.1),
        ],
    ),
    "dummy_hit_Bamboo_2": (
        -25,
        lambda: [
            clip("Materials/bamboo_drop", pitch=0.75, low=300, high=6000, length=0.3, fade=0.12),
            clip("wood", pack=EXTRA, gain=-2, pitch=1.15, low=300, high=4000, length=0.12),
        ],
    ),
    "dummy_hit_Stone": (
        -25,
        lambda: [
            clip("stone_on_stone", pack=EXTRA, pitch=0.9, low=90, high=5000, length=0.25, fade=0.12),
            clip("bricks_drop", pack=EXTRA, at=0.04, gain=-9, pitch=1.3, low=300, high=6000, length=0.35, fade=0.15),
        ],
    ),
    "dummy_hit_Stone_2": (
        -25,
        lambda: [
            clip("brick_on_brick", pack=EXTRA, low=90, high=5500, length=0.28, fade=0.12),
            clip("impact_heavy_dull", pack=EXTRA, gain=-5, high=1200, length=0.15),
        ],
    ),
    "dummy_hit_Metal": (
        -25,
        lambda: [
            clip("Materials/metal_clang", pitch=0.75, low=300, high=7000, length=0.3, fade=0.2),
            clip("Combat and Gore/punch_2", gain=-3, high=1200, length=0.12),
        ],
    ),
    "dummy_hit_Metal_2": (
        -25,
        lambda: [
            clip("Weapons/sword_clash_2", pitch=0.6, low=400, high=7000, length=0.25, fade=0.15),
            clip("impact_heavy_dull_2", pack=EXTRA, gain=-5, high=1500, length=0.14),
        ],
    ),
    "dummy_hit_Bronze": (
        -25,
        lambda: [
            clip("Materials/metal_clang", pitch=0.4, low=120, high=3500, length=0.3, fade=0.4, last=0.6),
            clip("hit_muffled", pack=EXTRA, gain=-5, high=700, length=0.14),
        ],
    ),
    "dummy_hit_Bronze_2": (
        -25,
        lambda: [
            clip("Materials/glass_ping_big", pitch=0.32, low=100, high=3000, length=0.16, fade=0.1),
            clip("Materials/pottery_clang", gain=-4, pitch=0.9, low=150, high=3500, length=0.2, fade=0.1),
        ],
    ),
    "dummy_hit_Crystal": (
        -26,
        lambda: [
            clip("Materials/glass_ping_small", pitch=0.9, low=500, high=8000, length=0.25, fade=0.12),
            clip("Materials/glass_ping_big", gain=-5, pitch=1.5, low=500, high=7000, length=0.45, fade=0.25),
            clip("stone_on_stone", pack=EXTRA, gain=-10, pitch=1.4, low=200, high=3000, length=0.1),
        ],
    ),
    "dummy_hit_Crystal_2": (
        -26,
        lambda: [
            clip("Materials/glass_ping_big", pitch=1.1, low=400, high=7000, length=0.35, fade=0.2),
            clip("Combat and Gore/punch_2", gain=-7, pitch=1.3, high=1500, length=0.1),
        ],
    ),
    "dummy_hit_Magma": (
        -25,
        lambda: [
            clip("impact_heavy_dull", pack=EXTRA, pitch=0.8, high=2500, length=0.25, fade=0.12),
            clip("Environment/fire_lighting", at=0.03, gain=-6, pitch=1.2, low=700, high=7000, length=0.45, fade=0.2),
        ],
    ),
    "dummy_hit_Magma_2": (
        -25,
        lambda: [
            clip("bricks_place", pack=EXTRA, pitch=0.85, high=3000, length=0.25, fade=0.12),
            clip("Other/light_match", at=0.02, gain=-7, pitch=1.2, low=800, high=7000, length=0.4, fade=0.2),
        ],
    ),
    # Impact ajouté à chaque coup, par-dessus la matière : trois versions qui tournent
    "train_impact": (  # coup de poing sec
        -21,
        lambda: [
            thump(230, 62, 0.2, gain=-3),
            clip("Combat and Gore/punch_3", low=90, high=4500, length=0.16, fade=0.08),
            crack(1500, 6000, 0.05, gain=-8),
        ],
    ),
    "train_impact_2": (  # plus lourd et plus grave
        -21,
        lambda: [
            thump(190, 50, 0.26, gain=-4),
            clip("impact_heavy_dull", pack=EXTRA, pitch=1.05, low=80, high=3500, length=0.2, fade=0.1),
            crack(900, 4000, 0.06, gain=-9),
        ],
    ),
    "train_impact_3": (  # plus claquant
        -21,
        lambda: [
            thump(270, 70, 0.18, gain=-4),
            clip("baseball_hit_2", pack=EXTRA, pitch=0.95, low=100, high=5000, length=0.16, fade=0.08),
            clip("Combat and Gore/slap", gain=-5, pitch=1.1, low=300, high=6000, length=0.1, fade=0.05),
            crack(2000, 8000, 0.04, gain=-7),
        ],
    ),
    "train_bubble": (
        -22,
        lambda: [
            clip("Environment/water_drop_medium", pitch=1.1, to=1.6, low=200, high=7000, length=0.3, fade=0.12),
            clip("Match Three/match_xylophone_8", at=0.06, gain=-5, length=0.6, fade=0.35),
        ],
    ),
    "dummy_upgrade": (
        -19,
        lambda: [
            clip("bricks_place", pack=EXTRA, gain=-1, length=0.3),
            clip("Weapons/weapon_upgrade", at=0.15, gain=-9, low=500, high=9000, length=0.7, fade=0.3),
            clip("Musical Effects/steel_drums_chime_positive", at=0.2, gain=-3, length=0.9, fade=0.3),
        ],
    ),
    "dummy_slide": (
        -23,
        lambda: [
            clip("Materials/stone_push_short", pitch=1.5, to=1.0, low=120, high=3500, length=0.75, fade=0.25),
            clip("wood_scrape_1", pack=EXTRA, gain=-9, pitch=1.2, to=0.8, low=500, high=5000, length=0.6, fade=0.25),
        ],
    ),
    "dummy_bump": (
        -23,
        lambda: [
            clip("door_clunk", pack=EXTRA, pitch=1.2, high=3500, length=0.2, fade=0.1),
            clip("Materials/metal_blunt_tap", gain=-7, pitch=0.8, low=200, high=4000, length=0.15),
        ],
    ),
    # Chorégraphie d'entraînement
    "train_dash": (
        -24,
        lambda: [
            clip("sweep_quick_2", pack=EXTRA, pitch=1.3, to=2.0, low=350, high=6000, rise=0.02, fade=0.15),
            clip("Combat and Gore/swipe", gain=-3, pitch=1.2, low=120, high=2500, length=0.2, fade=0.08),
        ],
    ),
    "train_land": (
        -25,
        lambda: [
            clip("football_kicked_2", pack=EXTRA, high=1500, length=0.1),
            clip("land_in_grass", pack=EXTRA, gain=-3, pitch=0.85, low=100, high=4000, length=0.22, fade=0.1),
        ],
    ),
    "blade_throw": (
        -24,
        lambda: [
            clip("sweep_quick_1", pack=EXTRA, pitch=2.0, low=600, high=7000, rise=0.02, length=0.36, fade=0.1),
            clip("sweep_quick_1", pack=EXTRA, at=0.14, gain=-3, pitch=2.2, low=600, high=7000, rise=0.02, length=0.36, fade=0.1),
            clip("sweep_quick_1", pack=EXTRA, at=0.27, gain=-7, pitch=2.4, low=600, high=7000, rise=0.02, length=0.36, fade=0.1),
        ],
    ),
    "blade_catch": (
        -22,
        lambda: [
            clip("Combat and Gore/slap", gain=-1, pitch=1.2, low=150, high=4000, length=0.1),
            clip("Weapons/sword_clash_2", at=0.01, gain=-8, pitch=0.9, low=1200, high=8000, length=0.25, fade=0.15),
        ],
    ),
    "blade_draw": (
        -23,
        lambda: [
            clip("Weapons/sword_sharpen", pitch=0.95, to=1.25, low=900, high=8000, length=0.45, fade=0.15),
            clip("Weapons/sword_light", at=0.26, gain=-5, pitch=0.8, low=1200, high=8000, length=0.3, fade=0.2),
        ],
    ),
    "blade_sheathe": (
        -23,
        lambda: [clip("Weapons/weapon_unequip", low=300, high=7000, length=0.55, fade=0.15)],
    ),
    # Pas dans l'herbe : « Panicked Running Footsteps on Grass » de sillygrizzlies
    # (https://freesound.org/people/sillygrizzlies/sounds/635052/, CC0), huit pas qui tournent
    **{
        f"step_grass{suffix}": (level, lambda at=at: [cut("635052_course_herbe", at)])
        for suffix, (at, level) in {
            "": (3.12, -24.2),
            "_2": (7.24, -24.9),
            "_3": (9.30, -24.5),
            "_4": (9.72, -27.3),
            "_5": (11.30, -26.3),
            "_6": (14.86, -25.8),
            "_7": (13.60, -24.5),
            "_8": (8.46, -25.3),
        }.items()
    },
    "train_ground": (
        -20,
        lambda: [
            clip("impact_heavy_dull_2", pack=EXTRA, pitch=0.75, high=2500, length=0.28, fade=0.12),
            clip("bricks_crunchy", pack=EXTRA, gain=-6, pitch=0.95, low=150, high=5000, length=0.45, fade=0.2),
        ],
    ),
    "train_shock": (
        -21,
        lambda: [
            clip("Weapons/harsh_thud", low=45, high=2500, length=0.4, fade=0.2),
            clip("sweep_slow_2", pack=EXTRA, gain=-7, pitch=1.2, to=0.7, low=150, high=2500, length=0.75, fade=0.4),
        ],
    ),
    "train_wave": (
        -23,
        lambda: [
            clip("sweep_slow_1", pack=EXTRA, pitch=1.8, to=1.2, low=350, high=6500, rise=0.015, length=0.8, fade=0.3),
            clip("Weapons/sword_slice", gain=-4, pitch=0.85, low=1000, high=8000, length=0.35, fade=0.2),
        ],
    ),
    "train_crack": (
        -26,
        lambda: [clip("Combat and Gore/crunch_quick", pitch=1.2, low=300, high=4500, length=0.3, fade=0.08)],
    ),
    "train_flick": (
        -25,
        lambda: [clip("Weapons/sword_light", pitch=1.2, low=1200, high=8500, length=0.25, fade=0.12)],
    ),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:] or list(SOUNDS)
    for name in wanted:
        level, build = SOUNDS[name]
        x = mix(build(), level + BOOST)
        with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes((x * 32767).round().astype("<i2").tobytes())
        peak = 20 * np.log10(np.abs(x).max())
        attack = np.nonzero(np.abs(x) > np.abs(x).max() * 0.1)[0][0] / RATE * 1000
        print(f"{name:20} {len(x) / RATE:5.2f} s  perçu {weighted(x):6.1f} dB  crête {peak:5.1f} dB  attaque {attack:4.0f} ms")


if __name__ == "__main__":
    main()
