"""Bake 3-layer arcade hit, whoosh and elemental SFX with numpy (deterministic per cue name)."""
from pathlib import Path
import wave
import zlib
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
OUTPUT = ASSETS / "audio"
RATE = 22050

WEAPONS = {
    "cinder": (195, 760, "flame"),
    "vale": (520, 1950, "lightning"),
    "atlas": (64, 290, "quake"),
    "nox": (335, 1320, "shadow"),
    "kofi": (175, 580, "flame"),
    "suri": (195, 650, "flame"),
    "jin": (440, 1520, "lightning"),
    "mei": (260, 880, "gale"),
    "akira": (235, 1020, "shadow"),
    "ren": (110, 410, "quake"),
    "ayu": (470, 1700, "shadow"),
    "rafa": (385, 1420, "lightning"),
    "dae": (76, 320, "quake"),
    "celine": (415, 1580, "lightning"),
    "bianca": (580, 2240, "lightning"),
    "luana": (360, 1240, "gale"),
    "amadou": (82, 350, "flame"),
    "tariq": (290, 1120, "gale"),
    "olga": (132, 480, "quake"),
    "mateo": (395, 1480, "flame"),
}


def _rng(seed_name: str) -> np.random.Generator:
    # zlib.crc32 is stable across runs (str hash() is salted per process).
    seed = zlib.crc32(seed_name.encode("utf-8"))
    return np.random.default_rng(seed)


def _lp(sig: np.ndarray, alpha: float) -> np.ndarray:
    """Fast 1-pole low-pass filter using numpy cumulative weighting via FFT."""
    n = len(sig)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    cutoff = max(40.0, alpha * RATE * 0.45)
    H = 1.0 / np.sqrt(1.0 + (freqs / cutoff) ** 4)
    return np.fft.irfft(np.fft.rfft(sig) * H, n=n)


def _bp(sig: np.ndarray, lo: float, hi: float) -> np.ndarray:
    n = len(sig)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    H = (1.0 / np.sqrt(1.0 + (lo / np.maximum(freqs, 1.0)) ** 4)) * (1.0 / np.sqrt(1.0 + (freqs / hi) ** 4))
    return np.fft.irfft(np.fft.rfft(sig) * H, n=n)


