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
) -> tuple[float, np.ndarray]:
    """Un morceau : `start` et `length` (s) après l'attaque, `gain` (dB) une fois la crête à 0 dB."""
    x = read(PACKS / pack / f"{name}.wav")
    attack = np.nonzero(np.abs(x) > np.abs(x).max() * 0.04)[0][0]
    first = max(0, attack - int(0.002 * RATE)) + int(start * RATE)
    x = x[first : first + int(length * RATE)].copy()
    x = band(x, low, min(high or 1e9, RATE / 2 / max(pitch, 1) * 0.95))
    if pitch != 1:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.006)[0][-1]
    x = x[: loud + 1]
    ramp = min(len(x), int(fade * RATE))
    x[-ramp:] *= np.linspace(1, 0, ramp) ** 2
    up = min(len(x), int(0.001 * RATE))
    x[:up] *= np.linspace(0, 1, up)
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
# Versions choisies à l'écoute par Chouaib le 13 déc. 2026.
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