def _save(path: Path, sig: np.ndarray, gain: float = 0.92) -> None:
    sig = np.nan_to_num(sig, nan=0.0, posinf=0.0, neginf=0.0)
    peak = float(np.max(np.abs(sig)))
    if peak > 1e-6:
        sig = sig / peak
    sig = np.tanh(sig * 1.45) / np.tanh(1.45)
    pcm = np.clip(sig * gain * 32767.0, -32767, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        w.writeframes(pcm.tobytes())


def bake_hit(name: str, heavy: bool = False) -> np.ndarray:
    dur = 0.28 if heavy else 0.16
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng(name)
    # Layer 1: crisp bone/leather/whip transient (<28ms)
    crack = _bp(rng.standard_normal(n), 950.0, 5600.0) * np.exp(-t * (65.0 if heavy else 105.0))
    # Layer 2: meaty sub-bass body pitch drop (185Hz -> 36Hz)
    f0, f1 = (185.0, 36.0) if heavy else (165.0, 52.0)
    phase = 2.0 * np.pi * (f1 * t + (f0 - f1) * (1.0 - np.exp(-t * 28.0)) / 28.0)
    thud = np.sin(phase) * np.exp(-t * (14.0 if heavy else 26.0))
    # Layer 3: mid-body slap punch + crisp air pop
    slap = _bp(rng.standard_normal(n), 280.0, 1400.0) * np.exp(-t * (28.0 if heavy else 45.0))
    if heavy:
        sub_boom = np.sin(2.0 * np.pi * 48.0 * t) * np.exp(-t * 9.5) * 0.55
        return 0.95 * crack + 1.15 * thud + 0.65 * slap + sub_boom
    return 0.90 * crack + 0.95 * thud + 0.45 * slap


def bake_block(dur: float = 0.16) -> np.ndarray:
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng("block")
    clank = (np.sin(2 * np.pi * 640 * t) + 0.6 * np.sin(2 * np.pi * 1190 * t) + 0.4 * np.sin(2 * np.pi * 1840 * t)) * np.exp(-t * 36.0)
    damped = np.sin(2 * np.pi * 110 * t) * np.exp(-t * 28.0)
    click = _bp(rng.standard_normal(n), 1500.0, 6200.0) * np.exp(-t * 95.0)
    return 0.70 * clank + 0.55 * damped + 0.65 * click


def bake_whoosh(name: str, dur: float, lo: float, hi: float, body_hz: float) -> np.ndarray:
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng(name)
    env = np.minimum(1.0, t * 90.0) * np.exp(-t * (5.2 / dur))
    air = _bp(rng.standard_normal(n), lo, hi) * env
    whip = np.sin(2 * np.pi * (body_hz * t - body_hz * 0.35 * t * t / dur)) * np.exp(-t * (7.0 / dur))
    return 0.90 * air + 0.38 * whip


def bake_flurry_rush() -> np.ndarray:
    dur = 0.20
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng("flurry-rush")
    # Twin rapid Mach whip-kick snaps
    snap1 = _bp(rng.standard_normal(n), 1200.0, 6500.0) * np.exp(-t * 85.0)
    t2 = np.maximum(0.0, t - 0.055)
    snap2 = np.where(t >= 0.055, _bp(rng.standard_normal(n), 1400.0, 7200.0) * np.exp(-t2 * 80.0), 0.0)
    thump = np.sin(2 * np.pi * (240 * t - 140 * t * t / dur)) * np.exp(-t * 20.0)
    return 0.85 * snap1 + 0.80 * snap2 + 0.55 * thump


def bake_flame_pulse() -> np.ndarray:
    dur = 0.34
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng("flame-pulse")
    env = np.minimum(1.0, t * 65.0) * np.exp(-t * 7.5)
    roar = _bp(rng.standard_normal(n), 120.0, 1650.0) * env
    boom = np.sin(2 * np.pi * (135 * t - 75 * t * t / dur)) * np.exp(-t * 11.0)
    return 0.90 * roar + 0.65 * boom


def bake_climax_flash() -> np.ndarray:
    dur = 0.85
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng("climax")
    # Crystalline super-flash ring + sub gravity drop
    chime = (
        np.sin(2 * np.pi * 1320 * t)
        + 0.72 * np.sin(2 * np.pi * 1980 * t)
        + 0.55 * np.sin(2 * np.pi * 2640 * t)
        + 0.40 * np.sin(2 * np.pi * 3960 * t)
    ) * np.exp(-t * 4.2)
    drop = np.sin(2 * np.pi * (170 * t * np.exp(-t * 5.5) + 42 * t)) * np.exp(-t * 4.8)
    whoosh = _bp(rng.standard_normal(n), 400.0, 4200.0) * np.exp(-t * 6.5) * 0.45
    return 0.85 * chime + 0.90 * drop + whoosh


def bake_fighter_cue(name: str, base: float, metal: float, elem: str, dur: float, is_super: bool) -> np.ndarray:
    n = round(dur * RATE)
    t = np.arange(n) / RATE
    rng = _rng(name)
    env = np.minimum(1.0, t * 75.0) * np.exp(-t * (3.6 / dur))
    body = np.sin(2 * np.pi * (base * t - base * 0.32 * t * t / dur)) * np.exp(-t * (4.8 / dur))
    ring = (np.sin(2 * np.pi * metal * t) + 0.35 * np.sin(2 * np.pi * metal * 1.48 * t)) * np.exp(-t * (7.0 / dur))
    if elem == "flame":
        tex = _bp(rng.standard_normal(n), 150.0, 1800.0) * env
    elif elem == "lightning":
        tex = _bp(rng.standard_normal(n), 1600.0, 6800.0) * (0.4 + 0.6 * (np.sin(2 * np.pi * 28 * t) > 0)) * env
    elif elem == "shadow":
        tex = _bp(rng.standard_normal(n), 700.0, 4800.0) * env + 0.3 * np.sin(2 * np.pi * (metal * 0.55) * t) * env
    elif elem == "gale":
        tex = _bp(rng.standard_normal(n), 450.0, 3800.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 8 * t)) * env
    else:  # quake
        tex = _bp(rng.standard_normal(n), 70.0, 520.0) * env + 0.5 * np.sin(2 * np.pi * 55.0 * t) * env
    if is_super:
        chime = (np.sin(2 * np.pi * 1180 * t) + 0.6 * np.sin(2 * np.pi * 1770 * t)) * np.exp(-t * 5.2) * 0.45
        return 0.72 * body + 0.40 * ring + 0.85 * tex + chime
    return 0.65 * body + 0.35 * ring + 0.78 * tex


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    # Upgrade core root hit & block cues too!
    _save(ASSETS / "hit.wav", bake_hit("hit", heavy=False))
    _save(ASSETS / "block.wav", bake_block())

    for ident, (base, metal, elem) in WEAPONS.items():
        for move, pitch, length, is_sup in [
            ("special", 1.0, 0.26, False),
            ("special_alt", 0.84, 0.32, False),
            ("super", 0.66, 0.68, True),
        ]:
            _save(OUTPUT / f"{ident}-{move}.wav", bake_fighter_cue(f"{ident}-{move}", base * pitch, metal * pitch, elem, length, is_sup))

    _save(OUTPUT / "heavy-hit.wav", bake_hit("heavy-hit", heavy=True))
    _save(OUTPUT / "shield.wav", bake_block(0.28) * 0.65 + bake_fighter_cue("shield", 220, 1780, "lightning", 0.28, False) * 0.55)
    _save(OUTPUT / "roll.wav", bake_whoosh("roll", 0.22, 180.0, 1400.0, 150.0))
    _save(OUTPUT / "dash.wav", bake_whoosh("dash", 0.16, 260.0, 2200.0, 210.0))
    _save(OUTPUT / "swing-light.wav", bake_whoosh("swing-light", 0.10, 800.0, 4600.0, 480.0))
    _save(OUTPUT / "swing-heavy.wav", bake_whoosh("swing-heavy", 0.17, 260.0, 2400.0, 220.0))
    _save(OUTPUT / "swing-kick.wav", bake_whoosh("swing-kick", 0.14, 480.0, 3600.0, 340.0))
    _save(OUTPUT / "wave.wav", bake_fighter_cue("wave", 280, 1560, "lightning", 0.42, True))
    _save(OUTPUT / "climax.wav", bake_climax_flash())
    _save(OUTPUT / "flurry-rush.wav", bake_flurry_rush())
    _save(OUTPUT / "flame-pulse.wav", bake_flame_pulse())
    print(f"BAKED {len(WEAPONS) * 3 + 13} 3-layer arcade SFX cues (including hit.wav & block.wav)")
